-- Owner request (2026-12-10): "on the duty schedule a person on a post is shown with their profile picture and
-- name (and their group in a shared community schedule); in chats the sender is shown with their picture, and
-- their name in group chats". The schedule board and the message list now also give the person's picture (the
-- storage path of their avatar; the phones sign it). Only people who may already see the schedule or the chat get
-- it, as for the names.

create or replace function public.get_schedule(p_schedule uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  sch public.schedules;
  g public.groups;
  mine uuid[];
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found or me is null or not private.can_view_schedule(p_schedule, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select * into g from public.groups where id = sch.group_id;
  mine := case when sch.kind = 'JOINT' then private.my_joint_groups(p_schedule, me) else '{}'::uuid[] end;
  return jsonb_build_object(
    'id', sch.id, 'group_id', sch.group_id, 'name', sch.name, 'kind', sch.kind, 'status', sch.status,
    'period_type', sch.period_type, 'start_date', sch.start_date, 'end_date', sch.end_date,
    'revision', sch.revision, 'published_revision', sch.published_revision, 'timezone', g.timezone,
    'locked_by', sch.locked_by,
    'locked_by_name', case when sch.kind = 'GROUP' and sch.locked_at > now() - interval '15 minutes'
      then (select p.display_name from public.profiles p where p.id = sch.locked_by) end,
    'locked_by_me', sch.kind = 'GROUP' and sch.locked_by = me and sch.locked_at > now() - interval '15 minutes',
    'joint', case when sch.kind = 'JOINT' then jsonb_build_object(
        'stage', sch.joint_stage,
        'host_group_id', sch.group_id, 'host_group_name', g.name,
        'code', case when private.has_permission(sch.group_id, me, 'JOINT_SCHEDULE') then sch.joint_code end,
        'code_expires_at', case when private.has_permission(sch.group_id, me, 'JOINT_SCHEDULE') then sch.code_expires_at end,
        'require_approval', sch.require_approval,
        'my_groups', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'name', x.name) order by x.name), '[]'::jsonb)
                        from public.groups x where x.id = any (mine)),
        'participants', (select coalesce(jsonb_agg(jsonb_build_object(
                'group_id', p.group_id, 'name', pg.name, 'status', p.status, 'ready', p.ready,
                'is_host', p.is_host, 'shared', p.shared_at is not null,
                'filled', (select count(*) from public.assignments a where a.schedule_id = sch.id and a.member_group_id = p.group_id))
                order by p.is_host desc, pg.name), '[]'::jsonb)
            from public.joint_participants p join public.groups pg on pg.id = p.group_id
           where p.schedule_id = sch.id
             and (p.status = 'JOINED' or cardinality(mine) > 0 and private.has_permission(sch.group_id, me, 'JOINT_SCHEDULE'))))
      end,
    'slots', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', sl.id, 'duty_id', sl.duty_id, 'duty_name', sl.duty_name, 'duty_color', sl.duty_color,
        'post_id', sl.post_id, 'post_name', sl.post_name, 'shift_id', sl.shift_id, 'shift_name', sl.shift_name,
        'date', sl.slot_date, 'unit', sl.unit, 'starts_at', sl.starts_at, 'ends_at', sl.ends_at,
        'start_local', to_char(sl.starts_at at time zone g.timezone, 'HH24:MI'),
        'end_local', to_char(sl.ends_at at time zone g.timezone, 'HH24:MI'),
        'locked', sl.locked, 'needs_replacement', sl.needs_replacement, 'changed_rev', sl.changed_rev,
        'user_id', a.user_id, 'user_name', p.display_name, 'user_photo', p.photo_url, 'rank_title', gm.rank_title,
        'member_group_id', a.member_group_id, 'member_group_name', mg.name,
        'source', a.source, 'warnings', coalesce(a.warnings, '[]'::jsonb)
      ) order by sl.slot_date, sl.starts_at, sl.duty_name, sl.post_name, sl.shift_name, sl.unit)
      from public.schedule_slots sl
      left join public.assignments a on a.slot_id = sl.id
      left join public.profiles p on p.id = a.user_id
      left join public.groups mg on mg.id = a.member_group_id
      left join public.group_members gm on gm.group_id = a.member_group_id and gm.user_id = a.user_id
      where sl.schedule_id = sch.id), '[]'::jsonb)
  );
end;
$$;

drop function public.list_messages(uuid, timestamptz, integer);
create function public.list_messages(p_conversation uuid, p_before timestamptz default null, p_limit integer default 50)
returns table (
  id uuid, sender_id uuid, sender_name text, kind text, body text, image_path text,
  reply_to uuid, reply_body text, reply_sender_name text, client_id uuid, created_at timestamptz,
  recipients integer, delivered_count integer, read_count integer,
  sender_username text, reply_sender_username text, deleted_at timestamptz, sender_photo text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null or not private.can_read_conversation(p_conversation, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_limit is null or p_limit < 1 or p_limit > 200 then
    raise exception 'ask for 1 to 200 messages' using errcode = '22023';
  end if;
  return query
    select m.id, m.sender_id, sp.display_name, m.kind, m.body, m.image_path,
           m.reply_to, case when r.deleted_at is null then r.body else '' end, rp.display_name, m.client_id, m.created_at,
           case when m.sender_id = me then private.conversation_recipients(p_conversation, m.sender_id) else 0 end,
           case when m.sender_id = me then (select count(*)::integer from public.message_receipts x
                                              where x.message_id = m.id and x.user_id <> me and x.delivered_at is not null) else 0 end,
           case when m.sender_id = me then (select count(*)::integer from public.message_receipts x
                                              where x.message_id = m.id and x.user_id <> me and x.read_at is not null) else 0 end,
           sp.username, rp.username, m.deleted_at, sp.photo_url
      from public.messages m
      left join public.profiles sp on sp.id = m.sender_id
      left join public.messages r on r.id = m.reply_to
      left join public.profiles rp on rp.id = r.sender_id
     where m.conversation_id = p_conversation and (p_before is null or m.created_at < p_before)
       and (m.expires_at is null or m.expires_at > now())
     order by m.created_at desc
     limit p_limit;
end;
$$;
revoke all on function public.list_messages(uuid, timestamptz, integer) from public, anon;
grant execute on function public.list_messages(uuid, timestamptz, integer) to authenticated;
