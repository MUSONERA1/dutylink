import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../chat/chat_api.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../profile/avatar_view.dart';
import 'tasks_api.dart';

/// Who does a task: one person or several, all doing it every time, or taking turns. Saving
/// shares the task with them: they are told they have it. The days and who does each day are
/// under "Days and people".
class TaskAssignScreen extends ConsumerStatefulWidget {
  const TaskAssignScreen({
    super.key,
    required this.groupId,
    required this.taskId,
  });

  final String groupId;
  final String taskId;

  @override
  ConsumerState<TaskAssignScreen> createState() => _TaskAssignScreenState();
}

class _TaskAssignScreenState extends ConsumerState<TaskAssignScreen> {
  String _mode = 'FIXED';
  final _people = <String>{};
  bool _loaded = false;
  bool _saving = false;
  bool _postInChat = false;
  String? _error;

  void _load(TaskView t) {
    if (_loaded) return;
    _loaded = true;
    _mode = t.assignMode == 'ROTATE' ? 'ROTATE' : 'FIXED';
    _people.addAll(t.assignMode == 'ROTATE' ? t.rotationPool : t.assigneeIds);
  }

  /// The task as it is, with the chosen people.
  TaskDraft _draft(TaskView t) => TaskDraft(
    title: t.title,
    description: t.description,
    location: t.location,
    priority: t.priority,
    checklist: t.checklist.map((c) => c.text).toList(),
    timing: t.timing,
    start: t.startDate,
    end: t.endDate,
    startTime: t.startTime,
    endTime: t.endTime,
    dueTime: t.dueTime,
    rrule: t.rrule,
    mode: _mode,
    assignees: _mode == 'FIXED' ? _people.toList() : const [],
    pool: _mode == 'ROTATE' ? _people.toList() : const [],
    notifyCreator: t.notifyCreator,
  );

  Future<void> _save(TaskView t) async {
    final l10n = AppLocalizations.of(context);
    if (_people.isEmpty) {
      setState(() => _error = l10n.taskChoosePeople);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await ref.read(tasksApiProvider).update(t.id, _draft(t));
      ref.invalidate(tasksProvider(widget.groupId));
      if (_postInChat) {
        // Share it with the whole group as well: one message in the group chat.
        final members =
            ref.read(groupMembersProvider(widget.groupId)).valueOrNull ??
            const [];
        final names = [
          for (final m in members)
            if (_people.contains(m.userId)) m.displayName,
        ];
        final chat = ref.read(chatApiProvider);
        final conversation = await chat.groupConversation(widget.groupId);
        await chat.send(
          conversation,
          clientId: 'task-${t.id}-${DateTime.now().microsecondsSinceEpoch}',
          body: l10n.taskGroupMessage(t.title, names.join(', ')),
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.taskShared)));
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tasks = ref.watch(tasksProvider(widget.groupId));
    final t = tasks.valueOrNull
        ?.where((x) => x.id == widget.taskId)
        .firstOrNull;
    if (t == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: tasks.isLoading
              ? const CircularProgressIndicator()
              : Text(l10n.errorNotFound),
        ),
      );
    }
    _load(t);
    final members =
        ref.watch(groupMembersProvider(widget.groupId)).valueOrNull ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(t.title),
        actions: [
          IconButton(
            key: const Key('task-edit'),
            tooltip: l10n.taskEdit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(
              '/groups/${widget.groupId}/tasks/${widget.taskId}/edit',
            ),
          ),
          IconButton(
            key: const Key('task-days'),
            tooltip: l10n.taskDaysAndPeople,
            icon: const Icon(Icons.event_available_outlined),
            onPressed: () => context.push(
              '/groups/${widget.groupId}/tasks/${widget.taskId}',
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.taskWho, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            key: const Key('assign-mode'),
            segments: [
              ButtonSegment(value: 'FIXED', label: Text(l10n.taskModeFixed)),
              ButtonSegment(value: 'ROTATE', label: Text(l10n.taskModeRotate)),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          const SizedBox(height: 4),
          Text(
            _mode == 'ROTATE'
                ? l10n.taskModeRotateHelp
                : l10n.taskModeFixedHelp,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          for (final m in members)
            CheckboxListTile(
              key: Key('person-${m.displayName}'),
              contentPadding: EdgeInsets.zero,
              secondary: AvatarView(
                name: m.displayName,
                photoPath: m.photoPath,
                radius: 20,
              ),
              title: Text(m.displayName),
              subtitle: m.rankTitle == null ? null : Text(m.rankTitle!),
              value: _people.contains(m.userId),
              onChanged: (on) => setState(() {
                if (on == true) {
                  _people.add(m.userId);
                } else {
                  _people.remove(m.userId);
                }
              }),
            ),
          SwitchListTile(
            key: const Key('post-in-chat'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.taskPostInChat),
            subtitle: Text(l10n.taskPostInChatHelp),
            value: _postInChat,
            onChanged: (v) => setState(() => _postInChat = v),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('assign-save'),
            onPressed: _saving ? null : () => _save(t),
            icon: const Icon(Icons.send_outlined),
            label: Text(l10n.taskSaveAndShare),
          ),
        ],
      ),
    );
  }
}
