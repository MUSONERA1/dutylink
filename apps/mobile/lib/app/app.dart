import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/env.dart';
import '../core/locale.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'theme.dart';
import '../features/security/app_lock_gate.dart';

final _delegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  ...flutterDelegates,
];

/// Lists always react to a pull, even when they are shorter than the screen, so
/// pull-to-refresh works everywhere like in other apps.
class _AlwaysScrollable extends MaterialScrollBehavior {
  const _AlwaysScrollable();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics());
}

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
      scrollBehavior: const _AlwaysScrollable(),
      locale: ref.watch(localeProvider),
      localizationsDelegates: _delegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) =>
          AppLockGate(child: child ?? const SizedBox.shrink()),
    );
  }
}
