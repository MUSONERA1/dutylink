import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};

describe('Phase 31: assigning a task day by day, automatically, and sharing it', () => {
  let db: PGlite;
  let alice: string; // admin
  let bob: string;
  let carol: string;
  let dave: string;
  let gid: string;
  let daily: string;
  let once: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const create = (title: string, timing: 'ONCE' | 'ROUTINE', start: string, rrule: string | null) =>
    one<string>(
      alice,
      `select public.create_task($1, $2, null, null, 'NORMAL', '[]'::jsonb, $3, $4::date, null, null, null, null, $5, 'FIXED', '{}'::uuid[], '{}'::uuid[], null, null, false)`,
      [gid, title, timing, start, rrule],
    );
  const days = (task: string, from: string, to: string) =>
    rows<{ day: Date; users: Array<{ id: string; name: string }> }>(
      alice,
      'select * from public.task_days($1, $2::date, $3::date)',
      [task, from, to],
    );
  const note = async (user: string, type: string) => {
    await asAdmin(db);
    return (
      await db.query<{ payload: { dates: string[] } }>(
        `select payload from public.notifications where user_id = $1 and type = $2`,
        [user, type],
      )
    ).rows;
  };

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    dave = await createUser(db, '250788000004');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [dave, 'Dave'],
    ]) {
      await setName(db, id, name);
    }
    gid = await newGroup(db, alice, 'Station A');
    for (const [u, p] of [
      [bob, '+250788000002'],
      [carol, '+250788000003'],
      [dave, '+250788000004'],
    ]) {
      await addMember(db, alice, gid, u, p);
    }
    daily = await create('Clean the yard', 'ROUTINE', day(0), 'FREQ=DAILY');
    once = await create('Count stock', 'ONCE', day(2), null);
  });
  afterAll(async () => {
    await db.close();
  });

  it('shows the days of a routine in a week, nobody placed yet; a one-time task shows its one day', async () => {
    const week = await days(daily, day(0), day(6));
    expect(week).toHaveLength(7);
    expect(week.every((d) => d.users.length === 0)).toBe(true);
    const single = await days(once, day(0), day(6));
    expect(single).toHaveLength(1);
  });

  it('places one or more people on each day, saves it, and nobody is told until it is shared', async () => {
    await rows(alice, `select public.save_task_days($1, $2::jsonb)`, [
      daily,
      JSON.stringify([
        { date: day(0), users: [bob, carol] },
        { date: day(1), users: [dave] },
        { date: day(2), users: [bob] },
      ]),
    ]);
    const week = await days(daily, day(0), day(2));
    expect(week.map((d) => d.users.map((u) => u.name))).toEqual([
      ['Bob', 'Carol'],
      ['Dave'],
      ['Bob'],
    ]);
    expect(await note(bob, 'task_week')).toHaveLength(0);
    // the people already see their day in their own tasks
    const mine = await rows<{ title: string }>(
      bob,
      'select * from public.my_tasks($1::date, $2::date)',
      [day(0), day(3)],
    );
    expect(mine.filter((m) => m.title === 'Clean the yard')).toHaveLength(2);
  });

  it('changing a day replaces its people; an empty day is emptied', async () => {
    await rows(alice, `select public.save_task_days($1, $2::jsonb)`, [
      daily,
      JSON.stringify([
        { date: day(0), users: [carol] },
        { date: day(1), users: [] },
      ]),
    ]);
    const week = await days(daily, day(0), day(2));
    expect(week.map((d) => d.users.map((u) => u.name))).toEqual([['Carol'], [], ['Bob']]);
  });

  it('a day that is not a day of the task, or a stranger, is refused', async () => {
    await expect(
      rows(alice, `select public.save_task_days($1, $2::jsonb)`, [
        once,
        JSON.stringify([{ date: day(5), users: [bob] }]),
      ]),
    ).rejects.toThrow(/not a day of this task/);
    await expect(
      rows(alice, `select public.save_task_days($1, $2::jsonb)`, [
        daily,
        JSON.stringify([{ date: day(0), users: ['00000000-0000-0000-0000-000000000009'] }]),
      ]),
    ).rejects.toThrow(/active member/);
  });

  it('only a leader with MANAGE_TASKS can read, save, suggest or share', async () => {
    for (const sql of [
      `select * from public.task_days($1, current_date, current_date + 3)`,
      `select public.save_task_days($1, '[]'::jsonb)`,
      `select public.suggest_task_days($1, current_date, current_date + 3, 1)`,
      `select public.share_task_days($1, current_date, current_date + 3, true, true)`,
    ]) {
      expect(await isForbidden(() => rows(dave, sql, [daily]))).toBe(true);
    }
  });

  it('suggests fair turns: everybody once before anybody twice, nothing is saved', async () => {
    const t = await create('Water plants', 'ROUTINE', day(10), 'FREQ=DAILY');
    const s = await one<Array<{ date: string; users: string[] }>>(
      alice,
      `select public.suggest_task_days($1, $2::date, $3::date, 1)`,
      [t, day(10), day(13)],
    );
    expect(s).toHaveLength(4);
    const firstFour = s.map((d) => d.users[0]);
    expect(new Set(firstFour.slice(0, 4)).size).toBe(4); // 4 members, 4 days
    expect((await days(t, day(10), day(13))).every((d) => d.users.length === 0)).toBe(true);
    const two = await one<Array<{ users: string[] }>>(
      alice,
      `select public.suggest_task_days($1, $2::date, $3::date, 2)`,
      [t, day(10), day(11)],
    );
    expect(two.every((d) => d.users.length === 2 && d.users[0] !== d.users[1])).toBe(true);
  });

  it('a person who is away that day is not suggested', async () => {
    await asAdmin(db);
    await db.query(
      `insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at)
       values ($1, $2, 'BREAK', ($3::date)::timestamp at time zone 'Africa/Kigali', (($3::date) + 1)::timestamp at time zone 'Africa/Kigali')`,
      [gid, bob, day(20)],
    );
    const t = await create('Fuel check', 'ROUTINE', day(20), 'FREQ=DAILY');
    for (let i = 0; i < 3; i += 1) {
      const s = await one<Array<{ users: string[] }>>(
        alice,
        `select public.suggest_task_days($1, $2::date, $2::date, 3)`,
        [t, day(20)],
      );
      expect(s[0].users).not.toContain(bob);
    }
  });

  it('shares with the group, with the people, or both', async () => {
    await expect(
      rows(alice, `select public.share_task_days($1, $2::date, $3::date, false, false)`, [
        daily,
        day(0),
        day(6),
      ]),
    ).rejects.toThrow(/choose the group/);
    await rows(alice, `select public.share_task_days($1, $2::date, $3::date, false, true)`, [
      daily,
      day(0),
      day(6),
    ]);
    expect(await note(carol, 'task_week')).toHaveLength(1);
    expect(await note(bob, 'task_week')).toHaveLength(1);
    await rows(alice, `select public.share_task_days($1, $2::date, $3::date, true, false)`, [
      daily,
      day(0),
      day(6),
    ]);
    await asAdmin(db);
    const chat = (
      await db.query<{ body: string }>(
        `select m.body from public.messages m join public.conversations c on c.id = m.conversation_id
          where c.group_id = $1 and m.kind = 'CARD' and m.body like '%Clean the yard%'`,
        [gid],
      )
    ).rows;
    expect(chat).toHaveLength(1);
    const card = JSON.parse(chat[0].body) as { title: string; columns: string[]; rows: string[][] };
    expect(card.title).toBe('Clean the yard');
    expect(card.columns).toEqual(['Date', 'People']);
    expect(card.rows.map((r) => r[1]).join(' ')).toContain('Carol');
    // sharing with the group did not tell the people a second time
    expect(await note(carol, 'task_week')).toHaveLength(1);
  });

  it('editing the task keeps the days that were placed', async () => {
    const before = await days(daily, day(0), day(2));
    const t = (
      await rows<{ title: string }>(alice, 'select * from public.list_tasks($1)', [gid])
    ).find((x) => x.title === 'Clean the yard')!;
    expect(t).toBeTruthy();
    await rows(
      alice,
      `select public.update_task($1, 'Clean the whole yard', null, null, 'NORMAL', '[]'::jsonb, $2::date, null, null, null, null, 'FREQ=DAILY', 'PER_DAY', '{}'::uuid[], '{}'::uuid[], null, null, false)`,
      [daily, day(0)],
    );
    const after = await days(daily, day(0), day(2));
    expect(after.map((d) => d.users.map((u) => u.name))).toEqual(
      before.map((d) => d.users.map((u) => u.name)),
    );
  });
});
