import type { PGlite } from '@electric-sql/pglite';
import { createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

describe('Phase 20: disabling and enabling members', () => {
  let db: PGlite;
  let alice: string; // admin
  let bob: string; // manager (MANAGE_MEMBERS)
  let carol: string; // plain member
  let dave: string; // will be disabled
  let outsider: string;
  let gid: string;
  let sched: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const members = (as: string) =>
    rows<{ user_id: string; member_status: string }>(
      as,
      'select * from public.list_group_members($1)',
      [gid],
    );

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788500001');
    bob = await createUser(db, '250788500002');
    carol = await createUser(db, '250788500003');
    dave = await createUser(db, '250788500004');
    outsider = await createUser(db, '250788500005');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [dave, 'Dave'],
      [outsider, 'Olga'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Station');
    for (const [u, p] of [
      [bob, '+250788500002'],
      [carol, '+250788500003'],
      [dave, '+250788500004'],
    ]) {
      await addMember(db, alice, gid, u, p);
    }
    const role = await one<string>(
      alice,
      `select public.create_role($1, 'Members leader', 2, array['MANAGE_MEMBERS'])`,
      [gid],
    );
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, bob, role]);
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
    sched = await one<string>(
      alice,
      `select public.create_schedule($1, 'Week', $2::uuid[], 'WEEKLY', $3::date)`,
      [gid, [duty], day(1)],
    );
  });

  afterAll(async () => {
    await db.close();
  });

  it('a member profile shows the phone number to managers only', async () => {
    const asManager = await one<{ phone: string | null; display_name: string }>(
      bob,
      'select public.get_member_profile($1, $2)',
      [gid, dave],
    );
    expect(asManager.display_name).toBe('Dave');
    expect(asManager.phone).toBeTruthy();
    const asMember = await one<{ phone: string | null }>(
      carol,
      'select public.get_member_profile($1, $2)',
      [gid, dave],
    );
    expect(asMember.phone).toBeNull();
    const own = await one<{ phone: string | null }>(
      dave,
      'select public.get_member_profile($1, $2)',
      [gid, dave],
    );
    expect(own.phone).toBeTruthy();
    expect(
      await isForbidden(() =>
        rows(outsider, 'select public.get_member_profile($1, $2)', [gid, dave]),
      ),
    ).toBe(true);
  });

  it('only managers disable; the admin and oneself cannot be disabled', async () => {
    expect(
      await isForbidden(() =>
        rows(carol, 'select public.set_member_enabled($1, $2, false)', [gid, dave]),
      ),
    ).toBe(true);
    await expect(
      rows(bob, 'select public.set_member_enabled($1, $2, false)', [gid, alice]),
    ).rejects.toThrow(/admin cannot be disabled/);
    await expect(
      rows(bob, 'select public.set_member_enabled($1, $2, false)', [gid, bob]),
    ).rejects.toThrow(/yourself/);
  });

  it('a disabled member loses the group: no group, no chat, no schedule, not assignable', async () => {
    await rows(bob, 'select public.set_member_enabled($1, $2, false)', [gid, dave]);

    expect((await rows(dave, 'select * from public.list_my_groups()')).length).toBe(0);
    expect(await isForbidden(() => members(dave))).toBe(true);
    expect(await isForbidden(() => rows(dave, 'select public.get_schedule($1)', [sched]))).toBe(
      true,
    );

    // Not offered, not auto-filled, not assignable.
    const sl = (
      await one<{ slots: Array<{ id: string }> }>(alice, 'select public.get_schedule($1)', [sched])
    ).slots[0];
    const cands = await rows<{ user_id: string }>(
      alice,
      'select * from public.get_slot_candidates($1, $2)',
      [sl.id, gid],
    );
    expect(cands.map((c) => c.user_id)).not.toContain(dave);
    await expect(
      rows(alice, `select public.apply_assignments($1, $2::jsonb, 'x')`, [
        sched,
        JSON.stringify([{ op: 'assign', slot: sl.id, user: dave }]),
      ]),
    ).rejects.toThrow(/not an active member/);
    const task = one<string>(
      alice,
      `select public.create_task($1, 'T', null, null, 'NORMAL', '[]'::jsonb, 'ONCE', $2::date, null, null, null, null, null, 'FIXED', $3::uuid[], '{}'::uuid[], null, null, false)`,
      [gid, day(1), [dave]],
    );
    await expect(task).rejects.toThrow(/active member/);
  });

  it('managers still see the disabled member, ordinary members do not', async () => {
    const forManager = await members(bob);
    expect(forManager.find((m) => m.user_id === dave)!.member_status).toBe('DISABLED');
    const forMember = await members(carol);
    expect(forMember.some((m) => m.user_id === dave)).toBe(false);
    const profile = await one<{ status: string }>(bob, 'select public.get_member_profile($1, $2)', [
      gid,
      dave,
    ]);
    expect(profile.status).toBe('DISABLED');
    // For an ordinary member the disabled person simply does not exist.
    await expect(
      rows(carol, 'select public.get_member_profile($1, $2)', [gid, dave]),
    ).rejects.toThrow(/not found/);
  });

  it('enabling brings everything back', async () => {
    await rows(bob, 'select public.set_member_enabled($1, $2, true)', [gid, dave]);
    expect((await rows(dave, 'select * from public.list_my_groups()')).length).toBe(1);
    expect((await members(dave)).find((m) => m.user_id === dave)!.member_status).toBe('ACTIVE');
    const sl = (
      await one<{ slots: Array<{ id: string }> }>(alice, 'select public.get_schedule($1)', [sched])
    ).slots[0];
    const cands = await rows<{ user_id: string }>(
      alice,
      'select * from public.get_slot_candidates($1, $2)',
      [sl.id, gid],
    );
    expect(cands.map((c) => c.user_id)).toContain(dave);
    // Nothing to enable twice.
    await expect(
      rows(bob, 'select public.set_member_enabled($1, $2, true)', [gid, dave]),
    ).rejects.toThrow(/member not found/);
  });
});
