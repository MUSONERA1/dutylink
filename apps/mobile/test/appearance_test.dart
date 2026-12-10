import 'package:dutylink/core/appearance.dart';
import 'package:dutylink/core/offline.dart';
import 'package:dutylink/features/chat/chat_api.dart';
import 'package:dutylink/features/chat/chats_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chat_test.dart' show FakeChatApi, conv, me;
import 'groups_test_helpers.dart';

void main() {
  test('the look and the wallpaper are kept on the phone', () async {
    final store = MemoryOfflineStore();
    final a = AppearanceController(store);
    await Future<void>.delayed(Duration.zero);
    expect(a.state.look, AppLook.system);
    await a.setLook(AppLook.dark);
    await a.setWallpaper(ChatWallpaper.mint);
    final b = AppearanceController(store);
    await Future<void>.delayed(Duration.zero);
    expect(b.state.look, AppLook.dark);
    expect(b.state.wallpaper, ChatWallpaper.mint);
  });

  group('Chats as a messenger', () {
    Future<void> pump(WidgetTester tester) async {
      final api = FakeChatApi()
        ..chats = [
          conv(
            'd1',
            'DIRECT',
            'Bob',
            lastBody: 'See you',
            lastKind: 'TEXT',
            unread: 2,
          ),
          conv('d2', 'DIRECT', 'Carol', lastBody: 'Thanks', lastKind: 'TEXT'),
        ];
      await pumpScreen(
        tester,
        ChatsScreen(now: DateTime(2026, 12, 10, 12)),
        api: FakeGroupsApi(),
        overrides: [
          chatApiProvider.overrideWithValue(api),
          profileProvider.overrideWith((ref) async => me),
        ],
      );
      await tester.pump(const Duration(milliseconds: 50));
    }

    testWidgets('the name of the app on top; search finds a chat', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byKey(const Key('chats-brand')), findsOneWidget);
      await tester.tap(find.byKey(const Key('chats-search')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('chats-search-field')),
        'car',
      );
      await tester.pumpAndSettle();
      expect(find.text('Carol'), findsOneWidget);
      expect(find.text('Bob'), findsNothing);
    });

    testWidgets('Unread shows only the chats with something new', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('chat-filter-UNREAD')));
      await tester.pumpAndSettle();
      expect(find.text('Bob'), findsOneWidget);
      expect(find.text('Carol'), findsNothing);
      expect(find.byKey(const Key('unread-d1')), findsOneWidget);
    });
  });
}
