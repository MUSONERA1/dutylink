import { healthResponseSchema } from './health';

describe('healthResponseSchema', () => {
  it('accepts a valid health payload', () => {
    const parsed = healthResponseSchema.parse({
      status: 'ok',
      service: 'dutylink-api',
      version: '0.1.0',
      time: new Date().toISOString(),
    });
    expect(parsed.status).toBe('ok');
  });

  it('rejects a payload with a wrong status', () => {
    expect(
      healthResponseSchema.safeParse({
        status: 'down',
        service: 'x',
        version: '1',
        time: new Date().toISOString(),
      }).success,
    ).toBe(false);
  });
});
