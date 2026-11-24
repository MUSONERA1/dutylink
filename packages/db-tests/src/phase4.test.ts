import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, discover, firstValue, setName } from './helpers';

/** SQLSTATE of a failing call (PT404 = not found/404, 42501 = forbidden/403). */
async function failureCode(run: () => Promise<unknown>): Promise<string | undefined> {
  try {
    await run();
    return undefined;
  } catch (e) {
    return (e as { code?: string }).code;
  }
}

describe('Phase 4: communities', () => {
  let db: PGlite;
  let alice: string; // community admin of "Kigali Police"
  let bob: string; // admin of Station A
  let carol: string; // admin of Station B
  let dave: string; // member of Station A
  let erin: string; // outsider
  let frank: string; // admin of a second community
  let gina: string; // admin of a standalone group
  let community: string;
  let stationA: string;
  let stationB: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);

  async function acceptAssignment(user: string) {
    const [a] = await rows<{ id: string }>(
      user,
      'select id from public.list_my_admin_assignments()',
    );
    await rows(user, 'select public.respond_admin_assignment($1, true)', [a.id]);
  }

  beforeAll(async () => {
    db = await createTestDb();
    const people: [string, string][] = [
      ['250788000001', 'Alice'],
      ['250788000002', 'Bob'],
      ['250788000003', 'Carol'],
      ['250788000004', 'Dave'],
      ['250788000005', 'Erin'],
      ['250788000006', 'Frank'],
      ['250788000007', 'Gina'],
    ];
    const ids: string[] = [];
    for (const [phone, name] of people) {
      const id = await createUser(db, phone);
      await setName(db, id, name);
      ids.push(id);
    }
    [alice, bob, carol, dave, erin, frank, gina] = ids;

    // Acceptance 1: A creates the community and two groups with assigned admins B and C.
    community = await firstValue<string>(db, alice, 'select public.create_community($1, $2)', [
      'Kigali Police',
      'Demo organisation',
    ]);
    await discover(db, alice, '+250788000002');
    await discover(db, alice, '+250788000003');
    stationA = await firstValue<string>(
      db,
      alice,
      'select public.create_group_in_community($1, $2, null, $3, $4)',
      [community, 'Station A', 'Africa/Kigali', bob],
    );
    stationB = await firstValue<string>(
      db,
      alice,
      'select public.create_group_in_community($1, $2, null, $3, $4)',
      [community, 'Station B', 'Africa/Kigali', carol],
    );
    await acceptAssignment(bob);
    await acceptAssignment(carol);

    // Dave joins Station A through Bob (the new admin).
    await addMember(db, bob, stationA, dave, '+250788000004');
  });

  afterAll(async () => {
    await db.close();
  });

  describe('acceptance 1: creating a community with groups and assigned admins', () => {
    it('makes the creator a community admin with a creator flag', async () => {
      const admins = await rows<{ display_name: string; is_creator: boolean }>(
        alice,
        'select * from public.list_community_admins($1)',
        [community],
      );
      expect(admins).toEqual([
        expect.objectContaining({ display_name: 'Alice', is_creator: true }),
      ]);
    });

    it('lets B and C see themselves as the admins of their groups', async () => {
      const [b] = await rows(bob, 'select * from public.list_my_groups() where id = $1', [
        stationA,
      ]);
      const [c] = await rows(carol, 'select * from public.list_my_groups() where id = $1', [
        stationB,
      ]);
      expect(b).toMatchObject({
        name: 'Station A',
        is_admin: true,
        community_name: 'Kigali Police',
      });
      expect(c).toMatchObject({
        name: 'Station B',
        is_admin: true,
        community_name: 'Kigali Police',
      });
    });

    it('steps the community admin out of the groups once the assigned admin accepts (V-3)', async () => {
      expect(
        await rows(alice, 'select * from public.groups where id = $1', [stationA]),
      ).toHaveLength(0);
      expect(
        await failureCode(() =>
          rows(alice, 'select * from public.list_group_members($1)', [stationA]),
        ),
      ).toBe('42501');
    });

    it('runs the group as the community admin until the assigned admin accepts', async () => {
      await discover(db, alice, '+250788000004');
      const pendingGroup = await firstValue<string>(
        db,
        alice,
        'select public.create_group_in_community($1, $2, null, $3, $4)',
        [community, 'Pending Station', 'Africa/Kigali', dave],
      );
      const [g] = await rows(alice, 'select admin_user_id from public.groups where id = $1', [
        pendingGroup,
      ]);
      expect(g.admin_user_id).toBe(alice);
      const [mine] = await rows<{ group_name: string; community_name: string }>(
        dave,
        'select * from public.list_my_admin_assignments()',
      );
      expect(mine).toMatchObject({
        group_name: 'Pending Station',
        community_name: 'Kigali Police',
      });
      // Declining leaves it with the community admin.
      await rows(dave, 'select public.respond_admin_assignment($1, false)', [
        (await rows<{ id: string }>(dave, 'select id from public.list_my_admin_assignments()'))[0]
          .id,
      ]);
      const [still] = await rows(alice, 'select admin_user_id from public.groups where id = $1', [
        pendingGroup,
      ]);
      expect(still.admin_user_id).toBe(alice);
    });

    it('only offers an assignment to people the creator could already find', async () => {
      await expect(
        rows(alice, 'select public.create_group_in_community($1, $2, null, $3, $4)', [
          community,
          'Ghost Station',
          'Africa/Kigali',
          erin,
        ]),
      ).rejects.toThrow(/person not found/);
    });

    it('lets only the assigned person answer an assignment', async () => {
      await discover(db, alice, '+250788000004');
      await rows(alice, 'select public.create_group_in_community($1, $2, null, $3, $4)', [
        community,
        'Third Station',
        'Africa/Kigali',
        dave,
      ]);
      const [a] = await rows<{ id: string }>(
        dave,
        'select id from public.list_my_admin_assignments()',
      );
      await expect(
        rows(erin, 'select public.respond_admin_assignment($1, true)', [a.id]),
      ).rejects.toThrow(/assignment not found/);
      await rows(dave, 'select public.respond_admin_assignment($1, false)', [a.id]);
    });
  });

  describe('acceptance 2: members see the directory, not other groups (V-1, V-3)', () => {
    it('shows a Station A member the directory with Station A and Station B people', async () => {
      const dir = await rows<{ display_name: string; group_names: string[] }>(
        dave,
        'select * from public.community_directory($1)',
        [community],
      );
      const byName = Object.fromEntries(dir.map((d) => [d.display_name, d.group_names]));
      expect(byName['Bob']).toEqual(['Station A']);
      expect(byName['Carol']).toEqual(['Station B']);
      expect(byName['Dave']).toEqual(['Station A']);
      expect(Object.keys(byName)).toContain('Alice'); // community admin
    });

    it('never puts phone numbers in the directory', async () => {
      const dir = await rows(dave, 'select * from public.community_directory($1)', [community]);
      expect(Object.keys(dir[0]).some((k) => k.includes('phone'))).toBe(false);
      expect(JSON.stringify(dir)).not.toContain('250788');
    });

    it('lists every group of the community with "member" only for the mine', async () => {
      const groups = await rows<{ name: string; is_member: boolean }>(
        dave,
        'select * from public.list_community_groups($1)',
        [community],
      );
      const mine = Object.fromEntries(groups.map((g) => [g.name, g.is_member]));
      expect(mine['Station A']).toBe(true);
      expect(mine['Station B']).toBe(false);
      expect(groups[0].name).toBe('Station A'); // my groups first
    });

    it('refuses everything inside Station B with 403', async () => {
      const code = (run: () => Promise<unknown>) => failureCode(run);
      expect(
        await code(() => rows(dave, 'select * from public.list_group_members($1)', [stationB])),
      ).toBe('42501');
      expect(await code(() => rows(dave, 'select public.my_permissions($1)', [stationB]))).toBe(
        '42501',
      );
      expect(await code(() => rows(dave, 'select public.create_invite_link($1)', [stationB]))).toBe(
        '42501',
      );
      expect(await code(() => rows(dave, 'select * from public.list_roles($1)', [stationB]))).toBe(
        '42501',
      );
      expect(
        await rows(dave, 'select * from public.groups where id = $1', [stationB]),
      ).toHaveLength(0);
      expect(
        await rows(dave, 'select * from public.group_members where group_id = $1', [stationB]),
      ).toHaveLength(0);
    });

    it('does not let the community admin read group content either (V-3)', async () => {
      expect(
        await failureCode(() => rows(alice, 'select * from public.list_roles($1)', [stationB])),
      ).toBe('42501');
      expect(
        await rows(alice, 'select * from public.roles where group_id = $1', [stationB]),
      ).toHaveLength(0);
    });

    it('searches the directory by name and hides people who blocked each other', async () => {
      const found = await rows<{ display_name: string }>(
        dave,
        'select * from public.community_directory($1, $2)',
        [community, 'car'],
      );
      expect(found.map((f) => f.display_name)).toEqual(['Carol']);

      await rows(carol, 'insert into public.blocks (blocker_id, blocked_id) values ($1, $2)', [
        carol,
        dave,
      ]);
      const names = (
        await rows<{ display_name: string }>(dave, 'select * from public.community_directory($1)', [
          community,
        ])
      ).map((d) => d.display_name);
      expect(names).not.toContain('Carol');
      await rows(carol, 'delete from public.blocks where blocker_id = $1', [carol]);
    });

    it('shows each person their rank in the directory', async () => {
      await rows(bob, 'select public.set_member_details($1, $2, $3, $4::text[])', [
        stationA,
        dave,
        'Sergeant',
        [],
      ]);
      const dir = await rows<{ display_name: string; rank_title: string | null }>(
        carol,
        'select * from public.community_directory($1)',
        [community],
      );
      expect(dir.find((d) => d.display_name === 'Dave')?.rank_title).toBe('Sergeant');
    });
  });

  describe('acceptance 3: outsiders cannot find the community (404)', () => {
    it('answers every community function with "not found"', async () => {
      const calls = [
        'select * from public.get_community($1)',
        'select * from public.list_community_groups($1)',
        'select * from public.community_directory($1)',
        'select * from public.list_community_admins($1)',
        'select public.create_community_code($1)',
        'select public.archive_community($1)',
      ];
      for (const sql of calls) {
        expect({ sql, code: await failureCode(() => rows(erin, sql, [community])) }).toEqual({
          sql,
          code: 'PT404',
        });
      }
    });

    it('shows outsiders no community rows and an empty list', async () => {
      expect(await rows(erin, 'select * from public.communities')).toHaveLength(0);
      expect(await rows(erin, 'select * from public.community_admins')).toHaveLength(0);
      expect(await rows(erin, 'select * from public.list_my_communities()')).toHaveLength(0);
    });

    it('does not reveal a community through its groups either', async () => {
      expect(await rows(erin, 'select * from public.groups')).toHaveLength(0);
      const code = await failureCode(() =>
        rows(erin, 'select public.create_group_in_community($1, $2)', [community, 'Intruder']),
      );
      expect(code).toBe('PT404');
    });

    it('does not let a user outside the community add themselves as an admin', async () => {
      expect(
        await failureCode(() =>
          rows(erin, 'select public.add_community_admin($1, $2)', [community, erin]),
        ),
      ).toBe('PT404');
    });
  });

  describe('who may administer the community', () => {
    it('answers members who are not admins with 403, not 404', async () => {
      for (const sql of [
        'select public.create_community_code($1)',
        'select public.archive_community($1)',
        `select public.update_community($1, 'Renamed')`,
        'select * from public.list_link_requests($1)',
        `select public.create_group_in_community($1, 'Nope')`,
      ]) {
        expect({ sql, code: await failureCode(() => rows(dave, sql, [community])) }).toEqual({
          sql,
          code: '42501',
        });
      }
    });

    it('lets the creator add and remove co-admins, but not remove the creator', async () => {
      await discover(db, alice, '+250788000004');
      await rows(alice, 'select public.add_community_admin($1, $2)', [community, dave]);
      expect(
        await rows(dave, 'select * from public.list_community_admins($1)', [community]),
      ).toHaveLength(2);
      await expect(
        rows(dave, 'select public.remove_community_admin($1, $2)', [community, alice]),
      ).rejects.toThrow(/creator cannot be removed/);
      await rows(alice, 'select public.remove_community_admin($1, $2)', [community, dave]);
      expect(
        await failureCode(() => rows(dave, 'select public.create_community_code($1)', [community])),
      ).toBe('42501');
    });

    it('only adds co-admins the creator could already find', async () => {
      await expect(
        rows(alice, 'select public.add_community_admin($1, $2)', [community, erin]),
      ).rejects.toThrow(/person not found/);
    });

    it('lets a co-admin manage the community', async () => {
      await rows(alice, 'select public.add_community_admin($1, $2)', [community, dave]);
      await rows(dave, `select public.update_community($1, null, 'Updated by co-admin')`, [
        community,
      ]);
      const [c] = await rows(dave, 'select description from public.get_community($1)', [community]);
      expect(c.description).toBe('Updated by co-admin');
      await rows(alice, 'select public.remove_community_admin($1, $2)', [community, dave]);
    });

    it('validates names and settings', async () => {
      await expect(rows(alice, 'select public.create_community($1)', ['  '])).rejects.toThrow(
        /1 to 60/,
      );
      await expect(
        rows(
          alice,
          `select public.update_community($1, null, null, '{"groupAdminsCanAnnounce": "yes"}'::jsonb)`,
          [community],
        ),
      ).rejects.toThrow(/invalid community settings/);
      await rows(
        alice,
        `select public.update_community($1, null, null, '{"groupAdminsCanAnnounce": true, "evil": 1}'::jsonb)`,
        [community],
      );
      const [c] = await rows(alice, 'select settings from public.get_community($1)', [community]);
      expect(c.settings).toEqual({ groupAdminsCanAnnounce: true });
    });
  });

  describe('replacing a group admin', () => {
    it('asks the new admin to accept; the old admin stays a member', async () => {
      await rows(alice, 'select public.set_group_admin($1, $2, $3)', [community, stationB, dave]);
      expect(
        (await rows(carol, 'select admin_user_id from public.groups where id = $1', [stationB]))[0]
          .admin_user_id,
      ).toBe(carol);
      await acceptAssignment(dave);
      expect(
        (await rows(dave, 'select admin_user_id from public.groups where id = $1', [stationB]))[0]
          .admin_user_id,
      ).toBe(dave);
      expect(
        await rows(carol, 'select * from public.groups where id = $1', [stationB]),
      ).toHaveLength(1); // still a member
      // hand it back
      await rows(alice, 'select public.set_group_admin($1, $2, $3)', [community, stationB, carol]);
      await acceptAssignment(carol);
    });

    it('lets the community admin take a group over directly', async () => {
      await rows(alice, 'select public.set_group_admin($1, $2, $3)', [community, stationB, alice]);
      expect(
        (await rows(alice, 'select admin_user_id from public.groups where id = $1', [stationB]))[0]
          .admin_user_id,
      ).toBe(alice);
      await rows(alice, 'select public.set_group_admin($1, $2, $3)', [community, stationB, carol]);
      await acceptAssignment(carol);
      expect(
        (await rows(carol, 'select admin_user_id from public.groups where id = $1', [stationB]))[0]
          .admin_user_id,
      ).toBe(carol);
    });

    it('refuses groups of other communities and people who are already admin', async () => {
      await expect(
        rows(alice, 'select public.set_group_admin($1, $2, $3)', [community, stationB, carol]),
      ).rejects.toThrow(/already the admin/);
      const other = await firstValue<string>(db, gina, 'select public.create_group($1)', [
        'Standalone',
      ]);
      await expect(
        rows(alice, 'select public.set_group_admin($1, $2, $3)', [community, other, carol]),
      ).rejects.toThrow(/group not found in this community/);
    });
  });

  describe('acceptance 4: linking existing groups, one community per group', () => {
    let ginasGroup: string;
    let secondCommunity: string;

    beforeAll(async () => {
      ginasGroup = await firstValue<string>(db, gina, 'select public.create_group($1)', [
        'Gina Group',
      ]);
      secondCommunity = await firstValue<string>(db, frank, 'select public.create_community($1)', [
        'Other Org',
      ]);
    });

    it('brings a standalone group in when its admin asks with the community code and the community admin approves', async () => {
      const code = await firstValue<string>(db, alice, 'select public.create_community_code($1)', [
        community,
      ]);
      expect(
        await firstValue<string>(db, alice, 'select public.get_community_code($1)', [community]),
      ).toBe(code);
      await expect(rows(dave, 'select public.get_community_code($1)', [community])).rejects.toThrow(
        /forbidden/,
      );

      const link = await firstValue<string>(
        db,
        gina,
        'select public.request_to_join_community($1, $2)',
        [ginasGroup, code],
      );
      expect(
        await firstValue<string>(db, gina, 'select public.request_to_join_community($1, $2)', [
          ginasGroup,
          code,
        ]),
      ).toBe(link); // idempotent
      const pending = await rows<{ group_name: string; direction: string }>(
        alice,
        'select * from public.list_link_requests($1)',
        [community],
      );
      expect(pending).toEqual([
        expect.objectContaining({ group_name: 'Gina Group', direction: 'GROUP_REQUEST' }),
      ]);

      // The requesting group admin is not part of the community yet, so the community stays hidden (404).
      await expect(
        rows(gina, 'select public.decide_link_request($1, true)', [link]),
      ).rejects.toThrow(/not found/);
      await rows(alice, 'select public.decide_link_request($1, true)', [link]);
      const [g] = await rows(
        gina,
        'select community_name from public.list_my_groups() where id = $1',
        [ginasGroup],
      );
      expect(g.community_name).toBe('Kigali Police');
    });

    it('rejects a group that is already in a community', async () => {
      const code2 = await firstValue<string>(db, frank, 'select public.create_community_code($1)', [
        secondCommunity,
      ]);
      await expect(
        rows(gina, 'select public.request_to_join_community($1, $2)', [ginasGroup, code2]),
      ).rejects.toThrow(/already belongs to a community/);
    });

    it('only lets a group admin ask, and only with a valid code', async () => {
      const lone = await firstValue<string>(db, erin, 'select public.create_group($1)', [
        'Erin Group',
      ]);
      await expect(
        rows(erin, 'select public.request_to_join_community($1, $2)', [lone, 'jcnonsense']),
      ).rejects.toThrow(/invalid or expired community code/);
      const code = await firstValue<string>(db, alice, 'select public.get_community_code($1)', [
        community,
      ]);
      await expect(
        rows(gina, 'select public.request_to_join_community($1, $2)', [lone, code]),
      ).rejects.toThrow(/forbidden/);
      // revoked codes stop working
      await rows(alice, 'select public.revoke_community_code($1)', [community]);
      await expect(
        rows(erin, 'select public.request_to_join_community($1, $2)', [lone, code]),
      ).rejects.toThrow(/invalid or expired/);
    });

    it('lets a community admin invite a group by its invite-link code, and the group admin accept', async () => {
      const hana = await createUser(db, '250788000008');
      await setName(db, hana, 'Hana');
      const hanasGroup = await firstValue<string>(db, hana, 'select public.create_group($1)', [
        'Hana Group',
      ]);
      const groupCode = await firstValue<string>(db, hana, 'select public.create_invite_link($1)', [
        hanasGroup,
      ]);

      await expect(
        rows(dave, 'select public.invite_group_to_community($1, $2)', [community, groupCode]),
      ).rejects.toThrow(/forbidden/);
      const link = await firstValue<string>(
        db,
        alice,
        'select public.invite_group_to_community($1, $2)',
        [community, groupCode],
      );

      const [invite] = await rows<{ id: string; community_name: string }>(
        hana,
        'select * from public.list_my_community_invites()',
      );
      expect(invite).toMatchObject({ id: link, community_name: 'Kigali Police' });
      await expect(
        rows(erin, 'select public.respond_community_invite($1, true)', [link]),
      ).rejects.toThrow(/forbidden/);

      await rows(hana, 'select public.respond_community_invite($1, true)', [link]);
      const [g] = await rows(
        hana,
        'select community_name from public.list_my_groups() where id = $1',
        [hanasGroup],
      );
      expect(g.community_name).toBe('Kigali Police');
      // a group already in a community cannot be invited elsewhere
      await rows(frank, 'select public.create_community_code($1)', [secondCommunity]);
      await expect(
        rows(frank, 'select public.invite_group_to_community($1, $2)', [
          secondCommunity,
          groupCode,
        ]),
      ).rejects.toThrow(/already belongs to a community/);
    });

    it('can decline an invitation, and groups can leave or be removed', async () => {
      const ivy = await createUser(db, '250788000009');
      await setName(db, ivy, 'Ivy');
      const ivysGroup = await firstValue<string>(db, ivy, 'select public.create_group($1)', [
        'Ivy Group',
      ]);
      const token = await firstValue<string>(db, ivy, 'select public.create_invite_link($1)', [
        ivysGroup,
      ]);
      const link = await firstValue<string>(
        db,
        alice,
        'select public.invite_group_to_community($1, $2)',
        [community, token],
      );
      await rows(ivy, 'select public.respond_community_invite($1, false)', [link]);
      expect(
        (
          await rows(ivy, 'select community_id from public.list_my_groups() where id = $1', [
            ivysGroup,
          ])
        )[0].community_id,
      ).toBeNull();

      // Gina's group leaves; Hana's group is removed by the community admin.
      await expect(rows(dave, 'select public.leave_community($1)', [stationA])).rejects.toThrow(
        /forbidden/,
      );
      await rows(gina, 'select public.leave_community($1)', [
        (
          await rows<{ id: string }>(
            gina,
            'select id from public.list_my_groups() where name = $1',
            ['Gina Group'],
          )
        )[0].id,
      ]);
      const hanaGroup = (
        await rows<{ id: string }>(
          alice,
          'select id from public.list_community_groups($1) where name = $2',
          [community, 'Hana Group'],
        )
      )[0].id;
      await expect(
        rows(dave, 'select public.remove_group_from_community($1, $2)', [community, hanaGroup]),
      ).rejects.toThrow(/forbidden/);
      await rows(alice, 'select public.remove_group_from_community($1, $2)', [
        community,
        hanaGroup,
      ]);
      const names = (
        await rows<{ name: string }>(alice, 'select name from public.list_community_groups($1)', [
          community,
        ])
      ).map((g) => g.name);
      expect(names).not.toContain('Gina Group');
      expect(names).not.toContain('Hana Group');
      expect(names).toEqual(expect.arrayContaining(['Station A', 'Station B']));
    });
  });

  describe('inviting from the community directory (V-6)', () => {
    it('lets a group admin invite someone from another group of the community without having their number', async () => {
      const sent = await firstValue<number>(db, bob, 'select public.invite_users($1, $2::uuid[])', [
        stationA,
        [carol],
      ]);
      expect(sent).toBe(1);
      const [inv] = await rows<{ id: string }>(carol, 'select * from public.list_my_invitations()');
      await rows(carol, 'select public.respond_invitation($1, false)', [inv.id]);
    });

    it('still refuses strangers outside the community', async () => {
      expect(
        await firstValue<number>(db, bob, 'select public.invite_users($1, $2::uuid[])', [
          stationA,
          [erin],
        ]),
      ).toBe(0);
    });
  });

  describe('archiving and auditing', () => {
    it('writes community audit entries that only community admins can read', async () => {
      const actions = (
        await rows<{ action: string }>(
          alice,
          'select action from public.audit_log where community_id = $1',
          [community],
        )
      ).map((a) => a.action);
      for (const a of [
        'community.created',
        'community.group_created',
        'community.group_admin_accepted',
        'community.updated',
      ]) {
        expect(actions).toContain(a);
      }
      expect(
        await rows(dave, 'select * from public.audit_log where community_id = $1', [community]),
      ).toHaveLength(0);
      expect(
        await rows(erin, 'select * from public.audit_log where community_id = $1', [community]),
      ).toHaveLength(0);
    });

    it('archives a community: still readable, but no more changes', async () => {
      const side = await firstValue<string>(db, frank, 'select public.create_community($1)', [
        'Temporary Org',
      ]);
      await rows(frank, 'select public.archive_community($1)', [side]);
      const [c] = await rows(frank, 'select archived from public.get_community($1)', [side]);
      expect(c.archived).toBe(true);
      await expect(
        rows(frank, `select public.create_group_in_community($1, 'More')`, [side]),
      ).rejects.toThrow(/archived/);
      await expect(rows(frank, 'select public.create_community_code($1)', [side])).rejects.toThrow(
        /archived/,
      );
    });

    it('does not let anyone write the community tables directly', async () => {
      await expect(
        rows(alice, `insert into public.communities (name, created_by) values ('x', $1)`, [alice]),
      ).rejects.toThrow(/permission denied/);
      await expect(rows(alice, 'update public.groups set community_id = null')).rejects.toThrow(
        /permission denied/,
      );
      await expect(rows(alice, 'select * from public.community_join_codes')).rejects.toThrow(
        /permission denied/,
      );
    });

    it('counts groups and members of each community', async () => {
      const [c] = await rows<{ group_count: number; member_count: number }>(
        alice,
        'select * from public.get_community($1)',
        [community],
      );
      expect(Number(c.group_count)).toBeGreaterThanOrEqual(2);
      expect(Number(c.member_count)).toBeGreaterThanOrEqual(3);
      const mine = await rows<{ name: string }>(dave, 'select * from public.list_my_communities()');
      expect(mine.map((m) => m.name)).toEqual(['Kigali Police']);
      await asAdmin(db);
    });
  });
});
