import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, createTestDb } from './harness';

type Call = { url: string; body: Record<string, unknown>; headers: Record<string, string> };

describe('Phase 58: sign-in codes by SMS through an Android phone gateway', () => {
  let db: PGlite;

  const hook = async (event: unknown) => {
    await asAdmin(db);
    const r = await db.query<{ r: Record<string, unknown> }>(
      'select public.send_sms_via_gateway($1::jsonb) as r',
      [JSON.stringify(event)],
    );
    return r.rows[0].r;
  };
  const event = (phone: string, otp = '123456') => ({
    user: { id: 'x', phone },
    sms: { otp },
  });

  beforeAll(async () => {
    db = await createTestDb();
    await asAdmin(db);
    // pg_net is Supabase's; here a stand-in keeps what would have been sent.
    await db.exec(`
      create schema if not exists net;
      create table net.calls (url text, body jsonb, headers jsonb);
      create function net.http_post(url text, body jsonb default '{}', params jsonb default '{}',
                                    headers jsonb default '{}', timeout_milliseconds integer default 5000)
      returns bigint language sql as $$
        insert into net.calls values (url, body, headers) returning 1::bigint;
      $$;
    `);
  });
  afterAll(async () => {
    await db.close();
  });

  it('says so when the gateway is not set up, or the event is incomplete', async () => {
    expect(await hook(event('250788000001'))).toEqual({
      error: { http_code: 500, message: 'the SMS gateway is not set up' },
    });
    await db.query(
      `insert into private.secrets (name, value) values ('sms_gateway_user', 'ABCD'), ('sms_gateway_password', 'secret')`,
    );
    expect(await hook({ user: {}, sms: { otp: '123456' } })).toEqual({
      error: { http_code: 400, message: 'phone number or code missing' },
    });
  });

  it('asks the gateway to send the code to the number, with its login', async () => {
    expect(await hook(event('250788000001', '654321'))).toEqual({});
    const calls = (await db.query<Call>('select url, body, headers from net.calls')).rows;
    expect(calls).toHaveLength(1);
    const [c] = calls;
    expect(c.url).toBe('https://api.sms-gate.app/3rdparty/v1/messages');
    expect(c.body.phoneNumbers).toEqual(['+250788000001']);
    expect((c.body.textMessage as { text: string }).text).toContain('654321');
    expect(c.headers.Authorization).toBe(`Basic ${Buffer.from('ABCD:secret').toString('base64')}`);
  });

  it('a private gateway can be used instead of the public cloud', async () => {
    await db.query(
      `insert into private.secrets (name, value) values ('sms_gateway_url', 'https://sms.example.rw/messages')`,
    );
    await hook(event('+250788000002'));
    const last = (
      await db.query<Call>('select url, body from net.calls order by ctid desc limit 1')
    ).rows[0];
    expect(last.url).toBe('https://sms.example.rw/messages');
    expect(last.body.phoneNumbers).toEqual(['+250788000002']);
  });

  it('no app user can call it', async () => {
    await expect(
      db.query(`set role authenticated; select public.send_sms_via_gateway('{}'::jsonb)`),
    ).rejects.toThrow();
    await asAdmin(db);
  });
});
