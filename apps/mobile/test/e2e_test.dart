import 'package:dutylink/features/chat/chat_models.dart';
import 'package:dutylink/features/security/e2e.dart';
import 'package:dutylink/features/security/e2e_chat_api.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chat_test.dart' show FakeChatApi, conv;

class MemoryKeyStore implements E2eKeyStore {
  final seeds = <String, String>{};

  @override
  Future<String?> read(String userId) async => seeds[userId];

  @override
  Future<void> write(String userId, String seed) async => seeds[userId] = seed;
}

class FakeServer implements E2eServer {
  final keys = <String, String?>{};
  final published = <String>[];

  @override
  Future<Map<String, String?>> conversationKeys(String conversationId) async =>
      Map.of(keys);

  @override
  Future<void> publishKey(String publicKey) async => published.add(publicKey);
}

void main() {
  // Each person on their own phone: their own key store.
  final alice = E2eCrypto(MemoryKeyStore());
  final bob = E2eCrypto(MemoryKeyStore());
  final carol = E2eCrypto(MemoryKeyStore());
  final dave = E2eCrypto(MemoryKeyStore());

  Future<Map<String, String>> keysOf(Map<String, E2eCrypto> people) async => {
    for (final e in people.entries) e.key: await e.value.publicKey(e.key),
  };

  group('envelopes', () {
    test(
      'each person of the chat opens it; nobody else; the server sees no text',
      () async {
        final recipients = await keysOf({'a': alice, 'b': bob, 'c': carol});
        final envelope = await alice.seal(
          senderId: 'a',
          conversationId: 'chat-1',
          text: 'Gate code is 4827 tonight',
          recipients: recipients,
        );
        expect(envelope, startsWith(envelopePrefix));
        expect(envelope, isNot(contains('4827')));
        for (final (id, phone) in [('a', alice), ('b', bob), ('c', carol)]) {
          expect(
            await phone.open(
              userId: id,
              conversationId: 'chat-1',
              envelope: envelope,
            ),
            'Gate code is 4827 tonight',
          );
        }
        expect(
          await dave.open(
            userId: 'd',
            conversationId: 'chat-1',
            envelope: envelope,
          ),
          isNull,
        );
      },
    );

    test(
      'a changed envelope, or one moved to another chat, does not open',
      () async {
        final recipients = await keysOf({'a': alice, 'b': bob});
        final envelope = await alice.seal(
          senderId: 'a',
          conversationId: 'chat-1',
          text: 'hello',
          recipients: recipients,
        );
        expect(
          await bob.open(
            userId: 'b',
            conversationId: 'chat-2',
            envelope: envelope,
          ),
          isNull,
        );
        final cut = envelope.substring(0, envelope.length - 8);
        expect(
          await bob.open(userId: 'b', conversationId: 'chat-1', envelope: cut),
          isNull,
        );
      },
    );

    test('two messages of the same text look different', () async {
      final recipients = await keysOf({'a': alice, 'b': bob});
      Future<String> seal() => alice.seal(
        senderId: 'a',
        conversationId: 'chat-1',
        text: 'same',
        recipients: recipients,
      );
      expect(await seal(), isNot(await seal()));
    });

    test('a phone keeps its key between starts', () async {
      final store = MemoryKeyStore();
      final first = await E2eCrypto(store).publicKey('a');
      expect(await E2eCrypto(store).publicKey('a'), first);
    });
  });

  group('chats', () {
    late FakeChatApi inner;
    late FakeServer server;
    late E2eChatApi api;

    setUp(() async {
      inner = FakeChatApi();
      server = FakeServer()..keys.addAll(await keysOf({'me': alice, 'b': bob}));
      api = E2eChatApi(inner, crypto: alice, server: server, myId: () => 'me');
    });

    test('a text leaves the phone locked and comes back readable', () async {
      final sent = await api.send(
        'c1',
        clientId: 'x1',
        body: 'Meet at the gate',
      );
      expect(inner.stored.single.body, startsWith(envelopePrefix));
      expect(sent.body, 'Meet at the gate');
      expect(sent.encrypted, isTrue);
      final listed = await api.messages('c1');
      expect(listed.single.body, 'Meet at the gate');
      expect(await api.isEncrypted('c1'), isTrue);
    });

    test('bob reads it on his phone', () async {
      await api.send('c1', clientId: 'x1', body: 'Meet at the gate');
      final bobs = E2eChatApi(
        inner,
        crypto: bob,
        server: server,
        myId: () => 'b',
      );
      expect((await bobs.messages('c1')).single.body, 'Meet at the gate');
    });

    test(
      'while someone of the chat has no key, messages go as they are',
      () async {
        server.keys['c'] = null;
        await api.send('c1', clientId: 'x1', body: 'plain');
        expect(inner.stored.single.body, 'plain');
        expect(await api.isEncrypted('c1'), isFalse);
      },
    );

    test('the chat list shows the opened text', () async {
      final envelope = await alice.seal(
        senderId: 'me',
        conversationId: 'c1',
        text: 'See you at 6',
        recipients: Map.of(server.keys.cast<String, String>()),
      );
      inner.chats = [
        conv('c1', 'DIRECT', 'Bob', lastBody: envelope, lastKind: 'TEXT'),
      ];
      expect((await api.conversations()).single.lastBody, 'See you at 6');
    });

    test(
      'a message locked for an old key of mine cannot be read here',
      () async {
        // Sent to my old phone's key; this phone has a new one.
        final oldPhone = E2eCrypto(MemoryKeyStore());
        final envelope = await bob.seal(
          senderId: 'b',
          conversationId: 'c1',
          text: 'old',
          recipients: {
            'me': await oldPhone.publicKey('me'),
            'b': await bob.publicKey('b'),
          },
        );
        inner.stored.add(
          ChatMessage(
            id: 'm1',
            clientId: 'm1',
            kind: 'TEXT',
            body: envelope,
            createdAt: DateTime.utc(2026, 12, 8),
            senderId: 'b',
          ),
        );
        final m = (await api.messages('c1')).single;
        expect(m.unreadable, isTrue);
        expect(m.body, isEmpty);
      },
    );
  });
}
