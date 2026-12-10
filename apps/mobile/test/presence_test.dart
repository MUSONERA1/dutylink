import 'package:dutylink/core/rw_dates.dart';
import 'package:dutylink/features/chat/chat_models.dart';
import 'package:dutylink/features/chat/presence.dart';
import 'package:dutylink/features/security/lock.dart';
import 'package:dutylink/features/security/privacy_settings.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'chat_test.dart' show FakeChatApi, FakePresenceApi, conv, pumpChat;
import 'groups_test_helpers.dart';
import 'security_test.dart' show MemoryLockStore;

void main() {
  group('the line under the name', () {
    // The app gets its date data from Flutter's localizations; a plain test loads it.
    setUpAll(() async {
      await initializeDateFormatting();
      addKinyarwandaDates();
    });
    final en = lookupAppLocalizations(const Locale('en'));
    final now = DateTime(2026, 12, 10, 16, 0);
    String? line(PeerPresence p, [String locale = 'en']) => presenceLine(
      locale == 'rw' ? lookupAppLocalizations(const Locale('rw')) : en,
      locale,
      p,
      now: now,
    );

    test('online, today, yesterday, this week, before', () {
      expect(line(const PeerPresence(online: true)), 'online');
      expect(
        line(PeerPresence(lastSeen: DateTime(2026, 12, 10, 14, 5))),
        'last seen today at 14:05',
      );
      expect(
        line(PeerPresence(lastSeen: DateTime(2026, 12, 9, 9, 12))),
        'last seen yesterday at 09:12',
      );
      expect(
        line(PeerPresence(lastSeen: DateTime(2026, 12, 7, 18, 0))),
        'last seen Monday at 18:00',
      );
      expect(
        line(PeerPresence(lastSeen: DateTime(2026, 11, 20, 18, 0))),
        'last seen Nov 20 at 18:00',
      );
    });

    test('nothing when it is hidden', () {
      expect(line(const PeerPresence()), isNull);
    });

    test('in Kinyarwanda', () {
      addKinyarwandaDates();
      expect(line(const PeerPresence(online: true), 'rw'), 'ari ku murongo');
      expect(
        line(PeerPresence(lastSeen: DateTime(2026, 12, 10, 14, 5)), 'rw'),
        'aheruka kuboneka uyu munsi saa 14:05',
      );
      expect(
        line(PeerPresence(lastSeen: DateTime(2026, 12, 7, 18, 0)), 'rw'),
        'aheruka kuboneka Kuwa mbere saa 18:00',
      );
    });
  });

  group('a direct chat', () {
    ConversationView bob() => conv('c1', 'DIRECT', 'Bob');

    testWidgets('shows "online" under the name', (tester) async {
      final presence = FakePresenceApi()
        ..peer = const PeerPresence(online: true);
      await pumpChat(tester, FakeChatApi(), chat: bob(), presence: presence);
      await tester.pump();
      expect(find.byKey(const Key('chat-presence')), findsOneWidget);
      expect(find.text('online'), findsOneWidget);
    });

    testWidgets('shows nothing when Bob hides it', (tester) async {
      await pumpChat(tester, FakeChatApi(), chat: bob());
      await tester.pump();
      expect(find.byKey(const Key('chat-presence')), findsNothing);
    });

    testWidgets(
      '"typing…" takes its place, and is not repeated at the bottom',
      (tester) async {
        final api = FakeChatApi();
        final presence = FakePresenceApi()
          ..peer = const PeerPresence(online: true);
        await pumpChat(tester, api, chat: bob(), presence: presence);
        api.events.add(const TypingEvent('u1', 'Bob'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('typing…'), findsOneWidget);
        expect(find.byKey(const Key('typing')), findsNothing);
        await tester.pump(const Duration(seconds: 5));
        expect(find.text('online'), findsOneWidget);
      },
    );

    testWidgets('"typing…" is not sent when I turned it off', (tester) async {
      final api = FakeChatApi();
      final presence = FakePresenceApi()
        ..mine = const PresenceSettings(typing: false);
      await pumpChat(tester, api, chat: bob(), presence: presence);
      await tester.pump();
      await tester.enterText(find.byKey(const Key('chat-input')), 'Hi');
      await tester.pump();
      expect(api.calls, isNot(contains('typing')));
    });
  });

  group('privacy choices', () {
    Future<FakePresenceApi> pump(WidgetTester tester, Widget screen) async {
      final presence = FakePresenceApi();
      await pumpScreen(
        tester,
        screen,
        api: FakeGroupsApi(),
        overrides: [
          presenceApiProvider.overrideWithValue(presence),
          lockStoreProvider.overrideWithValue(MemoryLockStore()),
        ],
      );
      await tester.pumpAndSettle();
      return presence;
    }

    testWidgets('who sees my last seen and when I am online', (tester) async {
      final presence = await pump(tester, const LastSeenScreen());
      expect(find.byKey(const Key('last-seen-note')), findsOneWidget);
      await tester.tap(find.byKey(const Key('last-seen-NOBODY')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('online-SAME_AS_LAST_SEEN')));
      await tester.pumpAndSettle();
      expect(presence.calls, [
        'save:NOBODY:EVERYONE:true',
        'save:NOBODY:SAME_AS_LAST_SEEN:true',
      ]);
    });

    testWidgets('Settings shows the choice and turns "typing…" off', (
      tester,
    ) async {
      final presence = await pump(
        tester,
        const Scaffold(body: SingleChildScrollView(child: PrivacySettings())),
      );
      expect(find.text('Everyone'), findsOneWidget);
      await tester.tap(find.byKey(const Key('share-typing')));
      await tester.pumpAndSettle();
      expect(presence.calls, ['save:EVERYONE:EVERYONE:false']);
    });
  });

  testWidgets(
    'the phone says it is online while open and when it leaves the front',
    (tester) async {
      final presence = FakePresenceApi();
      final container = ProviderContainer(
        overrides: [presenceApiProvider.overrideWithValue(presence)],
      );
      container.read(presenceKeeperProvider);
      expect(presence.calls, ['online:true']);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(presence.calls.last, 'online:false');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(presence.calls.last, 'online:true');
      await tester.pump(const Duration(seconds: 31));
      expect(presence.calls.where((c) => c == 'online:true'), hasLength(3));
      container.dispose();
      expect(presence.calls.last, 'online:false');
    },
  );
}
