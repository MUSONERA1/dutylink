import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../profile/avatar_view.dart';
import 'chat_api.dart';
import 'chat_controller.dart';
import 'chat_models.dart';

/// What can be done with a message when it is tapped.
/// Mine: see who got it and read it, reply, delete. Somebody else's: reply now (in the chat)
/// or privately (a message to them alone that quotes it).
Future<void> showMessageActions(
  BuildContext context,
  WidgetRef ref, {
  required String conversationId,
  required ChatMessage message,
  required bool mine,
  required VoidCallback onReply,

  /// Whether I may write in this chat (then I may pin too).
  bool canPin = true,
}) async {
  final l10n = AppLocalizations.of(context);
  final pinned =
      (ref.read(pinnedMessagesProvider(conversationId)).valueOrNull ??
              const <PinnedMessage>[])
          .any((p) => p.id == message.id);
  final choice = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (mine)
            ListTile(
              key: const Key('action-seen'),
              leading: const Icon(Icons.done_all),
              title: Text(l10n.chatSeenBy),
              subtitle: message.recipients > 0
                  ? Text('${message.readCount}/${message.recipients}')
                  : null,
              onTap: () => Navigator.pop(ctx, 'seen'),
            ),
          ListTile(
            key: const Key('reply-action'),
            leading: const Icon(Icons.reply),
            title: Text(mine ? l10n.chatReply : l10n.chatReplyNow),
            onTap: () => Navigator.pop(ctx, 'reply'),
          ),
          if (canPin && !message.isSystem)
            ListTile(
              key: Key(pinned ? 'action-unpin' : 'action-pin'),
              leading: Icon(
                pinned ? Icons.push_pin_outlined : Icons.push_pin_rounded,
              ),
              title: Text(pinned ? l10n.chatUnpinMessage : l10n.chatPinMessage),
              onTap: () => Navigator.pop(ctx, pinned ? 'unpin' : 'pin'),
            ),
          if (!mine && message.senderId != null)
            ListTile(
              key: const Key('reply-privately'),
              leading: const Icon(Icons.lock_outline),
              title: Text(l10n.chatReplyPrivately),
              onTap: () => Navigator.pop(ctx, 'private'),
            ),
          if (mine)
            ListTile(
              key: const Key('action-delete'),
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(ctx).colorScheme.error,
              ),
              title: Text(
                l10n.chatDeleteMessage,
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  switch (choice) {
    case 'pin':
      final seconds = await showModalBottomSheet<int>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(
                  l10n.chatPinHowLong,
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
              ),
              for (final (key, s, label) in [
                ('pin-24h', 86400, l10n.disappear24h),
                ('pin-7d', 604800, l10n.disappear7d),
                ('pin-30d', 2592000, l10n.chatPin30d),
              ])
                ListTile(
                  key: Key(key),
                  leading: const Icon(Icons.timer_outlined),
                  title: Text(label),
                  onTap: () => Navigator.pop(ctx, s),
                ),
            ],
          ),
        ),
      );
      if (seconds == null || !context.mounted) return;
      try {
        await ref.read(chatApiProvider).pinMessage(message.id, seconds);
        ref.invalidate(pinnedMessagesProvider(conversationId));
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    case 'unpin':
      try {
        await ref.read(chatApiProvider).unpinMessage(message.id);
        ref.invalidate(pinnedMessagesProvider(conversationId));
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    case 'reply':
      onReply();
    case 'seen':
      await _showReaders(context, ref, message);
    case 'delete':
      final ok = await confirm(
        context,
        title: l10n.chatDeleteMessageTitle,
        body: l10n.chatDeleteMessageBody,
        confirmLabel: l10n.delete,
        destructive: true,
      );
      if (!ok || !context.mounted) return;
      try {
        await ref
            .read(chatControllerProvider(conversationId).notifier)
            .deleteMessage(message);
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    case 'private':
      try {
        final id = await ref
            .read(chatApiProvider)
            .directConversation(message.senderId!);
        if (!context.mounted) return;
        final snippet = message.isImage
            ? l10n.chatPhoto
            : message.body.length > 80
            ? '${message.body.substring(0, 80)}…'
            : message.body;
        context.push(
          '/chat/$id?quote=${Uri.encodeQueryComponent('↪ "$snippet"\n')}',
        );
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
  }
}

/// The people a message was sent to, with who read it and when.
Future<void> _showReaders(
  BuildContext context,
  WidgetRef ref,
  ChatMessage message,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.55,
      maxChildSize: 0.9,
      builder: (ctx, scroll) => _ReadersSheet(message: message, scroll: scroll),
    ),
  );
}

final _readersProvider = FutureProvider.autoDispose
    .family<List<MessageReader>, String>(
      (ref, messageId) => ref.watch(chatApiProvider).readers(messageId),
    );

class _ReadersSheet extends ConsumerWidget {
  const _ReadersSheet({required this.message, required this.scroll});

  final ChatMessage message;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(_readersProvider(message.id));
    final fmt = DateFormat.MMMd(
      Localizations.localeOf(context).toString(),
    ).add_Hm();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          title: Text(
            l10n.chatReaders,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: list.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
            data: (all) => all.isEmpty
                ? Center(child: Text(l10n.chatNobodyYet))
                : ListView(
                    controller: scroll,
                    children: [
                      for (final r in all)
                        ListTile(
                          key: Key('reader-${r.userId}'),
                          leading: AvatarView(
                            name: r.name,
                            photoPath: r.photoPath,
                          ),
                          title: Text(
                            r.username == null
                                ? r.name
                                : '${r.name} · @${r.username}',
                          ),
                          subtitle: Text(
                            r.read
                                ? '${l10n.chatRead} · ${fmt.format(r.readAt!.toLocal())}'
                                : l10n.chatDelivered,
                          ),
                          trailing: Icon(
                            r.read ? Icons.done_all : Icons.done,
                            color: r.read ? Colors.blue : null,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
