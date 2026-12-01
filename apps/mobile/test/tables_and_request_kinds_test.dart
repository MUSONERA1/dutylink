import 'dart:convert';

import 'package:dutylink/features/chat/chat_card.dart';
import 'package:dutylink/features/chat/chat_models.dart';
import 'package:dutylink/features/groups/permissions.dart';
import 'package:dutylink/features/requests/my_status_screen.dart';
import 'package:dutylink/features/requests/request_types.dart';
import 'package:dutylink/features/requests/requests_api.dart';
import 'package:dutylink/features/rosters/roster_data_screens.dart';
import 'package:dutylink/features/rosters/rosters_api.dart';
import 'package:dutylink/features/rosters/rosters_screens.dart';
import 'package:dutylink/features/rosters/table_designer.dart';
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
  RosterSheet Function(DateTime start)? sheetOf;

  /// Sheets of other tables, by table.
  final byRoster = <String, RosterSheet Function(DateTime)>{};
  List<SheetSummary> saved = [];
  Map<String, List<String>> savedCells = {};
  Map<String, List<String>> autoResult = {};
  Map<String, List<String>> copyResult = {};
  Set<String> makers = {};
  List<RosterList> dataLists = [];
  final calls = <String>[];

  /// The table sent by the last create or update.
  TableLayout? sentLayout;

  /// Each sheet asked for, by the day asked.
  final asked = <String>[];

  static Map<String, List<String>> _copy(Map<String, List<String>> m) => {
    for (final e in m.entries) e.key: [...e.value],
  };

  @override
  Future<List<Roster>> rosters(String groupId) async => list;

  @override
  Future<String> create(
    String groupId, {
    required String name,
    required TableLayout layout,
    List<String> pool = const [],
  }) async {
    sentLayout = layout;
    calls.add('create:$name:${pool.join(',')}');
    return 'ro-new';
  }

  @override
  Future<void> update(
    String rosterId, {
    required String name,
    required TableLayout layout,
    List<String> pool = const [],
  }) async {
    sentLayout = layout;
    calls.add('update:$rosterId:$name');
  }

  @override
  Future<void> delete(String rosterId) async => calls.add('delete:$rosterId');

  @override
  Future<List<SheetSummary>> sheets(String rosterId) async => saved;

  @override
  Future<RosterSheet> sheet(String rosterId, DateTime start) async {
    asked.add(day(start));
    return (byRoster[rosterId] ?? sheetOf!)(start);
  }

  @override
  Future<void> saveSheet(
    String rosterId,
    DateTime start,
    Map<String, List<String>> cells,
  ) async {
    savedCells = _copy(cells);
    calls.add(
      'save:${day(start)}:${(cells.keys.toList()..sort()).map((k) => '$k=${cells[k]!.join('+')}').join(';')}',
    );
  }

  @override
  Future<Map<String, List<String>>> autoFill(
    String rosterId,
    DateTime start,
  ) async {
    calls.add('auto:${day(start)}');
    return _copy(autoResult);
  }

  @override
  Future<Map<String, List<String>>> copyFrom(
    String rosterId,
    DateTime from,
    DateTime start,
  ) async {
    calls.add('copy:${day(from)}->${day(start)}');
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

/// A menu by day (Monday and Tuesday, each split into Lunch and Dinner): a column of meals (a data
/// list) and a column of cooks (members, up to two in a place).
TableLayout menuLayout() =>
    TableStarters.week(
      days: const [1, 2],
      lines: 2,
      lineNames: const ['Lunch', 'Dinner'],
      columns: const ['Meal', 'Cook'],
      dayTitle: 'Day',
    ).setCells(
      [
        for (var r = 1; r <= 4; r++) ...[(r, 2), (r, 3)],
      ],
      (c, i) => i.isEven
          ? c.copyWith(source: FillSource.list, listId: 'l1')
          : c.copyWith(source: FillSource.people, max: 2),
    );

RosterSheet _menu(
  DateTime start, {
  String status = 'NEW',
  bool canEdit = true,
  Map<String, List<String>> cells = const {},
  List<String> pool = const [],
}) {
  final monday = mondayOf(start);
  return RosterSheet(
    rosterId: 'ro1',
    name: 'Menu',
    layout: menuLayout(),
    periodStart: monday,
    periodEnd: monday.add(const Duration(days: 6)),
    status: status,
    canEdit: canEdit,
    cells: cells,
    names: _names,
    lists: const {
      'l1': ['Rice', 'Beans', 'Chapati'],
    },
    pool: pool,
  );
}

/// Teams (rows of their own) with a leader (a member) and a note typed by hand; sheets of 30 days.
RosterSheet _teams(DateTime start) {
  final layout =
      TableStarters.named(
        rows: const ['Team A', 'Team B'],
        columns: const ['Leader', 'Note'],
      ).withPeriod(30, false).setCells(const [
        (1, 1),
        (2, 1),
      ], (c, _) => c.copyWith(source: FillSource.people));
  return RosterSheet(
    rosterId: 'ro2',
    name: 'Teams',
    layout: layout,
    periodStart: start,
    periodEnd: start.add(const Duration(days: 29)),
    status: 'DRAFT',
    canEdit: true,
    cells: const {},
    names: _names,
  );
}

const _meals = RosterList(
  id: 'l1',
  name: 'Meals',
  items: ['Rice', 'Beans', 'Chapati'],
  usedBy: ['Menu'],
);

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
    testWidgets(
      'the list: any table, its size, its sheets, the last one shared',
      (tester) async {
        await _pump(
          tester,
          const RostersScreen(groupId: 'g1'),
          rosters: FakeRostersApi()
            ..list = [
              Roster(
                id: 'ro1',
                name: 'Menu',
                layout: menuLayout(),
                canEdit: true,
                lastSharedStart: DateTime.utc(2026, 11, 23),
                lastSharedEnd: DateTime.utc(2026, 11, 29),
              ),
              Roster(
                id: 'ro2',
                name: 'Teams',
                layout: _teams(DateTime.utc(2026, 12, 2)).layout,
                canEdit: true,
              ),
            ],
        );
        expect(
          find.text('5 × 4 · Weekly · Last shared: Week of Nov 23'),
          findsOneWidget,
        );
        expect(find.text('3 × 3 · Sheets of 30 days'), findsOneWidget);
        expect(find.byKey(const Key('roster-new')), findsOneWidget);
        expect(find.byKey(const Key('roster-data')), findsOneWidget);
        expect(find.byKey(const Key('table-makers')), findsOneWidget);
      },
    );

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
      expect(find.text('No table yet.'), findsOneWidget);
    });

    testWidgets('data: a list of values, one per line', (tester) async {
      final rosters = FakeRostersApi()..dataLists = [_meals];
      await _pump(
        tester,
        const RosterListsScreen(groupId: 'g1'),
        rosters: rosters,
      );
      expect(find.text('Rice, Beans, Chapati\nUsed by: Menu'), findsOneWidget);
      await tester.tap(find.byKey(const Key('data-new')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('data-name')), 'Drinks');
      await tester.enterText(
        find.byKey(const Key('data-values')),
        'Tea\n\nCoffee\n tea',
      );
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

    Future<void> tap(WidgetTester tester, String key) async {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'making a table: start from a week, write titles, fill a whole column from data, save',
      (tester) async {
        final rosters = FakeRostersApi()..dataLists = [_meals];
        await _pump(
          tester,
          const TableDesignerScreen(groupId: 'g1'),
          rosters: rosters,
        );
        for (final s in ['blank', 'week', 'calendar', 'named']) {
          expect(find.byKey(Key('starter-card-$s')), findsOneWidget);
        }
        await tap(tester, 'starter-week'); // Monday to Friday, two columns
        expect(find.text('Day 1 of the sheet'), findsOneWidget);
        expect(find.text('Day 5 of the sheet'), findsOneWidget);
        expect(find.text('Typed by hand'), findsNWidgets(10));
        await tester.enterText(find.byKey(const Key('table-name')), 'Menu');

        // A title: tap a cell to choose it, tap it again to write in it.
        await tap(tester, 'cell-0-1');
        await tap(tester, 'cell-0-1');
        await tester.enterText(find.byKey(const Key('edit-text')), 'Meal');
        await tap(tester, 'edit-apply');
        expect(find.text('Meal'), findsOneWidget);

        // The whole column below it holds meals.
        await tap(tester, 'cell-1-1');
        await tap(tester, 'tool-select-more');
        await tap(tester, 'cell-5-1');
        await tap(tester, 'tab-cell');
        await tap(tester, 'tool-edit');
        expect(find.text('Edit 5 cells'), findsOneWidget);
        await tap(tester, 'edit-holds');
        await tester.tap(find.text('Meals (3 values)').last);
        await tester.pumpAndSettle();
        await tap(tester, 'edit-apply');
        expect(find.text('Meals'), findsNWidgets(5));

        await tap(tester, 'table-save');
        expect(rosters.calls, ['create:Menu:']);
        final sent = rosters.sentLayout!;
        expect(sent.cellAt(0, 1).text, 'Meal');
        expect([
          for (var r = 1; r <= 5; r++) sent.cellAt(r, 1).listId,
        ], List.filled(5, 'l1'));
        expect(sent.cellAt(1, 2).source, FillSource.text);
        expect(sent.startMonday, isTrue);
      },
    );

    testWidgets('like a word processor: add rows and columns, merge, undo', (
      tester,
    ) async {
      await _pump(tester, const TableDesignerScreen(groupId: 'g1'));
      await tap(tester, 'starter-blank'); // 4 rows, 3 columns
      expect(find.byKey(const Key('cell-4-0')), findsNothing);
      await tap(tester, 'cell-1-1');
      await tap(tester, 'tool-row-below');
      expect(find.byKey(const Key('cell-4-0')), findsOneWidget);
      await tap(tester, 'tool-col-right');
      expect(find.byKey(const Key('cell-0-3')), findsOneWidget);

      await tap(tester, 'cell-1-1');
      await tap(tester, 'tool-select-more');
      await tap(tester, 'cell-2-2');
      await tap(tester, 'tool-merge');
      expect(
        find.byKey(const Key('cell-2-2')),
        findsNothing,
      ); // inside the merge
      await tap(tester, 'table-undo');
      expect(find.byKey(const Key('cell-2-2')), findsOneWidget);
    });

    testWidgets('a merge cannot cross the title row; a table needs a name', (
      tester,
    ) async {
      await _pump(tester, const TableDesignerScreen(groupId: 'g1'));
      await tap(tester, 'starter-blank');
      await tap(tester, 'cell-0-1');
      await tap(tester, 'tool-select-more');
      await tap(tester, 'cell-1-1');
      await tap(tester, 'tool-merge');
      expect(
        find.text('Merged cells cannot cross the title rows or columns.'),
        findsOneWidget,
      );
      await tap(tester, 'table-save');
      expect(find.text('Write a name.'), findsOneWidget);
    });

    testWidgets('changing a table opens it as it is', (tester) async {
      final rosters = FakeRostersApi()..dataLists = [_meals];
      await _pump(
        tester,
        TableDesignerScreen(
          groupId: 'g1',
          existing: Roster(id: 'ro1', name: 'Menu', layout: menuLayout()),
        ),
        rosters: rosters,
      );
      expect(find.byKey(const Key('starter-card-blank')), findsNothing);
      expect(find.text('Lunch'), findsNWidgets(2));
      await tap(tester, 'table-save');
      expect(rosters.calls, ['update:ro1:Menu']);
    });

    Future<FakeRostersApi> openMenu(
      WidgetTester tester, {
      FakeRostersApi? rosters,
      DateTime? today,
      FakeGroupsApi? groups,
    }) async {
      final api = rosters ?? FakeRostersApi();
      api.sheetOf ??= (start) => _menu(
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
        groups: groups,
      );
      return api;
    }

    testWidgets('a sheet is the table itself: tap a place to fill it', (
      tester,
    ) async {
      final rosters = await openMenu(tester);
      expect(rosters.asked, ['2026-12-02']);
      expect(find.text('Week of Nov 30'), findsOneWidget);
      expect(find.text('Mon, Nov 30'), findsOneWidget);
      expect(find.text('Lunch'), findsNWidgets(2));

      await tap(tester, 'cell-1-2');
      expect(find.text('Choose 1'), findsOneWidget);
      await tap(tester, 'cell-pick-Rice');
      await tap(tester, 'cell-pick-done');
      expect(_text(tester, 'cell-text-1-2'), 'Rice');

      await tap(tester, 'cell-1-3');
      await tap(tester, 'cell-pick-Ann');
      await tap(tester, 'cell-pick-Bea');
      expect(
        tester
            .widget<CheckboxListTile>(find.byKey(const Key('cell-pick-Cy')))
            .onChanged,
        isNull,
      );
      await tap(tester, 'cell-pick-done');
      expect(_text(tester, 'cell-text-1-3'), 'Ann, Bea');

      await tap(tester, 'roster-week-save');
      expect(rosters.calls.last, 'save:2026-11-30:1:2=Rice;1:3=u1+u2');
      await tap(tester, 'roster-share-both');
      expect(rosters.calls.last, 'share:2026-11-30:true:true');
      expect(find.text('Saved and shared.'), findsOneWidget);
      expect(find.byKey(const Key('roster-status-SHARED')), findsOneWidget);
    });

    testWidgets('a place typed by hand', (tester) async {
      final rosters = FakeRostersApi()..byRoster['ro2'] = _teams;
      await _pump(
        tester,
        RosterSheetScreen(
          groupId: 'g1',
          rosterId: 'ro2',
          today: DateTime(2026, 12, 2),
        ),
        rosters: rosters,
      );
      expect(find.text('Dec 2 – Dec 31'), findsOneWidget);
      await tap(tester, 'cell-1-2');
      await tester.enterText(find.byKey(const Key('text-place')), 'Bring keys');
      await tap(tester, 'text-place-save');
      expect(_text(tester, 'cell-text-1-2'), 'Bring keys');
    });

    testWidgets('filled automatically, or from a past sheet', (tester) async {
      final rosters = await openMenu(
        tester,
        rosters: FakeRostersApi()
          ..autoResult = {
            '1:2': ['Beans'],
            '1:3': ['u3', 'me'],
          }
          ..copyResult = {
            '2:2': ['Chapati'],
          },
      );
      await tap(tester, 'roster-auto');
      expect(rosters.calls, ['auto:2026-11-30']);
      expect(_text(tester, 'cell-text-1-3'), 'Cy, Me');

      await tap(tester, 'roster-copy');
      expect(find.text('No saved sheet yet.'), findsOneWidget);
      rosters.saved = [
        SheetSummary(
          periodStart: DateTime.utc(2026, 11, 23),
          periodEnd: DateTime.utc(2026, 11, 29),
          status: 'SHARED',
          filled: 6,
        ),
      ];
      await tap(tester, 'roster-copy');
      expect(find.text('Week of Nov 23 · 6 places filled'), findsOneWidget);
      await tap(tester, 'copy-from-2026-11-23');
      expect(rosters.calls.last, 'copy:2026-11-23->2026-11-30');
      expect(_text(tester, 'cell-text-2-2'), 'Chapati');
      expect(find.text('Copied. Check it, then save.'), findsOneWidget);
    });

    testWidgets('move and swap: only between places of the same kind', (
      tester,
    ) async {
      await openMenu(
        tester,
        rosters: FakeRostersApi()
          ..sheetOf = (w) => _menu(
            w,
            status: 'DRAFT',
            cells: {
              '1:2': ['Rice'],
              '3:2': ['Beans'],
              '1:3': ['u1'],
            },
          ),
      );
      await tap(tester, 'roster-swap');
      await tap(tester, 'cell-1-2'); // Rice is picked
      await tap(tester, 'cell-1-3'); // a place of people
      expect(
        find.text(
          'It can only go to a place that holds the same kind of thing.',
        ),
        findsOneWidget,
      );
      await tap(tester, 'cell-2-2'); // empty: it moves
      expect(_text(tester, 'cell-text-2-2'), 'Rice');
      expect(_text(tester, 'cell-text-1-2'), 'Tap to fill');

      await tap(tester, 'cell-2-2');
      await tap(tester, 'cell-3-2'); // full: swap
      await tap(tester, 'swap-with-Beans');
      expect(_text(tester, 'cell-text-2-2'), 'Beans');
      expect(_text(tester, 'cell-text-3-2'), 'Rice');
    });

    testWidgets('moving between sheets, and opening a saved one', (
      tester,
    ) async {
      final rosters = await openMenu(
        tester,
        rosters: FakeRostersApi()
          ..saved = [
            SheetSummary(
              periodStart: DateTime.utc(2026, 11, 16),
              periodEnd: DateTime.utc(2026, 11, 22),
              status: 'SHARED',
              filled: 4,
            ),
          ],
      );
      await tap(tester, 'roster-week-next');
      expect(rosters.asked, ['2026-12-02', '2026-12-07']);
      expect(find.text('Week of Dec 7'), findsOneWidget);
      await tap(tester, 'roster-history');
      expect(find.text('Shared · 4 places filled'), findsOneWidget);
      await tap(tester, 'sheet-2026-11-16');
      expect(rosters.asked.last, '2026-11-16');
    });

    testWidgets(
      'members see a sheet only once it is shared, and only read it',
      (tester) async {
        final member = _groups(admin: false, permissions: {});
        await openMenu(
          tester,
          rosters: FakeRostersApi()
            ..sheetOf = (w) => _menu(w, status: 'DRAFT', canEdit: false),
          groups: member,
        );
        expect(find.byKey(const Key('roster-not-shared')), findsOneWidget);
        expect(find.byKey(const Key('roster-week-save')), findsNothing);
      },
    );

    testWidgets('a shared sheet is read-only for members', (tester) async {
      await openMenu(
        tester,
        rosters: FakeRostersApi()
          ..sheetOf = (w) => _menu(
            w,
            status: 'SHARED',
            canEdit: false,
            cells: {
              '1:3': ['u1', 'u2'],
            },
          ),
        groups: _groups(admin: false, permissions: {}),
      );
      expect(_text(tester, 'cell-text-1-3'), 'Ann, Bea');
      await tap(tester, 'cell-1-3');
      expect(find.byKey(const Key('cell-pick-done')), findsNothing);
      expect(find.byKey(const Key('roster-auto')), findsNothing);
    });

    testWidgets('in the chat a shared table shows with its merged cells', (
      tester,
    ) async {
      final body = jsonEncode({
        'v': 2,
        'title': 'Menu',
        'subtitle': '30 Nov – 06 Dec 2026',
        'footer': 'Shared by Me',
        'grid': {
          'rows': 3,
          'cols': 2,
          'hr': 1,
          'hc': 1,
          'w': [],
          'merges': [
            {'r': 1, 'c': 0, 'rs': 2, 'cs': 1},
          ],
          't': {
            '0:1': 'Meal',
            '1:0': 'Mon 30 Nov',
            '1:1': 'Rice',
            '2:1': 'Beans',
          },
          's': {
            '0:1': {'b': true},
          },
        },
      });
      await _pump(
        tester,
        Scaffold(
          body: ListView(
            children: [
              ChatCard(
                message: ChatMessage(
                  id: 'm1',
                  clientId: 'c1',
                  kind: 'CARD',
                  body: body,
                  createdAt: DateTime.utc(2026, 11, 30, 8),
                ),
              ),
            ],
          ),
        ),
      );
      expect(find.byKey(const Key('card-grid')), findsOneWidget);
      expect(find.text('Menu'), findsOneWidget);
      expect(find.text('Mon 30 Nov'), findsOneWidget);
      expect(find.text('Beans'), findsOneWidget);
      expect(
        find.byKey(const Key('cell-2-0')),
        findsNothing,
      ); // merged into 1:0
      expect(cardPreview(body), '\u{1F4CB} Menu');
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
      await tap(tester, 'maker-Ann');
      await tap(tester, 'maker-Bea');
      expect(rosters.calls, ['maker:u1:true', 'maker:u2:false']);
    });
  });
}
