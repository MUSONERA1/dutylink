import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'duties_api.dart';
import 'duties_models.dart';
import 'duties_screen.dart';
import 'routine.dart';
import 'routine_editor.dart';

/// One shift being set up while a new post is created.
class _ShiftDraft {
  _ShiftDraft({this.start = '08:00', this.end = '16:00'});

  String start;
  String end;
  int people = 1;
}

/// Starting hours offered for the first shifts; later ones start as 08:00-16:00.
const _defaultShifts = [
  ('06:00', '14:00'),
  ('14:00', '22:00'),
  ('22:00', '06:00'),
];

/// Create a post (name, number of shifts, hours and people per shift) or edit one.
/// Creating can also make several more posts with the same shifts, to be renamed and
/// adjusted one by one afterwards.
class PostEditorScreen extends ConsumerStatefulWidget {
  const PostEditorScreen({
    super.key,
    required this.groupId,
    required this.dutyId,
    this.postId,
    this.today,
  });

  final String groupId;
  final String dutyId;

  /// Null when creating a new post.
  final String? postId;

  /// Fixed "today" for tests.
  final DateTime? today;

  @override
  ConsumerState<PostEditorScreen> createState() => _PostEditorScreenState();
}

class _PostEditorScreenState extends ConsumerState<PostEditorScreen> {
  final _name = TextEditingController();
  final _drafts = <_ShiftDraft>[_ShiftDraft(start: '06:00', end: '14:00')];
  int _extraPosts = 0;
  String? _nameError;
  bool _loaded = false;
  bool _saving = false;

  /// On which days the post runs (every day unless chosen otherwise), from when, until when, and
  /// the days it is skipped.
  late RoutineValue _days;

  bool get _editing => widget.postId != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  DateTime get _today {
    final t = widget.today ?? DateTime.now();
    return DateTime.utc(t.year, t.month, t.day);
  }

  void _load(DutyView duty, PostView? post) {
    if (_loaded) return;
    _loaded = true;
    if (post != null) {
      _name.text = post.name;
      _days = RoutineValue(
        routine: Routine.parse(post.rrule),
        start: post.startsOn ?? _today,
        end: post.endsOn,
        exDates: post.exDates,
      );
    } else {
      _days = RoutineValue(
        routine: Routine.daily,
        start: duty.startDate != null && duty.startDate!.isAfter(_today)
            ? duty.startDate!
            : _today,
      );
    }
  }

  void _setShiftCount(int n) {
    setState(() {
      while (_drafts.length < n) {
        final i = _drafts.length;
        final d = i < _defaultShifts.length ? _defaultShifts[i] : null;
        _drafts.add(
          _ShiftDraft(start: d?.$1 ?? '08:00', end: d?.$2 ?? '16:00'),
        );
      }
      while (_drafts.length > n) {
        _drafts.removeLast();
      }
    });
  }

  Future<void> _pickTime(_ShiftDraft d, bool start) async {
    final cur = (start ? d.start : d.end).split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(cur[0]),
        minute: int.parse(cur[1]),
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return;
    setState(() => start ? d.start = _hhmm(t) : d.end = _hhmm(t));
  }

  Future<void> _save(DutyView duty, PostView? post) async {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = l10n.postNameRequired);
      return;
    }
    if (!_editing && _drafts.any((d) => d.start == d.end)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.shiftTimesEqual)));
      return;
    }
    setState(() {
      _nameError = null;
      _saving = true;
    });
    final api = ref.read(dutiesApiProvider);
    try {
      if (post != null) {
        await api.updatePost(
          post.id,
          name: name,
          description: post.description,
          location: post.location,
          rrule: _days.routine.toRrule(),
          startsOn: _days.start,
          endsOn: _days.end,
          exDates: _days.exDates,
          restriction: post.restriction,
        );
        ref.invalidate(dutyTreeProvider(widget.groupId));
        if (mounted) context.pop();
        return;
      }
      // The first post uses the typed name; the others are numbered (Gate 2, Gate 3...).
      for (var i = 0; i <= _extraPosts; i++) {
        final id = await api.createPost(
          widget.dutyId,
          name: i == 0 ? name : '$name ${i + 1}',
          rrule: _days.routine.toRrule(),
          startsOn: _days.start,
          endsOn: _days.end,
          exDates: _days.exDates,
          restriction: const PostRestriction(),
        );
        for (var s = 0; s < _drafts.length; s++) {
          final d = _drafts[s];
          await api.createShift(
            id,
            name: '${l10n.shiftWord} ${s + 1}',
            start: d.start,
            end: d.end,
            manpower: d.people,
          );
        }
      }
      ref.invalidate(dutyTreeProvider(widget.groupId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.postsCreated(_extraPosts + 1))),
        );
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
    final tree = ref.watch(dutyTreeProvider(widget.groupId));

    return tree.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(groupErrorMessage(l10n, e))),
      ),
      data: (duties) {
        final duty = duties.where((d) => d.id == widget.dutyId).firstOrNull;
        final post = duty?.posts
            .where((p) => p.id == widget.postId)
            .firstOrNull;
        if (duty == null || (_editing && post == null)) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(l10n.errorNotFound)),
          );
        }
        _load(duty, post);

        return Scaffold(
          appBar: AppBar(title: Text(_editing ? l10n.postEdit : l10n.postNew)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                key: const Key('post-name'),
                controller: _name,
                maxLength: 60,
                decoration: InputDecoration(
                  labelText: l10n.postName,
                  errorText: _nameError,
                ),
              ),
              // Which days: every day unless chosen otherwise (weekdays, some days, every other
              // week...). A schedule only makes places on the days its posts run.
              Card(
                margin: const EdgeInsets.only(top: 4),
                child: ExpansionTile(
                  key: const Key('post-days'),
                  leading: const Icon(Icons.event_repeat, color: navy),
                  title: Text(l10n.postDays),
                  subtitle: Text(
                    routineSummary(context, _days.routine),
                    key: const Key('post-days-summary'),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: [
                    RoutineEditor(
                      value: _days,
                      today: _today,
                      onChanged: (v) => setState(() => _days = v),
                    ),
                  ],
                ),
              ),
              if (!_editing) ...[
                const SizedBox(height: 8),
                _Stepper(
                  label: l10n.postShiftCount,
                  value: _drafts.length,
                  min: 1,
                  max: 6,
                  keyPrefix: 'shift-count',
                  onChanged: _setShiftCount,
                ),
                for (var i = 0; i < _drafts.length; i++)
                  Card(
                    key: Key('draft-$i'),
                    margin: const EdgeInsets.only(top: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${l10n.shiftWord} ${i + 1}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: compactButton,
                                  key: Key('draft-$i-start'),
                                  onPressed: () => _pickTime(_drafts[i], true),
                                  child: Text(
                                    '${l10n.shiftStart} ${_drafts[i].start}',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  style: compactButton,
                                  key: Key('draft-$i-end'),
                                  onPressed: () => _pickTime(_drafts[i], false),
                                  child: Text(
                                    '${l10n.shiftEnd} ${_drafts[i].end}',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          _Stepper(
                            label: l10n.shiftManpower,
                            value: _drafts[i].people,
                            min: 1,
                            max: 500,
                            keyPrefix: 'draft-$i-people',
                            onChanged: (v) =>
                                setState(() => _drafts[i].people = v),
                          ),
                        ],
                      ),
                    ),
                  ),
                const Divider(height: 32),
                _Stepper(
                  label: l10n.postExtraCount,
                  value: _extraPosts,
                  min: 0,
                  max: 50,
                  keyPrefix: 'extra-posts',
                  onChanged: (v) => setState(() => _extraPosts = v),
                ),
                Text(
                  l10n.postExtraHelp,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('post-save'),
                onPressed: _saving ? null : () => _save(duty, post),
                child: Text(l10n.save),
              ),
              if (_editing && post != null) ...[
                const Divider(height: 40),
                _ShiftsSection(
                  groupId: widget.groupId,
                  post: post,
                  color: colorFromHex(duty.color),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// A label with minus and plus buttons around a number.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.keyPrefix,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final String keyPrefix;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          key: Key('$keyPrefix-minus'),
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Text(
          '$value',
          key: Key(keyPrefix),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        IconButton(
          key: Key('$keyPrefix-plus'),
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

class _ShiftsSection extends ConsumerWidget {
  const _ShiftsSection({
    required this.groupId,
    required this.post,
    required this.color,
  });

  final String groupId;
  final PostView post;
  final Color color;

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    ShiftView shift,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.shiftDeleteTitle(shift.name),
      body: l10n.shiftDeleteBody,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(dutiesApiProvider).deleteShift(shift.id);
      ref.invalidate(dutyTreeProvider(groupId));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.shiftsTitle, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (post.shifts.isEmpty) Text(l10n.shiftsNone),
        for (final s in post.shifts)
          ListTile(
            key: Key('shift-${s.name}'),
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.schedule, color: color),
            title: Text(s.name),
            subtitle: Text(
              '${shiftTimes(l10n, s)} · ${l10n.shiftPeople(s.manpower)}',
            ),
            onTap: () => showShiftDialog(
              context,
              ref,
              groupId: groupId,
              postId: post.id,
              existing: s,
            ),
            trailing: IconButton(
              tooltip: l10n.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, ref, s),
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: compactButton,
          key: const Key('add-shift'),
          onPressed: () =>
              showShiftDialog(context, ref, groupId: groupId, postId: post.id),
          icon: const Icon(Icons.add),
          label: Text(l10n.shiftNew),
        ),
      ],
    );
  }
}

Future<void> showShiftDialog(
  BuildContext context,
  WidgetRef ref, {
  required String groupId,
  required String postId,
  ShiftView? existing,
}) => showDialog<void>(
  context: context,
  builder: (_) =>
      _ShiftDialog(groupId: groupId, postId: postId, existing: existing),
);

int _minutes(String hhmm) {
  final p = hhmm.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

String _hhmm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class _ShiftDialog extends ConsumerStatefulWidget {
  const _ShiftDialog({
    required this.groupId,
    required this.postId,
    this.existing,
  });

  final String groupId;
  final String postId;
  final ShiftView? existing;

  @override
  ConsumerState<_ShiftDialog> createState() => _ShiftDialogState();
}

class _ShiftDialogState extends ConsumerState<_ShiftDialog> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late String _start = widget.existing?.startTime ?? '08:00';
  late String _end = widget.existing?.endTime ?? '16:00';
  late int _manpower = widget.existing?.manpower ?? 1;
  String? _nameError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool start) async {
    final cur = (start ? _start : _end).split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(cur[0]),
        minute: int.parse(cur[1]),
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return;
    setState(() => start ? _start = _hhmm(t) : _end = _hhmm(t));
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = l10n.shiftNameRequired);
      return;
    }
    if (_start == _end) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.shiftTimesEqual)));
      return;
    }
    setState(() {
      _nameError = null;
      _saving = true;
    });
    final api = ref.read(dutiesApiProvider);
    try {
      if (widget.existing == null) {
        await api.createShift(
          widget.postId,
          name: _name.text.trim(),
          start: _start,
          end: _end,
          manpower: _manpower,
        );
      } else {
        await api.updateShift(
          widget.existing!.id,
          name: _name.text.trim(),
          start: _start,
          end: _end,
          manpower: _manpower,
          rruleOverride: widget.existing!.rruleOverride,
        );
      }
      ref.invalidate(dutyTreeProvider(widget.groupId));
      if (mounted) Navigator.of(context).pop();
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
    final crosses = _minutes(_end) < _minutes(_start);
    return AlertDialog(
      scrollable: true,
      title: Text(widget.existing == null ? l10n.shiftNew : l10n.shiftEdit),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('shift-name'),
              controller: _name,
              maxLength: 60,
              decoration: InputDecoration(
                labelText: l10n.shiftName,
                errorText: _nameError,
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: compactButton,
                    key: const Key('shift-start'),
                    onPressed: () => _pickTime(true),
                    child: Text('${l10n.shiftStart} $_start'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    style: compactButton,
                    key: const Key('shift-end'),
                    onPressed: () => _pickTime(false),
                    child: Text('${l10n.shiftEnd} $_end'),
                  ),
                ),
              ],
            ),
            if (crosses)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.shiftEndsNextDay,
                  key: const Key('shift-next-day'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text(l10n.shiftManpower)),
                IconButton(
                  key: const Key('manpower-minus'),
                  onPressed: _manpower > 1
                      ? () => setState(() => _manpower--)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$_manpower',
                  key: const Key('manpower'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  key: const Key('manpower-plus'),
                  onPressed: _manpower < 500
                      ? () => setState(() => _manpower++)
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('shift-save'),
          onPressed: _saving ? null : _save,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
