import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../duties/routine.dart';
import '../duties/routine_editor.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/groups_models.dart';
import 'tasks_api.dart';

DateTime _mondayOf(DateTime d) {
  final day = DateTime.utc(d.year, d.month, d.day);
  return day.subtract(Duration(days: day.weekday - 1));
}

String _key(DateTime d) => isoDay(d);

/// Who does a task, day by day. A routine task shows one week at a time (this week to begin
/// with, or any week from the calendar) with a card for each day it falls on; a one-time task
/// shows its one day. For each day the scheduler picks one or more people, by hand or with the
/// automatic fair turns, then confirms and saves, and finally shares the result with the group,
/// with each person, or both.
class TaskRosterScreen extends ConsumerStatefulWidget {
  const TaskRosterScreen({
    super.key,
    required this.groupId,
    required this.taskId,
    this.today,
  });

  final String groupId;
  final String taskId;

  /// Fixed "today" for tests.
  final DateTime? today;

  @override
  ConsumerState<TaskRosterScreen> createState() => _TaskRosterScreenState();
}

class _TaskRosterScreenState extends ConsumerState<TaskRosterScreen> {
  /// The period on show: a week (Monday to Sunday) to begin with, or any interval picked.
  DateTime? _from;
  DateTime? _to;
  Future<List<TaskDay>>? _days;
  String? _daysFor;

  /// The people chosen for each day (by day), loaded from the server and changed by hand.
  final _draft = <String, Set<String>>{};

  /// Days the scheduler changed: only these are saved.
  final _touched = <String>{};
  final _names = <String, String>{};

  /// Where each saved person stands on a day (key: day|person): saved, sent, accepted.
  final _status = <String, TaskDayPerson>{};
  bool _busy = false;

  DateTime get _today {
    final t = widget.today ?? DateTime.now();
    return DateTime.utc(t.year, t.month, t.day);
  }

  bool _isToday(DateTime d) => _key(d) == _key(_today);

  void _load(TaskView t) {
    final DateTime from;
    final DateTime to;
    if (t.isRoutine) {
      _from ??= _mondayOf(_today.isBefore(t.startDate) ? t.startDate : _today);
      _to ??= _from!.add(const Duration(days: 6));
      from = _from!;
      to = _to!;
    } else {
      from = to = t.startDate;
    }
    final id = '${_key(from)}-${_key(to)}';
    if (_daysFor == id) return;
    _daysFor = id;
    _days = ref.read(tasksApiProvider).days(t.id, from, to).then((days) {
      for (final d in days) {
        for (final p in d.people) {
          _names[p.id] = p.name;
          _status['${_key(d.day)}|${p.id}'] = p;
        }
        _draft.putIfAbsent(_key(d.day), () => {for (final p in d.people) p.id});
      }
      return days;
    });
  }

  /// Accepted: a check; sent to the person: an arrow; saved only: a pencil; not saved yet: nothing.
  Widget? _statusIcon(TaskDayPerson? p) {
    if (p == null) return null;
    if (p.accepted) {
      return const Icon(Icons.check_circle, size: 18, color: statusOk);
    }
    return Icon(p.sent ? Icons.send : Icons.edit_note, size: 18);
  }

  void _goToWeek(DateTime anyDay) => setState(() {
    _from = _mondayOf(anyDay);
    _to = _from!.add(const Duration(days: 6));
    _daysFor = null;
  });

  /// The period before or after the one on show, as long as it.
  void _shift(int direction) => setState(() {
    final span = _to!.difference(_from!).inDays + 1;
    _from = _from!.add(Duration(days: direction * span));
    _to = _to!.add(Duration(days: direction * span));
    _daysFor = null;
  });

  Future<void> _pickInterval(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final r = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _from!, end: _to!),
      firstDate: DateTime(_today.year - 1),
      lastDate: DateTime(_today.year + 3),
    );
    if (r == null || !context.mounted) return;
    final from = DateTime.utc(r.start.year, r.start.month, r.start.day);
    final to = DateTime.utc(r.end.year, r.end.month, r.end.day);
    if (to.difference(from).inDays > 61) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.rosterIntervalMax)));
      return;
    }
    setState(() {
      _from = from;
      _to = to;
      _daysFor = null;
    });
  }

  void _set(DateTime day, Set<String> people) => setState(() {
    _draft[_key(day)] = people;
    _touched.add(_key(day));
  });

  Future<void> _addPeople(
    BuildContext context,
    DateTime day,
    List<GroupMemberView> members,
  ) async {
    final l10n = AppLocalizations.of(context);
    final chosen = {..._draft[_key(day)] ?? <String>{}};
    final fmt = DateFormat.yMMMMEEEEd(
      Localizations.localeOf(context).toString(),
    );
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text(
                    l10n.rosterChoosePeople,
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                  subtitle: Text(fmt.format(day)),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final m in members)
                        CheckboxListTile(
                          key: Key('pick-${m.displayName}'),
                          title: Text(m.displayName),
                          subtitle: m.rankTitle == null
                              ? null
                              : Text(m.rankTitle!),
                          value: chosen.contains(m.userId),
                          onChanged: (on) => setSheet(() {
                            if (on == true) {
                              chosen.add(m.userId);
                            } else {
                              chosen.remove(m.userId);
                            }
                          }),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('pick-done'),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(l10n.rosterDone(chosen.length)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (done == true) _set(day, chosen);
  }

  Future<void> _autoFill(
    BuildContext context,
    TaskView t,
    List<TaskDay> days,
  ) async {
    final l10n = AppLocalizations.of(context);
    var perDay = 1;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          scrollable: true,
          title: Text(l10n.rosterAutoTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.rosterAutoHelp),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Text(l10n.rosterPerDay)),
                  IconButton(
                    key: const Key('per-day-minus'),
                    onPressed: perDay > 1
                        ? () => setDialog(() => perDay--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('$perDay', key: const Key('per-day')),
                  IconButton(
                    key: const Key('per-day-plus'),
                    onPressed: perDay < 20
                        ? () => setDialog(() => perDay++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('auto-confirm'),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.rosterAutoRun),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted || days.isEmpty) return;
    setState(() => _busy = true);
    try {
      final from = days.first.day;
      final to = days.last.day;
      final suggestion = await ref
          .read(tasksApiProvider)
          .suggest(t.id, from, to, perDay: perDay);
      for (final s in suggestion) {
        _draft[_key(s.day)] = {...s.people};
        _touched.add(_key(s.day));
      }
    } catch (e) {
      if (context.mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _sameEveryDay(List<TaskDay> days) {
    final source = days
        .map((d) => _draft[_key(d.day)] ?? <String>{})
        .where((p) => p.isNotEmpty)
        .firstOrNull;
    if (source == null) return;
    setState(() {
      for (final d in days) {
        _draft[_key(d.day)] = {...source};
        _touched.add(_key(d.day));
      }
    });
  }

  void _clearWeek(List<TaskDay> days) => setState(() {
    for (final d in days) {
      _draft[_key(d.day)] = {};
      _touched.add(_key(d.day));
    }
  });

  Future<void> _save(BuildContext context, TaskView t) async {
    final l10n = AppLocalizations.of(context);
    final keys = _touched.toList()..sort();
    setState(() => _busy = true);
    try {
      await ref.read(tasksApiProvider).saveDays(t.id, [
        for (final k in keys)
          (day: parseDay(k), people: (_draft[k] ?? {}).toList()),
      ]);
      ref.invalidate(tasksProvider(widget.groupId));
      if (!context.mounted) return;
      final from = parseDay(keys.first);
      final to = parseDay(keys.last);
      _touched.clear();
      _daysFor = null;
      setState(() {});
      final share = await showDialog<String>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(l10n.rosterSavedShare),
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
            SimpleDialogOption(
              key: const Key('share-later'),
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.rosterShareLater),
            ),
          ],
        ),
      );
      if (share != null) {
        await ref
            .read(tasksApiProvider)
            .share(
              t.id,
              from,
              to,
              group: share == 'both' || share == 'group',
              people: share == 'both' || share == 'people',
            );
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              share == null ? l10n.rosterSaved : l10n.rosterSavedAndShared,
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(BuildContext context, TaskView t) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.taskDeleteTitle(t.title),
      body: l10n.taskDeleteBody,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(tasksApiProvider).delete(t.id);
      ref.invalidate(tasksProvider(widget.groupId));
      if (context.mounted) context.pop();
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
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
        ref.watch(groupMembersProvider(widget.groupId)).valueOrNull ??
        const <GroupMemberView>[];
    for (final m in members) {
      _names[m.userId] = m.displayName;
    }
    final short = DateFormat.MMMd(locale);
    final full = DateFormat.yMMMMEEEEd(locale);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.title),
        actions: [
          PopupMenuButton<String>(
            key: const Key('task-menu'),
            onSelected: (v) {
              final base = '/groups/${widget.groupId}/tasks/${widget.taskId}';
              if (v == 'edit') context.push('$base/edit');
              if (v == 'progress') context.push(base);
              if (v == 'delete') _delete(context, t);
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                key: const Key('task-edit'),
                value: 'edit',
                child: Text(l10n.taskEdit),
              ),
              PopupMenuItem(
                value: 'progress',
                child: Text(l10n.taskDaysAndPeople),
              ),
              PopupMenuItem(
                key: const Key('task-delete'),
                value: 'delete',
                child: Text(l10n.taskDelete),
              ),
            ],
          ),
        ],
      ),
      body: FutureBuilder<List<TaskDay>>(
        future: _days,
        builder: (context, snap) {
          final days = snap.data ?? const <TaskDay>[];
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  children: [
                    Row(
                      children: [
                        Icon(
                          t.isRoutine ? Icons.repeat : Icons.event_available,
                          color: navy,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            t.isRoutine && t.rrule != null
                                ? routineSummary(
                                    context,
                                    Routine.parse(t.rrule!),
                                  )
                                : '${l10n.taskOnce} · ${short.format(t.startDate)}',
                            key: const Key('task-when'),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    if (t.isRoutine) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          IconButton(
                            key: const Key('week-prev'),
                            tooltip: l10n.rosterPrevWeek,
                            onPressed: () => _shift(-1),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Expanded(
                            child: Text(
                              '${short.format(_from!)} – ${short.format(_to!)}',
                              key: const Key('week-label'),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          IconButton(
                            key: const Key('week-next'),
                            tooltip: l10n.rosterNextWeek,
                            onPressed: () => _shift(1),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          spacing: 8,
                          children: [
                            ActionChip(
                              key: const Key('week-today'),
                              avatar: const Icon(Icons.today, size: 18),
                              label: Text(l10n.slotsToday),
                              onPressed: () => _goToWeek(_today),
                            ),
                            ActionChip(
                              key: const Key('week-interval'),
                              avatar: const Icon(Icons.date_range, size: 18),
                              label: Text(l10n.rosterPickInterval),
                              onPressed: () => _pickInterval(context),
                            ),
                            ActionChip(
                              key: const Key('week-calendar'),
                              avatar: const Icon(
                                Icons.calendar_month_outlined,
                                size: 18,
                              ),
                              label: Text(l10n.rosterPickDate),
                              onPressed: () async {
                                final d = await showDatePicker(
                                  context: context,
                                  initialDate: _from!,
                                  firstDate: DateTime(_today.year - 1),
                                  lastDate: DateTime(_today.year + 3),
                                );
                                if (d != null) _goToWeek(d);
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      // The actions wrap onto a second line: all of them stay in sight.
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            style: compactButton,
                            key: const Key('auto-fill'),
                            onPressed: _busy || days.isEmpty
                                ? null
                                : () => _autoFill(context, t, days),
                            icon: const Icon(Icons.auto_fix_high),
                            label: Text(l10n.rosterAuto),
                          ),
                          OutlinedButton.icon(
                            style: compactButton,
                            key: const Key('same-every-day'),
                            onPressed: days.isEmpty
                                ? null
                                : () => _sameEveryDay(days),
                            icon: const Icon(Icons.content_copy_outlined),
                            label: Text(l10n.slotsSameEveryDay),
                          ),
                          TextButton.icon(
                            key: const Key('clear-week'),
                            onPressed: days.isEmpty
                                ? null
                                : () => _clearWeek(days),
                            icon: const Icon(Icons.clear_all),
                            label: Text(l10n.rosterClear),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      key: const Key('status-legend'),
                      spacing: 12,
                      children: [
                        for (final (icon, text) in [
                          (Icons.check_circle, l10n.statusAccepted),
                          (Icons.send, l10n.statusSent),
                          (Icons.edit_note, l10n.statusSaved),
                        ])
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icon, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                text,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                      ],
                    ),
                    if (snap.connectionState == ConnectionState.waiting)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (snap.hasError)
                      Text(groupErrorMessage(l10n, snap.error!))
                    else if (days.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          l10n.rosterNoDays,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    for (final d in days)
                      Card(
                        key: ValueKey('day-${_key(d.day)}'),
                        margin: const EdgeInsets.only(top: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _DayBadge(
                                day: d.day,
                                today: _isToday(d.day),
                                todayKey: Key('today-${_key(d.day)}'),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      full.format(d.day),
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 0,
                                      children: [
                                        for (final id
                                            in _draft[_key(d.day)] ??
                                                <String>{})
                                          InputChip(
                                            key: Key(
                                              'person-${_key(d.day)}-${_names[id] ?? id}',
                                            ),
                                            avatar: _statusIcon(
                                              _status['${_key(d.day)}|$id'],
                                            ),
                                            label: Text(_names[id] ?? '…'),
                                            onDeleted: () => _set(d.day, {
                                              ...(_draft[_key(d.day)] ??
                                                      <String>{})
                                                  .where((x) => x != id),
                                            }),
                                          ),
                                      ],
                                    ),
                                    if ((_draft[_key(d.day)] ?? <String>{})
                                        .isEmpty)
                                      Text(
                                        l10n.rosterNobody,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: TextButton.icon(
                                        key: Key('add-people-${_key(d.day)}'),
                                        onPressed: () =>
                                            _addPeople(context, d.day, members),
                                        icon: const Icon(
                                          Icons.person_add_alt_1,
                                        ),
                                        label: Text(l10n.rosterAddPeople),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('roster-save'),
                      onPressed: _busy || _touched.isEmpty
                          ? null
                          : () => _save(context, t),
                      icon: const Icon(Icons.check),
                      label: Text(l10n.rosterConfirm),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The day of the month in a square, with its weekday; navy for today.
class _DayBadge extends StatelessWidget {
  const _DayBadge({
    required this.day,
    required this.today,
    required this.todayKey,
  });

  final DateTime day;
  final bool today;
  final Key todayKey;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final fg = today ? white : navy;
    return Container(
      key: today ? todayKey : null,
      width: 48,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: today ? navy : navySoft,
        borderRadius: BorderRadius.circular(Radii.m),
      ),
      child: Column(
        children: [
          Text(
            DateFormat.E(locale).format(day),
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '${day.day}',
            style: TextStyle(
              color: fg,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
