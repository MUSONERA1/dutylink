-- Owner request (2026-12-01): any table, made like a table in Microsoft Word.
--
-- A table is now a grid (its "layout"): any number of rows and columns, merged cells (across and
-- down), header rows and columns, column widths and simple styles (bold, shading, alignment). Each
-- cell is one of:
--   TEXT  a label typed when making the table ("Monday", "Kitchen");
--   DATE  the date of a day of the sheet ("day" 0 = the first day of the sheet), written for each sheet;
--   FILL  a place filled on each sheet: from a data list (LIST), with members (PEOPLE), or typed (TEXT),
--         with at most "max" values; filling automatically puts "pick" values (1 when not said).
-- A sheet covers "period.days" days from its first day (a Monday when "period.monday").
--
-- layout = {
--   "rows": 1..80, "cols": 1..16, "hr": header rows, "hc": header columns,
--   "w": [column widths 40..400] (or []),
--   "merges": [{"r", "c", "rs", "cs"}],               -- top-left cell and how many rows / columns
--   "cells": {"<r>:<c>": {"t": "TEXT"|"DATE"|"FILL", "text", "day", "src", "list", "max", "pick",
--                          "b": bold, "bg": "soft"|"navy", "al": "l"|"c"|"r"}},   -- top-left cells only
--   "period": {"days": 1..62, "monday": boolean}
-- }
-- Sheet cells are {"<r>:<c>": [values]} for FILL cells. The earlier kinds of tables are converted.

-- ===========================================================================
-- 1. Reading a layout
-- ===========================================================================

-- Every cell that is shown (the top-left cell of a merge, or a cell on its own), with how far it spans.
create function private.layout_spans(p_layout jsonb)
returns table (r integer, c integer, rs integer, cs integer, cell jsonb)
language sql
immutable
set search_path = ''
as $$
  with grid as (
    select rr, cc
      from generate_series(0, (p_layout ->> 'rows')::integer - 1) rr,
           generate_series(0, (p_layout ->> 'cols')::integer - 1) cc
  ), merges as (
    select (m ->> 'r')::integer as mr, (m ->> 'c')::integer as mc,
           (m ->> 'rs')::integer as mrs, (m ->> 'cs')::integer as mcs
      from jsonb_array_elements(coalesce(p_layout -> 'merges', '[]'::jsonb)) m
  )
  select g.rr, g.cc, coalesce(m.mrs, 1), coalesce(m.mcs, 1),
         coalesce(p_layout -> 'cells' -> (g.rr::text || ':' || g.cc::text), '{"t": "TEXT", "text": ""}'::jsonb)
    from grid g
    left join merges m on m.mr = g.rr and m.mc = g.cc
   where not exists (
     select 1 from merges x
      where g.rr between x.mr and x.mr + x.mrs - 1 and g.cc between x.mc and x.mc + x.mcs - 1
        and not (g.rr = x.mr and g.cc = x.mc))
   order by 1, 2;
$$;
revoke all on function private.layout_spans(jsonb) from public, anon, authenticated;

-- The date of each row of a sheet: the DATE cell on that row (or merged over it), the leftmost first.
create function private.layout_row_dates(p_layout jsonb, p_start date)
returns table (r integer, d date)
language sql
immutable
set search_path = ''
as $$
  select distinct on (s.r + k) s.r + k, p_start + (s.cell ->> 'day')::integer
    from private.layout_spans(p_layout) s, generate_series(0, s.rs - 1) k
   where s.cell ->> 't' = 'DATE'
   order by s.r + k, s.c;
$$;
revoke all on function private.layout_row_dates(jsonb, date) from public, anon, authenticated;

-- What a cell shows on a sheet, as text (for the chat table and for notifications).
create function private.cell_text(p_cell jsonb, p_values jsonb, p_start date)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case p_cell ->> 't'
    when 'DATE' then to_char(p_start + (p_cell ->> 'day')::integer, 'Dy DD Mon')
    when 'FILL' then
      case when p_cell ->> 'src' = 'PEOPLE' then
        (select string_agg(p.display_name, ', ' order by x.n)
           from jsonb_array_elements_text(coalesce(p_values, '[]'::jsonb)) with ordinality as x(v, n)
           join public.profiles p on p.id::text = x.v)
      else
        (select string_agg(x.v, ', ' order by x.n)
           from jsonb_array_elements_text(coalesce(p_values, '[]'::jsonb)) with ordinality as x(v, n))
      end
    else p_cell ->> 'text'
  end;
$$;
revoke all on function private.cell_text(jsonb, jsonb, date) from public, anon, authenticated;

-- ===========================================================================
-- 2. Checking a layout
-- ===========================================================================
create function private.check_layout(p_layout jsonb, p_group uuid)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  nr integer;
  nc integer;
  hr integer;
  hc integer;
  days integer;
  m jsonb;
  mr integer;
  mc integer;
  mrs integer;
  mcs integer;
  covered boolean[];
  i integer;
  j integer;
  k text;
  v jsonb;
  cr integer;
  cc integer;
begin
  if p_layout is null or jsonb_typeof(p_layout) <> 'object' then
    raise exception 'the table is not valid' using errcode = '22023';
  end if;
  nr := (p_layout ->> 'rows')::integer;
  nc := (p_layout ->> 'cols')::integer;
  hr := coalesce((p_layout ->> 'hr')::integer, 0);
  hc := coalesce((p_layout ->> 'hc')::integer, 0);
  days := (p_layout -> 'period' ->> 'days')::integer;
  if nr is null or nr not between 1 and 80 then
    raise exception 'a table has 1 to 80 rows' using errcode = '22023';
  end if;
  if nc is null or nc not between 1 and 16 then
    raise exception 'a table has 1 to 16 columns' using errcode = '22023';
  end if;
  if hr not between 0 and nr or hc not between 0 and nc then
    raise exception 'the table is not valid' using errcode = '22023';
  end if;
  if days is null or days not between 1 and 62 then
    raise exception 'a sheet covers 1 to 62 days' using errcode = '22023';
  end if;
  if jsonb_typeof(coalesce(p_layout -> 'w', '[]'::jsonb)) <> 'array'
     or (jsonb_array_length(coalesce(p_layout -> 'w', '[]'::jsonb)) not in (0, nc))
     or exists (select 1 from jsonb_array_elements_text(coalesce(p_layout -> 'w', '[]'::jsonb)) w
                 where w::numeric not between 40 and 400) then
    raise exception 'the table is not valid' using errcode = '22023';
  end if;

  covered := array_fill(false, array[nr * nc]);
  for m in select * from jsonb_array_elements(coalesce(p_layout -> 'merges', '[]'::jsonb)) loop
    mr := (m ->> 'r')::integer;
    mc := (m ->> 'c')::integer;
    mrs := (m ->> 'rs')::integer;
    mcs := (m ->> 'cs')::integer;
    if mr is null or mc is null or mrs is null or mcs is null or mr < 0 or mc < 0 or mrs < 1 or mcs < 1
       or (mrs = 1 and mcs = 1) or mr + mrs > nr or mc + mcs > nc then
      raise exception 'a merged cell is outside the table' using errcode = '22023';
    end if;
    -- Header rows and columns stay in place while the rest scrolls: a merge cannot cross them.
    if (mr < hr) <> (mr + mrs - 1 < hr) or (mc < hc) <> (mc + mcs - 1 < hc) then
      raise exception 'a merged cell cannot cross the header rows or columns' using errcode = '22023';
    end if;
    for i in mr .. mr + mrs - 1 loop
      for j in mc .. mc + mcs - 1 loop
        if covered[i * nc + j + 1] then
          raise exception 'merged cells overlap' using errcode = '22023';
        end if;
        covered[i * nc + j + 1] := true;
      end loop;
    end loop;
  end loop;

  if jsonb_typeof(coalesce(p_layout -> 'cells', '{}'::jsonb)) <> 'object' then
    raise exception 'the table is not valid' using errcode = '22023';
  end if;
  for k, v in select * from jsonb_each(coalesce(p_layout -> 'cells', '{}'::jsonb)) loop
    if k !~ '^[0-9]+:[0-9]+$' then
      raise exception 'the table is not valid' using errcode = '22023';
    end if;
    cr := split_part(k, ':', 1)::integer;
    cc := split_part(k, ':', 2)::integer;
    if cr >= nr or cc >= nc then
      raise exception 'a cell is outside the table' using errcode = '22023';
    end if;
    -- Inside a merge only its top-left cell has content.
    if covered[cr * nc + cc + 1] and not exists (
      select 1 from jsonb_array_elements(coalesce(p_layout -> 'merges', '[]'::jsonb)) x
       where (x ->> 'r')::integer = cr and (x ->> 'c')::integer = cc) then
      raise exception 'the table is not valid' using errcode = '22023';
    end if;
    case v ->> 't'
      when 'TEXT' then
        if char_length(coalesce(v ->> 'text', '')) > 200 then
          raise exception 'a cell holds at most 200 characters' using errcode = '22023';
        end if;
      when 'DATE' then
        if coalesce((v ->> 'day')::integer, -1) not between 0 and days - 1 then
          raise exception 'a date cell shows a day of the sheet (1 to %)', days using errcode = '22023';
        end if;
      when 'FILL' then
        if coalesce(v ->> 'src', '') not in ('LIST', 'PEOPLE', 'TEXT') then
          raise exception 'choose what every place to fill holds' using errcode = '22023';
        end if;
        if coalesce((v ->> 'max')::integer, 0) not between 1 and 20 then
          raise exception 'a place holds 1 to 20' using errcode = '22023';
        end if;
        if coalesce((v ->> 'pick')::integer, 1) not between 1 and (v ->> 'max')::integer then
          raise exception 'filling automatically puts 1 to % in a place', v ->> 'max' using errcode = '22023';
        end if;
        if v ->> 'src' = 'LIST' and not exists (
          select 1 from public.roster_lists l where l.id::text = v ->> 'list' and l.group_id = p_group) then
          raise exception 'choose the data of every place to fill' using errcode = '22023';
        end if;
      else
        raise exception 'the table is not valid' using errcode = '22023';
    end case;
    if coalesce(v ->> 'bg', 'soft') not in ('soft', 'navy') or coalesce(v ->> 'al', 'l') not in ('l', 'c', 'r') then
      raise exception 'the table is not valid' using errcode = '22023';
    end if;
  end loop;
end;
$$;
revoke all on function private.check_layout(jsonb, uuid) from public, anon, authenticated;

-- ===========================================================================
-- 3. The earlier kinds of tables, as grids
-- ===========================================================================
-- A first row with "Day" (or nothing) and the column names; under it each row of the old table (a date
-- or its name, merged down over its lines), the line names when they had some, and a place to fill
-- for each column. Days of the week: sheets of a week from Monday. Calendar days: seven days from the
-- chosen first day. Own rows: a week.
create function private.layout_from_old(
  p_row_kind text, p_days smallint[], p_row_names text[], p_lines integer, p_line_names text[], p_columns jsonb
)
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
declare
  named boolean := cardinality(coalesce(p_line_names, '{}')) > 0;
  hc integer := case when named then 2 else 1 end;
  ncols integer := jsonb_array_length(p_columns);
  lines integer := greatest(coalesce(p_lines, 1), 1);
  labels jsonb := '[]'::jsonb;
  cells jsonb := '{}'::jsonb;
  merges jsonb := '[]'::jsonb;
  col jsonb;
  d smallint;
  i integer;
  li integer;
  c integer;
  r integer;
begin
  cells := cells || jsonb_build_object('0:0', jsonb_build_object('t', 'TEXT', 'b', true,
    'text', case when p_row_kind = 'CUSTOM' then '' else 'Day' end));
  if named then
    cells := cells || jsonb_build_object('0:1', jsonb_build_object('t', 'TEXT', 'text', '', 'b', true));
  end if;
  for c in 0 .. ncols - 1 loop
    cells := cells || jsonb_build_object('0:' || (hc + c)::text,
      jsonb_build_object('t', 'TEXT', 'text', p_columns -> c ->> 'name', 'b', true));
  end loop;
  if p_row_kind = 'WEEKDAYS' then
    foreach d in array p_days loop
      labels := labels || jsonb_build_array(jsonb_build_object('t', 'DATE', 'day', d - 1));
    end loop;
  elsif p_row_kind = 'DATES' then
    for i in 0 .. 6 loop
      labels := labels || jsonb_build_array(jsonb_build_object('t', 'DATE', 'day', i));
    end loop;
  else
    for i in 1 .. coalesce(cardinality(p_row_names), 0) loop
      labels := labels || jsonb_build_array(jsonb_build_object('t', 'TEXT', 'text', p_row_names[i]));
    end loop;
  end if;
  for i in 0 .. jsonb_array_length(labels) - 1 loop
    r := 1 + i * lines;
    cells := cells || jsonb_build_object(r::text || ':0', (labels -> i) || '{"b": true}'::jsonb);
    if lines > 1 then
      merges := merges || jsonb_build_array(jsonb_build_object('r', r, 'c', 0, 'rs', lines, 'cs', 1));
    end if;
    for li in 0 .. lines - 1 loop
      if named then
        cells := cells || jsonb_build_object((r + li)::text || ':1',
          jsonb_build_object('t', 'TEXT', 'text', p_line_names[li + 1]));
      end if;
      for c in 0 .. ncols - 1 loop
        col := p_columns -> c;
        cells := cells || jsonb_build_object((r + li)::text || ':' || (hc + c)::text,
          jsonb_build_object('t', 'FILL', 'src', coalesce(col ->> 'source', 'PEOPLE'),
                             'max', (col ->> 'people')::integer, 'pick', (col ->> 'people')::integer)
          || case when col ->> 'source' = 'LIST' then jsonb_build_object('list', col ->> 'list_id')
                  else '{}'::jsonb end);
      end loop;
    end loop;
  end loop;
  return jsonb_build_object(
    'rows', 1 + jsonb_array_length(labels) * lines, 'cols', hc + ncols, 'hr', 1, 'hc', hc,
    'w', '[]'::jsonb, 'merges', merges, 'cells', cells,
    'period', jsonb_build_object('days', 7, 'monday', p_row_kind = 'WEEKDAYS'));
end;
$$;
revoke all on function private.layout_from_old(text, smallint[], text[], integer, text[], jsonb)
  from public, anon, authenticated;

-- The places of a sheet of an earlier table ("<row>|<line>|<column>"), as cells of its grid.
create function private.cells_from_old(
  p_row_kind text, p_days smallint[], p_lines integer, p_line_names text[], p_start date, p_cells jsonb
)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select coalesce(jsonb_object_agg(x.r::text || ':' || x.c::text, x.v), '{}'::jsonb)
    from (
      select 1 + idx * greatest(coalesce(p_lines, 1), 1) + split_part(e.key, '|', 2)::integer as r,
             (case when cardinality(coalesce(p_line_names, '{}')) > 0 then 2 else 1 end)
               + split_part(e.key, '|', 3)::integer as c,
             e.value as v
        from jsonb_each(coalesce(p_cells, '{}'::jsonb)) e,
             lateral (select case p_row_kind
                               when 'WEEKDAYS' then array_position(p_days, split_part(e.key, '|', 1)::smallint) - 1
                               when 'DATES' then split_part(e.key, '|', 1)::date - p_start
                               else split_part(e.key, '|', 1)::integer
                             end as idx) i
       where e.key ~ '^[0-9-]+\|[0-9]+\|[0-9]+$'
         and i.idx is not null and i.idx >= 0
         and (p_row_kind <> 'DATES' or i.idx <= 6)
    ) x;
$$;
revoke all on function private.cells_from_old(text, smallint[], integer, text[], date, jsonb)
  from public, anon, authenticated;

alter table public.rosters add column layout jsonb;
update public.roster_sheets s
   set cells = private.cells_from_old(r.row_kind, r.days, r.lines, r.line_names, s.period_start, s.cells),
       period_end = s.period_start + 6 -- every converted table has sheets of a week
  from public.rosters r
 where r.id = s.roster_id;
update public.rosters
   set layout = private.layout_from_old(row_kind, days, row_names, lines, line_names, columns);
alter table public.rosters alter column layout set not null;

-- The functions of the earlier tables go; the grid ones replace them.
drop function public.create_roster(uuid, text, text, smallint[], text[], jsonb, uuid[], integer, text[]);
drop function public.update_roster(uuid, text, text, smallint[], text[], jsonb, uuid[], integer, text[]);
drop function public.list_rosters(uuid);
drop function public.get_roster_sheet(uuid, date, date);
drop function public.save_roster_sheet(uuid, date, date, jsonb);
drop function public.auto_fill_roster_sheet(uuid, date, date);
drop function public.copy_roster_sheet(uuid, date, date, date);
drop function public.share_roster_sheet(uuid, date, boolean, boolean);
drop function private.check_roster(text, text, smallint[], text[], integer, text[], jsonb, uuid[], uuid);
drop function private.normal_columns(jsonb);
drop function private.sheet_rows(public.rosters, date, date);
drop function private.sheet_period(public.rosters, date, date);
alter table public.rosters
  drop column row_kind, drop column days, drop column row_names, drop column lines,
  drop column line_names, drop column columns;

-- A table in the chat may be bigger than a message of text.
alter table public.messages drop constraint messages_body_check;
alter table public.messages add constraint messages_body_check
  check (char_length(body) <= case when kind = 'CARD' then 60000 else 4000 end);

-- ===========================================================================
-- 4. Tables and their data
-- ===========================================================================
create or replace function public.list_roster_lists(p_group uuid)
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
                    and exists (select 1 from jsonb_each(r.layout -> 'cells') e where e.value ->> 'list' = l.id::text)
                  order by r.name)
      from public.roster_lists l
     where l.group_id = p_group
     order by l.name;
end;
$$;

create or replace function public.delete_roster_list(p_list uuid)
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
     and exists (select 1 from jsonb_each(r.layout -> 'cells') e where e.value ->> 'list' = l.id::text)
   order by r.name limit 1;
  if used is not null then
    raise exception 'this data is used by the table "%"', used using errcode = 'P0001';
  end if;
  delete from public.roster_lists where id = p_list;
  perform private.write_audit(l.group_id, me, 'roster_list.deleted', 'roster_list', p_list,
    jsonb_build_object('name', l.name), null);
end;
$$;

create function public.create_roster(p_group uuid, p_name text, p_layout jsonb, p_pool uuid[] default '{}')
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'MANAGE_TABLES');
  rid uuid;
  u uuid;
begin
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'the name must be 1 to 60 characters' using errcode = '22023';
  end if;
  perform private.check_layout(p_layout, p_group);
  foreach u in array coalesce(p_pool, '{}') loop
    if not exists (select 1 from public.group_members m where m.group_id = p_group and m.user_id = u and m.status = 'ACTIVE') then
      raise exception 'every person must be an active member of the group' using errcode = '22023';
    end if;
  end loop;
  insert into public.rosters (group_id, name, layout, pool, created_by)
  values (p_group, btrim(p_name), p_layout, coalesce(p_pool, '{}'), me)
  returning id into rid;
  perform private.write_audit(p_group, me, 'roster.created', 'roster', rid, null,
    jsonb_build_object('name', btrim(p_name)));
  return rid;
end;
$$;
revoke all on function public.create_roster(uuid, text, jsonb, uuid[]) from public, anon;
grant execute on function public.create_roster(uuid, text, jsonb, uuid[]) to authenticated;

create function public.update_roster(p_roster uuid, p_name text, p_layout jsonb, p_pool uuid[] default '{}')
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
  u uuid;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(ro.group_id, 'MANAGE_TABLES');
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'the name must be 1 to 60 characters' using errcode = '22023';
  end if;
  perform private.check_layout(p_layout, ro.group_id);
  foreach u in array coalesce(p_pool, '{}') loop
    if not exists (select 1 from public.group_members m where m.group_id = ro.group_id and m.user_id = u and m.status = 'ACTIVE') then
      raise exception 'every person must be an active member of the group' using errcode = '22023';
    end if;
  end loop;
  update public.rosters
     set name = btrim(p_name), layout = p_layout, pool = coalesce(p_pool, '{}'), updated_at = now()
   where id = p_roster;
  perform private.write_audit(ro.group_id, me, 'roster.updated', 'roster', p_roster, null,
    jsonb_build_object('name', btrim(p_name)));
end;
$$;
revoke all on function public.update_roster(uuid, text, jsonb, uuid[]) from public, anon;
grant execute on function public.update_roster(uuid, text, jsonb, uuid[]) to authenticated;

create function public.list_rosters(p_group uuid)
returns table (
  id uuid, name text, layout jsonb, pool uuid[], can_edit boolean,
  last_shared_start date, last_shared_end date, sheets integer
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
    select r.id, r.name, r.layout, r.pool, editor, l.period_start, l.period_end,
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

-- ===========================================================================
-- 5. Sheets
-- ===========================================================================
-- The days of a sheet: from its first day (the Monday of that week when the table says so).
create function private.sheet_period(p_layout jsonb, p_start date, out ps date, out pe date)
returns record
language plpgsql
immutable
set search_path = ''
as $$
begin
  if p_start is null then
    raise exception 'choose the first day' using errcode = '22023';
  end if;
  ps := case when coalesce((p_layout -> 'period' ->> 'monday')::boolean, false)
             then private.monday_of(p_start) else p_start end;
  pe := ps + greatest(coalesce((p_layout -> 'period' ->> 'days')::integer, 7), 1) - 1;
end;
$$;
revoke all on function private.sheet_period(jsonb, date) from public, anon, authenticated;

create function public.get_roster_sheet(p_roster uuid, p_start date)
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
  select p.ps, p.pe into v_start, v_end from private.sheet_period(ro.layout, p_start) p;
  select * into s from public.roster_sheets x where x.roster_id = p_roster and x.period_start = v_start;
  if not editor and coalesce(s.status, 'DRAFT') <> 'SHARED' then
    s := null; -- a sheet that is not shared is not shown to members
  end if;
  return jsonb_build_object(
    'roster_id', ro.id, 'name', ro.name, 'layout', ro.layout, 'pool', to_jsonb(ro.pool),
    'period_start', v_start, 'period_end', v_end,
    'status', coalesce(s.status, 'NEW'), 'can_edit', editor,
    'cells', coalesce(s.cells, '{}'::jsonb),
    'names', coalesce((select jsonb_object_agg(p.id::text, p.display_name)
                         from public.group_members m join public.profiles p on p.id = m.user_id
                        where m.group_id = ro.group_id), '{}'::jsonb),
    'lists', coalesce((select jsonb_object_agg(l.id::text, to_jsonb(l.items))
                         from public.roster_lists l
                        where l.group_id = ro.group_id
                          and exists (select 1 from jsonb_each(ro.layout -> 'cells') e
                                       where e.value ->> 'list' = l.id::text)),
                      '{}'::jsonb));
end;
$$;
revoke all on function public.get_roster_sheet(uuid, date) from public, anon;
grant execute on function public.get_roster_sheet(uuid, date) to authenticated;

create function public.save_roster_sheet(p_roster uuid, p_start date, p_cells jsonb)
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
  k text;
  v jsonb;
  cell jsonb;
  u text;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(ro.group_id, 'MANAGE_TABLES');
  select p.ps, p.pe into v_start, v_end from private.sheet_period(ro.layout, p_start) p;
  if p_cells is null or jsonb_typeof(p_cells) <> 'object' then
    raise exception 'the table is not valid' using errcode = '22023';
  end if;
  for k, v in select * from jsonb_each(p_cells) loop
    cell := ro.layout -> 'cells' -> k;
    if cell is null or cell ->> 't' <> 'FILL' or jsonb_typeof(v) <> 'array' then
      raise exception 'the table is not valid' using errcode = '22023';
    end if;
    if jsonb_array_length(v) > (cell ->> 'max')::integer then
      raise exception 'too many in one place' using errcode = '22023';
    end if;
    if (select count(distinct x) from jsonb_array_elements_text(v) x) <> jsonb_array_length(v) then
      raise exception 'the same value is twice in one place' using errcode = '22023';
    end if;
    for u in select * from jsonb_array_elements_text(v) loop
      if cell ->> 'src' = 'LIST' then
        if not exists (select 1 from public.roster_lists l where l.id::text = cell ->> 'list' and u = any (l.items)) then
          raise exception '"%" is not in the data of this place', u using errcode = '22023';
        end if;
      elsif cell ->> 'src' = 'PEOPLE' then
        if not exists (select 1 from public.group_members m
                        where m.group_id = ro.group_id and m.user_id::text = u and m.status = 'ACTIVE') then
          raise exception 'every person must be an active member of the group' using errcode = '22023';
        end if;
      elsif char_length(btrim(u)) not between 1 and 200 then
        raise exception 'a place holds 1 to 200 characters' using errcode = '22023';
      end if;
    end loop;
  end loop;
  insert into public.roster_sheets (roster_id, period_start, period_end, cells, saved_by, saved_at)
  values (p_roster, v_start, v_end, p_cells, me, now())
  on conflict (roster_id, period_start) do update
    set period_end = excluded.period_end, cells = excluded.cells, saved_by = me, saved_at = now();
end;
$$;
revoke all on function public.save_roster_sheet(uuid, date, jsonb) from public, anon;
grant execute on function public.save_roster_sheet(uuid, date, jsonb) to authenticated;

-- A fair, random filling (nothing is saved). The places of data and of people are filled from the top,
-- row by row, each with its "pick" values: what was used least on this sheet and on the four sheets before comes first, ties drawn
-- at random. People are never twice in the same row, nor placed on a day they are away (the day of a
-- row is the date shown on it). Places typed by hand stay empty.
create function public.auto_fill_roster_sheet(p_roster uuid, p_start date)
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
  used jsonb := '{}'::jsonb;
  result jsonb := '{}'::jsonb;
  f record;
  picked text[];
  taken text[];
  u text;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  perform private.require_permission(ro.group_id, 'MANAGE_TABLES');
  select p.ps, p.pe into v_start, v_end from private.sheet_period(ro.layout, p_start) p;
  select timezone into tz from public.groups where id = ro.group_id;
  select coalesce(jsonb_object_agg(x.v, x.n), '{}'::jsonb) into earlier
    from (select v.val as v, count(*) as n
            from (select s.cells from public.roster_sheets s
                   where s.roster_id = p_roster and s.period_start < v_start
                   order by s.period_start desc limit 4) w,
                 jsonb_each(w.cells) e,
                 jsonb_array_elements_text(e.value) as v(val)
           group by v.val) x;
  for f in
    select s.r, s.c, s.cell, d.d as on_date
      from private.layout_spans(ro.layout) s
      left join private.layout_row_dates(ro.layout, v_start) d on d.r = s.r
     where s.cell ->> 't' = 'FILL' and s.cell ->> 'src' in ('LIST', 'PEOPLE')
     order by s.r, s.c
  loop
    if f.cell ->> 'src' = 'LIST' then
      picked := array(
        select x.val from public.roster_lists l, unnest(l.items) as x(val)
         where l.id::text = f.cell ->> 'list'
         order by coalesce((this_sheet ->> x.val)::integer, 0),
                  coalesce((earlier ->> x.val)::integer, 0),
                  random()
         limit coalesce((f.cell ->> 'pick')::integer, 1));
    else
      taken := array(select jsonb_array_elements_text(coalesce(used -> f.r::text, '[]'::jsonb)));
      picked := array(
        select m.user_id::text
          from public.group_members m
         where m.group_id = ro.group_id and m.status = 'ACTIVE'
           and (cardinality(ro.pool) = 0 or m.user_id = any (ro.pool))
           and not (m.user_id::text = any (taken))
           and (f.on_date is null or not private.is_off_on(m.user_id, f.on_date, tz))
         order by coalesce((this_sheet ->> m.user_id::text)::integer, 0),
                  coalesce((earlier ->> m.user_id::text)::integer, 0),
                  random()
         limit coalesce((f.cell ->> 'pick')::integer, 1));
      used := jsonb_set(used, array[f.r::text], to_jsonb(taken || picked));
    end if;
    foreach u in array picked loop
      this_sheet := jsonb_set(this_sheet, array[u], to_jsonb(coalesce((this_sheet ->> u)::integer, 0) + 1));
    end loop;
    result := jsonb_set(result, array[f.r::text || ':' || f.c::text], to_jsonb(picked));
  end loop;
  return result;
end;
$$;
revoke all on function public.auto_fill_roster_sheet(uuid, date) from public, anon;
grant execute on function public.auto_fill_roster_sheet(uuid, date) to authenticated;

-- Reuse a past sheet (nothing is saved): each place gets what it held. Values no longer in the data,
-- and people who left the group or the table or are away that day, are left out.
create function public.copy_roster_sheet(p_roster uuid, p_from date, p_start date)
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
  f record;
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
  select p.ps, p.pe into v_start, v_end from private.sheet_period(ro.layout, p_start) p;
  select timezone into tz from public.groups where id = ro.group_id;
  for f in
    select s.r, s.c, s.cell, d.d as on_date
      from private.layout_spans(ro.layout) s
      left join private.layout_row_dates(ro.layout, v_start) d on d.r = s.r
     where s.cell ->> 't' = 'FILL'
  loop
    kept := array(
      select x.val
        from jsonb_array_elements_text(coalesce(src.cells -> (f.r::text || ':' || f.c::text), '[]'::jsonb))
             with ordinality as x(val, n)
       where case f.cell ->> 'src'
               when 'LIST' then
                 exists (select 1 from public.roster_lists l where l.id::text = f.cell ->> 'list' and x.val = any (l.items))
               when 'PEOPLE' then
                 exists (select 1 from public.group_members m
                          where m.group_id = ro.group_id and m.user_id::text = x.val and m.status = 'ACTIVE')
                 and (cardinality(ro.pool) = 0 or x.val = any (ro.pool::text[]))
                 and (f.on_date is null or not private.is_off_on(x.val::uuid, f.on_date, tz))
               else true
             end
       order by x.n
       limit (f.cell ->> 'max')::integer);
    if cardinality(kept) > 0 then
      result := jsonb_set(result, array[f.r::text || ':' || f.c::text], to_jsonb(kept));
    end if;
  end loop;
  return result;
end;
$$;
revoke all on function public.copy_roster_sheet(uuid, date, date) from public, anon;
grant execute on function public.copy_roster_sheet(uuid, date, date) to authenticated;

-- Share a saved sheet: the table in the group chat as it looks (merged cells, headers, styles), a
-- notification to each person placed (with the days, or the row and column they are in), or both.
create function public.share_roster_sheet(p_roster uuid, p_start date, p_group boolean, p_people boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
  s public.roster_sheets;
  hr integer;
  hc integer;
  texts jsonb;
  styles jsonb;
  doc jsonb;
  conv uuid;
  r record;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(ro.group_id, 'MANAGE_TABLES');
  select * into s from public.roster_sheets x
   where x.roster_id = p_roster and x.period_start = (select p.ps from private.sheet_period(ro.layout, p_start) p);
  if not found then
    raise exception 'save the sheet before sharing it' using errcode = 'P0001';
  end if;
  if not coalesce(p_group, false) and not coalesce(p_people, false) then
    raise exception 'choose the group, the people, or both' using errcode = '22023';
  end if;
  update public.roster_sheets set status = 'SHARED', shared_at = now()
   where roster_id = p_roster and period_start = s.period_start;
  hr := coalesce((ro.layout ->> 'hr')::integer, 0);
  hc := coalesce((ro.layout ->> 'hc')::integer, 0);

  if coalesce(p_group, false) then
    select coalesce(jsonb_object_agg(sp.r::text || ':' || sp.c::text,
                      coalesce(private.cell_text(sp.cell, s.cells -> (sp.r::text || ':' || sp.c::text), s.period_start), ''))
                      filter (where coalesce(private.cell_text(sp.cell, s.cells -> (sp.r::text || ':' || sp.c::text), s.period_start), '') <> ''),
                    '{}'::jsonb),
           coalesce(jsonb_object_agg(sp.r::text || ':' || sp.c::text,
                      jsonb_strip_nulls(jsonb_build_object('b', sp.cell -> 'b', 'bg', sp.cell -> 'bg', 'al', sp.cell -> 'al')))
                      filter (where sp.cell ? 'b' or sp.cell ? 'bg' or sp.cell ? 'al'),
                    '{}'::jsonb)
      into texts, styles
      from private.layout_spans(ro.layout) sp;
    doc := jsonb_build_object(
      'v', 2,
      'title', left(ro.name, 80),
      'subtitle', case when coalesce((ro.layout -> 'period' ->> 'days')::integer, 7) = 1
                       then to_char(s.period_start, 'DD Mon YYYY')
                       else to_char(s.period_start, 'DD Mon') || ' – ' || to_char(s.period_end, 'DD Mon YYYY') end,
      'footer', 'Shared by ' || coalesce((select display_name from public.profiles where id = me), ''),
      'grid', jsonb_build_object(
        'rows', ro.layout -> 'rows', 'cols', ro.layout -> 'cols', 'hr', hr, 'hc', hc,
        'w', coalesce(ro.layout -> 'w', '[]'::jsonb),
        'merges', coalesce(ro.layout -> 'merges', '[]'::jsonb),
        't', texts, 's', styles));
    if char_length(doc::text) > 60000 then
      raise exception 'the table is too big to post in the chat; share it with the people only' using errcode = 'P0001';
    end if;
    conv := private.ensure_group_conversation(ro.group_id);
    insert into public.messages (conversation_id, sender_id, kind, body, created_at)
    values (conv, null, 'CARD', doc::text, clock_timestamp());
    update public.conversations set last_message_at = clock_timestamp() where id = conv;
  end if;

  if coalesce(p_people, false) then
    for r in
      with spans as (select * from private.layout_spans(ro.layout)),
      places as (
        select f.r, f.c, x.uid
          from spans f, jsonb_array_elements_text(coalesce(s.cells -> (f.r::text || ':' || f.c::text), '[]'::jsonb)) as x(uid)
         where f.cell ->> 't' = 'FILL' and f.cell ->> 'src' = 'PEOPLE' and x.uid <> me::text
      ),
      labelled as (
        select p.uid, d.d as on_date,
               nullif(concat_ws(' · ',
                 (select string_agg(nullif(private.cell_text(h.cell, null, s.period_start), ''), ' · ' order by h.c)
                    from spans h where h.c < hc and p.r between h.r and h.r + h.rs - 1),
                 (select string_agg(nullif(private.cell_text(h.cell, null, s.period_start), ''), ' · ' order by h.r)
                    from spans h where h.r < hr and p.c between h.c and h.c + h.cs - 1)), '') as label
          from places p
          left join private.layout_row_dates(ro.layout, s.period_start) d on d.r = p.r
      )
      select l.uid::uuid as uid,
             coalesce(array_agg(distinct l.on_date) filter (where l.on_date is not null), '{}') as dates,
             coalesce(array_agg(distinct l.label) filter (where l.on_date is null and l.label is not null), '{}') as places
        from labelled l
       group by l.uid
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
revoke all on function public.share_roster_sheet(uuid, date, boolean, boolean) from public, anon;
grant execute on function public.share_roster_sheet(uuid, date, boolean, boolean) to authenticated;
