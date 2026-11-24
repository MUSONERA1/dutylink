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
  String get cancel => 'Cancel';

  @override
  String get tabChats => 'Chats';

  @override
  String get tabCommunities => 'Communities';

  @override
  String get tabDuties => 'My Duties & Tasks';

  @override
  String get tabSettings => 'Settings';

  @override
  String get placeholderChats =>
      'Your group and direct chats will appear here.';

  @override
  String get placeholderCommunities => 'Your communities will appear here.';

  @override
  String get placeholderDuties =>
      'Your upcoming duties and tasks will appear here.';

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

  @override
  String get welcomeTitle => 'Welcome to DutyLink';

  @override
  String get welcomeBody =>
      'Plan duties, share schedules and chat with your team, all in one place.';

  @override
  String get welcomeContinue => 'Get started';

  @override
  String get phoneTitle => 'Your phone number';

  @override
  String get phoneBody =>
      'We will send you a 6-digit code to verify your number.';

  @override
  String get phoneCountry => 'Country';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get phoneContinue => 'Send code';

  @override
  String get phoneInvalid =>
      'Enter a valid phone number for the selected country.';

  @override
  String get phoneSearchCountry => 'Search country';

  @override
  String get otpTitle => 'Enter the code';

  @override
  String otpSentTo(String phone) {
    return 'We sent a 6-digit code to $phone';
  }

  @override
  String get otpVerify => 'Verify';

  @override
  String otpResendIn(int seconds) {
    return 'Resend code in ${seconds}s';
  }

  @override
  String get otpResend => 'Resend code';

  @override
  String get otpChangeNumber => 'Change number';

  @override
  String get otpResent => 'A new code was sent.';

  @override
  String get authWrongCode => 'Wrong or expired code. Please try again.';

  @override
  String get authTooMany =>
      'Too many codes requested. Please wait a while and try again.';

  @override
  String get authNotEnabled =>
      'Phone login is not enabled for this project yet.';

  @override
  String get authNetwork =>
      'Could not reach the server. Check your internet connection.';

  @override
  String get authGeneric => 'Something went wrong. Please try again.';

  @override
  String get profileTitle => 'Set up your profile';

  @override
  String get profileEditTitle => 'Edit profile';

  @override
  String get profileName => 'Your name';

  @override
  String get profileAbout => 'About (optional)';

  @override
  String get profileAddPhoto => 'Add photo';

  @override
  String get profileChangePhoto => 'Change photo';

  @override
  String get profileSave => 'Continue';

  @override
  String get profileSaveEdit => 'Save';

  @override
  String get profileNameRequired => 'Please enter your name.';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get profileLoadFailed => 'Could not load your profile.';

  @override
  String get contactsTitle => 'Find your colleagues';

  @override
  String get contactsBody =>
      'DutyLink can check your contacts to show who already uses the app. Phone numbers are only used for this check and are never stored.';

  @override
  String get contactsAllow => 'Allow access to contacts';

  @override
  String get contactsSkip => 'Not now';

  @override
  String get contactsOnTitle => 'Contacts on DutyLink';

  @override
  String get contactsEmpty => 'None of your contacts are on DutyLink yet.';

  @override
  String get contactsNoPermission =>
      'Allow access to your contacts to see who is on DutyLink.';

  @override
  String get contactsRefresh => 'Refresh';

  @override
  String get contactsFailed =>
      'Could not check your contacts. Please try again.';

  @override
  String get contactsBlock => 'Block';

  @override
  String contactsBlocked(String name) {
    return '$name was blocked';
  }

  @override
  String get settingsEditProfile => 'Edit profile';

  @override
  String get settingsContacts => 'Contacts on DutyLink';

  @override
  String get settingsBlocked => 'Blocked users';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageValue => 'English';

  @override
  String get settingsPush => 'Push notifications';

  @override
  String get settingsPushDev => 'Development mode (Firebase is not configured)';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get settingsDelete => 'Delete account';

  @override
  String get settingsDeleteTitle => 'Delete your account?';

  @override
  String get settingsDeleteBody =>
      'Your name, photo and phone number are removed. Your past duties stay in your groups as \"Former member\". This cannot be undone.';

  @override
  String get settingsDeleteConfirm => 'Delete';

  @override
  String get settingsDeleteFailed =>
      'Could not delete the account. Please try again.';

  @override
  String get blockedTitle => 'Blocked users';

  @override
  String get blockedEmpty => 'You have not blocked anyone.';

  @override
  String get unblock => 'Unblock';

  @override
  String get splashRetry => 'Retry';

  @override
  String get splashFailed => 'Could not load your account.';
}
