import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../duties/routine.dart';
import '../duties/routine_editor.dart';
import '../groups/group_widgets.dart';
import 'communities_api.dart';
import 'communities_models.dart';
import 'community_nav.dart';
import 'library_api.dart';

/// The groups of a community as a list of check boxes: who should get a duty or a task.
class GroupChooser extends ConsumerWidget {
  const GroupChooser({
    super.key,
    required this.communityId,
    required this.chosen,
    required this.onChanged,
    this.disabled = const {},
  });

  final String communityId;
  final Set<String> chosen;
  final ValueChanged<Set<String>> onChanged;

  /// Groups that already have it: shown ticked and locked.
  final Set<String> disabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = ref.watch(communityGroupsProvider(communityId));
    return groups.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Text(groupErrorMessage(l10n, e)),
      data: (list) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (list.length > 1 && disabled.isEmpty)
            TextButton(
              key: const Key('choose-all-groups'),
              onPressed: () => onChanged({for (final g in list) g.id}),
              child: Text(l10n.libraryAllGroups),
            ),
          for (final CommunityGroupView g in list)
            CheckboxListTile(
              key: Key('group-${g.name}'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              secondary: GroupAvatar(
                name: g.name,
                photoPath: g.photoPath,
                radius: 18,
              ),
              title: Text(g.name),
              subtitle: Text(g.adminName),
              value: disabled.contains(g.id) || chosen.contains(g.id),
              onChanged: disabled.contains(g.id)
                  ? null
                  : (on) => onChanged({
                      ...chosen.where((x) => x != g.id),
                      if (on == true) g.id,
                    }),
            ),
        ],
      ),
    );
  }
}

/// What the super admin made for the groups, and the buttons to make more.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({
    super.key,
    required this.communityId,
    this.dutiesOnly = false,
  });

  final String communityId;

  /// The Duty page: only the duties, each opening to its posts and the groups that have it.
  final bool dutiesOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final items = ref.watch(libraryItemsProvider(communityId));
    final community = ref.watch(communityProvider(communityId)).valueOrNull;
    final admin = community?.isAdmin ?? false;
    final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());

    return CommunityScaffold(
      communityId: communityId,
      current: CommunityTab.library,
      title: dutiesOnly ? l10n.libraryDutiesTitle : l10n.libraryTitle,
      floatingActionButton: admin
          ? FloatingActionButton.extended(
              heroTag: null,
              key: const Key('library-new'),
              icon: const Icon(Icons.add),
              label: Text(
                dutiesOnly ? l10n.libraryNewDutyFab : l10n.libraryNew,
              ),
              onPressed: () async {
                if (dutiesOnly) {
                  await context.push(
                    '/communities/$communityId/library/new-duty',
                  );
                  ref.invalidate(libraryItemsProvider(communityId));
                  return;
                }
                final choice = await showModalBottomSheet<String>(
                  context: context,
                  builder: (ctx) => SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          key: const Key('new-duty'),
                          leading: const Icon(Icons.assignment_outlined),
                          title: Text(l10n.libraryNewDuty),
                          subtitle: Text(l10n.libraryNewDutyHelp),
                          onTap: () => Navigator.pop(ctx, 'duty'),
                        ),
                        ListTile(
                          key: const Key('new-task'),
                          leading: const Icon(Icons.task_alt),
                          title: Text(l10n.libraryNewTask),
                          subtitle: Text(l10n.libraryNewTaskHelp),
                          onTap: () => Navigator.pop(ctx, 'task'),
                        ),
                      ],
                    ),
                  ),
                );
                if (choice == null || !context.mounted) return;
                await context.push(
                  '/communities/$communityId/library/new-$choice',
                );
                ref.invalidate(libraryItemsProvider(communityId));
              },
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(libraryItemsProvider(communityId));
          await ref.read(libraryItemsProvider(communityId).future);
        },
        child: items.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(groupErrorMessage(l10n, e))),
              ),
            ],
          ),
          data: (all) =>
              (dutiesOnly ? all.where((i) => i.isDuty).toList() : all).isEmpty
              ? ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        admin ? l10n.libraryEmptyAdmin : l10n.libraryEmpty,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [
                    for (final i
                        in (dutiesOnly
                            ? all.where((i) => i.isDuty).toList()
                            : all))
                      Card(
                        key: ValueKey('library-${i.id}'),
                        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: admin
                              ? () async {
                                  await context.push(
                                    '/communities/$communityId/library/edit',
                                    extra: i,
                                  );
                                  ref.invalidate(
                                    libraryItemsProvider(communityId),
                                  );
                                }
                              : null,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      i.isDuty
                                          ? Icons.assignment_outlined
                                          : Icons.task_alt,
                                      color: navy,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        i.title,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleMedium,
                                      ),
                                    ),
                                    Text(fmt.format(i.createdAt.toLocal())),
                                  ],
                                ),
                                if (i.isDuty)
                                  Text(l10n.libraryPosts(i.postCount)),
                                const SizedBox(height: 8),
                                Text(
                                  i.groups.isEmpty
                                      ? l10n.libraryNoGroups
                                      : l10n.libraryGivenTo,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.labelMedium,
                                ),
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    for (final g in i.groups)
                                      Chip(
                                        label: Text(g.name),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                  ],
                                ),
                                if (admin)
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      key: Key('give-more-${i.id}'),
                                      icon: const Icon(Icons.send_outlined),
                                      label: Text(l10n.libraryGiveMore),
                                      onPressed: () =>
                                          _giveMore(context, ref, i),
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

  Future<void> _giveMore(
    BuildContext context,
    WidgetRef ref,
    LibraryItem item,
  ) async {
    final l10n = AppLocalizations.of(context);
    final chosen = <String>{};
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(l10n.libraryGiveTitle(item.title)),
          content: SingleChildScrollView(
            child: GroupChooser(
              communityId: communityId,
              chosen: chosen,
              disabled: {for (final g in item.groups) g.id},
              onChanged: (v) => setState(() {
                chosen
                  ..clear()
                  ..addAll(v);
              }),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('give-confirm'),
              onPressed: chosen.isEmpty ? null : () => Navigator.pop(ctx, true),
              child: Text(l10n.librarySend),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(libraryApiProvider).publish(item.id, chosen.toList());
      ref.invalidate(libraryItemsProvider(communityId));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

const _colors = [
  '#1B3168',
  '#2E7D32',
  '#B45309',
  '#B42318',
  '#6A1B9A',
  '#00838F',
];

Color _hex(String h) => Color(int.parse('FF${h.substring(1)}', radix: 16));

/// A duty made once for the community: its name, colour, posts with their shifts, and the groups
/// that should get a copy.
class LibraryDutyEditor extends ConsumerStatefulWidget {
  const LibraryDutyEditor({super.key, required this.communityId, this.item});

  final String communityId;

  /// Set when the super admin opens a duty already made: it is edited and saved.
  final LibraryItem? item;

  @override
  ConsumerState<LibraryDutyEditor> createState() => _LibraryDutyEditorState();
}

class _LibraryDutyEditorState extends ConsumerState<LibraryDutyEditor> {
  final _name = TextEditingController();
  String _color = _colors.first;
  final _posts = <PostTemplate>[PostTemplate(name: '')];
  final _postNames = <TextEditingController>[TextEditingController()];
  final _chosen = <String>{};
  String? _error;
  bool _saving = false;
  late List<({String id, String name})> _given = [...?widget.item?.groups];

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item == null) return;
    _name.text = item.title;
    _color = item.color;
    _posts
      ..clear()
      ..addAll(item.posts);
    _postNames
      ..clear()
      ..addAll(_posts.map((p) => TextEditingController(text: p.name)));
  }

  @override
  void dispose() {
    _name.dispose();
    for (final c in _postNames) {
      c.dispose();
    }
    super.dispose();
  }

  void _addPost() => setState(() {
    _posts.add(PostTemplate(name: ''));
    _postNames.add(TextEditingController());
  });

  Future<String?> _time(String current) async {
    final p = current.split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1])),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return null;
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _takeBack(({String id, String name}) g) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.libraryRemoveTitle(g.name),
      body: l10n.libraryRemoveBody,
      confirmLabel: l10n.libraryRemove,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(libraryApiProvider).removeDutyGroup(widget.item!.id, g.id);
      ref.invalidate(libraryItemsProvider(widget.communityId));
      if (mounted) {
        setState(() => _given = _given.where((x) => x.id != g.id).toList());
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    for (var i = 0; i < _posts.length; i++) {
      _posts[i].name = _postNames[i].text.trim();
    }
    if (_name.text.trim().isEmpty) {
      setState(() => _error = l10n.dutyNameRequired);
      return;
    }
    if (_posts.any((p) => p.name.isEmpty)) {
      setState(() => _error = l10n.postNameRequired);
      return;
    }
    if (_posts.any((p) => p.shifts.any((s) => s.start == s.end))) {
      setState(() => _error = l10n.shiftTimesEqual);
      return;
    }
    final item = widget.item;
    if (item == null && _chosen.isEmpty) {
      setState(() => _error = l10n.libraryChooseGroups);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      if (item != null) {
        final api = ref.read(libraryApiProvider);
        await api.updateDuty(
          item.id,
          title: _name.text.trim(),
          color: _color,
          posts: _posts,
        );
        if (_chosen.isNotEmpty) await api.publish(item.id, _chosen.toList());
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.librarySaved)));
          context.pop();
        }
        return;
      }
      await ref
          .read(libraryApiProvider)
          .createDuty(
            widget.communityId,
            title: _name.text.trim(),
            color: _color,
            posts: _posts,
            groupIds: _chosen.toList(),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.librarySent(_chosen.length))),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.item == null ? l10n.libraryNewDuty : l10n.libraryEditTitle,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('duty-name'),
            controller: _name,
            maxLength: 60,
            decoration: InputDecoration(labelText: l10n.dutyName),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final c in _colors)
                InkWell(
                  key: Key('color-$c'),
                  onTap: () => setState(() => _color = c),
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: _hex(c),
                    child: _color == c
                        ? const Icon(Icons.check, color: white, size: 18)
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < _posts.length; i++)
            Card(
              key: Key('post-card-$i'),
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: Key('post-name-$i'),
                            controller: _postNames[i],
                            maxLength: 60,
                            decoration: InputDecoration(
                              labelText: l10n.postName,
                            ),
                          ),
                        ),
                        if (_posts.length > 1)
                          IconButton(
                            tooltip: l10n.delete,
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => setState(() {
                              _posts.removeAt(i);
                              _postNames.removeAt(i).dispose();
                            }),
                          ),
                      ],
                    ),
                    for (var s = 0; s < _posts[i].shifts.length; s++)
                      _ShiftRow(
                        key: Key('shift-$i-$s'),
                        shift: _posts[i].shifts[s],
                        onPick: _time,
                        onChanged: () => setState(() {}),
                        onRemove: _posts[i].shifts.length > 1
                            ? () => setState(() => _posts[i].shifts.removeAt(s))
                            : null,
                      ),
                    TextButton.icon(
                      key: Key('add-shift-$i'),
                      icon: const Icon(Icons.add),
                      label: Text(l10n.shiftNew),
                      onPressed: () => setState(
                        () => _posts[i].shifts.add(
                          ShiftTemplate(
                            name:
                                '${l10n.shiftWord} ${_posts[i].shifts.length + 1}',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          OutlinedButton.icon(
            key: const Key('add-post'),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: Text(l10n.postNew),
            onPressed: _addPost,
          ),
          const Divider(height: 32),
          if (widget.item != null) ...[
            Text(
              l10n.libraryGroupsWithDuty,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (_given.isEmpty) Text(l10n.libraryNoGroups),
            for (final g in _given)
              ListTile(
                key: ValueKey('given-${g.name}'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.groups_outlined),
                title: Text(g.name),
                trailing: IconButton(
                  key: Key('remove-group-${g.name}'),
                  tooltip: l10n.libraryRemove,
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => _takeBack(g),
                ),
              ),
            const SizedBox(height: 12),
          ],
          Text(
            widget.item == null ? l10n.libraryGiveTo : l10n.libraryGiveOthers,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          GroupChooser(
            communityId: widget.communityId,
            chosen: _chosen,
            disabled: {for (final g in _given) g.id},
            onChanged: (v) => setState(() {
              _chosen
                ..clear()
                ..addAll(v);
            }),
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
            key: const Key('library-save'),
            onPressed: _saving ? null : _save,
            icon: Icon(
              widget.item == null ? Icons.send_outlined : Icons.save_outlined,
            ),
            label: Text(
              widget.item == null ? l10n.librarySend : l10n.librarySave,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShiftRow extends StatelessWidget {
  const _ShiftRow({
    super.key,
    required this.shift,
    required this.onPick,
    required this.onChanged,
    this.onRemove,
  });

  final ShiftTemplate shift;
  final Future<String?> Function(String current) onPick;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  shift.name,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (onRemove != null)
                IconButton(
                  tooltip: l10n.delete,
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: onRemove,
                ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  onPressed: () async {
                    final v = await onPick(shift.start);
                    if (v != null) {
                      shift.start = v;
                      onChanged();
                    }
                  },
                  child: Text('${l10n.shiftStart} ${shift.start}'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  onPressed: () async {
                    final v = await onPick(shift.end);
                    if (v != null) {
                      shift.end = v;
                      onChanged();
                    }
                  },
                  child: Text('${l10n.shiftEnd} ${shift.end}'),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(child: Text(l10n.shiftManpower)),
              IconButton(
                onPressed: shift.manpower > 1
                    ? () {
                        shift.manpower--;
                        onChanged();
                      }
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text('${shift.manpower}'),
              IconButton(
                onPressed: shift.manpower < 500
                    ? () {
                        shift.manpower++;
                        onChanged();
                      }
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A task made once for the community (what and when); each group admin chooses the people.
class LibraryTaskEditor extends ConsumerStatefulWidget {
  const LibraryTaskEditor({
    super.key,
    required this.communityId,
    this.today,
    this.item,
  });

  final String communityId;

  /// Set when the super admin opens a task already made: it is edited and saved.
  final LibraryItem? item;
  final DateTime? today;

  @override
  ConsumerState<LibraryTaskEditor> createState() => _LibraryTaskEditorState();
}

class _LibraryTaskEditorState extends ConsumerState<LibraryTaskEditor> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  String _timing = 'ONCE';
  late DateTime _start = _today();
  DateTime? _end;
  late RoutineValue _routine = RoutineValue(
    routine: Routine.daily,
    start: _today(),
  );
  final _chosen = <String>{};
  String? _error;
  bool _saving = false;

  DateTime _today() {
    final t = widget.today ?? DateTime.now();
    return DateTime.utc(t.year, t.month, t.day);
  }

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item == null) return;
    final t = item.template;
    _title.text = item.title;
    _description.text = (t['description'] as String?) ?? '';
    _timing = (t['timing'] as String?) ?? 'ONCE';
    final start = t['start'] == null
        ? _today()
        : parseDay(t['start'] as String);
    final end = t['end'] == null ? null : parseDay(t['end'] as String);
    if (_timing == 'ROUTINE' && t['rrule'] != null) {
      _routine = RoutineValue(
        routine: Routine.parse(t['rrule'] as String),
        start: start,
        end: end,
      );
    } else {
      _start = start;
      _end = end;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime initial, DateTime first) async {
    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: first.add(const Duration(days: 730)),
    );
    return d == null ? null : DateTime.utc(d.year, d.month, d.day);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_title.text.trim().isEmpty) {
      setState(() => _error = l10n.taskTitleRequired);
      return;
    }
    final item = widget.item;
    if (item == null && _chosen.isEmpty) {
      setState(() => _error = l10n.libraryChooseGroups);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      final routine = _timing == 'ROUTINE';
      if (item != null) {
        final api = ref.read(libraryApiProvider);
        await api.updateTask(
          item.id,
          title: _title.text.trim(),
          description: _description.text.trim().isEmpty
              ? null
              : _description.text.trim(),
          timing: _timing,
          start: routine ? _routine.start : _start,
          end: routine ? _routine.end : _end,
          routine: routine ? _routine.routine : null,
        );
        if (_chosen.isNotEmpty) await api.publish(item.id, _chosen.toList());
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.librarySaved)));
          context.pop();
        }
        return;
      }
      await ref
          .read(libraryApiProvider)
          .createTask(
            widget.communityId,
            title: _title.text.trim(),
            description: _description.text.trim().isEmpty
                ? null
                : _description.text.trim(),
            timing: _timing,
            start: routine ? _routine.start : _start,
            end: routine ? _routine.end : _end,
            routine: routine ? _routine.routine : null,
            groupIds: _chosen.toList(),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.librarySent(_chosen.length))),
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
    final fmt = DateFormat.yMMMEd(Localizations.localeOf(context).toString());
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.item == null ? l10n.libraryNewTask : l10n.libraryEditTitle,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('task-title'),
            controller: _title,
            maxLength: 80,
            decoration: InputDecoration(labelText: l10n.taskTitle),
          ),
          TextField(
            controller: _description,
            maxLines: 2,
            decoration: InputDecoration(labelText: l10n.dutyDescription),
          ),
          const SizedBox(height: 12),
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
          if (_timing == 'ONCE') ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: Text(l10n.taskStartsOn),
              subtitle: Text(fmt.format(_start)),
              onTap: () async {
                final d = await _pick(_start, _today());
                if (d != null) {
                  setState(() {
                    _start = d;
                    if (_end != null && _end!.isBefore(d)) _end = d;
                  });
                }
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_available),
              title: Text(l10n.taskEndsOn),
              subtitle: Text(
                _end == null ? l10n.taskSameDay : fmt.format(_end!),
              ),
              onTap: () async {
                final d = await _pick(_end ?? _start, _start);
                if (d != null) setState(() => _end = d);
              },
            ),
          ] else
            RoutineEditor(
              value: _routine,
              today: _today(),
              showSkipDates: false,
              onChanged: (v) => setState(() => _routine = v),
            ),
          const Divider(height: 32),
          Text(
            l10n.libraryGiveTo,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            l10n.libraryTaskPeopleNote,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          GroupChooser(
            communityId: widget.communityId,
            chosen: _chosen,
            disabled: {for (final g in widget.item?.groups ?? []) g.id},
            onChanged: (v) => setState(() {
              _chosen
                ..clear()
                ..addAll(v);
            }),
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
            key: const Key('library-save'),
            onPressed: _saving ? null : _save,
            icon: Icon(
              widget.item == null ? Icons.send_outlined : Icons.save_outlined,
            ),
            label: Text(
              widget.item == null ? l10n.librarySend : l10n.librarySave,
            ),
          ),
        ],
      ),
    );
  }
}
