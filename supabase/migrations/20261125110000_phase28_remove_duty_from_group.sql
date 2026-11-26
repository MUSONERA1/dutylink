-- Owner request: under the posts of a community duty the super admin sees every group that has
-- it, can take it back from a group (and give it to another one). A group that already used the
-- duty in a schedule keeps it: removing would change that schedule.
create function public.remove_library_duty_group(p_item uuid, p_group uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  lib public.community_library;
  me uuid;
  did uuid;
begin
  select * into lib from public.community_library where id = p_item and kind = 'DUTY';
  if lib.id is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_community_admin(lib.community_id);
  if not (p_group = any (lib.groups)) then
    raise exception 'that group does not have this duty' using errcode = 'P0001';
  end if;
  select id into did from public.duties where group_id = p_group and library_id = p_item;
  if did is not null then
    if exists (select 1 from public.schedule_slots s where s.duty_id = did) then
      raise exception 'that group already used this duty in a schedule' using errcode = 'P0001';
    end if;
    delete from public.duties where id = did;
    perform private.write_audit(p_group, me, 'duty.removed_by_community', 'duty', did, null,
      jsonb_build_object('library', p_item));
  end if;
  update public.community_library set groups = array_remove(groups, p_group) where id = p_item;
  perform private.notify(a.admin_user_id, 'library_removed',
    jsonb_build_object('group_id', p_group, 'title', lib.title, 'community_id', lib.community_id))
    from public.groups a where a.id = p_group and a.admin_user_id <> me;
end;
$$;
revoke all on function public.remove_library_duty_group(uuid, uuid) from public, anon;
grant execute on function public.remove_library_duty_group(uuid, uuid) to authenticated;
