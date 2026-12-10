import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import 'chat_models.dart';
import '../profile/profile.dart';
import '../security/e2e.dart';
import '../security/e2e_chat_api.dart';
import '../../core/pictures.dart';

/// Everything the chat does with the server: conversations, messages, ticks, pictures and the
/// live stream of what happens in an open chat (new messages, receipts, typing).
abstract class ChatApi {
  Future<List<ConversationView>> conversations();
  Future<String> groupConversation(String groupId);
  Future<String> announcementsConversation(String communityId);
  Future<String> directConversation(String userId);
  Future<String> jointConversation(String scheduleId);

  Future<ChatMessage> send(
    String conversationId, {
    required String clientId,
    required String body,
    String? imagePath,
    String? replyTo,
  });
  Future<List<ChatMessage>> messages(
    String conversationId, {
    DateTime? before,
    int limit = 50,
  });
  Future<void> deleteMessage(String messageId);
  Future<List<MessageReader>> readers(String messageId);
  Future<void> markDelivered(String conversationId);
  Future<void> markRead(String conversationId);
  Future<void> setMuted(String conversationId, bool muted);

  /// New messages of the chat disappear after [seconds] (24 hours, 7 days, 90 days); null: never.
  Future<void> setDisappearing(String conversationId, int? seconds);
  Future<String> uploadImage(
    String conversationId,
    String userId,
    Uint8List bytes,
  );
  Future<String?> imageUrl(String path);

  /// Pins a chat to the top of my chats (at most 3), or unpins it.
  Future<void> setChatPinned(String conversationId, bool pinned);

  /// Pins a message for everybody for [seconds] (24 hours, 7 days or 30 days).
  Future<void> pinMessage(String messageId, int seconds);
  Future<void> unpinMessage(String messageId);

  /// The messages pinned in a chat now, the last pinned first.
  Future<List<PinnedMessage>> pinnedMessages(String conversationId);

  /// Live events of one chat; cancel the subscription to leave it.
  Stream<ChatEvent> watch(String conversationId);
  Future<void> sendTyping(String conversationId, String userId, String name);
}

class SupabaseChatApi implements ChatApi {
  SupabaseChatApi(this._client);

  final SupabaseClient _client;
  final _channels = <String, RealtimeChannel>{};

  List<Map<String, dynamic>> _rows(dynamic d) =>
      (d as List).cast<Map<String, dynamic>>();

  @override
  Future<List<ConversationView>> conversations() async => _rows(
    await _client.rpc('list_my_conversations'),
  ).map(ConversationView.fromJson).toList();

  Future<String> _id(String fn, Map<String, dynamic> params) async =>
      await _client.rpc(fn, params: params) as String;

  @override
  Future<String> groupConversation(String groupId) =>
      _id('get_group_conversation', {'p_group': groupId});

  @override
  Future<String> announcementsConversation(String communityId) =>
      _id('get_announcements_conversation', {'p_community': communityId});

  @override
  Future<String> directConversation(String userId) =>
      _id('get_direct_conversation', {'p_user': userId});

  @override
  Future<String> jointConversation(String scheduleId) =>
      _id('get_joint_conversation', {'p_schedule': scheduleId});

  @override
  Future<ChatMessage> send(
    String conversationId, {
    required String clientId,
    required String body,
    String? imagePath,
    String? replyTo,
  }) async {
    final r =
        await _client.rpc(
              'send_message',
              params: {
                'p_conversation': conversationId,
                'p_client_id': clientId,
                'p_body': body,
                'p_image_path': imagePath,
                'p_reply_to': replyTo,
              },
            )
            as Map<String, dynamic>;
    return ChatMessage.fromJson(r);
  }

  @override
  Future<List<ChatMessage>> messages(
    String conversationId, {
    DateTime? before,
    int limit = 50,
  }) async => _rows(
    await _client.rpc(
      'list_messages',
      params: {
        'p_conversation': conversationId,
        'p_before': before?.toUtc().toIso8601String(),
        'p_limit': limit,
      },
    ),
  ).map(ChatMessage.fromJson).toList();

  @override
  Future<void> deleteMessage(String messageId) async {
    await _client.rpc('delete_message', params: {'p_message': messageId});
  }

  @override
  Future<List<MessageReader>> readers(String messageId) async => _rows(
    await _client.rpc('message_readers', params: {'p_message': messageId}),
  ).map(MessageReader.fromJson).toList();

  @override
  Future<void> markDelivered(String conversationId) async {
    await _client.rpc(
      'mark_delivered',
      params: {'p_conversation': conversationId},
    );
  }

  @override
  Future<void> markRead(String conversationId) async {
    await _client.rpc('mark_read', params: {'p_conversation': conversationId});
  }

  @override
  Future<void> setMuted(String conversationId, bool muted) async {
    await _client.rpc(
      'set_conversation_muted',
      params: {'p_conversation': conversationId, 'p_muted': muted},
    );
  }

  @override
  Future<void> setDisappearing(String conversationId, int? seconds) async {
    await _client.rpc(
      'set_disappearing',
      params: {'p_conversation': conversationId, 'p_seconds': seconds},
    );
  }

  @override
  Future<String> uploadImage(
    String conversationId,
    String userId,
    Uint8List bytes,
  ) async {
    final path =
        '$conversationId/$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await _client.storage
        .from('chat-images')
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return path;
  }

  @override
  Future<String?> imageUrl(String path) async {
    try {
      return await _client.storage
          .from('chat-images')
          .createSignedUrl(path, 3600);
    } catch (_) {
      return PictureStore.instance.offlineUrl('chat-images', path);
    }
  }

  @override
  Future<void> setChatPinned(String conversationId, bool pinned) async {
    await _client.rpc(
      'set_chat_pinned',
      params: {'p_conversation': conversationId, 'p_pinned': pinned},
    );
  }

  @override
  Future<void> pinMessage(String messageId, int seconds) async {
    await _client.rpc(
      'pin_message',
      params: {'p_message': messageId, 'p_seconds': seconds},
    );
  }

  @override
  Future<void> unpinMessage(String messageId) async {
    await _client.rpc('unpin_message', params: {'p_message': messageId});
  }

  @override
  Future<List<PinnedMessage>> pinnedMessages(String conversationId) async =>
      ((await _client.rpc(
                'list_pinned_messages',
                params: {'p_conversation': conversationId},
              ))
              as List)
          .cast<Map<String, dynamic>>()
          .map(PinnedMessage.fromJson)
          .toList();

  @override
  Stream<ChatEvent> watch(String conversationId) {
    final controller = StreamController<ChatEvent>();
    final channel = _client.channel('chat:$conversationId');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (_) => controller.add(const NewMessageEvent()),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'message_receipts',
          callback: (_) => controller.add(const ReceiptEvent()),
        )
        .onBroadcast(
          event: 'typing',
          callback: (payload) => controller.add(
            TypingEvent(
              (payload['user_id'] as String?) ?? '',
              (payload['name'] as String?) ?? '',
            ),
          ),
        )
        .subscribe();
    _channels[conversationId] = channel;
    controller.onCancel = () async {
      _channels.remove(conversationId);
      await _client.removeChannel(channel);
      await controller.close();
    };
    return controller.stream;
  }

  @override
  Future<void> sendTyping(
    String conversationId,
    String userId,
    String name,
  ) async {
    await _channels[conversationId]?.sendBroadcastMessage(
      event: 'typing',
      payload: {'user_id': userId, 'name': name},
    );
  }
}

/// The chat, end-to-end encrypted: text is locked on this phone before it leaves and opened here.
final chatApiProvider = Provider<ChatApi>(
  (ref) => E2eChatApi(
    SupabaseChatApi(ref.watch(supabaseClientProvider)),
    crypto: ref.watch(e2eCryptoProvider),
    server: ref.watch(e2eServerProvider),
    myId: () => ref.read(profileProvider).valueOrNull?.id,
  ),
);

/// Whether new messages of a chat are end-to-end encrypted (everybody in it has a key).
final chatEncryptedProvider = FutureProvider.autoDispose.family<bool, String>((
  ref,
  conversationId,
) async {
  final api = ref.watch(chatApiProvider);
  return api is E2eChatApi && await api.isEncrypted(conversationId);
});

/// Makes this phone's key (the first time) and publishes its public half, each time DutyLink starts.
final e2eSetupProvider = FutureProvider<void>((ref) async {
  final me = await ref.watch(profileProvider.future);
  if (me == null) return;
  try {
    final key = await ref.read(e2eCryptoProvider).publicKey(me.id);
    await ref.read(e2eServerProvider).publishKey(key);
  } catch (_) {
    // Tried again at the next start; until then chats stay readable, without encryption.
  }
});

final conversationsProvider =
    FutureProvider.autoDispose<List<ConversationView>>(
      (ref) => ref.watch(chatApiProvider).conversations(),
    );

final chatImageUrlProvider = FutureProvider.autoDispose.family<String?, String>(
  (ref, path) => ref.watch(chatApiProvider).imageUrl(path),
);

/// The messages pinned in a chat now.
final pinnedMessagesProvider = FutureProvider.autoDispose
    .family<List<PinnedMessage>, String>(
      (ref, conversationId) =>
          ref.watch(chatApiProvider).pinnedMessages(conversationId),
    );
