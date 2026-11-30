import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase_providers.dart';
import '../duties/routine.dart';

/// A column of a weekly table: what is done ("Kitchen") and how many people a day.
class RosterColumn {
  RosterColumn({required this.name, this.people = 1});

  factory RosterColumn.fromJson(Map<String, dynamic> j) => RosterColumn(
    name: j['name'] as String,
    people: (j['people'] as num).toInt(),
  );

  String name;
  int people;

  Map<String, dynamic> toJson() => {'name': name, 'people': people};
}

/// A weekly table: the chosen days of the week are its rows, the columns are named by the admin.
class Roster {
  const Roster({
    required this.id,
    required this.name,
    required this.days,
    required this.columns,
    this.pool = const [],
    this.canEdit = false,
    this.lastSharedWeek,
  });

  factory Roster.fromJson(Map<String, dynamic> j) => Roster(
    id: j['id'] as String,
    name: j['name'] as String,
    days: ((j['days'] as List?) ?? const [])
        .map((d) => (d as num).toInt())
        .toList(),
    columns: ((j['columns'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(RosterColumn.fromJson)
        .toList(),
    pool: ((j['pool'] as List?) ?? const []).cast<String>(),
    canEdit: (j['can_edit'] as bool?) ?? false,
    lastSharedWeek: j['last_shared_week'] == null
        ? null
        : parseDay(j['last_shared_week'] as String),
  );

  final String id;
  final String name;

  /// 1 = Monday ... 7 = Sunday.
  final List<int> days;
  final List<RosterColumn> columns;

  /// Who may be placed; empty = every member.
  final List<String> pool;
  final bool canEdit;
  final DateTime? lastSharedWeek;
}

/// The key of one place of the table: day of the week and column.
String cellKey(int day, int column) => '$day|$column';

/// One week of a table: who is in each place.
class RosterWeek {
  const RosterWeek({
    required this.rosterId,
    required this.name,
    required this.days,
    required this.columns,
    required this.weekStart,
    required this.status,
    required this.canEdit,
    required this.cells,
    required this.names,
    this.pool = const [],
  });

  factory RosterWeek.fromJson(Map<String, dynamic> j) => RosterWeek(
    rosterId: j['roster_id'] as String,
    name: j['name'] as String,
    days: ((j['days'] as List?) ?? const [])
        .map((d) => (d as num).toInt())
        .toList(),
    columns: ((j['columns'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(RosterColumn.fromJson)
        .toList(),
    weekStart: parseDay(j['week_start'] as String),
    status: j['status'] as String,
    canEdit: (j['can_edit'] as bool?) ?? false,
    cells: {
      for (final e in ((j['cells'] as Map?) ?? const {}).entries)
        e.key as String: (e.value as List).cast<String>(),
    },
    names: ((j['names'] as Map?) ?? const {}).cast<String, String>(),
    pool: ((j['pool'] as List?) ?? const []).cast<String>(),
  );

  final String rosterId;
  final String name;
  final List<int> days;
  final List<RosterColumn> columns;
  final DateTime weekStart;

  /// NEW (nothing saved), DRAFT (saved, not shared) or SHARED.
  final String status;
  final bool canEdit;
  final Map<String, List<String>> cells;

  /// Names of the group's members, by id.
  final Map<String, String> names;

  /// Who may be placed; empty = every member.
  final List<String> pool;
}

abstract class RostersApi {
  Future<List<Roster>> rosters(String groupId);
  Future<String> create(
    String groupId, {
    required String name,
    required List<int> days,
    required List<RosterColumn> columns,
    List<String> pool = const [],
  });
  Future<void> update(
    String rosterId, {
    required String name,
    required List<int> days,
    required List<RosterColumn> columns,
    List<String> pool = const [],
  });
  Future<void> delete(String rosterId);
  Future<RosterWeek> week(String rosterId, DateTime weekStart);
  Future<void> saveWeek(
    String rosterId,
    DateTime weekStart,
    Map<String, List<String>> cells,
  );
  Future<Map<String, List<String>>> autoFill(
    String rosterId,
    DateTime weekStart,
  );
  Future<void> share(
    String rosterId,
    DateTime weekStart, {
    required bool group,
    required bool people,
  });

  /// Who was given the right to make tables (by the admin).
  Future<Set<String>> tableMakers(String groupId);
  Future<void> setTableMaker(String groupId, String userId, bool on);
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
    required List<int> days,
    required List<RosterColumn> columns,
    List<String> pool = const [],
  }) async =>
      await _rpc('create_roster', {
            'p_group': groupId,
            'p_name': name,
            'p_days': days,
            'p_columns': columns.map((c) => c.toJson()).toList(),
            'p_pool': pool,
          })
          as String;

  @override
  Future<void> update(
    String rosterId, {
    required String name,
    required List<int> days,
    required List<RosterColumn> columns,
    List<String> pool = const [],
  }) async {
    await _rpc('update_roster', {
      'p_roster': rosterId,
      'p_name': name,
      'p_days': days,
      'p_columns': columns.map((c) => c.toJson()).toList(),
      'p_pool': pool,
    });
  }

  @override
  Future<void> delete(String rosterId) async {
    await _rpc('delete_roster', {'p_roster': rosterId});
  }

  @override
  Future<RosterWeek> week(String rosterId, DateTime weekStart) async =>
      RosterWeek.fromJson(
        (await _rpc('get_roster_week', {
                  'p_roster': rosterId,
                  'p_week': isoDay(weekStart),
                })
                as Map)
            .cast<String, dynamic>(),
      );

  @override
  Future<void> saveWeek(
    String rosterId,
    DateTime weekStart,
    Map<String, List<String>> cells,
  ) async {
    await _rpc('save_roster_week', {
      'p_roster': rosterId,
      'p_week': isoDay(weekStart),
      'p_cells': cells,
    });
  }

  @override
  Future<Map<String, List<String>>> autoFill(
    String rosterId,
    DateTime weekStart,
  ) async {
    final r =
        (await _rpc('auto_fill_roster_week', {
                  'p_roster': rosterId,
                  'p_week': isoDay(weekStart),
                })
                as Map)
            .cast<String, dynamic>();
    return {for (final e in r.entries) e.key: (e.value as List).cast<String>()};
  }

  @override
  Future<void> share(
    String rosterId,
    DateTime weekStart, {
    required bool group,
    required bool people,
  }) async {
    await _rpc('share_roster_week', {
      'p_roster': rosterId,
      'p_week': isoDay(weekStart),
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
}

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
