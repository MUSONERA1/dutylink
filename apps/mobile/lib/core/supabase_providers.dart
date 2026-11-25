import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'db/app_database.dart';
import 'offline.dart';

final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Calls whose last answer is kept for offline reading (the banner follows them).
final cachingRpcProvider = Provider<CachingRpc>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return CachingRpc(
    (fn, params) => client.rpc(fn, params: params),
    ref.watch(offlineStoreProvider),
    onOffline: (offline) {
      Future.microtask(() {
        if (ref.exists(offlineProvider)) {
          ref.read(offlineProvider.notifier).state = offline;
        }
      });
    },
  );
});

/// Actions queued while offline (task completion).
final outboxProvider = Provider<Outbox>(
  (ref) => Outbox(
    ref.watch(offlineStoreProvider),
    onCount: (n) => Future.microtask(() {
      if (ref.exists(outboxCountProvider)) {
        ref.read(outboxCountProvider.notifier).state = n;
      }
    }),
  ),
);
