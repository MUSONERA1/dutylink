import type { PGlite } from '@electric-sql/pglite';
import { createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

describe('Phase 55: schedulers switch members on or off for scheduling', () => {
  let db: PGlite;
  let alice: string; // admin
  let sam: string; // scheduler
  let mia: string; // member
  let gid: string;

  const rows = (as: string, sql: string, params: unknown[] = []) => call(db, as, sql, params);
  const ready = async (who: string) =>
    (
      await call<{ user_id: string; schedulable: boolean }>(
        db,
        alice,
        'select * from public.list_group_members($1)',
        [gid],
      )
    ).find((m) => m.user_id === who)!.schedulable;

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    sam = await createUser(db, '250788000002');
    mia = await createUser(db, '250788000003');
    await setName(db, alice, 'Alice');
    await setName(db, sam, 'Sam');
    await setName(db, mia, 'Mia');
    gid = await newGroup(db, alice, 'Station A');
    await addMember(db, alice, gid, sam, '+250788000002');
    await addMember(db, alice, gid, mia, '+250788000003');
    const role = await firstValue<string>(
      db,
      alice,
      `select public.create_role($1, 'Scheduler', 2, array['SCHEDULE'])`,
      [gid],
    );
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, sam, role]);
  });
  afterAll(async () => {
    await db.close();
  });

  it('the scheduler switches a member off and on again; a plain member cannot', async () => {
    await rows(sam, 'select public.set_member_schedulable($1, $2, false)', [gid, mia]);
    expect(await ready(mia)).toBe(false);
    await rows(sam, 'select public.set_member_schedulable($1, $2, true)', [gid, mia]);
    expect(await ready(mia)).toBe(true);
    expect(
      await isForbidden(() =>
        rows(mia, 'select public.set_member_schedulable($1, $2, false)', [gid, sam]),
      ),
    ).toBe(true);
    await expect(
      rows(alice, 'select public.set_member_schedulable($1, $2, null)', [gid, mia]),
    ).rejects.toThrow(/on or off/);
  });
});
