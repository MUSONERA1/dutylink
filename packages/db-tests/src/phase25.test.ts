import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { call, firstValue, isForbidden, setName } from './helpers';

describe('Phase 25: announcements from the community admin to group admins and on to members', () => {
  let db: PGlite;
  let alice: string; // super admin
  let bob: string; // admin of G1
  let carol: string; // admin of G2
  let mia: string; // member of G1
  let max: string; // member of G2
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
    const id = await createUser(db, `25078892${String(phone).padStart(4, '0')}`);
    await setName(db, id, name);
    return id;
  }
  async function group(name: string, admin: string, members: string[]) {
    await asAdmin(db);
    const id = (
      await db.query<{ id: string }>(
        `insert into public.groups (name, admin_user_id, community_id) values ($1, $2, $3) returning id`,
        [name, admin, community],
      )
    ).rows[0].id;
    for (const u of [admin, ...members]) {
      await db.query(`insert into public.group_members (group_id, user_id) values ($1, $2)`, [
        id,
        u,
      ]);
    }
    return id;
  }
  const notes = async (user: string, type: string) => {
    await asAdmin(db);
    return (
      await db.query(`select 1 from public.notifications where user_id = $1 and type = $2`, [
        user,
        type,
      ])
    ).rows.length;
  };

  beforeAll(async () => {
    db = await createTestDb();
    alice = await person('Alice');
    bob = await person('Bob');
    carol = await person('Carol');
    mia = await person('Mia');
    max = await person('Max');
    community = await one<string>(alice, 'select public.create_community($1, $2)', ['Police', 'x']);
    g1 = await group('Station 1', bob, [mia]);
    g2 = await group('Station 2', carol, [max]);
  });

  afterAll(async () => {
    await db.close();
  });

  let ann: string;

  it('the super admin sends to the admins of chosen groups; they are told', async () => {
    ann = await one<string>(
      alice,
      `select public.send_community_announcement($1, 'Parade', 'Friday 8:00', $2::uuid[])`,
      [community, [g1]],
    );
    expect(await notes(bob, 'announcement_received')).toBe(1);
    expect(await notes(carol, 'announcement_received')).toBe(0);
    expect(await notes(mia, 'announcement_received')).toBe(0);
  });

  it('only the targeted group admin sees it, with only their own groups', async () => {
    const mine = await rows<{ title: string; groups: Array<{ name: string; forwarded: boolean }> }>(
      bob,
      'select * from public.list_community_announcements($1)',
      [community],
    );
    expect(mine.map((a) => a.title)).toEqual(['Parade']);
    expect(mine[0].groups).toEqual([
      expect.objectContaining({ name: 'Station 1', forwarded: false }),
    ]);
    expect(
      await rows(carol, 'select * from public.list_community_announcements($1)', [community]),
    ).toEqual([]);
    expect(
      await rows(mia, 'select * from public.list_community_announcements($1)', [community]),
    ).toEqual([]);
    expect(
      (await rows(alice, 'select * from public.list_community_announcements($1)', [community]))
        .length,
    ).toBe(1);
  });

  it('only a community admin can send, and only to groups of the community', async () => {
    expect(
      await isForbidden(() =>
        rows(bob, `select public.send_community_announcement($1, 'x', 'y', $2::uuid[])`, [
          community,
          [g1],
        ]),
      ),
    ).toBe(true);
    await expect(
      rows(alice, `select public.send_community_announcement($1, 'x', 'y', $2::uuid[])`, [
        community,
        [],
      ]),
    ).rejects.toThrow(/at least one group/);
  });

  it('the group admin forwards it to their members, once; members see it in the group area', async () => {
    expect(await rows(mia, 'select * from public.list_group_announcements($1)', [g1])).toEqual([]);
    await rows(bob, `select public.forward_announcement($1, $2, 'Be there')`, [ann, g1]);
    await rows(bob, `select public.forward_announcement($1, $2, 'again')`, [ann, g1]);
    const list = await rows<{ title: string; body: string; from_community: boolean }>(
      mia,
      'select * from public.list_group_announcements($1)',
      [g1],
    );
    expect(list).toHaveLength(1);
    expect(list[0].body).toBe('Be there\n\nFriday 8:00');
    expect(list[0].from_community).toBe(true);
    expect(await notes(mia, 'group_announcement')).toBe(1);
    const chat = await rows<{ kind: string; body: string }>(
      mia,
      `select m.kind, m.body from public.messages m
         join public.conversations c on c.id = m.conversation_id
        where c.type = 'GROUP' and c.group_id = $1 and m.kind = 'SYSTEM'`,
      [g1],
    );
    expect(chat.filter((m) => m.body.includes('Parade'))).toHaveLength(1);
    const mineNow = await rows<{ groups: Array<{ forwarded: boolean }> }>(
      bob,
      'select * from public.list_community_announcements($1)',
      [community],
    );
    expect(mineNow[0].groups[0].forwarded).toBe(true);
  });

  it('a group admin cannot forward what was not sent to their group, nor read other groups', async () => {
    expect(
      await isForbidden(() => rows(carol, `select public.forward_announcement($1, $2)`, [ann, g2])),
    ).toBe(true);
    expect(
      await isForbidden(() => rows(mia, `select public.forward_announcement($1, $2)`, [ann, g1])),
    ).toBe(true);
    expect(
      await isForbidden(() => rows(max, 'select * from public.list_group_announcements($1)', [g1])),
    ).toBe(true);
  });

  it('a group admin writes a new announcement for their own group only', async () => {
    await rows(carol, `select public.send_group_announcement($1, 'Kit check', 'Bring boots')`, [
      g2,
    ]);
    expect(
      (await rows(max, 'select * from public.list_group_announcements($1)', [g2])).length,
    ).toBe(1);
    expect(await rows(mia, 'select * from public.list_group_announcements($1)', [g1])).toHaveLength(
      1,
    );
    expect(
      await isForbidden(() =>
        rows(max, `select public.send_group_announcement($1, 'a', 'b')`, [g2]),
      ),
    ).toBe(true);
    expect(
      await isForbidden(() =>
        rows(carol, `select public.send_group_announcement($1, 'a', 'b')`, [g1]),
      ),
    ).toBe(true);
  });
});
