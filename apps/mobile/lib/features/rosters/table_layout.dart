import 'package:flutter/foundation.dart';

/// What a cell of a table is.
class CellType {
  /// A label typed when making the table ("Monday", "Kitchen").
  static const text = 'TEXT';

  /// The date of a day of the sheet, written for each sheet.
  static const date = 'DATE';

  /// A place filled on each sheet.
  static const fill = 'FILL';
}

/// What a place to fill holds.
class FillSource {
  /// Values of the table's own data ([TableLayout.data]).
  static const data = 'DATA';

  /// Values of a data list of the group (tables made before each table had its own data).
  static const list = 'LIST';

  /// Members of the group (fair turns, and each person is told).
  static const people = 'PEOPLE';

  /// Anything typed on the sheet.
  static const text = 'TEXT';
}

/// Shading of a cell.
class CellShade {
  static const soft = 'soft';
  static const navy = 'navy';
}

/// One cell of a table (the top-left cell of a merge holds the content of the whole merge).
@immutable
class LayoutCell {
  const LayoutCell({
    this.type = CellType.text,
    this.text = '',
    this.day = 0,
    this.source = FillSource.text,
    this.listId,
    this.max = 1,
    this.pick = 1,
    this.bold = false,
    this.shade,
    this.align = 'l',
  });

  factory LayoutCell.fromJson(Map<String, dynamic> j) => LayoutCell(
    type: (j['t'] as String?) ?? CellType.text,
    text: (j['text'] as String?) ?? '',
    day: (j['day'] as num?)?.toInt() ?? 0,
    source: (j['src'] as String?) ?? FillSource.text,
    listId: j['list'] as String?,
    max: (j['max'] as num?)?.toInt() ?? 1,
    pick: (j['pick'] as num?)?.toInt() ?? 1,
    bold: (j['b'] as bool?) ?? false,
    shade: j['bg'] as String?,
    align: (j['al'] as String?) ?? 'l',
  );

  final String type;
  final String text;

  /// For a date: the day of the sheet, 0 = its first day.
  final int day;

  /// For a place to fill: what it holds, its data list, and how many it holds.
  final String source;
  final String? listId;
  final int max;

  /// How many values filling automatically puts in the place.
  final int pick;

  final bool bold;
  final String? shade;

  /// 'l', 'c' or 'r'.
  final String align;

  bool get isFill => type == CellType.fill;
  bool get isDate => type == CellType.date;
  bool get isText => type == CellType.text;

  /// Nothing written and no style: such a cell is not stored.
  bool get isBlank =>
      isText && text.isEmpty && !bold && shade == null && align == 'l';

  Map<String, dynamic> toJson() => {
    't': type,
    if (isText) 'text': text,
    if (isDate) 'day': day,
    if (isFill) ...{
      'src': source,
      'max': max,
      if (pick != 1) 'pick': pick,
      if (source == FillSource.list) 'list': listId,
    },
    if (bold) 'b': true,
    if (shade != null) 'bg': shade,
    if (align != 'l') 'al': align,
  };

  LayoutCell copyWith({
    String? type,
    String? text,
    int? day,
    String? source,
    String? listId,
    bool clearList = false,
    int? max,
    int? pick,
    bool? bold,
    String? shade,
    bool clearShade = false,
    String? align,
  }) => LayoutCell(
    type: type ?? this.type,
    text: text ?? this.text,
    day: day ?? this.day,
    source: source ?? this.source,
    listId: clearList ? null : (listId ?? this.listId),
    max: max ?? this.max,
    pick: pick ?? this.pick,
    bold: bold ?? this.bold,
    shade: clearShade ? null : (shade ?? this.shade),
    align: align ?? this.align,
  );

  @override
  bool operator ==(Object other) =>
      other is LayoutCell &&
      other.type == type &&
      other.text == text &&
      other.day == day &&
      other.source == source &&
      other.listId == listId &&
      other.max == max &&
      other.pick == pick &&
      other.bold == bold &&
      other.shade == shade &&
      other.align == align;

  @override
  int get hashCode => Object.hash(
    type,
    text,
    day,
    source,
    listId,
    max,
    pick,
    bold,
    shade,
    align,
  );
}

/// Cells merged into one: the top-left cell and how many rows and columns it covers.
@immutable
class CellMerge {
  const CellMerge(this.row, this.col, this.rows, this.cols);

  factory CellMerge.fromJson(Map<String, dynamic> j) => CellMerge(
    (j['r'] as num).toInt(),
    (j['c'] as num).toInt(),
    (j['rs'] as num).toInt(),
    (j['cs'] as num).toInt(),
  );

  final int row;
  final int col;
  final int rows;
  final int cols;

  int get bottom => row + rows - 1;
  int get right => col + cols - 1;

  bool covers(int r, int c) =>
      r >= row && r <= bottom && c >= col && c <= right;

  Map<String, dynamic> toJson() => {'r': row, 'c': col, 'rs': rows, 'cs': cols};

  @override
  bool operator ==(Object other) =>
      other is CellMerge &&
      other.row == row &&
      other.col == col &&
      other.rows == rows &&
      other.cols == cols;

  @override
  int get hashCode => Object.hash(row, col, rows, cols);
}

/// A block of cells, from its top-left to its bottom-right cell.
@immutable
class GridRect {
  const GridRect(this.top, this.left, this.bottom, this.right);

  /// The block between two cells, whatever their order.
  factory GridRect.between(int r1, int c1, int r2, int c2) => GridRect(
    r1 < r2 ? r1 : r2,
    c1 < c2 ? c1 : c2,
    r1 < r2 ? r2 : r1,
    c1 < c2 ? c2 : c1,
  );

  final int top;
  final int left;
  final int bottom;
  final int right;

  bool contains(int r, int c) =>
      r >= top && r <= bottom && c >= left && c <= right;

  bool get isSingle => top == bottom && left == right;

  bool intersects(CellMerge m) =>
      m.row <= bottom && m.bottom >= top && m.col <= right && m.right >= left;

  bool holds(CellMerge m) =>
      m.row >= top && m.bottom <= bottom && m.col >= left && m.right <= right;

  @override
  bool operator ==(Object other) =>
      other is GridRect &&
      other.top == top &&
      other.left == left &&
      other.bottom == bottom &&
      other.right == right;

  @override
  int get hashCode => Object.hash(top, left, bottom, right);
}

/// Why an edit of a table cannot be made; [reason] names the message to show.
class LayoutError implements Exception {
  const LayoutError(this.reason);

  /// 'max-rows', 'max-cols', 'last-row', 'last-col', 'header-merge'.
  final String reason;

  @override
  String toString() => 'LayoutError($reason)';
}

/// A table drawn like a table in a word processor: rows, columns, merged cells, header rows and
/// columns, column widths, and how many days a sheet of it covers.
@immutable
class TableLayout {
  const TableLayout({
    required this.rows,
    required this.cols,
    this.headerRows = 0,
    this.headerCols = 0,
    this.widths = const [],
    this.merges = const [],
    this.cells = const {},
    this.periodDays = 7,
    this.startMonday = false,
    this.data = const [],
  });

  factory TableLayout.fromJson(Map<String, dynamic> j) {
    final period = (j['period'] as Map?)?.cast<String, dynamic>() ?? const {};
    return TableLayout(
      rows: (j['rows'] as num).toInt(),
      cols: (j['cols'] as num).toInt(),
      headerRows: (j['hr'] as num?)?.toInt() ?? 0,
      headerCols: (j['hc'] as num?)?.toInt() ?? 0,
      widths: ((j['w'] as List?) ?? const [])
          .map((w) => (w as num).toDouble())
          .toList(),
      merges: ((j['merges'] as List?) ?? const [])
          .map((m) => CellMerge.fromJson((m as Map).cast<String, dynamic>()))
          .toList(),
      cells: {
        for (final e in ((j['cells'] as Map?) ?? const {}).entries)
          e.key as String: LayoutCell.fromJson(
            (e.value as Map).cast<String, dynamic>(),
          ),
      },
      periodDays: (period['days'] as num?)?.toInt() ?? 7,
      startMonday: (period['monday'] as bool?) ?? false,
      data: [for (final v in (j['data'] as List?) ?? const []) v as String],
    );
  }

  static const maxRows = 80;
  static const maxCols = 16;
  static const defaultWidth = 120.0;
  static const minWidth = 60.0;
  static const maxWidth = 320.0;
  static const maxData = 300;
  static const maxDataLength = 80;

  final int rows;
  final int cols;

  /// Rows and columns that stay in place while the rest scrolls (titles).
  final int headerRows;
  final int headerCols;

  /// Width of each column; empty = all [defaultWidth].
  final List<double> widths;
  final List<CellMerge> merges;

  /// The cells with content, by [key] of their top-left cell.
  final Map<String, LayoutCell> cells;

  /// How many days a sheet covers, and whether a sheet starts on a Monday.
  final int periodDays;
  final bool startMonday;

  /// The table's data: what its cells are filled with (meals, rooms, names ...), added while filling.
  final List<String> data;

  static String key(int r, int c) => '$r:$c';

  Map<String, dynamic> toJson() => {
    'rows': rows,
    'cols': cols,
    'hr': headerRows,
    'hc': headerCols,
    'w': widths,
    'merges': [for (final m in merges) m.toJson()],
    'cells': {
      for (final e in cells.entries)
        if (!e.value.isBlank) e.key: e.value.toJson(),
    },
    'period': {'days': periodDays, 'monday': startMonday},
    if (data.isNotEmpty) 'data': data,
  };

  TableLayout _with({
    int? rows,
    int? cols,
    int? headerRows,
    int? headerCols,
    List<double>? widths,
    List<CellMerge>? merges,
    Map<String, LayoutCell>? cells,
    int? periodDays,
    bool? startMonday,
    List<String>? data,
  }) => TableLayout(
    rows: rows ?? this.rows,
    cols: cols ?? this.cols,
    headerRows: headerRows ?? this.headerRows,
    headerCols: headerCols ?? this.headerCols,
    widths: widths ?? this.widths,
    merges: merges ?? this.merges,
    cells: cells ?? this.cells,
    periodDays: periodDays ?? this.periodDays,
    startMonday: startMonday ?? this.startMonday,
    data: data ?? this.data,
  );

  // ------------------------------------------------------------------ reading

  double width(int c) => c < widths.length ? widths[c] : defaultWidth;

  CellMerge? mergeAt(int r, int c) {
    for (final m in merges) {
      if (m.covers(r, c)) return m;
    }
    return null;
  }

  /// The top-left cell of the cell (or merge) at [r], [c].
  (int, int) anchorOf(int r, int c) {
    final m = mergeAt(r, c);
    return m == null ? (r, c) : (m.row, m.col);
  }

  LayoutCell cellAt(int r, int c) {
    final (ar, ac) = anchorOf(r, c);
    return cells[key(ar, ac)] ?? const LayoutCell();
  }

  /// Every cell that is shown: the top-left cells of merges and the cells on their own.
  Iterable<(int, int)> get anchors sync* {
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final m = mergeAt(r, c);
        if (m == null || (m.row == r && m.col == c)) yield (r, c);
      }
    }
  }

  /// The places to fill, from the top, row by row.
  List<(int, int, LayoutCell)> get fills => [
    for (final (r, c) in anchors)
      if (cellAt(r, c).isFill) (r, c, cellAt(r, c)),
  ];

  /// A title stays the same on every sheet: a cell in the title rows or columns, a date, or a cell
  /// with words written when making the table. Every other cell is filled on each sheet.
  bool isTitle(int r, int c) {
    final (ar, ac) = anchorOf(r, c);
    final cell = cellAt(ar, ac);
    return ar < headerRows ||
        ac < headerCols ||
        cell.isDate ||
        (cell.isText && cell.text.isNotEmpty);
  }

  /// What the places of column [c] hold (the first place found below the titles), if any.
  LayoutCell? columnPlace(int c) {
    for (final (r, ac) in anchors) {
      if (ac == c && !isTitle(r, ac) && cellAt(r, ac).isFill) {
        return cellAt(r, ac);
      }
    }
    return null;
  }

  /// The cells of column [c] below the titles become places holding [source]: the empty ones, or
  /// all of them when [all].
  TableLayout fillColumn(
    int c,
    String source,
    String? listId, {
    bool all = false,
  }) => setCells(
    [
      for (final (r, ac) in anchors)
        if (ac == c && !isTitle(r, ac) && (all || !cellAt(r, ac).isFill))
          (r, ac),
    ],
    (old, _) => LayoutCell(
      type: CellType.fill,
      source: source,
      listId: source == FillSource.list ? listId : null,
      max: 20,
      pick: old.isFill ? old.pick : 1,
      bold: old.bold,
      shade: old.shade,
      align: old.align,
    ),
  );

  /// The day of the sheet shown on row [r] (by a date cell on it or merged over it), if any.
  int? dayOfRow(int r) {
    for (var c = 0; c < cols; c++) {
      final cell = cellAt(r, c);
      if (cell.isDate) return cell.day;
    }
    return null;
  }

  /// The block grown until no merge sticks out of it.
  GridRect expand(GridRect rect) {
    var r = rect;
    var grown = true;
    while (grown) {
      grown = false;
      for (final m in merges) {
        if (r.intersects(m) && !r.holds(m)) {
          r = GridRect(
            m.row < r.top ? m.row : r.top,
            m.col < r.left ? m.col : r.left,
            m.bottom > r.bottom ? m.bottom : r.bottom,
            m.right > r.right ? m.right : r.right,
          );
          grown = true;
        }
      }
    }
    return r;
  }

  /// The top-left cells inside a block.
  List<(int, int)> anchorsIn(GridRect rect) => [
    for (final (r, c) in anchors)
      if (rect.contains(r, c)) (r, c),
  ];

  // ------------------------------------------------------------------ editing

  /// A new row before row [at] (0..[rows]); a merge it falls inside grows over it.
  TableLayout insertRow(int at) {
    if (rows >= maxRows) throw const LayoutError('max-rows');
    return _with(
      rows: rows + 1,
      headerRows: at < headerRows ? headerRows + 1 : headerRows,
      merges: [
        for (final m in merges)
          if (m.row >= at)
            CellMerge(m.row + 1, m.col, m.rows, m.cols)
          else if (at <= m.bottom)
            CellMerge(m.row, m.col, m.rows + 1, m.cols)
          else
            m,
      ],
      cells: {
        for (final e in cells.entries)
          _moved(e.key, rowFrom: at, by: 1): e.value,
      },
    );
  }

  /// Row [r] goes; a merge over it shrinks (and keeps its content).
  TableLayout deleteRow(int r) {
    if (rows <= 1) throw const LayoutError('last-row');
    final keep = <String, LayoutCell>{};
    for (final e in cells.entries) {
      final (cr, cc) = _parse(e.key);
      if (cr == r) {
        final m = mergeAt(cr, cc);
        // The content of a merge that starts on this row moves down with it.
        if (m != null && m.row == r && m.rows > 1) keep[key(r, cc)] = e.value;
      } else {
        keep[key(cr > r ? cr - 1 : cr, cc)] = e.value;
      }
    }
    return _with(
      rows: rows - 1,
      headerRows: r < headerRows ? headerRows - 1 : headerRows,
      merges: [
        for (final m in merges)
          if (m.row > r)
            CellMerge(m.row - 1, m.col, m.rows, m.cols)
          else if (r <= m.bottom)
            CellMerge(m.row, m.col, m.rows - 1, m.cols)
          else
            m,
      ].where((m) => m.rows > 1 || m.cols > 1).toList(),
      cells: keep,
    );
  }

  /// A new column before column [at] (0..[cols]); a merge it falls inside grows over it.
  TableLayout insertCol(int at) {
    if (cols >= maxCols) throw const LayoutError('max-cols');
    return _with(
      cols: cols + 1,
      headerCols: at < headerCols ? headerCols + 1 : headerCols,
      widths: widths.isEmpty ? widths : ([...widths]..insert(at, defaultWidth)),
      merges: [
        for (final m in merges)
          if (m.col >= at)
            CellMerge(m.row, m.col + 1, m.rows, m.cols)
          else if (at <= m.right)
            CellMerge(m.row, m.col, m.rows, m.cols + 1)
          else
            m,
      ],
      cells: {
        for (final e in cells.entries)
          _moved(e.key, colFrom: at, by: 1): e.value,
      },
    );
  }

  /// Column [c] goes; a merge over it shrinks (and keeps its content).
  TableLayout deleteCol(int c) {
    if (cols <= 1) throw const LayoutError('last-col');
    final keep = <String, LayoutCell>{};
    for (final e in cells.entries) {
      final (cr, cc) = _parse(e.key);
      if (cc == c) {
        final m = mergeAt(cr, cc);
        if (m != null && m.col == c && m.cols > 1) keep[key(cr, c)] = e.value;
      } else {
        keep[key(cr, cc > c ? cc - 1 : cc)] = e.value;
      }
    }
    return _with(
      cols: cols - 1,
      headerCols: c < headerCols ? headerCols - 1 : headerCols,
      widths: widths.isEmpty ? widths : ([...widths]..removeAt(c)),
      merges: [
        for (final m in merges)
          if (m.col > c)
            CellMerge(m.row, m.col - 1, m.rows, m.cols)
          else if (c <= m.right)
            CellMerge(m.row, m.col, m.rows, m.cols - 1)
          else
            m,
      ].where((m) => m.rows > 1 || m.cols > 1).toList(),
      cells: keep,
    );
  }

  bool _crossesHeaders(GridRect r, {int? hr, int? hc}) {
    final h = hr ?? headerRows;
    final v = hc ?? headerCols;
    return (r.top < h) != (r.bottom < h) || (r.left < v) != (r.right < v);
  }

  /// The cells of the block become one. Its top-left content stays (or the first content found).
  TableLayout merge(GridRect rect) {
    final r = expand(rect);
    if (r.isSingle) return this;
    if (_crossesHeaders(r)) throw const LayoutError('header-merge');
    final inside = anchorsIn(r);
    final first = inside
        .map((a) => cells[key(a.$1, a.$2)])
        .firstWhere((c) => c != null && !c.isBlank, orElse: () => null);
    final keep = Map<String, LayoutCell>.from(cells)
      ..removeWhere((k, _) {
        final (cr, cc) = _parse(k);
        return r.contains(cr, cc);
      });
    if (first != null) keep[key(r.top, r.left)] = first;
    return _with(
      merges: [
        ...merges.where((m) => !r.holds(m)),
        CellMerge(r.top, r.left, r.bottom - r.top + 1, r.right - r.left + 1),
      ],
      cells: keep,
    );
  }

  /// The merge at [r], [c] becomes separate cells again; its content stays in the top-left one.
  TableLayout split(int r, int c) {
    final m = mergeAt(r, c);
    if (m == null) return this;
    return _with(merges: merges.where((x) => x != m).toList());
  }

  /// Changes the top-left cells of [where].
  TableLayout setCells(
    Iterable<(int, int)> where,
    LayoutCell Function(LayoutCell cell, int index) change,
  ) {
    final next = Map<String, LayoutCell>.from(cells);
    var i = 0;
    for (final (r, c) in where) {
      final (ar, ac) = anchorOf(r, c);
      next[key(ar, ac)] = change(cellAt(ar, ac), i++);
    }
    return _with(cells: next);
  }

  TableLayout setWidth(int c, double w) {
    final all = [for (var i = 0; i < cols; i++) width(i)];
    all[c] = w.clamp(minWidth, maxWidth).toDouble();
    return _with(widths: all);
  }

  /// How many rows and columns are titles; a merge cannot cross the new edge.
  TableLayout withHeaders(int hr, int hc) {
    final h = hr.clamp(0, rows);
    final v = hc.clamp(0, cols);
    for (final m in merges) {
      if (_crossesHeaders(
        GridRect(m.row, m.col, m.bottom, m.right),
        hr: h,
        hc: v,
      )) {
        throw const LayoutError('header-merge');
      }
    }
    return _with(headerRows: h, headerCols: v);
  }

  /// How many days a sheet covers; dates past the last day move onto it.
  TableLayout withPeriod(int days, bool monday) {
    final d = days.clamp(1, 62);
    return _with(
      periodDays: d,
      startMonday: monday,
      cells: {
        for (final e in cells.entries)
          e.key: e.value.isDate && e.value.day >= d
              ? e.value.copyWith(day: d - 1)
              : e.value,
      },
    );
  }

  /// The table's data becomes [values].
  TableLayout withData(List<String> values) =>
      _with(data: List.unmodifiable(values));

  /// The value of the data written like [value] (whatever its capitals), if any.
  String? dataLike(String value) {
    final v = value.trim().toLowerCase();
    return data.where((x) => x.toLowerCase() == v).firstOrNull;
  }

  /// What still has to be chosen before saving: 'fill-data' (a place of data with no list).
  String? get problem {
    for (final (_, _, cell) in fills) {
      if (cell.source == FillSource.list && cell.listId == null) {
        return 'fill-data';
      }
    }
    return null;
  }

  static (int, int) _parse(String k) {
    final i = k.indexOf(':');
    return (int.parse(k.substring(0, i)), int.parse(k.substring(i + 1)));
  }

  static String _moved(
    String k, {
    int? rowFrom,
    int? colFrom,
    required int by,
  }) {
    final (r, c) = _parse(k);
    return key(
      rowFrom != null && r >= rowFrom ? r + by : r,
      colFrom != null && c >= colFrom ? c + by : c,
    );
  }
}

/// Ready-made tables to start from; each is an ordinary table afterwards, changed freely. The cells
/// under the titles are left empty, to fill.
class TableStarters {
  static LayoutCell _title(String text) => LayoutCell(text: text, bold: true);

  /// A table of [rows] by [cols], its first row for titles.
  static TableLayout blank({int rows = 4, int cols = 3}) => TableLayout(
    rows: rows,
    cols: cols,
    headerRows: 1,
    cells: {
      for (var c = 0; c < cols; c++)
        TableLayout.key(0, c): LayoutCell(bold: true, shade: CellShade.soft),
    },
  );

  /// The chosen days of the week as rows (a sheet is a week from Monday), each split into [lines]
  /// lines (with their names, or none), and a place to fill under each column.
  static TableLayout week({
    List<int> days = const [1, 2, 3, 4, 5],
    int lines = 1,
    List<String> lineNames = const [],
    List<String> columns = const [''],
    String dayTitle = '',
  }) => _rows(
    labels: [
      for (final d in days)
        LayoutCell(type: CellType.date, day: d - 1, bold: true),
    ],
    lines: lines,
    lineNames: lineNames,
    columns: columns,
    cornerTitle: dayTitle,
    periodDays: 7,
    monday: true,
  );

  /// One row for each of [days] days from the first day of a sheet.
  static TableLayout calendar({
    int days = 7,
    List<String> columns = const [''],
    String dayTitle = '',
  }) => _rows(
    labels: [
      for (var d = 0; d < days; d++)
        LayoutCell(type: CellType.date, day: d, bold: true),
    ],
    lines: 1,
    lineNames: const [],
    columns: columns,
    cornerTitle: dayTitle,
    periodDays: days,
    monday: false,
  );

  /// Rows with their own names (teams, rooms ...).
  static TableLayout named({
    List<String> rows = const ['', ''],
    List<String> columns = const [''],
  }) => _rows(
    labels: [for (final r in rows) _title(r)],
    lines: 1,
    lineNames: const [],
    columns: columns,
    cornerTitle: '',
    periodDays: 7,
    monday: false,
  );

  static TableLayout _rows({
    required List<LayoutCell> labels,
    required int lines,
    required List<String> lineNames,
    required List<String> columns,
    required String cornerTitle,
    required int periodDays,
    required bool monday,
  }) {
    final named = lines > 1 && lineNames.length == lines;
    final hc = named ? 2 : 1;
    final cells = <String, LayoutCell>{
      TableLayout.key(0, 0): _title(cornerTitle),
      if (named) TableLayout.key(0, 1): _title(''),
      for (var c = 0; c < columns.length; c++)
        TableLayout.key(0, hc + c): _title(columns[c]),
    };
    final merges = <CellMerge>[];
    for (var i = 0; i < labels.length; i++) {
      final r = 1 + i * lines;
      cells[TableLayout.key(r, 0)] = labels[i];
      if (lines > 1) merges.add(CellMerge(r, 0, lines, 1));
      for (var l = 0; l < lines; l++) {
        if (named) {
          cells[TableLayout.key(r + l, 1)] = LayoutCell(text: lineNames[l]);
        }
      }
    }
    return TableLayout(
      rows: 1 + labels.length * lines,
      cols: hc + columns.length,
      headerRows: 1,
      headerCols: hc,
      merges: merges,
      cells: cells,
      periodDays: periodDays,
      startMonday: monday,
    );
  }
}
