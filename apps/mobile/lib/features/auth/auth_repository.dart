import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/offline.dart';
import '../../core/supabase_providers.dart';
import '../../core/pictures.dart';

enum AuthFailureKind {
  wrongCode,
  invalidLogin,
  alreadyRegistered,
  weakPassword,
  tooManyRequests,
  notEnabled,
  network,
  other,
}

class AuthFailure implements Exception {
  const AuthFailure(this.kind);
  final AuthFailureKind kind;

  @override
  String toString() => 'AuthFailure($kind)';
}

/// Turns Supabase auth errors into something the UI can translate.
AuthFailure mapAuthError(Object error) {
  if (error is AuthRetryableFetchException) {
    return const AuthFailure(AuthFailureKind.network);
  }
  if (error is AuthException) {
    switch (error.code) {
      case 'over_sms_send_rate_limit':
      case 'over_request_rate_limit':
        return const AuthFailure(AuthFailureKind.tooManyRequests);
      case 'otp_expired':
        return const AuthFailure(AuthFailureKind.wrongCode);
      case 'invalid_credentials':
        return const AuthFailure(AuthFailureKind.invalidLogin);
      case 'user_already_exists':
      case 'phone_exists':
        return const AuthFailure(AuthFailureKind.alreadyRegistered);
      case 'weak_password':
        return const AuthFailure(AuthFailureKind.weakPassword);
      case 'phone_provider_disabled':
      case 'sms_send_failed':
      case 'provider_disabled':
        return const AuthFailure(AuthFailureKind.notEnabled);
    }
    final m = error.message.toLowerCase();
    if (m.contains('expired') || m.contains('invalid')) {
      return const AuthFailure(AuthFailureKind.wrongCode);
    }
    if (m.contains('rate limit') || m.contains('seconds')) {
      return const AuthFailure(AuthFailureKind.tooManyRequests);
    }
    if (m.contains('provider')) {
      return const AuthFailure(AuthFailureKind.notEnabled);
    }
  }
  return const AuthFailure(AuthFailureKind.other);
}

abstract class AuthRepository {
  Session? get currentSession;
  Stream<Session?> get sessionChanges;

  /// Sends a 6-digit SMS code to [e164].
  Future<void> requestOtp(String e164);

  /// Verifies the code; on success a session starts and [sessionChanges] emits.
  Future<void> verifyOtp(String e164, String code);

  /// Creates an account with a phone number and a password; a code is sent to confirm the number,
  /// which [verifyOtp] then checks (the account opens only after that).
  Future<void> signUp(String e164, String password);

  /// Sends the sign-up code again.
  Future<void> resendSignUpCode(String e164);

  /// Opens an account with its phone number and password.
  Future<void> signInWithPassword(String e164, String password);

  /// Sets (or changes) the password of the signed-in person.
  Future<void> setPassword(String password);

  /// Debug builds only: sign in an email test user with a password.
  Future<void> devSignIn(String email, String password);

  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client, [this._onSignedOut]);

  final SupabaseClient _client;

  /// Wipes what was saved on the phone about the person.
  final Future<void> Function()? _onSignedOut;

  GoTrueClient get _auth => _client.auth;

  @override
  Session? get currentSession => _auth.currentSession;

  @override
  Stream<Session?> get sessionChanges =>
      _auth.onAuthStateChange.map((state) => state.session);

  @override
  Future<void> requestOtp(String e164) async {
    try {
      await _auth.signInWithOtp(phone: e164);
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<void> verifyOtp(String e164, String code) async {
    try {
      await _auth.verifyOTP(phone: e164, token: code, type: OtpType.sms);
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<void> signUp(String e164, String password) async {
    final AuthResponse res;
    try {
      res = await _auth.signUp(phone: e164, password: password);
    } catch (e) {
      throw mapAuthError(e);
    }
    // A number that already has a confirmed account comes back without identities.
    if (res.user != null && (res.user!.identities?.isEmpty ?? false)) {
      throw const AuthFailure(AuthFailureKind.alreadyRegistered);
    }
  }

  @override
  Future<void> resendSignUpCode(String e164) async {
    try {
      await _auth.resend(type: OtpType.sms, phone: e164);
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<void> signInWithPassword(String e164, String password) async {
    try {
      await _auth.signInWithPassword(phone: e164, password: password);
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<void> setPassword(String password) async {
    try {
      await _auth.updateUser(UserAttributes(password: password));
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<void> devSignIn(String email, String password) async {
    try {
      await _auth.signInWithPassword(email: email, password: password);
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut(scope: SignOutScope.local);
    await _onSignedOut?.call();
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(ref.watch(supabaseClientProvider), () async {
    await ref.read(offlineStoreProvider).clear();
    await PictureStore.instance.clear();
  }),
);

/// The current session; emits the stored one first, then every change.
final sessionProvider = StreamProvider<Session?>((ref) async* {
  final repo = ref.watch(authRepositoryProvider);
  yield repo.currentSession;
  yield* repo.sessionChanges;
});

/// The full names typed when creating an account, kept until the profile is saved after the code.
final pendingFullNameProvider = StateProvider<String?>((ref) => null);

/// The shortest password accepted.
const minPasswordLength = 8;
