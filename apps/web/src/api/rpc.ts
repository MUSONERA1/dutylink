import { getSupabase } from '../supabase';

/** A failed call: `forbidden` (403), `notFound` (404, used so outsiders cannot discover things) or other. */
export class ApiError extends Error {
  readonly kind: 'forbidden' | 'notFound' | 'readable' | 'unknown';

  constructor(
    message: string,
    readonly code?: string,
  ) {
    super(message);
    this.kind =
      code === '42501'
        ? 'forbidden'
        : code === 'PT404'
          ? 'notFound'
          : code === 'P0001' || code === '22023'
            ? 'readable'
            : 'unknown';
  }
}

/** Calls a database function and returns its result, turning errors into [ApiError]. */
export async function rpc<T>(name: string, params: Record<string, unknown> = {}): Promise<T> {
  const { data, error } = await getSupabase().rpc(name, params);
  if (error) throw new ApiError(error.message, error.code);
  return data as T;
}

/** The message to show to people: our own readable messages as they are, otherwise a generic one. */
export function friendlyError(e: unknown): string {
  if (e instanceof ApiError) {
    if (e.kind === 'forbidden') return 'You do not have permission to do that.';
    if (e.kind === 'notFound') return 'Not found.';
    if (e.kind === 'readable') return e.message;
  }
  return 'Something went wrong. Please try again.';
}
