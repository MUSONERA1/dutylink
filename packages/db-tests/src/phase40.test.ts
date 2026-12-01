import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

const plus = (iso: string, days: number) => {
  const d = new Date(`${iso}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
};
/** A Monday a few weeks ahead: nobody is away then unless a test says so. */
const monday = (() => {
  const d = new Date();
  const dow = d.getUTCDay() === 0 ? 7 : d.getUTCDay();
  d.setUTCDate(d.getUTCDate() + (8 - dow) + 21);
  return d.toISOString().slice(0, 10);
})();

type Layout = Record<string, unknown>;
type Card = {
  v: number;
  title: string;
  subtitle: string;
  grid: {
    rows: number;
    cols: number;
    hr: number;
    hc: number;
    merges: unknown[];
    t: Record<string, string>;
    s: Record<string, Record<string, unknown>>;
  };
};

/**
 * A menu by day: a header row (Day, line, Meal, Cook, Note); Monday and Tuesday each merged down over a
 * Lunch and a Dinner line; the meal from a data list, the cook a member, the note typed.
 */
const menu = (list: string): Layout => ({
  rows: 5,
  cols: 5,
  hr: 1,
  hc: 2,
  w: [],
  merges: [
    { r: 1, c: 0, rs: 2, cs: 1 },
    { r: 3, c: 0, rs: 2, cs: 1 },
  ],
  cells: {
    '0:0': { t: 'TEXT', text: 'Day', b: true },
    '0:2': { t: 'TEXT', text: 'Meal', b: true },
    '0:3': { t: 'TEXT', text: 'Cook', b: true, al: 'c' },
    '0:4': { t: 'TEXT', text: 'Note', bg: 'soft' },
    '1:0': { t: 'DATE', day: 0 },
    '3:0': { t: 'DATE', day: 1 },
    '1:1': { t: 'TEXT', text: 'Lunch' },
    '2:1': { t: 'TEXT', text: 'Dinner' },
    '3:1': { t: 'TEXT', text: 'Lunch' },
    '4:1': { t: 'TEXT', text: 'Dinner' },
    ...Object.fromEntries(
      [1, 2, 3, 4].flatMap((r) => [
        [`${r}:2`, { t: 'FILL', src: 'LIST', list, max: 1 }],
        [`${r}:3`, { t: 'FILL', src: 'PEOPLE', max: 2 }], // filled automatically with one
        [`${r}:4`, { t: 'FILL', src: 'TEXT', max: 1 }],
      ]),
    ),
  },
  period: { days: 7, monday: true },
});

describe('Phase 40: any table, made like a table in a word processor', () => {
  let db: PGlite;
  let alice: string; // admin
  let bob: string;
  let carol: string;
  let erin: string;
  let gid: string;
  let meals: string;
  let roster: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const create = (name: string, layout: Layout) =>
    one<string>(alice, 'select public.create_roster($1, $2, $3::jsonb)', [
      gid,
      name,
      JSON.stringify(layout),
    ]);

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    erin = await createUser(db, '250788000005');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [erin, 'Erin'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Kitchen');
    await addMember(db, alice, gid, bob, '+250788000002');
    await addMember(db, alice, gid, carol, '+250788000003');
    await addMember(db, alice, gid, erin, '+250788000005');
    meals = await one<string>(alice, 'select public.save_roster_list($1, null, $2, $3::text[])', [
      gid,
      'Meals',
      ['Rice', 'Beans', 'Chapati', 'Matoke'],
    ]);
  });

  afterAll(async () => {
    await db.close();
  });

  describe('the earlier tables become grids', () => {
    it('rows merged down over their lines, line names, a place for each column', async () => {
      await asAdmin(db);
      const layout = (
        await db.query<{ l: Record<string, unknown> }>(
          `select private.layout_from_old('WEEKDAYS', '{1,3}', '{}', 2, '{Lunch,Dinner}', $1::jsonb) as l`,
          [
            JSON.stringify([
              { name: 'Meal', people: 1, source: 'LIST', list_id: meals },
              { name: 'Cook', people: 2, source: 'PEOPLE' },
            ]),
          ],
        )
      ).rows[0].l;
      expect(layout).toMatchObject({
        rows: 5,
        cols: 4,
        hr: 1,
        hc: 2,
        merges: [
          { r: 1, c: 0, rs: 2, cs: 1 },
          { r: 3, c: 0, rs: 2, cs: 1 },
        ],
        period: { days: 7, monday: true },
      });
      const cells = layout.cells as Record<string, Record<string, unknown>>;
      expect(cells['0:2']).toMatchObject({ t: 'TEXT', text: 'Meal' });
      expect(cells['3:0']).toMatchObject({ t: 'DATE', day: 2 }); // Wednesday
      expect(cells['2:1']).toMatchObject({ t: 'TEXT', text: 'Dinner' });
      expect(cells['4:3']).toEqual({ t: 'FILL', src: 'PEOPLE', max: 2, pick: 2 });
      expect(cells['1:2']).toEqual({ t: 'FILL', src: 'LIST', max: 1, pick: 1, list: meals });
      // It is a valid layout.
      await db.query('select private.check_layout($1::jsonb, $2)', [JSON.stringify(layout), gid]);
    });

    it('the places of their sheets move to the same cells of the grid', async () => {
      await asAdmin(db);
      const moved = (
        await db.query<{ c: Record<string, string[]> }>(
          `select private.cells_from_old('WEEKDAYS', '{1,3}', 2, '{Lunch,Dinner}', $1::date, $2::jsonb) as c`,
          [monday, JSON.stringify({ '3|1|0': ['Rice'], '1|0|1': [bob] })],
        )
      ).rows[0].c;
      expect(moved).toEqual({ '4:2': ['Rice'], '1:3': [bob] });
      const custom = (
        await db.query<{ c: Record<string, string[]> }>(
          `select private.cells_from_old('CUSTOM', null, 1, '{}', $1::date, $2::jsonb) as c`,
          [monday, JSON.stringify({ '1|0|0': ['x'] })],
        )
      ).rows[0].c;
      expect(custom).toEqual({ '2:1': ['x'] });
    });
  });

  describe('making a table', () => {
    const base = (extra: Partial<Layout>): Layout => ({
      rows: 3,
      cols: 3,
      hr: 1,
      hc: 1,
      w: [],
      merges: [],
      cells: {},
      period: { days: 7, monday: false },
      ...extra,
    });

    it('a layout is checked: merges, headers, cells, dates and data', async () => {
      await expect(create('Bad', base({ rows: 0 }))).rejects.toThrow(/1 to 80 rows/);
      await expect(
        create(
          'Bad',
          base({
            merges: [
              { r: 1, c: 1, rs: 2, cs: 2 },
              { r: 2, c: 2, rs: 1, cs: 1 },
            ],
          }),
        ),
      ).rejects.toThrow(/outside the table/);
      await expect(
        create(
          'Bad',
          base({
            merges: [
              { r: 1, c: 1, rs: 2, cs: 1 },
              { r: 2, c: 1, rs: 1, cs: 2 },
            ],
          }),
        ),
      ).rejects.toThrow(/overlap/);
      await expect(create('Bad', base({ merges: [{ r: 0, c: 1, rs: 2, cs: 1 }] }))).rejects.toThrow(
        /cannot cross the header/,
      );
      await expect(
        create(
          'Bad',
          base({
            merges: [{ r: 1, c: 1, rs: 2, cs: 1 }],
            cells: { '2:1': { t: 'TEXT', text: 'hidden' } },
          }),
        ),
      ).rejects.toThrow(/not valid/);
      await expect(
        create('Bad', base({ cells: { '1:0': { t: 'DATE', day: 7 } } })),
      ).rejects.toThrow(/a day of the sheet/);
      await expect(
        create('Bad', base({ cells: { '1:1': { t: 'FILL', src: 'LIST', list: gid, max: 1 } } })),
      ).rejects.toThrow(/choose the data/);
      await expect(
        create('Bad', base({ cells: { '1:1': { t: 'FILL', src: 'PEOPLE', max: 1, pick: 2 } } })),
      ).rejects.toThrow(/puts 1 to 1 in a place/);
      expect(
        await isForbidden(() =>
          one(bob, 'select public.create_roster($1, $2, $3::jsonb)', [
            gid,
            'Mine',
            JSON.stringify(base({})),
          ]),
        ),
      ).toBe(true);
    });

    it('a grid with merged rows, dates, data, people and typed places', async () => {
      roster = await create('Menu', menu(meals));
      const [listed] = await rows<{ name: string; layout: Layout; can_edit: boolean }>(
        alice,
        'select * from public.list_rosters($1)',
        [gid],
      );
      expect(listed).toMatchObject({ name: 'Menu', can_edit: true });
      expect(listed.layout).toMatchObject({ rows: 5, cols: 5, hc: 2 });
      // The data is now in use.
      const [list] = await rows<{ used_by: string[] }>(
        alice,
        'select * from public.list_roster_lists($1)',
        [gid],
      );
      expect(list.used_by).toEqual(['Menu']);
      await expect(rows(alice, 'select public.delete_roster_list($1)', [meals])).rejects.toThrow(
        /used by the table "Menu"/,
      );
    });
  });

  describe('sheets of a grid', () => {
    it('a sheet is the week from Monday, whatever day is asked', async () => {
      const sheet = await one<{ period_start: string; period_end: string; status: string }>(
        alice,
        'select public.get_roster_sheet($1, $2::date)',
        [roster, plus(monday, 3)],
      );
      expect(sheet).toMatchObject({
        period_start: monday,
        period_end: plus(monday, 6),
        status: 'NEW',
      });
    });

    it('only places to fill are saved, with what they may hold', async () => {
      const save = (cells: object) =>
        rows(alice, 'select public.save_roster_sheet($1, $2::date, $3::jsonb)', [
          roster,
          monday,
          JSON.stringify(cells),
        ]);
      await expect(save({ '1:0': ['x'] })).rejects.toThrow(/not valid/);
      await expect(save({ '1:2': ['Pizza'] })).rejects.toThrow(/"Pizza" is not in the data/);
      await expect(save({ '1:3': [bob, carol, erin] })).rejects.toThrow(/too many/);
      await expect(save({ '1:4': [' '] })).rejects.toThrow(/1 to 200 characters/);
    });

    it('fills automatically: data spread, people placed, nobody on a day away', async () => {
      await asAdmin(db);
      // Erin is away on the Tuesday.
      await db.query(
        `insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at)
         values ($1, $2, 'LEAVE', ($3::date + 1)::timestamp at time zone 'Africa/Kigali',
                 ($3::date + 2)::timestamp at time zone 'Africa/Kigali')`,
        [gid, erin, monday],
      );
      const cells = await one<Record<string, string[]>>(
        alice,
        'select public.auto_fill_roster_sheet($1, $2::date)',
        [roster, monday],
      );
      expect(Object.keys(cells).sort()).toEqual(
        ['1:2', '1:3', '2:2', '2:3', '3:2', '3:3', '4:2', '4:3'].sort(),
      );
      const served = ['1:2', '2:2', '3:2', '4:2'].map((k) => cells[k][0]);
      expect(new Set(served)).toEqual(new Set(['Rice', 'Beans', 'Chapati', 'Matoke']));
      expect([cells['3:3'][0], cells['4:3'][0]]).not.toContain(erin);
      expect(['1:3', '2:3', '3:3', '4:3'].map((k) => cells[k].length)).toEqual([1, 1, 1, 1]);
      await rows(alice, 'select public.save_roster_sheet($1, $2::date, $3::jsonb)', [
        roster,
        monday,
        JSON.stringify({
          ...cells,
          '1:3': [bob],
          '2:3': [carol],
          '3:3': [carol],
          '4:3': [carol],
          '1:4': ['No salt'],
        }),
      ]);
    });

    it('shared: the chat shows the grid with its merges and styles; cooks are told', async () => {
      await rows(alice, 'select public.share_roster_sheet($1, $2::date, true, true)', [
        roster,
        monday,
      ]);
      await asAdmin(db);
      const [message] = (
        await db.query<{ body: string }>(
          `select m.body from public.messages m join public.conversations c on c.id = m.conversation_id
            where c.group_id = $1 and m.kind = 'CARD'`,
          [gid],
        )
      ).rows;
      const card = JSON.parse(message.body) as Card;
      expect(card).toMatchObject({ v: 2, title: 'Menu' });
      expect(card.grid).toMatchObject({ rows: 5, cols: 5, hr: 1, hc: 2 });
      expect(card.grid.merges).toHaveLength(2);
      expect(card.grid.t['0:2']).toBe('Meal');
      expect(card.grid.t['1:0']).toMatch(/^Mon \d\d \w{3}$/);
      expect(card.grid.t['1:1']).toBe('Lunch');
      expect(card.grid.t['1:3']).toBe('Bob');
      expect(card.grid.t['2:3']).toBe('Carol');
      expect(card.grid.t['1:4']).toBe('No salt');
      expect(card.grid.t['2:0']).toBeUndefined(); // inside the merge
      expect(card.grid.s['0:3']).toEqual({ b: true, al: 'c' });
      expect(card.grid.s['0:4']).toEqual({ bg: 'soft' });
      const told = (
        await db.query<{ user_id: string; payload: { dates: string[] } }>(
          `select user_id, payload from public.notifications where type = 'roster_shared'`,
        )
      ).rows;
      expect(told.find((t) => t.user_id === bob)!.payload.dates).toEqual([monday]);
    });

    it('a past sheet is reused; values no longer in the data are left out', async () => {
      await one(alice, 'select public.save_roster_list($1, $2, $3, $4::text[])', [
        gid,
        meals,
        'Meals',
        ['Rice', 'Beans', 'Chapati'],
      ]);
      const copied = await one<Record<string, string[]>>(
        alice,
        'select public.copy_roster_sheet($1, $2::date, $3::date)',
        [roster, monday, plus(monday, 7)],
      );
      const served = ['1:2', '2:2', '3:2', '4:2'].flatMap((k) => copied[k] ?? []);
      expect(served).not.toContain('Matoke');
      expect(served).toHaveLength(3);
      expect(copied['1:3']).toEqual([bob]);
      expect(copied['1:4']).toEqual(['No salt']);
    });

    it('a table without dates tells each person the row and column they are in', async () => {
      const teams = await create('Teams', {
        rows: 3,
        cols: 2,
        hr: 1,
        hc: 1,
        w: [120, 160],
        merges: [],
        cells: {
          '0:1': { t: 'TEXT', text: 'Leader', b: true },
          '1:0': { t: 'TEXT', text: 'Team A' },
          '2:0': { t: 'TEXT', text: 'Team B' },
          '1:1': { t: 'FILL', src: 'PEOPLE', max: 1 },
          '2:1': { t: 'FILL', src: 'PEOPLE', max: 1 },
        },
        period: { days: 30, monday: false },
      });
      const start = plus(monday, 2);
      const sheet = await one<{ period_end: string }>(
        alice,
        'select public.get_roster_sheet($1, $2::date)',
        [teams, start],
      );
      expect(sheet.period_end).toBe(plus(start, 29));
      await rows(alice, 'select public.save_roster_sheet($1, $2::date, $3::jsonb)', [
        teams,
        start,
        JSON.stringify({ '1:1': [carol], '2:1': [erin] }),
      ]);
      await rows(alice, 'select public.share_roster_sheet($1, $2::date, false, true)', [
        teams,
        start,
      ]);
      await asAdmin(db);
      const [row] = (
        await db.query<{ payload: { dates: string[]; places: string[] } }>(
          `select payload from public.notifications
            where type = 'roster_shared' and payload ->> 'roster' = 'Teams' and user_id = $1`,
          [carol],
        )
      ).rows;
      expect(row.payload.dates).toEqual([]);
      expect(row.payload.places).toEqual(['Team A · Leader']);
    });
  });
});
