import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};
type RequestType = {
  id: string;
  name: string;
  kind: string;
  makes_unavailable: boolean;
  approvers: Array<{ name: string }>;
};

describe('Phase 37: kinds of request with their approvers', () => {
  let db: PGlite;
  let alice: string; // admin
  let bob: string; // will confirm training requests
  let carol: string; // member
  let dave: string; // leader with HANDLE_REQUESTS
  let erin: string; // member
  let gid: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const types = (as: string) =>
    rows<RequestType>(as, 'select * from public.list_request_types($1)', [gid]);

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
    for (const [u, p] of [
      [bob, '+250788000002'],
      [carol, '+250788000003'],
      [dave, '+250788000004'],
      [erin, '+250788000005'],
    ]) {
      await addMember(db, alice, gid, u, p);
    }
    const role = await one<string>(
      alice,
      `select public.create_role($1, 'Welfare', 2, array['HANDLE_REQUESTS'])`,
      [gid],
    );
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, dave, role]);
  });
  afterAll(async () => {
    await db.close();
  });

  describe('kinds of request', () => {
    it('a group starts with no kind of report; the admin adds the ones it needs', async () => {
      expect(await types(carol)).toEqual([]);
      await one<string>(
        alice,
        `select public.save_request_type($1, null, 'Sick', true, '{}'::uuid[])`,
        [gid],
      );
      expect((await types(carol)).map((x) => x.name)).toEqual(['Sick']);
    });

    it('only the group admin makes, changes and deletes kinds, not a leader of the settings', async () => {
      const settings = await one<string>(
        alice,
        `select public.create_role($1, 'Secretary', 3, array['MANAGE_GROUP_SETTINGS'])`,
        [gid],
      );
      await rows(alice, 'select public.assign_role($1, $2, $3)', [gid, bob, settings]);
      expect(
        await isForbidden(() =>
          rows(bob, `select public.save_request_type($1, null, 'Day off', true, '{}'::uuid[])`, [
            gid,
          ]),
        ),
      ).toBe(true);
      const dayOff = await one<string>(
        alice,
        `select public.save_request_type($1, null, 'Day off', true, '{}'::uuid[])`,
        [gid],
      );
      expect(
        await isForbidden(() => rows(bob, 'select public.delete_request_type($1)', [dayOff])),
      ).toBe(true);
      await rows(alice, 'select public.delete_request_type($1)', [dayOff]);
      expect((await types(carol)).map((x) => x.name)).toEqual(['Sick']);
      await rows(alice, 'select public.assign_role($1, $2, null)', [gid, bob]);
    });

    it('the admin adds a kind and chooses who confirms it; a member cannot', async () => {
      await one<string>(
        alice,
        `select public.save_request_type($1, null, 'Training', true, $2::uuid[])`,
        [gid, [bob]],
      );
      await one<string>(
        alice,
        `select public.save_request_type($1, null, 'Late arrival', false, '{}'::uuid[])`,
        [gid],
      );
      const t = await types(carol);
      const training = t.find((x) => x.name === 'Training')!;
      expect(training.kind).toBe('OTHER');
      expect(training.approvers.map((a) => a.name)).toEqual(['Bob']);
      expect(
        await isForbidden(() =>
          rows(carol, `select public.save_request_type($1, null, 'Party', true, '{}'::uuid[])`, [
            gid,
          ]),
        ),
      ).toBe(true);
      await expect(
        rows(alice, `select public.save_request_type($1, null, 'training', true, '{}'::uuid[])`, [
          gid,
        ]),
      ).rejects.toThrow(/already a kind/);
    });

    it('only the chosen approver (or the admin) confirms; the handlers do not', async () => {
      const training = (await types(carol)).find((x) => x.name === 'Training')!;
      const id = await one<string>(
        carol,
        `select public.create_typed_request($1, $2::date, $3::date, 'course')`,
        [training.id, day(3), day(4)],
      );
      // Dave handles requests in general, but Bob was chosen for training.
      expect(
        await isForbidden(() =>
          rows(dave, 'select public.decide_availability_request($1, true)', [id]),
        ),
      ).toBe(true);
      expect(
        (
          await rows<{ id: string }>(
            dave,
            `select * from public.list_availability_requests($1, 'inbox')`,
            [gid],
          )
        ).map((r) => r.id),
      ).not.toContain(id);
      // Bob sees it waiting for him, in his inbox and on his Home.
      const inbox = await rows<{ id: string; type_name: string }>(
        bob,
        `select * from public.list_availability_requests($1, 'inbox')`,
        [gid],
      );
      expect(inbox.find((r) => r.id === id)!.type_name).toBe('Training');
      const attention = await rows<{ kind: string; item_count: number }>(
        bob,
        'select * from public.my_attention()',
      );
      expect(attention.find((a) => a.kind === 'availability_requests')!.item_count).toBe(1);
      await rows(bob, 'select public.decide_availability_request($1, true)', [id]);
      await asAdmin(db);
      const blocked = await db.query(
        `select kind from public.member_unavailability where request_id = $1`,
        [id],
      );
      expect(blocked.rows).toEqual([{ kind: 'LEAVE' }]);
    });

    it('a kind that does not keep the person away is confirmed without blocking the days', async () => {
      const late = (await types(carol)).find((x) => x.name === 'Late arrival')!;
      const id = await one<string>(
        erin,
        `select public.create_typed_request($1, $2::date, $3::date)`,
        [late.id, day(5), day(5)],
      );
      // No approver chosen: the leaders who handle requests confirm it.
      await rows(dave, 'select public.decide_availability_request($1, true)', [id]);
      await asAdmin(db);
      expect(
        (await db.query(`select 1 from public.member_unavailability where request_id = $1`, [id]))
          .rows,
      ).toHaveLength(0);
    });

    it('the approver who asks for themselves is confirmed at once', async () => {
      const training = (await types(bob)).find((x) => x.name === 'Training')!;
      const id = await one<string>(
        bob,
        `select public.create_typed_request($1, $2::date, $3::date)`,
        [training.id, day(10), day(10)],
      );
      const [mine] = await rows<{ id: string; status: string }>(
        bob,
        `select * from public.list_availability_requests($1, 'mine')`,
        [gid],
      );
      expect(mine).toMatchObject({ id, status: 'APPROVED' });
    });
  });
});
