import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'communities_api.dart';

/// The shared schedules of every group of the community, for its admin: coverage only, read-only. A
/// draft never shows here, and nothing else of a group (chat, tasks) does.
class CommunitySchedulesScreen extends ConsumerWidget {
  const CommunitySchedulesScreen({
    super.key,
    required this.communityId,
    this.groupId,
  });

  final String communityId;

  /// When set, only the schedules of this group.
  final String? groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(communitySchedulesProvider(communityId));
    final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());
    return Scaffold(
      appBar: AppBar(title: Text(l10n.communitySchedulesTitle)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(communitySchedulesProvider(communityId));
          await ref.read(communitySchedulesProvider(communityId).future);
        },
        child: list.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(groupErrorMessage(l10n, e))),
              ),
            ],
          ),
          data: (all) {
            final items = groupId == null
                ? all
                : all.where((s) => s.groupId == groupId).toList();
            if (items.isEmpty) {
              return ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      l10n.communitySchedulesEmpty,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              );
            }
            return ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.communitySchedulesHelp),
                ),
                for (final s in items)
                  ListTile(
                    key: ValueKey('community-schedule-${s.id}'),
                    leading: const Icon(Icons.event_note_outlined),
                    title: Text(s.name),
                    subtitle: Text(
                      '${s.groupName} · ${fmt.format(s.startDate)} – ${fmt.format(s.endDate)}'
                      ' · ${l10n.boardFilled(s.filledCount, s.slotCount)}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        context.push('/groups/${s.groupId}/schedules/${s.id}'),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
