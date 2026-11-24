import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';

class BlockedUser {
  const BlockedUser({required this.id, required this.displayName});

  final String id;
  final String displayName;
}

class BlocksRepository {
  BlocksRepository(this._client);

  final SupabaseClient _client;

  String get _uid => _client.auth.currentUser!.id;

  Future<void> block(String userId) async {
    await _client.from('blocks').upsert({
      'blocker_id': _uid,
      'blocked_id': userId,
    }, ignoreDuplicates: true);
  }

  Future<void> unblock(String userId) async {
    await _client
        .from('blocks')
        .delete()
        .eq('blocker_id', _uid)
        .eq('blocked_id', userId);
  }

  Future<List<BlockedUser>> list() async {
    final data = await _client.rpc('list_blocked_users');
    return [
      for (final row in (data as List).cast<Map<String, dynamic>>())
        BlockedUser(
          id: row['id'] as String,
          displayName: row['display_name'] as String,
        ),
    ];
  }
}

final blocksRepositoryProvider = Provider<BlocksRepository>(
  (ref) => BlocksRepository(ref.watch(supabaseClientProvider)),
);

final blockedUsersProvider = FutureProvider.autoDispose<List<BlockedUser>>(
  (ref) => ref.watch(blocksRepositoryProvider).list(),
);
