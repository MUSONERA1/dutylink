import 'package:dutylink/features/groups/permissions.dart';
import 'package:dutylink/features/requests/my_status_screen.dart';
import 'package:dutylink/features/requests/request_types.dart';
import 'package:dutylink/features/requests/requests_api.dart';
import 'package:dutylink/features/requests/requests_inbox_screen.dart';
import 'package:dutylink/features/myduties/my_duties_api.dart';
import 'package:dutylink/features/myduties/my_duties_models.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'groups_test_helpers.dart';
import 'requests_test.dart' show FakeRequestsApi;

String day(DateTime d) => d.toIso8601String().substring(0, 10);

/// "TEXT*=Where" for a required short answer; choices in brackets.
String _q(FormQuestion f) =>
    '${f.type}${f.required ? '*' : ''}=${f.label}'
    '${f.options.isNotEmpty ? '[${f.options.join('|')}]' : ''}';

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
    String? description,
    bool asksDates = true,
    List<FormQuestion> fields = const [],
  }) async => calls.add(
    'save:${typeId ?? 'new'}:$name:$makesUnavailable:${approvers.join(',')}:$active'
    ':days=$asksDates:${description ?? ''}:${fields.map(_q).join(';')}',
  );

  @override
  Future<void> delete(String typeId) async => calls.add('delete:$typeId');

  @override
  Future<String> send(
    String typeId, {
    DateTime? from,
    DateTime? to,
    String? note,
    Map<String, Object> answers = const {},
  }) async {
    final sorted = answers.keys.toList()..sort();
    String shown(Object v) => v is List ? v.join('|') : '$v';
    calls.add(
      'send:$typeId:${from == null ? '-' : day(from)}:${to == null ? '-' : day(to)}'
      ':${note ?? ''}:${sorted.map((k) => '$k=${shown(answers[k]!)}').join(',')}',
    );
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

/// A form for equipment: no days, a required short answer, a list and yes/no.
const _equipment = RequestType(
  id: 't-eq',
  name: 'Equipment',
  kind: 'OTHER',
  makesUnavailable: false,
  active: true,
  asksDates: false,
  description: 'Ask for boots, uniforms or tools.',
  approvers: [(id: 'u2', name: 'Bea')],
  fields: [
    FormQuestion(
      id: 'what',
      label: 'What do you need?',
      type: 'TEXT',
      required: true,
    ),
    FormQuestion(
      id: 'size',
      label: 'Size',
      type: 'CHOICE',
      options: ['S', 'M', 'L'],
    ),
    FormQuestion(id: 'urgent', label: 'Is it urgent?', type: 'YES_NO'),
  ],
);

/// A form with days that takes the person off duty, and a photo question.
const _sickLeave = RequestType(
  id: 't-sick',
  name: 'Sick leave',
  kind: 'OTHER',
  makesUnavailable: true,
  active: true,
  fields: [FormQuestion(id: 'note', label: 'Medical note', type: 'PHOTO')],
);

void main() {
  group('request forms: the admin', () {
    testWidgets('a new group has no form and nothing is offered by default', (
      tester,
    ) async {
      await _pump(tester, const RequestTypesScreen(groupId: 'g1'));
      expect(find.byKey(const Key('request-types-none')), findsOneWidget);
      expect(find.text('Sick'), findsNothing);
      expect(find.text('Break'), findsNothing);
      expect(find.byKey(const Key('request-type-new')), findsOneWidget);
    });

    testWidgets('the list shows each form, its questions and who confirms it', (
      tester,
    ) async {
      final types = FakeRequestTypesApi()
        ..list = [
          _equipment,
          _sickLeave,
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
      expect(find.text('3 questions · No days'), findsOneWidget);
      expect(find.text('Confirmed by Bea'), findsOneWidget);
      expect(find.text('1 question'), findsOneWidget);
      expect(
        find.text(
          'No questions · Does not take the person off duty · Closed by the admin',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'the admin makes a form: a text, no days, questions, who confirms',
      (tester) async {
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
          'Equipment',
        );
        await tester.enterText(
          find.byKey(const Key('request-type-description')),
          'Ask for boots.',
        );
        // Without days the form cannot take anybody off duty: the switch goes away.
        expect(find.byKey(const Key('request-type-blocks')), findsOneWidget);
        await tester.tap(find.byKey(const Key('request-type-days')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('request-type-blocks')), findsNothing);
        expect(find.byKey(const Key('no-questions')), findsOneWidget);

        // A required short answer.
        await tester.tap(find.byKey(const Key('question-add')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('question-done')));
        await tester.pumpAndSettle();
        expect(find.text('Write the question.'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('question-label')),
          'What do you need?',
        );
        await tester.tap(find.byKey(const Key('question-required')));
        await tester.tap(find.byKey(const Key('question-done')));
        await tester.pumpAndSettle();

        // One of a list needs two different choices.
        await tester.tap(find.byKey(const Key('question-add')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('question-label')), 'Size');
        await tester.tap(find.byKey(const Key('question-type-CHOICE')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('question-options')),
          'M\nM',
        );
        await tester.tap(find.byKey(const Key('question-done')));
        await tester.pumpAndSettle();
        expect(
          find.text('Write at least two different choices.'),
          findsOneWidget,
        );
        await tester.enterText(
          find.byKey(const Key('question-options')),
          'S\nM\n\nL',
        );
        await tester.tap(find.byKey(const Key('question-done')));
        await tester.pumpAndSettle();

        // A photo, moved to the top, then removed again.
        await tester.tap(find.byKey(const Key('question-add')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('question-label')),
          'Copy of ID',
        );
        await tester.tap(find.byKey(const Key('question-type-PHOTO')));
        await tester.tap(find.byKey(const Key('question-done')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('question-up-2')));
        await tester.pumpAndSettle();
        expect(find.text('Copy of ID'), findsOneWidget);
        await tester.tap(find.byKey(const Key('question-delete-1')));
        await tester.pumpAndSettle();
        expect(find.text('Copy of ID'), findsNothing);

        await tester.tap(find.byKey(const Key('approver-Bea')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('request-type-save')));
        await tester.tap(find.byKey(const Key('request-type-save')));
        await tester.pumpAndSettle();
        expect(types.calls, [
          'save:new:Equipment:false:u2:true:days=false:Ask for boots.:'
              'TEXT*=What do you need?;CHOICE=Size[S|M|L]',
        ]);
      },
    );

    testWidgets('the admin changes an existing question', (tester) async {
      final types = FakeRequestTypesApi();
      await _pump(
        tester,
        const RequestTypeEditor(groupId: 'g1', existing: _equipment),
        types: types,
      );
      expect(find.byKey(const Key('request-type-active')), findsOneWidget);
      await tester.tap(find.byKey(const Key('question-0')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('question-label')), 'Item');
      await tester.tap(find.byKey(const Key('question-done')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('request-type-save')));
      await tester.tap(find.byKey(const Key('request-type-save')));
      await tester.pumpAndSettle();
      expect(
        types.calls.single,
        'save:t-eq:Equipment:false:u2:true:days=false:'
        'Ask for boots, uniforms or tools.:'
        'TEXT*=Item;CHOICE=Size[S|M|L];YES_NO=Is it urgent?',
      );
    });

    testWidgets('the admin deletes a form', (tester) async {
      final types = FakeRequestTypesApi()..list = [_equipment];
      await _pump(
        tester,
        const RequestTypeEditor(groupId: 'g1', existing: _equipment),
        types: types,
      );
      await tester.ensureVisible(find.byKey(const Key('request-type-delete')));
      await tester.tap(find.byKey(const Key('request-type-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(types.calls, ['delete:t-eq']);
    });
  });

  group('request forms: members', () {
    testWidgets(
      'a member of a group with no form is told the admin makes them',
      (tester) async {
        await _pump(
          tester,
          const MyStatusScreen(groupId: 'g1'),
          groups: _groups(admin: false, permissions: {}),
        );
        expect(find.byKey(const Key('no-kinds')), findsOneWidget);
      },
    );

    testWidgets(
      'a member fills in a form without days: required answers first',
      (tester) async {
        final types = FakeRequestTypesApi()
          ..list = [
            _equipment,
            const RequestType(
              id: 't-off',
              name: 'Old form',
              kind: 'OTHER',
              makesUnavailable: false,
              active: false,
            ),
          ];
        await _pump(tester, const MyStatusScreen(groupId: 'g1'), types: types);
        // A form the admin closed stays listed; tapping it says so.
        await tester.tap(find.byKey(const Key('request-kind-Old form')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('form-closed')), findsOneWidget);
        expect(find.text('This form is closed'), findsOneWidget);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.text('Ask for boots, uniforms or tools.'), findsOneWidget);

        await tester.tap(find.byKey(const Key('request-kind-Equipment')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('request-from')), findsNothing);
        expect(find.text('Confirmed by Bea'), findsOneWidget);
        await tester.tap(find.byKey(const Key('request-send')));
        await tester.pumpAndSettle();
        expect(find.text('Please answer: What do you need?'), findsOneWidget);
        expect(types.calls, isEmpty);

        await tester.enterText(find.byKey(const Key('answer-what')), 'Boots');
        await tester.tap(find.byKey(const Key('answer-size-M')));
        await tester.tap(find.byKey(const Key('answer-urgent-true')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('request-send')));
        await tester.pumpAndSettle();
        expect(types.calls, ['send:t-eq:-:-::size=M,urgent=true,what=Boots']);
        expect(find.text('Request sent to the leaders.'), findsOneWidget);
      },
    );

    testWidgets('a form with days sends the days; its photo question shows', (
      tester,
    ) async {
      final types = FakeRequestTypesApi()..list = [_sickLeave];
      await _pump(tester, const MyStatusScreen(groupId: 'g1'), types: types);
      await tester.tap(find.byKey(const Key('request-kind-Sick leave')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('request-from')), findsOneWidget);
      expect(find.byKey(const Key('answer-note')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('request-note')), 'Fever');
      await tester.tap(find.byKey(const Key('request-send')));
      await tester.pumpAndSettle();
      expect(types.calls.single, startsWith('send:t-sick:20'));
      expect(types.calls.single, endsWith(':Fever:'));
    });

    testWidgets('a request of a form shows its name', (tester) async {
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
          const AvailabilityRequest(
            id: 'r2',
            userId: 'me',
            displayName: 'Me',
            kind: 'OTHER',
            typeName: 'Equipment',
            status: 'PENDING',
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
      // Without days, only the name.
      expect(find.text('Equipment'), findsOneWidget);
    });

    testWidgets('whoever confirms reads the answers, then approves', (
      tester,
    ) async {
      final requests = FakeRequestsApi()
        ..inbox = [
          const AvailabilityRequest(
            id: 'a',
            userId: 'u1',
            displayName: 'Ann',
            kind: 'OTHER',
            typeName: 'Equipment',
            status: 'PENDING',
            answers: [
              FormAnswer(
                label: 'What do you need?',
                type: 'TEXT',
                value: 'Boots',
              ),
              FormAnswer(label: 'Is it urgent?', type: 'YES_NO', value: 'true'),
              FormAnswer(label: 'Needed by', type: 'DATE', value: '2026-12-20'),
            ],
          ),
        ];
      await _pump(
        tester,
        const RequestsInboxScreen(groupId: 'g1'),
        requests: requests,
      );
      expect(find.text('Ann · Equipment'), findsOneWidget);
      await tester.tap(find.byKey(const Key('inbox-a')));
      await tester.pumpAndSettle();
      expect(find.text('What do you need?'), findsOneWidget);
      expect(find.text('Boots'), findsOneWidget);
      expect(find.text('Yes'), findsOneWidget);
      expect(find.text('Dec 20, 2026'), findsOneWidget);
      await tester.tap(find.byKey(const Key('approve')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-ok')));
      await tester.pumpAndSettle();
      expect(requests.calls, ['decide:a:true:']);
    });

    testWidgets('an approved request without days cannot be "ended"', (
      tester,
    ) async {
      final requests = FakeRequestsApi()
        ..inbox = [
          const AvailabilityRequest(
            id: 'b',
            userId: 'u1',
            displayName: 'Ann',
            kind: 'OTHER',
            typeName: 'Equipment',
            status: 'APPROVED',
          ),
        ];
      await _pump(
        tester,
        const RequestsInboxScreen(groupId: 'g1'),
        requests: requests,
      );
      await tester.tap(find.text('Decided'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('inbox-b')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('end-status')), findsNothing);
    });
  });
}
