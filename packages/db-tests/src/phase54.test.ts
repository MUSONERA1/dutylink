import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

type Answer = { label: string; type: string; value: string };
type Req = {
  id: string;
  status: string;
  type_id: string;
  answers: Answer[];
  received_at: string | null;
  decision_comment: string | null;
  feedback: Array<{ name: string; body: string }>;
};
type Form = {
  id: string;
  name: string;
  active: boolean;
  from_community: boolean;
  fields: unknown[];
};

describe('Phase 54: advanced forms, received and feedback, forms from the community', () => {
  let db: PGlite;
  let alice: string; // group admin, community admin
  let bob: string; // member who applies
  let carol: string; // member
  let gid: string;
  let other: string; // second group of the community
  let community: string;
  let leave: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const forms = (as: string, group = gid) =>
    rows<Form>(as, 'select * from public.list_request_types($1)', [group]);
  const save = (name: string, fields: unknown, days = false) =>
    one<string>(
      alice,
      'select public.save_request_type($1, null, $2, false, $3::uuid[], true, null, $4, $5::jsonb)',
      [gid, name, [], days, JSON.stringify(fields)],
    );
  const apply = (as: string, type: string, answers: Record<string, unknown>) =>
    one<string>(as, 'select public.create_typed_request($1, null, null, null, null, $2::jsonb)', [
      type,
      JSON.stringify(answers),
    ]);
  const inbox = (as: string, group = gid) =>
    rows<Req>(as, `select * from public.list_availability_requests($1, 'inbox')`, [group]);
  const mine = (as: string) =>
    rows<Req>(as, `select * from public.list_availability_requests($1, 'mine')`, [gid]);

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
    ]) {
      await setName(db, id, name);
    }
    await asAdmin(db);
    await db.query(`update public.profiles set username = 'bob.k' where id = $1`, [bob]);
    gid = await newGroup(db, alice, 'Station A');
    other = await newGroup(db, alice, 'Station B');
    await addMember(db, alice, gid, bob, '+250788000002');
    await addMember(db, alice, gid, carol, '+250788000003');
  });
  afterAll(async () => {
    await db.close();
  });

  it('the server fills in the full name, member ID and phone; text blocks ask nothing', async () => {
    leave = await save('Leave', [
      { id: 'intro', label: 'Fill this in before Friday.', type: 'SECTION', required: true },
      { id: 'name', label: 'Full names', type: 'FULL_NAME', required: true },
      { id: 'uid', label: 'User ID', type: 'MEMBER_ID' },
      { id: 'tel', label: 'Phone', type: 'PHONE' },
      { id: 'at', label: 'Leaving at', type: 'TIME', required: true },
      { id: 'why', label: 'Body', type: 'LONG_TEXT' },
      { id: 'kit', label: 'Taking', type: 'MULTI_CHOICE', options: ['Radio', 'Torch', 'Boots'] },
    ]);
    const [f] = await forms(bob);
    // Filled in or nothing to answer: never "must be answered".
    expect((f.fields as Array<{ required: boolean }>).map((x) => x.required)).toEqual([
      false,
      false,
      false,
      false,
      true,
      false,
      false,
    ]);
    await expect(apply(bob, leave, { at: '25:00' })).rejects.toThrow(/a time like 14:30/);
    await expect(apply(bob, leave, { at: '07:30', kit: ['Gun'] })).rejects.toThrow(
      /one of its choices/,
    );
    const id = await apply(bob, leave, {
      name: 'Somebody else',
      at: '07:30',
      kit: ['Boots', 'Radio', 'Boots'],
    });
    const [r] = (await inbox(alice)).filter((x) => x.id === id);
    expect(r.answers.map((a) => [a.label, a.value])).toEqual([
      ['Full names', 'Bob'],
      ['User ID', '@bob.k'],
      ['Phone', '+250788000002'],
      ['Leaving at', '07:30'],
      ['Taking', 'Radio\nBoots'],
    ]);
  });

  it('received: the member sees it arrived; then feedback and a decision', async () => {
    const [r] = await inbox(alice);
    expect(r.received_at).toBeNull();
    expect(
      await isForbidden(() => rows(carol, 'select public.mark_request_received($1)', [r.id])),
    ).toBe(true);
    await rows(alice, 'select public.mark_request_received($1)', [r.id]);
    const [m] = await mine(bob);
    expect(m.status).toBe('PENDING');
    expect(m.received_at).not.toBeNull();

    await expect(
      rows(alice, 'select public.send_request_feedback($1, $2)', [r.id, '  ']),
    ).rejects.toThrow(/write the feedback/);
    expect(
      await isForbidden(() =>
        rows(carol, 'select public.send_request_feedback($1, $2)', [r.id, 'Hi']),
      ),
    ).toBe(true);
    await rows(alice, 'select public.send_request_feedback($1, $2)', [
      r.id,
      'Bring the form signed.',
    ]);
    await rows(alice, 'select public.decide_availability_request($1, false, $2)', [
      r.id,
      'Not this week',
    ]);
    await rows(alice, 'select public.send_request_feedback($1, $2)', [r.id, 'Try next week.']);
    const [after] = await mine(bob);
    expect(after).toMatchObject({ status: 'REJECTED', decision_comment: 'Not this week' });
    expect(after.feedback.map((f) => [f.name, f.body])).toEqual([
      ['Alice', 'Bring the form signed.'],
      ['Alice', 'Try next week.'],
    ]);
    await expect(rows(alice, 'select public.mark_request_received($1)', [r.id])).rejects.toThrow(
      /already answered/,
    );
    const notes = await rows<{ type: string }>(
      bob,
      `select type from public.notifications where type in ('request_received', 'request_feedback', 'request_decided') order by created_at`,
    );
    expect(notes.map((n) => n.type)).toEqual([
      'request_received',
      'request_feedback',
      'request_decided',
      'request_feedback',
    ]);
  });

  it('a closed form stays listed and cannot be sent', async () => {
    await rows(
      alice,
      `select public.save_request_type($1, $2, 'Leave', false, '{}'::uuid[], false, null, false, $3::jsonb)`,
      [gid, leave, JSON.stringify([{ id: 'at', label: 'Leaving at', type: 'TIME' }])],
    );
    expect((await forms(bob)).find((f) => f.id === leave)!.active).toBe(false);
    await expect(apply(bob, leave, {})).rejects.toThrow(/not used any more/);
  });

  describe('forms from the community', () => {
    let item: string;

    beforeAll(async () => {
      community = await one<string>(alice, `select public.create_community('Police', null)`);
      await asAdmin(db);
      await db.query('update public.groups set community_id = $1 where id = any($2::uuid[])', [
        community,
        [gid, other],
      ]);
    });

    it('the community admin makes a form and gives it to groups: each gets its own copy', async () => {
      expect(
        await isForbidden(() =>
          rows(
            bob,
            `select public.create_library_form($1, 'Equipment', null, false, false, '[]'::jsonb, $2::uuid[])`,
            [community, [gid]],
          ),
        ),
      ).toBe(true);
      item = await one<string>(
        alice,
        `select public.create_library_form($1, 'Equipment', 'Boots and tools', false, true, $2::jsonb, $3::uuid[])`,
        [
          community,
          JSON.stringify([{ id: 'what', label: 'What?', type: 'TEXT', required: true }]),
          [gid],
        ],
      );
      const copy = (await forms(bob)).find((f) => f.name === 'Equipment')!;
      expect(copy).toMatchObject({ from_community: true, active: true });
      expect(copy.fields).toHaveLength(1);
      const lib = await rows<{ kind: string; groups: Array<{ name: string }> }>(
        alice,
        'select * from public.list_community_library($1)',
        [community],
      );
      expect(lib.find((l) => l.kind === 'FORM')!.groups.map((g) => g.name)).toEqual(['Station A']);
      await rows(alice, 'select public.publish_library_item($1, $2::uuid[])', [item, [other]]);
      expect((await forms(alice, other)).map((f) => f.name)).toContain('Equipment');
    });

    it('the group admin manages the copy; a change from the community reaches every copy', async () => {
      const copy = (await forms(alice)).find((f) => f.name === 'Equipment')!;
      await rows(
        alice,
        `select public.save_request_type($1, $2, 'Equipment', false, $3::uuid[], false, 'Boots and tools', false, $4::jsonb)`,
        [gid, copy.id, [carol], JSON.stringify(copy.fields)],
      );
      await rows(
        alice,
        `select public.update_library_form($1, 'Equipment request', null, false, false, $2::jsonb)`,
        [
          item,
          JSON.stringify([
            { id: 'what', label: 'Item', type: 'TEXT' },
            { id: 'n', label: 'How many', type: 'NUMBER' },
          ]),
        ],
      );
      const mineNow = (await forms(alice)).find((f) => f.id === copy.id)!;
      // The questions follow the community; closed stays closed (the group's choice).
      expect(mineNow).toMatchObject({ name: 'Equipment request', active: false });
      expect(mineNow.fields).toHaveLength(2);
      expect((await forms(alice, other)).find((f) => f.name === 'Equipment request')!.active).toBe(
        true,
      );
      await rows(alice, 'select public.delete_request_type($1)', [copy.id]);
      expect((await forms(alice)).find((f) => f.id === copy.id)).toBeUndefined();
    });
  });
});
