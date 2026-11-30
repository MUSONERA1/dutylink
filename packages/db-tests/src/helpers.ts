import type { PGlite } from '@electric-sql/pglite';
import { asAdmin, asUser } from './harness';

export type Row = Record<string, unknown>;

export async function setName(db: PGlite, id: string, name: string) {
  await asAdmin(db);
  await db.query('update public.profiles set display_name = $2 where id = $1', [id, name]);
}

/** Run a query as a signed-in user (RLS and function privileges apply). */
export async function call<T extends Row = Row>(
  db: PGlite,
  as: string,
  sql: string,
  params: unknown[] = [],
) {
  await asUser(db, as);
  return (await db.query<T>(sql, params)).rows;
}

export async function firstValue<T>(
  db: PGlite,
  as: string,
  sql: string,
  params: unknown[] = [],
): Promise<T> {
  const rows = await call(db, as, sql, params);
  return Object.values(rows[0])[0] as T;
}

export async function newGroup(db: PGlite, as: string, name = 'Station A') {
  return firstValue<string>(db, as, 'select public.create_group($1)', [name]);
}

/** The invitee must have been found through the inviter's contacts (V-6). */
export async function discover(db: PGlite, viewer: string, phone: string) {
  await call(db, viewer, 'select * from public.match_contacts($1::text[])', [[phone]]);
}

/** Invite a user by phone and have them accept. */
export async function addMember(
  db: PGlite,
  admin: string,
  gid: string,
  member: string,
  phone: string,
) {
  await discover(db, admin, phone);
  await call(db, admin, 'select public.invite_users($1, $2::uuid[])', [gid, [member]]);
  const inv = await call<{ id: string }>(db, member, 'select id from public.list_my_invitations()');
  const mine = inv.find(Boolean);
  await call(db, member, 'select public.respond_invitation($1, true)', [mine!.id]);
}

/** Resolves when the call is allowed (no error, or a non-permission error); true if forbidden. */
export async function isForbidden(run: () => Promise<unknown>): Promise<boolean> {
  try {
    await run();
    return false;
  } catch (e) {
    return /forbidden|permission denied/i.test(String((e as Error).message));
  }
}

export const ALL_PERMISSIONS = [
  'MANAGE_MEMBERS',
  'MANAGE_ROLES',
  'MANAGE_DUTIES',
  'SCHEDULE',
  'MANAGE_TASKS',
  'HANDLE_REQUESTS',
  'VIEW_STATS',
  'JOINT_SCHEDULE',
  'MANAGE_GROUP_SETTINGS',
] as const;

/** The admin has every role responsibility, and also makes tables (a right no role can hold). */
export const ADMIN_PERMISSIONS = [...ALL_PERMISSIONS, 'MANAGE_TABLES'] as const;
