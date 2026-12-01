import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase_providers.dart';
import '../duties/routine.dart';
import 'table_layout.dart';

export 'table_layout.dart';

DateTime? _day(Object? v) => v == null ? null : parseDay(v as String);

Map<String, List<String>> _cells(Object? v) => {
  for (final e in ((v as Map?) ?? const {}).entries)
    e.key as String: (e.value as List).map((x) => '$x').toList(),
};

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

/// A table of a group.
class Roster {
  const Roster({
    required this.id,
    required this.name,
    required this.layout,
    this.pool = const [],
    this.canEdit = false,
    this.lastSharedStart,
    this.lastSharedEnd,
    this.sheets = 0,
  });

  factory Roster.fromJson(Map<String, dynamic> j) => Roster(
    id: j['id'] as String,
    name: j['name'] as String,
    layout: TableLayout.fromJson((j['layout'] as Map).cast<String, dynamic>()),
    pool: ((j['pool'] as List?) ?? const []).cast<String>(),
    canEdit: (j['can_edit'] as bool?) ?? false,
    lastSharedStart: _day(j['last_shared_start']),
    lastSharedEnd: _day(j['last_shared_end']),
    sheets: (j['sheets'] as num?)?.toInt() ?? 0,
  );

  final String id;
  final String name;
  final TableLayout layout;

  /// Who may be placed in places of people; empty = every member.
  final List<String> pool;
  final bool canEdit;
  final DateTime? lastSharedStart;
  final DateTime? lastSharedEnd;

  /// How many sheets this person can open.
  final int sheets;
}

/// One filled copy of a table, for its days.
class RosterSheet {
  const RosterSheet({
    required this.rosterId,
    required this.name,
    required this.layout,
    required this.periodStart,
    required this.periodEnd,
    required this.status,
    required this.canEdit,
    required this.cells,
    this.names = const {},
    this.lists = const {},
    this.pool = const [],
  });

  factory RosterSheet.fromJson(Map<String, dynamic> j) => RosterSheet(
    rosterId: j['roster_id'] as String,
    name: j['name'] as String,
    layout: TableLayout.fromJson((j['layout'] as Map).cast<String, dynamic>()),
    periodStart: parseDay(j['period_start'] as String),
    periodEnd: parseDay(j['period_end'] as String),
    status: j['status'] as String,
    canEdit: (j['can_edit'] as bool?) ?? false,
    cells: _cells(j['cells']),
    names: ((j['names'] as Map?) ?? const {}).cast<String, String>(),
    lists: {
      for (final e in ((j['lists'] as Map?) ?? const {}).entries)
        e.key as String: (e.value as List).cast<String>(),
    },
    pool: ((j['pool'] as List?) ?? const []).cast<String>(),
  );

  final String rosterId;
  final String name;
  final TableLayout layout;
  final DateTime periodStart;
  final DateTime periodEnd;

  /// NEW (nothing saved), DRAFT (saved, not shared) or SHARED.
  final String status;
  final bool canEdit;

  /// What each place to fill holds, by its cell (`row:col`).
  final Map<String, List<String>> cells;

  /// Names of the group's members, by id.
  final Map<String, String> names;

  /// The values of the data lists the table uses, by list.
  final Map<String, List<String>> lists;

  /// Who may be placed in places of people; empty = every member.
  final List<String> pool;

  /// The date shown by a date cell.
  DateTime dateOf(LayoutCell cell) => periodStart.add(Duration(days: cell.day));

  /// How a value of a place reads: a person's name, or the value itself.
  String show(LayoutCell place, String value) =>
      place.source == FillSource.people ? (names[value] ?? '…') : value;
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

  /// How many values the places hold.
  final int filled;
}

abstract class RostersApi {
  Future<List<Roster>> rosters(String groupId);
  Future<String> create(
    String groupId, {
    required String name,
    required TableLayout layout,
    List<String> pool = const [],
  });
  Future<void> update(
    String rosterId, {
    required String name,
    required TableLayout layout,
    List<String> pool = const [],
  });
  Future<void> delete(String rosterId);

  /// The saved sheets of a table, newest first (members: the shared ones).
  Future<List<SheetSummary>> sheets(String rosterId);

  /// The sheet that holds [start] (from that day, or from its Monday when the table says so).
  Future<RosterSheet> sheet(String rosterId, DateTime start);
  Future<void> saveSheet(
    String rosterId,
    DateTime start,
    Map<String, List<String>> cells,
  );
  Future<Map<String, List<String>>> autoFill(String rosterId, DateTime start);

  /// What the sheet that started on [from] held, for the sheet from [start].
  Future<Map<String, List<String>>> copyFrom(
    String rosterId,
    DateTime from,
    DateTime start,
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
  Future<String> create(
    String groupId, {
    required String name,
    required TableLayout layout,
    List<String> pool = const [],
  }) async =>
      await _rpc('create_roster', {
            'p_group': groupId,
            'p_name': name,
            'p_layout': layout.toJson(),
            'p_pool': pool,
          })
          as String;

  @override
  Future<void> update(
    String rosterId, {
    required String name,
    required TableLayout layout,
    List<String> pool = const [],
  }) async {
    await _rpc('update_roster', {
      'p_roster': rosterId,
      'p_name': name,
      'p_layout': layout.toJson(),
      'p_pool': pool,
    });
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
  Future<RosterSheet> sheet(String rosterId, DateTime start) async =>
      RosterSheet.fromJson(
        (await _rpc('get_roster_sheet', {
                  'p_roster': rosterId,
                  'p_start': isoDay(start),
                })
                as Map)
            .cast<String, dynamic>(),
      );

  @override
  Future<void> saveSheet(
    String rosterId,
    DateTime start,
    Map<String, List<String>> cells,
  ) async {
    await _rpc('save_roster_sheet', {
      'p_roster': rosterId,
      'p_start': isoDay(start),
      'p_cells': cells,
    });
  }

  @override
  Future<Map<String, List<String>>> autoFill(
    String rosterId,
    DateTime start,
  ) async => _cells(
    await _rpc('auto_fill_roster_sheet', {
      'p_roster': rosterId,
      'p_start': isoDay(start),
    }),
  );

  @override
  Future<Map<String, List<String>>> copyFrom(
    String rosterId,
    DateTime from,
    DateTime start,
  ) async => _cells(
    await _rpc('copy_roster_sheet', {
      'p_roster': rosterId,
      'p_from': isoDay(from),
      'p_start': isoDay(start),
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

final rostersApiProvider = Provider<RostersApi>(
  (ref) => SupabaseRostersApi(ref),
);

final rostersProvider = FutureProvider.autoDispose.family<List<Roster>, String>(
  (ref, groupId) => ref.watch(rostersApiProvider).rosters(groupId),
);

final rosterListsProvider = FutureProvider.autoDispose
    .family<List<RosterList>, String>(
      (ref, groupId) => ref.watch(rostersApiProvider).lists(groupId),
    );

/// The Monday of the week of [d].
DateTime mondayOf(DateTime d) {
  final day = DateTime.utc(d.year, d.month, d.day);
  return day.subtract(Duration(days: day.weekday - 1));
}
