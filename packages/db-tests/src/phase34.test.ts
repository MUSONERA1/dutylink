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
    // The cards get their time from clock_timestamp(). PGlite's clock can give the same value to
    // cards posted within the same millisecond (real Postgres counts microseconds), and equal
    // times have no defined order. So read the cards by page number and check that the times
    // never go backwards.
    const page = (title: string) => Number(/\((\d+)\/\d+\)$/.exec(title)?.[1] ?? NaN);
    const cards = (
      await db.query<{ body: string; at: number }>(
        `select m.body, extract(epoch from m.created_at)::float8 as at
           from public.messages m join public.conversations c on c.id = m.conversation_id
          where c.group_id = $1 and m.kind = 'CARD'`,
        [gid],
      )
    ).rows
      .map((r) => ({
        card: JSON.parse(r.body) as { title: string; rows: string[][] },
        at: Number(r.at),
      }))
      .sort((a, b) => page(a.card.title) - page(b.card.title));
    expect(cards.length).toBeGreaterThan(1);
    expect(
      cards.every(({ card }, i) => card.title === `Big schedule (${i + 1}/${cards.length})`),
    ).toBe(true);
    expect(cards.every(({ at }, i) => i === 0 || at >= cards[i - 1].at)).toBe(true);
    expect(cards.flatMap(({ card }) => card.rows)).toHaveLength(200);
    expect(cards.every(({ card }) => JSON.stringify(card).length < 4000)).toBe(true);
  });

  it('a short table is one card without a page number', async () => {
    await asAdmin(db);
    await db.query(
      `select private.post_table($1, 'Small', null, '["Date","People"]'::jsonb, '[["Mon 01 Dec","Bob"]]'::jsonb, null)`,
      [gid],
    );
    // Found by title, not by time: on PGlite it can share a millisecond with the cards above.
    const titles = (
      await db.query<{ title: string }>(
        `select m.body::jsonb ->> 'title' as title
           from public.messages m join public.conversations c on c.id = m.conversation_id
          where c.group_id = $1 and m.kind = 'CARD'`,
        [gid],
      )
    ).rows
      .map((r) => r.title)
      .filter((t) => t.startsWith('Small'));
    expect(titles).toEqual(['Small']);
  });
});
