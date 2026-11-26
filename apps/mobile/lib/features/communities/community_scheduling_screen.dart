import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../groups/groups_api.dart';
import '../groups/groups_models.dart';
import '../schedules/schedules_api.dart';
import '../schedules/schedules_models.dart';
import 'community_nav.dart';

/// Scheduling together: the joint schedules of the groups of this community that I take part
/// in, and a button to start one. The group that starts it chooses the other groups
/// (stakeholders); each stakeholder then fills its own places, sees what the others filled, and
/// shares the finished schedule with its own group.
class CommunitySchedulingScreen extends ConsumerWidget {
  const CommunitySchedulingScreen({super.key, required this.communityId});

  final String communityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mine =
        (ref.watch(myGroupsProvider).valueOrNull ?? const <GroupSummary>[])
            .where((g) => g.communityId == communityId)
            .toList();
    return CommunityScaffold(
      communityId: communityId,
      current: CommunityTab.scheduling,
      title: l10n.communitySchedulingTitle,
      body: RefreshIndicator(
        onRefresh: () async {
          for (final g in mine) {
            ref.invalidate(schedulesProvider(g.id));
          }
          ref.invalidate(myGroupsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.communitySchedulingHelp),
            ),
            if (mine.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.communitySchedulingNoGroup,
                  textAlign: TextAlign.center,
                ),
              ),
            for (final g in mine) _GroupSection(group: g),
          ],
        ),
      ),
    );
  }
}

class _GroupSection extends ConsumerWidget {
  const _GroupSection({required this.group});

  final GroupSummary group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());
    final schedules = ref.watch(schedulesProvider(group.id));
    final joint = (schedules.valueOrNull ?? const <ScheduleSummary>[])
        .where((s) => s.isJoint)
        .toList();
    return Card(
      key: Key('scheduling-group-${group.name}'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    group.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  key: Key('new-joint-${group.name}'),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.communityNewJoint),
                  onPressed: () =>
                      context.push('/groups/${group.id}/schedules/new?joint=1'),
                ),
              ],
            ),
            if (joint.isEmpty && !schedules.isLoading)
              Text(l10n.communityNoJoint),
            for (final s in joint)
              ListTile(
                key: ValueKey('joint-${group.id}-${s.id}'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.handshake_outlined),
                title: Text(s.name),
                subtitle: Text(
                  [
                    s.iAmHost
                        ? l10n.jointBadge
                        : l10n.jointHostedBy(s.hostGroupName ?? ''),
                    s.dutyNames.join(', '),
                    '${fmt.format(s.startDate)} – ${fmt.format(s.endDate)}',
                    l10n.boardFilled(s.filledCount, s.slotCount),
                  ].where((e) => e.isNotEmpty).join(' · '),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    context.push('/groups/${group.id}/schedules/${s.id}'),
              ),
          ],
        ),
      ),
    );
  }
}
