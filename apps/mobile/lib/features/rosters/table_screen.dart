import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/groups_models.dart';
import 'rosters_api.dart';
import 'table_grid.dart';

String _dayName(BuildContext context, int dow) => DateFormat(
  'EEE',
  Localizations.localeOf(context).toString(),
).format(DateTime.utc(2024, 1, dow)); // 1 Jan 2024 was a Monday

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

/// A table on one screen, like a table in a word processor that is filled like a sheet of paper.
///
/// The table is on top. Tapping a cell opens its panel below: in a title cell, write the title (or
/// show a date of the sheet); in any other cell, check values from the table's data, its members, or
/// write: what is checked shows in the cell at once, and the arrows go to the next cell. The Layout,
/// Style and Table tabs of the panel change the table itself (rows, columns, merged cells, styles,
/// days of a sheet, who may be placed). Each saved copy is a sheet for its days: filled by hand,
/// automatically, or from a past sheet, then shared. Members see the shared sheets.
class TableScreen extends ConsumerStatefulWidget {
  const TableScreen({
    super.key,
    required this.groupId,
    this.rosterId,
    this.today,
  });

  final String groupId;

  /// The table, or null to make a new one.
  final String? rosterId;

  /// Fixed "today" for tests.
  final DateTime? today;

  @override
  ConsumerState<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends ConsumerState<TableScreen> {
  late String? _rosterId = widget.rosterId;
  String _name = '';
  TableLayout? _layout;
  List<String> _pool = const [];
  bool _canEdit = true;
  late DateTime _start = _utcDay(widget.today ?? DateTime.now());
  RosterSheet? _sheet;
  Map<String, List<String>> _cells = {};
  bool _layoutDirty = false;
  bool _cellsDirty = false;
  final _undo = <(TableLayout, Map<String, List<String>>)>[];
  GridRect? _sel;
  (int, int) _from = (0, 0);
  bool _extend = false;
  String _panel = 'fill';

  /// The data the fill panel shows: '@DATA' (the table's own), '@PEOPLE', '@TEXT', or the id of a
  /// data list of the group (older tables).
  String? _source;
  bool _swapping = false;
  ({String cell, String value})? _moving;
  List<SheetSummary> _saved = const [];
  bool _busy = false;
  bool _loading = false;
  Object? _error;
  final _write = TextEditingController();
  final _title = TextEditingController();
  final _add = TextEditingController();

  RostersApi get _api => ref.read(rostersApiProvider);

  @override
  void initState() {
    super.initState();
    if (_rosterId != null) {
      _reload();
      _loadSaved();
    }
  }

  @override
  void dispose() {
    _write.dispose();
    _title.dispose();
    _add.dispose();
    super.dispose();
  }

  /// A short message; it replaces the one showing, so it is seen at once.
  void _tell(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  DateTime get _periodStart =>
      _sheet?.periodStart ?? (_layout!.startMonday ? mondayOf(_start) : _start);

  DateTime get _periodEnd =>
      _sheet?.periodEnd ??
      _periodStart.add(Duration(days: _layout!.periodDays - 1));

  bool get _dirty => _layoutDirty || _cellsDirty;

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final s = await _api.sheet(_rosterId!, _start);
      if (!mounted) return;
      setState(() {
        _sheet = s;
        _name = s.name;
        _layout = s.layout;
        _pool = s.pool;
        _canEdit = s.canEdit;
        _cells = {
          for (final e in s.cells.entries) e.key: [...e.value],
        };
        _layoutDirty = false;
        _cellsDirty = false;
        _undo.clear();
        _sel = null;
        _moving = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadSaved() async {
    if (_rosterId == null) return;
    try {
      final list = await _api.sheets(_rosterId!);
      if (mounted) setState(() => _saved = list);
    } catch (_) {
      // The list only helps to move between sheets.
    }
  }

  /// Leaving unsaved changes is asked first.
  Future<bool> _mayLeave() async {
    if (!_dirty) return true;
    final l10n = AppLocalizations.of(context);
    return confirm(
      context,
      title: l10n.tableUnsavedTitle,
      body: l10n.tableUnsavedBody,
      confirmLabel: l10n.tableLeave,
      destructive: true,
    );
  }

  Future<void> _open(DateTime start) async {
    if (!await _mayLeave()) return;
    _start = _utcDay(start);
    if (_rosterId == null) {
      setState(() {
        _cells = {};
        _cellsDirty = false;
      });
    } else {
      await _reload();
    }
  }

  // ------------------------------------------------------------------ changes

  void _remember() => _undo.add((
    _layout!,
    {
      for (final e in _cells.entries) e.key: [...e.value],
    },
  ));

  void _change(TableLayout Function(TableLayout l) f, {GridRect? select}) {
    final l10n = AppLocalizations.of(context);
    try {
      final after = f(_layout!);
      setState(() {
        _remember();
        _layout = after;
        _layoutDirty = true;
        final s = select ?? _sel;
        if (s != null) {
          _sel = after.expand(
            GridRect(
              s.top.clamp(0, after.rows - 1),
              s.left.clamp(0, after.cols - 1),
              s.bottom.clamp(0, after.rows - 1),
              s.right.clamp(0, after.cols - 1),
            ),
          );
        }
      });
    } on LayoutError catch (e) {
      _tell(switch (e.reason) {
        'max-rows' => l10n.tableMaxRows(TableLayout.maxRows),
        'max-cols' => l10n.tableMaxCols(TableLayout.maxCols),
        'last-row' => l10n.tableLastRow,
        'last-col' => l10n.tableLastCol,
        _ => l10n.tableHeaderMerge,
      });
    }
  }

  void _select(int r, int c) {
    final l = _layout!;
    if (_extend) {
      setState(
        () => _sel = l.expand(GridRect.between(_from.$1, _from.$2, r, c)),
      );
      return;
    }
    final (ar, ac) = l.anchorOf(r, c);
    final cell = l.cellAt(ar, ac);
    final key = TableLayout.key(ar, ac);
    setState(() {
      _sel = l.expand(GridRect(ar, ac, ar, ac));
      _from = (ar, ac);
      _title.text = cell.isText ? cell.text : '';
      _write.text = cell.isFill && cell.source == FillSource.text
          ? (_cells[key] ?? const <String>[]).firstOrNull ?? ''
          : '';
      _source = _sourceFor(ar, ac);
      if (_panel != 'layout' && _panel != 'style' && _panel != 'table') {
        _panel = 'fill';
      }
    });
  }

  /// The data shown first for a cell: what it holds, else what its column holds, else the table's
  /// data.
  String _sourceFor(int r, int c) {
    final l = _layout!;
    final place = l.cellAt(r, c).isFill ? l.cellAt(r, c) : l.columnPlace(c);
    if (place != null) {
      return place.source == FillSource.list
          ? place.listId ?? '@${FillSource.data}'
          : '@${place.source}';
    }
    return '@${FillSource.data}';
  }

  /// Moves the selection to the next cell (by [dr] rows and [dc] columns).
  void _step(int dr, int dc) {
    final l = _layout!;
    final s = _sel;
    if (s == null) return;
    var r = dr > 0 ? s.bottom + 1 : (dr < 0 ? s.top - 1 : s.top);
    var c = dc > 0 ? s.right + 1 : (dc < 0 ? s.left - 1 : s.left);
    if (r < 0 || c < 0 || r >= l.rows || c >= l.cols) return;
    _extend = false;
    _select(r, c);
  }

  (String, String?) _parseSource(String s) =>
      s.startsWith('@') ? (s.substring(1), null) : (FillSource.list, s);

  /// Checking or unchecking a value: the cell becomes a place of that data (and the empty cells of
  /// its column too), and what is checked shows in it at once.
  void _toggle(int r, int c, String value, bool on) {
    final (source, listId) = _parseSource(_source!);
    final key = TableLayout.key(r, c);
    final place = _layout!.cellAt(r, c);
    final same =
        place.isFill && place.source == source && place.listId == listId;
    if (on && same && (_cells[key]?.length ?? 0) >= place.max) {
      _tell(AppLocalizations.of(context).tableCellFull(place.max));
      return;
    }
    setState(() {
      _remember();
      final cell = _layout!.cellAt(r, c);
      if (!cell.isFill || cell.source != source || cell.listId != listId) {
        _layout = _layout!
            .setCells(
              [(r, c)],
              (old, _) => LayoutCell(
                type: CellType.fill,
                source: source,
                listId: listId,
                max: 20,
                pick: old.isFill ? old.pick : 1,
                bold: old.bold,
                shade: old.shade,
                align: old.align,
              ),
            )
            .fillColumn(c, source, listId);
        _layoutDirty = true;
        _cells.remove(key);
      }
      final values = _cells.putIfAbsent(key, () => []);
      if (on) {
        if (!values.contains(value)) values.add(value);
      } else {
        values.remove(value);
      }
      if (values.isEmpty) _cells.remove(key);
      _cellsDirty = true;
    });
  }

  /// What is typed in the fill panel joins the table's data (when it is new) and is checked in the
  /// cell at once.
  void _addData(int r, int c) {
    final v = _add.text.trim();
    if (v.isEmpty) return;
    final l = _layout!;
    final same = l.dataLike(v);
    if (same == null && l.data.length >= TableLayout.maxData) {
      _tell(AppLocalizations.of(context).tableDataTooMany(TableLayout.maxData));
      return;
    }
    _add.clear();
    if (same == null) {
      setState(() {
        _layout = l.withData([...l.data, v]);
        _layoutDirty = true;
      });
    }
    _source = '@${FillSource.data}';
    final key = TableLayout.key(r, c);
    final cell = _layout!.cellAt(r, c);
    final holds = cell.isFill && cell.source == FillSource.data;
    if (!(holds && (_cells[key]?.contains(same ?? v) ?? false))) {
      _toggle(r, c, same ?? v, true);
    }
  }

  /// The table's data, one value per line: a value taken out leaves the cells holding it.
  Future<void> _editData() async {
    final next = await showDialog<List<String>>(
      context: context,
      builder: (_) => _DataDialog(values: _layout!.data),
    );
    if (next == null || !mounted) return;
    final gone = _layout!.data.where((v) => !next.contains(v)).toSet();
    setState(() {
      _remember();
      _layout = _layout!.withData(next);
      _layoutDirty = true;
      for (final (r, c, cell) in _layout!.fills) {
        if (cell.source != FillSource.data) continue;
        final k = TableLayout.key(r, c);
        final values = _cells[k];
        if (values == null || !values.any(gone.contains)) continue;
        values.removeWhere(gone.contains);
        if (values.isEmpty) _cells.remove(k);
        _cellsDirty = true;
      }
    });
  }

  void _writeIn(int r, int c, String text) {
    final key = TableLayout.key(r, c);
    setState(() {
      final cell = _layout!.cellAt(r, c);
      if (!cell.isFill || cell.source != FillSource.text) {
        _remember();
        _layout = _layout!.setCells(
          [(r, c)],
          (old, _) => LayoutCell(
            type: CellType.fill,
            source: FillSource.text,
            max: 1,
            bold: old.bold,
            shade: old.shade,
            align: old.align,
          ),
        );
        _layoutDirty = true;
      }
      if (text.trim().isEmpty) {
        _cells.remove(key);
      } else {
        _cells[key] = [text.trim()];
      }
      _cellsDirty = true;
    });
  }

  void _clearCell(int r, int c) {
    setState(() {
      _remember();
      _cells.remove(TableLayout.key(r, c));
      _cellsDirty = true;
      _write.clear();
    });
  }

  // ------------------------------------------------------------------ the sheet

  Future<void> _replace(
    Future<Map<String, List<String>>> Function() how,
  ) async {
    setState(() => _busy = true);
    try {
      final cells = await how();
      setState(() {
        _remember();
        _cells = {
          for (final e in cells.entries) e.key: [...e.value],
        };
        _cellsDirty = true;
        _moving = null;
      });
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _autoFill() async {
    final l10n = AppLocalizations.of(context);
    if (_layoutDirty || _rosterId == null) {
      _tell(l10n.tableSaveFirst);
      return;
    }
    await _replace(() => _api.autoFill(_rosterId!, _periodStart));
  }

  Future<void> _copy() async {
    final l10n = AppLocalizations.of(context);
    if (_rosterId == null) {
      _tell(l10n.weekTableNoPastSheets);
      return;
    }
    await _loadSaved();
    if (!mounted) return;
    final past = _saved.where((x) => x.periodStart != _periodStart).toList();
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
                '${periodLabel(ctx, _layout!, p.periodStart, p.periodEnd)} · ${l10n.weekTableSheetFilled(p.filled)}',
              ),
            ),
        ],
      ),
    );
    if (from == null || !mounted) return;
    await _replace(
      () => _api.copyFrom(_rosterId!, from.periodStart, _periodStart),
    );
    if (mounted) _tell(l10n.weekTableCopied);
  }

  Future<void> _history() async {
    final l10n = AppLocalizations.of(context);
    await _loadSaved();
    if (!mounted) return;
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
                  periodLabel(ctx, _layout!, p.periodStart, p.periodEnd),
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
    if (picked != null) await _open(picked.periodStart);
  }

  Future<String?> _askName() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: _name),
    );
    return name == null || name.isEmpty ? null : name;
  }

  Future<void> _rename() async {
    final name = await _askName();
    if (name != null && mounted) {
      setState(() {
        _name = name;
        _layoutDirty = true;
      });
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_name.isEmpty) {
      final name = await _askName();
      if (name == null || !mounted) return;
      _name = name;
    }
    final l = _layout!;
    final start = _periodStart;
    final places = {for (final (r, c, _) in l.fills) TableLayout.key(r, c)};
    final cells = {
      for (final e in _cells.entries)
        if (places.contains(e.key) && e.value.isNotEmpty) e.key: e.value,
    };
    setState(() => _busy = true);
    try {
      if (_rosterId == null) {
        _rosterId = await _api.create(
          widget.groupId,
          name: _name,
          layout: l,
          pool: _pool,
        );
      } else if (_layoutDirty) {
        await _api.update(_rosterId!, name: _name, layout: l, pool: _pool);
      }
      await _api.saveSheet(_rosterId!, start, cells);
      _layoutDirty = false;
      _cellsDirty = false;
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
          _rosterId!,
          start,
          group: share != 'people',
          people: share != 'group',
        );
      }
      ref.invalidate(rostersProvider(widget.groupId));
      await _loadSaved();
      if (mounted) {
        _start = start;
        await _reload();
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

  Future<void> _pickStart() async {
    final now = _utcDay(widget.today ?? DateTime.now());
    final d = await showDatePicker(
      context: context,
      initialDate: _periodStart,
      firstDate: now.subtract(const Duration(days: 730)),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (d != null) await _open(d);
  }

  // ------------------------------------------------------------------ moving and swapping

  bool _sameKind(LayoutCell a, LayoutCell b) =>
      a.source == b.source && a.listId == b.listId;

  Future<void> _moveTap(int r, int c) async {
    final l10n = AppLocalizations.of(context);
    final l = _layout!;
    final place = l.cellAt(r, c);
    if (l.isTitle(r, c) || !place.isFill) return;
    final key = TableLayout.key(r, c);
    final values = _cells[key] ?? const <String>[];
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
                'swap-choose-${_show(place, v)}': (v, _show(place, v)),
            });
      if (value != null) setState(() => _moving = (cell: key, value: value));
      return;
    }
    if (moving.cell == key) {
      setState(() => _moving = null);
      return;
    }
    final i = moving.cell.indexOf(':');
    final from = l.cellAt(
      int.parse(moving.cell.substring(0, i)),
      int.parse(moving.cell.substring(i + 1)),
    );
    if (!_sameKind(from, place)) {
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
              'swap-with-${_show(place, v)}': (
                v,
                l10n.tableSwapWith(_show(place, v)),
              ),
            if (values.length < place.max)
              'swap-add-here': ('', l10n.tableAddHere),
          });
    if (target == null) return;
    setState(() {
      _remember();
      final a = _cells[moving.cell]!;
      final b = _cells.putIfAbsent(key, () => []);
      if (target.isEmpty) {
        a.remove(moving.value);
        b.add(moving.value);
      } else {
        a[a.indexOf(moving.value)] = target;
        b[b.indexOf(target)] = moving.value;
      }
      if (a.isEmpty) _cells.remove(moving.cell);
      _moving = null;
      _cellsDirty = true;
    });
  }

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

  // ------------------------------------------------------------------ drawing

  Map<String, String> get _names => {
    ...?_sheet?.names,
    for (final m
        in ref.read(groupMembersProvider(widget.groupId)).valueOrNull ??
            const <GroupMemberView>[])
      m.userId: m.displayName,
  };

  String _show(LayoutCell place, String value) =>
      place.source == FillSource.people ? (_names[value] ?? '…') : value;

  Widget _cellView(BuildContext context, int r, int c, LayoutCell cell) {
    final l = _layout!;
    if (cell.isDate) {
      return Text(
        DateFormat.MMMEd(
          Localizations.localeOf(context).toString(),
        ).format(_periodStart.add(Duration(days: cell.day))),
        key: Key('cell-text-$r-$c'),
      );
    }
    if (l.isTitle(r, c)) {
      return Text(cell.text, key: Key('cell-text-$r-$c'));
    }
    final values = _cells[TableLayout.key(r, c)] ?? const <String>[];
    if (values.isEmpty) {
      return _canEdit
          ? Icon(
              Icons.add,
              key: Key('cell-empty-$r-$c'),
              size: 16,
              color: borderSoft,
            )
          : const SizedBox.shrink();
    }
    return Text(
      values.map((v) => _show(cell, v)).join(', '),
      key: Key('cell-text-$r-$c'),
      style: const TextStyle(color: navy, fontWeight: FontWeight.w600),
    );
  }

  Widget _tool(
    String id,
    IconData icon,
    String label,
    VoidCallback? onTap, {
    bool on = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: InkWell(
      key: Key('tool-$id'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 74,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: on ? navy.withValues(alpha: 0.12) : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: onTap == null ? borderSoft : navy),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                fontSize: 11,
                color: onTap == null ? borderSoft : textDark,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _tools(List<Widget> tools) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    child: Row(children: tools),
  );

  /// Where the cell is: the titles of its row and of its column.
  String _whereIs(int r, int c) {
    final l = _layout!;
    String text(int rr, int cc) {
      final cell = l.cellAt(rr, cc);
      if (cell.isDate) {
        return DateFormat.MMMEd(
          Localizations.localeOf(context).toString(),
        ).format(_periodStart.add(Duration(days: cell.day)));
      }
      return cell.isText ? cell.text : '';
    }

    final parts = <String>[];
    final seen = <(int, int)>{};
    for (var cc = 0; cc < c; cc++) {
      final a = l.anchorOf(r, cc);
      if (seen.add(a) && l.isTitle(a.$1, a.$2)) parts.add(text(a.$1, a.$2));
    }
    for (var rr = 0; rr < r; rr++) {
      final a = l.anchorOf(rr, c);
      if (seen.add(a) && l.isTitle(a.$1, a.$2)) parts.add(text(a.$1, a.$2));
    }
    final named = parts.where((p) => p.isNotEmpty).toList();
    return named.isEmpty
        ? AppLocalizations.of(context).tableCellAt(r + 1, c + 1)
        : named.join(' · ');
  }

  Widget _fillPanel(AppLocalizations l10n) {
    final l = _layout!;
    final s = _sel!;
    if (!s.isSingle && l.anchorsIn(s).length > 1) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Text(l10n.tableManySelected, key: const Key('panel-many')),
      );
    }
    final (r, c) = (s.top, s.left);
    final cell = l.cellAt(r, c);
    final arrows = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (id, icon, dr, dc) in [
          ('left', Icons.keyboard_arrow_left, 0, -1),
          ('up', Icons.keyboard_arrow_up, -1, 0),
          ('down', Icons.keyboard_arrow_down, 1, 0),
          ('right', Icons.keyboard_arrow_right, 0, 1),
        ])
          IconButton(
            key: Key('go-$id'),
            visualDensity: VisualDensity.compact,
            tooltip: l10n.tableNextCell,
            onPressed: () => _step(dr, dc),
            icon: Icon(icon),
          ),
      ],
    );
    final header = Row(
      children: [
        Expanded(
          child: Text(
            _whereIs(r, c),
            key: const Key('panel-where'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, color: navy),
          ),
        ),
        arrows,
      ],
    );
    if (l.isTitle(r, c) || (r < l.headerRows || c < l.headerCols)) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 4, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            header,
            if (cell.isDate)
              CountStepper(
                id: 'title-day',
                label: l10n.tableDayOfSheet(cell.day + 1),
                value: cell.day + 1,
                min: 1,
                max: l.periodDays,
                onChanged: (v) => _change(
                  (x) => x.setCells([
                    (r, c),
                  ], (old, _) => old.copyWith(day: v - 1)),
                ),
              )
            else
              TextField(
                key: const Key('title-text'),
                controller: _title,
                maxLength: 200,
                decoration: InputDecoration(
                  labelText: l10n.tableTitleText,
                  counterText: '',
                  isDense: true,
                ),
                onChanged: (v) => setState(() {
                  _layout = _layout!.setCells(
                    [(r, c)],
                    (old, _) => LayoutCell(
                      text: v,
                      bold: old.bold,
                      shade: old.shade,
                      align: old.align,
                    ),
                  );
                  _layoutDirty = true;
                }),
              ),
            SwitchListTile(
              key: const Key('title-date'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(l10n.tableShowDate),
              value: cell.isDate,
              onChanged: (on) => _change(
                (x) => x.setCells(
                  [(r, c)],
                  (old, _) => on
                      ? LayoutCell(
                          type: CellType.date,
                          bold: old.bold,
                          shade: old.shade,
                          align: old.align,
                        )
                      : LayoutCell(
                          bold: old.bold,
                          shade: old.shade,
                          align: old.align,
                        ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    final lists =
        ref.watch(rosterListsProvider(widget.groupId)).valueOrNull ??
        const <RosterList>[];
    final members =
        ref.watch(groupMembersProvider(widget.groupId)).valueOrNull ??
        const <GroupMemberView>[];
    final pool = _pool.isEmpty
        ? members
        : members.where((m) => _pool.contains(m.userId)).toList();
    final source = _source ?? _sourceFor(r, c);
    final key = TableLayout.key(r, c);
    final values = _cells[key] ?? const <String>[];
    final holds =
        cell.isFill &&
        '${cell.source == FillSource.list ? cell.listId : '@${cell.source}'}' ==
            source;
    final (src, listId) = _parseSource(source);
    // Data lists of the group only show for a table that already uses one.
    final usesLists =
        l.fills.any((f) => f.$3.source == FillSource.list) ||
        src == FillSource.list;
    final options = <(String, String)>[
      if (src == FillSource.data)
        for (final v in l.data) (v, v)
      else if (src == FillSource.people)
        for (final m in pool) (m.userId, m.displayName)
      else if (src == FillSource.list)
        for (final v
            in lists.where((x) => x.id == listId).firstOrNull?.items ??
                const <String>[])
          (v, v),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 4, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    key: const Key('source-data'),
                    avatar: const Icon(Icons.checklist_rounded, size: 16),
                    label: Text(l10n.tableData),
                    selected: source == '@${FillSource.data}',
                    onSelected: (_) =>
                        setState(() => _source = '@${FillSource.data}'),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    key: const Key('source-people'),
                    avatar: const Icon(Icons.group_outlined, size: 16),
                    label: Text(l10n.tableMembers),
                    selected: source == '@${FillSource.people}',
                    onSelected: (_) =>
                        setState(() => _source = '@${FillSource.people}'),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    key: const Key('source-write'),
                    avatar: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(l10n.tableWrite),
                    selected: source == '@${FillSource.text}',
                    onSelected: (_) =>
                        setState(() => _source = '@${FillSource.text}'),
                  ),
                ),
                if (usesLists)
                  for (final x in lists)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        key: Key('source-${x.name}'),
                        avatar: const Icon(Icons.dataset_outlined, size: 16),
                        label: Text(x.name),
                        selected: source == x.id,
                        onSelected: (_) => setState(() => _source = x.id),
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (src == FillSource.text)
            TextField(
              key: const Key('write-text'),
              controller: _write,
              maxLength: 200,
              minLines: 1,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.tableWriteHere,
                counterText: '',
                isDense: true,
              ),
              onChanged: (v) => _writeIn(r, c, v),
            )
          else if (options.isEmpty)
            Text(
              switch (src) {
                FillSource.people => l10n.tableNoMembers,
                FillSource.data => l10n.tableDataEmpty,
                _ => l10n.tableNoValues,
              },
              key: const Key('panel-no-values'),
              style: const TextStyle(color: textMuted),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 132),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final (value, label) in options)
                      FilterChip(
                        key: Key('check-$label'),
                        label: Text(label),
                        showCheckmark: true,
                        selected: holds && values.contains(value),
                        onSelected: (on) => _toggle(r, c, value, on),
                      ),
                  ],
                ),
              ),
            ),
          if (src == FillSource.data)
            Padding(
              padding: const EdgeInsets.only(top: 6, right: 8),
              child: TextField(
                key: const Key('data-add'),
                controller: _add,
                maxLength: TableLayout.maxDataLength,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: l10n.tableDataAddHint,
                  counterText: '',
                  isDense: true,
                  prefixIcon: const Icon(Icons.add, size: 20),
                  suffixIcon: TextButton(
                    key: const Key('data-add-go'),
                    onPressed: () => _addData(r, c),
                    child: Text(l10n.tableDataAdd),
                  ),
                ),
                onSubmitted: (_) => _addData(r, c),
              ),
            ),
          Row(
            children: [
              if (cell.isFill && cell.source != FillSource.text)
                Expanded(
                  child: CountStepper(
                    id: 'pick',
                    label: l10n.tablePickAuto,
                    value: cell.pick,
                    min: 1,
                    max: cell.max,
                    onChanged: (v) => _change(
                      (x) => x.setCells([
                        (r, c),
                      ], (old, _) => old.copyWith(pick: v)),
                    ),
                  ),
                )
              else
                const Spacer(),
              TextButton.icon(
                key: const Key('cell-clear'),
                onPressed: values.isEmpty ? null : () => _clearCell(r, c),
                icon: const Icon(Icons.backspace_outlined, size: 18),
                label: Text(l10n.tableClearCell),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _columnHolds() async {
    final l10n = AppLocalizations.of(context);
    final lists =
        ref.read(rosterListsProvider(widget.groupId)).valueOrNull ??
        const <RosterList>[];
    final usesLists = _layout!.fills.any((f) => f.$3.source == FillSource.list);
    final picked = await _choose(l10n.tableColumnHolds, {
      'holds-data': ('@${FillSource.data}', l10n.tableData),
      'holds-people': ('@${FillSource.people}', l10n.tableMembers),
      'holds-write': ('@${FillSource.text}', l10n.tableWrite),
      if (usesLists)
        for (final x in lists) 'holds-${x.name}': (x.id, x.name),
    });
    if (picked == null) return;
    final (source, listId) = _parseSource(picked);
    final s = _sel!;
    _change((x) {
      var y = x;
      for (var c = s.left; c <= s.right; c++) {
        y = y.fillColumn(c, source, listId, all: true);
      }
      return y;
    });
  }

  Future<void> _headers() async {
    final l10n = AppLocalizations.of(context);
    var hr = _layout!.headerRows;
    var hc = _layout!.headerCols;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(l10n.tableHeaders),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.tableHeadersHelp),
              CountStepper(
                id: 'header-rows',
                label: l10n.tableHeaderRows,
                value: hr,
                min: 0,
                max: _layout!.rows - 1,
                onChanged: (v) => set(() => hr = v),
              ),
              CountStepper(
                id: 'header-cols',
                label: l10n.tableHeaderCols,
                value: hc,
                min: 0,
                max: _layout!.cols - 1,
                onChanged: (v) => set(() => hc = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('headers-ok'),
              style: compactButton,
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.weekTableDone),
            ),
          ],
        ),
      ),
    );
    if (ok == true) _change((l) => l.withHeaders(hr, hc));
  }

  Future<void> _period() async {
    final l10n = AppLocalizations.of(context);
    var days = _layout!.periodDays;
    var monday = _layout!.startMonday;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(l10n.tablePeriod),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.tablePeriodHelp),
              CountStepper(
                id: 'period-days',
                label: l10n.tablePeriodDays,
                value: days,
                min: 1,
                max: 62,
                onChanged: (v) => set(() => days = v),
              ),
              SwitchListTile(
                key: const Key('period-monday'),
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.tablePeriodMonday),
                value: monday,
                onChanged: (v) => set(() => monday = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('period-ok'),
              style: compactButton,
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.weekTableDone),
            ),
          ],
        ),
      ),
    );
    if (ok == true) _change((l) => l.withPeriod(days, monday));
  }

  Future<void> _people() async {
    final l10n = AppLocalizations.of(context);
    final members = await ref.read(groupMembersProvider(widget.groupId).future);
    if (!mounted) return;
    final chosen = {..._pool};
    var everyone = _pool.isEmpty;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(l10n.weekTableWho),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                key: const Key('people-everyone'),
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.weekTableEveryone),
                value: everyone,
                onChanged: (v) => set(() => everyone = v),
              ),
              if (!everyone)
                for (final m in members)
                  CheckboxListTile(
                    key: Key('people-${m.displayName}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(m.displayName),
                    value: chosen.contains(m.userId),
                    onChanged: (on) => set(
                      () => on == true
                          ? chosen.add(m.userId)
                          : chosen.remove(m.userId),
                    ),
                  ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('people-ok'),
              style: compactButton,
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.weekTableDone),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      setState(() {
        _pool = everyone ? [] : chosen.toList();
        _layoutDirty = true;
      });
    }
  }

  Future<void> _deleteTable() async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.weekTableDeleteTitle(_name),
      body: l10n.weekTableDeleteBody,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await _api.delete(_rosterId!);
      ref.invalidate(rostersProvider(widget.groupId));
      if (mounted) context.go('/groups/${widget.groupId}/tables');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  List<Widget> _layoutTools(AppLocalizations l10n) {
    final l = _layout!;
    final s = _sel!;
    final mergesIn = l.merges.where((m) => s.holds(m)).toList();
    final onlyOneMerge =
        mergesIn.length == 1 &&
        GridRect(
              mergesIn.first.row,
              mergesIn.first.col,
              mergesIn.first.bottom,
              mergesIn.first.right,
            ) ==
            s;
    return [
      _tool(
        'select-more',
        Icons.select_all,
        l10n.tableSelectMore,
        () => setState(() {
          _extend = !_extend;
          _from = (s.top, s.left);
        }),
        on: _extend,
      ),
      _tool(
        'row-above',
        Icons.vertical_align_top,
        l10n.tableRowAbove,
        () => _change(
          (x) => x.insertRow(s.top),
          select: GridRect(s.top, s.left, s.top, s.left),
        ),
      ),
      _tool(
        'row-below',
        Icons.vertical_align_bottom,
        l10n.tableRowBelow,
        () => _change(
          (x) => x.insertRow(s.bottom + 1),
          select: GridRect(s.bottom + 1, s.left, s.bottom + 1, s.left),
        ),
      ),
      _tool(
        'col-left',
        Icons.keyboard_tab_rounded,
        l10n.tableColLeft,
        () => _change(
          (x) => x.insertCol(s.left),
          select: GridRect(s.top, s.left, s.top, s.left),
        ),
      ),
      _tool(
        'col-right',
        Icons.start,
        l10n.tableColRight,
        () => _change(
          (x) => x.insertCol(s.right + 1),
          select: GridRect(s.top, s.right + 1, s.top, s.right + 1),
        ),
      ),
      _tool(
        'merge',
        Icons.call_merge,
        l10n.tableMerge,
        s.isSingle || onlyOneMerge ? null : () => _change((x) => x.merge(s)),
      ),
      _tool(
        'split',
        Icons.call_split,
        l10n.tableSplit,
        mergesIn.isEmpty
            ? null
            : () => _change((x) {
                var y = x;
                for (final m in mergesIn) {
                  y = y.split(m.row, m.col);
                }
                return y;
              }, select: GridRect(s.top, s.left, s.top, s.left)),
      ),
      _tool(
        'column-holds',
        Icons.dataset_outlined,
        l10n.tableColumnHolds,
        _columnHolds,
      ),
      _tool(
        'row-delete',
        Icons.delete_sweep_outlined,
        l10n.tableDeleteRows,
        () => _change((x) {
          var y = x;
          for (var r = s.bottom; r >= s.top; r--) {
            y = y.deleteRow(r);
          }
          return y;
        }, select: GridRect(s.top, s.left, s.top, s.left)),
      ),
      _tool(
        'col-delete',
        Icons.delete_outline,
        l10n.tableDeleteCols,
        () => _change((x) {
          var y = x;
          for (var c = s.right; c >= s.left; c--) {
            y = y.deleteCol(c);
          }
          return y;
        }, select: GridRect(s.top, s.left, s.top, s.left)),
      ),
    ];
  }

  List<Widget> _styleTools(AppLocalizations l10n) {
    final l = _layout!;
    final s = _sel!;
    final first = l.cellAt(s.top, s.left);
    final where = l.anchorsIn(s);
    void style(LayoutCell Function(LayoutCell c) f) =>
        _change((x) => x.setCells(where, (c, _) => f(c)));
    return [
      _tool(
        'bold',
        Icons.format_bold,
        l10n.tableBold,
        () => style((c) => c.copyWith(bold: !first.bold)),
        on: first.bold,
      ),
      _tool(
        'shade',
        Icons.format_color_fill,
        l10n.tableShade,
        () => style(
          (c) => switch (first.shade) {
            null => c.copyWith(shade: CellShade.soft),
            CellShade.soft => c.copyWith(shade: CellShade.navy),
            _ => c.copyWith(clearShade: true),
          },
        ),
        on: first.shade != null,
      ),
      _tool(
        'align',
        switch (first.align) {
          'c' => Icons.format_align_center,
          'r' => Icons.format_align_right,
          _ => Icons.format_align_left,
        },
        l10n.tableAlign,
        () => style(
          (c) => c.copyWith(
            align: switch (first.align) {
              'l' => 'c',
              'c' => 'r',
              _ => 'l',
            },
          ),
        ),
      ),
      _tool(
        'wider',
        Icons.unfold_more_double,
        l10n.tableWider,
        () => _change((x) {
          var y = x;
          for (var c = s.left; c <= s.right; c++) {
            y = y.setWidth(c, y.width(c) + 30);
          }
          return y;
        }),
      ),
      _tool(
        'narrower',
        Icons.unfold_less_double,
        l10n.tableNarrower,
        () => _change((x) {
          var y = x;
          for (var c = s.left; c <= s.right; c++) {
            y = y.setWidth(c, y.width(c) - 30);
          }
          return y;
        }),
      ),
    ];
  }

  List<Widget> _tableTools(AppLocalizations l10n) {
    final isAdmin =
        ref
            .read(myGroupsProvider)
            .valueOrNull
            ?.where((g) => g.id == widget.groupId)
            .firstOrNull
            ?.isAdmin ??
        false;
    return [
      _tool(
        'rename',
        Icons.drive_file_rename_outline,
        l10n.tableRename,
        _rename,
      ),
      _tool('period', Icons.date_range, l10n.tablePeriod, _period),
      _tool(
        'headers',
        Icons.view_compact_outlined,
        l10n.tableHeaders,
        _headers,
      ),
      _tool('people', Icons.groups_outlined, l10n.weekTableWho, _people),
      _tool('data', Icons.checklist_rounded, l10n.tableData, _editData),
      if (isAdmin)
        _tool(
          'makers',
          Icons.manage_accounts_outlined,
          l10n.weekTablesWhoCanMake,
          () => context.push('/groups/${widget.groupId}/tables/makers'),
        ),
      if (_rosterId != null)
        _tool(
          'delete',
          Icons.delete_forever_outlined,
          l10n.delete,
          _deleteTable,
        ),
    ];
  }

  Widget _panelView(AppLocalizations l10n) {
    final tabs = [
      ('fill', l10n.tableTabFill),
      ('layout', l10n.tableTabLayout),
      ('style', l10n.tableTabStyle),
      ('table', l10n.tableTabTable),
    ];
    return Material(
      color: white,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 4, 0),
              child: Row(
                children: [
                  for (final (id, label) in tabs)
                    Expanded(
                      child: InkWell(
                        key: Key('tab-$id'),
                        onTap: () => setState(() => _panel = id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: _panel == id ? navy : navBorder,
                                width: _panel == id ? 3 : 1,
                              ),
                            ),
                          ),
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _panel == id ? navy : textDark,
                              fontWeight: _panel == id
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  IconButton(
                    key: const Key('panel-close'),
                    tooltip: l10n.tableClosePanel,
                    onPressed: () => setState(() {
                      _sel = null;
                      _extend = false;
                    }),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            switch (_panel) {
              'layout' => _tools(_layoutTools(l10n)),
              'style' => _tools(_styleTools(l10n)),
              'table' => _tools(_tableTools(l10n)),
              _ => _fillPanel(l10n),
            },
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Watched so the members and the data are ready when a cell is opened.
    ref.watch(groupMembersProvider(widget.groupId));
    ref.watch(rosterListsProvider(widget.groupId));
    final l = _layout;
    final status = _sheet?.status ?? 'NEW';
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (popped, _) async {
        if (popped) return;
        if (await _mayLeave() && context.mounted) {
          setState(() {
            _layoutDirty = false;
            _cellsDirty = false;
          });
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: InkWell(
            key: const Key('table-title'),
            onTap: _canEdit && l != null ? _rename : null,
            child: Text(
              _name.isEmpty
                  ? (_rosterId == null
                        ? l10n.weekTableNew
                        : l10n.weekTablesTitle)
                  : _name,
            ),
          ),
          actions: [
            if (l != null && _canEdit) ...[
              IconButton(
                key: const Key('table-undo'),
                tooltip: l10n.tableUndo,
                onPressed: _undo.isEmpty
                    ? null
                    : () => setState(() {
                        final (layout, cells) = _undo.removeLast();
                        _layout = layout;
                        _cells = cells;
                        _layoutDirty = true;
                        _cellsDirty = true;
                      }),
                icon: const Icon(Icons.undo),
              ),
              if (_rosterId != null)
                IconButton(
                  key: const Key('roster-history'),
                  tooltip: l10n.weekTableHistory,
                  onPressed: _history,
                  icon: const Icon(Icons.history),
                ),
              IconButton(
                key: const Key('table-save'),
                tooltip: l10n.weekTableSaveAndShare,
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.check),
              ),
            ],
          ],
        ),
        body: l == null
            ? (_rosterId == null
                  ? _StarterPicker(
                      onPick: (layout) => setState(() {
                        _layout = layout;
                        _layoutDirty = true;
                      }),
                    )
                  : _loading
                  ? const Center(child: CircularProgressIndicator())
                  : Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          _error == null
                              ? ''
                              : groupErrorMessage(l10n, _error!),
                        ),
                      ),
                    ))
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
                    child: Row(
                      children: [
                        IconButton(
                          key: const Key('roster-week-prev'),
                          tooltip: l10n.weekTablePrevPeriod,
                          onPressed: () => _open(
                            _periodStart.subtract(Duration(days: l.periodDays)),
                          ),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: InkWell(
                            key: const Key('roster-dates'),
                            onTap: _pickStart,
                            child: Column(
                              children: [
                                Text(
                                  periodLabel(
                                    context,
                                    l,
                                    _periodStart,
                                    _periodEnd,
                                  ),
                                  key: const Key('roster-week-label'),
                                  textAlign: TextAlign.center,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                Text(
                                  switch (status) {
                                    'SHARED' => l10n.weekTableStatusShared,
                                    'DRAFT' => l10n.weekTableStatusSaved,
                                    _ => l10n.weekTableStatusNew,
                                  },
                                  key: Key('roster-status-$status'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: status == 'SHARED' ? teal : textDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('roster-week-next'),
                          tooltip: l10n.weekTableNextPeriod,
                          onPressed: () => _open(
                            _periodStart.add(Duration(days: l.periodDays)),
                          ),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ),
                  if (_canEdit)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                      child: Row(
                        children: [
                          OutlinedButton.icon(
                            key: const Key('roster-auto'),
                            style: compactButton,
                            onPressed: _busy || _swapping ? null : _autoFill,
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
                                    _sel = null;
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
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                    child: Text(
                      !_canEdit
                          ? ''
                          : _swapping
                          ? l10n.weekTableSwapHelp
                          : _extend
                          ? l10n.tableSelectMoreHelp
                          : l10n.tableTapHelp,
                      key: const Key('roster-help'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  Expanded(
                    child: (!_canEdit && status != 'SHARED')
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
                              layout: l,
                              rowHeight: 48,
                              selection: _sel,
                              highlight: (r, c) =>
                                  _moving?.cell == TableLayout.key(r, c),
                              onTap: !_canEdit
                                  ? null
                                  : (r, c) => _swapping
                                        ? _moveTap(r, c)
                                        : _select(r, c),
                              content: _cellView,
                            ),
                          ),
                  ),
                  if (_sel != null && _canEdit && !_swapping) _panelView(l10n),
                ],
              ),
      ),
    );
  }
}

/// A number with − and + buttons.
class CountStepper extends StatelessWidget {
  const CountStepper({
    super.key,
    required this.id,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String id;
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label)),
      IconButton(
        key: Key('$id-minus'),
        onPressed: value > min ? () => onChanged(value - 1) : null,
        icon: const Icon(Icons.remove_circle_outline),
      ),
      SizedBox(
        width: 32,
        child: Text(
          '$value',
          key: Key('$id-value'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      IconButton(
        key: Key('$id-plus'),
        onPressed: value < max ? () => onChanged(value + 1) : null,
        icon: const Icon(Icons.add_circle_outline),
      ),
    ],
  );
}

/// A new table starts from one of these, then is changed freely.
class _StarterPicker extends StatefulWidget {
  const _StarterPicker({required this.onPick});

  final ValueChanged<TableLayout> onPick;

  @override
  State<_StarterPicker> createState() => _StarterPickerState();
}

class _StarterPickerState extends State<_StarterPicker> {
  int _rows = 4;
  int _cols = 3;
  final _days = <int>{1, 2, 3, 4, 5};
  int _lines = 1;
  int _calendarDays = 7;
  int _named = 3;
  int _columns = 2;

  Widget _card({
    required String id,
    required IconData icon,
    required String title,
    required String help,
    required List<Widget> settings,
    required TableLayout Function() make,
  }) => Card(
    key: Key('starter-card-$id'),
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: navy),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(help, style: Theme.of(context).textTheme.bodySmall),
          ...settings,
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              key: Key('starter-$id'),
              style: compactButton,
              onPressed: () => widget.onPick(make()),
              child: Text(AppLocalizations.of(context).tableUseStarter),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final columns = CountStepper(
      id: 'starter-columns',
      label: l10n.tableStarterColumns,
      value: _columns,
      min: 1,
      max: 12,
      onChanged: (v) => setState(() => _columns = v),
    );
    List<String> blanks() => List.filled(_columns, '');
    return ListView(
      padding: const EdgeInsets.only(top: 16, bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text(l10n.tableStartersHelp),
        ),
        _card(
          id: 'blank',
          icon: Icons.grid_on,
          title: l10n.tableStarterBlank,
          help: l10n.tableStarterBlankHelp,
          settings: [
            CountStepper(
              id: 'starter-rows',
              label: l10n.tableStarterRows,
              value: _rows,
              min: 1,
              max: TableLayout.maxRows,
              onChanged: (v) => setState(() => _rows = v),
            ),
            CountStepper(
              id: 'starter-cols',
              label: l10n.tableStarterColumns,
              value: _cols,
              min: 1,
              max: TableLayout.maxCols,
              onChanged: (v) => setState(() => _cols = v),
            ),
          ],
          make: () => TableStarters.blank(rows: _rows, cols: _cols),
        ),
        _card(
          id: 'week',
          icon: Icons.view_week_outlined,
          title: l10n.weekTableRowsWeekdays,
          help: l10n.tableStarterWeekHelp,
          settings: [
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var d = 1; d <= 7; d++)
                  FilterChip(
                    key: Key('starter-day-$d'),
                    label: Text(_dayName(context, d)),
                    selected: _days.contains(d),
                    onSelected: (on) =>
                        setState(() => on ? _days.add(d) : _days.remove(d)),
                  ),
              ],
            ),
            CountStepper(
              id: 'starter-lines',
              label: l10n.weekTableLines,
              value: _lines,
              min: 1,
              max: 6,
              onChanged: (v) => setState(() => _lines = v),
            ),
            columns,
          ],
          make: () => TableStarters.week(
            days: (_days.toList()..sort()).isEmpty
                ? const [1]
                : (_days.toList()..sort()),
            lines: _lines,
            lineNames: [
              if (_lines > 1)
                for (var i = 0; i < _lines; i++) '',
            ],
            columns: blanks(),
            dayTitle: l10n.tableDayTitle,
          ),
        ),
        _card(
          id: 'calendar',
          icon: Icons.calendar_month_outlined,
          title: l10n.weekTableRowsDates,
          help: l10n.tableStarterCalendarHelp,
          settings: [
            CountStepper(
              id: 'starter-days',
              label: l10n.tablePeriodDays,
              value: _calendarDays,
              min: 1,
              max: 62,
              onChanged: (v) => setState(() => _calendarDays = v),
            ),
            columns,
          ],
          make: () => TableStarters.calendar(
            days: _calendarDays,
            columns: blanks(),
            dayTitle: l10n.tableDayTitle,
          ),
        ),
        _card(
          id: 'named',
          icon: Icons.table_rows_outlined,
          title: l10n.weekTableRowsCustom,
          help: l10n.tableStarterNamedHelp,
          settings: [
            CountStepper(
              id: 'starter-named',
              label: l10n.tableStarterRows,
              value: _named,
              min: 1,
              max: 60,
              onChanged: (v) => setState(() => _named = v),
            ),
            columns,
          ],
          make: () => TableStarters.named(
            rows: List.filled(_named, ''),
            columns: blanks(),
          ),
        ),
      ],
    );
  }
}

/// The name of a table. Gives the name written, or null when closed.
/// The table's data, one value per line.
class _DataDialog extends StatefulWidget {
  const _DataDialog({required this.values});

  final List<String> values;

  @override
  State<_DataDialog> createState() => _DataDialogState();
}

class _DataDialogState extends State<_DataDialog> {
  late final _text = TextEditingController(text: widget.values.join('\n'));
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() {
    final l10n = AppLocalizations.of(context);
    final values = [
      for (final line in _text.text.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    final String? error;
    if (values.length > TableLayout.maxData) {
      error = l10n.tableDataTooMany(TableLayout.maxData);
    } else if (values.any((v) => v.length > TableLayout.maxDataLength)) {
      error = l10n.tableDataTooLong(TableLayout.maxDataLength);
    } else if (values.map((v) => v.toLowerCase()).toSet().length !=
        values.length) {
      error = l10n.dataValuesTwice;
    } else {
      error = null;
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, values);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.tableDataTitle),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.tableDataHelp, style: const TextStyle(color: textMuted)),
          const SizedBox(height: Space.m),
          TextField(
            key: const Key('data-lines'),
            controller: _text,
            minLines: 5,
            maxLines: 12,
            decoration: InputDecoration(
              hintText: l10n.dataValuesHint,
              errorText: _error,
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('data-done'),
          onPressed: _done,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.weekTableName),
      content: TextField(
        key: const Key('table-name'),
        controller: _name,
        autofocus: true,
        maxLength: 60,
        decoration: InputDecoration(hintText: l10n.weekTableNameHint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('table-name-ok'),
          style: compactButton,
          onPressed: () => Navigator.pop(context, _name.text.trim()),
          child: Text(l10n.weekTableDone),
        ),
      ],
    );
  }
}
