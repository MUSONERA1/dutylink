import { createClient, type SupabaseClient } from '@supabase/supabase-js';

const url = import.meta.env.VITE_SUPABASE_URL as string | undefined;
const anonKey = import.meta.env.VITE_SUPABASE_ANON_KEY as string | undefined;

export const isConfigured =
  !!url &&
  url.startsWith('https://') &&
  !url.includes('YOUR-PROJECT-REF') &&
  !!anonKey &&
  !anonKey.startsWith('YOUR-');

let client: SupabaseClient | null = null;

/** Created lazily so the app can show a clear message when .env is missing. */
export function getSupabase(): SupabaseClient {
  if (!isConfigured) {
    throw new Error('Supabase is not configured. Copy .env.example to .env and fill it in.');
  }
  client ??= createClient(url!, anonKey!, {
    auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: false },
  });
  return client;
}
