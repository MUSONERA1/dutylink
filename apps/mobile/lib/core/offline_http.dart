import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'offline.dart';

/// Whether the last call to the server got through (false: the phone is offline).
final networkOnline = ValueNotifier<bool>(true);

/// Server functions that only read: their answers are kept so every screen still opens without a
/// network, as in WhatsApp. Functions that change something are never answered from the phone.
final _readFunction = RegExp(
  r'^(list_|get_|my_|pending_|community_|preview_)'
  r'|^(conversation_keys|match_contacts|message_readers|task_progress|member_stats|task_days'
  r'|unscheduled_members|swap_candidates|pre_share_check)$',
);

/// Whether an answer to [request] may be kept and given back offline.
bool isCacheableRead(http.BaseRequest request) {
  final path = request.url.path;
  if (!path.contains('/rest/v1/')) return false;
  final rpc = RegExp(r'/rest/v1/rpc/([a-z_0-9]+)$').firstMatch(path);
  if (rpc != null) {
    return (request.method == 'POST' || request.method == 'GET') &&
        _readFunction.hasMatch(rpc.group(1)!);
  }
  // Plain table reads (select).
  return request.method == 'GET';
}

/// The person a request is made for (from its access token), so two people on one phone never
/// see each other's answers.
String _who(http.BaseRequest request) {
  final auth =
      request.headers['Authorization'] ?? request.headers['authorization'];
  final token = auth?.split(' ').last;
  final parts = token?.split('.');
  if (parts == null || parts.length != 3) return 'anon';
  try {
    final payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    return (payload is Map ? payload['sub'] as String? : null) ?? 'anon';
  } catch (_) {
    return 'anon';
  }
}

String cacheKeyFor(http.BaseRequest request) {
  final body = request is http.Request ? request.body : '';
  final digest = sha256.convert(
    utf8.encode(
      '${_who(request)}|${request.method}|${request.url.path}?${request.url.query}|$body',
    ),
  );
  return 'http.${digest.toString().substring(0, 40)}';
}

/// Sits under the Supabase client: every read that gets through is kept on the phone; when the
/// network is down, the kept answer is given back instead of an error, and [networkOnline] says so.
/// A slow network does not keep a screen empty either: after [patience] the kept answer is shown,
/// and the live one is kept for next time when it arrives. Calls to the database and to sign-in
/// give up after [limit] (a stalled connection counts as offline); uploads have no limit.
class OfflineHttpClient extends http.BaseClient {
  OfflineHttpClient(
    this._inner,
    this._store, {
    this.patience = const Duration(seconds: 6),
    this.limit = const Duration(seconds: 30),
  });

  final http.Client _inner;
  final OfflineStore _store;
  final Duration patience;
  final Duration limit;

  void _status(bool online) {
    if (networkOnline.value != online) networkOnline.value = online;
  }

  static bool _isApi(http.BaseRequest r) =>
      r.url.path.contains('/rest/v1/') || r.url.path.contains('/auth/v1/');

  http.StreamedResponse _kept(Map<dynamic, dynamic> kept, http.BaseRequest r) =>
      http.StreamedResponse(
        Stream.value(utf8.encode(kept['body'] as String)),
        200,
        headers: {
          'content-type':
              (kept['type'] as String?) ?? 'application/json; charset=utf-8',
          'x-dutylink-offline': '1',
        },
        request: r,
      );

  /// The live answer, read whole (and kept when it is a good read).
  Future<http.StreamedResponse> _live(
    http.BaseRequest request,
    String? key,
  ) async {
    final response = await _inner.send(request).timeout(limit);
    final bytes = await response.stream.toBytes().timeout(limit);
    _status(true);
    if (key != null && response.statusCode == 200) {
      try {
        await _store.put(key, {
          'body': utf8.decode(bytes),
          'type': response.headers['content-type'],
        });
      } catch (_) {
        // A full disk must not break a live answer.
      }
    }
    return http.StreamedResponse(
      Stream.value(bytes),
      response.statusCode,
      contentLength: bytes.length,
      request: request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (!_isApi(request)) {
      // Pictures and uploads: passed through as they are.
      try {
        final response = await _inner.send(request);
        _status(true);
        return response;
      } catch (e) {
        if (isNetworkError(e)) _status(false);
        rethrow;
      }
    }
    final key = isCacheableRead(request) ? cacheKeyFor(request) : null;
    final kept = key == null ? null : await _store.get(key);
    final live = _live(request, key);
    if (kept is Map) {
      try {
        return await live.timeout(patience);
      } on TimeoutException {
        // Slow: show what was kept; the live answer replaces it next time.
        unawaited(
          live.then<void>(
            (_) {},
            onError: (Object e) {
              if (isNetworkError(e)) _status(false);
            },
          ),
        );
        return _kept(kept, request);
      } catch (e) {
        if (!isNetworkError(e)) rethrow;
        _status(false);
        return _kept(kept, request);
      }
    }
    try {
      return await live;
    } catch (e) {
      if (isNetworkError(e)) _status(false);
      rethrow;
    }
  }

  @override
  void close() => _inner.close();
}
