import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../duties/duties_screen.dart';
import '../groups/group_widgets.dart';
import 'board_controller.dart';
import 'joint_panel.dart';
import 'post_assign_screens.dart';
import 'schedule_actions.dart';
import 'schedules_api.dart';
import 'schedules_models.dart';
import 'shared_schedule_view.dart';
import 'slot_picker.dart';
import '../profile/profile.dart';
import '../profile/avatar_view.dart';

const _labelWidth = 132.0;
const _dayWidth = 124.0;
const _tileHeight = 38.0;
const _tileGap = 4.0;
const _headerHeight = 48.0;

/// Tall enough for the three-line row label (post, shift, times).
const _minRowHeight = 100.0;

/// The schedule board: posts and shifts down the side, days across the top, one tile per
/// person needed. Tap a tile to pick a member; long-press for remove, lock and swap.
class ScheduleBoardScreen extends ConsumerWidget {
  const ScheduleBoardScreen({
    super.key,
    required this.scheduleId,
    this.canEdit = true,
  });

  final String scheduleId;

  /// Whether the person may edit drafts (the SCHEDULE responsibility).
  final bool canEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final args = (id: scheduleId, canEdit: canEdit);
    final state = ref.watch(boardControllerProvider(args));
    final controller = ref.read(boardControllerProvider(args).notifier);
    final board = state.board;

    if (board == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: state.error == null
              ? const CircularProgressIndicator()
              : Text(groupErrorMessage(l10n, state.error!)),
        ),
      );
    }

    Future<void> leave() async {
      await controller.release();
      ref.invalidate(schedulesProvider(board.groupId));
      if (context.mounted) Navigator.of(context).maybePop();
    }

    final tools = <Widget>[
      if (state.editable) ...[
        IconButton(
          key: const Key('undo'),
          tooltip: l10n.boardUndo,
          onPressed: state.canUndo && !state.busy
              ? () async {
                  try {
                    await controller.undo();
                  } catch (e) {
                    if (context.mounted) showError(context, e);
                  }
                }
              : null,
          icon: const Icon(Icons.undo),
        ),
        IconButton(
          key: const Key('redo'),
          tooltip: l10n.boardRedo,
          onPressed: state.canRedo && !state.busy
              ? () async {
                  try {
                    await controller.redo();
                  } catch (e) {
                    if (context.mounted) showError(context, e);
                  }
                }
              : null,
          icon: const Icon(Icons.redo),
        ),
      ],
      if ((board.isDraft || state.editingShared) && !board.isJoint)
        IconButton(
          key: const Key('toggle-grid'),
          tooltip: ref.watch(boardGridProvider(scheduleId))
              ? l10n.viewPostsTooltip
              : l10n.viewGridTooltip,
          icon: Icon(
            ref.watch(boardGridProvider(scheduleId))
                ? Icons.list_alt
                : Icons.grid_view,
          ),
          onPressed: () =>
              ref.read(boardGridProvider(scheduleId).notifier).state = !ref
                  .read(boardGridProvider(scheduleId)),
        ),
      ...scheduleToolbar(context, ref, board: board, state: state),
    ];

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          controller.release();
          ref.invalidate(schedulesProvider(board.groupId));
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(board.name),
          actions: [
            if (canEdit && board.isShared && !board.isJoint)
              IconButton(
                key: const Key('edit-shared'),
                tooltip: state.editingShared
                    ? l10n.boardDoneEditing
                    : l10n.boardEditShared,
                icon: Icon(
                  state.editingShared ? Icons.edit_off : Icons.edit_outlined,
                ),
                onPressed: () =>
                    controller.setEditingShared(!state.editingShared),
              ),
            if (canEdit && board.status != 'ARCHIVED' && !board.isJoint)
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'delete') {
                    await deleteDraft(context, ref, board);
                  } else if (v == 'archive') {
                    await archiveSchedule(context, ref, board);
                  }
                },
                itemBuilder: (_) => [
                  if (board.isDraft)
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(l10n.scheduleDelete),
                    ),
                  PopupMenuItem(
                    value: 'archive',
                    child: Text(l10n.scheduleArchive),
                  ),
                ],
              ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.boardFilled(board.filled, board.slots.length),
                  key: const Key('board-progress'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (state.editable) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (board.isDraft && !board.isJoint) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('share-bottom'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                            ),
                            onPressed: state.busy
                                ? null
                                : () => shareSchedule(context, ref, board),
                            icon: const Icon(Icons.ios_share),
                            label: Text(l10n.shareButton),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: FilledButton.icon(
                          key: const Key('save-draft'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          onPressed: leave,
                          icon: const Icon(Icons.save_outlined),
                          label: Text(l10n.boardSaveDraft),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        body: Column(
          children: [
            // The actions do not fit in the app bar of a phone: they live in a row under it.
            if (tools.isNotEmpty)
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: white,
                  border: Border(bottom: BorderSide(color: borderSoft)),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [for (final t in tools) _labeled(context, t)],
                  ),
                ),
              ),
            if (state.lockMessage != null || board.lockedByOther)
              _Banner(
                key: const Key('locked-banner'),
                icon: Icons.lock_outline,
                text: l10n.boardReadOnly(
                  _editor(state.lockMessage) ?? board.lockedByName ?? '',
                ),
                color: statusWarn,
              ),
            if (state.editingShared)
              _Banner(
                key: const Key('editing-shared-banner'),
                icon: Icons.history_edu_outlined,
                text: l10n.boardEditingShared,
                color: statusWarn,
              ),
            if (!board.isDraft && !state.editingShared)
              _Banner(
                icon: Icons.visibility_outlined,
                text: board.status == 'SHARED'
                    ? l10n.boardSharedNote
                    : l10n.boardArchivedNote,
                color: navy,
              ),
            if (state.swapSource != null)
              _Banner(
                key: const Key('swap-banner'),
                icon: Icons.swap_horiz,
                text: l10n.boardSwapHint,
                color: navy,
                action: TextButton(
                  onPressed: controller.cancelSwap,
                  child: Text(l10n.cancel),
                ),
              ),
            if (board.isJoint)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.35,
                ),
                child: SingleChildScrollView(
                  child: JointPanel(board: board, state: state),
                ),
              ),
            if (state.busy) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: (!board.isDraft && !state.editingShared)
                  ? SharedScheduleView(
                      board: board,
                      myId: ref.watch(profileProvider).valueOrNull?.id,
                    )
                  : (!board.isJoint &&
                        !ref.watch(boardGridProvider(scheduleId)))
                  ? RefreshIndicator(
                      onRefresh: controller.refresh,
                      child: PostsOverview(
                        board: board,
                        onOpen: (duty, post) => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PostSlotsScreen(
                              scheduleId: scheduleId,
                              canEdit: canEdit,
                              dutyName: duty,
                              postName: post,
                            ),
                          ),
                        ),
                      ),
                    )
                  : _Grid(
                      board: board,
                      state: state,
                      onTap: (slot) => _tap(context, ref, board, state, slot),
                      onLongPress: (slot) {
                        if (_foreign(board, slot)) {
                          _explainForeign(context, slot);
                        } else {
                          _menu(context, ref, state, slot);
                        }
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// In a joint schedule: filled by a group I do not schedule for.
  bool _foreign(ScheduleBoard board, BoardSlot slot) {
    final j = board.joint;
    return j != null &&
        slot.filled &&
        !j.myGroups.any((g) => g.id == slot.memberGroupId);
  }

  void _explainForeign(BuildContext context, BoardSlot slot) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(
            context,
          ).jointOtherGroup(slot.memberGroupName ?? ''),
        ),
      ),
    );
  }

  /// "being edited by Bob" -> "Bob".
  String? _editor(String? message) =>
      message?.replaceFirst('being edited by ', '');

  Future<void> _tap(
    BuildContext context,
    WidgetRef ref,
    ScheduleBoard board,
    BoardState state,
    BoardSlot slot,
  ) async {
    if (!state.editable) return;
    final controller = ref.read(
      boardControllerProvider((id: scheduleId, canEdit: canEdit)).notifier,
    );
    if (_foreign(board, slot)) {
      _explainForeign(context, slot);
      return;
    }
    try {
      if (state.swapSource != null) {
        if (state.swapSource == slot.id) {
          controller.cancelSwap();
          return;
        }
        await runWithConfirmation(context, controller, [
          {'op': 'swap', 'a': state.swapSource, 'b': slot.id},
        ]);
        return;
      }
      if (board.isJoint) {
        await showSlotPicker(
          context,
          ref,
          controller: controller,
          slot: slot,
          groupId: state.pickerGroupId,
          membersGroupId: board.groupId,
        );
      } else {
        await showCellPicker(
          context,
          ref,
          args: (id: scheduleId, canEdit: canEdit),
          slot: slot,
          groupId: state.pickerGroupId,
          membersGroupId: board.groupId,
        );
      }
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _menu(
    BuildContext context,
    WidgetRef ref,
    BoardState state,
    BoardSlot slot,
  ) async {
    if (!state.editable) return;
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(
      boardControllerProvider((id: scheduleId, canEdit: canEdit)).notifier,
    );
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                '${slot.postName} · ${slot.shiftName}',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              subtitle: slot.filled ? Text(slot.userName ?? '') : null,
            ),
            if (slot.filled)
              ListTile(
                key: const Key('menu-remove'),
                leading: const Icon(Icons.person_remove_outlined),
                title: Text(l10n.boardRemove),
                enabled: !slot.locked,
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
            ListTile(
              key: const Key('menu-lock'),
              leading: Icon(slot.locked ? Icons.lock_open : Icons.lock_outline),
              title: Text(slot.locked ? l10n.boardUnlock : l10n.boardLock),
              onTap: () => Navigator.pop(ctx, slot.locked ? 'unlock' : 'lock'),
            ),
            ListTile(
              key: const Key('menu-swap'),
              leading: const Icon(Icons.swap_horiz),
              title: Text(l10n.boardSwapWith),
              enabled: !slot.locked,
              onTap: () => Navigator.pop(ctx, 'swap'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    try {
      switch (choice) {
        case 'swap':
          controller.startSwap(slot.id);
        default:
          await runWithConfirmation(context, controller, [
            {'op': choice, 'slot': slot.id},
          ]);
      }
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

/// A tool of the board with its name written under it, so nobody has to guess what an icon does.
Widget _labeled(BuildContext context, Widget tool) {
  if (tool is! IconButton || tool.tooltip == null) return tool;
  final on = tool.onPressed != null;
  return SizedBox(
    width: 78,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        tool,
        Text(
          tool.tooltip!,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: on ? navy : textMuted,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 4),
      ],
    ),
  );
}

class _Banner extends StatelessWidget {
  const _Banner({
    super.key,
    required this.icon,
    required this.text,
    required this.color,
    this.action,
  });

  final IconData icon;
  final String text;
  final Color color;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: surfaceSoft,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
        ?action,
      ],
    ),
  );
}

class _RowInfo {
  _RowInfo(this.key, this.first);

  final String key;
  final BoardSlot first;
  final byDate = <DateTime, List<BoardSlot>>{};

  int get maxUnits =>
      byDate.values.fold(1, (m, l) => l.length > m ? l.length : m);
  double get height {
    final h = maxUnits * (_tileHeight + _tileGap) + 16;
    return h < _minRowHeight ? _minRowHeight : h;
  }
}

bool _isForeign(ScheduleBoard board, BoardSlot slot) {
  final j = board.joint;
  return j != null &&
      slot.filled &&
      !j.myGroups.any((g) => g.id == slot.memberGroupId);
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.board,
    required this.state,
    required this.onTap,
    required this.onLongPress,
  });

  final ScheduleBoard board;
  final BoardState state;
  final void Function(BoardSlot) onTap;
  final void Function(BoardSlot) onLongPress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (board.slots.isEmpty) {
      return Center(child: Text(l10n.boardNoSlots));
    }
    final rows = <String, _RowInfo>{};
    for (final s in board.slots) {
      rows.putIfAbsent(s.rowKey, () => _RowInfo(s.rowKey, s));
      rows[s.rowKey]!.byDate.putIfAbsent(s.date, () => []).add(s);
    }
    final ordered = rows.values.toList()
      ..sort((a, b) {
        final c = a.first.dutyName.compareTo(b.first.dutyName);
        if (c != 0) return c;
        final p = a.first.postName.compareTo(b.first.postName);
        if (p != 0) return p;
        return a.first.startOrder.compareTo(b.first.startOrder);
      });
    final days = <DateTime>[];
    for (
      var d = board.startDate;
      !d.isAfter(board.endDate);
      d = d.add(const Duration(days: 1))
    ) {
      days.add(d);
    }
    final locale = Localizations.localeOf(context).toString();
    final multipleDuties =
        ordered.map((r) => r.first.dutyName).toSet().length > 1;

    return SingleChildScrollView(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _labelWidth,
            child: Column(
              children: [
                const SizedBox(height: _headerHeight),
                for (final r in ordered)
                  Container(
                    key: Key('row-${r.first.postName}-${r.first.shiftName}'),
                    height: r.height,
                    width: _labelWidth,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: surfaceSoft,
                      border: Border(
                        bottom: const BorderSide(color: borderSoft),
                        left: BorderSide(
                          color: colorFromHex(r.first.dutyColor),
                          width: 4,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          multipleDuties
                              ? '${r.first.dutyName} · ${r.first.postName}'
                              : r.first.postName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Text(
                          r.first.shiftName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${r.first.startLocal}–${r.first.endLocal}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                children: [
                  SizedBox(
                    height: _headerHeight,
                    child: Row(
                      children: [
                        for (final d in days)
                          Container(
                            width: _dayWidth,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: navy,
                              border: Border(
                                right: BorderSide(color: navyHover),
                              ),
                            ),
                            child: Text(
                              DateFormat('EEE d MMM', locale).format(d),
                              style: const TextStyle(
                                color: white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  for (final r in ordered)
                    SizedBox(
                      height: r.height,
                      child: Row(
                        children: [
                          for (final d in days)
                            Container(
                              width: _dayWidth,
                              height: r.height,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 6,
                              ),
                              decoration: const BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(color: borderSoft),
                                  right: BorderSide(color: borderSoft),
                                ),
                              ),
                              child: Column(
                                children: [
                                  for (final s
                                      in r.byDate[d] ?? const <BoardSlot>[])
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: _tileGap,
                                      ),
                                      child: SlotTile(
                                        slot: s,
                                        groupBadge: board.isJoint && s.filled
                                            ? s.memberGroupName
                                            : null,
                                        foreign: _isForeign(board, s),
                                        changed:
                                            board.publishedRevision > 1 &&
                                            s.changedRev ==
                                                board.publishedRevision,
                                        selected: state.swapSource == s.id,
                                        onTap: () => onTap(s),
                                        onLongPress: () => onLongPress(s),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One person needed: green when filled, grey when empty, orange with a warning and red when
/// it needs a replacement. Colour is never the only signal: icons and text say the same.
class SlotTile extends StatelessWidget {
  const SlotTile({
    super.key,
    required this.slot,
    required this.onTap,
    required this.onLongPress,
    this.selected = false,
    this.groupBadge,
    this.foreign = false,
    this.changed = false,
  });

  final BoardSlot slot;
  final bool selected;

  /// Joint schedules: the group of the person, shown as a small badge.
  final String? groupBadge;

  /// Filled by another group: read-only for me.
  final bool foreign;

  /// Changed in the latest revision of a shared schedule.
  final bool changed;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final Color color;
    final IconData icon;
    if (slot.needsReplacement) {
      color = statusBad;
      icon = Icons.error_outline;
    } else if (slot.hasWarning) {
      color = statusWarn;
      icon = Icons.warning_amber_rounded;
    } else if (slot.filled) {
      color = statusOk;
      icon = Icons.check_circle_outline;
    } else {
      color = textDark.withValues(alpha: 0.55);
      icon = Icons.person_add_alt_1_outlined;
    }
    return Semantics(
      label: slot.filled
          ? '${slot.postName} ${slot.shiftName}: ${slot.userName}'
          : '${slot.postName} ${slot.shiftName}: ${l10n.boardOpenSlot}',
      child: Material(
        color: slot.filled
            ? (foreign ? surfaceSoft : color.withValues(alpha: 0.10))
            : surfaceSoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(
            color: selected ? navy : color,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          key: Key('slot-${slot.id}'),
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          onLongPress: onLongPress,
          child: SizedBox(
            height: _tileHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  // The person's picture; the status stays in the colour and icon of the tile.
                  if (slot.filled) ...[
                    AvatarView(
                      name: slot.userName ?? '?',
                      photoPath: slot.userPhoto,
                      radius: 8,
                    ),
                    const SizedBox(width: 3),
                  ],
                  // Colour is never the only sign: the icon says the same.
                  Icon(icon, size: slot.filled ? 13 : 16, color: color),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      slot.filled ? (slot.userName ?? '') : l10n.boardOpenSlot,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: slot.filled
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (groupBadge != null)
                    Tooltip(
                      message: groupBadge!,
                      child: Container(
                        key: Key('badge-${slot.id}'),
                        width: 18,
                        height: 18,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: foreign ? textDark : navy),
                        ),
                        child: Text(
                          groupBadge!.isEmpty
                              ? '?'
                              : groupBadge![0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  if (changed)
                    Tooltip(
                      message: l10n.boardChanged,
                      child: const Icon(
                        Icons.update,
                        key: Key('changed-badge'),
                        size: 14,
                        color: navy,
                      ),
                    ),
                  if (slot.isAuto)
                    const Icon(Icons.auto_awesome, size: 14, color: navy),
                  if (slot.locked)
                    const Icon(Icons.lock, size: 14, color: textDark),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Used by tests and the toolbar to show server messages.
String serverMessage(AppLocalizations l10n, Object e) =>
    e is PostgrestException ? e.message : l10n.errorGeneric;
