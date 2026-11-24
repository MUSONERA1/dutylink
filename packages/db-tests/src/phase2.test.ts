import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, asAnon, asUser, createTestDb, createUser } from './harness';

type Row = Record<string, unknown>;

async function setName(db: PGlite, id: string, name: string) {
  await asAdmin(db);
  await db.query('update public.profiles set display_name = $2 where id = $1', [id, name]);
}

async function call<T extends Row = Row>(
  db: PGlite,
  as: string,
  sql: string,
  params: unknown[] = [],
) {
  await asUser(db, as);
  return (await db.query<T>(sql, params)).rows;
}

async function firstValue<T>(
  db: PGlite,
  as: string,
  sql: string,
  params: unknown[] = [],
): Promise<T> {
  const rows = await call(db, as, sql, params);
  return Object.values(rows[0])[0] as T;
}

describe('Phase 2: groups, admin, invitations and membership', () => {
  let db: PGlite;
  let alice: string; // group admin in most tests
  let bob: string;
  let carol: string;
  let dave: string;
  let erin: string; // stranger: nobody has her number

  async function newGroup(as: string, name = 'Station A') {
    return firstValue<string>(db, as, 'select public.create_group($1)', [name]);
  }

  /** Invitee must have been found through the inviter's contacts (V-6). */
  async function discover(viewer: string, phone: string) {
    await call(db, viewer, 'select * from public.match_contacts($1::text[])', [[phone]]);
  }

  async function addMember(admin: string, gid: string, member: string, phone: string) {
    await discover(admin, phone);
    await call(db, admin, 'select public.invite_users($1, $2::uuid[])', [gid, [member]]);
    const inv = await call<{ id: string }>(
      db,
      member,
      'select id from public.list_my_invitations()',
    );
    await call(db, member, 'select public.respond_invitation($1, true)', [inv[0].id]);
  }

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    dave = await createUser(db, '250788000004');
    erin = await createUser(db, '250788000005');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [dave, 'Dave'],
      [erin, 'Erin'],
    ]) {
      await setName(db, id, name);
    }
  });

  afterAll(async () => {
    await db.close();
  });

  describe('creating groups', () => {
    it('makes the creator the admin and an active member, with default settings', async () => {
      const gid = await newGroup(alice, '  Station A  ');
      const [g] = await call(db, alice, 'select * from public.groups where id = $1', [gid]);
      expect(g).toMatchObject({
        name: 'Station A',
        admin_user_id: alice,
        timezone: 'Africa/Kigali',
      });
      expect(g.settings).toEqual({
        restHours: 8,
        maxShiftsPerDay: 1,
        maxShiftsPerWeek: 6,
        adminsOnlyChat: false,
      });
      const members = await call(db, alice, 'select * from public.list_group_members($1)', [gid]);
      expect(members).toHaveLength(1);
      expect(members[0]).toMatchObject({ user_id: alice, display_name: 'Alice', is_admin: true });
    });

    it('lets any user create their own group while being a member of another', async () => {
      const aliceGroup = await newGroup(alice, 'Alice group');
      await addMember(alice, aliceGroup, bob, '+250788000002');
      const bobGroup = await newGroup(bob, 'Bob group');
      const mine = await call<{ name: string; is_admin: boolean }>(
        db,
        bob,
        'select * from public.list_my_groups()',
      );
      expect(mine.map((g) => [g.name, g.is_admin]).sort()).toEqual([
        ['Alice group', false],
        ['Bob group', true],
      ]);
      expect(bobGroup).toBeTruthy();
    });

    it('rejects an empty name, a very long name and an unknown timezone', async () => {
      await expect(call(db, alice, 'select public.create_group($1)', ['   '])).rejects.toThrow(
        /1 to 60/,
      );
      await expect(
        call(db, alice, 'select public.create_group($1)', ['x'.repeat(61)]),
      ).rejects.toThrow(/1 to 60/);
      await expect(
        call(db, alice, 'select public.create_group($1, null, $2)', ['G', 'Mars/Olympus']),
      ).rejects.toThrow(/unknown timezone/);
    });

    it('needs a finished profile, and a signed-in user', async () => {
      await asAdmin(db);
      const newbie = await createUser(db, '250788000099');
      await expect(call(db, newbie, 'select public.create_group($1)', ['G'])).rejects.toThrow(
        /finish your profile/,
      );
      await asAnon(db);
      await expect(db.query('select public.create_group($1)', ['G'])).rejects.toThrow(
        /permission denied/,
      );
    });

    it('writes an audit entry that only the admin can read', async () => {
      const gid = await newGroup(alice, 'Audited');
      const audit = await call<{ action: string }>(
        db,
        alice,
        'select action from public.audit_log where group_id = $1',
        [gid],
      );
      expect(audit.map((a) => a.action)).toContain('group.created');
      await addMember(alice, gid, bob, '+250788000002');
      const asMember = await call(db, bob, 'select * from public.audit_log where group_id = $1', [
        gid,
      ]);
      expect(asMember).toHaveLength(0);
    });
  });

  describe('visibility (V-1)', () => {
    let gid: string;
    beforeAll(async () => {
      gid = await newGroup(alice, 'Private group');
      await addMember(alice, gid, bob, '+250788000002');
    });

    it('hides the group, its members and its list from non-members', async () => {
      expect(await call(db, erin, 'select * from public.groups where id = $1', [gid])).toHaveLength(
        0,
      );
      expect(
        await call(db, erin, 'select * from public.group_members where group_id = $1', [gid]),
      ).toHaveLength(0);
      await expect(
        call(db, erin, 'select * from public.list_group_members($1)', [gid]),
      ).rejects.toThrow(/forbidden/);
      const mine = await call(db, erin, 'select * from public.list_my_groups()');
      expect(mine).toHaveLength(0);
    });

    it('shows members to each other, with names but no phone numbers', async () => {
      const rows = await call(db, bob, 'select * from public.list_group_members($1)', [gid]);
      expect(rows.map((r) => r.display_name)).toEqual(['Alice', 'Bob']);
      expect(Object.keys(rows[0]).some((k) => k.includes('phone'))).toBe(false);
    });

    it('does not let anyone write the tables directly', async () => {
      await expect(
        call(db, erin, `insert into public.group_members (group_id, user_id) values ($1, $2)`, [
          gid,
          erin,
        ]),
      ).rejects.toThrow(/permission denied/);
      await expect(
        call(db, alice, `update public.groups set admin_user_id = $2 where id = $1`, [gid, bob]),
      ).rejects.toThrow(/permission denied/);
      await expect(
        call(db, alice, 'delete from public.groups where id = $1', [gid]),
      ).rejects.toThrow(/permission denied/);
    });

    it('does not let app users call the internal helpers', async () => {
      await expect(
        call(db, alice, 'select private.is_member($1, $2)', [gid, alice]),
      ).rejects.toThrow(/permission denied/);
      await expect(call(db, alice, 'select private.expire_invitations()')).rejects.toThrow(
        /permission denied/,
      );
    });
  });

  describe('updating a group', () => {
    let gid: string;
    beforeAll(async () => {
      gid = await newGroup(alice, 'Settings group');
      await addMember(alice, gid, bob, '+250788000002');
    });

    it('lets the admin change details and settings, and audits it', async () => {
      await call(
        db,
        alice,
        `select public.update_group($1, 'Renamed', 'About us', 'Africa/Nairobi', null,
           '{"restHours": 10, "adminsOnlyChat": true, "evil": 1}'::jsonb)`,
        [gid],
      );
      const [g] = await call(db, alice, 'select * from public.groups where id = $1', [gid]);
      expect(g).toMatchObject({
        name: 'Renamed',
        description: 'About us',
        timezone: 'Africa/Nairobi',
      });
      expect(g.settings).toEqual({
        restHours: 10,
        maxShiftsPerDay: 1,
        maxShiftsPerWeek: 6,
        adminsOnlyChat: true,
      });
      const audit = await call<{ action: string }>(
        db,
        alice,
        'select action from public.audit_log where group_id = $1',
        [gid],
      );
      expect(audit.map((a) => a.action)).toContain('group.updated');
    });

    it('rejects invalid settings', async () => {
      await expect(
        call(
          db,
          alice,
          `select public.update_group($1, null, null, null, null, '{"restHours": 99}'::jsonb)`,
          [gid],
        ),
      ).rejects.toThrow(/invalid group settings/);
      await expect(
        call(
          db,
          alice,
          `select public.update_group($1, null, null, null, null, '{"adminsOnlyChat": "yes"}'::jsonb)`,
          [gid],
        ),
      ).rejects.toThrow(/invalid group settings/);
    });

    it('refuses members and outsiders', async () => {
      await expect(
        call(db, bob, `select public.update_group($1, 'Hacked')`, [gid]),
      ).rejects.toThrow(/forbidden/);
      await expect(
        call(db, erin, `select public.update_group($1, 'Hacked')`, [gid]),
      ).rejects.toThrow(/forbidden/);
    });
  });

  describe('invitations', () => {
    let gid: string;
    beforeEach(async () => {
      gid = await newGroup(alice, 'Invite group');
    });

    it('invites a contact, who can accept; a second invitee can decline', async () => {
      await discover(alice, '+250788000002');
      await discover(alice, '+250788000003');
      const sent = await firstValue<number>(
        db,
        alice,
        'select public.invite_users($1, $2::uuid[])',
        [gid, [bob, carol]],
      );
      expect(sent).toBe(2);

      const bobInv = await call<{ id: string; group_name: string }>(
        db,
        bob,
        'select * from public.list_my_invitations()',
      );
      expect(bobInv).toHaveLength(1);
      expect(bobInv[0].group_name).toBe('Invite group');
      await call(db, bob, 'select public.respond_invitation($1, true)', [bobInv[0].id]);

      const carolInv = await call<{ id: string }>(
        db,
        carol,
        'select * from public.list_my_invitations()',
      );
      await call(db, carol, 'select public.respond_invitation($1, false)', [carolInv[0].id]);

      const members = await call(
        db,
        alice,
        'select display_name from public.list_group_members($1)',
        [gid],
      );
      expect(members.map((m) => m.display_name)).toEqual(['Alice', 'Bob']);
      expect(
        await call(db, carol, 'select * from public.groups where id = $1', [gid]),
      ).toHaveLength(0);
      expect(await call(db, carol, 'select * from public.list_my_invitations()')).toHaveLength(0);
    });

    it('notifies the invitee, and the inviter when accepted', async () => {
      await discover(alice, '+250788000002');
      await call(db, alice, 'select public.invite_users($1, $2::uuid[])', [gid, [bob]]);
      const n = await call<{ type: string }>(db, bob, 'select type from public.notifications');
      expect(n.map((x) => x.type)).toContain('group.invitation');
      const inv = await call<{ id: string }>(
        db,
        bob,
        'select id from public.list_my_invitations()',
      );
      await call(db, bob, 'select public.respond_invitation($1, true)', [inv[0].id]);
      const back = await call<{ type: string }>(db, alice, 'select type from public.notifications');
      expect(back.map((x) => x.type)).toContain('group.invitation_accepted');
      await call(db, bob, 'select public.mark_notifications_read()');
      const unread = await call(
        db,
        bob,
        'select * from public.notifications where read_at is null',
      );
      expect(unread).toHaveLength(0);
    });

    it('only invites people found through contacts or already sharing a group (V-6)', async () => {
      const sent = await firstValue<number>(
        db,
        alice,
        'select public.invite_users($1, $2::uuid[])',
        [gid, [erin]],
      );
      expect(sent).toBe(0);
      expect(await call(db, erin, 'select * from public.list_my_invitations()')).toHaveLength(0);
    });

    it('skips yourself, existing members, duplicates and blocked people', async () => {
      await addMember(alice, gid, bob, '+250788000002');
      await discover(alice, '+250788000003');
      await discover(alice, '+250788000004');
      await call(db, dave, 'insert into public.blocks (blocker_id, blocked_id) values ($1, $2)', [
        dave,
        alice,
      ]);
      const sent = await firstValue<number>(
        db,
        alice,
        'select public.invite_users($1, $2::uuid[])',
        [gid, [alice, bob, carol, carol, dave]],
      );
      expect(sent).toBe(1); // only Carol, once
      await call(db, dave, 'delete from public.blocks where blocker_id = $1', [dave]);
    });

    it('refuses plain members and outsiders', async () => {
      await addMember(alice, gid, bob, '+250788000002');
      await expect(
        call(db, bob, 'select public.invite_users($1, $2::uuid[])', [gid, [carol]]),
      ).rejects.toThrow(/forbidden/);
      await expect(
        call(db, erin, 'select public.invite_users($1, $2::uuid[])', [gid, [carol]]),
      ).rejects.toThrow(/forbidden/);
    });

    it('lets only the invited person answer, and only once', async () => {
      await discover(alice, '+250788000002');
      await call(db, alice, 'select public.invite_users($1, $2::uuid[])', [gid, [bob]]);
      const [{ id }] = await call<{ id: string }>(
        db,
        bob,
        'select id from public.list_my_invitations()',
      );
      await expect(
        call(db, carol, 'select public.respond_invitation($1, true)', [id]),
      ).rejects.toThrow(/invitation not found/);
      await call(db, bob, 'select public.respond_invitation($1, true)', [id]);
      await expect(
        call(db, bob, 'select public.respond_invitation($1, true)', [id]),
      ).rejects.toThrow(/invitation not found/);
    });

    it('expires after 14 days: hidden, refused, and marked by the job', async () => {
      await discover(alice, '+250788000002');
      await call(db, alice, 'select public.invite_users($1, $2::uuid[])', [gid, [bob]]);
      await asAdmin(db);
      const created = await db.query<{ days: number }>(
        `select extract(day from expires_at - created_at)::int as days from public.invitations where group_id = $1`,
        [gid],
      );
      expect(created.rows[0].days).toBe(14);
      await db.query(
        `update public.invitations set expires_at = now() - interval '1 minute' where group_id = $1`,
        [gid],
      );

      expect(await call(db, bob, 'select * from public.list_my_invitations()')).toHaveLength(0);
      const [{ id }] = (
        await (async () => {
          await asAdmin(db);
          return db.query<{ id: string }>('select id from public.invitations where group_id = $1', [
            gid,
          ]);
        })()
      ).rows;
      await expect(
        call(db, bob, 'select public.respond_invitation($1, true)', [id]),
      ).rejects.toThrow(/expired/);

      await asAdmin(db);
      await db.query(`update public.invitations set status = 'PENDING' where id = $1`, [id]);
      const n = await db.query<{ expire_invitations: number }>(
        'select private.expire_invitations()',
      );
      expect(n.rows[0].expire_invitations).toBe(1);
      const status = await db.query<{ status: string }>(
        'select status from public.invitations where id = $1',
        [id],
      );
      expect(status.rows[0].status).toBe('EXPIRED');
    });
  });

  describe('invite link and join requests', () => {
    let gid: string;
    beforeEach(async () => {
      gid = await newGroup(alice, 'Link group');
    });

    it('creates a link only for managers; a new link revokes the old one', async () => {
      await addMember(alice, gid, bob, '+250788000002');
      await expect(call(db, bob, 'select public.create_invite_link($1)', [gid])).rejects.toThrow(
        /forbidden/,
      );
      await expect(call(db, erin, 'select public.get_invite_link($1)', [gid])).rejects.toThrow(
        /forbidden/,
      );

      const first = await firstValue<string>(db, alice, 'select public.create_invite_link($1)', [
        gid,
      ]);
      const second = await firstValue<string>(db, alice, 'select public.create_invite_link($1)', [
        gid,
      ]);
      expect(first).not.toBe(second);
      expect(await firstValue<string>(db, alice, 'select public.get_invite_link($1)', [gid])).toBe(
        second,
      );
      await expect(call(db, erin, 'select public.join_via_link($1)', [first])).rejects.toThrow(
        /invalid or expired/,
      );
    });

    it('turns a link into a join request that the admin approves or rejects', async () => {
      const token = await firstValue<string>(db, alice, 'select public.create_invite_link($1)', [
        gid,
      ]);
      const reqId = await firstValue<string>(db, erin, 'select public.join_via_link($1)', [token]);
      expect(await call(db, erin, 'select * from public.groups where id = $1', [gid])).toHaveLength(
        0,
      ); // not in yet

      const again = await firstValue<string>(db, erin, 'select public.join_via_link($1)', [token]);
      expect(again).toBe(reqId); // idempotent

      const pending = await call<{ display_name: string }>(
        db,
        alice,
        'select * from public.list_join_requests($1)',
        [gid],
      );
      expect(pending.map((p) => p.display_name)).toEqual(['Erin']);
      await expect(
        call(db, erin, 'select * from public.list_join_requests($1)', [gid]),
      ).rejects.toThrow(/forbidden/);
      await expect(
        call(db, erin, 'select public.decide_join_request($1, true)', [reqId]),
      ).rejects.toThrow(/forbidden/);

      await call(db, alice, 'select public.decide_join_request($1, true)', [reqId]);
      expect(await call(db, erin, 'select * from public.groups where id = $1', [gid])).toHaveLength(
        1,
      );

      const t2 = await firstValue<string>(db, alice, 'select public.create_invite_link($1)', [gid]);
      const req2 = await firstValue<string>(db, dave, 'select public.join_via_link($1)', [t2]);
      await call(db, alice, 'select public.decide_join_request($1, false)', [req2]);
      expect(await call(db, dave, 'select * from public.groups where id = $1', [gid])).toHaveLength(
        0,
      );
    });

    it('refuses existing members, revoked links and unknown tokens', async () => {
      const token = await firstValue<string>(db, alice, 'select public.create_invite_link($1)', [
        gid,
      ]);
      await expect(call(db, alice, 'select public.join_via_link($1)', [token])).rejects.toThrow(
        /already a member/,
      );
      await call(db, alice, 'select public.revoke_invite_link($1)', [gid]);
      await expect(call(db, erin, 'select public.join_via_link($1)', [token])).rejects.toThrow(
        /invalid or expired/,
      );
      await expect(call(db, erin, 'select public.join_via_link($1)', ['nonsense'])).rejects.toThrow(
        /invalid or expired/,
      );
    });
  });

  describe('removing, leaving and transferring admin', () => {
    let gid: string;
    beforeEach(async () => {
      gid = await newGroup(alice, 'Membership group');
      await addMember(alice, gid, bob, '+250788000002');
      await addMember(alice, gid, carol, '+250788000003');
    });

    it('removes a member, who loses access immediately and is notified', async () => {
      await call(db, alice, 'select public.remove_member($1, $2)', [gid, bob]);
      expect(await call(db, bob, 'select * from public.groups where id = $1', [gid])).toHaveLength(
        0,
      );
      expect(
        await call(db, bob, 'select * from public.group_members where group_id = $1', [gid]),
      ).toHaveLength(0);
      await expect(
        call(db, bob, 'select * from public.list_group_members($1)', [gid]),
      ).rejects.toThrow(/forbidden/);
      const n = await call<{ type: string }>(db, bob, 'select type from public.notifications');
      expect(n.map((x) => x.type)).toContain('group.removed');
    });

    it('lets a removed person be invited again and rejoin', async () => {
      await call(db, alice, 'select public.remove_member($1, $2)', [gid, bob]);
      await discover(alice, '+250788000002');
      await call(db, alice, 'select public.invite_users($1, $2::uuid[])', [gid, [bob]]);
      const inv = await call<{ id: string }>(
        db,
        bob,
        'select id from public.list_my_invitations()',
      );
      await call(db, bob, 'select public.respond_invitation($1, true)', [inv[0].id]);
      expect(await call(db, bob, 'select * from public.groups where id = $1', [gid])).toHaveLength(
        1,
      );
    });

    it('does not let members remove others, or anyone remove the admin', async () => {
      await expect(
        call(db, bob, 'select public.remove_member($1, $2)', [gid, carol]),
      ).rejects.toThrow(/forbidden/);
      await expect(
        call(db, alice, 'select public.remove_member($1, $2)', [gid, alice]),
      ).rejects.toThrow(/cannot be removed/);
      await expect(
        call(db, erin, 'select public.remove_member($1, $2)', [gid, bob]),
      ).rejects.toThrow(/forbidden/);
      await expect(
        call(db, alice, 'select public.remove_member($1, $2)', [gid, erin]),
      ).rejects.toThrow(/member not found/);
    });

    it('lets a member leave, who then has no access', async () => {
      await call(db, carol, 'select public.leave_group($1)', [gid]);
      expect(
        await call(db, carol, 'select * from public.groups where id = $1', [gid]),
      ).toHaveLength(0);
      await expect(call(db, carol, 'select public.leave_group($1)', [gid])).rejects.toThrow(
        /forbidden/,
      );
    });

    it('stops the admin leaving until the role is transferred', async () => {
      await expect(call(db, alice, 'select public.leave_group($1)', [gid])).rejects.toThrow(
        /transfer the admin role/,
      );
      await call(db, alice, 'select public.transfer_admin($1, $2)', [gid, bob]);
      await call(db, alice, 'select public.leave_group($1)', [gid]);
      expect(
        await call(db, alice, 'select * from public.groups where id = $1', [gid]),
      ).toHaveLength(0);

      // Bob is the admin now and can manage the group.
      const [g] = await call(db, bob, 'select admin_user_id from public.groups where id = $1', [
        gid,
      ]);
      expect(g.admin_user_id).toBe(bob);
      await call(db, bob, 'select public.remove_member($1, $2)', [gid, carol]);
    });

    it('limits transfer to the admin and to active members, and audits it', async () => {
      await expect(
        call(db, bob, 'select public.transfer_admin($1, $2)', [gid, carol]),
      ).rejects.toThrow(/forbidden/);
      await expect(
        call(db, alice, 'select public.transfer_admin($1, $2)', [gid, erin]),
      ).rejects.toThrow(/active member/);
      await expect(
        call(db, alice, 'select public.transfer_admin($1, $2)', [gid, alice]),
      ).rejects.toThrow(/already the admin/);
      await call(db, alice, 'select public.transfer_admin($1, $2)', [gid, carol]);
      const audit = await call<{ action: string }>(
        db,
        carol,
        'select action from public.audit_log where group_id = $1',
        [gid],
      );
      expect(audit.map((a) => a.action)).toContain('group.admin_transferred');
    });
  });

  describe('group photo storage', () => {
    let gid: string;
    beforeAll(async () => {
      gid = await newGroup(alice, 'Photo group');
      await addMember(alice, gid, bob, '+250788000002');
    });

    it('lets the admin upload, members read, and nobody else read', async () => {
      await call(
        db,
        alice,
        `insert into storage.objects (bucket_id, name) values ('group-photos', $1)`,
        [`${gid}/photo.jpg`],
      );
      expect(
        await call(db, bob, 'select name from storage.objects where bucket_id = $1', [
          'group-photos',
        ]),
      ).toHaveLength(1);
      expect(
        await call(db, erin, 'select name from storage.objects where bucket_id = $1', [
          'group-photos',
        ]),
      ).toHaveLength(0);
    });

    it('does not let members or outsiders upload, or use odd folder names', async () => {
      await expect(
        call(db, bob, `insert into storage.objects (bucket_id, name) values ('group-photos', $1)`, [
          `${gid}/x.jpg`,
        ]),
      ).rejects.toThrow(/row-level security/);
      await expect(
        call(
          db,
          erin,
          `insert into storage.objects (bucket_id, name) values ('group-photos', $1)`,
          [`${gid}/x.jpg`],
        ),
      ).rejects.toThrow(/row-level security/);
      await expect(
        call(
          db,
          alice,
          `insert into storage.objects (bucket_id, name) values ('group-photos', 'not-a-uuid/x.jpg')`,
        ),
      ).rejects.toThrow(/row-level security/);
    });
  });
});
