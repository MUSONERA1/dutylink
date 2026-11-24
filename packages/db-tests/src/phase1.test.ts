import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, asAnon, asUser, createTestDb, createUser } from './harness';

async function setName(db: PGlite, id: string, name: string) {
  await asAdmin(db);
  await db.query('update public.profiles set display_name = $2 where id = $1', [id, name]);
}

async function match(db: PGlite, as: string, phones: string[]) {
  await asUser(db, as);
  const res = await db.query<{ id: string; display_name: string }>(
    'select id, display_name from public.match_contacts($1::text[])',
    [phones],
  );
  return res.rows;
}

describe('Phase 1: contact discovery, blocking, devices, deletion, storage', () => {
  let db: PGlite;
  let alice: string;
  let bob: string;
  let carol: string;

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    await createUser(db, '250788000004'); // never finishes profile setup (empty name)
    await setName(db, alice, 'Alice');
    await setName(db, bob, 'Bob');
    await setName(db, carol, 'Carol');
    // dave has not finished profile setup (empty display name)
  });

  afterAll(async () => {
    await db.close();
  });

  describe('phone hash', () => {
    it('is set on signup, is not the raw number, and is unique per user', async () => {
      await asAdmin(db);
      const res = await db.query<{ phone_e164: string; phone_hash: string }>(
        'select phone_e164, phone_hash from public.profiles where id in ($1, $2)',
        [alice, bob],
      );
      const hashes = res.rows.map((r) => r.phone_hash);
      expect(hashes.every((h) => /^[0-9a-f]{64}$/.test(h))).toBe(true);
      expect(new Set(hashes).size).toBe(2);
      expect(hashes.join('')).not.toContain('250788');
    });

    it('cannot be computed or read by app users (pepper stays server-side)', async () => {
      await asUser(db, alice);
      await expect(db.query(`select private.phone_hash('+250788000002')`)).rejects.toThrow(
        /permission denied/,
      );
      await expect(db.query('select * from private.secrets')).rejects.toThrow(/permission denied/);
    });
  });

  describe('match_contacts', () => {
    it('finds registered contacts by E.164 number and nobody else', async () => {
      const rows = await match(db, alice, ['+250788000002', '+250788000003', '+250799999999']);
      expect(rows.map((r) => r.display_name)).toEqual(['Bob', 'Carol']);
    });

    it('does not return the caller, or users who have not set up a profile', async () => {
      const rows = await match(db, alice, ['+250788000001', '+250788000004']);
      expect(rows).toEqual([]);
    });

    it('does not reveal a user to someone who does not have their number', async () => {
      const rows = await match(db, bob, ['+250788000003']);
      expect(rows.map((r) => r.display_name)).toEqual(['Carol']);
      const none = await match(db, carol, ['+250700000000']);
      expect(none).toEqual([]);
    });

    it('ignores malformed numbers instead of failing', async () => {
      const rows = await match(db, alice, ['0788000002', 'not a number', '', '+250788000002']);
      expect(rows.map((r) => r.display_name)).toEqual(['Bob']);
    });

    it('returns nothing for an empty list', async () => {
      expect(await match(db, alice, [])).toEqual([]);
    });

    it('rejects signed-out callers', async () => {
      await asAnon(db);
      await expect(
        db.query(`select * from public.match_contacts(array['+250788000002'])`),
      ).rejects.toThrow(/permission denied/);
    });

    it('rejects oversized requests', async () => {
      const many = Array.from({ length: 5001 }, (_, i) => `+2507${String(i).padStart(8, '0')}`);
      await expect(match(db, alice, many)).rejects.toThrow(/too many numbers/);
    });

    it('throttles repeated lookups (anti-enumeration)', async () => {
      await asAdmin(db);
      await db.query('delete from private.match_calls');
      const erin = await createUser(db, '250788000009');
      await setName(db, erin, 'Erin');
      for (let i = 0; i < 30; i++) await match(db, erin, ['+250788000001']);
      await expect(match(db, erin, ['+250788000001'])).rejects.toThrow(/too many contact lookups/);
      await asAdmin(db);
      await db.query('delete from private.match_calls');
    });
  });

  describe('blocking', () => {
    it('lets a user block and unblock, and lists blocked users with names', async () => {
      await asUser(db, alice);
      await db.query('insert into public.blocks (blocker_id, blocked_id) values ($1, $2)', [
        alice,
        bob,
      ]);
      const list = await db.query<{ display_name: string }>(
        'select * from public.list_blocked_users()',
      );
      expect(list.rows.map((r) => r.display_name)).toEqual(['Bob']);
      await db.query('delete from public.blocks where blocker_id = $1 and blocked_id = $2', [
        alice,
        bob,
      ]);
      const after = await db.query('select * from public.list_blocked_users()');
      expect(after.rows).toHaveLength(0);
    });

    it('hides the blocker from the blocked user, and the blocked user from the blocker', async () => {
      await asUser(db, alice);
      await db.query('insert into public.blocks (blocker_id, blocked_id) values ($1, $2)', [
        alice,
        bob,
      ]);
      expect(await match(db, alice, ['+250788000002'])).toEqual([]);
      expect(await match(db, bob, ['+250788000001'])).toEqual([]);
      await asUser(db, alice);
      await db.query('delete from public.blocks where blocker_id = $1', [alice]);
      expect((await match(db, bob, ['+250788000001'])).map((r) => r.display_name)).toEqual([
        'Alice',
      ]);
    });

    it('does not let a user block on behalf of someone else', async () => {
      await asUser(db, alice);
      await expect(
        db.query('insert into public.blocks (blocker_id, blocked_id) values ($1, $2)', [
          bob,
          carol,
        ]),
      ).rejects.toThrow(/row-level security/);
    });

    it('does not allow blocking yourself', async () => {
      await asUser(db, alice);
      await expect(
        db.query('insert into public.blocks (blocker_id, blocked_id) values ($1, $1)', [alice]),
      ).rejects.toThrow(/check constraint/);
    });

    it('lets users see only their own blocks', async () => {
      await asUser(db, bob);
      await db.query('insert into public.blocks (blocker_id, blocked_id) values ($1, $2)', [
        bob,
        carol,
      ]);
      await asUser(db, alice);
      const res = await db.query('select * from public.blocks');
      expect(res.rows).toHaveLength(0);
      await asUser(db, bob);
      await db.query('delete from public.blocks where blocker_id = $1', [bob]);
    });

    it('denies signed-out users', async () => {
      await asAnon(db);
      await expect(db.query('select * from public.blocks')).rejects.toThrow(/permission denied/);
      await expect(db.query('select * from public.list_blocked_users()')).rejects.toThrow(
        /permission denied/,
      );
    });
  });

  describe('profile validation', () => {
    it('rejects an over-long name and an unsupported locale', async () => {
      await asUser(db, alice);
      await expect(
        db.query('update public.profiles set display_name = $2 where id = $1', [
          alice,
          'x'.repeat(61),
        ]),
      ).rejects.toThrow(/profiles_display_name_len/);
      await expect(
        db.query(`update public.profiles set locale = 'xx' where id = $1`, [alice]),
      ).rejects.toThrow(/profiles_locale_valid/);
    });
  });

  describe('devices (push tokens)', () => {
    const token = 'fcm-token-abcdefghijklmnop';

    it('registers a device for the signed-in user', async () => {
      await asUser(db, alice);
      await db.query('select public.register_device($1, $2)', [token, 'android']);
      const res = await db.query<{ user_id: string }>('select user_id from public.devices');
      expect(res.rows).toEqual([{ user_id: alice }]);
    });

    it('moves the token to the next user who signs in on that device', async () => {
      await asUser(db, bob);
      await db.query('select public.register_device($1, $2)', [token, 'android']);
      const mine = await db.query('select * from public.devices');
      expect(mine.rows).toHaveLength(1);
      await asUser(db, alice);
      expect((await db.query('select * from public.devices')).rows).toHaveLength(0);
    });

    it("unregisters only the caller's own token", async () => {
      await asUser(db, alice);
      await db.query('select public.unregister_device($1)', [token]);
      await asUser(db, bob);
      expect((await db.query('select * from public.devices')).rows).toHaveLength(1);
      await db.query('select public.unregister_device($1)', [token]);
      expect((await db.query('select * from public.devices')).rows).toHaveLength(0);
    });

    it('rejects bad tokens and platforms, and direct table writes', async () => {
      await asUser(db, alice);
      await expect(
        db.query('select public.register_device($1, $2)', ['short', 'android']),
      ).rejects.toThrow(/invalid push token/);
      await expect(
        db.query('select public.register_device($1, $2)', [token, 'windows']),
      ).rejects.toThrow(/check constraint/);
      await expect(
        db.query(
          `insert into public.devices (user_id, push_token, platform) values ($1, $2, 'android')`,
          [alice, token],
        ),
      ).rejects.toThrow(/permission denied/);
    });

    it('denies signed-out users', async () => {
      await asAnon(db);
      await expect(
        db.query('select public.register_device($1, $2)', [token, 'android']),
      ).rejects.toThrow(/permission denied/);
    });
  });

  describe('avatars storage', () => {
    beforeAll(async () => {
      await asAdmin(db);
    });

    it('creates a private, size-limited, image-only bucket', async () => {
      await asAdmin(db);
      const res = await db.query<{
        public: boolean;
        file_size_limit: string;
        allowed_mime_types: string[];
      }>(
        `select public, file_size_limit, allowed_mime_types from storage.buckets where id = 'avatars'`,
      );
      expect(res.rows[0].public).toBe(false);
      expect(Number(res.rows[0].file_size_limit)).toBe(5 * 1024 * 1024);
      expect(res.rows[0].allowed_mime_types).toContain('image/jpeg');
    });

    it('lets a user write and read inside their own folder', async () => {
      await asUser(db, alice);
      await db.query(`insert into storage.objects (bucket_id, name) values ('avatars', $1)`, [
        `${alice}/avatar.jpg`,
      ]);
      const res = await db.query('select name from storage.objects');
      expect(res.rows).toEqual([{ name: `${alice}/avatar.jpg` }]);
    });

    it("does not let a user write into, or read from, someone else's folder", async () => {
      await asUser(db, bob);
      await expect(
        db.query(`insert into storage.objects (bucket_id, name) values ('avatars', $1)`, [
          `${alice}/evil.jpg`,
        ]),
      ).rejects.toThrow(/row-level security/);
      const seen = await db.query('select name from storage.objects');
      expect(seen.rows).toEqual([]);
    });

    it("does not let a user delete someone else's photo", async () => {
      await asUser(db, bob);
      const res = await db.query(`delete from storage.objects where name = $1 returning name`, [
        `${alice}/avatar.jpg`,
      ]);
      expect(res.rows).toHaveLength(0);
    });
  });

  describe('delete_my_account', () => {
    let frank: string;

    beforeAll(async () => {
      frank = await createUser(db, '250788000006');
      await setName(db, frank, 'Frank');
      await asAdmin(db);
      await db.query('insert into auth.sessions (user_id) values ($1)', [frank]);
      await db.query('insert into auth.refresh_tokens (user_id) values ($1)', [frank]);
      await db.query(`update public.profiles set about = 'hello' where id = $1`, [frank]);
      await asUser(db, frank);
      await db.query('insert into public.blocks (blocker_id, blocked_id) values ($1, $2)', [
        frank,
        alice,
      ]);
      await db.query('select public.register_device($1, $2)', ['frank-device-token-1', 'ios']);
      await db.query(`insert into storage.objects (bucket_id, name) values ('avatars', $1)`, [
        `${frank}/avatar.jpg`,
      ]);
    });

    it('anonymises the profile and removes personal data', async () => {
      await asUser(db, frank);
      await db.query('select public.delete_my_account()');
      await asAdmin(db);
      const p = await db.query<Record<string, unknown>>(
        'select * from public.profiles where id = $1',
        [frank],
      );
      expect(p.rows[0]).toMatchObject({
        display_name: 'Former member',
        photo_url: null,
        about: null,
        phone_hash: null,
        phone_e164: `deleted:${frank}`,
      });
      expect(p.rows[0].deleted_at).not.toBeNull();
      const counts = await db.query<{ blocks: number; devices: number; objects: number }>(
        `select (select count(*)::int from public.blocks where blocker_id = $1) as blocks,
                (select count(*)::int from public.devices where user_id = $1) as devices,
                (select count(*)::int from storage.objects where name like $1 || '/%') as objects`,
        [frank],
      );
      expect(counts.rows[0]).toEqual({ blocks: 0, devices: 0, objects: 0 });
    });

    it('signs the user out everywhere and blocks future logins with the old identity', async () => {
      await asAdmin(db);
      const s = await db.query<{ n: number }>(
        'select count(*)::int as n from auth.sessions where user_id = $1',
        [frank],
      );
      const t = await db.query<{ n: number }>(
        'select count(*)::int as n from auth.refresh_tokens where user_id = $1',
        [frank],
      );
      expect(s.rows[0].n + t.rows[0].n).toBe(0);
      const u = await db.query<{ phone: string | null; banned_until: string }>(
        'select phone, banned_until from auth.users where id = $1',
        [frank],
      );
      expect(u.rows[0].phone).toBeNull();
      expect(u.rows[0].banned_until).not.toBeNull();
    });

    it('makes the user undiscoverable and uneditable', async () => {
      expect(await match(db, alice, ['+250788000006'])).toEqual([]);
      await asUser(db, frank);
      const res = await db.query(
        `update public.profiles set display_name = 'Back' where id = $1 returning id`,
        [frank],
      );
      expect(res.rows).toHaveLength(0);
    });

    it('lets the same phone number register again as a brand-new user', async () => {
      const again = await createUser(db, '250788000006');
      expect(again).not.toBe(frank);
      await asAdmin(db);
      const p = await db.query<{ phone_e164: string }>(
        'select phone_e164 from public.profiles where id = $1',
        [again],
      );
      expect(p.rows[0].phone_e164).toBe('+250788000006');
    });

    it('denies signed-out users', async () => {
      await asAnon(db);
      await expect(db.query('select public.delete_my_account()')).rejects.toThrow(
        /permission denied/,
      );
    });
  });
});

describe('trigger helper functions', () => {
  it('cannot be called by signed-out or signed-in users', async () => {
    const db = await createTestDb();
    const id = await createUser(db, '250788111111');
    await asAnon(db);
    await expect(db.query('select public.set_updated_at()')).rejects.toThrow(/permission denied/);
    await asUser(db, id);
    await expect(db.query('select public.handle_new_user()')).rejects.toThrow(/permission denied/);
    await asAdmin(db);
    // The trigger itself still works.
    const p = await db.query('select count(*)::int as n from public.profiles');
    expect((p.rows[0] as { n: number }).n).toBe(1);
    await db.close();
  });
});
