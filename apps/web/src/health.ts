import { healthResponseSchema, type HealthResponse } from '@dutylink/shared';
import type { SupabaseClient } from '@supabase/supabase-js';
import { getSupabase } from './supabase';

/** Calls the public.health() SQL function, which proves the Supabase project is reachable. */
export async function checkHealth(client: SupabaseClient = getSupabase()): Promise<HealthResponse> {
  const { data, error } = await client.rpc('health');
  if (error) throw new Error(error.message);
  return healthResponseSchema.parse(data);
}
