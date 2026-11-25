import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

interface Slot {
  id: string;
  duty_name: string;
  post_name: string;
  shift_name: string;
  date: string;
  unit: number;
  starts_at: string;
  ends_at: string;
  start_local: string;
  end_local: string;
  locked: boolean;
  needs_replacement: boolean;
  user_id: string | null;
  user_name: string | null;
  source: string | null;
}
interface Board {
  id: string;
  status: string;
  revision: number;
  locked_by_name: string | null;
  locked_by_me: boolean;
  slots: Slot[];
}
interface Applied {
  applied: boolean;
  changed?: number;
  problems: Array<{ slot: string; user: string; problems: Array<{ code: string }> }>;
  inverse: Array<Record<string, unknown>>;
}

describe('Phase 8: schedule board and manual scheduling', () => {
  let db: PGlite;
  let alice: string; // group admin
  let bob: string; // scheduler (leader with SCHEDULE)
  let carol: string; // member
  let dave: string; // member
  let erin: string; // outsider
  let hank: string; // pristine members used by the undo/redo tests
  let ivy: string;
  let gina: string; // member of two groups
  let gid: string;
  let dutyId: string;
  let seq = 0;
  const uniq = (p: string) => `${p} ${++seq}`;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);

  const newSchedule = (
    as = alice,
    period = 'WEEKLY',
    start = '2026-12-01',
    duties: string[] | null = null,
    group = gid,
  ) =>
    one<string>(as, 'select public.create_schedule($1, $2, $3::uuid[], $4, $5::date)', [
      group,
      uniq('Schedule'),
      duties ?? [dutyId],
      period,
      start,
    ]);
  const board = (as: string, id: string) => one<Board>(as, 'select public.get_schedule($1)', [id]);
  const apply = (as: string, id: string, ops: unknown[], reason: string | null = null) =>
    one<Applied>(as, 'select public.apply_assignments($1, $2::jsonb, $3)', [
      id,
      JSON.stringify(ops),
      reason,
    ]);
  const slotOf = (b: Board, shift: string, date: string, post = 'Main Gate', unit = 1) =>
    b.slots.find(
      (s) => s.shift_name === shift && s.date === date && s.post_name === post && s.unit === unit,
    )!;
  const state = async (id: string) =>
    (await board(alice, id)).slots
      .map((s) => `${s.id}:${s.user_id ?? '-'}:${s.locked ? 'L' : ''}`)
      .sort();
  const candidates = (as: string, slot: string) =>
    rows<{
      user_id: string;
      display_name: string;
      state: string;
      problems: Array<Record<string, unknown>>;
    }>(as, 'select * from public.get_slot_candidates($1)', [slot]);

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    dave = await createUser(db, '250788000004');
    erin = await createUser(db, '250788000005');
    hank = await createUser(db, '250788000007');
    ivy = await createUser(db, '250788000008');
    gina = await createUser(db, '250788000009');
    for (const [id, name] of [
      [hank, 'Hank'],
      [ivy, 'Ivy'],
      [gina, 'Gina'],
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [dave, 'Dave'],
      [erin, 'Erin'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Station A');
    await addMember(db, alice, gid, bob, '+250788000002');
    await addMember(db, alice, gid, carol, '+250788000003');
    await addMember(db, alice, gid, dave, '+250788000004');
    await addMember(db, alice, gid, hank, '+250788000007');
    await addMember(db, alice, gid, ivy, '+250788000008');
    await addMember(db, alice, gid, gina, '+250788000009');
    const role = await one<string>(
      alice,
      `select public.create_role($1, 'Scheduler', 3, array['SCHEDULE'])`,
      [gid],
    );
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, bob, role]);

    dutyId = await one<string>(
      alice,
      `select public.create_duty($1, 'Station Security', null, '#1B3168', '2026-12-01')`,
      [gid],
    );
    const gate = await one<string>(
      alice,
      `select public.create_post($1, 'Main Gate', null, null, 'FREQ=DAILY')`,
      [dutyId],
    );
    await one(alice, `select public.create_shift($1, 'Shift 1', '06:00', '14:00', 3)`, [gate]);
    await one(alice, `select public.create_shift($1, 'Shift 2', '14:00', '22:00', 3)`, [gate]);
    await one(alice, `select public.create_shift($1, 'Shift 3', '22:00', '06:00', 2)`, [gate]);
    const patrol = await one<string>(
      alice,
      `select public.create_post($1, 'Patrol', null, null, 'FREQ=WEEKLY;INTERVAL=3;BYDAY=TU', '2026-12-01')`,
      [dutyId],
    );
    await one(alice, `select public.create_shift($1, 'Night', '22:00', '06:00', 4)`, [patrol]);
  });

  afterAll(async () => {
    await db.close();
  });

  describe('acceptance 1: slots follow the posts, shifts, manpower and routines', () => {
    it('a weekly schedule has exactly the implied slots', async () => {
      const id = await newSchedule();
      const b = await board(alice, id);
      // Main Gate every day: (3 + 3 + 2) x 7 days = 56; Patrol on Tuesday 1 Dec only: 4.
      expect(b.slots).toHaveLength(60);
      expect(b.slots.filter((s) => s.post_name === 'Patrol')).toHaveLength(4);
      expect(
        b.slots.filter((s) => s.post_name === 'Patrol').every((s) => s.date === '2026-12-01'),
      ).toBe(true);
      for (const date of ['2026-12-01', '2026-12-04', '2026-12-07']) {
        const gate = b.slots.filter((s) => s.post_name === 'Main Gate' && s.date === date);
        expect(gate.filter((s) => s.shift_name === 'Shift 1')).toHaveLength(3);
        expect(gate.filter((s) => s.shift_name === 'Shift 2')).toHaveLength(3);
        expect(gate.filter((s) => s.shift_name === 'Shift 3')).toHaveLength(2);
      }
      expect(b.slots.every((s) => s.user_id === null)).toBe(true);
      expect(b.status).toBe('DRAFT');
    });

    it('a daily schedule covers one day, and the night shift ends next day (UTC)', async () => {
      const id = await newSchedule(alice, 'DAILY');
      const b = await board(alice, id);
      expect(b.slots).toHaveLength(12);
      const night = slotOf(b, 'Shift 3', '2026-12-01');
      // Africa/Kigali is UTC+2: 22:00-06:00 local = 20:00-04:00 UTC next day.
      expect(night.starts_at).toBe('2026-12-01T20:00:00+00:00');
      expect(night.ends_at).toBe('2026-12-02T04:00:00+00:00');
      expect([night.start_local, night.end_local]).toEqual(['22:00', '06:00']);
    });

    it('the third week of a 3-weekly routine has the Patrol again (22 Dec)', async () => {
      const id = await newSchedule(alice, 'WEEKLY', '2026-12-21');
      const b = await board(alice, id);
      expect(b.slots.filter((s) => s.post_name === 'Patrol').map((s) => s.date)).toEqual(
        Array(4).fill('2026-12-22'),
      );
    });

    it('keeps template names when a duty is renamed or deleted later', async () => {
      const d = await one<string>(
        alice,
        `select public.create_duty($1, 'Temporary', null, '#1B3168', '2026-12-01')`,
        [gid],
      );
      const p = await one<string>(
        alice,
        `select public.create_post($1, 'Roof', null, null, 'FREQ=DAILY')`,
        [d],
      );
      await one(alice, `select public.create_shift($1, 'Look-out', '08:00', '12:00', 1)`, [p]);
      const id = await newSchedule(alice, 'DAILY', '2026-12-01', [d]);
      await rows(alice, 'select public.delete_duty($1)', [d]);
      const b = await board(alice, id);
      expect(b.slots).toHaveLength(1);
      expect(b.slots[0]).toMatchObject({
        duty_name: 'Temporary',
        post_name: 'Roof',
        shift_name: 'Look-out',
      });
    });

    it('rejects bad input', async () => {
      await expect(newSchedule(alice, 'MONTHLY')).rejects.toThrow(/DAILY or WEEKLY/);
      await expect(
        rows(alice, `select public.create_schedule($1, '  ', $2::uuid[], 'DAILY', '2026-12-01')`, [
          gid,
          [dutyId],
        ]),
      ).rejects.toThrow(/1 to 80/);
      await expect(
        rows(alice, `select public.create_schedule($1, 'x', '{}'::uuid[], 'DAILY', '2026-12-01')`, [
          gid,
        ]),
      ).rejects.toThrow(/at least one duty/);
      await expect(
        rows(
          alice,
          `select public.create_schedule($1, 'x', array['00000000-0000-0000-0000-000000000000']::uuid[], 'DAILY', '2026-12-01')`,
          [gid],
        ),
      ).rejects.toThrow(/unknown duty/);
    });
  });

  describe('who may do what (permissions)', () => {
    let sid: string;
    beforeAll(async () => {
      sid = await newSchedule();
    });
    const actions: { name: string; run: (as: string) => Promise<unknown> }[] = [
      {
        name: 'create_schedule',
        run: (as) =>
          rows(as, 'select public.create_schedule($1, $2, $3::uuid[], $4, $5::date)', [
            gid,
            uniq('X'),
            [dutyId],
            'DAILY',
            '2026-12-01',
          ]),
      },
      { name: 'get_schedule', run: (as) => rows(as, 'select public.get_schedule($1)', [sid]) },
      {
        name: 'apply_assignments',
        run: (as) => rows(as, `select public.apply_assignments($1, '[]'::jsonb)`, [sid]),
      },
      {
        name: 'acquire_schedule_lock',
        run: (as) => rows(as, 'select public.acquire_schedule_lock($1)', [sid]),
      },
      {
        name: 'delete_schedule',
        run: (as) => rows(as, 'select public.delete_schedule($1)', [sid]),
      },
    ];

    it('plain members and outsiders cannot create, read drafts or edit', async () => {
      for (const who of [carol, dave, erin]) {
        for (const a of actions) {
          expect({ who, a: a.name, forbidden: await isForbidden(() => a.run(who)) }).toEqual({
            who,
            a: a.name,
            forbidden: true,
          });
        }
      }
      const b = await board(alice, sid);
      await expect(candidates(carol, b.slots[0].id)).rejects.toThrow(/forbidden/);
      await expect(candidates(erin, b.slots[0].id)).rejects.toThrow(/forbidden/);
    });

    it('a leader with SCHEDULE works, a leader without it does not', async () => {
      expect(await isForbidden(() => actions[0].run(bob))).toBe(false);
      expect(await isForbidden(() => actions[1].run(bob))).toBe(false);
      const role = await one<string>(
        alice,
        `select public.create_role($1, $2, 4, array['MANAGE_DUTIES','VIEW_STATS'])`,
        [gid, uniq('NoSched')],
      );
      await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, dave, role]);
      for (const a of actions) {
        expect({ a: a.name, forbidden: await isForbidden(() => a.run(dave)) }).toEqual({
          a: a.name,
          forbidden: true,
        });
      }
      await rows(alice, 'select public.assign_role($1, $2, null)', [gid, dave]);
    });

    it('drafts are hidden from members in lists and tables (V-1)', async () => {
      expect((await rows(carol, 'select * from public.list_schedules($1)', [gid])).length).toBe(0);
      expect(await rows(carol, 'select * from public.schedules')).toHaveLength(0);
      expect(await rows(carol, 'select * from public.schedule_slots')).toHaveLength(0);
      expect(await rows(carol, 'select * from public.assignments')).toHaveLength(0);
      expect(
        (await rows(alice, 'select * from public.list_schedules($1)', [gid])).length,
      ).toBeGreaterThan(0);
      await expect(rows(erin, 'select * from public.list_schedules($1)', [gid])).rejects.toThrow(
        /forbidden/,
      );
    });

    it('shared schedules are readable by members only', async () => {
      const shared = await newSchedule(alice, 'DAILY');
      await asAdmin(db);
      await db.query(`update public.schedules set status = 'SHARED' where id = $1`, [shared]);
      expect((await board(carol, shared)).status).toBe('SHARED');
      expect(
        await rows(carol, 'select * from public.schedule_slots where schedule_id = $1', [shared]),
      ).not.toHaveLength(0);
      await expect(board(erin, shared)).rejects.toThrow(/forbidden/);
      expect(
        await rows(erin, 'select * from public.schedules where id = $1', [shared]),
      ).toHaveLength(0);
      // Members can read it but never edit it; schedulers may (every change is a revision, Phase 12).
      await expect(apply(carol, shared, [])).rejects.toThrow(/forbidden/);
      expect((await apply(alice, shared, [])).applied).toBe(true);
    });

    it('does not allow writing the tables directly', async () => {
      await expect(
        rows(
          alice,
          `insert into public.assignments (slot_id, schedule_id, user_id, member_group_id) values (gen_random_uuid(), gen_random_uuid(), $1, $2)`,
          [carol, gid],
        ),
      ).rejects.toThrow(/permission denied/);
      await expect(rows(alice, 'delete from public.schedules')).rejects.toThrow(
        /permission denied/,
      );
      await expect(rows(alice, 'update public.schedule_slots set locked = true')).rejects.toThrow(
        /permission denied/,
      );
      await expect(
        rows(
          alice,
          `insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at) values ($1, $2, 'SICK', now(), now() + interval '1 day')`,
          [gid, carol],
        ),
      ).rejects.toThrow(/permission denied/);
    });

    it('answers unknown ids with forbidden', async () => {
      const unknown = '00000000-0000-0000-0000-000000000000';
      await expect(board(alice, unknown)).rejects.toThrow(/forbidden/);
      await expect(apply(alice, unknown, [])).rejects.toThrow(/forbidden/);
      await expect(candidates(alice, unknown)).rejects.toThrow(/forbidden/);
      await expect(rows(alice, 'select public.delete_schedule($1)', [unknown])).rejects.toThrow(
        /forbidden/,
      );
    });
  });

  describe('assign, remove, swap, lock', () => {
    it('assigns people and shows them on the board', async () => {
      const id = await newSchedule(alice, 'DAILY');
      const b = await board(alice, id);
      const s1 = slotOf(b, 'Shift 1', '2026-12-01');
      const r = await apply(alice, id, [{ op: 'assign', slot: s1.id, user: carol }]);
      expect(r).toMatchObject({ applied: true, changed: 1, problems: [] });
      const after = slotOf(await board(alice, id), 'Shift 1', '2026-12-01');
      expect(after).toMatchObject({
        user_id: carol,
        user_name: 'Carol',
        source: 'MANUAL',
        locked: false,
      });
    });

    it('replaces, removes and swaps without false conflicts between simultaneous posts', async () => {
      const id = await newSchedule(alice, 'DAILY');
      const b = await board(alice, id);
      const gate = slotOf(b, 'Shift 1', '2026-12-01');
      const patrolNight = b.slots.find((s) => s.post_name === 'Patrol')!;
      const night = slotOf(b, 'Shift 3', '2026-12-01');
      // Carol at the gate Shift 3, Dave on Patrol: same hours, different posts.
      await apply(alice, id, [
        { op: 'assign', slot: night.id, user: carol },
        { op: 'assign', slot: patrolNight.id, user: dave },
      ]);
      const swap = await apply(alice, id, [{ op: 'swap', a: night.id, b: patrolNight.id }]);
      expect(swap).toMatchObject({ applied: true, problems: [] });
      let now = await board(alice, id);
      expect(slotOf(now, 'Shift 3', '2026-12-01').user_id).toBe(dave);
      expect(now.slots.find((s) => s.post_name === 'Patrol')!.user_id).toBe(carol);
      // Replace and remove
      await apply(alice, id, [{ op: 'assign', slot: night.id, user: bob }]);
      expect(slotOf(await board(alice, id), 'Shift 3', '2026-12-01').user_id).toBe(bob);
      await apply(alice, id, [{ op: 'remove', slot: night.id }]);
      expect(slotOf(await board(alice, id), 'Shift 3', '2026-12-01').user_id).toBeNull();
      // Swapping with an empty slot moves the person.
      await apply(alice, id, [{ op: 'assign', slot: gate.id, user: bob }]);
      await apply(alice, id, [{ op: 'swap', a: gate.id, b: night.id }]);
      now = await board(alice, id);
      expect(slotOf(now, 'Shift 1', '2026-12-01').user_id).toBeNull();
      expect(slotOf(now, 'Shift 3', '2026-12-01').user_id).toBe(bob);
    });

    it('locks keep a slot; a locked slot cannot change until unlocked', async () => {
      const id = await newSchedule(alice, 'DAILY');
      const s = slotOf(await board(alice, id), 'Shift 2', '2026-12-01');
      await apply(alice, id, [
        { op: 'assign', slot: s.id, user: carol },
        { op: 'lock', slot: s.id },
      ]);
      expect(slotOf(await board(alice, id), 'Shift 2', '2026-12-01')).toMatchObject({
        locked: true,
        user_id: carol,
      });
      await expect(apply(alice, id, [{ op: 'remove', slot: s.id }])).rejects.toThrow(/locked/);
      await expect(apply(alice, id, [{ op: 'assign', slot: s.id, user: dave }])).rejects.toThrow(
        /locked/,
      );
      await apply(alice, id, [
        { op: 'unlock', slot: s.id },
        { op: 'remove', slot: s.id },
      ]);
      expect(slotOf(await board(alice, id), 'Shift 2', '2026-12-01')).toMatchObject({
        locked: false,
        user_id: null,
      });
    });

    it('is atomic: one bad operation changes nothing', async () => {
      const id = await newSchedule(alice, 'DAILY');
      const b = await board(alice, id);
      const before = await state(id);
      await expect(
        apply(alice, id, [
          { op: 'assign', slot: slotOf(b, 'Shift 1', '2026-12-01').id, user: carol },
          { op: 'assign', slot: slotOf(b, 'Shift 2', '2026-12-01').id, user: erin }, // not a member
        ]),
      ).rejects.toThrow(/not an active member/);
      expect(await state(id)).toEqual(before);
    });

    it('rejects unknown operations, foreign slots and giant batches', async () => {
      const id = await newSchedule(alice, 'DAILY');
      const other = await newSchedule(alice, 'DAILY');
      const foreign = slotOf(await board(alice, other), 'Shift 1', '2026-12-01');
      await expect(apply(alice, id, [{ op: 'explode' }])).rejects.toThrow(/unknown operation/);
      await expect(
        apply(alice, id, [{ op: 'assign', slot: foreign.id, user: carol }]),
      ).rejects.toThrow(/does not belong/);
      await expect(apply(alice, id, [{ op: 'assign', slot: foreign.id }])).rejects.toThrow();
      await expect(
        apply(alice, id, Array(6001).fill({ op: 'lock', slot: foreign.id })),
      ).rejects.toThrow(/at most 6000/);
    });

    it('increases the revision and writes an audit entry', async () => {
      const id = await newSchedule(alice, 'DAILY');
      const s = slotOf(await board(alice, id), 'Shift 1', '2026-12-01');
      const rev = (await board(alice, id)).revision;
      await apply(alice, id, [{ op: 'assign', slot: s.id, user: carol }]);
      expect((await board(alice, id)).revision).toBe(rev + 1);
      const actions = (
        await rows<{ action: string }>(
          alice,
          'select action from public.audit_log where entity_id = $1',
          [id],
        )
      ).map((a) => a.action);
      expect(actions).toEqual(expect.arrayContaining(['schedule.created', 'schedule.edited']));
      // An empty or no-op batch is not a revision.
      await apply(alice, id, []);
      expect((await board(alice, id)).revision).toBe(rev + 1);
    });
  });

  describe('acceptance 2: the picker and the warnings', () => {
    it('shows already-assigned (this and another group), sick, not eligible, rest and max shifts', async () => {
      const id = await newSchedule(alice, 'DAILY');
      const b = await board(alice, id);
      const s1 = slotOf(b, 'Shift 1', '2026-12-01');
      const s2 = slotOf(b, 'Shift 2', '2026-12-01');
      const s2b = slotOf(b, 'Shift 2', '2026-12-01', 'Main Gate', 2);
      const night = slotOf(b, 'Shift 3', '2026-12-01');

      // Carol works Shift 2 already; she cannot also do the overlapping... Shift 2 unit 2.
      await apply(alice, id, [{ op: 'assign', slot: s2.id, user: carol }]);
      let c = await candidates(alice, s2b.id);
      const byName = (n: string) => c.find((x) => x.display_name === n)!;
      expect(byName('Carol').state).toBe('ASSIGNED_ELSEWHERE');
      expect(byName('Carol').problems[0]).toMatchObject({
        code: 'OVERLAP',
        post_name: 'Main Gate',
        shift_name: 'Shift 2',
        when: 'Tue 01 Dec 14:00-22:00',
      });
      expect(byName('Dave').state).toBe('AVAILABLE');
      // The slot's own person is flagged as being here.
      c = await candidates(alice, s2.id);
      expect(byName('Carol').state).toBe('ASSIGNED_HERE');

      // Sick (approved) members
      await asAdmin(db);
      await db.query(
        `insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at)
         values ($1, $2, 'SICK', '2026-12-01T00:00:00Z', '2026-12-03T00:00:00Z')`,
        [gid, dave],
      );
      c = await candidates(alice, s1.id);
      expect(byName('Dave').state).toBe('UNAVAILABLE');
      expect(byName('Dave').problems[0]).toMatchObject({
        code: 'UNAVAILABLE',
        kind: 'SICK',
        until: '03 Dec',
      });

      // Rest: Shift 1 ends 14:00 and Shift 2 starts 14:00 (no rest), plus max one shift a day.
      c = await candidates(alice, night.id); // Carol did Shift 2 (14-22), night starts 22:00: no rest
      expect(byName('Carol').state).toBe('REST_VIOLATION');
      expect(byName('Carol').problems.map((p) => p.code)).toEqual(
        expect.arrayContaining(['REST', 'MAX_PER_DAY']),
      );
      expect(byName('Bob').state).toBe('AVAILABLE');

      // Another group's shared schedule: busy there, shown without details of the post.
      const other = await newGroup(db, bob, 'Night Patrol');
      await addMember(db, bob, other, gina, '+250788000009');
      const od = await one<string>(
        bob,
        `select public.create_duty($1, 'Patrol', null, '#1B3168', '2026-12-01')`,
        [other],
      );
      const op = await one<string>(
        bob,
        `select public.create_post($1, 'Bridge', null, null, 'FREQ=DAILY')`,
        [od],
      );
      await one(bob, `select public.create_shift($1, 'Dawn', '06:00', '10:00', 1)`, [op]);
      const osch = await newSchedule(bob, 'DAILY', '2026-12-01', [od], other);
      const oslot = (await board(bob, osch)).slots[0];
      await apply(bob, osch, [{ op: 'assign', slot: oslot.id, user: gina }]);
      c = await candidates(alice, s1.id);
      expect(byName('Gina').state).not.toBe('ASSIGNED_ELSEWHERE'); // still a draft over there (private)
      await asAdmin(db);
      await db.query(`update public.schedules set status = 'SHARED' where id = $1`, [osch]);
      c = await candidates(alice, s1.id);
      expect(byName('Gina').state).toBe('ASSIGNED_ELSEWHERE');
      expect(byName('Gina').problems[0]).toMatchObject({
        code: 'OVERLAP',
        group_name: 'Night Patrol',
        post_name: null,
      });
    });

    it('over-assigning needs a reason: nothing changes without it, the reason is audited with it', async () => {
      const id = await newSchedule(alice, 'DAILY');
      const b = await board(alice, id);
      const s2 = slotOf(b, 'Shift 2', '2026-12-01');
      const s2b = slotOf(b, 'Shift 2', '2026-12-01', 'Main Gate', 2);
      await apply(alice, id, [{ op: 'assign', slot: s2.id, user: bob }]);
      const before = await state(id);
      const warn = await apply(alice, id, [{ op: 'assign', slot: s2b.id, user: bob }]);
      expect(warn.applied).toBe(false);
      expect(warn.problems[0].problems.map((p) => p.code)).toContain('OVERLAP');
      expect(await state(id)).toEqual(before);
      // A blank reason is not a reason.
      expect(
        (await apply(alice, id, [{ op: 'assign', slot: s2b.id, user: bob }], '   ')).applied,
      ).toBe(false);
      const ok = await apply(
        alice,
        id,
        [{ op: 'assign', slot: s2b.id, user: bob }],
        'Short of people tonight',
      );
      expect(ok.applied).toBe(true);
      expect(slotOf(await board(alice, id), 'Shift 2', '2026-12-01', 'Main Gate', 2).user_id).toBe(
        bob,
      );
      const audit = await rows<{ after: { override_reason: string | null } }>(
        alice,
        `select after from public.audit_log where entity_id = $1 and action = 'schedule.edited' order by created_at desc`,
        [id],
      );
      expect(audit[0].after.override_reason).toBe('Short of people tonight');
    });

    it('assigning someone who is sick needs a reason too', async () => {
      const id = await newSchedule(alice, 'DAILY', '2026-12-05');
      const s = slotOf(await board(alice, id), 'Shift 1', '2026-12-05');
      await asAdmin(db);
      await db.query(
        `insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at)
         values ($1, $2, 'BREAK', '2026-12-05T00:00:00Z', '2026-12-06T00:00:00Z')`,
        [gid, carol],
      );
      const r = await apply(alice, id, [{ op: 'assign', slot: s.id, user: carol }]);
      expect(r.applied).toBe(false);
      expect(r.problems[0].problems[0].code).toBe('UNAVAILABLE');
      expect(
        (await apply(alice, id, [{ op: 'assign', slot: s.id, user: carol }], 'Volunteered'))
          .applied,
      ).toBe(true);
    });

    it('two assignments of the same batch are checked against each other', async () => {
      const id = await newSchedule(alice, 'DAILY');
      const b = await board(alice, id);
      const r = await apply(alice, id, [
        { op: 'assign', slot: slotOf(b, 'Shift 2', '2026-12-01').id, user: dave },
        { op: 'assign', slot: slotOf(b, 'Shift 2', '2026-12-01', 'Main Gate', 2).id, user: dave },
      ]);
      expect(r.applied).toBe(false);
    });

    it('post restrictions: only selected members or tagged members are eligible', async () => {
      const d = await one<string>(
        alice,
        `select public.create_duty($1, $2, null, '#1B3168', '2026-12-01')`,
        [gid, uniq('Restricted')],
      );
      await rows(alice, `select public.set_member_details($1, $2, 'Sergeant', array['Armed'])`, [
        gid,
        carol,
      ]);
      const p = await one<string>(
        alice,
        `select public.create_post($1, 'Armoury', null, null, 'FREQ=DAILY', null, null, '{}', $2::jsonb)`,
        [d, JSON.stringify({ memberIds: [], tags: ['Armed'] })],
      );
      await one(alice, `select public.create_shift($1, 'Day', '08:00', '12:00', 1)`, [p]);
      const id = await newSchedule(alice, 'DAILY', '2026-12-10', [d]);
      const slot = (await board(alice, id)).slots[0];
      const c = await candidates(alice, slot.id);
      expect(c.find((x) => x.display_name === 'Carol')!.state).toBe('AVAILABLE');
      expect(c.find((x) => x.display_name === 'Bob')!.state).toBe('NOT_ELIGIBLE');
      expect((await apply(alice, id, [{ op: 'assign', slot: slot.id, user: bob }])).applied).toBe(
        false,
      );
    });

    it('a removed member is not offered and cannot be assigned', async () => {
      const frank = await createUser(db, '250788000006');
      await setName(db, frank, 'Frank');
      await addMember(db, alice, gid, frank, '+250788000006');
      const id = await newSchedule(alice, 'DAILY');
      const s = slotOf(await board(alice, id), 'Shift 1', '2026-12-01');
      expect((await candidates(alice, s.id)).map((x) => x.display_name)).toContain('Frank');
      await rows(alice, 'select public.remove_member($1, $2)', [gid, frank]);
      expect((await candidates(alice, s.id)).map((x) => x.display_name)).not.toContain('Frank');
      await expect(apply(alice, id, [{ op: 'assign', slot: s.id, user: frank }])).rejects.toThrow(
        /not an active member/,
      );
    });
  });

  describe('acceptance 3: undo and redo for 50 steps, reopening, one editor at a time', () => {
    it('undoes and redoes 50 steps exactly', async () => {
      const id = await newSchedule(alice, 'WEEKLY', '2026-12-07');
      const b = await board(alice, id);
      const people = [bob, hank, ivy, alice];
      const gate = b.slots.filter((s) => s.post_name === 'Main Gate' && s.unit === 1);
      expect(gate.length).toBeGreaterThanOrEqual(21);
      const empty = await state(id);
      const inverses: Array<Record<string, unknown>[]> = [];
      const snapshots: string[][] = [empty];
      for (let i = 0; i < 50; i++) {
        const slot = gate[i % gate.length];
        const user = people[i % people.length];
        const ops =
          i % 5 === 4
            ? [{ op: 'remove', slot: gate[(i - 3) % gate.length].id }]
            : [{ op: 'assign', slot: slot.id, user }];
        const r = await apply(alice, id, ops, 'test');
        expect(r.applied).toBe(true);
        inverses.push(r.inverse);
        snapshots.push(await state(id));
      }
      expect(inverses).toHaveLength(50);
      // Undo all 50, checking every intermediate state; collect the redo batches.
      const redos: Array<Record<string, unknown>[]> = [];
      for (let i = 49; i >= 0; i--) {
        const r = await apply(alice, id, inverses[i], 'undo');
        expect(r.applied).toBe(true);
        redos.push(r.inverse);
        expect(await state(id)).toEqual(snapshots[i]);
      }
      expect(await state(id)).toEqual(empty);
      // Redo all 50.
      for (let j = 0; j < 50; j++) {
        const r = await apply(alice, id, redos[49 - j], 'redo');
        expect(r.applied).toBe(true);
        expect(await state(id)).toEqual(snapshots[j + 1]);
      }
      expect(await state(id)).toEqual(snapshots[50]);
    });

    it('undo restores a swap, a lock and a removal', async () => {
      const id = await newSchedule(alice, 'DAILY');
      const b = await board(alice, id);
      const a = slotOf(b, 'Shift 1', '2026-12-01');
      const c = slotOf(b, 'Shift 2', '2026-12-01');
      await apply(alice, id, [
        { op: 'assign', slot: a.id, user: hank },
        { op: 'assign', slot: c.id, user: ivy },
      ]);
      const start = await state(id);
      for (const ops of [
        [{ op: 'swap', a: a.id, b: c.id }],
        [{ op: 'lock', slot: a.id }],
        [{ op: 'remove', slot: c.id }],
        [
          { op: 'assign', slot: a.id, user: bob },
          { op: 'remove', slot: c.id },
        ],
      ]) {
        const before = await state(id);
        const r = await apply(alice, id, ops, 'x');
        expect(await state(id)).not.toEqual(before);
        await apply(alice, id, r.inverse, 'x');
        expect(await state(id)).toEqual(before);
        if (ops[0].op === 'lock') await apply(alice, id, [{ op: 'unlock', slot: a.id }]);
      }
      expect(await state(id)).toEqual(start);
    });

    it('reopening a draft restores it, and the list shows progress', async () => {
      const id = await newSchedule(alice, 'DAILY');
      const s = slotOf(await board(alice, id), 'Shift 1', '2026-12-01');
      await apply(alice, id, [{ op: 'assign', slot: s.id, user: hank }]);
      await rows(alice, 'select public.release_schedule_lock($1)', [id]);
      const again = slotOf(await board(alice, id), 'Shift 1', '2026-12-01');
      expect(again.user_id).toBe(hank);
      const row = (
        await rows<{ id: string; slot_count: number; filled_count: number; status: string }>(
          alice,
          'select * from public.list_schedules($1)',
          [gid],
        )
      ).find((r) => r.id === id)!;
      expect(row).toMatchObject({ slot_count: 12, filled_count: 1, status: 'DRAFT' });
    });

    it('a second scheduler sees "being edited by X" until it is released or expires', async () => {
      const id = await newSchedule(alice, 'DAILY');
      const s = slotOf(await board(alice, id), 'Shift 1', '2026-12-01');
      await apply(alice, id, [{ op: 'lock', slot: s.id }]); // alice holds the lock now
      expect(await board(bob, id)).toMatchObject({ locked_by_name: 'Alice', locked_by_me: false });
      expect((await board(alice, id)).locked_by_me).toBe(true);
      await expect(apply(bob, id, [{ op: 'unlock', slot: s.id }])).rejects.toThrow(
        /being edited by Alice/,
      );
      await expect(rows(bob, 'select public.acquire_schedule_lock($1)', [id])).rejects.toThrow(
        /being edited by Alice/,
      );
      await expect(rows(bob, 'select public.delete_schedule($1)', [id])).rejects.toThrow(
        /being edited by Alice/,
      );
      // Bob cannot release Alice's lock; Alice can.
      await rows(bob, 'select public.release_schedule_lock($1)', [id]);
      expect((await board(bob, id)).locked_by_name).toBe('Alice');
      await rows(alice, 'select public.release_schedule_lock($1)', [id]);
      expect((await board(bob, id)).locked_by_name).toBeNull();
      await apply(bob, id, [{ op: 'unlock', slot: s.id }]);
      expect((await board(alice, id)).locked_by_name).toBe('Bob');
      // The lock expires after 15 minutes.
      await asAdmin(db);
      await db.query(
        `update public.schedules set locked_at = now() - interval '16 minutes' where id = $1`,
        [id],
      );
      expect((await board(alice, id)).locked_by_name).toBeNull();
      await apply(alice, id, [{ op: 'lock', slot: s.id }]);
      expect((await board(alice, id)).locked_by_me).toBe(true);
    });

    it('the group admin can take over a stuck lock', async () => {
      const id = await newSchedule(bob, 'DAILY');
      await rows(bob, 'select public.acquire_schedule_lock($1)', [id]);
      await rows(alice, 'select public.release_schedule_lock($1)', [id]);
      expect((await board(alice, id)).locked_by_name).toBeNull();
    });
  });

  describe('needs replacement', () => {
    it('flags the slot and tells the schedulers when an assigned person becomes unavailable', async () => {
      const id = await newSchedule(alice, 'DAILY', '2026-12-20');
      const s = slotOf(await board(alice, id), 'Shift 1', '2026-12-20');
      await apply(alice, id, [{ op: 'assign', slot: s.id, user: carol }]);
      await asAdmin(db);
      await db.query(
        `insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at)
         values ($1, $2, 'SICK', '2026-12-20T00:00:00Z', '2026-12-22T00:00:00Z')`,
        [gid, carol],
      );
      expect(slotOf(await board(alice, id), 'Shift 1', '2026-12-20').needs_replacement).toBe(true);
      const notes = await rows<{ type: string }>(
        alice,
        `select type from public.notifications where type = 'needs_replacement'`,
      );
      expect(notes.length).toBe(1);
      expect(
        (await rows(bob, `select 1 from public.notifications where type = 'needs_replacement'`))
          .length,
      ).toBe(1);
      expect(
        (await rows(carol, `select 1 from public.notifications where type = 'needs_replacement'`))
          .length,
      ).toBe(0);
      // Replacing the person clears the flag.
      await apply(alice, id, [{ op: 'assign', slot: s.id, user: dave }]);
      expect(slotOf(await board(alice, id), 'Shift 1', '2026-12-20').needs_replacement).toBe(false);
    });
  });

  describe('deleting and archiving', () => {
    it('drafts can be deleted with their slots; shared schedules are archived', async () => {
      const id = await newSchedule(alice, 'DAILY');
      await rows(alice, 'select public.delete_schedule($1)', [id]);
      expect(await rows(alice, 'select * from public.schedules where id = $1', [id])).toHaveLength(
        0,
      );
      expect(
        await rows(alice, 'select * from public.schedule_slots where schedule_id = $1', [id]),
      ).toHaveLength(0);

      const shared = await newSchedule(alice, 'DAILY');
      await asAdmin(db);
      await db.query(`update public.schedules set status = 'SHARED' where id = $1`, [shared]);
      await expect(rows(alice, 'select public.delete_schedule($1)', [shared])).rejects.toThrow(
        /only drafts/,
      );
      await rows(alice, 'select public.archive_schedule($1)', [shared]);
      expect((await board(alice, shared)).status).toBe('ARCHIVED');
      await expect(rows(carol, 'select public.archive_schedule($1)', [shared])).rejects.toThrow(
        /forbidden/,
      );
      const actions = (
        await rows<{ action: string }>(
          alice,
          'select action from public.audit_log where entity_id = $1',
          [shared],
        )
      ).map((a) => a.action);
      expect(actions).toContain('schedule.archived');
    });
  });
});
