-- Phase 4: communities (guide 3.2, 4.4, 4.5 V-2/V-3/V-6, 5.3, FR-12..FR-18).
-- A community is an organisation that contains groups. Outsiders must not be able to find it
-- at all, so community functions answer outsiders with "not found" (SQLSTATE PT404 = HTTP 404),
-- while group functions keep answering "forbidden" (42501 = HTTP 403).
-- Being in a community never opens other groups' chats, duties or tasks (V-3): those stay
-- protected by the group rules from Phase 2.

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table public.communities (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (char_length(btrim(name)) between 1 and 60),
  photo_url   text,
  description text check (description is null or char_length(description) <= 500),
  created_by  uuid not null references public.profiles (id),
  archived_at timestamptz,
  settings    jsonb not null default '{"groupAdminsCanAnnounce": false}'::jsonb,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table public.community_admins (
  community_id uuid not null references public.communities (id) on delete cascade,
  user_id      uuid not null references public.profiles (id),
  is_creator   boolean not null default false,
  created_at   timestamptz not null default now(),
  primary key (community_id, user_id)
);

-- A group belongs to at most one community.
alter table public.groups
  add constraint groups_community_fk
  foreign key (community_id) references public.communities (id) on delete set null;
create index groups_community on public.groups (community_id) where community_id is not null;

-- Code a group admin enters to ask a community to take their group.
create table public.community_join_codes (
  id           uuid primary key default gen_random_uuid(),
  community_id uuid not null references public.communities (id) on delete cascade,
  token        text not null unique,
  created_by   uuid not null references public.profiles (id),
  created_at   timestamptz not null default now(),
  revoked_at   timestamptz
);
create unique index community_join_codes_one_active
  on public.community_join_codes (community_id) where revoked_at is null;

create table public.community_group_links (
  id           uuid primary key default gen_random_uuid(),
  community_id uuid not null references public.communities (id) on delete cascade,
  group_id     uuid not null references public.groups (id) on delete cascade,
  direction    text not null check (direction in ('COMMUNITY_INVITE', 'GROUP_REQUEST')),
  status       text not null default 'PENDING' check (status in ('PENDING', 'ACCEPTED', 'REJECTED', 'CANCELLED')),
  requested_by uuid not null references public.profiles (id),
  decided_by   uuid references public.profiles (id),
  created_at   timestamptz not null default now(),
  decided_at   timestamptz
);
create unique index community_group_links_one_pending
  on public.community_group_links (community_id, group_id) where status = 'PENDING';

-- "Be the admin of this group": created when a community admin makes or reassigns a group.
create table public.group_admin_assignments (
  id                    uuid primary key default gen_random_uuid(),
  group_id              uuid not null references public.groups (id) on delete cascade,
  community_id          uuid not null references public.communities (id) on delete cascade,
  user_id               uuid not null references public.profiles (id),
  assigned_by           uuid not null references public.profiles (id),
  previous_admin_leaves boolean not null default false,
  status                text not null default 'PENDING' check (status in ('PENDING', 'ACCEPTED', 'DECLINED', 'CANCELLED')),
  created_at            timestamptz not null default now(),
  decided_at            timestamptz
);
create unique index group_admin_assignments_one_pending
  on public.group_admin_assignments (group_id) where status = 'PENDING';
create index group_admin_assignments_user on public.group_admin_assignments (user_id) where status = 'PENDING';

create trigger communities_set_updated_at before update on public.communities
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Scope helpers
-- ---------------------------------------------------------------------------
create function private.is_community_admin(cid uuid, uid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.community_admins where community_id = cid and user_id = uid);
$$;

-- Community member = community admin, or active member of at least one of its groups.
create function private.is_community_member(cid uuid, uid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.is_community_admin(cid, uid)
      or exists (
        select 1
          from public.groups g
          join public.group_members m on m.group_id = g.id and m.status = 'ACTIVE'
         where g.community_id = cid and m.user_id = uid
      );
$$;

create function private.me_in_community(cid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select cid is not null and private.is_community_member(cid, auth.uid());
$$;

create function private.me_community_admin(cid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select cid is not null and private.is_community_admin(cid, auth.uid());
$$;
grant execute on function private.me_in_community(uuid) to authenticated;
grant execute on function private.me_community_admin(uuid) to authenticated;
revoke all on function private.is_community_admin(uuid, uuid), private.is_community_member(uuid, uuid)
  from public, anon, authenticated;

-- Outsiders get "not found" (404) so a community cannot even be discovered (V-2).
create function private.require_community_member(cid uuid)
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
  if not private.is_community_member(cid, me) then
    raise exception 'not found' using errcode = 'PT404';
  end if;
  return me;
end;
$$;

-- Community members who are not admins get "forbidden" (403); archived communities are read-only.
create function private.require_community_admin(cid uuid, allow_archived boolean default false)
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_member(cid);
begin
  if not private.is_community_admin(cid, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if not allow_archived and exists (
    select 1 from public.communities where id = cid and archived_at is not null
  ) then
    raise exception 'this community is archived' using errcode = 'P0001';
  end if;
  return me;
end;
$$;
revoke all on function private.require_community_member(uuid), private.require_community_admin(uuid, boolean)
  from public, anon, authenticated;

-- Can I add/assign this person? Only people I could already find: through my contacts,
-- a shared group, or a shared community (V-6).
create function private.can_reach(me uuid, target uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
           select 1 from public.profiles where id = target and deleted_at is null and display_name <> ''
         )
     and not exists (
           select 1 from public.blocks b
            where (b.blocker_id = me and b.blocked_id = target)
               or (b.blocker_id = target and b.blocked_id = me)
         )
     and (
           target = me
        or exists (select 1 from private.discoveries d where d.viewer_id = me and d.target_id = target)
        or exists (
             select 1
               from public.group_members a
               join public.group_members b on b.group_id = a.group_id
              where a.user_id = me and a.status = 'ACTIVE' and b.user_id = target and b.status = 'ACTIVE'
           )
        or exists (
             select 1 from public.communities c
              where private.is_community_member(c.id, me) and private.is_community_member(c.id, target)
           )
     );
$$;
revoke all on function private.can_reach(uuid, uuid) from public, anon, authenticated;

create function private.write_community_audit(
  cid uuid, actor uuid, p_action text, p_entity_type text, p_entity_id uuid,
  p_before jsonb default null, p_after jsonb default null
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.audit_log (community_id, actor_id, action, entity_type, entity_id, before, after)
  values (cid, actor, p_action, p_entity_type, p_entity_id, p_before, p_after);
$$;
revoke all on function private.write_community_audit(uuid, uuid, text, text, uuid, jsonb, jsonb)
  from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Row level security
-- ---------------------------------------------------------------------------
alter table public.communities enable row level security;
alter table public.community_admins enable row level security;
alter table public.community_join_codes enable row level security;
alter table public.community_group_links enable row level security;
alter table public.group_admin_assignments enable row level security;

create policy "communities: members read" on public.communities for select to authenticated
  using (private.me_in_community(id));
create policy "community_admins: members read" on public.community_admins for select to authenticated
  using (private.me_in_community(community_id));
create policy "community_group_links: admins read" on public.community_group_links for select to authenticated
  using (private.me_community_admin(community_id) or private.me_group_admin(group_id));
create policy "group_admin_assignments: read" on public.group_admin_assignments for select to authenticated
  using (user_id = (select auth.uid()) or private.me_community_admin(community_id));
create policy "audit_log: community admin reads" on public.audit_log for select to authenticated
  using (community_id is not null and private.me_community_admin(community_id));
-- No policy on community_join_codes: tokens are only returned by get_community_code().

revoke all on public.communities, public.community_admins, public.community_join_codes,
  public.community_group_links, public.group_admin_assignments from anon, authenticated;
grant select on public.communities, public.community_admins, public.community_group_links,
  public.group_admin_assignments to authenticated;

-- ---------------------------------------------------------------------------
-- Communities
-- ---------------------------------------------------------------------------
create function public.create_community(p_name text, p_description text default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  cid uuid;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if not exists (select 1 from public.profiles where id = me and deleted_at is null and display_name <> '') then
    raise exception 'finish your profile first' using errcode = 'P0001';
  end if;
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'community name must be 1 to 60 characters' using errcode = '22023';
  end if;

  insert into public.communities (name, description, created_by)
  values (btrim(p_name), nullif(btrim(coalesce(p_description, '')), ''), me)
  returning id into cid;
  insert into public.community_admins (community_id, user_id, is_creator) values (cid, me, true);
  perform private.write_community_audit(cid, me, 'community.created', 'community', cid, null,
    jsonb_build_object('name', btrim(p_name)));
  return cid;
end;
$$;

create function public.update_community(
  p_community uuid, p_name text default null, p_description text default null, p_settings jsonb default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
  old public.communities;
  merged jsonb;
begin
  select * into old from public.communities where id = p_community;
  if p_name is not null and char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'community name must be 1 to 60 characters' using errcode = '22023';
  end if;
  merged := old.settings;
  if p_settings is not null then
    merged := merged || (
      select coalesce(jsonb_object_agg(k, v), '{}'::jsonb)
        from jsonb_each(p_settings) as e(k, v) where k = 'groupAdminsCanAnnounce'
    );
    if jsonb_typeof(merged -> 'groupAdminsCanAnnounce') is distinct from 'boolean' then
      raise exception 'invalid community settings' using errcode = '22023';
    end if;
  end if;
  update public.communities
     set name = coalesce(btrim(p_name), name),
         description = case when p_description is null then description else nullif(btrim(p_description), '') end,
         settings = merged
   where id = p_community;
  perform private.write_community_audit(p_community, me, 'community.updated', 'community', p_community);
end;
$$;

create function public.archive_community(p_community uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
begin
  update public.communities set archived_at = now() where id = p_community;
  perform private.write_community_audit(p_community, me, 'community.archived', 'community', p_community);
end;
$$;

create function public.list_my_communities()
returns table (
  id uuid, name text, description text, photo_url text, is_admin boolean,
  group_count bigint, member_count bigint, archived boolean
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
    select c.id, c.name, c.description, c.photo_url,
           private.is_community_admin(c.id, auth.uid()),
           (select count(*) from public.groups g where g.community_id = c.id),
           (select count(distinct m.user_id)
              from public.groups g
              join public.group_members m on m.group_id = g.id and m.status = 'ACTIVE'
             where g.community_id = c.id),
           c.archived_at is not null
      from public.communities c
     where private.is_community_member(c.id, auth.uid())
     order by c.name;
end;
$$;

create function public.get_community(p_community uuid)
returns table (
  id uuid, name text, description text, photo_url text, is_admin boolean,
  group_count bigint, member_count bigint, archived boolean, settings jsonb
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_community_member(p_community);
  return query
    select c.id, c.name, c.description, c.photo_url,
           private.is_community_admin(c.id, auth.uid()),
           (select count(*) from public.groups g where g.community_id = c.id),
           (select count(distinct m.user_id)
              from public.groups g
              join public.group_members m on m.group_id = g.id and m.status = 'ACTIVE'
             where g.community_id = c.id),
           c.archived_at is not null,
           c.settings
      from public.communities c where c.id = p_community;
end;
$$;

create function public.list_community_admins(p_community uuid)
returns table (user_id uuid, display_name text, photo_url text, is_creator boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_community_member(p_community);
  return query
    select a.user_id, p.display_name, p.photo_url, a.is_creator
      from public.community_admins a join public.profiles p on p.id = a.user_id
     where a.community_id = p_community
     order by a.is_creator desc, p.display_name;
end;
$$;

create function public.add_community_admin(p_community uuid, p_user uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
begin
  if not private.can_reach(me, p_user) then
    raise exception 'person not found' using errcode = 'P0001';
  end if;
  insert into public.community_admins (community_id, user_id) values (p_community, p_user)
  on conflict do nothing;
  perform private.write_community_audit(p_community, me, 'community.admin_added', 'profile', p_user);
  perform private.notify(p_user, 'community.you_are_admin', jsonb_build_object('community_id', p_community));
end;
$$;

create function public.remove_community_admin(p_community uuid, p_user uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
begin
  if exists (select 1 from public.community_admins where community_id = p_community and user_id = p_user and is_creator) then
    raise exception 'the community creator cannot be removed' using errcode = 'P0001';
  end if;
  delete from public.community_admins where community_id = p_community and user_id = p_user;
  if not found then
    raise exception 'admin not found' using errcode = 'P0001';
  end if;
  perform private.write_community_audit(p_community, me, 'community.admin_removed', 'profile', p_user);
end;
$$;

-- ---------------------------------------------------------------------------
-- Groups inside a community, and who administers them
-- ---------------------------------------------------------------------------
create function public.create_group_in_community(
  p_community uuid, p_name text, p_description text default null,
  p_timezone text default 'Africa/Kigali', p_admin uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
  target uuid := coalesce(p_admin, me);
  gid uuid;
  cname text;
begin
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'group name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if not exists (select 1 from pg_catalog.pg_timezone_names where name = p_timezone) then
    raise exception 'unknown timezone' using errcode = '22023';
  end if;
  if not private.can_reach(me, target) then
    raise exception 'person not found' using errcode = 'P0001';
  end if;
  select name into cname from public.communities where id = p_community;

  -- The community admin runs the group until the assigned admin accepts.
  insert into public.groups (community_id, name, description, timezone, admin_user_id)
  values (p_community, btrim(p_name), nullif(btrim(coalesce(p_description, '')), ''), p_timezone, me)
  returning id into gid;
  insert into public.group_members (group_id, user_id) values (gid, me);
  perform private.write_audit(gid, me, 'group.created', 'group', gid, null,
    jsonb_build_object('name', btrim(p_name), 'community_id', p_community));
  perform private.write_community_audit(p_community, me, 'community.group_created', 'group', gid);

  if target <> me then
    insert into public.group_admin_assignments (group_id, community_id, user_id, assigned_by, previous_admin_leaves)
    values (gid, p_community, target, me, true);
    perform private.notify(target, 'community.group_admin_assignment',
      jsonb_build_object('group_id', gid, 'group_name', btrim(p_name), 'community_name', cname));
  end if;
  return gid;
end;
$$;

-- Replace a group's admin. The new admin must accept (unless it is the community admin themself).
create function public.set_group_admin(p_community uuid, p_group uuid, p_user uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
  g public.groups;
  cname text;
begin
  select * into g from public.groups where id = p_group and community_id = p_community;
  if not found then
    raise exception 'group not found in this community' using errcode = 'P0001';
  end if;
  if g.admin_user_id = p_user then
    raise exception 'this person is already the admin of the group' using errcode = 'P0001';
  end if;
  if not private.can_reach(me, p_user) then
    raise exception 'person not found' using errcode = 'P0001';
  end if;
  select name into cname from public.communities where id = p_community;

  update public.group_admin_assignments set status = 'CANCELLED', decided_at = now()
   where group_id = p_group and status = 'PENDING';

  if p_user = me then
    update public.groups set admin_user_id = me where id = p_group;
    insert into public.group_members (group_id, user_id) values (p_group, me)
    on conflict (group_id, user_id) do update set status = 'ACTIVE', role_id = null;
    perform private.write_audit(p_group, me, 'group.admin_transferred', 'group', p_group,
      jsonb_build_object('admin', g.admin_user_id), jsonb_build_object('admin', me));
  else
    insert into public.group_admin_assignments (group_id, community_id, user_id, assigned_by)
    values (p_group, p_community, p_user, me);
    perform private.notify(p_user, 'community.group_admin_assignment',
      jsonb_build_object('group_id', p_group, 'group_name', g.name, 'community_name', cname));
  end if;
  perform private.write_community_audit(p_community, me, 'community.group_admin_assigned', 'group', p_group,
    jsonb_build_object('admin', g.admin_user_id), jsonb_build_object('admin', p_user));
end;
$$;

create function public.list_my_admin_assignments()
returns table (
  id uuid, group_id uuid, group_name text, community_id uuid, community_name text,
  assigned_by_name text, created_at timestamptz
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
    select a.id, a.group_id, g.name, a.community_id, c.name, p.display_name, a.created_at
      from public.group_admin_assignments a
      join public.groups g on g.id = a.group_id
      join public.communities c on c.id = a.community_id
      join public.profiles p on p.id = a.assigned_by
     where a.user_id = auth.uid() and a.status = 'PENDING'
     order by a.created_at desc;
end;
$$;

create function public.respond_admin_assignment(p_assignment uuid, p_accept boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  a public.group_admin_assignments;
  old_admin uuid;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  select * into a from public.group_admin_assignments
   where id = p_assignment and user_id = me and status = 'PENDING' for update;
  if not found then
    raise exception 'assignment not found' using errcode = '42501';
  end if;

  if not p_accept then
    update public.group_admin_assignments set status = 'DECLINED', decided_at = now() where id = a.id;
    perform private.notify(a.assigned_by, 'community.group_admin_declined',
      jsonb_build_object('group_id', a.group_id, 'user_id', me));
    return;
  end if;

  select admin_user_id into old_admin from public.groups where id = a.group_id;
  update public.groups set admin_user_id = me where id = a.group_id;
  insert into public.group_members (group_id, user_id, status, joined_at)
  values (a.group_id, me, 'ACTIVE', now())
  on conflict (group_id, user_id) do update set status = 'ACTIVE', role_id = null;
  -- The community admin who set the group up steps out: V-3, they only see the overview.
  if a.previous_admin_leaves and old_admin is not null and old_admin <> me then
    update public.group_members set status = 'LEFT', role_id = null
     where group_id = a.group_id and user_id = old_admin;
  end if;
  update public.group_admin_assignments set status = 'ACCEPTED', decided_at = now() where id = a.id;
  perform private.write_audit(a.group_id, me, 'group.admin_transferred', 'group', a.group_id,
    jsonb_build_object('admin', old_admin), jsonb_build_object('admin', me));
  perform private.write_community_audit(a.community_id, me, 'community.group_admin_accepted', 'group', a.group_id);
  perform private.notify(a.assigned_by, 'community.group_admin_accepted',
    jsonb_build_object('group_id', a.group_id, 'user_id', me));
end;
$$;

-- All groups of a community, visible to every community member (names only; V-3).
create function public.list_community_groups(p_community uuid)
returns table (
  id uuid, name text, description text, photo_url text, member_count bigint,
  admin_name text, is_member boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_community_member(p_community);
  return query
    select g.id, g.name, g.description, g.photo_url,
           (select count(*) from public.group_members m where m.group_id = g.id and m.status = 'ACTIVE'),
           p.display_name,
           private.is_member(g.id, auth.uid())
      from public.groups g
      join public.profiles p on p.id = g.admin_user_id
     where g.community_id = p_community
     order by private.is_member(g.id, auth.uid()) desc, g.name;
end;
$$;

-- Everyone in the community with name, photo, rank and group names. Never phone numbers.
create function public.community_directory(p_community uuid, p_search text default null)
returns table (
  user_id uuid, display_name text, photo_url text, rank_title text,
  group_names text[], is_community_admin boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_member(p_community);
begin
  return query
    with people as (
      select m.user_id, g.name as group_name, m.rank_title
        from public.groups g
        join public.group_members m on m.group_id = g.id and m.status = 'ACTIVE'
       where g.community_id = p_community
      union all
      select a.user_id, null, null from public.community_admins a where a.community_id = p_community
    )
    select p.user_id, pr.display_name, pr.photo_url,
           max(p.rank_title) filter (where p.rank_title is not null),
           coalesce(array_agg(distinct p.group_name order by p.group_name)
                      filter (where p.group_name is not null), '{}'::text[]),
           private.is_community_admin(p_community, p.user_id)
      from people p
      join public.profiles pr on pr.id = p.user_id and pr.deleted_at is null
     where (p_search is null or btrim(p_search) = ''
            or pr.display_name ilike '%' || btrim(p_search) || '%')
       and not exists (
         select 1 from public.blocks b
          where (b.blocker_id = me and b.blocked_id = p.user_id)
             or (b.blocker_id = p.user_id and b.blocked_id = me)
       )
     group by p.user_id, pr.display_name, pr.photo_url
     order by pr.display_name;
end;
$$;

-- ---------------------------------------------------------------------------
-- Linking existing groups (FR-14): either side can start, the other side accepts
-- ---------------------------------------------------------------------------
create function public.create_community_code(p_community uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
  tok text := 'jc' || replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
begin
  update public.community_join_codes set revoked_at = now()
   where community_id = p_community and revoked_at is null;
  insert into public.community_join_codes (community_id, token, created_by) values (p_community, tok, me);
  perform private.write_community_audit(p_community, me, 'community.code_created', 'community', p_community);
  return tok;
end;
$$;

create function public.get_community_code(p_community uuid)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_community_admin(p_community, true);
  return (select token from public.community_join_codes where community_id = p_community and revoked_at is null);
end;
$$;

create function public.revoke_community_code(p_community uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
begin
  update public.community_join_codes set revoked_at = now()
   where community_id = p_community and revoked_at is null;
  perform private.write_community_audit(p_community, me, 'community.code_revoked', 'community', p_community);
end;
$$;

-- A group admin asks to bring their group into the community that gave them its code.
create function public.request_to_join_community(p_group uuid, p_token text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_admin(p_group);
  cid uuid;
  cname text;
  g public.groups;
  link uuid;
begin
  select c.id, c.name into cid, cname
    from public.community_join_codes j join public.communities c on c.id = j.community_id
   where j.token = p_token and j.revoked_at is null and c.archived_at is null;
  if cid is null then
    raise exception 'invalid or expired community code' using errcode = 'P0001';
  end if;
  select * into g from public.groups where id = p_group;
  if g.community_id is not null then
    raise exception 'this group already belongs to a community' using errcode = 'P0001';
  end if;

  insert into public.community_group_links (community_id, group_id, direction, requested_by)
  values (cid, p_group, 'GROUP_REQUEST', me)
  on conflict (community_id, group_id) where status = 'PENDING' do nothing
  returning id into link;
  if link is null then
    select id into link from public.community_group_links
     where community_id = cid and group_id = p_group and status = 'PENDING';
  else
    perform private.notify(a.user_id, 'community.link_request',
      jsonb_build_object('community_id', cid, 'group_id', p_group, 'group_name', g.name))
      from public.community_admins a where a.community_id = cid;
    perform private.write_community_audit(cid, me, 'community.link_requested', 'group', p_group);
  end if;
  return link;
end;
$$;

-- A community admin invites an existing group, using that group's invite-link code.
create function public.invite_group_to_community(p_community uuid, p_group_token text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
  g public.groups;
  cname text;
  link uuid;
begin
  select gr.* into g
    from public.group_invite_links l join public.groups gr on gr.id = l.group_id
   where l.token = p_group_token and l.revoked_at is null;
  if g.id is null then
    raise exception 'invalid or expired group code' using errcode = 'P0001';
  end if;
  if g.community_id is not null then
    raise exception 'this group already belongs to a community' using errcode = 'P0001';
  end if;
  select name into cname from public.communities where id = p_community;

  insert into public.community_group_links (community_id, group_id, direction, requested_by)
  values (p_community, g.id, 'COMMUNITY_INVITE', me)
  on conflict (community_id, group_id) where status = 'PENDING' do nothing
  returning id into link;
  if link is null then
    select id into link from public.community_group_links
     where community_id = p_community and group_id = g.id and status = 'PENDING';
  else
    perform private.notify(g.admin_user_id, 'community.link_invite',
      jsonb_build_object('community_id', p_community, 'community_name', cname, 'group_id', g.id));
    perform private.write_community_audit(p_community, me, 'community.link_invited', 'group', g.id);
  end if;
  return link;
end;
$$;

create function public.list_link_requests(p_community uuid)
returns table (id uuid, group_name text, direction text, requested_by_name text, created_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_community_admin(p_community, true);
  return query
    select l.id, g.name, l.direction, p.display_name, l.created_at
      from public.community_group_links l
      join public.groups g on g.id = l.group_id
      join public.profiles p on p.id = l.requested_by
     where l.community_id = p_community and l.status = 'PENDING'
     order by l.created_at;
end;
$$;

-- Community admin accepts or rejects a group's request.
create function public.decide_link_request(p_link uuid, p_approve boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  l public.community_group_links;
  me uuid;
begin
  select * into l from public.community_group_links
   where id = p_link and direction = 'GROUP_REQUEST' and status = 'PENDING' for update;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_community_admin(l.community_id);

  if p_approve then
    if exists (select 1 from public.groups where id = l.group_id and community_id is not null) then
      update public.community_group_links set status = 'REJECTED', decided_by = me, decided_at = now() where id = l.id;
      raise exception 'this group already belongs to a community' using errcode = 'P0001';
    end if;
    update public.groups set community_id = l.community_id where id = l.group_id;
    update public.community_group_links set status = 'ACCEPTED', decided_by = me, decided_at = now() where id = l.id;
    perform private.write_community_audit(l.community_id, me, 'community.group_linked', 'group', l.group_id);
    perform private.notify(l.requested_by, 'community.link_accepted',
      jsonb_build_object('community_id', l.community_id, 'group_id', l.group_id));
  else
    update public.community_group_links set status = 'REJECTED', decided_by = me, decided_at = now() where id = l.id;
    perform private.write_community_audit(l.community_id, me, 'community.link_rejected', 'group', l.group_id);
  end if;
end;
$$;

create function public.list_my_community_invites()
returns table (id uuid, group_id uuid, group_name text, community_id uuid, community_name text, created_at timestamptz)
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
    select l.id, l.group_id, g.name, l.community_id, c.name, l.created_at
      from public.community_group_links l
      join public.groups g on g.id = l.group_id
      join public.communities c on c.id = l.community_id
     where l.direction = 'COMMUNITY_INVITE' and l.status = 'PENDING'
       and g.admin_user_id = auth.uid() and private.is_group_admin(g.id, auth.uid())
     order by l.created_at desc;
end;
$$;

-- Group admin accepts or declines a community's invitation.
create function public.respond_community_invite(p_link uuid, p_accept boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  l public.community_group_links;
  me uuid;
begin
  select * into l from public.community_group_links
   where id = p_link and direction = 'COMMUNITY_INVITE' and status = 'PENDING' for update;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_admin(l.group_id);

  if p_accept then
    if exists (select 1 from public.groups where id = l.group_id and community_id is not null) then
      update public.community_group_links set status = 'REJECTED', decided_by = me, decided_at = now() where id = l.id;
      raise exception 'this group already belongs to a community' using errcode = 'P0001';
    end if;
    update public.groups set community_id = l.community_id where id = l.group_id;
    update public.community_group_links set status = 'ACCEPTED', decided_by = me, decided_at = now() where id = l.id;
    perform private.write_community_audit(l.community_id, me, 'community.group_linked', 'group', l.group_id);
    perform private.notify(l.requested_by, 'community.link_accepted',
      jsonb_build_object('community_id', l.community_id, 'group_id', l.group_id));
  else
    update public.community_group_links set status = 'REJECTED', decided_by = me, decided_at = now() where id = l.id;
  end if;
end;
$$;

-- A group leaves its community (group admin) or is removed from it (community admin).
create function public.leave_community(p_group uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_admin(p_group);
  cid uuid;
begin
  select community_id into cid from public.groups where id = p_group;
  if cid is null then
    raise exception 'this group is not part of a community' using errcode = 'P0001';
  end if;
  update public.groups set community_id = null where id = p_group;
  update public.group_admin_assignments set status = 'CANCELLED', decided_at = now()
   where group_id = p_group and status = 'PENDING';
  perform private.write_community_audit(cid, me, 'community.group_left', 'group', p_group);
end;
$$;

create function public.remove_group_from_community(p_community uuid, p_group uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
begin
  update public.groups set community_id = null where id = p_group and community_id = p_community;
  if not found then
    raise exception 'group not found in this community' using errcode = 'P0001';
  end if;
  update public.group_admin_assignments set status = 'CANCELLED', decided_at = now()
   where group_id = p_group and status = 'PENDING';
  perform private.write_community_audit(p_community, me, 'community.group_removed', 'group', p_group);
end;
$$;

-- ---------------------------------------------------------------------------
-- Existing functions that learn about communities
-- ---------------------------------------------------------------------------
-- My groups now also tell which community each one is part of ("Part of <community>").
drop function public.list_my_groups();
create function public.list_my_groups()
returns table (
  id uuid, name text, description text, photo_url text, timezone text,
  admin_user_id uuid, is_admin boolean, member_count bigint, community_id uuid, community_name text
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
           g.community_id, c.name
      from public.groups g
      join public.group_members mine on mine.group_id = g.id
       and mine.user_id = auth.uid() and mine.status = 'ACTIVE'
      left join public.communities c on c.id = g.community_id
     order by g.name;
end;
$$;

-- Group invitations may also pick people from the community directory (V-6, FR-7).
create or replace function public.invite_users(p_group uuid, p_user_ids uuid[])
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
    continue when private.is_member(p_group, target);
    continue when not private.can_reach(me, target);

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

-- ---------------------------------------------------------------------------
-- Function privileges
-- ---------------------------------------------------------------------------
revoke all on function
  public.create_community(text, text),
  public.update_community(uuid, text, text, jsonb),
  public.archive_community(uuid),
  public.list_my_communities(),
  public.get_community(uuid),
  public.list_community_admins(uuid),
  public.add_community_admin(uuid, uuid),
  public.remove_community_admin(uuid, uuid),
  public.create_group_in_community(uuid, text, text, text, uuid),
  public.set_group_admin(uuid, uuid, uuid),
  public.list_my_admin_assignments(),
  public.respond_admin_assignment(uuid, boolean),
  public.list_community_groups(uuid),
  public.community_directory(uuid, text),
  public.create_community_code(uuid),
  public.get_community_code(uuid),
  public.revoke_community_code(uuid),
  public.request_to_join_community(uuid, text),
  public.invite_group_to_community(uuid, text),
  public.list_link_requests(uuid),
  public.decide_link_request(uuid, boolean),
  public.list_my_community_invites(),
  public.respond_community_invite(uuid, boolean),
  public.leave_community(uuid),
  public.remove_group_from_community(uuid, uuid),
  public.list_my_groups(),
  public.invite_users(uuid, uuid[])
  from public, anon;
grant execute on function
  public.create_community(text, text),
  public.update_community(uuid, text, text, jsonb),
  public.archive_community(uuid),
  public.list_my_communities(),
  public.get_community(uuid),
  public.list_community_admins(uuid),
  public.add_community_admin(uuid, uuid),
  public.remove_community_admin(uuid, uuid),
  public.create_group_in_community(uuid, text, text, text, uuid),
  public.set_group_admin(uuid, uuid, uuid),
  public.list_my_admin_assignments(),
  public.respond_admin_assignment(uuid, boolean),
  public.list_community_groups(uuid),
  public.community_directory(uuid, text),
  public.create_community_code(uuid),
  public.get_community_code(uuid),
  public.revoke_community_code(uuid),
  public.request_to_join_community(uuid, text),
  public.invite_group_to_community(uuid, text),
  public.list_link_requests(uuid),
  public.decide_link_request(uuid, boolean),
  public.list_my_community_invites(),
  public.respond_community_invite(uuid, boolean),
  public.leave_community(uuid),
  public.remove_group_from_community(uuid, uuid),
  public.list_my_groups(),
  public.invite_users(uuid, uuid[])
  to authenticated;
