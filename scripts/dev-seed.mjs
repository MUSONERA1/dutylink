// Developer helper: fills the Supabase project with fake test data for manual testing.
//
// It works on the email test users created in the Supabase dashboard (Authentication >
// Users > Add user). It never creates logins itself. Safe to run again: it only adds what
// is missing.
//
//   pnpm dev:seed
//
// Creates (for the first users found, oldest first):
//   - profiles for email users without one (names: Alice Admin, Bob Leader, ...)
//   - group "Kigali Station": user 1 is the admin, the others are members;
//     roles "Leader 1" (scheduler) and "Leader 2" (welfare); ranks and tags
//   - group "Night Patrol": user 2 is the admin and has invited user 1 (an invitation to accept)
//   - community "Kigali Police": user 1 is its admin; both groups are inside it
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

const DEMO_NAMES = ['Alice Admin', 'Bob Leader', 'Carol Welfare', 'Dave Member', 'Erin Member'];

const client = new pg.Client({ connectionString: url, ssl: { rejectUnauthorized: false } });
await client.connect();
const q = (sql, params) => client.query(sql, params);

try {
  // 1. Profiles for email users that have none (same rule as dev-profiles.mjs).
  await q(`
    insert into public.profiles (id, phone_e164, display_name)
    select u.id, 'dev:' || u.email, coalesce(nullif(initcap(split_part(u.email, '@', 1)), ''), 'Developer')
      from auth.users u
     where u.email is not null and (u.phone is null or u.phone = '')
       and not exists (select 1 from public.profiles p where p.id = u.id)`);

  const { rows: users } = await q(
    `
    select u.id, u.email, p.display_name
      from auth.users u join public.profiles p on p.id = u.id
     where u.email is not null and (u.phone is null or u.phone = '')
       and u.email like $1
     order by u.created_at limit 5`,
    [process.env.DEV_EMAIL_LIKE ?? '%'],
  );

  if (users.length === 0) {
    console.log('No email test users found. Create some in the Supabase dashboard first:');
    console.log(
      '  Authentication > Users > Add user > Create new user (tick "Auto Confirm User").',
    );
    process.exit(0);
  }

  // 2. Friendly names, only where the name is still the automatic one.
  for (const [i, u] of users.entries()) {
    const automatic = u.email.split('@')[0].replace(/^./, (c) => c.toUpperCase());
    if (u.display_name === automatic) {
      await q('update public.profiles set display_name = $2 where id = $1', [u.id, DEMO_NAMES[i]]);
      u.display_name = DEMO_NAMES[i];
    }
  }

  // 3. Group "Kigali Station"
  const [admin, ...others] = users;
  let g = (
    await q(`select id from public.groups where name = 'Kigali Station' and admin_user_id = $1`, [
      admin.id,
    ])
  ).rows[0];
  if (!g) {
    g = (
      await q(
        `insert into public.groups (name, description, admin_user_id)
         values ('Kigali Station', 'Demo group with fake data for testing', $1) returning id`,
        [admin.id],
      )
    ).rows[0];
    await q(`insert into public.group_members (group_id, user_id) values ($1, $2)`, [
      g.id,
      admin.id,
    ]);
    console.log('Created group "Kigali Station"');
  }
  for (const u of others) {
    await q(
      `insert into public.group_members (group_id, user_id) values ($1, $2)
       on conflict (group_id, user_id) do update set status = 'ACTIVE'`,
      [g.id, u.id],
    );
  }

  const role = async (name, rank, perms) => {
    const r = await q(
      `insert into public.roles (group_id, name, rank, permissions) values ($1, $2, $3, $4::text[])
       on conflict (group_id, name) do update set rank = excluded.rank, permissions = excluded.permissions
       returning id`,
      [g.id, name, rank, perms],
    );
    return r.rows[0].id;
  };
  const leader1 = await role('Leader 1', 1, [
    'MANAGE_MEMBERS',
    'MANAGE_DUTIES',
    'SCHEDULE',
    'MANAGE_TASKS',
    'VIEW_STATS',
  ]);
  const leader2 = await role('Leader 2', 2, ['HANDLE_REQUESTS', 'VIEW_STATS']);

  const set = (u, roleId, rank, tags) =>
    q(
      `update public.group_members set role_id = $3, rank_title = $4, qualification_tags = $5::text[]
        where group_id = $1 and user_id = $2`,
      [g.id, u.id, roleId, rank, tags],
    );
  if (others[0]) await set(others[0], leader1, 'Sergeant', ['Armed']);
  if (others[1]) await set(others[1], leader2, 'Corporal', []);
  if (others[2]) await set(others[2], null, 'Constable', ['Driver']);
  if (others[3]) await set(others[3], null, 'Constable', ['Armed', 'Driver']);

  // 4. Group "Night Patrol" run by user 2, with a pending invitation for user 1.
  if (others[0]) {
    const owner = others[0];
    let n = (
      await q(`select id from public.groups where name = 'Night Patrol' and admin_user_id = $1`, [
        owner.id,
      ])
    ).rows[0];
    if (!n) {
      n = (
        await q(
          `insert into public.groups (name, description, admin_user_id, timezone)
           values ('Night Patrol', 'Second demo group', $1, 'Africa/Kigali') returning id`,
          [owner.id],
        )
      ).rows[0];
      await q(`insert into public.group_members (group_id, user_id) values ($1, $2)`, [
        n.id,
        owner.id,
      ]);
      console.log('Created group "Night Patrol"');
    }
    const member = (
      await q(
        `select 1 from public.group_members where group_id = $1 and user_id = $2 and status = 'ACTIVE'`,
        [n.id, admin.id],
      )
    ).rowCount;
    if (!member) {
      await q(
        `insert into public.invitations (group_id, invited_user_id, invited_by_id)
         values ($1, $2, $3) on conflict (group_id, invited_user_id) where status = 'PENDING' do nothing`,
        [n.id, admin.id, owner.id],
      );
    }
  }

  // 5. Community "Kigali Police": user 1 is its admin and both demo groups belong to it.
  let community = (
    await q(`select id from public.communities where name = 'Kigali Police' and created_by = $1`, [
      admin.id,
    ])
  ).rows[0];
  if (!community) {
    community = (
      await q(
        `insert into public.communities (name, description, created_by)
         values ('Kigali Police', 'Demo organisation with fake data', $1) returning id`,
        [admin.id],
      )
    ).rows[0];
    await q(
      `insert into public.community_admins (community_id, user_id, is_creator) values ($1, $2, true)`,
      [community.id, admin.id],
    );
    console.log('Created community "Kigali Police"');
  }
  await q(
    `update public.groups set community_id = $1
      where community_id is null and name in ('Kigali Station', 'Night Patrol')
        and admin_user_id = any ($2::uuid[])`,
    [community.id, users.map((u) => u.id)],
  );

  // 6. Saved duties for "Kigali Station": created once, reused by every schedule.
  const hasDuties = (await q(`select 1 from public.duties where group_id = $1 limit 1`, [g.id]))
    .rowCount;
  if (!hasDuties) {
    const duty = async (name, color) =>
      (
        await q(
          `insert into public.duties (group_id, name, color, start_date, created_by)
           values ($1, $2, $3, current_date, $4) returning id`,
          [g.id, name, color, admin.id],
        )
      ).rows[0].id;
    const post = async (dutyId, name, rrule) =>
      (
        await q(
          `insert into public.posts (duty_id, group_id, name, rrule, starts_on)
           values ($1, $2, $3, $4, current_date) returning id`,
          [dutyId, g.id, name, rrule],
        )
      ).rows[0].id;
    const shift = (postId, name, start, end, manpower) =>
      q(
        `insert into public.shifts (post_id, group_id, name, start_time, end_time, manpower)
         values ($1, $2, $3, $4, $5, $6)`,
        [postId, g.id, name, start, end, manpower],
      );
    const security = await duty('Station Security', '#1B3168');
    const gate = await post(security, 'Main Gate', 'FREQ=DAILY');
    await shift(gate, 'Shift 1', '06:00', '14:00', 2);
    await shift(gate, 'Shift 2', '14:00', '22:00', 2);
    await shift(gate, 'Shift 3', '22:00', '06:00', 1);
    const patrol = await post(security, 'Patrol', 'FREQ=WEEKLY;INTERVAL=3;BYDAY=TU');
    await shift(patrol, 'Night', '22:00', '06:00', 2);
    const front = await duty('Front Desk', '#2E7D32');
    const desk = await post(front, 'Reception', 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR');
    await shift(desk, 'Morning', '08:00', '12:00', 1);
    await shift(desk, 'Afternoon', '12:00', '17:00', 1);
    console.log('Created demo duties: Station Security (Main Gate, Patrol), Front Desk');
  }

  console.log('\nTest accounts (sign in with "Developer sign-in" on the phone):');
  for (const [i, u] of users.entries()) {
    const what =
      i === 0
        ? 'admin of Kigali Station + community admin of Kigali Police, invited to Night Patrol'
        : `member of Kigali Station${i === 1 ? ' (Leader 1, Sergeant), admin of Night Patrol' : i === 2 ? ' (Leader 2, Corporal)' : ''}`;
    console.log(`  ${u.email.padEnd(26)} ${u.display_name.padEnd(14)} ${what}`);
  }
  if (users.length < 3)
    console.log('\nTip: add more users in the dashboard (user3@test.com, ...) and run this again.');
} finally {
  await client.end();
}
