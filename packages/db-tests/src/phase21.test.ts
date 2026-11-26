import type { PGlite } from '@electric-sql/pglite';
import { createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

describe('Phase 21: user names, phone numbers, deleting and reading messages', () => {
  let db: PGlite;
  let alice: string;
  let bob: string;
  let carol: string;
  let outsider: string;
  let gid: string;
  let conv: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const send = (as: string, text: string) =>
    one<{ id: string }>(as, `select public.send_message($1, gen_random_uuid(), $2, null, null)`, [
      conv,
      text,
    ]);

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788700001');
    bob = await createUser(db, '250788700002');
    carol = await createUser(db, '250788700003');
    outsider = await createUser(db, '250788700004');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [outsider, 'Olga'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Station');
    await addMember(db, alice, gid, bob, '+250788700002');
    await addMember(db, alice, gid, carol, '+250788700003');
    conv = await one<string>(alice, 'select public.get_group_conversation($1)', [gid]);
  });

  afterAll(async () => {
    await db.close();
  });

  it('a user name is chosen once, in a fixed format, and shows in the member profile', async () => {
    await rows(bob, `select public.set_username(' Bob_K ')`);
    const p = await one<{ username: string }>(carol, 'select public.get_member_profile($1, $2)', [
      gid,
      bob,
    ]);
    expect(p.username).toBe('bob_k');
    await expect(rows(carol, `select public.set_username('bob_k')`)).rejects.toThrow(/taken/);
    await expect(rows(carol, `select public.set_username('no spaces!')`)).rejects.toThrow(
      /3 to 24/,
    );
    await rows(bob, `select public.set_username('')`); // cleared
    expect(
      (
        await one<{ username: string | null }>(carol, 'select public.get_member_profile($1, $2)', [
          gid,
          bob,
        ])
      ).username,
    ).toBeNull();
    await rows(bob, `select public.set_username('bobby')`);
  });

  it('every member of the group sees a member phone number; outsiders see nothing', async () => {
    const p = await one<{ phone: string }>(carol, 'select public.get_member_profile($1, $2)', [
      gid,
      bob,
    ]);
    expect(p.phone).toBeTruthy();
    expect(
      await isForbidden(() =>
        rows(outsider, 'select public.get_member_profile($1, $2)', [gid, bob]),
      ),
    ).toBe(true);
  });

  it('messages carry the sender user name', async () => {
    await send(bob, 'Hello all');
    const list = await rows<{ sender_name: string; sender_username: string; body: string }>(
      carol,
      'select * from public.list_messages($1)',
      [conv],
    );
    const m = list.find((x) => x.body === 'Hello all')!;
    expect(m.sender_name).toBe('Bob');
    expect(m.sender_username).toBe('bobby');
  });

  it('the sender sees who received and read a message; nobody else does', async () => {
    const m = (
      await rows<{ id: string }>(bob, `select id from public.messages where body = 'Hello all'`)
    )[0];
    await rows(carol, 'select public.mark_delivered($1)', [conv]);
    await rows(carol, 'select public.mark_read($1)', [conv]);
    const readers = await rows<{ display_name: string; read_at: string | null }>(
      bob,
      'select * from public.message_readers($1)',
      [m.id],
    );
    expect(readers.map((r) => r.display_name)).toContain('Carol');
    expect(readers.find((r) => r.display_name === 'Carol')!.read_at).toBeTruthy();
    expect(
      await isForbidden(() => rows(carol, 'select * from public.message_readers($1)', [m.id])),
    ).toBe(true);
  });

  it('only the sender deletes a message; it stays as deleted with no text', async () => {
    const m = (
      await rows<{ id: string }>(bob, `select id from public.messages where body = 'Hello all'`)
    )[0];
    expect(await isForbidden(() => rows(carol, 'select public.delete_message($1)', [m.id]))).toBe(
      true,
    );
    await rows(bob, 'select public.delete_message($1)', [m.id]);
    const list = await rows<{ id: string; body: string; deleted_at: string | null }>(
      carol,
      'select * from public.list_messages($1)',
      [conv],
    );
    const gone = list.find((x) => x.id === m.id)!;
    expect(gone.body).toBe('');
    expect(gone.deleted_at).toBeTruthy();
  });
});
