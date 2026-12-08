import type { PGlite } from '@electric-sql/pglite';
import { randomBytes, randomUUID } from 'node:crypto';
import { createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

const key = () => randomBytes(32).toString('base64');

describe('Phase 48: end-to-end encryption, the server only keeps public keys and envelopes', () => {
  let db: PGlite;
  let alice: string;
  let bob: string;
  let carol: string; // outside the group
  let gid: string;
  let groupChat: string;
  let direct: string;

  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const keys = (as: string, conv: string) =>
    call<{ user_id: string; e2e_key: string | null }>(
      db,
      as,
      'select * from public.conversation_keys($1)',
      [conv],
    );

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Station A');
    await addMember(db, alice, gid, bob, '+250788000002');
    groupChat = await one<string>(alice, 'select public.get_group_conversation($1)', [gid]);
    await call(db, bob, 'select * from public.match_contacts($1::text[])', [['+250788000003']]);
    await call(db, carol, 'select * from public.match_contacts($1::text[])', [['+250788000002']]);
    direct = await one<string>(bob, 'select public.get_direct_conversation($1)', [carol]);
  });

  afterAll(async () => {
    await db.close();
  });

  it('a phone publishes its public key; anything else is refused', async () => {
    const k = key();
    await call(db, alice, 'select public.set_my_e2e_key($1)', [k]);
    expect(
      await one<string>(alice, 'select e2e_key from public.profiles where id = $1', [alice]),
    ).toBe(k);
    await expect(
      call(db, alice, 'select public.set_my_e2e_key($1)', ['not a key']),
    ).rejects.toThrow(/not a public key/);
  });

  it('the people of a chat and their keys: who has none yet shows as null', async () => {
    const group = await keys(bob, groupChat);
    expect(group.map((r) => r.user_id).sort()).toEqual([alice, bob].sort());
    expect(group.find((r) => r.user_id === bob)!.e2e_key).toBeNull();
    await call(db, bob, 'select public.set_my_e2e_key($1)', [key()]);
    expect((await keys(alice, groupChat)).every((r) => r.e2e_key !== null)).toBe(true);
    const pair = await keys(carol, direct);
    expect(pair.map((r) => r.user_id).sort()).toEqual([bob, carol].sort());
  });

  it('only people of the chat may ask', async () => {
    expect(await isForbidden(() => keys(carol, groupChat))).toBe(true);
    expect(await isForbidden(() => keys(alice, direct))).toBe(true);
  });

  it('an encrypted envelope may be longer than a text, and is stored as it came', async () => {
    const envelope = 'e2e1.' + 'A'.repeat(20000);
    const sent = await one<{ body: string }>(bob, 'select public.send_message($1, $2, $3)', [
      groupChat,
      randomUUID(),
      envelope,
    ]);
    expect(sent.body).toBe(envelope);
    await expect(
      call(db, bob, 'select public.send_message($1, $2, $3)', [
        groupChat,
        randomUUID(),
        'x'.repeat(4001),
      ]),
    ).rejects.toThrow(/too long/);
  });
});
