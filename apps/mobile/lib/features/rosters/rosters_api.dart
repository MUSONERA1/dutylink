import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase_providers.dart';
import '../duties/routine.dart';

/// What the rows of a table are.
class RowKind {
  /// The chosen days of the week; a sheet is one week.
  static const weekdays = 'WEEKDAYS';

  /// Every calendar day of the interval chosen for a sheet (only the chosen days of the week).
  static const dates = 'DATES';

  /// Rows the maker names (Team A, Room 1 ...); a sheet covers the interval chosen for it.
  static const custom = 'CUSTOM';
}

/// What a column holds.
class ColumnSource {
  /// Values of a data list the maker created (meals, rooms, tasks ...).
  static const list = 'LIST';

  /// Members of the group (fair turns, and each person is told).
  static const people = 'PEOPLE';
}

/// A column of a table: its name, what it holds, and how many in each place.
class RosterColumn {
  RosterColumn({
    required this.name,
    this.people = 1,
    this.source = ColumnSource.list,
    this.listId,
  });

  factory RosterColumn.fromJson(Map<String, dynamic> j) => RosterColumn(
    name: j['name'] as String,
    people: (j['people'] as num).toInt(),
    source: (j['source'] as String?) ?? ColumnSource.people,
    listId: j['list_id'] as String?,
  );

  String name;

  /// How many in each place (people or values).
  int people;

  /// [ColumnSource.list] or [ColumnSource.people].
  String source;

  /// The data list, for [ColumnSource.list].
  String? listId;

  bool get holdsPeople => source == ColumnSource.people;

  Map<String, dynamic> toJson() => {
    'name': name,
    'people': people,
    'source': source,
    if (source == ColumnSource.list) 'list_id': listId,
  };
}

/// A list of values the maker creates once and fills tables with.
class RosterList {
  const RosterList({
    required this.id,
    required this.name,
    required this.items,
    this.usedBy = const [],
  });

  factory RosterList.fromJson(Map<String, dynamic> j) => RosterList(
    id: j['id'] as String,
    name: j['name'] as String,
    items: ((j['items'] as List?) ?? const []).cast<String>(),
    usedBy: ((j['used_by'] as List?) ?? const []).cast<String>(),
  );

  final String id;
  final String name;
  final List<String> items;

  /// The tables that use it.
  final List<String> usedBy;
}

List<RosterColumn> _columns(Object? v) => ((v as List?) ?? const [])
    .cast<Map<String, dynamic>>()
    .map(RosterColumn.fromJson)
    .toList();

DateTime? _day(Object? v) => v == null ? null : parseDay(v as String);

/// A table of a group.
class Roster {
  const Roster({
    required this.id,
    required this.name,
    required this.columns,
    this.rowKind = RowKind.weekdays,
    this.days = const [1, 2, 3, 4, 5, 6, 7],
    this.rowNames = const [],
    this.lines = 1,
    this.lineNames = const [],
    this.pool = const [],
    this.canEdit = false,
    this.lastSharedStart,
    this.lastSharedEnd,
    this.sheets = 0,
  });

  factory Roster.fromJson(Map<String, dynamic> j) => Roster(
    id: j['id'] as String,
    name: j['name'] as String,
    rowKind: (j['row_kind'] as String?) ?? RowKind.weekdays,
    days: ((j['days'] as List?) ?? const [])
        .map((d) => (d as num).toInt())
        .toList(),
    rowNames: ((j['row_names'] as List?) ?? const []).cast<String>(),
    lines: (j['lines'] as num?)?.toInt() ?? 1,
    lineNames: ((j['line_names'] as List?) ?? const []).cast<String>(),
    columns: _columns(j['columns']),
    pool: ((j['pool'] as List?) ?? const []).cast<String>(),
    canEdit: (j['can_edit'] as bool?) ?? false,
    lastSharedStart: _day(j['last_shared_start']),
    lastSharedEnd: _day(j['last_shared_end']),
    sheets: (j['sheets'] as num?)?.toInt() ?? 0,
  );

  final String id;
  final String name;

  /// [RowKind.weekdays], [RowKind.dates] or [RowKind.custom].
  final String rowKind;

  /// 1 = Monday ... 7 = Sunday (for days of the week and calendar days).
  final List<int> days;

  /// The rows of a table with its own rows.
  final List<String> rowNames;

  /// How many lines each row is split into (Morning, Evening ...), and their names (or none).
  final int lines;
  final List<String> lineNames;
  final List<RosterColumn> columns;

  /// Who may be placed; empty = every member.
  final List<String> pool;
  final bool canEdit;
  final DateTime? lastSharedStart;
  final DateTime? lastSharedEnd;

  /// How many sheets this person can open.
  final int sheets;
}

/// A row of a sheet: its key in the cells, its label, and its date (none for named rows).
class SheetRow {
  const SheetRow({required this.key, required this.label, this.date});

  factory SheetRow.fromJson(Map<String, dynamic> j) => SheetRow(
    key: j['key'] as String,
    label: j['label'] as String,
    date: _day(j['date']),
  );

  final String key;
  final String label;
  final DateTime? date;
}

/// The key of one place of a sheet: its row, line and column.
String cellKey(String row, int line, int column) => '$row|$line|$column';

/// One filled copy of a table, for a period.
class RosterSheet {
  const RosterSheet({
    required this.rosterId,
    required this.name,
    required this.rowKind,
    required this.columns,
    required this.periodStart,
    required this.periodEnd,
    required this.rows,
    required this.status,
    required this.canEdit,
    required this.cells,
    required this.names,
    this.pool = const [],
    this.lines = 1,
    this.lineNames = const [],
    this.lists = const {},
  });

  factory RosterSheet.fromJson(Map<String, dynamic> j) => RosterSheet(
    rosterId: j['roster_id'] as String,
    name: j['name'] as String,
    rowKind: (j['row_kind'] as String?) ?? RowKind.weekdays,
    columns: _columns(j['columns']),
    periodStart: parseDay(j['period_start'] as String),
    periodEnd: parseDay(j['period_end'] as String),
    rows: ((j['rows'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(SheetRow.fromJson)
        .toList(),
    status: j['status'] as String,
    canEdit: (j['can_edit'] as bool?) ?? false,
    cells: _cells(j['cells']),
    names: ((j['names'] as Map?) ?? const {}).cast<String, String>(),
    pool: ((j['pool'] as List?) ?? const []).cast<String>(),
    lines: (j['lines'] as num?)?.toInt() ?? 1,
    lineNames: ((j['line_names'] as List?) ?? const []).cast<String>(),
    lists: {
      for (final e in ((j['lists'] as Map?) ?? const {}).entries)
        e.key as String: (e.value as List).cast<String>(),
    },
  );

  final String rosterId;
  final String name;
  final String rowKind;
  final List<RosterColumn> columns;
  final DateTime periodStart;
  final DateTime periodEnd;
  final List<SheetRow> rows;

  /// NEW (nothing saved), DRAFT (saved, not shared) or SHARED.
  final String status;
  final bool canEdit;
  final Map<String, List<String>> cells;

  /// Names of the group's members, by id.
  final Map<String, String> names;

  /// Who may be placed; empty = every member.
  final List<String> pool;

  /// Lines of each row, and their names (or none).
  final int lines;
  final List<String> lineNames;

  /// The values of the data lists the columns use, by list.
  final Map<String, List<String>> lists;

  /// "Morning", or "Line 2" when the lines have no names.
  String lineName(int line, String Function(int number) unnamed) =>
      line < lineNames.length ? lineNames[line] : unnamed(line + 1);

  /// How a value of a place reads: a person's name, or the value itself.
  String show(int column, String value) =>
      columns[column].holdsPeople ? (names[value] ?? '…') : value;
}

/// A saved sheet in the list of a table.
class SheetSummary {
  const SheetSummary({
    required this.periodStart,
    required this.periodEnd,
    required this.status,
    this.filled = 0,
  });

  factory SheetSummary.fromJson(Map<String, dynamic> j) => SheetSummary(
    periodStart: parseDay(j['period_start'] as String),
    periodEnd: parseDay(j['period_end'] as String),
    status: j['status'] as String,
    filled: (j['filled'] as num?)?.toInt() ?? 0,
  );

  final DateTime periodStart;
  final DateTime periodEnd;
  final String status;

  /// How many places have somebody.
  final int filled;
}

/// What the maker sets for a table.
class RosterDraft {
  const RosterDraft({
    required this.name,
    required this.rowKind,
    required this.columns,
    this.days = const [],
    this.rowNames = const [],
    this.pool = const [],
    this.lines = 1,
    this.lineNames = const [],
  });

  final String name;
  final String rowKind;
  final List<int> days;
  final List<String> rowNames;
  final List<RosterColumn> columns;
  final List<String> pool;
  final int lines;
  final List<String> lineNames;

  Map<String, dynamic> toParams() => {
    'p_name': name,
    'p_row_kind': rowKind,
    'p_days': days,
    'p_row_names': rowNames,
    'p_columns': columns.map((c) => c.toJson()).toList(),
    'p_pool': pool,
    'p_lines': lines,
    'p_line_names': lineNames,
  };
}

abstract class RostersApi {
  Future<List<Roster>> rosters(String groupId);
  Future<String> create(String groupId, RosterDraft draft);
  Future<void> update(String rosterId, RosterDraft draft);
  Future<void> delete(String rosterId);

  /// The saved sheets of a table, newest first (members: the shared ones).
  Future<List<SheetSummary>> sheets(String rosterId);

  /// The sheet starting on [start] (for days of the week: the week of [start]). Without [end], a
  /// saved sheet keeps its own last day and a new one lasts a week.
  Future<RosterSheet> sheet(String rosterId, DateTime start, {DateTime? end});
  Future<void> saveSheet(
    String rosterId,
    DateTime start,
    DateTime end,
    Map<String, List<String>> cells,
  );
  Future<Map<String, List<String>>> autoFill(
    String rosterId,
    DateTime start,
    DateTime end,
  );

  /// The people of the sheet that started on [from], placed row by row on the sheet [start]-[end].
  Future<Map<String, List<String>>> copyFrom(
    String rosterId,
    DateTime from,
    DateTime start,
    DateTime end,
  );
  Future<void> share(
    String rosterId,
    DateTime start, {
    required bool group,
    required bool people,
  });

  /// Who was given the right to make tables (by the admin).
  Future<Set<String>> tableMakers(String groupId);
  Future<void> setTableMaker(String groupId, String userId, bool on);

  /// The data lists of a group, which tables are filled with.
  Future<List<RosterList>> lists(String groupId);
  Future<String> saveList(
    String groupId, {
    String? listId,
    required String name,
    required List<String> items,
  });
  Future<void> deleteList(String listId);
}

Map<String, List<String>> _cells(Object? v) => {
  for (final e in ((v as Map?) ?? const {}).entries)
    e.key as String: (e.value as List).cast<String>(),
};

class SupabaseRostersApi implements RostersApi {
  SupabaseRostersApi(this._ref);

  final Ref _ref;

  Future<dynamic> _rpc(String fn, Map<String, dynamic> params) =>
      _ref.read(supabaseClientProvider).rpc(fn, params: params);

  @override
  Future<List<Roster>> rosters(String groupId) async =>
      ((await _rpc('list_rosters', {'p_group': groupId})) as List)
          .cast<Map<String, dynamic>>()
          .map(Roster.fromJson)
          .toList();

  @override
  Future<String> create(String groupId, RosterDraft draft) async =>
      await _rpc('create_roster', {'p_group': groupId, ...draft.toParams()})
          as String;

  @override
  Future<void> update(String rosterId, RosterDraft draft) async {
    await _rpc('update_roster', {'p_roster': rosterId, ...draft.toParams()});
  }

  @override
  Future<void> delete(String rosterId) async {
    await _rpc('delete_roster', {'p_roster': rosterId});
  }

  @override
  Future<List<SheetSummary>> sheets(String rosterId) async =>
      ((await _rpc('list_roster_sheets', {'p_roster': rosterId})) as List)
          .cast<Map<String, dynamic>>()
          .map(SheetSummary.fromJson)
          .toList();

  @override
  Future<RosterSheet> sheet(
    String rosterId,
    DateTime start, {
    DateTime? end,
  }) async => RosterSheet.fromJson(
    (await _rpc('get_roster_sheet', {
              'p_roster': rosterId,
              'p_start': isoDay(start),
              'p_end': end == null ? null : isoDay(end),
            })
            as Map)
        .cast<String, dynamic>(),
  );

  @override
  Future<void> saveSheet(
    String rosterId,
    DateTime start,
    DateTime end,
    Map<String, List<String>> cells,
  ) async {
    await _rpc('save_roster_sheet', {
      'p_roster': rosterId,
      'p_start': isoDay(start),
      'p_end': isoDay(end),
      'p_cells': cells,
    });
  }

  @override
  Future<Map<String, List<String>>> autoFill(
    String rosterId,
    DateTime start,
    DateTime end,
  ) async => _cells(
    await _rpc('auto_fill_roster_sheet', {
      'p_roster': rosterId,
      'p_start': isoDay(start),
      'p_end': isoDay(end),
    }),
  );

  @override
  Future<Map<String, List<String>>> copyFrom(
    String rosterId,
    DateTime from,
    DateTime start,
    DateTime end,
  ) async => _cells(
    await _rpc('copy_roster_sheet', {
      'p_roster': rosterId,
      'p_from': isoDay(from),
      'p_start': isoDay(start),
      'p_end': isoDay(end),
    }),
  );

  @override
  Future<void> share(
    String rosterId,
    DateTime start, {
    required bool group,
    required bool people,
  }) async {
    await _rpc('share_roster_sheet', {
      'p_roster': rosterId,
      'p_start': isoDay(start),
      'p_group': group,
      'p_people': people,
    });
  }

  @override
  Future<Set<String>> tableMakers(String groupId) async => {
    for (final r
        in ((await _rpc('list_member_grants', {'p_group': groupId})) as List)
            .cast<Map<String, dynamic>>())
      if (r['permission'] == 'MANAGE_TABLES') r['user_id'] as String,
  };

  @override
  Future<void> setTableMaker(String groupId, String userId, bool on) async {
    await _rpc('grant_permission', {
      'p_group': groupId,
      'p_user': userId,
      'p_permission': 'MANAGE_TABLES',
      'p_on': on,
    });
  }

  @override
  Future<List<RosterList>> lists(String groupId) async =>
      ((await _rpc('list_roster_lists', {'p_group': groupId})) as List)
          .cast<Map<String, dynamic>>()
          .map(RosterList.fromJson)
          .toList();

  @override
  Future<String> saveList(
    String groupId, {
    String? listId,
    required String name,
    required List<String> items,
  }) async =>
      await _rpc('save_roster_list', {
            'p_group': groupId,
            'p_list': listId,
            'p_name': name,
            'p_items': items,
          })
          as String;

  @override
  Future<void> deleteList(String listId) async {
    await _rpc('delete_roster_list', {'p_list': listId});
  }
}

final rosterListsProvider = FutureProvider.autoDispose
    .family<List<RosterList>, String>(
      (ref, groupId) => ref.watch(rostersApiProvider).lists(groupId),
    );

final rostersApiProvider = Provider<RostersApi>(
  (ref) => SupabaseRostersApi(ref),
);

final rostersProvider = FutureProvider.autoDispose.family<List<Roster>, String>(
  (ref, groupId) => ref.watch(rostersApiProvider).rosters(groupId),
);

/// The Monday of the week of [d].
DateTime mondayOf(DateTime d) {
  final day = DateTime.utc(d.year, d.month, d.day);
  return day.subtract(Duration(days: day.weekday - 1));
}
