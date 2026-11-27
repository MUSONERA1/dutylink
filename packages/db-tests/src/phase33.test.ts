import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

describe('Phase 33: assigned tasks, where they stand, and acceptance', () => {
  let db: PGlite;
  let alice: string;
  let bob: string;
  let carol: string;
  let dave: string;
  let gid: string;
  let task: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  type Row = {
    title: string;
    days: number;
    total: number;
    sent: number;
    shared_group: number;
    accepted: number;
    done: number;
    people: Array<{ name: string; total: number; accepted: number; sent: number }>;
  };
  const list = () => rows<Row>(alice, 'select * from public.list_task_assignments($1)', [gid]);
  const days = () =>
    rows<{ users: Array<{ name: string; sent: boolean; group: boolean; accepted: boolean }> }>(
      alice,
      'select * from public.task_days($1, $2::date, $3::date)',
      [task, day(0), day(2)],
    );

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    dave = await createUser(db, '250788000004');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [dave, 'Dave'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Station A');
    for (const [u, p] of [
      [bob, '+250788000002'],
      [carol, '+250788000003'],
      [dave, '+250788000004'],
    ]) {
      await addMember(db, alice, gid, u, p);
    }
    task = await one<string>(
      alice,
      `select public.create_task($1, 'Clean the yard', null, null, 'NORMAL', '[]'::jsonb, 'ROUTINE', $2::date, null, null, null, null, 'FREQ=DAILY', 'FIXED', '{}'::uuid[], '{}'::uuid[], null, null, false)`,
      [gid, day(0)],
    );
  });
  afterAll(async () => {
    await db.close();
  });

  it('a task with nobody assigned is not listed', async () => {
    expect(await list()).toEqual([]);
  });

  it('saved but not shared: listed, nothing sent, nothing accepted', async () => {
    await rows(alice, `select public.save_task_days($1, $2::jsonb)`, [
      task,
      JSON.stringify([
        { date: day(0), users: [bob, carol] },
        { date: day(1), users: [bob] },
        { date: day(2), users: [dave] },
      ]),
    ]);
    const [row] = await list();
    expect(row.title).toBe('Clean the yard');
    expect(row.days).toBe(3);
    expect(row.total).toBe(4);
    expect([row.sent, row.shared_group, row.accepted, row.done]).toEqual([0, 0, 0, 0]);
    expect(row.people.map((p) => `${p.name}:${p.total}`)).toEqual(['Bob:2', 'Carol:1', 'Dave:1']);
  });

  it('sharing with the people marks them sent; with the group marks it shared', async () => {
    await rows(alice, `select public.share_task_days($1, $2::date, $3::date, false, true)`, [
      task,
      day(0),
      day(2),
    ]);
    let [row] = await list();
    expect([row.sent, row.shared_group]).toEqual([4, 0]);
    await rows(alice, `select public.share_task_days($1, $2::date, $3::date, true, false)`, [
      task,
      day(0),
      day(2),
    ]);
    [row] = await list();
    expect([row.sent, row.shared_group]).toEqual([4, 4]);
    const d = await days();
    expect(d[0].users.every((u) => u.sent && u.group && !u.accepted)).toBe(true);
  });

  it('a person accepts their days; the leader who made the task is told', async () => {
    const n = await one<number>(bob, `select public.accept_task_days($1, $2::date, $3::date)`, [
      task,
      day(0),
      day(6),
    ]);
    expect(n).toBe(2);
    const [row] = await list();
    expect(row.accepted).toBe(2);
    expect(row.people.find((p) => p.name === 'Bob')!.accepted).toBe(2);
    expect(row.people.find((p) => p.name === 'Carol')!.accepted).toBe(0);
    const d = await days();
    expect(d[0].users.find((u) => u.name === 'Bob')!.accepted).toBe(true);
    expect(d[0].users.find((u) => u.name === 'Carol')!.accepted).toBe(false);
    await asAdmin(db);
    const told = (
      await db.query(
        `select 1 from public.notifications where user_id = $1 and type = 'task_accepted'`,
        [alice],
      )
    ).rows;
    expect(told).toHaveLength(1);
    // accepting again changes nothing and tells nobody again
    expect(
      await one<number>(bob, `select public.accept_task_days($1, $2::date, $3::date)`, [
        task,
        day(0),
        day(6),
      ]),
    ).toBe(0);
  });

  it('their accepted days show in their own tasks', async () => {
    const mine = await rows<{ accepted_at: string | null }>(
      bob,
      'select * from public.my_tasks($1::date, $2::date)',
      [day(0), day(3)],
    );
    expect(mine).toHaveLength(2);
    expect(mine.every((m) => m.accepted_at !== null)).toBe(true);
    const carols = await rows<{ accepted_at: string | null }>(
      carol,
      'select * from public.my_tasks($1::date, $2::date)',
      [day(0), day(3)],
    );
    expect(carols[0].accepted_at).toBeNull();
  });

  it('only the assigned person can accept; only a leader can list', async () => {
    expect(
      await isForbidden(() =>
        rows(carol, `select public.accept_task_days($1, $2::date, $3::date)`, [
          task,
          day(1),
          day(1),
        ]),
      ),
    ).toBe(true);
    expect(
      await isForbidden(() => rows(dave, 'select * from public.list_task_assignments($1)', [gid])),
    ).toBe(true);
  });

  it('changing a day keeps who stays accepted; a new person starts unsent', async () => {
    await rows(alice, `select public.save_task_days($1, $2::jsonb)`, [
      task,
      JSON.stringify([{ date: day(0), users: [bob, dave] }]),
    ]);
    const d = await days();
    const bobDay = d[0].users.find((u) => u.name === 'Bob')!;
    const daveDay = d[0].users.find((u) => u.name === 'Dave')!;
    expect(bobDay.accepted).toBe(true);
    expect(daveDay.sent).toBe(false);
    expect(d[0].users.find((u) => u.name === 'Carol')).toBeUndefined();
  });
});
