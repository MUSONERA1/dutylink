import type { PGlite } from '@electric-sql/pglite';
import { randomUUID } from 'node:crypto';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, newGroup, setName } from './helpers';

describe('Phase 49: pictures of the people on the schedule and in chats', () => {
  let db: PGlite;
  let alice: string; // admin
  let bob: string;
  let gid: string;

  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    await setName(db, alice, 'Alice');
    await setName(db, bob, 'Bob');
    await asAdmin(db);
    await db.query(`update public.profiles set photo_url = $2 where id = $1`, [
      bob,
      `${bob}/avatar.jpg`,
    ]);
    gid = await newGroup(db, alice, 'Station A');
    await addMember(db, alice, gid, bob, '+250788000002');
  });

  afterAll(async () => {
    await db.close();
  });

  it('a person placed on a post comes with their picture', async () => {
    const duty = await one<string>(
      alice,
      `select public.create_duty($1, 'Security', null, '#1B3168', '2027-01-04'::date)`,
      [gid],
    );
    const post = await one<string>(alice, `select public.create_post($1, 'Gate')`, [duty]);
    await one(alice, `select public.create_shift($1, 'Day', '08:00'::time, '16:00'::time, 1)`, [
      post,
    ]);
    const sid = await one<string>(
      alice,
      `select public.create_schedule($1, 'Week', $2::uuid[], 'DAILY', '2027-01-04'::date)`,
      [gid, [duty]],
    );
    const board = await one<{ slots: Array<{ id: string; user_photo: string | null }> }>(
      alice,
      'select public.get_schedule($1)',
      [sid],
    );
    await call(db, alice, 'select public.apply_assignments($1, $2::jsonb, $3)', [
      sid,
      JSON.stringify([{ op: 'assign', slot: board.slots[0].id, user: bob }]),
      null,
    ]);
    const after = await one<{
      slots: Array<{ user_name: string; user_photo: string | null }>;
    }>(alice, 'select public.get_schedule($1)', [sid]);
    expect(after.slots[0]).toMatchObject({ user_name: 'Bob', user_photo: `${bob}/avatar.jpg` });
  });

  it("a message comes with its sender's picture", async () => {
    const chat = await one<string>(bob, 'select public.get_group_conversation($1)', [gid]);
    await call(db, bob, 'select public.send_message($1, $2, $3)', [chat, randomUUID(), 'hello']);
    const [m] = await call<{ sender_name: string; sender_photo: string | null }>(
      db,
      alice,
      'select * from public.list_messages($1)',
      [chat],
    );
    expect(m).toMatchObject({ sender_name: 'Bob', sender_photo: `${bob}/avatar.jpg` });
  });
});
