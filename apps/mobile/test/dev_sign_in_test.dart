import 'package:dutylink/features/auth/dev_sign_in.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the developer sign-in panel lays out, collapsed and open', (
    t,
  ) async {
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [DeveloperSignIn()],
              ),
            ),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
    await t.tap(find.byIcon(Icons.developer_mode));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
