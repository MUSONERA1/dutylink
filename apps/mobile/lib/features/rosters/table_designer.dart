import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import 'rosters_api.dart';
import 'table_grid.dart';

String _dayName(BuildContext context, int dow) => DateFormat(
  'EEE',
  Localizations.localeOf(context).toString(),
).format(DateTime.utc(2024, 1, dow)); // 1 Jan 2024 was a Monday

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

/// Making or changing a table, like a table in a word processor: rows and columns added or taken
/// away anywhere, cells merged and split, header rows and columns, styles, and what each cell is
/// (a label, a date of the sheet, or a place to fill with data, members or typing).
class TableDesignerScreen extends ConsumerStatefulWidget {
  const TableDesignerScreen({super.key, required this.groupId, this.existing});

  final String groupId;
  final Roster? existing;

  @override
  ConsumerState<TableDesignerScreen> createState() =>
      _TableDesignerScreenState();
}

class _TableDesignerScreenState extends ConsumerState<TableDesignerScreen> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late TableLayout? _layout = widget.existing?.layout;
  final _undo = <TableLayout>[];
  GridRect _sel = const GridRect(0, 0, 0, 0);
  (int, int) _from = (0, 0);
  bool _extend = false;
  String _tab = 'layout';
  late List<String> _pool = [...?widget.existing?.pool];
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _tell(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  String _problem(AppLocalizations l10n, LayoutError e) => switch (e.reason) {
    'max-rows' => l10n.tableMaxRows(TableLayout.maxRows),
    'max-cols' => l10n.tableMaxCols(TableLayout.maxCols),
    'last-row' => l10n.tableLastRow,
    'last-col' => l10n.tableLastCol,
    _ => l10n.tableHeaderMerge,
  };

  /// Applies an edit (it can be undone) and keeps the selection inside the table.
  void _edit(TableLayout Function(TableLayout l) change, {GridRect? select}) {
    final l10n = AppLocalizations.of(context);
    final before = _layout!;
    try {
      final after = change(before);
      setState(() {
        _undo.add(before);
        _layout = after;
        final s = select ?? _sel;
        _sel = after.expand(
          GridRect(
            s.top.clamp(0, after.rows - 1),
            s.left.clamp(0, after.cols - 1),
            s.bottom.clamp(0, after.rows - 1),
            s.right.clamp(0, after.cols - 1),
          ),
        );
      });
    } on LayoutError catch (e) {
      _tell(_problem(l10n, e));
    }
  }

  void _tap(int r, int c) {
    final l = _layout!;
    if (_extend) {
      setState(
        () => _sel = l.expand(GridRect.between(_from.$1, _from.$2, r, c)),
      );
      return;
    }
    final single = l.expand(GridRect(r, c, r, c));
    if (single == _sel) {
      _editCells();
      return;
    }
    setState(() {
      _sel = single;
      _from = (r, c);
    });
  }

  Future<void> _editCells() async {
    final l = _layout!;
    final where = l.anchorsIn(_sel);
    if (where.isEmpty) return;
    final lists =
        ref.read(rosterListsProvider(widget.groupId)).valueOrNull ??
        const <RosterList>[];
    final first = l.cellAt(where.first.$1, where.first.$2);
    final change = await showModalBottomSheet<_CellChange>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CellEditor(
        cell: first,
        count: where.length,
        periodDays: l.periodDays,
        lists: lists,
        onMakeData: () => context.push('/groups/${widget.groupId}/tables/data'),
      ),
    );
    if (change == null) return;
    _edit((l) => l.setCells(where, change.apply));
    ref.invalidate(rosterListsProvider(widget.groupId));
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
    if (ok == true) _edit((l) => l.withHeaders(hr, hc));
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
    if (ok == true) _edit((l) => l.withPeriod(days, monday));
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
      setState(() => _pool = everyone ? [] : chosen.toList());
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final l = _layout!;
    if (_name.text.trim().isEmpty) {
      _tell(l10n.weekTableNameRequired);
      return;
    }
    if (l.problem == 'fill-data') {
      _tell(l10n.tableFillDataRequired);
      return;
    }
    setState(() => _saving = true);
    final api = ref.read(rostersApiProvider);
    try {
      if (widget.existing == null) {
        final id = await api.create(
          widget.groupId,
          name: _name.text.trim(),
          layout: l,
          pool: _pool,
        );
        if (mounted) {
          context.pop();
          context.push('/groups/${widget.groupId}/tables/$id');
        }
      } else {
        await api.update(
          widget.existing!.id,
          name: _name.text.trim(),
          layout: l,
          pool: _pool,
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

  /// What a cell shows while the table is made.
  Widget _preview(
    BuildContext context,
    LayoutCell cell,
    Map<String, String> listNames,
  ) {
    final l10n = AppLocalizations.of(context);
    Widget hint(IconData icon, String text) => Row(
      children: [
        Icon(icon, size: 14, color: navy),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(
              fontStyle: FontStyle.italic,
              color: navy,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
    if (cell.isDate) {
      return hint(Icons.event, l10n.tableDayOfSheet(cell.day + 1));
    }
    if (cell.isFill) {
      final what = switch (cell.source) {
        FillSource.people => l10n.weekTableHoldsPeople,
        FillSource.list => listNames[cell.listId] ?? l10n.weekTableChooseData,
        _ => l10n.tableTyped,
      };
      return hint(Icons.edit_note, cell.max > 1 ? '$what ×${cell.max}' : what);
    }
    return Text(cell.text);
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
        width: 76,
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

  List<Widget> _tools(AppLocalizations l10n) {
    final l = _layout!;
    final s = _sel;
    final mergesIn = l.merges.where((m) => s.holds(m)).toList();
    final first = l.cellAt(s.top, s.left);
    final where = l.anchorsIn(s);
    void style(LayoutCell Function(LayoutCell c) f) =>
        _edit((x) => x.setCells(where, (c, _) => f(c)));
    switch (_tab) {
      case 'cell':
        return [
          _tool('edit', Icons.edit_outlined, l10n.tableEditCell, _editCells),
          _tool(
            'clear',
            Icons.backspace_outlined,
            l10n.tableClearCell,
            () => style(
              (c) => LayoutCell(bold: c.bold, shade: c.shade, align: c.align),
            ),
          ),
          _tool('data', Icons.dataset_outlined, l10n.tablesData, () async {
            await context.push('/groups/${widget.groupId}/tables/data');
            ref.invalidate(rosterListsProvider(widget.groupId));
          }),
        ];
      case 'style':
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
            () => _edit((x) {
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
            () => _edit((x) {
              var y = x;
              for (var c = s.left; c <= s.right; c++) {
                y = y.setWidth(c, y.width(c) - 30);
              }
              return y;
            }),
          ),
        ];
      case 'sheet':
        return [
          _tool('period', Icons.date_range, l10n.tablePeriod, _period),
          _tool('people', Icons.groups_outlined, l10n.weekTableWho, _people),
          _tool(
            'headers',
            Icons.view_compact_outlined,
            l10n.tableHeaders,
            _headers,
          ),
        ];
      default:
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
            () => _edit(
              (x) => x.insertRow(s.top),
              select: GridRect(s.top, s.left, s.top, s.left),
            ),
          ),
          _tool(
            'row-below',
            Icons.vertical_align_bottom,
            l10n.tableRowBelow,
            () => _edit(
              (x) => x.insertRow(s.bottom + 1),
              select: GridRect(s.bottom + 1, s.left, s.bottom + 1, s.left),
            ),
          ),
          _tool(
            'col-left',
            Icons.keyboard_tab_rounded,
            l10n.tableColLeft,
            () => _edit(
              (x) => x.insertCol(s.left),
              select: GridRect(s.top, s.left, s.top, s.left),
            ),
          ),
          _tool(
            'col-right',
            Icons.start,
            l10n.tableColRight,
            () => _edit(
              (x) => x.insertCol(s.right + 1),
              select: GridRect(s.top, s.right + 1, s.top, s.right + 1),
            ),
          ),
          _tool(
            'merge',
            Icons.call_merge,
            l10n.tableMerge,
            s.isSingle ||
                    (mergesIn.length == 1 &&
                        GridRect(
                              mergesIn.first.row,
                              mergesIn.first.col,
                              mergesIn.first.bottom,
                              mergesIn.first.right,
                            ) ==
                            s)
                ? null
                : () => _edit((x) => x.merge(s)),
          ),
          _tool(
            'split',
            Icons.call_split,
            l10n.tableSplit,
            mergesIn.isEmpty
                ? null
                : () => _edit((x) {
                    var y = x;
                    for (final m in mergesIn) {
                      y = y.split(m.row, m.col);
                    }
                    return y;
                  }, select: GridRect(s.top, s.left, s.top, s.left)),
          ),
          _tool(
            'row-delete',
            Icons.delete_sweep_outlined,
            l10n.tableDeleteRows,
            () => _edit((x) {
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
            () => _edit((x) {
              var y = x;
              for (var c = s.right; c >= s.left; c--) {
                y = y.deleteCol(c);
              }
              return y;
            }, select: GridRect(s.top, s.left, s.top, s.left)),
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final l = _layout;
    final lists =
        ref.watch(rosterListsProvider(widget.groupId)).valueOrNull ??
        const <RosterList>[];
    final listNames = {for (final x in lists) x.id: x.name};
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? l10n.weekTableNew : l10n.weekTableEditTitle,
        ),
        actions: [
          if (l != null)
            IconButton(
              key: const Key('table-undo'),
              tooltip: l10n.tableUndo,
              onPressed: _undo.isEmpty
                  ? null
                  : () => setState(() {
                      _layout = _undo.removeLast();
                      _sel = const GridRect(0, 0, 0, 0);
                    }),
              icon: const Icon(Icons.undo),
            ),
          if (widget.existing != null)
            IconButton(
              key: const Key('roster-delete'),
              tooltip: l10n.delete,
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
          if (l != null)
            IconButton(
              key: const Key('table-save'),
              tooltip: l10n.settingsSave,
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
            ),
        ],
      ),
      body: l == null
          ? _StarterPicker(
              onPick: (layout) => setState(() {
                _layout = layout;
                _sel = const GridRect(0, 0, 0, 0);
              }),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: TextField(
                    key: const Key('table-name'),
                    controller: _name,
                    maxLength: 60,
                    decoration: InputDecoration(
                      labelText: l10n.weekTableName,
                      hintText: l10n.weekTableNameHint,
                      counterText: '',
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Text(
                    _extend ? l10n.tableSelectMoreHelp : l10n.tableHelp,
                    key: const Key('table-help'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: borderSoft),
                    ),
                    child: TableGrid(
                      layout: l,
                      selection: _sel,
                      onTap: _tap,
                      content: (context, r, c, cell) =>
                          _preview(context, cell, listNames),
                    ),
                  ),
                ),
                Material(
                  color: white,
                  elevation: 6,
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                          child: Row(
                            children: [
                              for (final (id, label) in [
                                ('layout', l10n.tableTabLayout),
                                ('cell', l10n.tableTabCell),
                                ('style', l10n.tableTabStyle),
                                ('sheet', l10n.tableTabSheet),
                              ])
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    key: Key('tab-$id'),
                                    label: Text(label),
                                    selected: _tab == id,
                                    onSelected: (_) =>
                                        setState(() => _tab = id),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 6,
                          ),
                          child: Row(children: _tools(l10n)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// What the cell editor changes.
class _CellChange {
  const _CellChange({
    required this.type,
    this.text,
    this.day = 0,
    this.followingDays = false,
    this.source = FillSource.text,
    this.listId,
    this.max = 1,
  });

  final String type;
  final String? text;
  final int day;

  /// Each next cell shows the next day.
  final bool followingDays;
  final String source;
  final String? listId;
  final int max;

  /// The cell after the change; its style stays.
  LayoutCell apply(LayoutCell old, int index) => LayoutCell(
    type: type,
    text: type == CellType.text ? (text ?? old.text) : '',
    day: type == CellType.date ? day + (followingDays ? index : 0) : 0,
    source: source,
    listId: source == FillSource.list ? listId : null,
    max: max,
    bold: old.bold,
    shade: old.shade,
    align: old.align,
  );
}

/// What a cell is: a label, a date of the sheet, or a place to fill.
class _CellEditor extends StatefulWidget {
  const _CellEditor({
    required this.cell,
    required this.count,
    required this.periodDays,
    required this.lists,
    required this.onMakeData,
  });

  final LayoutCell cell;
  final int count;
  final int periodDays;
  final List<RosterList> lists;
  final VoidCallback onMakeData;

  @override
  State<_CellEditor> createState() => _CellEditorState();
}

class _CellEditorState extends State<_CellEditor> {
  late String _type = widget.cell.type;
  late final _text = TextEditingController(text: widget.cell.text);
  late int _day = widget.cell.day.clamp(0, widget.periodDays - 1);
  bool _follow = true;
  late String _source = widget.cell.isFill
      ? widget.cell.source
      : (widget.lists.isEmpty ? FillSource.text : FillSource.list);
  late String? _listId =
      widget.cell.listId ??
      (widget.lists.length == 1 ? widget.lists.first.id : null);
  late int _max = widget.cell.max;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.count > 1
                    ? l10n.tableEditCells(widget.count)
                    : l10n.tableEditCell,
                style: text.titleLarge,
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                key: const Key('edit-type'),
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: CellType.text,
                    icon: const Icon(Icons.title),
                    label: Text(l10n.tableTypeText),
                  ),
                  ButtonSegment(
                    value: CellType.date,
                    icon: const Icon(Icons.event),
                    label: Text(l10n.tableTypeDate),
                  ),
                  ButtonSegment(
                    value: CellType.fill,
                    icon: const Icon(Icons.edit_note),
                    label: Text(l10n.tableTypeFill),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (v) => setState(() => _type = v.first),
              ),
              const SizedBox(height: 12),
              Text(switch (_type) {
                CellType.date => l10n.tableTypeDateHelp,
                CellType.fill => l10n.tableTypeFillHelp,
                _ => l10n.tableTypeTextHelp,
              }, style: text.bodySmall),
              const SizedBox(height: 8),
              if (_type == CellType.text)
                TextField(
                  key: const Key('edit-text'),
                  controller: _text,
                  maxLength: 200,
                  autofocus: true,
                  decoration: InputDecoration(labelText: l10n.tableCellText),
                )
              else if (_type == CellType.date) ...[
                CountStepper(
                  id: 'edit-day',
                  label: l10n.tableDayOfSheet(_day + 1),
                  value: _day + 1,
                  min: 1,
                  max: widget.periodDays,
                  onChanged: (v) => setState(() => _day = v - 1),
                ),
                if (widget.count > 1)
                  SwitchListTile(
                    key: const Key('edit-day-follow'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.tableFollowingDays),
                    value: _follow,
                    onChanged: (v) => setState(() => _follow = v),
                  ),
              ] else ...[
                DropdownButtonFormField<String>(
                  key: const Key('edit-holds'),
                  isExpanded: true,
                  initialValue: _source == FillSource.list
                      ? (widget.lists.any((x) => x.id == _listId)
                            ? _listId
                            : null)
                      : '@$_source',
                  hint: Text(l10n.weekTableChooseData),
                  decoration: InputDecoration(labelText: l10n.weekTableHolds),
                  items: [
                    for (final x in widget.lists)
                      DropdownMenuItem(
                        value: x.id,
                        child: Text(
                          l10n.weekTableHoldsList(x.name, x.items.length),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    DropdownMenuItem(
                      value: '@${FillSource.people}',
                      child: Text(l10n.weekTableHoldsPeople),
                    ),
                    DropdownMenuItem(
                      value: '@${FillSource.text}',
                      child: Text(l10n.tableTyped),
                    ),
                  ],
                  onChanged: (v) => setState(() {
                    if (v == null) return;
                    if (v.startsWith('@')) {
                      _source = v.substring(1);
                      _listId = null;
                    } else {
                      _source = FillSource.list;
                      _listId = v;
                    }
                  }),
                ),
                if (widget.lists.isEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('edit-make-data'),
                      onPressed: widget.onMakeData,
                      icon: const Icon(Icons.dataset_outlined),
                      label: Text(l10n.tablesMakeData),
                    ),
                  ),
                if (_source != FillSource.text)
                  CountStepper(
                    id: 'edit-max',
                    label: l10n.weekTableHowMany,
                    value: _max,
                    min: 1,
                    max: 20,
                    onChanged: (v) => setState(() => _max = v),
                  ),
              ],
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('edit-apply'),
                onPressed: () => Navigator.pop(
                  context,
                  _CellChange(
                    type: _type,
                    text: widget.count > 1 && _text.text == widget.cell.text
                        ? null
                        : _text.text.trim(),
                    day: _day,
                    followingDays: widget.count > 1 && _follow,
                    source: _source,
                    listId: _listId,
                    max: _source == FillSource.text ? 1 : _max,
                  ),
                ),
                child: Text(l10n.tableApply),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
