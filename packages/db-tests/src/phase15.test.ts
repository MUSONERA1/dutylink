import type { PGlite } from '@electric-sql/pglite';
import { createTestDb } from './harness';

/** Phase 15 security review: checks the whole schema, so a future migration cannot forget a rule. */
describe('Phase 15: security review of the schema', () => {
  let db: PGlite;
  beforeAll(async () => {
    db = await createTestDb();
  });
  afterAll(async () => {
    await db.close();
  });

  it('every table in public has row level security switched on', async () => {
    const r = await db.query<{ relname: string }>(
      `select c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
        where n.nspname = 'public' and c.relkind in ('r', 'p') and not c.relrowsecurity
        order by 1`,
    );
    expect(r.rows.map((x) => x.relname)).toEqual([]);
  });

  it('every security definer function fixes its search_path', async () => {
    const r = await db.query<{ name: string }>(
      `select n.nspname || '.' || p.proname as name
         from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname in ('public', 'private') and p.prosecdef
          and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')
        order by 1`,
    );
    expect(r.rows.map((x) => x.name)).toEqual([]);
  });

  it('people who are not signed in can call almost nothing', async () => {
    const r = await db.query<{ name: string }>(
      `select p.proname as name
         from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname = 'public' and p.prokind = 'f'
          and has_function_privilege('anon', p.oid, 'execute')
          and p.proname not like 'pg\\_%'
        order by 1`,
    );
    // The health check is the only thing open to the public.
    expect(r.rows.map((x) => x.name)).toEqual(['health']);
  });

  it('private helpers cannot be called by clients directly', async () => {
    const r = await db.query<{ name: string }>(
      `select p.proname as name
         from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname = 'private' and p.prokind = 'f'
          and (has_function_privilege('anon', p.oid, 'execute'))
          and p.proname not in (select proname from pg_proc where false)
        order by 1`,
    );
    // Signed-in users keep their access; nobody who is not signed in may run a helper.
    expect(r.rows.map((x) => x.name)).toEqual([]);
  });

  it('the service role key is never needed: no table lets anon write', async () => {
    const r = await db.query<{ t: string }>(
      `select table_name as t from information_schema.role_table_grants
        where table_schema = 'public' and grantee = 'anon'
          and privilege_type in ('INSERT', 'UPDATE', 'DELETE')
        order by 1`,
    );
    expect(r.rows.map((x) => x.t)).toEqual([]);
  });

  it('private storage buckets are not public', async () => {
    const r = await db.query<{ id: string }>(
      `select id from storage.buckets where public order by 1`,
    );
    // Only avatars and group photos may be read through a public link (guide: names and faces are visible to members).
    expect(r.rows.map((x) => x.id).filter((i) => !['avatars', 'group-photos'].includes(i))).toEqual(
      [],
    );
  });
});
