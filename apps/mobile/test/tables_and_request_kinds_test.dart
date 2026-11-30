import 'package:dutylink/features/groups/permissions.dart';
import 'package:dutylink/features/requests/my_status_screen.dart';
import 'package:dutylink/features/requests/request_types.dart';
import 'package:dutylink/features/requests/requests_api.dart';
import 'package:dutylink/features/rosters/roster_data_screens.dart';
import 'package:dutylink/features/rosters/rosters_api.dart';
import 'package:dutylink/features/rosters/rosters_screens.dart';
import 'package:dutylink/features/myduties/my_duties_api.dart';
import 'package:dutylink/features/myduties/my_duties_models.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'groups_test_helpers.dart';
import 'requests_test.dart' show FakeRequestsApi;

String day(DateTime d) => d.toIso8601String().substring(0, 10);

class FakeRequestTypesApi implements RequestTypesApi {
  List<RequestType> list = [];
  final calls = <String>[];

  @override
  Future<List<RequestType>> types(String groupId) async => list;

  @override
  Future<void> save(
    String groupId, {
    String? typeId,
    required String name,
    required bool makesUnavailable,
    required List<String> approvers,
    bool active = true,
  }) async => calls.add(
    'save:${typeId ?? 'new'}:$name:$makesUnavailable:${approvers.join(',')}:$active',
  );

  @override
  Future<String> send(
    String typeId, {
    required DateTime from,
    required DateTime to,
    String? note,
    String? medicalPath,
  }) async {
    calls.add('send:$typeId:${day(from)}:${day(to)}:${note ?? ''}');
    return 'r1';
  }
}

class FakeRostersApi implements RostersApi {
  List<Roster> list = [];
  RosterSheet Function(DateTime start, DateTime? end)? sheetOf;

  /// Sheets of other tables, by table.
  final byRoster = <String, RosterSheet Function(DateTime, DateTime?)>{};
  List<SheetSummary> saved = [];
  Map<String, List<String>> savedCells = {};
  Map<String, List<String>> autoResult = {};
  Map<String, List<String>> copyResult = {};
  Set<String> makers = {};
  final calls = <String>[];

  /// Each sheet asked for: its first day, and its last day when one was given.
  final asked = <String>[];

  List<RosterList> dataLists = [];

  static String _draft(RosterDraft d) =>
      '${d.name}:${d.rowKind}:${d.days.join(',')}:${d.rowNames.join(',')}:'
      '${d.lines}:${d.lineNames.join('/')}:'
      '${d.columns.map((c) => '${c.name}/${c.people}/${c.holdsPeople ? 'people' : c.listId}').join(',')}:'
      '${d.pool.join(',')}';

  static Map<String, List<String>> _copy(Map<String, List<String>> m) => {
    for (final e in m.entries) e.key: [...e.value],
  };

  @override
  Future<List<Roster>> rosters(String groupId) async => list;

  @override
  Future<String> create(String groupId, RosterDraft draft) async {
    calls.add('create:${_draft(draft)}');
    return 'ro-new';
  }

  @override
  Future<void> update(String rosterId, RosterDraft draft) async =>
      calls.add('update:$rosterId:${_draft(draft)}');

  @override
  Future<void> delete(String rosterId) async => calls.add('delete:$rosterId');

  @override
  Future<List<SheetSummary>> sheets(String rosterId) async => saved;

  @override
  Future<RosterSheet> sheet(
    String rosterId,
    DateTime start, {
    DateTime? end,
  }) async {
    asked.add('${day(start)}${end == null ? '' : '..${day(end)}'}');
    return (byRoster[rosterId] ?? sheetOf!)(start, end);
  }

  @override
  Future<void> saveSheet(
    String rosterId,
    DateTime start,
    DateTime end,
    Map<String, List<String>> cells,
  ) async {
    savedCells = _copy(cells);
    calls.add(
      'save:${day(start)}..${day(end)}:${(cells.keys.toList()..sort()).map((k) => '$k=${cells[k]!.join('+')}').join(';')}',
    );
  }

  @override
  Future<Map<String, List<String>>> autoFill(
    String rosterId,
    DateTime start,
    DateTime end,
  ) async {
    calls.add('auto:${day(start)}..${day(end)}');
    return _copy(autoResult);
  }

  @override
  Future<Map<String, List<String>>> copyFrom(
    String rosterId,
    DateTime from,
    DateTime start,
    DateTime end,
  ) async {
    calls.add('copy:${day(from)}->${day(start)}..${day(end)}');
    return _copy(copyResult);
  }

  @override
  Future<void> share(
    String rosterId,
    DateTime start, {
    required bool group,
    required bool people,
  }) async => calls.add('share:${day(start)}:$group:$people');

  @override
  Future<Set<String>> tableMakers(String groupId) async => {...makers};

  @override
  Future<void> setTableMaker(String groupId, String userId, bool on) async =>
      calls.add('maker:$userId:$on');

  @override
  Future<List<RosterList>> lists(String groupId) async => dataLists;

  @override
  Future<String> saveList(
    String groupId, {
    String? listId,
    required String name,
    required List<String> items,
  }) async {
    calls.add('saveList:${listId ?? 'new'}:$name:${items.join(',')}');
    return listId ?? 'l-new';
  }

  @override
  Future<void> deleteList(String listId) async =>
      calls.add('deleteList:$listId');
}

class _NoNotes implements MyDutiesApi {
  @override
  Future<List<AppNotification>> notifications() async => [];
  @override
  noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

final _members = [
  member('me', 'Me', isAdmin: true),
  member('u1', 'Ann'),
  member('u2', 'Bea'),
  member('u3', 'Cy'),
];

final _names = {'me': 'Me', 'u1': 'Ann', 'u2': 'Bea', 'u3': 'Cy'};

/// The admin by default: every role responsibility, and making tables.
FakeGroupsApi _groups({bool admin = true, Set<String>? permissions}) =>
    FakeGroupsApi()
      ..groups = [makeGroup(isAdmin: admin)]
      ..memberList = _members
      ..permissions =
          permissions ?? {...GroupPermission.all, GroupPermission.manageTables};

/// A table by days of the week (Monday and Tuesday): the sheet of the week of [start].
RosterSheet _week(
  DateTime start, {
  String status = 'NEW',
  bool canEdit = true,
  Map<String, List<String>> cells = const {},
  List<String> pool = const [],
}) {
  final monday = mondayOf(start);
  return RosterSheet(
    rosterId: 'ro1',
    name: 'Cleaning',
    rowKind: RowKind.weekdays,
    columns: [
      RosterColumn(name: 'Kitchen', people: 2, source: ColumnSource.people),
      RosterColumn(name: 'Gate', source: ColumnSource.people),
    ],
    periodStart: monday,
    periodEnd: monday.add(const Duration(days: 6)),
    rows: [
      SheetRow(key: '1', label: 'Mon', date: monday),
      SheetRow(
        key: '2',
        label: 'Tue',
        date: monday.add(const Duration(days: 1)),
      ),
    ],
    status: status,
    canEdit: canEdit,
    cells: cells,
    names: _names,
    pool: pool,
  );
}

/// A table with its own rows (Team A, Team B), for the dates asked.
RosterSheet _teams(DateTime start, DateTime? end) => RosterSheet(
  rosterId: 'ro2',
  name: 'Teams',
  rowKind: RowKind.custom,
  columns: [
    RosterColumn(name: 'Leader', source: ColumnSource.people),
    RosterColumn(name: 'Members', people: 2, source: ColumnSource.people),
  ],
  periodStart: start,
  periodEnd: end ?? start.add(const Duration(days: 6)),
  rows: const [
    SheetRow(key: '0', label: 'Team A'),
    SheetRow(key: '1', label: 'Team B'),
  ],
  status: 'DRAFT',
  canEdit: true,
  cells: const {},
  names: _names,
);

/// A menu by days of the week (Monday only), each day split into Lunch and Dinner, with a column of
/// meals (a data list) and a column of cooks (people).
RosterSheet _menu(
  DateTime start, {
  Map<String, List<String>> cells = const {},
}) {
  final monday = mondayOf(start);
  return RosterSheet(
    rosterId: 'ro4',
    name: 'Menu',
    rowKind: RowKind.weekdays,
    columns: [
      RosterColumn(name: 'Meal', listId: 'l1'),
      RosterColumn(name: 'Cook', source: ColumnSource.people),
    ],
    periodStart: monday,
    periodEnd: monday.add(const Duration(days: 6)),
    rows: [SheetRow(key: '1', label: 'Mon', date: monday)],
    status: 'DRAFT',
    canEdit: true,
    cells: cells,
    names: _names,
    lines: 2,
    lineNames: const ['Lunch', 'Dinner'],
    lists: const {
      'l1': ['Rice', 'Beans', 'Chapati'],
    },
  );
}

String _text(WidgetTester tester, String key) =>
    (tester.widget(find.byKey(Key(key))) as Text).data!;

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  FakeGroupsApi? groups,
  FakeRostersApi? rosters,
  FakeRequestTypesApi? types,
  FakeRequestsApi? requests,
}) => pumpScreen(
  tester,
  screen,
  api: groups ?? _groups(),
  overrides: [
    rostersApiProvider.overrideWithValue(rosters ?? FakeRostersApi()),
    requestTypesApiProvider.overrideWithValue(types ?? FakeRequestTypesApi()),
    requestsApiProvider.overrideWithValue(requests ?? FakeRequestsApi()),
    myDutiesApiProvider.overrideWithValue(_NoNotes()),
    profileProvider.overrideWith(
      (ref) async =>
          Profile(id: 'me', phoneE164: '+250788000001', displayName: 'Me'),
    ),
  ],
);

const _sick = RequestType(
  id: 't-sick',
  name: 'Sick',
  kind: 'SICK',
  makesUnavailable: true,
  active: true,
);

void main() {
  group('kinds of request', () {
    testWidgets('the admin sees each kind and who confirms it', (tester) async {
      final types = FakeRequestTypesApi()
        ..list = [
          const RequestType(
            id: 't-sick',
            name: 'Sick',
            kind: 'SICK',
            makesUnavailable: true,
            active: true,
            approvers: [(id: 'u2', name: 'Bea')],
          ),
          const RequestType(
            id: 't-break',
            name: 'Break',
            kind: 'BREAK',
            makesUnavailable: true,
            active: true,
          ),
          const RequestType(
            id: 't-train',
            name: 'Training',
            kind: 'OTHER',
            makesUnavailable: false,
            active: false,
          ),
        ];
      await _pump(
        tester,
        const RequestTypesScreen(groupId: 'g1'),
        types: types,
      );
      expect(find.text('Confirmed by Bea'), findsOneWidget);
      expect(
        find.text('Confirmed by the leaders who handle requests'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Confirmed by the leaders who handle requests · Does not take the person off duty · Not used',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the admin adds a kind and chooses who confirms it', (
      tester,
    ) async {
      final types = FakeRequestTypesApi();
      await _pump(
        tester,
        const RequestTypesScreen(groupId: 'g1'),
        types: types,
      );
      await tester.tap(find.byKey(const Key('request-type-new')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('request-type-save')));
      await tester.pumpAndSettle();
      expect(find.text('Write a name.'), findsOneWidget);
      expect(types.calls, isEmpty);

      await tester.enterText(
        find.byKey(const Key('request-type-name')),
        'Training',
      );
      await tester.tap(find.byKey(const Key('request-type-blocks')));
      await tester.tap(find.byKey(const Key('approver-Bea')));
      await tester.tap(find.byKey(const Key('approver-Cy')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('request-type-save')));
      await tester.pumpAndSettle();
      expect(types.calls, ['save:new:Training:false:u2,u3:true']);
    });

    testWidgets('Sick and Break always take the person off duty', (
      tester,
    ) async {
      await _pump(
        tester,
        const RequestTypeEditor(groupId: 'g1', existing: _sick),
      );
      final blocks = tester.widget<SwitchListTile>(
        find.byKey(const Key('request-type-blocks')),
      );
      expect(blocks.value, isTrue);
      expect(blocks.onChanged, isNull);
      expect(find.byKey(const Key('request-type-active')), findsOneWidget);
    });

    testWidgets(
      'members send Sick to the chosen people, and see the kinds the admin made',
      (tester) async {
        final types = FakeRequestTypesApi()
          ..list = [
            const RequestType(
              id: 't-sick',
              name: 'Sick',
              kind: 'SICK',
              makesUnavailable: true,
              active: true,
              approvers: [(id: 'u2', name: 'Bea')],
            ),
            const RequestType(
              id: 't-break',
              name: 'Break',
              kind: 'BREAK',
              makesUnavailable: true,
              active: false,
            ),
            const RequestType(
              id: 't-train',
              name: 'Training',
              kind: 'OTHER',
              makesUnavailable: false,
              active: true,
            ),
          ];
        final requests = FakeRequestsApi();
        await _pump(
          tester,
          const MyStatusScreen(groupId: 'g1'),
          types: types,
          requests: requests,
        );
        // Break was turned off by the admin; Training is an extra kind.
        expect(find.byKey(const Key('request-break')), findsNothing);
        expect(find.byKey(const Key('request-kind-Training')), findsOneWidget);

        await tester.tap(find.byKey(const Key('im-sick')));
        await tester.pumpAndSettle();
        expect(find.text('Confirmed by Bea'), findsOneWidget);
        await tester.tap(find.byKey(const Key('request-send')));
        await tester.pumpAndSettle();
        expect(types.calls.single, startsWith('send:t-sick:'));
        expect(requests.calls, isEmpty);

        await tester.tap(find.byKey(const Key('request-kind-Training')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('request-photo')), findsNothing);
        await tester.enterText(
          find.byKey(const Key('request-note')),
          'First aid course',
        );
        await tester.tap(find.byKey(const Key('request-send')));
        await tester.pumpAndSettle();
        expect(types.calls.last, startsWith('send:t-train:'));
        expect(types.calls.last, endsWith(':First aid course'));
      },
    );

    testWidgets('a request of an own kind shows its name', (tester) async {
      final requests = FakeRequestsApi()
        ..status = const MyStatus(status: 'OTHER', typeName: 'Training')
        ..mine = [
          AvailabilityRequest(
            id: 'r1',
            userId: 'me',
            displayName: 'Me',
            kind: 'OTHER',
            typeName: 'Training',
            startsOn: DateTime.utc(2026, 11, 30),
            endsOn: DateTime.utc(2026, 12, 1),
            status: 'APPROVED',
          ),
        ];
      await _pump(
        tester,
        const MyStatusScreen(groupId: 'g1'),
        requests: requests,
      );
      expect(
        (tester.widget(find.byKey(const Key('current-status'))) as Text).data,
        'Training',
      );
      expect(find.textContaining('Training · Nov 30'), findsOneWidget);
    });
  });

  group('tables', () {
    final rosterList = [
      Roster(
        id: 'ro1',
        name: 'Cleaning',
        days: const [1, 2],
        columns: [
          RosterColumn(name: 'Kitchen', people: 2, source: ColumnSource.people),
          RosterColumn(name: 'Gate', source: ColumnSource.people),
        ],
        canEdit: true,
        lastSharedStart: DateTime.utc(2026, 11, 23),
        lastSharedEnd: DateTime.utc(2026, 11, 29),
      ),
      Roster(
        id: 'ro3',
        name: 'Gate',
        rowKind: RowKind.dates,
        days: const [1, 2, 3, 4, 5],
        columns: [RosterColumn(name: 'Night', source: ColumnSource.people)],
        canEdit: true,
        lastSharedStart: DateTime.utc(2026, 11, 30),
        lastSharedEnd: DateTime.utc(2026, 12, 9),
      ),
      Roster(
        id: 'ro4',
        name: 'Menu',
        days: const [1],
        lines: 2,
        lineNames: const ['Lunch', 'Dinner'],
        columns: [
          RosterColumn(name: 'Meal', listId: 'l1'),
          RosterColumn(name: 'Cook', source: ColumnSource.people),
        ],
        canEdit: true,
      ),
      Roster(
        id: 'ro2',
        name: 'Teams',
        rowKind: RowKind.custom,
        rowNames: const ['Team A', 'Team B'],
        columns: [
          RosterColumn(name: 'Leader', source: ColumnSource.people),
          RosterColumn(name: 'Members', people: 2, source: ColumnSource.people),
        ],
        canEdit: true,
      ),
    ];
    const meals = RosterList(
      id: 'l1',
      name: 'Meals',
      items: ['Rice', 'Beans', 'Chapati'],
      usedBy: ['Menu'],
    );

    testWidgets('the admin makes any table, its data, and decides who else can', (
      tester,
    ) async {
      await _pump(
        tester,
        const RostersScreen(groupId: 'g1'),
        rosters: FakeRostersApi()..list = rosterList,
      );
      expect(
        find.text('Mon, Tue · Kitchen, Gate · Last shared: Week of Nov 23'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Calendar days (Mon, Tue, Wed, Thu, Fri) · Night · Last shared: Nov 30 – Dec 9',
        ),
        findsOneWidget,
      );
      expect(find.text('Mon · Lunch / Dinner · Meal, Cook'), findsOneWidget);
      expect(find.text('Team A, Team B · Leader, Members'), findsOneWidget);
      expect(find.byKey(const Key('roster-new')), findsOneWidget);
      expect(find.byKey(const Key('roster-data')), findsOneWidget);
      expect(find.byKey(const Key('table-makers')), findsOneWidget);
    });

    testWidgets('with no table yet, the admin sees the three steps', (
      tester,
    ) async {
      // Even when the server's list of rights does not name it (an older server).
      await _pump(
        tester,
        const RostersScreen(groupId: 'g1'),
        groups: _groups(permissions: {...GroupPermission.all}),
      );
      expect(find.textContaining('1. Create your data'), findsOneWidget);
      expect(find.byKey(const Key('roster-data-empty')), findsOneWidget);
      expect(find.byKey(const Key('roster-new-empty')), findsOneWidget);
      expect(find.byKey(const Key('roster-new')), findsOneWidget);
    });

    testWidgets('a leader role does not make tables; members only read', (
      tester,
    ) async {
      await _pump(
        tester,
        const RostersScreen(groupId: 'g1'),
        groups: _groups(admin: false, permissions: {...GroupPermission.all}),
      );
      expect(find.byKey(const Key('roster-new')), findsNothing);
      expect(find.byKey(const Key('roster-data')), findsNothing);
      expect(find.byKey(const Key('table-makers')), findsNothing);
      expect(find.text('No table yet.'), findsOneWidget);
    });

    testWidgets('data: a list of values, one per line', (tester) async {
      final rosters = FakeRostersApi()..dataLists = [meals];
      await _pump(
        tester,
        const RosterListsScreen(groupId: 'g1'),
        rosters: rosters,
      );
      expect(find.text('Rice, Beans, Chapati\nUsed by: Menu'), findsOneWidget);
      await tester.tap(find.byKey(const Key('data-new')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('data-save')));
      await tester.pumpAndSettle();
      expect(find.text('Write a name.'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('data-name')), 'Drinks');
      await tester.enterText(
        find.byKey(const Key('data-values')),
        'Tea\n\nCoffee\n tea',
      );
      await tester.pumpAndSettle();
      expect(find.text('3 values'), findsOneWidget);
      await tester.tap(find.byKey(const Key('data-save')));
      await tester.pumpAndSettle();
      expect(find.text('A value is written twice.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('data-values')),
        'Tea\nCoffee\nMilk',
      );
      await tester.tap(find.byKey(const Key('data-save')));
      await tester.pumpAndSettle();
      expect(rosters.calls, ['saveList:new:Drinks:Tea,Coffee,Milk']);
    });

    Future<void> holds(WidgetTester tester, int column, String choice) async {
      await tester.tap(find.byKey(Key('roster-column-$column-holds')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice).last);
      await tester.pumpAndSettle();
    }

    testWidgets(
      'a table filled with data: rows split into named lines, a column of data and one of people',
      (tester) async {
        final rosters = FakeRostersApi()..dataLists = [meals];
        await _pump(
          tester,
          const RosterEditor(groupId: 'g1'),
          rosters: rosters,
        );
        await tester.enterText(find.byKey(const Key('roster-name')), 'Menu');
        await tester.enterText(
          find.byKey(const Key('roster-column-0')),
          'Meal',
        );
        await tester.tap(find.byKey(const Key('roster-save')));
        await tester.pumpAndSettle();
        expect(find.text('Choose what every column holds.'), findsOneWidget);
        await holds(tester, 0, 'Meals (3 values)');

        await tester.tap(find.byKey(const Key('roster-lines-plus')));
        await tester.pumpAndSettle();
        expect(find.text('2 lines'), findsOneWidget);
        await tester.enterText(find.byKey(const Key('roster-line-0')), 'Lunch');
        await tester.tap(find.byKey(const Key('roster-save')));
        await tester.pumpAndSettle();
        expect(find.text('Name every line, or none.'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('roster-line-1')),
          'Dinner',
        );

        await tester.tap(find.byKey(const Key('roster-add-column')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('roster-column-1')),
          'Cook',
        );
        await holds(tester, 1, 'Members of the group');
        await tester.tap(find.byKey(const Key('roster-save')));
        await tester.pumpAndSettle();
        expect(rosters.calls, [
          'create:Menu:WEEKDAYS:1,2,3,4,5::2:Lunch/Dinner:Meal/1/l1,Cook/1/people:',
        ]);
      },
    );

    testWidgets('with no data yet, the editor says to create it first', (
      tester,
    ) async {
      await _pump(tester, const RosterEditor(groupId: 'g1'));
      expect(find.byKey(const Key('roster-no-data')), findsOneWidget);
      // Who may be placed only matters for a column of people.
      expect(find.byKey(const Key('roster-chosen')), findsNothing);
    });

    testWidgets('a table of calendar days, filled with people', (tester) async {
      final rosters = FakeRostersApi();
      await _pump(tester, const RosterEditor(groupId: 'g1'), rosters: rosters);
      await tester.tap(find.byKey(const Key('roster-kind-DATES')));
      await tester.pumpAndSettle();
      expect(find.text('Days of the week to include'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('roster-name')), 'Gate');
      await tester.enterText(find.byKey(const Key('roster-column-0')), 'Night');
      await holds(tester, 0, 'Members of the group');
      await tester.tap(find.byKey(const Key('roster-save')));
      await tester.pumpAndSettle();
      expect(rosters.calls, [
        'create:Gate:DATES:1,2,3,4,5::1::Night/1/people:',
      ]);
    });

    testWidgets('any table: rows of its own', (tester) async {
      final rosters = FakeRostersApi()..dataLists = [meals];
      await _pump(tester, const RosterEditor(groupId: 'g1'), rosters: rosters);
      await tester.tap(find.byKey(const Key('roster-kind-CUSTOM')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('roster-day-1')), findsNothing);
      await tester.enterText(find.byKey(const Key('roster-name')), 'Teams');
      await tester.enterText(find.byKey(const Key('roster-row-0')), 'Team A');
      await tester.tap(find.byKey(const Key('roster-add-row')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('roster-row-1')), 'team a');
      await tester.enterText(find.byKey(const Key('roster-column-0')), 'Snack');
      await holds(tester, 0, 'Meals (3 values)');
      await tester.tap(find.byKey(const Key('roster-save')));
      await tester.pumpAndSettle();
      expect(find.text('Give every row a different name.'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('roster-row-1')), 'Team B');
      await tester.tap(find.byKey(const Key('roster-save')));
      await tester.pumpAndSettle();
      expect(rosters.calls, [
        'create:Teams:CUSTOM::Team A,Team B:1::Snack/1/l1:',
      ]);
    });

    testWidgets('the kind of rows stays once a sheet is saved', (tester) async {
      await _pump(
        tester,
        RosterEditor(
          groupId: 'g1',
          existing: Roster(
            id: 'ro1',
            name: 'Cleaning',
            days: const [1, 2],
            columns: [
              RosterColumn(name: 'Kitchen', source: ColumnSource.people),
            ],
            sheets: 3,
          ),
        ),
      );
      expect(
        tester
            .widget<RadioListTile<String>>(
              find.byKey(const Key('roster-kind-CUSTOM')),
            )
            .enabled,
        isFalse,
      );
    });

    testWidgets('a table of chosen people only', (tester) async {
      final rosters = FakeRostersApi();
      await _pump(tester, const RosterEditor(groupId: 'g1'), rosters: rosters);
      await tester.enterText(find.byKey(const Key('roster-name')), 'Gate');
      await tester.enterText(find.byKey(const Key('roster-column-0')), 'Night');
      await holds(tester, 0, 'Members of the group');
      await tester.tap(find.byKey(const Key('roster-chosen')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('roster-save')));
      await tester.pumpAndSettle();
      expect(find.text('Choose at least one person.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('roster-pool-Ann')));
      await tester.tap(find.byKey(const Key('roster-pool-Cy')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('roster-save')));
      await tester.pumpAndSettle();
      expect(
        rosters.calls.single,
        'create:Gate:WEEKDAYS:1,2,3,4,5::1::Night/1/people:u1,u3',
      );
    });

    Future<FakeRostersApi> openWeek(
      WidgetTester tester, {
      FakeRostersApi? rosters,
      DateTime? today,
    }) async {
      final api = rosters ?? FakeRostersApi();
      api.sheetOf ??= (start, _) => _week(
        start,
        status: api.savedCells.isEmpty ? 'NEW' : 'SHARED',
        cells: api.savedCells,
      );
      await _pump(
        tester,
        RosterSheetScreen(
          groupId: 'g1',
          rosterId: 'ro1',
          today: today ?? DateTime(2026, 12, 2), // a Wednesday
        ),
        rosters: api,
      );
      return api;
    }

    testWidgets('filling with data, line by line', (tester) async {
      final rosters = await openWeek(
        tester,
        rosters: FakeRostersApi()..sheetOf = (w, _) => _menu(w),
      );
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Dinner'), findsOneWidget);
      expect(_text(tester, 'cell-text-1-1-0'), 'Not filled yet');
      expect(_text(tester, 'cell-text-1-0-1'), 'Nobody yet (1 place)');
      await tester.tap(find.byKey(const Key('cell-1-0-0')));
      await tester.pumpAndSettle();
      expect(find.text('Mon, Nov 30 · Lunch · Meal'), findsOneWidget);
      expect(find.byKey(const Key('cell-pick-Beans')), findsOneWidget);
      await tester.tap(find.byKey(const Key('cell-pick-Rice')));
      await tester.pumpAndSettle();
      // One in each place: the other values wait.
      expect(
        tester
            .widget<CheckboxListTile>(find.byKey(const Key('cell-pick-Beans')))
            .onChanged,
        isNull,
      );
      await tester.tap(find.byKey(const Key('cell-pick-done')));
      await tester.pumpAndSettle();
      expect(_text(tester, 'cell-text-1-0-0'), 'Rice');
      await tester.tap(find.byKey(const Key('roster-week-save')));
      await tester.pumpAndSettle();
      expect(rosters.calls.last, 'save:2026-11-30..2026-12-06:1|0|0=Rice');
    });

    testWidgets('a value moves only to a place of the same data', (
      tester,
    ) async {
      await openWeek(
        tester,
        rosters: FakeRostersApi()
          ..sheetOf = (w, _) => _menu(
            w,
            cells: {
              '1|0|0': ['Rice'],
              '1|0|1': ['u1'],
            },
          ),
      );
      await tester.tap(find.byKey(const Key('roster-swap')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('swap-1-0-0-Rice')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('move-here-1-1-0')), findsOneWidget);
      expect(find.byKey(const Key('move-here-1-1-1')), findsNothing);
      await tester.tap(find.byKey(const Key('move-here-1-1-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('roster-swap')));
      await tester.pumpAndSettle();
      expect(_text(tester, 'cell-text-1-0-0'), 'Not filled yet');
      expect(_text(tester, 'cell-text-1-1-0'), 'Rice');
      expect(_text(tester, 'cell-text-1-0-1'), 'Ann');
    });

    testWidgets(
      'filling a sheet of people by hand and automatically, then save and share',
      (tester) async {
        final rosters = await openWeek(
          tester,
          rosters: FakeRostersApi()
            ..autoResult = {
              '1|0|0': ['u1', 'u2'],
              '1|0|1': ['u3'],
              '2|0|0': ['u3', 'me'],
              '2|0|1': ['u1'],
            },
        );
        expect(rosters.asked, ['2026-11-30']);
        expect(find.text('Week of Nov 30'), findsOneWidget);
        expect(find.byKey(const Key('roster-status-NEW')), findsOneWidget);
        expect(find.text('Nobody yet (2 places)'), findsNWidgets(2));

        // By hand: at most as many people as the column needs.
        await tester.tap(find.byKey(const Key('cell-1-0-0')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('cell-pick-Ann')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('cell-pick-Bea')));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<CheckboxListTile>(find.byKey(const Key('cell-pick-Cy')))
              .onChanged,
          isNull,
        );
        await tester.tap(find.byKey(const Key('cell-pick-done')));
        await tester.pumpAndSettle();
        expect(_text(tester, 'cell-text-1-0-0'), 'Ann, Bea');

        // Automatically.
        await tester.tap(find.byKey(const Key('roster-auto')));
        await tester.pumpAndSettle();
        expect(rosters.calls, ['auto:2026-11-30..2026-12-06']);
        expect(_text(tester, 'cell-text-2-0-0'), 'Cy, Me');

        await tester.tap(find.byKey(const Key('roster-week-save')));
        await tester.pumpAndSettle();
        expect(
          rosters.calls.last,
          'save:2026-11-30..2026-12-06:1|0|0=u1+u2;1|0|1=u3;2|0|0=u3+me;2|0|1=u1',
        );
        expect(find.text('Saved. Share it?'), findsOneWidget);
        await tester.tap(find.byKey(const Key('roster-share-both')));
        await tester.pumpAndSettle();
        expect(rosters.calls.last, 'share:2026-11-30:true:true');
        expect(find.text('Saved and shared.'), findsOneWidget);
        expect(find.byKey(const Key('roster-status-SHARED')), findsOneWidget);
      },
    );

    testWidgets(
      'by hand: only the people of the table, and where they already are',
      (tester) async {
        await openWeek(
          tester,
          rosters: FakeRostersApi()
            ..sheetOf = (w, _) => _week(
              w,
              pool: ['u1', 'u2'],
              cells: {
                '1|0|1': ['u2'],
              },
            ),
        );
        await tester.tap(find.byKey(const Key('cell-1-0-0')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('cell-pick-Ann')), findsOneWidget);
        expect(find.byKey(const Key('cell-pick-Bea')), findsOneWidget);
        expect(find.byKey(const Key('cell-pick-Cy')), findsNothing);
        expect(find.text('Already in Gate'), findsOneWidget);
      },
    );

    testWidgets('a past sheet is reused for the new one', (tester) async {
      final rosters = await openWeek(
        tester,
        rosters: FakeRostersApi()
          ..copyResult = {
            '1|0|0': ['u3', 'me'],
            '2|0|1': ['u1'],
          },
      );
      await tester.tap(find.byKey(const Key('roster-copy')));
      await tester.pumpAndSettle();
      expect(find.text('No saved sheet yet.'), findsOneWidget);

      rosters.saved = [
        SheetSummary(
          periodStart: DateTime.utc(2026, 11, 23),
          periodEnd: DateTime.utc(2026, 11, 29),
          status: 'SHARED',
          filled: 6,
        ),
      ];
      await tester.tap(find.byKey(const Key('roster-copy')));
      await tester.pumpAndSettle();
      expect(find.text('Week of Nov 23 · 6 places filled'), findsOneWidget);
      await tester.tap(find.byKey(const Key('copy-from-2026-11-23')));
      await tester.pumpAndSettle();
      expect(rosters.calls, ['copy:2026-11-23->2026-11-30..2026-12-06']);
      expect(_text(tester, 'cell-text-1-0-0'), 'Cy, Me');
      expect(_text(tester, 'cell-text-2-0-1'), 'Ann');
      expect(find.text('Copied. Check it, then save.'), findsOneWidget);
    });

    testWidgets('two people swap places', (tester) async {
      final rosters = await openWeek(
        tester,
        rosters: FakeRostersApi()
          ..sheetOf = (w, _) => _week(
            w,
            status: 'DRAFT',
            cells: {
              '1|0|0': ['u1', 'u2'],
              '2|0|1': ['u3'],
            },
          ),
      );
      await tester.tap(find.byKey(const Key('roster-swap')));
      await tester.pumpAndSettle();
      expect(
        _text(tester, 'roster-help'),
        'Tap a name or value. Then tap another to swap them, or tap "Move here" on a place with room.',
      );
      await tester.tap(find.byKey(const Key('swap-1-0-0-Ann')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('swap-2-0-1-Cy')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('roster-swap'))); // done
      await tester.pumpAndSettle();
      expect(_text(tester, 'cell-text-1-0-0'), 'Cy, Bea');
      expect(_text(tester, 'cell-text-2-0-1'), 'Ann');
      await tester.tap(find.byKey(const Key('roster-week-save')));
      await tester.pumpAndSettle();
      expect(
        rosters.calls.last,
        'save:2026-11-30..2026-12-06:1|0|0=u3+u2;2|0|1=u1',
      );
    });

    testWidgets('the scheduler moves one person to another place with room', (
      tester,
    ) async {
      final rosters = await openWeek(
        tester,
        rosters: FakeRostersApi()
          ..sheetOf = (w, _) => _week(
            w,
            status: 'DRAFT',
            cells: {
              '1|0|0': ['u1', 'u2'],
              '1|0|1': ['u3'],
            },
          ),
      );
      await tester.tap(find.byKey(const Key('roster-swap')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('move-here-2-0-1')), findsNothing);
      await tester.tap(find.byKey(const Key('swap-1-0-0-Ann')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('move-here-2-0-1')), findsOneWidget);
      expect(find.byKey(const Key('move-here-2-0-0')), findsOneWidget);
      // Monday Gate is full (one place, Cy).
      expect(find.byKey(const Key('move-here-1-0-1')), findsNothing);
      await tester.tap(find.byKey(const Key('move-here-2-0-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('roster-swap')));
      await tester.pumpAndSettle();
      expect(_text(tester, 'cell-text-1-0-0'), 'Bea');
      expect(_text(tester, 'cell-text-2-0-1'), 'Ann');
      await tester.tap(find.byKey(const Key('roster-week-save')));
      await tester.pumpAndSettle();
      expect(
        rosters.calls.last,
        'save:2026-11-30..2026-12-06:1|0|0=u2;1|0|1=u3;2|0|1=u1',
      );
    });

    testWidgets(
      'own rows: the sheet covers chosen dates, the next one as long',
      (tester) async {
        final rosters = FakeRostersApi()..sheetOf = _teams;
        await _pump(
          tester,
          RosterSheetScreen(
            groupId: 'g1',
            rosterId: 'ro2',
            today: DateTime(2026, 12, 2),
          ),
          rosters: rosters,
        );
        expect(find.text('Nov 30 – Dec 6'), findsOneWidget);
        expect(find.text('Team A'), findsOneWidget);
        expect(find.text('Team B'), findsOneWidget);
        expect(find.byKey(const Key('roster-dates')), findsOneWidget);
        await tester.tap(find.byKey(const Key('roster-week-next')));
        await tester.pumpAndSettle();
        expect(rosters.asked, ['2026-11-30', '2026-12-07..2026-12-13']);
        expect(find.text('Dec 7 – Dec 13'), findsOneWidget);
      },
    );

    testWidgets('saved sheets: open an earlier one', (tester) async {
      final rosters = FakeRostersApi()
        ..saved = [
          SheetSummary(
            periodStart: DateTime.utc(2026, 11, 16),
            periodEnd: DateTime.utc(2026, 11, 22),
            status: 'SHARED',
            filled: 4,
          ),
        ];
      await openWeek(tester, rosters: rosters);
      await tester.tap(find.byKey(const Key('roster-history')));
      await tester.pumpAndSettle();
      expect(find.text('Shared · 4 places filled'), findsOneWidget);
      await tester.tap(find.byKey(const Key('sheet-2026-11-16')));
      await tester.pumpAndSettle();
      expect(rosters.asked.last, '2026-11-16..2026-11-22');
      expect(find.text('Week of Nov 16'), findsOneWidget);
    });

    testWidgets('moving to the next week loads it', (tester) async {
      final rosters = await openWeek(tester, today: DateTime(2026, 11, 30));
      await tester.tap(find.byKey(const Key('roster-week-next')));
      await tester.pumpAndSettle();
      expect(rosters.asked, ['2026-11-30', '2026-12-07']);
      expect(find.text('Week of Dec 7'), findsOneWidget);
    });

    testWidgets('members see a sheet only once it is shared', (tester) async {
      final rosters = FakeRostersApi()
        ..sheetOf = (w, _) => _week(w, status: 'DRAFT', canEdit: false);
      await _pump(
        tester,
        RosterSheetScreen(
          groupId: 'g1',
          rosterId: 'ro1',
          today: DateTime(2026, 11, 30),
        ),
        rosters: rosters,
        groups: _groups(admin: false, permissions: {}),
      );
      expect(find.byKey(const Key('roster-not-shared')), findsOneWidget);
      expect(find.byKey(const Key('roster-week-save')), findsNothing);
      expect(find.byKey(const Key('roster-auto')), findsNothing);
      expect(find.byKey(const Key('roster-swap')), findsNothing);
    });

    testWidgets('a shared sheet is read-only for members', (tester) async {
      final rosters = FakeRostersApi()
        ..sheetOf = (w, _) => _week(
          w,
          status: 'SHARED',
          canEdit: false,
          cells: {
            '1|0|0': ['u1', 'u2'],
          },
        );
      await _pump(
        tester,
        RosterSheetScreen(
          groupId: 'g1',
          rosterId: 'ro1',
          today: DateTime(2026, 11, 30),
        ),
        rosters: rosters,
        groups: _groups(admin: false, permissions: {}),
      );
      expect(_text(tester, 'cell-text-1-0-0'), 'Ann, Bea');
      await tester.tap(find.byKey(const Key('cell-1-0-0')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cell-pick-done')), findsNothing);
      expect(find.byKey(const Key('roster-edit')), findsNothing);
    });

    testWidgets('the admin gives and takes back the right to make tables', (
      tester,
    ) async {
      final rosters = FakeRostersApi()..makers = {'u2'};
      await _pump(
        tester,
        const TableMakersScreen(groupId: 'g1'),
        rosters: rosters,
      );
      final admin = tester.widget<SwitchListTile>(
        find.byKey(const Key('maker-Me')),
      );
      expect(admin.value, isTrue);
      expect(admin.onChanged, isNull);
      expect(
        tester.widget<SwitchListTile>(find.byKey(const Key('maker-Bea'))).value,
        isTrue,
      );
      await tester.tap(find.byKey(const Key('maker-Ann')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('maker-Bea')));
      await tester.pumpAndSettle();
      expect(rosters.calls, ['maker:u1:true', 'maker:u2:false']);
      expect(
        tester.widget<SwitchListTile>(find.byKey(const Key('maker-Ann'))).value,
        isTrue,
      );
      expect(
        tester.widget<SwitchListTile>(find.byKey(const Key('maker-Bea'))).value,
        isFalse,
      );
    });
  });
}
