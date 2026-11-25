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
  );

  ConversationView copyWith({int? unread, bool? muted}) => ConversationView(
    id: id,
    type: type,
    title: title,
    groupId: groupId,
    communityId: communityId,
    scheduleId: scheduleId,
    otherUserId: otherUserId,
    photoPath: photoPath,
    lastBody: lastBody,
    lastKind: lastKind,
    lastSenderName: lastSenderName,
    lastAt: lastAt,
    unread: unread ?? this.unread,
    muted: muted ?? this.muted,
    canPost: canPost,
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
    this.recipients = 0,
    this.deliveredCount = 0,
    this.readCount = 0,
    this.state = SendState.sent,
    this.localImage,
  });

  final String id;

  /// Chosen by the phone: lets a retried message be recognised.
  final String clientId;

  /// TEXT, IMAGE or SYSTEM.
  final String kind;
  final String body;
  final DateTime createdAt;
  final String? senderId;
  final String? senderName;
  final String? imagePath;
  final String? replyTo;
  final String? replyBody;
  final String? replySenderName;

  /// For my own messages: how many people should get it, and how many did.
  final int recipients;
  final int deliveredCount;
  final int readCount;
  final SendState state;

  /// The picture bytes while the upload has not finished.
  final List<int>? localImage;

  bool get isSystem => kind == 'SYSTEM';
  bool get isImage => kind == 'IMAGE';

  /// 0 = on its way, 1 = sent, 2 = delivered to all, 3 = read by all.
  int get ticks {
    if (state != SendState.sent) return 0;
    if (recipients > 0 && readCount >= recipients) return 3;
    if (recipients > 0 && deliveredCount >= recipients) return 2;
    return 1;
  }

  ChatMessage copyWith({SendState? state, String? id, DateTime? createdAt}) =>
      ChatMessage(
        id: id ?? this.id,
        clientId: clientId,
        kind: kind,
        body: body,
        createdAt: createdAt ?? this.createdAt,
        senderId: senderId,
        senderName: senderName,
        imagePath: imagePath,
        replyTo: replyTo,
        replyBody: replyBody,
        replySenderName: replySenderName,
        recipients: recipients,
        deliveredCount: deliveredCount,
        readCount: readCount,
        state: state ?? this.state,
        localImage: localImage,
      );

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    id: j['id'] as String,
    clientId: (j['client_id'] as String?) ?? (j['id'] as String),
    kind: j['kind'] as String,
    body: (j['body'] as String?) ?? '',
    createdAt: DateTime.parse(j['created_at'] as String),
    senderId: j['sender_id'] as String?,
    senderName: j['sender_name'] as String?,
    imagePath: j['image_path'] as String?,
    replyTo: j['reply_to'] as String?,
    replyBody: j['reply_body'] as String?,
    replySenderName: j['reply_sender_name'] as String?,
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
