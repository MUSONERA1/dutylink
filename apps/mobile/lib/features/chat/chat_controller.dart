import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../profile/profile.dart';
import 'chat_api.dart';
import 'chat_models.dart';

/// A random version 4 id for a message; the server uses it to recognise a retry.
String newClientId([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String h(int x) => x.toRadixString(16).padLeft(2, '0');
  final s = b.map(h).join();
  return '${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-${s.substring(16, 20)}-${s.substring(20)}';
}

class ChatState {
  const ChatState({
    this.messages = const [],
    this.loading = true,
    this.loadingMore = false,
    this.hasMore = false,
    this.error,
    this.typing = const {},
    this.replyingTo,
  });

  /// Oldest first; messages still on their way are at the end.
  final List<ChatMessage> messages;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final Object? error;

  /// Who is typing right now: user id -> name.
  final Map<String, String> typing;
  final ChatMessage? replyingTo;

  int get outbox => messages.where((m) => m.state != SendState.sent).length;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    Object? error,
    bool clearError = false,
    Map<String, String>? typing,
    ChatMessage? replyingTo,
    bool clearReply = false,
  }) => ChatState(
    messages: messages ?? this.messages,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    hasMore: hasMore ?? this.hasMore,
    error: clearError ? null : (error ?? this.error),
    typing: typing ?? this.typing,
    replyingTo: clearReply ? null : (replyingTo ?? this.replyingTo),
  );
}

class _Outgoing {
  _Outgoing({
    required this.clientId,
    required this.body,
    this.replyTo,
    this.image,
  });

  final String clientId;
  final String body;
  final String? replyTo;
  final Uint8List? image;
  String? imagePath;
}

/// One open chat: its messages, the live updates, and an outbox that keeps trying until the
/// server has every message (the same client id makes a retry safe).
class ChatController extends StateNotifier<ChatState> {
  ChatController(
    this._api,
    this.conversationId, {
    required this.myId,
    required this.myName,
    this.retryEvery = const Duration(seconds: 5),
    this.pageSize = 50,
  }) : super(const ChatState());

  final ChatApi _api;
  final String conversationId;
  final String myId;
  final String myName;
  final Duration retryEvery;
  final int pageSize;

  final _outbox = <_Outgoing>[];
  StreamSubscription<ChatEvent>? _events;
  Timer? _retry;
  final _typingTimers = <String, Timer>{};
  DateTime? _lastTypingSent;
  bool _flushing = false;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _events?.cancel();
    _retry?.cancel();
    for (final t in _typingTimers.values) {
      t.cancel();
    }
    super.dispose();
  }

  ChatState _last = const ChatState();

  /// After the screen is closed, late answers must not touch the state.
  @override
  ChatState get state => _disposed ? _last : super.state;

  void _set(ChatState s) {
    if (_disposed) return;
    _last = s;
    state = s;
  }

  Future<void> load() async {
    try {
      final latest = await _api.messages(conversationId, limit: pageSize);
      if (_disposed) return;
      _set(
        state.copyWith(
          messages: _merge(const [], latest),
          loading: false,
          hasMore: latest.length >= pageSize,
          clearError: true,
        ),
      );
      _events = _api.watch(conversationId).listen(_onEvent, onError: (_) {});
      _retry = Timer.periodic(retryEvery, (_) {
        if (_outbox.isNotEmpty) _flush();
      });
      unawaited(_seen());
    } catch (e) {
      _set(state.copyWith(loading: false, error: e));
    }
  }

  /// Tell the server that I have the messages and read them.
  Future<void> _seen() async {
    try {
      await _api.markRead(conversationId);
    } catch (_) {
      // Ticks are not worth an error message.
    }
  }

  void _onEvent(ChatEvent e) {
    switch (e) {
      case NewMessageEvent():
        unawaited(_refresh().then((_) => _seen()));
      case ReceiptEvent():
        unawaited(_refresh());
      case TypingEvent(:final userId, :final name):
        if (userId == myId || userId.isEmpty) return;
        _typingTimers[userId]?.cancel();
        _set(state.copyWith(typing: {...state.typing, userId: name}));
        _typingTimers[userId] = Timer(const Duration(seconds: 4), () {
          final t = {...state.typing}..remove(userId);
          _set(state.copyWith(typing: t));
        });
    }
  }

  Future<void> _refresh() async {
    try {
      final latest = await _api.messages(conversationId, limit: pageSize);
      _set(state.copyWith(messages: _merge(state.messages, latest)));
    } catch (_) {
      // The next event or the retry timer refreshes again.
    }
  }

  /// Server messages replace what we know; messages on their way stay at the end.
  List<ChatMessage> _merge(
    List<ChatMessage> current,
    List<ChatMessage> fromServer,
  ) {
    final byId = <String, ChatMessage>{
      for (final m in current.where((m) => m.state == SendState.sent)) m.id: m,
      for (final m in fromServer) m.id: m,
    };
    final sent = byId.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final confirmed = sent.map((m) => m.clientId).toSet();
    final pending = current
        .where(
          (m) => m.state != SendState.sent && !confirmed.contains(m.clientId),
        )
        .toList();
    return [...sent, ...pending];
  }

  Future<void> loadOlder() async {
    if (state.loadingMore || !state.hasMore) return;
    final first = state.messages
        .where((m) => m.state == SendState.sent)
        .firstOrNull;
    if (first == null) return;
    _set(state.copyWith(loadingMore: true));
    try {
      final older = await _api.messages(
        conversationId,
        before: first.createdAt,
        limit: pageSize,
      );
      _set(
        state.copyWith(
          messages: _merge(state.messages, older),
          loadingMore: false,
          hasMore: older.length >= pageSize,
        ),
      );
    } catch (e) {
      _set(state.copyWith(loadingMore: false, error: e));
    }
  }

  /// The sender deletes a message: it stays in the list as "deleted".
  Future<void> deleteMessage(ChatMessage m) async {
    await _api.deleteMessage(m.id);
    _set(
      state.copyWith(
        messages: [
          for (final x in state.messages)
            x.id == m.id
                ? x.copyWith(deletedAt: DateTime.now().toUtc(), body: '')
                : x,
        ],
      ),
    );
  }

  void startReply(ChatMessage m) => _set(state.copyWith(replyingTo: m));
  void cancelReply() => _set(state.copyWith(clearReply: true));

  /// Shows the message at once and sends it; if there is no connection it waits in the outbox.
  void send(String text, {Uint8List? image}) {
    final body = text.trim();
    if (body.isEmpty && image == null) return;
    final reply = state.replyingTo;
    final item = _Outgoing(
      clientId: newClientId(),
      body: body,
      replyTo: reply?.id.startsWith('local-') == true ? null : reply?.id,
      image: image,
    );
    _outbox.add(item);
    final local = ChatMessage(
      id: 'local-${item.clientId}',
      clientId: item.clientId,
      kind: image == null ? 'TEXT' : 'IMAGE',
      body: body,
      createdAt: DateTime.now().toUtc(),
      senderId: myId,
      senderName: myName,
      replyTo: item.replyTo,
      replyBody: reply?.body,
      replySenderName: reply?.senderName,
      state: SendState.sending,
      localImage: image,
    );
    _set(
      state.copyWith(messages: [...state.messages, local], clearReply: true),
    );
    unawaited(_flush());
  }

  /// Sends what is waiting, oldest first; stops at the first failure and tries again later.
  Future<void> _flush() async {
    if (_flushing || _disposed) return;
    _flushing = true;
    try {
      while (_outbox.isNotEmpty && !_disposed) {
        final item = _outbox.first;
        try {
          if (item.image != null && item.imagePath == null) {
            item.imagePath = await _api.uploadImage(
              conversationId,
              myId,
              item.image!,
            );
          }
          final sent = await _api.send(
            conversationId,
            clientId: item.clientId,
            body: item.body,
            imagePath: item.imagePath,
            replyTo: item.replyTo,
          );
          _outbox.removeAt(0);
          final others = state.messages
              .where((m) => m.clientId != item.clientId)
              .toList();
          _set(
            state.copyWith(
              messages: _merge(others, [sent.copyWithName(myName)]),
            ),
          );
        } catch (_) {
          _set(
            state.copyWith(
              messages: [
                for (final m in state.messages)
                  m.clientId == item.clientId && m.state != SendState.sent
                      ? m.copyWith(state: SendState.failed)
                      : m,
              ],
            ),
          );
          break;
        }
      }
    } finally {
      _flushing = false;
    }
  }

  /// Try the waiting messages now (a "retry" button, or when the connection is back).
  Future<void> retryNow() async {
    _set(
      state.copyWith(
        messages: [
          for (final m in state.messages)
            m.state == SendState.failed
                ? m.copyWith(state: SendState.sending)
                : m,
        ],
      ),
    );
    await _flush();
  }

  /// "Typing…" for the others, at most every two seconds.
  void typing() {
    final now = DateTime.now();
    if (_lastTypingSent != null &&
        now.difference(_lastTypingSent!) < const Duration(seconds: 2)) {
      return;
    }
    _lastTypingSent = now;
    unawaited(_api.sendTyping(conversationId, myId, myName).catchError((_) {}));
  }
}

extension on ChatMessage {
  ChatMessage copyWithName(String name) => ChatMessage(
    id: id,
    clientId: clientId,
    kind: kind,
    body: body,
    createdAt: createdAt,
    senderId: senderId,
    senderName: senderName ?? name,
    imagePath: imagePath,
    replyTo: replyTo,
    replyBody: replyBody,
    replySenderName: replySenderName,
    recipients: recipients,
    deliveredCount: deliveredCount,
    readCount: readCount,
  );
}

final chatControllerProvider = StateNotifierProvider.autoDispose
    .family<ChatController, ChatState, String>((ref, conversationId) {
      final me = ref.watch(profileProvider).valueOrNull;
      final c = ChatController(
        ref.watch(chatApiProvider),
        conversationId,
        myId: me?.id ?? '',
        myName: me?.displayName ?? '',
      );
      c.load();
      return c;
    });
