-- Phase 2: groups, admin, invitations and membership (guide 4.1, 4.5 V-1, 5.2, FR-6..FR-11).
-- Authorization model: tables are readable only through RLS (members only, V-1); every
-- write goes through a security-definer function that checks auth.uid() and the caller's
-- scope. Phase 3 replaces the admin-only checks with permission checks through
-- private.can_manage_members().

-- ---------------------------------------------------------------------------
-- Helpers (internal; not exposed through the API)
-- ---------------------------------------------------------------------------
create function private.uuid_or_null(v text)
returns uuid
language plpgsql
immutable
set search_path = ''
as $$
begin
  return v::uuid;
exception when others then
  return null;
end;
$$;

-- Used inside RLS policies, so the signed-in role needs EXECUTE (policies run as the caller).
grant usage on schema private to authenticated;
grant execute on function private.uuid_or_null(text) to authenticated;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table public.groups (
  id            uuid primary key default gen_random_uuid(),
  community_id  uuid, -- foreign key to communities is added in Phase 4
  name          text not null check (char_length(btrim(name)) between 1 and 60),
  photo_url     text,
  description   text check (description is null or char_length(description) <= 500),
  timezone      text not null default 'Africa/Kigali',
  admin_user_id uuid not null references public.profiles (id),
  settings      jsonb not null default
    '{"restHours": 8, "maxShiftsPerDay": 1, "maxShiftsPerWeek": 6, "adminsOnlyChat": false}'::jsonb,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);
comment on column public.groups.photo_url is 'Storage path in the private "group-photos" bucket: <group id>/photo.jpg';

create table public.group_members (
  id                 uuid primary key default gen_random_uuid(),
  group_id           uuid not null references public.groups (id) on delete cascade,
  user_id            uuid not null references public.profiles (id),
  role_id            uuid, -- foreign key to roles is added in Phase 3
  rank_title         text check (rank_title is null or char_length(rank_title) <= 60),
  qualification_tags text[] not null default '{}',
  status             text not null default 'ACTIVE' check (status in ('ACTIVE', 'REMOVED', 'LEFT')),
  joined_at          timestamptz not null default now(),
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  unique (group_id, user_id)
);
create index group_members_user_active on public.group_members (user_id) where status = 'ACTIVE';

create table public.invitations (
  id              uuid primary key default gen_random_uuid(),
  group_id        uuid not null references public.groups (id) on delete cascade,
  -- DIRECT: the invited person. LINK_REQUEST: the person asking to join.
  invited_user_id uuid not null references public.profiles (id),
  invited_by_id   uuid not null references public.profiles (id),
  type            text not null default 'DIRECT' check (type in ('DIRECT', 'LINK_REQUEST')),
  status          text not null default 'PENDING' check (
    status in ('PENDING', 'ACCEPTED', 'DECLINED', 'EXPIRED', 'APPROVED', 'REJECTED', 'CANCELLED')
  ),
  expires_at      timestamptz not null default now() + interval '14 days',
  decided_at      timestamptz,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
create unique index invitations_one_pending
  on public.invitations (group_id, invited_user_id) where status = 'PENDING';
create index invitations_user_pending on public.invitations (invited_user_id) where status = 'PENDING';

create table public.group_invite_links (
  id         uuid primary key default gen_random_uuid(),
  group_id   uuid not null references public.groups (id) on delete cascade,
  token      text not null unique,
  created_by uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),
  revoked_at timestamptz
);
create unique index group_invite_links_one_active
  on public.group_invite_links (group_id) where revoked_at is null;

create table public.audit_log (
  id          uuid primary key default gen_random_uuid(),
  community_id uuid,
  group_id    uuid references public.groups (id) on delete cascade,
  actor_id    uuid references public.profiles (id),
  action      text not null,
  entity_type text not null,
  entity_id   uuid,
  before      jsonb,
  after       jsonb,
  created_at  timestamptz not null default now()
);
create index audit_log_group_time on public.audit_log (group_id, created_at desc);

create table public.notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles (id) on delete cascade,
  type       text not null,
  payload    jsonb not null default '{}'::jsonb,
  read_at    timestamptz,
  created_at timestamptz not null default now()
);
create index notifications_user_time on public.notifications (user_id, created_at desc);

create trigger groups_set_updated_at before update on public.groups
  for each row execute function public.set_updated_at();
create trigger group_members_set_updated_at before update on public.group_members
  for each row execute function public.set_updated_at();
create trigger invitations_set_updated_at before update on public.invitations
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Scope helpers
-- ---------------------------------------------------------------------------
create function private.is_member(gid uuid, uid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.group_members
     where group_id = gid and user_id = uid and status = 'ACTIVE'
  );
$$;

create function private.is_group_admin(gid uuid, uid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.groups where id = gid and admin_user_id = uid)
     and private.is_member(gid, uid);
$$;

-- Phase 3 extends this with the MANAGE_MEMBERS permission.
create function private.can_manage_members(gid uuid, uid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.is_group_admin(gid, uid);
$$;

-- Policy-facing variants: they only ever answer about the caller.
create function private.me_in_group(gid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select gid is not null and private.is_member(gid, auth.uid());
$$;

create function private.me_group_admin(gid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select gid is not null and private.is_group_admin(gid, auth.uid());
$$;

grant execute on function private.me_in_group(uuid) to authenticated;
grant execute on function private.me_group_admin(uuid) to authenticated;
revoke all on function private.is_member(uuid, uuid) from public, anon, authenticated;
revoke all on function private.is_group_admin(uuid, uuid) from public, anon, authenticated;
revoke all on function private.can_manage_members(uuid, uuid) from public, anon, authenticated;

-- Raises 42501 ("forbidden", HTTP 403) without revealing whether the group exists (V-1).
create function private.require_member(gid uuid)
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if not private.is_member(gid, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  return me;
end;
$$;

create function private.require_manager(gid uuid)
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if not private.can_manage_members(gid, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  return me;
end;
$$;

create function private.require_admin(gid uuid)
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if not private.is_group_admin(gid, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  return me;
end;
$$;
revoke all on function private.require_member(uuid) from public, anon, authenticated;
revoke all on function private.require_manager(uuid) from public, anon, authenticated;
revoke all on function private.require_admin(uuid) from public, anon, authenticated;

create function private.write_audit(
  gid uuid, actor uuid, p_action text, p_entity_type text, p_entity_id uuid,
  p_before jsonb default null, p_after jsonb default null
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.audit_log (group_id, actor_id, action, entity_type, entity_id, before, after)
  values (gid, actor, p_action, p_entity_type, p_entity_id, p_before, p_after);
$$;

create function private.notify(p_user uuid, p_type text, p_payload jsonb)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.notifications (user_id, type, payload) values (p_user, p_type, p_payload);
$$;
revoke all on function private.write_audit(uuid, uuid, text, text, uuid, jsonb, jsonb)
  from public, anon, authenticated;
revoke all on function private.notify(uuid, text, jsonb) from public, anon, authenticated;

-- Who has found whom through contact matching. Lets the server check that an invitee
-- really came from the inviter's contacts (V-6) without ever storing phone numbers.
create table private.discoveries (
  viewer_id uuid not null,
  target_id uuid not null,
  seen_at   timestamptz not null default now(),
  primary key (viewer_id, target_id)
);
revoke all on private.discoveries from public, anon, authenticated;

create or replace function public.match_contacts(phones text[])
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
    with found as (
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
    ), remembered as (
      insert into private.discoveries (viewer_id, target_id)
      select me, f.id from found f
      on conflict (viewer_id, target_id) do update set seen_at = now()
      returning 1
    )
    select f.id, f.display_name, f.photo_url, f.about from found f order by f.display_name;
end;
$$;

-- ---------------------------------------------------------------------------
-- Row level security: group content is visible to active members only (V-1)
-- ---------------------------------------------------------------------------
alter table public.groups enable row level security;
alter table public.group_members enable row level security;
alter table public.invitations enable row level security;
alter table public.group_invite_links enable row level security;
alter table public.audit_log enable row level security;
alter table public.notifications enable row level security;

create policy "groups: members read" on public.groups for select to authenticated
  using (private.me_in_group(id));

create policy "group_members: members read" on public.group_members for select to authenticated
  using (status = 'ACTIVE' and private.me_in_group(group_id));

create policy "invitations: read own" on public.invitations for select to authenticated
  using (invited_user_id = (select auth.uid()));

-- No policy on group_invite_links: nobody reads tokens directly, only get_invite_link().

create policy "audit_log: admin reads" on public.audit_log for select to authenticated
  using (private.me_group_admin(group_id));

create policy "notifications: read own" on public.notifications for select to authenticated
  using (user_id = (select auth.uid()));

revoke all on public.groups, public.group_members, public.invitations,
  public.group_invite_links, public.audit_log, public.notifications from anon, authenticated;
grant select on public.groups, public.group_members, public.invitations,
  public.audit_log, public.notifications to authenticated;

-- ---------------------------------------------------------------------------
-- Groups
-- ---------------------------------------------------------------------------
create function public.create_group(
  p_name text,
  p_description text default null,
  p_timezone text default 'Africa/Kigali'
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  gid uuid;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if not exists (select 1 from public.profiles where id = me and deleted_at is null and display_name <> '') then
    raise exception 'finish your profile first' using errcode = 'P0001';
  end if;
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'group name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if not exists (select 1 from pg_catalog.pg_timezone_names where name = p_timezone) then
    raise exception 'unknown timezone' using errcode = '22023';
  end if;

  insert into public.groups (name, description, timezone, admin_user_id)
  values (btrim(p_name), nullif(btrim(coalesce(p_description, '')), ''), p_timezone, me)
  returning id into gid;

  insert into public.group_members (group_id, user_id) values (gid, me);

  perform private.write_audit(gid, me, 'group.created', 'group', gid, null,
    jsonb_build_object('name', btrim(p_name), 'timezone', p_timezone));
  return gid;
end;
$$;

create function public.update_group(
  p_group uuid,
  p_name text default null,
  p_description text default null,
  p_timezone text default null,
  p_photo_path text default null,
  p_settings jsonb default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_admin(p_group); -- Phase 3: MANAGE_GROUP_SETTINGS
  old public.groups;
  merged jsonb;
begin
  select * into old from public.groups where id = p_group;

  if p_name is not null and char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'group name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if p_timezone is not null
     and not exists (select 1 from pg_catalog.pg_timezone_names where name = p_timezone) then
    raise exception 'unknown timezone' using errcode = '22023';
  end if;

  merged := old.settings;
  if p_settings is not null then
    merged := merged || (
      select coalesce(jsonb_object_agg(k, v), '{}'::jsonb)
        from jsonb_each(p_settings) as e(k, v)
       where k in ('restHours', 'maxShiftsPerDay', 'maxShiftsPerWeek', 'adminsOnlyChat')
    );
    if jsonb_typeof(merged -> 'adminsOnlyChat') is distinct from 'boolean'
       or jsonb_typeof(merged -> 'restHours') is distinct from 'number'
       or jsonb_typeof(merged -> 'maxShiftsPerDay') is distinct from 'number'
       or jsonb_typeof(merged -> 'maxShiftsPerWeek') is distinct from 'number'
       or (merged ->> 'restHours')::numeric not between 0 and 24
       or (merged ->> 'maxShiftsPerDay')::numeric not between 1 and 10
       or (merged ->> 'maxShiftsPerWeek')::numeric not between 1 and 21 then
      raise exception 'invalid group settings' using errcode = '22023';
    end if;
  end if;

  update public.groups
     set name        = coalesce(btrim(p_name), name),
         description = case when p_description is null then description
                            else nullif(btrim(p_description), '') end,
         timezone    = coalesce(p_timezone, timezone),
         photo_url   = coalesce(p_photo_path, photo_url),
         settings    = merged
   where id = p_group;

  perform private.write_audit(p_group, me, 'group.updated', 'group', p_group,
    to_jsonb(old) - 'settings',
    (select to_jsonb(g) - 'settings' from public.groups g where g.id = p_group));
end;
$$;

create function public.list_my_groups()
returns table (
  id uuid, name text, description text, photo_url text, timezone text,
  admin_user_id uuid, is_admin boolean, member_count bigint, community_id uuid
)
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
    select g.id, g.name, g.description, g.photo_url, g.timezone, g.admin_user_id,
           g.admin_user_id = auth.uid(),
           (select count(*) from public.group_members m where m.group_id = g.id and m.status = 'ACTIVE'),
           g.community_id
      from public.groups g
      join public.group_members me on me.group_id = g.id
       and me.user_id = auth.uid() and me.status = 'ACTIVE'
     order by g.name;
end;
$$;

-- Members of a group, with names but never phone numbers.
create function public.list_group_members(p_group uuid)
returns table (
  user_id uuid, display_name text, photo_url text, about text, role_id uuid,
  rank_title text, qualification_tags text[], is_admin boolean, joined_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_member(p_group);
  return query
    select m.user_id, p.display_name, p.photo_url, p.about, m.role_id, m.rank_title,
           m.qualification_tags, g.admin_user_id = m.user_id, m.joined_at
      from public.group_members m
      join public.groups g on g.id = m.group_id
      join public.profiles p on p.id = m.user_id
     where m.group_id = p_group and m.status = 'ACTIVE'
     order by (g.admin_user_id = m.user_id) desc, p.display_name;
end;
$$;

-- ---------------------------------------------------------------------------
-- Invitations (FR-7): the invited person must accept; they expire after 14 days
-- ---------------------------------------------------------------------------
create function public.invite_users(p_group uuid, p_user_ids uuid[])
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_manager(p_group);
  gname text;
  target uuid;
  inserted integer := 0;
  rows_changed integer;
begin
  select name into gname from public.groups where id = p_group;

  for target in select distinct unnest(coalesce(p_user_ids, '{}'::uuid[])) loop
    continue when target = me;
    continue when not exists (
      select 1 from public.profiles where id = target and deleted_at is null and display_name <> ''
    );
    continue when private.is_member(p_group, target);
    continue when exists (
      select 1 from public.blocks b
       where (b.blocker_id = me and b.blocked_id = target)
          or (b.blocker_id = target and b.blocked_id = me)
    );
    -- V-6: only people found through my contacts, or who already share a group with me.
    continue when not (
      exists (select 1 from private.discoveries d where d.viewer_id = me and d.target_id = target)
      or exists (
        select 1
          from public.group_members a
          join public.group_members b on b.group_id = a.group_id
         where a.user_id = me and a.status = 'ACTIVE'
           and b.user_id = target and b.status = 'ACTIVE'
      )
    );

    insert into public.invitations (group_id, invited_user_id, invited_by_id)
    values (p_group, target, me)
    on conflict (group_id, invited_user_id) where status = 'PENDING' do nothing;
    get diagnostics rows_changed = row_count;
    if rows_changed > 0 then
      inserted := inserted + 1;
      perform private.notify(target, 'group.invitation',
        jsonb_build_object('group_id', p_group, 'group_name', gname, 'invited_by', me));
      perform private.write_audit(p_group, me, 'member.invited', 'profile', target);
    end if;
  end loop;

  return inserted;
end;
$$;

create function public.list_my_invitations()
returns table (
  id uuid, group_id uuid, group_name text, group_photo_url text,
  invited_by_name text, expires_at timestamptz, created_at timestamptz
)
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
    select i.id, i.group_id, g.name, g.photo_url, p.display_name, i.expires_at, i.created_at
      from public.invitations i
      join public.groups g on g.id = i.group_id
      join public.profiles p on p.id = i.invited_by_id
     where i.invited_user_id = auth.uid()
       and i.type = 'DIRECT'
       and i.status = 'PENDING'
       and i.expires_at > now()
     order by i.created_at desc;
end;
$$;

create function public.respond_invitation(p_invitation uuid, p_accept boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  inv public.invitations;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  select * into inv from public.invitations
   where id = p_invitation and invited_user_id = me and type = 'DIRECT' and status = 'PENDING'
   for update;
  if not found then
    raise exception 'invitation not found' using errcode = '42501';
  end if;
  if inv.expires_at <= now() then
    update public.invitations set status = 'EXPIRED', decided_at = now() where id = inv.id;
    raise exception 'invitation expired' using errcode = 'P0001';
  end if;

  if p_accept then
    insert into public.group_members (group_id, user_id, status, joined_at)
    values (inv.group_id, me, 'ACTIVE', now())
    on conflict (group_id, user_id)
    do update set status = 'ACTIVE', joined_at = now(), role_id = null, rank_title = null;
    update public.invitations set status = 'ACCEPTED', decided_at = now() where id = inv.id;
    perform private.write_audit(inv.group_id, me, 'member.joined', 'profile', me);
    perform private.notify(inv.invited_by_id, 'group.invitation_accepted',
      jsonb_build_object('group_id', inv.group_id, 'user_id', me));
  else
    update public.invitations set status = 'DECLINED', decided_at = now() where id = inv.id;
    perform private.write_audit(inv.group_id, me, 'invitation.declined', 'profile', me);
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Invite link / QR code (FR-8): using the link creates a join request to approve
-- ---------------------------------------------------------------------------
create function public.create_invite_link(p_group uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_manager(p_group);
  tok text := 'jl' || replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
begin
  update public.group_invite_links set revoked_at = now()
   where group_id = p_group and revoked_at is null;
  insert into public.group_invite_links (group_id, token, created_by) values (p_group, tok, me);
  perform private.write_audit(p_group, me, 'invite_link.created', 'group', p_group);
  return tok;
end;
$$;

create function public.get_invite_link(p_group uuid)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_manager(p_group);
  return (select token from public.group_invite_links where group_id = p_group and revoked_at is null);
end;
$$;

create function public.revoke_invite_link(p_group uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_manager(p_group);
begin
  update public.group_invite_links set revoked_at = now()
   where group_id = p_group and revoked_at is null;
  perform private.write_audit(p_group, me, 'invite_link.revoked', 'group', p_group);
end;
$$;

create function public.join_via_link(p_token text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  gid uuid;
  gname text;
  admin uuid;
  req uuid;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if not exists (select 1 from public.profiles where id = me and deleted_at is null and display_name <> '') then
    raise exception 'finish your profile first' using errcode = 'P0001';
  end if;

  select l.group_id, g.name, g.admin_user_id into gid, gname, admin
    from public.group_invite_links l
    join public.groups g on g.id = l.group_id
   where l.token = p_token and l.revoked_at is null;
  if gid is null then
    raise exception 'invalid or expired link' using errcode = 'P0001';
  end if;
  if private.is_member(gid, me) then
    raise exception 'you are already a member of this group' using errcode = 'P0001';
  end if;
  if exists (
    select 1 from public.blocks b
     where (b.blocker_id = me and b.blocked_id = admin) or (b.blocker_id = admin and b.blocked_id = me)
  ) then
    raise exception 'invalid or expired link' using errcode = 'P0001';
  end if;

  insert into public.invitations (group_id, invited_user_id, invited_by_id, type)
  values (gid, me, me, 'LINK_REQUEST')
  on conflict (group_id, invited_user_id) where status = 'PENDING' do nothing
  returning id into req;

  if req is null then
    select id into req from public.invitations
     where group_id = gid and invited_user_id = me and status = 'PENDING';
  else
    perform private.notify(admin, 'group.join_request',
      jsonb_build_object('group_id', gid, 'group_name', gname, 'user_id', me));
    perform private.write_audit(gid, me, 'join_request.created', 'profile', me);
  end if;
  return req;
end;
$$;

create function public.list_join_requests(p_group uuid)
returns table (id uuid, user_id uuid, display_name text, photo_url text, created_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_manager(p_group);
  return query
    select i.id, i.invited_user_id, p.display_name, p.photo_url, i.created_at
      from public.invitations i
      join public.profiles p on p.id = i.invited_user_id
     where i.group_id = p_group and i.type = 'LINK_REQUEST' and i.status = 'PENDING'
     order by i.created_at;
end;
$$;

create function public.decide_join_request(p_request uuid, p_approve boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  req public.invitations;
begin
  select * into req from public.invitations
   where id = p_request and type = 'LINK_REQUEST' and status = 'PENDING' for update;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  perform private.require_manager(req.group_id);

  if p_approve then
    insert into public.group_members (group_id, user_id, status, joined_at)
    values (req.group_id, req.invited_user_id, 'ACTIVE', now())
    on conflict (group_id, user_id)
    do update set status = 'ACTIVE', joined_at = now(), role_id = null, rank_title = null;
    update public.invitations set status = 'APPROVED', decided_at = now() where id = req.id;
    perform private.write_audit(req.group_id, me, 'join_request.approved', 'profile', req.invited_user_id);
    perform private.notify(req.invited_user_id, 'group.join_approved',
      jsonb_build_object('group_id', req.group_id));
  else
    update public.invitations set status = 'REJECTED', decided_at = now() where id = req.id;
    perform private.write_audit(req.group_id, me, 'join_request.rejected', 'profile', req.invited_user_id);
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Membership changes (FR-10)
-- ---------------------------------------------------------------------------
create function public.remove_member(p_group uuid, p_user uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_manager(p_group);
begin
  if p_user = (select admin_user_id from public.groups where id = p_group) then
    raise exception 'the group admin cannot be removed; transfer the admin role first' using errcode = 'P0001';
  end if;
  update public.group_members set status = 'REMOVED', role_id = null
   where group_id = p_group and user_id = p_user and status = 'ACTIVE';
  if not found then
    raise exception 'member not found' using errcode = 'P0001';
  end if;
  perform private.write_audit(p_group, me, 'member.removed', 'profile', p_user);
  perform private.notify(p_user, 'group.removed', jsonb_build_object('group_id', p_group));
end;
$$;

create function public.leave_group(p_group uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
begin
  if me = (select admin_user_id from public.groups where id = p_group) then
    raise exception 'transfer the admin role before leaving the group' using errcode = 'P0001';
  end if;
  update public.group_members set status = 'LEFT', role_id = null
   where group_id = p_group and user_id = me;
  perform private.write_audit(p_group, me, 'member.left', 'profile', me);
end;
$$;

create function public.transfer_admin(p_group uuid, p_new_admin uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_admin(p_group);
begin
  if p_new_admin = me then
    raise exception 'you are already the admin' using errcode = 'P0001';
  end if;
  if not private.is_member(p_group, p_new_admin) then
    raise exception 'the new admin must be an active member' using errcode = 'P0001';
  end if;
  update public.groups set admin_user_id = p_new_admin where id = p_group;
  update public.group_members set role_id = null where group_id = p_group and user_id = p_new_admin;
  perform private.write_audit(p_group, me, 'group.admin_transferred', 'group', p_group,
    jsonb_build_object('admin', me), jsonb_build_object('admin', p_new_admin));
  perform private.notify(p_new_admin, 'group.you_are_admin', jsonb_build_object('group_id', p_group));
end;
$$;

-- ---------------------------------------------------------------------------
-- Notifications inbox
-- ---------------------------------------------------------------------------
create function public.mark_notifications_read(p_ids uuid[] default null)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.notifications set read_at = now()
   where user_id = auth.uid() and read_at is null and (p_ids is null or id = any (p_ids));
$$;

-- ---------------------------------------------------------------------------
-- Invitation expiry job (runs as the database owner, never callable by the app)
-- ---------------------------------------------------------------------------
create function private.expire_invitations()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  n integer;
begin
  update public.invitations set status = 'EXPIRED', decided_at = now()
   where status = 'PENDING' and expires_at <= now();
  get diagnostics n = row_count;
  return n;
end;
$$;
revoke all on function private.expire_invitations() from public, anon, authenticated;

-- Hourly with pg_cron where the extension exists (Supabase); skipped elsewhere (tests).
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('expire-invitations', '7 * * * *', 'select private.expire_invitations()');
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Function privileges: only signed-in users may call the public API functions
-- ---------------------------------------------------------------------------
revoke all on function
  public.create_group(text, text, text),
  public.update_group(uuid, text, text, text, text, jsonb),
  public.list_my_groups(),
  public.list_group_members(uuid),
  public.invite_users(uuid, uuid[]),
  public.list_my_invitations(),
  public.respond_invitation(uuid, boolean),
  public.create_invite_link(uuid),
  public.get_invite_link(uuid),
  public.revoke_invite_link(uuid),
  public.join_via_link(text),
  public.list_join_requests(uuid),
  public.decide_join_request(uuid, boolean),
  public.remove_member(uuid, uuid),
  public.leave_group(uuid),
  public.transfer_admin(uuid, uuid),
  public.mark_notifications_read(uuid[])
  from public, anon;
grant execute on function
  public.create_group(text, text, text),
  public.update_group(uuid, text, text, text, text, jsonb),
  public.list_my_groups(),
  public.list_group_members(uuid),
  public.invite_users(uuid, uuid[]),
  public.list_my_invitations(),
  public.respond_invitation(uuid, boolean),
  public.create_invite_link(uuid),
  public.get_invite_link(uuid),
  public.revoke_invite_link(uuid),
  public.join_via_link(text),
  public.list_join_requests(uuid),
  public.decide_join_request(uuid, boolean),
  public.remove_member(uuid, uuid),
  public.leave_group(uuid),
  public.transfer_admin(uuid, uuid),
  public.mark_notifications_read(uuid[])
  to authenticated;

-- ---------------------------------------------------------------------------
-- Storage: private "group-photos" bucket. Members read, the admin writes.
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('group-photos', 'group-photos', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy "group-photos: members read"
  on storage.objects for select to authenticated
  using (bucket_id = 'group-photos'
         and private.me_in_group(private.uuid_or_null((storage.foldername(name))[1])));

create policy "group-photos: admin uploads"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'group-photos'
              and private.me_group_admin(private.uuid_or_null((storage.foldername(name))[1])));

create policy "group-photos: admin replaces"
  on storage.objects for update to authenticated
  using (bucket_id = 'group-photos'
         and private.me_group_admin(private.uuid_or_null((storage.foldername(name))[1])))
  with check (bucket_id = 'group-photos'
              and private.me_group_admin(private.uuid_or_null((storage.foldername(name))[1])));

create policy "group-photos: admin deletes"
  on storage.objects for delete to authenticated
  using (bucket_id = 'group-photos'
         and private.me_group_admin(private.uuid_or_null((storage.foldername(name))[1])));
