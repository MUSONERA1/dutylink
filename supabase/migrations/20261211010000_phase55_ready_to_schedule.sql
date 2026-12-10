-- Owner request (2026-12-11): "on scheduling, the duty scheduler or the admin can go to the list of all
-- members and switch on or off 'ready to be scheduled'". Until now only holders of MANAGE_MEMBERS (and the
-- admin) could; the people who make schedules (SCHEDULE) now can too. A member switched off is never put on a
-- schedule (by hand or automatically), as before.

create or replace function public.set_member_schedulable(p_group uuid, p_user uuid, p_value boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
begin
  if not (private.has_permission(p_group, me, 'MANAGE_MEMBERS') or private.has_permission(p_group, me, 'SCHEDULE')) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_value is null then
    raise exception 'say on or off' using errcode = '22023';
  end if;
  update public.group_members set schedulable = p_value, updated_at = now()
   where group_id = p_group and user_id = p_user and status = 'ACTIVE';
  if not found then
    raise exception 'member not found' using errcode = 'P0001';
  end if;
  perform private.write_audit(p_group, me, 'member.scheduling', 'member', p_user,
    null, jsonb_build_object('schedulable', p_value));
end;
$$;
