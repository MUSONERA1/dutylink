import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import '../duties/routine.dart';
import '../duties/routine_editor.dart' show routineSummary;
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/permissions.dart';
import '../profile/avatar_view.dart';
import 'tasks_api.dart';

/// One task: who has to do it each day and how far they are (leaders), with edit and delete.
class TaskProgressScreen extends ConsumerWidget {
  const TaskProgressScreen({
    super.key,
    required this.groupId,
    required this.taskId,
  });

  final String groupId;
  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tasks = ref.watch(tasksProvider(groupId));
    final task = tasks.valueOrNull?.where((t) => t.id == taskId).firstOrNull;
    final canEdit =
        ref
            .watch(permissionsProvider(groupId))
            .valueOrNull
            ?.can(GroupPermission.manageTasks) ??
        false;
    final locale = Localizations.localeOf(context).toString();
    final fmt = DateFormat.MMMEd(locale);

    if (task == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: tasks.isLoading
              ? const CircularProgressIndicator()
              : Text(l10n.errorNotFound),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(task.title),
        actions: [
          if (canEdit)
            IconButton(
              key: const Key('edit-task'),
              tooltip: l10n.taskEdit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  context.push('/groups/$groupId/tasks/$taskId/edit'),
            ),
          if (canEdit)
            IconButton(
              key: const Key('delete-task'),
              tooltip: l10n.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final ok = await confirm(
                  context,
                  title: l10n.taskDeleteTitle(task.title),
                  body: l10n.taskDeleteBody,
                  confirmLabel: l10n.delete,
                  destructive: true,
                );
                if (!ok || !context.mounted) return;
                try {
                  await ref.read(tasksApiProvider).delete(taskId);
                  ref.invalidate(tasksProvider(groupId));
                  if (context.mounted) context.pop();
                } catch (e) {
                  if (context.mounted) showError(context, e);
                }
              },
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(taskProgressProvider(taskId));
          ref.invalidate(tasksProvider(groupId));
        },
        child: ListView(
          children: [
            // What the task is and when it happens, then who is on it.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.l,
                Space.m,
                Space.l,
                Space.s,
              ),
              child: SurfaceCard(
                key: const Key('task-summary'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconTile(
                          task.isRoutine ? Icons.repeat : Icons.event_available,
                        ),
                        const SizedBox(width: Space.m),
                        Expanded(
                          child: Text(
                            task.isRoutine && task.rrule != null
                                ? routineSummary(
                                    context,
                                    Routine.parse(task.rrule!),
                                  )
                                : '${l10n.taskOnce} · ${fmt.format(task.startDate)}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    if (task.description != null) ...[
                      const SizedBox(height: Space.m),
                      Text(task.description!),
                    ],
                    if (task.location != null) ...[
                      const SizedBox(height: Space.s),
                      Row(
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: 16,
                            color: textMuted,
                          ),
                          const SizedBox(width: Space.xs),
                          Expanded(child: Text(task.location!)),
                        ],
                      ),
                    ],
                    if (task.checklist.isNotEmpty) ...[
                      const SizedBox(height: Space.m),
                      Text(
                        l10n.taskChecklist,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      for (final c in task.checklist)
                        Padding(
                          padding: const EdgeInsets.only(top: Space.xs),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_box_outline_blank,
                                size: 18,
                                color: textMuted,
                              ),
                              const SizedBox(width: Space.s),
                              Expanded(child: Text(c.text)),
                            ],
                          ),
                        ),
                    ],
                    if (canEdit) ...[
                      const SizedBox(height: Space.m),
                      OutlinedButton.icon(
                        key: const Key('task-assign'),
                        onPressed: () => context.push(
                          '/groups/$groupId/tasks/$taskId/assign',
                        ),
                        icon: const Icon(Icons.person_add_alt_1),
                        label: Text(l10n.taskAssignPeople),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (canEdit) _Progress(taskId: taskId, groupId: groupId, fmt: fmt),
          ],
        ),
      ),
    );
  }
}

class _Progress extends ConsumerWidget {
  const _Progress({
    required this.taskId,
    required this.groupId,
    required this.fmt,
  });

  final String taskId;
  final String groupId;
  final DateFormat fmt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final progress = ref.watch(taskProgressProvider(taskId));
    final members =
        ref.watch(groupMembersProvider(groupId)).valueOrNull ?? const [];
    final canManage =
        ref
            .watch(permissionsProvider(groupId))
            .valueOrNull
            ?.can(GroupPermission.manageTasks) ??
        false;
    return progress.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text(groupErrorMessage(l10n, e)),
      ),
      data: (p) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Heading(l10n.taskProgressMembers),
          if (p.members.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.taskNobodyYet),
            ),
          for (final m in p.members)
            ListTile(
              key: Key('member-${m.name}'),
              dense: true,
              title: Text(m.name),
              trailing: Text(l10n.taskCounts(m.done, m.pending, m.overdue)),
            ),
          _Heading(l10n.taskProgressDays),
          for (final o in p.occurrences)
            ListTile(
              key: Key('occ-${o.id}'),
              dense: true,
              leading: Icon(
                o.status == 'DONE'
                    ? Icons.check_circle
                    : o.overdue
                    ? Icons.error_outline
                    : Icons.radio_button_unchecked,
                color: o.status == 'DONE'
                    ? statusOk
                    : o.overdue
                    ? statusBad
                    : textDark,
              ),
              title: Text(
                '${fmt.format(o.date)} · ${o.assignee ?? l10n.taskNobody}',
              ),
              subtitle: Text(
                [
                  if (o.status == 'DONE') l10n.taskDone,
                  if (o.overdue) l10n.taskOverdue,
                  if (o.needsReassign) l10n.taskNeedsReassign,
                  if (o.note != null) o.note!,
                ].join(' · '),
              ),
              trailing: o.status == 'DONE'
                  ? IconButton(
                      key: Key('reopen-${o.id}'),
                      tooltip: l10n.taskReopen,
                      icon: const Icon(Icons.undo),
                      onPressed: () => _act(
                        context,
                        ref,
                        () => ref.read(tasksApiProvider).reopen(o.id),
                      ),
                    )
                  : canManage
                  ? IconButton(
                      key: Key('reassign-${o.id}'),
                      tooltip: l10n.taskReassign,
                      icon: const Icon(Icons.person_add_alt_1),
                      onPressed: () async {
                        final who = await showDialog<String>(
                          context: context,
                          builder: (ctx) => SimpleDialog(
                            title: Text(l10n.taskReassign),
                            children: [
                              for (final m in members)
                                SimpleDialogOption(
                                  key: Key('give-${m.displayName}'),
                                  onPressed: () => Navigator.pop(ctx, m.userId),
                                  child: Row(
                                    children: [
                                      AvatarView(
                                        name: m.displayName,
                                        photoPath: m.photoPath,
                                        radius: 18,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(child: Text(m.displayName)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        );
                        if (who == null || !context.mounted) return;
                        await _act(
                          context,
                          ref,
                          () => ref.read(tasksApiProvider).reassign(o.id, who),
                        );
                      },
                    )
                  : null,
            ),
        ],
      ),
    );
  }

  Future<void> _act(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      ref.invalidate(taskProgressProvider(taskId));
      ref.invalidate(tasksProvider(groupId));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: surfaceSoft,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}
