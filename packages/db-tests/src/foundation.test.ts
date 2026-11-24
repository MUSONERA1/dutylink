import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, asAnon, asUser, createTestDb, createUser } from './harness';

describe('Phase 0 foundation migration', () => {
  let db: PGlite;
  let alice: string;
  let bob: string;

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
  });

  afterAll(async () => {
    await db.close();
  });

  it('health() works for signed-out users and returns the expected shape', async () => {
    await asAnon(db);
    const res = await db.query<{ health: { status: string; time: string } }>(
      'select public.health()',
    );
    expect(res.rows[0].health.status).toBe('ok');
    expect(new Date(res.rows[0].health.time).toString()).not.toBe('Invalid Date');
  });

  it('creates a profile with an E.164 phone when a phone user is created', async () => {
    await asAdmin(db);
    const res = await db.query<{ id: string; phone_e164: string }>(
      'select id, phone_e164 from public.profiles order by phone_e164',
    );
    expect(res.rows.map((r) => r.phone_e164)).toEqual(['+250788000001', '+250788000002']);
  });

  it('does not create a profile for auth users without a phone', async () => {
    await createUser(db, null);
    const res = await db.query<{ n: number }>('select count(*)::int as n from public.profiles');
    expect(res.rows[0].n).toBe(2);
  });

  it('lets a user read only their own profile', async () => {
    await asUser(db, alice);
    const res = await db.query<{ id: string }>('select id from public.profiles');
    expect(res.rows).toEqual([{ id: alice }]);
  });

  it('hides all profiles from signed-out users', async () => {
    await asAnon(db);
    await expect(db.query('select * from public.profiles')).rejects.toThrow(/permission denied/);
  });

  it('lets a user edit their own display name, about and locale', async () => {
    await asUser(db, alice);
    const res = await db.query<{ display_name: string }>(
      `update public.profiles set display_name = 'Alice', about = 'On duty', locale = 'rw'
       where id = $1 returning display_name`,
      [alice],
    );
    expect(res.rows[0].display_name).toBe('Alice');
  });

  it('does not let a user change their phone number or hash', async () => {
    await asUser(db, alice);
    await expect(
      db.query(`update public.profiles set phone_e164 = '+250788999999' where id = $1`, [alice]),
    ).rejects.toThrow(/permission denied/);
    await expect(
      db.query(`update public.profiles set phone_hash = 'x' where id = $1`, [alice]),
    ).rejects.toThrow(/permission denied/);
  });

  it("does not let a user edit someone else's profile", async () => {
    await asUser(db, alice);
    const res = await db.query(
      `update public.profiles set display_name = 'Hacked' where id = $1 returning id`,
      [bob],
    );
    expect(res.rows).toHaveLength(0);
    await asAdmin(db);
    const check = await db.query<{ display_name: string }>(
      'select display_name from public.profiles where id = $1',
      [bob],
    );
    expect(check.rows[0].display_name).toBe('');
  });

  it('does not let users delete profiles', async () => {
    await asUser(db, alice);
    await expect(db.query('delete from public.profiles where id = $1', [alice])).rejects.toThrow();
  });

  it('keeps updated_at current on change', async () => {
    await asAdmin(db);
    const before = await db.query<{ updated_at: string }>(
      'select updated_at from public.profiles where id = $1',
      [alice],
    );
    await new Promise((r) => setTimeout(r, 15));
    await asUser(db, alice);
    await db.query(`update public.profiles set about = 'Changed' where id = $1`, [alice]);
    await asAdmin(db);
    const after = await db.query<{ updated_at: string }>(
      'select updated_at from public.profiles where id = $1',
      [alice],
    );
    expect(new Date(after.rows[0].updated_at).getTime()).toBeGreaterThan(
      new Date(before.rows[0].updated_at).getTime(),
    );
  });
});
