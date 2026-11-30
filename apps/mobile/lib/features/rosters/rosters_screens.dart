import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/groups_models.dart';
import '../groups/permissions.dart';
import '../profile/avatar_view.dart';
import 'rosters_api.dart';

String _dayName(BuildContext context, int dow, {bool short = false}) =>
    DateFormat(
      short ? 'EEE' : 'EEEE',
      Localizations.localeOf(context).toString(),
    ).format(DateTime.utc(2024, 1, dow)); // 1 Jan 2024 was a Monday

/// The weekly tables of a group. Everybody sees them; the people allowed make and fill them.
class RostersScreen extends ConsumerWidget {
  const RostersScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(rostersProvider(groupId));
    final perms = ref.watch(permissionsProvider(groupId)).valueOrNull;
    final canMake = perms?.can(GroupPermission.manageTables) ?? false;
    final isAdmin =
        ref
            .watch(myGroupsProvider)
            .valueOrNull
            ?.where((g) => g.id == groupId)
            .firstOrNull
            ?.isAdmin ??
        false;
    final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.weekTablesTitle),
        actions: [
          if (isAdmin)
            TextButton.icon(
              key: const Key('table-makers'),
              onPressed: () => context.push('/groups/$groupId/tables/makers'),
              icon: const Icon(Icons.manage_accounts_outlined, color: white),
              label: Text(
                l10n.weekTablesWhoCanMake,
                style: const TextStyle(color: white),
              ),
            ),
        ],
      ),
      floatingActionButton: canMake
          ? FloatingActionButton.extended(
              heroTag: null,
              key: const Key('roster-new'),
              onPressed: () async {
                await context.push('/groups/$groupId/tables/new');
                ref.invalidate(rostersProvider(groupId));
              },
              icon: const Icon(Icons.table_chart_outlined),
              label: Text(l10n.weekTableNew),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(rostersProvider(groupId));
          await ref.read(rostersProvider(groupId).future);
        },
        child: list.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(groupErrorMessage(l10n, e)),
              ),
            ],
          ),
          data: (rosters) => rosters.isEmpty
              ? ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        canMake
                            ? l10n.weekTablesEmptyMaker
                            : l10n.weekTablesEmpty,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [
                    for (final r in rosters)
                      Card(
                        key: ValueKey('roster-${r.name}'),
                        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: ListTile(
                          leading: const Icon(
                            Icons.table_chart_outlined,
                            color: navy,
                          ),
                          title: Text(r.name),
                          subtitle: Text(
                            [
                              r.days
                                  .map((d) => _dayName(context, d, short: true))
                                  .join(', '),
                              r.columns.map((c) => c.name).join(', '),
                              if (r.lastSharedWeek != null)
                                l10n.weekTableLastShared(
                                  fmt.format(r.lastSharedWeek!),
                                ),
                            ].join(' · '),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () =>
                              context.push('/groups/$groupId/tables/${r.id}'),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Making or changing a table: its name, the days of the week (rows), the columns with how many
/// people each, and who may be placed.
class RosterEditor extends ConsumerStatefulWidget {
  const RosterEditor({super.key, required this.groupId, this.existing});

  final String groupId;
  final Roster? existing;

  @override
  ConsumerState<RosterEditor> createState() => _RosterEditorState();
}

class _RosterEditorState extends ConsumerState<RosterEditor> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _days = <int>{...?widget.existing?.days};
  late final _columns = <RosterColumn>[
    for (final c in widget.existing?.columns ?? const <RosterColumn>[])
      RosterColumn(name: c.name, people: c.people),
  ];
  late final _columnNames = <TextEditingController>[
    for (final c in _columns) TextEditingController(text: c.name),
  ];
  late bool _everyone = widget.existing?.pool.isEmpty ?? true;
  late final _pool = <String>{...?widget.existing?.pool};
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (_columns.isEmpty) _addColumn();
    if (_days.isEmpty) _days.addAll(const [1, 2, 3, 4, 5]);
  }

  @override
  void dispose() {
    _name.dispose();
    for (final c in _columnNames) {
      c.dispose();
    }
    super.dispose();
  }

  void _addColumn() {
    _columns.add(RosterColumn(name: ''));
    _columnNames.add(TextEditingController());
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    for (var i = 0; i < _columns.length; i++) {
      _columns[i].name = _columnNames[i].text.trim();
    }
    final error = _name.text.trim().isEmpty
        ? l10n.weekTableNameRequired
        : _days.isEmpty
        ? l10n.weekTableDaysRequired
        : _columns.any((c) => c.name.isEmpty)
        ? l10n.weekTableColumnNameRequired
        : (!_everyone && _pool.isEmpty)
        ? l10n.weekTablePoolRequired
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final api = ref.read(rostersApiProvider);
    final days = _days.toList()..sort();
    final pool = _everyone ? const <String>[] : _pool.toList();
    try {
      if (widget.existing == null) {
        final id = await api.create(
          widget.groupId,
          name: _name.text.trim(),
          days: days,
          columns: _columns,
          pool: pool,
        );
        if (mounted) {
          context.pop();
          context.push('/groups/${widget.groupId}/tables/$id');
        }
      } else {
        await api.update(
          widget.existing!.id,
          name: _name.text.trim(),
          days: days,
          columns: _columns,
          pool: pool,
        );
        if (mounted) context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showError(context, e);
      }
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.weekTableDeleteTitle(widget.existing!.name),
      body: l10n.weekTableDeleteBody,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(rostersApiProvider).delete(widget.existing!.id);
      ref.invalidate(rostersProvider(widget.groupId));
      if (mounted) context.go('/groups/${widget.groupId}/tables');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final members =
        ref.watch(groupMembersProvider(widget.groupId)).valueOrNull ?? const [];
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? l10n.weekTableNew : l10n.weekTableEditTitle,
        ),
        actions: [
          if (widget.existing != null)
            IconButton(
              key: const Key('roster-delete'),
              tooltip: l10n.delete,
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('roster-name'),
            controller: _name,
            maxLength: 60,
            decoration: InputDecoration(
              labelText: l10n.weekTableName,
              hintText: l10n.weekTableNameHint,
            ),
          ),
          Text(l10n.weekTableDays, style: text.titleMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var d = 1; d <= 7; d++)
                FilterChip(
                  key: Key('roster-day-$d'),
                  label: Text(_dayName(context, d, short: true)),
                  selected: _days.contains(d),
                  onSelected: (on) => setState(() {
                    if (on) {
                      _days.add(d);
                    } else {
                      _days.remove(d);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(l10n.weekTableColumns, style: text.titleMedium),
          Text(l10n.weekTableColumnsHelp, style: text.bodySmall),
          for (var i = 0; i < _columns.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: Key('roster-column-$i'),
                      controller: _columnNames[i],
                      maxLength: 40,
                      decoration: InputDecoration(
                        labelText: l10n.weekTableColumnName,
                        counterText: '',
                      ),
                    ),
                  ),
                  IconButton(
                    key: Key('roster-column-$i-minus'),
                    tooltip: l10n.weekTableFewerPeople,
                    onPressed: _columns[i].people > 1
                        ? () => setState(() => _columns[i].people--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    l10n.weekTablePeopleCount(_columns[i].people),
                    key: Key('roster-column-$i-people'),
                  ),
                  IconButton(
                    key: Key('roster-column-$i-plus'),
                    tooltip: l10n.weekTableMorePeople,
                    onPressed: _columns[i].people < 20
                        ? () => setState(() => _columns[i].people++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                  if (_columns.length > 1)
                    IconButton(
                      tooltip: l10n.delete,
                      onPressed: () => setState(() {
                        _columns.removeAt(i);
                        _columnNames.removeAt(i).dispose();
                      }),
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('roster-add-column'),
              onPressed: _columns.length < 12
                  ? () => setState(_addColumn)
                  : null,
              icon: const Icon(Icons.add),
              label: Text(l10n.weekTableAddColumn),
            ),
          ),
          const Divider(height: 24),
          Text(l10n.weekTableWho, style: text.titleMedium),
          RadioGroup<bool>(
            groupValue: _everyone,
            onChanged: (v) => setState(() => _everyone = v ?? true),
            child: Column(
              children: [
                RadioListTile<bool>(
                  key: const Key('roster-everyone'),
                  contentPadding: EdgeInsets.zero,
                  value: true,
                  title: Text(l10n.weekTableEveryone),
                ),
                RadioListTile<bool>(
                  key: const Key('roster-chosen'),
                  contentPadding: EdgeInsets.zero,
                  value: false,
                  title: Text(l10n.weekTableChosenPeople),
                ),
              ],
            ),
          ),
          if (!_everyone)
            for (final m in members)
              CheckboxListTile(
                key: Key('roster-pool-${m.displayName}'),
                contentPadding: EdgeInsets.zero,
                title: Text(m.displayName),
                value: _pool.contains(m.userId),
                onChanged: (on) => setState(() {
                  if (on == true) {
                    _pool.add(m.userId);
                  } else {
                    _pool.remove(m.userId);
                  }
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
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('roster-save'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(l10n.settingsSave),
            ),
          ),
        ],
      ),
    );
  }
}

/// One week of a table: a card for each day with the people in each column. The people allowed fill
/// it by hand or automatically (fair and random), save it, and share it with the group, with each
/// person placed, or both. Members see the weeks that were shared.
class RosterWeekScreen extends ConsumerStatefulWidget {
  const RosterWeekScreen({
    super.key,
    required this.groupId,
    required this.rosterId,
    this.today,
  });

  final String groupId;
  final String rosterId;

  /// Fixed "today" for tests.
  final DateTime? today;

  @override
  ConsumerState<RosterWeekScreen> createState() => _RosterWeekScreenState();
}

class _RosterWeekScreenState extends ConsumerState<RosterWeekScreen> {
  late DateTime _week = mondayOf(widget.today ?? DateTime.now());
  Future<RosterWeek>? _load;
  String? _loadedFor;
  Map<String, List<String>>? _cells;
  bool _dirty = false;
  bool _busy = false;

  void _ensureLoaded() {
    final key = _week.toIso8601String();
    if (_loadedFor == key) return;
    _loadedFor = key;
    _cells = null;
    _dirty = false;
    _load = ref.read(rostersApiProvider).week(widget.rosterId, _week).then((w) {
      _cells = {
        for (final e in w.cells.entries) e.key: [...e.value],
      };
      return w;
    });
  }

  void _moveWeek(int by) => setState(() {
    _week = _week.add(Duration(days: 7 * by));
  });

  Future<void> _pick(
    BuildContext context,
    RosterWeek w,
    int day,
    int column,
    List<GroupMemberView> members,
  ) async {
    final l10n = AppLocalizations.of(context);
    final key = cellKey(day, column);
    final chosen = <String>{...?_cells?[key]};
    final max = w.columns[column].people;
    // Only the people the table is for; and where each one already is that day.
    final pool = w.pool.isEmpty
        ? members
        : members.where((m) => w.pool.contains(m.userId)).toList();
    final elsewhere = <String, String>{
      for (var c = 0; c < w.columns.length; c++)
        if (c != column)
          for (final u in _cells?[cellKey(day, c)] ?? const <String>[])
            u: w.columns[c].name,
    };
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
                    '${_dayName(ctx, day)} · ${w.columns[column].name}',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                  subtitle: Text(l10n.weekTableChooseUpTo(max)),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final m in pool)
                        CheckboxListTile(
                          key: Key('cell-pick-${m.displayName}'),
                          secondary: AvatarView(
                            name: m.displayName,
                            photoPath: m.photoPath,
                            radius: 16,
                          ),
                          title: Text(m.displayName),
                          subtitle: elsewhere[m.userId] == null
                              ? null
                              : Text(
                                  l10n.weekTableAlreadyIn(elsewhere[m.userId]!),
                                ),
                          value: chosen.contains(m.userId),
                          onChanged:
                              chosen.contains(m.userId) || chosen.length < max
                              ? (on) => setSheet(() {
                                  if (on == true) {
                                    chosen.add(m.userId);
                                  } else {
                                    chosen.remove(m.userId);
                                  }
                                })
                              : null,
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('cell-pick-done'),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(l10n.weekTableDone),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (done == true) {
      setState(() {
        _cells![key] = chosen.toList();
        _dirty = true;
      });
    }
  }

  Future<void> _autoFill() async {
    setState(() => _busy = true);
    try {
      final cells = await ref
          .read(rostersApiProvider)
          .autoFill(widget.rosterId, _week);
      setState(() {
        _cells = cells;
        _dirty = true;
      });
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await ref
          .read(rostersApiProvider)
          .saveWeek(widget.rosterId, _week, _cells ?? const {});
      if (!mounted) return;
      final share = await showDialog<String>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(l10n.weekTableSavedShare),
          children: [
            SimpleDialogOption(
              key: const Key('roster-share-both'),
              onPressed: () => Navigator.pop(ctx, 'both'),
              child: Text(l10n.weekTableShareBoth),
            ),
            SimpleDialogOption(
              key: const Key('roster-share-group'),
              onPressed: () => Navigator.pop(ctx, 'group'),
              child: Text(l10n.weekTableShareGroup),
            ),
            SimpleDialogOption(
              key: const Key('roster-share-people'),
              onPressed: () => Navigator.pop(ctx, 'people'),
              child: Text(l10n.weekTableSharePeople),
            ),
            SimpleDialogOption(
              key: const Key('roster-share-later'),
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.weekTableShareLater),
            ),
          ],
        ),
      );
      if (share != null) {
        await ref
            .read(rostersApiProvider)
            .share(
              widget.rosterId,
              _week,
              group: share != 'people',
              people: share != 'group',
            );
      }
      ref.invalidate(rostersProvider(widget.groupId));
      if (mounted) {
        setState(() => _loadedFor = null); // load the saved week again
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              share == null
                  ? l10n.weekTableSaved
                  : l10n.weekTableSavedAndShared,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    _ensureLoaded();
    final members =
        ref.watch(groupMembersProvider(widget.groupId)).valueOrNull ?? const [];
    final short = DateFormat.MMMd(Localizations.localeOf(context).toString());
    final full = DateFormat.MMMEd(Localizations.localeOf(context).toString());
    return FutureBuilder<RosterWeek>(
      future: _load,
      builder: (context, snap) {
        final w = snap.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(w?.name ?? l10n.weekTablesTitle),
            actions: [
              if (w?.canEdit ?? false)
                IconButton(
                  key: const Key('roster-edit'),
                  tooltip: l10n.weekTableEditTitle,
                  onPressed: () async {
                    final List<Roster> list = await ref.read(
                      rostersProvider(widget.groupId).future,
                    );
                    final r = list
                        .where((x) => x.id == widget.rosterId)
                        .firstOrNull;
                    if (r == null || !context.mounted) return;
                    await context.push(
                      '/groups/${widget.groupId}/tables/${widget.rosterId}/edit',
                      extra: r,
                    );
                    ref.invalidate(rostersProvider(widget.groupId));
                    setState(() => _loadedFor = null);
                  },
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    Row(
                      children: [
                        IconButton(
                          key: const Key('roster-week-prev'),
                          tooltip: l10n.weekTablePrevWeek,
                          onPressed: () => _moveWeek(-1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: Text(
                            l10n.weekTableWeekOf(short.format(_week)),
                            key: const Key('roster-week-label'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        IconButton(
                          key: const Key('roster-week-next'),
                          tooltip: l10n.weekTableNextWeek,
                          onPressed: () => _moveWeek(1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    if (w != null)
                      Center(
                        child: Chip(
                          key: Key('roster-status-${w.status}'),
                          avatar: Icon(
                            w.status == 'SHARED'
                                ? Icons.send
                                : w.status == 'DRAFT'
                                ? Icons.edit_note
                                : Icons.fiber_new_outlined,
                            size: 16,
                          ),
                          label: Text(switch (w.status) {
                            'SHARED' => l10n.weekTableStatusShared,
                            'DRAFT' => l10n.weekTableStatusSaved,
                            _ => l10n.weekTableStatusNew,
                          }),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    if (w != null && w.canEdit) ...[
                      const SizedBox(height: 8),
                      Text(
                        l10n.weekTableFillHelp,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            key: const Key('roster-auto'),
                            style: compactButton,
                            onPressed: _busy ? null : _autoFill,
                            icon: const Icon(Icons.shuffle),
                            label: Text(l10n.weekTableAuto),
                          ),
                          TextButton(
                            key: const Key('roster-clear'),
                            onPressed: () => setState(() {
                              _cells = {};
                              _dirty = true;
                            }),
                            child: Text(l10n.weekTableClear),
                          ),
                        ],
                      ),
                    ],
                    if (snap.connectionState == ConnectionState.waiting)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (snap.hasError)
                      Text(groupErrorMessage(l10n, snap.error!))
                    else if (w != null && !w.canEdit && w.status != 'SHARED')
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          l10n.weekTableNotShared,
                          key: const Key('roster-not-shared'),
                          textAlign: TextAlign.center,
                        ),
                      )
                    else if (w != null)
                      for (final d in w.days)
                        Card(
                          key: ValueKey('roster-day-card-$d'),
                          margin: const EdgeInsets.only(top: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  full.format(_week.add(Duration(days: d - 1))),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                for (var c = 0; c < w.columns.length; c++)
                                  InkWell(
                                    key: Key('cell-$d-$c'),
                                    onTap: w.canEdit
                                        ? () => _pick(context, w, d, c, members)
                                        : null,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          SizedBox(
                                            width: 110,
                                            child: Text(
                                              w.columns[c].name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              (_cells?[cellKey(d, c)] ??
                                                          const <String>[])
                                                      .isEmpty
                                                  ? l10n.weekTableNobody(
                                                      w.columns[c].people,
                                                    )
                                                  : (_cells![cellKey(d, c)]!)
                                                        .map(
                                                          (u) =>
                                                              w.names[u] ?? '…',
                                                        )
                                                        .join(', '),
                                              key: Key('cell-text-$d-$c'),
                                            ),
                                          ),
                                          if (w.canEdit)
                                            const Icon(
                                              Icons.edit_outlined,
                                              size: 18,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),
              if (w != null && w.canEdit)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('roster-week-save'),
                        onPressed: _busy || (!_dirty && w.status == 'SHARED')
                            ? null
                            : _save,
                        icon: const Icon(Icons.check),
                        label: Text(l10n.weekTableSaveAndShare),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The admin decides who may make and fill weekly tables (besides the admin).
class TableMakersScreen extends ConsumerStatefulWidget {
  const TableMakersScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<TableMakersScreen> createState() => _TableMakersScreenState();
}

class _TableMakersScreenState extends ConsumerState<TableMakersScreen> {
  Set<String>? _makers;

  @override
  void initState() {
    super.initState();
    ref
        .read(rostersApiProvider)
        .tableMakers(widget.groupId)
        .then((m) => mounted ? setState(() => _makers = m) : null)
        .catchError((Object e) {
          if (mounted) showError(context, e);
          return null;
        });
  }

  Future<void> _set(String userId, bool on) async {
    try {
      await ref
          .read(rostersApiProvider)
          .setTableMaker(widget.groupId, userId, on);
      setState(() {
        if (on) {
          _makers!.add(userId);
        } else {
          _makers!.remove(userId);
        }
      });
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final members =
        ref.watch(groupMembersProvider(widget.groupId)).valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.weekTablesWhoCanMake)),
      body: _makers == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.weekTablesWhoCanMakeHelp),
                ),
                for (final m in members)
                  SwitchListTile(
                    key: Key('maker-${m.displayName}'),
                    secondary: AvatarView(
                      name: m.displayName,
                      photoPath: m.photoPath,
                      radius: 18,
                    ),
                    title: Text(m.displayName),
                    subtitle: m.isAdmin
                        ? Text(l10n.weekTablesAdminAlways)
                        : null,
                    value: m.isAdmin || _makers!.contains(m.userId),
                    onChanged: m.isAdmin ? null : (on) => _set(m.userId, on),
                  ),
              ],
            ),
    );
  }
}
