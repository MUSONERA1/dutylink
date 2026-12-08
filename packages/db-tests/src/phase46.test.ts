import type { PGlite } from '@electric-sql/pglite';
import { randomUUID } from 'node:crypto';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

describe('Phase 46: disappearing messages', () => {
  let db: PGlite;
  let alice: string; // group admin
  let bob: string;
  let carol: string; // not in the group
  let gid: string;
  let groupChat: string;
  let direct: string;

  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const send = (as: string, conv: string, body: string) =>
    one<{ id: string; expires_at: string | null }>(as, 'select public.send_message($1, $2, $3)', [
      conv,
      randomUUID(),
      body,
    ]);
  const bodies = async (as: string, conv: string) =>
    (
      await call<{ body: string }>(
        db,
        as,
        'select body from public.list_messages($1) order by created_at',
        [conv],
      )
    ).map((m) => m.body);
  const setTimer = (as: string, conv: string, seconds: number | null) =>
    call(db, as, 'select public.set_disappearing($1, $2)', [conv, seconds]);
  /** Moves a message's end into the past, as if its time had run out. */
  const expire = async (id: string) => {
    await asAdmin(db);
    await db.query(
      `update public.messages set expires_at = now() - interval '1 second' where id = $1`,
      [id],
    );
  };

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
    // Each has the other's number in their contacts.
    await call(db, carol, 'select * from public.match_contacts($1::text[])', [['+250788000002']]);
    direct = await one<string>(bob, 'select public.get_direct_conversation($1)', [carol]);
  });

  afterAll(async () => {
    await db.close();
  });

  it('either person of a direct chat turns it on; new messages get an end', async () => {
    const before = await send(bob, direct, 'kept');
    expect(before.expires_at).toBeNull();
    await setTimer(carol, direct, 604800);
    const after = await send(bob, direct, 'goes in a week');
    const days = (Date.parse(after.expires_at!) - Date.now()) / (24 * 3600 * 1000);
    expect(days).toBeGreaterThan(6.9);
    expect(days).toBeLessThan(7.1);
    // Both are told in the chat.
    expect((await bodies(bob, direct)).join('|')).toContain(
      'Carol turned on disappearing messages: new messages disappear after 7 days.',
    );
    const chat = (
      await call<{ id: string; disappear_seconds: number }>(
        db,
        bob,
        'select id, disappear_seconds from public.list_my_conversations()',
      )
    ).find((c) => c.id === direct);
    expect(chat?.disappear_seconds).toBe(604800);
  });

  it('a message whose time is up is gone everywhere at once, then deleted by the job', async () => {
    const msg = await send(carol, direct, 'secret plan');
    expect(await bodies(bob, direct)).toContain('secret plan');
    await expire(msg.id);
    expect(await bodies(bob, direct)).not.toContain('secret plan');
    expect(await bodies(carol, direct)).not.toContain('secret plan');
    // Not the last message of the chat list, not unread, not readable from the table.
    const chat = (
      await call<{ id: string; last_body: string }>(
        db,
        bob,
        'select id, last_body from public.list_my_conversations()',
      )
    ).find((c) => c.id === direct);
    expect(chat?.last_body).not.toBe('secret plan');
    const raw = await call(db, bob, 'select id from public.messages where id = $1', [msg.id]);
    expect(raw).toEqual([]);
    // The job removes it for good; the message sent before the setting stays.
    await asAdmin(db);
    await db.query('select private.delete_expired_messages()');
    const left = await db.query<{ n: number }>(
      'select count(*)::int as n from public.messages where id = $1',
      [msg.id],
    );
    expect(left.rows[0].n).toBe(0);
    expect(await bodies(bob, direct)).toContain('kept');
  });

  it('turned off: new messages stay again', async () => {
    await setTimer(bob, direct, null);
    expect((await send(bob, direct, 'stays')).expires_at).toBeNull();
    expect((await bodies(bob, direct)).join('|')).toContain(
      'Bob turned off disappearing messages.',
    );
  });

  it('in a group only who manages the group settings decides', async () => {
    expect(await isForbidden(() => setTimer(bob, groupChat, 86400))).toBe(true);
    await setTimer(alice, groupChat, 86400);
    const m = await send(bob, groupChat, 'gone tomorrow');
    expect(m.expires_at).not.toBeNull();
  });

  it('only 24 hours, 7 days or 90 days, and only by people of the chat', async () => {
    await expect(setTimer(bob, direct, 3600)).rejects.toThrow(/24 hours, 7 days or 90 days/);
    expect(await isForbidden(() => setTimer(alice, direct, 86400))).toBe(true);
  });
});
