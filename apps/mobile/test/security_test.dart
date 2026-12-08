import 'dart:convert';

import 'package:dutylink/features/chat/chat_api.dart';
import 'package:dutylink/features/chat/chat_screen.dart';
import 'package:dutylink/features/chat/chats_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:dutylink/features/security/app_lock_gate.dart';
import 'package:dutylink/features/security/lock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chat_test.dart' show FakeChatApi, conv, me;
import 'groups_test_helpers.dart';

class MemoryLockStore implements LockStore {
  MemoryLockStore([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String v) async => value = v;
}

class FakeAuth implements DeviceAuth {
  FakeAuth({this.pass = true, this.has = true});

  bool pass;
  bool has;
  int asked = 0;

  @override
  Future<bool> available() async => has;

  @override
  Future<bool> authenticate(String reason) async {
    asked++;
    return pass;
  }
}

String stored({bool appLock = false, List<String> chats = const []}) =>
    jsonEncode({'appLock': appLock, 'lockAfter': 60, 'lockedChats': chats});

void main() {
  group('lock settings', () {
    test('are kept on the phone and read back', () async {
      final store = MemoryLockStore();
      final n = LockSettingsNotifier(store);
      await Future<void>.delayed(Duration.zero);
      expect(n.state.loaded, isTrue);
      await n.setAppLock(true);
      await n.setLockAfter(1800);
      await n.setChatLocked('c1', true);
      final again = LockSettingsNotifier(store);
      await Future<void>.delayed(Duration.zero);
      expect(again.state.appLock, isTrue);
      expect(again.state.lockAfter, 1800);
      expect(again.state.lockedChats, {'c1'});
      await again.setChatLocked('c1', false);
      expect(again.state.lockedChats, isEmpty);
    });
  });

  group('app lock', () {
    Future<FakeAuth> pumpLocked(WidgetTester tester, {bool pass = true}) async {
      final auth = FakeAuth(pass: pass);
      await pumpScreen(
        tester,
        const AppLockGate(child: Scaffold(body: Text('inside'))),
        api: FakeGroupsApi(),
        overrides: [
          lockStoreProvider.overrideWithValue(
            MemoryLockStore(stored(appLock: true)),
          ),
          deviceAuthProvider.overrideWithValue(auth),
        ],
      );
      await tester.pumpAndSettle();
      return auth;
    }

    testWidgets('opens locked and the fingerprint opens it', (tester) async {
      final auth = await pumpLocked(tester);
      expect(auth.asked, 1); // asked at once, as WhatsApp does
      expect(find.byKey(const Key('app-locked')), findsNothing);
      expect(find.text('inside'), findsOneWidget);
    });

    testWidgets('stays locked when the fingerprint fails; Unlock asks again', (
      tester,
    ) async {
      final auth = await pumpLocked(tester, pass: false);
      expect(find.byKey(const Key('app-locked')), findsOneWidget);
      auth.pass = true;
      await tester.tap(find.byKey(const Key('unlock')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('app-locked')), findsNothing);
    });

    testWidgets('without app lock nothing is asked', (tester) async {
      final auth = FakeAuth();
      await pumpScreen(
        tester,
        const AppLockGate(child: Scaffold(body: Text('inside'))),
        api: FakeGroupsApi(),
        overrides: [
          lockStoreProvider.overrideWithValue(MemoryLockStore()),
          deviceAuthProvider.overrideWithValue(auth),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('app-locked')), findsNothing);
      expect(auth.asked, 0);
    });
  });

  group('locked chats', () {
    testWidgets(
      'leave the list and wait behind Locked chats, opened with the fingerprint',
      (tester) async {
        final api = FakeChatApi()
          ..chats = [
            conv('d1', 'DIRECT', 'Bob', lastBody: 'secret', lastKind: 'TEXT'),
            conv('d2', 'DIRECT', 'Carol', lastBody: 'hello', lastKind: 'TEXT'),
          ];
        final auth = FakeAuth();
        await pumpScreen(
          tester,
          ChatsScreen(now: DateTime(2026, 12, 8, 12)),
          api: FakeGroupsApi(),
          overrides: [
            chatApiProvider.overrideWithValue(api),
            profileProvider.overrideWith((ref) async => me),
            lockStoreProvider.overrideWithValue(
              MemoryLockStore(stored(chats: ['d1'])),
            ),
            deviceAuthProvider.overrideWithValue(auth),
          ],
        );
        await tester.pumpAndSettle();
        expect(find.text('Carol'), findsOneWidget);
        expect(find.text('Bob'), findsNothing);
        expect(find.text('Locked chats (1)'), findsOneWidget);
        await tester.tap(find.byKey(const Key('locked-chats')));
        await tester.pumpAndSettle();
        expect(auth.asked, 1);
        expect(find.text('Bob'), findsOneWidget);
      },
    );

    testWidgets('a locked chat shows nothing until opened', (tester) async {
      final api = FakeChatApi();
      final auth = FakeAuth(pass: false);
      api.chats = [conv('d1', 'DIRECT', 'Bob')];
      await pumpScreen(
        tester,
        const ChatScreen(conversationId: 'd1'),
        api: FakeGroupsApi(),
        overrides: [
          chatApiProvider.overrideWithValue(api),
          profileProvider.overrideWith((ref) async => me),
          lockStoreProvider.overrideWithValue(
            MemoryLockStore(stored(chats: ['d1'])),
          ),
          deviceAuthProvider.overrideWithValue(auth),
        ],
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const Key('chat-locked')), findsOneWidget);
      auth.pass = true;
      await tester.tap(find.byKey(const Key('chat-open-locked')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const Key('chat-locked')), findsNothing);
    });

    testWidgets('a chat is locked from its menu', (tester) async {
      final api = FakeChatApi();
      final store = MemoryLockStore();
      api.chats = [conv('d1', 'DIRECT', 'Bob')];
      await pumpScreen(
        tester,
        const ChatScreen(conversationId: 'd1'),
        api: FakeGroupsApi(),
        overrides: [
          chatApiProvider.overrideWithValue(api),
          profileProvider.overrideWith((ref) async => me),
          lockStoreProvider.overrideWithValue(store),
          deviceAuthProvider.overrideWithValue(FakeAuth()),
        ],
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byKey(const Key('chat-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat-lock')));
      await tester.pumpAndSettle();
      expect((jsonDecode(store.value!) as Map)['lockedChats'], ['d1']);
    });
  });

  testWidgets('disappearing messages are chosen from the chat menu', (
    tester,
  ) async {
    final api = FakeChatApi();
    api.chats = [conv('d1', 'DIRECT', 'Bob')];
    await pumpScreen(
      tester,
      const ChatScreen(conversationId: 'd1'),
      api: FakeGroupsApi(),
      overrides: [
        chatApiProvider.overrideWithValue(api),
        profileProvider.overrideWith((ref) async => me),
        lockStoreProvider.overrideWithValue(MemoryLockStore()),
      ],
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const Key('chat-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-disappearing')));
    await tester.pumpAndSettle();
    expect(find.text('Disappearing messages'), findsOneWidget);
    await tester.tap(find.byKey(const Key('disappear-604800')));
    await tester.pumpAndSettle();
    expect(api.calls, contains('disappear:d1:604800'));
  });
}
