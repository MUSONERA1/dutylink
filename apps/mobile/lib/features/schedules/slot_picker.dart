import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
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
