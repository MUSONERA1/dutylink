import type { PGlite } from '@electric-sql/pglite';
import { createTestDb, createUser } from './harness';
import { call, firstValue, newGroup, setName } from './helpers';

const plus = (iso: string, days: number) => {
  const d = new Date(`${iso}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
};
const monday = (() => {
  const d = new Date();
  const dow = d.getUTCDay() === 0 ? 7 : d.getUTCDay();
  d.setUTCDate(d.getUTCDate() + (8 - dow) + 21);
  return d.toISOString().slice(0, 10);
})();

type Layout = Record<string, unknown>;

/** A menu: a Day column with the five weekdays, a Meal from the table's own data (one or two a day). */
const menu = (data: string[]): Layout => ({
  rows: 6,
  cols: 2,
  hr: 1,
  hc: 1,
  w: [],
  merges: [],
  data,
  cells: {
    '0:0': { t: 'TEXT', text: 'Day', b: true },
    '0:1': { t: 'TEXT', text: 'Meal', b: true },
    ...Object.fromEntries(
      [1, 2, 3, 4, 5].flatMap((r) => [
        [`${r}:0`, { t: 'DATE', day: r - 1 }],
        [`${r}:1`, { t: 'FILL', src: 'DATA', max: 2, pick: 1 }],
      ]),
    ),
  },
  period: { days: 7, monday: true },
});

describe('Phase 41: a table keeps its own data, what its cells are filled with', () => {
  let db: PGlite;
  let alice: string;
  let gid: string;
  let roster: string;

  const rows = (as: string, sql: string, params: unknown[] = []) => call(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const create = (name: string, layout: Layout) =>
    one<string>(alice, 'select public.create_roster($1, $2, $3::jsonb)', [
      gid,
      name,
      JSON.stringify(layout),
    ]);
  const save = (start: string, cells: object) =>
    rows(alice, 'select public.save_roster_sheet($1, $2::date, $3::jsonb)', [
      roster,
      start,
      JSON.stringify(cells),
    ]);

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    await setName(db, alice, 'Alice');
    gid = await newGroup(db, alice, 'Kitchen');
  });

  afterAll(async () => {
    await db.close();
  });

  it('a table is saved with its data; the data is checked', async () => {
    roster = await create('Menu', menu(['Rice', 'Beans', 'Chapati']));
    const saved = await call<{ id: string; layout: Layout }>(
      db,
      alice,
      'select * from public.list_rosters($1)',
      [gid],
    );
    expect(saved.find((r) => r.id === roster)?.layout.data).toEqual(['Rice', 'Beans', 'Chapati']);

    await expect(create('Bad', menu(['Rice', 'rice']))).rejects.toThrow(/different values/);
    await expect(create('Bad', menu(['Rice', ' ']))).rejects.toThrow(/1 to 80 characters/);
    await expect(create('Bad', menu(['x'.repeat(81)]))).rejects.toThrow(/1 to 80 characters/);
    await expect(
      create('Bad', menu(Array.from({ length: 301 }, (_, i) => `Meal ${i}`))),
    ).rejects.toThrow(/up to 300/);
    await expect(create('Bad', { ...menu([]), data: 'Rice' })).rejects.toThrow(/up to 300/);
    // A table without data is fine: the data is added while filling.
    await create('Empty', menu([]));
  });

  it('a place holds only values of the data of its table', async () => {
    await expect(save(monday, { '1:1': ['Pizza'] })).rejects.toThrow(
      /"Pizza" is not in the data of this table/,
    );
    await expect(save(monday, { '1:1': ['Rice', 'Rice'] })).rejects.toThrow(/twice/);
    await expect(save(monday, { '1:1': ['Rice', 'Beans', 'Chapati'] })).rejects.toThrow(/too many/);
    await save(monday, { '1:1': ['Rice', 'Beans'], '2:1': ['Chapati'] });
  });

  it('a value added to the data while filling can be saved at once', async () => {
    const layout = menu(['Rice', 'Beans', 'Chapati', 'Pizza']);
    await rows(alice, 'select public.update_roster($1, $2, $3::jsonb)', [
      roster,
      'Menu',
      JSON.stringify(layout),
    ]);
    await save(monday, { '1:1': ['Rice', 'Beans'], '2:1': ['Pizza'] });
  });

  it('fills automatically from the data, spreading every value', async () => {
    const cells = await one<Record<string, string[]>>(
      alice,
      'select public.auto_fill_roster_sheet($1, $2::date)',
      [roster, plus(monday, 7)],
    );
    expect(Object.keys(cells).sort()).toEqual(['1:1', '2:1', '3:1', '4:1', '5:1']);
    const served = Object.values(cells).flat();
    expect(served).toHaveLength(5);
    // Four values over five days: every value is used before any is used twice.
    expect(new Set(served)).toEqual(new Set(['Rice', 'Beans', 'Chapati', 'Pizza']));
  });

  it('a copy keeps only values still in the data', async () => {
    await rows(alice, 'select public.update_roster($1, $2, $3::jsonb)', [
      roster,
      'Menu',
      JSON.stringify(menu(['Rice', 'Chapati'])),
    ]);
    const copied = await one<Record<string, string[]>>(
      alice,
      'select public.copy_roster_sheet($1, $2::date, $3::date)',
      [roster, monday, plus(monday, 14)],
    );
    expect(copied).toEqual({ '1:1': ['Rice'] });
  });
});
