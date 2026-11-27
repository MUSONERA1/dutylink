import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, asAnon, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

interface Slot {
  id: string;
  post_name: string;
  shift_name: string;
  date: string;
  unit: number;
  user_id: string | null;
}
interface Board {
  status: string;
  slots: Slot[];
}
type Duty = {
  group_name: string;
  post_name: string;
  shift_name: string;
  slot_date: string;
  start_local: string;
  end_local: string;
  co_workers: Array<{ name: string; group_name: string }>;
};

describe('Phase 10: sharing, My Duties and reminders', () => {
  let db: PGlite;
  let alice: string; // admin of Station A
  let bob: string; // scheduler in Station A
  let carol: string; // member of A and B
  let dave: string; // member of A
  let erin: string; // outsider
  let gidA: string;
  let gidB: string;
  let dutyA: string;
  let dutyB: string;
  let seq = 0;
  const uniq = (p: string) => `${p} ${++seq}`;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const board = (as: string, id: string) => one<Board>(as, 'select public.get_schedule($1)', [id]);
  const apply = (as: string, id: string, ops: unknown[], reason: string | null = 'ok') =>
    one(as, 'select public.apply_assignments($1, $2::jsonb, $3)', [
      id,
      JSON.stringify(ops),
      reason,
    ]);
  const slot = (b: Board, shift: string, date: string, unit = 1, post = 'Gate') =>
    b.slots.find(
      (s) => s.shift_name === shift && s.date === date && s.unit === unit && s.post_name === post,
    )!;
  const myDuties = async (as: string, from = '2026-12-01', to = '2026-12-31') =>
    (await rows<Duty>(as, 'select * from public.my_duties($1::date, $2::date)', [from, to])).map(
      (r) => ({
        ...r,
        slot_date: (r.slot_date as unknown as Date).toISOString().slice(0, 10),
      }),
    );
  const notes = (as: string, type: string) =>
    rows<{ payload: Record<string, unknown> }>(
      as,
      'select payload from public.notifications where type = $1 order by created_at',
      [type],
    );

  async function newSchedule(as: string, group: string, duty: string, start = '2026-12-01') {
    return one<string>(as, 'select public.create_schedule($1, $2, $3::uuid[], $4, $5::date)', [
      group,
      uniq('Schedule'),
      [duty],
      'WEEKLY',
      start,
    ]);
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
    gidA = await newGroup(db, alice, 'Station A');
    await addMember(db, alice, gidA, bob, '+250788000002');
    await addMember(db, alice, gidA, carol, '+250788000003');
    await addMember(db, alice, gidA, dave, '+250788000004');
    const role = await one<string>(
      alice,
      `select public.create_role($1, 'Scheduler', 3, array['SCHEDULE'])`,
      [gidA],
    );
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gidA, bob, role]);
    gidB = await newGroup(db, dave, 'Night Patrol');
    await addMember(db, dave, gidB, carol, '+250788000003');
    await addMember(db, dave, gidB, erin, '+250788000005');

    const mk = async (as: string, gid: string) => {
      const d = await one<string>(
        as,
        `select public.create_duty($1, $2, null, '#1B3168', '2026-12-01')`,
        [gid, uniq('Duty')],
      );
      const p = await one<string>(
        as,
        `select public.create_post($1, 'Gate', null, null, 'FREQ=DAILY')`,
        [d],
      );
      await one(as, `select public.create_shift($1, 'Morning', '06:00', '14:00', 2)`, [p]);
      await one(as, `select public.create_shift($1, 'Night', '22:00', '06:00', 1)`, [p]);
      return d;
    };
    dutyA = await mk(alice, gidA);
    dutyB = await mk(dave, gidB);
  });

  afterAll(async () => {
    await db.close();
  });

  describe('before sharing', () => {
    it('counts what is missing and lists the warnings', async () => {
      const id = await newSchedule(alice, gidA, dutyA);
      const b = await board(alice, id);
      await apply(alice, id, [
        { op: 'assign', slot: slot(b, 'Morning', '2026-12-01').id, user: carol },
        { op: 'assign', slot: slot(b, 'Morning', '2026-12-01', 2).id, user: carol },
      ]);
      const check = await one<Record<string, unknown>>(alice, 'select public.pre_share_check($1)', [
        id,
      ]);
      expect(check).toMatchObject({
        total: 21,
        filled: 2,
        unfilled: 19,
        with_warnings: 1,
        over_assigned: 1,
        needs_replacement: 0,
      });
      expect((check.warnings as Array<{ name: string; codes: string[] }>)[0]).toMatchObject({
        name: 'Carol',
      });
      expect((check.warnings as Array<{ codes: string[] }>)[0].codes).toContain('OVERLAP');
    });

    it('is for schedulers only', async () => {
      const id = await newSchedule(alice, gidA, dutyA);
      for (const who of [carol, dave, erin]) {
        expect(await isForbidden(() => rows(who, 'select public.pre_share_check($1)', [id]))).toBe(
          true,
        );
        expect(await isForbidden(() => rows(who, 'select public.share_schedule($1)', [id]))).toBe(
          true,
        );
      }
      expect(await isForbidden(() => rows(bob, 'select public.pre_share_check($1)', [id]))).toBe(
        false,
      );
    });
  });

  describe('acceptance 1: after sharing all members see it, drafts stay hidden', () => {
    it('shares, notifies each assigned person once and releases the draft', async () => {
      const id = await newSchedule(alice, gidA, dutyA);
      const b = await board(alice, id);
      await apply(alice, id, [
        { op: 'assign', slot: slot(b, 'Morning', '2026-12-01').id, user: carol },
        { op: 'assign', slot: slot(b, 'Morning', '2026-12-02').id, user: carol },
        { op: 'assign', slot: slot(b, 'Night', '2026-12-01').id, user: dave },
      ]);
      // A draft is hidden from members and outsiders.
      await expect(board(carol, id)).rejects.toThrow(/forbidden/);
      expect(
        (await rows(carol, 'select * from public.list_schedules($1)', [gidA])).map((r) => r.id),
      ).not.toContain(id);

      const r = await one<{ shared: boolean; people_notified: number }>(
        alice,
        'select public.share_schedule($1)',
        [id],
      );
      expect(r).toEqual({ shared: true, people_notified: 2 });

      // The group chat gets the schedule as a table card: title, period, header and rows.
      const cards = await rows<{ body: string }>(
        alice,
        `select m.body from public.messages m join public.conversations c on c.id = m.conversation_id
          where c.group_id = $1 and m.kind = 'CARD' order by m.created_at`,
        [gidA],
      );
      const card = JSON.parse(cards.at(-1)!.body) as {
        title: string;
        subtitle: string;
        columns: string[];
        rows: string[][];
        footer: string;
      };
      expect(card.columns).toEqual(['Date', 'Post', 'Shift', 'People']);
      expect(card.subtitle).toContain('Dec');
      expect(card.footer).toBe('Shared by Alice');
      expect(card.rows.some((row) => row[1] === 'Gate' && row[3].includes('Carol'))).toBe(true);
      expect(card.rows.some((row) => row[3].includes('open'))).toBe(true);

      // Every member (not only assigned ones) can read it; outsiders cannot.
      for (const who of [bob, carol, dave]) {
        expect((await board(who, id)).status).toBe('SHARED');
        expect(
          (await rows(who, 'select * from public.list_schedules($1)', [gidA])).map((x) => x.id),
        ).toContain(id);
      }
      await expect(board(erin, id)).rejects.toThrow(/forbidden/);
      expect(
        await rows(carol, 'select * from public.schedule_slots where schedule_id = $1', [id]),
      ).not.toHaveLength(0);

      // The notifications: one per person with the number of duties and the first one.
      const forCarol = (await notes(carol, 'duty_assigned')).at(-1)!.payload;
      expect(forCarol).toMatchObject({ schedule_id: id, group_name: 'Station A', count: 2 });
      expect(forCarol.first).toMatchObject({
        post: 'Gate',
        shift: 'Morning',
        when: 'Tue 01 Dec 06:00-14:00',
      });
      const forDave = (await notes(dave, 'duty_assigned')).at(-1)!.payload;
      expect(forDave).toMatchObject({ count: 1 });
      expect(forDave.first).toMatchObject({ shift: 'Night', when: 'Tue 01 Dec 22:00-06:00' });
      expect((await notes(bob, 'duty_assigned')).length).toBe(0);
      expect((await notes(erin, 'duty_assigned')).length).toBe(0);

      // Sharing finishes the draft: no second share (edits become revisions, Phase 12).
      expect(((await apply(alice, id, [])) as { applied: boolean }).applied).toBe(true);
      await expect(rows(alice, 'select public.share_schedule($1)', [id])).rejects.toThrow(
        /only drafts/,
      );
      const actions = (
        await rows<{ action: string }>(
          alice,
          'select action from public.audit_log where entity_id = $1',
          [id],
        )
      ).map((a) => a.action);
      expect(actions).toContain('schedule.shared');
    });

    it('refuses an empty schedule, and respects the one-editor lock', async () => {
      const id = await newSchedule(alice, gidA, dutyA);
      await expect(rows(alice, 'select public.share_schedule($1)', [id])).rejects.toThrow(
        /at least one person/,
      );
      const b = await board(alice, id);
      await apply(alice, id, [
        { op: 'assign', slot: slot(b, 'Morning', '2026-12-03').id, user: dave },
      ]);
      await expect(rows(bob, 'select public.share_schedule($1)', [id])).rejects.toThrow(
        /being edited by Alice/,
      );
      await rows(alice, 'select public.release_schedule_lock($1)', [id]);
      await rows(bob, 'select public.share_schedule($1)', [id]);
      expect((await board(carol, id)).status).toBe('SHARED');
    });

    it('rotation and conflict checks now include shared schedules', async () => {
      // Carol was shared on 1 Dec 06:00-14:00 in the schedules above; a new draft sees her as busy.
      const id = await newSchedule(alice, gidA, dutyA);
      const b = await board(alice, id);
      const c = await rows<{ display_name: string; state: string }>(
        alice,
        'select * from public.get_slot_candidates($1)',
        [slot(b, 'Morning', '2026-12-01').id],
      );
      expect(c.find((x) => x.display_name === 'Carol')!.state).toBe('ASSIGNED_ELSEWHERE');
    });
  });

  describe('acceptance 2: My Duties across groups with group labels and co-workers', () => {
    it('a person in two groups sees the duties of both', async () => {
      const a = await newSchedule(alice, gidA, dutyA, '2026-12-08');
      const ba = await board(alice, a);
      await apply(alice, a, [
        { op: 'assign', slot: slot(ba, 'Morning', '2026-12-09').id, user: carol },
        { op: 'assign', slot: slot(ba, 'Morning', '2026-12-09', 2).id, user: dave },
      ]);
      await rows(alice, 'select public.share_schedule($1)', [a]);
      const b = await newSchedule(dave, gidB, dutyB, '2026-12-08');
      const bb = await board(dave, b);
      await apply(dave, b, [
        { op: 'assign', slot: slot(bb, 'Night', '2026-12-10').id, user: carol },
        { op: 'assign', slot: slot(bb, 'Morning', '2026-12-10').id, user: erin },
      ]);
      await rows(dave, 'select public.share_schedule($1)', [b]);

      const mine = await myDuties(carol, '2026-12-08', '2026-12-14');
      expect(mine.map((d) => [d.group_name, d.slot_date, d.shift_name])).toEqual([
        ['Station A', '2026-12-09', 'Morning'],
        ['Night Patrol', '2026-12-10', 'Night'],
      ]);
      expect(mine[0]).toMatchObject({ start_local: '06:00', end_local: '14:00' });
      expect(mine[1]).toMatchObject({ start_local: '22:00', end_local: '06:00' });
      // Co-workers on the same shift (no phone numbers anywhere in the answer).
      expect(mine[0].co_workers).toEqual([
        expect.objectContaining({ name: 'Dave', group_name: 'Station A' }),
      ]);
      expect(mine[1].co_workers).toEqual([]);
      expect(JSON.stringify(mine)).not.toMatch(/\+?2507880000/);
    });

    it('shows only my own duties from shared schedules, within the range', async () => {
      const d = await newSchedule(alice, gidA, dutyA, '2026-12-15');
      const b = await board(alice, d);
      await apply(alice, d, [
        { op: 'assign', slot: slot(b, 'Morning', '2026-12-16').id, user: carol },
      ]);
      // Still a draft: not in My Duties.
      expect((await myDuties(carol, '2026-12-15', '2026-12-21')).length).toBe(0);
      await rows(alice, 'select public.share_schedule($1)', [d]);
      expect((await myDuties(carol, '2026-12-15', '2026-12-21')).length).toBe(1);
      expect((await myDuties(carol, '2026-12-17', '2026-12-21')).length).toBe(0);
      expect((await myDuties(bob, '2026-12-15', '2026-12-21')).length).toBe(0);
      expect((await myDuties(erin, '2026-12-15', '2026-12-21')).length).toBe(0);
    });

    it('validates the range and needs a signed-in user', async () => {
      await expect(myDuties(carol, '2026-12-10', '2026-12-01')).rejects.toThrow(/at most 92 days/);
      await expect(myDuties(carol, '2026-01-01', '2026-12-31')).rejects.toThrow(/at most 92 days/);
      await asAnon(db);
      await expect(
        db.query(`select * from public.my_duties('2026-12-01', '2026-12-02')`),
      ).rejects.toThrow(/permission denied/);
    });

    it('collects the shared duties created above', async () => {
      expect((await myDuties(carol, '2026-12-01', '2026-12-31')).length).toBeGreaterThan(0);
    });
  });

  describe('acceptance 3: reminders at the right local time', () => {
    let id: string;
    let assignment: string;
    beforeAll(async () => {
      // Dave works Wed 23 Dec 06:00-14:00 (group time UTC+2 = 04:00Z).
      id = await newSchedule(alice, gidA, dutyA, '2026-12-22');
      const b = await board(alice, id);
      await apply(alice, id, [
        { op: 'assign', slot: slot(b, 'Morning', '2026-12-23').id, user: dave },
      ]);
      await rows(alice, 'select public.share_schedule($1)', [id]);
      await asAdmin(db);
      assignment = (
        await db.query<{ id: string }>(
          `select a.id from public.assignments a where a.schedule_id = $1`,
          [id],
        )
      ).rows[0].id;
    });
    const run = async (now: string) => {
      await asAdmin(db);
      return (
        await db.query<{ n: number }>(`select private.send_duty_reminders($1::timestamptz) as n`, [
          now,
        ])
      ).rows[0].n;
    };
    const reminders = async () => {
      await asAdmin(db);
      return (
        await db.query<{ kind: string }>(
          `select kind from public.duty_reminders where assignment_id = $1 order by kind`,
          [assignment],
        )
      ).rows.map((r) => r.kind);
    };

    it('nothing before 20:00 the evening before (group time)', async () => {
      expect(await run('2026-12-22T17:59:00Z')).toBe(0); // 19:59 in Kigali
      expect(await reminders()).toEqual([]);
    });

    it('the evening reminder at 20:00 local, once', async () => {
      expect(await run('2026-12-22T18:00:00Z')).toBe(1);
      expect(await run('2026-12-22T18:05:00Z')).toBe(0); // not twice
      expect(await reminders()).toEqual(['EVENING']);
      const n = await notes(dave, 'duty_reminder');
      expect(n[0].payload).toMatchObject({
        kind: 'EVENING',
        post: 'Gate',
        shift: 'Morning',
        group_name: 'Station A',
        when: 'Wed 23 Dec 06:00-14:00',
      });
    });

    it('the one-hour reminder, once', async () => {
      expect(await run('2026-12-23T02:59:00Z')).toBe(0); // 04:59 local, duty starts 06:00 local... one hour before is 05:00
      expect(await run('2026-12-23T03:00:00Z')).toBe(1);
      expect(await run('2026-12-23T03:30:00Z')).toBe(0);
      expect(await reminders()).toEqual(['EVENING', 'HOUR']);
      expect((await notes(dave, 'duty_reminder')).map((x) => x.payload.kind)).toEqual([
        'EVENING',
        'HOUR',
      ]);
    });

    it('nothing for duties that already started', async () => {
      expect(await run('2026-12-23T05:00:00Z')).toBe(0);
    });

    it('follows each person settings (hour, off) and the group time zone', async () => {
      const t = await newGroup(db, alice, 'Paris');
      await rows(alice, `select public.update_group($1, null, null, 'Europe/Paris')`, [t]);
      await addMember(db, alice, t, erin, '+250788000005');
      const d = await one<string>(
        alice,
        `select public.create_duty($1, 'D', null, '#1B3168', '2026-12-01')`,
        [t],
      );
      const p = await one<string>(
        alice,
        `select public.create_post($1, 'Gate', null, null, 'FREQ=DAILY')`,
        [d],
      );
      await one(alice, `select public.create_shift($1, 'Early', '07:00', '15:00', 1)`, [p]);
      const s = await newSchedule(alice, t, d, '2026-12-22');
      const bd = await board(alice, s);
      await apply(alice, s, [
        { op: 'assign', slot: bd.slots.find((x) => x.date === '2026-12-23')!.id, user: erin },
      ]);
      await rows(alice, 'select public.share_schedule($1)', [s]);

      // Erin wants the evening reminder at 18:00 and no hour-before reminder.
      await rows(erin, 'select public.set_reminder_settings(true, 18, false)');
      expect(await run('2026-12-22T16:59:00Z')).toBe(0); // 17:59 in Paris (UTC+1)
      expect(await run('2026-12-22T17:00:00Z')).toBe(1);
      expect(await run('2026-12-23T05:30:00Z')).toBe(0); // within the hour before 07:00 local, but switched off
      // Switched off entirely.
      await rows(erin, 'select public.set_reminder_settings(false, 20, false)');
    });

    it('cancelled when the assignment changes', async () => {
      const later = await newSchedule(alice, gidA, dutyA, '2026-12-29');
      const b = await board(alice, later);
      await apply(alice, later, [
        { op: 'assign', slot: slot(b, 'Morning', '2026-12-30').id, user: dave },
      ]);
      await rows(alice, 'select public.share_schedule($1)', [later]);
      await asAdmin(db);
      const a1 = (
        await db.query<{ id: string }>(`select id from public.assignments where schedule_id = $1`, [
          later,
        ])
      ).rows[0].id;
      expect(await run('2026-12-29T18:00:00Z')).toBe(1);
      // Edit after sharing is handled by revisions (Phase 12); removing the assignment drops its reminders.
      await asAdmin(db);
      await db.query(`delete from public.assignments where id = $1`, [a1]);
      expect(
        (await db.query(`select 1 from public.duty_reminders where assignment_id = $1`, [a1])).rows,
      ).toHaveLength(0);
      expect(await run('2026-12-30T03:30:00Z')).toBe(0);
    });

    it('drafts never send reminders', async () => {
      const dr = await newSchedule(alice, gidA, dutyA, '2027-01-05');
      const b = await board(alice, dr);
      await apply(alice, dr, [
        { op: 'assign', slot: slot(b, 'Morning', '2027-01-06').id, user: dave },
      ]);
      expect(await run('2027-01-05T18:00:00Z')).toBe(0);
      expect(await run('2027-01-06T03:30:00Z')).toBe(0);
    });
  });

  describe('reminder settings', () => {
    it('defaults, saves and validates', async () => {
      expect(await one(bob, 'select public.get_reminder_settings()')).toEqual({
        evening_enabled: true,
        evening_hour: 20,
        hour_before_enabled: true,
      });
      await rows(bob, 'select public.set_reminder_settings(false, 19, true)');
      expect(await one(bob, 'select public.get_reminder_settings()')).toEqual({
        evening_enabled: false,
        evening_hour: 19,
        hour_before_enabled: true,
      });
      await expect(
        rows(bob, 'select public.set_reminder_settings(true, 24, true)'),
      ).rejects.toThrow(/0 to 23/);
      // Settings are private.
      expect(await rows(carol, 'select * from public.reminder_settings')).toHaveLength(0);
      expect(await rows(bob, 'select * from public.reminder_settings')).toHaveLength(1);
      await expect(
        rows(bob, 'update public.reminder_settings set evening_hour = 1'),
      ).rejects.toThrow(/permission denied/);
    });
  });
});
