import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { newGroup, setName } from './helpers';

describe('Phase 34: tables in the group chat', () => {
  let db: PGlite;
  let gid: string;

  beforeAll(async () => {
    db = await createTestDb();
    const alice = await createUser(db, '250788000001');
    await setName(db, alice, 'Alice');
    gid = await newGroup(db, alice, 'Station A');
  });
  afterAll(async () => {
    await db.close();
  });

  it('a long table is split over several cards that each fit a message', async () => {
    await asAdmin(db);
    const rows = Array.from({ length: 200 }, (_, i) => [
      `Mon ${String(i % 28).padStart(2, '0')} Dec`,
      'Main Gate',
      'Morning 06:00-14:00',
      'Alice, Bob, Carol, Dave',
    ]);
    await db.query(
      `select private.post_table($1, 'Big schedule', 'Duty · 01 Dec', $2::jsonb, $3::jsonb, 'Shared by Alice')`,
      [gid, JSON.stringify(['Date', 'Post', 'Shift', 'People']), JSON.stringify(rows)],
    );
    const cards = (
      await db.query<{ body: string }>(
        `select m.body from public.messages m join public.conversations c on c.id = m.conversation_id
          where c.group_id = $1 and m.kind = 'CARD' order by m.created_at, m.id`,
        [gid],
      )
    ).rows.map((r) => JSON.parse(r.body) as { title: string; rows: string[][] });
    expect(cards.length).toBeGreaterThan(1);
    expect(cards.every((c, i) => c.title === `Big schedule (${i + 1}/${cards.length})`)).toBe(true);
    expect(cards.flatMap((c) => c.rows)).toHaveLength(200);
    expect(cards.every((c) => JSON.stringify(c).length < 4000)).toBe(true);
  });

  it('a short table is one card without a page number', async () => {
    await asAdmin(db);
    await db.query(
      `select private.post_table($1, 'Small', null, '["Date","People"]'::jsonb, '[["Mon 01 Dec","Bob"]]'::jsonb, null)`,
      [gid],
    );
    const last = (
      await db.query<{ body: string }>(
        `select m.body from public.messages m join public.conversations c on c.id = m.conversation_id
          where c.group_id = $1 and m.kind = 'CARD' order by m.created_at desc, m.id limit 1`,
        [gid],
      )
    ).rows[0];
    expect(JSON.parse(last.body).title).toBe('Small');
  });
});
