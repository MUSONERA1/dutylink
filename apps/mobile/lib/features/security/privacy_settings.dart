import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import 'lock.dart';

/// Settings → Privacy and security: app lock (fingerprint, face or screen lock to open DutyLink),
/// when it locks again, and where locked chats are.
class PrivacySettings extends ConsumerWidget {
  const PrivacySettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(lockSettingsProvider);
    final text = Theme.of(context).textTheme;

    Future<void> setAppLock(bool on) async {
      final messenger = ScaffoldMessenger.of(context);
      final auth = ref.read(deviceAuthProvider);
      if (!await auth.available()) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.lockNeedsScreenLock)),
        );
        return;
      }
      // Proving it is the owner, so nobody else can switch it off (or on) with the phone in hand.
      if (!await auth.authenticate(l10n.settingsAppLock)) return;
      await ref.read(lockSettingsProvider.notifier).setAppLock(on);
    }

    String label(int s) => switch (s) {
      0 => l10n.lockAfterNow,
      60 => l10n.lockAfterMinute,
      _ => l10n.lockAfter30,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            l10n.settingsPrivacy,
            style: text.titleSmall?.copyWith(color: textMuted),
          ),
        ),
        SwitchListTile(
          key: const Key('app-lock'),
          secondary: const IconTile(Icons.fingerprint, tone: Tone.violet),
          title: Text(l10n.settingsAppLock),
          subtitle: Text(l10n.settingsAppLockHelp),
          value: settings.appLock,
          onChanged: settings.loaded ? setAppLock : null,
        ),
        if (settings.appLock)
          ListTile(
            key: const Key('lock-after'),
            leading: const IconTile(Icons.timer_outlined, tone: Tone.sky),
            title: Text(l10n.settingsLockAfter),
            subtitle: Text(label(settings.lockAfter)),
            onTap: () async {
              final picked = await showModalBottomSheet<int>(
                context: context,
                builder: (ctx) => SafeArea(
                  child: RadioGroup<int>(
                    groupValue: settings.lockAfter,
                    onChanged: (v) => Navigator.pop(ctx, v),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final s in lockAfterChoices)
                          RadioListTile<int>(
                            key: Key('lock-after-$s'),
                            value: s,
                            title: Text(label(s)),
                          ),
                      ],
                    ),
                  ),
                ),
              );
              if (picked != null) {
                await ref
                    .read(lockSettingsProvider.notifier)
                    .setLockAfter(picked);
              }
            },
          ),
        ListTile(
          leading: const IconTile(Icons.lock_outline, tone: Tone.leaf),
          title: Text(l10n.lockedChatsTitle),
          subtitle: Text(l10n.settingsLockedChatsHelp),
        ),
      ],
    );
  }
}
