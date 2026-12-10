import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/permissions.dart';
import 'schedules_api.dart';
import 'schedules_models.dart';

/// The schedules of a group in three tabs: Drafts, Shared and Archived.
class SchedulesListScreen extends ConsumerWidget {
  const SchedulesListScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(schedulesProvider(groupId));
    final canSchedule =
        ref
            .watch(permissionsProvider(groupId))
            .valueOrNull
            ?.can(GroupPermission.schedule) ??
        false;

    final canJoint =
        (ref
                .watch(permissionsProvider(groupId))
                .valueOrNull
                ?.can(GroupPermission.jointSchedule) ??
            false) &&
        (ref
                .watch(myGroupsProvider)
                .valueOrNull
                ?.where((g) => g.id == groupId)
                .firstOrNull
                ?.communityId !=
            null);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.tileSchedules),
          actions: [
            // Who may be put on schedules: a switch per member.
            if (canSchedule)
              IconButton(
                key: const Key('ready-list'),
                tooltip: l10n.readyTitle,
                icon: const Icon(Icons.how_to_reg_outlined),
                onPressed: () => context.push('/groups/$groupId/ready'),
              ),
            // Another group of the community started a joint schedule: join it with its code.
            if (canJoint)
              TextButton.icon(
                key: const Key('join-with-code'),
                onPressed: () => context.push('/groups/$groupId/join-code'),
                icon: const Icon(Icons.handshake_outlined),
                label: Text(l10n.tileJoinCode),
              ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.schedulesDrafts),
              Tab(text: l10n.schedulesShared),
              Tab(text: l10n.schedulesArchived),
            ],
          ),
        ),
        floatingActionButton: canSchedule
            ? FloatingActionButton.extended(
                heroTag: null,
                key: const Key('new-schedule'),
                onPressed: () => context.push('/groups/$groupId/schedules/new'),
                icon: const Icon(Icons.add),
                label: Text(l10n.scheduleNew),
              )
            : null,
        body: list.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
          data: (all) => TabBarView(
            children: [
              for (final status in const ['DRAFT', 'SHARED', 'ARCHIVED'])
                _StatusList(
                  groupId: groupId,
                  items: all.where((s) => s.status == status).toList(),
                  canSchedule: canSchedule,
                  onRefresh: () async =>
                      ref.refresh(schedulesProvider(groupId).future),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusList extends ConsumerWidget {
  const _StatusList({
    required this.groupId,
    required this.items,
    required this.canSchedule,
    required this.onRefresh,
  });

  final String groupId;
  final List<ScheduleSummary> items;
  final bool canSchedule;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final fmt = DateFormat.MMMd(locale);
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(l10n.schedulesEmpty, textAlign: TextAlign.center),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          for (final s in items)
            ListTile(
              key: ValueKey('schedule-${s.id}'),
              leading: Icon(
                s.isJoint
                    ? Icons.handshake_outlined
                    : Icons.event_note_outlined,
              ),
              title: Text(s.name),
              subtitle: Text(
                [
                  if (s.isJoint)
                    s.iAmHost
                        ? l10n.jointBadge
                        : l10n.jointHostedBy(s.hostGroupName ?? ''),
                  s.dutyNames.join(', '),
                  '${fmt.format(s.startDate)} – ${fmt.format(s.endDate)}',
                  l10n.boardFilled(s.filledCount, s.slotCount),
                  if (s.lockedByName != null)
                    l10n.scheduleEditing(s.lockedByName!),
                ].where((e) => e.isNotEmpty).join(' · '),
              ),
              trailing: canSchedule && !s.isJoint
                  ? PopupMenuButton<String>(
                      key: Key('schedule-menu-${s.id}'),
                      onSelected: (v) async {
                        if (v == 'open') {
                          context.push('/groups/$groupId/schedules/${s.id}');
                          return;
                        }
                        final isDelete = v == 'delete';
                        final ok = await confirm(
                          context,
                          title: isDelete
                              ? l10n.scheduleDeleteTitle(s.name)
                              : l10n.scheduleArchiveTitle(s.name),
                          body: isDelete
                              ? l10n.scheduleDeleteBody
                              : l10n.scheduleArchiveBody,
                          confirmLabel: isDelete
                              ? l10n.delete
                              : l10n.scheduleArchive,
                          destructive: isDelete,
                        );
                        if (!ok || !context.mounted) return;
                        try {
                          final api = ref.read(schedulesApiProvider);
                          if (isDelete) {
                            await api.deleteSchedule(s.id);
                          } else {
                            await api.archiveSchedule(s.id);
                          }
                          ref.invalidate(schedulesProvider(groupId));
                        } catch (e) {
                          if (context.mounted) showError(context, e);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'open',
                          child: Text(l10n.scheduleEdit),
                        ),
                        if (s.status == 'DRAFT')
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(l10n.scheduleDelete),
                          ),
                        if (s.status != 'ARCHIVED')
                          PopupMenuItem(
                            value: 'archive',
                            child: Text(l10n.scheduleArchive),
                          ),
                      ],
                    )
                  : const Icon(Icons.chevron_right),
              onTap: () => context.push('/groups/$groupId/schedules/${s.id}'),
            ),
        ],
      ),
    );
  }
}
