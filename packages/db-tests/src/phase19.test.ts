import type { PGlite } from '@electric-sql/pglite';
import { createTestDb, createUser } from './harness';
import { addMember, call, firstValue, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

describe('Phase 19: a task is created first and people are assigned afterwards', () => {
  let db: PGlite;
  let alice: string;
  let bob: string;
  let carol: string;
  let gid: string;
  let task: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const occurrences = async () =>
    (
      await rows<{ n: number }>(
        alice,
        'select count(*)::int n from public.task_occurrences where task_id = $1',
        [task],
      )
    )[0].n;

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788400001');
    bob = await createUser(db, '250788400002');
    carol = await createUser(db, '250788400003');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Station');
    await addMember(db, alice, gid, bob, '+250788400002');
    await addMember(db, alice, gid, carol, '+250788400003');
  });

  afterAll(async () => {
    await db.close();
  });

  it('creates a routine task with nobody assigned: it has no days yet', async () => {
    task = await one<string>(
      alice,
      `select public.create_task($1, 'Clean the yard', null, null, 'NORMAL', '[]'::jsonb, 'ROUTINE', $2::date, null, null, null, null, 'FREQ=WEEKLY;BYDAY=MO,WE', 'FIXED', '{}'::uuid[], '{}'::uuid[], null, null, false)`,
      [gid, day(0)],
    );
    expect(await occurrences()).toBe(0);
    const list = await rows<{ id: string; assignee_ids: string[] }>(
      alice,
      'select * from public.list_tasks($1)',
      [gid],
    );
    expect(list.find((t) => t.id === task)!.assignee_ids).toEqual([]);
  });

  it('assigning one or more people afterwards creates their days', async () => {
    await rows(
      alice,
      `select public.update_task($1, 'Clean the yard', null, null, 'NORMAL', '[]'::jsonb, $2::date, null, null, null, null, 'FREQ=WEEKLY;BYDAY=MO,WE', 'FIXED', $3::uuid[], '{}', null, null, false)`,
      [task, day(0), [bob, carol]],
    );
    expect(await occurrences()).toBeGreaterThan(0);
    const who = await rows<{ user_id: string }>(
      alice,
      'select distinct assignee_id as user_id from public.task_occurrences where task_id = $1',
      [task],
    );
    expect(new Set(who.map((w) => w.user_id))).toEqual(new Set([bob, carol]));
    // Sharing: both were told they have the task.
    for (const u of [bob, carol]) {
      const n = await rows(u, `select 1 from public.notifications where type = 'task_assigned'`);
      expect(n.length).toBe(1);
    }
    // Saving again with the same people does not tell them twice.
    await rows(
      alice,
      `select public.update_task($1, 'Clean the yard', null, null, 'NORMAL', '[]'::jsonb, $2::date, null, null, null, null, 'FREQ=WEEKLY;BYDAY=MO,WE', 'FIXED', $3::uuid[], '{}', null, null, false)`,
      [task, day(0), [bob, carol]],
    );
    const again = await rows(
      bob,
      `select 1 from public.notifications where type = 'task_assigned'`,
    );
    expect(again.length).toBe(1);
  });

  it('a rotation still needs people, so that choice is not relaxed', async () => {
    await expect(
      rows(
        alice,
        `select public.create_task($1, 'Turns', null, null, 'NORMAL', '[]'::jsonb, 'ROUTINE', $2::date, null, null, null, null, 'FREQ=DAILY', 'ROTATE', '{}'::uuid[], '{}'::uuid[], null, null, false)`,
        [gid, day(0)],
      ),
    ).rejects.toThrow(/take turns/);
  });
});
