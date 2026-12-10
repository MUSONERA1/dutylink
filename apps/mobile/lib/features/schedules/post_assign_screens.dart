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
import '../profile/avatar_view.dart';

/// Switches the draft between the full grid (default) and the post-by-post view.
final boardGridProvider = StateProvider.autoDispose.family<bool, String>(
  (ref, scheduleId) => boardGridDefault,
);

/// The grid comes first: every post and shift by day, each place tapped to tick its people. Tests
/// of the post view set this to false.
@visibleForTesting
bool boardGridDefault = true;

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
class ShiftSlotsScreen extends ConsumerStatefulWidget {
  const ShiftSlotsScreen({
    super.key,
    required this.scheduleId,
    required this.canEdit,
    required this.dutyName,
    required this.postName,
    required this.shiftName,
    this.today,
  });

  final String scheduleId;
  final bool canEdit;
  final String dutyName;
  final String postName;
  final String shiftName;

  /// Fixed "today" for tests.
  final DateTime? today;

  @override
  ConsumerState<ShiftSlotsScreen> createState() => _ShiftSlotsScreenState();
}

class _ShiftSlotsScreenState extends ConsumerState<ShiftSlotsScreen> {
  DateTime? _day;

  bool _same(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// The same people on every other day of the shift, for the places that are still open.
  Future<void> _copyToAll(
    BuildContext context,
    BoardController controller,
    List<BoardSlot> all,
    DateTime from,
  ) async {
    final source = all.where((s) => _same(s.date, from) && s.filled).toList();
    final ops = <Map<String, dynamic>>[];
    for (final src in source) {
      for (final t in all) {
        if (!_same(t.date, from) && t.unit == src.unit && !t.filled) {
          ops.add({'op': 'assign', 'slot': t.id, 'user': src.userId});
        }
      }
    }
    if (ops.isEmpty) return;
    try {
      await runWithConfirmation(context, controller, ops);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheduleId = widget.scheduleId;
    final canEdit = widget.canEdit;
    final dutyName = widget.dutyName;
    final postName = widget.postName;
    final shiftName = widget.shiftName;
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
    final fullFmt = DateFormat.yMMMMEEEEd(
      Localizations.localeOf(context).toString(),
    );
    // One day at a time, opening on today when it is part of the schedule.
    final days = byDay.keys.toList()..sort();
    final now = widget.today ?? DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final selected = days.isEmpty
        ? null
        : (_day != null && days.any((d) => _same(d, _day!))
              ? days.firstWhere((d) => _same(d, _day!))
              : (days.any((d) => _same(d, today))
                    ? days.firstWhere((d) => _same(d, today))
                    : days.first));
    final shownDays = selected == null
        ? const <MapEntry<DateTime, List<BoardSlot>>>[]
        : [MapEntry(selected, byDay[selected]!)];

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
          if (selected != null) ...[
            // Which day is being scheduled: its full date, and "Today" when it is today.
            Text(
              l10n.slotsSchedulingDay,
              style: Theme.of(context).textTheme.labelMedium,
            ),
            Text(
              [
                fullFmt.format(selected),
                if (_same(selected, today)) l10n.slotsToday,
              ].join(' · '),
              key: const Key('scheduling-day'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (days.length > 1) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final d in days)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          key: Key(
                            'day-${d.toIso8601String().substring(0, 10)}',
                          ),
                          selected: _same(d, selected),
                          avatar: byDay[d]!.every((x) => x.filled)
                              ? const Icon(Icons.check_circle, size: 16)
                              : null,
                          label: Text(
                            _same(d, today)
                                ? '${fmt.format(d)} · ${l10n.slotsToday}'
                                : fmt.format(d),
                          ),
                          onSelected: (_) => setState(() => _day = d),
                        ),
                      ),
                  ],
                ),
              ),
              if (state.editable)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const Key('copy-to-all-days'),
                    onPressed: () => _copyToAll(
                      context,
                      ref.read(boardControllerProvider(args).notifier),
                      slots,
                      selected,
                    ),
                    icon: const Icon(Icons.content_copy_outlined),
                    label: Text(l10n.slotsSameEveryDay),
                  ),
                ),
            ],
          ],
          for (final day in shownDays) ...[
            for (final s in day.value)
              Card(
                child: ListTile(
                  key: Key('slot-${s.id}'),
                  leading: s.filled
                      ? AvatarView(
                          name: s.userName ?? '?',
                          photoPath: s.userPhoto,
                          radius: 20,
                        )
                      : const Icon(
                          Icons.radio_button_unchecked,
                          color: textDark,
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
