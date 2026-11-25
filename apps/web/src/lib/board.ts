import type { Board, Op, Slot } from '../api/types';

/** The most edits that can be undone. */
export const MAX_UNDO = 100;

export interface BoardRow {
  key: string;
  duty: string;
  post: string;
  shift: string;
  time: string;
  color: string;
  /** Slots by date, ordered by unit. */
  byDate: Map<string, Slot[]>;
  /** The most people needed on any day (the row's height). */
  height: number;
}

/** Every day from the start to the end date, as ISO dates. */
export function boardDays(board: Pick<Board, 'start_date' | 'end_date'>): string[] {
  const days: string[] = [];
  const end = Date.parse(`${board.end_date}T00:00:00Z`);
  for (let t = Date.parse(`${board.start_date}T00:00:00Z`); t <= end; t += 86400000) {
    days.push(new Date(t).toISOString().slice(0, 10));
  }
  return days;
}

/** Slots with the same duty, post and shift form one row; rows are ordered by duty, post and start time. */
export function boardRows(slots: Slot[]): BoardRow[] {
  const rows = new Map<string, BoardRow & { order: number }>();
  for (const s of slots) {
    const key = `${s.duty_name}|${s.post_name}|${s.shift_name}`;
    let row = rows.get(key);
    if (!row) {
      // Minutes from the start of the day in UTC: orders shifts of a post even across midnight.
      const order = Date.parse(s.starts_at) - Date.parse(`${s.date}T00:00:00Z`);
      row = {
        key,
        duty: s.duty_name,
        post: s.post_name,
        shift: s.shift_name,
        time: `${s.start_local}-${s.end_local}`,
        color: s.duty_color,
        byDate: new Map(),
        height: 1,
        order,
      };
      rows.set(key, row);
    }
    const list = row.byDate.get(s.date) ?? [];
    list.push(s);
    row.byDate.set(s.date, list);
    row.height = Math.max(row.height, list.length);
  }
  for (const row of rows.values()) {
    for (const list of row.byDate.values()) list.sort((a, b) => a.unit - b.unit);
  }
  return [...rows.values()].sort(
    (a, b) => a.duty.localeCompare(b.duty) || a.post.localeCompare(b.post) || a.order - b.order,
  );
}

/** Undo and redo of server batches: every edit returns the batch that takes it back. */
export class History {
  private undoStack: Op[][] = [];
  private redoStack: Op[][] = [];

  get canUndo() {
    return this.undoStack.length > 0;
  }
  get canRedo() {
    return this.redoStack.length > 0;
  }
  get undoCount() {
    return this.undoStack.length;
  }
  get redoCount() {
    return this.redoStack.length;
  }

  /** A fresh edit: remember how to take it back, forget the redo steps. */
  record(inverse: Op[]) {
    if (inverse.length === 0) return;
    this.undoStack.push(inverse);
    if (this.undoStack.length > MAX_UNDO) this.undoStack.shift();
    this.redoStack = [];
  }

  /** The batch to send for an undo (the caller reports back with [undone]). */
  nextUndo(): Op[] | undefined {
    return this.undoStack.at(-1);
  }
  undone(inverseOfInverse: Op[]) {
    this.undoStack.pop();
    this.redoStack.push(inverseOfInverse);
  }
  nextRedo(): Op[] | undefined {
    return this.redoStack.at(-1);
  }
  redone(inverseOfInverse: Op[]) {
    this.redoStack.pop();
    this.undoStack.push(inverseOfInverse);
  }
  clear() {
    this.undoStack = [];
    this.redoStack = [];
  }
}

/** Dropping a person from one slot onto another: a swap, which also moves them into an empty slot. */
export function dropOp(from: Slot, to: Slot): Op | null {
  if (from.id === to.id || !from.user_id || from.locked || to.locked) return null;
  return { op: 'swap', a: from.id, b: to.id };
}

/** The same slot of a joint schedule belongs to another group: read-only. */
export function isForeign(board: Board, slot: Slot): boolean {
  const mine = board.joint?.my_groups;
  if (!board.joint || !slot.user_id) return false;
  return !mine?.some((g) => g.id === slot.member_group_id);
}

/** A comma separated file Excel opens: one row per post and shift, one column per day. */
export function scheduleToCsv(board: Board): string {
  const days = boardDays(board);
  const rows = boardRows(board.slots);
  const esc = (v: string) => (/[",\n]/.test(v) ? `"${v.replace(/"/g, '""')}"` : v);
  const lines = [['Post', 'Shift', 'Time', ...days].map(esc).join(',')];
  for (const r of rows) {
    lines.push(
      [
        r.post,
        r.shift,
        r.time,
        ...days.map((d) => (r.byDate.get(d) ?? []).map((s) => s.user_name ?? '(open)').join(' / ')),
      ]
        .map(esc)
        .join(','),
    );
  }
  return lines.join('\r\n');
}

/** Filled / total, for the progress line. */
export function progress(slots: Slot[]): { filled: number; total: number } {
  return { filled: slots.filter((s) => s.user_id).length, total: slots.length };
}
