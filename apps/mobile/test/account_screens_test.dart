import 'package:dutylink/features/auth/account_screens.dart';
import 'package:dutylink/features/auth/app_gate.dart';
import 'package:dutylink/features/auth/auth_repository.dart';
import 'package:dutylink/features/auth/otp_screen.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'otp_screen_test.dart' show FakeAuth;

/// The screen under test at '/', with the pages it moves to.
Future<ProviderContainer> _pump(
  WidgetTester tester,
  Widget screen,
  FakeAuth auth,
) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(auth)],
  );
  addTearDown(container.dispose);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => screen),
      GoRoute(
        path: '/otp',
        builder: (_, state) {
          final a = state.extra! as OtpArgs;
          return Text('code for ${a.sentTo} (${a.mode.name})');
        },
      ),
      GoRoute(path: '/login', builder: (_, _) => const Text('login page')),
      GoRoute(
        path: '/register',
        builder: (_, _) => const Text('register page'),
      ),
      GoRoute(path: '/phone', builder: (_, _) => const Text('code page')),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const Text('reset page'),
      ),
      GoRoute(path: '/chats', builder: (_, _) => const Text('chats page')),
    ],
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _type(WidgetTester t, String key, String text) async {
  final field = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(EditableText),
  );
  await t.enterText(
    field.evaluate().isEmpty ? find.byKey(Key(key)) : field,
    text,
  );
}

void main() {
  group('creating an account', () {
    testWidgets('names, number and a confirmed password are checked first', (
      tester,
    ) async {
      final auth = FakeAuth();
      await _pump(tester, const RegisterScreen(), auth);
      await tester.tap(find.byKey(const Key('register-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Write your full names.'), findsOneWidget);
      expect(find.text('At least 8 characters.'), findsOneWidget);
      await _type(tester, 'register-name', 'Richard Musonera');
      await _type(tester, 'register-phone', '0788 123 456');
      await _type(tester, 'register-email', 'not-an-email');
      await _type(tester, 'register-password', 'secret123');
      await _type(tester, 'register-confirm', 'secret124');
      await tester.tap(find.byKey(const Key('register-submit')));
      await tester.pumpAndSettle();
      expect(find.text('The two passwords are not the same.'), findsOneWidget);
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(auth.signUps, isEmpty);
    });

    testWidgets('a good form creates the account; the code goes to the email', (
      tester,
    ) async {
      final auth = FakeAuth();
      final c = await _pump(tester, const RegisterScreen(), auth);
      await _type(tester, 'register-name', '  Richard   Musonera ');
      await _type(tester, 'register-phone', '0788 123 456');
      await _type(tester, 'register-email', ' Richard@Example.rw ');
      await _type(tester, 'register-password', 'secret123');
      await _type(tester, 'register-confirm', 'secret123');
      await tester.tap(find.byKey(const Key('register-submit')));
      await tester.pumpAndSettle();
      expect(auth.signUps, [
        (
          'richard@example.rw',
          'secret123',
          '+250788123456',
          'Richard Musonera',
        ),
      ]);
      expect(c.read(pendingFullNameProvider), 'Richard Musonera');
      expect(find.text('code for richard@example.rw (signup)'), findsOneWidget);
    });

    testWidgets('an email that already has an account is sent to log in', (
      tester,
    ) async {
      final auth = FakeAuth()
        ..signUpFailure = const AuthFailure(AuthFailureKind.alreadyRegistered);
      await _pump(tester, const RegisterScreen(), auth);
      await _type(tester, 'register-name', 'Richard Musonera');
      await _type(tester, 'register-phone', '0788123456');
      await _type(tester, 'register-email', 'richard@example.rw');
      await _type(tester, 'register-password', 'secret123');
      await _type(tester, 'register-confirm', 'secret123');
      await tester.tap(find.byKey(const Key('register-submit')));
      await tester.pumpAndSettle();
      expect(
        find.text('This email already has an account. Log in instead.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('register-to-login')));
      await tester.pumpAndSettle();
      expect(find.text('login page'), findsOneWidget);
    });
  });

  group('logging in', () {
    testWidgets('a wrong password says so; the right one logs in', (
      tester,
    ) async {
      final auth = FakeAuth()
        ..loginFailure = const AuthFailure(AuthFailureKind.invalidLogin);
      await _pump(tester, const LoginScreen(), auth);
      await _type(tester, 'login-phone', '0788123456');
      await _type(tester, 'login-password', 'wrong-one');
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pumpAndSettle();
      expect(
        find.text('The phone number or the password is wrong.'),
        findsOneWidget,
      );
      auth.loginFailure = null;
      await _type(tester, 'login-password', 'secret123');
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pumpAndSettle();
      expect(auth.passwordLogins.last, ('+250788123456', 'secret123'));
    });

    testWidgets('the email can be used instead of the number', (tester) async {
      final auth = FakeAuth();
      await _pump(tester, const LoginScreen(), auth);
      await tester.tap(find.byKey(const Key('login-switch')));
      await tester.pumpAndSettle();
      await _type(tester, 'login-email', 'Ann@Example.rw');
      await _type(tester, 'login-password', 'secret123');
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pumpAndSettle();
      expect(auth.emailLogins, [('ann@example.rw', 'secret123')]);
      expect(auth.passwordLogins, isEmpty);
    });

    testWidgets('an email never confirmed gets a new code', (tester) async {
      final auth = FakeAuth()
        ..loginFailure = const AuthFailure(AuthFailureKind.emailNotConfirmed);
      await _pump(tester, const LoginScreen(), auth);
      await tester.tap(find.byKey(const Key('login-switch')));
      await tester.pumpAndSettle();
      await _type(tester, 'login-email', 'ann@example.rw');
      await _type(tester, 'login-password', 'secret123');
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pumpAndSettle();
      expect(auth.resends, ['ann@example.rw']);
      expect(find.text('code for ann@example.rw (signup)'), findsOneWidget);
    });

    testWidgets('a forgotten password is one tap away', (tester) async {
      await _pump(tester, const LoginScreen(), FakeAuth());
      await tester.tap(find.byKey(const Key('login-forgot')));
      await tester.pumpAndSettle();
      expect(find.text('reset page'), findsOneWidget);
    });
  });

  testWidgets('a forgotten password sends a code to the email', (tester) async {
    final auth = FakeAuth();
    await _pump(tester, const ForgotPasswordScreen(), auth);
    await _type(tester, 'forgot-email', 'nope');
    await tester.tap(find.byKey(const Key('forgot-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    await _type(tester, 'forgot-email', 'ann@example.rw');
    await tester.tap(find.byKey(const Key('forgot-submit')));
    await tester.pumpAndSettle();
    expect(auth.resetCodesSent, ['ann@example.rw']);
    expect(find.text('code for ann@example.rw (reset)'), findsOneWidget);
  });

  group('attaching the phone number', () {
    testWidgets('the number typed at sign-up is sent at once', (tester) async {
      final auth = FakeAuth()..signUpPhone = '+250788123456';
      await _pump(tester, const AddPhoneScreen(), auth);
      expect(auth.claims, ['+250788123456']);
      final field = tester.widget<TextField>(
        find.byKey(const Key('add-phone-number')),
      );
      expect(field.controller!.text, '788123456');
    });

    testWidgets('a number taken by another account says so; another works', (
      tester,
    ) async {
      final auth = FakeAuth()
        ..signUpPhone = '+250788123456'
        ..claimFailure = const AuthFailure(AuthFailureKind.phoneTaken);
      await _pump(tester, const AddPhoneScreen(), auth);
      expect(
        find.text(
          'This number already has an account. Log in with it, or write another number.',
        ),
        findsOneWidget,
      );
      auth.claimFailure = null;
      await _type(tester, 'add-phone-number', '0722 000 111');
      await tester.tap(find.byKey(const Key('add-phone-save')));
      await tester.pumpAndSettle();
      expect(auth.claims, ['+250788123456', '+250722000111']);
    });
  });

  testWidgets('a new password must be long enough and typed twice', (
    tester,
  ) async {
    final auth = FakeAuth();
    await _pump(tester, const SetPasswordScreen(), auth);
    await _type(tester, 'new-password', 'short');
    await tester.tap(find.byKey(const Key('set-password-save')));
    await tester.pumpAndSettle();
    expect(find.text('At least 8 characters.'), findsOneWidget);
    await _type(tester, 'new-password', 'longer-pass');
    await _type(tester, 'new-password-confirm', 'longer-pass');
    await tester.tap(find.byKey(const Key('set-password-save')));
    await tester.pumpAndSettle();
    expect(auth.passwordsSet, ['longer-pass']);
    expect(find.text('chats page'), findsOneWidget);
  });

  test('the new pages are open before signing in; set-password after', () {
    for (final page in ['/register', '/login', '/forgot-password']) {
      expect(redirectFor(AppGate.signedOut, page), isNull, reason: page);
    }
    expect(redirectFor(AppGate.ready, '/set-password'), isNull);
    expect(redirectFor(AppGate.ready, '/login'), '/chats');
  });
}
