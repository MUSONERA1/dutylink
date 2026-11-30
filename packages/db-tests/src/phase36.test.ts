import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

type Item = { kind: string; group_name: string; item_count: number };

describe('Phase 36: what needs me, gathered in one place', () => {
  let db: PGlite;
  let alice: string; // admin: every responsibility
  let bob: string; // plain member
  let carol: string; // plain member
  let dave: string; // leader who only handles sick and break requests
  let erin: string; // outsider who asks to join
  let gid: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const attention = async (as: string) =>
    Object.fromEntries(
      (await rows<Item>(as, 'select * from public.my_attention()')).map((i) => [
        i.kind,
        i.item_count,
      ]),
    );

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    dave = await createUser(db, '250788000004');
    erin = await createUser(db, '250788000005');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [dave, 'Dave'],
      [erin, 'Erin'],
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
    const role = await one<string>(
      alice,
      `select public.create_role($1, 'Welfare', 2, array['HANDLE_REQUESTS'])`,
      [gid],
    );
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, dave, role]);
  });
  afterAll(async () => {
    await db.close();
  });

  it('a quiet group asks nothing of anybody', async () => {
    expect(await attention(alice)).toEqual({});
    expect(await attention(bob)).toEqual({});
  });

  it('gathers what waits, and each person sees only what they may act on', async () => {
    await asAdmin(db);
    // Erin asks to join; Bob and Dave report sick.
    await db.query(
      `insert into public.invitations (group_id, invited_user_id, invited_by_id, type)
       values ($1, $2, $2, 'LINK_REQUEST')`,
      [gid, erin],
    );
    for (const who of [bob, dave]) {
      await db.query(
        `insert into public.availability_requests (group_id, user_id, kind, starts_on, ends_on)
         values ($1, $2, 'SICK', $3::date, $4::date)`,
        [gid, who, day(1), day(3)],
      );
    }
    // A draft schedule that starts tomorrow and is not shared.
    const duty = await one<string>(
      alice,
      `select public.create_duty($1, 'Security', null, '#1B3168', null, null)`,
      [gid],
    );
    const post = await one<string>(
      alice,
      `select public.create_post($1, 'Gate', null, null, 'FREQ=DAILY')`,
      [duty],
    );
    await one(alice, `select public.create_shift($1, 'Day', '06:00', '14:00', 1)`, [post]);
    await one<string>(
      alice,
      `select public.create_schedule($1, 'Next week', $2::uuid[], 'WEEKLY', $3::date)`,
      [gid, [duty], day(1)],
    );
    // A task given to Bob and Carol for two days, sent to them.
    const task = await one<string>(
      alice,
      `select public.create_task($1, 'Clean the yard', null, null, 'NORMAL', '[]'::jsonb, 'ROUTINE', $2::date, null,
              null, null, null, 'FREQ=DAILY', 'FIXED', '{}'::uuid[], '{}'::uuid[], null, null, false)`,
      [gid, day(0)],
    );
    await rows(alice, `select public.save_task_days($1, $2::jsonb)`, [
      task,
      JSON.stringify([
        { date: day(1), users: [bob, carol] },
        { date: day(2), users: [bob] },
      ]),
    ]);
    await rows(alice, `select public.share_task_days($1, $2::date, $3::date, false, true)`, [
      task,
      day(0),
      day(6),
    ]);

    // The admin sees every kind of thing that waits.
    expect(await attention(alice)).toEqual({
      join_requests: 1,
      availability_requests: 2,
      drafts_soon: 1,
      tasks_unaccepted: 3,
    });
    // A plain member sees only what waits for their own answer.
    expect(await attention(bob)).toEqual({ my_tasks_to_accept: 2 });
    expect(await attention(carol)).toEqual({ my_tasks_to_accept: 1 });
    // The welfare leader sees the sick requests, but never decides their own.
    expect(await attention(dave)).toEqual({ availability_requests: 1 });
    // The outsider sees nothing of the group.
    expect(await attention(erin)).toEqual({});
  });

  it('answering makes the item go away', async () => {
    const [task] = await rows<{ id: string }>(
      alice,
      'select id from public.tasks where group_id = $1',
      [gid],
    );
    await rows(bob, `select public.accept_task_days($1, $2::date, $3::date)`, [
      task.id,
      day(0),
      day(6),
    ]);
    expect(await attention(bob)).toEqual({});
    expect((await attention(alice)).tasks_unaccepted).toBe(1); // Carol has not answered yet
  });

  it('places that need a replacement in a shared schedule are counted for the scheduler', async () => {
    const [s] = await rows<{ id: string }>(
      alice,
      `select id from public.schedules where group_id = $1 and status = 'DRAFT'`,
      [gid],
    );
    const board = await one<{ slots: Array<{ id: string }> }>(
      alice,
      'select public.get_schedule($1)',
      [s.id],
    );
    await rows(alice, 'select public.apply_assignments($1, $2::jsonb, $3)', [
      s.id,
      JSON.stringify([{ op: 'assign', slot: board.slots[0].id, user: carol }]),
      'ok',
    ]);
    await rows(alice, 'select public.share_schedule($1)', [s.id]);
    await asAdmin(db);
    await db.query(`update public.schedule_slots set needs_replacement = true where id = $1`, [
      board.slots[0].id,
    ]);
    const a = await attention(alice);
    expect(a.open_places).toBe(1);
    expect(a.drafts_soon).toBeUndefined(); // shared now
    expect((await attention(bob)).open_places).toBeUndefined();
  });
});
