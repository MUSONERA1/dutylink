import { randomUUID } from 'node:crypto';
import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

const day = (offset: number) => {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
};
type Conv = { id: string; type: string; pinned: boolean };
type Pinned = { id: string; body: string; pinned_by_name: string };

describe('Phase 57: pins, deleting, form files', () => {
  let db: PGlite;
  let alice: string; // group admin
  let bob: string; // member
  let carol: string; // member
  let gid: string;
  let chat: string; // the group chat

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const convs = (as: string) =>
    rows<Conv>(as, 'select id, type, pinned from public.list_my_conversations()');
  const send = async (as: string, conv: string, body: string) =>
    (
      await rows<{ send_message: { id: string } }>(as, 'select public.send_message($1, $2, $3)', [
        conv,
        randomUUID(),
        body,
      ])
    )[0].send_message.id;
  const pinned = (as: string, conv: string) =>
    rows<Pinned>(as, 'select * from public.list_pinned_messages($1)', [conv]);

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
    gid = await newGroup(db, alice, 'Station A');
    await addMember(db, alice, gid, bob, '+250788000002');
    await addMember(db, alice, gid, carol, '+250788000003');
    chat = (await convs(bob)).find((c) => c.type === 'GROUP')!.id;
  });
  afterAll(async () => {
    await db.close();
  });

  describe('pinned chats', () => {
    it('a pinned chat comes first, for me only; at most 3', async () => {
      const groups = [chat];
      for (const name of ['B', 'C', 'D']) {
        const g = await newGroup(db, bob, `Station ${name}`);
        groups.push(
          (await convs(bob)).find((c) => c.type === 'GROUP' && !groups.includes(c.id))!.id,
        );
        expect(g).toBeTruthy();
      }
      await rows(bob, 'select public.set_chat_pinned($1, true)', [chat]);
      const mine = await convs(bob);
      expect(mine[0]).toMatchObject({ id: chat, pinned: true });
      expect((await convs(carol)).find((c) => c.id === chat)!.pinned).toBe(false);
      await rows(bob, 'select public.set_chat_pinned($1, true)', [groups[1]]);
      await rows(bob, 'select public.set_chat_pinned($1, true)', [groups[2]]);
      await expect(
        rows(bob, 'select public.set_chat_pinned($1, true)', [groups[3]]),
      ).rejects.toThrow(/up to 3 chats/);
      await rows(bob, 'select public.set_chat_pinned($1, false)', [groups[2]]);
      await rows(bob, 'select public.set_chat_pinned($1, true)', [groups[3]]);
      expect((await convs(bob)).filter((c) => c.pinned)).toHaveLength(3);
    });
  });

  describe('pinned messages', () => {
    it('anyone who may write pins a message for a while; everybody sees it; unpin', async () => {
      const m = await send(bob, chat, 'Parade at 6');
      await expect(rows(bob, 'select public.pin_message($1, 60)', [m])).rejects.toThrow(
        /24 hours, 7 days or 30 days/,
      );
      await rows(bob, 'select public.pin_message($1, 86400)', [m]);
      const [p] = await pinned(carol, chat);
      expect(p).toMatchObject({ id: m, body: 'Parade at 6', pinned_by_name: 'Bob' });
      const sys = await rows<{ body: string }>(
        carol,
        `select body from public.list_messages($1) where kind = 'SYSTEM'`,
        [chat],
      );
      expect(sys.map((s) => s.body)).toContain('Bob pinned a message');
      await rows(carol, 'select public.unpin_message($1)', [m]);
      expect(await pinned(bob, chat)).toEqual([]);
    });

    it('at most 3: a fourth pin unpins the oldest; an expired pin is gone', async () => {
      const ids: string[] = [];
      for (const body of ['one', 'two', 'three', 'four']) {
        const id = await send(alice, chat, body);
        ids.push(id);
        await rows(alice, 'select public.pin_message($1, 604800)', [id]);
      }
      expect((await pinned(bob, chat)).map((p) => p.body)).toEqual(['four', 'three', 'two']);
      await asAdmin(db);
      await db.query(
        `update public.messages set pinned_until = now() - interval '1 minute' where id = $1`,
        [ids[3]],
      );
      expect((await pinned(bob, chat)).map((p) => p.body)).toEqual(['three', 'two']);
    });

    it('somebody outside the chat cannot pin or read pins', async () => {
      const outsider = await createUser(db, '250788000009');
      const m = await send(bob, chat, 'secret');
      expect(
        await isForbidden(() => rows(outsider, 'select public.pin_message($1, 86400)', [m])),
      ).toBe(true);
      expect(await isForbidden(() => pinned(outsider, chat))).toBe(true);
    });
  });

  describe('deleting', () => {
    it('my notifications: some or all, never somebody else’s', async () => {
      await asAdmin(db);
      await db.query(
        `insert into public.notifications (user_id, type, payload) values ($1, 'x', '{}'), ($1, 'y', '{}'), ($2, 'z', '{}')`,
        [bob, carol],
      );
      const mine = await rows<{ id: string }>(bob, 'select id from public.notifications');
      const carols = await rows<{ id: string }>(carol, 'select id from public.notifications');
      // Bob tries Carol's: nothing happens to it.
      expect(
        await one<number>(bob, 'select public.delete_my_notifications($1::uuid[])', [
          [carols[0].id, mine[0].id],
        ]),
      ).toBe(1);
      expect(await rows(carol, 'select id from public.notifications')).toHaveLength(carols.length);
      await one<number>(bob, 'select public.delete_my_notifications()');
      expect(await rows(bob, 'select id from public.notifications')).toEqual([]);
    });

    it('an announcement: its writer or the group admin, not another member', async () => {
      await rows(alice, `select public.send_group_announcement($1, 'Kit check', 'Bring boots')`, [
        gid,
      ]);
      const [a] = await rows<{ id: string }>(
        alice,
        'select id from public.list_group_announcements($1)',
        [gid],
      );
      expect(
        await isForbidden(() => rows(bob, 'select public.delete_announcement($1)', [a.id])),
      ).toBe(true);
      await rows(alice, 'select public.delete_announcement($1)', [a.id]);
      expect(await rows(bob, 'select id from public.list_group_announcements($1)', [gid])).toEqual(
        [],
      );
    });

    it('a task I finished or accepted leaves my list; not one still waiting', async () => {
      const task = await one<string>(
        alice,
        `select public.create_task($1, 'Clean the yard', null, null, 'NORMAL', '[]'::jsonb, 'ROUTINE', $2::date, null, null, null, null, 'FREQ=DAILY', 'FIXED', '{}'::uuid[], '{}'::uuid[], null, null, false)`,
        [gid, day(0)],
      );
      await rows(alice, `select public.save_task_days($1, $2::jsonb)`, [
        task,
        JSON.stringify([
          { date: day(0), users: [bob] },
          { date: day(1), users: [bob] },
        ]),
      ]);
      await rows(alice, `select public.share_task_days($1, $2::date, $3::date, false, true)`, [
        task,
        day(0),
        day(1),
      ]);
      const list = () =>
        rows<{ id: string; occ_date: Date }>(
          bob,
          'select * from public.my_tasks($1::date, $2::date)',
          [day(0), day(1)],
        );
      const [first, second] = await list();
      await expect(rows(bob, 'select public.hide_my_task($1)', [first.id])).rejects.toThrow(
        /accepted or finished/,
      );
      expect(
        await isForbidden(() => rows(carol, 'select public.hide_my_task($1)', [first.id])),
      ).toBe(true);
      await one<number>(bob, 'select public.accept_task_days($1, $2::date, $3::date)', [
        task,
        day(0),
        day(0),
      ]);
      await rows(bob, 'select public.hide_my_task($1)', [first.id]);
      expect((await list()).map((t) => t.id)).toEqual([second.id]);
    });
  });

  describe('form files', () => {
    it('first and last name are typed; a file is an attachment in my folder', async () => {
      const t = await one<string>(
        alice,
        'select public.save_request_type($1, null, $2, false, $3::uuid[], true, null, false, $4::jsonb)',
        [
          gid,
          'Sick leave',
          [],
          JSON.stringify([
            { id: 'fn', label: 'First name', type: 'FIRST_NAME', required: true },
            { id: 'ln', label: 'Last name', type: 'LAST_NAME' },
            { id: 'doc', label: 'Medical file', type: 'FILE' },
          ]),
        ],
      );
      const apply = (answers: Record<string, string>) =>
        one<string>(
          bob,
          'select public.create_typed_request($1, null, null, null, null, $2::jsonb)',
          [t, JSON.stringify(answers)],
        );
      await expect(apply({ fn: 'Bob', doc: `${gid}/${carol}/x.pdf` })).rejects.toThrow(
        /uploaded by you/,
      );
      const id = await apply({ fn: 'Bob', ln: 'Kamanzi', doc: `${gid}/${bob}/note.pdf` });
      const [r] = await rows<{ answers: Array<{ type: string; value: string }> }>(
        alice,
        `select answers from public.list_availability_requests($1, 'inbox') where id = $2`,
        [gid, id],
      );
      expect(r.answers.map((a) => a.type)).toEqual(['FIRST_NAME', 'LAST_NAME', 'FILE']);
      await asAdmin(db);
      const att = await db.query<{ attachments: string[] }>(
        'select attachments from public.availability_requests where id = $1',
        [id],
      );
      expect(att.rows[0].attachments).toEqual([`${gid}/${bob}/note.pdf`]);
    });
  });
});
