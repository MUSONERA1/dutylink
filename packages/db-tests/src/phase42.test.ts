import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { ALL_PERMISSIONS, firstValue, newGroup, setName } from './helpers';

describe('Phase 42: tables are removed; duties, posts, shifts and tasks schedule the work', () => {
  let db: PGlite;
  let alice: string;
  let gid: string;

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    await setName(db, alice, 'Alice');
    gid = await newGroup(db, alice, 'Station A');
  });

  afterAll(async () => {
    await db.close();
  });

  it('no table, sheet, data list or grant is left in the database', async () => {
    await asAdmin(db);
    const tables = await db.query<{ t: string }>(
      `select table_name as t from information_schema.tables
        where table_schema = 'public'
          and table_name in ('rosters', 'roster_sheets', 'roster_lists', 'member_grants')`,
    );
    expect(tables.rows).toEqual([]);
    const functions = await db.query<{ f: string }>(
      `select n.nspname || '.' || p.proname as f
         from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname in ('public', 'private')
          and (p.proname like '%roster%' or p.proname in (
               'grant_permission', 'list_member_grants', 'check_layout', 'layout_spans',
               'layout_row_dates', 'cell_text', 'layout_from_old', 'cells_from_old',
               'sheet_period', 'monday_of'))`,
    );
    expect(functions.rows).toEqual([]);
  });

  it('the admin holds every responsibility of a role, and nothing more', async () => {
    expect(
      (await firstValue<string[]>(db, alice, 'select public.my_permissions($1)', [gid])).sort(),
    ).toEqual([...ALL_PERMISSIONS].sort());
  });

  it('kinds of request stay', async () => {
    const kinds = await firstValue<number>(
      db,
      alice,
      'select count(*)::int from public.list_request_types($1)',
      [gid],
    );
    expect(kinds).toBeGreaterThanOrEqual(2);
  });
});
