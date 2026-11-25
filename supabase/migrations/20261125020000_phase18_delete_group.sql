-- Owner request: the group admin can delete a group. Everything inside it (members, duties,
-- schedules, tasks, chats, requests) goes with it, because every table points at the group with
-- "on delete cascade". A group that hosts a joint schedule other groups take part in cannot be
-- deleted until that joint schedule is deleted, so another group never loses its work.

create function public.delete_group(p_group uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  g public.groups;
begin
  select * into g from public.groups where id = p_group;
  if g.id is null or not private.is_member(p_group, me) then
    raise exception 'not found' using errcode = 'PT404';
  end if;
  if g.admin_user_id <> me then
    raise exception 'forbidden: only the group admin can delete the group' using errcode = '42501';
  end if;
  if exists (
    select 1
      from public.joint_participants host
      join public.joint_participants other on other.schedule_id = host.schedule_id and other.group_id <> host.group_id
     where host.group_id = p_group and host.is_host
  ) then
    raise exception 'this group hosts a joint schedule that other groups take part in; delete that schedule first'
      using errcode = 'P0001';
  end if;
  delete from public.groups where id = p_group;
end;
$$;
revoke all on function public.delete_group(uuid) from public, anon;
grant execute on function public.delete_group(uuid) to authenticated;
