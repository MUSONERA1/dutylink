import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};
const nextMonday = (weeksLater = 1) => {
  const d = new Date();
  const dow = d.getUTCDay() === 0 ? 7 : d.getUTCDay();
  d.setUTCDate(d.getUTCDate() + (8 - dow) + 7 * (weeksLater - 1));
  return d.toISOString().slice(0, 10);
};
const plus = (iso: string, days: number) => {
  const d = new Date(`${iso}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
};

type RequestType = {
  id: string;
  name: string;
  kind: string;
  makes_unavailable: boolean;
  approvers: Array<{ name: string }>;
};

describe('Phase 37: kinds of request with their approvers, tables, the right to make them', () => {
  let db: PGlite;
  let alice: string; // admin
  let bob: string; // will confirm training requests
  let carol: string; // member
  let dave: string; // leader with HANDLE_REQUESTS
  let erin: string; // member
  let gid: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const types = (as: string) =>
    rows<RequestType>(as, 'select * from public.list_request_types($1)', [gid]);

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    dave = await createUser(db, '250788000004');
    erin = await createUser(db, '250788000005');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [dave, 'Dave'],
      [erin, 'Erin'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Station A');
    for (const [u, p] of [
      [bob, '+250788000002'],
      [carol, '+250788000003'],
      [dave, '+250788000004'],
      [erin, '+250788000005'],
    ]) {
      await addMember(db, alice, gid, u, p);
    }
    const role = await one<string>(
      alice,
      `select public.create_role($1, 'Welfare', 2, array['HANDLE_REQUESTS'])`,
      [gid],
    );
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, dave, role]);
  });
  afterAll(async () => {
    await db.close();
  });

  describe('kinds of request', () => {
    it('every group starts with Sick and Break; members can read them', async () => {
      const t = await types(carol);
      expect(t.map((x) => `${x.name}:${x.kind}`)).toEqual(['Sick:SICK', 'Break:BREAK']);
    });

    it('the admin adds a kind and chooses who confirms it; a member cannot', async () => {
      await one<string>(
        alice,
        `select public.save_request_type($1, null, 'Training', true, $2::uuid[])`,
        [gid, [bob]],
      );
      await one<string>(
        alice,
        `select public.save_request_type($1, null, 'Late arrival', false, '{}'::uuid[])`,
        [gid],
      );
      const t = await types(carol);
      const training = t.find((x) => x.name === 'Training')!;
      expect(training.kind).toBe('OTHER');
      expect(training.approvers.map((a) => a.name)).toEqual(['Bob']);
      expect(
        await isForbidden(() =>
          rows(carol, `select public.save_request_type($1, null, 'Party', true, '{}'::uuid[])`, [
            gid,
          ]),
        ),
      ).toBe(true);
      await expect(
        rows(alice, `select public.save_request_type($1, null, 'training', true, '{}'::uuid[])`, [
          gid,
        ]),
      ).rejects.toThrow(/already a kind/);
    });

    it('only the chosen approver (or the admin) confirms; the handlers do not', async () => {
      const training = (await types(carol)).find((x) => x.name === 'Training')!;
      const id = await one<string>(
        carol,
        `select public.create_typed_request($1, $2::date, $3::date, 'course')`,
        [training.id, day(3), day(4)],
      );
      // Dave handles requests in general, but Bob was chosen for training.
      expect(
        await isForbidden(() =>
          rows(dave, 'select public.decide_availability_request($1, true)', [id]),
        ),
      ).toBe(true);
      expect(
        (
          await rows<{ id: string }>(
            dave,
            `select * from public.list_availability_requests($1, 'inbox')`,
            [gid],
          )
        ).map((r) => r.id),
      ).not.toContain(id);
      // Bob sees it waiting for him, in his inbox and on his Home.
      const inbox = await rows<{ id: string; type_name: string }>(
        bob,
        `select * from public.list_availability_requests($1, 'inbox')`,
        [gid],
      );
      expect(inbox.find((r) => r.id === id)!.type_name).toBe('Training');
      const attention = await rows<{ kind: string; item_count: number }>(
        bob,
        'select * from public.my_attention()',
      );
      expect(attention.find((a) => a.kind === 'availability_requests')!.item_count).toBe(1);
      await rows(bob, 'select public.decide_availability_request($1, true)', [id]);
      await asAdmin(db);
      const blocked = await db.query(
        `select kind from public.member_unavailability where request_id = $1`,
        [id],
      );
      expect(blocked.rows).toEqual([{ kind: 'LEAVE' }]);
    });

    it('a kind that does not keep the person away is confirmed without blocking the days', async () => {
      const late = (await types(carol)).find((x) => x.name === 'Late arrival')!;
      const id = await one<string>(
        erin,
        `select public.create_typed_request($1, $2::date, $3::date)`,
        [late.id, day(5), day(5)],
      );
      // No approver chosen: the leaders who handle requests confirm it.
      await rows(dave, 'select public.decide_availability_request($1, true)', [id]);
      await asAdmin(db);
      expect(
        (await db.query(`select 1 from public.member_unavailability where request_id = $1`, [id]))
          .rows,
      ).toHaveLength(0);
    });

    it('the approver who asks for themselves is confirmed at once', async () => {
      const training = (await types(bob)).find((x) => x.name === 'Training')!;
      const id = await one<string>(
        bob,
        `select public.create_typed_request($1, $2::date, $3::date)`,
        [training.id, day(10), day(10)],
      );
      const [mine] = await rows<{ id: string; status: string }>(
        bob,
        `select * from public.list_availability_requests($1, 'mine')`,
        [gid],
      );
      expect(mine).toMatchObject({ id, status: 'APPROVED' });
    });
  });

  describe('the right to make tables', () => {
    const make = (as: string) =>
      one<string>(
        as,
        `select public.create_roster($1, 'Kitchen duty', 'WEEKDAYS', '{1,2,3}'::smallint[], '{}'::text[], $2::jsonb)`,
        [gid, JSON.stringify([{ name: 'Cook', people: 1 }])],
      );

    it('the admin makes tables; a leader role cannot hold the right', async () => {
      expect(await one<string[]>(alice, 'select public.my_permissions($1)', [gid])).toContain(
        'MANAGE_TABLES',
      );
      const id = await make(alice);
      expect(id).toBeTruthy();
      await rows(alice, 'select public.delete_roster($1)', [id]);
      // Dave leads with HANDLE_REQUESTS and still cannot make tables.
      expect(await isForbidden(() => make(dave))).toBe(true);
      await expect(
        rows(alice, `select public.create_role($1, 'Table maker', 5, '{MANAGE_TABLES}'::text[])`, [
          gid,
        ]),
      ).rejects.toThrow(/unknown permission/);
    });

    it('a member cannot make a table until the admin grants it, and loses it when taken back', async () => {
      expect(await isForbidden(() => make(erin))).toBe(true);
      await rows(alice, `select public.grant_permission($1, $2, 'MANAGE_TABLES', true)`, [
        gid,
        erin,
      ]);
      expect(await one<string[]>(erin, 'select public.my_permissions($1)', [gid])).toEqual([
        'MANAGE_TABLES',
      ]);
      const id = await make(erin);
      expect(id).toBeTruthy();
      expect(
        await rows<{ user_id: string }>(alice, 'select * from public.list_member_grants($1)', [
          gid,
        ]),
      ).toEqual([{ user_id: erin, permission: 'MANAGE_TABLES' }]);
      await rows(alice, `select public.grant_permission($1, $2, 'MANAGE_TABLES', false)`, [
        gid,
        erin,
      ]);
      expect(await isForbidden(() => make(erin))).toBe(true);
      await rows(alice, 'select public.delete_roster($1)', [id]);
    });

    it('only the admin grants, and only this right', async () => {
      expect(
        await isForbidden(() =>
          rows(dave, `select public.grant_permission($1, $2, 'MANAGE_TABLES', true)`, [gid, carol]),
        ),
      ).toBe(true);
      await expect(
        rows(alice, `select public.grant_permission($1, $2, 'MANAGE_MEMBERS', true)`, [gid, carol]),
      ).rejects.toThrow(/cannot be given to one person/);
    });
  });

  describe('tables by days of the week', () => {
    let roster: string;
    const week = nextMonday();

    it('the admin makes a table: days of the week as rows, named columns with how many people', async () => {
      roster = await one<string>(
        alice,
        `select public.create_roster($1, 'Cleaning', 'WEEKDAYS', '{5,1,3}'::smallint[], '{}'::text[], $2::jsonb, $3::uuid[])`,
        [
          gid,
          JSON.stringify([
            { name: 'Kitchen', people: 1 },
            { name: 'Yard', people: 1 },
          ]),
          [bob, carol, erin],
        ],
      );
      await expect(
        rows(
          alice,
          `select public.create_roster($1, 'Bad', 'WEEKDAYS', '{}'::smallint[], '{}'::text[], '[{"name":"A","people":1}]'::jsonb)`,
          [gid],
        ),
      ).rejects.toThrow(/at least one day/);
    });

    it('a sheet is the whole week, whatever day is asked', async () => {
      const sheet = await one<{
        period_start: string;
        period_end: string;
        rows: Array<{ key: string; date: string }>;
        status: string;
      }>(alice, 'select public.get_roster_sheet($1, $2::date)', [roster, plus(week, 3)]);
      expect(sheet.period_start).toBe(week);
      expect(sheet.period_end).toBe(plus(week, 6));
      expect(sheet.rows.map((r) => r.key)).toEqual(['1', '3', '5']);
      expect(sheet.rows.map((r) => r.date)).toEqual([week, plus(week, 2), plus(week, 4)]);
      expect(sheet.status).toBe('NEW');
    });

    it('fills a sheet automatically: nobody twice a day, nobody away, everybody a fair turn', async () => {
      await asAdmin(db);
      // Erin is on leave on Wednesday of that week.
      await db.query(
        `insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at)
         values ($1, $2, 'LEAVE', ($3::date + 2)::timestamp at time zone 'Africa/Kigali',
                 ($3::date + 3)::timestamp at time zone 'Africa/Kigali')`,
        [gid, erin, week],
      );
      const cells = await one<Record<string, string[]>>(
        alice,
        'select public.auto_fill_roster_sheet($1, $2::date)',
        [roster, week],
      );
      await rows(alice, 'select public.save_roster_sheet($1, $2::date, null, $3::jsonb)', [
        roster,
        week,
        JSON.stringify(cells),
      ]);
      expect(Object.keys(cells).sort()).toEqual([
        '1|0|0',
        '1|0|1',
        '3|0|0',
        '3|0|1',
        '5|0|0',
        '5|0|1',
      ]);
      for (const d of ['1', '3', '5']) {
        expect(cells[`${d}|0|0`][0]).not.toBe(cells[`${d}|0|1`][0]);
      }
      expect([cells['3|0|0'][0], cells['3|0|1'][0]]).not.toContain(erin);
      // Only people of the chosen pool, everybody placed, turns as even as the absence allows.
      const all = Object.values(cells).flat();
      expect(new Set(all)).toEqual(new Set([bob, carol, erin]));
      const counts = all.reduce<Record<string, number>>(
        (m, u) => ({ ...m, [u]: (m[u] ?? 0) + 1 }),
        {},
      );
      const n = Object.values(counts);
      expect(Math.max(...n) - Math.min(...n)).toBeLessThanOrEqual(2);
      expect(Math.max(...n)).toBeLessThanOrEqual(3);
    });

    it('a saved sheet that is not shared is hidden from members; editing is checked', async () => {
      const seen = await one<{ status: string; cells: object; pool: string[] }>(
        carol,
        'select public.get_roster_sheet($1, $2::date)',
        [roster, week],
      );
      expect(seen.status).toBe('NEW');
      expect(seen.cells).toEqual({});
      // The app offers only the chosen people when filling by hand.
      expect(new Set(seen.pool)).toEqual(new Set([bob, carol, erin]));
      expect(await rows(carol, 'select * from public.list_roster_sheets($1)', [roster])).toEqual(
        [],
      );
      expect(
        await isForbidden(() =>
          rows(carol, `select public.save_roster_sheet($1, $2::date, null, '{}'::jsonb)`, [
            roster,
            week,
          ]),
        ),
      ).toBe(true);
      await expect(
        rows(alice, 'select public.save_roster_sheet($1, $2::date, null, $3::jsonb)', [
          roster,
          week,
          JSON.stringify({ '2|0|0': [bob] }),
        ]),
      ).rejects.toThrow(/not valid/);
      await expect(
        rows(alice, 'select public.save_roster_sheet($1, $2::date, null, $3::jsonb)', [
          roster,
          week,
          JSON.stringify({ '1|0|0': [bob, carol] }),
        ]),
      ).rejects.toThrow(/too many in/);
    });

    it('sharing posts the table in the chat, tells the people, and members can read it', async () => {
      await rows(alice, 'select public.share_roster_sheet($1, $2::date, true, true)', [
        roster,
        week,
      ]);
      const seen = await one<{ status: string; cells: Record<string, string[]> }>(
        carol,
        'select public.get_roster_sheet($1, $2::date)',
        [roster, week],
      );
      expect(seen.status).toBe('SHARED');
      expect(Object.keys(seen.cells)).toHaveLength(6);
      await asAdmin(db);
      const card = (
        await db.query<{ body: string }>(
          `select m.body from public.messages m join public.conversations c on c.id = m.conversation_id
            where c.group_id = $1 and m.kind = 'CARD' and m.body like '%Cleaning%'`,
          [gid],
        )
      ).rows;
      expect(card).toHaveLength(1);
      const body = JSON.parse(card[0].body);
      expect(body.columns).toEqual(['Day', 'Kitchen', 'Yard']);
      expect(body.rows).toHaveLength(3);
      const told = (
        await db.query<{ user_id: string; payload: { dates: string[] } }>(
          `select user_id, payload from public.notifications where type = 'roster_shared'`,
        )
      ).rows;
      expect(new Set(told.map((t) => t.user_id))).toEqual(new Set([bob, carol, erin]));
      expect(told.every((t) => t.payload.dates.length > 0)).toBe(true);
      const list = await rows<{
        name: string;
        last_shared_start: Date;
        can_edit: boolean;
        sheets: number;
      }>(carol, 'select * from public.list_rosters($1)', [gid]);
      expect(list[0]).toMatchObject({ name: 'Cleaning', can_edit: false, sheets: 1 });
      expect(list[0].last_shared_start.toISOString().slice(0, 10)).toBe(week);
      const sheets = await rows<{ status: string; filled: number }>(
        carol,
        'select * from public.list_roster_sheets($1)',
        [roster],
      );
      expect(sheets).toMatchObject([{ status: 'SHARED', filled: 6 }]);
    });

    it('a past sheet is reused for a new week: the same people on the same days', async () => {
      // Far enough ahead that nobody is away then.
      const next = nextMonday(6);
      const copied = await one<Record<string, string[]>>(
        alice,
        'select public.copy_roster_sheet($1, $2::date, $3::date)',
        [roster, week, next],
      );
      const before = await one<{ cells: Record<string, string[]> }>(
        alice,
        'select public.get_roster_sheet($1, $2::date)',
        [roster, week],
      );
      expect(copied).toEqual(before.cells);
      await expect(
        rows(alice, 'select public.copy_roster_sheet($1, $2::date, $3::date)', [
          roster,
          plus(week, -70),
          next,
        ]),
      ).rejects.toThrow(/no saved sheet/);
      // The next automatic filling counts the past sheet: whoever had fewer turns comes first.
      const auto = await one<Record<string, string[]>>(
        alice,
        'select public.auto_fill_roster_sheet($1, $2::date)',
        [roster, next],
      );
      expect(Object.keys(auto)).toHaveLength(6);
    });

    it('the kind of rows cannot change once a sheet is saved', async () => {
      await expect(
        rows(
          alice,
          `select public.update_roster($1, 'Cleaning', 'CUSTOM', '{}'::smallint[], '{A,B}'::text[], '[{"name":"Kitchen","people":1}]'::jsonb)`,
          [roster],
        ),
      ).rejects.toThrow(/cannot change/);
    });
  });

  describe('tables by calendar days and tables with named rows', () => {
    it('calendar days: one row per day of the chosen interval, only the chosen days of the week', async () => {
      const start = nextMonday();
      const roster = await one<string>(
        alice,
        `select public.create_roster($1, 'Gate', 'DATES', '{1,2,3,4,5}'::smallint[], '{}'::text[], $2::jsonb)`,
        [gid, JSON.stringify([{ name: 'Night', people: 1 }])],
      );
      // Ten days from a Monday: the weekend is left out.
      const sheet = await one<{ period_end: string; rows: Array<{ key: string }> }>(
        alice,
        'select public.get_roster_sheet($1, $2::date, $3::date)',
        [roster, start, plus(start, 9)],
      );
      expect(sheet.period_end).toBe(plus(start, 9));
      expect(sheet.rows.map((r) => r.key)).toEqual(
        [0, 1, 2, 3, 4, 7, 8, 9].map((d) => plus(start, d)),
      );
      const cells = { [`${plus(start, 1)}|0|0`]: [bob], [`${plus(start, 8)}|0|0`]: [carol] };
      await rows(alice, 'select public.save_roster_sheet($1, $2::date, $3::date, $4::jsonb)', [
        roster,
        start,
        plus(start, 9),
        JSON.stringify(cells),
      ]);
      // A saved sheet keeps its own last day when it is opened again.
      const again = await one<{ period_end: string; cells: object }>(
        alice,
        'select public.get_roster_sheet($1, $2::date)',
        [roster, start],
      );
      expect(again.period_end).toBe(plus(start, 9));
      expect(again.cells).toEqual(cells);
      // A Saturday is not a row of this table.
      await expect(
        rows(alice, 'select public.save_roster_sheet($1, $2::date, $3::date, $4::jsonb)', [
          roster,
          start,
          plus(start, 9),
          JSON.stringify({ [`${plus(start, 5)}|0|0`]: [bob] }),
        ]),
      ).rejects.toThrow(/not valid/);
      await expect(
        rows(alice, 'select public.get_roster_sheet($1, $2::date, $3::date)', [
          roster,
          start,
          plus(start, 70),
        ]),
      ).rejects.toThrow(/at most 62 days/);
      // Reused for the next interval, row by row.
      const copied = await one<Record<string, string[]>>(
        alice,
        'select public.copy_roster_sheet($1, $2::date, $3::date, $4::date)',
        [roster, start, plus(start, 14), plus(start, 23)],
      );
      expect(copied).toEqual({
        [`${plus(start, 15)}|0|0`]: [bob],
        [`${plus(start, 22)}|0|0`]: [carol],
      });
    });

    it('named rows: any table, its rows and columns, shared without dates', async () => {
      const roster = await one<string>(
        alice,
        `select public.create_roster($1, 'Teams', 'CUSTOM', '{}'::smallint[], '{Team A, Team B}'::text[], $2::jsonb, $3::uuid[])`,
        [
          gid,
          JSON.stringify([
            { name: 'Leader', people: 1 },
            { name: 'Members', people: 2 },
          ]),
          [bob, carol, dave, erin],
        ],
      );
      await expect(
        rows(
          alice,
          `select public.create_roster($1, 'Bad', 'CUSTOM', '{}'::smallint[], '{A,a}'::text[], '[{"name":"X","people":1}]'::jsonb)`,
          [gid],
        ),
      ).rejects.toThrow(/same name/);
      const start = nextMonday();
      const sheet = await one<{ rows: Array<{ key: string; label: string; date: null }> }>(
        alice,
        'select public.get_roster_sheet($1, $2::date, $3::date)',
        [roster, start, plus(start, 30)],
      );
      expect(sheet.rows).toEqual([
        { key: '0', label: 'Team A', date: null },
        { key: '1', label: 'Team B', date: null },
      ]);
      const cells = await one<Record<string, string[]>>(
        alice,
        'select public.auto_fill_roster_sheet($1, $2::date, $3::date)',
        [roster, start, plus(start, 30)],
      );
      // Four people for six places: everybody once before anybody twice.
      const all = Object.values(cells).flat();
      expect(all).toHaveLength(6);
      expect(new Set(all)).toEqual(new Set([bob, carol, dave, erin]));
      // A swap: two people change places, then it is saved and shared.
      const swapped = { ...cells, '0|0|0': cells['1|0|0'], '1|0|0': cells['0|0|0'] };
      await rows(alice, 'select public.save_roster_sheet($1, $2::date, $3::date, $4::jsonb)', [
        roster,
        start,
        plus(start, 30),
        JSON.stringify(swapped),
      ]);
      await rows(alice, 'select public.share_roster_sheet($1, $2::date, true, true)', [
        roster,
        start,
      ]);
      await asAdmin(db);
      const card = (
        await db.query<{ body: string }>(
          `select m.body from public.messages m join public.conversations c on c.id = m.conversation_id
            where c.group_id = $1 and m.kind = 'CARD' and m.body like '%Teams%'`,
          [gid],
        )
      ).rows;
      const body = JSON.parse(card[0].body);
      expect(body.columns).toEqual(['', 'Leader', 'Members']);
      expect(body.rows.map((r: string[]) => r[0])).toEqual(['Team A', 'Team B']);
      const told = (
        await db.query<{ payload: { dates: string[]; places: string[] } }>(
          `select payload from public.notifications
            where type = 'roster_shared' and payload ->> 'roster' = 'Teams' and user_id = $1`,
          [swapped['0|0|0'][0]],
        )
      ).rows;
      expect(told[0].payload.dates).toEqual([]);
      expect(told[0].payload.places).toContain('Team A · Leader');
    });
  });
});
