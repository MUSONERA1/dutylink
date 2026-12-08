import 'package:dutylink/features/groups/permissions.dart';
import 'package:dutylink/features/requests/my_status_screen.dart';
import 'package:dutylink/features/requests/request_types.dart';
import 'package:dutylink/features/requests/requests_api.dart';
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
  Future<void> delete(String typeId) async => calls.add('delete:$typeId');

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

/// The admin by default: every role responsibility.
FakeGroupsApi _groups({bool admin = true, Set<String>? permissions}) =>
    FakeGroupsApi()
      ..groups = [makeGroup(isAdmin: admin)]
      ..memberList = _members
      ..permissions = permissions ?? {...GroupPermission.all};

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  FakeGroupsApi? groups,
  FakeRequestTypesApi? types,
  FakeRequestsApi? requests,
  ThemeData? theme,
  Size size = const Size(800, 2400),
}) => pumpScreen(
  tester,
  screen,
  theme: theme,
  size: size,
  api: groups ?? _groups(),
  overrides: [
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
    testWidgets('a new group has none; the admin adds Sick in one tap', (
      tester,
    ) async {
      final types = FakeRequestTypesApi();
      await _pump(
        tester,
        const RequestTypesScreen(groupId: 'g1'),
        types: types,
      );
      expect(find.byKey(const Key('request-types-none')), findsOneWidget);
      for (final n in ['Sick', 'Break', 'Leave', 'Training', 'Day off']) {
        expect(find.byKey(Key('suggest-$n')), findsOneWidget);
      }
      await tester.tap(find.byKey(const Key('suggest-Sick')));
      await tester.pumpAndSettle();
      expect(types.calls, ['save:new:Sick:true::true']);
    });

    testWidgets('the admin deletes a kind', (tester) async {
      final types = FakeRequestTypesApi()..list = [_sick];
      await _pump(
        tester,
        const RequestTypeEditor(groupId: 'g1', existing: _sick),
        types: types,
      );
      await tester.ensureVisible(find.byKey(const Key('request-type-delete')));
      await tester.tap(find.byKey(const Key('request-type-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(types.calls, ['delete:${_sick.id}']);
    });

    testWidgets(
      'a member of a group with no kinds is told the admin adds them',
      (tester) async {
        await _pump(
          tester,
          const MyStatusScreen(groupId: 'g1'),
          types: FakeRequestTypesApi(),
          groups: _groups(admin: false, permissions: {}),
        );
        expect(find.byKey(const Key('no-kinds')), findsOneWidget);
        expect(find.byKey(const Key('im-sick')), findsNothing);
      },
    );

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
}
