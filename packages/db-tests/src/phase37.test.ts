import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};
const nextMonday = () => {
  const d = new Date();
  const dow = d.getUTCDay() === 0 ? 7 : d.getUTCDay();
  d.setUTCDate(d.getUTCDate() + (8 - dow));
  return d.toISOString().slice(0, 10);
};

type RequestType = {
  id: string;
  name: string;
  kind: string;
  makes_unavailable: boolean;
  approvers: Array<{ name: string }>;
};

describe('Phase 37: kinds of request with their approvers, weekly tables, granted rights', () => {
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
    it('a member cannot make a table until the admin grants it, and loses it when taken back', async () => {
      const make = (as: string) =>
        one<string>(
          as,
          `select public.create_roster($1, 'Kitchen duty', '{1,2,3}'::smallint[], $2::jsonb)`,
          [gid, JSON.stringify([{ name: 'Cook', people: 1 }])],
        );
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

  describe('weekly tables', () => {
    let roster: string;
    const week = nextMonday();

    it('the admin makes a table: days of the week as rows, named columns with how many people', async () => {
      roster = await one<string>(
        alice,
        `select public.create_roster($1, 'Cleaning', '{1,3,5}'::smallint[], $2::jsonb, $3::uuid[])`,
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
        rows(alice, `select public.create_roster($1, 'Bad', '{}'::smallint[], '[]'::jsonb)`, [gid]),
      ).rejects.toThrow(/at least one day/);
    });

    it('fills a week automatically: nobody twice a day, nobody away, everybody a fair turn', async () => {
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
        'select public.auto_fill_roster_week($1, $2::date)',
        [roster, week],
      );
      await rows(alice, 'select public.save_roster_week($1, $2::date, $3::jsonb)', [
        roster,
        week,
        JSON.stringify(cells),
      ]);
      expect(Object.keys(cells).sort()).toEqual(['1|0', '1|1', '3|0', '3|1', '5|0', '5|1']);
      for (const d of ['1', '3', '5']) {
        expect(cells[`${d}|0`][0]).not.toBe(cells[`${d}|1`][0]);
      }
      expect([cells['3|0'][0], cells['3|1'][0]]).not.toContain(erin);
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

    it('a saved week that is not shared is hidden from members; editing is checked', async () => {
      const seen = await one<{ status: string; cells: object; pool: string[] }>(
        carol,
        'select public.get_roster_week($1, $2::date)',
        [roster, week],
      );
      expect(seen.status).toBe('NEW');
      expect(seen.cells).toEqual({});
      // The app offers only the chosen people when filling by hand.
      expect(new Set(seen.pool)).toEqual(new Set([bob, carol, erin]));
      expect(
        await isForbidden(() =>
          rows(carol, `select public.save_roster_week($1, $2::date, '{}'::jsonb)`, [roster, week]),
        ),
      ).toBe(true);
      await expect(
        rows(alice, 'select public.save_roster_week($1, $2::date, $3::jsonb)', [
          roster,
          week,
          JSON.stringify({ '2|0': [bob] }),
        ]),
      ).rejects.toThrow(/not valid/);
      await expect(
        rows(alice, 'select public.save_roster_week($1, $2::date, $3::jsonb)', [
          roster,
          week,
          JSON.stringify({ '1|0': [bob, carol] }),
        ]),
      ).rejects.toThrow(/too many people/);
    });

    it('sharing posts the table in the chat, tells the people, and members can read it', async () => {
      await rows(alice, 'select public.share_roster_week($1, $2::date, true, true)', [
        roster,
        week,
      ]);
      const seen = await one<{ status: string; cells: Record<string, string[]> }>(
        carol,
        'select public.get_roster_week($1, $2::date)',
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
      expect(JSON.parse(card[0].body).columns).toEqual(['Day', 'Kitchen', 'Yard']);
      const told = (
        await db.query<{ user_id: string }>(
          `select user_id from public.notifications where type = 'roster_shared'`,
        )
      ).rows.map((r) => r.user_id);
      expect(new Set(told)).toEqual(new Set([bob, carol, erin]));
      const list = await rows<{ name: string; last_shared_week: Date; can_edit: boolean }>(
        carol,
        'select * from public.list_rosters($1)',
        [gid],
      );
      expect(list[0].name).toBe('Cleaning');
      expect(list[0].can_edit).toBe(false);
      expect(list[0].last_shared_week.toISOString().slice(0, 10)).toBe(week);
    });
  });
});
