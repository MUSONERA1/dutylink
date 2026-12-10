import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

// ---------------------------------------------------------------------------------------------------
// App lock and chat lock, as in WhatsApp: the phone's own fingerprint, face or screen lock opens
// DutyLink (when app lock is on) and the locked chats. Nothing of it leaves the phone.
// ---------------------------------------------------------------------------------------------------

/// How long DutyLink may stay in the background before it asks again (seconds).
/// Immediately, 1, 5, 15 or 30 minutes, 1 hour: when it is left that long, or not touched that long.
const lockAfterChoices = [0, 60, 300, 900, 1800, 3600];

/// What the person chose on this phone.
class LockSettings {
  const LockSettings({
    this.appLock = false,
    this.lockAfter = 60,
    this.lockedChats = const {},
    this.loaded = false,
  });

  final bool appLock;
  final int lockAfter;
  final Set<String> lockedChats;

  /// False until read from the phone (nothing is locked before that).
  final bool loaded;

  LockSettings copyWith({
    bool? appLock,
    int? lockAfter,
    Set<String>? lockedChats,
  }) => LockSettings(
    appLock: appLock ?? this.appLock,
    lockAfter: lockAfter ?? this.lockAfter,
    lockedChats: lockedChats ?? this.lockedChats,
    loaded: true,
  );

  Map<String, dynamic> toJson() => {
    'appLock': appLock,
    'lockAfter': lockAfter,
    'lockedChats': lockedChats.toList()..sort(),
  };

  factory LockSettings.fromJson(Map<String, dynamic> j) => LockSettings(
    appLock: (j['appLock'] as bool?) ?? false,
    lockAfter: (j['lockAfter'] as num?)?.toInt() ?? 60,
    lockedChats: {
      for (final c in (j['lockedChats'] as List?) ?? const []) c as String,
    },
    loaded: true,
  );
}

/// Where the settings are kept: the phone's secure storage.
abstract class LockStore {
  Future<String?> read();
  Future<void> write(String value);
}

class SecureLockStore implements LockStore {
  const SecureLockStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;
  static const _key = 'security.lock';

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String value) => _storage.write(key: _key, value: value);
}

final lockStoreProvider = Provider<LockStore>((ref) => const SecureLockStore());

class LockSettingsNotifier extends StateNotifier<LockSettings> {
  LockSettingsNotifier(this._store) : super(const LockSettings()) {
    _load();
  }

  final LockStore _store;

  Future<void> _load() async {
    try {
      final raw = await _store.read();
      state = raw == null
          ? const LockSettings(loaded: true)
          : LockSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      state = const LockSettings(loaded: true);
    }
  }

  Future<void> _save(LockSettings next) async {
    state = next;
    await _store.write(jsonEncode(next.toJson()));
  }

  Future<void> setAppLock(bool on) => _save(state.copyWith(appLock: on));

  Future<void> setLockAfter(int seconds) =>
      _save(state.copyWith(lockAfter: seconds));

  Future<void> setChatLocked(String conversationId, bool locked) => _save(
    state.copyWith(
      lockedChats: {
        ...state.lockedChats.where((c) => c != conversationId),
        if (locked) conversationId,
      },
    ),
  );
}

final lockSettingsProvider =
    StateNotifierProvider<LockSettingsNotifier, LockSettings>(
      (ref) => LockSettingsNotifier(ref.watch(lockStoreProvider)),
    );

/// The phone's own way of proving it is its owner: fingerprint, face, or the screen lock code.
abstract class DeviceAuth {
  /// Whether the phone has a screen lock or biometrics set up.
  Future<bool> available();

  /// Asks for it; true when the person passed.
  Future<bool> authenticate(String reason);
}

class LocalDeviceAuth implements DeviceAuth {
  final _auth = LocalAuthentication();

  @override
  Future<bool> available() async {
    try {
      return await _auth.isDeviceSupported();
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
    } on PlatformException {
      return false;
    } on LocalAuthException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

final deviceAuthProvider = Provider<DeviceAuth>((ref) => LocalDeviceAuth());

/// The locked chats were opened with the fingerprint in this visit; they lock again when DutyLink
/// goes to the background.
final lockedChatsOpenProvider = StateProvider<bool>((ref) => false);
