import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'board_controller.dart';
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

/// One post: its shifts, and for every day the people on each shift. Tap a place to pick
/// the member; the picker warns when the rules are broken and the scheduler chooses to
/// obey or to assign anyway.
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
    final fmt = DateFormat.MMMEd(Localizations.localeOf(context).toString());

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
          for (final shift in shifts.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(
                '${shift.key} · ${shift.value.first.startLocal}–${shift.value.first.endLocal}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final s in shift.value)
              Card(
                child: ListTile(
                  key: Key('slot-${s.id}'),
                  leading: Icon(
                    s.filled
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: s.filled ? statusOk : textDark,
                  ),
                  title: Text(s.filled ? s.userName ?? '' : l10n.slotOpen),
                  subtitle: Text(
                    shift.value.any((o) => o.unit > 1)
                        ? '${fmt.format(s.date)} · ${l10n.slotPerson(s.unit)}'
                        : fmt.format(s.date),
                  ),
                  trailing: state.editable
                      ? Text(s.filled ? l10n.slotChange : l10n.slotAssign)
                      : null,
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
