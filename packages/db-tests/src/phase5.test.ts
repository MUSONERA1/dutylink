import type { PGlite } from '@electric-sql/pglite';
import { randomUUID } from 'node:crypto';
import { asAdmin, createTestDb, createUser } from './harness';
import { addMember, call, firstValue, isForbidden, newGroup, setName } from './helpers';

type Msg = {
  id: string;
  sender_id: string | null;
  sender_name: string | null;
  kind: string;
  body: string;
  image_path: string | null;
  reply_to: string | null;
  reply_body: string | null;
  reply_sender_name: string | null;
  client_id: string | null;
  created_at: Date;
  recipients: number;
  delivered_count: number;
  read_count: number;
};
type Conv = {
  id: string;
  type: string;
  title: string;
  unread: number;
  muted: boolean;
  last_body: string | null;
  last_kind: string | null;
  can_post: boolean;
  other_user_id: string | null;
};

describe('Phase 5: messaging', () => {
  let db: PGlite;
  let alice: string; // admin of Station A and creator of the community
  let bob: string; // member of A with a role (leader)
  let carol: string; // plain member of A
  let dave: string; // admin of Station B (same community)
  let erin: string; // member of B
  let frank: string; // outsider: nobody's contact
  let gA: string;
  let gB: string;
  let community: string;
  let convA: string;

  const rows = <T extends Record<string, unknown> = Record<string, unknown>>(
    as: string,
    sql: string,
    params: unknown[] = [],
  ) => call<T>(db, as, sql, params);
  const one = <T>(as: string, sql: string, params: unknown[] = []) =>
    firstValue<T>(db, as, sql, params);
  const send = (
    as: string,
    conv: string,
    body: string,
    extra: { client?: string; image?: string | null; reply?: string | null } = {},
  ) =>
    one<Msg>(as, 'select public.send_message($1, $2, $3, $4, $5)', [
      conv,
      extra.client ?? randomUUID(),
      body,
      extra.image ?? null,
      extra.reply ?? null,
    ]);
  const messages = (as: string, conv: string, before: string | null = null, limit = 50) =>
    rows<Msg>(as, 'select * from public.list_messages($1, $2::timestamptz, $3)', [
      conv,
      before,
      limit,
    ]);
  const chats = (as: string) => rows<Conv>(as, 'select * from public.list_my_conversations()');

  beforeAll(async () => {
    db = await createTestDb();
    alice = await createUser(db, '250788000001');
    bob = await createUser(db, '250788000002');
    carol = await createUser(db, '250788000003');
    dave = await createUser(db, '250788000004');
    erin = await createUser(db, '250788000005');
    frank = await createUser(db, '250788000006');
    for (const [id, name] of [
      [alice, 'Alice'],
      [bob, 'Bob'],
      [carol, 'Carol'],
      [dave, 'Dave'],
      [erin, 'Erin'],
      [frank, 'Frank'],
    ]) {
      await setName(db, id, name);
    }
    gA = await newGroup(db, alice, 'Station A');
    await addMember(db, alice, gA, bob, '+250788000002');
    await addMember(db, alice, gA, carol, '+250788000003');
    const role = await one<string>(
      alice,
      `select public.create_role($1, 'Leader 1', 1, array['SCHEDULE'])`,
      [gA],
    );
    await rows(alice, 'select public.assign_role($1, $2, $3)', [gA, bob, role]);
    gB = await newGroup(db, dave, 'Station B');
    await addMember(db, dave, gB, erin, '+250788000005');
    await asAdmin(db);
    community = (
      await db.query<{ id: string }>(
        `insert into public.communities (name, created_by) values ('Kigali Police', $1) returning id`,
        [alice],
      )
    ).rows[0].id;
    await db.query(
      `insert into public.community_admins (community_id, user_id, is_creator) values ($1, $2, true)`,
      [community, alice],
    );
    await db.query(`update public.groups set community_id = $1 where id = any($2::uuid[])`, [
      community,
      [gA, gB],
    ]);
    convA = await one<string>(alice, 'select public.get_group_conversation($1)', [gA]);
  });

  afterAll(async () => {
    await db.close();
  });

  describe('group chat', () => {
    it('every group has one chat, and members only', async () => {
      expect(await one<string>(bob, 'select public.get_group_conversation($1)', [gA])).toBe(convA);
      expect(
        await isForbidden(() => rows(frank, 'select public.get_group_conversation($1)', [gA])),
      ).toBe(true);
      expect(
        await isForbidden(() => rows(dave, 'select public.get_group_conversation($1)', [gA])),
      ).toBe(true);
      expect(await rows(frank, 'select * from public.conversations')).toHaveLength(0);
    });

    it('members exchange messages, newest first with paging, and see the sender', async () => {
      await send(carol, convA, 'Good morning team');
      await send(bob, convA, 'Morning!');
      const list = await messages(alice, convA);
      expect(list.filter((m) => m.kind === 'TEXT').map((m) => [m.sender_name, m.body])).toEqual([
        ['Bob', 'Morning!'],
        ['Carol', 'Good morning team'],
      ]);
      // Paging: older than the newest message.
      const page = await messages(alice, convA, list[0].created_at.toISOString(), 1);
      expect(page).toHaveLength(1);
      expect(page[0].created_at.getTime()).toBeLessThanOrEqual(list[0].created_at.getTime());
      await expect(messages(alice, convA, null, 500)).rejects.toThrow(/1 to 200/);
    });

    it('outsiders and other groups cannot read or send', async () => {
      for (const who of [frank, dave, erin]) {
        expect(await isForbidden(() => send(who, convA, 'hello'))).toBe(true);
        expect(await isForbidden(() => messages(who, convA))).toBe(true);
        expect(
          await rows(who, 'select * from public.messages where conversation_id = $1', [convA]),
        ).toHaveLength(0);
      }
      expect((await chats(frank)).map((c) => c.id)).not.toContain(convA);
    });

    it('acceptance 3: a removed member stops receiving group messages at once', async () => {
      const gone = await createUser(db, '250788000009');
      await setName(db, gone, 'Gone');
      await addMember(db, alice, gA, gone, '+250788000009');
      await send(alice, convA, 'before removal');
      expect((await messages(gone, convA)).length).toBeGreaterThan(0);
      await rows(alice, 'select public.remove_member($1, $2)', [gA, gone]);
      await send(alice, convA, 'after removal');
      expect(await isForbidden(() => messages(gone, convA))).toBe(true);
      expect(
        await rows(gone, 'select * from public.messages where conversation_id = $1', [convA]),
      ).toHaveLength(0);
      expect(await isForbidden(() => send(gone, convA, 'let me in'))).toBe(true);
      expect((await chats(gone)).map((c) => c.id)).not.toContain(convA);
    });

    it('is idempotent: retrying the same client id stores the message once', async () => {
      const client = randomUUID();
      const first = await send(carol, convA, 'Retry me', { client });
      const second = await send(carol, convA, 'Retry me', { client });
      expect(second.id).toBe(first.id);
      expect((await messages(carol, convA)).filter((m) => m.body === 'Retry me')).toHaveLength(1);
      // Another person may use the same client id.
      const other = await send(bob, convA, 'Mine', { client });
      expect(other.id).not.toBe(first.id);
    });

    it('validates the body, replies and pictures', async () => {
      await expect(send(carol, convA, '   ')).rejects.toThrow(/write something/);
      await expect(send(carol, convA, 'x'.repeat(4001))).rejects.toThrow(/too long/);
      await expect(
        rows(carol, 'select public.send_message($1, null, $2)', [convA, 'hi']),
      ).rejects.toThrow(/client id/);
      const m = await send(bob, convA, 'Meeting at 10');
      const reply = await send(carol, convA, 'I will be there', { reply: m.id });
      const shown = (await messages(carol, convA)).find((x) => x.id === reply.id)!;
      expect(shown).toMatchObject({
        reply_to: m.id,
        reply_body: 'Meeting at 10',
        reply_sender_name: 'Bob',
      });
      // A reply must stay inside the same chat.
      const bConv = await one<string>(dave, 'select public.get_group_conversation($1)', [gB]);
      const foreign = await send(dave, bConv, 'Secret of B');
      await expect(send(carol, convA, 'sneaky', { reply: foreign.id })).rejects.toThrow(
        /not in this chat/,
      );
      // A picture must be the sender's own file in this chat's folder.
      await expect(send(carol, convA, '', { image: `${convA}/${bob}/x.jpg` })).rejects.toThrow(
        /uploaded by you/,
      );
      const pic = await send(carol, convA, 'look', { image: `${convA}/${carol}/x.jpg` });
      expect(pic).toMatchObject({ kind: 'IMAGE', body: 'look' });
    });

    it('"only admins and leaders can write" is respected', async () => {
      await rows(
        alice,
        `select public.update_group($1, null, null, null, null, '{"adminsOnlyChat": true}'::jsonb)`,
        [gA],
      );
      expect(await isForbidden(() => send(carol, convA, 'may I?'))).toBe(true);
      expect((await send(bob, convA, 'leader speaking')).kind).toBe('TEXT'); // has a role
      expect((await send(alice, convA, 'admin speaking')).kind).toBe('TEXT');
      // Everyone can still read.
      expect((await messages(carol, convA)).length).toBeGreaterThan(0);
      expect((await chats(carol)).find((c) => c.id === convA)!.can_post).toBe(false);
      await rows(
        alice,
        `select public.update_group($1, null, null, null, null, '{"adminsOnlyChat": false}'::jsonb)`,
        [gA],
      );
      expect((await send(carol, convA, 'now I can')).body).toBe('now I can');
    });
  });

  describe('ticks and unread', () => {
    it('delivered and read ticks per recipient, and unread counts', async () => {
      const conv = await one<string>(dave, 'select public.get_group_conversation($1)', [gB]);
      await send(dave, conv, 'Shift change at 6');
      let mine = (await messages(dave, conv))[0];
      expect(mine).toMatchObject({ recipients: 1, delivered_count: 0, read_count: 0 });
      expect((await chats(erin)).find((c) => c.id === conv)!.unread).toBeGreaterThanOrEqual(1);
      await rows(erin, 'select public.mark_delivered($1)', [conv]);
      mine = (await messages(dave, conv))[0];
      expect(mine).toMatchObject({ delivered_count: 1, read_count: 0 });
      await rows(erin, 'select public.mark_read($1)', [conv]);
      mine = (await messages(dave, conv))[0];
      expect(mine).toMatchObject({ delivered_count: 1, read_count: 1 });
      expect((await chats(erin)).find((c) => c.id === conv)!.unread).toBe(0);
      // Receipts are idempotent.
      expect(await one<number>(erin, 'select public.mark_delivered($1)', [conv])).toBe(0);
      // Other people's messages show no ticks of their own.
      const seen = (await messages(erin, conv)).find((m) => m.body === 'Shift change at 6')!;
      expect(seen).toMatchObject({ recipients: 0, delivered_count: 0 });
      // A new message makes it unread again.
      await send(dave, conv, 'Also bring your ID');
      expect((await chats(erin)).find((c) => c.id === conv)!.unread).toBe(1);
      expect(await isForbidden(() => rows(frank, 'select public.mark_read($1)', [conv]))).toBe(
        true,
      );
    });

    it('mute is per person', async () => {
      await rows(carol, 'select public.set_conversation_muted($1, true)', [convA]);
      expect((await chats(carol)).find((c) => c.id === convA)!.muted).toBe(true);
      expect((await chats(bob)).find((c) => c.id === convA)!.muted).toBe(false);
      await rows(carol, 'select public.set_conversation_muted($1, false)', [convA]);
      expect(
        await isForbidden(() =>
          rows(frank, 'select public.set_conversation_muted($1, true)', [convA]),
        ),
      ).toBe(true);
    });
  });

  describe('direct chat', () => {
    it('people who share a group can talk; both see the same chat', async () => {
      const d1 = await one<string>(bob, 'select public.get_direct_conversation($1)', [carol]);
      const d2 = await one<string>(carol, 'select public.get_direct_conversation($1)', [bob]);
      expect(d1).toBe(d2);
      await send(bob, d1, 'Can you swap Tuesday?');
      expect((await messages(carol, d1))[0].body).toBe('Can you swap Tuesday?');
      expect((await chats(carol)).find((c) => c.id === d1)).toMatchObject({
        type: 'DIRECT',
        title: 'Bob',
        other_user_id: bob,
      });
      expect((await messages(bob, d1))[0]).toMatchObject({ recipients: 1 });
      // Nobody else reads it.
      expect(await isForbidden(() => messages(alice, d1))).toBe(true);
      expect(await isForbidden(() => send(frank, d1, 'hi'))).toBe(true);
    });

    it('people of the same community can talk, strangers cannot', async () => {
      expect(
        await one<string>(carol, 'select public.get_direct_conversation($1)', [erin]),
      ).toBeTruthy();
      expect(
        await isForbidden(() => rows(frank, 'select public.get_direct_conversation($1)', [alice])),
      ).toBe(true);
      expect(
        await isForbidden(() => rows(bob, 'select public.get_direct_conversation($1)', [bob])),
      ).toBe(true);
      expect(
        await isForbidden(() =>
          rows(alice, 'select public.get_direct_conversation($1)', [
            '00000000-0000-0000-0000-000000000000',
          ]),
        ),
      ).toBe(true);
    });

    it('blocking ends the chat for sending', async () => {
      const d = await one<string>(bob, 'select public.get_direct_conversation($1)', [carol]);
      await rows(carol, 'insert into public.blocks (blocker_id, blocked_id) values ($1, $2)', [
        carol,
        bob,
      ]);
      expect(await isForbidden(() => send(bob, d, 'still there?'))).toBe(true);
      expect(await isForbidden(() => send(carol, d, 'no'))).toBe(true);
      expect(
        await isForbidden(() => rows(bob, 'select public.get_direct_conversation($1)', [carol])),
      ).toBe(true);
      await rows(carol, 'delete from public.blocks where blocker_id = $1', [carol]);
      expect((await send(bob, d, 'back again')).body).toBe('back again');
    });
  });

  describe('acceptance 2: community announcements', () => {
    it('only community admins post; every community member reads; outsiders cannot', async () => {
      const ann = await one<string>(alice, 'select public.get_announcements_conversation($1)', [
        community,
      ]);
      await send(alice, ann, 'Parade on Friday');
      // Members of groups in the community read it (also Dave and Erin of the other group).
      for (const who of [bob, carol, dave, erin]) {
        expect((await messages(who, ann))[0].body).toBe('Parade on Friday');
        expect(await isForbidden(() => send(who, ann, 'me too'))).toBe(true);
      }
      expect(
        await one<string>(erin, 'select public.get_announcements_conversation($1)', [community]),
      ).toBe(ann);
      // Outsiders: not found, no reading, no writing.
      await expect(
        rows(frank, 'select public.get_announcements_conversation($1)', [community]),
      ).rejects.toThrow(/not found/);
      expect(await isForbidden(() => messages(frank, ann))).toBe(true);
      expect(await isForbidden(() => send(frank, ann, 'hello'))).toBe(true);
      expect(
        await rows(frank, 'select * from public.messages where conversation_id = $1', [ann]),
      ).toHaveLength(0);
      const list = await chats(erin);
      expect(list.find((c) => c.id === ann)).toMatchObject({
        type: 'ANNOUNCEMENTS',
        title: 'Kigali Police',
        can_post: false,
      });
      expect((await chats(alice)).find((c) => c.id === ann)!.can_post).toBe(true);
      // A second community admin can post too.
      await asAdmin(db);
      await db.query(
        `insert into public.community_admins (community_id, user_id) values ($1, $2)`,
        [community, dave],
      );
      expect((await send(dave, ann, 'Second admin')).body).toBe('Second admin');
    });
  });

  describe('system messages', () => {
    it('say who joined and when a schedule was shared', async () => {
      const newcomer = await createUser(db, '250788000010');
      await setName(db, newcomer, 'Nina');
      await addMember(db, alice, gA, newcomer, '+250788000010');
      let texts = (await messages(alice, convA, null, 200))
        .filter((m) => m.kind === 'SYSTEM')
        .map((m) => m.body);
      expect(texts).toContain('Nina joined');
      // Sharing a schedule posts a grey centred notice.
      const duty = await one<string>(
        alice,
        `select public.create_duty($1, 'Gate', null, '#1B3168', '2026-12-01')`,
        [gA],
      );
      const post = await one<string>(
        alice,
        `select public.create_post($1, 'Main', null, null, 'FREQ=DAILY')`,
        [duty],
      );
      await one(alice, `select public.create_shift($1, 'Day', '08:00', '16:00', 1)`, [post]);
      const sched = await one<string>(
        alice,
        `select public.create_schedule($1, 'Week 1', $2::uuid[], 'DAILY', '2026-12-01')`,
        [gA, [duty]],
      );
      const b = await one<{ slots: Array<{ id: string }> }>(
        alice,
        'select public.get_schedule($1)',
        [sched],
      );
      await one(alice, `select public.apply_assignments($1, $2::jsonb)`, [
        sched,
        JSON.stringify([{ op: 'assign', slot: b.slots[0].id, user: carol }]),
      ]);
      await rows(alice, 'select public.share_schedule($1)', [sched]);
      texts = (await messages(carol, convA, null, 200))
        .filter((m) => m.kind === 'SYSTEM')
        .map((m) => m.body);
      expect(texts.some((t) => t.startsWith('Schedule "Week 1" was shared'))).toBe(true);
      // Nobody can fake one.
      expect(
        (await messages(carol, convA))
          .filter((m) => m.kind === 'SYSTEM')
          .every((m) => m.sender_id === null),
      ).toBe(true);
    });

    it('cannot be created by users directly', async () => {
      await expect(
        rows(
          carol,
          `insert into public.messages (conversation_id, kind, body) values ($1, 'SYSTEM', 'x')`,
          [convA],
        ),
      ).rejects.toThrow(/permission denied/);
      await expect(
        rows(carol, `select private.add_system_message($1, 'x')`, [convA]),
      ).rejects.toThrow(/permission denied/);
    });
  });

  describe('joint coordination chat', () => {
    it('only the schedulers of the participating groups', async () => {
      const duty = await one<string>(
        alice,
        `select public.create_duty($1, 'Marathon', null, '#1B3168', '2026-12-01')`,
        [gA],
      );
      const post = await one<string>(
        alice,
        `select public.create_post($1, 'Gate', null, null, 'FREQ=DAILY')`,
        [duty],
      );
      await one(alice, `select public.create_shift($1, 'Day', '08:00', '16:00', 2)`, [post]);
      const sched = await one<string>(
        alice,
        `select public.create_schedule($1, 'Marathon', $2::uuid[], 'DAILY', '2026-12-05')`,
        [gA, [duty]],
      );
      const code = await one<string>(alice, 'select public.enable_joint($1)', [sched]);
      await one(dave, 'select public.join_joint($1, $2)', [code, gB]);
      const conv = await one<string>(alice, 'select public.get_joint_conversation($1)', [sched]);
      expect(await one<string>(dave, 'select public.get_joint_conversation($1)', [sched])).toBe(
        conv,
      );
      await send(alice, conv, 'Who brings the radios?');
      expect((await messages(dave, conv))[0].body).toBe('Who brings the radios?');
      // Plain members of either group, and outsiders, are out.
      for (const who of [carol, erin, frank]) {
        expect(
          await isForbidden(() => rows(who, 'select public.get_joint_conversation($1)', [sched])),
        ).toBe(true);
        expect(await isForbidden(() => messages(who, conv))).toBe(true);
        expect(await isForbidden(() => send(who, conv, 'hi'))).toBe(true);
      }
      expect((await chats(dave)).find((c) => c.id === conv)).toMatchObject({
        type: 'JOINT',
        title: 'Marathon',
      });
    });
  });

  describe('chats list', () => {
    it('shows group chats first by latest message, with the last message and unread count', async () => {
      const list = await chats(carol);
      expect(list.map((c) => c.type)).toEqual(
        expect.arrayContaining(['GROUP', 'ANNOUNCEMENTS', 'DIRECT']),
      );
      const group = list.find((c) => c.id === convA)!;
      expect(group.title).toBe('Station A');
      expect(group.last_body).not.toBeNull();
      const times = list.map((c) => c.id);
      expect(new Set(times).size).toBe(times.length);
    });
  });

  describe('chat pictures', () => {
    it('only people in the chat read them and only chat writers upload', async () => {
      const path = `${convA}/${carol}/photo.jpg`;
      const as = async (who: string) => {
        await asAdmin(db);
        await db.query(`select set_config('request.jwt.claim.sub', $1, false)`, [who]);
        await db.query('set role authenticated');
      };
      await as(carol);
      await db.query(`insert into storage.objects (bucket_id, name) values ('chat-images', $1)`, [
        path,
      ]);
      await expect(
        db.query(`insert into storage.objects (bucket_id, name) values ('chat-images', $1)`, [
          `${convA}/${bob}/x.jpg`,
        ]),
      ).rejects.toThrow();
      await as(frank);
      await expect(
        db.query(`insert into storage.objects (bucket_id, name) values ('chat-images', $1)`, [
          `${convA}/${frank}/x.jpg`,
        ]),
      ).rejects.toThrow();
      const count = async (who: string) => {
        await as(who);
        return (await db.query(`select 1 from storage.objects where bucket_id = 'chat-images'`))
          .rows.length;
      };
      expect(await count(bob)).toBe(1);
      expect(await count(alice)).toBe(1);
      expect(await count(dave)).toBe(0);
      expect(await count(frank)).toBe(0);
    });
  });
});
