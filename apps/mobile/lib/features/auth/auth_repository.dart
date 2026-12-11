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
  phoneTaken,
  emailNotConfirmed,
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
  if (error is AuthFailure) return error;
  if (error is AuthRetryableFetchException) {
    return const AuthFailure(AuthFailureKind.network);
  }
  if (error is PostgrestException) {
    if (error.code == '23505' || error.message.contains('phone_taken')) {
      return const AuthFailure(AuthFailureKind.phoneTaken);
    }
    if (error.message.contains('confirm the email')) {
      return const AuthFailure(AuthFailureKind.emailNotConfirmed);
    }
    return const AuthFailure(AuthFailureKind.other);
  }
  if (error is AuthException) {
    switch (error.code) {
      case 'over_sms_send_rate_limit':
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return const AuthFailure(AuthFailureKind.tooManyRequests);
      case 'otp_expired':
        return const AuthFailure(AuthFailureKind.wrongCode);
      case 'invalid_credentials':
        return const AuthFailure(AuthFailureKind.invalidLogin);
      case 'user_already_exists':
      case 'email_exists':
      case 'phone_exists':
        return const AuthFailure(AuthFailureKind.alreadyRegistered);
      case 'weak_password':
        return const AuthFailure(AuthFailureKind.weakPassword);
      case 'email_not_confirmed':
        return const AuthFailure(AuthFailureKind.emailNotConfirmed);
      case 'phone_provider_disabled':
      case 'sms_send_failed':
      case 'provider_disabled':
        return const AuthFailure(AuthFailureKind.notEnabled);
    }
    final m = error.message.toLowerCase();
    // The project cannot send the email (no SMTP set up).
    if (m.contains('sending') && m.contains('email')) {
      return const AuthFailure(AuthFailureKind.notEnabled);
    }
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

  /// Creates an account with an email and a password. A code is sent to the email (free, unlike a
  /// text message); [verifyEmailCode] checks it and the account opens. The phone number and the
  /// full names are kept with the account until [claimPhone] attaches the number.
  Future<void> signUp({
    required String email,
    required String password,
    required String phone,
    required String fullName,
  });

  /// Sends the sign-up code to the email again.
  Future<void> resendSignUpCode(String email);

  /// Checks a code sent to [email]: confirming a new account, or ([reset]) a forgotten password.
  Future<void> verifyEmailCode(String email, String code, {bool reset = false});

  /// Sends a code to [email] to choose a new password (nothing tells whether the email has an
  /// account).
  Future<void> sendPasswordResetCode(String email);

  /// Attaches the phone number to the signed-in account (after its email is confirmed): people
  /// find the person by it, and it logs in with the password.
  Future<void> claimPhone(String e164);

  /// The number typed when the account was created, until it is attached.
  String? get signUpPhone;

  /// Opens an account with its phone number and password.
  Future<void> signInWithPassword(String e164, String password);

  /// Opens an account with its email and password.
  Future<void> signInWithEmail(String email, String password);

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
  Future<void> signUp({
    required String email,
    required String password,
    required String phone,
    required String fullName,
  }) async {
    final AuthResponse res;
    try {
      res = await _auth.signUp(
        email: email,
        password: password,
        data: {'phone': phone, 'full_name': fullName},
      );
    } catch (e) {
      throw mapAuthError(e);
    }
    // An email that already has a confirmed account comes back without identities.
    if (res.user != null && (res.user!.identities?.isEmpty ?? false)) {
      throw const AuthFailure(AuthFailureKind.alreadyRegistered);
    }
  }

  @override
  Future<void> resendSignUpCode(String email) async {
    try {
      await _auth.resend(type: OtpType.signup, email: email);
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<void> verifyEmailCode(
    String email,
    String code, {
    bool reset = false,
  }) async {
    try {
      await _auth.verifyOTP(
        email: email,
        token: code,
        type: reset ? OtpType.recovery : OtpType.signup,
      );
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<void> sendPasswordResetCode(String email) async {
    try {
      await _auth.resetPasswordForEmail(email);
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<void> claimPhone(String e164) async {
    try {
      await _client.rpc<void>('claim_my_phone', params: {'p_phone': e164});
      // A new token carries the number; the session change moves the router on.
      await _auth.refreshSession();
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  String? get signUpPhone {
    final phone = _auth.currentUser?.userMetadata?['phone'];
    return phone is String && phone.isNotEmpty ? phone : null;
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
  Future<void> signInWithEmail(String email, String password) async {
    try {
      await _auth.signInWithPassword(email: email, password: password);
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

/// A plain check of an email address (the server checks it again).
bool looksLikeEmail(String s) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s.trim());
