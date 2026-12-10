import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/locale.dart';
import '../../core/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_repository.dart';
import '../health/api_status.dart';
import '../profile/avatar_view.dart';
import '../profile/profile.dart';
import 'push_providers.dart';
import '../security/privacy_settings.dart';
import 'appearance_settings.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(l10n.settingsDeleteTitle),
        content: Text(l10n.settingsDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: Text(l10n.settingsDeleteConfirm),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(supabaseClientProvider).rpc('delete_my_account');
      await ref.read(authRepositoryProvider).signOut();
    } on PostgrestException {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.settingsDeleteFailed)),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.settingsDeleteFailed)),
      );
    }
  }

  Future<void> _pickLanguage(BuildContext context, WidgetRef ref) async {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(profileProvider).valueOrNull;
    final push = ref.watch(pushServiceProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabSettings)),
      body: ListView(
        children: [
          if (profile != null)
            ListTile(
              leading: AvatarView(
                name: profile.displayName,
                photoPath: profile.photoPath,
                radius: 28,
              ),
              title: Text(profile.displayName),
              subtitle: Text(profile.phoneE164),
              onTap: () => context.push('/edit-profile'),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(l10n.settingsEditProfile),
            onTap: () => context.push('/edit-profile'),
          ),
          ListTile(
            leading: const Icon(Icons.contacts_outlined),
            title: Text(l10n.settingsContacts),
            onTap: () => context.push('/contacts'),
          ),
          ListTile(
            leading: const Icon(Icons.block),
            title: Text(l10n.settingsBlocked),
            onTap: () => context.push('/blocked'),
          ),
          const PrivacySettings(),
          const AppearanceSettings(),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(l10n.settingsLanguage),
            trailing: Text(l10n.settingsLanguageValue),
            onTap: () => _pickLanguage(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.alarm),
            title: Text(l10n.remindersTitle),
            onTap: () => context.push('/reminders'),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: Text(l10n.settingsPush),
            subtitle: push.isRealProvider ? null : Text(l10n.settingsPushDev),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(l10n.settingsSignOut),
            onTap: () => ref.read(authRepositoryProvider).signOut(),
          ),
          ListTile(
            leading: Icon(
              Icons.delete_forever,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(
              l10n.settingsDelete,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            onTap: () => _deleteAccount(context, ref),
          ),
          // A check for the people who build the app; a normal user does not need it.
          if (kDebugMode)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Align(alignment: Alignment.centerLeft, child: ApiStatus()),
            ),
        ],
      ),
    );
  }
}
