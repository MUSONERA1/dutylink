-- Owner request (2026-12-11), as in WhatsApp:
-- - pin a chat or a group to the top of my chats (at most 3; only for me), and unpin it;
-- - pin a message for 24 hours, 7 days or 30 days, for everybody in the chat (at most 3 at a time: pinning
--   a 4th unpins the oldest), and unpin it; the chat shows them in a bar under its title;
-- - delete my notifications (one, several, or all), delete an announcement (its writer, the group admin, or for a
--   community announcement the community admins), and remove a task I accepted or finished from my list (the
--   person who gave it keeps every record);
-- - forms: first name and last name (typed by the member, filled in from the profile on the phone) and an
--   attached file (PDF, Word, Excel, text) next to the image; the request attachments bucket takes those files.

-- ===========================================================================
-- 1. Pinned chats (per person)
-- ===========================================================================
alter table public.conversation_state add column pinned_at timestamptz;

create function public.set_chat_pinned(p_conversation uuid, p_pinned boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null or not private.can_read_conversation(p_conversation, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if coalesce(p_pinned, false) and (
    select count(*) from public.conversation_state s
     where s.user_id = me and s.pinned_at is not null and s.conversation_id <> p_conversation
       and private.can_read_conversation(s.conversation_id, me)) >= 3 then
    raise exception 'you can pin up to 3 chats' using errcode = 'P0001';
  end if;
  insert into public.conversation_state (conversation_id, user_id, pinned_at)
  values (p_conversation, me, case when p_pinned then now() end)
  on conflict (conversation_id, user_id) do update set pinned_at = excluded.pinned_at;
end;
$$;
revoke all on function public.set_chat_pinned(uuid, boolean) from public, anon;
grant execute on function public.set_chat_pinned(uuid, boolean) to authenticated;

drop function public.list_my_conversations();
create function public.list_my_conversations()
returns table (
  id uuid, type text, title text, group_id uuid, community_id uuid, schedule_id uuid, other_user_id uuid,
  photo_path text, last_body text, last_kind text, last_sender_name text, last_at timestamptz,
  unread integer, muted boolean, can_post boolean, disappear_seconds integer, pinned boolean
)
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
  -- Every group and community I belong to has its chat from the first look.
  perform private.ensure_group_conversation(m.group_id)
    from public.group_members m where m.user_id = me and m.status = 'ACTIVE';
  perform private.ensure_announcements_conversation(c.id)
    from public.communities c where private.is_community_member(c.id, me);
  return query
    select c.id, c.type,
           case c.type
             when 'GROUP' then (select g.name from public.groups g where g.id = c.group_id)
             when 'ANNOUNCEMENTS' then (select x.name from public.communities x where x.id = c.community_id)
             when 'JOINT' then (select s.name from public.schedules s where s.id = c.schedule_id)
             else (select p.display_name from public.conversation_members o join public.profiles p on p.id = o.user_id
                    where o.conversation_id = c.id and o.user_id <> me limit 1)
           end,
           c.group_id, c.community_id, c.schedule_id,
           (select o.user_id from public.conversation_members o where o.conversation_id = c.id and o.user_id <> me and c.type = 'DIRECT' limit 1),
           case c.type when 'GROUP' then (select g.photo_url from public.groups g where g.id = c.group_id) end,
           lm.body, lm.kind, lp.display_name, lm.created_at,
           (select count(*)::integer from public.messages u
             where u.conversation_id = c.id and u.sender_id is distinct from me
               and u.created_at > coalesce(st.last_read_at, 'epoch')
               and (u.expires_at is null or u.expires_at > now())),
           coalesce(st.muted, false),
           private.can_post_conversation(c.id, me),
           c.disappear_seconds,
           st.pinned_at is not null
      from public.conversations c
      left join public.conversation_state st on st.conversation_id = c.id and st.user_id = me
      left join lateral (
        select m.body, m.kind, m.sender_id, m.created_at from public.messages m
         where m.conversation_id = c.id and (m.expires_at is null or m.expires_at > now())
         order by m.created_at desc limit 1
      ) lm on true
      left join public.profiles lp on lp.id = lm.sender_id
     where private.can_read_conversation(c.id, me)
     -- Pinned chats first (the last pinned on top), then the newest.
     order by st.pinned_at desc nulls last, coalesce(lm.created_at, c.created_at) desc;
end;
$$;
revoke all on function public.list_my_conversations() from public, anon;
grant execute on function public.list_my_conversations() to authenticated;

-- ===========================================================================
-- 2. Pinned messages (for everybody in the chat, for a while)
-- ===========================================================================
alter table public.messages
  add column pinned_until timestamptz,
  add column pinned_by uuid references public.profiles (id) on delete set null,
  add column pinned_at timestamptz;
create index messages_pinned on public.messages (conversation_id) where pinned_until is not null;

create function public.pin_message(p_message uuid, p_seconds integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  m public.messages;
  who text;
begin
  select * into m from public.messages where id = p_message;
  if not found or me is null or not private.can_read_conversation(m.conversation_id, me)
     or not private.can_post_conversation(m.conversation_id, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_seconds is null or p_seconds not in (86400, 604800, 2592000) then
    raise exception 'pin for 24 hours, 7 days or 30 days' using errcode = '22023';
  end if;
  if m.deleted_at is not null or m.kind = 'SYSTEM' then
    raise exception 'this message cannot be pinned' using errcode = '22023';
  end if;
  update public.messages
     set pinned_until = now() + make_interval(secs => p_seconds), pinned_by = me, pinned_at = now()
   where id = p_message;
  -- At most 3 pinned at a time: the oldest pin goes.
  update public.messages set pinned_until = null, pinned_by = null, pinned_at = null
   where id in (
     select x.id from public.messages x
      where x.conversation_id = m.conversation_id and x.pinned_until > now()
      order by x.pinned_at desc
      offset 3);
  select display_name into who from public.profiles where id = me;
  perform private.add_system_message(m.conversation_id, coalesce(who, '') || ' pinned a message');
end;
$$;
revoke all on function public.pin_message(uuid, integer) from public, anon;
grant execute on function public.pin_message(uuid, integer) to authenticated;

create function public.unpin_message(p_message uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  m public.messages;
begin
  select * into m from public.messages where id = p_message;
  if not found or me is null or not private.can_read_conversation(m.conversation_id, me)
     or not private.can_post_conversation(m.conversation_id, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  update public.messages set pinned_until = null, pinned_by = null, pinned_at = null where id = p_message;
end;
$$;
revoke all on function public.unpin_message(uuid) from public, anon;
grant execute on function public.unpin_message(uuid) to authenticated;

-- The messages pinned in a chat now, the last pinned first.
create function public.list_pinned_messages(p_conversation uuid)
returns table (
  id uuid, sender_name text, kind text, body text, image_path text, created_at timestamptz,
  pinned_until timestamptz, pinned_by_name text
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
  return query
    select m.id, sp.display_name, m.kind, m.body, m.image_path, m.created_at, m.pinned_until, pb.display_name
      from public.messages m
      left join public.profiles sp on sp.id = m.sender_id
      left join public.profiles pb on pb.id = m.pinned_by
     where m.conversation_id = p_conversation and m.pinned_until > now() and m.deleted_at is null
       and (m.expires_at is null or m.expires_at > now())
     order by m.pinned_at desc;
end;
$$;
revoke all on function public.list_pinned_messages(uuid) from public, anon;
grant execute on function public.list_pinned_messages(uuid) to authenticated;

-- ===========================================================================
-- 3. Deleting notifications, announcements, and tasks from my list
-- ===========================================================================
-- My notifications: those given, or all of them (null).
create function public.delete_my_notifications(p_ids uuid[] default null)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  n integer;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  delete from public.notifications
   where user_id = me and (p_ids is null or id = any (p_ids));
  get diagnostics n = row_count;
  return n;
end;
$$;
revoke all on function public.delete_my_notifications(uuid[]) from public, anon;
grant execute on function public.delete_my_notifications(uuid[]) to authenticated;

-- An announcement goes for everybody: deleted by its writer, the admin of its group, or (sent to the group
-- admins by the community) a community admin. Copies forwarded to groups stay.
create function public.delete_announcement(p_announcement uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  a public.announcements;
begin
  select * into a from public.announcements where id = p_announcement;
  if not found or me is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if not (a.created_by = me
          or (a.group_id is not null and private.is_group_admin(a.group_id, me))
          or (a.group_id is null and exists (
                select 1 from public.community_admins ca where ca.community_id = a.community_id and ca.user_id = me))) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  delete from public.announcements where id = p_announcement;
end;
$$;
revoke all on function public.delete_announcement(uuid) from public, anon;
grant execute on function public.delete_announcement(uuid) to authenticated;

-- A task day I accepted or finished leaves my list (the giver keeps the record).
alter table public.task_occurrences add column hidden_at timestamptz;

create function public.hide_my_task(p_occurrence uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  o public.task_occurrences;
begin
  select * into o from public.task_occurrences where id = p_occurrence;
  if not found or me is null or o.assignee_id is distinct from me then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if o.status <> 'DONE' and o.accepted_at is null then
    raise exception 'only a task you accepted or finished can be removed' using errcode = '22023';
  end if;
  update public.task_occurrences set hidden_at = now() where id = p_occurrence;
end;
$$;
revoke all on function public.hide_my_task(uuid) from public, anon;
grant execute on function public.hide_my_task(uuid) to authenticated;

create or replace function public.my_tasks(p_from date, p_to date)
returns table (
  id uuid, task_id uuid, group_id uuid, group_name text, title text, description text, location text,
  priority text, checklist jsonb, attachment_path text, occ_date date, starts_at timestamptz, due_at timestamptz,
  status text, is_overdue boolean, checklist_state jsonb, note text, photo_path text, completed_at timestamptz,
  due_local text, accepted_at timestamptz
)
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
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 92 then
    raise exception 'ask for at most 92 days' using errcode = '22023';
  end if;
  return query
    select o.id, o.task_id, o.group_id, g.name, t.title, t.description, t.location, t.priority, t.checklist,
           t.attachment_path, o.occ_date, o.starts_at, o.due_at, o.status, (o.status <> 'DONE' and o.due_at < now()),
           o.checklist_state, o.note, o.photo_path, o.completed_at,
           to_char(o.due_at at time zone g.timezone, 'HH24:MI'), o.accepted_at
      from public.task_occurrences o
      join public.tasks t on t.id = o.task_id
      join public.groups g on g.id = o.group_id
     where o.assignee_id = me and o.occ_date between p_from and p_to and o.hidden_at is null
     order by o.due_at, t.title;
end;
$$;

-- ===========================================================================
-- 4. Forms: first name, last name, attached files
-- ===========================================================================
create or replace function private.clean_form_fields(p_fields jsonb)
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
declare
  f jsonb;
  fid text;
  label text;
  ftype text;
  opts jsonb;
  o jsonb;
  ids text[] := '{}';
  result jsonb := '[]'::jsonb;
  n integer := 0;
  answered boolean;
begin
  if p_fields is null or jsonb_typeof(p_fields) = 'null' then
    return '[]'::jsonb;
  end if;
  if jsonb_typeof(p_fields) <> 'array' then
    raise exception 'the questions must be a list' using errcode = '22023';
  end if;
  if jsonb_array_length(p_fields) > 30 then
    raise exception 'a form can have at most 30 questions' using errcode = '22023';
  end if;
  for f in select value from jsonb_array_elements(p_fields) loop
    n := n + 1;
    if jsonb_typeof(f) <> 'object' then
      raise exception 'each question must be an object' using errcode = '22023';
    end if;
    fid := nullif(btrim(coalesce(f ->> 'id', '')), '');
    if fid is null then
      fid := 'q' || n;
    end if;
    if fid !~ '^[A-Za-z0-9_-]{1,40}$' or fid = any (ids) then
      raise exception 'each question needs its own id' using errcode = '22023';
    end if;
    ids := ids || fid;
    ftype := f ->> 'type';
    if ftype is null or ftype not in ('TEXT', 'LONG_TEXT', 'NUMBER', 'DATE', 'TIME', 'YES_NO', 'CHOICE',
                                      'MULTI_CHOICE', 'PHOTO', 'FILE', 'FULL_NAME', 'FIRST_NAME', 'LAST_NAME',
                                      'MEMBER_ID', 'PHONE', 'SECTION') then
      raise exception 'unknown kind of answer' using errcode = '22023';
    end if;
    label := btrim(coalesce(f ->> 'label', ''));
    if char_length(label) not between 1 and (case when ftype = 'SECTION' then 300 else 80 end) then
      raise exception 'each question must be 1 to 80 characters (a text block up to 300)' using errcode = '22023';
    end if;
    opts := null;
    if ftype in ('CHOICE', 'MULTI_CHOICE') then
      if jsonb_typeof(f -> 'options') is distinct from 'array' then
        raise exception 'a list question needs its choices' using errcode = '22023';
      end if;
      opts := '[]'::jsonb;
      for o in select value from jsonb_array_elements(f -> 'options') loop
        if jsonb_typeof(o) <> 'string' or char_length(btrim(o #>> '{}')) not between 1 and 60 then
          raise exception 'each choice must be 1 to 60 characters' using errcode = '22023';
        end if;
        if not opts ? btrim(o #>> '{}') then
          opts := opts || jsonb_build_array(btrim(o #>> '{}'));
        end if;
      end loop;
      if jsonb_array_length(opts) not between 2 and 20 then
        raise exception 'a list question needs 2 to 20 different choices' using errcode = '22023';
      end if;
    end if;
    -- Filled in by the server, or nothing to answer: never "must be answered".
    answered := ftype not in ('FULL_NAME', 'MEMBER_ID', 'PHONE', 'SECTION');
    result := result || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
      'id', fid, 'label', label, 'type', ftype,
      'required', answered and coalesce((f ->> 'required')::boolean, false),
      'options', opts)));
  end loop;
  return result;
end;
$$;

create or replace function private.form_answers(t public.request_types, p_answers jsonb, me uuid)
returns jsonb
language plpgsql
stable
set search_path = ''
as $$
declare
  f jsonb;
  v jsonb;
  s text;
  ftype text;
  picked text[];
  x text;
  pr public.profiles;
  result jsonb := '[]'::jsonb;
begin
  if p_answers is not null and jsonb_typeof(p_answers) not in ('object', 'null') then
    raise exception 'the answers must be an object' using errcode = '22023';
  end if;
  select * into pr from public.profiles where id = me;
  for f in select value from jsonb_array_elements(t.fields) loop
    ftype := f ->> 'type';
    if ftype = 'SECTION' then
      continue;
    end if;
    v := coalesce(p_answers, '{}'::jsonb) -> (f ->> 'id');
    -- What the server knows about the member is filled in here, whatever the phone sent.
    if ftype = 'FULL_NAME' then
      s := pr.display_name;
    elsif ftype = 'PHONE' then
      s := pr.phone_e164;
    elsif ftype = 'MEMBER_ID' then
      s := coalesce('@' || pr.username, pr.phone_e164);
    elsif ftype = 'MULTI_CHOICE' then
      if v is not null and jsonb_typeof(v) not in ('array', 'null') then
        raise exception 'the answer to "%" must be a list of choices', f ->> 'label' using errcode = '22023';
      end if;
      picked := array(select btrim(e.val #>> '{}')
                        from jsonb_array_elements(coalesce(nullif(v, 'null'::jsonb), '[]'::jsonb)) as e (val));
      foreach x in array picked loop
        if not (f -> 'options') ? x then
          raise exception 'the answer to "%" must be one of its choices', f ->> 'label' using errcode = '22023';
        end if;
      end loop;
      -- In the order of the form, each once.
      s := (select string_agg(o, E'\n' order by i)
              from jsonb_array_elements_text(f -> 'options') with ordinality as c (o, i)
             where o = any (picked));
    elsif v is null or jsonb_typeof(v) = 'null' then
      s := null;
    else
      s := nullif(btrim(v #>> '{}'), '');
    end if;
    if s is null then
      if coalesce((f ->> 'required')::boolean, false) then
        raise exception 'please answer: %', f ->> 'label' using errcode = '22023';
      end if;
      continue;
    end if;
    if ftype = 'TEXT' and char_length(s) > 200 then
      raise exception 'the answer to "%" is too long', f ->> 'label' using errcode = '22023';
    elsif ftype = 'LONG_TEXT' and char_length(s) > 2000 then
      raise exception 'the answer to "%" is too long', f ->> 'label' using errcode = '22023';
    elsif ftype = 'NUMBER' and (s !~ '^-?[0-9]{1,12}([.,][0-9]{1,4})?$') then
      raise exception 'the answer to "%" must be a number', f ->> 'label' using errcode = '22023';
    elsif ftype = 'DATE' and (s !~ '^\d{4}-\d{2}-\d{2}$' or not private.is_date(s)) then
      raise exception 'the answer to "%" must be a date', f ->> 'label' using errcode = '22023';
    elsif ftype = 'TIME' and (s !~ '^([01]\d|2[0-3]):[0-5]\d$') then
      raise exception 'the answer to "%" must be a time like 14:30', f ->> 'label' using errcode = '22023';
    elsif ftype = 'YES_NO' and s not in ('true', 'false') then
      raise exception 'the answer to "%" must be yes or no', f ->> 'label' using errcode = '22023';
    elsif ftype = 'CHOICE' and not (f -> 'options') ? s then
      raise exception 'the answer to "%" must be one of its choices', f ->> 'label' using errcode = '22023';
    elsif ftype in ('FIRST_NAME', 'LAST_NAME') and char_length(s) > 100 then
      raise exception 'the answer to "%" is too long', f ->> 'label' using errcode = '22023';
    elsif ftype in ('PHOTO', 'FILE') and s not like t.group_id::text || '/' || me::text || '/%' then
      raise exception 'the attachment must be uploaded by you for this group' using errcode = '22023';
    end if;
    result := result || jsonb_build_array(jsonb_build_object(
      'id', f ->> 'id', 'label', f ->> 'label', 'type', ftype, 'value', s));
  end loop;
  return result;
end;
$$;

create or replace function public.create_typed_request(
  p_type uuid, p_starts_on date default null, p_ends_on date default null, p_note text default null,
  p_medical_path text default null, p_answers jsonb default '{}'::jsonb
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.request_types;
  me uuid;
  rid uuid;
  r public.availability_requests;
  mine_name text;
  auto boolean;
  has_approvers boolean;
  s date := p_starts_on;
  e date := p_ends_on;
  v_answers jsonb;
  v_files text[];
begin
  select * into t from public.request_types where id = p_type;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_member(t.group_id);
  if not t.active then
    raise exception 'this kind of request is not used any more' using errcode = '22023';
  end if;
  if t.asks_dates then
    if s is null or e is null or e < s then
      raise exception 'the end date cannot be before the start date' using errcode = '22023';
    end if;
    if e - s > 366 then
      raise exception 'a request can cover at most a year' using errcode = '22023';
    end if;
    if e < private.local_today(t.group_id) then
      raise exception 'the period is already over' using errcode = '22023';
    end if;
    if exists (
      select 1 from public.availability_requests q
       where q.group_id = t.group_id and q.user_id = me and q.status in ('PENDING', 'APPROVED')
         and q.starts_on <= e and q.ends_on >= s
    ) then
      raise exception 'you already have a request for these days' using errcode = 'P0001';
    end if;
  else
    s := null;
    e := null;
  end if;
  if p_note is not null and char_length(p_note) > 500 then
    raise exception 'the note is too long' using errcode = '22023';
  end if;
  if p_medical_path is not null and p_medical_path not like t.group_id::text || '/' || me::text || '/%' then
    raise exception 'the attachment must be uploaded by you for this group' using errcode = '22023';
  end if;
  v_answers := private.form_answers(t, p_answers, me);
  v_files := array(select x.value ->> 'value' from jsonb_array_elements(v_answers) as x (value)
                    where x.value ->> 'type' in ('PHOTO', 'FILE'));
  if p_medical_path is not null then
    v_files := v_files || p_medical_path;
  end if;
  has_approvers := exists (select 1 from public.request_type_approvers a where a.type_id = p_type);
  auto := private.is_group_admin(t.group_id, me)
          or (has_approvers and exists (select 1 from public.request_type_approvers a where a.type_id = p_type and a.user_id = me))
          or (not has_approvers and private.has_permission(t.group_id, me, 'HANDLE_REQUESTS'));
  insert into public.availability_requests (group_id, user_id, kind, type_id, starts_on, ends_on, note, medical_path,
                                            answers, attachments, status, decided_by, decided_at, decision_comment)
  values (t.group_id, me, t.kind, p_type, s, e, nullif(btrim(coalesce(p_note, '')), ''), p_medical_path,
          v_answers, v_files,
          case when auto then 'APPROVED' else 'PENDING' end,
          case when auto then me end, case when auto then now() end,
          case when auto then 'Confirmed automatically (you confirm this kind of request)' end)
  returning id into rid;
  select * into r from public.availability_requests where id = rid;
  select display_name into mine_name from public.profiles where id = me;
  if auto then
    perform private.apply_request(r);
  else
    insert into public.notifications (user_id, type, payload)
    select m.user_id, 'request_new', jsonb_build_object(
             'request_id', rid, 'group_id', t.group_id, 'kind', t.kind, 'type_name', t.name, 'name', mine_name,
             'starts_on', s, 'ends_on', e)
      from public.group_members m
     where m.group_id = t.group_id and m.status = 'ACTIVE' and private.can_decide_request(r, m.user_id);
  end if;
  perform private.write_audit(t.group_id, me, 'request.created', 'availability_request', rid, null,
    jsonb_build_object('kind', t.kind, 'type', t.name, 'starts_on', s, 'ends_on', e, 'auto', auto,
                       'answers', jsonb_array_length(v_answers)));
  return rid;
end;
$$;

update storage.buckets
   set file_size_limit = 10485760,
       allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp', 'application/pdf', 'application/msword',
         'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'application/vnd.ms-excel',
         'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', 'text/plain']
 where id = 'medical-notes';
