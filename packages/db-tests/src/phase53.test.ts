import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { call, firstValue, setName } from './helpers';

type Presence = { online: boolean; last_seen_at: string | null };
type Settings = { last_seen: string; online: string; typing: boolean };

describe('Phase 53: online, last seen and typing, with privacy choices', () => {
  let db: PGlite;
  let bob: string;
  let carol: string;
  let dave: string; // in nobody's contacts
  let direct: string; // Bob and Carol
  let withDave: string; // Bob and Dave

  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const presence = (as: string, conversation: string) =>
    one<Presence>(as, 'select public.chat_presence($1)', [conversation]);
  const settings = (as: string, lastSeen: string, online: string, typing = true) =>
    call(db, as, 'select public.set_presence_settings($1, $2, $3)', [lastSeen, online, typing]);
  const online = (as: string, on: boolean) => call(db, as, 'select public.set_online($1)', [on]);

  beforeAll(async () => {
    db = await createTestDb();
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    dave = await createUser(db, '250788000004');
    await setName(db, bob, 'Bob');
    await setName(db, carol, 'Carol');
    await setName(db, dave, 'Dave');
    // Bob and Carol have each other's numbers; Bob found Dave, but Dave did not save Bob.
    await call(db, bob, 'select * from public.match_contacts($1::text[])', [
      ['+250788000003', '+250788000004'],
    ]);
    await call(db, carol, 'select * from public.match_contacts($1::text[])', [['+250788000002']]);
    direct = await one<string>(bob, 'select public.get_direct_conversation($1)', [carol]);
    withDave = await one<string>(bob, 'select public.get_direct_conversation($1)', [dave]);
  });

  afterAll(async () => {
    await db.close();
  });

  it('by default everyone shows online and last seen; going to the background ends "online"', async () => {
    expect(await presence(bob, direct)).toEqual({ online: false, last_seen_at: null });
    await online(carol, true);
    const now = await presence(bob, direct);
    expect(now.online).toBe(true);
    expect(now.last_seen_at).not.toBeNull();
    await online(carol, false);
    const later = await presence(bob, direct);
    expect(later.online).toBe(false);
    expect(later.last_seen_at).not.toBeNull();
    expect(await one<Settings>(carol, 'select public.my_presence_settings()')).toEqual({
      last_seen: 'EVERYONE',
      online: 'EVERYONE',
      typing: true,
    });
  });

  it('"online" ends by itself when the phone stops saying it is open', async () => {
    await online(carol, true);
    await asAdmin(db);
    await db.query(
      `update private.presence set online_until = now() - interval '1 second' where user_id = $1`,
      [carol],
    );
    expect((await presence(bob, direct)).online).toBe(false);
  });

  it("nobody: Carol hides her last seen, and then does not see Bob's either", async () => {
    await online(bob, false);
    await settings(carol, 'NOBODY', 'SAME_AS_LAST_SEEN', false);
    await online(carol, true);
    expect(await presence(bob, direct)).toEqual({ online: false, last_seen_at: null });
    expect(await presence(carol, direct)).toEqual({ online: false, last_seen_at: null });
    expect(await one<Settings>(carol, 'select public.my_presence_settings()')).toEqual({
      last_seen: 'NOBODY',
      online: 'SAME_AS_LAST_SEEN',
      typing: false,
    });
  });

  it('online for everyone while the last seen stays hidden', async () => {
    await settings(carol, 'NOBODY', 'EVERYONE');
    await online(carol, true);
    expect(await presence(bob, direct)).toEqual({ online: true, last_seen_at: null });
  });

  it('my contacts: only people whose number I saved see it', async () => {
    await settings(bob, 'CONTACTS', 'SAME_AS_LAST_SEEN');
    await settings(carol, 'EVERYONE', 'EVERYONE');
    await settings(dave, 'EVERYONE', 'EVERYONE');
    await online(bob, true);
    // Carol is in Bob's contacts.
    expect((await presence(carol, direct)).online).toBe(true);
    // Dave is too: Bob found him with his number.
    expect((await presence(dave, withDave)).online).toBe(true);
    await settings(bob, 'NOBODY', 'SAME_AS_LAST_SEEN');
    expect(await presence(dave, withDave)).toEqual({ online: false, last_seen_at: null });
    // Dave shows his to everyone, but Bob, who shows his to nobody, sees nothing of Dave.
    await online(dave, true);
    expect(await presence(bob, withDave)).toEqual({ online: false, last_seen_at: null });
  });

  it('contacts the other way: Dave did not save Bob', async () => {
    await settings(bob, 'EVERYONE', 'EVERYONE');
    await settings(dave, 'CONTACTS', 'SAME_AS_LAST_SEEN');
    await online(dave, true);
    expect(await presence(bob, withDave)).toEqual({ online: false, last_seen_at: null });
  });

  it('only the two people of a direct chat ask, and blocking hides everything', async () => {
    await expect(presence(dave, direct)).rejects.toThrow(/forbidden/);
    await settings(carol, 'EVERYONE', 'EVERYONE');
    await online(carol, true);
    expect((await presence(bob, direct)).online).toBe(true);
    await call(db, carol, 'insert into public.blocks (blocker_id, blocked_id) values ($1, $2)', [
      carol,
      bob,
    ]);
    expect(await presence(bob, direct)).toEqual({ online: false, last_seen_at: null });
  });

  it('bad choices are refused and the times cannot be read directly', async () => {
    await expect(settings(bob, 'FRIENDS', 'EVERYONE')).rejects.toThrow(/last seen must be/);
    await expect(settings(bob, 'EVERYONE', 'NOBODY')).rejects.toThrow(/online must be/);
    await expect(call(db, bob, 'select * from private.presence')).rejects.toThrow();
  });
});
