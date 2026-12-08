import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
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
    final total = shown.fold(0, (n, i) => n + i.count);
    return Section(
      key: const Key('attention'),
      title: l10n.attentionTitle,
      action: shown.isEmpty
          ? null
          : Pill(
              key: const Key('attention-count'),
              label: '$total',
              tone: Tone.warn,
            ),
      child: shown.isEmpty
          ? SurfaceCard(
              key: const Key('attention-none'),
              color: okSoft,
              padding: const EdgeInsets.symmetric(
                horizontal: Space.l,
                vertical: Space.m,
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: statusOk),
                  const SizedBox(width: Space.m),
                  Expanded(child: Text(l10n.attentionNone)),
                ],
              ),
            )
          : RowsCard(
              children: [
                for (final i in shown)
                  ListRow(
                    key: Key('attention-${i.kind}-${i.groupName}'),
                    icon: _icon(i.kind),
                    tone: _tone(i.kind),
                    title: _sentence(l10n, i),
                    subtitle: [
                      i.groupName,
                      if (i.firstDate != null)
                        l10n.attnFrom(fmt.format(i.firstDate!)),
                    ].join(' · '),
                    onTap: () async {
                      await context.push(i.path);
                      ref.invalidate(attentionProvider);
                    },
                  ),
              ],
            ),
    );
  }
}

/// Each kind of thing waiting in a colour of its own, so the list reads at a glance.
Tone _tone(String kind) => switch (kind) {
  'join_requests' => Tone.sky,
  'availability_requests' => Tone.rose,
  'open_places' || 'drafts_soon' => Tone.sun,
  'swaps_to_approve' || 'swaps_for_me' => Tone.violet,
  'tasks_unaccepted' => Tone.leaf,
  _ => Tone.brand,
};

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
      padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, 0),
      child: Row(
        children: [
          Expanded(
            child: ActionTile(
              key: const Key('quick-sick'),
              icon: Icons.healing_outlined,
              tone: Tone.rose,
              label: l10n.quickSick,
              onTap: () => _go(context, groups, (g) => '/groups/$g/my-status'),
            ),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: ActionTile(
              key: const Key('quick-swap'),
              icon: Icons.swap_horiz_rounded,
              tone: Tone.sky,
              label: l10n.quickSwap,
              onTap: () => _go(context, groups, (g) => '/groups/$g/swaps'),
            ),
          ),
        ],
      ),
    );
  }
}
