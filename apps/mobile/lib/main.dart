import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/env.dart';
import 'core/offline.dart';
import 'core/offline_http.dart';
import 'core/rw_dates.dart';
import 'core/secure_local_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  addKinyarwandaDates();

  // One store for the whole app: what the screens read is kept in it, so they open offline.
  final store = defaultOfflineStore();
  if (Env.isConfigured) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
      authOptions: FlutterAuthClientOptions(localStorage: SecureLocalStorage()),
      httpClient: OfflineHttpClient(http.Client(), store),
    );
  }

  runApp(
    ProviderScope(
      overrides: [offlineStoreProvider.overrideWithValue(store)],
      child: const DutyLinkApp(),
    ),
  );
}
