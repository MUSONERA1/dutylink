import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { firstValue, newGroup, setName } from './helpers';

interface Slot {
  id: string;
  post_name: string;
  shift_name: string;
  date: string;
  unit: number;
  starts_at: string;
  ends_at: string;
  user_id: string | null;
  source: string | null;
  locked: boolean;
  warnings: unknown[];
}
interface Board {
  slots: Slot[];
}
interface Fill {
  applied: boolean;
  filled: number;
  kept: number;
  considered: number;
  unfilled: Array<{ slot: string; reason: string }>;
  inverse: Array<Record<string, unknown>>;
  problems: unknown[];
}

describe('Phase 44: a duty roster for two weeks or a month, filled well from its posts', () => {
  let db: PGlite;
  let seq = 0;
  let phone = 0;
  const uniq = (p: string) => `${p} ${++seq}`;

  beforeAll(async () => {
    db = await createTestDb();
  });
  afterAll(async () => {
    await db.close();
  });

  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);

  /** A group with an admin and (members - 1) more active members added directly. */
  async function team(members: number, settings: Record<string, number> | null = null) {
    await asAdmin(db);
    phone += 1;
    const admin = await createUser(db, `2507${String(phone).padStart(8, '0')}`);
    await setName(db, admin, 'Admin');
    const gid = await newGroup(db, admin, uniq('Team'));
    const ids = [admin];
    if (members > 1) {
      await asAdmin(db);
      const res = await db.query<{ id: string }>(
        `insert into auth.users (phone) select '2508' || lpad(($2::int * 1000 + g)::text, 8, '0') from generate_series(1, $1::int) g returning id`,
        [members - 1, phone],
      );
      const others = res.rows.map((r) => r.id);
      await db.query(
        `update public.profiles set display_name = 'M' || substr(id::text, 1, 6) where id = any($1::uuid[])`,
        [others],
      );
      await db.query(
        `insert into public.group_members (group_id, user_id) select $1, unnest($2::uuid[])`,
        [gid, others],
      );
      ids.push(...others);
    }
    if (settings) {
      await one(admin, `select public.update_group($1, null, null, null, null, $2::jsonb)`, [
        gid,
        JSON.stringify(settings),
      ]);
    }
    return { admin, gid, ids };
  }

  interface Shift {
    post: string;
    name: string;
    start: string;
    end: string;
    manpower: number;
    restriction?: unknown;
    rrule?: string;
  }
  async function duty(t: { admin: string; gid: string }, shifts: Shift[], from = '2026-12-01') {
    const d = await one<string>(
      t.admin,
      `select public.create_duty($1, $2, null, '#1B3168', $3::date)`,
      [t.gid, uniq('Duty'), from],
    );
    const posts = new Map<string, string>();
    for (const s of shifts) {
      if (!posts.has(s.post)) {
        posts.set(
          s.post,
          await one<string>(
            t.admin,
            `select public.create_post($1, $2, null, null, $3, null, null, '{}', $4::jsonb)`,
            [
              d,
              s.post,
              s.rrule ?? 'FREQ=DAILY',
              s.restriction ? JSON.stringify(s.restriction) : null,
            ],
          ),
        );
      }
      await one(t.admin, `select public.create_shift($1, $2, $3::time, $4::time, $5)`, [
        posts.get(s.post),
        s.name,
        s.start,
        s.end,
        s.manpower,
      ]);
    }
    return d;
  }
  const newSchedule = (
    t: { admin: string; gid: string },
    d: string,
    start = '2026-12-01',
    period = 'WEEKLY',
  ) =>
    one<string>(t.admin, 'select public.create_schedule($1, $2, $3::uuid[], $4, $5::date)', [
      t.gid,
      uniq('S'),
      [d],
      period,
      start,
    ]);
  const board = (as: string, id: string) => one<Board>(as, 'select public.get_schedule($1)', [id]);
  const fill = (as: string, id: string, options: Record<string, unknown> = {}) =>
    one<Fill>(as, 'select public.auto_fill_schedule($1, $2::jsonb)', [id, JSON.stringify(options)]);

  const hours = (s: Slot) => (Date.parse(s.ends_at) - Date.parse(s.starts_at)) / 3_600_000;
  const dayOfWeek = (iso: string) => new Date(`${iso}T00:00:00Z`).getUTCDay(); // 0 = Sunday

  it('a schedule covers one day, a week, two weeks or a month', async () => {
    const t = await team(1);
    const d = await duty(t, [
      { post: 'Gate', name: 'Day', start: '08:00', end: '16:00', manpower: 1 },
    ]);
    const span = async (period: string, start: string) => {
      const id = await newSchedule(t, d, start, period);
      const b = await one<{ start_date: string; end_date: string; period_type: string }>(
        t.admin,
        'select public.get_schedule($1)',
        [id],
      );
      return [b.period_type, b.start_date, b.end_date];
    };
    expect(await span('DAILY', '2027-01-04')).toEqual(['DAILY', '2027-01-04', '2027-01-04']);
    expect(await span('WEEKLY', '2027-01-04')).toEqual(['WEEKLY', '2027-01-04', '2027-01-10']);
    expect(await span('TWO_WEEKS', '2027-01-04')).toEqual([
      'TWO_WEEKS',
      '2027-01-04',
      '2027-01-17',
    ]);
    expect(await span('MONTHLY', '2027-01-01')).toEqual(['MONTHLY', '2027-01-01', '2027-01-31']);
    // A month from the 15th ends the day before the 15th of the next month; February is short.
    expect(await span('MONTHLY', '2027-02-15')).toEqual(['MONTHLY', '2027-02-15', '2027-03-14']);
    await expect(newSchedule(t, d, '2027-01-04', 'YEARLY')).rejects.toThrow(/period must be/);
  });

  it('a month of a station: every place filled, nobody twice at once, rest kept, work shared fairly, each post on its own days', async () => {
    const t = await team(16, { restHours: 8, maxShiftsPerDay: 1, maxShiftsPerWeek: 6 });
    const d = await duty(
      t,
      [
        { post: 'Main Gate', name: 'Morning', start: '06:00', end: '14:00', manpower: 2 },
        { post: 'Main Gate', name: 'Afternoon', start: '14:00', end: '22:00', manpower: 2 },
        { post: 'Main Gate', name: 'Night', start: '22:00', end: '06:00', manpower: 2 },
        { post: 'Patrol', name: 'Night', start: '22:00', end: '06:00', manpower: 1 },
        {
          post: 'Office',
          name: 'Day',
          start: '08:00',
          end: '17:00',
          manpower: 1,
          rrule: 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR',
        },
      ],
      '2027-01-01',
    );
    const id = await newSchedule(t, d, '2027-01-01', 'MONTHLY');
    const before = await board(t.admin, id);
    // January 2027: 31 days of Main Gate (6 people) and Patrol (1), 21 weekdays of Office (1).
    expect(before.slots).toHaveLength(31 * 6 + 31 + 21);
    const office = before.slots.filter((s) => s.post_name === 'Office');
    expect(office.every((s) => dayOfWeek(s.date) !== 0 && dayOfWeek(s.date) !== 6)).toBe(true);

    const result = await fill(t.admin, id);
    expect(result.unfilled).toEqual([]);
    const slots = (await board(t.admin, id)).slots;
    expect(slots.every((s) => s.user_id !== null)).toBe(true);

    const byPerson = new Map<string, Slot[]>();
    for (const s of slots) byPerson.set(s.user_id!, [...(byPerson.get(s.user_id!) ?? []), s]);
    for (const [, mine] of byPerson) {
      mine.sort((a, b) => a.starts_at.localeCompare(b.starts_at));
      for (let i = 1; i < mine.length; i++) {
        const gap = (Date.parse(mine[i].starts_at) - Date.parse(mine[i - 1].ends_at)) / 3_600_000;
        // Never two places at once, and at least 8 hours of rest between two shifts.
        expect(gap).toBeGreaterThanOrEqual(8);
      }
      // At most one shift a day.
      expect(new Set(mine.map((s) => s.date)).size).toBe(mine.length);
    }
    // Everybody works, and the hours are shared fairly: nobody has more than one shift's worth
    // (9 hours) above anybody else.
    expect(byPerson.size).toBe(16);
    const worked = [...byPerson.values()].map((mine) => mine.reduce((h, s) => h + hours(s), 0));
    // Nights are shared too (31 days x 3 nights over 16 people): at most three nights between the
    // most and the fewest. Before shifts had their own turns, the gap was 6 to 8.
    const nights = t.ids.map(
      (u) => (byPerson.get(u) ?? []).filter((s) => s.shift_name === 'Night').length,
    );
    expect(Math.max(...worked) - Math.min(...worked)).toBeLessThanOrEqual(9);
    expect(Math.max(...nights) - Math.min(...nights)).toBeLessThanOrEqual(3);
    // A month of auto-fill is heavy work for the in-memory database when every suite runs at once.
  }, 180_000);
});
