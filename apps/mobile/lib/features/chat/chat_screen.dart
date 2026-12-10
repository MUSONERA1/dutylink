import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../communities/community_images.dart';
import '../groups/group_get_started.dart';
import '../groups/group_images.dart';
import '../groups/groups_api.dart';
import '../groups/group_widgets.dart';
import '../profile/profile.dart';
import 'chat_api.dart';
import 'chat_card.dart';
import 'chat_controller.dart';
import '../groups/group_top_nav.dart';
import 'group_side_rail.dart';
import 'message_actions.dart';
import 'chat_models.dart';
import 'presence.dart';
import '../security/lock.dart';
import '../security/chat_security.dart';
import '../profile/avatar_view.dart';
import '../../app/ui.dart';
import '../../core/appearance.dart';
import '../../core/pictures.dart';

/// One chat: bubbles with ticks, replies, pictures, "typing" and grey centred system messages.
/// The height of the row that holds the Menu button of a group chat.
const _menuBarHeight = 54.0;

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId, this.initialText});

  final String conversationId;

  /// Text to start the message box with (a private reply quoting the message).
  final String? initialText;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.initialText != null) _text.text = widget.initialText!;
    _scroll.addListener(() {
      // The list is upside down: the "top" of the history is the end of the scroll extent.
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200) {
        ref
            .read(chatControllerProvider(widget.conversationId).notifier)
            .loadOlder();
      }
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  ConversationView? _conversation() => ref
      .watch(conversationsProvider)
      .valueOrNull
      ?.where((c) => c.id == widget.conversationId)
      .firstOrNull;

  Future<void> _pickImage() async {
    final f = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (f == null) return;
    final bytes = await f.readAsBytes();
    ref
        .read(chatControllerProvider(widget.conversationId).notifier)
        .send(_text.text, image: bytes);
    _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(chatControllerProvider(widget.conversationId));
    final controller = ref.read(
      chatControllerProvider(widget.conversationId).notifier,
    );
    final chat = _conversation();
    // A locked chat shows nothing until the phone's owner proves it is them.
    if (chat != null &&
        ref.watch(lockSettingsProvider).lockedChats.contains(chat.id) &&
        !ref.watch(lockedChatsOpenProvider)) {
      return _LockedChat(title: chat.title);
    }
    // "X pinned a message" arrives as a line: the pins are asked again.
    ref.listen(
      chatControllerProvider(
        widget.conversationId,
      ).select((s) => s.messages.length),
      (_, _) => ref.invalidate(pinnedMessagesProvider(widget.conversationId)),
    );
    final myId = ref.watch(profileProvider).valueOrNull?.id;
    // "typing…" goes out only once my choice is known and allows it.
    final showTyping =
        ref.watch(presenceSettingsProvider).valueOrNull?.typing ?? false;
    final canPost = chat?.canPost ?? true;
    final showSender = chat != null && !chat.isDirect;

    final isGroupChat = chat != null && chat.isGroup && chat.groupId != null;
    // A group of a community: the header is split in two, the group on the left and its
    // community on the right.
    final home = isGroupChat
        ? ref
              .watch(myGroupsProvider)
              .valueOrNull
              ?.where((g) => g.id == chat.groupId)
              .firstOrNull
        : null;
    final communityId = home?.communityId;
    final communityName = home?.communityName ?? '';
    final split = communityId != null;
    final halfTitle = MediaQuery.sizeOf(context).width / 2 - 60;
    // A group chat keeps its banner: the group's picture under a navy tint, with white on it.
    final banner = chat != null && chat.isGroup && chat.groupId != null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: banner ? navy : null,
        foregroundColor: banner ? onBrand : null,
        systemOverlayStyle: banner ? SystemUiOverlayStyle.light : null,
        titleTextStyle: banner
            ? Theme.of(context).appBarTheme.titleTextStyle?.copyWith(
                color: onBrand,
                fontSize: 19,
              )
            : null,
        toolbarHeight: chat != null && chat.isGroup && chat.groupId != null
            ? 76
            : null,
        bottom: chat != null && chat.isGroup && chat.groupId != null
            ? GroupTopNav(groupId: chat.groupId!)
            : null,
        flexibleSpace: chat != null && chat.isGroup && chat.groupId != null
            ? (split
                  ? Row(
                      children: [
                        Expanded(
                          child: _GroupChatBanner(
                            groupId: chat.groupId!,
                            name: chat.title,
                          ),
                        ),
                        Container(
                          key: const Key('header-divider'),
                          width: 2,
                          color: white,
                        ),
                        Expanded(
                          child: _CommunityHalf(
                            communityId: communityId,
                            name: communityName,
                          ),
                        ),
                      ],
                    )
                  : _GroupChatBanner(groupId: chat.groupId!, name: chat.title))
            : null,
        title: KeyedSubtree(
          key: const Key('chat-title'),
          child: chat != null && chat.isGroup && chat.groupId != null
              ? SizedBox(
                  width: split ? halfTitle : null,
                  child: Row(
                    children: [
                      TappableGroupAvatar(
                        groupId: chat.groupId!,
                        name: chat.title,
                        photoPath: chat.photoPath,
                        radius: split ? 18 : 22,
                        onGroupPage: true,
                      ),
                      SizedBox(width: split ? 8 : 12),
                      Expanded(
                        child: Text(
                          chat.title,
                          maxLines: split ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: split ? const TextStyle(fontSize: 15) : null,
                        ),
                      ),
                    ],
                  ),
                )
              : chat != null && chat.isDirect
              ? _DirectTitle(
                  chat: chat,
                  typing: ref
                      .watch(chatControllerProvider(widget.conversationId))
                      .typing
                      .isNotEmpty,
                )
              : Text(chat?.title ?? ''),
        ),
        actions: [
          if (isGroupChat)
            const SizedBox.shrink()
          else if (chat != null) ...[
            if (chat.communityId != null)
              IconButton(
                key: const Key('chat-info'),
                tooltip: l10n.communityInfoTitle,
                icon: const Icon(Icons.info_outline),
                onPressed: () =>
                    context.push('/communities/${chat.communityId}'),
              ),
            PopupMenuButton<String>(
              key: const Key('chat-menu'),
              onSelected: (v) async {
                if (v == 'disappearing') {
                  await showDisappearingSheet(context, ref, chat);
                  return;
                }
                if (v == 'lock') {
                  await toggleChatLock(context, ref, chat.id);
                  return;
                }
                if (v == 'mute') {
                  try {
                    await ref
                        .read(chatApiProvider)
                        .setMuted(chat.id, !chat.muted);
                    ref.invalidate(conversationsProvider);
                  } catch (e) {
                    if (context.mounted) showError(context, e);
                  }
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'mute',
                  child: Text(chat.muted ? l10n.chatUnmute : l10n.chatMute),
                ),
                if (chat.isDirect)
                  PopupMenuItem(
                    key: const Key('chat-disappearing'),
                    value: 'disappearing',
                    child: Text(l10n.chatDisappearing),
                  ),
                PopupMenuItem(
                  key: const Key('chat-lock'),
                  value: 'lock',
                  child: Text(
                    ref
                            .watch(lockSettingsProvider)
                            .lockedChats
                            .contains(chat.id)
                        ? l10n.chatUnlock
                        : l10n.chatLock,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: WallpaperView(
              wallpaper: ref.watch(appearanceProvider).wallpaper,
            ),
          ),
          Padding(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                if (isGroupChat)
                  Container(
                    key: const Key('menu-bar'),
                    width: double.infinity,
                    height: _menuBarHeight,
                    color: white,
                    padding: const EdgeInsets.fromLTRB(0, 0, 0, 0),
                    decoration: null,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _MenuButton(
                        onPressed: () =>
                            ref.read(groupMenuOpenProvider.notifier).state =
                                !ref.read(groupMenuOpenProvider),
                      ),
                    ),
                  ),
                // What to do first in a new group, for the people who run it.
                if (isGroupChat) GroupGetStarted(groupId: chat.groupId!),
                if (chat != null && (chat.isDirect || chat.isGroup))
                  _EncryptionNote(conversationId: chat.id),
                // Messages pinned for everybody, as in WhatsApp.
                _PinnedBar(
                  conversationId: widget.conversationId,
                  canUnpin: canPost,
                ),
                if (state.outbox > 0)
                  Container(
                    key: const Key('outbox-banner'),
                    width: double.infinity,
                    color: surfaceSoft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.cloud_off, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(l10n.chatWaiting(state.outbox))),
                        TextButton(
                          key: const Key('retry-now'),
                          onPressed: controller.retryNow,
                          child: Text(l10n.chatRetry),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: state.loading
                      ? const Center(child: CircularProgressIndicator())
                      : state.error != null && state.messages.isEmpty
                      ? Center(
                          child: Text(groupErrorMessage(l10n, state.error!)),
                        )
                      : _MessageList(
                          scroll: _scroll,
                          conversationId: widget.conversationId,
                          messages: state.messages,
                          myId: myId,
                          showSender: showSender,
                          onReply: controller.startReply,
                        ),
                ),
                // In a direct chat "typing…" is in the header, under the name.
                if (state.typing.isNotEmpty && !(chat?.isDirect ?? false))
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 2,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        key: const Key('typing'),
                        l10n.chatTyping(state.typing.values.join(', ')),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                if (state.replyingTo != null)
                  Container(
                    key: const Key('reply-banner'),
                    color: surfaceSoft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.reply, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${state.replyingTo!.senderName ?? ''}: ${state.replyingTo!.body}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          key: const Key('cancel-reply'),
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: controller.cancelReply,
                        ),
                      ],
                    ),
                  ),
                if (!canPost)
                  Container(
                    key: const Key('cannot-post'),
                    width: double.infinity,
                    color: surfaceSoft,
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      chat?.isAnnouncements == true
                          ? l10n.chatOnlyAdminsPost
                          : l10n.chatOnlyLeadersWrite,
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                      child: Row(
                        children: [
                          IconButton(
                            key: const Key('attach'),
                            tooltip: l10n.chatAttach,
                            icon: const Icon(Icons.image_outlined),
                            onPressed: _pickImage,
                          ),
                          Expanded(
                            child: TextField(
                              key: const Key('chat-input'),
                              controller: _text,
                              minLines: 1,
                              maxLines: 5,
                              textCapitalization: TextCapitalization.sentences,
                              onChanged: (_) {
                                if (showTyping) controller.typing();
                              },
                              decoration: InputDecoration(
                                hintText: l10n.chatMessageHint,
                              ),
                            ),
                          ),
                          IconButton.filled(
                            key: const Key('send'),
                            tooltip: l10n.chatSend,
                            style: IconButton.styleFrom(
                              backgroundColor: navy,
                              foregroundColor: onBrand,
                            ),
                            icon: const Icon(Icons.send),
                            onPressed: () {
                              controller.send(_text.text);
                              _text.clear();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // The menu opens over the conversation, below the Menu button, so the button stays
          // visible and tappable (it shows an X) while the menu is open.
          if (isGroupChat)
            Positioned(
              top: _menuBarHeight,
              left: 0,
              right: 0,
              bottom: 0,
              child: GroupSideMenu(chat: chat),
            ),
        ],
      ),
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.scroll,
    required this.conversationId,
    required this.messages,
    required this.myId,
    required this.showSender,
    required this.onReply,
  });

  final ScrollController scroll;
  final String conversationId;
  final List<ChatMessage> messages;
  final String? myId;
  final bool showSender;
  final void Function(ChatMessage) onReply;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (messages.isEmpty) {
      return Center(child: Text(l10n.chatEmpty));
    }
    final reversed = messages.reversed.toList();
    return ListView.builder(
      controller: scroll,
      reverse: true,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: reversed.length,
      itemBuilder: (context, i) {
        final m = reversed[i];
        if (m.isSystem) return _SystemMessage(m);
        if (m.isCard) return ChatCard(message: m);
        final mine = m.senderId != null && m.senderId == myId;
        // Messages of one person in a row: the picture beside the last one, the name over the first.
        bool sameSender(int j) =>
            j >= 0 &&
            j < reversed.length &&
            !reversed[j].isSystem &&
            !reversed[j].isCard &&
            reversed[j].senderId == m.senderId;
        return _Bubble(
          conversationId: conversationId,
          message: m,
          mine: mine,
          // Who wrote it on every message of somebody else in a group (owner, phase 21).
          showName: showSender && !mine,
          lastOfRun: !sameSender(i - 1),
          onReply: () => onReply(m),
        );
      },
    );
  }
}

class _SystemMessage extends StatelessWidget {
  const _SystemMessage(this.message);

  final ChatMessage message;

  @override
  Widget build(BuildContext context) => Padding(
    key: Key('system-${message.id}'),
    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 32),
    child: Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: surfaceSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderSoft),
        ),
        child: Text(
          message.body,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ),
  );
}

class _Bubble extends ConsumerWidget {
  const _Bubble({
    required this.conversationId,
    required this.message,
    required this.mine,
    required this.showName,
    required this.onReply,
    this.lastOfRun = true,
  });

  final String conversationId;
  final ChatMessage message;
  final bool mine;
  final bool showName;
  final VoidCallback onReply;

  /// The newest of a row of messages by one person: the picture shows beside it.
  final bool lastOfRun;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final m = message;
    final imageUrl = m.imagePath == null
        ? null
        : ref.watch(chatImageUrlProvider(m.imagePath!)).valueOrNull;
    Future<void> actions() async {
      if (m.isDeleted || m.state != SendState.sent) return;
      await showMessageActions(
        context,
        ref,
        conversationId: conversationId,
        message: m,
        mine: mine,
        onReply: onReply,
        canPin:
            ref
                .read(conversationsProvider)
                .valueOrNull
                ?.where((c) => c.id == conversationId)
                .firstOrNull
                ?.canPost ??
            true,
      );
    }

    final me = ref.watch(profileProvider).valueOrNull;
    // The picture of who wrote it, beside every message.
    final picture = AvatarView(
      key: Key('avatar-${m.clientId}'),
      name: mine ? (me?.displayName ?? '') : (m.senderName ?? '?'),
      photoPath: mine ? me?.photoPath : m.senderPhoto,
      radius: 14,
    );
    const tail = Radius.circular(4);
    const round = Radius.circular(16);
    final bubble = Container(
      key: Key('bubble-${m.clientId}'),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.72,
      ),
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: mine ? navy : white,
        borderRadius: BorderRadius.only(
          topLeft: round,
          topRight: round,
          bottomLeft: !mine && lastOfRun ? tail : round,
          bottomRight: mine && lastOfRun ? tail : round,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showName && m.senderName != null)
            Text(
              m.senderUsername == null
                  ? m.senderName!
                  : '${m.senderName} · @${m.senderUsername}',
              key: Key('sender-${m.clientId}'),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: mine ? onBrand : pictureColorFor(m.senderName ?? ''),
                fontWeight: FontWeight.w800,
              ),
            ),
          if (m.replyBody != null)
            Container(
              key: Key('quote-${m.clientId}'),
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: (mine ? white : navy).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border(
                  left: BorderSide(color: mine ? white : navy, width: 3),
                ),
              ),
              child: Text(
                '${m.replySenderName ?? ''}: ${m.replyBody}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: mine ? onBrand : textDark,
                  fontSize: 12,
                ),
              ),
            ),
          if (m.isImage)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: imageUrl != null
                  ? Image(
                      image: StoredNetworkImage(imageUrl),
                      width: 220,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
                    )
                  : SizedBox(
                      width: 220,
                      height: 120,
                      child: m.localImage != null
                          ? Image.memory(
                              Uint8List.fromList(m.localImage!),
                              fit: BoxFit.cover,
                            )
                          : const Center(child: Icon(Icons.image_outlined)),
                    ),
            ),
          if (m.isDeleted)
            Text(
              l10n.chatDeleted,
              key: Key('deleted-${m.clientId}'),
              style: TextStyle(
                fontStyle: FontStyle.italic,
                color: (mine ? white : textDark).withValues(alpha: 0.8),
              ),
            )
          else if (m.unreadable)
            Text(
              l10n.chatUnreadable,
              key: Key('unreadable-${m.clientId}'),
              style: TextStyle(
                fontStyle: FontStyle.italic,
                color: (mine ? white : textDark).withValues(alpha: 0.8),
              ),
            )
          else if (m.body.isNotEmpty)
            Text(m.body, style: TextStyle(color: mine ? onBrand : textDark)),
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                DateFormat.Hm(locale).format(m.createdAt.toLocal()),
                style: TextStyle(
                  fontSize: 10,
                  color: (mine ? white : textDark).withValues(alpha: 0.7),
                ),
              ),
              if (mine) ...[const SizedBox(width: 4), _Ticks(message: m)],
            ],
          ),
        ],
      ),
    );
    return GestureDetector(
      onTap: actions,
      onLongPress: actions,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          mainAxisAlignment: mine
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: mine ? [bubble, picture] : [picture, bubble],
        ),
      ),
    );
  }
}

/// A clock while it is on its way, one tick when the server has it, two when everyone got it,
/// and coloured when everyone read it.
class _Ticks extends StatelessWidget {
  const _Ticks({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (message.state == SendState.failed) {
      return Tooltip(
        message: l10n.chatNotSent,
        child: const Icon(
          Icons.error_outline,
          key: Key('tick-failed'),
          size: 14,
          color: Colors.white,
        ),
      );
    }
    final ticks = message.ticks;
    if (ticks == 0) {
      return const Icon(
        Icons.access_time,
        key: Key('tick-sending'),
        size: 14,
        color: Colors.white70,
      );
    }
    return Icon(
      ticks == 1 ? Icons.done : Icons.done_all,
      key: Key('tick-$ticks'),
      size: 14,
      color: ticks == 3 ? const Color(0xFF7FD6C2) : Colors.white70,
    );
  }
}

/// The banner of the group behind the app bar of its chat, so the picture, the banner and the
/// name stay visible on top of the conversation.
class _GroupChatBanner extends ConsumerWidget {
  const _GroupChatBanner({required this.groupId, required this.name});

  final String groupId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(groupBannerUrlProvider(groupId)).valueOrNull;
    return GestureDetector(
      key: const Key('chat-banner'),
      onTap: () => showGroupImageActions(
        context,
        groupId: groupId,
        groupName: name,
        imageUrl: url,
        onGroupPage: true,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1B3168),
          image: url == null
              ? null
              : DecorationImage(
                  image: StoredNetworkImage(url),
                  fit: BoxFit.cover,
                ),
        ),
        foregroundDecoration: url == null
            ? null
            : const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x261B3168), Color(0xB31B3168)],
                ),
              ),
        child: url == null ? DefaultCover(seed: name) : null,
      ),
    );
  }
}

/// The right half of the header of a group in a community: the banner of the community with its
/// picture and name. Tap it to open the community.
class _CommunityHalf extends ConsumerWidget {
  const _CommunityHalf({required this.communityId, required this.name});

  final String communityId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(communityBannerUrlProvider(communityId)).valueOrNull;
    return GestureDetector(
      key: const Key('community-half'),
      onTap: () => context.push('/communities/$communityId'),
      child: Container(
        // Without a banner, the community's own colour going into navy.
        decoration: url == null
            ? BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [pictureColorFor(name), navyHover],
                ),
              )
            : BoxDecoration(
                color: const Color(0xFF13234D),
                image: DecorationImage(
                  image: StoredNetworkImage(url),
                  fit: BoxFit.cover,
                ),
              ),
        foregroundDecoration: url == null
            ? null
            : const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x261B3168), Color(0xB31B3168)],
                ),
              ),
        alignment: Alignment.topCenter,
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        child: SizedBox(
          height: 76,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                CommunityAvatar(
                  communityId: communityId,
                  name: name,
                  radius: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    name,
                    key: const Key('community-name'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: onBrand,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The side menu button: a navy square with the three lines and the word Menu, first in the
/// links bar where it is easy to see and reach.
class _MenuButton extends ConsumerWidget {
  const _MenuButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final open = ref.watch(groupMenuOpenProvider);
    return Padding(
      padding: const EdgeInsets.only(left: 8, top: 6, bottom: 12),
      child: Material(
        color: navy,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          key: const Key('chat-menu-button'),
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: Tooltip(
            message: l10n.drawerMenu,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    open ? Icons.close : Icons.menu,
                    color: onBrand,
                    size: 22,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.drawerMenu,
                    style: const TextStyle(
                      color: onBrand,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What a locked chat shows before the fingerprint: its name, a lock, and Open.
class _LockedChat extends ConsumerWidget {
  const _LockedChat({required this.title});

  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          key: const Key('chat-locked'),
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: navySoft,
              foregroundColor: navy,
              child: Icon(Icons.lock_rounded, size: 36),
            ),
            const SizedBox(height: 16),
            Text(l10n.chatLockedBody),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('chat-open-locked'),
              style: compactButton,
              onPressed: () => openLockedChats(context, ref),
              icon: const Icon(Icons.fingerprint),
              label: Text(l10n.lockUnlock),
            ),
          ],
        ),
      ),
    );
  }
}

/// One line at the top of a direct or group chat: whether its messages are end-to-end encrypted.
class _EncryptionNote extends ConsumerWidget {
  const _EncryptionNote({required this.conversationId});

  final String conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final on = ref.watch(chatEncryptedProvider(conversationId)).valueOrNull;
    if (on == null) return const SizedBox.shrink();
    return Container(
      key: Key(on ? 'chat-encrypted' : 'chat-not-encrypted'),
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: on ? sunSoft : surfaceSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            on ? Icons.lock_rounded : Icons.lock_open_rounded,
            size: 16,
            color: on ? sun : textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              on ? l10n.chatEncrypted : l10n.chatNotEncrypted,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: textDark),
            ),
          ),
        ],
      ),
    );
  }
}

/// The header of a direct chat: the person's picture and name and, under it, "typing…", "online" or
/// when they were last seen, as far as they (and I) allow.
class _DirectTitle extends ConsumerWidget {
  const _DirectTitle({required this.chat, required this.typing});

  final ConversationView chat;
  final bool typing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final presence = ref.watch(chatPresenceProvider(chat.id)).valueOrNull;
    final line = typing
        ? l10n.chatTypingShort
        : presence == null
        ? null
        : presenceLine(
            l10n,
            Localizations.localeOf(context).toString(),
            presence,
          );
    final live = typing || (presence?.online ?? false);
    return Row(
      children: [
        AvatarView(name: chat.title, photoPath: chat.photoPath, radius: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(chat.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              if (line != null)
                Text(
                  line,
                  key: const Key('chat-presence'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: live ? sky : textMuted,
                    fontWeight: live ? FontWeight.w600 : null,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The messages pinned in the chat, under its title: the newest first; tapping shows the next one.
/// Whoever may write can unpin.
class _PinnedBar extends ConsumerStatefulWidget {
  const _PinnedBar({required this.conversationId, required this.canUnpin});

  final String conversationId;
  final bool canUnpin;

  @override
  ConsumerState<_PinnedBar> createState() => _PinnedBarState();
}

class _PinnedBarState extends ConsumerState<_PinnedBar> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final pins =
        ref.watch(pinnedMessagesProvider(widget.conversationId)).valueOrNull ??
        const <PinnedMessage>[];
    if (pins.isEmpty) return const SizedBox.shrink();
    final i = _index % pins.length;
    final p = pins[i];
    return Material(
      key: const Key('pinned-bar'),
      color: white,
      child: InkWell(
        onTap: () => setState(() => _index = i + 1),
        child: Container(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: cardBorder)),
          ),
          padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
          child: Row(
            children: [
              Icon(Icons.push_pin_rounded, color: sky, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pins.length > 1
                          ? l10n.chatPinnedCount(i + 1, pins.length)
                          : l10n.chatPinned,
                      style: text.labelSmall?.copyWith(
                        color: sky,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      [
                        if (p.senderName != null) '${p.senderName}:',
                        p.isImage ? l10n.chatPhoto : p.body,
                      ].join(' '),
                      key: const Key('pinned-text'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium,
                    ),
                  ],
                ),
              ),
              if (widget.canUnpin)
                IconButton(
                  key: const Key('pinned-unpin'),
                  tooltip: l10n.chatUnpinMessage,
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () async {
                    try {
                      await ref.read(chatApiProvider).unpinMessage(p.id);
                      ref.invalidate(
                        pinnedMessagesProvider(widget.conversationId),
                      );
                    } catch (e) {
                      if (context.mounted) showError(context, e);
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
