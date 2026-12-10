import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Pictures from the private buckets (people, groups, communities, chat photos, request photos),
/// kept on the phone once seen so they still show without a network, as in WhatsApp. A picture is
/// known by its bucket and path; signed links change, the kept file does not.
class PictureStore {
  PictureStore._();

  static final instance = PictureStore._();

  /// Links that point at a kept picture instead of the server (given while offline).
  static const scheme = 'dutylink-cache';

  /// In a browser, and when no folder can be had, pictures are kept for the session only.
  final _memory = <String, Uint8List>{};
  Directory? _folder;

  Future<Directory?> _dir() async {
    if (kIsWeb) return null;
    if (_folder != null) return _folder;
    try {
      final base = await getApplicationSupportDirectory();
      final d = Directory(p.join(base.path, 'pictures'));
      if (!d.existsSync()) d.createSync(recursive: true);
      return _folder = d;
    } catch (_) {
      return null;
    }
  }

  static String _key(String bucket, String path) =>
      sha256.convert(utf8.encode('$bucket/$path')).toString().substring(0, 40);

  /// The bucket and path of a signed storage link (`…/storage/v1/object/sign/BUCKET/PATH?token=…`).
  static (String, String)? partsOf(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    if (uri.scheme == scheme) {
      final path = uri.path.startsWith('/') ? uri.path.substring(1) : uri.path;
      return (uri.host, Uri.decodeComponent(path));
    }
    final i = uri.pathSegments.indexOf('sign');
    if (i < 0 || uri.pathSegments.length < i + 3) return null;
    return (
      uri.pathSegments[i + 1],
      uri.pathSegments.sublist(i + 2).map(Uri.decodeComponent).join('/'),
    );
  }

  Future<Uint8List?> read(String bucket, String path) async {
    final key = _key(bucket, path);
    final kept = _memory[key];
    if (kept != null) return kept;
    final d = await _dir();
    if (d == null) return null;
    final f = File(p.join(d.path, key));
    if (!f.existsSync()) return null;
    try {
      return _memory[key] = await f.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String bucket, String path, Uint8List bytes) async {
    final key = _key(bucket, path);
    _memory[key] = bytes;
    final d = await _dir();
    if (d == null) return;
    try {
      final f = File(p.join(d.path, key));
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename(f.path);
    } catch (_) {
      // A full disk only means the picture is not kept.
    }
  }

  /// A link to the kept picture, or null when it was never seen on this phone.
  Future<String?> offlineUrl(String bucket, String path) async =>
      await read(bucket, path) == null
      ? null
      : Uri(scheme: scheme, host: bucket, path: '/$path').toString();

  /// Drops a picture (it was replaced or removed).
  Future<void> forget(String bucket, String path) async {
    final key = _key(bucket, path);
    _memory.remove(key);
    final d = await _dir();
    if (d == null) return;
    final f = File(p.join(d.path, key));
    if (f.existsSync()) f.deleteSync();
  }

  /// Everything kept (on sign-out).
  Future<void> clear() async {
    _memory.clear();
    final d = await _dir();
    if (d == null) return;
    for (final f in d.listSync().whereType<File>()) {
      f.deleteSync();
    }
  }

  /// The picture behind [url]: downloaded (and kept) while online, the kept one otherwise.
  Future<Uint8List> bytesFor(String url) async {
    final parts = partsOf(url);
    if (url.startsWith('$scheme:')) {
      final kept = parts == null ? null : await read(parts.$1, parts.$2);
      if (kept == null) throw StateError('picture not kept on this phone');
      return kept;
    }
    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode != 200) {
        throw http.ClientException(
          'picture: ${res.statusCode}',
          Uri.parse(url),
        );
      }
      if (parts != null) await write(parts.$1, parts.$2, res.bodyBytes);
      return res.bodyBytes;
    } catch (_) {
      final kept = parts == null ? null : await read(parts.$1, parts.$2);
      if (kept != null) return kept;
      rethrow;
    }
  }
}

/// Like NetworkImage, but the picture is kept on the phone and shown from there when offline.
class StoredNetworkImage extends ImageProvider<StoredNetworkImage> {
  const StoredNetworkImage(this.url);

  final String url;

  @override
  Future<StoredNetworkImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<StoredNetworkImage>(this);

  @override
  ImageStreamCompleter loadImage(
    StoredNetworkImage key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: _load(decode),
    scale: 1.0,
    debugLabel: url,
  );

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final bytes = await PictureStore.instance.bytesFor(url);
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) =>
      other is StoredNetworkImage && other.url == url;

  @override
  int get hashCode => url.hashCode;
}
