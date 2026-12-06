-- Owner request (2026-12-06): a table's data is simply what its cells are filled with. Each table keeps its
-- own list ("data" in its layout: up to 300 different values of 1 to 80 characters), added while filling a
-- cell; a place of the table can hold values of that data (source "DATA"). Data lists of the group (source
-- "LIST") keep working for the tables that use them.

create or replace function private.check_layout(p_layout jsonb, p_group uuid)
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
  -- The table's own data: what its cells are filled with.
  if jsonb_typeof(coalesce(p_layout -> 'data', '[]'::jsonb)) <> 'array'
     or jsonb_array_length(coalesce(p_layout -> 'data', '[]'::jsonb)) > 300
     or exists (select 1 from jsonb_array_elements(coalesce(p_layout -> 'data', '[]'::jsonb)) d
                 where jsonb_typeof(d) <> 'string' or char_length(btrim(d #>> '{}')) not between 1 and 80)
     or (select count(distinct lower(btrim(d))) from jsonb_array_elements_text(coalesce(p_layout -> 'data', '[]'::jsonb)) d)
        <> jsonb_array_length(coalesce(p_layout -> 'data', '[]'::jsonb)) then
    raise exception 'the data of a table is up to 300 different values of 1 to 80 characters' using errcode = '22023';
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
        if coalesce(v ->> 'src', '') not in ('DATA', 'LIST', 'PEOPLE', 'TEXT') then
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

create or replace function public.save_roster_sheet(p_roster uuid, p_start date, p_cells jsonb)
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
      elsif cell ->> 'src' = 'DATA' then
        if not coalesce(ro.layout -> 'data', '[]'::jsonb) ? u then
          raise exception '"%" is not in the data of this table', u using errcode = '22023';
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

create or replace function public.auto_fill_roster_sheet(p_roster uuid, p_start date)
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
     where s.cell ->> 't' = 'FILL' and s.cell ->> 'src' in ('DATA', 'LIST', 'PEOPLE')
     order by s.r, s.c
  loop
    if f.cell ->> 'src' = 'DATA' then
      picked := array(
        select x.val from jsonb_array_elements_text(coalesce(ro.layout -> 'data', '[]'::jsonb)) as x(val)
         order by coalesce((this_sheet ->> x.val)::integer, 0),
                  coalesce((earlier ->> x.val)::integer, 0),
                  random()
         limit coalesce((f.cell ->> 'pick')::integer, 1));
    elsif f.cell ->> 'src' = 'LIST' then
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

create or replace function public.copy_roster_sheet(p_roster uuid, p_from date, p_start date)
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
               when 'DATA' then coalesce(ro.layout -> 'data', '[]'::jsonb) ? x.val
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
