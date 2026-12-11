import 'package:dutylink/features/auth/auth_repository.dart';
import 'package:dutylink/features/auth/otp_screen.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuth implements AuthRepository {
  final verifyCalls = <(String, String)>[];
  final requestCalls = <String>[];
  AuthFailure? verifyFailure;

  @override
  Session? get currentSession => null;

  @override
  Stream<Session?> get sessionChanges => const Stream.empty();

  @override
  Future<void> requestOtp(String e164) async => requestCalls.add(e164);

  @override
  Future<void> verifyOtp(String e164, String code) async {
    verifyCalls.add((e164, code));
    if (verifyFailure != null) throw verifyFailure!;
  }

  /// (email, password, phone, full names)
  final signUps = <(String, String, String, String)>[];
  final passwordLogins = <(String, String)>[];
  final emailLogins = <(String, String)>[];
  final passwordsSet = <String>[];
  final resends = <String>[];
  final emailCodes = <(String, String, bool)>[];
  final resetCodesSent = <String>[];
  final claims = <String>[];
  AuthFailure? signUpFailure;
  AuthFailure? loginFailure;
  AuthFailure? claimFailure;
  @override
  String? signUpPhone;

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String phone,
    required String fullName,
  }) async {
    signUps.add((email, password, phone, fullName));
    if (signUpFailure != null) throw signUpFailure!;
  }

  @override
  Future<void> resendSignUpCode(String email) async => resends.add(email);

  @override
  Future<void> verifyEmailCode(
    String email,
    String code, {
    bool reset = false,
  }) async {
    emailCodes.add((email, code, reset));
    if (verifyFailure != null) throw verifyFailure!;
  }

  @override
  Future<void> sendPasswordResetCode(String email) async =>
      resetCodesSent.add(email);

  @override
  Future<void> claimPhone(String e164) async {
    claims.add(e164);
    if (claimFailure != null) throw claimFailure!;
  }

  @override
  Future<void> signInWithPassword(String e164, String password) async {
    passwordLogins.add((e164, password));
    if (loginFailure != null) throw loginFailure!;
  }

  @override
  Future<void> signInWithEmail(String email, String password) async {
    emailLogins.add((email, password));
    if (loginFailure != null) throw loginFailure!;
  }

  @override
  Future<void> setPassword(String password) async => passwordsSet.add(password);

  @override
  Future<void> devSignIn(String email, String password) async {}

  @override
  Future<void> signOut() async {}
}

Widget _host(
  FakeAuth auth, [
  OtpScreen screen = const OtpScreen(sentTo: '+250788000001'),
]) => ProviderScope(
  overrides: [authRepositoryProvider.overrideWithValue(auth)],
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: screen,
  ),
);

void main() {
  testWidgets('shows the number and counts down before resending', (
    tester,
  ) async {
    await tester.pumpWidget(_host(FakeAuth()));
    expect(
      find.text('We sent a 6-digit code to +250788000001'),
      findsOneWidget,
    );
    expect(find.text('Resend code in 60s'), findsOneWidget);

    await tester.pump(const Duration(seconds: 10));
    expect(find.text('Resend code in 50s'), findsOneWidget);

    await tester.pump(const Duration(seconds: 51));
    expect(find.text('Resend code'), findsOneWidget);
  });

  testWidgets('verifies automatically once six digits are entered', (
    tester,
  ) async {
    final auth = FakeAuth();
    await tester.pumpWidget(_host(auth));
    await tester.enterText(find.byType(EditableText), '123456');
    await tester.pump();
    expect(auth.verifyCalls, [('+250788000001', '123456')]);
  });

  testWidgets('does not verify with fewer than six digits', (tester) async {
    final auth = FakeAuth();
    await tester.pumpWidget(_host(auth));
    await tester.enterText(find.byType(EditableText), '123');
    await tester.pump();
    await tester.tap(find.text('Verify'));
    await tester.pump();
    expect(auth.verifyCalls, isEmpty);
  });

  testWidgets('shows an error and clears the boxes after a wrong code', (
    tester,
  ) async {
    final auth = FakeAuth()
      ..verifyFailure = const AuthFailure(AuthFailureKind.wrongCode);
    await tester.pumpWidget(_host(auth));
    await tester.enterText(find.byType(EditableText), '000000');
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Wrong or expired code. Please try again.'),
      findsOneWidget,
    );
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      isEmpty,
    );
  });

  testWidgets('resending asks for a new code and restarts the countdown', (
    tester,
  ) async {
    final auth = FakeAuth();
    await tester.pumpWidget(_host(auth));
    await tester.pump(const Duration(seconds: 61));
    await tester.tap(find.text('Resend code'));
    await tester.pump();
    expect(auth.requestCalls, ['+250788000001']);
    expect(find.text('Resend code in 60s'), findsOneWidget);
  });

  group('codes sent by email', () {
    const signup = OtpScreen(sentTo: 'ann@example.rw', mode: OtpMode.signup);
    const reset = OtpScreen(sentTo: 'ann@example.rw', mode: OtpMode.reset);

    testWidgets('names the email and checks the code as a new account', (
      tester,
    ) async {
      final auth = FakeAuth();
      await tester.pumpWidget(_host(auth, signup));
      expect(
        find.text(
          'We sent a 6-digit code to ann@example.rw. If it is not in your inbox, look in Spam.',
        ),
        findsOneWidget,
      );
      expect(find.text('Change the email'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), '424242');
      await tester.pump();
      expect(auth.emailCodes, [('ann@example.rw', '424242', false)]);
      expect(auth.verifyCalls, isEmpty);
    });

    testWidgets('resending: a sign-up code or a password-reset code', (
      tester,
    ) async {
      final auth = FakeAuth();
      await tester.pumpWidget(_host(auth, signup));
      await tester.pump(const Duration(seconds: 61));
      await tester.tap(find.text('Resend code'));
      await tester.pump();
      expect(auth.resends, ['ann@example.rw']);

      await tester.pumpWidget(_host(auth, reset));
      await tester.pump(const Duration(seconds: 61));
      await tester.tap(find.text('Resend code'));
      await tester.pump();
      expect(auth.resetCodesSent, ['ann@example.rw']);
      expect(auth.requestCalls, isEmpty);
    });
  });
}
