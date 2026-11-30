import 'package:dutylink/app/theme.dart';
import 'package:dutylink/features/groups/groups_api.dart';
import 'package:dutylink/features/groups/groups_models.dart';
import 'package:dutylink/features/home/attention.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'groups_test_helpers.dart';

class _Attention implements AttentionApi {
  _Attention(this.list);
  final List<AttentionItem> list;
  @override
  Future<List<AttentionItem>> items() async => list;
}

AttentionItem item(
  String kind,
  int count, {
  String group = 'Station A',
  String id = 'g1',
}) => AttentionItem(kind: kind, groupId: id, groupName: group, count: count);

GroupSummary _group(String id, String name) => GroupSummary(
  id: id,
  name: name,
  timezone: 'Africa/Kigali',
  isAdmin: true,
  memberCount: 3,
);

void main() {
  Future<void> open(
    WidgetTester tester, {
    List<AttentionItem> items = const [],
    List<GroupSummary> groups = const [],
  }) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: ListView(
              children: const [QuickActions(), AttentionSection()],
            ),
          ),
        ),
        GoRoute(
          path: '/groups/:id/:rest',
          builder: (_, state) => Scaffold(
            body: Text(
              'opened ${state.pathParameters['id']}/${state.pathParameters['rest']}',
            ),
          ),
        ),
        GoRoute(
          path: '/groups/:id/tasks/assigned',
          builder: (_, state) => Scaffold(
            body: Text('opened ${state.pathParameters['id']}/tasks/assigned'),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          attentionApiProvider.overrideWithValue(_Attention(items)),
          groupsApiProvider.overrideWithValue(FakeGroupsApi()..groups = groups),
        ],
        child: MaterialApp.router(
          theme: buildTheme(),
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  group('needs your attention', () {
    testWidgets('nothing waiting says so plainly', (tester) async {
      await open(tester);
      expect(find.text('Needs your attention'), findsOneWidget);
      expect(find.byKey(const Key('attention-none')), findsOneWidget);
    });

    testWidgets(
      'each waiting thing is one sentence with its group, and a total',
      (tester) async {
        await open(
          tester,
          items: [
            item('join_requests', 2),
            item('availability_requests', 1),
            item('tasks_unaccepted', 3, group: 'Night Patrol', id: 'g2'),
          ],
        );
        expect(find.text('2 people ask to join'), findsOneWidget);
        expect(find.text('1 sick or break request to decide'), findsOneWidget);
        expect(find.text('3 task days are not accepted yet'), findsOneWidget);
        expect(find.textContaining('Night Patrol'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('attention-count')),
            matching: find.text('6'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('my own tasks to accept are left to the New assignments card', (
      tester,
    ) async {
      await open(tester, items: [item('my_tasks_to_accept', 4)]);
      expect(find.byKey(const Key('attention-none')), findsOneWidget);
    });

    testWidgets('a tap opens the place to act', (tester) async {
      await open(tester, items: [item('availability_requests', 1)]);
      await tester.tap(find.text('1 sick or break request to decide'));
      await tester.pumpAndSettle();
      expect(find.text('opened g1/handle-requests'), findsOneWidget);
    });

    test('every kind opens its own place', () {
      expect(item('join_requests', 1).path, '/groups/g1/requests');
      expect(item('open_places', 1).path, '/groups/g1/schedules');
      expect(item('drafts_soon', 1).path, '/groups/g1/schedules');
      expect(item('swaps_to_approve', 1).path, '/groups/g1/swaps');
      expect(item('swaps_for_me', 1).path, '/groups/g1/swaps');
      expect(item('tasks_unaccepted', 1).path, '/groups/g1/tasks/assigned');
      expect(item('tasks_reassign', 1).path, '/groups/g1/tasks');
    });
  });

  group('quick actions', () {
    testWidgets('with one group, reporting sick opens it straight away', (
      tester,
    ) async {
      await open(tester, groups: [_group('g1', 'Station A')]);
      await tester.tap(find.byKey(const Key('quick-sick')));
      await tester.pumpAndSettle();
      expect(find.text('opened g1/my-status'), findsOneWidget);
    });

    testWidgets('with several groups, the person first picks the group', (
      tester,
    ) async {
      await open(
        tester,
        groups: [_group('g1', 'Station A'), _group('g2', 'Night Patrol')],
      );
      await tester.tap(find.byKey(const Key('quick-swap')));
      await tester.pumpAndSettle();
      expect(find.text('Which group?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pick-group-Night Patrol')));
      await tester.pumpAndSettle();
      expect(find.text('opened g2/swaps'), findsOneWidget);
    });

    testWidgets('somebody in no group sees no quick actions', (tester) async {
      await open(tester);
      expect(find.byKey(const Key('quick-actions')), findsNothing);
    });
  });
}
