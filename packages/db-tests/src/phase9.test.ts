import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { call, firstValue, isForbidden, newGroup, setName } from './helpers';

interface Slot {
  id: string;
  post_name: string;
  shift_name: string;
  date: string;
  unit: number;
  starts_at: string;
  ends_at: string;
  user_id: string | null;
  source: string | null;
  locked: boolean;
  warnings: unknown[];
}
interface Board {
  slots: Slot[];
}
interface Fill {
  applied: boolean;
  filled: number;
  kept: number;
  considered: number;
  unfilled: Array<{ slot: string; reason: string }>;
  inverse: Array<Record<string, unknown>>;
  problems: unknown[];
}

describe('Phase 9: automatic fair-rotation scheduling', () => {
  let db: PGlite;
  let seq = 0;
  let phone = 0;
  const uniq = (p: string) => `${p} ${++seq}`;

  beforeAll(async () => {
    db = await createTestDb();
  });
  afterAll(async () => {
    await db.close();
  });

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);

  /** A group with an admin and (members - 1) more active members added directly. */
  async function team(members: number, settings: Record<string, number> | null = null) {
    await asAdmin(db);
    phone += 1;
    const admin = await createUser(db, `2507${String(phone).padStart(8, '0')}`);
    await setName(db, admin, 'Admin');
    const gid = await newGroup(db, admin, uniq('Team'));
    const ids = [admin];
    if (members > 1) {
      await asAdmin(db);
      const res = await db.query<{ id: string }>(
        `insert into auth.users (phone) select '2508' || lpad(($2::int * 1000 + g)::text, 8, '0') from generate_series(1, $1::int) g returning id`,
        [members - 1, phone],
      );
      const others = res.rows.map((r) => r.id);
      await db.query(
        `update public.profiles set display_name = 'M' || substr(id::text, 1, 6) where id = any($1::uuid[])`,
        [others],
      );
      await db.query(
        `insert into public.group_members (group_id, user_id) select $1, unnest($2::uuid[])`,
        [gid, others],
      );
      ids.push(...others);
    }
    if (settings) {
      await one(admin, `select public.update_group($1, null, null, null, null, $2::jsonb)`, [
        gid,
        JSON.stringify(settings),
      ]);
    }
    return { admin, gid, ids };
  }

  interface Shift {
    post: string;
    name: string;
    start: string;
    end: string;
    manpower: number;
    restriction?: unknown;
    rrule?: string;
  }
  async function duty(t: { admin: string; gid: string }, shifts: Shift[], from = '2026-12-01') {
    const d = await one<string>(
      t.admin,
      `select public.create_duty($1, $2, null, '#1B3168', $3::date)`,
      [t.gid, uniq('Duty'), from],
    );
    const posts = new Map<string, string>();
    for (const s of shifts) {
      if (!posts.has(s.post)) {
        posts.set(
          s.post,
          await one<string>(
            t.admin,
            `select public.create_post($1, $2, null, null, $3, null, null, '{}', $4::jsonb)`,
            [
              d,
              s.post,
              s.rrule ?? 'FREQ=DAILY',
              s.restriction ? JSON.stringify(s.restriction) : null,
            ],
          ),
        );
      }
      await one(t.admin, `select public.create_shift($1, $2, $3::time, $4::time, $5)`, [
        posts.get(s.post),
        s.name,
        s.start,
        s.end,
        s.manpower,
      ]);
    }
    return d;
  }
  const newSchedule = (
    t: { admin: string; gid: string },
    d: string,
    start = '2026-12-01',
    period = 'WEEKLY',
  ) =>
    one<string>(t.admin, 'select public.create_schedule($1, $2, $3::uuid[], $4, $5::date)', [
      t.gid,
      uniq('S'),
      [d],
      period,
      start,
    ]);
  const board = (as: string, id: string) => one<Board>(as, 'select public.get_schedule($1)', [id]);
  const fill = (as: string, id: string, options: Record<string, unknown> = {}) =>
    one<Fill>(as, 'select public.auto_fill_schedule($1, $2::jsonb)', [id, JSON.stringify(options)]);
  const share = async (id: string) => {
    await asAdmin(db);
    await db.query(`update public.schedules set status = 'SHARED' where id = $1`, [id]);
  };
  const order = (b: Board, post?: string) =>
    b.slots
      .filter((s) => !post || s.post_name === post)
      .sort(
        (a, c) =>
          a.date.localeCompare(c.date) || a.starts_at.localeCompare(c.starts_at) || a.unit - c.unit,
      );

  describe('acceptance: rotation', () => {
    it('5 members x 1 post x 10+ days: nobody repeats until everyone has served, then a new cycle starts', async () => {
      const t = await team(5);
      const d = await duty(t, [
        { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 1 },
      ]);
      const week1 = await newSchedule(t, d, '2026-12-01');
      const r1 = await fill(t.admin, week1);
      expect(r1).toMatchObject({ applied: true, filled: 7, unfilled: [], problems: [] });
      await share(week1);
      const week2 = await newSchedule(t, d, '2026-12-08');
      const r2 = await fill(t.admin, week2);
      expect(r2).toMatchObject({ filled: 7, unfilled: [] });

      const people = [
        ...order(await board(t.admin, week1)),
        ...order(await board(t.admin, week2)),
      ].map((s) => s.user_id!);
      expect(people).toHaveLength(14);
      // Each block of 5 days is a full cycle: five different people.
      for (const block of [people.slice(0, 5), people.slice(5, 10)]) {
        expect(new Set(block).size).toBe(5);
      }
      // After 10 days everyone has served exactly twice.
      const counts = new Map<string, number>();
      for (const p of people.slice(0, 10)) counts.set(p, (counts.get(p) ?? 0) + 1);
      expect([...counts.values()]).toEqual([2, 2, 2, 2, 2]);
      // The 14 days: 3,3,3,3,2.
      const all = new Map<string, number>();
      for (const p of people) all.set(p, (all.get(p) ?? 0) + 1);
      expect([...all.values()].sort()).toEqual([2, 3, 3, 3, 3]);
      // Auto-filled assignments are marked and carry no warnings.
      expect(
        (await board(t.admin, week1)).slots.every(
          (s) => s.source === 'AUTO' && s.warnings.length === 0,
        ),
      ).toBe(true);
    });

    it('rotation is per post: a person who served one post is still first in line for another', async () => {
      const t = await team(4);
      const d = await duty(t, [
        { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 1 },
        { post: 'Roof', name: 'Day', start: '08:00', end: '16:00', manpower: 1 },
      ]);
      const sched = await newSchedule(t, d, '2026-12-01', 'DAILY');
      await fill(t.admin, sched);
      const b = await board(t.admin, sched);
      const gate = b.slots.find((s) => s.post_name === 'Gate')!.user_id;
      const roof = b.slots.find((s) => s.post_name === 'Roof')!.user_id;
      expect(gate).not.toBeNull();
      expect(roof).not.toBeNull();
      expect(gate).not.toBe(roof); // one person cannot hold two simultaneous posts
    });
  });

  describe('hard rules', () => {
    it('never assigns sick, on-break or on-leave members', async () => {
      const t = await team(6);
      const d = await duty(t, [
        { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 2 },
      ]);
      const [sick, leave] = [t.ids[1], t.ids[2]];
      await asAdmin(db);
      await db.query(
        `insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at) values
           ($1, $2, 'SICK', '2026-11-30T00:00:00Z', '2026-12-08T00:00:00Z'),
           ($1, $3, 'LEAVE', '2026-12-03T00:00:00Z', '2026-12-05T00:00:00Z')`,
        [t.gid, sick, leave],
      );
      const sched = await newSchedule(t, d);
      const r = await fill(t.admin, sched);
      expect(r.unfilled).toEqual([]);
      const b = await board(t.admin, sched);
      expect(b.slots.some((s) => s.user_id === sick)).toBe(false);
      expect(
        b.slots
          .filter((s) => s.user_id === leave)
          .every((s) => s.date < '2026-12-03' || s.date > '2026-12-04'),
      ).toBe(true);
    });

    it('respects rest hours around midnight-crossing shifts, one shift a day and the weekly limit', async () => {
      const t = await team(9, { restHours: 8, maxShiftsPerDay: 1, maxShiftsPerWeek: 4 });
      const d = await duty(t, [
        { post: 'Gate', name: 'Morning', start: '06:00', end: '14:00', manpower: 1 },
        { post: 'Gate', name: 'Evening', start: '14:00', end: '22:00', manpower: 1 },
        { post: 'Gate', name: 'Night', start: '22:00', end: '06:00', manpower: 1 },
      ]);
      const sched = await newSchedule(t, d);
      const r = await fill(t.admin, sched);
      expect(r.unfilled).toEqual([]);
      const b = await board(t.admin, sched);
      const byUser = new Map<string, Slot[]>();
      for (const s of b.slots) byUser.set(s.user_id!, [...(byUser.get(s.user_id!) ?? []), s]);
      for (const list of byUser.values()) {
        expect(list.length).toBeLessThanOrEqual(4);
        const sorted = [...list].sort((a, c) => a.starts_at.localeCompare(c.starts_at));
        for (let i = 1; i < sorted.length; i++) {
          const gapHours =
            (Date.parse(sorted[i].starts_at) - Date.parse(sorted[i - 1].ends_at)) / 3600000;
          expect(gapHours).toBeGreaterThanOrEqual(8);
        }
        const perDay = new Map<string, number>();
        for (const s of list) perDay.set(s.date, (perDay.get(s.date) ?? 0) + 1);
        expect(Math.max(...perDay.values())).toBe(1);
      }
    });

    it('respects shifts in other groups (shared schedules) and joint overlaps', async () => {
      const a = await team(4);
      const da = await duty(a, [
        { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 1 },
      ]);
      const busy = a.ids[1];
      // The busy person also works in another group on Tue 1 Dec 09:00-12:00, shared.
      const other = await team(1);
      await asAdmin(db);
      await db.query(`insert into public.group_members (group_id, user_id) values ($1, $2)`, [
        other.gid,
        busy,
      ]);
      const dOther = await duty(other, [
        { post: 'Bridge', name: 'Morning', start: '09:00', end: '12:00', manpower: 1 },
      ]);
      const sOther = await newSchedule(other, dOther, '2026-12-01', 'DAILY');
      const slot = (await board(other.admin, sOther)).slots[0];
      await asAdmin(db);
      await db.query(
        `insert into public.assignments (slot_id, schedule_id, user_id, member_group_id) values ($1, $2, $3, $4)`,
        [slot.id, sOther, busy, other.gid],
      );
      await share(sOther);
      const sched = await newSchedule(a, da, '2026-12-01', 'DAILY');
      await fill(a.admin, sched);
      expect((await board(a.admin, sched)).slots[0].user_id).not.toBe(busy);
    });

    it('only picks eligible people (selected members or tags)', async () => {
      const t = await team(5);
      await asAdmin(db);
      await db.query(
        `update public.group_members set qualification_tags = array['Armed'] where group_id = $1 and user_id = any($2::uuid[])`,
        [t.gid, [t.ids[3], t.ids[4]]],
      );
      const d = await duty(t, [
        {
          post: 'Armoury',
          name: 'Day',
          start: '08:00',
          end: '16:00',
          manpower: 1,
          restriction: { memberIds: [], tags: ['Armed'] },
        },
      ]);
      const sched = await newSchedule(t, d);
      await fill(t.admin, sched);
      const users = (await board(t.admin, sched)).slots.map((s) => s.user_id);
      expect(users.every((u) => u === t.ids[3] || u === t.ids[4])).toBe(true);
      expect(new Set(users).size).toBe(2); // they alternate
    });
  });

  describe('keeps what is already decided', () => {
    it('manual and locked assignments survive, also a re-run of everything auto-filled', async () => {
      const t = await team(6);
      const d = await duty(t, [
        { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 1 },
      ]);
      const sched = await newSchedule(t, d);
      const b0 = await board(t.admin, sched);
      const manual = order(b0)[1];
      const locked = order(b0)[3];
      await one(t.admin, `select public.apply_assignments($1, $2::jsonb)`, [
        sched,
        JSON.stringify([
          { op: 'assign', slot: manual.id, user: t.ids[5] },
          { op: 'assign', slot: locked.id, user: t.ids[4] },
          { op: 'lock', slot: locked.id },
        ]),
      ]);
      const r = await fill(t.admin, sched);
      expect(r).toMatchObject({ filled: 5, kept: 2, unfilled: [] });
      let b = await board(t.admin, sched);
      expect(b.slots.find((s) => s.id === manual.id)).toMatchObject({
        user_id: t.ids[5],
        source: 'MANUAL',
      });
      expect(b.slots.find((s) => s.id === locked.id)).toMatchObject({
        user_id: t.ids[4],
        locked: true,
      });
      // Re-run on empty slots only: nothing to do.
      expect(await fill(t.admin, sched)).toMatchObject({ filled: 0, considered: 0 });
      // Re-run including earlier auto results: manual + locked still stay, all slots stay full.
      const again = await fill(t.admin, sched, { only_empty: false });
      expect(again).toMatchObject({ filled: 5, kept: 2, unfilled: [] });
      b = await board(t.admin, sched);
      expect(b.slots.find((s) => s.id === manual.id)).toMatchObject({
        user_id: t.ids[5],
        source: 'MANUAL',
      });
      expect(b.slots.find((s) => s.id === locked.id)).toMatchObject({
        user_id: t.ids[4],
        locked: true,
      });
      expect(b.slots.every((s) => s.user_id)).toBe(true);
    });

    it('rotation counts what is kept: a manually placed person is not sent again too soon', async () => {
      const t = await team(3);
      const d = await duty(t, [
        { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 1 },
      ]);
      const sched = await newSchedule(t, d);
      const first = order(await board(t.admin, sched))[0];
      await one(t.admin, `select public.apply_assignments($1, $2::jsonb)`, [
        sched,
        JSON.stringify([{ op: 'assign', slot: first.id, user: t.ids[0] }]),
      ]);
      await fill(t.admin, sched);
      const people = order(await board(t.admin, sched)).map((s) => s.user_id);
      // Day 1 is the manual one; days 2 and 3 are the other two people (new cycle starts at day 4).
      expect(new Set(people.slice(0, 3)).size).toBe(3);
    });

    it('filters: only the chosen dates or posts are filled', async () => {
      const t = await team(5);
      const d = await duty(t, [
        { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 1 },
        { post: 'Roof', name: 'Day', start: '08:00', end: '16:00', manpower: 1 },
      ]);
      const sched = await newSchedule(t, d);
      const r = await fill(t.admin, sched, { dates: ['2026-12-02', '2026-12-03'] });
      expect(r.filled).toBe(4);
      const b = await board(t.admin, sched);
      expect(
        b.slots
          .filter((s) => s.user_id)
          .map((s) => s.date)
          .sort(),
      ).toEqual(['2026-12-02', '2026-12-02', '2026-12-03', '2026-12-03']);
      const postId = await one<string>(
        t.admin,
        `select id from public.posts where name = 'Gate' and duty_id = $1`,
        [d],
      );
      const r2 = await fill(t.admin, sched, { post_ids: [postId] });
      expect(r2.filled).toBe(5); // Gate on the 5 other days
      expect(
        (await board(t.admin, sched)).slots.filter((s) => s.post_name === 'Roof' && s.user_id)
          .length,
      ).toBe(2);
    });
  });

  describe('reporting and reproducibility', () => {
    it('reports slots it cannot fill, with the reason, and fills what it can', async () => {
      const t = await team(3);
      const d = await duty(t, [
        { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 5 },
      ]);
      const sched = await newSchedule(t, d, '2026-12-01', 'DAILY');
      const r = await fill(t.admin, sched);
      expect(r.filled).toBe(3);
      expect(r.unfilled).toHaveLength(2);
      expect(r.unfilled.every((u) => u.reason === 'ALL_BUSY')).toBe(true);
    });

    it('explains the other reasons: nobody eligible, everybody unavailable, limits', async () => {
      const t = await team(3);
      await asAdmin(db);
      const d1 = await duty(t, [
        {
          post: 'Special',
          name: 'Day',
          start: '08:00',
          end: '16:00',
          manpower: 1,
          restriction: { memberIds: [], tags: ['Nobody'] },
        },
      ]);
      const s1 = await newSchedule(t, d1, '2026-12-01', 'DAILY');
      expect((await fill(t.admin, s1)).unfilled[0].reason).toBe('NO_ELIGIBLE_MEMBERS');

      const d2 = await duty(
        t,
        [{ post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 1 }],
        '2026-12-02',
      );
      await asAdmin(db);
      await db.query(
        `insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at) select $1, user_id, 'SICK', '2026-12-02T00:00:00Z', '2026-12-04T00:00:00Z' from public.group_members where group_id = $1`,
        [t.gid],
      );
      const s2 = await newSchedule(t, d2, '2026-12-02', 'DAILY');
      expect((await fill(t.admin, s2)).unfilled[0].reason).toBe('ALL_UNAVAILABLE');

      const u = await team(2, { restHours: 0, maxShiftsPerDay: 1, maxShiftsPerWeek: 1 });
      const d3 = await duty(u, [
        { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 1 },
      ]);
      const s3 = await newSchedule(u, d3);
      const r = await fill(u.admin, s3);
      expect(r.filled).toBe(3); // each person once in the week of 30 Nov, once on Monday 7 Dec (the next week)
      expect(r.unfilled).toHaveLength(4);
      expect(r.unfilled.every((x) => x.reason === 'LIMITS_REACHED')).toBe(true);
    });

    it('the same seed gives exactly the same schedule', async () => {
      const t = await team(8);
      const d = await duty(t, [
        { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 2 },
        { post: 'Roof', name: 'Night', start: '22:00', end: '06:00', manpower: 1 },
      ]);
      const a = await newSchedule(t, d);
      const b = await newSchedule(t, d);
      await asAdmin(db);
      await db.query(`update public.schedules set seed = 12345 where id = any($1::uuid[])`, [
        [a, b],
      ]);
      await fill(t.admin, a);
      await fill(t.admin, b);
      const pick = async (id: string) =>
        order(await board(t.admin, id)).map(
          (s) => `${s.date}|${s.post_name}|${s.unit}|${s.user_id}`,
        );
      expect(await pick(a)).toEqual(await pick(b));
      // A different seed gives a different (equally valid) arrangement.
      const c = await newSchedule(t, d);
      await asAdmin(db);
      await db.query(`update public.schedules set seed = 987654321 where id = $1`, [c]);
      await fill(t.admin, c);
      expect(await pick(c)).not.toEqual(await pick(a));
    });

    it('balances the workload: nobody works much more than the others', async () => {
      const t = await team(10);
      const d = await duty(t, [
        { post: 'Gate', name: 'Morning', start: '06:00', end: '14:00', manpower: 1 },
        { post: 'Gate', name: 'Evening', start: '14:00', end: '22:00', manpower: 1 },
        { post: 'Gate', name: 'Night', start: '22:00', end: '06:00', manpower: 1 },
      ]);
      const sched = await newSchedule(t, d);
      const r = await fill(t.admin, sched);
      expect(r.unfilled).toEqual([]);
      const counts = new Map<string, number>();
      for (const s of (await board(t.admin, sched)).slots)
        counts.set(s.user_id!, (counts.get(s.user_id!) ?? 0) + 1);
      expect(counts.size).toBe(10);
      expect(Math.max(...counts.values()) - Math.min(...counts.values())).toBeLessThanOrEqual(1);
    });

    it('one undo reverts the whole auto-fill, and redo brings it back', async () => {
      const t = await team(6);
      const d = await duty(t, [
        { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 1 },
      ]);
      const sched = await newSchedule(t, d);
      const r = await fill(t.admin, sched);
      expect(r.filled).toBe(7);
      const filledState = JSON.stringify(order(await board(t.admin, sched)).map((s) => s.user_id));
      const undo = await one<{ applied: boolean; inverse: unknown[] }>(
        t.admin,
        `select public.apply_assignments($1, $2::jsonb, 'Undo')`,
        [sched, JSON.stringify(r.inverse)],
      );
      expect(undo.applied).toBe(true);
      expect((await board(t.admin, sched)).slots.every((s) => s.user_id === null)).toBe(true);
      await one(t.admin, `select public.apply_assignments($1, $2::jsonb, 'Redo')`, [
        sched,
        JSON.stringify(undo.inverse),
      ]);
      expect(JSON.stringify(order(await board(t.admin, sched)).map((s) => s.user_id))).toBe(
        filledState,
      );
    });

    it('fills the Station Security week from the spec', async () => {
      const t = await team(24);
      const d = await duty(t, [
        { post: 'Main Gate', name: 'Shift 1', start: '06:00', end: '14:00', manpower: 3 },
        { post: 'Main Gate', name: 'Shift 2', start: '14:00', end: '22:00', manpower: 3 },
        { post: 'Main Gate', name: 'Shift 3', start: '22:00', end: '06:00', manpower: 2 },
        {
          post: 'Patrol',
          name: 'Night',
          start: '22:00',
          end: '06:00',
          manpower: 4,
          rrule: 'FREQ=WEEKLY;INTERVAL=3;BYDAY=TU',
        },
      ]);
      const sched = await newSchedule(t, d);
      const r = await fill(t.admin, sched);
      expect(r).toMatchObject({ considered: 60, filled: 60, unfilled: [], problems: [] });
      const b = await board(t.admin, sched);
      expect(b.slots.every((s) => s.user_id && s.warnings.length === 0)).toBe(true);
    });
  });

  describe('who may run it', () => {
    it('needs SCHEDULE, a draft, and respects the one-editor lock', async () => {
      const t = await team(4);
      const d = await duty(t, [
        { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 1 },
      ]);
      const sched = await newSchedule(t, d);
      const member = t.ids[1];
      expect(await isForbidden(() => fill(member, sched))).toBe(true);
      const outsider = await createUser(db, '250799999999');
      expect(await isForbidden(() => fill(outsider, sched))).toBe(true);
      await expect(fill(t.admin, '00000000-0000-0000-0000-000000000000')).rejects.toThrow(
        /forbidden/,
      );
      // Another scheduler holding the draft blocks it.
      const role = await one<string>(
        t.admin,
        `select public.create_role($1, 'Sched', 3, array['SCHEDULE'])`,
        [t.gid],
      );
      await rows(t.admin, 'select public.assign_role($1, $2, $3)', [t.gid, member, role]);
      await rows(t.admin, 'select public.acquire_schedule_lock($1)', [sched]);
      await expect(fill(member, sched)).rejects.toThrow(/being edited by/);
      await rows(t.admin, 'select public.release_schedule_lock($1)', [sched]);
      expect((await fill(member, sched)).filled).toBe(7);
      await share(sched);
      await expect(fill(t.admin, sched)).rejects.toThrow(/only drafts/);
    });

    it('is audited', async () => {
      const t = await team(4);
      const d = await duty(t, [
        { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 1 },
      ]);
      const sched = await newSchedule(t, d);
      await fill(t.admin, sched);
      const actions = (
        await rows<{ action: string }>(
          t.admin,
          'select action from public.audit_log where entity_id = $1',
          [sched],
        )
      ).map((a) => a.action);
      expect(actions).toContain('schedule.autofilled');
    });
  });

  describe('performance', () => {
    it('50 posts x 3 shifts x 7 days with 500 members stays fast', async () => {
      const t = await team(500);
      const shifts: Shift[] = [];
      for (let p = 0; p < 50; p++) {
        for (const [name, start, end] of [
          ['A', '06:00', '14:00'],
          ['B', '14:00', '22:00'],
          ['C', '22:00', '06:00'],
        ]) {
          shifts.push({ post: `Post ${p}`, name, start, end, manpower: 1 });
        }
      }
      const d = await duty(t, shifts);
      const sched = await newSchedule(t, d);
      const started = Date.now();
      const r = await fill(t.admin, sched);
      const seconds = (Date.now() - started) / 1000;
      console.log(
        `auto-fill of ${r.considered} slots with 500 members took ${seconds.toFixed(2)} s (PGlite)`,
      );
      expect(r).toMatchObject({ considered: 1050, filled: 1050, unfilled: [] });
      expect(seconds).toBeLessThan(60); // PGlite (WASM) is several times slower than real Postgres
    }, 300000);
  });
});
