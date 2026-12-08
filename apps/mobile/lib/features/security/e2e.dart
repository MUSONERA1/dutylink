import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/supabase_providers.dart';

// ---------------------------------------------------------------------------------------------------
// End-to-end encryption of chats, as in WhatsApp.
//
// Each phone has its own X25519 key pair; the private key never leaves the phone (secure storage), the
// public key is published on the profile. A message is locked with a fresh 256-bit key (AES-256-GCM, the
// chat's id as associated data). That key is locked for each person of the chat with a key derived from the
// sender's private key and the person's public key (X25519, then HKDF-SHA256 with the chat's id as salt).
// The envelope "e2e1.<base64url JSON>" carries the sender's public key, the nonce, the locked text and one
// locked key per person; the server stores it and cannot read it.
// ---------------------------------------------------------------------------------------------------

const envelopePrefix = 'e2e1.';

bool isEnvelope(String? body) =>
    body != null && body.startsWith(envelopePrefix);

/// Where this phone keeps its private key (the 32-byte seed).
abstract class E2eKeyStore {
  Future<String?> read(String userId);
  Future<void> write(String userId, String seed);
}

class SecureE2eKeyStore implements E2eKeyStore {
  const SecureE2eKeyStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String userId) => _storage.read(key: 'e2e.seed.$userId');

  @override
  Future<void> write(String userId, String seed) =>
      _storage.write(key: 'e2e.seed.$userId', value: seed);
}

class E2eCrypto {
  E2eCrypto(this._store, {Random? random})
    : _random = random ?? Random.secure();

  final E2eKeyStore _store;
  final Random _random;
  final _x25519 = X25519();
  final _aes = AesGcm.with256bits();
  final _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
  final _pairs = <String, SimpleKeyPair>{};

  List<int> _bytes(int n) => List<int>.generate(n, (_) => _random.nextInt(256));

  /// This person's key pair on this phone, made the first time.
  Future<SimpleKeyPair> keyPair(String userId) async {
    final known = _pairs[userId];
    if (known != null) return known;
    var seed = await _store.read(userId);
    if (seed == null) {
      seed = base64.encode(_bytes(32));
      await _store.write(userId, seed);
    }
    final pair = await _x25519.newKeyPairFromSeed(base64.decode(seed));
    return _pairs[userId] = pair;
  }

  /// The public key to publish (base64 of 32 bytes).
  Future<String> publicKey(String userId) async =>
      base64.encode((await (await keyPair(userId)).extractPublicKey()).bytes);

  Future<SecretKey> _wrapKey(
    SimpleKeyPair mine,
    String theirs,
    String conversationId,
  ) async {
    final shared = await _x25519.sharedSecretKey(
      keyPair: mine,
      remotePublicKey: SimplePublicKey(
        base64.decode(theirs),
        type: KeyPairType.x25519,
      ),
    );
    return _hkdf.deriveKey(
      secretKey: shared,
      nonce: utf8.encode(conversationId),
      info: utf8.encode('dutylink-e2e-wrap-v1'),
    );
  }

  /// Locks [text] for the people of [conversationId] ([recipients]: user id → public key, the sender
  /// included so the sender's other screens can read it too).
  Future<String> seal({
    required String senderId,
    required String conversationId,
    required String text,
    required Map<String, String> recipients,
  }) async {
    final mine = await keyPair(senderId);
    final messageKey = SecretKey(_bytes(32));
    final nonce = _bytes(12);
    final box = await _aes.encrypt(
      utf8.encode(text),
      secretKey: messageKey,
      nonce: nonce,
      aad: utf8.encode(conversationId),
    );
    final keyBytes = await messageKey.extractBytes();
    final locked = <String, String>{};
    for (final e in recipients.entries) {
      final wrapNonce = _bytes(12);
      final wrapped = await _aes.encrypt(
        keyBytes,
        secretKey: await _wrapKey(mine, e.value, conversationId),
        nonce: wrapNonce,
      );
      locked[e.key] = base64.encode([
        ...wrapNonce,
        ...wrapped.cipherText,
        ...wrapped.mac.bytes,
      ]);
    }
    final envelope = {
      's': base64.encode((await mine.extractPublicKey()).bytes),
      'n': base64.encode(nonce),
      'c': base64.encode([...box.cipherText, ...box.mac.bytes]),
      'k': locked,
    };
    return envelopePrefix + base64Url.encode(utf8.encode(jsonEncode(envelope)));
  }

  /// The text of an envelope for [userId] on this phone; null when it was not locked for this phone's
  /// key (a new phone), or was changed on the way.
  Future<String?> open({
    required String userId,
    required String conversationId,
    required String envelope,
  }) async {
    if (!isEnvelope(envelope)) return envelope;
    try {
      final j =
          jsonDecode(
                utf8.decode(
                  base64Url.decode(envelope.substring(envelopePrefix.length)),
                ),
              )
              as Map<String, dynamic>;
      final mineLocked = (j['k'] as Map<String, dynamic>)[userId] as String?;
      if (mineLocked == null) return null;
      final w = base64.decode(mineLocked);
      final keyBytes = await _aes.decrypt(
        SecretBox(
          w.sublist(12, w.length - 16),
          nonce: w.sublist(0, 12),
          mac: Mac(w.sublist(w.length - 16)),
        ),
        secretKey: await _wrapKey(
          await keyPair(userId),
          j['s'] as String,
          conversationId,
        ),
      );
      final c = base64.decode(j['c'] as String);
      final text = await _aes.decrypt(
        SecretBox(
          c.sublist(0, c.length - 16),
          nonce: base64.decode(j['n'] as String),
          mac: Mac(c.sublist(c.length - 16)),
        ),
        secretKey: SecretKey(keyBytes),
        aad: utf8.encode(conversationId),
      );
      return utf8.decode(text);
    } catch (_) {
      return null;
    }
  }
}

final e2eCryptoProvider = Provider<E2eCrypto>(
  (ref) => E2eCrypto(const SecureE2eKeyStore()),
);

/// What the server knows for encryption: published public keys.
abstract class E2eServer {
  Future<void> publishKey(String publicKey);

  /// The people of a direct or group chat and their keys (null: none yet); empty for other chats.
  Future<Map<String, String?>> conversationKeys(String conversationId);
}

class SupabaseE2eServer implements E2eServer {
  SupabaseE2eServer(this._ref);

  final Ref _ref;

  @override
  Future<void> publishKey(String publicKey) async {
    await _ref
        .read(supabaseClientProvider)
        .rpc('set_my_e2e_key', params: {'p_key': publicKey});
  }

  @override
  Future<Map<String, String?>> conversationKeys(String conversationId) async {
    final rows =
        await _ref
                .read(supabaseClientProvider)
                .rpc(
                  'conversation_keys',
                  params: {'p_conversation': conversationId},
                )
            as List;
    return {
      for (final r in rows.cast<Map<String, dynamic>>())
        r['user_id'] as String: r['e2e_key'] as String?,
    };
  }
}

final e2eServerProvider = Provider<E2eServer>((ref) => SupabaseE2eServer(ref));
