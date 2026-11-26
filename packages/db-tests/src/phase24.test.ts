import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { call, firstValue, isForbidden, setName } from './helpers';

type Tree = Array<{ name: string; posts: Array<{ name: string }> }>;

describe('Phase 24: the community admin edits a duty or task given to the groups', () => {
  let db: PGlite;
  let alice: string;
  let bob: string;
  let carol: string;
  let community: string;
  let g1: string;
  let g2: string;
  let phone = 0;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);

  async function person(name: string) {
    phone += 1;
    const id = await createUser(db, `25078891${String(phone).padStart(4, '0')}`);
    await setName(db, id, name);
    return id;
  }
  async function group(name: string, admin: string) {
    await asAdmin(db);
    const id = (
      await db.query<{ id: string }>(
        `insert into public.groups (name, admin_user_id, community_id) values ($1, $2, $3) returning id`,
        [name, admin, community],
      )
    ).rows[0].id;
    await db.query(`insert into public.group_members (group_id, user_id) values ($1, $2)`, [
      id,
      admin,
    ]);
    return id;
  }
  const make = (names: string[]) =>
    JSON.stringify(
      names.map((n) => ({
        name: n,
        shifts: [{ name: 'Day', start: '06:00', end: '14:00', manpower: 2 }],
      })),
    );
  const tree = (as: string, g: string) => one<Tree>(as, 'select public.get_duty_tree($1)', [g]);

  beforeAll(async () => {
    db = await createTestDb();
    alice = await person('Alice');
    bob = await person('Bob');
    carol = await person('Carol');
    community = await one<string>(alice, 'select public.create_community($1, $2)', ['Police', 'x']);
    g1 = await group('Station 1', bob);
    g2 = await group('Station 2', carol);
  });

  afterAll(async () => {
    await db.close();
  });

  it('editing a duty updates every group copy and the library', async () => {
    const lib = await one<string>(
      alice,
      `select public.create_library_duty($1, 'Security', '#1B3168', $2::jsonb, $3::uuid[])`,
      [community, make(['Gate']), [g1, g2]],
    );
    const n = await one<number>(
      alice,
      `select public.update_library_duty($1, 'Guarding', '#13234D', $2::jsonb)`,
      [lib, make(['Gate', 'Patrol'])],
    );
    expect(n).toBe(2);
    for (const [admin, g] of [
      [bob, g1],
      [carol, g2],
    ] as const) {
      const t = await tree(admin, g);
      expect(t.map((d) => d.name)).toEqual(['Guarding']);
      expect(t[0].posts.map((p) => p.name)).toEqual(['Gate', 'Patrol']);
    }
    const list = await rows<{ title: string }>(
      alice,
      'select * from public.list_community_library($1)',
      [community],
    );
    expect(list.map((l) => l.title)).toContain('Guarding');
  });

  it('a group admin cannot edit the library item', async () => {
    const [{ id }] = await rows<{ id: string }>(
      alice,
      'select * from public.list_community_library($1)',
      [community],
    );
    expect(
      await isForbidden(() =>
        rows(bob, `select public.update_library_duty($1, 'X', '#1B3168', $2::jsonb)`, [
          id,
          make(['A']),
        ]),
      ),
    ).toBe(true);
  });

  it('editing a task updates every group copy', async () => {
    const lib = await one<string>(
      alice,
      `select public.create_library_task($1, 'Report', null, 'ONCE', current_date, null, null, $2::uuid[])`,
      [community, [g1, g2]],
    );
    await rows(
      alice,
      `select public.update_library_task($1, 'Monthly report', 'Hand in', 'ONCE', current_date, null, null)`,
      [lib],
    );
    for (const [admin, g] of [
      [bob, g1],
      [carol, g2],
    ] as const) {
      const list = await rows<{ title: string }>(admin, 'select * from public.list_tasks($1)', [g]);
      expect(list.map((t) => t.title)).toContain('Monthly report');
      expect(list.map((t) => t.title)).not.toContain('Report');
    }
  });
});

describe('Phase 28: taking a duty back from a group', () => {
  let db: PGlite;
  let alice: string;
  let bob: string;
  let carol: string;
  let community: string;
  let g1: string;
  let g2: string;
  let g3: string;
  let phone = 0;
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  async function person(name: string) {
    phone += 1;
    const id = await createUser(db, `25078894${String(phone).padStart(4, '0')}`);
    await setName(db, id, name);
    return id;
  }
  async function group(name: string, admin: string) {
    await asAdmin(db);
    const id = (
      await db.query<{ id: string }>(
        `insert into public.groups (name, admin_user_id, community_id) values ($1, $2, $3) returning id`,
        [name, admin, community],
      )
    ).rows[0].id;
    await db.query(`insert into public.group_members (group_id, user_id) values ($1, $2)`, [
      id,
      admin,
    ]);
    return id;
  }
  const duty = JSON.stringify([
    { name: 'Gate', shifts: [{ name: 'Day', start: '06:00', end: '14:00', manpower: 1 }] },
  ]);
  const names = async (as: string, g: string) =>
    (await one<Array<{ name: string }>>(as, 'select public.get_duty_tree($1)', [g])).map(
      (d) => d.name,
    );

  beforeAll(async () => {
    db = await createTestDb();
    alice = await person('Alice');
    bob = await person('Bob');
    carol = await person('Carol');
    community = await one<string>(alice, 'select public.create_community($1, $2)', ['Police', 'x']);
    g1 = await group('Station 1', bob);
    g2 = await group('Station 2', carol);
    g3 = await group('Station 3', carol);
  });
  afterAll(async () => {
    await db.close();
  });

  it('removes the copy from one group, keeps the others, and it can go to another group', async () => {
    const lib = await one<string>(
      alice,
      `select public.create_library_duty($1, 'Security', '#1B3168', $2::jsonb, $3::uuid[])`,
      [community, duty, [g1, g2]],
    );
    await rows(alice, 'select public.remove_library_duty_group($1, $2)', [lib, g1]);
    expect(await names(bob, g1)).toEqual([]);
    expect(await names(carol, g2)).toEqual(['Security']);
    const [item] = await rows<{ groups: Array<{ name: string }> }>(
      alice,
      'select * from public.list_community_library($1)',
      [community],
    );
    expect(item.groups.map((g) => g.name)).toEqual(['Station 2']);
    await rows(alice, 'select public.publish_library_item($1, $2::uuid[])', [lib, [g3]]);
    expect(await names(carol, g3)).toEqual(['Security']);
  });

  it('only a community admin can take it back, and only from a group that has it', async () => {
    const [{ id }] = await rows<{ id: string }>(
      alice,
      'select * from public.list_community_library($1)',
      [community],
    );
    expect(
      await isForbidden(() =>
        rows(carol, 'select public.remove_library_duty_group($1, $2)', [id, g2]),
      ),
    ).toBe(true);
    await expect(
      rows(alice, 'select public.remove_library_duty_group($1, $2)', [id, g1]),
    ).rejects.toThrow(/does not have this duty/);
  });
});
