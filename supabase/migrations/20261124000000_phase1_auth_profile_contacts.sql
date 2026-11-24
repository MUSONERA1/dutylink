-- Phase 1: authentication, profile, contact discovery, blocking, devices, account deletion.
-- Spec: docs/SPEC.md 5.1 (FR-1..FR-6) and section 9 (security, privacy).

-- ---------------------------------------------------------------------------
-- Private schema: server-only data. Not exposed through the API, no client access.
-- ---------------------------------------------------------------------------
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create table private.secrets (
  name  text primary key,
  value text not null
);
revoke all on private.secrets from public, anon, authenticated;

-- Server pepper for phone hashes (spec: "SHA-256 with server pepper"). Random, generated once here.
insert into private.secrets (name, value)
values ('phone_pepper', replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''))
on conflict (name) do nothing;

-- SHA-256(E.164 || pepper), hex. Only callable by the database owner (security-definer functions).
create function private.phone_hash(e164 text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select encode(
    sha256(convert_to(e164 || (select value from private.secrets where name = 'phone_pepper'), 'UTF8')),
    'hex'
  );
$$;
revoke all on function private.phone_hash(text) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- profiles: validation + hash on signup + only active users can edit
-- ---------------------------------------------------------------------------
alter table public.profiles
  add constraint profiles_display_name_len check (char_length(display_name) <= 60),
  add constraint profiles_about_len check (about is null or char_length(about) <= 200),
  add constraint profiles_locale_valid check (locale in ('en', 'rw', 'fr'));

comment on column public.profiles.photo_url is
  'Storage path inside the private "avatars" bucket (e.g. <user id>/avatar.jpg), not a URL. Clients create signed URLs.';

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  e164 text := '+' || ltrim(coalesce(new.phone, ''), '+');
begin
  insert into public.profiles (id, phone_e164, phone_hash)
  values (new.id, e164, private.phone_hash(e164));
  return new;
end;
$$;

update public.profiles
   set phone_hash = private.phone_hash(phone_e164)
 where phone_hash is null and deleted_at is null;

drop policy "profiles: update own" on public.profiles;
create policy "profiles: update own"
  on public.profiles for update
  to authenticated
  using (id = (select auth.uid()) and deleted_at is null)
  with check (id = (select auth.uid()) and deleted_at is null);

-- ---------------------------------------------------------------------------
-- blocks (FR-5): a blocked user cannot find the blocker, and vice versa
-- ---------------------------------------------------------------------------
create table public.blocks (
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

alter table public.blocks enable row level security;

create policy "blocks: read own"
  on public.blocks for select to authenticated
  using (blocker_id = (select auth.uid()));

create policy "blocks: create own"
  on public.blocks for insert to authenticated
  with check (blocker_id = (select auth.uid()));

create policy "blocks: delete own"
  on public.blocks for delete to authenticated
  using (blocker_id = (select auth.uid()));

revoke all on public.blocks from anon, authenticated;
grant select, insert, delete on public.blocks to authenticated;

-- Names of the people I blocked (profiles are otherwise private).
create function public.list_blocked_users()
returns table (id uuid, display_name text, photo_url text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  return query
    select p.id, p.display_name, p.photo_url
      from public.blocks b
      join public.profiles p on p.id = b.blocked_id
     where b.blocker_id = auth.uid()
     order by b.created_at desc;
end;
$$;
revoke all on function public.list_blocked_users() from public, anon;
grant execute on function public.list_blocked_users() to authenticated;

-- ---------------------------------------------------------------------------
-- Contact discovery (FR-4, FR-5)
-- The app sends the phone numbers from the address book (normalised to E.164) over TLS.
-- The server hashes them with the secret pepper, compares, returns the matches and stores
-- nothing. Because the pepper never leaves the server, hashes alone cannot be pre-computed.
-- ---------------------------------------------------------------------------
create table private.match_calls (
  user_id   uuid not null,
  called_at timestamptz not null default now()
);
create index match_calls_user_time on private.match_calls (user_id, called_at desc);
revoke all on private.match_calls from public, anon, authenticated;

create function public.match_contacts(phones text[])
returns table (id uuid, display_name text, photo_url text, about text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  hashes text[];
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if phones is null or coalesce(array_length(phones, 1), 0) = 0 then
    return;
  end if;
  if array_length(phones, 1) > 5000 then
    raise exception 'too many numbers in one request (max 5000)' using errcode = '54000';
  end if;

  -- Anti-enumeration throttle: at most 30 lookups per hour per user.
  delete from private.match_calls where called_at < now() - interval '1 day';
  if (select count(*) from private.match_calls
       where user_id = me and called_at > now() - interval '1 hour') >= 30 then
    raise exception 'too many contact lookups, try again later' using errcode = '54000';
  end if;
  insert into private.match_calls (user_id) values (me);

  select array_agg(distinct private.phone_hash(p))
    into hashes
    from unnest(phones) as p
   where p ~ '^\+[1-9][0-9]{6,14}$';

  if hashes is null then
    return;
  end if;

  return query
    select pr.id, pr.display_name, pr.photo_url, pr.about
      from public.profiles pr
     where pr.phone_hash = any (hashes)
       and pr.id <> me
       and pr.deleted_at is null
       and pr.display_name <> ''
       and not exists (
         select 1 from public.blocks b
          where (b.blocker_id = me and b.blocked_id = pr.id)
             or (b.blocker_id = pr.id and b.blocked_id = me)
       )
     order by pr.display_name;
end;
$$;
revoke all on function public.match_contacts(text[]) from public, anon;
grant execute on function public.match_contacts(text[]) to authenticated;

-- ---------------------------------------------------------------------------
-- Devices (push tokens). A token belongs to whoever signed in last on that device.
-- ---------------------------------------------------------------------------
create table public.devices (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references public.profiles (id) on delete cascade,
  push_token   text not null unique,
  platform     text not null check (platform in ('android', 'ios', 'web')),
  last_seen_at timestamptz not null default now(),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
create index devices_user on public.devices (user_id);

create trigger devices_set_updated_at
  before update on public.devices
  for each row execute function public.set_updated_at();

alter table public.devices enable row level security;

create policy "devices: read own"
  on public.devices for select to authenticated
  using (user_id = (select auth.uid()));

revoke all on public.devices from anon, authenticated;
grant select on public.devices to authenticated;

create function public.register_device(p_token text, p_platform text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if p_token is null or char_length(p_token) not between 10 and 4096 then
    raise exception 'invalid push token' using errcode = '22023';
  end if;
  insert into public.devices (user_id, push_token, platform)
  values (auth.uid(), p_token, p_platform)
  on conflict (push_token)
  do update set user_id = excluded.user_id, platform = excluded.platform, last_seen_at = now();
end;
$$;
revoke all on function public.register_device(text, text) from public, anon;
grant execute on function public.register_device(text, text) to authenticated;

create function public.unregister_device(p_token text)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.devices where push_token = p_token and user_id = auth.uid();
$$;
revoke all on function public.unregister_device(text) from public, anon;
grant execute on function public.unregister_device(text) to authenticated;

-- ---------------------------------------------------------------------------
-- Account deletion (FR-6): remove personal data, keep an anonymised "Former member"
-- row so later schedule history still has something to point at.
-- ---------------------------------------------------------------------------
create function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;

  update public.profiles
     set display_name = 'Former member',
         photo_url    = null,
         about        = null,
         phone_e164   = 'deleted:' || me::text,
         phone_hash   = null,
         deleted_at   = now()
   where id = me;

  delete from public.blocks  where blocker_id = me or blocked_id = me;
  delete from public.devices where user_id = me;
  delete from storage.objects
   where bucket_id = 'avatars' and (storage.foldername(name))[1] = me::text;

  -- Sign the user out everywhere and free the phone number for a future new registration.
  delete from auth.refresh_tokens where user_id = me::text;
  delete from auth.sessions where user_id = me;
  update auth.users
     set phone = null,
         phone_confirmed_at = null,
         banned_until = 'infinity',
         raw_user_meta_data = '{}'::jsonb
   where id = me;
end;
$$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- ---------------------------------------------------------------------------
-- Storage: private "avatars" bucket, each user may touch only their own folder.
-- (Group mates will be allowed to read each other's photos in Phase 2.)
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy "avatars: read own folder"
  on storage.objects for select to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "avatars: upload to own folder"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "avatars: replace in own folder"
  on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "avatars: delete from own folder"
  on storage.objects for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
