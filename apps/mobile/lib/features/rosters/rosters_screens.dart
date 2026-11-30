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

/// "Week of Nov 30" for a table by days of the week, "Nov 30 – Dec 9" otherwise.
String periodLabel(
  BuildContext context,
  String rowKind,
  DateTime start,
  DateTime end,
) {
  final l10n = AppLocalizations.of(context);
  final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());
  return rowKind == RowKind.weekdays
      ? l10n.weekTableWeekOf(fmt.format(start))
      : l10n.weekTablePeriod(fmt.format(start), fmt.format(end));
}

IconData rowKindIcon(String kind) => switch (kind) {
  RowKind.dates => Icons.calendar_month_outlined,
  RowKind.custom => Icons.table_rows_outlined,
  _ => Icons.view_week_outlined,
};

DateTime _utcDay(DateTime d) => DateTime.utc(d.year, d.month, d.day);

/// The tables of a group. Everybody sees them; the admin (and whom the admin allows) makes and fills
/// them.
class RostersScreen extends ConsumerWidget {
  const RostersScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(rostersProvider(groupId));
    final perms = ref.watch(permissionsProvider(groupId)).valueOrNull;
    final isAdmin =
        ref
            .watch(myGroupsProvider)
            .valueOrNull
            ?.where((g) => g.id == groupId)
            .firstOrNull
            ?.isAdmin ??
        false;
    final canMake =
        isAdmin || (perms?.can(GroupPermission.manageTables) ?? false);
    Future<void> newTable() async {
      await context.push('/groups/$groupId/tables/new');
      ref.invalidate(rostersProvider(groupId));
    }

    void openData() => context.push('/groups/$groupId/tables/data');

    String rowsText(Roster r) => switch (r.rowKind) {
      RowKind.custom => r.rowNames.join(', '),
      RowKind.dates =>
        '${l10n.weekTableRowsDates} (${r.days.map((d) => _dayName(context, d, short: true)).join(', ')})',
      _ => r.days.map((d) => _dayName(context, d, short: true)).join(', '),
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.weekTablesTitle),
        actions: [
          if (canMake)
            IconButton(
              key: const Key('roster-data'),
              tooltip: l10n.tablesData,
              onPressed: openData,
              icon: const Icon(Icons.dataset_outlined),
            ),
          if (isAdmin)
            IconButton(
              key: const Key('table-makers'),
              tooltip: l10n.weekTablesWhoCanMake,
              onPressed: () => context.push('/groups/$groupId/tables/makers'),
              icon: const Icon(Icons.manage_accounts_outlined),
            ),
        ],
      ),
      floatingActionButton: canMake
          ? FloatingActionButton.extended(
              heroTag: null,
              key: const Key('roster-new'),
              onPressed: newTable,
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
                        canMake ? l10n.tablesSteps : l10n.weekTablesEmpty,
                        key: const Key('roster-steps'),
                        textAlign: canMake ? TextAlign.start : TextAlign.center,
                      ),
                    ),
                    if (canMake)
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            key: const Key('roster-data-empty'),
                            style: compactButton,
                            onPressed: openData,
                            icon: const Icon(Icons.dataset_outlined),
                            label: Text(l10n.tablesMakeData),
                          ),
                          FilledButton.icon(
                            key: const Key('roster-new-empty'),
                            style: compactButton,
                            onPressed: newTable,
                            icon: const Icon(Icons.add),
                            label: Text(l10n.weekTableNew),
                          ),
                        ],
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
                          leading: Icon(rowKindIcon(r.rowKind), color: navy),
                          title: Text(r.name),
                          subtitle: Text(
                            [
                              rowsText(r),
                              if (r.lines > 1)
                                r.lineNames.isEmpty
                                    ? l10n.weekTableLinesCount(r.lines)
                                    : r.lineNames.join(' / '),
                              r.columns.map((c) => c.name).join(', '),
                              if (r.lastSharedStart != null)
                                l10n.weekTableLastShared(
                                  periodLabel(
                                    context,
                                    r.rowKind,
                                    r.lastSharedStart!,
                                    r.lastSharedEnd ?? r.lastSharedStart!,
                                  ),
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

/// Making or changing a table: its name, what its rows are (days of the week, calendar days, or
/// rows of its own), how many lines each row has, its columns (what each holds: a data list or
/// members, and how many in each place), and who may be placed.
class RosterEditor extends ConsumerStatefulWidget {
  const RosterEditor({super.key, required this.groupId, this.existing});

  final String groupId;
  final Roster? existing;

  @override
  ConsumerState<RosterEditor> createState() => _RosterEditorState();
}

class _RosterEditorState extends ConsumerState<RosterEditor> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late String _rowKind = widget.existing?.rowKind ?? RowKind.weekdays;
  late final _days = <int>{
    if (widget.existing != null && widget.existing!.rowKind != RowKind.custom)
      ...widget.existing!.days
    else ...const [1, 2, 3, 4, 5],
  };
  late final _rowNames = <TextEditingController>[
    for (final n in widget.existing?.rowNames ?? const <String>[])
      TextEditingController(text: n),
  ];
  late int _lines = widget.existing?.lines ?? 1;
  late final _lineNames = <TextEditingController>[
    for (var i = 0; i < 6; i++)
      TextEditingController(
        text: i < (widget.existing?.lineNames.length ?? 0)
            ? widget.existing!.lineNames[i]
            : '',
      ),
  ];
  late final _columns = <RosterColumn>[
    for (final c in widget.existing?.columns ?? const <RosterColumn>[])
      RosterColumn(
        name: c.name,
        people: c.people,
        source: c.source,
        listId: c.listId,
      ),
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
    if (_rowNames.isEmpty) _rowNames.add(TextEditingController());
  }

  @override
  void dispose() {
    _name.dispose();
    for (final c in [..._columnNames, ..._rowNames, ..._lineNames]) {
      c.dispose();
    }
    super.dispose();
  }

  void _addColumn() {
    _columns.add(RosterColumn(name: ''));
    _columnNames.add(TextEditingController());
  }

  String? _check(AppLocalizations l10n) {
    final rows = _rowNames.map((c) => c.text.trim()).toList();
    if (_name.text.trim().isEmpty) return l10n.weekTableNameRequired;
    if (_rowKind != RowKind.custom && _days.isEmpty) {
      return l10n.weekTableDaysRequired;
    }
    if (_rowKind == RowKind.custom &&
        (rows.any((r) => r.isEmpty) ||
            rows.map((r) => r.toLowerCase()).toSet().length != rows.length)) {
      return l10n.weekTableRowsRequired;
    }
    final named = _lineNames
        .take(_lines)
        .where((c) => c.text.trim().isNotEmpty)
        .length;
    if (_lines > 1 && named != 0 && named != _lines) {
      return l10n.weekTableLineNamesRequired;
    }
    if (_columns.any((c) => c.name.isEmpty)) {
      return l10n.weekTableColumnNameRequired;
    }
    if (_columns.any((c) => !c.holdsPeople && c.listId == null)) {
      return l10n.weekTableDataRequired;
    }
    if (_holdsPeople && !_everyone && _pool.isEmpty) {
      return l10n.weekTablePoolRequired;
    }
    return null;
  }

  bool get _holdsPeople => _columns.any((c) => c.holdsPeople);

  List<String> get _lineNameValues {
    final names = [for (final c in _lineNames.take(_lines)) c.text.trim()];
    return _lines > 1 && names.every((n) => n.isNotEmpty) ? names : const [];
  }

  Future<void> _editData() async {
    await context.push('/groups/${widget.groupId}/tables/data');
    ref.invalidate(rosterListsProvider(widget.groupId));
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    for (var i = 0; i < _columns.length; i++) {
      _columns[i].name = _columnNames[i].text.trim();
    }
    final error = _check(l10n);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final api = ref.read(rostersApiProvider);
    final draft = RosterDraft(
      name: _name.text.trim(),
      rowKind: _rowKind,
      days: _rowKind == RowKind.custom ? const [] : (_days.toList()..sort()),
      rowNames: _rowKind == RowKind.custom
          ? _rowNames.map((c) => c.text.trim()).toList()
          : const [],
      columns: _columns,
      pool: _everyone || !_holdsPeople ? const [] : _pool.toList(),
      lines: _lines,
      lineNames: _lineNameValues,
    );
    try {
      if (widget.existing == null) {
        final id = await api.create(widget.groupId, draft);
        if (mounted) {
          context.pop();
          context.push('/groups/${widget.groupId}/tables/$id');
        }
      } else {
        await api.update(widget.existing!.id, draft);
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
    // Once a sheet is saved, the kind of rows stays (the sheets are made of those rows).
    final kindLocked = (widget.existing?.sheets ?? 0) > 0;
    final lists =
        ref.watch(rosterListsProvider(widget.groupId)).valueOrNull ??
        const <RosterList>[];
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
          Text(l10n.weekTableRowsKind, style: text.titleMedium),
          RadioGroup<String>(
            groupValue: _rowKind,
            onChanged: (v) {
              if (kindLocked || v == null) return;
              setState(() => _rowKind = v);
            },
            child: Column(
              children: [
                for (final (kind, title, help) in [
                  (
                    RowKind.weekdays,
                    l10n.weekTableRowsWeekdays,
                    l10n.weekTableRowsWeekdaysHelp,
                  ),
                  (
                    RowKind.dates,
                    l10n.weekTableRowsDates,
                    l10n.weekTableRowsDatesHelp,
                  ),
                  (
                    RowKind.custom,
                    l10n.weekTableRowsCustom,
                    l10n.weekTableRowsCustomHelp,
                  ),
                ])
                  RadioListTile<String>(
                    key: Key('roster-kind-$kind'),
                    contentPadding: EdgeInsets.zero,
                    value: kind,
                    enabled: !kindLocked || kind == _rowKind,
                    secondary: Icon(rowKindIcon(kind)),
                    title: Text(title),
                    subtitle: Text(help),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (_rowKind != RowKind.custom) ...[
            Text(
              _rowKind == RowKind.dates
                  ? l10n.weekTableDatesDays
                  : l10n.weekTableDays,
              style: text.titleMedium,
            ),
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
          ] else ...[
            Text(l10n.weekTableRowNames, style: text.titleMedium),
            for (var i = 0; i < _rowNames.length; i++)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: Key('roster-row-$i'),
                      controller: _rowNames[i],
                      maxLength: 40,
                      decoration: InputDecoration(
                        labelText: l10n.weekTableRowName,
                        counterText: '',
                      ),
                    ),
                  ),
                  if (_rowNames.length > 1)
                    IconButton(
                      tooltip: l10n.delete,
                      onPressed: () =>
                          setState(() => _rowNames.removeAt(i).dispose()),
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('roster-add-row'),
                onPressed: _rowNames.length < 60
                    ? () =>
                          setState(() => _rowNames.add(TextEditingController()))
                    : null,
                icon: const Icon(Icons.add),
                label: Text(l10n.weekTableAddRow),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(l10n.weekTableLines, style: text.titleMedium),
          Text(l10n.weekTableLinesHelp, style: text.bodySmall),
          Row(
            children: [
              IconButton(
                key: const Key('roster-lines-minus'),
                tooltip: l10n.weekTableFewerLines,
                onPressed: _lines > 1 ? () => setState(() => _lines--) : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                l10n.weekTableLinesCount(_lines),
                key: const Key('roster-lines'),
              ),
              IconButton(
                key: const Key('roster-lines-plus'),
                tooltip: l10n.weekTableMoreLines,
                onPressed: _lines < 6 ? () => setState(() => _lines++) : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          if (_lines > 1) ...[
            Text(l10n.weekTableLineNames, style: text.bodySmall),
            for (var i = 0; i < _lines; i++)
              TextField(
                key: Key('roster-line-$i'),
                controller: _lineNames[i],
                maxLength: 40,
                decoration: InputDecoration(
                  labelText: l10n.weekTableLineName(i + 1),
                  hintText: i == 0
                      ? l10n.weekTableLineHintFirst
                      : l10n.weekTableLineHintNext,
                  counterText: '',
                ),
              ),
          ],
          const SizedBox(height: 16),
          Text(l10n.weekTableColumns, style: text.titleMedium),
          Text(l10n.weekTableColumnsHelp, style: text.bodySmall),
          if (lists.isEmpty)
            Card(
              key: const Key('roster-no-data'),
              margin: const EdgeInsets.only(top: 8),
              child: ListTile(
                leading: const Icon(Icons.dataset_outlined, color: navy),
                title: Text(l10n.weekTableNoData),
                trailing: const Icon(Icons.chevron_right),
                onTap: _editData,
              ),
            ),
          for (var i = 0; i < _columns.length; i++)
            Card(
              key: Key('roster-column-card-$i'),
              margin: const EdgeInsets.only(top: 8),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                child: Column(
                  children: [
                    Row(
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
                    Padding(
                      padding: const EdgeInsets.only(right: 8, top: 4),
                      child: DropdownButtonFormField<String>(
                        key: Key('roster-column-$i-holds'),
                        isExpanded: true,
                        initialValue: _columns[i].holdsPeople
                            ? ColumnSource.people
                            : lists.any((l) => l.id == _columns[i].listId)
                            ? _columns[i].listId
                            : null,
                        hint: Text(l10n.weekTableChooseData),
                        decoration: InputDecoration(
                          labelText: l10n.weekTableHolds,
                        ),
                        items: [
                          for (final l in lists)
                            DropdownMenuItem(
                              value: l.id,
                              child: Text(
                                l10n.weekTableHoldsList(l.name, l.items.length),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          DropdownMenuItem(
                            value: ColumnSource.people,
                            child: Text(l10n.weekTableHoldsPeople),
                          ),
                        ],
                        onChanged: (v) => setState(() {
                          if (v == ColumnSource.people) {
                            _columns[i].source = ColumnSource.people;
                            _columns[i].listId = null;
                          } else {
                            _columns[i].source = ColumnSource.list;
                            _columns[i].listId = v;
                          }
                        }),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(child: Text(l10n.weekTableHowMany)),
                        IconButton(
                          key: Key('roster-column-$i-minus'),
                          tooltip: l10n.weekTableFewerPeople,
                          onPressed: _columns[i].people > 1
                              ? () => setState(() => _columns[i].people--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text(
                          '${_columns[i].people}',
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
                      ],
                    ),
                  ],
                ),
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
          if (lists.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('roster-edit-data'),
                onPressed: _editData,
                icon: const Icon(Icons.dataset_outlined),
                label: Text(l10n.weekTableEditData),
              ),
            ),
          if (_holdsPeople) ...[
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
          ],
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

/// One sheet of a table: a card for each row with the people in each column. The people allowed fill
/// it by hand, automatically (fair and random), from a past sheet, or by swapping two people; then
/// save it and share it with the group, with each person placed, or both. Members see the shared
/// sheets.
class RosterSheetScreen extends ConsumerStatefulWidget {
  const RosterSheetScreen({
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
  ConsumerState<RosterSheetScreen> createState() => _RosterSheetScreenState();
}

class _RosterSheetScreenState extends ConsumerState<RosterSheetScreen> {
  late DateTime _start = mondayOf(widget.today ?? DateTime.now());

  /// The last day asked for; null = the saved sheet's own, or a week.
  DateTime? _end;
  Future<RosterSheet>? _load;
  String? _loadedFor;
  RosterSheet? _sheet;
  Map<String, List<String>>? _cells;
  List<SheetSummary> _saved = const [];
  bool _dirty = false;
  bool _busy = false;
  bool _swapping = false;
  ({String cell, String user})? _swapFrom;

  RostersApi get _api => ref.read(rostersApiProvider);

  /// A short message; it replaces the one showing, so it is seen at once.
  void _tell(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    try {
      final list = await _api.sheets(widget.rosterId);
      if (mounted) setState(() => _saved = list);
    } catch (_) {
      // The list only helps to move between sheets; the sheet itself shows any error.
    }
  }

  void _ensureLoaded() {
    final key = '${_start.toIso8601String()}|${_end?.toIso8601String()}';
    if (_loadedFor == key) return;
    _loadedFor = key;
    _cells = null;
    _dirty = false;
    _swapFrom = null;
    _load = _api.sheet(widget.rosterId, _start, end: _end).then((s) {
      _sheet = s;
      _cells = {
        for (final e in s.cells.entries) e.key: [...e.value],
      };
      return s;
    });
  }

  void _open(DateTime start, DateTime? end) => setState(() {
    _start = start;
    _end = end;
  });

  /// The previous or next sheet: a week, or as many days as this one.
  void _move(int by) {
    final s = _sheet;
    if (s == null || s.rowKind == RowKind.weekdays) {
      _open(_start.add(Duration(days: 7 * by)), null);
      return;
    }
    final length = s.periodEnd.difference(s.periodStart).inDays + 1;
    final start = s.periodStart.add(Duration(days: length * by));
    final saved = _saved.where((x) => x.periodStart == start).firstOrNull;
    _open(start, saved?.periodEnd ?? start.add(Duration(days: length - 1)));
  }

  Future<void> _changeDates() async {
    final l10n = AppLocalizations.of(context);
    final s = _sheet;
    if (s == null) return;
    final now = _utcDay(widget.today ?? DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 730)),
      lastDate: now.add(const Duration(days: 730)),
      initialDateRange: DateTimeRange(start: s.periodStart, end: s.periodEnd),
    );
    if (picked == null || !mounted) return;
    final start = _utcDay(picked.start);
    final end = _utcDay(picked.end);
    if (s.rowKind == RowKind.dates && end.difference(start).inDays > 61) {
      _tell(l10n.weekTableDatesMax);
      return;
    }
    _open(start, end);
  }

  Future<void> _pick(
    BuildContext context,
    RosterSheet s,
    SheetRow row,
    int line,
    int column,
    List<GroupMemberView> members,
  ) async {
    final l10n = AppLocalizations.of(context);
    final key = cellKey(row.key, line, column);
    final chosen = <String>{...?_cells?[key]};
    final col = s.columns[column];
    final max = col.people;
    // People: only those the table is for, and where each already is in this line. Data: its values.
    final pool = s.pool.isEmpty
        ? members
        : members.where((m) => s.pool.contains(m.userId)).toList();
    final values = s.lists[col.listId] ?? const <String>[];
    final elsewhere = <String, String>{
      for (var c = 0; c < s.columns.length; c++)
        if (c != column && s.columns[c].holdsPeople)
          for (final u
              in _cells?[cellKey(row.key, line, c)] ?? const <String>[])
            u: s.columns[c].name,
    };
    Widget option(
      StateSetter setSheet,
      String value,
      String label, {
      Widget? avatar,
      String? note,
    }) => CheckboxListTile(
      key: Key('cell-pick-$label'),
      secondary: avatar,
      title: Text(label),
      subtitle: note == null ? null : Text(note),
      value: chosen.contains(value),
      onChanged: chosen.contains(value) || chosen.length < max
          ? (on) => setSheet(() {
              if (on == true) {
                chosen.add(value);
              } else {
                chosen.remove(value);
              }
            })
          : null,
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
                    [
                      _rowTitle(ctx, s, row),
                      if (s.lines > 1) s.lineName(line, l10n.weekTableLineName),
                      col.name,
                    ].join(' · '),
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    col.holdsPeople
                        ? l10n.weekTableChooseUpTo(max)
                        : l10n.weekTableChooseValues(max),
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      if (col.holdsPeople)
                        for (final m in pool)
                          option(
                            setSheet,
                            m.userId,
                            m.displayName,
                            avatar: AvatarView(
                              name: m.displayName,
                              photoPath: m.photoPath,
                              radius: 16,
                            ),
                            note: elsewhere[m.userId] == null
                                ? null
                                : l10n.weekTableAlreadyIn(elsewhere[m.userId]!),
                          )
                      else
                        for (final v in values) option(setSheet, v, v),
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

  /// Places of the same kind (people, or the same data) can exchange what they hold.
  bool _sameKind(String a, String b) {
    final cols = _sheet!.columns;
    final x = cols[int.parse(a.split('|')[2])];
    final y = cols[int.parse(b.split('|')[2])];
    return x.source == y.source && x.listId == y.listId;
  }

  /// Move mode: the first name or value tapped, then the second; they change places.
  void _tapPerson(String cell, String user) {
    final from = _swapFrom;
    if (from == null || from.cell == cell || !_sameKind(from.cell, cell)) {
      setState(
        () => _swapFrom = from?.user == user ? null : (cell: cell, user: user),
      );
      return;
    }
    final a = _cells![from.cell]!;
    final b = _cells![cell]!;
    if (a.contains(user) || b.contains(from.user)) {
      setState(() => _swapFrom = null); // already in both places
      return;
    }
    setState(() {
      a[a.indexOf(from.user)] = user;
      b[b.indexOf(user)] = from.user;
      _swapFrom = null;
      _dirty = true;
    });
  }

  /// Move mode: the person chosen goes to [cell], which has room.
  void _moveTo(String cell) {
    final from = _swapFrom!;
    setState(() {
      _cells![from.cell]!.remove(from.user);
      (_cells![cell] ??= []).add(from.user);
      _swapFrom = null;
      _dirty = true;
    });
  }

  Future<void> _fill(Future<Map<String, List<String>>> Function() how) async {
    setState(() => _busy = true);
    try {
      final cells = await how();
      setState(() {
        _cells = {
          for (final e in cells.entries) e.key: [...e.value],
        };
        _dirty = true;
        _swapFrom = null;
      });
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy() async {
    final l10n = AppLocalizations.of(context);
    final s = _sheet!;
    await _loadSaved();
    if (!mounted) return;
    final past = _saved.where((x) => x.periodStart != s.periodStart).toList();
    if (past.isEmpty) {
      _tell(l10n.weekTableNoPastSheets);
      return;
    }
    final from = await showDialog<SheetSummary>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.weekTableCopyTitle),
        children: [
          for (final p in past)
            SimpleDialogOption(
              key: Key(
                'copy-from-${p.periodStart.toIso8601String().substring(0, 10)}',
              ),
              onPressed: () => Navigator.pop(ctx, p),
              child: Text(
                '${periodLabel(ctx, s.rowKind, p.periodStart, p.periodEnd)} · ${l10n.weekTableSheetFilled(p.filled)}',
              ),
            ),
        ],
      ),
    );
    if (from == null || !mounted) return;
    await _fill(
      () => _api.copyFrom(
        widget.rosterId,
        from.periodStart,
        s.periodStart,
        s.periodEnd,
      ),
    );
    if (mounted) {
      _tell(l10n.weekTableCopied);
    }
  }

  Future<void> _history() async {
    final l10n = AppLocalizations.of(context);
    final s = _sheet;
    await _loadSaved();
    if (!mounted || s == null) return;
    final picked = await showModalBottomSheet<SheetSummary>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(
                l10n.weekTableHistory,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            if (_saved.isEmpty)
              ListTile(title: Text(l10n.weekTableNoPastSheets)),
            for (final p in _saved)
              ListTile(
                key: Key(
                  'sheet-${p.periodStart.toIso8601String().substring(0, 10)}',
                ),
                leading: Icon(
                  p.status == 'SHARED' ? Icons.send : Icons.edit_note,
                  color: navy,
                ),
                title: Text(
                  periodLabel(ctx, s.rowKind, p.periodStart, p.periodEnd),
                ),
                subtitle: Text(
                  '${p.status == 'SHARED' ? l10n.weekTableStatusShared : l10n.weekTableStatusSaved} · ${l10n.weekTableSheetFilled(p.filled)}',
                ),
                onTap: () => Navigator.pop(ctx, p),
              ),
          ],
        ),
      ),
    );
    if (picked != null) _open(picked.periodStart, picked.periodEnd);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final s = _sheet!;
    setState(() => _busy = true);
    try {
      await _api.saveSheet(
        widget.rosterId,
        s.periodStart,
        s.periodEnd,
        _cells ?? const {},
      );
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
        await _api.share(
          widget.rosterId,
          s.periodStart,
          group: share != 'people',
          people: share != 'group',
        );
      }
      ref.invalidate(rostersProvider(widget.groupId));
      await _loadSaved();
      if (mounted) {
        // Open the saved sheet again, with its own dates.
        _open(s.periodStart, s.periodEnd);
        _loadedFor = null;
        _tell(
          share == null ? l10n.weekTableSaved : l10n.weekTableSavedAndShared,
        );
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _rowTitle(BuildContext context, RosterSheet s, SheetRow row) =>
      row.date == null
      ? row.label
      : DateFormat.MMMEd(
          Localizations.localeOf(context).toString(),
        ).format(row.date!);

  Widget _place(
    BuildContext context,
    RosterSheet s,
    SheetRow row,
    int line,
    int c,
    List<GroupMemberView> members,
  ) {
    final l10n = AppLocalizations.of(context);
    final key = cellKey(row.key, line, c);
    final place = '${row.key}-$line-$c';
    final people = _cells?[key] ?? const <String>[];
    final Widget who;
    final from = _swapFrom;
    final moveHere =
        from != null &&
        from.cell != key &&
        _sameKind(from.cell, key) &&
        people.length < s.columns[c].people &&
        !people.contains(from.user);
    if (_swapping && (people.isNotEmpty || moveHere)) {
      who = Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final u in people)
            ChoiceChip(
              key: Key('swap-$place-${s.show(c, u)}'),
              label: Text(s.show(c, u)),
              selected: from?.cell == key && from?.user == u,
              onSelected: (_) => _tapPerson(key, u),
              visualDensity: VisualDensity.compact,
            ),
          if (moveHere)
            ActionChip(
              key: Key('move-here-$place'),
              avatar: const Icon(Icons.login, size: 16),
              label: Text(l10n.weekTableMoveHere),
              onPressed: () => _moveTo(key),
              visualDensity: VisualDensity.compact,
            ),
        ],
      );
    } else {
      who = Text(
        people.isEmpty
            ? (s.columns[c].holdsPeople
                  ? l10n.weekTableNobody(s.columns[c].people)
                  : l10n.weekTableNotFilled)
            : people.map((u) => s.show(c, u)).join(', '),
        key: Key('cell-text-$place'),
      );
    }
    return InkWell(
      key: Key('cell-$place'),
      onTap: s.canEdit && !_swapping
          ? () => _pick(context, s, row, line, c, members)
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 110,
              child: Text(
                s.columns[c].name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(child: who),
            if (s.canEdit && !_swapping)
              const Icon(Icons.edit_outlined, size: 18),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    _ensureLoaded();
    final members =
        ref.watch(groupMembersProvider(widget.groupId)).valueOrNull ?? const [];
    return FutureBuilder<RosterSheet>(
      future: _load,
      builder: (context, snap) {
        final s = snap.connectionState == ConnectionState.done
            ? snap.data
            : null;
        final weekly = (s?.rowKind ?? RowKind.weekdays) == RowKind.weekdays;
        return Scaffold(
          appBar: AppBar(
            title: Text(s?.name ?? l10n.weekTablesTitle),
            actions: [
              if (s != null)
                IconButton(
                  key: const Key('roster-history'),
                  tooltip: l10n.weekTableHistory,
                  onPressed: _history,
                  icon: const Icon(Icons.history),
                ),
              if (s?.canEdit ?? false)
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
                          tooltip: weekly
                              ? l10n.weekTablePrevWeek
                              : l10n.weekTablePrevPeriod,
                          onPressed: () => _move(-1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: Text(
                            s == null
                                ? ''
                                : periodLabel(
                                    context,
                                    s.rowKind,
                                    s.periodStart,
                                    s.periodEnd,
                                  ),
                            key: const Key('roster-week-label'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        IconButton(
                          key: const Key('roster-week-next'),
                          tooltip: weekly
                              ? l10n.weekTableNextWeek
                              : l10n.weekTableNextPeriod,
                          onPressed: () => _move(1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    if (s != null)
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          Chip(
                            key: Key('roster-status-${s.status}'),
                            avatar: Icon(
                              s.status == 'SHARED'
                                  ? Icons.send
                                  : s.status == 'DRAFT'
                                  ? Icons.edit_note
                                  : Icons.fiber_new_outlined,
                              size: 16,
                            ),
                            label: Text(switch (s.status) {
                              'SHARED' => l10n.weekTableStatusShared,
                              'DRAFT' => l10n.weekTableStatusSaved,
                              _ => l10n.weekTableStatusNew,
                            }),
                            visualDensity: VisualDensity.compact,
                          ),
                          if (!weekly && s.canEdit)
                            ActionChip(
                              key: const Key('roster-dates'),
                              avatar: const Icon(Icons.date_range, size: 16),
                              label: Text(l10n.weekTableChangeDates),
                              onPressed: _changeDates,
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    if (s != null && s.canEdit) ...[
                      const SizedBox(height: 8),
                      Text(
                        _swapping
                            ? l10n.weekTableSwapHelp
                            : l10n.weekTableFillHelp,
                        key: const Key('roster-help'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          OutlinedButton.icon(
                            key: const Key('roster-auto'),
                            style: compactButton,
                            onPressed: _busy || _swapping
                                ? null
                                : () => _fill(
                                    () => _api.autoFill(
                                      widget.rosterId,
                                      s.periodStart,
                                      s.periodEnd,
                                    ),
                                  ),
                            icon: const Icon(Icons.shuffle),
                            label: Text(l10n.weekTableAuto),
                          ),
                          OutlinedButton.icon(
                            key: const Key('roster-copy'),
                            style: compactButton,
                            onPressed: _busy || _swapping ? null : _copy,
                            icon: const Icon(Icons.content_copy),
                            label: Text(l10n.weekTableCopy),
                          ),
                          OutlinedButton.icon(
                            key: const Key('roster-swap'),
                            style: compactButton,
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                    _swapping = !_swapping;
                                    _swapFrom = null;
                                  }),
                            icon: Icon(
                              _swapping ? Icons.check : Icons.swap_horiz,
                            ),
                            label: Text(
                              _swapping
                                  ? l10n.weekTableSwapStop
                                  : l10n.weekTableSwap,
                            ),
                          ),
                          TextButton(
                            key: const Key('roster-clear'),
                            onPressed: _swapping
                                ? null
                                : () => setState(() {
                                    _cells = {};
                                    _dirty = true;
                                  }),
                            child: Text(l10n.weekTableClear),
                          ),
                        ],
                      ),
                    ],
                    if (snap.connectionState != ConnectionState.done)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (snap.hasError)
                      Text(groupErrorMessage(l10n, snap.error!))
                    else if (s != null && !s.canEdit && s.status != 'SHARED')
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          l10n.weekTableNotShared,
                          key: const Key('roster-not-shared'),
                          textAlign: TextAlign.center,
                        ),
                      )
                    else if (s != null)
                      for (final row in s.rows)
                        Card(
                          key: ValueKey('roster-day-card-${row.key}'),
                          margin: const EdgeInsets.only(top: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _rowTitle(context, s, row),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                for (var line = 0; line < s.lines; line++) ...[
                                  if (s.lines > 1)
                                    Container(
                                      key: Key('line-${row.key}-$line'),
                                      width: double.infinity,
                                      margin: const EdgeInsets.only(top: 8),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      color: surfaceSoft,
                                      child: Text(
                                        s.lineName(
                                          line,
                                          l10n.weekTableLineName,
                                        ),
                                        style: const TextStyle(
                                          color: navy,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  for (var c = 0; c < s.columns.length; c++)
                                    _place(context, s, row, line, c, members),
                                ],
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),
              if (s != null && s.canEdit)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('roster-week-save'),
                        onPressed: _busy || (!_dirty && s.status == 'SHARED')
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

/// The admin decides who may make and fill tables (besides the admin).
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
