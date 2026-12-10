import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/locale.dart';
import '../../l10n/app_localizations.dart';

/// Phone language, English, French or Kinyarwanda; the choice is remembered.
Future<void> showLanguagePicker(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final current = ref.read(localeProvider);
  final options = <(String, Locale?)>[
    (l10n.languageSystem, null),
    (l10n.languageEnglish, const Locale('en')),
    (l10n.languageFrench, const Locale('fr')),
    (l10n.languageKinyarwanda, const Locale('rw')),
  ];
  await showDialog<void>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(l10n.languagePickTitle),
      children: [
        for (final (label, locale) in options)
          ListTile(
            key: Key('language-${locale?.languageCode ?? 'phone'}'),
            leading: Icon(
              current?.languageCode == locale?.languageCode
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
            ),
            title: Text(label),
            onTap: () {
              ref.read(localeProvider.notifier).choose(locale);
              Navigator.of(ctx).pop();
            },
          ),
      ],
    ),
  );
}
