import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../duties/routine.dart';
import '../duties/routine_editor.dart';
import '../groups/group_widgets.dart';
import 'tasks_api.dart';

/// The tasks that have people assigned, one card each: when, who, whether it was sent to the people
/// or shared with the group, and how many accepted. A card opens the assignment to change it; its
/// menu shares it again or deletes the task.
class TaskAssignmentsScreen extends ConsumerWidget {
  const TaskAssignmentsScreen({super.key, required this.groupId});

  final String groupId;

  Future<void> _share(
    BuildContext context,
    WidgetRef ref,
    TaskAssignment a,
  ) async {
    final l10n = AppLocalizations.of(context);
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.assignedShare),
        children: [
          SimpleDialogOption(
            key: const Key('share-both'),
            onPressed: () => Navigator.pop(ctx, 'both'),
            child: Text(l10n.rosterShareBoth),
          ),
          SimpleDialogOption(
            key: const Key('share-group'),
            onPressed: () => Navigator.pop(ctx, 'group'),
            child: Text(l10n.rosterShareGroup),
          ),
          SimpleDialogOption(
            key: const Key('share-people'),
            onPressed: () => Navigator.pop(ctx, 'people'),
            child: Text(l10n.rosterSharePeople),
          ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    try {
      await ref
          .read(tasksApiProvider)
          .share(
            a.taskId,
            a.firstDay,
            a.lastDay,
            group: choice != 'people',
            people: choice != 'group',
          );
      ref.invalidate(taskAssignmentsProvider(groupId));
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.rosterSavedAndShared)));
      }
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    TaskAssignment a,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.taskDeleteTitle(a.title),
      body: l10n.taskDeleteBody,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(tasksApiProvider).delete(a.taskId);
      ref.invalidate(taskAssignmentsProvider(groupId));
      ref.invalidate(tasksProvider(groupId));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(taskAssignmentsProvider(groupId));
    final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());
    return Scaffold(
      appBar: AppBar(title: Text(l10n.assignedTitle)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(taskAssignmentsProvider(groupId));
          await ref.read(taskAssignmentsProvider(groupId).future);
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
          data: (items) => items.isEmpty
              ? ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        l10n.assignedEmpty,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 32),
                  children: [
                    for (final a in items)
                      Card(
                        key: ValueKey('assigned-${a.taskId}'),
                        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () async {
                            await context.push(
                              '/groups/$groupId/tasks/${a.taskId}/assign',
                            );
                            ref.invalidate(taskAssignmentsProvider(groupId));
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      a.isRoutine
                                          ? Icons.repeat
                                          : Icons.event_available,
                                      color: navy,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        a.title,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleMedium,
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      key: Key('assigned-menu-${a.taskId}'),
                                      onSelected: (v) async {
                                        if (v == 'edit') {
                                          await context.push(
                                            '/groups/$groupId/tasks/${a.taskId}/assign',
                                          );
                                          ref.invalidate(
                                            taskAssignmentsProvider(groupId),
                                          );
                                        } else if (v == 'share') {
                                          _share(context, ref, a);
                                        } else if (v == 'delete') {
                                          _delete(context, ref, a);
                                        }
                                      },
                                      itemBuilder: (_) => [
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: Text(l10n.assignedEdit),
                                        ),
                                        PopupMenuItem(
                                          value: 'share',
                                          child: Text(l10n.assignedShare),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Text(l10n.assignedDeleteTask),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Text(
                                  [
                                    if (a.isRoutine && a.rrule != null)
                                      routineSummary(
                                        context,
                                        Routine.parse(a.rrule!),
                                      ),
                                    '${fmt.format(a.firstDay)} – ${fmt.format(a.lastDay)}',
                                  ].join(' · '),
                                ),
                                Text(
                                  l10n.assignedPeopleDays(
                                    a.days,
                                    a.people.length,
                                  ),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    if (!a.shared)
                                      Chip(
                                        key: Key('status-saved-${a.taskId}'),
                                        avatar: const Icon(
                                          Icons.edit_note,
                                          size: 16,
                                        ),
                                        label: Text(l10n.assignedNotShared),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    if (a.anySent)
                                      Chip(
                                        key: Key('status-sent-${a.taskId}'),
                                        avatar: const Icon(
                                          Icons.send,
                                          size: 16,
                                        ),
                                        label: Text(l10n.assignedSentPeople),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    if (a.anySharedGroup)
                                      Chip(
                                        key: Key('status-group-${a.taskId}'),
                                        avatar: const Icon(
                                          Icons.groups_outlined,
                                          size: 16,
                                        ),
                                        label: Text(l10n.assignedSharedGroup),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    Chip(
                                      key: Key('status-accepted-${a.taskId}'),
                                      avatar: Icon(
                                        a.allAccepted
                                            ? Icons.check_circle
                                            : Icons.hourglass_empty,
                                        size: 16,
                                        color: a.allAccepted
                                            ? statusOk
                                            : textDark,
                                      ),
                                      label: Text(
                                        a.accepted == 0
                                            ? l10n.assignedNobodyAccepted
                                            : a.allAccepted
                                            ? l10n.assignedAllAccepted
                                            : l10n.assignedAcceptedOf(
                                                a.accepted,
                                                a.total,
                                              ),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                for (final p in a.people)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Row(
                                      children: [
                                        Icon(
                                          p.accepted >= p.total
                                              ? Icons.check_circle
                                              : p.sent > 0
                                              ? Icons.send
                                              : Icons.edit_note,
                                          size: 16,
                                          color: p.accepted >= p.total
                                              ? statusOk
                                              : textDark,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            p.name,
                                            key: Key(
                                              'assigned-person-${a.taskId}-${p.name}',
                                            ),
                                          ),
                                        ),
                                        Text(
                                          l10n.assignedAcceptedOf(
                                            p.accepted,
                                            p.total,
                                          ),
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
