-- Owner request (2026-11-30, after trying tables):
--   1. A row of the first column can be split into lines in the other columns (Monday -> Morning,
--      Evening): a table has 1 to 6 lines per row, which may have names.
--   2. A table is filled with data the maker creates first (meals, rooms, tasks ...), chosen when
--      filling. Each column says what it holds: values of a data list, or members of the group (kept for
--      tables of people: fair turns and a notification to each person).
-- The steps are: create the data, make the table, fill it.
--
-- Cells become "<row>|<line>|<column>". Existing tables (made of people) and sheets are converted.

-- ===========================================================================
-- 1. Data lists of a group
-- ===========================================================================
create table public.roster_lists (
  id         uuid primary key default gen_random_uuid(),
  group_id   uuid not null references public.groups (id) on delete cascade,
  name       text not null check (char_length(btrim(name)) between 1 and 60),
  items      text[] not null check (cardinality(items) between 1 and 200),
  created_by uuid references public.profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index roster_lists_name on public.roster_lists (group_id, lower(btrim(name)));
alter table public.roster_lists enable row level security;
revoke all on public.roster_lists from anon, authenticated;

-- The data lists of a group, with the tables that use each.
create function public.list_roster_lists(p_group uuid)
returns table (id uuid, name text, items text[], used_by text[])
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_member(p_group);
  return query
    select l.id, l.name, l.items,
           array(select r.name from public.rosters r
                  where r.group_id = p_group
                    and exists (select 1 from jsonb_array_elements(r.columns) c where c ->> 'list_id' = l.id::text)
                  order by r.name)
      from public.roster_lists l
     where l.group_id = p_group
     order by l.name;
end;
$$;
revoke all on function public.list_roster_lists(uuid) from public, anon;
grant execute on function public.list_roster_lists(uuid) to authenticated;

-- Makes (p_list null) or changes a data list. Blank values are left out.
create function public.save_roster_list(p_group uuid, p_list uuid, p_name text, p_items text[])
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'MANAGE_TABLES');
  cleaned text[] := array(select btrim(x) from unnest(coalesce(p_items, '{}')) with ordinality as t(x, n)
                           where btrim(coalesce(x, '')) <> '' order by n);
  lid uuid := p_list;
begin
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'the name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if cardinality(cleaned) not between 1 and 200 then
    raise exception 'a list needs 1 to 200 values' using errcode = '22023';
  end if;
  if exists (select 1 from unnest(cleaned) x where char_length(x) > 80) then
    raise exception 'a value is at most 80 characters' using errcode = '22023';
  end if;
  if (select count(distinct lower(x)) from unnest(cleaned) x) <> cardinality(cleaned) then
    raise exception 'the same value is twice in the list' using errcode = '22023';
  end if;
  if exists (select 1 from public.roster_lists l where l.group_id = p_group
              and lower(btrim(l.name)) = lower(btrim(p_name)) and l.id is distinct from lid) then
    raise exception 'there is already a list with this name' using errcode = 'P0001';
  end if;
  if lid is null then
    insert into public.roster_lists (group_id, name, items, created_by)
    values (p_group, btrim(p_name), cleaned, me)
    returning id into lid;
  else
    update public.roster_lists set name = btrim(p_name), items = cleaned, updated_at = now()
     where id = lid and group_id = p_group;
    if not found then
      raise exception 'forbidden' using errcode = '42501';
    end if;
  end if;
  perform private.write_audit(p_group, me, 'roster_list.saved', 'roster_list', lid, null,
    jsonb_build_object('name', btrim(p_name), 'values', cardinality(cleaned)));
  return lid;
end;
$$;
revoke all on function public.save_roster_list(uuid, uuid, text, text[]) from public, anon;
grant execute on function public.save_roster_list(uuid, uuid, text, text[]) to authenticated;

create function public.delete_roster_list(p_list uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  l public.roster_lists;
  me uuid;
  used text;
begin
  select * into l from public.roster_lists where id = p_list;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(l.group_id, 'MANAGE_TABLES');
  select r.name into used from public.rosters r
   where r.group_id = l.group_id
     and exists (select 1 from jsonb_array_elements(r.columns) c where c ->> 'list_id' = l.id::text)
   order by r.name limit 1;
  if used is not null then
    raise exception 'this data is used by the table "%"', used using errcode = 'P0001';
  end if;
  delete from public.roster_lists where id = p_list;
  perform private.write_audit(l.group_id, me, 'roster_list.deleted', 'roster_list', p_list,
    jsonb_build_object('name', l.name), null);
end;
$$;
revoke all on function public.delete_roster_list(uuid) from public, anon;
grant execute on function public.delete_roster_list(uuid) to authenticated;

-- ===========================================================================
-- 2. Lines per row, and what each column holds
-- ===========================================================================
alter table public.rosters
  add column lines smallint not null default 1 check (lines between 1 and 6),
  add column line_names text[] not null default '{}';

-- The tables made so far were tables of people.
update public.rosters
   set columns = (select jsonb_agg(c || '{"source": "PEOPLE"}'::jsonb order by n)
                    from jsonb_array_elements(columns) with ordinality as t(c, n));
update public.roster_sheets
   set cells = coalesce((select jsonb_object_agg(split_part(e.key, '|', 1) || '|0|' || split_part(e.key, '|', 2), e.value)
                           from jsonb_each(cells) e), '{}'::jsonb);

-- A column holds values of a data list ("LIST", with "list_id") or members ("PEOPLE", the default for
-- columns sent without a source by older apps).
create function private.normal_columns(p_columns jsonb)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select coalesce(jsonb_agg(
           jsonb_build_object('name', btrim(c ->> 'name'), 'people', (c ->> 'people')::integer,
                              'source', coalesce(c ->> 'source', 'PEOPLE'))
           || case when c ->> 'source' = 'LIST' then jsonb_build_object('list_id', c ->> 'list_id') else '{}'::jsonb end
           order by n), '[]'::jsonb)
    from jsonb_array_elements(p_columns) with ordinality as t(c, n);
$$;
revoke all on function private.normal_columns(jsonb) from public, anon, authenticated;

drop function private.check_roster(text, text, smallint[], text[], jsonb, uuid[], uuid);
create function private.check_roster(
  p_name text, p_row_kind text, p_days smallint[], p_row_names text[], p_lines integer, p_line_names text[],
  p_columns jsonb, p_pool uuid[], p_group uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  c jsonb;
  u uuid;
  nm text;
begin
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'the name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if p_row_kind is null or p_row_kind not in ('WEEKDAYS', 'DATES', 'CUSTOM') then
    raise exception 'choose what the rows are' using errcode = '22023';
  end if;
  if p_row_kind in ('WEEKDAYS', 'DATES')
     and (p_days is null or cardinality(p_days) not between 1 and 7 or not (p_days <@ array[1,2,3,4,5,6,7]::smallint[])) then
    raise exception 'choose at least one day of the week' using errcode = '22023';
  end if;
  if p_row_kind = 'CUSTOM' then
    if cardinality(coalesce(p_row_names, '{}')) not between 1 and 60 then
      raise exception 'a table needs 1 to 60 rows' using errcode = '22023';
    end if;
    foreach nm in array p_row_names loop
      if char_length(btrim(coalesce(nm, ''))) not between 1 and 40 then
        raise exception 'every row needs a name of 1 to 40 characters' using errcode = '22023';
      end if;
    end loop;
    if (select count(distinct lower(btrim(x))) from unnest(p_row_names) x) <> cardinality(p_row_names) then
      raise exception 'two rows have the same name' using errcode = '22023';
    end if;
  end if;
  if p_lines is null or p_lines not between 1 and 6 then
    raise exception 'a row is split into 1 to 6 lines' using errcode = '22023';
  end if;
  if cardinality(coalesce(p_line_names, '{}')) not in (0, p_lines) then
    raise exception 'give every line a name, or none' using errcode = '22023';
  end if;
  foreach nm in array coalesce(p_line_names, '{}') loop
    if char_length(btrim(coalesce(nm, ''))) not between 1 and 40 then
      raise exception 'every line needs a name of 1 to 40 characters' using errcode = '22023';
    end if;
  end loop;
  if p_columns is null or jsonb_typeof(p_columns) <> 'array' or jsonb_array_length(p_columns) not between 1 and 12 then
    raise exception 'a table needs 1 to 12 columns' using errcode = '22023';
  end if;
  for c in select * from jsonb_array_elements(p_columns) loop
    if char_length(btrim(coalesce(c ->> 'name', ''))) not between 1 and 40
       or coalesce((c ->> 'people')::integer, 0) not between 1 and 20 then
      raise exception 'every column needs a name and 1 to 20 places' using errcode = '22023';
    end if;
    if coalesce(c ->> 'source', 'PEOPLE') not in ('LIST', 'PEOPLE') then
      raise exception 'choose what every column holds' using errcode = '22023';
    end if;
    if c ->> 'source' = 'LIST' and not exists (
      select 1 from public.roster_lists l where l.id::text = c ->> 'list_id' and l.group_id = p_group
    ) then
      raise exception 'choose the data of the column %', btrim(c ->> 'name') using errcode = '22023';
    end if;
  end loop;
  foreach u in array coalesce(p_pool, '{}') loop
    if not exists (select 1 from public.group_members m where m.group_id = p_group and m.user_id = u and m.status = 'ACTIVE') then
      raise exception 'every person must be an active member of the group' using errcode = '22023';
    end if;
  end loop;
end;
$$;
revoke all on function private.check_roster(text, text, smallint[], text[], integer, text[], jsonb, uuid[], uuid)
  from public, anon, authenticated;

drop function public.create_roster(uuid, text, text, smallint[], text[], jsonb, uuid[]);
create function public.create_roster(
  p_group uuid, p_name text, p_row_kind text, p_days smallint[], p_row_names text[], p_columns jsonb,
  p_pool uuid[] default '{}', p_lines integer default 1, p_line_names text[] default '{}'
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'MANAGE_TABLES');
  rid uuid;
begin
  perform private.check_roster(p_name, p_row_kind, p_days, p_row_names, coalesce(p_lines, 1), p_line_names,
                               p_columns, p_pool, p_group);
  insert into public.rosters (group_id, name, row_kind, days, row_names, lines, line_names, columns, pool, created_by)
  values (p_group, btrim(p_name), p_row_kind,
          case when p_row_kind = 'CUSTOM' then '{1,2,3,4,5,6,7}'::smallint[]
               else (select array_agg(distinct d order by d) from unnest(p_days) d) end,
          case when p_row_kind = 'CUSTOM' then array(select btrim(x) from unnest(p_row_names) x) else '{}'::text[] end,
          coalesce(p_lines, 1),
          array(select btrim(x) from unnest(coalesce(p_line_names, '{}')) x),
          private.normal_columns(p_columns), coalesce(p_pool, '{}'), me)
  returning id into rid;
  perform private.write_audit(p_group, me, 'roster.created', 'roster', rid, null,
    jsonb_build_object('name', btrim(p_name), 'rows', p_row_kind));
  return rid;
end;
$$;
revoke all on function public.create_roster(uuid, text, text, smallint[], text[], jsonb, uuid[], integer, text[]) from public, anon;
grant execute on function public.create_roster(uuid, text, text, smallint[], text[], jsonb, uuid[], integer, text[]) to authenticated;

drop function public.update_roster(uuid, text, text, smallint[], text[], jsonb, uuid[]);
create function public.update_roster(
  p_roster uuid, p_name text, p_row_kind text, p_days smallint[], p_row_names text[], p_columns jsonb,
  p_pool uuid[] default '{}', p_lines integer default 1, p_line_names text[] default '{}'
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(ro.group_id, 'MANAGE_TABLES');
  perform private.check_roster(p_name, p_row_kind, p_days, p_row_names, coalesce(p_lines, 1), p_line_names,
                               p_columns, p_pool, ro.group_id);
  if p_row_kind <> ro.row_kind and exists (select 1 from public.roster_sheets s where s.roster_id = p_roster) then
    raise exception 'the kind of rows cannot change once a sheet is saved; make a new table' using errcode = 'P0001';
  end if;
  update public.rosters
     set name = btrim(p_name), row_kind = p_row_kind,
         days = case when p_row_kind = 'CUSTOM' then '{1,2,3,4,5,6,7}'::smallint[]
                     else (select array_agg(distinct d order by d) from unnest(p_days) d) end,
         row_names = case when p_row_kind = 'CUSTOM' then array(select btrim(x) from unnest(p_row_names) x)
                          else '{}'::text[] end,
         lines = coalesce(p_lines, 1),
         line_names = array(select btrim(x) from unnest(coalesce(p_line_names, '{}')) x),
         columns = private.normal_columns(p_columns), pool = coalesce(p_pool, '{}'), updated_at = now()
   where id = p_roster;
  perform private.write_audit(ro.group_id, me, 'roster.updated', 'roster', p_roster, null,
    jsonb_build_object('name', btrim(p_name)));
end;
$$;
revoke all on function public.update_roster(uuid, text, text, smallint[], text[], jsonb, uuid[], integer, text[]) from public, anon;
grant execute on function public.update_roster(uuid, text, text, smallint[], text[], jsonb, uuid[], integer, text[]) to authenticated;

drop function public.list_rosters(uuid);
create function public.list_rosters(p_group uuid)
returns table (
  id uuid, name text, row_kind text, days smallint[], row_names text[], lines integer, line_names text[],
  columns jsonb, pool uuid[], can_edit boolean, last_shared_start date, last_shared_end date, sheets integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
  editor boolean := private.has_permission(p_group, me, 'MANAGE_TABLES');
begin
  return query
    select r.id, r.name, r.row_kind, r.days, r.row_names, r.lines::integer, r.line_names, r.columns, r.pool, editor,
           l.period_start, l.period_end,
           (select count(*)::integer from public.roster_sheets s
             where s.roster_id = r.id and (editor or s.status = 'SHARED'))
      from public.rosters r
      left join lateral (
        select s.period_start, s.period_end from public.roster_sheets s
         where s.roster_id = r.id and s.status = 'SHARED'
         order by s.period_start desc limit 1) l on true
     where r.group_id = p_group
     order by r.name;
end;
$$;
revoke all on function public.list_rosters(uuid) from public, anon;
grant execute on function public.list_rosters(uuid) to authenticated;

-- One sheet: its rows and lines, what is in each place, the names of the members and the values of
-- the data lists its columns use.
create or replace function public.get_roster_sheet(p_roster uuid, p_start date, p_end date default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
  editor boolean;
  v_start date;
  v_end date;
  s public.roster_sheets;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_member(ro.group_id);
  editor := private.has_permission(ro.group_id, me, 'MANAGE_TABLES');
  select p.ps, p.pe into v_start, v_end from private.sheet_period(ro, p_start, p_end) p;
  select * into s from public.roster_sheets x where x.roster_id = p_roster and x.period_start = v_start;
  if not editor and coalesce(s.status, 'DRAFT') <> 'SHARED' then
    s := null; -- a sheet that is not shared is not shown to members
  end if;
  return jsonb_build_object(
    'roster_id', ro.id, 'name', ro.name, 'row_kind', ro.row_kind, 'columns', ro.columns,
    'lines', ro.lines, 'line_names', to_jsonb(ro.line_names),
    'pool', to_jsonb(ro.pool), 'period_start', v_start, 'period_end', v_end,
    'rows', coalesce((select jsonb_agg(jsonb_build_object('key', r.key, 'label', r.label, 'date', r.on_date) order by r.ord)
                        from private.sheet_rows(ro, v_start, v_end) r), '[]'::jsonb),
    'status', coalesce(s.status, 'NEW'), 'can_edit', editor,
    'cells', coalesce(s.cells, '{}'::jsonb),
    'names', coalesce((select jsonb_object_agg(p.id::text, p.display_name)
                         from public.group_members m join public.profiles p on p.id = m.user_id
                        where m.group_id = ro.group_id), '{}'::jsonb),
    'lists', coalesce((select jsonb_object_agg(l.id::text, to_jsonb(l.items))
                         from public.roster_lists l
                        where l.group_id = ro.group_id
                          and exists (select 1 from jsonb_array_elements(ro.columns) c where c ->> 'list_id' = l.id::text)),
                      '{}'::jsonb));
end;
$$;

create or replace function public.save_roster_sheet(p_roster uuid, p_start date, p_end date, p_cells jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
  v_start date;
  v_end date;
  keys text[];
  k text;
  v jsonb;
  li integer;
  c integer;
  col jsonb;
  u text;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(ro.group_id, 'MANAGE_TABLES');
  select p.ps, p.pe into v_start, v_end from private.sheet_period(ro, p_start, p_end) p;
  if p_cells is null or jsonb_typeof(p_cells) <> 'object' then
    raise exception 'the table is not valid' using errcode = '22023';
  end if;
  keys := array(select r.key from private.sheet_rows(ro, v_start, v_end) r);
  for k, v in select * from jsonb_each(p_cells) loop
    if k !~ '^[0-9-]+\|[0-9]+\|[0-9]+$' or not (split_part(k, '|', 1) = any (keys)) then
      raise exception 'the table is not valid' using errcode = '22023';
    end if;
    li := split_part(k, '|', 2)::integer;
    c := split_part(k, '|', 3)::integer;
    if li >= ro.lines or c >= jsonb_array_length(ro.columns) or jsonb_typeof(v) <> 'array' then
      raise exception 'the table is not valid' using errcode = '22023';
    end if;
    col := ro.columns -> c;
    if jsonb_array_length(v) > (col ->> 'people')::integer then
      raise exception 'too many in %', col ->> 'name' using errcode = '22023';
    end if;
    if (select count(distinct x) from jsonb_array_elements_text(v) x) <> jsonb_array_length(v) then
      raise exception 'the same value is twice in one place of %', col ->> 'name' using errcode = '22023';
    end if;
    for u in select * from jsonb_array_elements_text(v) loop
      if col ->> 'source' = 'LIST' then
        if not exists (select 1 from public.roster_lists l where l.id::text = col ->> 'list_id' and u = any (l.items)) then
          raise exception '"%" is not in the data of %', u, col ->> 'name' using errcode = '22023';
        end if;
      elsif not exists (select 1 from public.group_members m
                         where m.group_id = ro.group_id and m.user_id::text = u and m.status = 'ACTIVE') then
        raise exception 'every person must be an active member of the group' using errcode = '22023';
      end if;
    end loop;
  end loop;
  insert into public.roster_sheets (roster_id, period_start, period_end, cells, saved_by, saved_at)
  values (p_roster, v_start, v_end, p_cells, me, now())
  on conflict (roster_id, period_start) do update
    set period_end = excluded.period_end, cells = excluded.cells, saved_by = me, saved_at = now();
end;
$$;

-- A fair, random filling (nothing is saved). For each row, line and column, what was used least on
-- this sheet and on the four sheets before comes first, ties drawn at random. Values of a list are
-- spread over the sheet; people are never twice in the same line, nor placed on a day they are away.
create or replace function public.auto_fill_roster_sheet(p_roster uuid, p_start date, p_end date default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  v_start date;
  v_end date;
  tz text;
  earlier jsonb := '{}'::jsonb;
  this_sheet jsonb := '{}'::jsonb;
  result jsonb := '{}'::jsonb;
  r record;
  li integer;
  c integer;
  col jsonb;
  places integer;
  used uuid[];
  picked text[];
  items text[];
  u text;
  k text;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  perform private.require_permission(ro.group_id, 'MANAGE_TABLES');
  select p.ps, p.pe into v_start, v_end from private.sheet_period(ro, p_start, p_end) p;
  select timezone into tz from public.groups where id = ro.group_id;
  -- Counted per person, and per value of a column ("<column>:<value>").
  select coalesce(jsonb_object_agg(x.k, x.n), '{}'::jsonb) into earlier
    from (select kk.k, count(*) as n
            from (select s.cells from public.roster_sheets s
                   where s.roster_id = p_roster and s.period_start < v_start
                   order by s.period_start desc limit 4) w,
                 jsonb_each(w.cells) e,
                 jsonb_array_elements_text(e.value) as v(val),
                 lateral (values (v.val), (split_part(e.key, '|', 3) || ':' || v.val)) as kk(k)
           group by kk.k) x;
  for r in select * from private.sheet_rows(ro, v_start, v_end) order by 1 loop
    for li in 0 .. ro.lines - 1 loop
      used := '{}';
      for c in 0 .. jsonb_array_length(ro.columns) - 1 loop
        col := ro.columns -> c;
        places := (col ->> 'people')::integer;
        if col ->> 'source' = 'LIST' then
          select l.items into items from public.roster_lists l where l.id::text = col ->> 'list_id';
          picked := array(
            select x.val from unnest(coalesce(items, '{}')) as x(val)
             order by coalesce((this_sheet ->> (c::text || ':' || x.val))::integer, 0),
                      coalesce((earlier ->> (c::text || ':' || x.val))::integer, 0),
                      random()
             limit places);
          foreach u in array picked loop
            k := c::text || ':' || u;
            this_sheet := jsonb_set(this_sheet, array[k], to_jsonb(coalesce((this_sheet ->> k)::integer, 0) + 1));
          end loop;
        else
          picked := array(
            select m.user_id::text
              from public.group_members m
             where m.group_id = ro.group_id and m.status = 'ACTIVE'
               and (cardinality(ro.pool) = 0 or m.user_id = any (ro.pool))
               and not (m.user_id = any (used))
               and (r.on_date is null or not private.is_off_on(m.user_id, r.on_date, tz))
             order by coalesce((this_sheet ->> m.user_id::text)::integer, 0),
                      coalesce((earlier ->> m.user_id::text)::integer, 0),
                      random()
             limit places);
          used := used || picked::uuid[];
          foreach u in array picked loop
            this_sheet := jsonb_set(this_sheet, array[u], to_jsonb(coalesce((this_sheet ->> u)::integer, 0) + 1));
          end loop;
        end if;
        result := jsonb_set(result, array[r.key || '|' || li::text || '|' || c::text], to_jsonb(picked));
      end loop;
    end loop;
  end loop;
  return result;
end;
$$;

-- Reuse a past sheet (nothing is saved): what was in its rows goes to the same rows, lines and columns
-- of the new sheet, row by row in order. Values no longer in the data, and people who left the group or
-- the table or are away that day, are left out.
create or replace function public.copy_roster_sheet(p_roster uuid, p_from date, p_start date, p_end date default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  src public.roster_sheets;
  v_start date;
  v_end date;
  tz text;
  result jsonb := '{}'::jsonb;
  pair record;
  li integer;
  c integer;
  col jsonb;
  kept text[];
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  perform private.require_permission(ro.group_id, 'MANAGE_TABLES');
  select * into src from public.roster_sheets s where s.roster_id = p_roster and s.period_start = p_from;
  if not found then
    raise exception 'there is no saved sheet for that period' using errcode = 'P0001';
  end if;
  select p.ps, p.pe into v_start, v_end from private.sheet_period(ro, p_start, p_end) p;
  select timezone into tz from public.groups where id = ro.group_id;
  for pair in
    select a.key as from_key, b.key as to_key, b.on_date
      from private.sheet_rows(ro, src.period_start, src.period_end) a
      join private.sheet_rows(ro, v_start, v_end) b on b.ord = a.ord
  loop
    for li in 0 .. ro.lines - 1 loop
      for c in 0 .. jsonb_array_length(ro.columns) - 1 loop
        col := ro.columns -> c;
        kept := array(
          select x.val
            from jsonb_array_elements_text(
                   coalesce(src.cells -> (pair.from_key || '|' || li::text || '|' || c::text), '[]'::jsonb))
                 with ordinality as x(val, n)
           where case
                   when col ->> 'source' = 'LIST' then
                     exists (select 1 from public.roster_lists l where l.id::text = col ->> 'list_id' and x.val = any (l.items))
                   else
                     exists (select 1 from public.group_members m
                              where m.group_id = ro.group_id and m.user_id::text = x.val and m.status = 'ACTIVE')
                     and (cardinality(ro.pool) = 0 or x.val = any (ro.pool::text[]))
                     and (pair.on_date is null or not private.is_off_on(x.val::uuid, pair.on_date, tz))
                 end
           order by x.n
           limit (col ->> 'people')::integer);
        if cardinality(kept) > 0 then
          result := jsonb_set(result, array[pair.to_key || '|' || li::text || '|' || c::text], to_jsonb(kept));
        end if;
      end loop;
    end loop;
  end loop;
  return result;
end;
$$;

-- Share a saved sheet: a table in the group chat (each line of a row under the row's name), a
-- notification to each person placed in a column of people, or both.
create or replace function public.share_roster_sheet(p_roster uuid, p_start date, p_group boolean, p_people boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
  s public.roster_sheets;
  rws jsonb := '[]'::jsonb;
  cols jsonb;
  row_ jsonb;
  r record;
  li integer;
  c integer;
  col jsonb;
  named boolean;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(ro.group_id, 'MANAGE_TABLES');
  select * into s from public.roster_sheets x
   where x.roster_id = p_roster
     and x.period_start = case when ro.row_kind = 'WEEKDAYS' then private.monday_of(p_start) else p_start end;
  if not found then
    raise exception 'save the sheet before sharing it' using errcode = 'P0001';
  end if;
  if not coalesce(p_group, false) and not coalesce(p_people, false) then
    raise exception 'choose the group, the people, or both' using errcode = '22023';
  end if;
  update public.roster_sheets set status = 'SHARED', shared_at = now()
   where roster_id = p_roster and period_start = s.period_start;
  named := cardinality(ro.line_names) > 0;
  if coalesce(p_group, false) then
    cols := jsonb_build_array(case when ro.row_kind = 'CUSTOM' then '' else 'Day' end);
    if named then
      cols := cols || jsonb_build_array('');
    end if;
    for c in 0 .. jsonb_array_length(ro.columns) - 1 loop
      cols := cols || jsonb_build_array((ro.columns -> c) ->> 'name');
    end loop;
    for r in select * from private.sheet_rows(ro, s.period_start, s.period_end) order by 1 loop
      for li in 0 .. ro.lines - 1 loop
        row_ := jsonb_build_array(case when li = 0 then r.label else '' end);
        if named then
          row_ := row_ || jsonb_build_array(ro.line_names[li + 1]);
        end if;
        for c in 0 .. jsonb_array_length(ro.columns) - 1 loop
          col := ro.columns -> c;
          row_ := row_ || jsonb_build_array(coalesce(
            case when col ->> 'source' = 'LIST' then
              (select string_agg(x.val, ', ' order by x.n)
                 from jsonb_array_elements_text(coalesce(s.cells -> (r.key || '|' || li::text || '|' || c::text), '[]'::jsonb))
                      with ordinality as x(val, n))
            else
              (select string_agg(p.display_name, ', ' order by p.display_name)
                 from jsonb_array_elements_text(coalesce(s.cells -> (r.key || '|' || li::text || '|' || c::text), '[]'::jsonb)) as x(uid)
                 join public.profiles p on p.id::text = x.uid)
            end, '—'));
        end loop;
        rws := rws || jsonb_build_array(row_);
      end loop;
    end loop;
    perform private.post_table(ro.group_id, ro.name,
      case when ro.row_kind = 'WEEKDAYS' then 'Week of ' || to_char(s.period_start, 'DD Mon YYYY')
           else to_char(s.period_start, 'DD Mon') || ' – ' || to_char(s.period_end, 'DD Mon YYYY') end,
      cols, rws, 'Shared by ' || coalesce((select display_name from public.profiles where id = me), ''));
  end if;
  if coalesce(p_people, false) then
    for r in
      select x.uid::uuid as uid,
             coalesce(array_agg(distinct w.on_date) filter (where w.on_date is not null), '{}') as dates,
             coalesce(array_agg(distinct w.label
                                || coalesce(' · ' || ro.line_names[split_part(e.key, '|', 2)::integer + 1], '')
                                || ' · ' || ((ro.columns -> split_part(e.key, '|', 3)::integer) ->> 'name'))
                        filter (where w.on_date is null), '{}') as places
        from jsonb_each(s.cells) e
        cross join jsonb_array_elements_text(e.value) as x(uid)
        join private.sheet_rows(ro, s.period_start, s.period_end) w on w.key = split_part(e.key, '|', 1)
       where coalesce((ro.columns -> split_part(e.key, '|', 3)::integer) ->> 'source', 'PEOPLE') = 'PEOPLE'
         and x.uid <> me::text
       group by x.uid
    loop
      perform private.notify(r.uid, 'roster_shared', jsonb_build_object(
        'roster', ro.name, 'roster_id', ro.id, 'group_id', ro.group_id,
        'period_start', s.period_start, 'period_end', s.period_end,
        'dates', to_jsonb(r.dates), 'places', to_jsonb(r.places)));
    end loop;
  end if;
  perform private.write_audit(ro.group_id, me, 'roster.shared', 'roster', p_roster, null,
    jsonb_build_object('period_start', s.period_start, 'group', coalesce(p_group, false), 'people', coalesce(p_people, false)));
end;
$$;
