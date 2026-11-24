import { describe, expect, it, vi } from 'vitest';
import type { SupabaseClient } from '@supabase/supabase-js';
import { checkHealth } from './health';

function fakeClient(result: { data: unknown; error: { message: string } | null }) {
  return { rpc: vi.fn(async () => result) } as unknown as SupabaseClient;
}

describe('checkHealth', () => {
  it('returns the parsed payload from health()', async () => {
    const data = {
      status: 'ok',
      service: 'dutylink-supabase',
      version: '1',
      time: new Date().toISOString(),
    };
    const client = fakeClient({ data, error: null });
    await expect(checkHealth(client)).resolves.toMatchObject({ status: 'ok' });
    expect(client.rpc).toHaveBeenCalledWith('health');
  });

  it('throws the Supabase error message', async () => {
    await expect(
      checkHealth(fakeClient({ data: null, error: { message: 'JWT invalid' } })),
    ).rejects.toThrow('JWT invalid');
  });

  it('rejects a payload that does not match the shared schema', async () => {
    await expect(
      checkHealth(fakeClient({ data: { status: 'down' }, error: null })),
    ).rejects.toThrow();
  });
});
