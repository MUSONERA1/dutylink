import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../duties/duties_api.dart';
import '../duties/routine.dart';
import '../duties/routine_editor.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import 'tasks_api.dart';

/// Create or edit a task: what, when (once or routine), and who (people, a rotation, or everyone
/// on a post and shift).
class TaskEditorScreen extends ConsumerStatefulWidget {
  const TaskEditorScreen({
    super.key,
    required this.groupId,
    this.taskId,
    this.today,
  });

  final String groupId;

  /// Null when creating.
  final String? taskId;

  /// Fixed "today" for tests.
  final DateTime? today;

  @override
  ConsumerState<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends ConsumerState<TaskEditorScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _checklist = <TextEditingController>[];
  String _priority = 'NORMAL';
  String _timing = 'ONCE';
  late DateTime _onceDate = _today();
  RoutineValue? _routine;
  String? _startTime;
  String? _endTime;
  String? _dueTime;
  String _mode = 'FIXED';
  final _people = <String>{};
  String? _postId;
  String? _shiftId;
  bool _notify = false;
  String? _titleError;
  String? _formError;
  bool _loaded = false;
  bool _saving = false;

  bool get _editing => widget.taskId != null;

  DateTime _today() {
    final t = widget.today ?? DateTime.now();
    return DateTime.utc(t.year, t.month, t.day);
  }

  @override
  void initState() {
    super.initState();
    _routine = RoutineValue(routine: Routine.daily, start: _today());
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _location, ..._checklist]) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(TaskView t) {
    if (_loaded) return;
    _loaded = true;
    _title.text = t.title;
    _description.text = t.description ?? '';
    _location.text = t.location ?? '';
    for (final i in t.checklist) {
      _checklist.add(TextEditingController(text: i.text));
    }
    _priority = t.priority;
    _timing = t.timing;
    _onceDate = t.startDate;
    _routine = RoutineValue(
      routine: t.rrule != null && Routine.isValid(t.rrule!)
          ? Routine.parse(t.rrule!)
          : Routine.daily,
      start: t.startDate,
      end: t.endDate,
    );
    _startTime = t.startTime;
    _endTime = t.endTime;
    _dueTime = t.dueTime;
    _mode = t.assignMode;
    _people
      ..clear()
      ..addAll(t.assignMode == 'ROTATE' ? t.rotationPool : t.assigneeIds);
    _postId = t.postId;
    _shiftId = t.shiftId;
    _notify = t.notifyCreator;
  }

  Future<String?> _pickTime(String? current) async {
    final parts = (current ?? '08:00').split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return current;
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  TaskDraft _draft() {
    final routine = _timing == 'ROUTINE';
    return TaskDraft(
      title: _title.text.trim(),
      description: _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
      location: _location.text.trim().isEmpty ? null : _location.text.trim(),
      priority: _priority,
      checklist: _checklist.map((c) => c.text).toList(),
      timing: _timing,
      start: routine ? _routine!.start : _onceDate,
      end: routine ? _routine!.end : null,
      startTime: _startTime,
      endTime: _endTime,
      dueTime: _dueTime,
      rrule: routine ? _routine!.routine.toRrule() : null,
      mode: _mode,
      assignees: _mode == 'FIXED' ? _people.toList() : const [],
      pool: _mode == 'ROTATE' ? _people.toList() : const [],
      postId: _mode == 'POST_SHIFT' ? _postId : null,
      shiftId: _mode == 'POST_SHIFT' ? _shiftId : null,
      notifyCreator: _notify,
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _titleError = _title.text.trim().isEmpty ? l10n.taskTitleRequired : null;
      _formError = null;
    });
    if (_titleError != null) return;
    if (_mode != 'POST_SHIFT' && _people.isEmpty) {
      setState(() => _formError = l10n.taskChoosePeople);
      return;
    }
    if (_mode == 'POST_SHIFT' && (_postId == null || _shiftId == null)) {
      setState(() => _formError = l10n.taskChoosePostShift);
      return;
    }
    setState(() => _saving = true);
    final api = ref.read(tasksApiProvider);
    try {
      if (_editing) {
        await api.update(widget.taskId!, _draft());
      } else {
        await api.create(widget.groupId, _draft());
      }
      ref.invalidate(tasksProvider(widget.groupId));
      if (mounted) context.pop();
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
    final locale = Localizations.localeOf(context).toString();
    final fmt = DateFormat.yMMMEd(locale);
    final tasks = ref.watch(tasksProvider(widget.groupId));
    if (_editing) {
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
    }
    final members =
        ref.watch(groupMembersProvider(widget.groupId)).valueOrNull ?? const [];
    final duties =
        ref.watch(dutyTreeProvider(widget.groupId)).valueOrNull ?? const [];
    final posts = [
      for (final d in duties)
        for (final p in d.posts) (d, p),
    ];
    final selectedPost = posts.where((e) => e.$2.id == _postId).firstOrNull?.$2;

    Widget timeTile(
      String keyName,
      String label,
      String? value,
      void Function(String?) set,
    ) => ListTile(
      key: Key(keyName),
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(label),
      subtitle: Text(value ?? l10n.taskNoTime),
      trailing: value == null
          ? null
          : IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => setState(() => set(null)),
            ),
      onTap: () async {
        final v = await _pickTime(value);
        if (mounted) setState(() => set(v));
      },
    );

    return Scaffold(
      appBar: AppBar(title: Text(_editing ? l10n.taskEdit : l10n.taskNew)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('task-title'),
            controller: _title,
            maxLength: 80,
            decoration: InputDecoration(
              labelText: l10n.taskTitle,
              errorText: _titleError,
            ),
          ),
          TextField(
            controller: _description,
            maxLines: 2,
            decoration: InputDecoration(labelText: l10n.dutyDescription),
          ),
          TextField(
            controller: _location,
            decoration: InputDecoration(labelText: l10n.postLocation),
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'NORMAL', label: Text(l10n.taskNormal)),
              ButtonSegment(value: 'HIGH', label: Text(l10n.taskHigh)),
            ],
            selected: {_priority},
            onSelectionChanged: (s) => setState(() => _priority = s.first),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.taskChecklist,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          for (var i = 0; i < _checklist.length; i++)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: Key('checklist-$i'),
                    controller: _checklist[i],
                    maxLength: 200,
                    decoration: InputDecoration(
                      labelText: l10n.taskChecklistItem(i + 1),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () =>
                      setState(() => _checklist.removeAt(i).dispose()),
                ),
              ],
            ),
          if (_checklist.length < 30)
            TextButton.icon(
              key: const Key('add-checklist'),
              onPressed: () =>
                  setState(() => _checklist.add(TextEditingController())),
              icon: const Icon(Icons.add),
              label: Text(l10n.taskAddChecklist),
            ),
          const Divider(height: 32),
          if (!_editing)
            SegmentedButton<String>(
              key: const Key('timing'),
              segments: [
                ButtonSegment(value: 'ONCE', label: Text(l10n.taskOnce)),
                ButtonSegment(value: 'ROUTINE', label: Text(l10n.taskRoutine)),
              ],
              selected: {_timing},
              onSelectionChanged: (s) => setState(() => _timing = s.first),
            ),
          const SizedBox(height: 8),
          if (_timing == 'ONCE')
            ListTile(
              key: const Key('once-date'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: Text(l10n.taskDate),
              subtitle: Text(fmt.format(_onceDate)),
              onTap: () async {
                final now = _today();
                final d = await showDatePicker(
                  context: context,
                  initialDate: _onceDate.isBefore(now) ? now : _onceDate,
                  firstDate: now.subtract(const Duration(days: 1)),
                  lastDate: now.add(const Duration(days: 730)),
                );
                if (d != null) {
                  setState(
                    () => _onceDate = DateTime.utc(d.year, d.month, d.day),
                  );
                }
              },
            )
          else
            RoutineEditor(
              value: _routine!,
              today: _today(),
              showSkipDates: false,
              onChanged: (v) => setState(() => _routine = v),
            ),
          const SizedBox(height: 8),
          Text(l10n.taskTimes, style: Theme.of(context).textTheme.titleSmall),
          timeTile(
            'start-time',
            l10n.taskStartTime,
            _startTime,
            (v) => _startTime = v,
          ),
          timeTile('end-time', l10n.taskEndTime, _endTime, (v) => _endTime = v),
          timeTile(
            'due-time',
            l10n.taskDeadline,
            _dueTime,
            (v) => _dueTime = v,
          ),
          const Divider(height: 32),
          Text(l10n.taskWho, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            key: const Key('mode'),
            segments: [
              ButtonSegment(value: 'FIXED', label: Text(l10n.taskModeFixed)),
              ButtonSegment(value: 'ROTATE', label: Text(l10n.taskModeRotate)),
              ButtonSegment(
                value: 'POST_SHIFT',
                label: Text(l10n.taskModePostShift),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          const SizedBox(height: 4),
          Text(switch (_mode) {
            'ROTATE' => l10n.taskModeRotateHelp,
            'POST_SHIFT' => l10n.taskModePostShiftHelp,
            _ => l10n.taskModeFixedHelp,
          }, style: Theme.of(context).textTheme.bodySmall),
          if (_mode == 'POST_SHIFT') ...[
            DropdownButton<String>(
              key: const Key('post-picker'),
              isExpanded: true,
              hint: Text(l10n.taskPickPost),
              value: selectedPost?.id,
              items: [
                for (final (d, p) in posts)
                  DropdownMenuItem(
                    value: p.id,
                    child: Text('${d.name} · ${p.name}'),
                  ),
              ],
              onChanged: (v) => setState(() {
                _postId = v;
                _shiftId = null;
              }),
            ),
            if (selectedPost != null)
              DropdownButton<String>(
                key: const Key('shift-picker'),
                isExpanded: true,
                hint: Text(l10n.taskPickShift),
                value: _shiftId,
                items: [
                  for (final s in selectedPost.shifts)
                    DropdownMenuItem(
                      value: s.id,
                      child: Text('${s.name} ${s.startTime}–${s.endTime}'),
                    ),
                ],
                onChanged: (v) => setState(() => _shiftId = v),
              ),
          ] else
            for (final m in members)
              CheckboxListTile(
                key: Key('person-${m.displayName}'),
                dense: true,
                contentPadding: EdgeInsets.zero,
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
            key: const Key('notify-creator'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.taskNotifyCreator),
            value: _notify,
            onChanged: (v) => setState(() => _notify = v),
          ),
          if (_formError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _formError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (widget.taskId != null)
            OutlinedButton.icon(
              key: const Key('task-days'),
              onPressed: () => context.push(
                '/groups/${widget.groupId}/tasks/${widget.taskId}',
              ),
              icon: const Icon(Icons.event_available_outlined),
              label: Text(l10n.taskDaysAndPeople),
            ),
          FilledButton(
            key: const Key('task-save'),
            onPressed: _saving ? null : _save,
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
