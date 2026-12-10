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

  final signUps = <(String, String)>[];
  final passwordLogins = <(String, String)>[];
  final passwordsSet = <String>[];
  final resends = <String>[];
  AuthFailure? signUpFailure;
  AuthFailure? loginFailure;

  @override
  Future<void> signUp(String e164, String password) async {
    signUps.add((e164, password));
    if (signUpFailure != null) throw signUpFailure!;
  }

  @override
  Future<void> resendSignUpCode(String e164) async => resends.add(e164);

  @override
  Future<void> signInWithPassword(String e164, String password) async {
    passwordLogins.add((e164, password));
    if (loginFailure != null) throw loginFailure!;
  }

  @override
  Future<void> setPassword(String password) async => passwordsSet.add(password);

  @override
  Future<void> devSignIn(String email, String password) async {}

  @override
  Future<void> signOut() async {}
}

Widget _host(FakeAuth auth) => ProviderScope(
  overrides: [authRepositoryProvider.overrideWithValue(auth)],
  child: const MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: OtpScreen(phone: '+250788000001'),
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
}
