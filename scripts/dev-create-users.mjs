// Developer helper: creates e-mail test users (dl1@test.com ... dl5@test.com) in the Supabase
// project so the app can be tried without real phone numbers. Safe to run again.
//
//   DEV_TEST_PASSWORD=... node scripts/dev-create-users.mjs
//   DEV_EMAIL_LIKE='dl%@test.com' pnpm dev:seed
//
// Test accounts only: never run this against a project with real people.
import { existsSync } from 'node:fs';
import { resolve } from 'node:path';
import pg from 'pg';

const envFile = resolve('supabase/.env');
if (existsSync(envFile)) process.loadEnvFile(envFile);
const url = process.env.SUPABASE_DB_URL;
const password = process.env.DEV_TEST_PASSWORD;
if (!url || !password) {
  console.error('Set SUPABASE_DB_URL (supabase/.env) and DEV_TEST_PASSWORD.');
  process.exit(1);
}
const client = new pg.Client({ connectionString: url, ssl: { rejectUnauthorized: false } });
await client.connect();
try {
  for (let i = 1; i <= 5; i++) {
    const email = `dl${i}@test.com`;
    const { rowCount } = await client.query(
      `insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
                               raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
                               confirmation_token, recovery_token, email_change, email_change_token_new)
       select '00000000-0000-0000-0000-000000000000', gen_random_uuid(), 'authenticated', 'authenticated',
              $1::text, crypt($2::text, gen_salt('bf')), now(),
              '{"provider":"email","providers":["email"]}', '{}', now(), now(), '', '', '', ''
        where not exists (select 1 from auth.users where email = $1::text)`,
      [email, password],
    );
    await client.query(
      `insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at)
       select gen_random_uuid(), u.id, u.id::text, 'email',
              jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true), now(), now(), now()
         from auth.users u
        where u.email = $1::text and not exists (select 1 from auth.identities i where i.user_id = u.id)`,
      [email],
    );
    console.log(`${email}: ${rowCount ? 'created' : 'already existed'}`);
  }
} finally {
  await client.end();
}
