import 'dart:async';
import 'dart:typed_data';

import 'package:dutylink/core/offline.dart';
import 'package:dutylink/features/chat/chat_api.dart';
import 'package:dutylink/features/chat/chat_controller.dart';
import 'package:dutylink/features/chat/chat_models.dart';
import 'package:dutylink/features/chat/chat_screen.dart';
import 'package:dutylink/features/chat/chats_screen.dart';
import 'package:dutylink/features/groups/groups_models.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:dutylink/features/chat/presence.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'communities_test_helpers.dart';
import 'groups_test_helpers.dart';

class FakeChatApi implements ChatApi {
  List<PinnedMessage> pins = [];
  final pinnedChats = <String>{};

  @override
  Future<void> setChatPinned(String conversationId, bool pinned) async {
    calls.add('pin-chat:$conversationId:$pinned');
    pinned
        ? pinnedChats.add(conversationId)
        : pinnedChats.remove(conversationId);
  }

  @override
  Future<void> pinMessage(String messageId, int seconds) async {
    calls.add('pin:$messageId:$seconds');
    pins = [
      PinnedMessage(
        id: messageId,
        kind: 'TEXT',
        body: stored.where((m) => m.id == messageId).firstOrNull?.body ?? '',
        senderName: 'Me',
        pinnedByName: 'Me',
      ),
      ...pins.where((p) => p.id != messageId),
    ];
  }

  @override
  Future<void> unpinMessage(String messageId) async {
    calls.add('unpin:$messageId');
    pins = pins.where((p) => p.id != messageId).toList();
  }

  @override
  Future<List<PinnedMessage>> pinnedMessages(String conversationId) async =>
      pins;

  List<ConversationView> chats = [];
  final stored = <ChatMessage>[];
  final events = StreamController<ChatEvent>.broadcast();
  final calls = <String>[];
  int failures = 0; // the next sends fail (no connection)
  var _n = 0;

  ChatMessage _make(
    String clientId,
    String body, {
    String? senderId,
    String? senderName,
    String kind = 'TEXT',
    String? imagePath,
    String? replyTo,
    int recipients = 0,
    int delivered = 0,
    int read = 0,
    DateTime? at,
  }) {
    final replied = stored.where((m) => m.id == replyTo).firstOrNull;
    return ChatMessage(
      id: 'm${++_n}',
      clientId: clientId,
      kind: kind,
      body: body,
      createdAt: at ?? DateTime.utc(2026, 12, 1, 8, _n),
      senderId: senderId,
      senderName: senderName,
      imagePath: imagePath,
      replyTo: replyTo,
      replyBody: replied?.body,
      replySenderName: replied?.senderName,
      recipients: recipients,
      deliveredCount: delivered,
      readCount: read,
    );
  }

  /// A message that is already in the chat when it opens.
  void seed(
    String body, {
    String? sender,
    String? name,
    String kind = 'TEXT',
    int recipients = 0,
    int delivered = 0,
    int read = 0,
  }) => stored.add(
    _make(
      'c-$_n-$body',
      body,
      senderId: sender,
      senderName: name,
      kind: kind,
      recipients: recipients,
      delivered: delivered,
      read: read,
    ),
  );

  @override
  Future<List<ConversationView>> conversations() async => chats;

  @override
  Future<String> groupConversation(String groupId) async => 'conv-$groupId';

  @override
  Future<String> announcementsConversation(String communityId) async =>
      'ann-$communityId';

  @override
  Future<String> directConversation(String userId) async => 'dm-$userId';

  @override
  Future<String> jointConversation(String scheduleId) async =>
      'joint-$scheduleId';

  @override
  Future<ChatMessage> send(
    String conversationId, {
    required String clientId,
    required String body,
    String? imagePath,
    String? replyTo,
  }) async {
    calls.add('send:$clientId');
    if (failures > 0) {
      failures--;
      throw Exception('offline');
    }
    final existing = stored.where((m) => m.clientId == clientId).firstOrNull;
    if (existing != null) return existing; // idempotent, like the server
    final m = _make(
      clientId,
      body,
      senderId: 'me',
      senderName: 'Me',
      kind: imagePath == null ? 'TEXT' : 'IMAGE',
      imagePath: imagePath,
      replyTo: replyTo,
      recipients: 2,
    );
    stored.add(m);
    return m;
  }

  @override
  Future<List<ChatMessage>> messages(
    String conversationId, {
    DateTime? before,
    int limit = 50,
  }) async {
    final all =
        stored
            .where((m) => before == null || m.createdAt.isBefore(before))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return all.take(limit).toList();
  }

  final deleted = <String>[];
  List<MessageReader> readerList = [];

  @override
  Future<void> deleteMessage(String messageId) async {
    calls.add('delete:$messageId');
    deleted.add(messageId);
  }

  @override
  Future<List<MessageReader>> readers(String messageId) async => readerList;

  @override
  Future<void> markDelivered(String conversationId) async =>
      calls.add('delivered');

  @override
  Future<void> markRead(String conversationId) async => calls.add('read');

  @override
  Future<void> setMuted(String conversationId, bool muted) async =>
      calls.add('mute:$muted');

  @override
  Future<void> setDisappearing(String conversationId, int? seconds) async =>
      calls.add('disappear:$conversationId:$seconds');

  @override
  Future<String> uploadImage(
    String conversationId,
    String userId,
    Uint8List bytes,
  ) async {
    calls.add('upload');
    return '$conversationId/$userId/p.jpg';
  }

  @override
  Future<String?> imageUrl(String path) async => null;

  @override
  Stream<ChatEvent> watch(String conversationId) => events.stream;

  @override
  Future<void> sendTyping(
    String conversationId,
    String userId,
    String name,
  ) async => calls.add('typing');
}

/// Presence for tests: what the other person shows, my choices, and what the phone said.
class FakePresenceApi implements PresenceApi {
  PeerPresence peer = const PeerPresence();
  PresenceSettings mine = const PresenceSettings();
  final calls = <String>[];

  @override
  Future<void> setOnline(bool online) async => calls.add('online:$online');

  @override
  Future<PresenceSettings> settings() async => mine;

  @override
  Future<void> saveSettings(PresenceSettings s) async {
    mine = s;
    calls.add('save:${s.lastSeen}:${s.online}:${s.typing}');
  }

  @override
  Future<PeerPresence> chatPresence(String conversationId) async => peer;
}

ConversationView conv(
  String id,
  String type,
  String title, {
  String? lastBody,
  String? lastKind,
  String? lastSender,
  DateTime? lastAt,
  int unread = 0,
  bool muted = false,
  bool canPost = true,
  String? groupId,
}) => ConversationView(
  id: id,
  type: type,
  title: title,
  groupId: groupId,
  lastBody: lastBody,
  lastKind: lastKind,
  lastSenderName: lastSender,
  lastAt: lastAt,
  unread: unread,
  muted: muted,
  canPost: canPost,
);

final me = Profile(id: 'me', phoneE164: '+250788000001', displayName: 'Me');

Future<void> pumpChat(
  WidgetTester tester,
  FakeChatApi api, {
  ConversationView? chat,
  String id = 'c1',
  FakePresenceApi? presence,
}) async {
  api.chats = [chat ?? conv(id, 'GROUP', 'Station A', groupId: 'g1')];
  await pumpScreen(
    tester,
    ChatScreen(conversationId: id),
    api: FakeGroupsApi(),
    overrides: [
      chatApiProvider.overrideWithValue(api),
      presenceApiProvider.overrideWithValue(presence ?? FakePresenceApi()),
      profileProvider.overrideWith((ref) async => me),
    ],
  );
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  group('chat controller', () {
    ChatController make(FakeChatApi api, {int page = 50}) => ChatController(
      api,
      'c1',
      myId: 'me',
      myName: 'Me',
      retryEvery: const Duration(milliseconds: 50),
      pageSize: page,
    );

    test(
      'loads the latest messages, oldest first, and tells the server they were read',
      () async {
        final api = FakeChatApi()
          ..seed('one', sender: 'u1', name: 'Bob')
          ..seed('two', sender: 'u2', name: 'Carol');
        final c = make(api);
        await c.load();
        expect(c.state.messages.map((m) => m.body), ['one', 'two']);
        expect(c.state.loading, isFalse);
        expect(api.calls, contains('read'));
        c.dispose();
      },
    );

    test(
      'a sent message shows at once and is replaced by the server copy',
      () async {
        final api = FakeChatApi();
        final c = make(api);
        await c.load();
        c.send('Hello team');
        expect(c.state.messages.single.state, SendState.sending);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(c.state.messages.single.state, SendState.sent);
        expect(c.state.messages.single.id, startsWith('m'));
        expect(api.stored, hasLength(1));
        c.dispose();
      },
    );

    test(
      'offline: messages wait in the outbox, in order, and go out when the connection is back',
      () async {
        final api = FakeChatApi()..failures = 100;
        final c = make(api);
        await c.load();
        c.send('first');
        c.send('second');
        await Future<void>.delayed(const Duration(milliseconds: 120));
        expect(c.state.outbox, 2);
        expect(c.state.messages.first.state, SendState.failed);
        expect(
          c.state.messages.every((m) => m.state != SendState.sent),
          isTrue,
        );
        expect(api.stored, isEmpty);
        // Back online: the timer delivers them in the original order.
        api.failures = 0;
        await Future<void>.delayed(const Duration(milliseconds: 200));
        expect(c.state.outbox, 0);
        expect(api.stored.map((m) => m.body), ['first', 'second']);
        c.dispose();
      },
    );

    test(
      'a retry never creates a duplicate: the same client id is sent each time',
      () async {
        final api = FakeChatApi()..failures = 3;
        final c = make(api);
        await c.load();
        c.send('only once');
        await Future<void>.delayed(const Duration(milliseconds: 400));
        final ids = api.calls.where((x) => x.startsWith('send:')).toSet();
        expect(ids, hasLength(1));
        expect(api.stored.where((m) => m.body == 'only once'), hasLength(1));
        expect(
          c.state.messages.where((m) => m.body == 'only once'),
          hasLength(1),
        );
        c.dispose();
      },
    );

    test(
      'a message lost on the way but stored by the server is not shown twice',
      () async {
        final api = FakeChatApi();
        final c = make(api);
        await c.load();
        // The server stored it, but the answer got lost: the retry returns the stored copy.
        api.failures = 0;
        c.send('stored but unacknowledged');
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await c.retryNow();
        expect(
          c.state.messages.where((m) => m.body == 'stored but unacknowledged'),
          hasLength(1),
        );
        c.dispose();
      },
    );

    test('pictures are uploaded first, then sent', () async {
      final api = FakeChatApi();
      final c = make(api);
      await c.load();
      c.send('', image: Uint8List.fromList([1, 2, 3]));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        api.calls
            .where((x) => x == 'upload' || x.startsWith('send:'))
            .map((x) => x.split(':').first),
        ['upload', 'send'],
      );
      expect(c.state.messages.single.isImage, isTrue);
      c.dispose();
    });

    test(
      'replying keeps the quoted message and clears the reply bar',
      () async {
        final api = FakeChatApi()
          ..seed('Meeting at 10', sender: 'u1', name: 'Bob');
        final c = make(api);
        await c.load();
        c.startReply(c.state.messages.single);
        expect(c.state.replyingTo!.body, 'Meeting at 10');
        c.send('I will be there');
        expect(c.state.replyingTo, isNull);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        final mine = c.state.messages.last;
        expect(mine.replyBody, 'Meeting at 10');
        expect(mine.replySenderName, 'Bob');
        c.dispose();
      },
    );

    test(
      'live: a new message from the server appears and is marked read',
      () async {
        final api = FakeChatApi();
        final c = make(api);
        await c.load();
        api.stored.add(
          api._make('x', 'Just now', senderId: 'u1', senderName: 'Bob'),
        );
        api.events.add(const NewMessageEvent());
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(c.state.messages.single.body, 'Just now');
        expect(api.calls.where((x) => x == 'read').length, 2);
        c.dispose();
      },
    );

    test('receipts update the ticks of my message', () async {
      final api = FakeChatApi();
      final c = make(api);
      await c.load();
      c.send('Tick tock');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.state.messages.single.ticks, 1);
      final i = api.stored.indexWhere((m) => m.body == 'Tick tock');
      final m = api.stored[i];
      api.stored[i] = ChatMessage(
        id: m.id,
        clientId: m.clientId,
        kind: m.kind,
        body: m.body,
        createdAt: m.createdAt,
        senderId: m.senderId,
        senderName: m.senderName,
        recipients: 2,
        deliveredCount: 2,
        readCount: 1,
      );
      api.events.add(const ReceiptEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        c.state.messages.single.ticks,
        2,
      ); // delivered to both, read by one
      api.stored[i] = ChatMessage(
        id: m.id,
        clientId: m.clientId,
        kind: m.kind,
        body: m.body,
        createdAt: m.createdAt,
        senderId: m.senderId,
        senderName: m.senderName,
        recipients: 2,
        deliveredCount: 2,
        readCount: 2,
      );
      api.events.add(const ReceiptEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.state.messages.single.ticks, 3);
      c.dispose();
    });

    test('typing: shown for a few seconds, never for myself', () async {
      final api = FakeChatApi();
      final c = make(api);
      await c.load();
      api.events.add(const TypingEvent('me', 'Me'));
      api.events.add(const TypingEvent('u1', 'Bob'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.state.typing, {'u1': 'Bob'});
      c.dispose();
    });

    test('older messages load page by page', () async {
      final api = FakeChatApi();
      for (var i = 0; i < 5; i++) {
        api.seed('m$i', sender: 'u1', name: 'Bob');
      }
      final c = make(api, page: 2);
      await c.load();
      expect(c.state.messages.map((m) => m.body), ['m3', 'm4']);
      expect(c.state.hasMore, isTrue);
      await c.loadOlder();
      expect(c.state.messages.map((m) => m.body), ['m1', 'm2', 'm3', 'm4']);
      await c.loadOlder();
      expect(c.state.messages.map((m) => m.body), [
        'm0',
        'm1',
        'm2',
        'm3',
        'm4',
      ]);
      expect(c.state.hasMore, isFalse);
      c.dispose();
    });

    test('client ids look like random version 4 UUIDs and differ', () {
      final a = newClientId();
      final b = newClientId();
      expect(
        a,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      expect(a, isNot(b));
    });
  });

  group('chat screen', () {
    testWidgets('a shared schedule or task shows as a table card', (
      tester,
    ) async {
      final api = FakeChatApi();
      api.seed(
        r'{"v":1,"title":"Week 1 Dec","subtitle":"Station Security · 01 Dec – 07 Dec","columns":["Date","Post","Shift","People"],"rows":[["Tue 01 Dec","Main Gate","Morning 06:00-14:00","Bob, Carol"],["Wed 02 Dec","Main Gate","Night 22:00-06:00","Dave + 1 open"]],"footer":"Shared by Alice"}',
        kind: 'CARD',
      );
      await pumpChat(tester, api);
      expect(find.byKey(const Key('card-title')), findsOneWidget);
      expect(find.text('Week 1 Dec'), findsOneWidget);
      expect(find.text('Station Security · 01 Dec – 07 Dec'), findsOneWidget);
      // The header row and the rows of the table.
      for (final t in [
        'Date',
        'Post',
        'Shift',
        'People',
        'Tue 01 Dec',
        'Bob, Carol',
        'Dave + 1 open',
      ]) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
      expect(find.text('Shared by Alice'), findsOneWidget);
      expect(find.byKey(const Key('card-table')), findsOneWidget);
    });

    testWidgets('a table shared before tables were removed still reads', (
      tester,
    ) async {
      final api = FakeChatApi();
      api.seed(
        r'{"v":2,"title":"Menu","subtitle":"Week of Nov 30","footer":"Shared by Alice","grid":{"rows":3,"cols":3,"hr":1,"hc":1,"merges":[{"r":1,"c":0,"rs":2,"cs":1}],"t":{"0:0":"Day","0:2":"Meal","1:0":"Mon, Nov 30","1:1":"Lunch","1:2":"Rice","2:1":"Dinner"},"s":{}}}',
        kind: 'CARD',
      );
      await pumpChat(tester, api);
      expect(tester.takeException(), isNull);
      expect(
        (tester.widget(find.byKey(const Key('card-title'))) as Text).data,
        'Menu',
      );
      for (final t in [
        'Day',
        'Meal',
        'Mon, Nov 30',
        'Lunch',
        'Rice',
        'Dinner',
      ]) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
      expect(find.byKey(const Key('card-table')), findsOneWidget);
    });

    testWidgets('a wide table fits a small phone by scrolling sideways', (
      tester,
    ) async {
      final api = FakeChatApi();
      api.seed(
        r'{"v":1,"title":"Big","subtitle":"s","columns":["Date","Post","Shift","People"],"rows":[["Tue 01 Dec","Main Gate","Morning 06:00-14:00","Alice (Station A), Bob (Station B), Carol (Station C), Dave (Station D)"]],"footer":"Shared by Alice"}',
        kind: 'CARD',
      );
      await pumpChat(tester, api);
      tester.view.physicalSize = const Size(360, 640);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('card-title')), findsOneWidget);
    });

    testWidgets('a table that cannot be read does not break the chat', (
      tester,
    ) async {
      final api = FakeChatApi();
      api.seed('not a table', kind: 'CARD');
      await pumpChat(tester, api);
      expect(find.text('not a table'), findsOneWidget);
    });

    testWidgets('the header of a group in a community is split in two', (
      tester,
    ) async {
      final api = FakeChatApi();
      api.chats = [conv('c1', 'GROUP', 'Station A', groupId: 'g1')];
      await pumpScreen(
        tester,
        const ChatScreen(conversationId: 'c1'),
        api: FakeGroupsApi()
          ..groups = [
            GroupSummary(
              id: 'g1',
              name: 'Station A',
              timezone: 'Africa/Kigali',
              isAdmin: true,
              memberCount: 3,
              communityId: 'c9',
              communityName: 'Kigali Police',
            ),
          ],
        overrides: [
          chatApiProvider.overrideWithValue(api),
          profileProvider.overrideWith((ref) async => me),
        ],
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const Key('header-divider')), findsOneWidget);
      expect(find.byKey(const Key('chat-banner')), findsOneWidget);
      expect(find.byKey(const Key('community-half')), findsOneWidget);
      expect(find.text('Kigali Police'), findsOneWidget);
      expect(find.text('Station A'), findsWidgets);
    });

    testWidgets('a group outside a community keeps a single header', (
      tester,
    ) async {
      final api = FakeChatApi();
      await pumpChat(tester, api);
      expect(find.byKey(const Key('header-divider')), findsNothing);
      expect(find.byKey(const Key('community-half')), findsNothing);
    });

    testWidgets(
      'bubbles, sender names in groups, grey centred system messages',
      (tester) async {
        final api = FakeChatApi()
          ..seed('Nina joined', kind: 'SYSTEM')
          ..seed('Good morning', sender: 'u1', name: 'Bob')
          ..seed(
            'Morning!',
            sender: 'me',
            name: 'Me',
            recipients: 2,
            delivered: 2,
            read: 2,
          );
        await pumpChat(tester, api);
        expect(find.text('Station A'), findsOneWidget);
        expect(find.text('Nina joined'), findsOneWidget);
        expect(find.text('Good morning'), findsOneWidget);
        expect(
          find.text('Bob'),
          findsOneWidget,
        ); // sender of somebody else's message
        expect(find.text('Morning!'), findsOneWidget);
        // My message shows read ticks; nobody else's does.
        expect(find.byKey(const Key('tick-3')), findsOneWidget);
      },
    );

    testWidgets('the side menu slides away and back with the menu symbol', (
      tester,
    ) async {
      final api = FakeChatApi();
      await pumpChat(
        tester,
        api,
        chat: conv('c1', 'GROUP', 'Station A', groupId: 'g1'),
      );
      // Hidden when the chat opens, so the conversation is free.
      expect(find.byKey(const Key('menu-info')), findsNothing);
      await tester.tap(find.byKey(const Key('chat-menu-button')));
      await tester.pumpAndSettle();
      // Showing, with the names.
      expect(find.byKey(const Key('menu-info')), findsOneWidget);
      expect(find.text('Group info'), findsOneWidget);
      expect(find.text('Create a new group'), findsOneWidget);
      // Three lines: the whole list slides away, names included.
      await tester.tap(find.byKey(const Key('chat-menu-button')));
      await tester.pump(const Duration(milliseconds: 130));
      expect(
        find.byKey(const Key('menu-info')),
        findsOneWidget,
      ); // still sliding
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('menu-info')), findsNothing);
      expect(find.text('Group info'), findsNothing);
      // And back in.
      await tester.tap(find.byKey(const Key('chat-menu-button')));
      await tester.pumpAndSettle();
      expect(find.text('Group info'), findsOneWidget);
      // Tapping the dim part hides it as well.
      await tester.tapAt(const Offset(780, 300));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('menu-info')), findsNothing);
    });

    testWidgets('no names in a direct chat', (tester) async {
      final api = FakeChatApi()
        ..seed('Can you swap?', sender: 'u1', name: 'Bob');
      await pumpChat(tester, api, chat: conv('c1', 'DIRECT', 'Bob'));
      expect(find.text('Can you swap?'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget); // only the app bar title
    });

    testWidgets('typing a message and sending it', (tester) async {
      final api = FakeChatApi();
      await pumpChat(tester, api);
      await tester.enterText(
        find.byKey(const Key('chat-input')),
        'See you at the gate',
      );
      await tester.pump();
      expect(api.calls, contains('typing'));
      await tester.tap(find.byKey(const Key('send')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('See you at the gate'), findsOneWidget);
      expect(api.stored.single.body, 'See you at the gate');
      // An empty message is not sent.
      await tester.tap(find.byKey(const Key('send')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(api.stored, hasLength(1));
    });

    testWidgets('offline messages show a clock/error and a banner with retry', (
      tester,
    ) async {
      final api = FakeChatApi()..failures = 100;
      await pumpChat(tester, api);
      await tester.enterText(find.byKey(const Key('chat-input')), 'Waiting');
      await tester.tap(find.byKey(const Key('send')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const Key('outbox-banner')), findsOneWidget);
      expect(find.text('1 message is waiting to be sent'), findsOneWidget);
      expect(find.byKey(const Key('tick-failed')), findsOneWidget);
      api.failures = 0;
      await tester.tap(find.byKey(const Key('retry-now')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('outbox-banner')), findsNothing);
      expect(api.stored.single.body, 'Waiting');
    });

    testWidgets('reply: long-press, quote bar, send with the quote', (
      tester,
    ) async {
      final api = FakeChatApi()
        ..seed('Meeting at 10', sender: 'u1', name: 'Bob');
      await pumpChat(tester, api);
      await tester.longPress(find.text('Meeting at 10'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reply-action')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reply-banner')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('chat-input')),
        'I will be there',
      );
      await tester.tap(find.byKey(const Key('send')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const Key('reply-banner')), findsNothing);
      expect(api.stored.last.replyTo, isNotNull);
      expect(find.textContaining('Bob: Meeting at 10'), findsWidgets);
    });

    testWidgets('every message shows the sender name and user name on top', (
      tester,
    ) async {
      final api = FakeChatApi();
      api.stored.addAll([
        ChatMessage(
          id: 'm1',
          clientId: 'c-1',
          kind: 'TEXT',
          body: 'Hello',
          createdAt: DateTime.utc(2026, 12, 1, 8),
          senderId: 'u1',
          senderName: 'Bob',
          senderUsername: 'bobby',
        ),
        ChatMessage(
          id: 'm2',
          clientId: 'c-2',
          kind: 'TEXT',
          body: 'Second from Bob',
          createdAt: DateTime.utc(2026, 12, 1, 9),
          senderId: 'u1',
          senderName: 'Bob',
          senderUsername: 'bobby',
        ),
      ]);
      await pumpChat(tester, api);
      // Both, not only the first of a run.
      expect(find.text('Bob · @bobby'), findsNWidgets(2));
    });

    testWidgets('tap a message from someone else: reply now or privately', (
      tester,
    ) async {
      final api = FakeChatApi()
        ..seed('Meeting at 10', sender: 'u1', name: 'Bob');
      await pumpChat(tester, api);
      await tester.tap(find.text('Meeting at 10'));
      await tester.pumpAndSettle();
      expect(find.text('Reply now'), findsOneWidget);
      expect(find.text('Reply privately'), findsOneWidget);
      expect(find.text('Delete message'), findsNothing); // not theirs to delete
      await tester.tap(find.byKey(const Key('reply-action')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reply-banner')), findsOneWidget);
    });

    testWidgets('tap my own message: who got it, and delete it', (
      tester,
    ) async {
      final api = FakeChatApi()
        ..seed('Parade at 6', sender: 'me', name: 'Me', recipients: 2, read: 1)
        ..readerList = [
          MessageReader(
            userId: 'u1',
            name: 'Bob',
            username: 'bobby',
            deliveredAt: DateTime.utc(2026, 12, 1, 8),
            readAt: DateTime.utc(2026, 12, 1, 8, 5),
          ),
          MessageReader(
            userId: 'u2',
            name: 'Carol',
            deliveredAt: DateTime.utc(2026, 12, 1, 8),
          ),
        ];
      await pumpChat(tester, api);
      await tester.tap(find.text('Parade at 6'));
      await tester.pumpAndSettle();
      expect(find.text('Seen by'), findsOneWidget);
      expect(find.text('Reply privately'), findsNothing);
      await tester.tap(find.byKey(const Key('action-seen')));
      await tester.pumpAndSettle();
      expect(find.text('Bob · @bobby'), findsOneWidget);
      expect(find.textContaining('Read ·'), findsOneWidget);
      expect(find.text('Carol'), findsOneWidget);
      expect(find.text('Delivered, not read yet'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10)); // close the list
      await tester.pumpAndSettle();

      await tester.tap(find.text('Parade at 6'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('action-delete')));
      await tester.pumpAndSettle();
      expect(find.text('Delete this message?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(api.deleted, hasLength(1));
      expect(find.text('This message was deleted'), findsOneWidget);
      expect(find.text('Parade at 6'), findsNothing);
    });

    testWidgets('typing indicator of somebody else', (tester) async {
      final api = FakeChatApi();
      await pumpChat(tester, api);
      api.events.add(const TypingEvent('u1', 'Bob'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Bob is typing…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(find.byKey(const Key('typing')), findsNothing);
    });

    testWidgets(
      'announcements: members read but the input is replaced by a note',
      (tester) async {
        final api = FakeChatApi()
          ..seed('Parade on Friday', sender: 'u1', name: 'Alice');
        await pumpChat(
          tester,
          api,
          chat: conv('c1', 'ANNOUNCEMENTS', 'Kigali Police', canPost: false),
        );
        expect(find.text('Parade on Friday'), findsOneWidget);
        expect(find.byKey(const Key('chat-input')), findsNothing);
        expect(
          find.text('Only community admins can post announcements.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('a group where only leaders write explains it', (tester) async {
      await pumpChat(
        tester,
        FakeChatApi(),
        chat: conv('c1', 'GROUP', 'Station A', canPost: false),
      );
      expect(
        find.text('Only admins and leaders can write in this chat.'),
        findsOneWidget,
      );
    });

    testWidgets('mute from the menu', (tester) async {
      final api = FakeChatApi();
      await pumpChat(tester, api);
      final button = find.byKey(const Key('chat-menu-button'));
      if (button.evaluate().isNotEmpty) {
        // A group chat: open the side menu, mute is in it.
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('menu-mute')));
      } else {
        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mute notifications'));
      }
      await tester.pumpAndSettle();
      expect(api.calls, contains('mute:true'));
    });

    testWidgets('an empty chat invites you to say hello', (tester) async {
      await pumpChat(tester, FakeChatApi());
      expect(find.text('No messages yet. Say hello!'), findsOneWidget);
    });
  });

  group('chats list', () {
    testWidgets('a table shows its title as the last message', (tester) async {
      final api = FakeChatApi()
        ..chats = [
          conv(
            'c1',
            'GROUP',
            'Station A',
            groupId: 'g1',
            lastKind: 'CARD',
            lastBody: r'{"title":"Week 1 Dec","columns":[],"rows":[]}',
          ),
        ];
      await pumpScreen(
        tester,
        ChatsScreen(now: DateTime(2026, 11, 26, 12)),
        api: FakeGroupsApi(),
        overrides: [
          chatApiProvider.overrideWithValue(api),
          profileProvider.overrideWith((ref) async => me),
        ],
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('Week 1 Dec'), findsOneWidget);
    });

    testWidgets(
      'a super admin sees the community as one row, not its groups one by one',
      (tester) async {
        final api = FakeChatApi()
          ..chats = [
            conv('c1', 'GROUP', 'Station A', groupId: 'g1'),
            conv('c2', 'GROUP', 'Other group', groupId: 'g9'),
          ];
        await pumpScreen(
          tester,
          ChatsScreen(now: DateTime(2026, 11, 26, 12)),
          api: FakeGroupsApi()
            ..groups = [
              GroupSummary(
                id: 'g1',
                name: 'Station A',
                timezone: 'Africa/Kigali',
                isAdmin: true,
                memberCount: 3,
                communityId: 'c9',
                communityName: 'Kigali Police',
              ),
              GroupSummary(
                id: 'g9',
                name: 'Other group',
                timezone: 'Africa/Kigali',
                isAdmin: true,
                memberCount: 3,
              ),
            ],
          communities: FakeCommunitiesApi()
            ..communities = [
              makeCommunity(id: 'c9', name: 'Kigali Police', groupCount: 2),
            ],
          overrides: [
            chatApiProvider.overrideWithValue(api),
            profileProvider.overrideWith((ref) async => me),
          ],
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Kigali Police'), findsOneWidget);
        expect(find.textContaining('2 groups'), findsOneWidget);
        // The community's group is inside the community row; other groups stay as they were.
        expect(find.byKey(const Key('chat-c1')), findsNothing);
        expect(find.byKey(const Key('chat-c2')), findsOneWidget);
      },
    );

    testWidgets(
      'shows every kind of chat with last message, time, unread badge and mute',
      (tester) async {
        final now = DateTime(2026, 12, 3, 12);
        final api = FakeChatApi()
          ..chats = [
            conv(
              'a',
              'GROUP',
              'Station A',
              lastBody: 'See you at 6',
              lastKind: 'TEXT',
              lastSender: 'Bob',
              lastAt: DateTime.now().subtract(const Duration(minutes: 1)),
              unread: 3,
            ),
            conv(
              'b',
              'ANNOUNCEMENTS',
              'Kigali Police',
              lastBody: 'Parade on Friday',
              lastKind: 'TEXT',
              lastSender: 'Alice',
              lastAt: now.subtract(const Duration(days: 3)),
              muted: true,
            ),
            conv(
              'c',
              'DIRECT',
              'Carol',
              lastBody: 'Thanks!',
              lastKind: 'TEXT',
              lastSender: 'Carol',
              lastAt: now.subtract(const Duration(days: 20)),
            ),
            conv(
              'd',
              'GROUP',
              'Night Patrol',
              lastBody: 'Dave joined',
              lastKind: 'SYSTEM',
            ),
            conv('e', 'GROUP', 'Quiet group'),
            conv(
              'f',
              'DIRECT',
              'Erin',
              lastKind: 'IMAGE',
              lastSender: 'Erin',
              lastBody: '',
            ),
          ];
        await pumpScreen(
          tester,
          ChatsScreen(now: now),
          api: FakeGroupsApi(),
          overrides: [chatApiProvider.overrideWithValue(api)],
        );
        expect(find.text('Bob: See you at 6'), findsOneWidget);
        // The old announcements chat is not listed: announcements have their own place.
        expect(find.text('Kigali Police · Announcements'), findsNothing);
        expect(find.text('Alice: Parade on Friday'), findsNothing);
        expect(
          find.text('Thanks!'),
          findsOneWidget,
        ); // no name prefix in a direct chat
        expect(find.text('Dave joined'), findsOneWidget);
        expect(find.text('No messages yet'), findsOneWidget);
        expect(find.text('Erin: Photo'), findsOneWidget);
        expect(find.byKey(const Key('unread-a')), findsOneWidget);
        expect(
          find.text('Nov 13'),
          findsOneWidget,
        ); // older than a week: a date
      },
    );

    testWidgets('Groups and Favorites categories; the star adds a favorite', (
      tester,
    ) async {
      final api = FakeChatApi()
        ..chats = [
          conv('a', 'GROUP', 'Station A'),
          conv('c', 'DIRECT', 'Carol'),
          conv('d', 'GROUP', 'Night Patrol'),
        ];
      await pumpScreen(
        tester,
        const ChatsScreen(),
        api: FakeGroupsApi(),
        overrides: [
          chatApiProvider.overrideWithValue(api),
          offlineStoreProvider.overrideWithValue(MemoryOfflineStore()),
        ],
      );
      expect(find.text('Carol'), findsOneWidget);
      await tester.tap(find.byKey(const Key('chat-filter-GROUPS')));
      await tester.pumpAndSettle();
      expect(find.text('Carol'), findsNothing);
      expect(find.text('Station A'), findsOneWidget);
      // Nothing is a favorite yet.
      await tester.tap(find.byKey(const Key('chat-filter-FAVORITES')));
      await tester.pumpAndSettle();
      expect(find.textContaining('No favorite chats'), findsOneWidget);
      await tester.tap(find.byKey(const Key('chat-filter-ALL')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('favorite-d')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat-filter-FAVORITES')));
      await tester.pumpAndSettle();
      expect(find.text('Night Patrol'), findsOneWidget);
      expect(find.text('Station A'), findsNothing);
    });

    testWidgets('a joint schedule chat says what it is', (tester) async {
      final api = FakeChatApi()..chats = [conv('j1', 'JOINT', 'Day Nov 26')];
      await pumpScreen(
        tester,
        const ChatsScreen(),
        api: FakeGroupsApi(),
        overrides: [chatApiProvider.overrideWithValue(api)],
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Joint schedule · Day Nov 26'), findsOneWidget);
    });

    testWidgets('a person with no chats is welcomed with three ways to begin', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const ChatsScreen(),
        api: FakeGroupsApi(),
        overrides: [chatApiProvider.overrideWithValue(FakeChatApi())],
      );
      expect(find.text('Welcome to DutyLink'), findsOneWidget);
      expect(find.byKey(const Key('first-run-group')), findsOneWidget);
      expect(find.byKey(const Key('first-run-community')), findsOneWidget);
      expect(find.byKey(const Key('first-run-join')), findsOneWidget);
    });
  });
}
