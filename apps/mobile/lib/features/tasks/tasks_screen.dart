import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import '../duties/routine.dart';
import '../duties/routine_editor.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/permissions.dart';
import 'tasks_api.dart';

enum TaskFilter { all, routine, once, overdue }

String assignModeLabel(AppLocalizations l10n, String mode) => switch (mode) {
  'ROTATE' => l10n.taskModeRotate,
  'POST_SHIFT' => l10n.taskModePostShift,
  'PER_DAY' => l10n.taskModeDayByDay,
  _ => l10n.taskModeFixed,
};

/// The tasks of a group. Everybody in the group reads them; leaders with MANAGE_TASKS change them
/// and see the progress.
class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  TaskFilter _filter = TaskFilter.all;

  bool _matches(TaskView t) => switch (_filter) {
    TaskFilter.all => true,
    TaskFilter.routine => t.isRoutine,
    TaskFilter.once => !t.isRoutine,
    TaskFilter.overdue => (t.overdueCount ?? 0) > 0,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tasks = ref.watch(tasksProvider(widget.groupId));
    final canEdit =
        ref
            .watch(permissionsProvider(widget.groupId))
            .valueOrNull
            ?.can(GroupPermission.manageTasks) ??
        false;
    final label = {
      TaskFilter.all: l10n.taskFilterAll,
      TaskFilter.routine: l10n.taskFilterRoutine,
      TaskFilter.once: l10n.taskFilterOnce,
      TaskFilter.overdue: l10n.taskFilterOverdue,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tileTasks),
        actions: [
          if (canEdit)
            TextButton.icon(
              key: const Key('assigned-tasks'),
              onPressed: () =>
                  context.push('/groups/${widget.groupId}/tasks/assigned'),
              icon: const Icon(Icons.assignment_ind_outlined),
              label: Text(l10n.assignedTitle),
            ),
        ],
      ),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              heroTag: null,
              key: const Key('new-task'),
              onPressed: () =>
                  context.push('/groups/${widget.groupId}/tasks/new'),
              icon: const Icon(Icons.add_task),
              label: Text(l10n.taskNew),
            )
          : null,
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                for (final f in TaskFilter.values)
                  if (f != TaskFilter.overdue || canEdit)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: Key('filter-${f.name}'),
                        label: Text(label[f]!),
                        selected: _filter == f,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    ),
              ],
            ),
          ),
          Expanded(
            child: tasks.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
              data: (all) {
                final list = all.where(_matches).toList();
                if (list.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        all.isEmpty && canEdit
                            ? l10n.tasksEmptyLeader
                            : l10n.tasksEmpty,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async =>
                      ref.refresh(tasksProvider(widget.groupId).future),
                  child: Readable(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        Space.l,
                        Space.xs,
                        Space.l,
                        96,
                      ),
                      children: [
                        for (final t in list)
                          Padding(
                            padding: const EdgeInsets.only(bottom: Space.s),
                            child: SurfaceCard(
                              padding: const EdgeInsets.symmetric(
                                vertical: Space.xs,
                              ),
                              child: _TaskTile(
                                task: t,
                                groupId: widget.groupId,
                                canEdit: canEdit,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskTile extends ConsumerWidget {
  const _TaskTile({
    required this.task,
    required this.groupId,
    required this.canEdit,
  });

  final TaskView task;
  final String groupId;
  final bool canEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      key: ValueKey('task-${task.id}'),
      tileColor: Colors.transparent,
      leading: IconTile(
        task.isRoutine ? Icons.repeat : Icons.event_available,
        tone: !task.active
            ? Tone.neutral
            : (task.isRoutine ? Tone.sky : Tone.violet),
      ),
      title: Row(
        children: [
          Flexible(child: Text(task.title)),
          if (task.isHigh)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Icon(
                Icons.priority_high,
                size: 18,
                color: statusBad,
                semanticLabel: l10n.taskHigh,
              ),
            ),
        ],
      ),
      subtitle: Text(
        [
          task.isRoutine && task.rrule != null
              ? routineSummary(context, Routine.parse(task.rrule!))
              : task.isRoutine
              ? l10n.taskRoutine
              : l10n.taskOnce,
          if (!task.active) l10n.dutyDisabled,
          if (task.doneCount != null)
            l10n.taskCounts(
              task.doneCount!,
              task.pendingCount ?? 0,
              task.overdueCount ?? 0,
            ),
        ].join(' · '),
      ),
      // Every action has a name: no bare icon and no unlabeled switch.
      trailing: canEdit
          ? PopupMenuButton<String>(
              key: Key('task-menu-${task.title}'),
              tooltip: l10n.taskActions,
              onSelected: (v) async {
                final base = '/groups/$groupId/tasks/${task.id}';
                if (v == 'assign') context.push('$base/assign');
                if (v == 'progress') context.push(base);
                if (v == 'edit') context.push('$base/edit');
                if (v == 'toggle') {
                  try {
                    await ref
                        .read(tasksApiProvider)
                        .setActive(task.id, !task.active);
                    ref.invalidate(tasksProvider(groupId));
                  } catch (e) {
                    if (context.mounted) showError(context, e);
                  }
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'assign',
                  child: Text(l10n.taskAssignPeople),
                ),
                PopupMenuItem(
                  value: 'progress',
                  child: Text(l10n.taskProgressMembers),
                ),
                PopupMenuItem(value: 'edit', child: Text(l10n.taskEdit)),
                PopupMenuItem(
                  key: Key('task-toggle-${task.title}'),
                  value: 'toggle',
                  child: Text(task.active ? l10n.taskPause : l10n.taskResume),
                ),
              ],
            )
          : null,
      // Leaders open the form to assign people; members see how it is going.
      onTap: () => context.push(
        canEdit
            ? '/groups/$groupId/tasks/${task.id}/assign'
            : '/groups/$groupId/tasks/${task.id}',
      ),
    );
  }
}
