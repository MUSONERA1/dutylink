import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import '../chat/presence.dart';
import '../groups/group_widgets.dart';
import 'lock.dart';

/// Settings → Privacy and security: who sees my last seen and when I am online, "typing…", app lock
/// (fingerprint, face or screen lock to open DutyLink), when it locks again, and where locked chats are.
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

    final presence = ref.watch(presenceSettingsProvider).valueOrNull;

    String label(int s) => switch (s) {
      0 => l10n.lockAfterNow,
      60 => l10n.lockAfterMinute,
      300 => l10n.lockAfterMinutes(5),
      900 => l10n.lockAfterMinutes(15),
      3600 => l10n.lockAfterHour,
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
        ListTile(
          key: const Key('last-seen-online'),
          leading: const IconTile(Icons.visibility_outlined, tone: Tone.sky),
          title: Text(l10n.settingsLastSeenOnline),
          subtitle: presence == null
              ? null
              : Text(seenToLabel(l10n, presence.lastSeen)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const LastSeenScreen()),
          ),
        ),
        SwitchListTile(
          key: const Key('share-typing'),
          secondary: const IconTile(Icons.keyboard_outlined, tone: Tone.leaf),
          title: Text(l10n.settingsTyping),
          subtitle: Text(l10n.settingsTypingHelp),
          value: presence?.typing ?? true,
          onChanged: presence == null
              ? null
              : (v) async {
                  try {
                    await ref
                        .read(presenceSettingsProvider.notifier)
                        .save(presence.copyWith(typing: v));
                  } catch (e) {
                    if (context.mounted) showError(context, e);
                  }
                },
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
            subtitle: Text(
              '${label(settings.lockAfter)} · ${l10n.lockAfterIdleHelp}',
            ),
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

String seenToLabel(AppLocalizations l10n, String value) => switch (value) {
  'CONTACTS' => l10n.seenContacts,
  'NOBODY' => l10n.seenNobody,
  'SAME_AS_LAST_SEEN' => l10n.onlineSameAsLastSeen,
  _ => l10n.seenEveryone,
};

/// Who sees my last seen (everyone, my contacts, nobody) and who sees when I am online (everyone,
/// the same people as my last seen). Whoever hides theirs does not see other people's either.
class LastSeenScreen extends ConsumerWidget {
  const LastSeenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final settings = ref.watch(presenceSettingsProvider);

    Future<void> save(PresenceSettings next) async {
      try {
        await ref.read(presenceSettingsProvider.notifier).save(next);
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    }

    Widget heading(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(title, style: text.titleSmall?.copyWith(color: textMuted)),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsLastSeenOnline)),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (s) => ListView(
          children: [
            heading(l10n.lastSeenWho),
            RadioGroup<String>(
              groupValue: s.lastSeen,
              onChanged: (v) => save(s.copyWith(lastSeen: v)),
              child: Column(
                children: [
                  for (final v in const ['EVERYONE', 'CONTACTS', 'NOBODY'])
                    RadioListTile<String>(
                      key: Key('last-seen-$v'),
                      value: v,
                      title: Text(seenToLabel(l10n, v)),
                    ),
                ],
              ),
            ),
            heading(l10n.onlineWho),
            RadioGroup<String>(
              groupValue: s.online,
              onChanged: (v) => save(s.copyWith(online: v)),
              child: Column(
                children: [
                  for (final v in const ['EVERYONE', 'SAME_AS_LAST_SEEN'])
                    RadioListTile<String>(
                      key: Key('online-$v'),
                      value: v,
                      title: Text(seenToLabel(l10n, v)),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.lastSeenNote,
                key: const Key('last-seen-note'),
                style: text.bodySmall?.copyWith(color: textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
