import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};
type Field = { id: string; label: string; type: string; required: boolean; options?: string[] };
type Form = {
  id: string;
  name: string;
  description: string | null;
  asks_dates: boolean;
  makes_unavailable: boolean;
  fields: Field[];
};
type Answer = { id: string; label: string; type: string; value: string };
type Req = {
  id: string;
  status: string;
  starts_on: Date | null;
  ends_on: Date | null;
  type_name: string;
  answers: Answer[];
};

describe('Phase 52: request forms made by the group admin', () => {
  let db: PGlite;
  let alice: string; // admin
  let bob: string; // chosen to confirm equipment requests
  let carol: string; // member who applies
  let dave: string; // other member
  let gid: string;
  let equipment: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const forms = (as: string) =>
    rows<Form>(as, 'select * from public.list_request_types($1)', [gid]);
  const save = (
    as: string,
    name: string,
    fields: unknown,
    opts: {
      type?: string | null;
      blocks?: boolean;
      days?: boolean;
      about?: string | null;
      approvers?: string[];
    } = {},
  ) =>
    one<string>(
      as,
      'select public.save_request_type($1, $2, $3, $4, $5::uuid[], true, $6, $7, $8::jsonb)',
      [
        gid,
        opts.type ?? null,
        name,
        opts.blocks ?? true,
        opts.approvers ?? [],
        opts.about ?? null,
        opts.days ?? true,
        JSON.stringify(fields),
      ],
    );
  const apply = (
    as: string,
    type: string,
    answers: Record<string, unknown>,
    from: string | null = null,
    to: string | null = null,
  ) =>
    one<string>(
      as,
      'select public.create_typed_request($1, $2::date, $3::date, null, null, $4::jsonb)',
      [type, from, to, JSON.stringify(answers)],
    );
  const inbox = (as: string) =>
    rows<Req>(as, `select * from public.list_availability_requests($1, 'inbox')`, [gid]);

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    dave = await createUser(db, '250788000004');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [dave, 'Dave'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Station A');
    for (const [u, p] of [
      [bob, '+250788000002'],
      [carol, '+250788000003'],
      [dave, '+250788000004'],
    ]) {
      await addMember(db, alice, gid, u, p);
    }
  });
  afterAll(async () => {
    await db.close();
  });

  it('there is no default kind and no way to report sickness or a break without one', async () => {
    expect(await forms(carol)).toEqual([]);
    await asAdmin(db);
    const old = await db.query(
      `select 1 from pg_proc where proname = 'create_availability_request'`,
    );
    expect(old.rows).toHaveLength(0);
  });

  it('the admin makes a form with a text, no days and questions of every kind', async () => {
    equipment = await save(
      alice,
      'Equipment',
      [
        { label: 'What do you need?', type: 'TEXT', required: true },
        { label: 'How many?', type: 'NUMBER' },
        { label: 'Size', type: 'CHOICE', options: ['S', 'M', 'L', 'M'], required: true },
        { label: 'Needed by', type: 'DATE' },
        { label: 'Is it urgent?', type: 'YES_NO' },
        { label: 'Why', type: 'LONG_TEXT' },
        { label: 'Photo of the old one', type: 'PHOTO' },
      ],
      { days: false, blocks: true, about: 'Ask for boots, uniforms or tools.', approvers: [] },
    );
    const [f] = await forms(carol);
    expect(f).toMatchObject({
      name: 'Equipment',
      description: 'Ask for boots, uniforms or tools.',
      asks_dates: false,
      // A form without days never takes anybody off duty.
      makes_unavailable: false,
    });
    expect(f.fields.map((x) => x.type)).toEqual([
      'TEXT',
      'NUMBER',
      'CHOICE',
      'DATE',
      'YES_NO',
      'LONG_TEXT',
      'PHOTO',
    ]);
    expect(new Set(f.fields.map((x) => x.id)).size).toBe(7);
    expect(f.fields[2]).toMatchObject({ required: true, options: ['S', 'M', 'L'] });
    expect(f.fields[1].required).toBe(false);
  });

  it('only the admin makes forms, and bad questions are refused', async () => {
    expect(await isForbidden(() => save(bob, 'Mine', []))).toBe(true);
    const many = Array.from({ length: 21 }, (_, i) => ({ label: `Q${i}`, type: 'TEXT' }));
    await expect(save(alice, 'Big', many)).rejects.toThrow(/at most 20 questions/);
    await expect(
      save(alice, 'Bad', [{ label: 'Pick', type: 'CHOICE', options: ['A'] }]),
    ).rejects.toThrow(/2 to 20 different choices/);
    await expect(save(alice, 'Bad', [{ label: 'X', type: 'VIDEO' }])).rejects.toThrow(
      /unknown kind of answer/,
    );
    await expect(save(alice, 'Bad', [{ label: '', type: 'TEXT' }])).rejects.toThrow(
      /1 to 80 characters/,
    );
    await expect(
      save(alice, 'Bad', [
        { id: 'a', label: 'One', type: 'TEXT' },
        { id: 'a', label: 'Two', type: 'TEXT' },
      ]),
    ).rejects.toThrow(/its own id/);
  });

  it('a member applies: the answers are checked against the form', async () => {
    const [f] = await forms(carol);
    const id = (label: string) => f.fields.find((x) => x.label === label)!.id;
    await expect(apply(carol, equipment, {})).rejects.toThrow(/please answer: What do you need\?/);
    const base = { [id('What do you need?')]: 'Boots', [id('Size')]: 'M' };
    await expect(apply(carol, equipment, { ...base, [id('How many?')]: 'two' })).rejects.toThrow(
      /must be a number/,
    );
    await expect(apply(carol, equipment, { ...base, [id('Size')]: 'XL' })).rejects.toThrow(
      /one of its choices/,
    );
    await expect(
      apply(carol, equipment, { ...base, [id('Needed by')]: '2026-02-30' }),
    ).rejects.toThrow(/must be a date/);
    await expect(
      apply(carol, equipment, { ...base, [id('Is it urgent?')]: 'maybe' }),
    ).rejects.toThrow(/yes or no/);
    await expect(
      apply(carol, equipment, { ...base, [id('Photo of the old one')]: `${gid}/${dave}/x.jpg` }),
    ).rejects.toThrow(/uploaded by you/);

    const rid = await apply(
      carol,
      equipment,
      {
        ...base,
        [id('How many?')]: '2',
        [id('Is it urgent?')]: true,
        [id('Photo of the old one')]: `${gid}/${carol}/old.jpg`,
        unknown: 'ignored',
      },
      day(1),
      day(3),
    );
    const [r] = (await inbox(alice)).filter((x) => x.id === rid);
    // The form asks for no days: the days sent are dropped.
    expect(r).toMatchObject({
      status: 'PENDING',
      starts_on: null,
      ends_on: null,
      type_name: 'Equipment',
    });
    expect(r.answers.map((a) => [a.label, a.value])).toEqual([
      ['What do you need?', 'Boots'],
      ['How many?', '2'],
      ['Size', 'M'],
      ['Is it urgent?', 'true'],
      ['Photo of the old one', `${gid}/${carol}/old.jpg`],
    ]);
  });

  it('the people chosen confirm it; nothing about duty changes', async () => {
    await save(alice, 'Equipment', (await forms(alice))[0].fields, {
      type: equipment,
      days: false,
      approvers: [bob],
    });
    const [r] = await inbox(bob);
    expect(r.type_name).toBe('Equipment');
    expect(await inbox(dave)).toEqual([]);
    await rows(bob, 'select public.decide_availability_request($1, true, $2)', [r.id, 'Granted']);
    const [after] = await rows<Req>(
      carol,
      `select * from public.list_availability_requests($1, 'mine')`,
      [gid],
    );
    expect(after.status).toBe('APPROVED');
    await asAdmin(db);
    const away = await db.query(
      'select 1 from public.member_unavailability where request_id = $1',
      [r.id],
    );
    expect(away.rows).toHaveLength(0);
    const status = await one<{ status: string }>(carol, 'select public.my_status($1)', [gid]);
    expect(status.status).toBe('NORMAL');
  });

  it('changing the form later keeps what somebody answered', async () => {
    const fields = (await forms(alice))[0].fields.map((x) =>
      x.label === 'What do you need?' ? { ...x, label: 'Item' } : x,
    );
    await save(alice, 'Equipment', fields, { type: equipment, days: false, approvers: [bob] });
    const [r] = await inbox(bob);
    expect(r.answers[0].label).toBe('What do you need?');
    expect((await forms(alice))[0].fields[0].label).toBe('Item');
  });

  it('the people who confirm open the photos of a request; other members do not', async () => {
    const path = `${gid}/${carol}/old.jpg`;
    await asAdmin(db);
    await db.query(`insert into storage.objects (bucket_id, name) values ('medical-notes', $1)`, [
      path,
    ]);
    const seeAs = async (who: string) => {
      await asAdmin(db);
      await db.query(`select set_config('request.jwt.claim.sub', $1, false)`, [who]);
      await db.query('set role authenticated');
      return (await db.query(`select name from storage.objects where bucket_id = 'medical-notes'`))
        .rows.length;
    };
    expect(await seeAs(carol)).toBe(1);
    expect(await seeAs(bob)).toBe(1); // chosen for this form, without the right to handle requests
    expect(await seeAs(alice)).toBe(1);
    expect(await seeAs(dave)).toBe(0);
  });

  it('a form with days and questions takes the person off duty once confirmed', async () => {
    const leave = await save(
      alice,
      'Leave',
      [{ id: 'where', label: 'Where will you be?', type: 'TEXT', required: true }],
      { days: true, blocks: true },
    );
    await expect(apply(dave, leave, { where: 'Huye' })).rejects.toThrow(/before the start/);
    const rid = await apply(dave, leave, { where: 'Huye' }, day(5), day(6));
    await rows(alice, 'select public.decide_availability_request($1, true)', [rid]);
    await asAdmin(db);
    const away = await db.query(
      'select kind from public.member_unavailability where request_id = $1',
      [rid],
    );
    expect(away.rows).toEqual([{ kind: 'LEAVE' }]);
    await expect(apply(dave, leave, { where: 'Musanze' }, day(6), day(7))).rejects.toThrow(
      /already have a request/,
    );
  });
});
