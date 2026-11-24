import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'DutyLink'**
  String get appName;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @tabChats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get tabChats;

  /// No description provided for @tabCommunities.
  ///
  /// In en, this message translates to:
  /// **'Communities'**
  String get tabCommunities;

  /// No description provided for @tabDuties.
  ///
  /// In en, this message translates to:
  /// **'My Duties & Tasks'**
  String get tabDuties;

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// No description provided for @placeholderChats.
  ///
  /// In en, this message translates to:
  /// **'Your group and direct chats will appear here.'**
  String get placeholderChats;

  /// No description provided for @placeholderCommunities.
  ///
  /// In en, this message translates to:
  /// **'Your communities will appear here.'**
  String get placeholderCommunities;

  /// No description provided for @placeholderDuties.
  ///
  /// In en, this message translates to:
  /// **'Your upcoming duties and tasks will appear here.'**
  String get placeholderDuties;

  /// No description provided for @apiChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking API…'**
  String get apiChecking;

  /// No description provided for @apiConnected.
  ///
  /// In en, this message translates to:
  /// **'API connected'**
  String get apiConnected;

  /// No description provided for @apiUnreachable.
  ///
  /// In en, this message translates to:
  /// **'API unreachable'**
  String get apiUnreachable;

  /// No description provided for @apiRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get apiRetry;

  /// No description provided for @notConfiguredTitle.
  ///
  /// In en, this message translates to:
  /// **'Supabase is not configured'**
  String get notConfiguredTitle;

  /// No description provided for @notConfiguredBody.
  ///
  /// In en, this message translates to:
  /// **'Copy env.example.json to env.json, fill in your project URL and anon key, then run with --dart-define-from-file=env.json.'**
  String get notConfiguredBody;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to DutyLink'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Plan duties, share schedules and chat with your team, all in one place.'**
  String get welcomeBody;

  /// No description provided for @welcomeContinue.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get welcomeContinue;

  /// No description provided for @phoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Your phone number'**
  String get phoneTitle;

  /// No description provided for @phoneBody.
  ///
  /// In en, this message translates to:
  /// **'We will send you a 6-digit code to verify your number.'**
  String get phoneBody;

  /// No description provided for @phoneCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get phoneCountry;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumber;

  /// No description provided for @phoneContinue.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get phoneContinue;

  /// No description provided for @phoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number for the selected country.'**
  String get phoneInvalid;

  /// No description provided for @phoneSearchCountry.
  ///
  /// In en, this message translates to:
  /// **'Search country'**
  String get phoneSearchCountry;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get otpTitle;

  /// No description provided for @otpSentTo.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {phone}'**
  String otpSentTo(String phone);

  /// No description provided for @otpVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get otpVerify;

  /// No description provided for @otpResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {seconds}s'**
  String otpResendIn(int seconds);

  /// No description provided for @otpResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get otpResend;

  /// No description provided for @otpChangeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get otpChangeNumber;

  /// No description provided for @otpResent.
  ///
  /// In en, this message translates to:
  /// **'A new code was sent.'**
  String get otpResent;

  /// No description provided for @authWrongCode.
  ///
  /// In en, this message translates to:
  /// **'Wrong or expired code. Please try again.'**
  String get authWrongCode;

  /// No description provided for @authTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many codes requested. Please wait a while and try again.'**
  String get authTooMany;

  /// No description provided for @authNotEnabled.
  ///
  /// In en, this message translates to:
  /// **'Phone login is not enabled for this project yet.'**
  String get authNotEnabled;

  /// No description provided for @authNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check your internet connection.'**
  String get authNetwork;

  /// No description provided for @authGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get authGeneric;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your profile'**
  String get profileTitle;

  /// No description provided for @profileEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profileEditTitle;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get profileName;

  /// No description provided for @profileAbout.
  ///
  /// In en, this message translates to:
  /// **'About (optional)'**
  String get profileAbout;

  /// No description provided for @profileAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get profileAddPhoto;

  /// No description provided for @profileChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get profileChangePhoto;

  /// No description provided for @profileSave.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get profileSave;

  /// No description provided for @profileSaveEdit.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get profileSaveEdit;

  /// No description provided for @profileNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name.'**
  String get profileNameRequired;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved'**
  String get profileSaved;

  /// No description provided for @profileLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your profile.'**
  String get profileLoadFailed;

  /// No description provided for @contactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Find your colleagues'**
  String get contactsTitle;

  /// No description provided for @contactsBody.
  ///
  /// In en, this message translates to:
  /// **'DutyLink can check your contacts to show who already uses the app. Phone numbers are only used for this check and are never stored.'**
  String get contactsBody;

  /// No description provided for @contactsAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow access to contacts'**
  String get contactsAllow;

  /// No description provided for @contactsSkip.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get contactsSkip;

  /// No description provided for @contactsOnTitle.
  ///
  /// In en, this message translates to:
  /// **'Contacts on DutyLink'**
  String get contactsOnTitle;

  /// No description provided for @contactsEmpty.
  ///
  /// In en, this message translates to:
  /// **'None of your contacts are on DutyLink yet.'**
  String get contactsEmpty;

  /// No description provided for @contactsNoPermission.
  ///
  /// In en, this message translates to:
  /// **'Allow access to your contacts to see who is on DutyLink.'**
  String get contactsNoPermission;

  /// No description provided for @contactsRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get contactsRefresh;

  /// No description provided for @contactsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check your contacts. Please try again.'**
  String get contactsFailed;

  /// No description provided for @contactsBlock.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get contactsBlock;

  /// No description provided for @contactsBlocked.
  ///
  /// In en, this message translates to:
  /// **'{name} was blocked'**
  String contactsBlocked(String name);

  /// No description provided for @settingsEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get settingsEditProfile;

  /// No description provided for @settingsContacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts on DutyLink'**
  String get settingsContacts;

  /// No description provided for @settingsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked users'**
  String get settingsBlocked;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageValue.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageValue;

  /// No description provided for @settingsPush.
  ///
  /// In en, this message translates to:
  /// **'Push notifications'**
  String get settingsPush;

  /// No description provided for @settingsPushDev.
  ///
  /// In en, this message translates to:
  /// **'Development mode (Firebase is not configured)'**
  String get settingsPushDev;

  /// No description provided for @settingsSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsSignOut;

  /// No description provided for @settingsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get settingsDelete;

  /// No description provided for @settingsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get settingsDeleteTitle;

  /// No description provided for @settingsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Your name, photo and phone number are removed. Your past duties stay in your groups as \"Former member\". This cannot be undone.'**
  String get settingsDeleteBody;

  /// No description provided for @settingsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get settingsDeleteConfirm;

  /// No description provided for @settingsDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the account. Please try again.'**
  String get settingsDeleteFailed;

  /// No description provided for @blockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked users'**
  String get blockedTitle;

  /// No description provided for @blockedEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have not blocked anyone.'**
  String get blockedEmpty;

  /// No description provided for @unblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblock;

  /// No description provided for @splashRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get splashRetry;

  /// No description provided for @splashFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your account.'**
  String get splashFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
