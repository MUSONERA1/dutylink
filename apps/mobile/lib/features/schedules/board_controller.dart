import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'schedules_api.dart';
import 'schedules_models.dart';

/// How many edits can be undone.
const maxUndoSteps = 100;

class BoardState {
  const BoardState({
    this.board,
    this.error,
    this.busy = false,
    this.undoCount = 0,
    this.redoCount = 0,
    this.swapSource,
    this.lockMessage,
    this.activeGroupId,
    this.editingShared = false,
  });

  final ScheduleBoard? board;
  final Object? error;
  final bool busy;
  final int undoCount;
  final int redoCount;

  /// The slot chosen to swap with (the next tap picks the other one).
  final String? swapSource;

  /// "being edited by Bob" when somebody else holds the draft.
  final String? lockMessage;

  /// In a joint schedule: the group I am scheduling for right now.
  final String? activeGroupId;

  /// A scheduler is changing a shared schedule (every change becomes a revision).
  final bool editingShared;

  bool get canUndo => undoCount > 0;
  bool get canRedo => redoCount > 0;

  /// Editing needs a draft that nobody else is editing.
  bool get editable {
    final b = board;
    if (b != null && b.isShared && !b.isJoint) {
      return editingShared && lockMessage == null;
    }
    if (b == null || !b.isDraft) return false;
    if (b.isJoint) {
      final j = b.joint;
      return j != null && j.collecting && j.myGroups.isNotEmpty;
    }
    return lockMessage == null && !b.lockedByOther;
  }

  /// The group whose people the picker offers (joint schedules only).
  String? get pickerGroupId {
    final j = board?.joint;
    if (j == null || j.myGroups.isEmpty) return null;
    return j.myGroups.any((g) => g.id == activeGroupId)
        ? activeGroupId
        : j.myGroups.first.id;
  }

  BoardState copyWith({
    ScheduleBoard? board,
    Object? error,
    bool clearError = false,
    bool? busy,
    int? undoCount,
    int? redoCount,
    String? swapSource,
    bool clearSwap = false,
    String? lockMessage,
    bool clearLock = false,
    String? activeGroupId,
    bool? editingShared,
  }) => BoardState(
    board: board ?? this.board,
    error: clearError ? null : (error ?? this.error),
    busy: busy ?? this.busy,
    undoCount: undoCount ?? this.undoCount,
    redoCount: redoCount ?? this.redoCount,
    swapSource: clearSwap ? null : (swapSource ?? this.swapSource),
    lockMessage: clearLock ? null : (lockMessage ?? this.lockMessage),
    activeGroupId: activeGroupId ?? this.activeGroupId,
    editingShared: editingShared ?? this.editingShared,
  );
}

/// Holds one open schedule: the board, the lock, and the undo and redo stacks.
/// Every edit is sent to the server as one atomic batch; the server returns the batch that
/// undoes it, which is what the stacks hold.
class BoardController extends StateNotifier<BoardState> {
  BoardController(this._api, this.scheduleId, {this.canEdit = true})
    : super(const BoardState());

  final SchedulesApi _api;
  final String scheduleId;
  final bool canEdit;
  final _undo = <List<Map<String, dynamic>>>[];
  final _redo = <List<Map<String, dynamic>>>[];
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _set(BoardState s) {
    if (!_disposed) state = s;
  }

  BoardState _counts(BoardState s) =>
      s.copyWith(undoCount: _undo.length, redoCount: _redo.length);

  Future<void> load() async {
    try {
      var lock = state.lockMessage;
      if (canEdit) {
        try {
          await _api.acquireLock(scheduleId);
          lock = null;
        } on PostgrestException catch (e) {
          // Somebody else edits it: open read-only and say who.
          if (e.code == 'P0001') {
            lock = e.message;
          } else if (e.code != '22023') {
            rethrow;
          }
        }
      }
      final board = await _api.board(scheduleId);
      _set(
        _counts(
          state.copyWith(
            board: board,
            clearError: true,
            clearLock: lock == null,
            lockMessage: lock,
          ),
        ),
      );
    } catch (e) {
      _set(state.copyWith(error: e));
    }
  }

  Future<void> _reload() async {
    final board = await _api.board(scheduleId);
    _set(_counts(state.copyWith(board: board, clearError: true)));
  }

  /// Sends edits. Returns the answer; when it says not applied the caller asks for a
  /// reason and calls again with [reason].
  Future<ApplyResult> run(
    List<Map<String, dynamic>> ops, {
    String? reason,
  }) async {
    _set(state.copyWith(busy: true, clearSwap: true));
    try {
      final r = await _api.apply(scheduleId, ops, overrideReason: reason);
      if (r.applied) {
        if (r.inverse.isNotEmpty) {
          _undo.add(r.inverse);
          if (_undo.length > maxUndoSteps) _undo.removeAt(0);
          _redo.clear();
        }
        await _reload();
      }
      return r;
    } finally {
      _set(_counts(state.copyWith(busy: false)));
    }
  }

  /// Fills the board with the fair-rotation engine. The whole result is one undo step.
  Future<AutoFillResult> autoFill({
    bool onlyEmpty = true,
    List<DateTime> dates = const [],
  }) async {
    _set(state.copyWith(busy: true, clearSwap: true));
    try {
      final r = await _api.autoFill(
        scheduleId,
        onlyEmpty: onlyEmpty,
        dates: dates,
      );
      if (r.inverse.isNotEmpty) {
        _undo.add(r.inverse);
        if (_undo.length > maxUndoSteps) _undo.removeAt(0);
        _redo.clear();
      }
      await _reload();
      return r;
    } finally {
      _set(_counts(state.copyWith(busy: false)));
    }
  }

  Future<bool> undo() => _replay(_undo, _redo);
  Future<bool> redo() => _replay(_redo, _undo);

  Future<bool> _replay(
    List<List<Map<String, dynamic>>> from,
    List<List<Map<String, dynamic>>> to,
  ) async {
    if (from.isEmpty) return false;
    _set(state.copyWith(busy: true, clearSwap: true));
    try {
      final batch = from.last;
      // Putting things back is the scheduler's own earlier choice: no new reason needed.
      final r = await _api.apply(
        scheduleId,
        batch,
        overrideReason: 'Undo/redo',
      );
      if (!r.applied) return false;
      from.removeLast();
      to.add(r.inverse);
      await _reload();
      return true;
    } finally {
      _set(_counts(state.copyWith(busy: false)));
    }
  }

  void setEditingShared(bool on) =>
      _set(state.copyWith(editingShared: on, clearSwap: true));

  void selectGroup(String groupId) =>
      _set(state.copyWith(activeGroupId: groupId));

  void startSwap(String slotId) => _set(state.copyWith(swapSource: slotId));
  void cancelSwap() => _set(state.copyWith(clearSwap: true));

  Future<void> refresh() => _reload();

  /// Lets go of the draft (Save draft / leaving the board).
  Future<void> release() async {
    if (!canEdit || state.lockMessage != null) return;
    try {
      await _api.releaseLock(scheduleId);
    } catch (_) {
      // The lock expires by itself after 15 minutes.
    }
  }
}

final boardControllerProvider = StateNotifierProvider.autoDispose
    .family<BoardController, BoardState, ({String id, bool canEdit})>((
      ref,
      args,
    ) {
      final c = BoardController(
        ref.watch(schedulesApiProvider),
        args.id,
        canEdit: args.canEdit,
      );
      c.load();
      return c;
    });
