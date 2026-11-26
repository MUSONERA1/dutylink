import 'package:dutylink/features/communities/communities_api.dart';
import 'package:dutylink/features/communities/library_api.dart';
import 'package:dutylink/features/communities/library_screens.dart';
import 'package:dutylink/features/duties/routine.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'communities_test_helpers.dart';

class FakeLibraryApi implements LibraryApi {
  final calls = <String>[];
  List<PostTemplate>? lastPosts;
  List<LibraryItem> list = [];

  @override
  Future<List<LibraryItem>> items(String communityId) async => list;

  @override
  Future<void> createDuty(
    String communityId, {
    required String title,
    required String color,
    required List<PostTemplate> posts,
    required List<String> groupIds,
  }) async => calls.add('create:$title');

  @override
  Future<void> createTask(
    String communityId, {
    required String title,
    String? description,
    required String timing,
    required DateTime start,
    DateTime? end,
    Routine? routine,
    required List<String> groupIds,
  }) async => calls.add('createTask:$title');

  @override
  Future<void> publish(String itemId, List<String> groupIds) async =>
      calls.add('publish:$itemId:${groupIds.join("+")}');

  @override
  Future<void> removeDutyGroup(String itemId, String groupId) async =>
      calls.add('remove:$itemId:$groupId');

  @override
  Future<void> updateDuty(
    String itemId, {
    required String title,
    required String color,
    required List<PostTemplate> posts,
  }) async {
    lastPosts = posts;
    calls.add('update:$itemId:$title:${posts.length}');
  }

  @override
  Future<void> updateTask(
    String itemId, {
    required String title,
    String? description,
    required String timing,
    required DateTime start,
    DateTime? end,
    Routine? routine,
  }) async => calls.add('updateTask:$itemId:$title');
}

LibraryItem duty({List<Map<String, String>> groups = const []}) =>
    LibraryItem.fromJson({
      'id': 'l1',
      'kind': 'DUTY',
      'title': 'Security',
      'created_at': '2026-11-20T10:00:00Z',
      'groups': groups,
      'template': {
        'color': '#1B3168',
        'posts': [
          {
            'name': 'Main Gate',
            'shifts': [
              {
                'name': 'Day',
                'start': '06:00:00',
                'end': '14:00:00',
                'manpower': 2,
              },
            ],
          },
        ],
      },
    });

void main() {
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

  testWidgets('opening a duty shows it filled in; saving updates it', (
    tester,
  ) async {
    late FakeLibraryApi api;
    api = await open(
      tester,
      LibraryDutyEditor(communityId: 'c1', item: duty()),
    );
    expect(find.text('Edit and save'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Security'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Main Gate'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('duty-name')), 'Guarding');
    await tester.tap(find.byKey(const Key('library-save')));
    await tester.pumpAndSettle();
    expect(api.calls, ['update:l1:Guarding:1']);
    expect(api.lastPosts!.first.shifts.first.start, '06:00');
    expect(find.text('open'), findsOneWidget); // back on the list
  });

  testWidgets('opening a task shows it filled in; saving updates it', (
    tester,
  ) async {
    final item = LibraryItem.fromJson({
      'id': 't1',
      'kind': 'TASK',
      'title': 'Weekly report',
      'created_at': '2026-11-20T10:00:00Z',
      'groups': [],
      'template': {
        'description': 'Hand it in',
        'timing': 'ONCE',
        'start': '2026-12-01',
        'end': null,
        'rrule': null,
      },
    });
    final api = await open(
      tester,
      LibraryTaskEditor(communityId: 'c1', item: item),
    );
    expect(find.widgetWithText(TextField, 'Weekly report'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Hand it in'), findsOneWidget);
    await tester.tap(find.byKey(const Key('library-save')));
    await tester.pumpAndSettle();
    expect(api.calls, ['updateTask:t1:Weekly report']);
  });

  testWidgets('under the posts: the groups that have the duty, with a remove', (
    tester,
  ) async {
    final api = await open(
      tester,
      LibraryDutyEditor(
        communityId: 'c1',
        item: duty(
          groups: [
            {'id': 'g1', 'name': 'Station A'},
            {'id': 'g2', 'name': 'Station B'},
          ],
        ),
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Groups that have this duty'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('given-Station A')), findsOneWidget);
    await tester.tap(find.byKey(const Key('remove-group-Station A')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(api.calls, ['remove:l1:g1']);
    expect(find.byKey(const ValueKey('given-Station A')), findsNothing);
    expect(find.byKey(const ValueKey('given-Station B')), findsOneWidget);
  });

  testWidgets('the Duty page lists only duties, each with its posts count', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final api = FakeLibraryApi()
      ..list = [
        duty(),
        LibraryItem.fromJson({
          'id': 't1',
          'kind': 'TASK',
          'title': 'Weekly report',
          'created_at': '2026-11-20T10:00:00Z',
          'groups': [],
          'template': {'timing': 'ONCE', 'start': '2026-12-01'},
        }),
      ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryApiProvider.overrideWithValue(api),
          communitiesApiProvider.overrideWithValue(
            FakeCommunitiesApi()..communityValue = makeCommunity(),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const LibraryScreen(communityId: 'c1', dutiesOnly: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Security'), findsOneWidget);
    expect(find.text('1 post'), findsOneWidget);
    expect(find.text('Weekly report'), findsNothing);
    expect(find.text('New duty'), findsOneWidget);
  });
}
