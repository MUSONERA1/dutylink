import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../profile/profile.dart';
import 'auth_repository.dart';

/// Where the user is in the sign-in journey; decides which screens are allowed.
enum AppGate {
  loading,
  accountError,
  signedOut,

  /// Signed in by email, the phone number not attached yet.
  needsPhone,
  needsProfile,
  needsContacts,
  ready,
}

const _authRoutes = {
  '/welcome',
  '/phone',
  '/forgot-password',
  '/otp',
  '/register',
  '/login',
};
const _onboardingRoutes = {
  '/add-phone',
  '/profile-setup',
  '/contacts-permission',
};

/// Pure routing rule: the redirect for [location], or null to stay.
String? redirectFor(AppGate gate, String location) {
  switch (gate) {
    case AppGate.loading:
    case AppGate.accountError:
      return location == '/splash' ? null : '/splash';
    case AppGate.signedOut:
      return _authRoutes.contains(location) ? null : '/welcome';
    case AppGate.needsPhone:
      return location == '/add-phone' ? null : '/add-phone';
    case AppGate.needsProfile:
      return location == '/profile-setup' ? null : '/profile-setup';
    case AppGate.needsContacts:
      return location == '/contacts-permission' ? null : '/contacts-permission';
    case AppGate.ready:
      final leaving =
          _authRoutes.contains(location) ||
          _onboardingRoutes.contains(location) ||
          location == '/splash';
      return leaving ? '/chats' : null;
  }
}

/// Remembers (per user) that the contacts-permission step was shown.
class OnboardingStore {
  OnboardingStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  String _key(String uid) => 'onboarding.contacts_done.$uid';

  Future<bool> isContactsStepDone(String uid) async =>
      (await _storage.read(key: _key(uid))) == '1';

  Future<void> markContactsStepDone(String uid) =>
      _storage.write(key: _key(uid), value: '1');
}

final onboardingStoreProvider = Provider<OnboardingStore>(
  (ref) => OnboardingStore(),
);

final contactsStepDoneProvider = FutureProvider<bool>((ref) async {
  final session = ref.watch(sessionProvider).valueOrNull;
  if (session == null) return false;
  final done = await ref
      .watch(onboardingStoreProvider)
      .isContactsStepDone(session.user.id);
  debugPrint('[start] contacts step read: $done');
  return done;
});

final appGateProvider = Provider<AppGate>((ref) {
  final gate = _gate(ref);
  // One line per step in the phone's log, to see where a slow start waits.
  debugPrint('[start] gate: ${gate.name}');
  return gate;
});

AppGate _gate(Ref ref) {
  final session = ref.watch(sessionProvider);
  if (!session.hasValue) {
    return session.hasError ? AppGate.signedOut : AppGate.loading;
  }
  if (session.requireValue == null) return AppGate.signedOut;

  final profile = ref.watch(profileProvider);
  if (!profile.hasValue) {
    return profile.hasError ? AppGate.accountError : AppGate.loading;
  }
  final p = profile.requireValue;
  // An account made with an email has no profile until its phone number is attached.
  final phone = session.requireValue!.user.phone ?? '';
  if (p == null && phone.isEmpty) return AppGate.needsPhone;
  if (p == null || !p.isComplete) return AppGate.needsProfile;

  final step = ref.watch(contactsStepDoneProvider);
  if (!step.hasValue) return AppGate.loading;
  if (!step.requireValue) return AppGate.needsContacts;
  return AppGate.ready;
}
