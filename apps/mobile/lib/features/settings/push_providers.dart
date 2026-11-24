import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/push/push_service.dart';
import '../../core/supabase_providers.dart';

/// Swap this for a Firebase-backed [PushService] once the owner adds the
/// Firebase config files (see docs/PROGRESS.md, "Needs from human").
final pushServiceProvider = Provider<PushService>(
  (ref) => LoggingPushService(),
);

/// Registers this device's push token with the server (no-op without Firebase).
final deviceRegistrationProvider = FutureProvider<void>((ref) async {
  final token = await ref.watch(pushServiceProvider).obtainToken();
  if (token == null) return;
  final client = ref.watch(supabaseClientProvider);
  try {
    await client.rpc(
      'register_device',
      params: {'p_token': token, 'p_platform': 'android'},
    );
  } on PostgrestException {
    // Registration is best effort; it is retried on the next app start.
  }
});
