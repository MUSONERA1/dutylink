-- Owner request (2026-12-10): "sick and break are not a default; remove them. The group admin is the one who
-- makes what members can apply for: a form for any issue, filled in by members, and the admin (or whoever the
-- admin chose) views the applications and confirms or rejects them". So:
-- - the Sick and Break every group was given (phase 37) are deleted; requests made with them keep their history
--   (their kind stays SICK or BREAK). The old way to report sickness or a break without a kind the admin made
--   (create_availability_request) is removed: every request is now sent with one of the admin's forms;
-- - a form (a request type) gets a text telling members what to know, may or may not ask for days (a request for
--   equipment has none; only a form that asks for days can take the person off duty), and up to 20 questions:
--   short answer, paragraph, number, date, yes/no, one of a list, or a photo;
-- - a request keeps its answers with the questions as they were when it was sent, so changing the form later
--   never changes what somebody answered;
-- - the photos of a request can be opened by the people who may confirm it (until now only by the leaders who
--   handle requests, not by the members the admin chose for a kind).

-- ===========================================================================
-- 1. No more default kinds
-- ===========================================================================
delete from public.request_types where kind in ('SICK', 'BREAK');
drop function public.create_availability_request(uuid, text, date, date, text, text);

-- ===========================================================================
-- 2. Forms: a text, days or not, questions
-- ===========================================================================
alter table public.request_types
  add column description text check (description is null or char_length(description) <= 300),
  add column asks_dates  boolean not null default true,
  add column fields      jsonb not null default '[]'::jsonb check (jsonb_typeof(fields) = 'array');
alter table public.request_types
  add constraint request_types_off_duty_needs_days check (asks_dates or not makes_unavailable);

alter table public.availability_requests
  alter column starts_on drop not null,
  alter column ends_on drop not null,
  add column answers     jsonb not null default '[]'::jsonb check (jsonb_typeof(answers) = 'array'),
  add column attachments text[] not null default '{}';
alter table public.availability_requests
  add constraint availability_requests_days_both check ((starts_on is null) = (ends_on is null));
update public.availability_requests set attachments = array[medical_path] where medical_path is not null;

-- The questions as the admin sent them, checked and tidied: each gets an id, a question, a type, whether it
-- must be answered and, for "one of a list", its choices.
create function private.clean_form_fields(p_fields jsonb)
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
begin
  if p_fields is null or jsonb_typeof(p_fields) = 'null' then
    return '[]'::jsonb;
  end if;
  if jsonb_typeof(p_fields) <> 'array' then
    raise exception 'the questions must be a list' using errcode = '22023';
  end if;
  if jsonb_array_length(p_fields) > 20 then
    raise exception 'a form can have at most 20 questions' using errcode = '22023';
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
    label := btrim(coalesce(f ->> 'label', ''));
    if char_length(label) not between 1 and 80 then
      raise exception 'each question must be 1 to 80 characters' using errcode = '22023';
    end if;
    ftype := f ->> 'type';
    if ftype is null or ftype not in ('TEXT', 'LONG_TEXT', 'NUMBER', 'DATE', 'YES_NO', 'CHOICE', 'PHOTO') then
      raise exception 'unknown kind of answer' using errcode = '22023';
    end if;
    opts := null;
    if ftype = 'CHOICE' then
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
    result := result || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
      'id', fid, 'label', label, 'type', ftype,
      'required', coalesce((f ->> 'required')::boolean, false),
      'options', opts)));
  end loop;
  return result;
end;
$$;
revoke all on function private.clean_form_fields(jsonb) from public, anon, authenticated;

create function private.is_date(s text)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
begin
  perform s::date;
  return true;
exception when others then
  return false;
end;
$$;
revoke all on function private.is_date(text) from public, anon, authenticated;

-- The answers a member sent (an object: question id -> answer), checked against the form. Returns them with
-- their questions, in the order of the form; unanswered questions that may be skipped are left out.
create function private.form_answers(t public.request_types, p_answers jsonb, me uuid)
returns jsonb
language plpgsql
stable
set search_path = ''
as $$
declare
  f jsonb;
  v jsonb;
  s text;
  result jsonb := '[]'::jsonb;
begin
  if p_answers is not null and jsonb_typeof(p_answers) not in ('object', 'null') then
    raise exception 'the answers must be an object' using errcode = '22023';
  end if;
  for f in select value from jsonb_array_elements(t.fields) loop
    v := coalesce(p_answers, '{}'::jsonb) -> (f ->> 'id');
    s := case
           when v is null or jsonb_typeof(v) = 'null' then null
           else nullif(btrim(v #>> '{}'), '')
         end;
    if s is null then
      if coalesce((f ->> 'required')::boolean, false) then
        raise exception 'please answer: %', f ->> 'label' using errcode = '22023';
      end if;
      continue;
    end if;
    if (f ->> 'type') = 'TEXT' and char_length(s) > 200 then
      raise exception 'the answer to "%" is too long', f ->> 'label' using errcode = '22023';
    elsif (f ->> 'type') = 'LONG_TEXT' and char_length(s) > 1000 then
      raise exception 'the answer to "%" is too long', f ->> 'label' using errcode = '22023';
    elsif (f ->> 'type') = 'NUMBER' and (s !~ '^-?[0-9]{1,12}([.,][0-9]{1,4})?$') then
      raise exception 'the answer to "%" must be a number', f ->> 'label' using errcode = '22023';
    elsif (f ->> 'type') = 'DATE' and (s !~ '^\d{4}-\d{2}-\d{2}$' or not private.is_date(s)) then
      raise exception 'the answer to "%" must be a date', f ->> 'label' using errcode = '22023';
    elsif (f ->> 'type') = 'YES_NO' and s not in ('true', 'false') then
      raise exception 'the answer to "%" must be yes or no', f ->> 'label' using errcode = '22023';
    elsif (f ->> 'type') = 'CHOICE' and not (f -> 'options') ? s then
      raise exception 'the answer to "%" must be one of its choices', f ->> 'label' using errcode = '22023';
    elsif (f ->> 'type') = 'PHOTO' and s not like t.group_id::text || '/' || me::text || '/%' then
      raise exception 'the photo must be uploaded by you for this group' using errcode = '22023';
    end if;
    result := result || jsonb_build_array(jsonb_build_object(
      'id', f ->> 'id', 'label', f ->> 'label', 'type', f ->> 'type', 'value', s));
  end loop;
  return result;
end;
$$;
revoke all on function private.form_answers(public.request_types, jsonb, uuid) from public, anon, authenticated;

-- ===========================================================================
-- 3. The admin's forms
-- ===========================================================================
drop function public.list_request_types(uuid);
create function public.list_request_types(p_group uuid)
returns table (
  id uuid, name text, kind text, makes_unavailable boolean, active boolean, sort_order integer, approvers jsonb,
  description text, asks_dates boolean, fields jsonb
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_member(p_group);
  return query
    select t.id, t.name, t.kind, t.makes_unavailable, t.active, t.sort_order,
           coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'name', p.display_name) order by p.display_name)
                       from public.request_type_approvers a join public.profiles p on p.id = a.user_id
                      where a.type_id = t.id), '[]'::jsonb),
           t.description, t.asks_dates, t.fields
      from public.request_types t
     where t.group_id = p_group
     order by t.sort_order, t.name;
end;
$$;
revoke all on function public.list_request_types(uuid) from public, anon;
grant execute on function public.list_request_types(uuid) to authenticated;

drop function public.save_request_type(uuid, uuid, text, boolean, uuid[], boolean);
-- The admin adds a form (p_type null) or changes one, with the people who confirm it.
create function public.save_request_type(
  p_group uuid, p_type uuid, p_name text, p_makes_unavailable boolean, p_approvers uuid[],
  p_active boolean default true, p_description text default null, p_asks_dates boolean default true,
  p_fields jsonb default '[]'::jsonb
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_admin(p_group);
  tid uuid := p_type;
  u uuid;
  v_days boolean := coalesce(p_asks_dates, true);
  -- Only a form that asks for days can take somebody off duty for them.
  v_blocks boolean := coalesce(p_makes_unavailable, true) and coalesce(p_asks_dates, true);
  v_fields jsonb := private.clean_form_fields(p_fields);
  v_about text := nullif(btrim(coalesce(p_description, '')), '');
begin
  if p_name is null or char_length(btrim(p_name)) not between 1 and 40 then
    raise exception 'the name must be 1 to 40 characters' using errcode = '22023';
  end if;
  if v_about is not null and char_length(v_about) > 300 then
    raise exception 'the text for members is too long' using errcode = '22023';
  end if;
  if cardinality(coalesce(p_approvers, '{}')) > 20 then
    raise exception 'choose at most 20 people to confirm' using errcode = '22023';
  end if;
  foreach u in array coalesce(p_approvers, '{}') loop
    if not exists (select 1 from public.group_members m where m.group_id = p_group and m.user_id = u and m.status = 'ACTIVE') then
      raise exception 'every person who confirms must be an active member of the group' using errcode = '22023';
    end if;
  end loop;
  if exists (select 1 from public.request_types t where t.group_id = p_group
              and lower(btrim(t.name)) = lower(btrim(p_name)) and t.id is distinct from tid) then
    raise exception 'there is already a kind of request with this name' using errcode = 'P0001';
  end if;
  if tid is null then
    insert into public.request_types (group_id, name, makes_unavailable, active, sort_order, description, asks_dates, fields)
    values (p_group, btrim(p_name), v_blocks, coalesce(p_active, true),
            (select coalesce(max(sort_order), 0) + 1 from public.request_types where group_id = p_group),
            v_about, v_days, v_fields)
    returning id into tid;
  else
    update public.request_types
       set name = btrim(p_name), makes_unavailable = v_blocks, active = coalesce(p_active, true),
           description = v_about, asks_dates = v_days, fields = v_fields
     where id = tid and group_id = p_group;
    if not found then
      raise exception 'forbidden' using errcode = '42501';
    end if;
  end if;
  delete from public.request_type_approvers where type_id = tid;
  insert into public.request_type_approvers (type_id, user_id)
  select tid, x from (select distinct unnest(coalesce(p_approvers, '{}')) as x) d;
  perform private.write_audit(p_group, me, 'request_type.saved', 'request_type', tid, null,
    jsonb_build_object('name', btrim(p_name), 'approvers', cardinality(coalesce(p_approvers, '{}')),
                       'questions', jsonb_array_length(v_fields), 'asks_dates', v_days));
  return tid;
end;
$$;
revoke all on function public.save_request_type(uuid, uuid, text, boolean, uuid[], boolean, text, boolean, jsonb)
  from public, anon;
grant execute on function public.save_request_type(uuid, uuid, text, boolean, uuid[], boolean, text, boolean, jsonb)
  to authenticated;

-- ===========================================================================
-- 4. A member fills in a form
-- ===========================================================================
drop function public.create_typed_request(uuid, date, date, text, text);
-- A member sends a request with a form. It is confirmed at once when the sender may confirm that form.
create function public.create_typed_request(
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
                    where x.value ->> 'type' = 'PHOTO');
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
revoke all on function public.create_typed_request(uuid, date, date, text, text, jsonb) from public, anon;
grant execute on function public.create_typed_request(uuid, date, date, text, text, jsonb) to authenticated;

-- ===========================================================================
-- 5. The lists show the answers
-- ===========================================================================
drop function public.list_availability_requests(uuid, text);
create function public.list_availability_requests(p_group uuid, p_scope text default 'mine')
returns table (
  id uuid, user_id uuid, display_name text, rank_title text, kind text, starts_on date, ends_on date,
  note text, medical_path text, status text, decision_comment text, decided_by_name text,
  decided_at timestamptz, back_requested_at timestamptz, created_at timestamptz, type_id uuid, type_name text,
  answers jsonb
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
begin
  if p_scope not in ('mine', 'inbox') then
    raise exception 'scope must be mine or inbox' using errcode = '22023';
  end if;
  return query
    select q.id, q.user_id, p.display_name, gm.rank_title, q.kind, q.starts_on, q.ends_on, q.note, q.medical_path,
           q.status, q.decision_comment, d.display_name, q.decided_at, q.back_requested_at, q.created_at,
           q.type_id, t.name, q.answers
      from public.availability_requests q
      join public.profiles p on p.id = q.user_id
      left join public.group_members gm on gm.group_id = q.group_id and gm.user_id = q.user_id
      left join public.profiles d on d.id = q.decided_by
      left join public.request_types t on t.id = q.type_id
     where q.group_id = p_group
       and ((p_scope = 'mine' and q.user_id = me) or (p_scope = 'inbox' and private.can_decide_request(q, me)))
     order by (q.status = 'PENDING') desc, q.created_at desc;
end;
$$;
revoke all on function public.list_availability_requests(uuid, text) from public, anon;
grant execute on function public.list_availability_requests(uuid, text) to authenticated;

-- ===========================================================================
-- 6. Whoever may confirm a request may open its photos
-- ===========================================================================
create function private.me_can_read_attachment(p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.availability_requests q
     where q.group_id = private.uuid_or_null((storage.foldername(p_name))[1])
       and p_name = any (q.attachments)
       and private.can_decide_request(q, (select auth.uid())));
$$;
revoke all on function private.me_can_read_attachment(text) from public, anon;
grant execute on function private.me_can_read_attachment(text) to authenticated;

drop policy "medical-notes: owner and handlers read" on storage.objects;
create policy "medical-notes: owner and those who confirm read"
  on storage.objects for select to authenticated
  using (bucket_id = 'medical-notes'
         and ((storage.foldername(name))[2] = (select auth.uid())::text
              or private.me_has_permission(private.uuid_or_null((storage.foldername(name))[1]), 'HANDLE_REQUESTS')
              or private.me_can_read_attachment(name)));
