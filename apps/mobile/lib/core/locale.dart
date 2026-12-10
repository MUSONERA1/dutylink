import 'package:flutter/cupertino.dart' show CupertinoLocalizations;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'offline.dart';
import 'rw_dates.dart';

/// The languages of the app. A missing translation falls back to English.
const appLocales = <Locale>[Locale('en'), Locale('fr'), Locale('rw')];

/// The language chosen in Settings; null follows the phone.
class LocaleController extends StateNotifier<Locale?> {
  LocaleController(this._store) : super(null) {
    _load();
  }

  static const _key = 'settings.locale';
  final OfflineStore _store;

  Future<void> _load() async {
    try {
      final v = await _store.get(_key);
      if (v is String && appLocales.any((l) => l.languageCode == v)) {
        state = Locale(v);
      }
    } catch (_) {
      // Not remembered: the phone language is used.
    }
  }

  Future<void> choose(Locale? locale) async {
    state = locale;
    try {
      await _store.put(_key, locale?.languageCode ?? '');
    } catch (_) {
      // The choice still applies until the app closes.
    }
  }
}

final localeProvider = StateNotifierProvider<LocaleController, Locale?>(
  (ref) => LocaleController(ref.watch(offlineStoreProvider)),
);

/// Flutter ships no Kinyarwanda for its own widgets (back button tooltips,
/// date pickers…). For those it uses English; the app's own texts stay Kinyarwanda.
class _FallbackDelegate<T> extends LocalizationsDelegate<T> {
  const _FallbackDelegate(this._inner, this._languages);

  final LocalizationsDelegate<T> _inner;
  final Set<String> _languages;

  @override
  bool isSupported(Locale locale) =>
      _languages.contains(locale.languageCode) || _inner.isSupported(locale);

  @override
  Future<T> load(Locale locale) {
    // The app's own dates (DateFormat) are in Kinyarwanda all the same.
    if (locale.languageCode == 'rw') addKinyarwandaDates();
    return _inner.load(
      _languages.contains(locale.languageCode) && !_inner.isSupported(locale)
          ? const Locale('en')
          : locale,
    );
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<T> old) => false;
}

/// Material, widgets and Cupertino texts with the English fallback for Kinyarwanda.
final List<LocalizationsDelegate<dynamic>> flutterDelegates = [
  _FallbackDelegate<MaterialLocalizations>(
    GlobalMaterialLocalizations.delegate,
    const {'rw'},
  ),
  _FallbackDelegate<WidgetsLocalizations>(
    GlobalWidgetsLocalizations.delegate,
    const {'rw'},
  ),
  _FallbackDelegate<CupertinoLocalizations>(
    GlobalCupertinoLocalizations.delegate,
    const {'rw'},
  ),
];
