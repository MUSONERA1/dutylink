import type { PGlite } from '@electric-sql/pglite';
import { asAnon, createTestDb, createUser } from './harness';
import {
  ADMIN_PERMISSIONS,
  ALL_PERMISSIONS,
  addMember,
  call,
  firstValue,
  isForbidden,
  newGroup,
  setName,
} from './helpers';

describe('Phase 3: leader roles, responsibilities and ranks', () => {
  let db: PGlite;
  let alice: string; // group admin
  let bob: string; // leader
  let carol: string; // plain member
  let dave: string; // plain member, target of actions
  let erin: string; // outsider
  let gid: string;
  let seq = 0;

  const uniq = (prefix: string) => `${prefix} ${++seq}`;

  async function makeRole(perms: string[], name = uniq('Role'), rank = 5) {
    return firstValue<string>(db, alice, 'select public.create_role($1, $2, $3, $4::text[])', [
      gid,
      name,
      rank,
      perms,
    ]);
  }
  async function give(user: string, role: string | null) {
    await call(db, alice, 'select public.assign_role($1, $2, $3)', [gid, user, role]);
  }
  const perms = async (user: string) =>
    (await firstValue<string[]>(db, user, 'select public.my_permissions($1)', [gid])).sort();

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
    gid = await newGroup(db, alice, 'Station A');
    await addMember(db, alice, gid, bob, '+250788000002');
    await addMember(db, alice, gid, carol, '+250788000003');
    await addMember(db, alice, gid, dave, '+250788000004');
  });

  afterAll(async () => {
    await db.close();
  });

  describe('permissions of each kind of person', () => {
    it('gives the admin every permission and plain members none', async () => {
      expect(await perms(alice)).toEqual([...ADMIN_PERMISSIONS].sort());
      expect(await perms(carol)).toEqual([]);
    });

    it('refuses outsiders', async () => {
      await expect(call(db, erin, 'select public.my_permissions($1)', [gid])).rejects.toThrow(
        /forbidden/,
      );
    });

    it('gives a leader exactly the permissions of their role, immediately', async () => {
      const role = await makeRole(['HANDLE_REQUESTS', 'VIEW_STATS']);
      await give(bob, role);
      expect(await perms(bob)).toEqual(['HANDLE_REQUESTS', 'VIEW_STATS']);

      await call(db, alice, 'select public.update_role($1, $2, 3, $3::text[])', [
        role,
        'Welfare',
        ['HANDLE_REQUESTS'],
      ]);
      expect(await perms(bob)).toEqual(['HANDLE_REQUESTS']);

      await give(bob, null);
      expect(await perms(bob)).toEqual([]);
    });

    it("takes a leader's permissions away when the role is deleted", async () => {
      const role = await makeRole(['SCHEDULE']);
      await give(bob, role);
      await call(db, alice, 'select public.delete_role($1)', [role]);
      expect(await perms(bob)).toEqual([]);
      const [m] = await call(
        db,
        alice,
        'select role_id from public.group_members where user_id = $1 and group_id = $2',
        [bob, gid],
      );
      expect(m.role_id).toBeNull();
    });

    it("takes a leader's permissions away when they are removed from the group", async () => {
      const frank = await createUser(db, '250788000006');
      await setName(db, frank, 'Frank');
      await addMember(db, alice, gid, frank, '+250788000006');
      await give(frank, await makeRole(['MANAGE_MEMBERS']));
      await call(db, alice, 'select public.remove_member($1, $2)', [gid, frank]);
      await expect(call(db, frank, 'select public.my_permissions($1)', [gid])).rejects.toThrow(
        /forbidden/,
      );
      await expect(call(db, frank, 'select public.create_invite_link($1)', [gid])).rejects.toThrow(
        /forbidden/,
      );
    });
  });

  describe('permission matrix: every guarded action against every permission', () => {
    // Each action names the one permission that unlocks it. Anything else must be forbidden.
    const actions: {
      name: string;
      needs: string | 'ADMIN';
      run: (as: string) => Promise<unknown>;
    }[] = [
      {
        name: 'invite_users',
        needs: 'MANAGE_MEMBERS',
        run: (as) => call(db, as, 'select public.invite_users($1, $2::uuid[])', [gid, [erin]]),
      },
      {
        name: 'create_invite_link',
        needs: 'MANAGE_MEMBERS',
        run: (as) => call(db, as, 'select public.create_invite_link($1)', [gid]),
      },
      {
        name: 'get_invite_link',
        needs: 'MANAGE_MEMBERS',
        run: (as) => call(db, as, 'select public.get_invite_link($1)', [gid]),
      },
      {
        name: 'revoke_invite_link',
        needs: 'MANAGE_MEMBERS',
        run: (as) => call(db, as, 'select public.revoke_invite_link($1)', [gid]),
      },
      {
        name: 'list_join_requests',
        needs: 'MANAGE_MEMBERS',
        run: (as) => call(db, as, 'select * from public.list_join_requests($1)', [gid]),
      },
      {
        name: 'remove_member',
        needs: 'MANAGE_MEMBERS',
        run: (as) => call(db, as, 'select public.remove_member($1, $2)', [gid, erin]),
      },
      {
        name: 'set_member_details',
        needs: 'MANAGE_MEMBERS',
        run: (as) =>
          call(db, as, 'select public.set_member_details($1, $2, $3, $4::text[])', [
            gid,
            dave,
            'Corporal',
            ['Driver'],
          ]),
      },
      {
        name: 'create_role',
        needs: 'MANAGE_ROLES',
        run: (as) =>
          call(db, as, 'select public.create_role($1, $2, 9, $3::text[])', [
            gid,
            uniq('Matrix'),
            [],
          ]),
      },
      {
        name: 'assign_role',
        needs: 'MANAGE_ROLES',
        run: (as) => call(db, as, 'select public.assign_role($1, $2, null)', [gid, dave]),
      },
      {
        name: 'update_group',
        needs: 'MANAGE_GROUP_SETTINGS',
        run: (as) => call(db, as, 'select public.update_group($1, $2)', [gid, 'Station A']),
      },
      {
        name: 'transfer_admin',
        needs: 'ADMIN',
        run: (as) => call(db, as, 'select public.transfer_admin($1, $2)', [gid, erin]),
      },
    ];

    for (const permission of ALL_PERMISSIONS) {
      it(`a leader with only ${permission} can do exactly what it allows`, async () => {
        await give(bob, await makeRole([permission]));
        for (const action of actions) {
          const forbidden = await isForbidden(() => action.run(bob));
          expect({ action: action.name, forbidden }).toEqual({
            action: action.name,
            forbidden: action.needs !== permission,
          });
        }
        await give(bob, null);
      });
    }

    it('forbids a plain member and an outsider everything', async () => {
      for (const who of [carol, erin]) {
        for (const action of actions) {
          expect({
            action: action.name,
            forbidden: await isForbidden(() => action.run(who)),
          }).toEqual({
            action: action.name,
            forbidden: true,
          });
        }
      }
    });

    it('lets the admin do everything', async () => {
      for (const action of actions) {
        expect({
          action: action.name,
          forbidden: await isForbidden(() => action.run(alice)),
        }).toEqual({
          action: action.name,
          forbidden: false,
        });
      }
    });

    it('forbids signed-out users', async () => {
      await asAnon(db);
      await expect(
        db.query('select public.create_role($1, $2, 1, $3::text[])', [gid, 'X', []]),
      ).rejects.toThrow(/permission denied/);
      await expect(db.query('select public.my_permissions($1)', [gid])).rejects.toThrow(
        /permission denied/,
      );
    });
  });

  describe('managing roles', () => {
    it('lists roles ordered by rank for any member, and hides them from outsiders', async () => {
      const g = await newGroup(db, alice, 'Roles group');
      await addMember(db, alice, g, bob, '+250788000002');
      for (const [name, rank] of [
        ['Leader 2', 2],
        ['Leader 1', 1],
        ['Leader 3', 3],
      ] as const) {
        await call(db, alice, 'select public.create_role($1, $2, $3, $4::text[])', [
          g,
          name,
          rank,
          ['VIEW_STATS'],
        ]);
      }
      const asMember = await call<{ name: string }>(
        db,
        bob,
        'select * from public.list_roles($1)',
        [g],
      );
      expect(asMember.map((r) => r.name)).toEqual(['Leader 1', 'Leader 2', 'Leader 3']);
      await expect(call(db, erin, 'select * from public.list_roles($1)', [g])).rejects.toThrow(
        /forbidden/,
      );
      expect(
        await call(db, erin, 'select * from public.roles where group_id = $1', [g]),
      ).toHaveLength(0);
    });

    it('validates name, rank and permissions', async () => {
      await expect(
        call(db, alice, 'select public.create_role($1, $2, 1, $3::text[])', [gid, '  ', []]),
      ).rejects.toThrow(/role name/);
      await expect(
        call(db, alice, 'select public.create_role($1, $2, 0, $3::text[])', [gid, uniq('R'), []]),
      ).rejects.toThrow(/rank/);
      await expect(
        call(db, alice, 'select public.create_role($1, $2, 100, $3::text[])', [gid, uniq('R'), []]),
      ).rejects.toThrow(/rank/);
      await expect(
        call(db, alice, 'select public.create_role($1, $2, 1, $3::text[])', [
          gid,
          uniq('R'),
          ['FLY_PLANES'],
        ]),
      ).rejects.toThrow(/unknown permission/);
    });

    it('rejects a duplicate role name in the same group but allows it in another', async () => {
      const name = uniq('Unique');
      await makeRole([], name);
      await expect(
        call(db, alice, 'select public.create_role($1, $2, 1, $3::text[])', [gid, name, []]),
      ).rejects.toThrow(/already exists/);
      const other = await newGroup(db, alice, 'Other group');
      await call(db, alice, 'select public.create_role($1, $2, 1, $3::text[])', [other, name, []]);
    });

    it('removes duplicate permissions and keeps them sorted', async () => {
      const role = await makeRole(['VIEW_STATS', 'SCHEDULE', 'VIEW_STATS']);
      const [r] = await call(db, alice, 'select permissions from public.roles where id = $1', [
        role,
      ]);
      expect(r.permissions).toEqual(['SCHEDULE', 'VIEW_STATS']);
    });

    it('does not let anyone write the roles table directly', async () => {
      await expect(
        call(db, alice, 'insert into public.roles (group_id, name, rank) values ($1, $2, 1)', [
          gid,
          'Direct',
        ]),
      ).rejects.toThrow(/permission denied/);
      await expect(call(db, alice, 'delete from public.roles')).rejects.toThrow(
        /permission denied/,
      );
    });

    it("refuses to update or delete a role of someone else's group", async () => {
      const g2 = await newGroup(db, erin, 'Erin group');
      const foreign = await firstValue<string>(
        db,
        erin,
        'select public.create_role($1, $2, 1, $3::text[])',
        [g2, 'Boss', []],
      );
      await expect(
        call(db, alice, 'select public.update_role($1, $2, 1, $3::text[])', [
          foreign,
          'Hacked',
          [],
        ]),
      ).rejects.toThrow(/forbidden/);
      await expect(call(db, alice, 'select public.delete_role($1)', [foreign])).rejects.toThrow(
        /forbidden/,
      );
    });
  });

  describe('assigning roles', () => {
    it('holds at most one role: a new role replaces the old one', async () => {
      const a = await makeRole(['VIEW_STATS']);
      const b = await makeRole(['SCHEDULE']);
      await give(dave, a);
      await give(dave, b);
      expect(await perms(dave)).toEqual(['SCHEDULE']);
      await give(dave, null);
    });

    it('never gives the admin a role', async () => {
      await expect(
        call(db, alice, 'select public.assign_role($1, $2, $3)', [gid, alice, await makeRole([])]),
      ).rejects.toThrow(/already has every permission/);
    });

    it('needs an active member and a role of the same group', async () => {
      await expect(
        call(db, alice, 'select public.assign_role($1, $2, $3)', [gid, erin, await makeRole([])]),
      ).rejects.toThrow(/member not found/);
      const g2 = await newGroup(db, erin, 'Elsewhere');
      const foreign = await firstValue<string>(
        db,
        erin,
        'select public.create_role($1, $2, 1, $3::text[])',
        [g2, 'Boss', []],
      );
      await expect(
        call(db, alice, 'select public.assign_role($1, $2, $3)', [gid, dave, foreign]),
      ).rejects.toThrow(/role not found/);
    });

    it('notifies the person and audits the change', async () => {
      await give(dave, await makeRole(['VIEW_STATS']));
      const n = await call<{ type: string }>(db, dave, 'select type from public.notifications');
      expect(n.map((x) => x.type)).toContain('group.role_changed');
      const audit = await call<{ action: string }>(
        db,
        alice,
        'select action from public.audit_log where group_id = $1',
        [gid],
      );
      const actions = audit.map((a) => a.action);
      for (const a of ['role.created', 'role.updated', 'role.deleted', 'role.assigned']) {
        expect(actions).toContain(a);
      }
      await give(dave, null);
    });

    it('makes the new admin role-free when the admin role is transferred', async () => {
      const g = await newGroup(db, alice, 'Transfer group');
      await addMember(db, alice, g, bob, '+250788000002');
      const role = await firstValue<string>(
        db,
        alice,
        'select public.create_role($1, $2, 1, $3::text[])',
        [g, 'Leader 1', ['SCHEDULE']],
      );
      await call(db, alice, 'select public.assign_role($1, $2, $3)', [g, bob, role]);
      await call(db, alice, 'select public.transfer_admin($1, $2)', [g, bob]);
      const [m] = await call(
        db,
        bob,
        'select role_id from public.group_members where group_id = $1 and user_id = $2',
        [g, bob],
      );
      expect(m.role_id).toBeNull();
      expect(
        (await firstValue<string[]>(db, bob, 'select public.my_permissions($1)', [g])).length,
      ).toBe(ADMIN_PERMISSIONS.length);
    });
  });

  describe('no promoting yourself beyond your own level', () => {
    let leader: string;

    beforeAll(async () => {
      leader = bob;
    });

    it('stops a role manager creating or granting permissions they do not have', async () => {
      await give(leader, await makeRole(['MANAGE_ROLES', 'VIEW_STATS']));
      await expect(
        call(db, leader, 'select public.create_role($1, $2, 1, $3::text[])', [
          gid,
          uniq('Big'),
          ['SCHEDULE'],
        ]),
      ).rejects.toThrow(/cannot grant permissions you do not have/);
      // Granting what they do have is fine.
      await call(db, leader, 'select public.create_role($1, $2, 1, $3::text[])', [
        gid,
        uniq('Small'),
        ['VIEW_STATS'],
      ]);
    });

    it('stops them assigning a stronger role, or changing their own role', async () => {
      const strong = await makeRole(['SCHEDULE']);
      const weak = await makeRole(['VIEW_STATS']);
      await expect(
        call(db, leader, 'select public.assign_role($1, $2, $3)', [gid, carol, strong]),
      ).rejects.toThrow(/cannot grant permissions/);
      await expect(
        call(db, leader, 'select public.assign_role($1, $2, $3)', [gid, leader, weak]),
      ).rejects.toThrow(/cannot change your own role/);
      await call(db, leader, 'select public.assign_role($1, $2, $3)', [gid, carol, weak]);
      await give(carol, null);
    });

    it('stops them editing, deleting or stripping a stronger role', async () => {
      const strong = await makeRole(['SCHEDULE', 'VIEW_STATS']);
      await give(dave, strong);
      await expect(
        call(db, leader, 'select public.update_role($1, $2, 1, $3::text[])', [
          strong,
          'Renamed',
          ['VIEW_STATS'],
        ]),
      ).rejects.toThrow(/cannot grant permissions/);
      await expect(call(db, leader, 'select public.delete_role($1)', [strong])).rejects.toThrow(
        /cannot grant permissions/,
      );
      await expect(
        call(db, leader, 'select public.assign_role($1, $2, null)', [gid, dave]),
      ).rejects.toThrow(/cannot grant permissions/);
      await give(dave, null);
      await give(leader, null);
    });
  });

  describe('delegated management', () => {
    it('lets a leader with MANAGE_MEMBERS run invitations, links and join requests', async () => {
      await give(bob, await makeRole(['MANAGE_MEMBERS']));
      const token = await firstValue<string>(db, bob, 'select public.create_invite_link($1)', [
        gid,
      ]);
      const request = await firstValue<string>(db, erin, 'select public.join_via_link($1)', [
        token,
      ]);
      const pending = await call(db, bob, 'select * from public.list_join_requests($1)', [gid]);
      expect(pending).toHaveLength(1);
      await call(db, bob, 'select public.decide_join_request($1, false)', [request]);
      await give(bob, null);
    });

    it('lets a leader with MANAGE_GROUP_SETTINGS change settings; plain members cannot', async () => {
      await give(bob, await makeRole(['MANAGE_GROUP_SETTINGS']));
      await call(
        db,
        bob,
        `select public.update_group($1, null, null, null, null, '{"restHours": 12}'::jsonb)`,
        [gid],
      );
      const [g] = await call(db, alice, 'select settings from public.groups where id = $1', [gid]);
      expect((g.settings as { restHours: number }).restHours).toBe(12);
      await expect(
        call(db, carol, `select public.update_group($1, 'Nope')`, [gid]),
      ).rejects.toThrow(/forbidden/);
      await give(bob, null);
    });
  });

  describe('ranks and qualification tags', () => {
    it('sets a rank title and cleans up tags', async () => {
      await call(db, alice, 'select public.set_member_details($1, $2, $3, $4::text[])', [
        gid,
        dave,
        '  Sergeant ',
        [' Armed', 'Driver', 'Armed', ''],
      ]);
      const rows = await call<{ rank_title: string; qualification_tags: string[] }>(
        db,
        carol,
        'select rank_title, qualification_tags from public.list_group_members($1) where user_id = $2',
        [gid, dave],
      );
      expect(rows[0]).toEqual({ rank_title: 'Sergeant', qualification_tags: ['Armed', 'Driver'] });
    });

    it('clears them with empty values and rejects excessive input', async () => {
      await call(db, alice, 'select public.set_member_details($1, $2, null, $3::text[])', [
        gid,
        dave,
        [],
      ]);
      const rows = await call<{ rank_title: string | null }>(
        db,
        alice,
        'select rank_title from public.list_group_members($1) where user_id = $2',
        [gid, dave],
      );
      expect(rows[0].rank_title).toBeNull();
      await expect(
        call(db, alice, 'select public.set_member_details($1, $2, $3, $4::text[])', [
          gid,
          dave,
          'x'.repeat(61),
          [],
        ]),
      ).rejects.toThrow(/too long/);
      await expect(
        call(db, alice, 'select public.set_member_details($1, $2, null, $3::text[])', [
          gid,
          dave,
          Array.from({ length: 21 }, (_, i) => `t${i}`),
        ]),
      ).rejects.toThrow(/too many/);
      await expect(
        call(db, alice, 'select public.set_member_details($1, $2, $3, $4::text[])', [
          gid,
          erin,
          'Captain',
          [],
        ]),
      ).rejects.toThrow(/member not found/);
    });

    it('shows role name and rank next to members, leaders first', async () => {
      const g = await newGroup(db, alice, 'Ordering group');
      for (const [u, phone] of [
        [bob, '+250788000002'],
        [carol, '+250788000003'],
        [dave, '+250788000004'],
      ] as const) {
        await addMember(db, alice, g, u, phone);
      }
      const l1 = await firstValue<string>(
        db,
        alice,
        'select public.create_role($1, $2, 1, $3::text[])',
        [g, 'Leader 1', []],
      );
      const l2 = await firstValue<string>(
        db,
        alice,
        'select public.create_role($1, $2, 2, $3::text[])',
        [g, 'Leader 2', []],
      );
      await call(db, alice, 'select public.assign_role($1, $2, $3)', [g, dave, l1]);
      await call(db, alice, 'select public.assign_role($1, $2, $3)', [g, carol, l2]);
      const rows = await call<{ display_name: string; role_name: string | null }>(
        db,
        bob,
        'select display_name, role_name from public.list_group_members($1)',
        [g],
      );
      expect(rows.map((r) => [r.display_name, r.role_name])).toEqual([
        ['Alice', null],
        ['Dave', 'Leader 1'],
        ['Carol', 'Leader 2'],
        ['Bob', null],
      ]);
    });
  });
});
