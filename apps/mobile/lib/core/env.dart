/// Build-time configuration, passed with `--dart-define-from-file=env.json`.
/// Only the public anon/publishable key belongs here, never the service_role key.
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured =>
      supabaseUrl.startsWith('https://') &&
      !supabaseUrl.contains('YOUR-PROJECT-REF') &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseAnonKey.startsWith('YOUR-');
}
