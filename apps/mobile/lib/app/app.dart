import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../core/env.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';

const _brand = Color(0xFF1B4DB1);

ThemeData _theme(Brightness brightness) => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: _brand,
    brightness: brightness,
    secondary: const Color(0xFF2E7D32),
  ),
);

class DutyLinkApp extends StatefulWidget {
  const DutyLinkApp({super.key});

  @override
  State<DutyLinkApp> createState() => _DutyLinkAppState();
}

class _DutyLinkAppState extends State<DutyLinkApp> {
  late final GoRouter _router = buildRouter();

  static const _delegates = <LocalizationsDelegate<dynamic>>[
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  @override
  Widget build(BuildContext context) {
    if (!Env.isConfigured) {
      return MaterialApp(
        theme: _theme(Brightness.light),
        localizationsDelegates: _delegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const NotConfiguredScreen(),
      );
    }
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      localizationsDelegates: _delegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
    );
  }
}
