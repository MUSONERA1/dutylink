import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

describe('Phase 32: next week is not the same people on the same days', () => {
  let db: PGlite;
  let alice: string;
  let bob: string;
  let carol: string;
  let dave: string;
  let task: string;
  let gid: string;

  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const suggest = (from: string, to: string, per = 1) =>
    one<Array<{ date: string; users: string[] }>>(
      alice,
      'select public.suggest_task_days($1, $2::date, $3::date, $4)',
      [task, from, to, per],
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

  it('people left out last week come first next week; those who served wait their turn', async () => {
    // Last week only Bob and Carol were placed (by hand).
    await call(db, alice, `select public.save_task_days($1, $2::jsonb)`, [
      task,
      JSON.stringify([
        { date: day(0), users: [bob] },
        { date: day(1), users: [carol] },
        { date: day(2), users: [bob] },
      ]),
    ]);
    const next = await suggest(day(7), day(10));
    // Alice and Dave were left out: they take the first two days, then everybody else.
    expect(next.slice(0, 2).map((d) => d.users[0])).toEqual([alice, dave]);
    expect(new Set(next.map((d) => d.users[0])).size).toBe(4);
  });

  it('a person served on Monday last week is not simply put on Monday again', async () => {
    const next = await suggest(day(7), day(7));
    expect(next[0].users).not.toContain(bob);
  });

  it('with two people a day, the left-out people are both placed first', async () => {
    const next = await suggest(day(7), day(8), 2);
    expect([...next[0].users].sort()).toEqual([alice, dave].sort());
  });
});
