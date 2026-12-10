import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

type Req = {
  id: string;
  display_name: string;
  kind: string;
  status: string;
  decision_comment: string | null;
  decided_by_name: string | null;
  medical_path: string | null;
  starts_on: Date;
};

/** A date offset from today as YYYY-MM-DD (the checks use the real clock). */
const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

describe('Phase 7: member status and request workflow', () => {
  let db: PGlite;
  let alice: string; // group admin
  let bob: string; // Welfare leader: HANDLE_REQUESTS only
  let carol: string; // scheduler: SCHEDULE only (no HANDLE_REQUESTS)
  let dave: string; // member
  let erin: string; // member
  let frank: string; // outsider
  let gid: string;
  let dutyId: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  // Groups made before phase 52 had Sick and Break; the workflow is checked with those two kinds,
  // sent the only way left: with a kind (form) of the group.
  const kinds: Record<string, string> = {};
  const request = (
    as: string,
    kind: string,
    from: string,
    to: string,
    note: string | null = null,
    medical: string | null = null,
  ) =>
    one<string>(as, 'select public.create_typed_request($1, $2::date, $3::date, $4, $5)', [
      kinds[kind] ?? '00000000-0000-0000-0000-000000000000',
      from,
      to,
      note,
      medical,
    ]);
  const decide = (as: string, id: string, approve: boolean, comment: string | null = null) =>
    rows(as, 'select public.decide_availability_request($1, $2, $3)', [id, approve, comment]);
  const inbox = (as: string) =>
    rows<Req>(as, `select * from public.list_availability_requests($1, 'inbox')`, [gid]);
  const mine = (as: string) =>
    rows<Req>(as, `select * from public.list_availability_requests($1, 'mine')`, [gid]);
  const status = (as: string) =>
    one<{
      status: string;
      pending_request_id: string | null;
      request_id: string | null;
      back_requested: boolean;
    }>(as, 'select public.my_status($1)', [gid]);
  const notes = (as: string, type: string) =>
    rows<{ payload: Record<string, unknown> }>(
      as,
      'select payload from public.notifications where type = $1',
      [type],
    );

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    dave = await createUser(db, '250788000004');
    erin = await createUser(db, '250788000005');
    frank = await createUser(db, '250788000006');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [dave, 'Dave'],
      [erin, 'Erin'],
      [frank, 'Frank'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Station A');
    for (const [u, p] of [
      [bob, '+250788000002'],
      [carol, '+250788000003'],
      [dave, '+250788000004'],
      [erin, '+250788000005'],
    ]) {
      await addMember(db, alice, gid, u, p);
    }
    const welfare = await one<string>(
      alice,
      `select public.create_role($1, 'Welfare', 2, array['HANDLE_REQUESTS'])`,
      [gid],
    );
    const sched = await one<string>(
      alice,
      `select public.create_role($1, 'Scheduler', 3, array['SCHEDULE'])`,
      [gid],
    );
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, bob, welfare]);
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, carol, sched]);
    await asAdmin(db);
    for (const [name, kind] of [
      ['Sick', 'SICK'],
      ['Break', 'BREAK'],
    ]) {
      const made = await db.query<{ id: string }>(
        'insert into public.request_types (group_id, name, kind) values ($1, $2, $3) returning id',
        [gid, name, kind],
      );
      kinds[kind] = made.rows[0].id;
    }
    dutyId = await one<string>(
      alice,
      `select public.create_duty($1, 'Gate duty', null, '#1B3168', $2::date)`,
      [gid, day(-5)],
    );
    const p = await one<string>(
      alice,
      `select public.create_post($1, 'Gate', null, null, 'FREQ=DAILY')`,
      [dutyId],
    );
    await one(alice, `select public.create_shift($1, 'Day', '08:00', '16:00', 2)`, [p]);
  });

  afterAll(async () => {
    await db.close();
  });

  describe('asking', () => {
    it('a member asks for a break; the handlers are told and the member sees it waiting', async () => {
      const id = await request(dave, 'BREAK', day(3), day(5), 'Family event');
      expect(await status(dave)).toMatchObject({ status: 'NORMAL', pending_request_id: id });
      const [row] = await mine(dave);
      expect(row).toMatchObject({ kind: 'BREAK', status: 'PENDING', display_name: 'Dave' });
      expect((await notes(bob, 'request_new'))[0].payload).toMatchObject({
        name: 'Dave',
        kind: 'BREAK',
        request_id: id,
      });
      // The admin handles requests too; Carol (scheduler only) is not told, and Dave is not told about himself.
      expect((await notes(alice, 'request_new')).length).toBe(1);
      expect((await notes(carol, 'request_new')).length).toBe(0);
      expect((await notes(dave, 'request_new')).length).toBe(0);
      await rows(dave, 'select public.cancel_availability_request($1)', [id]);
    });

    it('validates the dates, the kind and overlaps', async () => {
      await expect(request(dave, 'VACATION', day(3), day(5))).rejects.toThrow(/forbidden/);
      await expect(request(dave, 'BREAK', day(5), day(3))).rejects.toThrow(/before the start/);
      await expect(request(dave, 'BREAK', day(-9), day(-5))).rejects.toThrow(/already over/);
      await expect(request(dave, 'BREAK', day(1), day(900))).rejects.toThrow(/at most a year/);
      const id = await request(dave, 'SICK', day(10), day(12));
      await expect(request(dave, 'BREAK', day(12), day(14))).rejects.toThrow(
        /already have a request/,
      );
      await rows(dave, 'select public.cancel_availability_request($1)', [id]);
      // Cancelled requests do not block new ones.
      const again = await request(dave, 'SICK', day(10), day(12));
      await rows(dave, 'select public.cancel_availability_request($1)', [again]);
    });

    it('outsiders cannot ask', async () => {
      expect(await isForbidden(() => request(frank, 'SICK', day(1), day(2)))).toBe(true);
    });

    it('people who handle requests themselves are approved at once', async () => {
      const id = await request(bob, 'SICK', day(20), day(22));
      const [row] = await mine(bob);
      expect(row).toMatchObject({ id, status: 'APPROVED' });
      await asAdmin(db);
      const u = await db.query(`select 1 from public.member_unavailability where request_id = $1`, [
        id,
      ]);
      expect(u.rows).toHaveLength(1);
      await rows(bob, 'select public.end_availability_request($1)', [id]);
    });
  });

  describe('acceptance 1: an approved break makes the member unavailable on those dates', () => {
    it('the Welfare leader approves; the picker, auto-fill and the schedulers know', async () => {
      const from = day(7);
      const to = day(9);
      const sched = await one<string>(
        alice,
        'select public.create_schedule($1, $2, $3::uuid[], $4, $5::date)',
        [gid, 'Week', [dutyId], 'WEEKLY', day(6)],
      );
      const board = await one<{ slots: Array<{ id: string; date: string; unit: number }> }>(
        alice,
        'select public.get_schedule($1)',
        [sched],
      );
      const onDay = (d: string, unit = 1) =>
        board.slots.find((s) => String(s.date).startsWith(d) && s.unit === unit)!;
      // Dave is already on the board for the first day of the break.
      await one(alice, `select public.apply_assignments($1, $2::jsonb)`, [
        sched,
        JSON.stringify([{ op: 'assign', slot: onDay(from).id, user: dave }]),
      ]);

      const id = await request(dave, 'BREAK', from, to, 'Family event');
      // Before approval nothing changes.
      let cand = await rows<{ display_name: string; state: string }>(
        alice,
        'select * from public.get_slot_candidates($1)',
        [onDay(day(8)).id],
      );
      expect(cand.find((c) => c.display_name === 'Dave')!.state).toBe('AVAILABLE');

      await decide(bob, id, true, 'Enjoy');
      expect((await mine(dave))[0]).toMatchObject({
        status: 'APPROVED',
        decision_comment: 'Enjoy',
        decided_by_name: 'Bob',
      });
      expect(await status(dave)).toMatchObject({ status: 'NORMAL' }); // starts in a week
      // The member is told.
      expect((await notes(dave, 'request_decided'))[0].payload).toMatchObject({
        approved: true,
        comment: 'Enjoy',
      });

      // Unavailable on the break days, available the day after.
      for (const d of [from, day(8), to]) {
        cand = await rows(alice, 'select * from public.get_slot_candidates($1)', [onDay(d, 2).id]);
        expect(cand.find((c) => c.display_name === 'Dave')!.state).toBe('UNAVAILABLE');
      }
      cand = await rows(alice, 'select * from public.get_slot_candidates($1)', [onDay(day(10)).id]);
      expect(cand.find((c) => c.display_name === 'Dave')!.state).toBe('AVAILABLE');
      cand = await rows(alice, 'select * from public.get_slot_candidates($1)', [onDay(day(6)).id]);
      expect(cand.find((c) => c.display_name === 'Dave')!.state).toBe('AVAILABLE'); // the day before

      // His existing assignment needs a replacement and the scheduler is alerted.
      const after = await one<{ slots: Array<{ id: string; needs_replacement: boolean }> }>(
        alice,
        'select public.get_schedule($1)',
        [sched],
      );
      expect(after.slots.find((s) => s.id === onDay(from).id)!.needs_replacement).toBe(true);
      expect((await notes(carol, 'needs_replacement')).length).toBe(1);

      // Auto-fill skips him for the whole break.
      const fill = await one<{ filled: number }>(
        alice,
        `select public.auto_fill_schedule($1, '{}')`,
        [sched],
      );
      expect(fill.filled).toBeGreaterThan(0);
      const done = await one<{ slots: Array<{ date: string; user_id: string | null }> }>(
        alice,
        'select public.get_schedule($1)',
        [sched],
      );
      expect(
        done.slots.filter(
          (s) => [from, day(8), to].some((d) => String(s.date).startsWith(d)) && s.user_id === dave,
        ).length,
      ).toBe(1); // only the manual one on `from`
    });

    it('on the break days the member status is the break; after the end it is Normal again by itself', async () => {
      const id = await request(erin, 'SICK', day(0), day(2), 'Fever');
      await decide(bob, id, true);
      expect(await status(erin)).toMatchObject({ status: 'SICK', request_id: id });
      // The daily job closes finished requests.
      await asAdmin(db);
      await db.query(
        `update public.availability_requests set starts_on = current_date - 5, ends_on = current_date - 3 where id = $1`,
        [id],
      );
      const closed = (await db.query<{ n: number }>(`select private.end_expired_requests() as n`))
        .rows[0].n;
      expect(closed).toBeGreaterThanOrEqual(1);
      expect(await status(erin)).toMatchObject({ status: 'NORMAL' });
      expect((await mine(erin))[0].status).toBe('ENDED');
      expect((await notes(erin, 'request_ended')).length).toBe(1);
      await asAdmin(db);
      expect(
        (await db.query<{ n: number }>(`select private.end_expired_requests() as n`)).rows[0].n,
      ).toBe(0);
    });
  });

  describe('acceptance 2: only people with HANDLE_REQUESTS decide; attachments are private', () => {
    it('a scheduler without HANDLE_REQUESTS, members and outsiders cannot approve, reject or read the inbox', async () => {
      const id = await request(erin, 'BREAK', day(30), day(31));
      for (const who of [carol, dave, frank]) {
        expect(await isForbidden(() => decide(who, id, true))).toBe(true);
        expect(await isForbidden(() => decide(who, id, false))).toBe(true);
      }
      // Members who may not confirm see an empty inbox (phase 37: approvers need no
      // HANDLE_REQUESTS); the outsider is refused.
      for (const who of [carol, dave]) {
        expect(await inbox(who)).toEqual([]);
        expect(await one<number>(who, 'select public.pending_request_count($1)', [gid])).toBe(0);
      }
      expect(await isForbidden(() => inbox(frank))).toBe(true);
      // They also cannot read other people's requests straight from the table.
      expect(await rows(carol, 'select * from public.availability_requests')).toHaveLength(0);
      expect(
        await rows(dave, 'select * from public.availability_requests where user_id = $1', [erin]),
      ).toHaveLength(0);
      expect(
        (await rows(erin, 'select * from public.availability_requests')).length,
      ).toBeGreaterThan(0);
      expect(await rows(frank, 'select * from public.availability_requests')).toHaveLength(0);
      // The handlers see it, and the count.
      expect((await inbox(bob)).find((r) => r.id === id)).toBeDefined();
      expect(
        await one<number>(bob, 'select public.pending_request_count($1)', [gid]),
      ).toBeGreaterThanOrEqual(1);
      await decide(bob, id, false, 'We are short that week');
      expect((await mine(erin)).find((r) => r.id === id)).toMatchObject({
        status: 'REJECTED',
        decision_comment: 'We are short that week',
      });
      expect((await notes(erin, 'request_decided')).at(-1)!.payload).toMatchObject({
        approved: false,
      });
      // Rejected requests make nobody unavailable.
      await asAdmin(db);
      expect(
        (await db.query(`select 1 from public.member_unavailability where request_id = $1`, [id]))
          .rows,
      ).toHaveLength(0);
    });

    it('an answered request cannot be answered again, and nobody decides their own', async () => {
      const id = await request(erin, 'BREAK', day(40), day(41));
      await decide(bob, id, true);
      await expect(decide(bob, id, false)).rejects.toThrow(/already answered/);
      await expect(decide(alice, id, true)).rejects.toThrow(/already answered/);
      await rows(bob, 'select public.end_availability_request($1)', [id]);
      // Only people who handle requests make requests of their own go through at once, so nobody
      // is ever left to decide their own request.
      const own = await request(bob, 'BREAK', day(50), day(51));
      await expect(decide(bob, own, true)).rejects.toThrow(/already answered|your own/);
    });

    it('members see and change only their own requests', async () => {
      const id = await request(dave, 'SICK', day(60), day(61));
      expect((await mine(erin)).map((r) => r.id)).not.toContain(id);
      expect(
        await isForbidden(() => rows(erin, 'select public.cancel_availability_request($1)', [id])),
      ).toBe(true);
      await rows(dave, 'select public.cancel_availability_request($1)', [id]);
      await expect(
        rows(dave, 'select public.cancel_availability_request($1)', [id]),
      ).rejects.toThrow(/waits for an answer/);
    });

    it('medical notes: the owner and handlers read them, nobody else', async () => {
      const path = `${gid}/${dave}/note.jpg`;
      // Only the owner uploads, into their own folder of their own group.
      await asAdmin(db);
      await db.query(`select set_config('request.jwt.claim.sub', $1, false)`, [dave]);
      await db.query('set role authenticated');
      await db.query(`insert into storage.objects (bucket_id, name) values ('medical-notes', $1)`, [
        path,
      ]);
      await expect(
        db.query(`insert into storage.objects (bucket_id, name) values ('medical-notes', $1)`, [
          `${gid}/${erin}/x.jpg`,
        ]),
      ).rejects.toThrow();
      const seeAs = async (who: string) => {
        await asAdmin(db);
        await db.query(`select set_config('request.jwt.claim.sub', $1, false)`, [who]);
        await db.query('set role authenticated');
        return (
          await db.query(`select name from storage.objects where bucket_id = 'medical-notes'`)
        ).rows.length;
      };
      expect(await seeAs(dave)).toBe(1);
      expect(await seeAs(bob)).toBe(1); // handles requests
      expect(await seeAs(alice)).toBe(1); // group admin
      expect(await seeAs(erin)).toBe(0); // other member
      expect(await seeAs(carol)).toBe(0); // scheduler, but not a handler
      expect(await seeAs(frank)).toBe(0);
      // The request can only point at the person's own folder.
      await expect(
        request(dave, 'SICK', day(70), day(71), 'x', `${gid}/${erin}/note.jpg`),
      ).rejects.toThrow(/uploaded by you/);
      const id = await request(dave, 'SICK', day(70), day(71), 'x', path);
      expect((await inbox(bob)).find((r) => r.id === id)!.medical_path).toBe(path);
      await rows(dave, 'select public.cancel_availability_request($1)', [id]);
    });
  });

  describe('"I am back"', () => {
    it('the member asks, a handler confirms, and the unavailability stops now', async () => {
      const id = await request(dave, 'SICK', day(0), day(6), 'Malaria');
      await decide(bob, id, true);
      expect(await status(dave)).toMatchObject({
        status: 'SICK',
        request_id: id,
        back_requested: false,
      });
      await rows(dave, 'select public.i_am_back($1)', [id]);
      expect(await status(dave)).toMatchObject({ status: 'SICK', back_requested: true });
      expect((await notes(bob, 'request_back'))[0].payload).toMatchObject({ name: 'Dave' });
      expect(
        await one<number>(bob, 'select public.pending_request_count($1)', [gid]),
      ).toBeGreaterThanOrEqual(1);
      // Only handlers confirm.
      expect(
        await isForbidden(() => rows(dave, 'select public.end_availability_request($1)', [id])),
      ).toBe(true);
      expect(
        await isForbidden(() => rows(carol, 'select public.end_availability_request($1)', [id])),
      ).toBe(true);
      await rows(bob, `select public.end_availability_request($1, 'Welcome back')`, [id]);
      expect(await status(dave)).toMatchObject({ status: 'NORMAL' });
      expect((await mine(dave))[0]).toMatchObject({ status: 'ENDED' });
      // He can be scheduled again right away.
      await asAdmin(db);
      const open = await db.query(
        `select 1 from public.member_unavailability where request_id = $1 and ends_at > now()`,
        [id],
      );
      expect(open.rows).toHaveLength(0);
      expect((await notes(dave, 'request_ended')).at(-1)!.payload).toMatchObject({ early: true });
    });

    it('a status that has not started yet is simply taken away', async () => {
      const id = await request(erin, 'BREAK', day(80), day(82));
      await decide(bob, id, true);
      await rows(bob, 'select public.end_availability_request($1)', [id]);
      await asAdmin(db);
      expect(
        (await db.query(`select 1 from public.member_unavailability where request_id = $1`, [id]))
          .rows,
      ).toHaveLength(0);
    });

    it('only a running status can be ended or reported back', async () => {
      const id = await request(erin, 'BREAK', day(90), day(91));
      await expect(rows(erin, 'select public.i_am_back($1)', [id])).rejects.toThrow(
        /no running status/,
      );
      await expect(rows(bob, 'select public.end_availability_request($1)', [id])).rejects.toThrow(
        /running status/,
      );
      await rows(erin, 'select public.cancel_availability_request($1)', [id]);
    });
  });

  describe('audit', () => {
    it('records requests and decisions', async () => {
      const actions = (
        await rows<{ action: string }>(
          alice,
          `select distinct action from public.audit_log where action like 'request.%'`,
        )
      ).map((a) => a.action);
      expect(actions).toEqual(
        expect.arrayContaining([
          'request.created',
          'request.approved',
          'request.rejected',
          'request.cancelled',
          'request.ended_early',
        ]),
      );
    });
  });
});
