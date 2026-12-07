import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { call, firstValue, isForbidden, setName } from './helpers';

const today = () => new Date().toISOString().slice(0, 10);

type Overview = {
  groups: Array<{
    name: string;
    admin_name: string;
    members: number;
    required: number;
    filled: number;
    open_places: number;
    away: number;
    needs_replacement: number;
    schedules_today: number;
  }>;
  totals: Record<string, number>;
};

describe('Phase 35: the community admin sees coverage and shared schedules, read-only', () => {
  let db: PGlite;
  let zed: string; // community admin
  let bob: string; // admin of G1
  let carol: string; // admin of G2
  let mia: string; // member of G1
  let erin: string; // outsider
  let community: string;
  let g1: string;
  let sched: string;
  let draft: string;
  let phone = 0;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const overview = () => one<Overview>(zed, 'select public.community_overview($1)', [community]);

  async function person(name: string) {
    phone += 1;
    const id = await createUser(db, `25078896${String(phone).padStart(4, '0')}`);
    await setName(db, id, name);
    return id;
  }
  async function group(name: string, admin: string, members: string[]) {
    await asAdmin(db);
    const id = (
      await db.query<{ id: string }>(
        `insert into public.groups (name, admin_user_id, community_id) values ($1, $2, $3) returning id`,
        [name, admin, community],
      )
    ).rows[0].id;
    for (const u of [admin, ...members]) {
      await db.query(`insert into public.group_members (group_id, user_id) values ($1, $2)`, [
        id,
        u,
      ]);
    }
    return id;
  }

  beforeAll(async () => {
    db = await createTestDb();
    zed = await person('Zed');
    bob = await person('Bob');
    carol = await person('Carol');
    mia = await person('Mia');
    erin = await person('Erin');
    community = await one<string>(zed, 'select public.create_community($1, $2)', ['Police', 'x']);
    g1 = await group('Station 1', bob, [mia]);
    // A second group of the same community, with its own admin.
    await group('Station 2', carol, []);
    // Station 1 has a duty with one post and one shift of two people, every day.
    const duty = await one<string>(
      bob,
      `select public.create_duty($1, 'Security', null, '#1B3168', null, null)`,
      [g1],
    );
    const post = await one<string>(
      bob,
      `select public.create_post($1, 'Gate', null, null, 'FREQ=DAILY')`,
      [duty],
    );
    await one(bob, `select public.create_shift($1, 'Day', '00:00', '23:59', 2)`, [post]);
    sched = await one<string>(
      bob,
      `select public.create_schedule($1, 'Week', $2::uuid[], 'WEEKLY', $3::date)`,
      [g1, [duty], today()],
    );
    draft = await one<string>(
      bob,
      `select public.create_schedule($1, 'Next draft', $2::uuid[], 'WEEKLY', $3::date)`,
      [g1, [duty], today()],
    );
  });
  afterAll(async () => {
    await db.close();
  });

  it('a draft is hidden, and so is a schedule that is not shared yet', async () => {
    expect(await isForbidden(() => rows(zed, 'select public.get_schedule($1)', [sched]))).toBe(
      true,
    );
    expect(
      await rows(zed, 'select * from public.list_community_schedules($1)', [community]),
    ).toEqual([]);
    const o = await overview();
    expect(o.groups.find((g) => g.name === 'Station 1')!.required).toBe(0);
  });

  it('once shared: the community admin reads it (coverage), the outsider still cannot', async () => {
    const board = await one<{ slots: Array<{ id: string; user_id: string | null }> }>(
      bob,
      'select public.get_schedule($1)',
      [sched],
    );
    await rows(bob, 'select public.apply_assignments($1, $2::jsonb, $3)', [
      sched,
      JSON.stringify([{ op: 'assign', slot: board.slots[0].id, user: mia }]),
      'ok',
    ]);
    await rows(bob, 'select public.share_schedule($1)', [sched]);
    const seen = await one<{ status: string }>(zed, 'select public.get_schedule($1)', [sched]);
    expect(seen.status).toBe('SHARED');
    const list = await rows<{ name: string; group_name: string }>(
      zed,
      'select * from public.list_community_schedules($1)',
      [community],
    );
    expect(list.map((l) => `${l.group_name}:${l.name}`)).toEqual(['Station 1:Week']);
    expect(await isForbidden(() => rows(erin, 'select public.get_schedule($1)', [sched]))).toBe(
      true,
    );
    // the draft stays hidden from the community admin
    expect(await isForbidden(() => rows(zed, 'select public.get_schedule($1)', [draft]))).toBe(
      true,
    );
  });

  it('the community admin gets numbers only: no chat, no tasks, no edit rights', async () => {
    await asAdmin(db);
    await db.query(`select private.ensure_group_conversation($1)`, [g1]);
    expect(await rows(zed, `select * from public.conversations where group_id = $1`, [g1])).toEqual(
      [],
    );
    expect(
      await rows(zed, 'select * from public.list_tasks($1)', [g1]).catch(() => 'forbidden'),
    ).toBe('forbidden');
    expect(
      await isForbidden(() =>
        rows(zed, 'select public.apply_assignments($1, $2::jsonb, $3)', [sched, '[]', 'x']),
      ),
    ).toBe(true);
  });

  it('the overview shows today: required, filled and open places per group', async () => {
    const o = await overview();
    const g = o.groups.find((x) => x.name === 'Station 1')!;
    expect(g).toMatchObject({
      admin_name: 'Bob',
      members: 2,
      required: 2,
      filled: 1,
      open_places: 1,
      away: 0,
      schedules_today: 1,
    });
    expect(o.groups.find((x) => x.name === 'Station 2')).toMatchObject({ required: 0, filled: 0 });
    expect(o.totals).toMatchObject({
      groups: 2,
      members: 3,
      required: 2,
      filled: 1,
      open_places: 1,
    });
  });

  it('people who are away today are counted', async () => {
    await asAdmin(db);
    await db.query(
      `insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at)
       values ($1, $2, 'SICK', now() - interval '1 hour', now() + interval '2 days')`,
      [g1, mia],
    );
    const o = await overview();
    expect(o.groups.find((x) => x.name === 'Station 1')!.away).toBe(1);
    expect(o.totals.away).toBe(1);
  });

  it('only a community admin can ask; an outsider cannot even tell the community exists', async () => {
    for (const who of [bob, mia]) {
      expect(
        await isForbidden(() => rows(who, 'select public.community_overview($1)', [community])),
      ).toBe(true);
    }
    await expect(rows(erin, 'select public.community_overview($1)', [community])).rejects.toThrow(
      /not found/,
    );
    expect(
      await isForbidden(() =>
        rows(bob, 'select * from public.list_community_schedules($1)', [community]),
      ),
    ).toBe(true);
  });
});
