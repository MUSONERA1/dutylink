/// One row of the Chats tab.
class ConversationView {
  const ConversationView({
    required this.id,
    required this.type,
    required this.title,
    this.groupId,
    this.communityId,
    this.scheduleId,
    this.otherUserId,
    this.photoPath,
    this.lastBody,
    this.lastKind,
    this.lastSenderName,
    this.lastAt,
    this.unread = 0,
    this.muted = false,
    this.canPost = true,
    this.disappearSeconds,
    this.pinned = false,
  });

  final String id;

  /// GROUP, DIRECT, ANNOUNCEMENTS or JOINT.
  final String type;
  final String title;
  final String? groupId;
  final String? communityId;
  final String? scheduleId;
  final String? otherUserId;
  final String? photoPath;
  final String? lastBody;
  final String? lastKind;
  final String? lastSenderName;
  final DateTime? lastAt;
  final int unread;
  final bool muted;
  final bool canPost;

  /// New messages disappear after this many seconds; null when they stay.
  final int? disappearSeconds;

  /// Pinned to the top of my chats.
  final bool pinned;

  bool get isGroup => type == 'GROUP';
  bool get isDirect => type == 'DIRECT';
  bool get isAnnouncements => type == 'ANNOUNCEMENTS';

  factory ConversationView.fromJson(Map<String, dynamic> j) => ConversationView(
    id: j['id'] as String,
    type: j['type'] as String,
    title: (j['title'] as String?) ?? '',
    groupId: j['group_id'] as String?,
    communityId: j['community_id'] as String?,
    scheduleId: j['schedule_id'] as String?,
    otherUserId: j['other_user_id'] as String?,
    photoPath: j['photo_path'] as String?,
    lastBody: j['last_body'] as String?,
    lastKind: j['last_kind'] as String?,
    lastSenderName: j['last_sender_name'] as String?,
    lastAt: j['last_at'] == null
        ? null
        : DateTime.parse(j['last_at'] as String),
    unread: (j['unread'] as num?)?.toInt() ?? 0,
    muted: (j['muted'] as bool?) ?? false,
    canPost: (j['can_post'] as bool?) ?? true,
    disappearSeconds: (j['disappear_seconds'] as num?)?.toInt(),
    pinned: (j['pinned'] as bool?) ?? false,
  );

  ConversationView copyWith({int? unread, bool? muted, String? lastBody}) =>
      ConversationView(
        id: id,
        type: type,
        title: title,
        groupId: groupId,
        communityId: communityId,
        scheduleId: scheduleId,
        otherUserId: otherUserId,
        photoPath: photoPath,
        lastBody: lastBody ?? this.lastBody,
        lastKind: lastKind,
        lastSenderName: lastSenderName,
        lastAt: lastAt,
        unread: unread ?? this.unread,
        muted: muted ?? this.muted,
        canPost: canPost,
        disappearSeconds: disappearSeconds,
        pinned: pinned,
      );
}

/// Where a message stands for its sender.
enum SendState { sent, sending, failed }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.clientId,
    required this.kind,
    required this.body,
    required this.createdAt,
    this.senderId,
    this.senderName,
    this.imagePath,
    this.replyTo,
    this.replyBody,
    this.replySenderName,
    this.senderUsername,
    this.replySenderUsername,
    this.deletedAt,
    this.recipients = 0,
    this.deliveredCount = 0,
    this.readCount = 0,
    this.state = SendState.sent,
    this.localImage,
    this.encrypted = false,
    this.unreadable = false,
    this.senderPhoto,
  });

  /// The sender's picture (storage path), shown beside their messages.
  final String? senderPhoto;

  final String id;

  /// Chosen by the phone: lets a retried message be recognised.
  final String clientId;

  /// TEXT, IMAGE, SYSTEM or CARD.
  final String kind;
  final String body;
  final DateTime createdAt;
  final String? senderId;
  final String? senderName;
  final String? imagePath;
  final String? replyTo;
  final String? replyBody;
  final String? replySenderName;

  /// The user names (@name) of the sender and of the person replied to.
  final String? senderUsername;
  final String? replySenderUsername;

  /// Set when the sender deleted the message.
  final DateTime? deletedAt;

  /// For my own messages: how many people should get it, and how many did.
  final int recipients;
  final int deliveredCount;
  final int readCount;
  final SendState state;

  /// The picture bytes while the upload has not finished.
  final List<int>? localImage;

  /// Sent end-to-end encrypted (the server only had an envelope it cannot read).
  final bool encrypted;

  /// Encrypted for a key this phone does not have (a new phone, or a reinstalled app).
  final bool unreadable;

  bool get isDeleted => deletedAt != null;
  bool get isSystem => kind == 'SYSTEM';

  /// A table the server posted (a shared schedule or task).
  bool get isCard => kind == 'CARD';
  bool get isImage => kind == 'IMAGE';

  /// 0 = on its way, 1 = sent, 2 = delivered to all, 3 = read by all.
  int get ticks {
    if (state != SendState.sent) return 0;
    if (recipients > 0 && readCount >= recipients) return 3;
    if (recipients > 0 && deliveredCount >= recipients) return 2;
    return 1;
  }

  ChatMessage copyWith({
    SendState? state,
    String? id,
    DateTime? createdAt,
    DateTime? deletedAt,
    String? body,
    String? replyBody,
    bool? encrypted,
    bool? unreadable,
  }) => ChatMessage(
    id: id ?? this.id,
    clientId: clientId,
    kind: kind,
    body: body ?? this.body,
    createdAt: createdAt ?? this.createdAt,
    senderId: senderId,
    senderName: senderName,
    imagePath: imagePath,
    replyTo: replyTo,
    replyBody: replyBody ?? this.replyBody,
    replySenderName: replySenderName,
    senderUsername: senderUsername,
    replySenderUsername: replySenderUsername,
    deletedAt: deletedAt ?? this.deletedAt,
    recipients: recipients,
    deliveredCount: deliveredCount,
    readCount: readCount,
    state: state ?? this.state,
    localImage: localImage,
    encrypted: encrypted ?? this.encrypted,
    unreadable: unreadable ?? this.unreadable,
    senderPhoto: senderPhoto,
  );

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    id: j['id'] as String,
    clientId: (j['client_id'] as String?) ?? (j['id'] as String),
    kind: j['kind'] as String,
    body: (j['body'] as String?) ?? '',
    createdAt: DateTime.parse(j['created_at'] as String),
    senderId: j['sender_id'] as String?,
    senderName: j['sender_name'] as String?,
    senderPhoto: j['sender_photo'] as String?,
    imagePath: j['image_path'] as String?,
    replyTo: j['reply_to'] as String?,
    replyBody: j['reply_body'] as String?,
    replySenderName: j['reply_sender_name'] as String?,
    senderUsername: j['sender_username'] as String?,
    replySenderUsername: j['reply_sender_username'] as String?,
    deletedAt: j['deleted_at'] == null
        ? null
        : DateTime.parse(j['deleted_at'] as String),
    recipients: (j['recipients'] as num?)?.toInt() ?? 0,
    deliveredCount: (j['delivered_count'] as num?)?.toInt() ?? 0,
    readCount: (j['read_count'] as num?)?.toInt() ?? 0,
  );
}

/// Something that happened in an open chat.
sealed class ChatEvent {
  const ChatEvent();
}

class NewMessageEvent extends ChatEvent {
  const NewMessageEvent();
}

class ReceiptEvent extends ChatEvent {
  const ReceiptEvent();
}

class TypingEvent extends ChatEvent {
  const TypingEvent(this.userId, this.name);

  final String userId;
  final String name;
}

/// One person who got a message: when it arrived and when they read it.
class MessageReader {
  const MessageReader({
    required this.userId,
    required this.name,
    this.username,
    this.photoPath,
    this.deliveredAt,
    this.readAt,
  });

  factory MessageReader.fromJson(Map<String, dynamic> j) => MessageReader(
    userId: j['user_id'] as String,
    name: (j['display_name'] as String?) ?? '',
    username: j['username'] as String?,
    photoPath: j['photo_url'] as String?,
    deliveredAt: j['delivered_at'] == null
        ? null
        : DateTime.parse(j['delivered_at'] as String),
    readAt: j['read_at'] == null
        ? null
        : DateTime.parse(j['read_at'] as String),
  );

  final String userId;
  final String name;
  final String? username;
  final String? photoPath;
  final DateTime? deliveredAt;
  final DateTime? readAt;

  bool get read => readAt != null;
}

/// A message pinned in a chat for a while (24 hours, 7 days or 30 days), shown under its title.
class PinnedMessage {
  const PinnedMessage({
    required this.id,
    required this.kind,
    required this.body,
    this.senderName,
    this.pinnedByName,
    this.pinnedUntil,
  });

  factory PinnedMessage.fromJson(Map<String, dynamic> j) => PinnedMessage(
    id: j['id'] as String,
    kind: (j['kind'] as String?) ?? 'TEXT',
    body: (j['body'] as String?) ?? '',
    senderName: j['sender_name'] as String?,
    pinnedByName: j['pinned_by_name'] as String?,
    pinnedUntil: j['pinned_until'] == null
        ? null
        : DateTime.parse(j['pinned_until'] as String).toLocal(),
  );

  final String id;
  final String kind;
  final String body;
  final String? senderName;
  final String? pinnedByName;
  final DateTime? pinnedUntil;

  bool get isImage => kind == 'IMAGE';

  PinnedMessage withBody(String text) => PinnedMessage(
    id: id,
    kind: kind,
    body: text,
    senderName: senderName,
    pinnedByName: pinnedByName,
    pinnedUntil: pinnedUntil,
  );
}
