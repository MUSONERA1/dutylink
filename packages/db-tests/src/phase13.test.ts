import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { call, firstValue, isForbidden, setName } from './helpers';

interface Slot {
  id: string;
  post_name: string;
  shift_name: string;
  date: string;
  unit: number;
  user_id: string | null;
  user_name: string | null;
  rank_title: string | null;
  member_group_name: string | null;
}
interface Board {
  status: string;
  kind: string;
  slots: Slot[];
  joint: {
    stage: string;
    code: string | null;
    my_groups: Array<{ id: string; name: string }>;
    participants: Array<{
      name: string;
      status: string;
      ready: boolean;
      shared: boolean;
      is_host: boolean;
      filled: number;
    }>;
  } | null;
}
interface Applied {
  applied: boolean;
  problems: Array<{ problems: Array<{ code: string }> }>;
  inverse: unknown[];
}

describe('Phase 13: joint scheduling by code within a community', () => {
  let db: PGlite;
  // Community "Kigali Police": Station A (host), Station B, Station C. Community "Rubavu Police": Station X.
  // Station S is standalone.
  let aliceA: string; // admin A
  let bobB: string; // admin B
  let carolC: string; // admin C
  let xavierX: string; // admin X (other community)
  let stanS: string; // admin S (standalone)
  let a1: string; // member of A
  let b1: string;
  let b2: string; // members of B
  let c1: string; // member of C
  let dual: string; // member of A and B
  let plainB: string; // plain member of B, no JOINT_SCHEDULE
  let gA: string, gB: string, gC: string, gX: string, gS: string;
  let duty: string;
  let seq = 0;
  let phone = 0;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const board = (as: string, id: string) => one<Board>(as, 'select public.get_schedule($1)', [id]);
  const apply = (as: string, id: string, ops: unknown[], reason: string | null = null) =>
    one<Applied>(as, 'select public.apply_assignments($1, $2::jsonb, $3)', [
      id,
      JSON.stringify(ops),
      reason,
    ]);
  const slotOf = (b: Board, shift: string, date: string, unit = 1, post = 'Main Gate') =>
    b.slots.find(
      (s) => s.shift_name === shift && s.date === date && s.unit === unit && s.post_name === post,
    )!;
  const join = (as: string, code: string, group: string) =>
    one<{ status: string; schedule_id?: string }>(as, 'select public.join_joint($1, $2)', [
      code,
      group,
    ]);
  const preview = (as: string, code: string, group: string) =>
    one<Record<string, unknown> | null>(as, 'select public.preview_joint_code($1, $2)', [
      code,
      group,
    ]);

  async function user(name: string) {
    phone += 1;
    await asAdmin(db);
    const id = await createUser(db, `2507${String(phone).padStart(8, '0')}`);
    await setName(db, id, name);
    return id;
  }
  async function group(
    name: string,
    admin: string,
    community: string | null,
    members: string[] = [],
  ) {
    await asAdmin(db);
    const g = (
      await db.query<{ id: string }>(
        `insert into public.groups (name, admin_user_id, community_id) values ($1, $2, $3) returning id`,
        [name, admin, community],
      )
    ).rows[0].id;
    for (const u of [admin, ...members]) {
      await db.query(
        `insert into public.group_members (group_id, user_id) values ($1, $2) on conflict do nothing`,
        [g, u],
      );
    }
    return g;
  }
  async function newJoint(options: { requireApproval?: boolean } = {}) {
    const id = await one<string>(
      aliceA,
      'select public.create_schedule($1, $2, $3::uuid[], $4, $5::date)',
      [gA, `City Marathon ${++seq}`, [duty], 'WEEKLY', '2026-12-01'],
    );
    const code = await one<string>(aliceA, 'select public.enable_joint($1)', [id]);
    if (options.requireApproval)
      await rows(aliceA, 'select public.set_joint_options($1, null, true)', [id]);
    return { id, code };
  }
  const readyAll = async (id: string, groups: Array<[string, string]>) => {
    for (const [as, g] of groups)
      await rows(as, 'select public.set_group_ready($1, $2, true)', [id, g]);
  };

  beforeAll(async () => {
    db = await createTestDb();
    aliceA = await user('Alice');
    bobB = await user('Bob');
    carolC = await user('Carol');
    xavierX = await user('Xavier');
    stanS = await user('Stan');
    a1 = await user('Adam');
    b1 = await user('Beth');
    b2 = await user('Ben');
    c1 = await user('Cara');
    dual = await user('Dual');
    plainB = await user('Pat');
    await asAdmin(db);
    const kp = (
      await db.query<{ id: string }>(
        `insert into public.communities (name, created_by) values ('Kigali Police', $1) returning id`,
        [aliceA],
      )
    ).rows[0].id;
    const rp = (
      await db.query<{ id: string }>(
        `insert into public.communities (name, created_by) values ('Rubavu Police', $1) returning id`,
        [xavierX],
      )
    ).rows[0].id;
    gA = await group('Station A', aliceA, kp, [a1, dual]);
    gB = await group('Station B', bobB, kp, [b1, b2, dual, plainB]);
    gC = await group('Station C', carolC, kp, [c1]);
    gX = await group('Station X', xavierX, rp);
    gS = await group('Station S', stanS, null);
    await asAdmin(db);
    await db.query(`update public.group_members set rank_title = 'Sergeant' where user_id = $1`, [
      b1,
    ]);
    await db.query(
      `update public.group_members set rank_title = 'Constable' where user_id = $1 and group_id = $2`,
      [c1, gC],
    );
    // Pat is a leader of B with permissions that do not include joint scheduling.
    const role = await db.query<{ id: string }>(
      `insert into public.roles (group_id, name, rank, permissions) values ($1, 'Welfare', 4, array['HANDLE_REQUESTS']) returning id`,
      [gB],
    );
    await db.query(
      `update public.group_members set role_id = $2 where group_id = $1 and user_id = $3`,
      [gB, role.rows[0].id, plainB],
    );

    // The duty "City Marathon" of the host group: saved once.
    duty = await one<string>(
      aliceA,
      `select public.create_duty($1, 'City Marathon', null, '#1B3168', '2026-12-01')`,
      [gA],
    );
    const gate = await one<string>(
      aliceA,
      `select public.create_post($1, 'Main Gate', null, null, 'FREQ=DAILY')`,
      [duty],
    );
    await one(aliceA, `select public.create_shift($1, 'Shift 1', '06:00', '14:00', 3)`, [gate]);
    await one(aliceA, `select public.create_shift($1, 'Shift 2', '14:00', '22:00', 2)`, [gate]);
    const patrol = await one<string>(
      aliceA,
      `select public.create_post($1, 'Patrol', null, null, 'FREQ=DAILY')`,
      [duty],
    );
    await one(aliceA, `select public.create_shift($1, 'Night', '22:00', '06:00', 2)`, [patrol]);
  });

  afterAll(async () => {
    await db.close();
  });

  describe('acceptance 1: Station A hosts "City Marathon" and B and C join with the code', () => {
    it('creates a code like MRT-4827 without look-alike characters, and the host is the first participant', async () => {
      const { id, code } = await newJoint();
      expect(code).toMatch(/^[ABCDEFGHJKLMNPQRSTUVWXYZ]{3}-[2-9]{4}$/);
      const b = await board(aliceA, id);
      expect(b.kind).toBe('JOINT');
      expect(b.joint).toMatchObject({ stage: 'COLLECTING', code });
      expect(b.joint!.participants).toEqual([
        expect.objectContaining({ name: 'Station A', is_host: true, status: 'JOINED' }),
      ]);
      expect(b.slots).toHaveLength(7 * (3 + 2 + 2));
    });

    it('B and C schedulers preview the code and join; each group joins once', async () => {
      const { id, code } = await newJoint();
      const p = await preview(bobB, code, gB);
      expect(p).toMatchObject({
        name: expect.stringContaining('City Marathon'),
        host_group: 'Station A',
        duties: ['City Marathon'],
        groups: ['Station A'],
        already_joined: false,
        slot_count: 49,
      });
      expect((p!.posts as string[]).sort()).toEqual(['Main Gate', 'Patrol']);
      expect(await join(bobB, code.toLowerCase(), gB)).toMatchObject({
        status: 'JOINED',
        schedule_id: id,
      }); // case does not matter
      expect(await join(carolC, code, gC)).toMatchObject({ status: 'JOINED' });
      expect(await join(bobB, code, gB)).toMatchObject({ status: 'ALREADY' });
      const b = await board(aliceA, id);
      expect(b.joint!.participants.map((x) => x.name)).toEqual([
        'Station A',
        'Station B',
        'Station C',
      ]);
      // The host is told about each group that joined.
      const notes = await rows<{ payload: { group_name: string } }>(
        aliceA,
        `select payload from public.notifications where type = 'joint_join'`,
      );
      expect(notes.map((n) => n.payload.group_name)).toEqual(
        expect.arrayContaining(['Station B', 'Station C']),
      );
    });

    it('the host group cannot join its own code, and only the host sees the code', async () => {
      const { id, code } = await newJoint();
      expect(await join(aliceA, code, gA)).toMatchObject({ status: 'NOT_FOUND' });
      await join(bobB, code, gB);
      expect((await board(bobB, id)).joint!.code).toBeNull();
    });
  });

  describe('acceptance 2: other communities and standalone groups get "code not found"', () => {
    it('a group of another community and a standalone group cannot preview or join', async () => {
      const { id, code } = await newJoint();
      expect(await preview(xavierX, code, gX)).toBeNull();
      expect(await join(xavierX, code, gX)).toEqual({ status: 'NOT_FOUND' });
      expect(await preview(stanS, code, gS)).toBeNull();
      expect(await join(stanS, code, gS)).toEqual({ status: 'NOT_FOUND' });
      const b = await board(aliceA, id);
      expect(b.joint!.participants).toHaveLength(1);
      // They cannot read the board either.
      await expect(board(xavierX, id)).rejects.toThrow(/forbidden/);
      await expect(board(stanS, id)).rejects.toThrow(/forbidden/);
    });

    it('a standalone group cannot even start sharing with a code', async () => {
      const d = await one<string>(
        stanS,
        `select public.create_duty($1, 'Solo', null, '#1B3168', '2026-12-01')`,
        [gS],
      );
      const p = await one<string>(
        stanS,
        `select public.create_post($1, 'Gate', null, null, 'FREQ=DAILY')`,
        [d],
      );
      await one(stanS, `select public.create_shift($1, 'Day', '08:00', '16:00', 1)`, [p]);
      const s = await one<string>(
        stanS,
        `select public.create_schedule($1, 'x', $2::uuid[], 'DAILY', '2026-12-01')`,
        [gS, [d]],
      );
      await expect(rows(stanS, 'select public.enable_joint($1)', [s])).rejects.toThrow(
        /belong to a community/,
      );
    });

    it('only schedulers with JOINT_SCHEDULE may start, preview or join', async () => {
      const id = await one<string>(
        aliceA,
        'select public.create_schedule($1, $2, $3::uuid[], $4, $5::date)',
        [gA, 'x', [duty], 'DAILY', '2026-12-01'],
      );
      expect(await isForbidden(() => rows(a1, 'select public.enable_joint($1)', [id]))).toBe(true);
      const code = await one<string>(aliceA, 'select public.enable_joint($1)', [id]);
      expect(await isForbidden(() => preview(plainB, code, gB))).toBe(true);
      expect(await isForbidden(() => join(plainB, code, gB))).toBe(true);
      expect(await isForbidden(() => preview(b1, code, gB))).toBe(true);
      // A scheduler of B cannot join in the name of a group they do not schedule for.
      expect(await isForbidden(() => preview(bobB, code, gC))).toBe(true);
      await expect(rows(aliceA, 'select public.enable_joint($1)', [id])).rejects.toThrow(
        /only a draft/,
      );
    });

    it('allows 10 wrong codes an hour, then blocks the person', async () => {
      const { code } = await newJoint();
      for (let i = 0; i < 10; i++) expect(await preview(carolC, `ZZZ-${2000 + i}`, gC)).toBeNull();
      await expect(preview(carolC, code, gC)).rejects.toThrow(/too many wrong codes/);
      await expect(join(carolC, code, gC)).rejects.toThrow(/too many wrong codes/);
      // Other people are not affected, and the hour passes.
      expect(await preview(bobB, code, gB)).not.toBeNull();
      await asAdmin(db);
      await db.query(`update public.joint_code_attempts set at = now() - interval '2 hours'`);
      expect(await preview(carolC, code, gC)).not.toBeNull();
    });

    it('codes can expire, be regenerated, or need the host approval', async () => {
      const { id, code } = await newJoint();
      await rows(
        aliceA,
        `select public.set_joint_options($1, now() - interval '1 minute', false)`,
        [id],
      );
      expect(await preview(bobB, code, gB)).toBeNull();
      await rows(aliceA, `select public.set_joint_options($1, now() + interval '1 day', false)`, [
        id,
      ]);
      expect(await preview(bobB, code, gB)).not.toBeNull();
      const fresh = await one<string>(aliceA, 'select public.regenerate_joint_code($1)', [id]);
      expect(fresh).not.toBe(code);
      expect(await preview(bobB, code, gB)).toBeNull(); // the old code stops working
      expect(await join(bobB, fresh, gB)).toMatchObject({ status: 'JOINED' });
      // Only the host changes these.
      expect(
        await isForbidden(() => rows(bobB, 'select public.regenerate_joint_code($1)', [id])),
      ).toBe(true);
      expect(
        await isForbidden(() =>
          rows(bobB, 'select public.set_joint_options($1, null, true)', [id]),
        ),
      ).toBe(true);
    });

    it('with approval the group waits until the host accepts', async () => {
      const { id, code } = await newJoint({ requireApproval: true });
      expect(await join(bobB, code, gB)).toMatchObject({ status: 'PENDING' });
      // Waiting groups cannot read or edit yet.
      await expect(board(bobB, id)).rejects.toThrow(/forbidden/);
      await expect(apply(bobB, id, [])).rejects.toThrow(/forbidden/);
      expect(
        await isForbidden(() =>
          rows(bobB, 'select public.decide_joint_join($1, $2, true)', [id, gB]),
        ),
      ).toBe(true);
      await rows(aliceA, 'select public.decide_joint_join($1, $2, true)', [id, gB]);
      expect((await board(bobB, id)).kind).toBe('JOINT');
      // A rejected group is out and may try again.
      expect(await join(carolC, code, gC)).toMatchObject({ status: 'PENDING' });
      await rows(aliceA, 'select public.decide_joint_join($1, $2, false)', [id, gC]);
      expect(await join(carolC, code, gC)).toMatchObject({ status: 'PENDING' });
    });
  });

  describe('acceptance 3: each group fills only its own people, and only open slots', () => {
    let id: string;
    let code: string;
    beforeAll(async () => {
      ({ id, code } = await newJoint());
      await join(bobB, code, gB);
      await join(carolC, code, gC);
    });

    it('a group fills one slot, several, or a whole post, by hand and without quotas', async () => {
      const b = await board(aliceA, id);
      const gate1 = [1, 2, 3].map((u) => slotOf(b, 'Shift 1', '2026-12-01', u));
      // B takes all three places of Main Gate Shift 1 on Tuesday: allowed, nobody set quotas.
      const r = await apply(bobB, id, [
        { op: 'assign', slot: gate1[0].id, user: b1 },
        { op: 'assign', slot: gate1[1].id, user: b2 },
        { op: 'assign', slot: gate1[2].id, user: dual },
      ]);
      expect(r.applied).toBe(true);
      const after = await board(aliceA, id);
      expect(slotOf(after, 'Shift 1', '2026-12-01', 1)).toMatchObject({
        user_name: 'Beth',
        member_group_name: 'Station B',
        rank_title: 'Sergeant',
      });
      // C takes one slot of Shift 2, A takes the other.
      const s2 = [1, 2].map((u) => slotOf(after, 'Shift 2', '2026-12-01', u));
      expect((await apply(carolC, id, [{ op: 'assign', slot: s2[0].id, user: c1 }])).applied).toBe(
        true,
      );
      expect((await apply(aliceA, id, [{ op: 'assign', slot: s2[1].id, user: a1 }])).applied).toBe(
        true,
      );
      const parts = (await board(aliceA, id)).joint!.participants;
      expect(parts.map((p) => [p.name, p.filled])).toEqual([
        ['Station A', 1],
        ['Station B', 3],
        ['Station C', 1],
      ]);
    });

    it("other groups' slots are read-only: no replace, remove, lock or swap", async () => {
      const b = await board(aliceA, id);
      const bethSlot = slotOf(b, 'Shift 1', '2026-12-01', 1);
      const open = slotOf(b, 'Night', '2026-12-01', 1, 'Patrol');
      for (const ops of [
        [{ op: 'assign', slot: bethSlot.id, user: c1 }],
        [{ op: 'remove', slot: bethSlot.id }],
        [{ op: 'lock', slot: bethSlot.id }],
        [{ op: 'swap', a: bethSlot.id, b: open.id }],
      ]) {
        expect(await isForbidden(() => apply(carolC, id, ops))).toBe(true);
        expect(await isForbidden(() => apply(aliceA, id, ops))).toBe(true); // not even the host
      }
      expect(slotOf(await board(aliceA, id), 'Shift 1', '2026-12-01', 1).user_name).toBe('Beth');
    });

    it("a scheduler cannot place another group's member, or a non-member", async () => {
      const b = await board(aliceA, id);
      const open = slotOf(b, 'Night', '2026-12-02', 1, 'Patrol');
      // Station B's scheduler: 403 for Station A's member, Station C's member and an outsider.
      for (const person of [a1, c1, xavierX, stanS]) {
        expect(
          await isForbidden(() => apply(bobB, id, [{ op: 'assign', slot: open.id, user: person }])),
        ).toBe(true);
      }
      expect(
        slotOf(await board(aliceA, id), 'Night', '2026-12-02', 1, 'Patrol').user_id,
      ).toBeNull();
    });

    it('a slot that another group already filled cannot be taken by a second group', async () => {
      const b = await board(aliceA, id);
      const open = slotOf(b, 'Night', '2026-12-03', 1, 'Patrol');
      expect((await apply(bobB, id, [{ op: 'assign', slot: open.id, user: b1 }])).applied).toBe(
        true,
      );
      expect(
        await isForbidden(() => apply(carolC, id, [{ op: 'assign', slot: open.id, user: c1 }])),
      ).toBe(true);
      expect(slotOf(await board(aliceA, id), 'Night', '2026-12-03', 1, 'Patrol').user_name).toBe(
        'Beth',
      );
    });

    it('undo works for the group that made the change', async () => {
      const b = await board(aliceA, id);
      const open = slotOf(b, 'Night', '2026-12-04', 1, 'Patrol');
      const r = await apply(carolC, id, [{ op: 'assign', slot: open.id, user: c1 }]);
      expect(r.applied).toBe(true);
      const undo = await apply(carolC, id, r.inverse as unknown[], 'undo');
      expect(undo.applied).toBe(true);
      expect(
        slotOf(await board(aliceA, id), 'Night', '2026-12-04', 1, 'Patrol').user_id,
      ).toBeNull();
    });

    it('conflicts are checked across groups: a person in two groups cannot be in two places at once', async () => {
      const b = await board(aliceA, id);
      const a = slotOf(b, 'Shift 1', '2026-12-05', 1);
      const other = slotOf(b, 'Shift 1', '2026-12-05', 2, 'Main Gate');
      expect((await apply(aliceA, id, [{ op: 'assign', slot: a.id, user: dual }])).applied).toBe(
        true,
      );
      // B tries to place the same person (also B's member) at the same time: needs a reason.
      const r = await apply(bobB, id, [{ op: 'assign', slot: other.id, user: dual }]);
      expect(r.applied).toBe(false);
      expect(r.problems[0].problems.map((p) => p.code)).toContain('OVERLAP');
      const c = await rows<{ display_name: string; state: string }>(
        bobB,
        'select * from public.get_slot_candidates($1)',
        [other.id],
      );
      expect(c.find((x) => x.display_name === 'Dual')!.state).toBe('ASSIGNED_ELSEWHERE');
      expect(
        (await apply(bobB, id, [{ op: 'assign', slot: other.id, user: dual }], 'Needed urgently'))
          .applied,
      ).toBe(true);
    });

    it('the picker only offers my own group members', async () => {
      const b = await board(aliceA, id);
      const open = slotOf(b, 'Night', '2026-12-06', 1, 'Patrol');
      const names = (
        await rows<{ display_name: string }>(bobB, 'select * from public.get_slot_candidates($1)', [
          open.id,
        ])
      )
        .map((c) => c.display_name)
        .sort();
      expect(names).toEqual(['Ben', 'Beth', 'Bob', 'Dual', 'Pat']);
      const forC = (
        await rows<{ display_name: string }>(
          carolC,
          'select * from public.get_slot_candidates($1)',
          [open.id],
        )
      )
        .map((c) => c.display_name)
        .sort();
      expect(forC).toEqual(['Cara', 'Carol']);
      // A person who schedules for two groups picks which one.
      expect(
        await isForbidden(() =>
          rows(bobB, 'select * from public.get_slot_candidates($1, $2)', [open.id, gC]),
        ),
      ).toBe(true);
      expect(
        await isForbidden(() =>
          rows(a1, 'select * from public.get_slot_candidates($1)', [open.id]),
        ),
      ).toBe(true);
      expect(
        await isForbidden(() =>
          rows(xavierX, 'select * from public.get_slot_candidates($1)', [open.id]),
        ),
      ).toBe(true);
    });

    it('does not use the one-editor lock: all groups edit at the same time', async () => {
      await rows(aliceA, 'select public.acquire_schedule_lock($1)', [id]);
      await rows(bobB, 'select public.acquire_schedule_lock($1)', [id]);
      await rows(carolC, 'select public.acquire_schedule_lock($1)', [id]);
      expect(
        await isForbidden(() => rows(xavierX, 'select public.acquire_schedule_lock($1)', [id])),
      ).toBe(true);
      expect(
        await isForbidden(() => rows(a1, 'select public.acquire_schedule_lock($1)', [id])),
      ).toBe(true);
    });

    it('auto-fill and the single-group share do not apply', async () => {
      await expect(
        rows(aliceA, `select public.auto_fill_schedule($1, '{}')`, [id]),
      ).rejects.toThrow(/filled by hand/);
      await expect(rows(aliceA, 'select public.share_schedule($1)', [id])).rejects.toThrow(
        /finalized by the host/,
      );
    });
  });

  describe('acceptance 4: ready, finalize, share to my own group', () => {
    let id: string;
    let code: string;
    beforeAll(async () => {
      ({ id, code } = await newJoint());
      await join(bobB, code, gB);
      await join(carolC, code, gC);
      const b = await board(aliceA, id);
      await apply(aliceA, id, [
        { op: 'assign', slot: slotOf(b, 'Shift 1', '2026-12-01', 1).id, user: a1 },
      ]);
      await apply(bobB, id, [
        { op: 'assign', slot: slotOf(b, 'Shift 1', '2026-12-01', 2).id, user: b1 },
        { op: 'assign', slot: slotOf(b, 'Shift 1', '2026-12-01', 3).id, user: b2 },
      ]);
      await apply(carolC, id, [
        { op: 'assign', slot: slotOf(b, 'Shift 2', '2026-12-01', 1).id, user: c1 },
      ]);
    });

    it('finalize needs every group ready and is the host only', async () => {
      await expect(rows(aliceA, 'select public.finalize_joint($1)', [id])).rejects.toThrow(
        /every group must be marked ready/,
      );
      await readyAll(id, [
        [aliceA, gA],
        [bobB, gB],
      ]);
      await expect(rows(aliceA, 'select public.finalize_joint($1)', [id])).rejects.toThrow(
        /every group must be marked ready/,
      );
      expect(await isForbidden(() => rows(bobB, 'select public.finalize_joint($1)', [id]))).toBe(
        true,
      );
      expect(
        await isForbidden(() =>
          rows(xavierX, 'select public.set_group_ready($1, $2, true)', [id, gX]),
        ),
      ).toBe(true);
      expect(
        await isForbidden(() =>
          rows(bobB, 'select public.set_group_ready($1, $2, true)', [id, gC]),
        ),
      ).toBe(true);
      // Ready can be taken back.
      await rows(carolC, 'select public.set_group_ready($1, $2, true)', [id, gC]);
      await rows(carolC, 'select public.set_group_ready($1, $2, false)', [id, gC]);
      await expect(rows(aliceA, 'select public.finalize_joint($1)', [id])).rejects.toThrow(
        /every group must be marked ready/,
      );
      await rows(carolC, 'select public.set_group_ready($1, $2, true)', [id, gC]);
    });

    it('nobody shares before the host finalized; members see nothing yet', async () => {
      await expect(rows(bobB, 'select public.share_joint($1, $2)', [id, gB])).rejects.toThrow(
        /not finalized/,
      );
      for (const m of [a1, b1, c1]) {
        await expect(board(m, id)).rejects.toThrow(/forbidden/);
      }
    });

    it('finalizing freezes the schedule, stops the code and tells the schedulers', async () => {
      const r = await one<{ finalized: boolean; unfilled: number }>(
        aliceA,
        'select public.finalize_joint($1)',
        [id],
      );
      expect(r).toMatchObject({ finalized: true, unfilled: 49 - 4 });
      await expect(apply(bobB, id, [])).rejects.toThrow(/finalized/);
      await expect(
        rows(carolC, 'select public.set_group_ready($1, $2, false)', [id, gC]),
      ).rejects.toThrow(/finalized/);
      expect(await preview(xavierX, code, gX)).toBeNull();
      const late = await user('Late');
      expect(await join(carolC, code, gC)).toMatchObject({ status: 'NOT_FOUND' });
      void late;
      const n = await rows<{ payload: { group_name: string } }>(
        bobB,
        `select payload from public.notifications where type = 'joint_finalized'`,
      );
      expect(n.length).toBeGreaterThan(0);
    });

    it('A shares: its members see B and C co-workers with rank and group name, never phone numbers; C sees nothing until C shares', async () => {
      const r = await one<{ shared: boolean; people_notified: number }>(
        aliceA,
        'select public.share_joint($1, $2)',
        [id, gA],
      );
      expect(r).toEqual({ shared: true, people_notified: 1 });
      const seen = await board(a1, id);
      expect(seen.status).toBe('SHARED');
      expect(seen.joint!.code).toBeNull();
      const beth = seen.slots.find((s) => s.user_name === 'Beth')!;
      expect(beth).toMatchObject({ rank_title: 'Sergeant', member_group_name: 'Station B' });
      const cara = seen.slots.find((s) => s.user_name === 'Cara')!;
      expect(cara).toMatchObject({ rank_title: 'Constable', member_group_name: 'Station C' });
      expect(JSON.stringify(seen)).not.toMatch(/2507\d{8}/);
      // Members of B and C see nothing until their own group shared.
      await expect(board(b1, id)).rejects.toThrow(/forbidden/);
      await expect(board(c1, id)).rejects.toThrow(/forbidden/);
      expect(await rows(b1, 'select * from public.schedules where id = $1', [id])).toHaveLength(0);
      expect(
        await rows(c1, 'select * from public.assignments where schedule_id = $1', [id]),
      ).toHaveLength(0);
      expect(
        await rows(c1, 'select * from public.my_duties($1::date, $2::date)', [
          '2026-12-01',
          '2026-12-31',
        ]),
      ).toHaveLength(0);
      // Outsiders never.
      await expect(board(xavierX, id)).rejects.toThrow(/forbidden/);
      await expect(rows(a1, 'select public.share_joint($1, $2)', [id, gA])).rejects.toThrow(
        /forbidden/,
      );
      await expect(rows(aliceA, 'select public.share_joint($1, $2)', [id, gA])).rejects.toThrow(
        /already shared/,
      );
    });

    it('C shares: C members now see everything and their own duties with co-workers from other groups', async () => {
      await rows(carolC, 'select public.share_joint($1, $2)', [id, gC]);
      expect((await board(c1, id)).slots.some((s) => s.user_name === 'Adam')).toBe(true);
      const mine = await rows<{ group_name: string; co_workers: Array<{ name: string }> }>(
        c1,
        'select * from public.my_duties($1::date, $2::date)',
        ['2026-12-01', '2026-12-31'],
      );
      expect(mine).toHaveLength(1);
      expect(mine[0].group_name).toBe('Station A'); // the host's schedule
      const note = await rows<{ payload: { count: number; group_name: string } }>(
        c1,
        `select payload from public.notifications where type = 'duty_assigned'`,
      );
      expect(note[0].payload).toMatchObject({ count: 1, group_name: 'Station C' });
      // B still has not shared.
      await expect(board(b2, id)).rejects.toThrow(/forbidden/);
      expect(
        await rows(b2, 'select * from public.my_duties($1::date, $2::date)', [
          '2026-12-01',
          '2026-12-31',
        ]),
      ).toHaveLength(0);
    });

    it('cannot reopen once a group has shared; lists show the schedule to participating groups', async () => {
      await expect(rows(aliceA, 'select public.reopen_joint($1)', [id])).rejects.toThrow(
        /already shared/,
      );
      const listB = await rows<{
        id: string;
        kind: string;
        host_group_name: string;
        i_am_host: boolean;
      }>(bobB, 'select * from public.list_schedules($1)', [gB]);
      expect(listB.find((s) => s.id === id)).toMatchObject({
        kind: 'JOINT',
        host_group_name: 'Station A',
        i_am_host: false,
      });
      const listA = await rows<{ id: string; i_am_host: boolean }>(
        aliceA,
        'select * from public.list_schedules($1)',
        [gA],
      );
      expect(listA.find((s) => s.id === id)!.i_am_host).toBe(true);
      // A plain member of B does not see it in the list before B shared.
      expect(
        (await rows<{ id: string }>(b1, 'select * from public.list_schedules($1)', [gB])).map(
          (s) => s.id,
        ),
      ).not.toContain(id);
    });

    it('B shares: B members get their notification and reminders now count', async () => {
      await rows(bobB, 'select public.share_joint($1, $2)', [id, gB]);
      expect((await board(b1, id)).slots.filter((s) => s.user_id).length).toBe(4);
      expect(
        (await rows<{ id: string }>(b1, 'select * from public.list_schedules($1)', [gB])).map(
          (s) => s.id,
        ),
      ).toContain(id);
      await asAdmin(db);
      const sent = (
        await db.query<{ n: number }>(
          `select private.send_duty_reminders('2026-11-30T18:00:00Z') as n`,
        )
      ).rows[0].n;
      expect(sent).toBeGreaterThanOrEqual(4); // a1, b1, b2 on 1 Dec 06:00; c1 on 14:00 (evening reminders)
    });
  });

  describe('reopen and leave', () => {
    it('the host can reopen before anybody shared; groups must be ready again', async () => {
      const { id, code } = await newJoint();
      await join(bobB, code, gB);
      await readyAll(id, [
        [aliceA, gA],
        [bobB, gB],
      ]);
      await rows(aliceA, 'select public.finalize_joint($1)', [id]);
      await expect(rows(bobB, 'select public.reopen_joint($1)', [id])).rejects.toThrow(/forbidden/);
      await rows(aliceA, 'select public.reopen_joint($1)', [id]);
      expect((await board(aliceA, id)).joint!.stage).toBe('COLLECTING');
      await expect(rows(aliceA, 'select public.finalize_joint($1)', [id])).rejects.toThrow(
        /every group must be marked ready/,
      );
      expect(await preview(carolC, code, gC)).not.toBeNull(); // code works again
    });

    it('a group can leave before finalization; its people are taken off', async () => {
      const { id, code } = await newJoint();
      await join(bobB, code, gB);
      const b = await board(aliceA, id);
      await apply(bobB, id, [
        { op: 'assign', slot: slotOf(b, 'Shift 1', '2026-12-01', 1).id, user: b1 },
      ]);
      await expect(rows(aliceA, 'select public.leave_joint($1, $2)', [id, gA])).rejects.toThrow(
        /forbidden/,
      ); // the host cannot leave
      await rows(bobB, 'select public.leave_joint($1, $2)', [id, gB]);
      expect(slotOf(await board(aliceA, id), 'Shift 1', '2026-12-01', 1).user_id).toBeNull();
      await expect(board(bobB, id)).rejects.toThrow(/forbidden/);
      expect(await join(bobB, code, gB)).toMatchObject({ status: 'JOINED' }); // may come back
    });
  });

  describe('audit', () => {
    it('records joining, ready, finalizing and sharing', async () => {
      await asAdmin(db);
      const actions = (
        await db.query<{ action: string }>(
          `select distinct action from public.audit_log where action like 'joint.%'`,
        )
      ).rows.map((r) => r.action);
      expect(actions).toEqual(
        expect.arrayContaining([
          'joint.enabled',
          'joint.join_joined',
          'joint.ready',
          'joint.finalized',
          'joint.shared',
        ]),
      );
    });
  });
});
