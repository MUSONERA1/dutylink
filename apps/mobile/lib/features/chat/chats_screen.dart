import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import '../communities/communities_api.dart';
import '../communities/communities_models.dart';
import '../communities/community_images.dart';
import '../groups/group_images.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/groups_models.dart';
import 'chat_api.dart';
import 'chat_card.dart';
import 'chat_models.dart';
import 'favorites.dart';
import '../contacts/contacts_strip.dart';
import '../security/lock.dart';
import '../security/chat_security.dart';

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
      // As in WhatsApp: start a chat from the contacts who use DutyLink, or invite the others.
      floatingActionButton: FloatingActionButton(
        key: const Key('new-chat'),
        heroTag: null,
        tooltip: l10n.chatsNewChat,
        onPressed: () => context.push('/contacts'),
        child: const Icon(Icons.chat_outlined),
      ),
      // As in WhatsApp: the name of the app in its colour, or the search while it is open.
      appBar: AppBar(
        title: ref.watch(chatSearchProvider) == null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/logo_mark.png', height: 30),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'DutyLink',
                      key: const Key('chats-brand'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: navy,
                        fontWeight: FontWeight.w800,
                        fontSize: 24,
                      ),
                    ),
                  ),
                ],
              )
            : TextField(
                key: const Key('chats-search-field'),
                autofocus: true,
                decoration: InputDecoration(
                  hintText: l10n.chatsSearch,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
                onChanged: (v) =>
                    ref.read(chatSearchProvider.notifier).state = v,
              ),
        actions: [
          IconButton(
            key: const Key('chats-search'),
            tooltip: l10n.chatsSearch,
            onPressed: () => ref.read(chatSearchProvider.notifier).state =
                ref.read(chatSearchProvider) == null ? '' : null,
            icon: Icon(
              ref.watch(chatSearchProvider) == null
                  ? Icons.search
                  : Icons.close,
            ),
          ),
          IconButton(
            key: const Key('join-group'),
            tooltip: l10n.groupsJoinWithLink,
            onPressed: () => context.push('/join'),
            icon: const Icon(Icons.qr_code_scanner),
          ),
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
              if (value == 'new') context.push('/groups/new');
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'new', child: Text(l10n.groupsNew)),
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
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myInvitationsProvider);
          ref.invalidate(conversationsProvider);
          await ref.read(conversationsProvider.future);
        },
        child: chats.when(
          loading: () => const SkeletonRows(rows: 6),
          error: (e, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(groupErrorMessage(l10n, e))),
              ),
            ],
          ),
          data: (everything) {
            // Wait until it is known which chats belong to a community of mine, so a group does not
            // show alone for a moment and then fold into its community.
            if (ref.watch(myCommunitiesProvider).isLoading ||
                ref.watch(myGroupsProvider).isLoading) {
              return const SkeletonRows(rows: 6);
            }
            // Announcements have their own place in the community now.
            final all = everything.where((c) => !c.isAnnouncements).toList();
            final filter = ref.watch(chatFilterProvider);
            final favorites = ref.watch(favoriteChatsProvider);
            // A super admin does not see the groups of their community one by one: the community
            // is one row, and opening it lists its groups.
            final adminCommunities = [
              for (final c
                  in ref.watch(myCommunitiesProvider).valueOrNull ??
                      const <CommunitySummary>[])
                if (c.isAdmin && !c.archived) c,
            ];
            final communityOfGroup = {
              for (final g
                  in ref.watch(myGroupsProvider).valueOrNull ??
                      const <GroupSummary>[])
                if (g.communityId != null) g.id: g.communityId!,
            };
            final adminIds = {for (final c in adminCommunities) c.id};
            bool hidden(ConversationView c) =>
                c.isGroup &&
                c.groupId != null &&
                adminIds.contains(communityOfGroup[c.groupId]);
            final locked = ref.watch(lockSettingsProvider).lockedChats;
            final lockedChats = all
                .where((c) => locked.contains(c.id))
                .toList();
            final plain = all
                .where((c) => !hidden(c) && !locked.contains(c.id))
                .toList();
            final rows = <_CommunityRow>[
              for (final c in adminCommunities)
                _CommunityRow(
                  c,
                  all
                      .where((x) => communityOfGroup[x.groupId] == c.id)
                      .toList(),
                ),
            ];
            final showCommunities = filter != 'FAVORITES';
            final query = (ref.watch(chatSearchProvider) ?? '')
                .trim()
                .toLowerCase();
            bool found(ConversationView c) =>
                query.isEmpty ||
                c.title.toLowerCase().contains(query) ||
                (c.lastBody ?? '').toLowerCase().contains(query);
            final list = switch (filter) {
              'GROUPS' => plain.where((c) => !c.isDirect).toList(),
              'UNREAD' => plain.where((c) => c.unread > 0).toList(),
              'FAVORITES' =>
                all.where((c) => favorites.contains(c.id)).toList(),
              _ => plain,
            }.where(found).toList();
            return Readable(
              child: Column(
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
                            ('UNREAD', l10n.chatFilterUnread),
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
                  // My contacts who use DutyLink, one tap from a chat (as in WhatsApp).
                  if (filter == 'ALL') const ContactsStrip(),
                  if (lockedChats.isNotEmpty)
                    ListTile(
                      key: const Key('locked-chats'),
                      leading: CircleAvatar(
                        backgroundColor: navySoft,
                        foregroundColor: navy,
                        child: Icon(Icons.lock_rounded),
                      ),
                      title: Text(l10n.lockedChats(lockedChats.length)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () async {
                        if (await openLockedChats(context, ref) &&
                            context.mounted) {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => LockedChatsScreen(now: now),
                            ),
                          );
                        }
                      },
                    ),
                  Expanded(
                    child: list.isEmpty && (!showCommunities || rows.isEmpty)
                        ? ListView(
                            children: [
                              if (filter == 'FAVORITES')
                                Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Text(
                                    l10n.chatNoFavorites,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyLarge,
                                  ),
                                )
                              else
                                const _FirstRun(),
                            ],
                          )
                        : ListView.separated(
                            itemCount:
                                (showCommunities ? rows.length : 0) +
                                list.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, i) {
                              final n = showCommunities ? rows.length : 0;
                              if (i < n) {
                                return _CommunityTile(row: rows[i], now: clock);
                              }
                              return _ConversationTile(
                                chat: list[i - n],
                                now: clock,
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A community the person is super admin of, with the chats of its groups.
class _CommunityRow {
  const _CommunityRow(this.community, this.chats);

  final CommunitySummary community;
  final List<ConversationView> chats;

  int get unread => chats.fold(0, (n, c) => n + c.unread);

  ConversationView? get latest {
    final withMessages = chats.where((c) => c.lastAt != null).toList()
      ..sort((a, b) => b.lastAt!.compareTo(a.lastAt!));
    return withMessages.firstOrNull;
  }
}

/// One row for the whole community in the chats of its super admin. It opens the list of the
/// groups of the community; each group opens its own chat.
class _CommunityTile extends ConsumerWidget {
  const _CommunityTile({required this.row, required this.now});

  final _CommunityRow row;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = row.community;
    final latest = row.latest;
    final groups = l10n.communityChatsRow(c.groupCount);
    return ListTile(
      key: Key('community-chat-${c.id}'),
      leading: CommunityAvatar(communityId: c.id, name: c.name),
      title: Text(
        c.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: row.unread > 0 ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      subtitle: Text(
        latest == null || latest.lastBody == null
            ? groups
            : '$groups · ${latest.title}: ${latest.lastBody}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (latest?.lastAt != null)
            Text(
              chatTime(context, latest!.lastAt!, now),
              style: Theme.of(context).textTheme.labelSmall,
            ),
          if (row.unread > 0)
            Badge(
              key: Key('community-unread-${c.id}'),
              label: Text('${row.unread}'),
              backgroundColor: navy,
            ),
        ],
      ),
      onTap: () async {
        await context.push('/communities/${c.id}/groups');
        ref.invalidate(conversationsProvider);
      },
    );
  }
}

/// What a person with no chats yet sees: what the app is for and the three ways to begin.
class _FirstRun extends StatelessWidget {
  const _FirstRun();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      key: const Key('first-run'),
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      child: Column(
        children: [
          const IconTile(Icons.diversity_3, size: 72),
          const SizedBox(height: 16),
          Text(
            l10n.firstRunTitle,
            textAlign: TextAlign.center,
            style: text.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(l10n.firstRunBody, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('first-run-group'),
              onPressed: () => context.push('/groups/new'),
              icon: const Icon(Icons.group_add),
              label: Text(l10n.firstRunGroup),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('first-run-community'),
              onPressed: () => context.push('/communities/new'),
              icon: const Icon(Icons.apartment),
              label: Text(l10n.firstRunCommunity),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              key: const Key('first-run-join'),
              onPressed: () => context.push('/join'),
              icon: const Icon(Icons.link),
              label: Text(l10n.firstRunJoin),
            ),
          ),
        ],
      ),
    );
  }
}

/// The chats locked with the fingerprint, opened from the row at the top of Chats.
class LockedChatsScreen extends ConsumerWidget {
  const LockedChatsScreen({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locked = ref.watch(lockSettingsProvider).lockedChats;
    final chats = (ref.watch(conversationsProvider).valueOrNull ?? const [])
        .where((c) => locked.contains(c.id))
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.lockedChatsTitle)),
      body: ListView(
        children: [
          for (final c in chats)
            _ConversationTile(chat: c, now: now ?? DateTime.now()),
        ],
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
      'CARD' => cardPreview(chat.lastBody),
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
        'ANNOUNCEMENTS' => CircleAvatar(
          backgroundColor: sunSoft,
          foregroundColor: sun,
          child: Icon(Icons.campaign_outlined),
        ),
        'JOINT' => CircleAvatar(
          backgroundColor: violetSoft,
          foregroundColor: violet,
          child: Icon(Icons.handshake_outlined),
        ),
        _ => InitialsPicture(name: chat.title),
      },
      title: Text(
        chat.isAnnouncements
            ? '${chat.title} · ${l10n.chatAnnouncements}'
            : chat.type == 'JOINT'
            ? l10n.chatJointTitle(chat.title)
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
          // An unread chat shows its time in colour, as in WhatsApp.
          if (chat.lastAt != null)
            Text(
              chatTime(context, chat.lastAt!, now),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: chat.unread > 0 && !chat.muted ? sky : null,
                fontWeight: chat.unread > 0 ? FontWeight.w800 : null,
              ),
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
              if (chat.pinned)
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Icon(
                    Icons.push_pin_rounded,
                    key: Key('pinned-${chat.id}'),
                    size: 16,
                    color: textMuted,
                  ),
                ),
              if (chat.muted) Icon(Icons.volume_off, size: 16, color: textDark),
              if (chat.unread > 0)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Badge(
                    key: Key('unread-${chat.id}'),
                    largeSize: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    label: Text('${chat.unread}'),
                    backgroundColor: chat.muted ? textMuted : sky,
                  ),
                ),
            ],
          ),
        ],
      ),
      onTap: () async {
        await context.push('/chat/${chat.id}');
        ref.invalidate(conversationsProvider);
      },
      // Hold: pin it to the top (or unpin), as in WhatsApp.
      onLongPress: () async {
        final pin = await showModalBottomSheet<bool>(
          context: context,
          builder: (ctx) => SafeArea(
            child: ListTile(
              key: Key(chat.pinned ? 'chat-unpin' : 'chat-pin'),
              leading: Icon(
                chat.pinned ? Icons.push_pin_outlined : Icons.push_pin_rounded,
              ),
              title: Text(chat.pinned ? l10n.chatUnpinChat : l10n.chatPinChat),
              onTap: () => Navigator.pop(ctx, !chat.pinned),
            ),
          ),
        );
        if (pin == null) return;
        try {
          await ref.read(chatApiProvider).setChatPinned(chat.id, pin);
          ref.invalidate(conversationsProvider);
        } catch (e) {
          if (context.mounted) showError(context, e);
        }
      },
    );
  }
}
