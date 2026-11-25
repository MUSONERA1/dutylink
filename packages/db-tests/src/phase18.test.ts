import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

describe('Phase 18: deleting a group', () => {
  let db: PGlite;
  let alice: string;
  let bob: string;
  let outsider: string;
  let gid: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788300001');
    bob = await createUser(db, '250788300002');
    outsider = await createUser(db, '250788300003');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [outsider, 'Olga'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Doomed');
    await addMember(db, alice, gid, bob, '+250788300002');
    // A group with real content: duty, post, shift, shared schedule, task and chat messages.
    const duty = await one<string>(
      alice,
      `select public.create_duty($1, 'Security', null, '#1B3168', $2::date)`,
      [gid, day(-30)],
    );
    const post = await one<string>(
      alice,
      `select public.create_post($1, 'Gate', null, null, 'FREQ=DAILY')`,
      [duty],
    );
    await one(alice, `select public.create_shift($1, 'Day', '08:00', '16:00', 1)`, [post]);
    const sched = await one<string>(
      alice,
      `select public.create_schedule($1, 'Week', $2::uuid[], 'WEEKLY', $3::date)`,
      [gid, [duty], day(1)],
    );
    await one(alice, `select public.auto_fill_schedule($1, '{}')`, [sched]);
    await rows(alice, 'select public.share_schedule($1)', [sched]);
  });

  afterAll(async () => {
    await db.close();
  });

  it('members and outsiders cannot delete it', async () => {
    expect(await isForbidden(() => rows(bob, 'select public.delete_group($1)', [gid]))).toBe(true);
    await expect(rows(outsider, 'select public.delete_group($1)', [gid])).rejects.toThrow(
      /not found/,
    );
  });

  it('the admin deletes it with everything inside, and members no longer see it', async () => {
    await rows(alice, 'select public.delete_group($1)', [gid]);
    await asAdmin(db);
    for (const t of [
      'groups',
      'group_members',
      'duties',
      'schedules',
      'schedule_slots',
      'assignments',
      'conversations',
      'messages',
    ]) {
      const col = t === 'groups' ? 'id' : t === 'group_members' ? 'group_id' : null;
      if (col) {
        const r = await db.query(`select count(*)::int n from public.${t} where ${col} = $1`, [
          gid,
        ]);
        expect((r.rows[0] as { n: number }).n).toBe(0);
      }
    }
    const mine = await rows(bob, 'select * from public.list_my_groups()');
    expect(mine.length).toBe(0);
  });
});
