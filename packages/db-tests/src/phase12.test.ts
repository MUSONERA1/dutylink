import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

type Slot = {
  id: string;
  date: string;
  shift_name: string;
  post_name: string;
  unit: number;
  user_id: string | null;
  source: string | null;
  changed_rev: number;
};
type Board = { published_revision: number; status: string; slots: Slot[] };
type Stats = {
  times_scheduled: number;
  days_scheduled: number;
  days_not_scheduled: number;
  hours: number;
  per_post: Array<{ post: string; count: number }>;
  tasks_done: number;
  tasks_overdue: number;
  last_duty_at: string | null;
  current_status: string;
  name: string;
};
type Swap = {
  id: string;
  status: string;
  requester_name: string;
  target_name: string;
  give_post: string;
  take_post: string | null;
  decision_comment: string | null;
};
type Rev = {
  number: number;
  by_name: string;
  added: number;
  removed: number;
  changes: Array<{ from: string | null; to: string | null; post: string; shift: string }>;
};

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

describe('Phase 12: insights, statistics, swaps, revisions', () => {
  let db: PGlite;
  let alice: string; // admin
  let bob: string; // scheduler
  let carol: string; // VIEW_STATS leader
  let dave: string;
  let erin: string;
  let frank: string; // members
  let gina: string; // outsider
  let gid: string;
  let dutyId: string;
  let seq = 0;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const board = (as: string, id: string) => one<Board>(as, 'select public.get_schedule($1)', [id]);
  const apply = (as: string, id: string, ops: unknown[]) =>
    one<{ applied: boolean }>(as, `select public.apply_assignments($1, $2::jsonb, 'ok')`, [
      id,
      JSON.stringify(ops),
    ]);
  const slot = (b: Board, d: string, shift: string, unit = 1, post = 'Gate') =>
    b.slots.find(
      (s) =>
        String(s.date).startsWith(d) &&
        s.shift_name === shift &&
        s.unit === unit &&
        s.post_name === post,
    )!;
  const notes = (as: string, type: string) =>
    rows<{ payload: Record<string, unknown> }>(
      as,
      'select payload from public.notifications where type = $1 order by created_at',
      [type],
    );

  async function sharedSchedule(
    start: string,
    assign: Array<[string, string, string, number?, string?]>,
  ) {
    const id = await one<string>(
      alice,
      `select public.create_schedule($1, $2, $3::uuid[], 'WEEKLY', $4::date)`,
      [gid, `Week ${++seq}`, [dutyId], start],
    );
    const b = await board(alice, id);
    await apply(
      alice,
      id,
      assign.map(([d, shift, who, unit, post]) => ({
        op: 'assign',
        slot: slot(b, d, shift, unit ?? 1, post ?? 'Gate').id,
        user: who,
      })),
    );
    await rows(alice, 'select public.share_schedule($1)', [id]);
    return id;
  }

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    dave = await createUser(db, '250788000004');
    erin = await createUser(db, '250788000005');
    frank = await createUser(db, '250788000006');
    gina = await createUser(db, '250788000007');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [dave, 'Dave'],
      [erin, 'Erin'],
      [frank, 'Frank'],
      [gina, 'Gina'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Station A');
    for (const [u, p] of [
      [bob, '+250788000002'],
      [carol, '+250788000003'],
      [dave, '+250788000004'],
      [erin, '+250788000005'],
      [frank, '+250788000006'],
    ]) {
      await addMember(db, alice, gid, u, p);
    }
    const sched = await one<string>(
      alice,
      `select public.create_role($1, 'Scheduler', 2, array['SCHEDULE'])`,
      [gid],
    );
    const stats = await one<string>(
      alice,
      `select public.create_role($1, 'Analyst', 3, array['VIEW_STATS'])`,
      [gid],
    );
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, bob, sched]);
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, carol, stats]);
    dutyId = await one<string>(
      alice,
      `select public.create_duty($1, 'Security', null, '#1B3168', $2::date)`,
      [gid, day(-30)],
    );
    const gate = await one<string>(
      alice,
      `select public.create_post($1, 'Gate', null, null, 'FREQ=DAILY')`,
      [dutyId],
    );
    await one(alice, `select public.create_shift($1, 'Day', '08:00', '16:00', 2)`, [gate]);
    await one(alice, `select public.create_shift($1, 'Night', '22:00', '06:00', 1)`, [gate]);
    const roof = await one<string>(
      alice,
      `select public.create_post($1, 'Roof', null, null, 'FREQ=DAILY')`,
      [dutyId],
    );
    await one(alice, `select public.create_shift($1, 'Look-out', '10:00', '14:00', 1)`, [roof]);
  });

  afterAll(async () => {
    await db.close();
  });

  describe('acceptance 1: not scheduled', () => {
    it('lists exactly the active members without assignments, with their availability', async () => {
      const sched = await one<string>(
        alice,
        `select public.create_schedule($1, 'Week', $2::uuid[], 'WEEKLY', $3::date)`,
        [gid, [dutyId], day(5)],
      );
      const b = await board(alice, sched);
      await apply(alice, sched, [
        { op: 'assign', slot: slot(b, day(5), 'Day', 1).id, user: dave },
        { op: 'assign', slot: slot(b, day(6), 'Night', 1).id, user: bob },
      ]);
      await asAdmin(db);
      await db.query(
        `insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at) values ($1, $2, 'SICK', $3::timestamptz, $4::timestamptz)`,
        [gid, frank, `${day(4)}T00:00:00Z`, `${day(7)}T00:00:00Z`],
      );
      const list = await rows<{
        display_name: string;
        availability: string;
        off_until: Date | null;
      }>(alice, 'select * from public.unscheduled_members($1)', [sched]);
      expect(list.map((m) => m.display_name).sort()).toEqual(['Alice', 'Carol', 'Erin', 'Frank']);
      expect(list.find((m) => m.display_name === 'Frank')).toMatchObject({ availability: 'SICK' });
      expect(list.find((m) => m.display_name === 'Frank')!.off_until).not.toBeNull();
      expect(list.find((m) => m.display_name === 'Erin')).toMatchObject({
        availability: 'AVAILABLE',
        off_until: null,
      });
      // The people who could take a slot come first.
      expect(list[list.length - 1].display_name).toBe('Frank');
      // Dave drops out as soon as he is placed elsewhere: assigned people never show.
      await apply(alice, sched, [{ op: 'assign', slot: slot(b, day(7), 'Day', 1).id, user: erin }]);
      expect(
        (
          await rows<{ display_name: string }>(
            alice,
            'select * from public.unscheduled_members($1)',
            [sched],
          )
        ).map((m) => m.display_name),
      ).not.toContain('Erin');
      // Only schedulers.
      for (const who of [carol, dave, gina])
        expect(
          await isForbidden(() =>
            rows(who, 'select * from public.unscheduled_members($1)', [sched]),
          ),
        ).toBe(true);
      expect(
        await isForbidden(() => rows(bob, 'select * from public.unscheduled_members($1)', [sched])),
      ).toBe(false);
    });
  });

  describe('acceptance 2: statistics match a manual count', () => {
    let s1: string;
    beforeAll(async () => {
      // Ten days ago, a week: Dave works Gate Day on 3 days (8h each), the Night once (8h) and the Roof once (4h).
      const start = day(-10);
      s1 = await sharedSchedule(start, [
        [day(-10), 'Day', dave],
        [day(-9), 'Day', dave],
        [day(-8), 'Day', dave],
        [day(-7), 'Night', dave, 1],
        [day(-6), 'Look-out', dave, 1, 'Roof'],
        [day(-10), 'Day', erin, 2],
      ]);
    });
    const stats = (as: string, user: string, from = day(-10), to = day(-4)) =>
      one<Stats>(as, 'select public.member_stats($1, $2, $3::date, $4::date)', [
        gid,
        user,
        from,
        to,
      ]);

    it('counts duties, hours, days, posts and the last duty by hand', async () => {
      const st = await stats(carol, dave);
      expect(st).toMatchObject({
        name: 'Dave',
        times_scheduled: 5,
        days_scheduled: 5,
        days_not_scheduled: 2,
        hours: 36,
        current_status: 'NORMAL',
      });
      expect(st.per_post).toEqual([
        { post: 'Gate', count: 4 },
        { post: 'Roof', count: 1 },
      ]);
      expect(new Date(st.last_duty_at!).getTime()).toBeLessThan(Date.now());
      expect(await stats(carol, erin)).toMatchObject({
        times_scheduled: 1,
        days_not_scheduled: 6,
        hours: 8,
      });
      expect(await stats(carol, frank)).toMatchObject({
        times_scheduled: 0,
        days_not_scheduled: 7,
        hours: 0,
        last_duty_at: null,
      });
      // A narrower range only counts what falls inside.
      expect(await stats(carol, dave, day(-9), day(-8))).toMatchObject({
        times_scheduled: 2,
        days_not_scheduled: 0,
      });
    });

    it('counts the tasks of the person as well', async () => {
      await asAdmin(db);
      const t = (
        await db.query<{ id: string }>(
          `insert into public.tasks (group_id, title, timing, start_date, rrule, assign_mode, assignee_ids) values ($1, 'Clean', 'ROUTINE', $2, 'FREQ=DAILY', 'FIXED', $3) returning id`,
          [gid, day(-10), [dave]],
        )
      ).rows[0].id;
      for (const [offset, status] of [
        [-9, 'DONE'],
        [-8, 'DONE'],
        [-7, 'PENDING'],
        [-6, 'OVERDUE'],
      ] as const) {
        await db.query(
          `insert into public.task_occurrences (task_id, group_id, occ_date, starts_at, due_at, assignee_id, status) values ($1, $2, $3::date, $3::date, ($3::date + 1), $4, $5)`,
          [t, gid, day(offset), dave, status],
        );
      }
      expect(await stats(carol, dave)).toMatchObject({ tasks_done: 2, tasks_overdue: 2 });
    });

    it("shows today's status", async () => {
      await asAdmin(db);
      await db.query(
        `insert into public.availability_requests (group_id, user_id, kind, starts_on, ends_on, status) values ($1, $2, 'BREAK', current_date - 1, current_date + 2, 'APPROVED')`,
        [gid, frank],
      );
      expect((await stats(carol, frank)).current_status).toBe('BREAK');
    });

    it('members without VIEW_STATS see only their own; leaders with it see everybody', async () => {
      expect((await stats(dave, dave)).times_scheduled).toBe(5);
      expect(await isForbidden(() => stats(dave, erin))).toBe(true);
      expect(await isForbidden(() => stats(bob, dave))).toBe(true); // a scheduler is not a statistician
      expect((await stats(alice, dave)).times_scheduled).toBe(5);
      expect(await isForbidden(() => stats(gina, dave))).toBe(true);
      expect(await isForbidden(() => stats(carol, gina))).toBe(true);
      await expect(stats(carol, dave, day(0), day(-5))).rejects.toThrow(/period/);
      await expect(stats(carol, dave, day(-500), day(0))).rejects.toThrow(/period/);
    });

    it('the group table agrees with the single member numbers and is for VIEW_STATS only', async () => {
      const table = await rows<{
        display_name: string;
        times_scheduled: number;
        hours: number;
        days_not_scheduled: number;
      }>(carol, 'select * from public.list_member_stats($1, $2::date, $3::date)', [
        gid,
        day(-10),
        day(-4),
      ]);
      expect(table.find((r) => r.display_name === 'Dave')).toMatchObject({
        times_scheduled: 5,
        hours: '36.0',
        days_not_scheduled: 2,
      });
      expect(table.map((r) => r.display_name)).toContain('Frank');
      for (const who of [dave, bob, gina]) {
        expect(
          await isForbidden(() =>
            rows(who, 'select * from public.list_member_stats($1, $2::date, $3::date)', [
              gid,
              day(-10),
              day(-4),
            ]),
          ),
        ).toBe(true);
      }
      void s1;
    });
  });

  describe('acceptance 3a: a swap completes end to end', () => {
    it('hands a duty to a colleague: colleague accepts, scheduler approves', async () => {
      const id = await sharedSchedule(day(3), [[day(4), 'Day', dave]]);
      const b = await board(alice, id);
      const asg = (
        await rows<{ id: string }>(
          alice,
          'select a.id from public.assignments a where a.slot_id = $1',
          [slot(b, day(4), 'Day').id],
        )
      )[0].id;

      // The candidates are the colleagues of the same group.
      const cands = await rows<{ display_name: string }>(
        dave,
        'select * from public.swap_candidates($1)',
        [asg],
      );
      expect(new Set(cands.map((c) => c.display_name))).toEqual(
        new Set(['Alice', 'Bob', 'Carol', 'Erin', 'Frank']),
      );
      expect(
        await isForbidden(() => rows(erin, 'select * from public.swap_candidates($1)', [asg])),
      ).toBe(true);

      const swap = await one<string>(dave, `select public.request_swap($1, $2, null, 'Dentist')`, [
        asg,
        erin,
      ]);
      expect((await notes(erin, 'swap_request'))[0].payload).toMatchObject({
        from: 'Dave',
        post: 'Gate',
        exchange: false,
      });
      let mine = await rows<Swap>(dave, `select * from public.list_swap_requests($1, 'mine')`, [
        gid,
      ]);
      expect(mine[0]).toMatchObject({
        id: swap,
        status: 'PENDING_TARGET',
        requester_name: 'Dave',
        target_name: 'Erin',
      });
      // Others cannot answer or decide yet.
      expect(
        await isForbidden(() => rows(frank, 'select public.respond_swap($1, true)', [swap])),
      ).toBe(true);
      await expect(rows(bob, 'select public.decide_swap($1, true)', [swap])).rejects.toThrow(
        /not waiting for a scheduler/,
      );
      expect(
        await isForbidden(() =>
          rows(frank, `select * from public.list_swap_requests($1, 'inbox')`, [gid]),
        ),
      ).toBe(true);

      await rows(erin, 'select public.respond_swap($1, true)', [swap]);
      expect((await notes(dave, 'swap_answered'))[0].payload).toMatchObject({
        accepted: true,
        by: 'Erin',
        stage: 'colleague',
      });
      expect((await notes(bob, 'swap_waiting')).length).toBe(1); // the scheduler is told
      await expect(rows(erin, 'select public.respond_swap($1, false)', [swap])).rejects.toThrow(
        /already answered/,
      );
      const inbox = await rows<Swap>(bob, `select * from public.list_swap_requests($1, 'inbox')`, [
        gid,
      ]);
      expect(inbox[0]).toMatchObject({
        status: 'PENDING_SCHEDULER',
        give_post: 'Gate',
        take_post: null,
      });
      // Only schedulers decide.
      for (const who of [dave, erin, frank, carol, gina]) {
        expect(
          await isForbidden(() => rows(who, 'select public.decide_swap($1, true)', [swap])),
        ).toBe(true);
      }
      await rows(bob, `select public.decide_swap($1, true, 'Fine')`, [swap]);

      // Erin now has the duty, marked as a swap; the schedule is at revision 2 and the right people are told.
      const after = await board(alice, id);
      expect(slot(after, day(4), 'Day')).toMatchObject({
        user_id: erin,
        source: 'SWAP',
        changed_rev: 2,
      });
      expect(after.published_revision).toBe(2);
      mine = await rows<Swap>(dave, `select * from public.list_swap_requests($1, 'mine')`, [gid]);
      expect(mine[0]).toMatchObject({ status: 'APPROVED', decision_comment: 'Fine' });
      expect((await notes(erin, 'swap_answered')).at(-1)!.payload).toMatchObject({
        accepted: true,
        stage: 'scheduler',
      });
      expect((await notes(frank, 'schedule_revised')).length).toBe(0);
      const revised = (await notes(erin, 'schedule_revised')).at(-1)!.payload;
      expect(revised).toMatchObject({ revision: 2 });
      expect((revised.changes as Array<{ kind: string }>)[0].kind).toBe('ADDED');
      expect((await notes(dave, 'schedule_revised')).at(-1)!.payload.changes).toEqual([
        expect.objectContaining({ kind: 'REMOVED' }),
      ]);
      // The approval cannot be repeated.
      await expect(rows(bob, 'select public.decide_swap($1, true)', [swap])).rejects.toThrow(
        /not waiting/,
      );
    });

    it('exchanges two duties', async () => {
      const id = await sharedSchedule(day(10), [
        [day(11), 'Day', dave],
        [day(12), 'Day', erin],
      ]);
      const b = await board(alice, id);
      const idOf = async (d: string) =>
        (
          await rows<{ id: string }>(
            alice,
            'select id from public.assignments where slot_id = $1',
            [slot(b, d, 'Day').id],
          )
        )[0].id;
      const swap = await one<string>(dave, 'select public.request_swap($1, $2, $3)', [
        await idOf(day(11)),
        erin,
        await idOf(day(12)),
      ]);
      await rows(erin, 'select public.respond_swap($1, true)', [swap]);
      await rows(alice, 'select public.decide_swap($1, true)', [swap]);
      const after = await board(alice, id);
      expect(slot(after, day(11), 'Day').user_id).toBe(erin);
      expect(slot(after, day(12), 'Day').user_id).toBe(dave);
      const rev = (
        await rows<Rev>(alice, 'select * from public.list_schedule_revisions($1)', [id])
      )[0];
      expect(rev).toMatchObject({ number: 2, added: 2, removed: 2 });
    });

    it('declines, cancels and rejects', async () => {
      const id = await sharedSchedule(day(20), [
        [day(21), 'Day', dave],
        [day(22), 'Day', dave],
        [day(23), 'Day', dave],
      ]);
      const b = await board(alice, id);
      const idOf = async (d: string) =>
        (
          await rows<{ id: string }>(
            alice,
            'select id from public.assignments where slot_id = $1',
            [slot(b, d, 'Day').id],
          )
        )[0].id;
      const declined = await one<string>(dave, 'select public.request_swap($1, $2)', [
        await idOf(day(21)),
        erin,
      ]);
      await rows(erin, 'select public.respond_swap($1, false)', [declined]);
      expect(
        (await rows<Swap>(dave, `select * from public.list_swap_requests($1, 'mine')`, [gid])).find(
          (s) => s.id === declined,
        )!.status,
      ).toBe('REJECTED');
      const cancelled = await one<string>(dave, 'select public.request_swap($1, $2)', [
        await idOf(day(22)),
        frank,
      ]);
      expect(
        await isForbidden(() => rows(frank, 'select public.cancel_swap($1)', [cancelled])),
      ).toBe(true);
      await rows(dave, 'select public.cancel_swap($1)', [cancelled]);
      await expect(rows(dave, 'select public.cancel_swap($1)', [cancelled])).rejects.toThrow(
        /already answered/,
      );
      // Only one open request per duty.
      const open = await one<string>(dave, 'select public.request_swap($1, $2)', [
        await idOf(day(23)),
        frank,
      ]);
      await expect(
        rows(dave, 'select public.request_swap($1, $2)', [await idOf(day(23)), erin]),
      ).rejects.toThrow(/already asked/);
      await rows(frank, 'select public.respond_swap($1, true)', [open]);
      await rows(bob, `select public.decide_swap($1, false, 'We need you there')`, [open]);
      const done = (
        await rows<Swap>(dave, `select * from public.list_swap_requests($1, 'mine')`, [gid])
      ).find((s) => s.id === open)!;
      expect(done).toMatchObject({ status: 'REJECTED', decision_comment: 'We need you there' });
      expect(slot(await board(alice, id), day(23), 'Day').user_id).toBe(dave); // nothing moved
    });

    it('validates who may ask for what', async () => {
      const id = await sharedSchedule(day(30), [[day(31), 'Day', dave]]);
      const b = await board(alice, id);
      const asg = (
        await rows<{ id: string }>(alice, 'select id from public.assignments where slot_id = $1', [
          slot(b, day(31), 'Day').id,
        ])
      )[0].id;
      expect(
        await isForbidden(() => rows(erin, 'select public.request_swap($1, $2)', [asg, frank])),
      ).toBe(true); // not yours
      await expect(rows(dave, 'select public.request_swap($1, $2)', [asg, dave])).rejects.toThrow(
        /colleague/,
      );
      await expect(rows(dave, 'select public.request_swap($1, $2)', [asg, gina])).rejects.toThrow(
        /colleague/,
      );
      const draft = await one<string>(
        alice,
        `select public.create_schedule($1, 'Draft', $2::uuid[], 'DAILY', $3::date)`,
        [gid, [dutyId], day(40)],
      );
      const db1 = await board(alice, draft);
      await apply(alice, draft, [{ op: 'assign', slot: slot(db1, day(40), 'Day').id, user: dave }]);
      const dasg = (
        await rows<{ id: string }>(
          alice,
          'select id from public.assignments where schedule_id = $1',
          [draft],
        )
      )[0].id;
      await expect(rows(dave, 'select public.request_swap($1, $2)', [dasg, erin])).rejects.toThrow(
        /shared schedule/,
      );
      // A duty that already began cannot be handed over.
      const past = await sharedSchedule(day(-3), [[day(-2), 'Day', dave]]);
      const pb = await board(alice, past);
      const pasg = (
        await rows<{ id: string }>(alice, 'select id from public.assignments where slot_id = $1', [
          slot(pb, day(-2), 'Day').id,
        ])
      )[0].id;
      await expect(rows(dave, 'select public.request_swap($1, $2)', [pasg, erin])).rejects.toThrow(
        /already started/,
      );
    });

    it('the scheduler cannot approve a swap that breaks the rules; nothing changes', async () => {
      const id = await sharedSchedule(day(50), [
        [day(51), 'Day', dave],
        [day(52), 'Day', dave],
        [day(52), 'Look-out', erin, 1, 'Roof'],
      ]);
      const b = await board(alice, id);
      const idOf = async (d: string, shift: string, post = 'Gate') =>
        (
          await rows<{ id: string }>(
            alice,
            'select id from public.assignments where slot_id = $1',
            [slot(b, d, shift, 1, post).id],
          )
        )[0].id;
      // Erin takes Dave's day-51 duty: fine. But handing day 52 to Erin would double-book her (Day 08-16 and Look-out 10-14).
      const bad = await one<string>(dave, 'select public.request_swap($1, $2)', [
        await idOf(day(52), 'Day'),
        erin,
      ]);
      await rows(erin, 'select public.respond_swap($1, true)', [bad]);
      await expect(rows(bob, 'select public.decide_swap($1, true)', [bad])).rejects.toThrow(
        /break the rules \(.*OVERLAP/,
      );
      const after = await board(alice, id);
      expect(slot(after, day(52), 'Day').user_id).toBe(dave);
      expect(slot(after, day(52), 'Day').source).not.toBe('SWAP');
      expect(
        (await rows<Swap>(bob, `select * from public.list_swap_requests($1, 'inbox')`, [gid])).find(
          (s) => s.id === bad,
        )!.status,
      ).toBe('PENDING_SCHEDULER');
      // A sick colleague cannot take over either.
      await asAdmin(db);
      await db.query(
        `insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at) values ($1, $2, 'SICK', $3::timestamptz, $4::timestamptz)`,
        [gid, frank, `${day(50)}T00:00:00Z`, `${day(53)}T00:00:00Z`],
      );
      const sick = await one<string>(dave, 'select public.request_swap($1, $2)', [
        await idOf(day(51), 'Day'),
        frank,
      ]);
      await rows(frank, 'select public.respond_swap($1, true)', [sick]);
      await expect(rows(bob, 'select public.decide_swap($1, true)', [sick])).rejects.toThrow(
        /UNAVAILABLE/,
      );
    });
  });

  describe('acceptance 3b: revisions', () => {
    it('editing a shared schedule creates revision 2 and notifies only the affected people', async () => {
      const id = await sharedSchedule(day(60), [
        [day(61), 'Day', dave],
        [day(61), 'Day', erin, 2],
        [day(62), 'Day', frank],
      ]);
      expect((await board(alice, id)).published_revision).toBe(1);
      const b = await board(alice, id);
      const before = (await notes(frank, 'schedule_revised')).length;
      const erinBefore = (await notes(erin, 'schedule_revised')).length;
      // Dave is replaced by Carol on day 61; Erin and Frank are untouched.
      const r = await apply(bob, id, [
        { op: 'assign', slot: slot(b, day(61), 'Day', 1).id, user: carol },
      ]);
      expect(r.applied).toBe(true);
      const after = await board(carol, id);
      expect(after.published_revision).toBe(2);
      expect(slot(after, day(61), 'Day', 1)).toMatchObject({ user_id: carol, changed_rev: 2 });
      expect(slot(after, day(61), 'Day', 2).changed_rev).toBe(0);
      // Exactly the two people it touches are told; nobody else.
      expect((await notes(carol, 'schedule_revised')).at(-1)!.payload).toMatchObject({
        revision: 2,
      });
      expect((await notes(dave, 'schedule_revised')).at(-1)!.payload).toMatchObject({
        revision: 2,
      });
      expect((await notes(erin, 'schedule_revised')).length).toBe(erinBefore);
      expect((await notes(frank, 'schedule_revised')).length).toBe(before);
      expect((await notes(bob, 'schedule_revised')).length).toBe(0); // the editor knows
      // The group chat gets a system message.
      const conv = await one<string>(erin, 'select public.get_group_conversation($1)', [gid]);
      const msgs = await rows<{ body: string }>(
        erin,
        'select body from public.list_messages($1, null, 200) where kind = $2',
        [conv, 'SYSTEM'],
      ).catch(() => []);
      void msgs;
      const texts = (
        await rows<{ body: string }>(
          erin,
          `select body from public.messages where conversation_id = $1 and kind = 'SYSTEM'`,
          [conv],
        )
      ).map((m) => m.body);
      expect(texts.some((t) => t.includes('was updated (revision 2)'))).toBe(true);

      // History: every member can read it with the diff.
      const history = await rows<Rev>(erin, 'select * from public.list_schedule_revisions($1)', [
        id,
      ]);
      expect(history).toHaveLength(1);
      expect(history[0]).toMatchObject({ number: 2, by_name: 'Bob', added: 1, removed: 1 });
      expect(history[0].changes[0]).toMatchObject({
        from: 'Dave',
        to: 'Carol',
        post: 'Gate',
        shift: 'Day',
      });
      await expect(
        rows(gina, 'select * from public.list_schedule_revisions($1)', [id]),
      ).rejects.toThrow(/forbidden/);

      // A second edit is revision 3. Removing somebody and a lock only change what they change.
      await apply(bob, id, [{ op: 'remove', slot: slot(b, day(62), 'Day', 1).id }]);
      expect((await board(alice, id)).published_revision).toBe(3);
      await apply(bob, id, [{ op: 'lock', slot: slot(b, day(61), 'Day', 2).id }]);
      expect((await board(alice, id)).published_revision).toBe(3); // no change of people, no revision
      await apply(bob, id, []);
      expect((await board(alice, id)).published_revision).toBe(3);
      expect(
        (await rows<Rev>(alice, 'select * from public.list_schedule_revisions($1)', [id])).map(
          (r) => r.number,
        ),
      ).toEqual([3, 2]);
      expect((await notes(frank, 'schedule_revised')).at(-1)!.payload.changes).toEqual([
        expect.objectContaining({ kind: 'REMOVED' }),
      ]);
    });

    it('members cannot edit a shared schedule and archived ones cannot be edited at all', async () => {
      const id = await sharedSchedule(day(70), [[day(71), 'Day', dave]]);
      const b = await board(alice, id);
      const target = slot(b, day(71), 'Day', 2).id;
      expect(
        await isForbidden(() => apply(dave, id, [{ op: 'assign', slot: target, user: dave }])),
      ).toBe(true);
      expect(
        await isForbidden(() => apply(carol, id, [{ op: 'assign', slot: target, user: carol }])),
      ).toBe(true);
      await rows(alice, 'select public.archive_schedule($1)', [id]);
      await expect(apply(alice, id, [{ op: 'assign', slot: target, user: carol }])).rejects.toThrow(
        /archived/,
      );
    });

    it('a draft keeps its simple counter: no revisions until it is shared', async () => {
      const draft = await one<string>(
        alice,
        `select public.create_schedule($1, 'Draft', $2::uuid[], 'DAILY', $3::date)`,
        [gid, [dutyId], day(80)],
      );
      const b = await board(alice, draft);
      await apply(alice, draft, [{ op: 'assign', slot: slot(b, day(80), 'Day').id, user: dave }]);
      expect((await board(alice, draft)).published_revision).toBe(0);
      expect(
        await rows(alice, 'select * from public.list_schedule_revisions($1)', [draft]),
      ).toHaveLength(0);
    });
  });

  describe('audit', () => {
    it('records swaps', async () => {
      const actions = (
        await rows<{ action: string }>(
          alice,
          `select distinct action from public.audit_log where action like 'swap.%'`,
        )
      ).map((a) => a.action);
      expect(actions).toEqual(
        expect.arrayContaining([
          'swap.requested',
          'swap.accepted',
          'swap.declined',
          'swap.approved',
          'swap.rejected',
        ]),
      );
    });
  });
});
