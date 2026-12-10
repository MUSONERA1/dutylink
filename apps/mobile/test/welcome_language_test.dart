import 'package:dutylink/core/locale.dart';
import 'package:dutylink/core/offline.dart';
import 'package:dutylink/features/auth/welcome_screen.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the language is chosen on the welcome screen and kept', (
    t,
  ) async {
    t.view.physicalSize = const Size(400, 860);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final store = MemoryOfflineStore();
    await t.pumpWidget(
      ProviderScope(
        overrides: [offlineStoreProvider.overrideWithValue(store)],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            locale: ref.watch(localeProvider) ?? const Locale('en'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...flutterDelegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const WelcomeScreen(),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Welcome to DutyLink'), findsOneWidget);

    await t.tap(find.byKey(const Key('welcome-language')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('language-rw')));
    await t.pumpAndSettle();
    expect(find.text('Murakaza neza kuri DutyLink'), findsOneWidget);
    expect(find.text('Fungura konti'), findsOneWidget);
    expect(t.takeException(), isNull);
    expect(await store.get('settings.locale'), 'rw');

    await t.tap(find.byKey(const Key('welcome-language')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('language-fr')));
    await t.pumpAndSettle();
    expect(find.text('Bienvenue sur DutyLink'), findsOneWidget);
  });
}
