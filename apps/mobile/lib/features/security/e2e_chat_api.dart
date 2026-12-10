import 'dart:typed_data';

import '../chat/chat_api.dart';
import '../chat/chat_models.dart';
import 'e2e.dart';

/// The chat with end-to-end encryption around it: text is locked on this phone before it is sent and
/// opened on this phone when it arrives; the screens never see an envelope. A chat is encrypted only
/// when every person of it has published a key, so nobody misses a message. Everything else passes
/// through unchanged.
class E2eChatApi implements ChatApi {
  E2eChatApi(
    this._inner, {
    required E2eCrypto crypto,
    required E2eServer server,
    required String? Function() myId,
    Duration keysFor = const Duration(minutes: 1),
  }) : _crypto = crypto,
       _server = server,
       _myId = myId,
       _keysFor = keysFor;

  final ChatApi _inner;
  final E2eCrypto _crypto;
  final E2eServer _server;
  final String? Function() _myId;
  final Duration _keysFor;
  final _keys = <String, ({DateTime at, Map<String, String>? keys})>{};

  /// The public keys of everybody in the chat, or null when it is not encrypted (a person without a
  /// key yet, or a kind of chat that is not encrypted). Kept for a minute.
  Future<Map<String, String>?> recipients(String conversationId) async {
    final known = _keys[conversationId];
    if (known != null && DateTime.now().difference(known.at) < _keysFor) {
      return known.keys;
    }
    Map<String, String>? keys;
    try {
      final all = await _server.conversationKeys(conversationId);
      final me = _myId();
      if (all.isNotEmpty &&
          me != null &&
          all.containsKey(me) &&
          all.values.every((k) => k != null)) {
        keys = {for (final e in all.entries) e.key: e.value!};
      }
    } catch (_) {
      keys = null;
    }
    _keys[conversationId] = (at: DateTime.now(), keys: keys);
    return keys;
  }

  /// Whether new messages of the chat are end-to-end encrypted.
  Future<bool> isEncrypted(String conversationId) async =>
      (await recipients(conversationId)) != null;

  Future<ChatMessage> _open(String conversationId, ChatMessage m) async {
    final me = _myId();
    if (me == null) return m;
    var out = m;
    if (isEnvelope(m.body)) {
      final text = await _crypto.open(
        userId: me,
        conversationId: conversationId,
        envelope: m.body,
      );
      out = out.copyWith(
        body: text ?? '',
        encrypted: true,
        unreadable: text == null,
      );
    }
    if (isEnvelope(m.replyBody)) {
      final reply = await _crypto.open(
        userId: me,
        conversationId: conversationId,
        envelope: m.replyBody!,
      );
      out = out.copyWith(replyBody: reply ?? '');
    }
    return out;
  }

  @override
  Future<ChatMessage> send(
    String conversationId, {
    required String clientId,
    required String body,
    String? imagePath,
    String? replyTo,
  }) async {
    final me = _myId();
    final keys = body.isEmpty || me == null
        ? null
        : await recipients(conversationId);
    if (keys == null) {
      return _inner.send(
        conversationId,
        clientId: clientId,
        body: body,
        imagePath: imagePath,
        replyTo: replyTo,
      );
    }
    final envelope = await _crypto.seal(
      senderId: me!,
      conversationId: conversationId,
      text: body,
      recipients: keys,
    );
    final sent = await _inner.send(
      conversationId,
      clientId: clientId,
      body: envelope,
      imagePath: imagePath,
      replyTo: replyTo,
    );
    return _open(conversationId, sent);
  }

  @override
  Future<List<ChatMessage>> messages(
    String conversationId, {
    DateTime? before,
    int limit = 50,
  }) async {
    final list = await _inner.messages(
      conversationId,
      before: before,
      limit: limit,
    );
    return Future.wait([for (final m in list) _open(conversationId, m)]);
  }

  @override
  Future<List<ConversationView>> conversations() async {
    final me = _myId();
    final list = await _inner.conversations();
    if (me == null) return list;
    return Future.wait([
      for (final c in list)
        isEnvelope(c.lastBody)
            ? _crypto
                  .open(userId: me, conversationId: c.id, envelope: c.lastBody!)
                  .then((t) => c.copyWith(lastBody: t ?? '\u{1F512}'))
            : Future.value(c),
    ]);
  }

  @override
  Future<String> groupConversation(String groupId) =>
      _inner.groupConversation(groupId);

  @override
  Future<String> announcementsConversation(String communityId) =>
      _inner.announcementsConversation(communityId);

  @override
  Future<String> directConversation(String userId) =>
      _inner.directConversation(userId);

  @override
  Future<String> jointConversation(String scheduleId) =>
      _inner.jointConversation(scheduleId);

  @override
  Future<void> deleteMessage(String messageId) =>
      _inner.deleteMessage(messageId);

  @override
  Future<List<MessageReader>> readers(String messageId) =>
      _inner.readers(messageId);

  @override
  Future<void> markDelivered(String conversationId) =>
      _inner.markDelivered(conversationId);

  @override
  Future<void> markRead(String conversationId) =>
      _inner.markRead(conversationId);

  @override
  Future<void> setMuted(String conversationId, bool muted) =>
      _inner.setMuted(conversationId, muted);

  @override
  Future<void> setDisappearing(String conversationId, int? seconds) =>
      _inner.setDisappearing(conversationId, seconds);

  @override
  Future<String> uploadImage(
    String conversationId,
    String userId,
    Uint8List bytes,
  ) => _inner.uploadImage(conversationId, userId, bytes);

  @override
  Future<String?> imageUrl(String path) => _inner.imageUrl(path);

  @override
  Stream<ChatEvent> watch(String conversationId) =>
      _inner.watch(conversationId);

  @override
  Future<void> setChatPinned(String conversationId, bool pinned) =>
      _inner.setChatPinned(conversationId, pinned);

  @override
  Future<void> pinMessage(String messageId, int seconds) =>
      _inner.pinMessage(messageId, seconds);

  @override
  Future<void> unpinMessage(String messageId) => _inner.unpinMessage(messageId);

  @override
  Future<List<PinnedMessage>> pinnedMessages(String conversationId) async {
    final list = await _inner.pinnedMessages(conversationId);
    final me = _myId();
    if (me == null) return list;
    return Future.wait([
      for (final p in list)
        if (isEnvelope(p.body))
          _crypto
              .open(
                userId: me,
                conversationId: conversationId,
                envelope: p.body,
              )
              .then((t) => p.withBody(t ?? ''))
        else
          Future.value(p),
    ]);
  }

  @override
  Future<void> sendTyping(String conversationId, String userId, String name) =>
      _inner.sendTyping(conversationId, userId, name);
}
