import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, asAnon, asUser, createTestDb, createUser } from './harness';
import { call, setName } from './helpers';

describe('Phase 60: codes by email, the phone number attached after the email is confirmed', () => {
  let db: PGlite;
  let ann: string;
  let bob: string;

  /** An account created with an email (no phone yet), as Supabase Auth makes it. */
  const emailUser = async (email: string, confirmed: boolean, fullName = '') => {
    await asAdmin(db);
    const r = await db.query<{ id: string }>(
      `insert into auth.users (email, email_confirmed_at, raw_user_meta_data)
       values ($1, case when $2 then now() end, jsonb_build_object('full_name', $3::text))
       returning id`,
      [email, confirmed, fullName],
    );
    return r.rows[0].id;
  };
  const claim = (as: string, phone: string) =>
    call(db, as, 'select public.claim_my_phone($1)', [phone]);

  beforeAll(async () => {
    db = await createTestDb();
    bob = await createUser(db, '250788000002');
    await setName(db, bob, 'Bob');
    ann = await emailUser('ann@example.rw', true, '  Ann   Uwase ');
  });
  afterAll(async () => {
    await db.close();
  });

  it('an email account gets no profile until it has a number', async () => {
    await asAdmin(db);
    const r = await db.query('select 1 from public.profiles where id = $1', [ann]);
    expect(r.rows).toHaveLength(0);
  });

  it('a number already used by another account is refused', async () => {
    await expect(claim(ann, '+250788000002')).rejects.toThrow(/phone_taken/);
  });

  it('a wrong number is refused', async () => {
    await expect(claim(ann, '0788')).rejects.toThrow(/invalid phone number/);
  });

  it('attaches the number: confirmed for logging in, the profile made with the full names', async () => {
    await claim(ann, '+250 788 000 001');
    await asAdmin(db);
    const u = await db.query<{ phone: string; confirmed: boolean }>(
      'select phone, phone_confirmed_at is not null as confirmed from auth.users where id = $1',
      [ann],
    );
    expect(u.rows[0]).toEqual({ phone: '250788000001', confirmed: true });
    const p = await db.query<{ phone_e164: string; display_name: string; hashed: boolean }>(
      'select phone_e164, display_name, phone_hash is not null as hashed from public.profiles where id = $1',
      [ann],
    );
    expect(p.rows[0]).toEqual({
      phone_e164: '+250788000001',
      display_name: 'Ann Uwase',
      hashed: true,
    });
  });

  it('others find the person by the number, as with any account', async () => {
    const rows = await call<{ id: string; display_name: string }>(
      db,
      bob,
      'select id, display_name from public.match_contacts($1::text[])',
      [['+250788000001']],
    );
    expect(rows).toEqual([{ id: ann, display_name: 'Ann Uwase' }]);
  });

  it('asking again with the same number is fine; changing it here is not', async () => {
    await expect(claim(ann, '+250788000001')).resolves.toBeDefined();
    await expect(claim(ann, '+250788000009')).rejects.toThrow(/already has a phone number/);
  });

  it('the email must be confirmed first', async () => {
    const eve = await emailUser('eve@example.rw', false);
    await expect(claim(eve, '+250788000005')).rejects.toThrow(/confirm the email first/);
  });

  it('only signed-in people can call it', async () => {
    await asAnon(db);
    await expect(db.query(`select public.claim_my_phone('+250788000006')`)).rejects.toThrow(
      /permission denied/,
    );
    await asUser(db, ann);
  });
});
