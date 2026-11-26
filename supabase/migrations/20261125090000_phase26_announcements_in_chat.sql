-- Owner request: an announcement a group admin forwards or writes also appears in the group's
-- chat (as a system message), so members who live in the chat see it there too.

-- The group admin forwards a community announcement to the members of their group.
create or replace function public.forward_announcement(p_announcement uuid, p_group uuid, p_note text default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_admin(p_group);
  src public.announcements;
  fwd uuid;
begin
  select * into src from public.announcements where id = p_announcement and group_id is null;
  if src.id is null or not exists (
    select 1 from public.announcement_targets t where t.announcement_id = p_announcement and t.group_id = p_group
  ) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select id into fwd from public.announcements where source_id = p_announcement and group_id = p_group;
  if fwd is not null then
    return fwd; -- already forwarded
  end if;
  insert into public.announcements (community_id, group_id, source_id, title, body, created_by)
  values (src.community_id, p_group, p_announcement, src.title,
          case when nullif(btrim(coalesce(p_note, '')), '') is null then src.body
               else btrim(p_note) || E'\n\n' || src.body end,
          me)
  returning id into fwd;
  perform private.notify_group_announcement(p_group, fwd, src.title, me);
  perform private.add_system_message(private.ensure_group_conversation(p_group),
    E'📢 ' || src.title || E'

' ||
    case when nullif(btrim(coalesce(p_note, '')), '') is null then src.body
         else btrim(p_note) || E'

' || src.body end);
  perform private.write_audit(p_group, me, 'announcement.forwarded', 'announcement', fwd, null,
    jsonb_build_object('source', p_announcement));
  return fwd;
end;
$$;
revoke all on function public.forward_announcement(uuid, uuid, text) from public, anon;
grant execute on function public.forward_announcement(uuid, uuid, text) to authenticated;

-- The group admin writes a new announcement for their own group.
create or replace function public.send_group_announcement(p_group uuid, p_title text, p_body text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_admin(p_group);
  ann uuid;
begin
  perform private.announce_validate(p_title, p_body);
  insert into public.announcements (community_id, group_id, title, body, created_by)
  values ((select community_id from public.groups where id = p_group), p_group, btrim(p_title), btrim(p_body), me)
  returning id into ann;
  perform private.notify_group_announcement(p_group, ann, btrim(p_title), me);
  perform private.add_system_message(private.ensure_group_conversation(p_group),
    E'📢 ' || btrim(p_title) || E'

' || btrim(p_body));
  perform private.write_audit(p_group, me, 'announcement.sent', 'announcement', ann, null, '{}'::jsonb);
  return ann;
end;
$$;
revoke all on function public.send_group_announcement(uuid, text, text) from public, anon;
grant execute on function public.send_group_announcement(uuid, text, text) to authenticated;

