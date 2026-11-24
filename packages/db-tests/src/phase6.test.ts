import type { PGlite } from '@electric-sql/pglite';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { asAnon, createTestDb, createUser } from './harness';
import {
  ALL_PERMISSIONS,
  addMember,
  call,
  firstValue,
  isForbidden,
  newGroup,
  setName,
} from './helpers';

interface Vector {
  name: string;
  rrule: string;
  start: string;
  endsOn: string | null;
  exDates: string[];
  from: string;
  to: string;
  expected: string[];
}

const vectors = JSON.parse(
  readFileSync(
    join(__dirname, '..', '..', '..', 'supabase', 'tests', 'routine_vectors.json'),
    'utf8',
  ),
) as { vectors: Vector[]; invalid: string[]; validExtra: string[] };

describe('Phase 6: duties, posts, shifts and routines', () => {
  let db: PGlite;
  let alice: string; // group admin
  let bob: string; // leader
  let carol: string; // plain member
  let erin: string; // outsider
  let gid: string;
  let seq = 0;
  const uniq = (p: string) => `${p} ${++seq}`;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);

  const dates = async (v: Pick<Vector, 'rrule' | 'start' | 'endsOn' | 'exDates' | 'from' | 'to'>) =>
    (
      await rows<{ d: string }>(
        alice,
        `select r::text as d from public.routine_dates($1, $2::date, $3::date, $4::date[], $5::date, $6::date) r`,
        [v.rrule, v.start, v.endsOn, v.exDates, v.from, v.to],
      )
    ).map((r) => r.d);

  async function duty(name = uniq('Duty'), start = '2026-12-01', end: string | null = null) {
    return firstValue<string>(
      db,
      alice,
      `select public.create_duty($1, $2, null, '#1B3168', $3::date, $4::date)`,
      [gid, name, start, end],
    );
  }
  async function post(
    dutyId: string,
    name = uniq('Post'),
    rrule = 'FREQ=DAILY',
    extra: Record<string, unknown> = {},
  ) {
    return firstValue<string>(
      db,
      alice,
      `select public.create_post($1, $2, null, null, $3, $4::date, $5::date, $6::date[], null)`,
      [dutyId, name, rrule, extra.startsOn ?? null, extra.endsOn ?? null, extra.exDates ?? []],
    );
  }
  async function shift(
    postId: string,
    name = uniq('Shift'),
    start = '08:00',
    end = '16:00',
    manpower = 2,
    override: string | null = null,
  ) {
    return firstValue<string>(
      db,
      alice,
      `select public.create_shift($1, $2, $3::time, $4::time, $5, $6)`,
      [postId, name, start, end, manpower, override],
    );
  }
  const slots = (as: string, from: string, to: string, dutyIds: string[] | null = null) =>
    rows<{
      d: string;
      s: string;
      e: string;
      duty_name: string;
      post_name: string;
      shift_name: string;
      manpower: number;
    }>(
      as,
      `select slot_date::text as d, to_char(starts_at at time zone 'UTC', 'YYYY-MM-DD HH24:MI') as s,
              to_char(ends_at at time zone 'UTC', 'YYYY-MM-DD HH24:MI') as e,
              duty_name, post_name, shift_name, manpower
         from public.active_slots($1, $2::uuid[], $3::date, $4::date)`,
      [gid, dutyIds, from, to],
    );

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    erin = await createUser(db, '250788000005');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [erin, 'Erin'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Station A');
    await addMember(db, alice, gid, bob, '+250788000002');
    await addMember(db, alice, gid, carol, '+250788000003');
  });

  afterAll(async () => {
    await db.close();
  });

  describe('routine engine against independent RFC 5545 expectations', () => {
    for (const v of vectors.vectors) {
      it(`${v.name}: ${v.rrule}`, async () => {
        expect(await dates(v)).toEqual(v.expected);
      });
    }

    it('produces the spec example: every Tuesday of every 3rd week from 1 Dec 2026', async () => {
      const v = vectors.vectors.find((x) => x.name === 'every Tuesday of every 3rd week')!;
      expect((await dates(v)).slice(0, 3)).toEqual(['2026-12-01', '2026-12-22', '2027-01-12']);
    });

    it('counts weeks from the first matching weekday on or after the start date', async () => {
      const v = vectors.vectors.find((x) => x.name === 'every 3rd week, start is not a Tuesday')!;
      expect((await dates(v)).slice(0, 2)).toEqual(['2026-12-08', '2026-12-29']);
    });

    for (const bad of vectors.invalid) {
      it(`rejects the unsupported or invalid rule ${JSON.stringify(bad)}`, async () => {
        await expect(rows(alice, 'select public.validate_rrule($1)', [bad])).rejects.toThrow(
          /routine/,
        );
      });
    }

    for (const ok of vectors.validExtra) {
      it(`accepts ${ok}`, async () => {
        expect(await firstValue<boolean>(db, alice, 'select public.validate_rrule($1)', [ok])).toBe(
          true,
        );
      });
    }

    it('accepts lower case and surrounding spaces', async () => {
      expect(
        await firstValue<boolean>(db, alice, 'select public.validate_rrule($1)', [
          '  freq=weekly;byday=mo  ',
        ]),
      ).toBe(true);
    });

    it('lists the next 10 dates of a routine (the editor preview)', async () => {
      const next = (
        await rows<{ d: string }>(
          alice,
          `select r::text as d from public.routine_next_dates('FREQ=WEEKLY;INTERVAL=3;BYDAY=TU', '2026-12-01', null, '{}', '2026-12-01', 10) r`,
        )
      ).map((r) => r.d);
      expect(next).toHaveLength(10);
      expect(next.slice(0, 3)).toEqual(['2026-12-01', '2026-12-22', '2027-01-12']);
    });

    it('stops the preview at the end date and refuses silly sizes', async () => {
      const next = await rows(
        alice,
        `select * from public.routine_next_dates('FREQ=DAILY', '2026-12-01', '2026-12-03', '{}', '2026-12-01', 10)`,
      );
      expect(next).toHaveLength(3);
      await expect(
        rows(
          alice,
          `select * from public.routine_next_dates('FREQ=DAILY', '2026-12-01', null, '{}', '2026-12-01', 500)`,
        ),
      ).rejects.toThrow(/1 to 100/);
      await expect(
        rows(
          alice,
          `select * from public.routine_dates('FREQ=DAILY', '2026-01-01', null, '{}', '2026-01-01', '2030-01-01')`,
        ),
      ).rejects.toThrow(/too long/);
    });
  });

  describe('acceptance 1: Station Security with Main Gate and a night Patrol', () => {
    it('lets the admin create the duty, posts, shifts and a routine', async () => {
      const d = await duty('Station Security', '2026-12-01');
      const gate = await post(d, 'Main Gate');
      await shift(gate, 'Shift 1', '06:00', '14:00', 3);
      await shift(gate, 'Shift 2', '14:00', '22:00', 3);
      await shift(gate, 'Shift 3', '22:00', '06:00', 2);
      const patrol = await post(d, 'Patrol', 'FREQ=WEEKLY;INTERVAL=3;BYDAY=TU', {
        startsOn: '2026-12-01',
      });
      await shift(patrol, 'Night', '22:00', '06:00', 4);

      const tree = await firstValue<
        Array<{ name: string; posts: Array<{ name: string; shifts: unknown[] }> }>
      >(
        db,
        carol, // any member can read
        'select public.get_duty_tree($1)',
        [gid],
      );
      const security = tree.find((t) => t.name === 'Station Security')!;
      expect(security.posts.map((p) => [p.name, p.shifts.length])).toEqual([
        ['Main Gate', 3],
        ['Patrol', 1],
      ]);
    });

    it('stores a 22:00-06:00 shift as crossing midnight and shows it as HH:MM', async () => {
      const tree = await firstValue<
        Array<{
          name: string;
          posts: Array<{ name: string; shifts: Array<Record<string, unknown>> }>;
        }>
      >(db, alice, 'select public.get_duty_tree($1)', [gid]);
      const night = tree
        .find((t) => t.name === 'Station Security')!
        .posts.find((p) => p.name === 'Patrol')!.shifts[0];
      expect(night).toMatchObject({
        start_time: '22:00',
        end_time: '06:00',
        crosses_midnight: true,
        manpower: 4,
      });
      const day = tree
        .find((t) => t.name === 'Station Security')!
        .posts.find((p) => p.name === 'Main Gate')!.shifts[0];
      expect(day).toMatchObject({
        start_time: '06:00',
        end_time: '14:00',
        crosses_midnight: false,
      });
    });

    it('generates the slots with the right dates, manpower and a night shift ending next day', async () => {
      const day1 = (await slots(alice, '2026-12-01', '2026-12-01')).filter(
        (s) => s.duty_name === 'Station Security',
      );
      expect(day1.map((s) => [s.post_name, s.shift_name, s.manpower])).toEqual([
        ['Main Gate', 'Shift 1', 3],
        ['Main Gate', 'Shift 2', 3],
        ['Main Gate', 'Shift 3', 2],
        ['Patrol', 'Night', 4],
      ]);
      // Patrol runs on 1 Dec (week 0), not on 8 Dec or 15 Dec, and again on 22 Dec.
      const patrolDays = (await slots(alice, '2026-12-01', '2026-12-31'))
        .filter((s) => s.post_name === 'Patrol')
        .map((s) => s.d);
      expect(patrolDays).toEqual(['2026-12-01', '2026-12-22']);
    });

    it('converts group-time shifts to UTC and lets a night shift end on the next day', async () => {
      // Africa/Kigali is UTC+2: Shift 3 on 1 Dec is 22:00 -> 06:00 local = 20:00 -> 04:00 UTC.
      const s3 = (await slots(alice, '2026-12-01', '2026-12-01')).find(
        (s) => s.shift_name === 'Shift 3',
      )!;
      expect(s3).toMatchObject({ s: '2026-12-01 20:00', e: '2026-12-02 04:00' });
      const s1 = (await slots(alice, '2026-12-01', '2026-12-01')).find(
        (s) => s.shift_name === 'Shift 1',
      )!;
      expect(s1).toMatchObject({ s: '2026-12-01 04:00', e: '2026-12-01 12:00' });
    });
  });

  describe('time zones and daylight saving', () => {
    it('keeps the local clock time across a clock change', async () => {
      const g = await newGroup(db, alice, 'Paris group');
      await rows(alice, `select public.update_group($1, null, null, 'Europe/Paris')`, [g]);
      const d = await firstValue<string>(
        db,
        alice,
        `select public.create_duty($1, 'Night', null, '#1B3168', '2027-03-20')`,
        [g],
      );
      const p = await firstValue<string>(
        db,
        alice,
        `select public.create_post($1, 'Gate', null, null, 'FREQ=DAILY')`,
        [d],
      );
      await firstValue(db, alice, `select public.create_shift($1, 'Late', '22:00', '06:00', 2)`, [
        p,
      ]);
      const out = await rows<{ d: string; s: string; e: string }>(
        alice,
        `select slot_date::text as d, to_char(starts_at at time zone 'UTC', 'YYYY-MM-DD HH24:MI') as s,
                to_char(ends_at at time zone 'UTC', 'YYYY-MM-DD HH24:MI') as e
           from public.active_slots($1, null, '2027-03-27', '2027-03-29')`,
        [g],
      );
      // Paris is UTC+1 until 28 March 2027 02:00, then UTC+2; the first night shift ends after the change.
      expect(out).toEqual([
        { d: '2027-03-27', s: '2027-03-27 21:00', e: '2027-03-28 04:00' },
        { d: '2027-03-28', s: '2027-03-28 20:00', e: '2027-03-29 04:00' },
        { d: '2027-03-29', s: '2027-03-29 20:00', e: '2027-03-30 04:00' },
      ]);
    });
  });

  describe('acceptance 3: disabled duties and posts, and date limits', () => {
    it('leaves disabled duties and posts out of the active slots', async () => {
      const g = await newGroup(db, alice, 'Disable group');
      const d1 = await firstValue<string>(
        db,
        alice,
        `select public.create_duty($1, 'Active duty', null, '#1B3168', '2026-12-01')`,
        [g],
      );
      const d2 = await firstValue<string>(
        db,
        alice,
        `select public.create_duty($1, 'Paused duty', null, '#1B3168', '2026-12-01')`,
        [g],
      );
      const p1 = await firstValue<string>(
        db,
        alice,
        `select public.create_post($1, 'On', null, null, 'FREQ=DAILY')`,
        [d1],
      );
      const p2 = await firstValue<string>(
        db,
        alice,
        `select public.create_post($1, 'Off', null, null, 'FREQ=DAILY')`,
        [d1],
      );
      const p3 = await firstValue<string>(
        db,
        alice,
        `select public.create_post($1, 'Any', null, null, 'FREQ=DAILY')`,
        [d2],
      );
      for (const p of [p1, p2, p3]) {
        await firstValue(db, alice, `select public.create_shift($1, 'S', '08:00', '16:00', 1)`, [
          p,
        ]);
      }
      const active = async () =>
        (
          await rows<{ post_name: string }>(
            alice,
            `select post_name from public.active_slots($1, null, '2026-12-01', '2026-12-01')`,
            [g],
          )
        )
          .map((r) => r.post_name)
          .sort();

      expect(await active()).toEqual(['Any', 'Off', 'On']);
      await rows(alice, 'select public.set_post_enabled($1, false)', [p2]);
      expect(await active()).toEqual(['Any', 'On']);
      await rows(alice, 'select public.set_duty_enabled($1, false)', [d2]);
      expect(await active()).toEqual(['On']);
      // Nothing is deleted: re-enabling brings them back.
      await rows(alice, 'select public.set_duty_enabled($1, true)', [d2]);
      await rows(alice, 'select public.set_post_enabled($1, true)', [p2]);
      expect(await active()).toEqual(['Any', 'Off', 'On']);
    });

    it('respects the duty and post date ranges, skipped dates and shift routine overrides', async () => {
      const g = await newGroup(db, alice, 'Range group');
      const d = await firstValue<string>(
        db,
        alice,
        `select public.create_duty($1, 'Ranged', null, '#1B3168', '2026-12-03', '2026-12-08')`,
        [g],
      );
      const p = await firstValue<string>(
        db,
        alice,
        `select public.create_post($1, 'Gate', null, null, 'FREQ=DAILY', '2026-12-01', null, '{2026-12-05}'::date[], null)`,
        [d],
      );
      await firstValue(
        db,
        alice,
        `select public.create_shift($1, 'Every day', '08:00', '16:00', 1)`,
        [p],
      );
      await firstValue(
        db,
        alice,
        `select public.create_shift($1, 'Mondays only', '16:00', '20:00', 1, 'FREQ=WEEKLY;BYDAY=MO')`,
        [p],
      );
      const out = await rows<{ d: string; shift_name: string }>(
        alice,
        `select slot_date::text as d, shift_name from public.active_slots($1, null, '2026-12-01', '2026-12-15')`,
        [g],
      );
      expect(out.filter((o) => o.shift_name === 'Every day').map((o) => o.d)).toEqual([
        '2026-12-03',
        '2026-12-04',
        '2026-12-06',
        '2026-12-07',
        '2026-12-08', // 5 Dec skipped, ends 8 Dec
      ]);
      expect(out.filter((o) => o.shift_name === 'Mondays only').map((o) => o.d)).toEqual([
        '2026-12-07',
      ]);
    });

    it('can limit the slots to chosen duties and refuses ranges over 62 days', async () => {
      const g = await newGroup(db, alice, 'Choose group');
      const a = await firstValue<string>(
        db,
        alice,
        `select public.create_duty($1, 'A', null, '#1B3168', '2026-12-01')`,
        [g],
      );
      const b = await firstValue<string>(
        db,
        alice,
        `select public.create_duty($1, 'B', null, '#1B3168', '2026-12-01')`,
        [g],
      );
      for (const dd of [a, b]) {
        const p = await firstValue<string>(
          db,
          alice,
          `select public.create_post($1, 'P', null, null, 'FREQ=DAILY')`,
          [dd],
        );
        await firstValue(db, alice, `select public.create_shift($1, 'S', '08:00', '16:00', 1)`, [
          p,
        ]);
      }
      const only = await rows<{ duty_name: string }>(
        alice,
        `select duty_name from public.active_slots($1, $2::uuid[], '2026-12-01', '2026-12-01')`,
        [g, [b]],
      );
      expect(only.map((o) => o.duty_name)).toEqual(['B']);
      await expect(
        rows(alice, `select * from public.active_slots($1, null, '2026-12-01', '2027-03-01')`, [g]),
      ).rejects.toThrow(/at most 62 days/);
    });
  });

  describe('who may change duties (permission matrix)', () => {
    const duties: {
      name: string;
      run: (as: string, ids: { d: string; p: string; s: string }) => Promise<unknown>;
    }[] = [
      {
        name: 'create_duty',
        run: (as) => rows(as, `select public.create_duty($1, $2)`, [gid, uniq('Matrix')]),
      },
      {
        name: 'update_duty',
        run: (as, i) =>
          rows(as, `select public.update_duty($1, $2, null, '#1B3168', '2026-12-01', null)`, [
            i.d,
            uniq('Renamed'),
          ]),
      },
      {
        name: 'set_duty_enabled',
        run: (as, i) => rows(as, 'select public.set_duty_enabled($1, true)', [i.d]),
      },
      {
        name: 'create_post',
        run: (as, i) => rows(as, `select public.create_post($1, $2)`, [i.d, uniq('Matrix post')]),
      },
      {
        name: 'update_post',
        run: (as, i) =>
          rows(
            as,
            `select public.update_post($1, $2, null, null, 'FREQ=DAILY', '2026-12-01', null, '{}', null)`,
            [i.p, uniq('Renamed post')],
          ),
      },
      {
        name: 'set_post_enabled',
        run: (as, i) => rows(as, 'select public.set_post_enabled($1, true)', [i.p]),
      },
      {
        name: 'create_shift',
        run: (as, i) =>
          rows(as, `select public.create_shift($1, $2, '08:00', '09:00', 1)`, [
            i.p,
            uniq('Matrix shift'),
          ]),
      },
      {
        name: 'update_shift',
        run: (as, i) =>
          rows(as, `select public.update_shift($1, $2, '08:00', '10:00', 2, null)`, [
            i.s,
            uniq('Renamed shift'),
          ]),
      },
      {
        name: 'set_shift_manpower',
        run: (as, i) => rows(as, 'select public.set_shift_manpower($1, 3)', [i.s]),
      },
    ];
    let ids: { d: string; p: string; s: string };

    beforeAll(async () => {
      const d = await duty(uniq('Matrix duty'));
      const p = await post(d, uniq('Matrix'));
      const s = await shift(p);
      ids = { d, p, s };
    });

    for (const permission of ALL_PERMISSIONS) {
      it(`a leader with only ${permission} can change duties only with MANAGE_DUTIES`, async () => {
        const role = await firstValue<string>(
          db,
          alice,
          'select public.create_role($1, $2, 5, $3::text[])',
          [gid, uniq('R'), [permission]],
        );
        await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, bob, role]);
        for (const action of duties) {
          const forbidden = await isForbidden(() => action.run(bob, ids));
          expect({ action: action.name, forbidden }).toEqual({
            action: action.name,
            forbidden: permission !== 'MANAGE_DUTIES',
          });
        }
        await rows(alice, 'select public.assign_role($1, $2, null)', [gid, bob]);
      });
    }

    it('forbids plain members, outsiders and signed-out users', async () => {
      for (const who of [carol, erin]) {
        for (const action of duties) {
          expect({
            who,
            action: action.name,
            forbidden: await isForbidden(() => action.run(who, ids)),
          }).toEqual({
            who,
            action: action.name,
            forbidden: true,
          });
        }
      }
      await asAnon(db);
      await expect(db.query(`select public.create_duty($1, 'x')`, [gid])).rejects.toThrow(
        /permission denied/,
      );
    });

    it('lets the admin do everything', async () => {
      for (const action of duties) {
        expect({
          action: action.name,
          forbidden: await isForbidden(() => action.run(alice, ids)),
        }).toEqual({
          action: action.name,
          forbidden: false,
        });
      }
    });
  });

  describe('visibility (V-1) and direct access', () => {
    it('lets members read the duty tree and preview, but not outsiders or removed members', async () => {
      const d = await duty(uniq('Visible'));
      const p = await post(d, 'Gate', 'FREQ=DAILY');
      expect(
        await firstValue<unknown[]>(db, carol, 'select public.get_duty_tree($1)', [gid]),
      ).not.toHaveLength(0);
      expect(await rows(carol, 'select * from public.post_preview($1, 3)', [p])).toHaveLength(3);
      await expect(rows(erin, 'select public.get_duty_tree($1)', [gid])).rejects.toThrow(
        /forbidden/,
      );
      await expect(rows(erin, 'select * from public.post_preview($1, 3)', [p])).rejects.toThrow(
        /forbidden/,
      );
      expect(await rows(erin, 'select * from public.duties')).toHaveLength(0);
      expect(await rows(erin, 'select * from public.posts')).toHaveLength(0);
      expect(await rows(erin, 'select * from public.shifts')).toHaveLength(0);

      const frank = await createUser(db, '250788000006');
      await setName(db, frank, 'Frank');
      await addMember(db, alice, gid, frank, '+250788000006');
      expect(await rows(frank, 'select * from public.duties')).not.toHaveLength(0);
      await rows(alice, 'select public.remove_member($1, $2)', [gid, frank]);
      expect(await rows(frank, 'select * from public.duties')).toHaveLength(0);
      await expect(rows(frank, 'select public.get_duty_tree($1)', [gid])).rejects.toThrow(
        /forbidden/,
      );
    });

    it('lets only people who schedule or manage duties read the active slots', async () => {
      await expect(slots(carol, '2026-12-01', '2026-12-02')).rejects.toThrow(/forbidden/);
      await expect(slots(erin, '2026-12-01', '2026-12-02')).rejects.toThrow(/forbidden/);
      const role = await firstValue<string>(
        db,
        alice,
        'select public.create_role($1, $2, 5, $3::text[])',
        [gid, uniq('Sched'), ['SCHEDULE']],
      );
      await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, bob, role]);
      expect((await slots(bob, '2026-12-01', '2026-12-01')).length).toBeGreaterThan(0);
      await rows(alice, 'select public.assign_role($1, $2, null)', [gid, bob]);
    });

    it('does not allow writing the tables directly', async () => {
      await expect(
        rows(
          alice,
          `insert into public.duties (group_id, name, start_date) values ($1, 'x', '2026-12-01')`,
          [gid],
        ),
      ).rejects.toThrow(/permission denied/);
      await expect(rows(alice, 'delete from public.shifts')).rejects.toThrow(/permission denied/);
      await expect(rows(alice, 'update public.posts set enabled = false')).rejects.toThrow(
        /permission denied/,
      );
    });
  });

  describe('validation', () => {
    it('keeps names unique within their parent (case-insensitive)', async () => {
      const d = await duty('Unique duty');
      await expect(
        rows(alice, `select public.create_duty($1, ' unique DUTY ')`, [gid]),
      ).rejects.toThrow(/already exists/);
      const p = await post(d, 'Gate');
      await expect(rows(alice, `select public.create_post($1, 'gate')`, [d])).rejects.toThrow(
        /already exists/,
      );
      await shift(p, 'Day');
      await expect(
        rows(alice, `select public.create_shift($1, 'DAY', '09:00', '10:00', 1)`, [p]),
      ).rejects.toThrow(/already exists/);
      // The same name is fine in a different parent.
      await post(await duty('Another duty'), 'Gate');
    });

    it('rejects bad colours, dates, manpower and equal start and end times', async () => {
      await expect(
        rows(alice, `select public.create_duty($1, 'Bad colour', null, 'blue')`, [gid]),
      ).rejects.toThrow(/colour/);
      await expect(
        rows(
          alice,
          `select public.create_duty($1, 'Bad dates', null, '#1B3168', '2026-12-10', '2026-12-01')`,
          [gid],
        ),
      ).rejects.toThrow(/end date/);
      await expect(rows(alice, `select public.create_duty($1, '   ')`, [gid])).rejects.toThrow(
        /1 to 60/,
      );
      const p = await post(await duty(), 'Gate');
      await expect(
        rows(alice, `select public.create_shift($1, 'Zero', '08:00', '16:00', 0)`, [p]),
      ).rejects.toThrow(/manpower/);
      await expect(
        rows(alice, `select public.create_shift($1, 'Huge', '08:00', '16:00', 501)`, [p]),
      ).rejects.toThrow(/manpower/);
      await expect(
        rows(alice, `select public.create_shift($1, 'Same', '08:00', '08:00', 1)`, [p]),
      ).rejects.toThrow(/different start and end/);
      await expect(
        rows(alice, `select public.create_post($1, 'Bad', null, null, 'FREQ=YEARLY')`, [
          await duty(),
        ]),
      ).rejects.toThrow(/frequency/);
      await expect(
        rows(
          alice,
          `select public.create_shift($1, 'Bad rule', '08:00', '16:00', 1, 'FREQ=DAILY;COUNT=2')`,
          [p],
        ),
      ).rejects.toThrow(/routine/);
    });

    it('raises and lowers manpower any time', async () => {
      const s = await shift(await post(await duty(), 'Gate'), 'Day', '08:00', '16:00', 2);
      await rows(alice, 'select public.set_shift_manpower($1, 5)', [s]);
      await rows(alice, 'select public.set_shift_manpower($1, 1)', [s]);
      const [row] = await rows<{ manpower: number }>(
        alice,
        'select manpower from public.shifts where id = $1',
        [s],
      );
      expect(row.manpower).toBe(1);
      await expect(rows(alice, 'select public.set_shift_manpower($1, 0)', [s])).rejects.toThrow(
        /manpower/,
      );
    });

    it('restricts a post to selected members and qualification tags, and cleans them', async () => {
      const d = await duty();
      const p = await firstValue<string>(
        db,
        alice,
        `select public.create_post($1, 'Armed gate', null, null, 'FREQ=DAILY', null, null, '{}', $2::jsonb)`,
        [
          d,
          JSON.stringify({ memberIds: [bob, bob, carol], tags: [' Armed', 'Driver', 'Armed', ''] }),
        ],
      );
      const [row] = await rows<{ restriction: { memberIds: string[]; tags: string[] } }>(
        alice,
        'select restriction from public.posts where id = $1',
        [p],
      );
      expect(row.restriction.memberIds.sort()).toEqual([bob, carol].sort());
      expect(row.restriction.tags).toEqual(['Armed', 'Driver']);
      await expect(
        rows(
          alice,
          `select public.create_post($1, 'Bad', null, null, 'FREQ=DAILY', null, null, '{}', $2::jsonb)`,
          [d, JSON.stringify({ memberIds: [erin], tags: [] })],
        ),
      ).rejects.toThrow(/not a member/);
    });

    it('updates duties, posts and shifts and keeps skipped dates sorted without duplicates', async () => {
      const d = await duty('To update');
      const p = await post(d, 'Gate');
      const s = await shift(p, 'Day');
      await rows(
        alice,
        `select public.update_duty($1, 'Updated', 'Notes', '#AA0000', '2026-12-02', '2027-01-01')`,
        [d],
      );
      await rows(
        alice,
        `select public.update_post($1, 'Gate 2', 'Main', 'North', 'FREQ=WEEKLY;BYDAY=MO', '2026-12-07', null, '{2026-12-25,2026-12-24,2026-12-25}', null)`,
        [p],
      );
      await rows(alice, `select public.update_shift($1, 'Day 2', '07:30', '15:30', 4, null)`, [s]);
      const [duty_] = await rows(alice, 'select * from public.duties where id = $1', [d]);
      const [post_] = await rows<{ ex_dates: string[] }>(
        alice,
        `select name, location, rrule, ex_dates::text[] as ex_dates from public.posts where id = $1`,
        [p],
      );
      expect(duty_).toMatchObject({ name: 'Updated', description: 'Notes', color: '#AA0000' });
      expect(post_).toMatchObject({
        name: 'Gate 2',
        location: 'North',
        rrule: 'FREQ=WEEKLY;BYDAY=MO',
      });
      expect(post_.ex_dates).toEqual(['2026-12-24', '2026-12-25']);
    });

    it('deletes shifts, posts and duties together with what they contain', async () => {
      const d = await duty('To delete');
      const p = await post(d, 'Gate');
      const s = await shift(p, 'Day');
      await rows(alice, 'select public.delete_shift($1)', [s]);
      expect(await rows(alice, 'select * from public.shifts where id = $1', [s])).toHaveLength(0);
      const s2 = await shift(p, 'Day 2');
      await rows(alice, 'select public.delete_post($1)', [p]);
      expect(await rows(alice, 'select * from public.shifts where id = $1', [s2])).toHaveLength(0);
      await rows(alice, 'select public.delete_duty($1)', [d]);
      expect(await rows(alice, 'select * from public.duties where id = $1', [d])).toHaveLength(0);
    });

    it('answers unknown ids with forbidden rather than revealing anything', async () => {
      const unknown = '00000000-0000-0000-0000-000000000000';
      await expect(
        rows(alice, 'select public.set_duty_enabled($1, false)', [unknown]),
      ).rejects.toThrow(/forbidden/);
      await expect(rows(alice, 'select public.delete_post($1)', [unknown])).rejects.toThrow(
        /forbidden/,
      );
      await expect(
        rows(alice, 'select public.set_shift_manpower($1, 2)', [unknown]),
      ).rejects.toThrow(/forbidden/);
    });
  });

  describe('audit', () => {
    it('records every change for the group admin', async () => {
      const actions = (
        await rows<{ action: string }>(
          alice,
          'select action from public.audit_log where group_id = $1',
          [gid],
        )
      ).map((a) => a.action);
      for (const a of [
        'duty.created',
        'post.created',
        'shift.created',
        'duty.updated',
        'post.updated',
        'shift.updated',
        'shift.manpower_changed',
      ]) {
        expect(actions).toContain(a);
      }
      expect(
        await rows(carol, 'select * from public.audit_log where group_id = $1', [gid]),
      ).toHaveLength(0);
    });
  });
});
