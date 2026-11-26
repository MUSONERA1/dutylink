import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { call, firstValue, setName } from './helpers';

describe('Phase 27: community pictures', () => {
  let db: PGlite;
  let alice: string; // community admin
  let bob: string; // member of a group of the community
  let erin: string; // outsider
  let community: string;
  let phone = 0;

  async function person(name: string) {
    phone += 1;
    const id = await createUser(db, `25078893${String(phone).padStart(4, '0')}`);
    await setName(db, id, name);
    return id;
  }

  beforeAll(async () => {
    db = await createTestDb();
    alice = await person('Alice');
    bob = await person('Bob');
    erin = await person('Erin');
    community = await firstValue<string>(db, alice, 'select public.create_community($1, $2)', [
      'Police',
      'x',
    ]);
    await asAdmin(db);
    const g = (
      await db.query<{ id: string }>(
        `insert into public.groups (name, admin_user_id, community_id) values ('Station', $1, $2) returning id`,
        [bob, community],
      )
    ).rows[0].id;
    await db.query(`insert into public.group_members (group_id, user_id) values ($1, $2)`, [
      g,
      bob,
    ]);
  });

  afterAll(async () => {
    await db.close();
  });

  it('the community admin uploads; members of its groups read; outsiders do not', async () => {
    await call(
      db,
      alice,
      `insert into storage.objects (bucket_id, name) values ('community-photos', $1), ('community-photos', $2)`,
      [`${community}/photo.jpg`, `${community}/banner.jpg`],
    );
    expect(
      await call(db, bob, 'select name from storage.objects where bucket_id = $1', [
        'community-photos',
      ]),
    ).toHaveLength(2);
    expect(
      await call(db, erin, 'select name from storage.objects where bucket_id = $1', [
        'community-photos',
      ]),
    ).toHaveLength(0);
  });

  it('a member who is not a community admin cannot upload', async () => {
    await expect(
      call(
        db,
        bob,
        `insert into storage.objects (bucket_id, name) values ('community-photos', $1)`,
        [`${community}/x.jpg`],
      ),
    ).rejects.toThrow(/row-level security/);
    await expect(
      call(
        db,
        alice,
        `insert into storage.objects (bucket_id, name) values ('community-photos', 'not-a-uuid/x.jpg')`,
      ),
    ).rejects.toThrow(/row-level security/);
  });
});
