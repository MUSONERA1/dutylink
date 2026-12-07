import type { PGlite } from '@electric-sql/pglite';
import { createTestDb, createUser } from './harness';
import { call, setName } from './helpers';

describe('Phase 45: contacts like WhatsApp, the number that matched comes back', () => {
  let db: PGlite;
  let alice: string;
  let bob: string;
  let carol: string;

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    await setName(db, alice, 'Alice');
    await setName(db, bob, 'Bob Ndayisaba');
    await setName(db, carol, 'Carol');
  });

  afterAll(async () => {
    await db.close();
  });

  const match = (as: string, phones: string[]) =>
    call<{ phone: string; id: string; display_name: string }>(
      db,
      as,
      'select * from public.match_contacts($1::text[])',
      [phones],
    );

  it('each person found comes with the number the phone sent for them', async () => {
    const found = await match(alice, ['+250788000002', '+250788000003', '+250788999999']);
    expect(found.map((f) => [f.phone, f.id, f.display_name])).toEqual([
      ['+250788000002', bob, 'Bob Ndayisaba'],
      ['+250788000003', carol, 'Carol'],
    ]);
  });

  it('one typed number finds one person (adding a member by number)', async () => {
    const found = await match(alice, ['+250788000003']);
    expect(found).toHaveLength(1);
    expect(found[0]).toMatchObject({ phone: '+250788000003', id: carol });
  });

  it('the own number, unknown numbers and badly written ones find nobody', async () => {
    expect(await match(alice, ['+250788000001', '+250788999999', '0788000002'])).toEqual([]);
  });

  it('a person who blocked me is not found', async () => {
    await call(db, carol, 'insert into public.blocks (blocker_id, blocked_id) values ($1, $2)', [
      carol,
      alice,
    ]);
    const found = await match(alice, ['+250788000002', '+250788000003']);
    expect(found.map((f) => f.id)).toEqual([bob]);
  });
});
