import 'package:dutylink/features/communities/communities_api.dart';
import 'package:dutylink/features/communities/library_api.dart';
import 'package:dutylink/features/communities/library_form_editor.dart';
import 'package:dutylink/features/groups/group_top_nav.dart';
import 'package:dutylink/features/groups/permissions.dart';
import 'package:dutylink/features/myduties/my_duties_api.dart';
import 'package:dutylink/features/myduties/my_duties_models.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:dutylink/features/requests/group_forms_screen.dart';
import 'package:dutylink/features/requests/my_status_screen.dart';
import 'package:dutylink/features/requests/request_detail_screen.dart';
import 'package:dutylink/features/requests/request_types.dart';
import 'package:dutylink/features/requests/requests_api.dart';
import 'package:dutylink/features/schedules/ready_to_schedule_screen.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'communities_test_helpers.dart';
import 'groups_test_helpers.dart';
import 'library_test.dart' show FakeLibraryApi;
import 'request_kinds_test.dart' show FakeRequestTypesApi;
import 'requests_test.dart' show FakeRequestsApi;

class _NoNotes implements MyDutiesApi {
  @override
  Future<List<AppNotification>> notifications() async => [];
  @override
  noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FakeSchedulable implements SchedulableApi {
  final calls = <String>[];

  @override
  Future<void> set(String groupId, String userId, bool ready) async =>
      calls.add('$userId:$ready');
}

final _me = Profile(
  id: 'me',
  phoneE164: '+250788000001',
  displayName: 'Me Myself',
  username: 'me.m',
);

FakeGroupsApi _groups({bool admin = true}) => FakeGroupsApi()
  ..groups = [makeGroup(isAdmin: admin)]
  ..memberList = [
    member('me', 'Me Myself', isAdmin: admin),
    member('u1', 'Ann'),
    member('u2', 'Bea'),
  ]
  ..permissions = admin ? {...GroupPermission.all} : {};

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  FakeGroupsApi? groups,
  FakeRequestTypesApi? types,
  FakeRequestsApi? requests,
  List<Override> extra = const [],
  Size size = const Size(800, 2400),
}) => pumpScreen(
  tester,
  screen,
  size: size,
  api: groups ?? _groups(),
  overrides: [
    requestTypesApiProvider.overrideWithValue(types ?? FakeRequestTypesApi()),
    requestsApiProvider.overrideWithValue(requests ?? FakeRequestsApi()),
    myDutiesApiProvider.overrideWithValue(_NoNotes()),
    profileProvider.overrideWith((ref) async => _me),
    ...extra,
  ],
);

/// Everything a member can meet: filled-in questions, a text block, several of a list.
const _advanced = RequestType(
  id: 't-adv',
  name: 'Leave',
  kind: 'OTHER',
  makesUnavailable: false,
  active: true,
  asksDates: false,
  fields: [
    FormQuestion(
      id: 'intro',
      label: 'Fill this in before Friday.',
      type: 'SECTION',
    ),
    FormQuestion(id: 'name', label: 'Full names', type: 'FULL_NAME'),
    FormQuestion(id: 'uid', label: 'User ID', type: 'MEMBER_ID'),
    FormQuestion(id: 'body', label: 'Body', type: 'LONG_TEXT'),
    FormQuestion(
      id: 'kit',
      label: 'Taking',
      type: 'MULTI_CHOICE',
      options: ['Radio', 'Torch', 'Boots'],
      required: true,
    ),
    FormQuestion(id: 'pic', label: 'Picture', type: 'PHOTO'),
  ],
);

void main() {
  group('advanced form building', () {
    testWidgets(
      'filled-in questions cannot be required; a text block is long',
      (tester) async {
        final types = FakeRequestTypesApi();
        await _pump(
          tester,
          const RequestTypeEditor(groupId: 'g1'),
          types: types,
        );
        await tester.enterText(
          find.byKey(const Key('request-type-name')),
          'Leave',
        );
        await tester.tap(find.byKey(const Key('question-add')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('question-label')),
          'Full names',
        );
        await tester.tap(find.byKey(const Key('question-type-FULL_NAME')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('question-auto-help')), findsOneWidget);
        expect(find.byKey(const Key('question-required')), findsNothing);
        await tester.tap(find.byKey(const Key('question-done')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('question-add')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('question-type-MULTI_CHOICE')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('question-label')),
          'Taking',
        );
        await tester.enterText(
          find.byKey(const Key('question-options')),
          'Radio\nTorch',
        );
        await tester.tap(find.byKey(const Key('question-required')));
        await tester.tap(find.byKey(const Key('question-done')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('request-type-save')));
        await tester.tap(find.byKey(const Key('request-type-save')));
        await tester.pumpAndSettle();
        expect(
          types.calls.single,
          endsWith(':FULL_NAME=Full names;MULTI_CHOICE*=Taking[Radio|Torch]'),
        );
      },
    );

    testWidgets('the admin sees the form as members will, without sending', (
      tester,
    ) async {
      await _pump(
        tester,
        const RequestTypeEditor(groupId: 'g1', existing: _advanced),
      );
      await tester.tap(find.byKey(const Key('form-preview')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Fill this in before Friday.'),
        ),
        findsOneWidget,
      );
      expect(find.text('This is a preview'), findsOneWidget);
      final send = tester.widget<FilledButton>(
        find.byKey(const Key('request-send')),
      );
      expect(send.onPressed, isNull);
    });
  });

  group('filling in an advanced form', () {
    testWidgets('my name and ID are filled in; several choices go as a list', (
      tester,
    ) async {
      final types = FakeRequestTypesApi()..list = [_advanced];
      await _pump(tester, const MyStatusScreen(groupId: 'g1'), types: types);
      await tester.tap(find.byKey(const Key('request-kind-Leave')));
      await tester.pumpAndSettle();
      expect(find.text('Me Myself'), findsOneWidget);
      expect(find.text('@me.m'), findsOneWidget);
      expect(find.byKey(const Key('answer-pic')), findsOneWidget);
      await tester.tap(find.byKey(const Key('request-send')));
      await tester.pumpAndSettle();
      expect(find.text('Please answer: Taking'), findsOneWidget);
      await tester.tap(find.byKey(const Key('answer-kit-Boots')));
      await tester.tap(find.byKey(const Key('answer-kit-Radio')));
      await tester.enterText(
        find.byKey(const Key('answer-body')),
        'Going home',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('request-send')));
      await tester.pumpAndSettle();
      expect(
        types.calls.single,
        'send:t-adv:-:-::body=Going home,kit=Boots|Radio',
      );
    });

    testWidgets('my request shows "received" and the feedback', (tester) async {
      final requests = FakeRequestsApi()
        ..mine = [
          AvailabilityRequest(
            id: 'r1',
            userId: 'me',
            displayName: 'Me Myself',
            kind: 'OTHER',
            typeName: 'Leave',
            status: 'PENDING',
            receivedAt: DateTime(2026, 12, 11, 9),
            feedback: const [
              RequestFeedback(name: 'Alice', body: 'Bring the signed paper.'),
            ],
          ),
        ];
      await _pump(
        tester,
        const MyStatusScreen(groupId: 'g1'),
        requests: requests,
      );
      expect(
        find.textContaining('Received, waiting for an answer · 1 feedback'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('request-r1')));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailScreen), findsOneWidget);
      expect(find.text('Bring the signed paper.'), findsOneWidget);
      // A member reads; only those who confirm get the bar.
      expect(find.byKey(const Key('approve')), findsNothing);
    });
  });

  group('the forms of a group', () {
    testWidgets('a member fills in and reads their requests', (tester) async {
      await _pump(
        tester,
        const GroupFormsScreen(groupId: 'g1'),
        groups: _groups(admin: false),
        types: FakeRequestTypesApi()..list = [_advanced],
      );
      expect(find.byKey(const Key('forms-tab-fill')), findsOneWidget);
      expect(find.byKey(const Key('forms-tab-mine')), findsOneWidget);
      expect(find.byKey(const Key('forms-tab-responses')), findsNothing);
      expect(find.byKey(const Key('forms-manage')), findsNothing);
      expect(find.byKey(const Key('request-kind-Leave')), findsOneWidget);
    });

    testWidgets('the admin manages the forms first, and answers', (
      tester,
    ) async {
      await _pump(
        tester,
        const GroupFormsScreen(groupId: 'g1'),
        types: FakeRequestTypesApi()..list = [_advanced],
        requests: FakeRequestsApi()..pending = 2,
      );
      expect(find.byKey(const Key('form-new')), findsOneWidget);
      expect(find.byKey(const Key('forms-tab-responses')), findsOneWidget);
      // Tapping a form offers edit, close and delete.
      await tester.tap(find.byKey(const ValueKey('request-type-Leave')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('form-edit')), findsOneWidget);
      expect(find.byKey(const Key('form-toggle')), findsOneWidget);
      expect(find.byKey(const Key('form-delete')), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('forms-tab-responses')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('responses-filter-all')), findsOneWidget);
      expect(find.byKey(const Key('responses-filter-t-adv')), findsOneWidget);
    });

    testWidgets('the links bar shows each form by its name', (tester) async {
      final closed = RequestType(
        id: 't-off',
        name: 'Old form',
        kind: 'OTHER',
        makesUnavailable: false,
        active: false,
      );
      await _pump(
        tester,
        Scaffold(
          appBar: AppBar(bottom: const GroupTopNav(groupId: 'g1')),
        ),
        types: FakeRequestTypesApi()..list = [_advanced, closed],
        size: const Size(1600, 1200),
      );
      expect(find.byKey(const Key('nav-form-t-adv')), findsOneWidget);
      expect(find.text('Leave'), findsOneWidget);
      await tester.tap(find.byKey(const Key('nav-form-t-off')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('form-closed')), findsOneWidget);
    });
  });

  group('ready to be scheduled', () {
    testWidgets('switch one off, then everybody on', (tester) async {
      final api = _FakeSchedulable();
      final groups = _groups()
        ..memberList = [
          member('me', 'Me Myself', isAdmin: true),
          member('u1', 'Ann'),
          member('u2', 'Bea', schedulable: false),
        ];
      await _pump(
        tester,
        const ReadyToScheduleScreen(groupId: 'g1'),
        groups: groups,
        extra: [schedulableApiProvider.overrideWithValue(api)],
      );
      expect(find.text('2 of 3 ready'), findsOneWidget);
      await tester.tap(find.byKey(const Key('ready-Ann')));
      await tester.pumpAndSettle();
      expect(api.calls, ['u1:false']);
      await tester.tap(find.byKey(const Key('ready-all-on')));
      await tester.pumpAndSettle();
      expect(api.calls, ['u1:false', 'u1:true', 'u2:true']);
    });
  });

  group('forms from the community', () {
    Future<FakeLibraryApi> open(WidgetTester tester, Widget editor) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final api = FakeLibraryApi();
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => context.push('/edit'),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
          GoRoute(path: '/edit', builder: (_, _) => editor),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            libraryApiProvider.overrideWithValue(api),
            communitiesApiProvider.overrideWithValue(FakeCommunitiesApi()),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return api;
    }

    testWidgets('the community admin makes a form with questions', (
      tester,
    ) async {
      final api = await open(
        tester,
        const LibraryFormEditor(communityId: 'c1'),
      );
      await tester.enterText(
        find.byKey(const Key('request-type-name')),
        'Equipment',
      );
      await tester.tap(find.byKey(const Key('question-add')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('question-label')), 'What?');
      await tester.tap(find.byKey(const Key('question-done')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('library-form-save')));
      await tester.tap(find.byKey(const Key('library-form-save')));
      await tester.pumpAndSettle();
      expect(api.calls, ['form:Equipment:1:']);
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('changing it updates the copies', (tester) async {
      final item = LibraryItem.fromJson({
        'id': 'f1',
        'kind': 'FORM',
        'title': 'Equipment',
        'created_at': '2026-12-10T10:00:00Z',
        'groups': [
          {'id': 'g1', 'name': 'Station A'},
        ],
        'template': {
          'description': 'Boots',
          'asks_dates': false,
          'makes_unavailable': false,
          'fields': [
            {'id': 'what', 'label': 'What?', 'type': 'TEXT', 'required': true},
          ],
        },
      });
      expect(item.isForm, isTrue);
      final api = await open(
        tester,
        LibraryFormEditor(communityId: 'c1', item: item),
      );
      expect(find.text('What? *'), findsOneWidget);
      expect(find.text('Station A'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('library-form-save')));
      await tester.tap(find.byKey(const Key('library-form-save')));
      await tester.pumpAndSettle();
      expect(api.calls, ['update-form:f1:Equipment:1']);
    });
  });
}
