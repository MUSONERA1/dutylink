import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

describe('Phase 30: a daily task reminds its people every morning', () => {
  let db: PGlite;
  let alice: string;
  let carol: string;
  let gid: string;
  let task: string;

  const notes = async (user: string) => {
    await asAdmin(db);
    return (
      await db.query<{ payload: { date: string } }>(
        `select payload from public.notifications where user_id = $1 and type = 'task_today' order by created_at`,
        [user],
      )
    ).rows;
  };
  const runJobs = async (at: string) => {
    await asAdmin(db);
    await db.query(`select private.run_task_jobs($1::timestamptz)`, [at]);
  };

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    carol = await createUser(db, '250788000003');
    await setName(db, alice, 'Alice');
    await setName(db, carol, 'Carol');
    gid = await newGroup(db, alice, 'Station A');
    await addMember(db, alice, gid, carol, '+250788000003');
    task = await firstValue<string>(
      db,
      alice,
      `select public.create_task($1, 'Clean the yard', null, null, 'NORMAL', '[]'::jsonb, 'ROUTINE', $2::date, null,
              null, null, null, 'FREQ=DAILY', 'FIXED', $3::uuid[], '{}'::uuid[], null, null, false)`,
      [gid, day(0), [carol]],
    );
  });
  afterAll(async () => {
    await db.close();
  });

  it('nothing before 06:00 in the group time, one reminder after, never twice for a day', async () => {
    await runJobs(`${day(0)}T02:00:00Z`); // 04:00 in Kigali
    expect(await notes(carol)).toHaveLength(0);
    await runJobs(`${day(0)}T06:00:00Z`); // 08:00 in Kigali
    expect(await notes(carol)).toHaveLength(1);
    await runJobs(`${day(0)}T09:00:00Z`);
    expect(await notes(carol)).toHaveLength(1);
  });

  it('and again the next day, for the person it is assigned to only', async () => {
    await runJobs(`${day(1)}T06:00:00Z`);
    const mine = await notes(carol);
    expect(mine).toHaveLength(2);
    expect(await notes(alice)).toHaveLength(0);
    expect(task).toBeTruthy();
  });
});
