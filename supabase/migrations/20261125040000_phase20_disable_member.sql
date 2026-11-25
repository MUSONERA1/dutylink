-- Owner request: the people who manage members can DISABLE a member and enable them again.
-- A disabled member keeps their place (role, rank) but the group is closed to them: it is
-- gone from their lists, its chat and schedules and tasks no longer reach them, and they can
-- not be put on a schedule or given a task. Enabling brings everything back.
--
-- This works through the member status: every function and policy already counts only ACTIVE
-- members, so DISABLED is simply not active.

alter table public.group_members drop constraint if exists group_members_status_check;
alter table public.group_members
  add constraint group_members_status_check check (status in ('ACTIVE', 'DISABLED', 'REMOVED', 'LEFT'));

create function public.set_member_enabled(p_group uuid, p_user uuid, p_enabled boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_manager(p_group);
begin
  if p_user = (select admin_user_id from public.groups where id = p_group) then
    raise exception 'the group admin cannot be disabled' using errcode = 'P0001';
  end if;
  if p_user = me then
    raise exception 'you cannot disable yourself' using errcode = 'P0001';
  end if;
  update public.group_members
     set status = case when p_enabled then 'ACTIVE' else 'DISABLED' end, updated_at = now()
   where group_id = p_group and user_id = p_user
     and status = case when p_enabled then 'DISABLED' else 'ACTIVE' end;
  if not found then
    raise exception 'member not found' using errcode = 'P0001';
  end if;

  if not p_enabled then
    -- Their coming places and days are flagged so the leaders find a replacement.
    update public.schedule_slots sl set needs_replacement = true
     where sl.starts_at > now()
       and exists (
         select 1 from public.assignments a
           join public.schedules sc on sc.id = sl.schedule_id
          where a.slot_id = sl.id and a.user_id = p_user and sc.status in ('DRAFT', 'SHARED')
       );
    update public.task_occurrences set needs_reassign = true
     where group_id = p_group and assignee_id = p_user and status <> 'DONE' and occ_date >= current_date;
  end if;

  perform private.write_audit(p_group, me, case when p_enabled then 'member.enabled' else 'member.disabled' end,
    'member', p_user, null, jsonb_build_object('enabled', p_enabled));
end;
$$;
revoke all on function public.set_member_enabled(uuid, uuid, boolean) from public, anon;
grant execute on function public.set_member_enabled(uuid, uuid, boolean) to authenticated;

-- The member list: managers also see the disabled people (to enable them again).
drop function public.list_group_members(uuid);
create function public.list_group_members(p_group uuid)
returns table (
  user_id uuid, display_name text, photo_url text, about text, role_id uuid, role_name text,
  role_rank integer, rank_title text, qualification_tags text[], is_admin boolean,
  joined_at timestamptz, schedulable boolean, member_status text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  manager boolean;
begin
  perform private.require_member(p_group);
  manager := private.me_has_permission(p_group, 'MANAGE_MEMBERS');
  return query
    select m.user_id, p.display_name, p.photo_url, p.about, m.role_id, r.name, r.rank,
           m.rank_title, m.qualification_tags, g.admin_user_id = m.user_id, m.joined_at, m.schedulable, m.status
      from public.group_members m
      join public.groups g on g.id = m.group_id
      join public.profiles p on p.id = m.user_id
      left join public.roles r on r.id = m.role_id
     where m.group_id = p_group and (m.status = 'ACTIVE' or (manager and m.status = 'DISABLED'))
     order by (g.admin_user_id = m.user_id) desc, m.status, r.rank nulls last, p.display_name;
end;
$$;
revoke all on function public.list_group_members(uuid) from public, anon;
grant execute on function public.list_group_members(uuid) to authenticated;

-- One member's profile: picture, name, about, role. The phone number is only for the people who
-- manage members (and for the person themself).
create function public.get_member_profile(p_group uuid, p_user uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  manager boolean;
  m public.group_members;
  g public.groups;
  p public.profiles;
  r public.roles;
begin
  perform private.require_member(p_group);
  manager := private.me_has_permission(p_group, 'MANAGE_MEMBERS');
  select * into m from public.group_members
   where group_id = p_group and user_id = p_user
     and (status = 'ACTIVE' or (manager and status = 'DISABLED'));
  if m.id is null then
    raise exception 'not found' using errcode = 'PT404';
  end if;
  select * into g from public.groups where id = p_group;
  select * into p from public.profiles where id = p_user;
  select * into r from public.roles where id = m.role_id;
  return jsonb_build_object(
    'user_id', p.id,
    'display_name', p.display_name,
    'photo_url', p.photo_url,
    'about', p.about,
    'phone', case when manager or p_user = auth.uid() then p.phone_e164 end,
    'role_name', r.name,
    'rank_title', m.rank_title,
    'qualification_tags', m.qualification_tags,
    'is_admin', g.admin_user_id = p_user,
    'status', m.status,
    'schedulable', m.schedulable,
    'joined_at', m.joined_at
  );
end;
$$;
revoke all on function public.get_member_profile(uuid, uuid) from public, anon;
grant execute on function public.get_member_profile(uuid, uuid) to authenticated;
