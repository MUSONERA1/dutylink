import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/appearance.dart';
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

class DutyLinkApp extends ConsumerStatefulWidget {
  const DutyLinkApp({super.key});

  @override
  ConsumerState<DutyLinkApp> createState() => _DutyLinkAppState();
}

class _DutyLinkAppState extends ConsumerState<DutyLinkApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The phone switched between light and dark: follow it when the look is "as the phone".
  @override
  void didChangePlatformBrightness() => setState(() {});

  @override
  Widget build(BuildContext context) {
    // The look: light or dark as chosen in Settings, or as the phone is set. Every colour of the app
    // comes from it, so the whole app is drawn again when it changes.
    final look = ref.watch(appearanceProvider).look;
    final dark = switch (look) {
      AppLook.dark => true,
      AppLook.light => false,
      AppLook.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark,
    };
    usePalette(dark ? Palette.dark : Palette.light);
    if (!Env.isConfigured) {
      return MaterialApp(
        theme: buildTheme(),
        localizationsDelegates: _delegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const NotConfiguredScreen(),
      );
    }
    return KeyedSubtree(
      key: ValueKey(dark),
      child: MaterialApp.router(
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
      ),
    );
  }
}
