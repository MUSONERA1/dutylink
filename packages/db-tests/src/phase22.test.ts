import type { PGlite } from '@electric-sql/pglite';
import { createTestDb, createUser } from './harness';
import { call, firstValue, isForbidden, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

/**
 * Everything a group's admin creates belongs to that group alone. The same person can run two
 * groups: what they make in group A must never appear in group B, nor be usable there.
 */
describe('Phase 22: every group keeps its own duties, posts, tasks and schedules', () => {
  let db: PGlite;
  let admin: string; // runs both groups
  let gA: string;
  let gB: string;
  let dutyA: string;
  let postA: string;
  let shiftA: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(sql: string, params: unknown[] = []) => firstValue<T>(db, admin, sql, params);

  beforeAll(async () => {
    db = await createTestDb();
    admin = await createUser(db, '250788800001');
    await setName(db, admin, 'Richard');
    gA = await newGroup(db, admin, 'Group A');
    gB = await newGroup(db, admin, 'Group B');
    dutyA = await one<string>(
      `select public.create_duty($1, 'Security of A', null, '#1B3168', $2::date)`,
      [gA, day(-30)],
    );
    postA = await one<string>(
      `select public.create_post($1, 'Gate of A', null, null, 'FREQ=DAILY')`,
      [dutyA],
    );
    shiftA = await one<string>(`select public.create_shift($1, 'Day', '08:00', '16:00', 1)`, [
      postA,
    ]);
    await one(`select public.create_schedule($1, 'Week of A', $2::uuid[], 'WEEKLY', $3::date)`, [
      gA,
      [dutyA],
      day(1),
    ]);
    await one(
      `select public.create_task($1, 'Task of A', null, null, 'NORMAL', '[]'::jsonb, 'ONCE', $2::date, null, null, null, null, null, 'FIXED', $3::uuid[], '{}'::uuid[], null, null, false)`,
      [gA, day(1), [admin]],
    );
  });

  afterAll(async () => {
    await db.close();
  });

  it('group A has its duty, post, schedule and task', async () => {
    const tree = await one<Array<{ name: string; posts: Array<{ name: string }> }>>(
      'select public.get_duty_tree($1)',
      [gA],
    );
    expect(tree.map((d) => d.name)).toEqual(['Security of A']);
    expect(tree[0].posts.map((p) => p.name)).toEqual(['Gate of A']);
    expect((await rows(admin, 'select * from public.list_schedules($1)', [gA])).length).toBe(1);
    expect((await rows(admin, 'select * from public.list_tasks($1)', [gA])).length).toBe(1);
  });

  it('group B, run by the same person, sees none of it', async () => {
    expect(await one<unknown[]>('select public.get_duty_tree($1)', [gB])).toEqual([]);
    expect((await rows(admin, 'select * from public.list_schedules($1)', [gB])).length).toBe(0);
    expect((await rows(admin, 'select * from public.list_tasks($1)', [gB])).length).toBe(0);
  });

  it('a schedule of group B cannot be built from a duty of group A', async () => {
    await expect(
      rows(admin, `select public.create_schedule($1, 'Sneaky', $2::uuid[], 'WEEKLY', $3::date)`, [
        gB,
        [dutyA],
        day(1),
      ]),
    ).rejects.toThrow(/unknown duty/);
  });

  it('a task of group B cannot use a post or shift of group A', async () => {
    await expect(
      rows(
        admin,
        `select public.create_task($1, 'Sneaky', null, null, 'NORMAL', '[]'::jsonb, 'ONCE', $2::date, null, null, null, null, null, 'POST_SHIFT', '{}'::uuid[], '{}'::uuid[], $3, $4, false)`,
        [gB, day(1), postA, shiftA],
      ),
    ).rejects.toThrow(/post and one of its shifts/);
  });

  it('a person who is only in group B sees nothing of group A', async () => {
    const other = await createUser(db, '250788800002');
    await setName(db, other, 'Other');
    const gC = await newGroup(db, other, 'Group C');
    expect(await isForbidden(() => rows(other, 'select public.get_duty_tree($1)', [gA]))).toBe(
      true,
    );
    expect(await isForbidden(() => rows(other, 'select * from public.list_tasks($1)', [gA]))).toBe(
      true,
    );
    expect(
      await isForbidden(() => rows(other, 'select * from public.list_schedules($1)', [gA])),
    ).toBe(true);
    expect(await firstValue<unknown[]>(db, other, 'select public.get_duty_tree($1)', [gC])).toEqual(
      [],
    );
  });

  it('a new group starts empty and has the same features', async () => {
    const gD = await newGroup(db, admin, 'Group D');
    const dutyD = await one<string>(
      `select public.create_duty($1, 'Security of A', null, '#1B3168', $2::date)`,
      [gD, day(-30)],
    );
    // The same name in another group is a separate duty.
    expect(dutyD).not.toBe(dutyA);
    const treeD = await one<Array<{ name: string }>>('select public.get_duty_tree($1)', [gD]);
    expect(treeD).toHaveLength(1);
    const treeA = await one<Array<{ name: string }>>('select public.get_duty_tree($1)', [gA]);
    expect(treeA).toHaveLength(1);
  });
});
