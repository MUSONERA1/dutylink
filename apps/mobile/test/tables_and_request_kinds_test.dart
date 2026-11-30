import 'package:dutylink/features/groups/permissions.dart';
import 'package:dutylink/features/requests/my_status_screen.dart';
import 'package:dutylink/features/requests/request_types.dart';
import 'package:dutylink/features/requests/requests_api.dart';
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
  RosterWeek Function(DateTime week)? weekOf;
  Map<String, List<String>> saved = {};
  Map<String, List<String>> autoResult = {};
  Set<String> makers = {};
  final calls = <String>[];
  final weeksAsked = <String>[];

  @override
  Future<List<Roster>> rosters(String groupId) async => list;

  @override
  Future<String> create(
    String groupId, {
    required String name,
    required List<int> days,
    required List<RosterColumn> columns,
    List<String> pool = const [],
  }) async {
    calls.add(
      'create:$name:${days.join(',')}:${columns.map((c) => '${c.name}/${c.people}').join(',')}:${pool.join(',')}',
    );
    return 'ro-new';
  }

  @override
  Future<void> update(
    String rosterId, {
    required String name,
    required List<int> days,
    required List<RosterColumn> columns,
    List<String> pool = const [],
  }) async => calls.add('update:$rosterId:$name:${days.join(',')}');

  @override
  Future<void> delete(String rosterId) async => calls.add('delete:$rosterId');

  @override
  Future<RosterWeek> week(String rosterId, DateTime weekStart) async {
    weeksAsked.add(day(weekStart));
    return weekOf!(weekStart);
  }

  @override
  Future<void> saveWeek(
    String rosterId,
    DateTime weekStart,
    Map<String, List<String>> cells,
  ) async {
    saved = cells;
    calls.add(
      'saveWeek:${day(weekStart)}:${(cells.keys.toList()..sort()).map((k) => '$k=${cells[k]!.join('+')}').join(';')}',
    );
  }

  @override
  Future<Map<String, List<String>>> autoFill(
    String rosterId,
    DateTime weekStart,
  ) async {
    calls.add('auto:${day(weekStart)}');
    return autoResult;
  }

  @override
  Future<void> share(
    String rosterId,
    DateTime weekStart, {
    required bool group,
    required bool people,
  }) async => calls.add('share:${day(weekStart)}:$group:$people');

  @override
  Future<Set<String>> tableMakers(String groupId) async => {...makers};

  @override
  Future<void> setTableMaker(String groupId, String userId, bool on) async =>
      calls.add('maker:$userId:$on');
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

FakeGroupsApi _groups({bool admin = true, Set<String>? permissions}) =>
    FakeGroupsApi()
      ..groups = [makeGroup(isAdmin: admin)]
      ..memberList = _members
      ..permissions = permissions ?? {...GroupPermission.all};

RosterWeek _week(
  DateTime start, {
  String status = 'NEW',
  bool canEdit = true,
  Map<String, List<String>> cells = const {},
  List<String> pool = const [],
}) => RosterWeek(
  rosterId: 'ro1',
  name: 'Cleaning',
  days: const [1, 2],
  columns: [
    RosterColumn(name: 'Kitchen', people: 2),
    RosterColumn(name: 'Gate'),
  ],
  weekStart: start,
  status: status,
  canEdit: canEdit,
  cells: cells,
  names: _names,
  pool: pool,
);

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

  group('weekly tables', () {
    testWidgets('people with the right make tables; the admin decides who', (
      tester,
    ) async {
      final rosters = FakeRostersApi()
        ..list = [
          Roster(
            id: 'ro1',
            name: 'Cleaning',
            days: const [1, 2],
            columns: [
              RosterColumn(name: 'Kitchen', people: 2),
              RosterColumn(name: 'Gate'),
            ],
            canEdit: true,
          ),
        ];
      await _pump(tester, const RostersScreen(groupId: 'g1'), rosters: rosters);
      expect(find.text('Cleaning'), findsOneWidget);
      expect(find.text('Mon, Tue · Kitchen, Gate'), findsOneWidget);
      expect(find.byKey(const Key('roster-new')), findsOneWidget);
      expect(find.byKey(const Key('table-makers')), findsOneWidget);
    });

    testWidgets('a member without the right only reads', (tester) async {
      await _pump(
        tester,
        const RostersScreen(groupId: 'g1'),
        groups: _groups(admin: false, permissions: {}),
      );
      expect(find.byKey(const Key('roster-new')), findsNothing);
      expect(find.byKey(const Key('table-makers')), findsNothing);
      expect(find.text('No weekly table yet.'), findsOneWidget);
    });

    testWidgets('making a table: name, days, columns with people, save', (
      tester,
    ) async {
      final rosters = FakeRostersApi();
      await _pump(tester, const RosterEditor(groupId: 'g1'), rosters: rosters);
      // Monday to Friday are chosen at first.
      for (var d = 1; d <= 5; d++) {
        expect(
          tester.widget<FilterChip>(find.byKey(Key('roster-day-$d'))).selected,
          isTrue,
        );
      }
      await tester.tap(find.byKey(const Key('roster-save')));
      await tester.pumpAndSettle();
      expect(find.text('Write a name.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('roster-name')), 'Cleaning');
      await tester.tap(find.byKey(const Key('roster-day-6')));
      await tester.enterText(
        find.byKey(const Key('roster-column-0')),
        'Kitchen',
      );
      await tester.tap(find.byKey(const Key('roster-column-0-plus')));
      await tester.pumpAndSettle();
      expect(find.text('2 people'), findsOneWidget);
      await tester.tap(find.byKey(const Key('roster-add-column')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('roster-save')));
      await tester.pumpAndSettle();
      expect(find.text('Give every column a name.'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('roster-column-1')), 'Gate');
      await tester.tap(find.byKey(const Key('roster-save')));
      await tester.pumpAndSettle();
      expect(rosters.calls, ['create:Cleaning:1,2,3,4,5,6:Kitchen/2,Gate/1:']);
    });

    testWidgets('a table for chosen people only', (tester) async {
      final rosters = FakeRostersApi();
      await _pump(tester, const RosterEditor(groupId: 'g1'), rosters: rosters);
      await tester.enterText(find.byKey(const Key('roster-name')), 'Gate');
      await tester.enterText(find.byKey(const Key('roster-column-0')), 'Night');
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
      expect(rosters.calls.single, 'create:Gate:1,2,3,4,5:Night/1:u1,u3');
    });

    testWidgets(
      'filling a week by hand and automatically, then save and share',
      (tester) async {
        final rosters = FakeRostersApi()
          ..autoResult = {
            '1|0': ['u1', 'u2'],
            '1|1': ['u3'],
            '2|0': ['u3', 'me'],
            '2|1': ['u1'],
          };
        rosters.weekOf = (w) => _week(
          w,
          status: rosters.saved.isEmpty ? 'NEW' : 'SHARED',
          cells: rosters.saved,
        );
        await _pump(
          tester,
          RosterWeekScreen(
            groupId: 'g1',
            rosterId: 'ro1',
            today: DateTime(2026, 12, 2), // a Wednesday
          ),
          rosters: rosters,
        );
        expect(rosters.weeksAsked, ['2026-11-30']);
        expect(find.text('Week of Nov 30'), findsOneWidget);
        expect(find.byKey(const Key('roster-status-NEW')), findsOneWidget);
        expect(find.text('Nobody yet (2 places)'), findsNWidgets(2));

        // By hand: at most as many people as the column needs.
        await tester.tap(find.byKey(const Key('cell-1-0')));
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
        expect(
          (tester.widget(find.byKey(const Key('cell-text-1-0'))) as Text).data,
          'Ann, Bea',
        );

        // Automatically.
        await tester.tap(find.byKey(const Key('roster-auto')));
        await tester.pumpAndSettle();
        expect(rosters.calls, ['auto:2026-11-30']);
        expect(
          (tester.widget(find.byKey(const Key('cell-text-2-0'))) as Text).data,
          'Cy, Me',
        );

        await tester.tap(find.byKey(const Key('roster-week-save')));
        await tester.pumpAndSettle();
        expect(
          rosters.calls.last,
          'saveWeek:2026-11-30:1|0=u1+u2;1|1=u3;2|0=u3+me;2|1=u1',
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
        final rosters = FakeRostersApi()
          ..weekOf = (w) => _week(
            w,
            pool: ['u1', 'u2'],
            cells: {
              '1|1': ['u2'],
            },
          );
        await _pump(
          tester,
          RosterWeekScreen(
            groupId: 'g1',
            rosterId: 'ro1',
            today: DateTime(2026, 11, 30),
          ),
          rosters: rosters,
        );
        await tester.tap(find.byKey(const Key('cell-1-0')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('cell-pick-Ann')), findsOneWidget);
        expect(find.byKey(const Key('cell-pick-Bea')), findsOneWidget);
        expect(find.byKey(const Key('cell-pick-Cy')), findsNothing);
        expect(find.text('Already in Gate'), findsOneWidget);
      },
    );

    testWidgets('moving to the next week loads it', (tester) async {
      final rosters = FakeRostersApi()..weekOf = (w) => _week(w);
      await _pump(
        tester,
        RosterWeekScreen(
          groupId: 'g1',
          rosterId: 'ro1',
          today: DateTime(2026, 11, 30),
        ),
        rosters: rosters,
      );
      await tester.tap(find.byKey(const Key('roster-week-next')));
      await tester.pumpAndSettle();
      expect(rosters.weeksAsked, ['2026-11-30', '2026-12-07']);
      expect(find.text('Week of Dec 7'), findsOneWidget);
    });

    testWidgets('members see a week only once it is shared', (tester) async {
      final rosters = FakeRostersApi()
        ..weekOf = (w) => _week(w, status: 'DRAFT', canEdit: false);
      await _pump(
        tester,
        RosterWeekScreen(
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
    });

    testWidgets('a shared week is read-only for members', (tester) async {
      final rosters = FakeRostersApi()
        ..weekOf = (w) => _week(
          w,
          status: 'SHARED',
          canEdit: false,
          cells: {
            '1|0': ['u1', 'u2'],
          },
        );
      await _pump(
        tester,
        RosterWeekScreen(
          groupId: 'g1',
          rosterId: 'ro1',
          today: DateTime(2026, 11, 30),
        ),
        rosters: rosters,
        groups: _groups(admin: false, permissions: {}),
      );
      expect(
        (tester.widget(find.byKey(const Key('cell-text-1-0'))) as Text).data,
        'Ann, Bea',
      );
      await tester.tap(find.byKey(const Key('cell-1-0')));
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
