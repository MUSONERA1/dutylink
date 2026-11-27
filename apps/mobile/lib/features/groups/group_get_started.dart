import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../duties/duties_api.dart';
import '../schedules/schedules_api.dart';
import 'groups_api.dart';
import 'permissions.dart';

/// The first steps of a new group, for the people who run it: add people, make a duty, make a
/// schedule and share it. Each step ticks itself off; the card goes away when all are done. It sits
/// at the top of the group chat, so a newcomer sees at once what to do next.
class GroupGetStarted extends ConsumerWidget {
  const GroupGetStarted({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final perms = ref.watch(permissionsProvider(groupId)).valueOrNull;
    bool can(String p) => perms?.can(p) ?? false;
    if (!can(GroupPermission.manageMembers) &&
        !can(GroupPermission.manageDuties) &&
        !can(GroupPermission.schedule)) {
      return const SizedBox.shrink();
    }
    final members = ref.watch(groupMembersProvider(groupId)).valueOrNull;
    final duties = ref.watch(dutyTreeProvider(groupId)).valueOrNull;
    final schedules = ref.watch(schedulesProvider(groupId)).valueOrNull;
    // Wait until all three are known, so the card does not blink.
    if (members == null || duties == null || schedules == null) {
      return const SizedBox.shrink();
    }
    final steps = [
      (
        key: 'g-step-people',
        done: members.length > 1,
        title: l10n.groupStartPeople,
        button: l10n.menuAddPeople,
        path: '/groups/$groupId/invite',
        allowed: can(GroupPermission.manageMembers),
      ),
      (
        key: 'g-step-duty',
        done: duties.isNotEmpty,
        title: l10n.groupStartDuty,
        button: l10n.scheduleCreateDuty,
        path: '/groups/$groupId/duties',
        allowed: can(GroupPermission.manageDuties),
      ),
      (
        key: 'g-step-schedule',
        done: schedules.any((s) => s.status == 'SHARED'),
        title: l10n.groupStartSchedule,
        button: l10n.tileScheduling,
        path: '/groups/$groupId/schedules/new',
        allowed: can(GroupPermission.schedule),
      ),
    ];
    if (steps.every((s) => s.done)) return const SizedBox.shrink();
    final next = steps.where((s) => !s.done && s.allowed).firstOrNull;
    final text = Theme.of(context).textTheme;
    return Container(
      key: const Key('group-get-started'),
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.startTitle, style: text.titleSmall),
          const SizedBox(height: 6),
          for (final s in steps)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Icon(
                    s.done ? Icons.check_circle : Icons.radio_button_unchecked,
                    key: Key('${s.key}-${s.done ? 'done' : 'todo'}'),
                    size: 18,
                    color: s.done ? statusOk : navy,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.title,
                      style: text.bodyMedium?.copyWith(
                        decoration: s.done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (next != null) ...[
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('group-get-started-next'),
                style: compactButton,
                onPressed: () => context.push(next.path),
                icon: const Icon(Icons.arrow_forward),
                label: Text(next.button),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
