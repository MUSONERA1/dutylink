import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/env.dart';
import '../core/locale.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'theme.dart';

final _delegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  ...flutterDelegates,
];

class DutyLinkApp extends ConsumerWidget {
  const DutyLinkApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // One light theme: pure white canvas, navy headers and action blocks.
    if (!Env.isConfigured) {
      return MaterialApp(
        theme: buildTheme(),
        localizationsDelegates: _delegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const NotConfiguredScreen(),
      );
    }
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: buildTheme(),
      themeMode: ThemeMode.light,
      locale: ref.watch(localeProvider),
      localizationsDelegates: _delegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
