import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/env.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'theme.dart';

const _delegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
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
      localizationsDelegates: _delegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
