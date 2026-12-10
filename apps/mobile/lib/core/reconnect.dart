import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/chat/chat_api.dart';
import '../features/communities/communities_api.dart';
import '../features/groups/groups_api.dart';
import '../features/home/attention.dart';
import '../features/myduties/my_duties_api.dart';
import '../features/tasks/tasks_api.dart';
import 'offline.dart';
import 'offline_http.dart';
import 'supabase_providers.dart';

/// Follows the network: shows the offline banner while it is down, tries again every 20 seconds,
/// and when it is back reloads the main lists so new messages, duties and tasks appear, as in
/// WhatsApp. Watched by the signed-in shell.
final reconnectProvider = Provider<void>((ref) {
  Timer? probe;

  void tryAgain() {
    // Any call through the client tells [networkOnline] whether it got through.
    unawaited(
      Future.sync(
        () => ref.read(supabaseClientProvider).rpc('health'),
      ).catchError((Object _) => null),
    );
  }

  void changed() {
    final online = networkOnline.value;
    ref.read(offlineProvider.notifier).state = !online;
    if (online) {
      probe?.cancel();
      probe = null;
      ref
        ..invalidate(conversationsProvider)
        ..invalidate(myGroupsProvider)
        ..invalidate(attentionProvider)
        ..invalidate(myCommunitiesProvider)
        ..invalidate(myDutiesProvider)
        ..invalidate(myTasksProvider)
        ..invalidate(notificationsProvider);
    } else {
      probe ??= Timer.periodic(const Duration(seconds: 20), (_) => tryAgain());
    }
  }

  networkOnline.addListener(changed);
  // Already offline when the shell opens.
  if (!networkOnline.value) {
    scheduleMicrotask(changed);
  }
  ref.onDispose(() {
    networkOnline.removeListener(changed);
    probe?.cancel();
  });
});

@visibleForTesting
void setNetworkOnline(bool online) => networkOnline.value = online;
