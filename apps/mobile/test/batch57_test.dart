import 'package:dutylink/features/communities/announcements_api.dart';
import 'package:dutylink/features/communities/announcements_screens.dart';
import 'package:dutylink/features/communities/communities_models.dart';
import 'package:dutylink/features/communities/community_admin_area.dart';
import 'package:dutylink/features/chat/chats_screen.dart';
import 'package:dutylink/features/chat/chat_api.dart';
import 'package:dutylink/features/myduties/my_duties_api.dart';
import 'package:dutylink/features/myduties/notifications_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:dutylink/features/requests/request_types.dart';
import 'package:dutylink/features/requests/requests_api.dart';
import 'package:dutylink/features/security/app_lock_gate.dart';
import 'package:dutylink/features/security/lock.dart';
import 'package:dutylink/features/tasks/my_tasks_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'announcements_test.dart' show FakeAnnouncementsApi;
import 'chat_test.dart' show FakeChatApi, conv, me, pumpChat;
import 'communities_test_helpers.dart';
import 'groups_test_helpers.dart';
import 'myduties_test.dart' show FakeMyDutiesApi, note, pumpMyDuties;
import 'request_kinds_test.dart' show FakeRequestTypesApi;
import 'requests_test.dart' show FakeRequestsApi;
import 'security_test.dart' show FakeAuth, MemoryLockStore;
import 'tasks_test.dart' show FakeTasksApi, occ, pumpTasks;

void main() {
  group('pins', () {
    testWidgets('hold a chat to pin it to the top', (tester) async {
      final api = FakeChatApi()..chats = [conv('c1', 'GROUP', 'Station A')];
      await pumpScreen(
        tester,
        const ChatsScreen(),
        api: FakeGroupsApi(),
        overrides: [
          chatApiProvider.overrideWithValue(api),
          profileProvider.overrideWith((ref) async => me),
        ],
      );
      await tester.longPress(find.byKey(const Key('chat-c1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat-pin')));
      await tester.pumpAndSettle();
      expect(api.calls, contains('pin-chat:c1:true'));
    });

    testWidgets('hold a message, pin it for a week; the bar shows it; unpin', (
      tester,
    ) async {
      final api = FakeChatApi()..seed('Parade at 6', sender: 'u1', name: 'Bob');
      await pumpChat(tester, api, chat: conv('c1', 'DIRECT', 'Bob'));
      await tester.pump();
      await tester.longPress(find.text('Parade at 6'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('action-pin')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pin-7d')));
      await tester.pumpAndSettle();
      expect(
        api.calls.where((c) => c.startsWith('pin:')).single,
        endsWith(':604800'),
      );
      expect(find.byKey(const Key('pinned-bar')), findsOneWidget);
      expect(
        (tester.widget(find.byKey(const Key('pinned-text'))) as Text).data,
        contains('Parade at 6'),
      );
      await tester.tap(find.byKey(const Key('pinned-unpin')));
      await tester.pumpAndSettle();
      expect(api.calls.last, startsWith('unpin:'));
      expect(find.byKey(const Key('pinned-bar')), findsNothing);
    });
  });

  testWidgets('the app locks when it is not touched for the chosen time', (
    tester,
  ) async {
    final auth = FakeAuth(pass: false);
    await pumpScreen(
      tester,
      const AppLockGate(child: Scaffold(body: Text('inside'))),
      api: FakeGroupsApi(),
      overrides: [
        lockStoreProvider.overrideWithValue(
          MemoryLockStore('{"appLock":false,"lockAfter":60,"lockedChats":[]}'),
        ),
        deviceAuthProvider.overrideWithValue(auth),
      ],
    );
    await tester.pumpAndSettle();
    // Turned on while the app is open: counting starts.
    final container = ProviderScope.containerOf(
      tester.element(find.text('inside')),
    );
    await container.read(lockSettingsProvider.notifier).setAppLock(true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 50));
    await tester.tap(find.text('inside')); // a touch: counting again
    await tester.pump(const Duration(seconds: 50));
    expect(find.byKey(const Key('app-locked')), findsNothing);
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('app-locked')), findsOneWidget);
  });

  group('deleting', () {
    testWidgets('swipe a notification away, or delete all', (tester) async {
      final api = FakeMyDutiesApi()
        ..notes = [
          note('n1', 'request_ended', const {}),
          note('n2', 'request_ended', const {}),
        ];
      await pumpMyDuties(tester, api, screen: const NotificationsScreen());
      await tester.drag(
        find.byKey(const ValueKey('dismiss-n1')),
        const Offset(-600, 0),
      );
      await tester.pumpAndSettle();
      expect(api.deleted, ['n1']);
      await tester.tap(find.byKey(const Key('notifications-delete-all')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(api.deleted, ['n1', 'all']);
    });

    testWidgets('the group admin deletes an announcement', (tester) async {
      final api = FakeAnnouncementsApi()
        ..group_ = [
          GroupAnnouncement(
            id: 'x1',
            title: 'Parade',
            body: 'Friday 8:00',
            createdAt: DateTime.utc(2026, 11, 20, 9),
            authorName: 'Bob',
            fromCommunity: false,
          ),
        ];
      await pumpScreen(
        tester,
        const GroupAnnouncementsScreen(groupId: 'g1'),
        api: FakeGroupsApi()..groups = [makeGroup()],
        overrides: [announcementsApiProvider.overrideWithValue(api)],
      );
      await tester.tap(find.byKey(const Key('announcement-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(api.calls, ['delete:x1']);
    });

    testWidgets('a member sees no delete on announcements', (tester) async {
      final api = FakeAnnouncementsApi()
        ..group_ = [
          GroupAnnouncement(
            id: 'x1',
            title: 'Parade',
            body: 'Friday',
            createdAt: DateTime.utc(2026, 11, 20, 9),
            fromCommunity: false,
          ),
        ];
      await pumpScreen(
        tester,
        const GroupAnnouncementsScreen(groupId: 'g1'),
        api: FakeGroupsApi()..groups = [makeGroup(isAdmin: false)],
        overrides: [announcementsApiProvider.overrideWithValue(api)],
      );
      expect(find.byKey(const Key('announcement-delete')), findsNothing);
    });

    testWidgets('hold a finished task to take it off my list', (tester) async {
      final api = FakeTasksApi()
        ..mine = [occ('o1', 'Clean the yard', status: 'DONE')];
      await pumpTasks(
        tester,
        const Scaffold(body: SingleChildScrollView(child: MyTasksSection())),
        api,
        extra: [nowProvider.overrideWithValue(DateTime.utc(2026, 12, 1, 9))],
      );
      await tester.longPress(find.text('Clean the yard'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(api.hidden, ['o1']);
    });
  });

  group('forms', () {
    testWidgets('tick the parts of the template; they come in its order', (
      tester,
    ) async {
      final types = FakeRequestTypesApi();
      await pumpScreen(
        tester,
        const RequestTypeEditor(groupId: 'g1'),
        api: FakeGroupsApi()..memberList = [member('me', 'Me', isAdmin: true)],
        overrides: [
          requestTypesApiProvider.overrideWithValue(types),
          requestsApiProvider.overrideWithValue(FakeRequestsApi()),
        ],
      );
      await tester.enterText(
        find.byKey(const Key('request-type-name')),
        'Sick form',
      );
      for (final part in ['file', 'body', 'first_name', 'last_name', 'date']) {
        await tester.ensureVisible(find.byKey(Key('part-$part')));
        await tester.tap(find.byKey(Key('part-$part')));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.byKey(const Key('request-type-save')));
      await tester.tap(find.byKey(const Key('request-type-save')));
      await tester.pumpAndSettle();
      expect(
        types.calls.single,
        endsWith(
          ':FIRST_NAME*=First name;LAST_NAME*=Last name;DATE=Date;'
          'LONG_TEXT*=Message;FILE=Attach a file',
        ),
      );
    });
  });

  testWidgets('a community admin finds their communities on Home', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const Scaffold(body: SingleChildScrollView(child: CommunityAdminArea())),
      api: FakeGroupsApi(),
      communities: FakeCommunitiesApi()
        ..communities = [
          const CommunitySummary(
            id: 'c1',
            name: 'Police',
            isAdmin: true,
            groupCount: 3,
            memberCount: 40,
          ),
          const CommunitySummary(
            id: 'c2',
            name: 'Church',
            isAdmin: false,
            groupCount: 1,
            memberCount: 5,
          ),
        ],
    );
    expect(find.text('Police'), findsOneWidget);
    expect(find.text('Church'), findsNothing);
    for (final k in ['groups', 'group-admins', 'tasks', 'duties', 'forms']) {
      expect(find.byKey(Key('community-admin-c1-$k')), findsOneWidget);
    }
  });
}
