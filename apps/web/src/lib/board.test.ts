import { describe, expect, it } from 'vitest';
import type { Board, Op, Slot } from '../api/types';
import {
  History,
  MAX_UNDO,
  boardDays,
  boardRows,
  dropOp,
  isForeign,
  progress,
  scheduleToCsv,
} from './board';

function slot(over: Partial<Slot> & { id: string }): Slot {
  return {
    duty_name: 'Security',
    duty_color: '#1B3168',
    post_name: 'Main Gate',
    shift_name: 'Shift 1',
    date: '2026-12-01',
    unit: 1,
    start_local: '06:00',
    end_local: '14:00',
    starts_at: '2026-12-01T04:00:00Z',
    locked: false,
    needs_replacement: false,
    user_id: null,
    user_name: null,
    rank_title: null,
    source: null,
    member_group_id: null,
    member_group_name: null,
    changed_rev: 0,
    warnings: [],
    ...over,
  };
}

const board = (slots: Slot[], joint: Board['joint'] = null): Board => ({
  id: 's1',
  group_id: 'g1',
  name: 'Week',
  kind: joint ? 'JOINT' : 'GROUP',
  status: 'DRAFT',
  start_date: '2026-12-01',
  end_date: '2026-12-03',
  published_revision: 0,
  locked_by_name: null,
  locked_by_me: false,
  slots,
  joint,
});

describe('boardDays', () => {
  it('lists every day of the period, also across a month end', () => {
    expect(boardDays({ start_date: '2026-12-30', end_date: '2027-01-02' })).toEqual([
      '2026-12-30',
      '2026-12-31',
      '2027-01-01',
      '2027-01-02',
    ]);
    expect(boardDays({ start_date: '2026-12-01', end_date: '2026-12-01' })).toEqual(['2026-12-01']);
  });
});

describe('boardRows', () => {
  it('groups slots by post and shift, orders units, and measures the height', () => {
    const rows = boardRows([
      slot({ id: 'a2', unit: 2 }),
      slot({ id: 'a1', unit: 1 }),
      slot({ id: 'b1', date: '2026-12-02', unit: 1 }),
      slot({
        id: 'n1',
        shift_name: 'Night',
        start_local: '22:00',
        end_local: '06:00',
        starts_at: '2026-12-01T20:00:00Z',
      }),
      slot({
        id: 'p1',
        post_name: 'Patrol',
        shift_name: 'Night',
        starts_at: '2026-12-01T20:00:00Z',
      }),
    ]);
    expect(rows.map((r) => `${r.post}/${r.shift}`)).toEqual([
      'Main Gate/Shift 1',
      'Main Gate/Night',
      'Patrol/Night',
    ]);
    const gate = rows[0];
    expect(gate.height).toBe(2);
    expect(gate.byDate.get('2026-12-01')!.map((s) => s.id)).toEqual(['a1', 'a2']);
    expect(gate.byDate.get('2026-12-02')!.map((s) => s.id)).toEqual(['b1']);
    expect(gate.time).toBe('06:00-14:00');
  });

  it('orders the shifts of a post by their start time, even when the local time wraps around UTC', () => {
    const rows = boardRows([
      slot({ id: 'night', shift_name: 'Night', starts_at: '2026-12-01T20:00:00Z' }),
      slot({ id: 'early', shift_name: 'Early', starts_at: '2026-12-01T04:00:00Z' }),
      slot({ id: 'late', shift_name: 'Late', starts_at: '2026-12-01T12:00:00Z' }),
    ]);
    expect(rows.map((r) => r.shift)).toEqual(['Early', 'Late', 'Night']);
  });

  it('copes with an empty board', () => {
    expect(boardRows([])).toEqual([]);
  });
});

describe('History (undo and redo)', () => {
  const batch = (n: number): Op[] => [{ op: 'remove', slot: `s${n}` }];

  it('records, undoes and redoes in order', () => {
    const h = new History();
    expect(h.canUndo).toBe(false);
    h.record(batch(1));
    h.record(batch(2));
    expect(h.undoCount).toBe(2);
    expect(h.nextUndo()).toEqual(batch(2));
    h.undone(batch(20)); // the inverse of the undo is the redo
    expect(h.undoCount).toBe(1);
    expect(h.canRedo).toBe(true);
    expect(h.nextRedo()).toEqual(batch(20));
    h.redone(batch(2));
    expect(h.redoCount).toBe(0);
    expect(h.nextUndo()).toEqual(batch(2));
  });

  it('a new edit forgets the redo steps', () => {
    const h = new History();
    h.record(batch(1));
    h.undone(batch(10));
    expect(h.canRedo).toBe(true);
    h.record(batch(3));
    expect(h.canRedo).toBe(false);
  });

  it('keeps 100 steps and ignores empty batches', () => {
    const h = new History();
    for (let i = 0; i < MAX_UNDO + 20; i++) h.record(batch(i));
    expect(h.undoCount).toBe(MAX_UNDO);
    expect(h.nextUndo()).toEqual(batch(MAX_UNDO + 19));
    h.record([]);
    expect(h.undoCount).toBe(MAX_UNDO);
    h.clear();
    expect(h.canUndo).toBe(false);
  });
});

describe('dropOp', () => {
  const bob = slot({ id: 'a', user_id: 'bob', user_name: 'Bob' });
  const empty = slot({ id: 'b' });
  it('swaps, which also moves a person into an empty slot', () => {
    expect(dropOp(bob, empty)).toEqual({ op: 'swap', a: 'a', b: 'b' });
  });
  it('does nothing for the same slot, an empty source or a locked slot', () => {
    expect(dropOp(bob, bob)).toBeNull();
    expect(dropOp(empty, bob)).toBeNull();
    expect(dropOp({ ...bob, locked: true }, empty)).toBeNull();
    expect(dropOp(bob, { ...empty, locked: true })).toBeNull();
  });
});

describe('joint schedules', () => {
  const joint = { stage: 'COLLECTING', my_groups: [{ id: 'gB', name: 'Station B' }] };
  it("people of other groups are foreign, my group's and empty slots are not", () => {
    const b = board([], joint);
    expect(isForeign(b, slot({ id: '1', user_id: 'x', member_group_id: 'gA' }))).toBe(true);
    expect(isForeign(b, slot({ id: '2', user_id: 'y', member_group_id: 'gB' }))).toBe(false);
    expect(isForeign(b, slot({ id: '3' }))).toBe(false);
    expect(isForeign(board([]), slot({ id: '4', user_id: 'z' }))).toBe(false);
  });
});

describe('export and progress', () => {
  const b = board([
    slot({ id: 'a1', user_id: 'u1', user_name: 'Alice' }),
    slot({ id: 'a2', unit: 2, user_id: 'u2', user_name: 'Bob, Jr.' }),
    slot({ id: 'a3', unit: 3 }),
    slot({
      id: 'p1',
      post_name: 'Patrol',
      date: '2026-12-02',
      user_id: 'u3',
      user_name: 'Say "hi"',
    }),
  ]);

  it('writes a CSV Excel can open, quoting commas and quotes', () => {
    const csv = scheduleToCsv(b).split('\r\n');
    expect(csv[0]).toBe('Post,Shift,Time,2026-12-01,2026-12-02,2026-12-03');
    expect(csv[1]).toBe('Main Gate,Shift 1,06:00-14:00,"Alice / Bob, Jr. / (open)",,');
    expect(csv[2]).toBe('Patrol,Shift 1,06:00-14:00,,"Say ""hi""",');
  });

  it('counts filled slots', () => {
    expect(progress(b.slots)).toEqual({ filled: 3, total: 4 });
  });
});
