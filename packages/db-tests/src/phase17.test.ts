import type { PGlite } from '@electric-sql/pglite';
import { createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

type Slot = { id: string; date: string; shift_name: string; unit: number; user_id: string | null };

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

describe('Phase 17: members switched off from scheduling', () => {
  let db: PGlite;
  let alice: string; // admin
  let bob: string; // switched off
  let carol: string;
  let dave: string; // plain member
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

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788200001');
    bob = await createUser(db, '250788200002');
    carol = await createUser(db, '250788200003');
    dave = await createUser(db, '250788200004');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [dave, 'Dave'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Station');
    for (const [u, p] of [
      [bob, '+250788200002'],
      [carol, '+250788200003'],
      [dave, '+250788200004'],
    ]) {
      await addMember(db, alice, gid, u, p);
    }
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
    await one(alice, `select public.create_shift($1, 'Day', '08:00', '16:00', 1)`, [gate]);
    sched = await one<string>(
      alice,
      `select public.create_schedule($1, 'Week', $2::uuid[], 'WEEKLY', $3::date)`,
      [gid, [dutyId], day(1)],
    );
  });

  afterAll(async () => {
    await db.close();
  });

  const slots = async () =>
    (await one<{ slots: Slot[] }>(alice, 'select public.get_schedule($1)', [sched])).slots;

  it('everybody is schedulable at first and the member list says so', async () => {
    const list = await rows<{ user_id: string; schedulable: boolean }>(
      dave,
      'select * from public.list_group_members($1)',
      [gid],
    );
    expect(list.every((m) => m.schedulable)).toBe(true);
  });

  it('only people who manage members can switch someone off', async () => {
    expect(
      await isForbidden(() =>
        rows(dave, 'select public.set_member_schedulable($1, $2, false)', [gid, carol]),
      ),
    ).toBe(true);
    await rows(alice, 'select public.set_member_schedulable($1, $2, false)', [gid, bob]);
    const list = await rows<{ user_id: string; schedulable: boolean }>(
      dave,
      'select * from public.list_group_members($1)',
      [gid],
    );
    expect(list.find((m) => m.user_id === bob)!.schedulable).toBe(false);
    expect(list.filter((m) => !m.schedulable).length).toBe(1);
  });

  it('a switched-off member is not offered, not auto-filled, not listed as unscheduled and cannot be assigned', async () => {
    const s = (await slots())[0];
    const cands = await rows<{ user_id: string }>(
      alice,
      'select * from public.get_slot_candidates($1, $2)',
      [s.id, gid],
    );
    expect(cands.map((c) => c.user_id)).not.toContain(bob);
    expect(cands.map((c) => c.user_id)).toContain(carol);

    await one(alice, `select public.auto_fill_schedule($1, '{}')`, [sched]);
    expect((await slots()).some((x) => x.user_id === bob)).toBe(false);
    expect((await slots()).some((x) => x.user_id !== null)).toBe(true);

    const un = await rows<{ user_id: string }>(
      alice,
      'select * from public.unscheduled_members($1)',
      [sched],
    );
    expect(un.map((m) => m.user_id)).not.toContain(bob);

    const filled = (await slots()).find((x) => x.user_id !== null)!;
    await one(alice, `select public.apply_assignments($1, $2::jsonb, 'free it')`, [
      sched,
      JSON.stringify([{ op: 'remove', slot: filled.id }]),
    ]);
    const free = filled;
    await expect(
      rows(alice, `select public.apply_assignments($1, $2::jsonb, 'try')`, [
        sched,
        JSON.stringify([{ op: 'assign', slot: free.id, user: bob }]),
      ]),
    ).rejects.toThrow(/switched off from scheduling/);
  });

  it('switching back on makes the person available again', async () => {
    await rows(alice, 'select public.set_member_schedulable($1, $2, true)', [gid, bob]);
    const s = (await slots())[0];
    const cands = await rows<{ user_id: string }>(
      alice,
      'select * from public.get_slot_candidates($1, $2)',
      [s.id, gid],
    );
    expect(cands.map((c) => c.user_id)).toContain(bob);
  });

  it('someone outside the group cannot switch anyone', async () => {
    const outsider = await createUser(db, '250788200009');
    expect(
      await isForbidden(() =>
        rows(outsider, 'select public.set_member_schedulable($1, $2, false)', [gid, dave]),
      ),
    ).toBe(true);
  });
});
