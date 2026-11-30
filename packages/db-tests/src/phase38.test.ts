import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { call, firstValue, isForbidden, setName } from './helpers';

type Preview = {
  group_name: string;
  community_name: string | null;
  admin_name: string;
  member_count: number;
  is_member: boolean;
  pending: boolean;
};

describe('Phase 38: joining with a QR code or link is a request the admin accepts', () => {
  let db: PGlite;
  let zed: string; // community admin
  let ann: string; // admin of a group outside any community
  let lee: string; // leader who manages members, in both groups
  let bob: string; // admin of a community group
  let newcomer: string;
  let other: string;
  let solo: string; // group outside a community
  let station: string; // group of the community
  let phone = 0;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const preview = (as: string, token: string) =>
    one<Preview>(as, 'select public.preview_invite_link($1)', [token]);
  const isMember = async (gid: string, uid: string) => {
    await asAdmin(db);
    return (
      (
        await db.query(
          `select 1 from public.group_members where group_id = $1 and user_id = $2 and status = 'ACTIVE'`,
          [gid, uid],
        )
      ).rows.length > 0
    );
  };
  const told = async (type: string) => {
    await asAdmin(db);
    return (
      await db.query<{ user_id: string }>(
        `select user_id from public.notifications where type = $1 order by user_id`,
        [type],
      )
    ).rows.map((r) => r.user_id);
  };

  async function person(name: string) {
    phone += 1;
    const id = await createUser(db, `25078897${String(phone).padStart(4, '0')}`);
    await setName(db, id, name);
    return id;
  }

  async function group(name: string, admin: string, community: string | null, members: string[]) {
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

  async function memberManager(gid: string, admin: string, who: string) {
    const role = await one<string>(
      admin,
      `select public.create_role($1, 'People', 5, '{MANAGE_MEMBERS}'::text[])`,
      [gid],
    );
    await rows(admin, 'select public.assign_role($1, $2, $3)', [gid, who, role]);
  }

  beforeAll(async () => {
    db = await createTestDb();
    zed = await person('Zed');
    ann = await person('Ann');
    lee = await person('Lee');
    bob = await person('Bob');
    newcomer = await person('Nia');
    other = await person('Omar');
    const community = await one<string>(zed, 'select public.create_community($1, $2)', [
      'Police',
      'x',
    ]);
    solo = await group('Choir', ann, null, [lee]);
    station = await group('Station 1', bob, community, [lee]);
    await memberManager(solo, ann, lee);
    await memberManager(station, bob, lee);
  });

  afterAll(async () => {
    await db.close();
  });

  describe('a group outside a community', () => {
    let token: string;

    it('a leader who manages members makes the link', async () => {
      token = await one<string>(lee, 'select public.create_invite_link($1)', [solo]);
      expect(token).toMatch(/^jl/);
    });

    it('the person sees which group it is before asking', async () => {
      expect(await preview(newcomer, token)).toEqual({
        group_id: solo,
        group_name: 'Choir',
        community_name: null,
        admin_name: 'Ann',
        member_count: 2,
        is_member: false,
        pending: false,
      });
      await expect(preview(newcomer, 'jlnotarealtoken000000')).rejects.toThrow(
        /invalid or expired/,
      );
    });

    it('the link only sends a request, with a note; it is accepted before joining', async () => {
      const req = await one<string>(newcomer, 'select public.join_via_link($1, $2)', [
        token,
        'I sing tenor',
      ]);
      expect(await isMember(solo, newcomer)).toBe(false);
      expect((await preview(newcomer, token)).pending).toBe(true);
      // Asking again keeps one request, with the newest note.
      expect(
        await one<string>(newcomer, 'select public.join_via_link($1, $2)', [
          token,
          'Tenor, since 2019',
        ]),
      ).toBe(req);
      // The admin and the leader who manage members are told.
      expect(await told('group.join_request')).toEqual([ann, lee].sort());
      const list = await rows<{ id: string; note: string; display_name: string }>(
        lee,
        'select * from public.list_join_requests($1)',
        [solo],
      );
      expect(list).toMatchObject([{ id: req, note: 'Tenor, since 2019', display_name: 'Nia' }]);
      await rows(lee, 'select public.decide_join_request($1, true)', [req]);
      expect(await isMember(solo, newcomer)).toBe(true);
      expect((await preview(newcomer, token)).is_member).toBe(true);
    });

    it('a note is short', async () => {
      await expect(
        rows(other, 'select public.join_via_link($1, $2)', [token, 'x'.repeat(301)]),
      ).rejects.toThrow(/too long/);
    });
  });

  describe('a group of a community', () => {
    let token: string;

    it('only the group admin makes, shows or stops the link', async () => {
      for (const sql of [
        'select public.create_invite_link($1)',
        'select public.get_invite_link($1)',
        'select public.revoke_invite_link($1)',
      ]) {
        expect(await isForbidden(() => rows(lee, sql, [station]))).toBe(true);
      }
      // Not the community admin either: the group admin decides who comes in.
      expect(
        await isForbidden(() => rows(zed, 'select public.create_invite_link($1)', [station])),
      ).toBe(true);
      token = await one<string>(bob, 'select public.create_invite_link($1)', [station]);
      expect(await one<string>(bob, 'select public.get_invite_link($1)', [station])).toBe(token);
    });

    it('the request goes to the admin only, who accepts it', async () => {
      expect(await preview(other, token)).toMatchObject({
        group_name: 'Station 1',
        community_name: 'Police',
        admin_name: 'Bob',
      });
      await asAdmin(db);
      await db.query(`delete from public.notifications`);
      const req = await one<string>(other, 'select public.join_via_link($1)', [token]);
      expect(await isMember(station, other)).toBe(false);
      expect(await told('group.join_request')).toEqual([bob]);
      expect(
        await isForbidden(() =>
          rows(lee, 'select * from public.list_join_requests($1)', [station]),
        ),
      ).toBe(true);
      expect(
        await isForbidden(() => rows(lee, 'select public.decide_join_request($1, true)', [req])),
      ).toBe(true);
      // On Home, the request waits for the admin, not for the leader.
      const attention = (as: string) =>
        rows<{ kind: string; group_id: string }>(as, 'select * from public.my_attention()');
      expect(
        (await attention(bob)).some((a) => a.kind === 'join_requests' && a.group_id === station),
      ).toBe(true);
      expect(
        (await attention(lee)).some((a) => a.kind === 'join_requests' && a.group_id === station),
      ).toBe(false);
      await rows(bob, 'select public.decide_join_request($1, true)', [req]);
      expect(await isMember(station, other)).toBe(true);
    });

    it('a stopped link opens nothing', async () => {
      await rows(bob, 'select public.revoke_invite_link($1)', [station]);
      await expect(preview(newcomer, token)).rejects.toThrow(/invalid or expired/);
      await expect(rows(newcomer, 'select public.join_via_link($1)', [token])).rejects.toThrow(
        /invalid or expired/,
      );
    });
  });
});
