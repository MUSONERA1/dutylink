// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'DutyLink';

  @override
  String get tabChats => 'Chats';

  @override
  String get tabDuties => 'My Duties';

  @override
  String get tabGroups => 'Groups';

  @override
  String get tabSettings => 'Settings';

  @override
  String get placeholderChats =>
      'Your group and direct chats will appear here.';

  @override
  String get placeholderDuties => 'Your upcoming duties will appear here.';

  @override
  String get placeholderGroups => 'Your groups will appear here.';

  @override
  String get placeholderSettings =>
      'Account, notifications and language settings will appear here.';

  @override
  String get apiChecking => 'Checking API…';

  @override
  String get apiConnected => 'API connected';

  @override
  String get apiUnreachable => 'API unreachable';

  @override
  String get apiRetry => 'Retry';

  @override
  String get notConfiguredTitle => 'Supabase is not configured';

  @override
  String get notConfiguredBody =>
      'Copy env.example.json to env.json, fill in your project URL and anon key, then run with --dart-define-from-file=env.json.';
}
