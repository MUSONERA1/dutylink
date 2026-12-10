import type { PGlite } from '@electric-sql/pglite';
import { createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

type Slot = {
  id: string;
  date: string;
  shift_name: string;
  post_name: string;
  unit: number;
  user_id: string | null;
  needs_replacement: boolean;
};
type Board = { status: string; slots: Slot[] };

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

/**
 * One whole working week across the features, as one story: the admin plans, the system fills,
 * the team sees only what was shared, a member falls sick, a leader replaces them, two people
 * swap, and the numbers add up. Each step relies on the one before it, which is what the
 * single-feature suites cannot show.
 */
describe('Phase 16: a working week from set-up to statistics', () => {
  let db: PGlite;
  let alice: string; // admin
  let bob: string; // scheduler
  let dave: string;
  let erin: string;
  let frank: string; // members
  let outsider: string;
  let gid: string;
  let dutyId: string;
  let sched: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const board = (as: string, id: string) => one<Board>(as, 'select public.get_schedule($1)', [id]);
  const mine = (as: string) =>
    rows<{ assignment_id: string; post_name: string }>(
      as,
      'select * from public.my_duties($1::date, $2::date)',
      [day(1), day(8)],
    );

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788100001');
    bob = await createUser(db, '250788100002');
    dave = await createUser(db, '250788100003');
    erin = await createUser(db, '250788100004');
    frank = await createUser(db, '250788100005');
    outsider = await createUser(db, '250788100006');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [dave, 'Dave'],
      [erin, 'Erin'],
      [frank, 'Frank'],
      [outsider, 'Olga'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Kigali Station');
    for (const [u, p] of [
      [bob, '+250788100002'],
      [dave, '+250788100003'],
      [erin, '+250788100004'],
      [frank, '+250788100005'],
    ]) {
      await addMember(db, alice, gid, u, p);
    }
  });

  afterAll(async () => {
    await db.close();
  });

  it('1. the admin makes a scheduler and saves a duty with a post and shifts', async () => {
    const role = await one<string>(
      alice,
      `select public.create_role($1, 'Scheduler', 2, array['SCHEDULE','HANDLE_REQUESTS','VIEW_STATS'])`,
      [gid],
    );
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, bob, role]);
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
    expect(await one<number>(alice, 'select count(*)::int from public.duties')).toBe(1);
  });

  it('2. a member cannot plan; the scheduler builds a week and auto-fills it', async () => {
    expect(
      await isForbidden(() =>
        rows(dave, `select public.create_schedule($1, 'X', $2::uuid[], 'WEEKLY', $3::date)`, [
          gid,
          [dutyId],
          day(1),
        ]),
      ),
    ).toBe(true);
    sched = await one<string>(
      bob,
      `select public.create_schedule($1, 'Week 1', $2::uuid[], 'WEEKLY', $3::date)`,
      [gid, [dutyId], day(1)],
    );
    const fill = await one<{ filled: number; unfilled: unknown[] }>(
      bob,
      `select public.auto_fill_schedule($1, '{}')`,
      [sched],
    );
    expect(fill.filled).toBeGreaterThan(0);
    const b = await board(bob, sched);
    expect(b.status).toBe('DRAFT');
    // Nobody is on two shifts at the same time.
    const seen = new Set<string>();
    for (const s of b.slots.filter((x) => x.user_id)) {
      const key = `${s.date}|${s.user_id}`;
      expect(seen.has(key)).toBe(false);
      seen.add(key);
    }
  });

  it('3. members see nothing of a draft; after sharing they see their own duties and are told', async () => {
    expect((await mine(dave)).length).toBe(0);
    expect(await isForbidden(() => board(dave, sched))).toBe(true);
    await rows(bob, 'select public.share_schedule($1)', [sched]);
    const b = await board(dave, sched);
    expect(b.status).toBe('SHARED');
    const filledBy = (u: string) => b.slots.filter((s) => s.user_id === u).length;
    const total = [dave, erin, frank, bob, alice].reduce((n, u) => n + filledBy(u), 0);
    expect(total).toBe(b.slots.filter((s) => s.user_id).length);
    for (const u of [dave, erin, frank]) {
      expect((await mine(u)).length).toBe(filledBy(u));
    }
    const told = await rows(
      dave,
      `select 1 from public.notifications where type = 'duty_assigned'`,
    );
    expect(told.length).toBe(filledBy(dave) > 0 ? 1 : 0);
  });

  it('4. someone outside the group sees nothing at all', async () => {
    expect(await isForbidden(() => board(outsider, sched))).toBe(true);
    expect((await mine(outsider)).length).toBe(0);
    expect(
      await rows(outsider, 'select * from public.list_group_members($1)', [gid]).then(
        () => false,
        () => true,
      ),
    ).toBe(true);
  });

  it('5. a member falls sick: the leader approves, the slot needs a replacement and is replaced', async () => {
    const b = await board(bob, sched);
    const victim =
      b.slots.find((s) => s.user_id === dave) ?? b.slots.find((s) => s.user_id === erin)!;
    const who = victim.user_id!;
    const date = String(victim.date).slice(0, 10);
    // The admin made a "Sick" form (phase 52: no kind exists by default).
    const sick = await one<string>(
      alice,
      `select public.save_request_type($1, null, 'Sick', true, '{}'::uuid[])`,
      [gid],
    );
    const req = await one<string>(
      who,
      'select public.create_typed_request($1, $2::date, $3::date, $4)',
      [sick, date, date, 'Fever'],
    );
    await rows(bob, 'select public.decide_availability_request($1, true, $2)', [req, 'Get well']);
    const after = await board(bob, sched);
    expect(after.slots.find((s) => s.id === victim.id)!.needs_replacement).toBe(true);

    // Take them off the slot: the picker then shows them as not available for it.
    await rows(bob, `select public.apply_assignments($1, $2::jsonb, 'ok')`, [
      sched,
      JSON.stringify([{ op: 'remove', slot: victim.id }]),
    ]);
    const cands = await rows<{ user_id: string; state: string }>(
      bob,
      'select * from public.get_slot_candidates($1, $2)',
      [victim.id, gid],
    );
    expect(cands.find((c) => c.user_id === who)!.state).toBe('UNAVAILABLE');

    const free = cands.find((c) => c.state === 'AVAILABLE');
    if (free) {
      const res = await one<{ applied: boolean }>(
        bob,
        `select public.apply_assignments($1, $2::jsonb, 'ok')`,
        [sched, JSON.stringify([{ op: 'assign', slot: victim.id, user: free.user_id }])],
      );
      expect(res.applied).toBe(true);
    }
  });

  it('6. the edit of a shared schedule is a revision that is listed', async () => {
    const revs = await rows<{ number: number }>(
      bob,
      'select * from public.list_schedule_revisions($1)',
      [sched],
    );
    // Taking the sick person off the slot (step 5) changed a shared schedule.
    expect(revs.length).toBeGreaterThanOrEqual(1);
    expect(revs[0].number).toBeGreaterThanOrEqual(1);
  });

  it("7. the statistics add up for the leader, and a member cannot read other people's", async () => {
    const list = await rows<{ user_id: string; times_scheduled: number }>(
      bob,
      'select * from public.list_member_stats($1, $2::date, $3::date)',
      [gid, day(0), day(9)],
    );
    const scheduled = list.reduce((n, r) => n + Number(r.times_scheduled), 0);
    const b = await board(bob, sched);
    expect(scheduled).toBe(b.slots.filter((s) => s.user_id).length);
    expect(
      await isForbidden(() =>
        rows(frank, 'select * from public.list_member_stats($1, $2::date, $3::date)', [
          gid,
          day(0),
          day(9),
        ]),
      ),
    ).toBe(true);
  });
});
