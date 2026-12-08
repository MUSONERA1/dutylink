import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../chat/chat_api.dart';
import '../chat/chat_models.dart';
import '../groups/group_widgets.dart';
import 'lock.dart';

/// The choices for disappearing messages, as in WhatsApp.
const disappearChoices = <int?>[null, 86400, 604800, 7776000];

String disappearLabel(AppLocalizations l10n, int? seconds) => switch (seconds) {
  86400 => l10n.disappear24h,
  604800 => l10n.disappear7d,
  7776000 => l10n.disappear90d,
  _ => l10n.disappearOff,
};

/// "Disappearing messages": off, 24 hours, 7 days or 90 days for the new messages of [chat].
Future<void> showDisappearingSheet(
  BuildContext context,
  WidgetRef ref,
  ConversationView chat,
) async {
  final l10n = AppLocalizations.of(context);
  final picked = await showModalBottomSheet<({int? seconds})>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const Icon(Icons.timer_outlined, color: sky),
            title: Text(
              l10n.chatDisappearing,
              style: Theme.of(ctx).textTheme.titleMedium,
            ),
            subtitle: Text(l10n.disappearHelp),
          ),
          RadioGroup<int>(
            groupValue: chat.disappearSeconds ?? 0,
            onChanged: (v) => Navigator.pop(ctx, (seconds: v == 0 ? null : v)),
            child: Column(
              children: [
                for (final s in disappearChoices)
                  RadioListTile<int>(
                    key: Key('disappear-${s ?? 0}'),
                    value: s ?? 0,
                    title: Text(disappearLabel(l10n, s)),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  if (picked == null || picked.seconds == chat.disappearSeconds) return;
  try {
    await ref.read(chatApiProvider).setDisappearing(chat.id, picked.seconds);
    ref.invalidate(conversationsProvider);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Locks or unlocks one chat with the phone's fingerprint, face or screen lock.
Future<void> toggleChatLock(
  BuildContext context,
  WidgetRef ref,
  String conversationId,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final auth = ref.read(deviceAuthProvider);
  if (!await auth.available()) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.lockNeedsScreenLock)));
    return;
  }
  final locked = ref
      .read(lockSettingsProvider)
      .lockedChats
      .contains(conversationId);
  if (!await auth.authenticate(locked ? l10n.chatUnlock : l10n.chatLock)) {
    return;
  }
  await ref
      .read(lockSettingsProvider.notifier)
      .setChatLocked(conversationId, !locked);
  // The chat was just opened with the fingerprint: it stays open for this visit.
  ref.read(lockedChatsOpenProvider.notifier).state = true;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(locked ? l10n.chatUnlockedDone : l10n.chatLockedDone),
      ),
    );
}

/// Opens the locked chats for this visit; false when the person did not pass.
Future<bool> openLockedChats(BuildContext context, WidgetRef ref) async {
  if (ref.read(lockedChatsOpenProvider)) return true;
  final reason = AppLocalizations.of(context).lockedChatsReason;
  final ok = await ref.read(deviceAuthProvider).authenticate(reason);
  if (ok) ref.read(lockedChatsOpenProvider.notifier).state = true;
  return ok;
}
