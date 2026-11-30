import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Where answers are kept so the app can still show them without a network.
/// Only the signed-in person's own data goes in (My Duties, My Tasks).
abstract class OfflineStore {
  Future<void> put(String key, Object json);
  Future<Object?> get(String key);

  /// Removes everything saved about the person (on sign-out); keys that start
  /// with `settings.` (like the chosen language) stay.
  Future<void> clear();
}

/// Kept in memory (tests, and the fallback when the disk cannot be used).
class MemoryOfflineStore implements OfflineStore {
  final Map<String, String> _data = {};

  @override
  Future<void> put(String key, Object json) async =>
      _data[key] = jsonEncode(json);

  @override
  Future<Object?> get(String key) async {
    final v = _data[key];
    return v == null ? null : jsonDecode(v);
  }

  @override
  Future<void> clear() async =>
      _data.removeWhere((k, _) => !k.startsWith('settings.'));
}

/// One small JSON file per key in the app's private folder.
class FileOfflineStore implements OfflineStore {
  FileOfflineStore([this._dirOverride]);

  final Directory? _dirOverride;

  Future<Directory> _dir() async {
    final base = _dirOverride ?? await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'offline'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  Future<File> _file(String key) async =>
      File(p.join((await _dir()).path, '${Uri.encodeComponent(key)}.json'));

  @override
  Future<void> put(String key, Object json) async {
    final f = await _file(key);
    final tmp = File('${f.path}.tmp');
    // Write beside, then rename: a crash never leaves half a file.
    await tmp.writeAsString(jsonEncode(json), flush: true);
    await tmp.rename(f.path);
  }

  @override
  Future<Object?> get(String key) async {
    try {
      final f = await _file(key);
      if (!f.existsSync()) return null;
      return jsonDecode(await f.readAsString());
    } catch (_) {
      return null; // a damaged file counts as "nothing cached"
    }
  }

  @override
  Future<void> clear() async {
    final d = await _dir();
    for (final f in d.listSync().whereType<File>()) {
      if (!p.basename(f.path).startsWith('settings.')) f.deleteSync();
    }
  }
}

/// A browser has no private app folder, so there the answers are kept in memory only (they last
/// until the tab is closed); on a phone they are small files that survive a restart.
OfflineStore defaultOfflineStore({bool web = kIsWeb}) =>
    web ? MemoryOfflineStore() : FileOfflineStore();

final offlineStoreProvider = Provider<OfflineStore>(
  (ref) => defaultOfflineStore(),
);

/// True while answers come from the cache because the network is down.
final offlineProvider = StateProvider<bool>((ref) => false);

/// How many actions wait to be sent (shown in the banner).
final outboxCountProvider = StateProvider<int>((ref) => 0);

/// A failure of the connection (as opposed to a refusal from the server).
bool isNetworkError(Object e) {
  if (e is SocketException || e is TimeoutException) return true;
  if (e is AuthRetryableFetchException) return true;
  if (e is PostgrestException || e is AuthException) return false;
  final s = e.toString();
  return s.contains('ClientException') ||
      s.contains('Failed host lookup') ||
      s.contains('Connection closed') ||
      s.contains('Connection refused') ||
      s.contains('Network is unreachable');
}

/// Calls the server and keeps the last good answer; without a network, gives
/// that answer back (marking the app as offline) or rethrows when there is none.
class CachingRpc {
  CachingRpc(this._send, this._store, {this.onOffline});

  /// Makes the real call (the Supabase client in the app, a fake in tests).
  final Future<dynamic> Function(String fn, Map<String, dynamic>? params) _send;
  final OfflineStore _store;

  /// Told true when an answer came from the cache, false after a live answer.
  final void Function(bool offline)? onOffline;

  Future<dynamic> call(
    String key,
    String fn, {
    Map<String, dynamic>? params,
  }) async {
    try {
      final data = await _send(fn, params);
      onOffline?.call(false);
      try {
        await _store.put(key, data as Object);
      } catch (_) {
        // A full disk must not break a live answer.
      }
      return data;
    } catch (e) {
      if (!isNetworkError(e)) rethrow;
      final cached = await _store.get(key);
      if (cached == null) rethrow;
      onOffline?.call(true);
      return cached;
    }
  }
}

/// Actions done without a network, sent in order when it is back.
/// Each entry is {kind, ...payload}; the sender decides how to send a kind.
class Outbox {
  Outbox(this._store, {this.onCount});

  static const _key = 'outbox';
  final OfflineStore _store;
  final void Function(int count)? onCount;
  bool _flushing = false;

  Future<List<Map<String, dynamic>>> pending() async {
    final v = await _store.get(_key);
    return v is List
        ? v.cast<Map<String, dynamic>>()
        : <Map<String, dynamic>>[];
  }

  Future<void> add(Map<String, dynamic> entry) async {
    final all = await pending()
      ..add(entry);
    await _store.put(_key, all);
    onCount?.call(all.length);
  }

  /// Sends what is waiting, oldest first. An entry the server refuses is
  /// dropped (retrying cannot help); a network failure stops and keeps the rest.
  Future<int> flush(Future<void> Function(Map<String, dynamic>) send) async {
    if (_flushing) return 0;
    _flushing = true;
    try {
      final all = await pending();
      var sent = 0;
      while (all.isNotEmpty) {
        try {
          await send(all.first);
        } catch (e) {
          if (isNetworkError(e)) break;
        }
        all.removeAt(0);
        sent++;
      }
      await _store.put(_key, all);
      onCount?.call(all.length);
      return sent;
    } finally {
      _flushing = false;
    }
  }
}
