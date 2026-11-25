import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../communities/communities_api.dart';
import '../groups/group_images.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import 'chat_api.dart';
import 'chat_models.dart';
import 'favorites.dart';

/// "9:41" today, "Mon" this week, otherwise "12 Nov".
String chatTime(BuildContext context, DateTime t, DateTime now) {
  final locale = Localizations.localeOf(context).toString();
  final local = t.toLocal();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  if (day == today) return DateFormat.Hm(locale).format(local);
  if (today.difference(day).inDays < 7) {
    return DateFormat.E(locale).format(local);
  }
  return DateFormat.MMMd(locale).format(local);
}

/// The Chats tab: group chats, community announcements, direct chats and joint chats.
class ChatsScreen extends ConsumerWidget {
  const ChatsScreen({super.key, this.now});

  /// Fixed clock for tests.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final chats = ref.watch(conversationsProvider);
    final invitations = ref.watch(myInvitationsProvider);
    final pending =
        (invitations.valueOrNull?.length ?? 0) +
        (ref.watch(myAssignmentsProvider).valueOrNull?.length ?? 0) +
        (ref.watch(myCommunityInvitesProvider).valueOrNull?.length ?? 0);
    final clock = now ?? DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabChats),
        actions: [
          IconButton(
            tooltip: l10n.groupsInvitations,
            onPressed: () => context.push('/invitations'),
            icon: Badge(
              isLabelVisible: pending > 0,
              label: Text('$pending'),
              child: const Icon(Icons.mail_outline),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'join') context.push('/join');
              if (value == 'contacts') context.push('/contacts');
              if (value == 'groups') context.push('/my-groups');
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'groups', child: Text(l10n.chatsMyGroups)),
              PopupMenuItem(
                value: 'join',
                child: Text(l10n.groupsJoinWithLink),
              ),
              PopupMenuItem(
                value: 'contacts',
                child: Text(l10n.settingsContacts),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => context.push('/groups/new'),
        icon: const Icon(Icons.group_add),
        label: Text(l10n.groupsNew),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myInvitationsProvider);
          ref.invalidate(conversationsProvider);
          await ref.read(conversationsProvider.future);
        },
        child: chats.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(groupErrorMessage(l10n, e))),
              ),
            ],
          ),
          data: (all) {
            final filter = ref.watch(chatFilterProvider);
            final favorites = ref.watch(favoriteChatsProvider);
            final list = switch (filter) {
              'GROUPS' => all.where((c) => !c.isDirect).toList(),
              'FAVORITES' =>
                all.where((c) => favorites.contains(c.id)).toList(),
              _ => all,
            };
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final (value, label) in [
                          ('ALL', l10n.chatFilterAll),
                          ('GROUPS', l10n.chatFilterGroups),
                          ('FAVORITES', l10n.chatFilterFavorites),
                        ])
                          ChoiceChip(
                            key: Key('chat-filter-$value'),
                            label: Text(label),
                            selected: filter == value,
                            onSelected: (_) =>
                                ref.read(chatFilterProvider.notifier).state =
                                    value,
                          ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: list.isEmpty
                      ? ListView(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(32),
                              child: Text(
                                filter == 'FAVORITES'
                                    ? l10n.chatNoFavorites
                                    : l10n.groupsEmpty,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          itemCount: list.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) =>
                              _ConversationTile(chat: list[i], now: clock),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ConversationTile extends ConsumerWidget {
  const _ConversationTile({required this.chat, required this.now});

  final ConversationView chat;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final preview = switch (chat.lastKind) {
      null => l10n.chatNoMessages,
      'IMAGE' => '${chat.lastSenderName ?? ''}: ${l10n.chatPhoto}',
      'SYSTEM' => chat.lastBody ?? '',
      _ =>
        chat.isDirect || chat.lastSenderName == null
            ? chat.lastBody ?? ''
            : '${chat.lastSenderName}: ${chat.lastBody}',
    };
    return ListTile(
      key: Key('chat-${chat.id}'),
      leading: switch (chat.type) {
        'GROUP' when chat.groupId != null => TappableGroupAvatar(
          groupId: chat.groupId!,
          name: chat.title,
          photoPath: chat.photoPath,
        ),
        'GROUP' => GroupAvatar(name: chat.title, photoPath: chat.photoPath),
        'ANNOUNCEMENTS' => const CircleAvatar(
          child: Icon(Icons.campaign_outlined),
        ),
        'JOINT' => const CircleAvatar(child: Icon(Icons.handshake_outlined)),
        _ => CircleAvatar(
          child: Text(chat.title.isEmpty ? '?' : chat.title[0].toUpperCase()),
        ),
      },
      title: Text(
        chat.isAnnouncements
            ? '${chat.title} · ${l10n.chatAnnouncements}'
            : chat.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: chat.unread > 0 ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      subtitle: Text(
        preview,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: chat.lastKind == 'SYSTEM'
            ? const TextStyle(fontStyle: FontStyle.italic)
            : null,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (chat.lastAt != null)
            Text(
              chatTime(context, chat.lastAt!, now),
              style: Theme.of(context).textTheme.labelSmall,
            ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkResponse(
                key: Key('favorite-${chat.id}'),
                onTap: () =>
                    ref.read(favoriteChatsProvider.notifier).toggle(chat.id),
                child: Icon(
                  ref.watch(favoriteChatsProvider).contains(chat.id)
                      ? Icons.star
                      : Icons.star_border,
                  size: 20,
                  semanticLabel: l10n.chatFavorite,
                ),
              ),
              if (chat.muted)
                const Icon(Icons.volume_off, size: 16, color: textDark),
              if (chat.unread > 0)
                Badge(
                  key: Key('unread-${chat.id}'),
                  label: Text('${chat.unread}'),
                  backgroundColor: chat.muted ? textDark : navy,
                ),
            ],
          ),
        ],
      ),
      onTap: () async {
        await context.push('/chat/${chat.id}');
        ref.invalidate(conversationsProvider);
      },
    );
  }
}
