import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'board_controller.dart';
import 'schedule_actions.dart';
import 'schedules_models.dart';
import 'slot_picker.dart';

/// Switches the draft between the post-by-post view (default) and the full grid.
final boardGridProvider = StateProvider.autoDispose.family<bool, String>(
  (ref, scheduleId) => boardGridDefault,
);

/// Tests of the grid set this; in the app the post view comes first.
@visibleForTesting
bool boardGridDefault = false;

/// The posts of the schedule's duties, each with how many slots are filled. A post whose
/// slots are all filled shows a check mark. Tap a post to fill its shifts.
class PostsOverview extends StatelessWidget {
  const PostsOverview({super.key, required this.board, required this.onOpen});

  final ScheduleBoard board;
  final void Function(String dutyName, String postName) onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // duty -> post -> its slots, in the order the board gives them
    final byDuty = <String, Map<String, List<BoardSlot>>>{};
    for (final s in board.slots) {
      byDuty
          .putIfAbsent(s.dutyName, () => {})
          .putIfAbsent(s.postName, () => [])
          .add(s);
    }
    if (byDuty.isEmpty) {
      return Center(child: Text(l10n.boardNoSlots));
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final duty in byDuty.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Text(
              duty.key,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final post in duty.value.entries)
            _PostCard(
              name: post.key,
              slots: post.value,
              onTap: () => onOpen(duty.key, post.key),
            ),
        ],
      ],
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({
    required this.name,
    required this.slots,
    required this.onTap,
  });

  final String name;
  final List<BoardSlot> slots;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filled = slots.where((s) => s.filled).length;
    final done = filled == slots.length;
    return Card(
      child: ListTile(
        key: Key('post-card-$name'),
        leading: Icon(
          done ? Icons.check_circle : Icons.radio_button_unchecked,
          color: done ? statusOk : textDark,
          semanticLabel: done ? l10n.postCompleted : null,
        ),
        title: Text(name),
        subtitle: Text(
          done
              ? '${l10n.postCompleted} · ${l10n.boardFilled(filled, slots.length)}'
              : l10n.boardFilled(filled, slots.length),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

/// One post: only its shifts, each with how many places are filled. Tap a shift to fill it.
class PostSlotsScreen extends ConsumerWidget {
  const PostSlotsScreen({
    super.key,
    required this.scheduleId,
    required this.canEdit,
    required this.dutyName,
    required this.postName,
  });

  final String scheduleId;
  final bool canEdit;
  final String dutyName;
  final String postName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final args = (id: scheduleId, canEdit: canEdit);
    final state = ref.watch(boardControllerProvider(args));
    final board = state.board;
    if (board == null) {
      return Scaffold(
        appBar: AppBar(title: Text(postName)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final slots = board.slots
        .where((s) => s.dutyName == dutyName && s.postName == postName)
        .toList();
    final done = slots.isNotEmpty && slots.every((s) => s.filled);
    final shifts = <String, List<BoardSlot>>{};
    for (final s in slots) {
      shifts.putIfAbsent(s.shiftName, () => []).add(s);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(postName),
        actions: [
          if (done)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Icon(
                Icons.check_circle,
                key: const Key('post-complete'),
                semanticLabel: l10n.postCompleted,
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (state.busy) const LinearProgressIndicator(minHeight: 2),
          for (final shift in shifts.entries)
            Card(
              child: ListTile(
                key: Key('shift-card-${shift.key}'),
                leading: Icon(
                  shift.value.every((s) => s.filled)
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: shift.value.every((s) => s.filled)
                      ? statusOk
                      : textDark,
                  semanticLabel: shift.value.every((s) => s.filled)
                      ? l10n.postCompleted
                      : null,
                ),
                title: Text(shift.key),
                subtitle: Text(
                  '${shift.value.first.startLocal}–${shift.value.first.endLocal}'
                  ' · ${l10n.boardFilled(shift.value.where((s) => s.filled).length, shift.value.length)}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ShiftSlotsScreen(
                      scheduleId: scheduleId,
                      canEdit: canEdit,
                      dutyName: dutyName,
                      postName: postName,
                      shiftName: shift.key,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One shift: Person 1 up to Person n (for each day of the schedule). Tap a person to
/// choose the member from the list; the picker warns when a rule would be broken and the
/// scheduler chooses to obey or to assign anyway.
class ShiftSlotsScreen extends ConsumerWidget {
  const ShiftSlotsScreen({
    super.key,
    required this.scheduleId,
    required this.canEdit,
    required this.dutyName,
    required this.postName,
    required this.shiftName,
  });

  final String scheduleId;
  final bool canEdit;
  final String dutyName;
  final String postName;
  final String shiftName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final args = (id: scheduleId, canEdit: canEdit);
    final state = ref.watch(boardControllerProvider(args));
    final board = state.board;
    if (board == null) {
      return Scaffold(
        appBar: AppBar(title: Text(shiftName)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final slots =
        board.slots
            .where(
              (s) =>
                  s.dutyName == dutyName &&
                  s.postName == postName &&
                  s.shiftName == shiftName,
            )
            .toList()
          ..sort((a, b) {
            final d = a.date.compareTo(b.date);
            return d != 0 ? d : a.unit.compareTo(b.unit);
          });
    final done = slots.isNotEmpty && slots.every((s) => s.filled);
    final byDay = <DateTime, List<BoardSlot>>{};
    for (final s in slots) {
      byDay.putIfAbsent(s.date, () => []).add(s);
    }
    final fmt = DateFormat.MMMEd(Localizations.localeOf(context).toString());

    return Scaffold(
      appBar: AppBar(
        title: Text('$postName · $shiftName'),
        actions: [
          if (done)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Icon(
                Icons.check_circle,
                key: const Key('shift-complete'),
                semanticLabel: l10n.postCompleted,
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (state.busy) const LinearProgressIndicator(minHeight: 2),
          for (final day in byDay.entries) ...[
            // A schedule of several days names the day above its people.
            if (byDay.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: Text(
                  fmt.format(day.key),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            for (final s in day.value)
              Card(
                child: ListTile(
                  key: Key('slot-${s.id}'),
                  leading: Icon(
                    s.filled
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: s.filled ? statusOk : textDark,
                  ),
                  title: Text(l10n.slotPerson(s.unit)),
                  subtitle: Text(s.filled ? s.userName ?? '' : l10n.slotOpen),
                  trailing: !state.editable
                      ? null
                      : s.filled
                      ? PopupMenuButton<String>(
                          key: Key('slot-menu-${s.id}'),
                          onSelected: (v) async {
                            final controller = ref.read(
                              boardControllerProvider(args).notifier,
                            );
                            try {
                              if (v == 'swap') {
                                final other = await _pickSwapTarget(
                                  context,
                                  board,
                                  s,
                                );
                                if (other == null || !context.mounted) return;
                                await runWithConfirmation(context, controller, [
                                  {'op': 'swap', 'a': s.id, 'b': other.id},
                                ]);
                              } else if (v == 'remove') {
                                await controller.run([
                                  {'op': 'remove', 'slot': s.id},
                                ]);
                              }
                            } catch (e) {
                              if (context.mounted) showError(context, e);
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'swap',
                              child: Text(l10n.slotSwap),
                            ),
                            PopupMenuItem(
                              value: 'remove',
                              child: Text(l10n.boardRemove),
                            ),
                          ],
                        )
                      : const Icon(Icons.arrow_drop_down),
                  onTap: state.editable
                      ? () async {
                          try {
                            await showSlotPicker(
                              context,
                              ref,
                              controller: ref.read(
                                boardControllerProvider(args).notifier,
                              ),
                              slot: s,
                              groupId: state.pickerGroupId,
                              membersGroupId: board.groupId,
                            );
                          } catch (e) {
                            if (context.mounted) showError(context, e);
                          }
                        }
                      : null,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Choose the person to swap places with: everybody who is placed in this schedule, with
/// the post, shift and day they are on.
Future<BoardSlot?> _pickSwapTarget(
  BuildContext context,
  ScheduleBoard board,
  BoardSlot from,
) {
  final l10n = AppLocalizations.of(context);
  final fmt = DateFormat.MMMEd(Localizations.localeOf(context).toString());
  final others =
      board.slots
          .where((s) => s.filled && s.id != from.id && !s.locked)
          .toList()
        ..sort((a, b) {
          final d = a.date.compareTo(b.date);
          if (d != 0) return d;
          final p = a.postName.compareTo(b.postName);
          return p != 0 ? p : a.startsAt.compareTo(b.startsAt);
        });
  return showModalBottomSheet<BoardSlot>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            title: Text(
              l10n.slotSwapWith(from.userName ?? ''),
              style: Theme.of(ctx).textTheme.titleMedium,
            ),
            subtitle: Text(
              '${from.postName} · ${from.shiftName} · ${fmt.format(from.date)}',
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: others.isEmpty
                ? Center(child: Text(l10n.slotSwapNobody))
                : ListView(
                    controller: scroll,
                    children: [
                      for (final o in others)
                        ListTile(
                          key: Key('swap-${o.id}'),
                          leading: const Icon(Icons.swap_horiz),
                          title: Text(o.userName ?? ''),
                          subtitle: Text(
                            '${o.postName} · ${o.shiftName} · ${fmt.format(o.date)}'
                            ' · ${l10n.slotPerson(o.unit)}',
                          ),
                          onTap: () => Navigator.pop(ctx, o),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    ),
  );
}
