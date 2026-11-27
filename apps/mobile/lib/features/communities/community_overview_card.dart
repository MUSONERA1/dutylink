import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import 'communities_api.dart';

/// The community at a glance for its admin (brief FR-18): how much of today's duty is covered, what
/// is open, who is away, and each group with its own bar. Only numbers: no group content.
class CommunityOverviewCard extends ConsumerWidget {
  const CommunityOverviewCard({super.key, required this.communityId});

  final String communityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final overview = ref.watch(communityOverviewProvider(communityId));
    return overview.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (o) {
        final t = o.totals;
        final text = Theme.of(context).textTheme;
        final issues = t.openPlaces + t.away + t.needsReplacement;
        return Padding(
          key: const Key('community-overview'),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.overviewTitle, style: text.titleMedium),
                  const SizedBox(height: 12),
                  if (t.required == 0)
                    Text(l10n.overviewNoPlaces)
                  else ...[
                    Row(
                      children: [
                        Expanded(child: Text(l10n.overviewCovered)),
                        Text(
                          l10n.overviewFilledOf(t.filled, t.required),
                          key: const Key('overview-total'),
                          style: text.titleSmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _Bar(value: o.coverage),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _Stat(
                        key: const Key('stat-open'),
                        icon: Icons.person_search_outlined,
                        label: l10n.overviewOpen,
                        value: t.openPlaces,
                      ),
                      _Stat(
                        key: const Key('stat-away'),
                        icon: Icons.healing_outlined,
                        label: l10n.overviewAway,
                        value: t.away,
                      ),
                      _Stat(
                        key: const Key('stat-replace'),
                        icon: Icons.swap_horiz,
                        label: l10n.overviewReplace,
                        value: t.needsReplacement,
                      ),
                    ],
                  ),
                  if (issues == 0 && t.required > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            size: 18,
                            color: statusOk,
                          ),
                          const SizedBox(width: 6),
                          Text(l10n.overviewAllGood),
                        ],
                      ),
                    ),
                  if (o.groups.isNotEmpty) ...[
                    const Divider(height: 28),
                    Text(l10n.overviewGroups, style: text.titleSmall),
                    for (final g in o.groups)
                      InkWell(
                        key: ValueKey('overview-group-${g.name}'),
                        onTap: () => context.push(
                          '/communities/$communityId/schedules?group=${g.id}',
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      g.name,
                                      style: text.bodyLarge?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    g.required == 0
                                        ? l10n.overviewNoSchedule
                                        : l10n.overviewFilledOf(
                                            g.filled,
                                            g.required,
                                          ),
                                    style: text.bodySmall,
                                  ),
                                  const Icon(Icons.chevron_right, size: 18),
                                ],
                              ),
                              const SizedBox(height: 4),
                              _Bar(
                                value: g.coverage,
                                color: g.hasIssues ? statusWarn : statusOk,
                              ),
                              if (g.hasIssues)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    [
                                      if (g.openPlaces > 0)
                                        '${l10n.overviewOpen}: ${g.openPlaces}',
                                      if (g.away > 0)
                                        '${l10n.overviewAway}: ${g.away}',
                                      if (g.needsReplacement > 0)
                                        '${l10n.overviewReplace}: ${g.needsReplacement}',
                                    ].join(' · '),
                                    style: text.bodySmall,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: const Key('overview-schedules'),
                        onPressed: () =>
                            context.push('/communities/$communityId/schedules'),
                        icon: const Icon(Icons.event_note_outlined),
                        label: Text(l10n.overviewSchedules),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, this.color = navy});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: LinearProgressIndicator(
      value: value.clamp(0, 1).toDouble(),
      minHeight: 8,
      color: color,
      backgroundColor: borderSoft,
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, size: 16, color: value > 0 ? statusWarn : textDark),
    label: Text('$label: $value'),
    visualDensity: VisualDensity.compact,
  );
}
