import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../core/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../duties/routine.dart';
import '../groups/groups_api.dart';
import '../groups/groups_models.dart';

/// Something that waits for the signed-in person in one group: a decision, an answer or a gap.
class AttentionItem {
  const AttentionItem({
    required this.kind,
    required this.groupId,
    required this.groupName,
    required this.count,
    this.firstDate,
  });

  factory AttentionItem.fromJson(Map<String, dynamic> j) => AttentionItem(
    kind: j['kind'] as String,
    groupId: j['group_id'] as String,
    groupName: j['group_name'] as String,
    count: (j['item_count'] as num).toInt(),
    firstDate: j['first_date'] == null
        ? null
        : parseDay(j['first_date'] as String),
  );

  final String kind;
  final String groupId;
  final String groupName;
  final int count;
  final DateTime? firstDate;

  /// Where the person acts on it.
  String get path => switch (kind) {
    'join_requests' => '/groups/$groupId/requests',
    'availability_requests' => '/groups/$groupId/handle-requests',
    'open_places' || 'drafts_soon' => '/groups/$groupId/schedules',
    'swaps_to_approve' || 'swaps_for_me' => '/groups/$groupId/swaps',
    'tasks_unaccepted' => '/groups/$groupId/tasks/assigned',
    _ => '/groups/$groupId/tasks',
  };
}

abstract class AttentionApi {
  Future<List<AttentionItem>> items();
}

class SupabaseAttentionApi implements AttentionApi {
  SupabaseAttentionApi(this._read);

  final Ref _read;

  @override
  Future<List<AttentionItem>> items() async =>
      ((await _read.read(supabaseClientProvider).rpc('my_attention')) as List)
          .cast<Map<String, dynamic>>()
          .map(AttentionItem.fromJson)
          .toList();
}

final attentionApiProvider = Provider<AttentionApi>(
  (ref) => SupabaseAttentionApi(ref),
);

final attentionProvider = FutureProvider.autoDispose<List<AttentionItem>>(
  (ref) => ref.watch(attentionApiProvider).items(),
);

String _sentence(AppLocalizations l10n, AttentionItem i) => switch (i.kind) {
  'join_requests' => l10n.attnJoin(i.count),
  'availability_requests' => l10n.attnAvailability(i.count),
  'open_places' => l10n.attnOpenPlaces(i.count),
  'swaps_to_approve' => l10n.attnSwapsApprove(i.count),
  'swaps_for_me' => l10n.attnSwapsForMe(i.count),
  'drafts_soon' => l10n.attnDrafts(i.count),
  'tasks_reassign' => l10n.attnTasksReassign(i.count),
  'tasks_unaccepted' => l10n.attnTasksUnaccepted(i.count),
  _ => l10n.attnTasksUnaccepted(i.count),
};

IconData _icon(String kind) => switch (kind) {
  'join_requests' => Icons.how_to_reg_outlined,
  'availability_requests' => Icons.healing_outlined,
  'open_places' => Icons.person_search_outlined,
  'swaps_to_approve' || 'swaps_for_me' => Icons.swap_horiz,
  'drafts_soon' => Icons.edit_calendar_outlined,
  'tasks_reassign' => Icons.assignment_late_outlined,
  _ => Icons.assignment_ind_outlined,
};

/// "Needs your attention": every decision or answer that waits for this person, across all their
/// groups, one row each with the group's name. A tap opens the place to act. Days of a task given
/// to the person are not listed here: the "New assignments" card on the same page already shows them.
class AttentionSection extends ConsumerWidget {
  const AttentionSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final items = ref.watch(attentionProvider).valueOrNull;
    if (items == null) return const SizedBox.shrink();
    final shown = items.where((i) => i.kind != 'my_tasks_to_accept').toList();
    final fmt = DateFormat.MMMEd(Localizations.localeOf(context).toString());
    final text = Theme.of(context).textTheme;
    return Padding(
      key: const Key('attention'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l10n.attentionTitle, style: text.titleMedium),
              ),
              if (shown.isNotEmpty)
                Badge(
                  key: const Key('attention-count'),
                  label: Text('${shown.fold(0, (n, i) => n + i.count)}'),
                  backgroundColor: statusWarn,
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (shown.isEmpty)
            Row(
              key: const Key('attention-none'),
              children: [
                const Icon(Icons.check_circle, color: statusOk, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(l10n.attentionNone)),
              ],
            )
          else
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (n, i) in shown.indexed) ...[
                    if (n > 0) const Divider(height: 1),
                    ListTile(
                      key: Key('attention-${i.kind}-${i.groupName}'),
                      leading: CircleAvatar(
                        backgroundColor: surfaceSoft,
                        child: Icon(_icon(i.kind), color: navy),
                      ),
                      title: Text(_sentence(l10n, i)),
                      subtitle: Text(
                        [
                          i.groupName,
                          if (i.firstDate != null)
                            l10n.attnFrom(fmt.format(i.firstDate!)),
                        ].join(' · '),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        await context.push(i.path);
                        ref.invalidate(attentionProvider);
                      },
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The two things any member does most: report sick or a break, and ask a colleague to swap. With
/// several groups the person first picks the group.
class QuickActions extends ConsumerWidget {
  const QuickActions({super.key});

  Future<void> _go(
    BuildContext context,
    List<GroupSummary> groups,
    String Function(String groupId) path,
  ) async {
    if (groups.isEmpty) return;
    var target = groups.length == 1 ? groups.first : null;
    target ??= await showModalBottomSheet<GroupSummary>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                AppLocalizations.of(ctx).quickWhichGroup,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            for (final g in groups)
              ListTile(
                key: Key('pick-group-${g.name}'),
                leading: const Icon(Icons.groups_outlined),
                title: Text(g.name),
                onTap: () => Navigator.pop(ctx, g),
              ),
          ],
        ),
      ),
    );
    if (target != null && context.mounted) context.push(path(target.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = ref.watch(myGroupsProvider).valueOrNull ?? const [];
    if (groups.isEmpty) return const SizedBox.shrink();
    return Padding(
      key: const Key('quick-actions'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              key: const Key('quick-sick'),
              style: compactButton,
              onPressed: () =>
                  _go(context, groups, (g) => '/groups/$g/my-status'),
              icon: const Icon(Icons.healing_outlined),
              label: Text(l10n.quickSick, textAlign: TextAlign.center),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              key: const Key('quick-swap'),
              style: compactButton,
              onPressed: () => _go(context, groups, (g) => '/groups/$g/swaps'),
              icon: const Icon(Icons.swap_horiz),
              label: Text(l10n.quickSwap, textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
    );
  }
}
