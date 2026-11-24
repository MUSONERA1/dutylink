-- Phase 3: leader roles, responsibilities and ranks (guide 4.2, 4.3, FR-9).
-- The group admin always has every permission. Other members get permissions only
-- through their (single) leader role. Role changes take effect immediately because
-- every check reads the current role. Phase 2's admin-only checks become permission checks.

-- ---------------------------------------------------------------------------
-- Roles
-- ---------------------------------------------------------------------------
create table public.roles (
  id          uuid primary key default gen_random_uuid(),
  group_id    uuid not null references public.groups (id) on delete cascade,
  name        text not null check (char_length(btrim(name)) between 1 and 60),
  rank        integer not null check (rank between 1 and 99), -- 1 = highest
  permissions text[] not null default '{}',
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  unique (group_id, name),
  unique (id, group_id),
  check (permissions <@ array[
    'MANAGE_MEMBERS', 'MANAGE_ROLES', 'MANAGE_DUTIES', 'SCHEDULE', 'MANAGE_TASKS',
    'HANDLE_REQUESTS', 'VIEW_STATS', 'JOINT_SCHEDULE', 'MANAGE_GROUP_SETTINGS'
  ]::text[])
);
create trigger roles_set_updated_at before update on public.roles
  for each row execute function public.set_updated_at();

-- A member's role must belong to the same group; deleting a role leaves the member without one.
alter table public.group_members
  add constraint group_members_role_fk
  foreign key (role_id, group_id) references public.roles (id, group_id)
  on delete set null (role_id);

alter table public.roles enable row level security;
create policy "roles: members read" on public.roles for select to authenticated
  using (private.me_in_group(group_id));
revoke all on public.roles from anon, authenticated;
grant select on public.roles to authenticated;

-- ---------------------------------------------------------------------------
-- Permission helpers
-- ---------------------------------------------------------------------------
create function private.all_permissions()
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array['MANAGE_MEMBERS', 'MANAGE_ROLES', 'MANAGE_DUTIES', 'SCHEDULE', 'MANAGE_TASKS',
               'HANDLE_REQUESTS', 'VIEW_STATS', 'JOINT_SCHEDULE', 'MANAGE_GROUP_SETTINGS']::text[];
$$;

-- What a user may do in a group: everything for the admin, the role's permissions for a
-- leader, nothing for a plain member or an outsider.
create function private.permissions_of(gid uuid, uid uuid)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when private.is_group_admin(gid, uid) then private.all_permissions()
    else coalesce((
      select r.permissions
        from public.group_members m
        join public.roles r on r.id = m.role_id and r.group_id = m.group_id
       where m.group_id = gid and m.user_id = uid and m.status = 'ACTIVE'
    ), '{}'::text[])
  end;
$$;

create function private.has_permission(gid uuid, uid uuid, perm text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select perm = any (private.permissions_of(gid, uid));
$$;

-- Phase 2's "manager" check now means MANAGE_MEMBERS.
create or replace function private.can_manage_members(gid uuid, uid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.has_permission(gid, uid, 'MANAGE_MEMBERS');
$$;

create function private.require_permission(gid uuid, perm text)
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
  if not private.has_permission(gid, me, perm) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  return me;
end;
$$;

-- Policy-facing: answers only about the caller (used by later phases' RLS policies).
create function private.me_has_permission(gid uuid, perm text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select gid is not null and private.has_permission(gid, auth.uid(), perm);
$$;
grant execute on function private.me_has_permission(uuid, text) to authenticated;

-- A non-admin with MANAGE_ROLES may only hand out permissions they hold themselves,
-- so nobody can promote themselves or others beyond their own level.
create function private.assert_can_grant(gid uuid, uid uuid, perms text[])
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not (coalesce(perms, '{}'::text[]) <@ private.permissions_of(gid, uid)) then
    raise exception 'you cannot grant permissions you do not have yourself' using errcode = '42501';
  end if;
end;
$$;

create function private.clean_permissions(perms text[])
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  cleaned text[];
begin
  select coalesce(array_agg(distinct p order by p), '{}'::text[])
    into cleaned
    from unnest(coalesce(perms, '{}'::text[])) as p;
  if not (cleaned <@ private.all_permissions()) then
    raise exception 'unknown permission' using errcode = '22023';
  end if;
  return cleaned;
end;
$$;

revoke all on function
  private.all_permissions(), private.permissions_of(uuid, uuid),
  private.has_permission(uuid, uuid, text), private.require_permission(uuid, text),
  private.assert_can_grant(uuid, uuid, text[]), private.clean_permissions(text[])
  from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Role management
-- ---------------------------------------------------------------------------
create function public.create_role(p_group uuid, p_name text, p_rank integer, p_permissions text[])
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'MANAGE_ROLES');
  perms text[] := private.clean_permissions(p_permissions);
  rid uuid;
begin
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'role name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if p_rank is null or p_rank not between 1 and 99 then
    raise exception 'rank must be between 1 and 99' using errcode = '22023';
  end if;
  perform private.assert_can_grant(p_group, me, perms);
  if exists (select 1 from public.roles where group_id = p_group and name = btrim(p_name)) then
    raise exception 'a role with this name already exists' using errcode = 'P0001';
  end if;

  insert into public.roles (group_id, name, rank, permissions)
  values (p_group, btrim(p_name), p_rank, perms)
  returning id into rid;
  perform private.write_audit(p_group, me, 'role.created', 'role', rid, null,
    jsonb_build_object('name', btrim(p_name), 'rank', p_rank, 'permissions', perms));
  return rid;
end;
$$;

create function public.update_role(p_role uuid, p_name text, p_rank integer, p_permissions text[])
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  old public.roles;
  me uuid;
  perms text[] := private.clean_permissions(p_permissions);
begin
  select * into old from public.roles where id = p_role;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(old.group_id, 'MANAGE_ROLES');
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'role name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if p_rank is null or p_rank not between 1 and 99 then
    raise exception 'rank must be between 1 and 99' using errcode = '22023';
  end if;
  perform private.assert_can_grant(old.group_id, me, old.permissions || perms);
  if exists (
    select 1 from public.roles
     where group_id = old.group_id and name = btrim(p_name) and id <> p_role
  ) then
    raise exception 'a role with this name already exists' using errcode = 'P0001';
  end if;

  update public.roles set name = btrim(p_name), rank = p_rank, permissions = perms where id = p_role;
  perform private.write_audit(old.group_id, me, 'role.updated', 'role', p_role,
    jsonb_build_object('name', old.name, 'rank', old.rank, 'permissions', old.permissions),
    jsonb_build_object('name', btrim(p_name), 'rank', p_rank, 'permissions', perms));
end;
$$;

create function public.delete_role(p_role uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  old public.roles;
  me uuid;
begin
  select * into old from public.roles where id = p_role;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(old.group_id, 'MANAGE_ROLES');
  perform private.assert_can_grant(old.group_id, me, old.permissions);
  delete from public.roles where id = p_role;
  perform private.write_audit(old.group_id, me, 'role.deleted', 'role', p_role,
    jsonb_build_object('name', old.name, 'rank', old.rank, 'permissions', old.permissions), null);
end;
$$;

create function public.list_roles(p_group uuid)
returns table (id uuid, name text, rank integer, permissions text[], member_count bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_member(p_group);
  return query
    select r.id, r.name, r.rank, r.permissions,
           (select count(*) from public.group_members m
             where m.role_id = r.id and m.status = 'ACTIVE')
      from public.roles r
     where r.group_id = p_group
     order by r.rank, r.name;
end;
$$;

-- Give a member a leader role (or take it away with a null role). A member holds at most one.
create function public.assign_role(p_group uuid, p_user uuid, p_role uuid default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'MANAGE_ROLES');
  old_role uuid;
  old_perms text[];
  new_perms text[];
begin
  if p_user = (select admin_user_id from public.groups where id = p_group) then
    raise exception 'the group admin already has every permission and cannot hold a role'
      using errcode = 'P0001';
  end if;
  if p_user = me and not private.is_group_admin(p_group, me) then
    raise exception 'you cannot change your own role' using errcode = '42501';
  end if;
  select role_id into old_role from public.group_members
   where group_id = p_group and user_id = p_user and status = 'ACTIVE';
  if not found then
    raise exception 'member not found' using errcode = 'P0001';
  end if;

  select permissions into old_perms from public.roles where id = old_role;
  if p_role is not null then
    select permissions into new_perms from public.roles where id = p_role and group_id = p_group;
    if new_perms is null then
      raise exception 'role not found' using errcode = 'P0001';
    end if;
  end if;
  perform private.assert_can_grant(p_group, me, coalesce(old_perms, '{}') || coalesce(new_perms, '{}'));

  update public.group_members set role_id = p_role
   where group_id = p_group and user_id = p_user;
  perform private.write_audit(p_group, me, 'role.assigned', 'profile', p_user,
    jsonb_build_object('role_id', old_role), jsonb_build_object('role_id', p_role));
  perform private.notify(p_user, 'group.role_changed',
    jsonb_build_object('group_id', p_group, 'role_id', p_role));
end;
$$;

-- Rank / title shown next to a member's name ("Sergeant") and qualification tags ("Armed").
create function public.set_member_details(
  p_group uuid, p_user uuid, p_rank_title text, p_tags text[] default '{}'
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'MANAGE_MEMBERS');
  title text := nullif(btrim(coalesce(p_rank_title, '')), '');
  tags text[];
begin
  if title is not null and char_length(title) > 60 then
    raise exception 'rank title is too long (max 60 characters)' using errcode = '22023';
  end if;
  select coalesce(array_agg(distinct t order by t), '{}'::text[])
    into tags
    from (select btrim(x) as t from unnest(coalesce(p_tags, '{}'::text[])) x) s
   where t <> '';
  if cardinality(tags) > 20 or exists (select 1 from unnest(tags) t where char_length(t) > 30) then
    raise exception 'too many or too long tags (max 20 tags of 30 characters)' using errcode = '22023';
  end if;

  update public.group_members set rank_title = title, qualification_tags = tags
   where group_id = p_group and user_id = p_user and status = 'ACTIVE';
  if not found then
    raise exception 'member not found' using errcode = 'P0001';
  end if;
  perform private.write_audit(p_group, me, 'member.details_changed', 'profile', p_user, null,
    jsonb_build_object('rank_title', title, 'tags', tags));
end;
$$;

create function public.my_permissions(p_group uuid)
returns text[]
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
begin
  return private.permissions_of(p_group, me);
end;
$$;

-- Members list now also names each person's role.
drop function public.list_group_members(uuid);
create function public.list_group_members(p_group uuid)
returns table (
  user_id uuid, display_name text, photo_url text, about text, role_id uuid, role_name text,
  role_rank integer, rank_title text, qualification_tags text[], is_admin boolean,
  joined_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_member(p_group);
  return query
    select m.user_id, p.display_name, p.photo_url, p.about, m.role_id, r.name, r.rank,
           m.rank_title, m.qualification_tags, g.admin_user_id = m.user_id, m.joined_at
      from public.group_members m
      join public.groups g on g.id = m.group_id
      join public.profiles p on p.id = m.user_id
      left join public.roles r on r.id = m.role_id
     where m.group_id = p_group and m.status = 'ACTIVE'
     order by (g.admin_user_id = m.user_id) desc, r.rank nulls last, p.display_name;
end;
$$;

-- Group settings now need MANAGE_GROUP_SETTINGS (the admin always has it).
create or replace function public.update_group(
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
  me uuid := private.require_permission(p_group, 'MANAGE_GROUP_SETTINGS');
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

-- Removing someone also clears their role (kept from Phase 2); transferring admin makes the
-- new admin role-free (kept from Phase 2). A removed leader loses permissions immediately
-- because permissions_of() only looks at ACTIVE members.

-- ---------------------------------------------------------------------------
-- Function privileges
-- ---------------------------------------------------------------------------
revoke all on function
  public.create_role(uuid, text, integer, text[]),
  public.update_role(uuid, text, integer, text[]),
  public.delete_role(uuid),
  public.list_roles(uuid),
  public.assign_role(uuid, uuid, uuid),
  public.set_member_details(uuid, uuid, text, text[]),
  public.my_permissions(uuid),
  public.list_group_members(uuid)
  from public, anon;
grant execute on function
  public.create_role(uuid, text, integer, text[]),
  public.update_role(uuid, text, integer, text[]),
  public.delete_role(uuid),
  public.list_roles(uuid),
  public.assign_role(uuid, uuid, uuid),
  public.set_member_details(uuid, uuid, text, text[]),
  public.my_permissions(uuid),
  public.list_group_members(uuid)
  to authenticated;
