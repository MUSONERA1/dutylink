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
import 'table_grid.dart';

DateTime _utcDay(DateTime d) => DateTime.utc(d.year, d.month, d.day);

/// "Week of Nov 30", "Nov 30 – Dec 9" or "Nov 30".
String periodLabel(
  BuildContext context,
  TableLayout layout,
  DateTime start,
  DateTime end,
) {
  final l10n = AppLocalizations.of(context);
  final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());
  if (layout.periodDays == 7 && layout.startMonday) {
    return l10n.weekTableWeekOf(fmt.format(start));
  }
  if (layout.periodDays == 1) return fmt.format(start);
  return l10n.weekTablePeriod(fmt.format(start), fmt.format(end));
}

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
    String describe(Roster r) => [
      l10n.tableSize(r.layout.rows, r.layout.cols),
      r.layout.periodDays == 7 && r.layout.startMonday
          ? l10n.tableWeekly
          : l10n.tableEveryDays(r.layout.periodDays),
      if (r.lastSharedStart != null)
        l10n.weekTableLastShared(
          periodLabel(
            context,
            r.layout,
            r.lastSharedStart!,
            r.lastSharedEnd ?? r.lastSharedStart!,
          ),
        ),
    ].join(' · ');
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
                          leading: const Icon(
                            Icons.table_chart_outlined,
                            color: navy,
                          ),
                          title: Text(r.name),
                          subtitle: Text(describe(r)),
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

/// One sheet of a table, drawn as the table itself. The people allowed tap a place to fill it (from its
/// data, with members, or by typing), fill it automatically (fair and random), copy a past sheet, or
/// move and swap what places hold; then save it and share it with the group, with each person placed,
/// or both. Members see the shared sheets.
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
  late DateTime _start = _utcDay(widget.today ?? DateTime.now());
  Future<RosterSheet>? _load;
  String? _loadedFor;
  RosterSheet? _sheet;
  Map<String, List<String>>? _cells;
  List<SheetSummary> _saved = const [];
  bool _dirty = false;
  bool _busy = false;
  bool _swapping = false;

  /// The place and value picked to move or swap.
  ({String cell, String value})? _moving;

  /// The group's members (watched in build, so they are loaded when a place is filled).
  List<GroupMemberView> _members = const [];

  RostersApi get _api => ref.read(rostersApiProvider);

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  /// A short message; it replaces the one showing, so it is seen at once.
  void _tell(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _loadSaved() async {
    try {
      final list = await _api.sheets(widget.rosterId);
      if (mounted) setState(() => _saved = list);
    } catch (_) {
      // The list only helps to move between sheets; the sheet itself shows any error.
    }
  }

  void _ensureLoaded() {
    final key = _start.toIso8601String();
    if (_loadedFor == key) return;
    _loadedFor = key;
    _cells = null;
    _dirty = false;
    _moving = null;
    _load = _api.sheet(widget.rosterId, _start).then((s) {
      _sheet = s;
      _cells = {
        for (final e in s.cells.entries) e.key: [...e.value],
      };
      return s;
    });
  }

  void _open(DateTime start) => setState(() => _start = _utcDay(start));

  void _move(int by) {
    final s = _sheet;
    final days = s?.layout.periodDays ?? 7;
    _open((s?.periodStart ?? _start).add(Duration(days: days * by)));
  }

  Future<void> _pickStart() async {
    final s = _sheet;
    if (s == null) return;
    final now = _utcDay(widget.today ?? DateTime.now());
    final d = await showDatePicker(
      context: context,
      initialDate: s.periodStart,
      firstDate: now.subtract(const Duration(days: 730)),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (d != null) _open(d);
  }

  /// Filling one place: choosing from its data or the members, or typing.
  Future<void> _fill(RosterSheet s, int r, int c, LayoutCell place) async {
    final l10n = AppLocalizations.of(context);
    final key = TableLayout.key(r, c);
    if (place.source == FillSource.text) {
      final value = await showDialog<String>(
        context: context,
        builder: (_) => _TypeInPlace(
          initial: (_cells?[key] ?? const <String>[]).firstOrNull,
        ),
      );
      if (value == null) return;
      setState(() {
        if (value.isEmpty) {
          _cells!.remove(key);
        } else {
          _cells![key] = [value];
        }
        _dirty = true;
      });
      return;
    }
    final members = _members;
    final chosen = <String>{...?_cells?[key]};
    final people = place.source == FillSource.people;
    final pool = s.pool.isEmpty
        ? members
        : members.where((m) => s.pool.contains(m.userId)).toList();
    // Where each person already is on this row.
    final elsewhere = <String, String>{};
    for (final (fr, fc, other) in s.layout.fills) {
      if (fr != r || fc == c || other.source != FillSource.people) continue;
      for (final u in _cells?[TableLayout.key(fr, fc)] ?? const <String>[]) {
        elsewhere[u] = l10n.tableColumnNumber(fc + 1);
      }
    }
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          Widget option(String value, String label, {Widget? avatar}) =>
              CheckboxListTile(
                key: Key('cell-pick-$label'),
                secondary: avatar,
                title: Text(label),
                subtitle: elsewhere[value] == null
                    ? null
                    : Text(l10n.weekTableAlreadyIn(elsewhere[value]!)),
                value: chosen.contains(value),
                onChanged: chosen.contains(value) || chosen.length < place.max
                    ? (on) => setSheet(
                        () => on == true
                            ? chosen.add(value)
                            : chosen.remove(value),
                      )
                    : null,
              );
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.8,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    title: Text(
                      people
                          ? l10n.weekTableChooseUpTo(place.max)
                          : l10n.weekTableChooseValues(place.max),
                      style: Theme.of(ctx).textTheme.titleMedium,
                    ),
                  ),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        if (people)
                          for (final m in pool)
                            option(
                              m.userId,
                              m.displayName,
                              avatar: AvatarView(
                                name: m.displayName,
                                photoPath: m.photoPath,
                                radius: 16,
                              ),
                            )
                        else
                          for (final v
                              in s.lists[place.listId] ?? const <String>[])
                            option(v, v),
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
          );
        },
      ),
    );
    if (done == true) {
      setState(() {
        if (chosen.isEmpty) {
          _cells!.remove(key);
        } else {
          _cells![key] = chosen.toList();
        }
        _dirty = true;
      });
    }
  }

  bool _sameKind(LayoutCell a, LayoutCell b) =>
      a.source == b.source && a.listId == b.listId;

  /// Move mode: pick a value, then the place it goes to (or the value it swaps with).
  Future<void> _moveTap(RosterSheet s, int r, int c, LayoutCell place) async {
    final l10n = AppLocalizations.of(context);
    final key = TableLayout.key(r, c);
    final values = _cells?[key] ?? const <String>[];
    final moving = _moving;
    if (moving == null) {
      if (values.isEmpty) {
        _tell(l10n.tableMoveFirst);
        return;
      }
      final value = values.length == 1
          ? values.first
          : await _choose(l10n.tableMoveWhich, {
              for (final v in values)
                'swap-choose-${s.show(place, v)}': (v, s.show(place, v)),
            });
      if (value != null) setState(() => _moving = (cell: key, value: value));
      return;
    }
    if (moving.cell == key) {
      setState(() => _moving = null);
      return;
    }
    final (fr, fc) = _parse(moving.cell);
    if (!_sameKind(s.layout.cellAt(fr, fc), place)) {
      _tell(l10n.tableMoveSameKind);
      return;
    }
    if (values.contains(moving.value)) {
      setState(() => _moving = null);
      return;
    }
    final String? target = values.isEmpty
        ? ''
        : await _choose(l10n.tableMoveWhere, {
            for (final v in values)
              'swap-with-${s.show(place, v)}': (
                v,
                l10n.tableSwapWith(s.show(place, v)),
              ),
            if (values.length < place.max)
              'swap-add-here': ('', l10n.tableAddHere),
          });
    if (target == null) return;
    setState(() {
      final from = _cells![moving.cell]!;
      final to = _cells!.putIfAbsent(key, () => []);
      if (target.isEmpty) {
        from.remove(moving.value);
        to.add(moving.value);
      } else {
        from[from.indexOf(moving.value)] = target;
        to[to.indexOf(target)] = moving.value;
      }
      if (from.isEmpty) _cells!.remove(moving.cell);
      _moving = null;
      _dirty = true;
    });
  }

  /// A choice among options (key → value and label).
  Future<String?> _choose(
    String title,
    Map<String, (String, String)> options,
  ) => showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Text(title, style: Theme.of(ctx).textTheme.titleMedium),
          ),
          for (final e in options.entries)
            ListTile(
              key: Key(e.key),
              title: Text(e.value.$2),
              onTap: () => Navigator.pop(ctx, e.value.$1),
            ),
        ],
      ),
    ),
  );

  static (int, int) _parse(String k) {
    final i = k.indexOf(':');
    return (int.parse(k.substring(0, i)), int.parse(k.substring(i + 1)));
  }

  Future<void> _replace(
    Future<Map<String, List<String>>> Function() how,
  ) async {
    setState(() => _busy = true);
    try {
      final cells = await how();
      setState(() {
        _cells = {
          for (final e in cells.entries) e.key: [...e.value],
        };
        _dirty = true;
        _moving = null;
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
                '${periodLabel(ctx, s.layout, p.periodStart, p.periodEnd)} · ${l10n.weekTableSheetFilled(p.filled)}',
              ),
            ),
        ],
      ),
    );
    if (from == null || !mounted) return;
    await _replace(
      () => _api.copyFrom(widget.rosterId, from.periodStart, s.periodStart),
    );
    if (mounted) _tell(l10n.weekTableCopied);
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
                  periodLabel(ctx, s.layout, p.periodStart, p.periodEnd),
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
    if (picked != null) _open(picked.periodStart);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final s = _sheet!;
    // Only what the places of the table hold now (a place taken away since is left out).
    final places = {
      for (final (r, c, _) in s.layout.fills) TableLayout.key(r, c),
    };
    final cells = {
      for (final e in (_cells ?? const <String, List<String>>{}).entries)
        if (places.contains(e.key) && e.value.isNotEmpty) e.key: e.value,
    };
    setState(() => _busy = true);
    try {
      await _api.saveSheet(widget.rosterId, s.periodStart, cells);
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
        _loadedFor = null; // load the saved sheet again
        _open(s.periodStart);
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

  /// What a cell shows on the sheet.
  Widget _show(
    BuildContext context,
    RosterSheet s,
    int r,
    int c,
    LayoutCell cell,
  ) {
    final l10n = AppLocalizations.of(context);
    if (cell.isDate) {
      return Text(
        DateFormat.MMMEd(
          Localizations.localeOf(context).toString(),
        ).format(s.dateOf(cell)),
      );
    }
    if (!cell.isFill) return Text(cell.text);
    final values = _cells?[TableLayout.key(r, c)] ?? const <String>[];
    return Text(
      values.isEmpty
          ? (s.canEdit ? l10n.tableTapToFill : '')
          : values.map((v) => s.show(cell, v)).join(', '),
      key: Key('cell-text-$r-$c'),
      style: values.isEmpty
          ? const TextStyle(color: borderSoft, fontStyle: FontStyle.italic)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    _ensureLoaded();
    _members =
        ref.watch(groupMembersProvider(widget.groupId)).valueOrNull ?? const [];
    return FutureBuilder<RosterSheet>(
      future: _load,
      builder: (context, snap) {
        final s = snap.connectionState == ConnectionState.done
            ? snap.data
            : null;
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
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('roster-week-prev'),
                      tooltip: l10n.weekTablePrevPeriod,
                      onPressed: () => _move(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: InkWell(
                        key: const Key('roster-dates'),
                        onTap: s == null ? null : _pickStart,
                        child: Text(
                          s == null
                              ? ''
                              : periodLabel(
                                  context,
                                  s.layout,
                                  s.periodStart,
                                  s.periodEnd,
                                ),
                          key: const Key('roster-week-label'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('roster-week-next'),
                      tooltip: l10n.weekTableNextPeriod,
                      onPressed: () => _move(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
              if (s != null)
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
              if (s != null && s.canEdit) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Text(
                    _swapping ? l10n.weekTableSwapHelp : l10n.weekTableFillHelp,
                    key: const Key('roster-help'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      OutlinedButton.icon(
                        key: const Key('roster-auto'),
                        style: compactButton,
                        onPressed: _busy || _swapping
                            ? null
                            : () => _replace(
                                () => _api.autoFill(
                                  widget.rosterId,
                                  s.periodStart,
                                ),
                              ),
                        icon: const Icon(Icons.shuffle),
                        label: Text(l10n.weekTableAuto),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        key: const Key('roster-copy'),
                        style: compactButton,
                        onPressed: _busy || _swapping ? null : _copy,
                        icon: const Icon(Icons.content_copy),
                        label: Text(l10n.weekTableCopy),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        key: const Key('roster-swap'),
                        style: compactButton,
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                _swapping = !_swapping;
                                _moving = null;
                              }),
                        icon: Icon(_swapping ? Icons.check : Icons.swap_horiz),
                        label: Text(
                          _swapping
                              ? l10n.weekTableSwapStop
                              : l10n.weekTableSwap,
                        ),
                      ),
                      const SizedBox(width: 8),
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
                ),
              ],
              const SizedBox(height: 6),
              Expanded(
                child: snap.connectionState != ConnectionState.done
                    ? const Center(child: CircularProgressIndicator())
                    : snap.hasError
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(groupErrorMessage(l10n, snap.error!)),
                      )
                    : (!s!.canEdit && s.status != 'SHARED')
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          l10n.weekTableNotShared,
                          key: const Key('roster-not-shared'),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: borderSoft),
                        ),
                        child: TableGrid(
                          layout: s.layout,
                          highlight: (r, c) =>
                              _moving?.cell == TableLayout.key(r, c),
                          onTap: !s.canEdit
                              ? null
                              : (r, c) {
                                  final cell = s.layout.cellAt(r, c);
                                  if (!cell.isFill) return;
                                  if (_swapping) {
                                    _moveTap(s, r, c, cell);
                                  } else {
                                    _fill(s, r, c, cell);
                                  }
                                },
                          content: (context, r, c, cell) =>
                              _show(context, s, r, c, cell),
                        ),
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

/// Writing in a place typed by hand. Gives the text, '' to clear it, or null when closed.
class _TypeInPlace extends StatefulWidget {
  const _TypeInPlace({this.initial});

  final String? initial;

  @override
  State<_TypeInPlace> createState() => _TypeInPlaceState();
}

class _TypeInPlaceState extends State<_TypeInPlace> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.tableTypeHere),
      content: TextField(
        key: const Key('text-place'),
        controller: _text,
        autofocus: true,
        maxLength: 200,
        maxLines: 3,
        minLines: 1,
      ),
      actions: [
        TextButton(
          key: const Key('text-place-clear'),
          onPressed: () => Navigator.pop(context, ''),
          child: Text(l10n.weekTableClear),
        ),
        FilledButton(
          key: const Key('text-place-save'),
          style: compactButton,
          onPressed: () => Navigator.pop(context, _text.text.trim()),
          child: Text(l10n.weekTableDone),
        ),
      ],
    );
  }
}
