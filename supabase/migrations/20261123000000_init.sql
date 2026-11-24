-- Phase 0: foundation. See docs/SPEC.md section 6 for the full data model (added phase by phase).
-- Rules: every table has RLS enabled; all times are stored in UTC (timestamptz).

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Health check used by the mobile app ("API connected")
-- ---------------------------------------------------------------------------
create or replace function public.health()
returns jsonb
language sql
stable
set search_path = ''
as $$
  select jsonb_build_object(
    'status', 'ok',
    'service', 'dutylink-supabase',
    'version', '1',
    'time', to_char(now() at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')
  );
$$;

grant execute on function public.health() to anon, authenticated;

-- ---------------------------------------------------------------------------
-- profiles: one row per auth user (replaces the Prisma "User" model)
-- ---------------------------------------------------------------------------
create table public.profiles (
  id            uuid primary key references auth.users (id) on delete cascade,
  phone_e164    text not null unique,
  -- SHA-256(E.164 + pepper); filled by a trigger in Phase 1 (contact discovery).
  phone_hash    text unique,
  display_name  text not null default '',
  photo_url     text,
  about         text,
  locale        text not null default 'en',
  deleted_at    timestamptz,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

alter table public.profiles enable row level security;

-- A user can read and edit only their own profile. Other users are found through
-- security-definer RPCs added in Phase 1 (contacts match), never by direct table reads.
create policy "profiles: read own"
  on public.profiles for select
  to authenticated
  using (id = (select auth.uid()));

create policy "profiles: update own"
  on public.profiles for update
  to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- Defense in depth: Supabase grants broad table privileges by default and relies on RLS.
-- Take everything away and grant back only what the app needs. Phone and hash are
-- system-managed, so only these columns can be changed. No insert/delete from the app.
revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (display_name, photo_url, about, locale) on public.profiles to authenticated;

-- ---------------------------------------------------------------------------
-- Create the profile automatically when a user verifies their phone
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, phone_e164)
  values (new.id, '+' || ltrim(coalesce(new.phone, ''), '+'));
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row
  when (new.phone is not null and new.phone <> '')
  execute function public.handle_new_user();
