-- Phase 6: duties, posts, shifts and the routine (recurrence) engine
-- (guide 5.5 FR-23..28, 6.1). A duty is a saved template: a scheduler creates it with its
-- posts and shifts once, and every later schedule reuses it. Only MANAGE_DUTIES changes them;
-- every group member can read them (V-1: group content is for members only).

-- ===========================================================================
-- Routine engine: RFC 5545 RRULE subset, evaluated here (the server is the source of truth)
-- and mirrored in the Flutter app. Supported:
--   FREQ=DAILY[;INTERVAL=n]
--   FREQ=WEEKLY[;INTERVAL=n][;BYDAY=MO,TU,...]      (no BYDAY = weekday of the start date)
--   FREQ=MONTHLY[;INTERVAL=n];BYMONTHDAY=1,15,-1    (negative = from month end)
--   FREQ=MONTHLY[;INTERVAL=n];BYDAY=1MO,-1FR        (position + weekday)
--   FREQ=MONTHLY[;INTERVAL=n]                       (no BYDAY/BYMONTHDAY = day of the start date)
-- Start and end dates and skipped dates (holidays) are stored next to the rule.
-- Product rule (guide Phase 5 acceptance): weekly routines count their weeks from the first
-- matching weekday on or after the start date.
-- ===========================================================================
create function private.routine_parse(rule text)
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
declare
  parts text[];
  part text;
  kv text[];
  seen text[] := '{}';
  freq text;
  ival integer := 1;
  byday jsonb := '[]'::jsonb;
  bymonthday jsonb := '[]'::jsonb;
  token text;
  m text[];
  ord integer;
  dow integer;
  dom integer;
begin
  if rule is null or btrim(rule) = '' then
    raise exception 'routine is empty' using errcode = '22023';
  end if;
  parts := string_to_array(upper(btrim(rule)), ';');
  foreach part in array parts loop
    kv := string_to_array(part, '=');
    if array_length(kv, 1) is distinct from 2 or kv[1] = '' or kv[2] = '' then
      raise exception 'routine is malformed: %', part using errcode = '22023';
    end if;
    if kv[1] = any (seen) then
      raise exception 'routine repeats %', kv[1] using errcode = '22023';
    end if;
    seen := seen || kv[1];
    case kv[1]
      when 'FREQ' then
        if kv[2] not in ('DAILY', 'WEEKLY', 'MONTHLY') then
          raise exception 'routine frequency % is not supported', kv[2] using errcode = '22023';
        end if;
        freq := kv[2];
      when 'INTERVAL' then
        if kv[2] !~ '^[0-9]{1,2}$' or kv[2]::int < 1 then
          raise exception 'routine interval must be 1 to 99' using errcode = '22023';
        end if;
        ival := kv[2]::int;
      when 'BYDAY' then
        foreach token in array string_to_array(kv[2], ',') loop
          m := regexp_match(token, '^([+-]?[0-9])?(MO|TU|WE|TH|FR|SA|SU)$');
          if m is null then
            raise exception 'routine weekday % is not valid', token using errcode = '22023';
          end if;
          dow := array_position(array['MO','TU','WE','TH','FR','SA','SU'], m[2]);
          ord := case when m[1] is null then null else m[1]::int end;
          if ord is not null and (ord = 0 or abs(ord) > 5) then
            raise exception 'routine position % is not valid', m[1] using errcode = '22023';
          end if;
          byday := byday || jsonb_build_array(jsonb_build_object('ord', ord, 'dow', dow));
        end loop;
      when 'BYMONTHDAY' then
        foreach token in array string_to_array(kv[2], ',') loop
          if token !~ '^-?[0-9]{1,2}$' then
            raise exception 'routine day % is not valid', token using errcode = '22023';
          end if;
          dom := token::int;
          if dom = 0 or abs(dom) > 31 then
            raise exception 'routine day % is not valid', token using errcode = '22023';
          end if;
          bymonthday := bymonthday || to_jsonb(dom);
        end loop;
      else
        raise exception 'routine part % is not supported', kv[1] using errcode = '22023';
    end case;
  end loop;

  if freq is null then
    raise exception 'routine needs FREQ' using errcode = '22023';
  end if;
  if freq = 'DAILY' and (jsonb_array_length(byday) > 0 or jsonb_array_length(bymonthday) > 0) then
    raise exception 'a daily routine cannot name weekdays or days of the month' using errcode = '22023';
  end if;
  if freq = 'WEEKLY' then
    if jsonb_array_length(bymonthday) > 0 then
      raise exception 'a weekly routine cannot name days of the month' using errcode = '22023';
    end if;
    if exists (select 1 from jsonb_array_elements(byday) e where e ->> 'ord' is not null) then
      raise exception 'a weekly routine cannot use month positions' using errcode = '22023';
    end if;
  end if;
  if freq = 'MONTHLY' then
    if jsonb_array_length(byday) > 0 and jsonb_array_length(bymonthday) > 0 then
      raise exception 'choose either days of the month or a weekday position' using errcode = '22023';
    end if;
    if exists (select 1 from jsonb_array_elements(byday) e where e ->> 'ord' is null) then
      raise exception 'a monthly weekday needs a position (for example 1MO)' using errcode = '22023';
    end if;
  end if;
  return jsonb_build_object('freq', freq, 'interval', ival, 'byday', byday, 'bymonthday', bymonthday);
end;
$$;

create function private.rrule_is_valid(rule text)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
begin
  perform private.routine_parse(rule);
  return true;
exception when others then
  return false;
end;
$$;

-- Is [d] one of the days of the routine? Pure; used by slot generation and previews.
create function public.routine_occurs(
  rule text, start_date date, ends_on date, ex_dates date[], d date
)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  p jsonb := private.routine_parse(rule);
  freq text := p ->> 'freq';
  ival integer := (p ->> 'interval')::int;
  byday jsonb := p -> 'byday';
  bymd jsonb := p -> 'bymonthday';
  dow integer := extract(isodow from d)::int;
  dom integer := extract(day from d)::int;
  last_dom integer := extract(day from (date_trunc('month', d) + interval '1 month - 1 day'))::int;
  days integer[];
  anchor date;
  weeks integer;
  months integer;
  e jsonb;
  ok boolean;
begin
  if d < start_date or (ends_on is not null and d > ends_on) or d = any (coalesce(ex_dates, '{}')) then
    return false;
  end if;

  if freq = 'DAILY' then
    return (d - start_date) % ival = 0;
  end if;

  if freq = 'WEEKLY' then
    select coalesce(array_agg((x ->> 'dow')::int), array[extract(isodow from start_date)::int])
      into days from jsonb_array_elements(byday) x;
    if not (dow = any (days)) then
      return false;
    end if;
    anchor := start_date;
    while not (extract(isodow from anchor)::int = any (days)) loop
      anchor := anchor + 1;
    end loop;
    weeks := ((d - (extract(isodow from d)::int - 1)) - (anchor - (extract(isodow from anchor)::int - 1))) / 7;
    return weeks % ival = 0;
  end if;

  -- MONTHLY
  months := (extract(year from d)::int - extract(year from start_date)::int) * 12
          + (extract(month from d)::int - extract(month from start_date)::int);
  if months % ival <> 0 then
    return false;
  end if;
  if jsonb_array_length(bymd) > 0 then
    for e in select * from jsonb_array_elements(bymd) loop
      ok := case when (e #>> '{}')::int > 0 then dom = (e #>> '{}')::int
                 else dom = last_dom + (e #>> '{}')::int + 1 end;
      if ok then return true; end if;
    end loop;
    return false;
  end if;
  if jsonb_array_length(byday) > 0 then
    for e in select * from jsonb_array_elements(byday) loop
      if (e ->> 'dow')::int = dow then
        if (e ->> 'ord')::int > 0 and (e ->> 'ord')::int = (dom - 1) / 7 + 1 then return true; end if;
        if (e ->> 'ord')::int < 0 and (e ->> 'ord')::int = -((last_dom - dom) / 7 + 1) then return true; end if;
      end if;
    end loop;
    return false;
  end if;
  return dom = extract(day from start_date)::int;
end;
$$;

-- All days of the routine between two dates (at most 800 days at a time).
create function public.routine_dates(
  rule text, start_date date, ends_on date, ex_dates date[], from_date date, to_date date
)
returns setof date
language plpgsql
immutable
set search_path = ''
as $$
begin
  perform private.routine_parse(rule);
  if to_date - from_date > 800 then
    raise exception 'date range is too long (max 800 days)' using errcode = '22023';
  end if;
  return query
    select g::date
      from generate_series(greatest(from_date, start_date)::timestamp, to_date::timestamp, interval '1 day') as g
     where public.routine_occurs(rule, start_date, ends_on, ex_dates, g::date)
     order by 1;
end;
$$;

-- The next [n] days of the routine on or after [from_date] (for the "next 10 dates" preview).
create function public.routine_next_dates(
  rule text, start_date date, ends_on date, ex_dates date[], from_date date, n integer default 10
)
returns setof date
language plpgsql
immutable
set search_path = ''
as $$
declare
  d date := greatest(from_date, start_date);
  hits integer := 0;
  steps integer := 0;
begin
  perform private.routine_parse(rule);
  if n is null or n < 1 or n > 100 then
    raise exception 'ask for 1 to 100 dates' using errcode = '22023';
  end if;
  while hits < n and steps <= 3700 and (ends_on is null or d <= ends_on) loop
    if public.routine_occurs(rule, start_date, ends_on, ex_dates, d) then
      hits := hits + 1;
      return next d;
    end if;
    d := d + 1;
    steps := steps + 1;
  end loop;
end;
$$;

-- The parser is pure (no data access), so signed-in users may call it directly.
grant execute on function private.routine_parse(text) to authenticated;
grant execute on function private.rrule_is_valid(text) to authenticated;

create function public.validate_rrule(rule text)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
begin
  perform private.routine_parse(rule);
  return true;
end;
$$;

-- ===========================================================================
-- Tables
-- ===========================================================================
create table public.duties (
  id            uuid primary key default gen_random_uuid(),
  group_id      uuid not null references public.groups (id) on delete cascade,
  name          text not null check (char_length(btrim(name)) between 1 and 60),
  description   text check (description is null or char_length(description) <= 500),
  color         text not null default '#1B3168' check (color ~ '^#[0-9A-Fa-f]{6}$'),
  start_date    date not null,
  end_date      date,
  enabled       boolean not null default true,
  is_joint      boolean not null default false,
  joint_duty_id uuid, -- foreign key is added with joint scheduling
  created_by    uuid references public.profiles (id),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  unique (id, group_id),
  check (end_date is null or end_date >= start_date)
);
create unique index duties_name_per_group on public.duties (group_id, lower(btrim(name)));

create table public.posts (
  id          uuid primary key default gen_random_uuid(),
  duty_id     uuid not null,
  group_id    uuid not null,
  name        text not null check (char_length(btrim(name)) between 1 and 60),
  description text check (description is null or char_length(description) <= 500),
  location    text check (location is null or char_length(location) <= 120),
  enabled     boolean not null default true,
  rrule       text not null default 'FREQ=DAILY' check (private.rrule_is_valid(rrule)),
  starts_on   date not null,
  ends_on     date,
  ex_dates    date[] not null default '{}' check (cardinality(ex_dates) <= 400),
  restriction jsonb not null default '{"memberIds": [], "tags": []}'::jsonb,
  sort_order  integer not null default 0,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  foreign key (duty_id, group_id) references public.duties (id, group_id) on delete cascade,
  unique (id, group_id),
  check (ends_on is null or ends_on >= starts_on)
);
create unique index posts_name_per_duty on public.posts (duty_id, lower(btrim(name)));

create table public.shifts (
  id               uuid primary key default gen_random_uuid(),
  post_id          uuid not null,
  group_id         uuid not null,
  name             text not null check (char_length(btrim(name)) between 1 and 60),
  sort_order       integer not null default 0,
  start_time       time not null,
  end_time         time not null check (end_time <> start_time),
  -- A shift that ends earlier than it starts runs past midnight (for example 22:00-06:00).
  crosses_midnight boolean generated always as (end_time < start_time) stored,
  manpower         integer not null check (manpower between 1 and 500),
  rrule_override   text check (rrule_override is null or private.rrule_is_valid(rrule_override)),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  foreign key (post_id, group_id) references public.posts (id, group_id) on delete cascade,
  unique (id, group_id)
);
create unique index shifts_name_per_post on public.shifts (post_id, lower(btrim(name)));

create trigger duties_set_updated_at before update on public.duties
  for each row execute function public.set_updated_at();
create trigger posts_set_updated_at before update on public.posts
  for each row execute function public.set_updated_at();
create trigger shifts_set_updated_at before update on public.shifts
  for each row execute function public.set_updated_at();

alter table public.duties enable row level security;
alter table public.posts enable row level security;
alter table public.shifts enable row level security;

create policy "duties: members read" on public.duties for select to authenticated
  using (private.me_in_group(group_id));
create policy "posts: members read" on public.posts for select to authenticated
  using (private.me_in_group(group_id));
create policy "shifts: members read" on public.shifts for select to authenticated
  using (private.me_in_group(group_id));

revoke all on public.duties, public.posts, public.shifts from anon, authenticated;
grant select on public.duties, public.posts, public.shifts to authenticated;

-- ===========================================================================
-- Helpers
-- ===========================================================================
-- Who may be named in a post restriction, and what the tags look like.
create function private.clean_restriction(gid uuid, r jsonb)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  ids uuid[];
  tags text[];
begin
  if r is null then
    return '{"memberIds": [], "tags": []}'::jsonb;
  end if;
  if jsonb_typeof(r) <> 'object' then
    raise exception 'invalid restriction' using errcode = '22023';
  end if;
  select coalesce(array_agg(distinct x::uuid), '{}'::uuid[])
    into ids from jsonb_array_elements_text(coalesce(r -> 'memberIds', '[]'::jsonb)) x;
  if exists (select 1 from unnest(ids) i where not private.is_member(gid, i)) then
    raise exception 'restriction names someone who is not a member of the group' using errcode = '22023';
  end if;
  select coalesce(array_agg(distinct t order by t), '{}'::text[])
    into tags
    from (select btrim(x) as t from jsonb_array_elements_text(coalesce(r -> 'tags', '[]'::jsonb)) x) s
   where t <> '';
  if cardinality(tags) > 20 or exists (select 1 from unnest(tags) t where char_length(t) > 30) then
    raise exception 'too many or too long tags (max 20 tags of 30 characters)' using errcode = '22023';
  end if;
  return jsonb_build_object('memberIds', to_jsonb(ids), 'tags', to_jsonb(tags));
end;
$$;
revoke all on function private.clean_restriction(uuid, jsonb) from public, anon, authenticated;

create function private.clean_ex_dates(d date[])
returns date[]
language sql
immutable
set search_path = ''
as $$
  select coalesce(array_agg(distinct x order by x), '{}'::date[]) from unnest(coalesce(d, '{}'::date[])) x;
$$;
revoke all on function private.clean_ex_dates(date[]) from public, anon, authenticated;

-- ===========================================================================
-- Duties
-- ===========================================================================
create function public.create_duty(
  p_group uuid, p_name text, p_description text default null, p_color text default '#1B3168',
  p_start date default null, p_end date default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'MANAGE_DUTIES');
  did uuid;
begin
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'duty name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if exists (select 1 from public.duties where group_id = p_group and lower(btrim(name)) = lower(btrim(p_name))) then
    raise exception 'a duty with this name already exists' using errcode = 'P0001';
  end if;
  if p_end is not null and p_end < coalesce(p_start, current_date) then
    raise exception 'the end date is before the start date' using errcode = '22023';
  end if;
  if p_color !~ '^#[0-9A-Fa-f]{6}$' then
    raise exception 'colour must look like #1B3168' using errcode = '22023';
  end if;
  insert into public.duties (group_id, name, description, color, start_date, end_date, created_by)
  values (p_group, btrim(p_name), nullif(btrim(coalesce(p_description, '')), ''), p_color,
          coalesce(p_start, current_date), p_end, me)
  returning id into did;
  perform private.write_audit(p_group, me, 'duty.created', 'duty', did, null,
    jsonb_build_object('name', btrim(p_name)));
  return did;
end;
$$;

create function public.update_duty(
  p_duty uuid, p_name text, p_description text, p_color text, p_start date, p_end date
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  old public.duties;
  me uuid;
begin
  select * into old from public.duties where id = p_duty;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(old.group_id, 'MANAGE_DUTIES');
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'duty name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if exists (
    select 1 from public.duties
     where group_id = old.group_id and lower(btrim(name)) = lower(btrim(p_name)) and id <> p_duty
  ) then
    raise exception 'a duty with this name already exists' using errcode = 'P0001';
  end if;
  if p_start is null or (p_end is not null and p_end < p_start) then
    raise exception 'the end date is before the start date' using errcode = '22023';
  end if;
  if p_color !~ '^#[0-9A-Fa-f]{6}$' then
    raise exception 'colour must look like #1B3168' using errcode = '22023';
  end if;
  update public.duties
     set name = btrim(p_name), description = nullif(btrim(coalesce(p_description, '')), ''),
         color = p_color, start_date = p_start, end_date = p_end
   where id = p_duty;
  perform private.write_audit(old.group_id, me, 'duty.updated', 'duty', p_duty,
    jsonb_build_object('name', old.name, 'start_date', old.start_date, 'end_date', old.end_date),
    jsonb_build_object('name', btrim(p_name), 'start_date', p_start, 'end_date', p_end));
end;
$$;

-- Disabling hides a duty from new schedules without deleting history (FR-28).
create function public.set_duty_enabled(p_duty uuid, p_enabled boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  gid uuid;
  me uuid;
begin
  select group_id into gid from public.duties where id = p_duty;
  if gid is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(gid, 'MANAGE_DUTIES');
  update public.duties set enabled = p_enabled where id = p_duty;
  perform private.write_audit(gid, me, case when p_enabled then 'duty.enabled' else 'duty.disabled' end, 'duty', p_duty);
end;
$$;

create function public.delete_duty(p_duty uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  old public.duties;
  me uuid;
begin
  select * into old from public.duties where id = p_duty;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(old.group_id, 'MANAGE_DUTIES');
  delete from public.duties where id = p_duty;
  perform private.write_audit(old.group_id, me, 'duty.deleted', 'duty', p_duty,
    jsonb_build_object('name', old.name), null);
end;
$$;

-- ===========================================================================
-- Posts
-- ===========================================================================
create function public.create_post(
  p_duty uuid, p_name text, p_description text default null, p_location text default null,
  p_rrule text default 'FREQ=DAILY', p_starts_on date default null, p_ends_on date default null,
  p_ex_dates date[] default '{}', p_restriction jsonb default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  d public.duties;
  me uuid;
  pid uuid;
  starts date;
begin
  select * into d from public.duties where id = p_duty;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(d.group_id, 'MANAGE_DUTIES');
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'post name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if exists (select 1 from public.posts where duty_id = p_duty and lower(btrim(name)) = lower(btrim(p_name))) then
    raise exception 'a post with this name already exists in this duty' using errcode = 'P0001';
  end if;
  perform private.routine_parse(p_rrule);
  starts := coalesce(p_starts_on, d.start_date);
  if p_ends_on is not null and p_ends_on < starts then
    raise exception 'the end date is before the start date' using errcode = '22023';
  end if;

  insert into public.posts (duty_id, group_id, name, description, location, rrule, starts_on, ends_on,
                            ex_dates, restriction, sort_order)
  values (p_duty, d.group_id, btrim(p_name), nullif(btrim(coalesce(p_description, '')), ''),
          nullif(btrim(coalesce(p_location, '')), ''), upper(btrim(p_rrule)), starts, p_ends_on,
          private.clean_ex_dates(p_ex_dates), private.clean_restriction(d.group_id, p_restriction),
          coalesce((select max(sort_order) + 1 from public.posts where duty_id = p_duty), 0))
  returning id into pid;
  perform private.write_audit(d.group_id, me, 'post.created', 'post', pid, null,
    jsonb_build_object('name', btrim(p_name), 'duty_id', p_duty, 'rrule', upper(btrim(p_rrule))));
  return pid;
end;
$$;

create function public.update_post(
  p_post uuid, p_name text, p_description text, p_location text, p_rrule text,
  p_starts_on date, p_ends_on date, p_ex_dates date[], p_restriction jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  old public.posts;
  me uuid;
begin
  select * into old from public.posts where id = p_post;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(old.group_id, 'MANAGE_DUTIES');
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'post name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if exists (
    select 1 from public.posts
     where duty_id = old.duty_id and lower(btrim(name)) = lower(btrim(p_name)) and id <> p_post
  ) then
    raise exception 'a post with this name already exists in this duty' using errcode = 'P0001';
  end if;
  perform private.routine_parse(p_rrule);
  if p_starts_on is null or (p_ends_on is not null and p_ends_on < p_starts_on) then
    raise exception 'the end date is before the start date' using errcode = '22023';
  end if;
  update public.posts
     set name = btrim(p_name), description = nullif(btrim(coalesce(p_description, '')), ''),
         location = nullif(btrim(coalesce(p_location, '')), ''), rrule = upper(btrim(p_rrule)),
         starts_on = p_starts_on, ends_on = p_ends_on, ex_dates = private.clean_ex_dates(p_ex_dates),
         restriction = private.clean_restriction(old.group_id, p_restriction)
   where id = p_post;
  perform private.write_audit(old.group_id, me, 'post.updated', 'post', p_post,
    jsonb_build_object('name', old.name, 'rrule', old.rrule),
    jsonb_build_object('name', btrim(p_name), 'rrule', upper(btrim(p_rrule))));
end;
$$;

create function public.set_post_enabled(p_post uuid, p_enabled boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  gid uuid;
  me uuid;
begin
  select group_id into gid from public.posts where id = p_post;
  if gid is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(gid, 'MANAGE_DUTIES');
  update public.posts set enabled = p_enabled where id = p_post;
  perform private.write_audit(gid, me, case when p_enabled then 'post.enabled' else 'post.disabled' end, 'post', p_post);
end;
$$;

create function public.delete_post(p_post uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  old public.posts;
  me uuid;
begin
  select * into old from public.posts where id = p_post;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(old.group_id, 'MANAGE_DUTIES');
  delete from public.posts where id = p_post;
  perform private.write_audit(old.group_id, me, 'post.deleted', 'post', p_post,
    jsonb_build_object('name', old.name), null);
end;
$$;

-- ===========================================================================
-- Shifts
-- ===========================================================================
create function public.create_shift(
  p_post uuid, p_name text, p_start time, p_end time, p_manpower integer,
  p_rrule_override text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  po public.posts;
  me uuid;
  sid uuid;
begin
  select * into po from public.posts where id = p_post;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(po.group_id, 'MANAGE_DUTIES');
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'shift name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if p_start is null or p_end is null or p_start = p_end then
    raise exception 'the shift needs different start and end times' using errcode = '22023';
  end if;
  if p_manpower is null or p_manpower not between 1 and 500 then
    raise exception 'manpower must be between 1 and 500' using errcode = '22023';
  end if;
  if exists (select 1 from public.shifts where post_id = p_post and lower(btrim(name)) = lower(btrim(p_name))) then
    raise exception 'a shift with this name already exists in this post' using errcode = 'P0001';
  end if;
  if p_rrule_override is not null then
    perform private.routine_parse(p_rrule_override);
  end if;
  insert into public.shifts (post_id, group_id, name, start_time, end_time, manpower, rrule_override, sort_order)
  values (p_post, po.group_id, btrim(p_name), p_start, p_end, p_manpower,
          upper(btrim(p_rrule_override)),
          coalesce((select max(sort_order) + 1 from public.shifts where post_id = p_post), 0))
  returning id into sid;
  perform private.write_audit(po.group_id, me, 'shift.created', 'shift', sid, null,
    jsonb_build_object('name', btrim(p_name), 'post_id', p_post, 'manpower', p_manpower));
  return sid;
end;
$$;

create function public.update_shift(
  p_shift uuid, p_name text, p_start time, p_end time, p_manpower integer, p_rrule_override text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  old public.shifts;
  me uuid;
begin
  select * into old from public.shifts where id = p_shift;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(old.group_id, 'MANAGE_DUTIES');
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'shift name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if p_start is null or p_end is null or p_start = p_end then
    raise exception 'the shift needs different start and end times' using errcode = '22023';
  end if;
  if p_manpower is null or p_manpower not between 1 and 500 then
    raise exception 'manpower must be between 1 and 500' using errcode = '22023';
  end if;
  if exists (
    select 1 from public.shifts
     where post_id = old.post_id and lower(btrim(name)) = lower(btrim(p_name)) and id <> p_shift
  ) then
    raise exception 'a shift with this name already exists in this post' using errcode = 'P0001';
  end if;
  if p_rrule_override is not null then
    perform private.routine_parse(p_rrule_override);
  end if;
  update public.shifts
     set name = btrim(p_name), start_time = p_start, end_time = p_end, manpower = p_manpower,
         rrule_override = upper(btrim(p_rrule_override))
   where id = p_shift;
  perform private.write_audit(old.group_id, me, 'shift.updated', 'shift', p_shift,
    jsonb_build_object('name', old.name, 'manpower', old.manpower),
    jsonb_build_object('name', btrim(p_name), 'manpower', p_manpower));
end;
$$;

-- Manpower can be raised or lowered at any time; reductions apply to future schedules (FR-25).
create function public.set_shift_manpower(p_shift uuid, p_manpower integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  old public.shifts;
  me uuid;
begin
  select * into old from public.shifts where id = p_shift;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(old.group_id, 'MANAGE_DUTIES');
  if p_manpower is null or p_manpower not between 1 and 500 then
    raise exception 'manpower must be between 1 and 500' using errcode = '22023';
  end if;
  update public.shifts set manpower = p_manpower where id = p_shift;
  perform private.write_audit(old.group_id, me, 'shift.manpower_changed', 'shift', p_shift,
    jsonb_build_object('manpower', old.manpower), jsonb_build_object('manpower', p_manpower));
end;
$$;

create function public.delete_shift(p_shift uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  old public.shifts;
  me uuid;
begin
  select * into old from public.shifts where id = p_shift;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(old.group_id, 'MANAGE_DUTIES');
  delete from public.shifts where id = p_shift;
  perform private.write_audit(old.group_id, me, 'shift.deleted', 'shift', p_shift,
    jsonb_build_object('name', old.name), null);
end;
$$;

-- ===========================================================================
-- Reading: the whole tree, previews and the slots a schedule is built from
-- ===========================================================================
create function public.get_duty_tree(p_group uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_member(p_group);
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', d.id, 'name', d.name, 'description', d.description, 'color', d.color,
      'start_date', d.start_date, 'end_date', d.end_date, 'enabled', d.enabled,
      'is_joint', d.is_joint,
      'posts', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', p.id, 'name', p.name, 'description', p.description, 'location', p.location,
          'enabled', p.enabled, 'rrule', p.rrule, 'starts_on', p.starts_on, 'ends_on', p.ends_on,
          'ex_dates', to_jsonb(p.ex_dates), 'restriction', p.restriction,
          'shifts', coalesce((
            select jsonb_agg(jsonb_build_object(
              'id', s.id, 'name', s.name, 'start_time', to_char(s.start_time, 'HH24:MI'),
              'end_time', to_char(s.end_time, 'HH24:MI'), 'crosses_midnight', s.crosses_midnight,
              'manpower', s.manpower, 'rrule_override', s.rrule_override
            ) order by s.sort_order, s.start_time)
            from public.shifts s where s.post_id = p.id), '[]'::jsonb)
        ) order by p.sort_order, p.name)
        from public.posts p where p.duty_id = d.id), '[]'::jsonb)
    ) order by d.name)
    from public.duties d where d.group_id = p_group), '[]'::jsonb);
end;
$$;

create function public.post_preview(p_post uuid, p_count integer default 10)
returns setof date
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  po public.posts;
begin
  select * into po from public.posts where id = p_post;
  if not found or not private.is_member(po.group_id, auth.uid()) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  return query
    select * from public.routine_next_dates(po.rrule, po.starts_on, po.ends_on, po.ex_dates, current_date, p_count);
end;
$$;

-- Core slot generation (no permission check): every enabled duty x post x shift x active
-- date, with one entry per day. Phase 8 builds schedules from this.
create function private.active_slots(
  p_group uuid, p_duty_ids uuid[], p_from date, p_to date
)
returns table (
  duty_id uuid, duty_name text, duty_color text, post_id uuid, post_name text,
  shift_id uuid, shift_name text, slot_date date, starts_at timestamptz, ends_at timestamptz,
  manpower integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  tz text;
begin
  if p_to < p_from or p_to - p_from > 62 then
    raise exception 'ask for at most 62 days' using errcode = '22023';
  end if;
  select timezone into tz from public.groups where id = p_group;
  return query
    select d.id, d.name, d.color, po.id, po.name, s.id, s.name, day::date,
           ((day::date + s.start_time)::timestamp at time zone tz),
           ((day::date + case when s.crosses_midnight then 1 else 0 end + s.end_time)::timestamp at time zone tz),
           s.manpower
      from public.duties d
      join public.posts po on po.duty_id = d.id
      join public.shifts s on s.post_id = po.id
      cross join lateral generate_series(p_from::timestamp, p_to::timestamp, interval '1 day') as day
     where d.group_id = p_group and d.enabled and po.enabled
       and (p_duty_ids is null or d.id = any (p_duty_ids))
       and day::date >= d.start_date and (d.end_date is null or day::date <= d.end_date)
       and public.routine_occurs(coalesce(s.rrule_override, po.rrule), po.starts_on, po.ends_on, po.ex_dates, day::date)
     order by day::date, s.start_time, d.name, po.name, s.sort_order;
end;
$$;
revoke all on function private.active_slots(uuid, uuid[], date, date) from public, anon, authenticated;

create function public.active_slots(
  p_group uuid, p_duty_ids uuid[] default null, p_from date default null, p_to date default null
)
returns table (
  duty_id uuid, duty_name text, duty_color text, post_id uuid, post_name text,
  shift_id uuid, shift_name text, slot_date date, starts_at timestamptz, ends_at timestamptz,
  manpower integer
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
  if not (private.has_permission(p_group, me, 'SCHEDULE') or private.has_permission(p_group, me, 'MANAGE_DUTIES')) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  return query select * from private.active_slots(p_group, p_duty_ids, coalesce(p_from, current_date),
                                                   coalesce(p_to, current_date + 6));
end;
$$;

-- ===========================================================================
-- Function privileges
-- ===========================================================================
revoke all on function
  public.routine_occurs(text, date, date, date[], date),
  public.routine_dates(text, date, date, date[], date, date),
  public.routine_next_dates(text, date, date, date[], date, integer),
  public.validate_rrule(text),
  public.create_duty(uuid, text, text, text, date, date),
  public.update_duty(uuid, text, text, text, date, date),
  public.set_duty_enabled(uuid, boolean),
  public.delete_duty(uuid),
  public.create_post(uuid, text, text, text, text, date, date, date[], jsonb),
  public.update_post(uuid, text, text, text, text, date, date, date[], jsonb),
  public.set_post_enabled(uuid, boolean),
  public.delete_post(uuid),
  public.create_shift(uuid, text, time, time, integer, text),
  public.update_shift(uuid, text, time, time, integer, text),
  public.set_shift_manpower(uuid, integer),
  public.delete_shift(uuid),
  public.get_duty_tree(uuid),
  public.post_preview(uuid, integer),
  public.active_slots(uuid, uuid[], date, date)
  from public, anon;
grant execute on function
  public.routine_occurs(text, date, date, date[], date),
  public.routine_dates(text, date, date, date[], date, date),
  public.routine_next_dates(text, date, date, date[], date, integer),
  public.validate_rrule(text),
  public.create_duty(uuid, text, text, text, date, date),
  public.update_duty(uuid, text, text, text, date, date),
  public.set_duty_enabled(uuid, boolean),
  public.delete_duty(uuid),
  public.create_post(uuid, text, text, text, text, date, date, date[], jsonb),
  public.update_post(uuid, text, text, text, text, date, date, date[], jsonb),
  public.set_post_enabled(uuid, boolean),
  public.delete_post(uuid),
  public.create_shift(uuid, text, time, time, integer, text),
  public.update_shift(uuid, text, time, time, integer, text),
  public.set_shift_manpower(uuid, integer),
  public.delete_shift(uuid),
  public.get_duty_tree(uuid),
  public.post_preview(uuid, integer),
  public.active_slots(uuid, uuid[], date, date)
  to authenticated;
