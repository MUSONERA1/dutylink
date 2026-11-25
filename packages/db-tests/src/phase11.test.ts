import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

type Occ = {
  id: string;
  task_id: string;
  title: string;
  occ_date: Date;
  status: string;
  is_overdue: boolean;
  checklist: Array<{ id: string; text: string }>;
  checklist_state: string[];
  group_name: string;
  note: string | null;
};
type TaskRow = {
  id: string;
  title: string;
  active: boolean;
  assign_mode: string;
  done_count: number | null;
  pending_count: number | null;
  overdue_count: number | null;
};

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};
const iso = (d: Date) => d.toISOString().slice(0, 10);

describe('Phase 11: tasks, one-time and routine', () => {
  let db: PGlite;
  let alice: string; // admin
  let bob: string; // leader with MANAGE_TASKS
  let carol: string;
  let dave: string;
  let erin: string;
  let frank: string; // members
  let gina: string; // outsider
  let gid: string;
  let seq = 0;
  const uniq = (p: string) => `${p} ${++seq}`;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);

  interface Opts {
    title?: string;
    timing?: 'ONCE' | 'ROUTINE';
    start?: string;
    end?: string | null;
    rrule?: string | null;
    mode?: 'FIXED' | 'ROTATE' | 'POST_SHIFT';
    assignees?: string[];
    pool?: string[];
    post?: string | null;
    shift?: string | null;
    checklist?: unknown[];
    startTime?: string | null;
    endTime?: string | null;
    dueTime?: string | null;
    notify?: boolean;
    group?: string;
  }
  const createTask = (as: string, o: Opts = {}) =>
    one<string>(
      as,
      `select public.create_task($1, $2, null, null, 'NORMAL', $3::jsonb, $4, $5::date, $6::date, $7::time, $8::time, $9::time, $10, $11, $12::uuid[], $13::uuid[], $14, $15, $16)`,
      [
        o.group ?? gid,
        o.title ?? uniq('Task'),
        JSON.stringify(o.checklist ?? []),
        o.timing ?? 'ROUTINE',
        o.start ?? day(0),
        o.end ?? null,
        o.startTime ?? null,
        o.endTime ?? null,
        o.dueTime ?? null,
        (o.timing ?? 'ROUTINE') === 'ROUTINE' ? (o.rrule ?? 'FREQ=DAILY') : null,
        o.mode ?? 'FIXED',
        o.assignees ?? [],
        o.pool ?? [],
        o.post ?? null,
        o.shift ?? null,
        o.notify ?? false,
      ],
    );
  const occurrences = async (task: string) =>
    (
      await rows<{
        occ_date: Date;
        assignee_id: string | null;
        status: string;
        needs_reassign: boolean;
      }>(
        alice,
        'select occ_date, assignee_id, status, needs_reassign from public.task_occurrences where task_id = $1 order by occ_date, assignee_id',
        [task],
      )
    ).map((o) => ({
      date: iso(o.occ_date),
      who: o.assignee_id,
      status: o.status,
      flagged: o.needs_reassign,
    }));
  const myTasks = (as: string, from = day(-1), to = day(30)) =>
    rows<Occ>(as, 'select * from public.my_tasks($1::date, $2::date)', [from, to]);
  const notes = (as: string, type: string) =>
    rows<{ payload: Record<string, unknown> }>(
      as,
      'select payload from public.notifications where type = $1 order by created_at',
      [type],
    );
  const off = async (user: string, from: string, to: string) => {
    await asAdmin(db);
    await db.query(
      `insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at)
       values ($1, $2, 'BREAK', ($3::date)::timestamp at time zone 'Africa/Kigali', (($4::date) + 1)::timestamp at time zone 'Africa/Kigali')`,
      [gid, user, from, to],
    );
  };
  const runJobs = async (now: string | null = null) => {
    await asAdmin(db);
    return (
      await db.query<{ n: number }>(
        `select private.run_task_jobs(coalesce($1::timestamptz, now())) as n`,
        [now],
      )
    ).rows[0].n;
  };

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
    const role = await one<string>(
      alice,
      `select public.create_role($1, 'Task leader', 2, array['MANAGE_TASKS'])`,
      [gid],
    );
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, bob, role]);
  });

  afterAll(async () => {
    await db.close();
  });

  describe('acceptance 1: a daily routine task rotating among 4 members', () => {
    it('gives each of them one day before anyone repeats', async () => {
      const pool = [carol, dave, erin, frank];
      const t = await createTask(bob, {
        title: 'Clean the armory',
        mode: 'ROTATE',
        pool,
        start: day(0),
      });
      const occ = await occurrences(t);
      expect(occ.length).toBeGreaterThanOrEqual(14);
      const who = occ.slice(0, 12).map((o) => o.who);
      for (const block of [who.slice(0, 4), who.slice(4, 8), who.slice(8, 12)]) {
        expect(new Set(block).size).toBe(4);
        expect(block.every((u) => pool.includes(u!))).toBe(true);
      }
      // One occurrence per day, no gaps.
      expect(new Set(occ.map((o) => o.date)).size).toBe(occ.length);
      // The people are told.
      expect((await notes(carol, 'task_assigned')).length).toBeGreaterThanOrEqual(1);
    });

    it('skips a member who is on an approved break and gives them their turn afterwards', async () => {
      await off(erin, day(1), day(3));
      const pool = [carol, dave, erin, frank];
      const t = await createTask(bob, {
        title: 'Sweep the yard',
        mode: 'ROTATE',
        pool,
        start: day(0),
      });
      const occ = await occurrences(t);
      for (const o of occ.filter((x) => x.date >= day(1) && x.date <= day(3))) {
        expect(o.who).not.toBe(erin);
        expect(o.who).not.toBeNull();
      }
      // Fairness over the 15 days: nobody has more than one turn more than anyone else.
      const counts = new Map<string, number>();
      for (const o of occ) counts.set(o.who!, (counts.get(o.who!) ?? 0) + 1);
      expect(counts.size).toBe(4);
      expect(Math.max(...counts.values()) - Math.min(...counts.values())).toBeLessThanOrEqual(1);
      // Erin comes back into the rotation after the break.
      expect(occ.filter((x) => x.date > day(3)).some((o) => o.who === erin)).toBe(true);
    });

    it('moves a turn when somebody becomes sick later, and tells the creator when nobody is left', async () => {
      const t = await createTask(bob, {
        title: 'Water the garden',
        mode: 'ROTATE',
        pool: [carol, dave],
        start: day(0),
      });
      const before = await occurrences(t);
      const victim = before[2].who!;
      const other = victim === carol ? dave : carol;
      await off(victim, day(2), day(2));
      const after = await occurrences(t);
      expect(after[2].who).toBe(other);
      // Both are off on day 5: the occurrence has nobody and the creator is told.
      await off(carol, day(5), day(5));
      await off(dave, day(5), day(5));
      const empty = (await occurrences(t)).find((o) => o.date === day(5))!;
      expect(empty).toMatchObject({ who: null, flagged: true });
      expect(
        (await notes(bob, 'task_needs_reassign')).some(
          (n) => n.payload.task === 'Water the garden',
        ),
      ).toBe(true);
      // The leader gives it to somebody.
      const id = (
        await rows<{ id: string }>(
          bob,
          `select id from public.task_occurrences where task_id = $1 and occ_date = $2::date`,
          [t, day(5)],
        )
      )[0].id;
      await rows(bob, 'select public.reassign_task_occurrence($1, $2)', [id, frank]);
      expect((await occurrences(t)).find((o) => o.date === day(5))).toMatchObject({
        who: frank,
        flagged: false,
      });
    });
  });

  describe('acceptance 2: a one-time task with a deadline is overdue after it', () => {
    it('shows as overdue, marked by the job, and can still be completed (late)', async () => {
      const t = await createTask(bob, {
        title: 'Hand in the report',
        timing: 'ONCE',
        start: day(0),
        dueTime: '00:01',
        mode: 'FIXED',
        assignees: [carol],
        notify: true,
      });
      let mine = (await myTasks(carol)).filter((o) => o.title === 'Hand in the report');
      expect(mine).toHaveLength(1);
      expect(mine[0].is_overdue).toBe(true); // 00:01 today is behind us
      await runJobs();
      expect((await occurrences(t))[0].status).toBe('OVERDUE');
      expect((await notes(carol, 'task_overdue')).length).toBe(1);
      await runJobs();
      expect((await notes(carol, 'task_overdue')).length).toBe(1); // once
      await rows(carol, 'select public.complete_task_occurrence($1, $2::text[], $3)', [
        mine[0].id,
        [],
        'Handed in late',
      ]);
      mine = (await myTasks(carol)).filter((o) => o.title === 'Hand in the report');
      expect(mine[0]).toMatchObject({ status: 'DONE', is_overdue: false });
      expect((await notes(bob, 'task_done'))[0].payload).toMatchObject({ late: true, by: 'Carol' });
    });

    it('a task with a deadline tomorrow is not overdue and gets an hour-before reminder once', async () => {
      const t = await createTask(bob, {
        title: 'Count the radios',
        timing: 'ONCE',
        start: day(1),
        dueTime: '10:00',
        mode: 'FIXED',
        assignees: [dave],
      });
      const mine = (await myTasks(dave)).find((o) => o.title === 'Count the radios')!;
      expect(mine.is_overdue).toBe(false);
      expect((await occurrences(t))[0].status).toBe('PENDING');
      // 09:30 local (07:30Z) the next day: within the hour before the deadline.
      const sent = await runJobs(`${day(1)}T07:30:00Z`);
      expect(sent).toBeGreaterThanOrEqual(1);
      expect((await notes(dave, 'task_reminder'))[0].payload).toMatchObject({
        task: 'Count the radios',
      });
      await runJobs(`${day(1)}T07:40:00Z`);
      expect((await notes(dave, 'task_reminder')).length).toBe(1);
    });
  });

  describe('acceptance 3: everyone on a post and shift', () => {
    it('appears for exactly the members working Main Gate Shift 1 each day', async () => {
      const duty = await one<string>(
        alice,
        `select public.create_duty($1, 'Station Security', null, '#1B3168', $2::date)`,
        [gid, day(-2)],
      );
      const gate = await one<string>(
        alice,
        `select public.create_post($1, 'Main Gate', null, null, 'FREQ=DAILY')`,
        [duty],
      );
      const s1 = await one<string>(
        alice,
        `select public.create_shift($1, 'Shift 1', '06:00', '14:00', 2)`,
        [gate],
      );
      await one(alice, `select public.create_shift($1, 'Shift 2', '14:00', '22:00', 2)`, [gate]);
      const sched = await one<string>(
        alice,
        `select public.create_schedule($1, 'Week', $2::uuid[], 'WEEKLY', $3::date)`,
        [gid, [duty], day(0)],
      );
      const board = await one<{
        slots: Array<{ id: string; date: string; shift_name: string; unit: number }>;
      }>(alice, 'select public.get_schedule($1)', [sched]);
      const slot = (d: string, shift: string, unit = 1) =>
        board.slots.find(
          (s) => String(s.date).startsWith(d) && s.shift_name === shift && s.unit === unit,
        )!;
      await one(alice, `select public.apply_assignments($1, $2::jsonb, 'x')`, [
        sched,
        JSON.stringify([
          { op: 'assign', slot: slot(day(0), 'Shift 1').id, user: carol },
          { op: 'assign', slot: slot(day(0), 'Shift 1', 2).id, user: dave },
          { op: 'assign', slot: slot(day(1), 'Shift 1').id, user: dave },
          { op: 'assign', slot: slot(day(1), 'Shift 2').id, user: erin }, // another shift: not included
        ]),
      ]);
      // Task created while the schedule is still a draft: nobody yet.
      const t = await createTask(bob, {
        title: 'Check the barrier',
        mode: 'POST_SHIFT',
        post: gate,
        shift: s1,
      });
      expect(await occurrences(t)).toHaveLength(0);
      // Sharing the schedule creates the occurrences.
      await rows(alice, 'select public.share_schedule($1)', [sched]);
      const occ = await occurrences(t);
      expect(occ.map((o) => [o.date, o.who])).toEqual(
        [
          [day(0), carol],
          [day(0), dave],
          [day(1), dave],
        ].sort(
          (a, b) =>
            String(a[0]).localeCompare(String(b[0])) || String(a[1]).localeCompare(String(b[1])),
        ),
      );
      expect((await myTasks(erin)).filter((o) => o.title === 'Check the barrier')).toHaveLength(0);
      expect((await myTasks(carol)).filter((o) => o.title === 'Check the barrier')).toHaveLength(1);
      expect((await myTasks(dave)).filter((o) => o.title === 'Check the barrier')).toHaveLength(2);
      // Somebody is taken off that shift later: their waiting task goes with it.
      await asAdmin(db);
      await db.query(
        `delete from public.assignments a using public.schedule_slots sl where a.slot_id = sl.id and sl.id = $1`,
        [slot(day(1), 'Shift 1').id],
      );
      await db.query(`select private.refresh_post_shift_tasks($1)`, [gid]);
      expect((await occurrences(t)).map((o) => o.date)).toEqual([day(0), day(0)]);
    });

    it('needs a post and one of its shifts', async () => {
      await expect(
        createTask(bob, { mode: 'POST_SHIFT', post: null, shift: null }),
      ).rejects.toThrow(/post and one of its shifts/);
    });
  });

  describe('acceptance 4: visibility and permissions', () => {
    it('members see the tasks of their group and only their own occurrences; leaders see the progress of everyone', async () => {
      const t = await createTask(bob, {
        title: 'Inspect the fence',
        mode: 'FIXED',
        assignees: [carol, dave],
      });
      for (const who of [carol, erin, bob, alice]) {
        const list = await rows<TaskRow>(who, 'select * from public.list_tasks($1)', [gid]);
        expect(list.some((x) => x.id === t)).toBe(true);
      }
      // Counts are for the leaders.
      expect(
        (await rows<TaskRow>(carol, 'select * from public.list_tasks($1)', [gid])).find(
          (x) => x.id === t,
        )!.done_count,
      ).toBeNull();
      expect(
        (await rows<TaskRow>(bob, 'select * from public.list_tasks($1)', [gid])).find(
          (x) => x.id === t,
        )!.pending_count,
      ).toBeGreaterThan(0);
      // Occurrences: carol sees hers, erin none, bob and alice (leaders) all, gina nothing at all.
      expect(
        (await myTasks(carol)).filter((o) => o.title === 'Inspect the fence').length,
      ).toBeGreaterThan(0);
      expect((await myTasks(erin)).filter((o) => o.title === 'Inspect the fence')).toHaveLength(0);
      expect(
        (await rows(carol, 'select * from public.task_occurrences where task_id = $1', [t])).every(
          (r) => r.assignee_id === carol,
        ),
      ).toBe(true);
      expect(
        (await rows(bob, 'select * from public.task_occurrences where task_id = $1', [t])).length,
      ).toBeGreaterThan(0);
      expect(await rows(gina, 'select * from public.tasks')).toHaveLength(0);
      expect(await rows(gina, 'select * from public.task_occurrences')).toHaveLength(0);
      expect(
        await isForbidden(() => rows(gina, 'select * from public.list_tasks($1)', [gid])),
      ).toBe(true);
      expect(await isForbidden(() => rows(erin, 'select public.task_progress($1)', [t]))).toBe(
        true,
      );
      expect(
        await isForbidden(() => rows(carol, 'select * from public.group_task_progress($1)', [gid])),
      ).toBe(true);
      const progress = await one<{ members: Array<{ name: string; pending: number }> }>(
        bob,
        'select public.task_progress($1)',
        [t],
      );
      expect(progress.members.map((m) => m.name)).toEqual(['Carol', 'Dave']);
      expect(
        (
          await rows<{ display_name: string }>(
            bob,
            'select * from public.group_task_progress($1)',
            [gid],
          )
        ).length,
      ).toBeGreaterThan(0);
    });

    it('only people with MANAGE_TASKS (and the admin) change tasks', async () => {
      const t = await createTask(bob, { assignees: [carol] });
      const attempts = [
        (as: string) => createTask(as, { assignees: [carol] }),
        (as: string) => rows(as, `select public.set_task_active($1, true)`, [t]),
        async (as: string) =>
          rows(as, `select public.delete_task($1)`, [
            await createTask(alice, { assignees: [carol] }),
          ]),
        (as: string) =>
          rows(
            as,
            `select public.update_task($1, 'x', null, null, 'NORMAL', '[]'::jsonb, $2::date, null, null, null, null, 'FREQ=DAILY', 'FIXED', $3::uuid[], '{}', null, null, false)`,
            [t, day(0), [carol]],
          ),
      ];
      for (const who of [carol, erin, gina]) {
        for (const a of attempts) expect(await isForbidden(() => a(who))).toBe(true);
      }
      for (const a of attempts) expect(await isForbidden(() => a(alice))).toBe(false);
      // Direct writes to the tables are not possible.
      await expect(
        rows(
          bob,
          `insert into public.tasks (group_id, title, timing, start_date, rrule, assign_mode) values ($1, 'x', 'ROUTINE', $2, 'FREQ=DAILY', 'FIXED')`,
          [gid, day(0)],
        ),
      ).rejects.toThrow(/permission denied/);
      await expect(
        rows(bob, 'update public.task_occurrences set status = $1', ['DONE']),
      ).rejects.toThrow(/permission denied/);
    });
  });

  describe('doing a task', () => {
    it('ticks the checklist, adds a note and a photo, marks it done; notifies the creator if asked', async () => {
      const t = await createTask(bob, {
        title: 'Weekly gear check',
        mode: 'FIXED',
        assignees: [frank],
        notify: true,
        checklist: [{ text: 'Radios' }, { text: 'Torches' }, { text: 'Vests' }],
      });
      const occ = (await myTasks(frank)).find((o) => o.title === 'Weekly gear check')!;
      expect(occ.checklist.map((c) => c.text)).toEqual(['Radios', 'Torches', 'Vests']);
      const ids = occ.checklist.map((c) => c.id);
      // Not yours, not allowed.
      expect(
        await isForbidden(() =>
          rows(carol, 'select public.complete_task_occurrence($1)', [occ.id]),
        ),
      ).toBe(true);
      expect(
        await isForbidden(() => rows(bob, 'select public.complete_task_occurrence($1)', [occ.id])),
      ).toBe(true);
      await expect(
        rows(frank, 'select public.complete_task_occurrence($1, $2::text[])', [occ.id, ['nope']]),
      ).rejects.toThrow(/unknown checklist item/);
      await expect(
        rows(frank, 'select public.complete_task_occurrence($1, $2::text[], null, $3)', [
          occ.id,
          ids,
          `${gid}/photos/${carol}/x.jpg`,
        ]),
      ).rejects.toThrow(/your own upload/);
      await rows(frank, 'select public.complete_task_occurrence($1, $2::text[], $3, $4)', [
        occ.id,
        ids.slice(0, 2),
        'Vests missing',
        `${gid}/photos/${frank}/p.jpg`,
      ]);
      const done = (await myTasks(frank)).find((o) => o.id === occ.id)!;
      expect(done).toMatchObject({
        status: 'DONE',
        checklist_state: ids.slice(0, 2),
        note: 'Vests missing',
      });
      await expect(
        rows(frank, 'select public.complete_task_occurrence($1)', [occ.id]),
      ).rejects.toThrow(/already done/);
      expect(
        (await notes(bob, 'task_done')).some((n) => n.payload.task === 'Weekly gear check'),
      ).toBe(true);
      // A leader can open it again; the person is told.
      await rows(bob, 'select public.reopen_task_occurrence($1)', [occ.id]);
      expect((await myTasks(frank)).find((o) => o.id === occ.id)).toMatchObject({
        status: 'PENDING',
        checklist_state: [],
      });
      expect((await notes(frank, 'task_reopened')).length).toBe(1);
      expect(
        await isForbidden(() => rows(frank, 'select public.reopen_task_occurrence($1)', [occ.id])),
      ).toBe(true);
      void t;
    });

    it('fixed assignments: when somebody is off the creator is warned and a leader reassigns', async () => {
      const t = await createTask(bob, {
        title: 'Evening lock-up',
        mode: 'FIXED',
        assignees: [erin],
      });
      await off(erin, day(1), day(1));
      const flagged = (await occurrences(t)).find((o) => o.date === day(1))!;
      expect(flagged).toMatchObject({ who: erin, flagged: true });
      expect(
        (await notes(bob, 'task_needs_reassign')).some((n) => n.payload.task === 'Evening lock-up'),
      ).toBe(true);
      const id = (
        await rows<{ id: string }>(
          bob,
          `select id from public.task_occurrences where task_id = $1 and occ_date = $2::date`,
          [t, day(1)],
        )
      )[0].id;
      await rows(bob, 'select public.reassign_task_occurrence($1, $2)', [id, dave]);
      expect((await occurrences(t)).find((o) => o.date === day(1))).toMatchObject({
        who: dave,
        flagged: false,
      });
      await expect(
        rows(bob, 'select public.reassign_task_occurrence($1, $2)', [id, gina]),
      ).rejects.toThrow(/not an active member/);
      expect(
        await isForbidden(() =>
          rows(carol, 'select public.reassign_task_occurrence($1, $2)', [id, dave]),
        ),
      ).toBe(true);
    });
  });

  describe('changing tasks', () => {
    it('editing regenerates the future, pausing removes it, deleting removes everything', async () => {
      const t = await createTask(bob, { title: 'Old title', mode: 'FIXED', assignees: [carol] });
      const first = (await occurrences(t)).length;
      expect(first).toBeGreaterThanOrEqual(14);
      await rows(
        bob,
        `select public.update_task($1, 'New title', 'Details', 'Yard', 'HIGH', '[]'::jsonb, $2::date, null, null, null, null, 'FREQ=WEEKLY;BYDAY=MO,TU', 'FIXED', $3::uuid[], '{}', null, null, false)`,
        [t, day(0), [dave]],
      );
      const after = await occurrences(t);
      expect(after.length).toBeLessThan(first);
      expect(after.every((o) => o.who === dave)).toBe(true);
      expect(
        (await rows<TaskRow>(bob, 'select * from public.list_tasks($1)', [gid])).find(
          (x) => x.id === t,
        ),
      ).toMatchObject({ title: 'New title' });
      await rows(bob, 'select public.set_task_active($1, false)', [t]);
      expect(await occurrences(t)).toHaveLength(0);
      await rows(bob, 'select public.set_task_active($1, true)', [t]);
      expect((await occurrences(t)).length).toBeGreaterThan(0);
      await rows(bob, 'select public.delete_task($1)', [t]);
      expect(
        await rows(bob, 'select * from public.task_occurrences where task_id = $1', [t]),
      ).toHaveLength(0);
    });

    it('previews the next dates of a routine task', async () => {
      const t = await createTask(bob, {
        rrule: 'FREQ=WEEKLY;INTERVAL=3;BYDAY=TU',
        start: day(0),
        assignees: [carol],
      });
      const dates = await rows<{ task_preview: Date }>(
        carol,
        'select * from public.task_preview($1, 3)',
        [t],
      );
      expect(dates).toHaveLength(3);
      expect(
        await isForbidden(() => rows(gina, 'select * from public.task_preview($1, 3)', [t])),
      ).toBe(true);
    });

    it('validates what is sent', async () => {
      const bad = (o: Opts) => createTask(bob, o);
      await expect(bad({ title: '  ', assignees: [carol] })).rejects.toThrow(/1 to 80/);
      // A task may be created with nobody yet (people are assigned afterwards, phase 19).
      await expect(bad({ mode: 'ROTATE', pool: [] })).rejects.toThrow(/take turns/);
      await expect(bad({ assignees: [gina] })).rejects.toThrow(/active member/);
      await expect(bad({ rrule: 'FREQ=YEARLY', assignees: [carol] })).rejects.toThrow(
        /routine is not valid/,
      );
      await expect(bad({ end: day(-3), assignees: [carol] })).rejects.toThrow(/end date/);
      await expect(bad({ checklist: [{ text: '' }], assignees: [carol] })).rejects.toThrow(
        /checklist item/,
      );
      await expect(
        bad({ checklist: Array(31).fill({ text: 'x' }), assignees: [carol] }),
      ).rejects.toThrow(/up to 30/);
    });
  });

  describe('scheduling knows about tasks', () => {
    it('shows HAS_TASK in the picker when a person has a timed task at that moment, and auto-fill prefers the others', async () => {
      const g = await newGroup(db, alice, 'Task team');
      for (const [u, p] of [
        [bob, '+250788000002'],
        [carol, '+250788000003'],
      ]) {
        await addMember(db, alice, g, u, p);
      }
      const duty = await one<string>(
        alice,
        `select public.create_duty($1, 'Gate', null, '#1B3168', $2::date)`,
        [g, day(-1)],
      );
      const post = await one<string>(
        alice,
        `select public.create_post($1, 'Front', null, null, 'FREQ=DAILY')`,
        [duty],
      );
      await one(alice, `select public.create_shift($1, 'Day', '08:00', '16:00', 1)`, [post]);
      // Carol has a cleaning task from 09:00 to 11:00 tomorrow.
      await createTask(alice, {
        group: g,
        title: 'Cleaning',
        timing: 'ONCE',
        start: day(1),
        startTime: '09:00',
        endTime: '11:00',
        mode: 'FIXED',
        assignees: [carol],
      });
      const sched = await one<string>(
        alice,
        `select public.create_schedule($1, 'Tomorrow', $2::uuid[], 'DAILY', $3::date)`,
        [g, [duty], day(1)],
      );
      const slot = (
        await one<{ slots: Array<{ id: string }> }>(alice, 'select public.get_schedule($1)', [
          sched,
        ])
      ).slots[0];
      const cand = await rows<{ display_name: string; state: string }>(
        alice,
        'select * from public.get_slot_candidates($1)',
        [slot.id],
      );
      expect(cand.find((c) => c.display_name === 'Carol')!.state).toBe('HAS_TASK');
      expect(cand.find((c) => c.display_name === 'Bob')!.state).toBe('AVAILABLE');
      // It is information only: assigning her needs no reason.
      const ok = await one<{ applied: boolean }>(
        alice,
        `select public.apply_assignments($1, $2::jsonb)`,
        [sched, JSON.stringify([{ op: 'assign', slot: slot.id, user: carol }])],
      );
      expect(ok.applied).toBe(true);
      await one(alice, `select public.apply_assignments($1, $2::jsonb)`, [
        sched,
        JSON.stringify([{ op: 'remove', slot: slot.id }]),
      ]);
      // Auto-fill picks the person without a task at that time.
      await one(alice, `select public.auto_fill_schedule($1, '{}')`, [sched]);
      const filled = (
        await one<{ slots: Array<{ user_name: string }> }>(
          alice,
          'select public.get_schedule($1)',
          [sched],
        )
      ).slots[0];
      expect(filled.user_name).not.toBe('Carol');
    });
  });

  describe('audit', () => {
    it('records every change', async () => {
      const actions = (
        await rows<{ action: string }>(
          alice,
          `select distinct action from public.audit_log where action like 'task.%'`,
        )
      ).map((a) => a.action);
      expect(actions).toEqual(
        expect.arrayContaining([
          'task.created',
          'task.updated',
          'task.deleted',
          'task.completed',
          'task.reopened',
          'task.reassigned',
          'task.paused',
          'task.resumed',
        ]),
      );
    });
  });
});
