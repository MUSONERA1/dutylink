import 'package:dutylink/features/auth/auth_repository.dart';
import 'package:dutylink/features/auth/dev_sign_in.dart';
import 'package:dutylink/features/auth/phone_screen.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuth implements AuthRepository {
  final signIns = <(String, String)>[];
  AuthFailure? failure;

  @override
  Session? get currentSession => null;

  @override
  Stream<Session?> get sessionChanges => const Stream.empty();

  @override
  Future<void> requestOtp(String e164) async {}

  @override
  Future<void> verifyOtp(String e164, String code) async {}

  @override
  Future<void> devSignIn(String email, String password) async {
    signIns.add((email, password));
    if (failure != null) throw failure!;
  }

  @override
  Future<void> signOut() async {}
}

Widget _host(FakeAuth auth, Widget home) => ProviderScope(
  overrides: [authRepositoryProvider.overrideWithValue(auth)],
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: SingleChildScrollView(child: home)),
  ),
);

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('Developer sign-in (debug builds only)'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('is offered on the phone screen in debug builds', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(FakeAuth())],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PhoneScreen(),
        ),
      ),
    );
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(find.text('Developer sign-in (debug builds only)'), findsOneWidget);
  });

  testWidgets('signs in with the email and password entered', (tester) async {
    final auth = FakeAuth();
    await tester.pumpWidget(_host(auth, const DeveloperSignIn()));
    await _open(tester);
    await tester.enterText(
      find.byType(TextField).at(0),
      '  alice@example.com ',
    );
    await tester.enterText(find.byType(TextField).at(1), 'secret-pw');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(auth.signIns, [('alice@example.com', 'secret-pw')]);
  });

  testWidgets('shows a clear message for a wrong email or password', (
    tester,
  ) async {
    final auth = FakeAuth()
      ..failure = const AuthFailure(AuthFailureKind.invalidLogin);
    await tester.pumpWidget(_host(auth, const DeveloperSignIn()));
    await _open(tester);
    await tester.enterText(find.byType(TextField).at(0), 'a@b.com');
    await tester.enterText(find.byType(TextField).at(1), 'wrong');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Wrong email or password.'), findsOneWidget);
  });

  testWidgets('does not call the server when a field is empty', (tester) async {
    final auth = FakeAuth();
    await tester.pumpWidget(_host(auth, const DeveloperSignIn()));
    await _open(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(auth.signIns, isEmpty);
    expect(find.text('Wrong email or password.'), findsOneWidget);
  });

  test('maps the invalid_credentials error code', () {
    expect(
      mapAuthError(
        AuthException('Invalid login credentials', code: 'invalid_credentials'),
      ).kind,
      AuthFailureKind.invalidLogin,
    );
  });
}
