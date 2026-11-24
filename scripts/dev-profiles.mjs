// Developer helper: gives every email test user a DutyLink profile.
//
// DutyLink accounts are phone-based, so the sign-up trigger only creates a profile for
// users that have a phone number. Test users made in the Supabase dashboard (email +
// password) have none; this script adds the missing profile row for them, so they can use
// the debug-only "Developer sign-in" in the app. Users created any other way (for example
// by someone calling the sign-up API with an email) get no profile and can do nothing.
//
// Usage: pnpm dev:profiles            (needs SUPABASE_DB_URL in supabase/.env)
import { existsSync } from 'node:fs';
import { resolve } from 'node:path';
import pg from 'pg';

const envFile = resolve('supabase/.env');
if (existsSync(envFile)) process.loadEnvFile(envFile);
const url = process.env.SUPABASE_DB_URL;
if (!url || url.includes('YOUR-PASSWORD')) {
  console.error('SUPABASE_DB_URL is missing. Set it in supabase/.env.');
  process.exit(1);
}

const client = new pg.Client({ connectionString: url, ssl: { rejectUnauthorized: false } });
await client.connect();
try {
  const { rows } = await client.query(`
    insert into public.profiles (id, phone_e164, display_name)
    select u.id, 'dev:' || u.email,
           coalesce(nullif(initcap(split_part(u.email, '@', 1)), ''), 'Developer')
      from auth.users u
     where u.email is not null
       and (u.phone is null or u.phone = '')
       and not exists (select 1 from public.profiles p where p.id = u.id)
    returning phone_e164, display_name`);
  if (rows.length === 0) console.log('Nothing to do: every email user already has a profile.');
  for (const r of rows)
    console.log(`Created profile for ${r.phone_e164.slice(4)} (name "${r.display_name}")`);
} finally {
  await client.end();
}
