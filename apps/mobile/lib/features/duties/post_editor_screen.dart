import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import 'duties_api.dart';
import 'duties_models.dart';
import 'duties_screen.dart';
import 'routine.dart';
import 'routine_editor.dart';

enum _Who { everyone, members, tags }

/// Create or edit a post: name, place, routine, who may be put on it, and its shifts.
/// Shifts are added once the post exists (each is saved on its own).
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
  final _location = TextEditingController();
  final _description = TextEditingController();
  final _tags = TextEditingController();
  RoutineValue? _routine;
  _Who _who = _Who.everyone;
  final _members = <String>{};
  String? _nameError;
  bool _loaded = false;
  bool _saving = false;

  bool get _editing => widget.postId != null;

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    _description.dispose();
    _tags.dispose();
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
      _location.text = post.location ?? '';
      _description.text = post.description ?? '';
      _routine = RoutineValue(
        routine: Routine.isValid(post.rrule)
            ? Routine.parse(post.rrule)
            : Routine.daily,
        start: post.startsOn ?? duty.startDate ?? _today,
        end: post.endsOn,
        exDates: post.exDates,
      );
      if (post.restriction.memberIds.isNotEmpty) {
        _who = _Who.members;
        _members.addAll(post.restriction.memberIds);
      } else if (post.restriction.tags.isNotEmpty) {
        _who = _Who.tags;
        _tags.text = post.restriction.tags.join(', ');
      }
    } else {
      _routine = RoutineValue(
        routine: Routine.daily,
        start: duty.startDate != null && duty.startDate!.isAfter(_today)
            ? duty.startDate!
            : _today,
      );
    }
  }

  PostRestriction get _restriction => switch (_who) {
    _Who.everyone => const PostRestriction(),
    _Who.members => PostRestriction(memberIds: _members.toList()),
    _Who.tags => PostRestriction(
      tags: _tags.text
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList(),
    ),
  };

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = l10n.postNameRequired);
      return;
    }
    setState(() {
      _nameError = null;
      _saving = true;
    });
    final api = ref.read(dutiesApiProvider);
    final r = _routine!;
    final location = _location.text.trim().isEmpty
        ? null
        : _location.text.trim();
    final description = _description.text.trim().isEmpty
        ? null
        : _description.text.trim();
    try {
      if (_editing) {
        await api.updatePost(
          widget.postId!,
          name: _name.text.trim(),
          description: description,
          location: location,
          rrule: r.routine.toRrule(),
          startsOn: r.start,
          endsOn: r.end,
          exDates: r.exDates,
          restriction: _restriction,
        );
        ref.invalidate(dutyTreeProvider(widget.groupId));
        if (mounted) context.pop();
      } else {
        final id = await api.createPost(
          widget.dutyId,
          name: _name.text.trim(),
          description: description,
          location: location,
          rrule: r.routine.toRrule(),
          startsOn: r.start,
          endsOn: r.end,
          exDates: r.exDates,
          restriction: _restriction,
        );
        ref.invalidate(dutyTreeProvider(widget.groupId));
        if (mounted) {
          // Straight on to adding the shifts of the new post.
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.postCreatedAddShifts)));
          context.pushReplacement(
            '/groups/${widget.groupId}/duties/${widget.dutyId}/posts/$id',
          );
        }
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
        final members = ref.watch(groupMembersProvider(widget.groupId));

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
              TextField(
                controller: _location,
                decoration: InputDecoration(labelText: l10n.postLocation),
              ),
              TextField(
                controller: _description,
                maxLines: 2,
                decoration: InputDecoration(labelText: l10n.dutyDescription),
              ),
              const SizedBox(height: 16),
              RoutineEditor(
                value: _routine!,
                today: _today,
                onChanged: (v) => setState(() => _routine = v),
              ),
              const SizedBox(height: 16),
              Text(l10n.postWho, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              SegmentedButton<_Who>(
                segments: [
                  ButtonSegment(
                    value: _Who.everyone,
                    label: Text(l10n.postWhoEveryone),
                  ),
                  ButtonSegment(
                    value: _Who.members,
                    label: Text(l10n.postWhoMembers),
                  ),
                  ButtonSegment(
                    value: _Who.tags,
                    label: Text(l10n.postWhoTags),
                  ),
                ],
                selected: {_who},
                onSelectionChanged: (s) => setState(() => _who = s.first),
              ),
              if (_who == _Who.members)
                members.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Text(groupErrorMessage(l10n, e)),
                  data: (list) => Column(
                    children: [
                      for (final m in list)
                        CheckboxListTile(
                          key: Key('who-${m.displayName}'),
                          dense: true,
                          title: Text(m.displayName),
                          value: _members.contains(m.userId),
                          onChanged: (on) => setState(() {
                            if (on == true) {
                              _members.add(m.userId);
                            } else {
                              _members.remove(m.userId);
                            }
                          }),
                        ),
                    ],
                  ),
                ),
              if (_who == _Who.tags)
                TextField(
                  key: const Key('who-tags'),
                  controller: _tags,
                  decoration: InputDecoration(
                    labelText: l10n.postWhoTagsHint,
                    helperText: l10n.postWhoTagsHelp,
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('post-save'),
                onPressed: _saving ? null : _save,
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
                    key: const Key('shift-start'),
                    onPressed: () => _pickTime(true),
                    child: Text('${l10n.shiftStart} $_start'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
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
                Text(l10n.shiftManpower),
                const Spacer(),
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
