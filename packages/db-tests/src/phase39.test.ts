import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

const nextMonday = () => {
  const d = new Date();
  const dow = d.getUTCDay() === 0 ? 7 : d.getUTCDay();
  d.setUTCDate(d.getUTCDate() + (8 - dow) + 21); // a few weeks ahead: nobody is away then
  return d.toISOString().slice(0, 10);
};

type Sheet = {
  lines: number;
  line_names: string[];
  lists: Record<string, string[]>;
  columns: Array<{ name: string; source: string; list_id?: string }>;
  rows: Array<{ key: string }>;
  cells: Record<string, string[]>;
};

describe('Phase 39: tables filled with data the maker creates, rows split into lines', () => {
  let db: PGlite;
  let alice: string; // admin
  let bob: string;
  let carol: string;
  let gid: string;
  let meals: string; // data list
  let roster: string;
  const week = nextMonday();

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const saveList = (as: string, id: string | null, name: string, items: string[]) =>
    one<string>(as, 'select public.save_roster_list($1, $2, $3, $4::text[])', [
      gid,
      id,
      name,
      items,
    ]);
  const columns = (list: string) =>
    JSON.stringify([
      { name: 'Meal', people: 1, source: 'LIST', list_id: list },
      { name: 'Cook', people: 1, source: 'PEOPLE' },
    ]);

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
    gid = await newGroup(db, alice, 'Kitchen');
    await addMember(db, alice, gid, bob, '+250788000002');
    await addMember(db, alice, gid, carol, '+250788000003');
  });

  afterAll(async () => {
    await db.close();
  });

  describe('data lists', () => {
    it('the admin creates the data first; blank values are left out', async () => {
      meals = await saveList(alice, null, 'Meals', ['Rice', ' Beans ', '', 'Chapati', 'Matoke']);
      const [list] = await rows<{ name: string; items: string[] }>(
        bob,
        'select * from public.list_roster_lists($1)',
        [gid],
      );
      expect(list).toMatchObject({ name: 'Meals', items: ['Rice', 'Beans', 'Chapati', 'Matoke'] });
    });

    it('values are checked, names are unique, members cannot change the data', async () => {
      await expect(saveList(alice, null, 'Drinks', ['Tea', 'tea'])).rejects.toThrow(/twice/);
      await expect(saveList(alice, null, 'meals', ['Tea'])).rejects.toThrow(/already a list/);
      await expect(saveList(alice, null, 'Empty', ['', ' '])).rejects.toThrow(/1 to 200 values/);
      expect(await isForbidden(() => saveList(bob, null, 'Mine', ['A']))).toBe(true);
    });
  });

  describe('a table with lines and data', () => {
    it('each row is split into named lines; a column holds data or people', async () => {
      await expect(
        one(
          alice,
          `select public.create_roster($1, 'Bad', 'WEEKDAYS', '{1}'::smallint[], '{}'::text[], $2::jsonb, '{}'::uuid[], 2, '{Lunch}'::text[])`,
          [gid, columns(meals)],
        ),
      ).rejects.toThrow(/every line a name, or none/);
      await expect(
        one(
          alice,
          `select public.create_roster($1, 'Bad', 'WEEKDAYS', '{1}'::smallint[], '{}'::text[], $2::jsonb)`,
          [gid, JSON.stringify([{ name: 'Meal', people: 1, source: 'LIST' }])],
        ),
      ).rejects.toThrow(/choose the data of the column Meal/);
      roster = await one<string>(
        alice,
        `select public.create_roster($1, 'Menu', 'WEEKDAYS', '{1,2}'::smallint[], '{}'::text[], $2::jsonb, '{}'::uuid[], 2, '{Lunch,Dinner}'::text[])`,
        [gid, columns(meals)],
      );
      const sheet = await one<Sheet>(alice, 'select public.get_roster_sheet($1, $2::date)', [
        roster,
        week,
      ]);
      expect(sheet.lines).toBe(2);
      expect(sheet.line_names).toEqual(['Lunch', 'Dinner']);
      expect(sheet.lists).toEqual({ [meals]: ['Rice', 'Beans', 'Chapati', 'Matoke'] });
      expect(sheet.columns.map((c) => c.source)).toEqual(['LIST', 'PEOPLE']);
      // A list in use cannot be deleted.
      await expect(rows(alice, 'select public.delete_roster_list($1)', [meals])).rejects.toThrow(
        /used by the table "Menu"/,
      );
      const [list] = await rows<{ used_by: string[] }>(
        alice,
        'select * from public.list_roster_lists($1)',
        [gid],
      );
      expect(list.used_by).toEqual(['Menu']);
    });

    it('a column sent without a source holds people (older apps)', async () => {
      const id = await one<string>(
        alice,
        `select public.create_roster($1, 'Old', 'WEEKDAYS', '{1}'::smallint[], '{}'::text[], '[{"name":"Gate","people":1}]'::jsonb)`,
        [gid],
      );
      const sheet = await one<Sheet>(alice, 'select public.get_roster_sheet($1, $2::date)', [
        id,
        week,
      ]);
      expect(sheet.columns[0].source).toBe('PEOPLE');
      expect(sheet.lines).toBe(1);
      await rows(alice, 'select public.delete_roster($1)', [id]);
    });

    it('fills automatically: every place of every line, the data spread, people never twice in a line', async () => {
      const cells = await one<Record<string, string[]>>(
        alice,
        'select public.auto_fill_roster_sheet($1, $2::date)',
        [roster, week],
      );
      expect(Object.keys(cells).sort()).toEqual([
        '1|0|0',
        '1|0|1',
        '1|1|0',
        '1|1|1',
        '2|0|0',
        '2|0|1',
        '2|1|0',
        '2|1|1',
      ]);
      // Four meals, four places: each meal once.
      const servedMeals = ['1|0|0', '1|1|0', '2|0|0', '2|1|0'].map((k) => cells[k][0]);
      expect(new Set(servedMeals)).toEqual(new Set(['Rice', 'Beans', 'Chapati', 'Matoke']));
      for (const k of ['1|0|1', '1|1|1', '2|0|1', '2|1|1']) {
        expect([alice, bob, carol]).toContain(cells[k][0]);
      }
      await rows(alice, 'select public.save_roster_sheet($1, $2::date, null, $3::jsonb)', [
        roster,
        week,
        JSON.stringify(cells),
      ]);
    });

    it('what is saved must be in the data, in a line of the table, once per place', async () => {
      const save = (cells: object) =>
        rows(alice, 'select public.save_roster_sheet($1, $2::date, null, $3::jsonb)', [
          roster,
          week,
          JSON.stringify(cells),
        ]);
      await expect(save({ '1|0|0': ['Pizza'] })).rejects.toThrow(
        /"Pizza" is not in the data of Meal/,
      );
      await expect(save({ '1|2|0': ['Rice'] })).rejects.toThrow(/not valid/);
      await expect(save({ '1|0|0': ['Rice', 'Beans'] })).rejects.toThrow(/too many in Meal/);
      await expect(save({ '1|0|1': ['not-a-member'] })).rejects.toThrow(/active member/);
    });

    it('shared: the chat table shows each line under its row; only people are told', async () => {
      // Bob cooks on Monday lunch; the meals stay as filled.
      const sheet = await one<Sheet>(alice, 'select public.get_roster_sheet($1, $2::date)', [
        roster,
        week,
      ]);
      const cells = {
        ...sheet.cells,
        '1|0|1': [bob],
        '1|1|1': [carol],
        '2|0|1': [bob],
        '2|1|1': [carol],
      };
      await rows(alice, 'select public.save_roster_sheet($1, $2::date, null, $3::jsonb)', [
        roster,
        week,
        JSON.stringify(cells),
      ]);
      await rows(alice, 'select public.share_roster_sheet($1, $2::date, true, true)', [
        roster,
        week,
      ]);
      await asAdmin(db);
      const [card] = (
        await db.query<{ body: string }>(
          `select m.body from public.messages m join public.conversations c on c.id = m.conversation_id
            where c.group_id = $1 and m.kind = 'CARD' and m.body like '%Menu%'`,
          [gid],
        )
      ).rows;
      const body = JSON.parse(card.body) as { columns: string[]; rows: string[][] };
      expect(body.columns).toEqual(['Day', '', 'Meal', 'Cook']);
      expect(body.rows).toHaveLength(4);
      expect(body.rows[0][1]).toBe('Lunch');
      expect(body.rows[1][0]).toBe(''); // the second line is under the same day
      expect(body.rows[1][1]).toBe('Dinner');
      expect(body.rows[0][3]).toBe('Bob');
      expect(body.rows[1][3]).toBe('Carol');
      const told = (
        await db.query<{ user_id: string; payload: { dates: string[] } }>(
          `select user_id, payload from public.notifications where type = 'roster_shared'`,
        )
      ).rows;
      expect(new Set(told.map((t) => t.user_id))).toEqual(new Set([bob, carol]));
      expect(told.find((t) => t.user_id === bob)!.payload.dates).toHaveLength(2);
    });

    it('a past sheet is reused; values no longer in the data are left out', async () => {
      await saveList(alice, meals, 'Meals', ['Rice', 'Beans', 'Chapati']); // Matoke is gone
      const next = new Date(`${week}T00:00:00Z`);
      next.setUTCDate(next.getUTCDate() + 7);
      const copied = await one<Record<string, string[]>>(
        alice,
        'select public.copy_roster_sheet($1, $2::date, $3::date)',
        [roster, week, next.toISOString().slice(0, 10)],
      );
      const served = Object.entries(copied)
        .filter(([k]) => k.endsWith('|0'))
        .map(([, v]) => v[0]);
      expect(served).not.toContain('Matoke');
      expect(served.length).toBe(3);
      expect(copied['1|0|1']).toEqual([bob]);
    });
  });
});
