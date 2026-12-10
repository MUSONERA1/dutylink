-- Owner request (2026-12-11): advanced forms.
-- - More kinds of question: full name, member ID and phone number (filled in by the server from the member's
--   profile, never typed), time, several choices from a list, and a text block (instructions, no answer), next
--   to short answer, paragraph (body), number, date, yes/no, one of a list and image attachment.
-- - Whoever confirms a request now has four answers: confirm, reject (with a reason), "received" (the member
--   sees it arrived and waits for an answer) and feedback (a short message the member reads under their
--   request; as many as needed, before or after the decision).
-- - The community admin makes forms too and gives them to groups of the community, like duties and tasks: each
--   group gets its own copy, managed by its admin (who confirms, open or closed, edit, delete). When the
--   community changes its form, the copies follow (the people who confirm and open/closed stay the group's).
-- - Closed forms stay listed for members; the app tells them the admin closed it (the server refuses them).

-- ===========================================================================
-- 1. More kinds of question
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
                                      'MULTI_CHOICE', 'PHOTO', 'FULL_NAME', 'MEMBER_ID', 'PHONE', 'SECTION') then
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
    elsif ftype = 'PHOTO' and s not like t.group_id::text || '/' || me::text || '/%' then
      raise exception 'the photo must be uploaded by you for this group' using errcode = '22023';
    end if;
    result := result || jsonb_build_array(jsonb_build_object(
      'id', f ->> 'id', 'label', f ->> 'label', 'type', ftype, 'value', s));
  end loop;
  return result;
end;
$$;

-- ===========================================================================
-- 2. Received, and feedback
-- ===========================================================================
alter table public.availability_requests
  add column received_at timestamptz,
  add column received_by uuid references public.profiles (id) on delete set null;

create table public.request_feedback (
  id         uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.availability_requests (id) on delete cascade,
  author_id  uuid references public.profiles (id) on delete set null,
  body       text not null check (char_length(btrim(body)) between 1 and 1000),
  created_at timestamptz not null default now()
);
create index request_feedback_request on public.request_feedback (request_id, created_at);
alter table public.request_feedback enable row level security;
revoke all on public.request_feedback from anon, authenticated;

-- "Received": the member sees that the request arrived and waits for an answer.
create function public.mark_request_received(p_request uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.availability_requests;
  me uuid := auth.uid();
begin
  select * into r from public.availability_requests where id = p_request;
  if not found or me is null or not private.can_decide_request(r, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if r.status <> 'PENDING' then
    raise exception 'this request was already answered' using errcode = '22023';
  end if;
  update public.availability_requests set received_at = now(), received_by = me where id = p_request;
  perform private.notify(r.user_id, 'request_received', jsonb_build_object(
    'request_id', p_request, 'group_id', r.group_id,
    'type_name', (select t.name from public.request_types t where t.id = r.type_id)));
  perform private.write_audit(r.group_id, me, 'request.received', 'availability_request', p_request, null, null);
end;
$$;
revoke all on function public.mark_request_received(uuid) from public, anon;
grant execute on function public.mark_request_received(uuid) to authenticated;

-- A message to the member about their request, from whoever may confirm it.
create function public.send_request_feedback(p_request uuid, p_body text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.availability_requests;
  me uuid := auth.uid();
  fid uuid;
  body text := btrim(coalesce(p_body, ''));
begin
  select * into r from public.availability_requests where id = p_request;
  if not found or me is null or not private.can_decide_request(r, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if char_length(body) not between 1 and 1000 then
    raise exception 'write the feedback (at most 1000 characters)' using errcode = '22023';
  end if;
  insert into public.request_feedback (request_id, author_id, body) values (p_request, me, body)
  returning id into fid;
  perform private.notify(r.user_id, 'request_feedback', jsonb_build_object(
    'request_id', p_request, 'group_id', r.group_id,
    'type_name', (select t.name from public.request_types t where t.id = r.type_id),
    'name', (select display_name from public.profiles where id = me),
    'body', left(body, 140)));
  perform private.write_audit(r.group_id, me, 'request.feedback', 'availability_request', p_request, null, null);
  return fid;
end;
$$;
revoke all on function public.send_request_feedback(uuid, text) from public, anon;
grant execute on function public.send_request_feedback(uuid, text) to authenticated;

drop function public.list_availability_requests(uuid, text);
create function public.list_availability_requests(p_group uuid, p_scope text default 'mine')
returns table (
  id uuid, user_id uuid, display_name text, rank_title text, kind text, starts_on date, ends_on date,
  note text, medical_path text, status text, decision_comment text, decided_by_name text,
  decided_at timestamptz, back_requested_at timestamptz, created_at timestamptz, type_id uuid, type_name text,
  answers jsonb, received_at timestamptz, feedback jsonb, user_photo text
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
           q.type_id, t.name, q.answers, q.received_at,
           coalesce((select jsonb_agg(jsonb_build_object('name', a.display_name, 'body', fb.body,
                                                         'at', fb.created_at) order by fb.created_at)
                       from public.request_feedback fb left join public.profiles a on a.id = fb.author_id
                      where fb.request_id = q.id), '[]'::jsonb),
           p.photo_url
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
-- 3. Forms from the community
-- ===========================================================================
alter table public.community_library drop constraint community_library_kind_check;
alter table public.community_library add constraint community_library_kind_check
  check (kind in ('DUTY', 'TASK', 'FORM'));
alter table public.request_types
  add column library_id uuid references public.community_library (id) on delete set null;
create unique index request_types_library on public.request_types (group_id, library_id) where library_id is not null;

-- A form template checked once: {description, asks_dates, makes_unavailable, fields}.
create function private.form_template(
  p_title text, p_description text, p_asks_dates boolean, p_makes_unavailable boolean, p_fields jsonb
)
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
declare
  about text := nullif(btrim(coalesce(p_description, '')), '');
begin
  if p_title is null or char_length(btrim(p_title)) not between 1 and 40 then
    raise exception 'the name must be 1 to 40 characters' using errcode = '22023';
  end if;
  if about is not null and char_length(about) > 300 then
    raise exception 'the text for members is too long' using errcode = '22023';
  end if;
  return jsonb_build_object(
    'description', about,
    'asks_dates', coalesce(p_asks_dates, true),
    'makes_unavailable', coalesce(p_makes_unavailable, false) and coalesce(p_asks_dates, true),
    'fields', private.clean_form_fields(p_fields));
end;
$$;
revoke all on function private.form_template(text, text, boolean, boolean, jsonb) from public, anon, authenticated;

create function private.publish_form_copy(p_group uuid, p_lib uuid, t jsonb, p_title text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.request_types where group_id = p_group and library_id = p_lib) then
    return; -- already given to this group
  end if;
  if exists (select 1 from public.request_types where group_id = p_group
              and lower(btrim(name)) = lower(btrim(p_title))) then
    raise exception 'the group % already has a form called %', (select name from public.groups where id = p_group), p_title
      using errcode = 'P0001';
  end if;
  insert into public.request_types (group_id, name, makes_unavailable, active, sort_order, description, asks_dates,
                                    fields, library_id)
  values (p_group, btrim(p_title), coalesce((t ->> 'makes_unavailable')::boolean, false), true,
          (select coalesce(max(sort_order), 0) + 1 from public.request_types where group_id = p_group),
          t ->> 'description', coalesce((t ->> 'asks_dates')::boolean, true), coalesce(t -> 'fields', '[]'::jsonb),
          p_lib);
end;
$$;
revoke all on function private.publish_form_copy(uuid, uuid, jsonb, text) from public, anon, authenticated;

create or replace function private.publish_library(p_lib uuid, p_groups uuid[], me uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  lib public.community_library;
  g uuid;
begin
  select * into lib from public.community_library where id = p_lib;
  foreach g in array coalesce(p_groups, '{}') loop
    if not exists (select 1 from public.groups x where x.id = g and x.community_id = lib.community_id) then
      raise exception 'every group must belong to this community' using errcode = '22023';
    end if;
    if lib.kind = 'DUTY' then
      perform private.publish_duty_copy(g, p_lib, lib.template, me, lib.title);
    elsif lib.kind = 'TASK' then
      perform private.publish_task_copy(g, p_lib, lib.template, me, lib.title);
    else
      perform private.publish_form_copy(g, p_lib, lib.template, lib.title);
    end if;
    perform private.notify(a.admin_user_id, 'library_published',
      jsonb_build_object('group_id', g, 'kind', lib.kind, 'title', lib.title, 'community_id', lib.community_id))
      from public.groups a where a.id = g and a.admin_user_id <> me;
  end loop;
  update public.community_library
     set groups = (select coalesce(array_agg(distinct x), '{}') from unnest(groups || coalesce(p_groups, '{}')) x)
   where id = p_lib;
end;
$$;

create function public.create_library_form(
  p_community uuid, p_title text, p_description text, p_asks_dates boolean, p_makes_unavailable boolean,
  p_fields jsonb, p_groups uuid[]
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
  t jsonb := private.form_template(p_title, p_description, p_asks_dates, p_makes_unavailable, p_fields);
  lib uuid;
begin
  insert into public.community_library (community_id, kind, title, template, created_by)
  values (p_community, 'FORM', btrim(p_title), t, me)
  returning id into lib;
  perform private.publish_library(lib, p_groups, me);
  return lib;
end;
$$;
revoke all on function public.create_library_form(uuid, text, text, boolean, boolean, jsonb, uuid[]) from public, anon;
grant execute on function public.create_library_form(uuid, text, text, boolean, boolean, jsonb, uuid[]) to authenticated;

-- The community changes its form: the copies in the groups follow (who confirms and open/closed stay theirs).
create function public.update_library_form(
  p_item uuid, p_title text, p_description text, p_asks_dates boolean, p_makes_unavailable boolean, p_fields jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  lib public.community_library;
  me uuid;
  t jsonb := private.form_template(p_title, p_description, p_asks_dates, p_makes_unavailable, p_fields);
  c public.request_types;
begin
  select * into lib from public.community_library where id = p_item and kind = 'FORM';
  if lib.id is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_community_admin(lib.community_id);
  for c in select * from public.request_types where library_id = p_item loop
    if exists (select 1 from public.request_types x where x.group_id = c.group_id and x.id <> c.id
                and lower(btrim(x.name)) = lower(btrim(p_title))) then
      raise exception 'the group % already has a form called %', (select name from public.groups where id = c.group_id), p_title
        using errcode = 'P0001';
    end if;
  end loop;
  update public.community_library set title = btrim(p_title), template = t where id = p_item;
  update public.request_types
     set name = btrim(p_title), description = t ->> 'description', asks_dates = (t ->> 'asks_dates')::boolean,
         makes_unavailable = (t ->> 'makes_unavailable')::boolean, fields = t -> 'fields'
   where library_id = p_item;
  perform private.notify(g.admin_user_id, 'library_updated',
    jsonb_build_object('group_id', g.id, 'kind', 'FORM', 'title', btrim(p_title), 'community_id', lib.community_id))
    from public.groups g
   where g.id in (select group_id from public.request_types where library_id = p_item) and g.admin_user_id <> me;
end;
$$;
revoke all on function public.update_library_form(uuid, text, text, boolean, boolean, jsonb) from public, anon;
grant execute on function public.update_library_form(uuid, text, text, boolean, boolean, jsonb) to authenticated;

drop function public.list_request_types(uuid);
create function public.list_request_types(p_group uuid)
returns table (
  id uuid, name text, kind text, makes_unavailable boolean, active boolean, sort_order integer, approvers jsonb,
  description text, asks_dates boolean, fields jsonb, from_community boolean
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
           t.description, t.asks_dates, t.fields, t.library_id is not null
      from public.request_types t
     where t.group_id = p_group
     order by t.sort_order, t.name;
end;
$$;
revoke all on function public.list_request_types(uuid) from public, anon;
grant execute on function public.list_request_types(uuid) to authenticated;
