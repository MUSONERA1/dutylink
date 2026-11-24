import 'package:dutylink/features/auth/app_gate.dart';
import 'package:dutylink/features/auth/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('redirectFor', () {
    test('signed-out users can only see the sign-in screens', () {
      expect(redirectFor(AppGate.signedOut, '/chats'), '/welcome');
      expect(redirectFor(AppGate.signedOut, '/settings'), '/welcome');
      expect(redirectFor(AppGate.signedOut, '/welcome'), isNull);
      expect(redirectFor(AppGate.signedOut, '/phone'), isNull);
      expect(redirectFor(AppGate.signedOut, '/otp'), isNull);
    });

    test('a new user without a name is held at profile setup', () {
      expect(redirectFor(AppGate.needsProfile, '/chats'), '/profile-setup');
      expect(redirectFor(AppGate.needsProfile, '/otp'), '/profile-setup');
      expect(redirectFor(AppGate.needsProfile, '/profile-setup'), isNull);
    });

    test('the contacts step comes after the profile', () {
      expect(
        redirectFor(AppGate.needsContacts, '/chats'),
        '/contacts-permission',
      );
      expect(
        redirectFor(AppGate.needsContacts, '/contacts-permission'),
        isNull,
      );
    });

    test('signed-in users are taken out of the sign-in and setup screens', () {
      for (final route in [
        '/welcome',
        '/phone',
        '/otp',
        '/splash',
        '/profile-setup',
        '/contacts-permission',
      ]) {
        expect(redirectFor(AppGate.ready, route), '/chats', reason: route);
      }
      expect(redirectFor(AppGate.ready, '/settings'), isNull);
      expect(redirectFor(AppGate.ready, '/contacts'), isNull);
      expect(redirectFor(AppGate.ready, '/edit-profile'), isNull);
    });

    test('while loading or failed, only the splash screen is shown', () {
      expect(redirectFor(AppGate.loading, '/chats'), '/splash');
      expect(redirectFor(AppGate.accountError, '/chats'), '/splash');
      expect(redirectFor(AppGate.loading, '/splash'), isNull);
    });
  });

  group('mapAuthError', () {
    test('maps rate limits, wrong codes and a disabled provider', () {
      expect(
        mapAuthError(AuthException('x', code: 'over_sms_send_rate_limit')).kind,
        AuthFailureKind.tooManyRequests,
      );
      expect(
        mapAuthError(AuthException('Token has expired or is invalid')).kind,
        AuthFailureKind.wrongCode,
      );
      expect(
        mapAuthError(
          AuthException(
            'Unsupported phone provider',
            code: 'phone_provider_disabled',
          ),
        ).kind,
        AuthFailureKind.notEnabled,
      );
      expect(mapAuthError(StateError('boom')).kind, AuthFailureKind.other);
    });

    test('maps connection problems to a network failure', () {
      expect(
        mapAuthError(AuthRetryableFetchException(message: 'offline')).kind,
        AuthFailureKind.network,
      );
    });
  });
}
