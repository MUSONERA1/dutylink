import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'insights_api.dart';

/// The periods offered for statistics (days back from today).
const statsPeriods = [7, 30, 90];

Widget periodChips(
  AppLocalizations l10n,
  int days,
  ValueChanged<int> onChanged,
) => Wrap(
  spacing: 8,
  children: [
    for (final d in statsPeriods)
      ChoiceChip(
        key: Key('period-$d'),
        label: Text(l10n.statsDays(d)),
        selected: days == d,
        onSelected: (_) => onChanged(d),
      ),
  ],
);

/// Everybody's numbers in one list (for people with VIEW_STATS).
class GroupStatsScreen extends ConsumerStatefulWidget {
  const GroupStatsScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<GroupStatsScreen> createState() => _GroupStatsScreenState();
}

class _GroupStatsScreenState extends ConsumerState<GroupStatsScreen> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rows = ref.watch(
      groupStatsProvider((groupId: widget.groupId, days: _days)),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tileStats)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: periodChips(l10n, _days, (d) => setState(() => _days = d)),
            ),
          ),
          Expanded(
            child: rows.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
              data: (list) => list.isEmpty
                  ? Center(child: Text(l10n.statsNobody))
                  : ListView(
                      children: [
                        for (final r in list)
                          ListTile(
                            key: Key('stats-${r.displayName}'),
                            title: Text(r.displayName),
                            subtitle: Text(
                              l10n.statsRowLine(
                                r.timesScheduled,
                                r.hours.toStringAsFixed(1),
                                r.daysNotScheduled,
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push(
                              '/groups/${widget.groupId}/stats/${r.userId}',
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

/// One person's numbers: duties, hours, days off duty, per post, tasks, last duty and status.
class MemberStatsScreen extends ConsumerStatefulWidget {
  const MemberStatsScreen({
    super.key,
    required this.groupId,
    required this.userId,
  });

  final String groupId;
  final String userId;

  @override
  ConsumerState<MemberStatsScreen> createState() => _MemberStatsScreenState();
}

class _MemberStatsScreenState extends ConsumerState<MemberStatsScreen> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stats = ref.watch(
      memberStatsProvider((
        groupId: widget.groupId,
        userId: widget.userId,
        days: _days,
      )),
    );
    final fmt = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    return Scaffold(
      appBar: AppBar(title: Text(stats.valueOrNull?.name ?? l10n.statsTitle)),
      body: stats.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (s) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            periodChips(l10n, _days, (d) => setState(() => _days = d)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _Card(
                  key: const Key('stat-scheduled'),
                  label: l10n.statsScheduled,
                  value: '${s.timesScheduled}',
                ),
                _Card(
                  key: const Key('stat-hours'),
                  label: l10n.statsHours,
                  value: s.hours.toStringAsFixed(1),
                ),
                _Card(
                  key: const Key('stat-free'),
                  label: l10n.statsDaysFree,
                  value: '${s.daysNotScheduled}',
                ),
                _Card(
                  key: const Key('stat-done'),
                  label: l10n.statsTasksDone,
                  value: '${s.tasksDone}',
                ),
                _Card(
                  key: const Key('stat-overdue'),
                  label: l10n.statsTasksOverdue,
                  value: '${s.tasksOverdue}',
                  warn: s.tasksOverdue > 0,
                ),
              ],
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history),
              title: Text(l10n.statsLastDuty),
              subtitle: Text(
                s.lastDutyAt == null
                    ? l10n.statsNever
                    : fmt.format(s.lastDutyAt!.toLocal()),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.health_and_safety_outlined),
              title: Text(l10n.statsStatus),
              subtitle: Text(
                s.currentStatus == 'SICK'
                    ? l10n.statusSick
                    : s.currentStatus == 'BREAK'
                    ? l10n.statusBreak
                    : l10n.statusNormal,
                key: const Key('stat-status'),
              ),
            ),
            if (s.perPost.isNotEmpty) ...[
              Text(
                l10n.statsPerPost,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              for (final p in s.perPost)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    key: Key('post-${p.post}'),
                    children: [
                      SizedBox(
                        width: 110,
                        child: Text(p.post, overflow: TextOverflow.ellipsis),
                      ),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: p.count / s.perPost.first.count,
                          minHeight: 10,
                          color: navy,
                          backgroundColor: surfaceSoft,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('${p.count}'),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    super.key,
    required this.label,
    required this.value,
    this.warn = false,
  });

  final String label;
  final String value;
  final bool warn;

  @override
  Widget build(BuildContext context) => Container(
    width: 150,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: surfaceSoft,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: warn ? statusBad : borderSoft),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: warn ? statusBad : navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}
