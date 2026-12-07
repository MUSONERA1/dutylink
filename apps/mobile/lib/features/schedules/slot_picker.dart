import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import '../duties/duties_screen.dart' show colorFromHex;
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/groups_models.dart';
import '../profile/avatar_view.dart';
import 'board_controller.dart';
import 'schedule_actions.dart';
import 'schedules_api.dart';
import 'schedules_models.dart';

final _candidatesProvider = FutureProvider.autoDispose
    .family<List<Candidate>, ({String slotId, String? groupId})>(
      (ref, key) => ref
          .watch(schedulesApiProvider)
          .candidates(key.slotId, groupId: key.groupId),
    );

String candidateStateLabel(AppLocalizations l10n, CandidateState s) =>
    switch (s) {
      CandidateState.available => l10n.pickerAvailable,
      CandidateState.assignedHere => l10n.pickerAssignedHere,
      CandidateState.assignedElsewhere => l10n.pickerAssignedElsewhere,
      CandidateState.unavailable => l10n.pickerUnavailable,
      CandidateState.notEligible => l10n.pickerNotEligible,
      CandidateState.restViolation => l10n.pickerRest,
      CandidateState.maxShifts => l10n.pickerMaxShifts,
    };

/// The member picker for one slot: everybody grouped by their state, with the reason.
Future<void> showSlotPicker(
  BuildContext context,
  WidgetRef ref, {
  required BoardController controller,
  required BoardSlot slot,
  String? groupId,

  /// The group whose member photos are shown (the schedule's own group).
  String? membersGroupId,
}) async {
  final picked = await showModalBottomSheet<Candidate>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => _Picker(
        slot: slot,
        scroll: scroll,
        groupId: groupId,
        membersGroupId: membersGroupId,
      ),
    ),
  );
  if (picked == null || !context.mounted) return;
  await runWithConfirmation(context, controller, [
    {'op': 'assign', 'slot': slot.id, 'user': picked.userId},
  ]);
}

/// One place on the board (a shift of a post on a day, with all the people it needs) opened from
/// [slot]: everybody with a tick box. Ticking someone puts them in an open place of it, unticking
/// takes them out; what changes shows on the board at once and the sheet stays open, so a whole
/// shift is filled in one go. When every place is taken, ticking someone replaces the person of
/// [slot].
Future<void> showCellPicker(
  BuildContext context,
  WidgetRef ref, {
  required ({String id, bool canEdit}) args,
  required BoardSlot slot,
  String? groupId,
  String? membersGroupId,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (ctx) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.75,
    maxChildSize: 0.95,
    builder: (ctx, scroll) => _CellPicker(
      args: args,
      slot: slot,
      scroll: scroll,
      groupId: groupId,
      membersGroupId: membersGroupId,
    ),
  ),
);

class _CellPicker extends ConsumerStatefulWidget {
  const _CellPicker({
    required this.args,
    required this.slot,
    required this.scroll,
    this.groupId,
    this.membersGroupId,
  });

  final ({String id, bool canEdit}) args;
  final BoardSlot slot;
  final ScrollController scroll;
  final String? groupId;
  final String? membersGroupId;

  @override
  ConsumerState<_CellPicker> createState() => _CellPickerState();
}

class _CellPickerState extends ConsumerState<_CellPicker> {
  bool _busy = false;

  ({String slotId, String? groupId}) get _key =>
      (slotId: widget.slot.id, groupId: widget.groupId);

  /// The places of this shift on this day, as the board has them now.
  List<BoardSlot> _cell(ScheduleBoard board) =>
      board.slots
          .where(
            (s) => s.rowKey == widget.slot.rowKey && s.date == widget.slot.date,
          )
          .toList()
        ..sort((a, b) => a.unit.compareTo(b.unit));

  void _tell(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _toggle(List<BoardSlot> cell, Candidate c) async {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(boardControllerProvider(widget.args).notifier);
    final mine = cell.where((s) => s.userId == c.userId).firstOrNull;
    final List<Map<String, dynamic>> ops;
    if (mine != null) {
      if (mine.locked) return _tell(l10n.cellLocked(c.displayName));
      ops = [
        {'op': 'remove', 'slot': mine.id},
      ];
    } else {
      final tapped = cell.where((s) => s.id == widget.slot.id).firstOrNull;
      final open = tapped != null && !tapped.filled
          ? tapped
          : cell.where((s) => !s.filled).firstOrNull;
      final target = open ?? (tapped != null && !tapped.locked ? tapped : null);
      if (target == null) return _tell(l10n.cellFull(cell.length));
      ops = [
        {'op': 'assign', 'slot': target.id, 'user': c.userId},
      ];
    }
    setState(() => _busy = true);
    try {
      await runWithConfirmation(context, controller, ops);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      ref.invalidate(_candidatesProvider(_key));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final board = ref.watch(boardControllerProvider(widget.args)).board;
    final cell = board == null ? <BoardSlot>[] : _cell(board);
    final inCell = {for (final s in cell) ?s.userId};
    final filled = cell.where((s) => s.filled).length;
    final list = ref.watch(_candidatesProvider(_key));
    final photos = <String, String?>{
      if (widget.membersGroupId != null)
        for (final m
            in ref
                    .watch(groupMembersProvider(widget.membersGroupId!))
                    .valueOrNull ??
                const <GroupMemberView>[])
          m.userId: m.photoPath,
    };
    final day = DateFormat.MMMMEEEEd(
      Localizations.localeOf(context).toString(),
    ).format(widget.slot.date);

    Widget row(Candidate c, {required bool free}) {
      final on = inCell.contains(c.userId);
      return CheckboxListTile(
        key: Key('candidate-${c.displayName}'),
        value: on,
        enabled: !_busy,
        controlAffinity: ListTileControlAffinity.trailing,
        secondary: AvatarView(
          name: c.displayName,
          photoPath: photos[c.userId],
          radius: 20,
        ),
        title: Text(c.displayName),
        subtitle: Text(
          [
            if (c.rankTitle != null) c.rankTitle!,
            l10n.pickerDuties(c.dutiesInSchedule),
            if (!on)
              for (final p in c.problems) problemText(l10n, p),
          ].join(' · '),
          style: on || free ? null : const TextStyle(color: statusWarn),
        ),
        onChanged: (_) => _toggle(cell, c),
      );
    }

    Widget header(String label) => Container(
      width: double.infinity,
      color: surfaceSoft,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Text(label, style: text.labelLarge),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 44,
                decoration: BoxDecoration(
                  color: colorFromHex(widget.slot.dutyColor),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.slot.postName} · ${widget.slot.shiftName}',
                      style: text.titleMedium,
                    ),
                    Text(
                      '$day · ${widget.slot.startLocal}–${widget.slot.endLocal}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              Pill(
                key: const Key('cell-count'),
                label: l10n.cellFilled(filled, cell.length),
                tone: filled == cell.length ? Tone.ok : Tone.warn,
              ),
              IconButton(
                key: const Key('cell-done'),
                tooltip: l10n.cellDone,
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: list.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
            data: (all) {
              if (all.isEmpty) return Center(child: Text(l10n.pickerNobody));
              final here = all.where((c) => inCell.contains(c.userId)).toList();
              final free = all
                  .where(
                    (c) =>
                        !inCell.contains(c.userId) &&
                        c.state == CandidateState.available,
                  )
                  .toList();
              final others = all
                  .where(
                    (c) =>
                        !inCell.contains(c.userId) &&
                        c.state != CandidateState.available &&
                        c.state != CandidateState.assignedHere,
                  )
                  .toList();
              return ListView(
                controller: widget.scroll,
                children: [
                  if (here.isNotEmpty) ...[
                    header(l10n.cellInHere(here.length)),
                    for (final c in here) row(c, free: true),
                  ],
                  header('${l10n.pickerAvailable} (${free.length})'),
                  if (free.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(l10n.pickerNobodyFree),
                    ),
                  for (final c in free) row(c, free: true),
                  // People away, busy or not allowed are one tap lower, for the scheduler who
                  // decides to ignore the rule (the server asks to confirm with a reason).
                  if (others.isNotEmpty)
                    ExpansionTile(
                      key: const Key('more-candidates'),
                      title: Text(l10n.pickerMore(others.length)),
                      children: [
                        for (final st in CandidateState.values)
                          if (others.any((c) => c.state == st)) ...[
                            header(
                              '${candidateStateLabel(l10n, st)} '
                              '(${others.where((c) => c.state == st).length})',
                            ),
                            for (final c in others.where((c) => c.state == st))
                              row(c, free: false),
                          ],
                      ],
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Picker extends ConsumerWidget {
  const _Picker({
    required this.slot,
    required this.scroll,
    this.groupId,
    this.membersGroupId,
  });

  final String? groupId;
  final String? membersGroupId;
  final BoardSlot slot;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(
      _candidatesProvider((slotId: slot.id, groupId: groupId)),
    );
    final photos = <String, String?>{
      if (membersGroupId != null)
        for (final m
            in ref.watch(groupMembersProvider(membersGroupId!)).valueOrNull ??
                const <GroupMemberView>[])
          m.userId: m.photoPath,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          title: Text(
            '${slot.postName} · ${slot.shiftName}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          subtitle: Text(
            '${slot.startLocal}–${slot.endLocal}'
            '${slot.filled ? ' · ${slot.userName}' : ''}',
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: list.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
            data: (all) {
              if (all.isEmpty) {
                return Center(child: Text(l10n.pickerNobody));
              }
              final groups = <CandidateState, List<Candidate>>{};
              for (final c in all) {
                groups.putIfAbsent(c.state, () => []).add(c);
              }
              // Section of one kind of person, with its header.
              List<Widget> section(CandidateState state) => [
                Container(
                  width: double.infinity,
                  color: surfaceSoft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Text(
                    '${candidateStateLabel(l10n, state)} (${groups[state]!.length})',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                for (final c in groups[state]!)
                  ListTile(
                    key: Key('candidate-${c.displayName}'),
                    leading: AvatarView(
                      name: c.displayName,
                      photoPath: photos[c.userId],
                      radius: 22,
                    ),
                    trailing: Icon(
                      state == CandidateState.available
                          ? Icons.check_circle_outline
                          : state == CandidateState.assignedHere
                          ? Icons.person
                          : Icons.warning_amber_rounded,
                      color: state == CandidateState.available
                          ? statusOk
                          : state == CandidateState.assignedHere
                          ? navy
                          : statusWarn,
                    ),
                    title: Text(c.displayName),
                    subtitle: Text(
                      [
                        if (c.rankTitle != null) c.rankTitle!,
                        l10n.pickerDuties(c.dutiesInSchedule),
                        for (final p in c.problems) problemText(l10n, p),
                      ].join(' · '),
                    ),
                    enabled: state != CandidateState.assignedHere,
                    onTap: () => Navigator.pop(context, c),
                  ),
              ];

              // People who are free come first. Anyone already assigned that day, away or not
              // allowed is kept out of the way: they are one tap lower, for the scheduler who
              // decides to ignore the rule.
              final others = [
                for (final state in CandidateState.values)
                  if (state != CandidateState.available &&
                      state != CandidateState.assignedHere &&
                      groups[state] != null)
                    state,
              ];
              final otherCount = [
                for (final st in others) ...groups[st]!,
              ].length;
              return ListView(
                controller: scroll,
                children: [
                  if (groups[CandidateState.assignedHere] != null)
                    ...section(CandidateState.assignedHere),
                  if (groups[CandidateState.available] != null)
                    ...section(CandidateState.available)
                  else
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(l10n.pickerNobodyFree),
                    ),
                  if (others.isNotEmpty)
                    ExpansionTile(
                      key: const Key('more-candidates'),
                      title: Text(l10n.pickerMore(otherCount)),
                      children: [for (final st in others) ...section(st)],
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
