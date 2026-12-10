import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dutylink/core/offline.dart';
import 'package:dutylink/core/offline_http.dart';
import 'package:dutylink/core/pictures.dart';
import 'package:dutylink/core/reconnect.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A token whose payload names [sub], as Supabase sends it.
String _token(String sub) {
  String part(Map<String, dynamic> m) =>
      base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  return 'Bearer ${part({'alg': 'HS256'})}.${part({'sub': sub})}.sig';
}

http.Request _rpc(String fn, {String body = '{}', String who = 'u1'}) =>
    http.Request('POST', Uri.parse('https://x.supabase.co/rest/v1/rpc/$fn'))
      ..headers['Authorization'] = _token(who)
      ..body = body;

void main() {
  tearDown(() => networkOnline.value = true);

  group('what is kept', () {
    test('reads are kept; changes, presence and pictures are not', () {
      expect(isCacheableRead(_rpc('list_my_conversations')), isTrue);
      expect(isCacheableRead(_rpc('get_schedule')), isTrue);
      expect(isCacheableRead(_rpc('my_status')), isTrue);
      expect(isCacheableRead(_rpc('conversation_keys')), isTrue);
      expect(isCacheableRead(_rpc('send_message')), isFalse);
      expect(isCacheableRead(_rpc('save_request_type')), isFalse);
      expect(isCacheableRead(_rpc('chat_presence')), isFalse);
      expect(
        isCacheableRead(
          http.Request(
            'GET',
            Uri.parse('https://x.supabase.co/rest/v1/profiles?select=*'),
          ),
        ),
        isTrue,
      );
      expect(
        isCacheableRead(
          http.Request(
            'POST',
            Uri.parse('https://x.supabase.co/storage/v1/object/sign/a/b'),
          ),
        ),
        isFalse,
      );
    });

    test('each person and each question has its own answer', () {
      expect(
        cacheKeyFor(_rpc('list_tasks', body: '{"p_group":"g1"}')),
        isNot(cacheKeyFor(_rpc('list_tasks', body: '{"p_group":"g2"}'))),
      );
      expect(
        cacheKeyFor(_rpc('list_tasks', who: 'u1')),
        isNot(cacheKeyFor(_rpc('list_tasks', who: 'u2'))),
      );
      expect(cacheKeyFor(_rpc('list_tasks')), cacheKeyFor(_rpc('list_tasks')));
    });
  });

  group('the offline client', () {
    test(
      'online answers are kept and given back when the network is down',
      () async {
        var down = false;
        final inner = MockClient((req) async {
          if (down) throw const SocketException('Network is unreachable');
          return http.Response(
            '[{"id":"g1","name":"Station A"}]',
            200,
            headers: {'content-type': 'application/json'},
          );
        });
        final store = MemoryOfflineStore();
        final client = OfflineHttpClient(inner, store);

        final live = await client.send(_rpc('list_my_groups'));
        expect(await live.stream.bytesToString(), contains('Station A'));
        expect(networkOnline.value, isTrue);

        down = true;
        final kept = await client.send(_rpc('list_my_groups'));
        expect(kept.statusCode, 200);
        expect(kept.headers['x-dutylink-offline'], '1');
        expect(await kept.stream.bytesToString(), contains('Station A'));
        expect(networkOnline.value, isFalse);

        // Nothing kept for another question, and changes are never faked.
        await expectLater(
          client.send(_rpc('list_my_groups', who: 'u2')),
          throwsA(isA<SocketException>()),
        );
        await expectLater(
          client.send(_rpc('send_message')),
          throwsA(isA<SocketException>()),
        );

        down = false;
        await client.send(_rpc('send_message'));
        expect(networkOnline.value, isTrue);
      },
    );

    test(
      'a slow network shows the kept answer; a stalled call gives up',
      () async {
        var slow = false;
        final inner = MockClient((req) async {
          if (slow) await Future<void>.delayed(const Duration(seconds: 2));
          return http.Response('[{"id":"g1"}]', 200);
        });
        final client = OfflineHttpClient(
          inner,
          MemoryOfflineStore(),
          patience: const Duration(milliseconds: 100),
          limit: const Duration(milliseconds: 300),
        );
        await client.send(_rpc('list_my_groups'));
        slow = true;
        // Kept answer after [patience], instead of waiting for the network.
        final kept = await client.send(_rpc('list_my_groups'));
        expect(kept.headers['x-dutylink-offline'], '1');
        // Nothing kept and stalled: gives up after [limit] as a network failure.
        await expectLater(
          client.send(_rpc('list_tasks')),
          throwsA(isA<TimeoutException>()),
        );
        expect(networkOnline.value, isFalse);
      },
    );

    test('a refusal of the server is passed on, not replaced', () async {
      final inner = MockClient(
        (req) async => http.Response('{"message":"forbidden"}', 403),
      );
      final client = OfflineHttpClient(inner, MemoryOfflineStore());
      final res = await client.send(_rpc('list_my_groups'));
      expect(res.statusCode, 403);
    });
  });

  group('kept pictures', () {
    test('a signed link and a kept link name the same picture', () {
      expect(
        PictureStore.partsOf(
          'https://x.supabase.co/storage/v1/object/sign/group-photos/g1/banner.jpg?token=abc',
        ),
        ('group-photos', 'g1/banner.jpg'),
      );
      expect(PictureStore.partsOf('dutylink-cache://avatars/u1/photo.jpg'), (
        'avatars',
        'u1/photo.jpg',
      ));
      expect(PictureStore.partsOf('https://example.com/x.png'), isNull);
    });

    test(
      'a picture seen once is there offline; a new link reuses it',
      () async {
        final store = PictureStore.instance;
        expect(await store.offlineUrl('avatars', 'u9/p.jpg'), isNull);
        await store.write('avatars', 'u9/p.jpg', utf8.encode('jpeg'));
        final url = await store.offlineUrl('avatars', 'u9/p.jpg');
        expect(url, 'dutylink-cache://avatars/u9/p.jpg');
        expect(utf8.decode(await store.bytesFor(url!)), 'jpeg');
        await store.forget('avatars', 'u9/p.jpg');
        expect(await store.offlineUrl('avatars', 'u9/p.jpg'), isNull);
        expect(const StoredNetworkImage('a'), const StoredNetworkImage('a'));
      },
    );
  });

  test('the banner follows the network', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(reconnectProvider);
    setNetworkOnline(false);
    expect(c.read(offlineProvider), isTrue);
    setNetworkOnline(true);
    expect(c.read(offlineProvider), isFalse);
  });
}
