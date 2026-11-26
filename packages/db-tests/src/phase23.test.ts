import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { call, firstValue, isForbidden, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

type Tree = Array<{
  name: string;
  posts: Array<{ name: string; shifts: Array<{ name: string; manpower: number }> }>;
}>;

describe('Phase 23: the community library and stakeholders of a joint schedule', () => {
  let db: PGlite;
  let alice: string; // super admin of the community
  let bob: string; // admin of G1
  let carol: string; // admin of G2
  let dave: string; // admin of G3
  let erin: string; // admin of a group outside the community
  let community: string;
  let g1: string;
  let g2: string;
  let g3: string;
  let outside: string;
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
    const id = await createUser(db, `25078890${String(phone).padStart(4, '0')}`);
    await setName(db, id, name);
    return id;
  }
  async function group(name: string, admin: string, cid: string | null) {
    await asAdmin(db);
    const id = (
      await db.query<{ id: string }>(
        `insert into public.groups (name, admin_user_id, community_id) values ($1, $2, $3) returning id`,
        [name, admin, cid],
      )
    ).rows[0].id;
    await db.query(`insert into public.group_members (group_id, user_id) values ($1, $2)`, [
      id,
      admin,
    ]);
    return id;
  }

  const posts = JSON.stringify([
    {
      name: 'Main Gate',
      shifts: [
        { name: 'Day', start: '06:00', end: '14:00', manpower: 2 },
        { name: 'Night', start: '22:00', end: '06:00', manpower: 1 },
      ],
    },
    { name: 'Patrol', shifts: [{ name: 'Round', start: '08:00', end: '12:00', manpower: 3 }] },
  ]);
  const tree = (as: string, g: string) => one<Tree>(as, 'select public.get_duty_tree($1)', [g]);

  beforeAll(async () => {
    db = await createTestDb();
    alice = await person('Alice');
    bob = await person('Bob');
    carol = await person('Carol');
    dave = await person('Dave');
    erin = await person('Erin');
    community = await one<string>(alice, 'select public.create_community($1, $2)', [
      'Kigali Police',
      'x',
    ]);
    g1 = await group('Station 1', bob, community);
    g2 = await group('Station 2', carol, community);
    g3 = await group('Station 3', dave, community);
    outside = await group('Elsewhere', erin, null);
  });

  afterAll(async () => {
    await db.close();
  });

  it('the super admin creates a duty with posts and gives it to chosen groups', async () => {
    const lib = await one<string>(
      alice,
      `select public.create_library_duty($1, 'Security', '#1B3168', $2::jsonb, $3::uuid[])`,
      [community, posts, [g1, g2]],
    );
    expect(lib).toBeTruthy();
    for (const [admin, g] of [
      [bob, g1],
      [carol, g2],
    ] as const) {
      const t = await tree(admin, g);
      expect(t.map((d) => d.name)).toEqual(['Security']);
      expect(t[0].posts.map((p) => p.name)).toEqual(['Main Gate', 'Patrol']);
      expect(t[0].posts[0].shifts.map((s) => `${s.name}:${s.manpower}`)).toEqual([
        'Day:2',
        'Night:1',
      ]);
    }
    // A group that was not chosen has nothing; neither has a group outside the community.
    expect(await tree(dave, g3)).toEqual([]);
    expect(await tree(erin, outside)).toEqual([]);
  });

  it('each group owns its copy: changing it in one group changes nothing in another', async () => {
    const t1 = await tree(bob, g1);
    await rows(bob, 'select public.set_post_enabled($1, false)', [
      (t1[0].posts[1] as unknown as { id: string }).id,
    ]);
    const t2 = await tree(carol, g2);
    expect((t2[0].posts[1] as unknown as { enabled: boolean }).enabled).toBe(true);
    // but a duty from the community is not restructured by the group admin (phase 29)
    await expect(
      rows(bob, `select public.create_post($1, 'Extra post')`, [
        (t1[0] as unknown as { id: string }).id,
      ]),
    ).rejects.toThrow(/comes from the community/);
    expect((await tree(bob, g1))[0].posts).toHaveLength(2);
    expect((await tree(carol, g2))[0].posts).toHaveLength(2);
  });

  it('only a community admin can do it, and only for groups of the community', async () => {
    expect(
      await isForbidden(() =>
        rows(
          bob,
          `select public.create_library_duty($1, 'Mine', '#1B3168', $2::jsonb, $3::uuid[])`,
          [community, posts, [g1]],
        ),
      ),
    ).toBe(true);
    await expect(
      rows(
        alice,
        `select public.create_library_duty($1, 'Other', '#1B3168', $2::jsonb, $3::uuid[])`,
        [community, posts, [outside]],
      ),
    ).rejects.toThrow(/belong to this community/);
  });

  it('the library lists what was made and which groups got it; more groups can follow', async () => {
    const list = await rows<{ id: string; title: string; groups: Array<{ name: string }> }>(
      alice,
      'select * from public.list_community_library($1)',
      [community],
    );
    const item = list.find((l) => l.title === 'Security')!;
    expect(item.groups.map((g) => g.name)).toEqual(['Station 1', 'Station 2']);
    await rows(alice, 'select public.publish_library_item($1, $2::uuid[])', [item.id, [g3]]);
    expect((await tree(dave, g3)).map((d) => d.name)).toEqual(['Security']);
    // Giving it again changes nothing.
    await rows(alice, 'select public.publish_library_item($1, $2::uuid[])', [item.id, [g3, g1]]);
    expect((await tree(bob, g1)).map((d) => d.name)).toEqual(['Security']);
    expect(
      await isForbidden(() =>
        rows(bob, 'select * from public.list_community_library($1)', [community]),
      ),
    ).toBe(true);
  });

  it('a group that already has a duty of that name refuses a second one with a clear message', async () => {
    await expect(
      rows(
        alice,
        `select public.create_library_duty($1, 'Security', '#1B3168', $2::jsonb, $3::uuid[])`,
        [community, posts, [g1]],
      ),
    ).rejects.toThrow(/already has a duty called/);
  });

  it('a task from the community lands in the chosen groups, without people', async () => {
    await one<string>(
      alice,
      `select public.create_library_task($1, 'Weekly report', 'Hand it in', 'ROUTINE', $2::date, null, 'FREQ=WEEKLY;BYDAY=MO', $3::uuid[])`,
      [community, day(0), [g1, g2]],
    );
    for (const [admin, g, n] of [
      [bob, g1, 1],
      [carol, g2, 1],
      [dave, g3, 0],
    ] as const) {
      const list = await rows<{ title: string }>(admin, 'select * from public.list_tasks($1)', [g]);
      expect(list.filter((t) => t.title === 'Weekly report')).toHaveLength(n);
    }
  });

  it('the host picks stakeholders for a joint schedule; each can see it, a stranger cannot', async () => {
    const t1 = await tree(bob, g1);
    const s = await one<string>(
      bob,
      `select public.create_schedule($1, 'Joint week', $2::uuid[], 'WEEKLY', $3::date)`,
      [g1, [(t1[0] as unknown as { id: string }).id], day(1)],
    );
    await rows(bob, 'select public.enable_joint($1)', [s]);
    await rows(alice, 'select 1'); // the super admin is not a stakeholder
    expect(
      await one<number>(bob, 'select public.add_joint_stakeholders($1, $2::uuid[])', [s, [g2]]),
    ).toBe(1);
    // Station 2 sees the joint schedule in its list and its board.
    const seen = await rows<{ name: string }>(carol, 'select * from public.list_schedules($1)', [
      g2,
    ]);
    expect(seen.map((r) => r.name)).toContain('Joint week');
    expect(
      (await one<{ slots: unknown[] }>(carol, 'select public.get_schedule($1)', [s])).slots.length,
    ).toBeGreaterThan(0);
    // Station 3 was not chosen.
    expect(await isForbidden(() => rows(dave, 'select public.get_schedule($1)', [s]))).toBe(true);
    // Only groups of the same community may be chosen.
    await expect(
      rows(bob, 'select public.add_joint_stakeholders($1, $2::uuid[])', [s, [outside]]),
    ).rejects.toThrow(/same community/);
    // Only the host group's scheduler chooses.
    expect(
      await isForbidden(() =>
        rows(carol, 'select public.add_joint_stakeholders($1, $2::uuid[])', [s, [g3]]),
      ),
    ).toBe(true);
    // A stakeholder that placed nobody can be taken off again.
    await rows(bob, 'select public.remove_joint_stakeholder($1, $2)', [s, g2]);
    expect(await isForbidden(() => rows(carol, 'select public.get_schedule($1)', [s]))).toBe(true);
  });
});
