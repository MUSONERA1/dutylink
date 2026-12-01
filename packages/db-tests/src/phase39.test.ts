import type { PGlite } from '@electric-sql/pglite';
import { createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

// Phase 39 brought data lists; its tables were replaced by the grids of phase 40 (see phase40.test.ts).
describe('Phase 39: the data tables are filled with', () => {
  let db: PGlite;
  let alice: string; // admin
  let bob: string;
  let gid: string;

  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const saveList = (as: string, id: string | null, name: string, items: string[]) =>
    one<string>(as, 'select public.save_roster_list($1, $2, $3, $4::text[])', [
      gid,
      id,
      name,
      items,
    ]);

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    await setName(db, alice, 'Alice');
    await setName(db, bob, 'Bob');
    gid = await newGroup(db, alice, 'Kitchen');
    await addMember(db, alice, gid, bob, '+250788000002');
  });

  afterAll(async () => {
    await db.close();
  });

  it('the admin creates the data first; blank values are left out', async () => {
    await saveList(alice, null, 'Meals', ['Rice', ' Beans ', '', 'Chapati', 'Matoke']);
    const [list] = await call<{ name: string; items: string[]; used_by: string[] }>(
      db,
      bob,
      'select * from public.list_roster_lists($1)',
      [gid],
    );
    expect(list).toMatchObject({
      name: 'Meals',
      items: ['Rice', 'Beans', 'Chapati', 'Matoke'],
      used_by: [],
    });
  });

  it('values are checked, names are unique, members cannot change the data', async () => {
    await expect(saveList(alice, null, 'Drinks', ['Tea', 'tea'])).rejects.toThrow(/twice/);
    await expect(saveList(alice, null, 'meals', ['Tea'])).rejects.toThrow(/already a list/);
    await expect(saveList(alice, null, 'Empty', ['', ' '])).rejects.toThrow(/1 to 200 values/);
    expect(await isForbidden(() => saveList(bob, null, 'Mine', ['A']))).toBe(true);
  });
});
