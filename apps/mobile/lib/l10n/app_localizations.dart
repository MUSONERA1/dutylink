import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_rw.dart';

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
    Locale('rw'),
  ];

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
  /// **'Duties & Tasks'**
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

  /// No description provided for @authInvalidLogin.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password.'**
  String get authInvalidLogin;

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

  /// No description provided for @devSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Developer sign-in (debug builds only)'**
  String get devSignInTitle;

  /// No description provided for @devEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get devEmail;

  /// No description provided for @devPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get devPassword;

  /// No description provided for @devSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get devSignIn;

  /// No description provided for @errorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to do that.'**
  String get errorForbidden;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @groupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your groups'**
  String get groupsTitle;

  /// No description provided for @groupsEmpty.
  ///
  /// In en, this message translates to:
  /// **'You are not in any group yet. Create one, or ask a group admin to invite you.'**
  String get groupsEmpty;

  /// No description provided for @groupsNew.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get groupsNew;

  /// No description provided for @groupsJoinWithLink.
  ///
  /// In en, this message translates to:
  /// **'Join a group (QR code or link)'**
  String get groupsJoinWithLink;

  /// No description provided for @groupsInvitations.
  ///
  /// In en, this message translates to:
  /// **'Invitations'**
  String get groupsInvitations;

  /// No description provided for @groupMemberCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String groupMemberCount(int count);

  /// No description provided for @createGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get createGroupTitle;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get groupName;

  /// No description provided for @groupDescription.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get groupDescription;

  /// No description provided for @groupTimezone.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get groupTimezone;

  /// No description provided for @groupCreate.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get groupCreate;

  /// No description provided for @groupNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a group name.'**
  String get groupNameRequired;

  /// No description provided for @groupAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add group photo'**
  String get groupAddPhoto;

  /// No description provided for @groupMembers.
  ///
  /// In en, this message translates to:
  /// **'Members ({count})'**
  String groupMembers(int count);

  /// No description provided for @groupAdminLabel.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get groupAdminLabel;

  /// No description provided for @groupInviteContacts.
  ///
  /// In en, this message translates to:
  /// **'Invite from contacts'**
  String get groupInviteContacts;

  /// No description provided for @groupInviteLink.
  ///
  /// In en, this message translates to:
  /// **'Invite link / QR code'**
  String get groupInviteLink;

  /// No description provided for @groupJoinRequests.
  ///
  /// In en, this message translates to:
  /// **'Join requests'**
  String get groupJoinRequests;

  /// No description provided for @groupLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get groupLeave;

  /// No description provided for @groupLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this group?'**
  String get groupLeaveTitle;

  /// No description provided for @groupLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'You will lose access to its schedules and chat.'**
  String get groupLeaveBody;

  /// No description provided for @groupLeaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get groupLeaveConfirm;

  /// No description provided for @groupAdminMustTransfer.
  ///
  /// In en, this message translates to:
  /// **'You are the admin. Make another member the admin before you leave.'**
  String get groupAdminMustTransfer;

  /// No description provided for @groupTransferAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get groupTransferAdmin;

  /// No description provided for @groupTransferTitle.
  ///
  /// In en, this message translates to:
  /// **'Make {name} the admin?'**
  String groupTransferTitle(String name);

  /// No description provided for @groupTransferBody.
  ///
  /// In en, this message translates to:
  /// **'They will manage this group. You stay a member.'**
  String get groupTransferBody;

  /// No description provided for @groupTransferConfirm.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get groupTransferConfirm;

  /// No description provided for @groupRemoveMember.
  ///
  /// In en, this message translates to:
  /// **'Remove from group'**
  String get groupRemoveMember;

  /// No description provided for @groupRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String groupRemoveTitle(String name);

  /// No description provided for @groupRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'They lose access to the group immediately.'**
  String get groupRemoveBody;

  /// No description provided for @groupRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get groupRemoveConfirm;

  /// No description provided for @inviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite from contacts'**
  String get inviteTitle;

  /// No description provided for @inviteNone.
  ///
  /// In en, this message translates to:
  /// **'None of your contacts on DutyLink can be invited right now.'**
  String get inviteNone;

  /// No description provided for @inviteSend.
  ///
  /// In en, this message translates to:
  /// **'Invite ({count})'**
  String inviteSend(int count);

  /// No description provided for @inviteSent.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 invitation sent} other{{count} invitations sent}}'**
  String inviteSent(int count);

  /// No description provided for @inviteNoneSent.
  ///
  /// In en, this message translates to:
  /// **'No invitation was sent.'**
  String get inviteNoneSent;

  /// No description provided for @linkTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite link'**
  String get linkTitle;

  /// No description provided for @linkBody.
  ///
  /// In en, this message translates to:
  /// **'Anyone with this link can ask to join. You approve every request.'**
  String get linkBody;

  /// No description provided for @linkCreate.
  ///
  /// In en, this message translates to:
  /// **'Create link'**
  String get linkCreate;

  /// No description provided for @linkNew.
  ///
  /// In en, this message translates to:
  /// **'New link (the old one stops working)'**
  String get linkNew;

  /// No description provided for @linkRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke link'**
  String get linkRevoke;

  /// No description provided for @linkCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get linkCopy;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// No description provided for @linkNone.
  ///
  /// In en, this message translates to:
  /// **'There is no active link.'**
  String get linkNone;

  /// No description provided for @requestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Join requests'**
  String get requestsTitle;

  /// No description provided for @requestsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No pending requests.'**
  String get requestsEmpty;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @invitationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Invitations'**
  String get invitationsTitle;

  /// No description provided for @invitationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have no pending invitations.'**
  String get invitationsEmpty;

  /// No description provided for @invitationFrom.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you'**
  String invitationFrom(String name);

  /// No description provided for @invitationExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String invitationExpires(String date);

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @joinTitle.
  ///
  /// In en, this message translates to:
  /// **'Join a group'**
  String get joinTitle;

  /// No description provided for @joinBody.
  ///
  /// In en, this message translates to:
  /// **'Ask the group\'s admin for its QR code or invite link. Joining is a request: you join once the admin accepts it.'**
  String get joinBody;

  /// No description provided for @joinField.
  ///
  /// In en, this message translates to:
  /// **'Invite link'**
  String get joinField;

  /// No description provided for @joinSend.
  ///
  /// In en, this message translates to:
  /// **'Send my request'**
  String get joinSend;

  /// No description provided for @joinSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. The group admin will review it.'**
  String get joinSent;

  /// No description provided for @joinInvalid.
  ///
  /// In en, this message translates to:
  /// **'That link is not valid.'**
  String get joinInvalid;

  /// No description provided for @permManageMembers.
  ///
  /// In en, this message translates to:
  /// **'Can add, remove and rank members'**
  String get permManageMembers;

  /// No description provided for @permManageRoles.
  ///
  /// In en, this message translates to:
  /// **'Can create and assign leader roles'**
  String get permManageRoles;

  /// No description provided for @permManageDuties.
  ///
  /// In en, this message translates to:
  /// **'Can create duties, posts and shifts'**
  String get permManageDuties;

  /// No description provided for @permSchedule.
  ///
  /// In en, this message translates to:
  /// **'Can build and share schedules'**
  String get permSchedule;

  /// No description provided for @permManageTasks.
  ///
  /// In en, this message translates to:
  /// **'Can create and assign tasks'**
  String get permManageTasks;

  /// No description provided for @permHandleRequests.
  ///
  /// In en, this message translates to:
  /// **'Can approve sick, break and swap requests'**
  String get permHandleRequests;

  /// No description provided for @permViewStats.
  ///
  /// In en, this message translates to:
  /// **'Can see member statistics'**
  String get permViewStats;

  /// No description provided for @permJointSchedule.
  ///
  /// In en, this message translates to:
  /// **'Can set up joint duties with other groups'**
  String get permJointSchedule;

  /// No description provided for @permManageGroupSettings.
  ///
  /// In en, this message translates to:
  /// **'Can change group settings'**
  String get permManageGroupSettings;

  /// No description provided for @rolesTitle.
  ///
  /// In en, this message translates to:
  /// **'Leaders & roles'**
  String get rolesTitle;

  /// No description provided for @rolesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No leader roles yet. Create one, for example Leader 1 for the scheduler.'**
  String get rolesEmpty;

  /// No description provided for @roleNew.
  ///
  /// In en, this message translates to:
  /// **'New role'**
  String get roleNew;

  /// No description provided for @roleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit role'**
  String get roleEdit;

  /// No description provided for @roleName.
  ///
  /// In en, this message translates to:
  /// **'Role name (for example Leader 1)'**
  String get roleName;

  /// No description provided for @roleNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a role name.'**
  String get roleNameRequired;

  /// No description provided for @roleRank.
  ///
  /// In en, this message translates to:
  /// **'Rank (1 is the highest)'**
  String get roleRank;

  /// No description provided for @roleRankInvalid.
  ///
  /// In en, this message translates to:
  /// **'Rank must be a number from 1 to 99.'**
  String get roleRankInvalid;

  /// No description provided for @roleResponsibilities.
  ///
  /// In en, this message translates to:
  /// **'Responsibilities'**
  String get roleResponsibilities;

  /// No description provided for @roleSave.
  ///
  /// In en, this message translates to:
  /// **'Save role'**
  String get roleSave;

  /// No description provided for @roleDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete role'**
  String get roleDelete;

  /// No description provided for @roleDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String roleDeleteTitle(String name);

  /// No description provided for @roleDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'People with this role become normal members and lose its responsibilities immediately.'**
  String get roleDeleteBody;

  /// No description provided for @roleMembers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No one} =1{1 person} other{{count} people}}'**
  String roleMembers(int count);

  /// No description provided for @roleRankLabel.
  ///
  /// In en, this message translates to:
  /// **'Rank {rank}'**
  String roleRankLabel(int rank);

  /// No description provided for @roleResponsibilityCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No responsibilities} =1{1 responsibility} other{{count} responsibilities}}'**
  String roleResponsibilityCount(int count);

  /// No description provided for @memberSetRole.
  ///
  /// In en, this message translates to:
  /// **'Role and rank'**
  String get memberSetRole;

  /// No description provided for @memberRole.
  ///
  /// In en, this message translates to:
  /// **'Leader role'**
  String get memberRole;

  /// No description provided for @memberNoRole.
  ///
  /// In en, this message translates to:
  /// **'No role (normal member)'**
  String get memberNoRole;

  /// No description provided for @memberRankTitle.
  ///
  /// In en, this message translates to:
  /// **'Rank or title (for example Sergeant)'**
  String get memberRankTitle;

  /// No description provided for @memberTags.
  ///
  /// In en, this message translates to:
  /// **'Qualifications, separated by commas (for example Armed, Driver)'**
  String get memberTags;

  /// No description provided for @memberSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get memberSave;

  /// No description provided for @memberSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get memberSaved;

  /// No description provided for @settingsGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Group settings'**
  String get settingsGroupTitle;

  /// No description provided for @settingsGroupMenu.
  ///
  /// In en, this message translates to:
  /// **'Group settings'**
  String get settingsGroupMenu;

  /// No description provided for @settingsRestHours.
  ///
  /// In en, this message translates to:
  /// **'Minimum rest between shifts (hours)'**
  String get settingsRestHours;

  /// No description provided for @settingsMaxPerDay.
  ///
  /// In en, this message translates to:
  /// **'Maximum shifts per day'**
  String get settingsMaxPerDay;

  /// No description provided for @settingsMaxPerWeek.
  ///
  /// In en, this message translates to:
  /// **'Maximum shifts per week'**
  String get settingsMaxPerWeek;

  /// No description provided for @settingsAdminsOnlyChat.
  ///
  /// In en, this message translates to:
  /// **'Only the admin and leaders can send messages'**
  String get settingsAdminsOnlyChat;

  /// No description provided for @settingsSave.
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get settingsSave;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved'**
  String get settingsSaved;

  /// No description provided for @sectionMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get sectionMembers;

  /// No description provided for @sectionManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get sectionManage;

  /// No description provided for @sectionPlanning.
  ///
  /// In en, this message translates to:
  /// **'Duties and tasks'**
  String get sectionPlanning;

  /// No description provided for @sectionAdminTools.
  ///
  /// In en, this message translates to:
  /// **'Admin tools'**
  String get sectionAdminTools;

  /// No description provided for @soonBadge.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get soonBadge;

  /// No description provided for @comingSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoonTitle;

  /// No description provided for @comingSoonBody.
  ///
  /// In en, this message translates to:
  /// **'This part of DutyLink is built in a later step.'**
  String get comingSoonBody;

  /// No description provided for @tileDuties.
  ///
  /// In en, this message translates to:
  /// **'Duties'**
  String get tileDuties;

  /// No description provided for @tileSchedules.
  ///
  /// In en, this message translates to:
  /// **'Schedules'**
  String get tileSchedules;

  /// No description provided for @tileTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tileTasks;

  /// No description provided for @tileRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get tileRequests;

  /// No description provided for @tileStats.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get tileStats;

  /// No description provided for @tileShareDuty.
  ///
  /// In en, this message translates to:
  /// **'Share duty with code'**
  String get tileShareDuty;

  /// No description provided for @tileGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get tileGroups;

  /// No description provided for @tileDirectory.
  ///
  /// In en, this message translates to:
  /// **'Directory'**
  String get tileDirectory;

  /// No description provided for @tileAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get tileAnnouncements;

  /// No description provided for @tileOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get tileOverview;

  /// No description provided for @tileJoint.
  ///
  /// In en, this message translates to:
  /// **'Joint duties'**
  String get tileJoint;

  /// No description provided for @tileAddGroup.
  ///
  /// In en, this message translates to:
  /// **'Add a group'**
  String get tileAddGroup;

  /// No description provided for @tileLinkGroup.
  ///
  /// In en, this message translates to:
  /// **'Link an existing group'**
  String get tileLinkGroup;

  /// No description provided for @tileCoAdmins.
  ///
  /// In en, this message translates to:
  /// **'Community admins'**
  String get tileCoAdmins;

  /// No description provided for @tileCommunitySettings.
  ///
  /// In en, this message translates to:
  /// **'Community settings'**
  String get tileCommunitySettings;

  /// No description provided for @tileArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive community'**
  String get tileArchive;

  /// No description provided for @communitiesEmpty.
  ///
  /// In en, this message translates to:
  /// **'You are not part of any community yet. Create one for your organisation.'**
  String get communitiesEmpty;

  /// No description provided for @communityNew.
  ///
  /// In en, this message translates to:
  /// **'New community'**
  String get communityNew;

  /// No description provided for @communityName.
  ///
  /// In en, this message translates to:
  /// **'Community name'**
  String get communityName;

  /// No description provided for @communityDescription.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get communityDescription;

  /// No description provided for @communityNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a community name.'**
  String get communityNameRequired;

  /// No description provided for @communityCreate.
  ///
  /// In en, this message translates to:
  /// **'Create community'**
  String get communityCreate;

  /// No description provided for @communityAdminLabel.
  ///
  /// In en, this message translates to:
  /// **'Community admin'**
  String get communityAdminLabel;

  /// No description provided for @communityArchivedLabel.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get communityArchivedLabel;

  /// No description provided for @communityGroupsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 group} other{{count} groups}}'**
  String communityGroupsCount(int count);

  /// No description provided for @communityPeopleCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person} other{{count} people}}'**
  String communityPeopleCount(int count);

  /// No description provided for @communitySettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Community settings'**
  String get communitySettingsTitle;

  /// No description provided for @communitySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get communitySaved;

  /// No description provided for @communityArchiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive {name}?'**
  String communityArchiveTitle(String name);

  /// No description provided for @communityArchiveBody.
  ///
  /// In en, this message translates to:
  /// **'It becomes read-only. This cannot be undone here.'**
  String get communityArchiveBody;

  /// No description provided for @communityArchiveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get communityArchiveConfirm;

  /// No description provided for @communityGroupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get communityGroupsTitle;

  /// No description provided for @notAMember.
  ///
  /// In en, this message translates to:
  /// **'Not a member'**
  String get notAMember;

  /// No description provided for @groupAdminName.
  ///
  /// In en, this message translates to:
  /// **'Admin: {name}'**
  String groupAdminName(String name);

  /// No description provided for @changeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Change admin'**
  String get changeAdmin;

  /// No description provided for @removeFromCommunity.
  ///
  /// In en, this message translates to:
  /// **'Remove from community'**
  String get removeFromCommunity;

  /// No description provided for @removeFromCommunityTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from the community?'**
  String removeFromCommunityTitle(String name);

  /// No description provided for @removeFromCommunityBody.
  ///
  /// In en, this message translates to:
  /// **'The group keeps its members and becomes a standalone group.'**
  String get removeFromCommunityBody;

  /// No description provided for @adminChangeRequested.
  ///
  /// In en, this message translates to:
  /// **'Request sent. The new admin must accept.'**
  String get adminChangeRequested;

  /// No description provided for @directoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Directory'**
  String get directoryTitle;

  /// No description provided for @directorySearch.
  ///
  /// In en, this message translates to:
  /// **'Search people'**
  String get directorySearch;

  /// No description provided for @directoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No one found.'**
  String get directoryEmpty;

  /// No description provided for @addGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a group'**
  String get addGroupTitle;

  /// No description provided for @addGroupAdmin.
  ///
  /// In en, this message translates to:
  /// **'Group admin'**
  String get addGroupAdmin;

  /// No description provided for @addGroupAdminSelf.
  ///
  /// In en, this message translates to:
  /// **'Me (I will run the group)'**
  String get addGroupAdminSelf;

  /// No description provided for @addGroupAdminNote.
  ///
  /// In en, this message translates to:
  /// **'The person you choose is asked to accept. Until then you run the group.'**
  String get addGroupAdminNote;

  /// No description provided for @pickPersonTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a person'**
  String get pickPersonTitle;

  /// No description provided for @linksTitle.
  ///
  /// In en, this message translates to:
  /// **'Link an existing group'**
  String get linksTitle;

  /// No description provided for @linkCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Community code'**
  String get linkCodeTitle;

  /// No description provided for @linkCodeBody.
  ///
  /// In en, this message translates to:
  /// **'Give this code to the admin of a group. They enter it in their group to ask to join.'**
  String get linkCodeBody;

  /// No description provided for @linkInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite a group'**
  String get linkInviteTitle;

  /// No description provided for @linkInviteBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the invite code of the group (it is on the group\'s \"Invite link\" screen).'**
  String get linkInviteBody;

  /// No description provided for @linkInviteField.
  ///
  /// In en, this message translates to:
  /// **'Group invite code'**
  String get linkInviteField;

  /// No description provided for @linkInviteSend.
  ///
  /// In en, this message translates to:
  /// **'Send invitation'**
  String get linkInviteSend;

  /// No description provided for @linkInviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent. The group admin must accept.'**
  String get linkInviteSent;

  /// No description provided for @linkRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Requests from groups'**
  String get linkRequestsTitle;

  /// No description provided for @linkRequestsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No pending requests.'**
  String get linkRequestsEmpty;

  /// No description provided for @linkRequestFrom.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to join'**
  String linkRequestFrom(String name);

  /// No description provided for @linkInvitedGroup.
  ///
  /// In en, this message translates to:
  /// **'{name} (invited)'**
  String linkInvitedGroup(String name);

  /// No description provided for @coAdminsTitle.
  ///
  /// In en, this message translates to:
  /// **'Community admins'**
  String get coAdminsTitle;

  /// No description provided for @coAdminCreator.
  ///
  /// In en, this message translates to:
  /// **'Creator'**
  String get coAdminCreator;

  /// No description provided for @coAdminAdd.
  ///
  /// In en, this message translates to:
  /// **'Add an admin'**
  String get coAdminAdd;

  /// No description provided for @coAdminRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove admin'**
  String get coAdminRemove;

  /// No description provided for @partOfCommunity.
  ///
  /// In en, this message translates to:
  /// **'Part of {name}'**
  String partOfCommunity(String name);

  /// No description provided for @leaveCommunity.
  ///
  /// In en, this message translates to:
  /// **'Leave community'**
  String get leaveCommunity;

  /// No description provided for @leaveCommunityTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave {name}?'**
  String leaveCommunityTitle(String name);

  /// No description provided for @leaveCommunityBody.
  ///
  /// In en, this message translates to:
  /// **'Your group becomes a standalone group. Nothing is deleted.'**
  String get leaveCommunityBody;

  /// No description provided for @joinCommunity.
  ///
  /// In en, this message translates to:
  /// **'Join a community'**
  String get joinCommunity;

  /// No description provided for @joinCommunityBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the community code its admin gave you. The community admin will review your request.'**
  String get joinCommunityBody;

  /// No description provided for @joinCommunityField.
  ///
  /// In en, this message translates to:
  /// **'Community code'**
  String get joinCommunityField;

  /// No description provided for @joinCommunitySend.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get joinCommunitySend;

  /// No description provided for @joinCommunitySent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. The community admin will review it.'**
  String get joinCommunitySent;

  /// No description provided for @invitationsAdminRequests.
  ///
  /// In en, this message translates to:
  /// **'Group admin requests'**
  String get invitationsAdminRequests;

  /// No description provided for @invitationsCommunityInvites.
  ///
  /// In en, this message translates to:
  /// **'Community invitations'**
  String get invitationsCommunityInvites;

  /// No description provided for @assignmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin of {group}'**
  String assignmentTitle(String group);

  /// No description provided for @assignmentBody.
  ///
  /// In en, this message translates to:
  /// **'{name} asked you to administer this group in {community}.'**
  String assignmentBody(String name, String community);

  /// No description provided for @communityInviteBody.
  ///
  /// In en, this message translates to:
  /// **'{community} invited your group to join.'**
  String communityInviteBody(String community);

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'This could not be found.'**
  String get errorNotFound;

  /// No description provided for @groupTileMembers.
  ///
  /// In en, this message translates to:
  /// **'Invite and members'**
  String get groupTileMembers;

  /// No description provided for @groupTileRoles.
  ///
  /// In en, this message translates to:
  /// **'Leaders & roles'**
  String get groupTileRoles;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @dutyNew.
  ///
  /// In en, this message translates to:
  /// **'New duty'**
  String get dutyNew;

  /// No description provided for @dutyEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit duty'**
  String get dutyEdit;

  /// No description provided for @dutyDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete duty'**
  String get dutyDelete;

  /// No description provided for @dutyName.
  ///
  /// In en, this message translates to:
  /// **'Duty name'**
  String get dutyName;

  /// No description provided for @dutyNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the duty.'**
  String get dutyNameRequired;

  /// No description provided for @dutyDescription.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get dutyDescription;

  /// No description provided for @dutyColor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get dutyColor;

  /// No description provided for @dutyFrom.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get dutyFrom;

  /// No description provided for @dutyUntil.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get dutyUntil;

  /// No description provided for @dutyAnyTime.
  ///
  /// In en, this message translates to:
  /// **'No start date'**
  String get dutyAnyTime;

  /// No description provided for @dutyDisabled.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get dutyDisabled;

  /// No description provided for @dutyJoint.
  ///
  /// In en, this message translates to:
  /// **'Joint'**
  String get dutyJoint;

  /// No description provided for @dutyPostCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No posts} =1{1 post} other{{count} posts}}'**
  String dutyPostCount(int count);

  /// No description provided for @dutiesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No duties have been set up yet.'**
  String get dutiesEmpty;

  /// No description provided for @dutiesEmptyAdmin.
  ///
  /// In en, this message translates to:
  /// **'No duties yet. Create a duty (for example \"Station Security\"), then add its posts and shifts once. Every schedule reuses them.'**
  String get dutiesEmptyAdmin;

  /// No description provided for @dutyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String dutyDeleteTitle(String name);

  /// No description provided for @dutyDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The duty, its posts and shifts are removed. Pause it instead if you may need it again.'**
  String get dutyDeleteBody;

  /// No description provided for @postNew.
  ///
  /// In en, this message translates to:
  /// **'New post'**
  String get postNew;

  /// No description provided for @postEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit post'**
  String get postEdit;

  /// No description provided for @postName.
  ///
  /// In en, this message translates to:
  /// **'Post name'**
  String get postName;

  /// No description provided for @postNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the post.'**
  String get postNameRequired;

  /// No description provided for @postLocation.
  ///
  /// In en, this message translates to:
  /// **'Place (optional)'**
  String get postLocation;

  /// No description provided for @postsEmpty.
  ///
  /// In en, this message translates to:
  /// **'This duty has no posts yet.'**
  String get postsEmpty;

  /// No description provided for @postsEmptyAdmin.
  ///
  /// In en, this message translates to:
  /// **'No posts yet. Add a post, for example \"Main Gate\", then give it shifts.'**
  String get postsEmptyAdmin;

  /// No description provided for @postCreatedAddShifts.
  ///
  /// In en, this message translates to:
  /// **'Post created. Now add its shifts.'**
  String get postCreatedAddShifts;

  /// No description provided for @postDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String postDeleteTitle(String name);

  /// No description provided for @postDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The post and its shifts are removed.'**
  String get postDeleteBody;

  /// No description provided for @postWho.
  ///
  /// In en, this message translates to:
  /// **'Who can be put on this post'**
  String get postWho;

  /// No description provided for @postWhoEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get postWhoEveryone;

  /// No description provided for @postWhoMembers.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get postWhoMembers;

  /// No description provided for @postWhoTags.
  ///
  /// In en, this message translates to:
  /// **'With tag'**
  String get postWhoTags;

  /// No description provided for @postWhoTagsHint.
  ///
  /// In en, this message translates to:
  /// **'Qualification tags'**
  String get postWhoTagsHint;

  /// No description provided for @postWhoTagsHelp.
  ///
  /// In en, this message translates to:
  /// **'Separate with commas, for example Armed, Driver'**
  String get postWhoTagsHelp;

  /// No description provided for @shiftsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shifts'**
  String get shiftsTitle;

  /// No description provided for @shiftsNone.
  ///
  /// In en, this message translates to:
  /// **'No shifts yet.'**
  String get shiftsNone;

  /// No description provided for @shiftNew.
  ///
  /// In en, this message translates to:
  /// **'Add shift'**
  String get shiftNew;

  /// No description provided for @shiftEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit shift'**
  String get shiftEdit;

  /// No description provided for @shiftName.
  ///
  /// In en, this message translates to:
  /// **'Shift name'**
  String get shiftName;

  /// No description provided for @shiftNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the shift.'**
  String get shiftNameRequired;

  /// No description provided for @shiftStart.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get shiftStart;

  /// No description provided for @shiftEnd.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get shiftEnd;

  /// No description provided for @shiftEndsNextDay.
  ///
  /// In en, this message translates to:
  /// **'(ends next day)'**
  String get shiftEndsNextDay;

  /// No description provided for @shiftTimesEqual.
  ///
  /// In en, this message translates to:
  /// **'The start and end times must be different.'**
  String get shiftTimesEqual;

  /// No description provided for @shiftManpower.
  ///
  /// In en, this message translates to:
  /// **'Number of people'**
  String get shiftManpower;

  /// No description provided for @shiftPeople.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person} other{{count} people}}'**
  String shiftPeople(int count);

  /// No description provided for @shiftDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String shiftDeleteTitle(String name);

  /// No description provided for @shiftDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The shift is removed from this post.'**
  String get shiftDeleteBody;

  /// No description provided for @routineRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get routineRepeat;

  /// No description provided for @routineDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get routineDaily;

  /// No description provided for @routineWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get routineWeekly;

  /// No description provided for @routineMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get routineMonthly;

  /// No description provided for @routineEvery.
  ///
  /// In en, this message translates to:
  /// **'Every'**
  String get routineEvery;

  /// No description provided for @routineDays.
  ///
  /// In en, this message translates to:
  /// **'day(s)'**
  String get routineDays;

  /// No description provided for @routineWeeks.
  ///
  /// In en, this message translates to:
  /// **'week(s)'**
  String get routineWeeks;

  /// No description provided for @routineMonths.
  ///
  /// In en, this message translates to:
  /// **'month(s)'**
  String get routineMonths;

  /// No description provided for @routineFewer.
  ///
  /// In en, this message translates to:
  /// **'Fewer'**
  String get routineFewer;

  /// No description provided for @routineMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get routineMore;

  /// No description provided for @routineMonthDays.
  ///
  /// In en, this message translates to:
  /// **'Day of month'**
  String get routineMonthDays;

  /// No description provided for @routineMonthWeekday.
  ///
  /// In en, this message translates to:
  /// **'Weekday'**
  String get routineMonthWeekday;

  /// No description provided for @routineLastDay.
  ///
  /// In en, this message translates to:
  /// **'last day'**
  String get routineLastDay;

  /// No description provided for @routineStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts on'**
  String get routineStarts;

  /// No description provided for @routineEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends on'**
  String get routineEnds;

  /// No description provided for @routineNoEnd.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get routineNoEnd;

  /// No description provided for @routineSkipDates.
  ///
  /// In en, this message translates to:
  /// **'Skip these dates (holidays)'**
  String get routineSkipDates;

  /// No description provided for @routineAddSkipDate.
  ///
  /// In en, this message translates to:
  /// **'Add date'**
  String get routineAddSkipDate;

  /// No description provided for @routineNextDates.
  ///
  /// In en, this message translates to:
  /// **'Next dates:'**
  String get routineNextDates;

  /// No description provided for @routineNoDates.
  ///
  /// In en, this message translates to:
  /// **'No dates in this period.'**
  String get routineNoDates;

  /// No description provided for @routineUnitDay.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every day} other{Every {n} days}}'**
  String routineUnitDay(int n);

  /// No description provided for @routineUnitWeek.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every week} other{Every {n} weeks}}'**
  String routineUnitWeek(int n);

  /// No description provided for @routineUnitMonth.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every month} other{Every {n} months}}'**
  String routineUnitMonth(int n);

  /// No description provided for @routineOnDays.
  ///
  /// In en, this message translates to:
  /// **'{base} on {days}'**
  String routineOnDays(String base, String days);

  /// No description provided for @routineOnDayOfMonth.
  ///
  /// In en, this message translates to:
  /// **'{base} on day {days}'**
  String routineOnDayOfMonth(String base, String days);

  /// No description provided for @routineOnNth.
  ///
  /// In en, this message translates to:
  /// **'{base} on the {days}'**
  String routineOnNth(String base, String days);

  /// No description provided for @routinePosition.
  ///
  /// In en, this message translates to:
  /// **'{pos, select, p1{first} p2{second} p3{third} p4{fourth} p5{fifth} m1{last} m2{second to last} m3{third to last} m4{fourth to last} m5{fifth to last} other{}}'**
  String routinePosition(String pos);

  /// No description provided for @schedulesDrafts.
  ///
  /// In en, this message translates to:
  /// **'Drafts'**
  String get schedulesDrafts;

  /// No description provided for @schedulesShared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get schedulesShared;

  /// No description provided for @schedulesArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get schedulesArchived;

  /// No description provided for @schedulesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get schedulesEmpty;

  /// No description provided for @scheduleNew.
  ///
  /// In en, this message translates to:
  /// **'New schedule'**
  String get scheduleNew;

  /// No description provided for @scheduleName.
  ///
  /// In en, this message translates to:
  /// **'Schedule name (optional)'**
  String get scheduleName;

  /// No description provided for @scheduleChooseDuties.
  ///
  /// In en, this message translates to:
  /// **'Which duties?'**
  String get scheduleChooseDuties;

  /// No description provided for @scheduleChooseDuty.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one duty.'**
  String get scheduleChooseDuty;

  /// No description provided for @scheduleNoDuties.
  ///
  /// In en, this message translates to:
  /// **'Create a duty with posts and shifts first. The schedule is built from them.'**
  String get scheduleNoDuties;

  /// No description provided for @scheduleStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get scheduleStartDate;

  /// No description provided for @scheduleCreate.
  ///
  /// In en, this message translates to:
  /// **'Create schedule'**
  String get scheduleCreate;

  /// No description provided for @periodWeek.
  ///
  /// In en, this message translates to:
  /// **'Week of'**
  String get periodWeek;

  /// No description provided for @periodDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get periodDay;

  /// No description provided for @scheduleEditing.
  ///
  /// In en, this message translates to:
  /// **'being edited by {name}'**
  String scheduleEditing(String name);

  /// No description provided for @scheduleDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete draft'**
  String get scheduleDelete;

  /// No description provided for @scheduleDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String scheduleDeleteTitle(String name);

  /// No description provided for @scheduleDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The draft and everything assigned in it is removed. This cannot be undone.'**
  String get scheduleDeleteBody;

  /// No description provided for @scheduleArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get scheduleArchive;

  /// No description provided for @scheduleArchiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive {name}?'**
  String scheduleArchiveTitle(String name);

  /// No description provided for @scheduleArchiveBody.
  ///
  /// In en, this message translates to:
  /// **'It moves to the Archived tab and can no longer be edited.'**
  String get scheduleArchiveBody;

  /// No description provided for @boardUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get boardUndo;

  /// No description provided for @boardRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get boardRedo;

  /// No description provided for @boardSaveDraft.
  ///
  /// In en, this message translates to:
  /// **'Save draft'**
  String get boardSaveDraft;

  /// No description provided for @boardFilled.
  ///
  /// In en, this message translates to:
  /// **'{filled} of {total} filled'**
  String boardFilled(int filled, int total);

  /// No description provided for @boardOpenSlot.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get boardOpenSlot;

  /// No description provided for @boardNoSlots.
  ///
  /// In en, this message translates to:
  /// **'The chosen duties have no shifts on these days.'**
  String get boardNoSlots;

  /// No description provided for @boardReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Read only: being edited by {name}'**
  String boardReadOnly(String name);

  /// No description provided for @boardSharedNote.
  ///
  /// In en, this message translates to:
  /// **'Shared with the group. Changes after sharing are tracked as revisions.'**
  String get boardSharedNote;

  /// No description provided for @boardArchivedNote.
  ///
  /// In en, this message translates to:
  /// **'Archived: read only.'**
  String get boardArchivedNote;

  /// No description provided for @boardSwapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the slot to swap with.'**
  String get boardSwapHint;

  /// No description provided for @boardRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove person'**
  String get boardRemove;

  /// No description provided for @boardLock.
  ///
  /// In en, this message translates to:
  /// **'Lock slot'**
  String get boardLock;

  /// No description provided for @boardUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock slot'**
  String get boardUnlock;

  /// No description provided for @boardSwapWith.
  ///
  /// In en, this message translates to:
  /// **'Swap with another slot'**
  String get boardSwapWith;

  /// No description provided for @pickerAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get pickerAvailable;

  /// No description provided for @pickerAssignedHere.
  ///
  /// In en, this message translates to:
  /// **'Already in this slot'**
  String get pickerAssignedHere;

  /// No description provided for @pickerAssignedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Already assigned'**
  String get pickerAssignedElsewhere;

  /// No description provided for @pickerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get pickerUnavailable;

  /// No description provided for @pickerNotEligible.
  ///
  /// In en, this message translates to:
  /// **'Not eligible for this post'**
  String get pickerNotEligible;

  /// No description provided for @pickerRest.
  ///
  /// In en, this message translates to:
  /// **'Rest rule problem'**
  String get pickerRest;

  /// No description provided for @pickerMaxShifts.
  ///
  /// In en, this message translates to:
  /// **'Too many shifts'**
  String get pickerMaxShifts;

  /// No description provided for @pickerNobody.
  ///
  /// In en, this message translates to:
  /// **'No active members.'**
  String get pickerNobody;

  /// No description provided for @pickerDuties.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no duties yet} =1{1 duty} other{{count} duties}}'**
  String pickerDuties(int count);

  /// No description provided for @problemSick.
  ///
  /// In en, this message translates to:
  /// **'Sick until {until}'**
  String problemSick(String until);

  /// No description provided for @problemBreak.
  ///
  /// In en, this message translates to:
  /// **'On break until {until}'**
  String problemBreak(String until);

  /// No description provided for @problemLeave.
  ///
  /// In en, this message translates to:
  /// **'On leave until {until}'**
  String problemLeave(String until);

  /// No description provided for @problemOverlapHere.
  ///
  /// In en, this message translates to:
  /// **'Already on {post}, {shift} ({when})'**
  String problemOverlapHere(String post, String shift, String when);

  /// No description provided for @problemOverlapGroup.
  ///
  /// In en, this message translates to:
  /// **'Busy in {group} ({when})'**
  String problemOverlapGroup(String group, String when);

  /// No description provided for @problemNotEligible.
  ///
  /// In en, this message translates to:
  /// **'Not eligible for this post'**
  String get problemNotEligible;

  /// No description provided for @problemRest.
  ///
  /// In en, this message translates to:
  /// **'Less than {hours} h rest around {when}'**
  String problemRest(int hours, String when);

  /// No description provided for @problemMaxDay.
  ///
  /// In en, this message translates to:
  /// **'{count} shifts that day (limit {max})'**
  String problemMaxDay(int count, int max);

  /// No description provided for @problemMaxWeek.
  ///
  /// In en, this message translates to:
  /// **'{count} shifts that week (limit {max})'**
  String problemMaxWeek(int count, int max);

  /// No description provided for @warnTitle.
  ///
  /// In en, this message translates to:
  /// **'Check before assigning'**
  String get warnTitle;

  /// No description provided for @warnReasonHelp.
  ///
  /// In en, this message translates to:
  /// **'You may leave the rule alone (do not assign) or ignore it and assign anyway. A reason is optional and is saved in the audit log.'**
  String get warnReasonHelp;

  /// No description provided for @warnReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get warnReason;

  /// No description provided for @warnAssignAnyway.
  ///
  /// In en, this message translates to:
  /// **'Assign anyway'**
  String get warnAssignAnyway;

  /// No description provided for @autoFill.
  ///
  /// In en, this message translates to:
  /// **'Auto-fill'**
  String get autoFill;

  /// No description provided for @autoFillExplain.
  ///
  /// In en, this message translates to:
  /// **'Fills the empty slots fairly: everybody serves a post once before anyone serves it again, and rest, sickness, other groups and limits are respected. Manual and locked slots are never changed.'**
  String get autoFillExplain;

  /// No description provided for @autoFillRedo.
  ///
  /// In en, this message translates to:
  /// **'Also redo earlier auto-fill'**
  String get autoFillRedo;

  /// No description provided for @autoFillRedoHelp.
  ///
  /// In en, this message translates to:
  /// **'Slots filled by an earlier auto-fill are filled again. Manual and locked slots stay.'**
  String get autoFillRedoHelp;

  /// No description provided for @autoFillDays.
  ///
  /// In en, this message translates to:
  /// **'Only these days (none = all days)'**
  String get autoFillDays;

  /// No description provided for @autoFillRun.
  ///
  /// In en, this message translates to:
  /// **'Fill now'**
  String get autoFillRun;

  /// No description provided for @autoFillDone.
  ///
  /// In en, this message translates to:
  /// **'Auto-fill finished'**
  String get autoFillDone;

  /// No description provided for @autoFillFilled.
  ///
  /// In en, this message translates to:
  /// **'Filled {filled} of {total} slots.'**
  String autoFillFilled(int filled, int total);

  /// No description provided for @autoFillKept.
  ///
  /// In en, this message translates to:
  /// **'{count} manual or locked slots were kept.'**
  String autoFillKept(int count);

  /// No description provided for @autoFillUnfilled.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 slot could not be filled:} other{{count} slots could not be filled:}}'**
  String autoFillUnfilled(int count);

  /// No description provided for @autoFillUndoHint.
  ///
  /// In en, this message translates to:
  /// **'One tap on Undo takes the whole auto-fill back.'**
  String get autoFillUndoHint;

  /// No description provided for @reasonNoEligible.
  ///
  /// In en, this message translates to:
  /// **'nobody is eligible for this post'**
  String get reasonNoEligible;

  /// No description provided for @reasonAllUnavailable.
  ///
  /// In en, this message translates to:
  /// **'everybody eligible is unavailable'**
  String get reasonAllUnavailable;

  /// No description provided for @reasonAllBusy.
  ///
  /// In en, this message translates to:
  /// **'everybody is busy or needs rest'**
  String get reasonAllBusy;

  /// No description provided for @reasonLimits.
  ///
  /// In en, this message translates to:
  /// **'everybody has reached the shift limit'**
  String get reasonLimits;

  /// No description provided for @shareSchedule.
  ///
  /// In en, this message translates to:
  /// **'Share with group'**
  String get shareSchedule;

  /// No description provided for @shareTitle.
  ///
  /// In en, this message translates to:
  /// **'Share this schedule?'**
  String get shareTitle;

  /// No description provided for @shareBody.
  ///
  /// In en, this message translates to:
  /// **'Every member of the group will be able to see it, and each person on it is told.'**
  String get shareBody;

  /// No description provided for @shareAllGood.
  ///
  /// In en, this message translates to:
  /// **'No problems found.'**
  String get shareAllGood;

  /// No description provided for @shareUnfilled.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 slot is still empty.} other{{count} slots are still empty.}}'**
  String shareUnfilled(int count);

  /// No description provided for @shareOverAssigned.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person is booked twice at the same time.} other{{count} people are booked twice at the same time.}}'**
  String shareOverAssigned(int count);

  /// No description provided for @shareWithWarnings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 assignment has a warning (rest rule, sickness or eligibility).} other{{count} assignments have warnings (rest rule, sickness or eligibility).}}'**
  String shareWithWarnings(int count);

  /// No description provided for @shareNeedsReplacement.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person needs a replacement.} other{{count} people need a replacement.}}'**
  String shareNeedsReplacement(int count);

  /// No description provided for @shareConfirm.
  ///
  /// In en, this message translates to:
  /// **'Share now'**
  String get shareConfirm;

  /// No description provided for @shareDone.
  ///
  /// In en, this message translates to:
  /// **'Shared with the group. Everyone on it has been notified.'**
  String get shareDone;

  /// No description provided for @viewByDay.
  ///
  /// In en, this message translates to:
  /// **'By day'**
  String get viewByDay;

  /// No description provided for @viewByPost.
  ///
  /// In en, this message translates to:
  /// **'By post'**
  String get viewByPost;

  /// No description provided for @viewByMember.
  ///
  /// In en, this message translates to:
  /// **'By person'**
  String get viewByMember;

  /// No description provided for @viewNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody is assigned yet.'**
  String get viewNobody;

  /// No description provided for @myDutiesList.
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get myDutiesList;

  /// No description provided for @myDutiesCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar view'**
  String get myDutiesCalendar;

  /// No description provided for @myDutiesNone.
  ///
  /// In en, this message translates to:
  /// **'No duties in this period.'**
  String get myDutiesNone;

  /// No description provided for @myDutiesNow.
  ///
  /// In en, this message translates to:
  /// **'On duty now'**
  String get myDutiesNow;

  /// No description provided for @myDutiesNext.
  ///
  /// In en, this message translates to:
  /// **'Next duty'**
  String get myDutiesNext;

  /// No description provided for @myDutiesToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get myDutiesToday;

  /// No description provided for @myDutiesFree.
  ///
  /// In en, this message translates to:
  /// **'No duties coming up'**
  String get myDutiesFree;

  /// No description provided for @myDutiesUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {time}'**
  String myDutiesUntil(String time);

  /// No description provided for @myDutiesStartsIn.
  ///
  /// In en, this message translates to:
  /// **'Starts in {when}'**
  String myDutiesStartsIn(String when);

  /// No description provided for @myDutiesTodayHeading.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get myDutiesTodayHeading;

  /// No description provided for @myDutiesTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get myDutiesTomorrow;

  /// No description provided for @myDutiesAlone.
  ///
  /// In en, this message translates to:
  /// **'Nobody else is on this shift.'**
  String get myDutiesAlone;

  /// No description provided for @myDutiesWith.
  ///
  /// In en, this message translates to:
  /// **'Working with you'**
  String get myDutiesWith;

  /// No description provided for @countdownDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String countdownDays(int count);

  /// No description provided for @countdownHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String countdownHours(int hours, int minutes);

  /// No description provided for @countdownMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String countdownMinutes(int count);

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsMarkAll.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get notificationsMarkAll;

  /// No description provided for @notificationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get notificationsEmpty;

  /// No description provided for @notifAssigned.
  ///
  /// In en, this message translates to:
  /// **'{group}: you are on {count, plural, =1{1 duty} other{{count} duties}}. First: {what} ({when}).'**
  String notifAssigned(String group, int count, String what, String when);

  /// No description provided for @notifReminderEvening.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow: {what} in {group}.'**
  String notifReminderEvening(String what, String group);

  /// No description provided for @notifReminderHour.
  ///
  /// In en, this message translates to:
  /// **'Starting in about an hour: {what} in {group}.'**
  String notifReminderHour(String what, String group);

  /// No description provided for @notifNeedsReplacement.
  ///
  /// In en, this message translates to:
  /// **'A person on a schedule became unavailable and needs a replacement.'**
  String get notifNeedsReplacement;

  /// No description provided for @remindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Duty reminders'**
  String get remindersTitle;

  /// No description provided for @remindersEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening before'**
  String get remindersEvening;

  /// No description provided for @remindersEveningHelp.
  ///
  /// In en, this message translates to:
  /// **'A reminder the evening before each duty.'**
  String get remindersEveningHelp;

  /// No description provided for @remindersEveningAt.
  ///
  /// In en, this message translates to:
  /// **'Remind me at'**
  String get remindersEveningAt;

  /// No description provided for @remindersHour.
  ///
  /// In en, this message translates to:
  /// **'One hour before'**
  String get remindersHour;

  /// No description provided for @remindersHourHelp.
  ///
  /// In en, this message translates to:
  /// **'A reminder one hour before each duty starts.'**
  String get remindersHourHelp;

  /// No description provided for @remindersNote.
  ///
  /// In en, this message translates to:
  /// **'Times follow the time zone of each group.'**
  String get remindersNote;

  /// No description provided for @tileJoinCode.
  ///
  /// In en, this message translates to:
  /// **'Join with code'**
  String get tileJoinCode;

  /// No description provided for @jointCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get jointCode;

  /// No description provided for @jointHostedBy.
  ///
  /// In en, this message translates to:
  /// **'Hosted by {group}'**
  String jointHostedBy(String group);

  /// No description provided for @jointStageCollecting.
  ///
  /// In en, this message translates to:
  /// **'Groups are filling slots'**
  String get jointStageCollecting;

  /// No description provided for @jointStageFinal.
  ///
  /// In en, this message translates to:
  /// **'Finalized'**
  String get jointStageFinal;

  /// No description provided for @jointFilled.
  ///
  /// In en, this message translates to:
  /// **'{count} placed'**
  String jointFilled(int count);

  /// No description provided for @jointWaiting.
  ///
  /// In en, this message translates to:
  /// **'waiting'**
  String get jointWaiting;

  /// No description provided for @jointSchedulingFor.
  ///
  /// In en, this message translates to:
  /// **'Scheduling for'**
  String get jointSchedulingFor;

  /// No description provided for @jointCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get jointCopy;

  /// No description provided for @jointCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get jointCopied;

  /// No description provided for @jointRegenerate.
  ///
  /// In en, this message translates to:
  /// **'New code (the old one stops working)'**
  String get jointRegenerate;

  /// No description provided for @jointRegenerated.
  ///
  /// In en, this message translates to:
  /// **'New code created.'**
  String get jointRegenerated;

  /// No description provided for @jointExpires.
  ///
  /// In en, this message translates to:
  /// **'Code works until {date}'**
  String jointExpires(String date);

  /// No description provided for @jointRequireApproval.
  ///
  /// In en, this message translates to:
  /// **'I approve each group that joins'**
  String get jointRequireApproval;

  /// No description provided for @jointWantsToJoin.
  ///
  /// In en, this message translates to:
  /// **'{group} wants to join'**
  String jointWantsToJoin(String group);

  /// No description provided for @jointAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get jointAccept;

  /// No description provided for @jointDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get jointDecline;

  /// No description provided for @jointMarkReady.
  ///
  /// In en, this message translates to:
  /// **'Mark {group} ready'**
  String jointMarkReady(String group);

  /// No description provided for @jointNotReady.
  ///
  /// In en, this message translates to:
  /// **'Not ready: {group}'**
  String jointNotReady(String group);

  /// No description provided for @jointFinalize.
  ///
  /// In en, this message translates to:
  /// **'Finalize'**
  String get jointFinalize;

  /// No description provided for @jointFinalizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Finalize the joint schedule?'**
  String get jointFinalizeTitle;

  /// No description provided for @jointFinalizeBody.
  ///
  /// In en, this message translates to:
  /// **'Nobody can change it afterwards and the code stops working. Then each group shares it with its own members.'**
  String get jointFinalizeBody;

  /// No description provided for @jointFinalized.
  ///
  /// In en, this message translates to:
  /// **'Finalized. Each group can now share it with its members.'**
  String get jointFinalized;

  /// No description provided for @jointShareTo.
  ///
  /// In en, this message translates to:
  /// **'Share to {group}'**
  String jointShareTo(String group);

  /// No description provided for @jointReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get jointReopen;

  /// No description provided for @jointLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get jointLeave;

  /// No description provided for @jointLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave with {group}?'**
  String jointLeaveTitle(String group);

  /// No description provided for @jointLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'The people your group placed are taken off this schedule.'**
  String get jointLeaveBody;

  /// No description provided for @jointOtherGroup.
  ///
  /// In en, this message translates to:
  /// **'Filled by {group}. Only that group can change it.'**
  String jointOtherGroup(String group);

  /// No description provided for @jointNotMine.
  ///
  /// In en, this message translates to:
  /// **'You schedule only your own group.'**
  String get jointNotMine;

  /// No description provided for @jointShareWithCode.
  ///
  /// In en, this message translates to:
  /// **'Share with other groups of my community (code)'**
  String get jointShareWithCode;

  /// No description provided for @jointShareWithCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'Schedulers of other groups of the same community enter the code, join, and fill open slots with their own members.'**
  String get jointShareWithCodeHelp;

  /// No description provided for @jointCodeCreated.
  ///
  /// In en, this message translates to:
  /// **'Code {code}. Share it with the other groups.'**
  String jointCodeCreated(String code);

  /// No description provided for @jointOnlyCommunity.
  ///
  /// In en, this message translates to:
  /// **'Only for groups that belong to a community.'**
  String get jointOnlyCommunity;

  /// No description provided for @jointBadge.
  ///
  /// In en, this message translates to:
  /// **'Joint'**
  String get jointBadge;

  /// No description provided for @joinCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Join with code'**
  String get joinCodeTitle;

  /// No description provided for @joinCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter the code the host group gave you. It works only for groups of the same community.'**
  String get joinCodeHelp;

  /// No description provided for @joinCodeEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter the code.'**
  String get joinCodeEnter;

  /// No description provided for @joinCodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'Code not found.'**
  String get joinCodeNotFound;

  /// No description provided for @joinCodeLookUp.
  ///
  /// In en, this message translates to:
  /// **'Look up'**
  String get joinCodeLookUp;

  /// No description provided for @joinCodeJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get joinCodeJoin;

  /// No description provided for @joinCodePosts.
  ///
  /// In en, this message translates to:
  /// **'Posts: {posts}'**
  String joinCodePosts(String posts);

  /// No description provided for @joinCodeGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups: {groups}'**
  String joinCodeGroups(String groups);

  /// No description provided for @joinCodeSlots.
  ///
  /// In en, this message translates to:
  /// **'{count} places to fill'**
  String joinCodeSlots(int count);

  /// No description provided for @joinCodeNeedsApproval.
  ///
  /// In en, this message translates to:
  /// **'The host must approve your group.'**
  String get joinCodeNeedsApproval;

  /// No description provided for @joinCodeAlready.
  ///
  /// In en, this message translates to:
  /// **'Your group has already joined.'**
  String get joinCodeAlready;

  /// No description provided for @joinCodePending.
  ///
  /// In en, this message translates to:
  /// **'Request sent. The host has to approve your group.'**
  String get joinCodePending;

  /// No description provided for @tileMyStatus.
  ///
  /// In en, this message translates to:
  /// **'My status'**
  String get tileMyStatus;

  /// No description provided for @myStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'My status'**
  String get myStatusTitle;

  /// No description provided for @statusNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get statusNormal;

  /// No description provided for @statusSick.
  ///
  /// In en, this message translates to:
  /// **'Sick'**
  String get statusSick;

  /// No description provided for @statusBreak.
  ///
  /// In en, this message translates to:
  /// **'On a break'**
  String get statusBreak;

  /// No description provided for @statusUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {date}'**
  String statusUntil(String date);

  /// No description provided for @statusBackWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a leader to confirm that you are back.'**
  String get statusBackWaiting;

  /// No description provided for @statusRequestWaiting.
  ///
  /// In en, this message translates to:
  /// **'Your request is waiting for a leader.'**
  String get statusRequestWaiting;

  /// No description provided for @statusImSick.
  ///
  /// In en, this message translates to:
  /// **'I am sick'**
  String get statusImSick;

  /// No description provided for @statusRequestBreak.
  ///
  /// In en, this message translates to:
  /// **'Request a break'**
  String get statusRequestBreak;

  /// No description provided for @statusImBack.
  ///
  /// In en, this message translates to:
  /// **'I am back'**
  String get statusImBack;

  /// No description provided for @statusHistory.
  ///
  /// In en, this message translates to:
  /// **'My requests'**
  String get statusHistory;

  /// No description provided for @statusNoHistory.
  ///
  /// In en, this message translates to:
  /// **'No requests yet.'**
  String get statusNoHistory;

  /// No description provided for @requestPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get requestPending;

  /// No description provided for @requestApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get requestApproved;

  /// No description provided for @requestRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get requestRejected;

  /// No description provided for @requestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get requestCancelled;

  /// No description provided for @requestEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get requestEnded;

  /// No description provided for @requestSickHelp.
  ///
  /// In en, this message translates to:
  /// **'Tell the leaders until when you will be sick. You will not be scheduled once they approve.'**
  String get requestSickHelp;

  /// No description provided for @requestBreakHelp.
  ///
  /// In en, this message translates to:
  /// **'Ask for time off. You will not be scheduled once a leader approves.'**
  String get requestBreakHelp;

  /// No description provided for @requestFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get requestFrom;

  /// No description provided for @requestTo.
  ///
  /// In en, this message translates to:
  /// **'Until'**
  String get requestTo;

  /// No description provided for @requestNoteSick.
  ///
  /// In en, this message translates to:
  /// **'What is wrong (optional)'**
  String get requestNoteSick;

  /// No description provided for @requestNoteBreak.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get requestNoteBreak;

  /// No description provided for @requestAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a medical note (photo)'**
  String get requestAddPhoto;

  /// No description provided for @requestPhotoAdded.
  ///
  /// In en, this message translates to:
  /// **'Photo added'**
  String get requestPhotoAdded;

  /// No description provided for @requestHasPhoto.
  ///
  /// In en, this message translates to:
  /// **'A medical note is attached.'**
  String get requestHasPhoto;

  /// No description provided for @requestSend.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get requestSend;

  /// No description provided for @requestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent to the leaders.'**
  String get requestSent;

  /// No description provided for @inboxWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get inboxWaiting;

  /// No description provided for @inboxDecided.
  ///
  /// In en, this message translates to:
  /// **'Decided'**
  String get inboxDecided;

  /// No description provided for @inboxNoneWaiting.
  ///
  /// In en, this message translates to:
  /// **'No requests are waiting.'**
  String get inboxNoneWaiting;

  /// No description provided for @inboxNoneDecided.
  ///
  /// In en, this message translates to:
  /// **'Nothing decided yet.'**
  String get inboxNoneDecided;

  /// No description provided for @inboxSaysBack.
  ///
  /// In en, this message translates to:
  /// **'says they are back'**
  String get inboxSaysBack;

  /// No description provided for @inboxComment.
  ///
  /// In en, this message translates to:
  /// **'Comment (optional)'**
  String get inboxComment;

  /// No description provided for @inboxApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get inboxApprove;

  /// No description provided for @inboxReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get inboxReject;

  /// No description provided for @inboxConfirmBack.
  ///
  /// In en, this message translates to:
  /// **'Confirm they are back'**
  String get inboxConfirmBack;

  /// No description provided for @inboxEndNow.
  ///
  /// In en, this message translates to:
  /// **'End now'**
  String get inboxEndNow;

  /// No description provided for @notifRequestNew.
  ///
  /// In en, this message translates to:
  /// **'{name} asks for {kind}.'**
  String notifRequestNew(String name, String kind);

  /// No description provided for @notifRequestDecided.
  ///
  /// In en, this message translates to:
  /// **'Your request was {answer}.{comment}'**
  String notifRequestDecided(String answer, String comment);

  /// No description provided for @notifRequestBack.
  ///
  /// In en, this message translates to:
  /// **'{name} says they are back at work.'**
  String notifRequestBack(String name);

  /// No description provided for @notifRequestEnded.
  ///
  /// In en, this message translates to:
  /// **'Your status is back to normal.'**
  String get notifRequestEnded;

  /// No description provided for @answerApproved.
  ///
  /// In en, this message translates to:
  /// **'approved'**
  String get answerApproved;

  /// No description provided for @answerRejected.
  ///
  /// In en, this message translates to:
  /// **'rejected'**
  String get answerRejected;

  /// No description provided for @chatsMyGroups.
  ///
  /// In en, this message translates to:
  /// **'My groups'**
  String get chatsMyGroups;

  /// No description provided for @chatNoMessages.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get chatNoMessages;

  /// No description provided for @chatPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get chatPhoto;

  /// No description provided for @chatAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get chatAnnouncements;

  /// No description provided for @chatMute.
  ///
  /// In en, this message translates to:
  /// **'Mute notifications'**
  String get chatMute;

  /// No description provided for @chatUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute notifications'**
  String get chatUnmute;

  /// No description provided for @chatWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message is waiting to be sent} other{{count} messages are waiting to be sent}}'**
  String chatWaiting(int count);

  /// No description provided for @chatRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry now'**
  String get chatRetry;

  /// No description provided for @chatTyping.
  ///
  /// In en, this message translates to:
  /// **'{names} is typing…'**
  String chatTyping(String names);

  /// No description provided for @chatOnlyAdminsPost.
  ///
  /// In en, this message translates to:
  /// **'Only community admins can post announcements.'**
  String get chatOnlyAdminsPost;

  /// No description provided for @chatOnlyLeadersWrite.
  ///
  /// In en, this message translates to:
  /// **'Only admins and leaders can write in this chat.'**
  String get chatOnlyLeadersWrite;

  /// No description provided for @chatAttach.
  ///
  /// In en, this message translates to:
  /// **'Send a picture'**
  String get chatAttach;

  /// No description provided for @chatMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get chatMessageHint;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @chatEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Say hello!'**
  String get chatEmpty;

  /// No description provided for @chatReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get chatReply;

  /// No description provided for @chatNotSent.
  ///
  /// In en, this message translates to:
  /// **'Not sent. It will be tried again.'**
  String get chatNotSent;

  /// No description provided for @chatMessageMember.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get chatMessageMember;

  /// No description provided for @chatJointChat.
  ///
  /// In en, this message translates to:
  /// **'Coordination chat'**
  String get chatJointChat;

  /// No description provided for @chatAnnouncementsOpen.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get chatAnnouncementsOpen;

  /// No description provided for @taskNew.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get taskNew;

  /// No description provided for @taskEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get taskEdit;

  /// No description provided for @taskTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get taskTitle;

  /// No description provided for @taskTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a title for the task.'**
  String get taskTitleRequired;

  /// No description provided for @taskNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get taskNormal;

  /// No description provided for @taskHigh.
  ///
  /// In en, this message translates to:
  /// **'High priority'**
  String get taskHigh;

  /// No description provided for @taskOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get taskOnce;

  /// No description provided for @taskRoutine.
  ///
  /// In en, this message translates to:
  /// **'Routine'**
  String get taskRoutine;

  /// No description provided for @taskModeFixed.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get taskModeFixed;

  /// No description provided for @taskModeRotate.
  ///
  /// In en, this message translates to:
  /// **'Take turns'**
  String get taskModeRotate;

  /// No description provided for @taskModePostShift.
  ///
  /// In en, this message translates to:
  /// **'Post and shift'**
  String get taskModePostShift;

  /// No description provided for @taskModeFixedHelp.
  ///
  /// In en, this message translates to:
  /// **'Everybody you choose gets the task every time.'**
  String get taskModeFixedHelp;

  /// No description provided for @taskModeRotateHelp.
  ///
  /// In en, this message translates to:
  /// **'One person from the chosen people gets each day, fairly in turns. People who are sick or on a break are skipped.'**
  String get taskModeRotateHelp;

  /// No description provided for @taskModePostShiftHelp.
  ///
  /// In en, this message translates to:
  /// **'Everybody who works the chosen post and shift that day gets the task.'**
  String get taskModePostShiftHelp;

  /// No description provided for @taskFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get taskFilterAll;

  /// No description provided for @taskFilterRoutine.
  ///
  /// In en, this message translates to:
  /// **'Routine'**
  String get taskFilterRoutine;

  /// No description provided for @taskFilterOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get taskFilterOnce;

  /// No description provided for @taskFilterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get taskFilterOverdue;

  /// No description provided for @tasksEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no tasks here.'**
  String get tasksEmpty;

  /// No description provided for @tasksEmptyLeader.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet. Create one and choose who does it.'**
  String get tasksEmptyLeader;

  /// No description provided for @taskCounts.
  ///
  /// In en, this message translates to:
  /// **'{done} done · {pending} to do · {overdue} overdue'**
  String taskCounts(int done, int pending, int overdue);

  /// No description provided for @taskChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get taskChecklist;

  /// No description provided for @taskChecklistItem.
  ///
  /// In en, this message translates to:
  /// **'Item {n}'**
  String taskChecklistItem(int n);

  /// No description provided for @taskAddChecklist.
  ///
  /// In en, this message translates to:
  /// **'Add an item'**
  String get taskAddChecklist;

  /// No description provided for @taskDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get taskDate;

  /// No description provided for @taskTimes.
  ///
  /// In en, this message translates to:
  /// **'Times (optional)'**
  String get taskTimes;

  /// No description provided for @taskStartTime.
  ///
  /// In en, this message translates to:
  /// **'Starts at'**
  String get taskStartTime;

  /// No description provided for @taskEndTime.
  ///
  /// In en, this message translates to:
  /// **'Ends at'**
  String get taskEndTime;

  /// No description provided for @taskDeadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get taskDeadline;

  /// No description provided for @taskNoTime.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get taskNoTime;

  /// No description provided for @taskWho.
  ///
  /// In en, this message translates to:
  /// **'Who does it?'**
  String get taskWho;

  /// No description provided for @taskPickPost.
  ///
  /// In en, this message translates to:
  /// **'Choose a post'**
  String get taskPickPost;

  /// No description provided for @taskPickShift.
  ///
  /// In en, this message translates to:
  /// **'Choose a shift'**
  String get taskPickShift;

  /// No description provided for @taskChoosePeople.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one person.'**
  String get taskChoosePeople;

  /// No description provided for @taskChoosePostShift.
  ///
  /// In en, this message translates to:
  /// **'Choose a post and a shift.'**
  String get taskChoosePostShift;

  /// No description provided for @taskNotifyCreator.
  ///
  /// In en, this message translates to:
  /// **'Tell me when it is done'**
  String get taskNotifyCreator;

  /// No description provided for @taskDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {title}?'**
  String taskDeleteTitle(String title);

  /// No description provided for @taskDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The task and everything done on it is removed.'**
  String get taskDeleteBody;

  /// No description provided for @taskProgressMembers.
  ///
  /// In en, this message translates to:
  /// **'See who did it'**
  String get taskProgressMembers;

  /// No description provided for @taskProgressDays.
  ///
  /// In en, this message translates to:
  /// **'Day by day'**
  String get taskProgressDays;

  /// No description provided for @taskNobodyYet.
  ///
  /// In en, this message translates to:
  /// **'Nobody has had this task yet.'**
  String get taskNobodyYet;

  /// No description provided for @taskNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get taskNobody;

  /// No description provided for @taskDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get taskDone;

  /// No description provided for @taskOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get taskOverdue;

  /// No description provided for @taskNeedsReassign.
  ///
  /// In en, this message translates to:
  /// **'needs somebody else'**
  String get taskNeedsReassign;

  /// No description provided for @taskReopen.
  ///
  /// In en, this message translates to:
  /// **'Open again'**
  String get taskReopen;

  /// No description provided for @taskReassign.
  ///
  /// In en, this message translates to:
  /// **'Give to somebody else'**
  String get taskReassign;

  /// No description provided for @myTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'My tasks'**
  String get myTasksTitle;

  /// No description provided for @taskDueAt.
  ///
  /// In en, this message translates to:
  /// **'due {time}'**
  String taskDueAt(String time);

  /// No description provided for @taskNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get taskNote;

  /// No description provided for @taskAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get taskAddPhoto;

  /// No description provided for @taskMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get taskMarkDone;

  /// No description provided for @notifTaskAssigned.
  ///
  /// In en, this message translates to:
  /// **'You have a new task: {task}.'**
  String notifTaskAssigned(String task);

  /// No description provided for @notifTaskOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue: {task}.'**
  String notifTaskOverdue(String task);

  /// No description provided for @notifTaskReminder.
  ///
  /// In en, this message translates to:
  /// **'Due within the hour: {task}.'**
  String notifTaskReminder(String task);

  /// No description provided for @notifTaskDone.
  ///
  /// In en, this message translates to:
  /// **'{by} finished {task}.'**
  String notifTaskDone(String by, String task);

  /// No description provided for @notifTaskNeedsReassign.
  ///
  /// In en, this message translates to:
  /// **'{task} needs somebody else on {date}.'**
  String notifTaskNeedsReassign(String task, String date);

  /// No description provided for @notifTaskReopened.
  ///
  /// In en, this message translates to:
  /// **'A task was opened again for you.'**
  String get notifTaskReopened;

  /// No description provided for @tileSwaps.
  ///
  /// In en, this message translates to:
  /// **'Swaps'**
  String get tileSwaps;

  /// No description provided for @tileMyStats.
  ///
  /// In en, this message translates to:
  /// **'My statistics'**
  String get tileMyStats;

  /// No description provided for @statsTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statsTitle;

  /// No description provided for @statsDays.
  ///
  /// In en, this message translates to:
  /// **'Last {count} days'**
  String statsDays(int count);

  /// No description provided for @statsNobody.
  ///
  /// In en, this message translates to:
  /// **'No members.'**
  String get statsNobody;

  /// No description provided for @statsRowLine.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 duty} other{{count} duties}} · {hours} h · {free} free days'**
  String statsRowLine(int count, String hours, int free);

  /// No description provided for @statsScheduled.
  ///
  /// In en, this message translates to:
  /// **'Times scheduled'**
  String get statsScheduled;

  /// No description provided for @statsHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get statsHours;

  /// No description provided for @statsDaysFree.
  ///
  /// In en, this message translates to:
  /// **'Days not scheduled'**
  String get statsDaysFree;

  /// No description provided for @statsTasksDone.
  ///
  /// In en, this message translates to:
  /// **'Tasks done'**
  String get statsTasksDone;

  /// No description provided for @statsTasksOverdue.
  ///
  /// In en, this message translates to:
  /// **'Tasks overdue'**
  String get statsTasksOverdue;

  /// No description provided for @statsLastDuty.
  ///
  /// In en, this message translates to:
  /// **'Last duty'**
  String get statsLastDuty;

  /// No description provided for @statsNever.
  ///
  /// In en, this message translates to:
  /// **'No duty yet'**
  String get statsNever;

  /// No description provided for @statsStatus.
  ///
  /// In en, this message translates to:
  /// **'Status today'**
  String get statsStatus;

  /// No description provided for @statsPerPost.
  ///
  /// In en, this message translates to:
  /// **'Duties per post'**
  String get statsPerPost;

  /// No description provided for @swapsMine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get swapsMine;

  /// No description provided for @swapsInbox.
  ///
  /// In en, this message translates to:
  /// **'To approve'**
  String get swapsInbox;

  /// No description provided for @swapsNone.
  ///
  /// In en, this message translates to:
  /// **'No swap requests.'**
  String get swapsNone;

  /// No description provided for @swapWaitingColleague.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the colleague'**
  String get swapWaitingColleague;

  /// No description provided for @swapWaitingScheduler.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a scheduler'**
  String get swapWaitingScheduler;

  /// No description provided for @swapGiveLine.
  ///
  /// In en, this message translates to:
  /// **'{requester} hands a duty to {target}'**
  String swapGiveLine(String requester, String target);

  /// No description provided for @swapExchangeLine.
  ///
  /// In en, this message translates to:
  /// **'{requester} and {target} exchange duties'**
  String swapExchangeLine(String requester, String target);

  /// No description provided for @swapAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get swapAccept;

  /// No description provided for @swapDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get swapDecline;

  /// No description provided for @swapRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Request a swap'**
  String get swapRequestTitle;

  /// No description provided for @swapNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get swapNote;

  /// No description provided for @swapTakeOver.
  ///
  /// In en, this message translates to:
  /// **'Takes over my duty'**
  String get swapTakeOver;

  /// No description provided for @swapExchangeWith.
  ///
  /// In en, this message translates to:
  /// **'Exchange for {duty}'**
  String swapExchangeWith(String duty);

  /// No description provided for @swapSent.
  ///
  /// In en, this message translates to:
  /// **'Swap request sent.'**
  String get swapSent;

  /// No description provided for @swapRequestAction.
  ///
  /// In en, this message translates to:
  /// **'Request swap'**
  String get swapRequestAction;

  /// No description provided for @notScheduledTitle.
  ///
  /// In en, this message translates to:
  /// **'Not scheduled ({count})'**
  String notScheduledTitle(int count);

  /// No description provided for @notScheduledHelp.
  ///
  /// In en, this message translates to:
  /// **'Members with no duty in this schedule. Those who are sick or on a break are marked.'**
  String get notScheduledHelp;

  /// No description provided for @notScheduledNobody.
  ///
  /// In en, this message translates to:
  /// **'Everybody has a duty.'**
  String get notScheduledNobody;

  /// No description provided for @notScheduledAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign'**
  String get notScheduledAssign;

  /// No description provided for @notScheduledPickSlot.
  ///
  /// In en, this message translates to:
  /// **'Which open slot?'**
  String get notScheduledPickSlot;

  /// No description provided for @notScheduledNoOpen.
  ///
  /// In en, this message translates to:
  /// **'There are no open slots.'**
  String get notScheduledNoOpen;

  /// No description provided for @notScheduledButton.
  ///
  /// In en, this message translates to:
  /// **'Not scheduled'**
  String get notScheduledButton;

  /// No description provided for @revisionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Revisions'**
  String get revisionsTitle;

  /// No description provided for @revisionsNone.
  ///
  /// In en, this message translates to:
  /// **'This schedule has not been changed since it was shared.'**
  String get revisionsNone;

  /// No description provided for @revisionNumber.
  ///
  /// In en, this message translates to:
  /// **'Revision {n}'**
  String revisionNumber(int n);

  /// No description provided for @revisionCounts.
  ///
  /// In en, this message translates to:
  /// **'{added} added · {removed} removed'**
  String revisionCounts(int added, int removed);

  /// No description provided for @revisionsHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get revisionsHistory;

  /// No description provided for @boardEditShared.
  ///
  /// In en, this message translates to:
  /// **'Edit (makes a new revision)'**
  String get boardEditShared;

  /// No description provided for @boardEditingShared.
  ///
  /// In en, this message translates to:
  /// **'You are editing a shared schedule. Each change makes a new revision and only the people it touches are told.'**
  String get boardEditingShared;

  /// No description provided for @boardDoneEditing.
  ///
  /// In en, this message translates to:
  /// **'Done editing'**
  String get boardDoneEditing;

  /// No description provided for @boardChanged.
  ///
  /// In en, this message translates to:
  /// **'Changed'**
  String get boardChanged;

  /// No description provided for @exportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get exportPdf;

  /// No description provided for @notifSwapRequest.
  ///
  /// In en, this message translates to:
  /// **'{requester} asks you to take a duty: {what}.'**
  String notifSwapRequest(String requester, String what);

  /// No description provided for @notifSwapAnswered.
  ///
  /// In en, this message translates to:
  /// **'Your swap request was {answer}.'**
  String notifSwapAnswered(String answer);

  /// No description provided for @notifSwapWaiting.
  ///
  /// In en, this message translates to:
  /// **'A swap request is waiting for your approval.'**
  String get notifSwapWaiting;

  /// No description provided for @notifScheduleRevised.
  ///
  /// In en, this message translates to:
  /// **'Schedule \"{name}\" changed (revision {n}): {what}'**
  String notifScheduleRevised(String name, int n, String what);

  /// No description provided for @revisedAdded.
  ///
  /// In en, this message translates to:
  /// **'you are now on {what}'**
  String revisedAdded(String what);

  /// No description provided for @revisedRemoved.
  ///
  /// In en, this message translates to:
  /// **'you are off {what}'**
  String revisedRemoved(String what);

  /// Banner shown when answers come from the saved copy
  ///
  /// In en, this message translates to:
  /// **'You are offline. Showing what was saved last time.'**
  String get offlineBanner;

  /// Banner part: actions saved while offline
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 action waiting to be sent} other{{count} actions waiting to be sent}}'**
  String offlineWaiting(int count);

  /// No description provided for @languagePickTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languagePickTitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone language'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageKinyarwanda.
  ///
  /// In en, this message translates to:
  /// **'Kinyarwanda'**
  String get languageKinyarwanda;

  /// No description provided for @languageFrench.
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get languageFrench;

  /// No description provided for @sectionGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get sectionGroup;

  /// No description provided for @sectionMore.
  ///
  /// In en, this message translates to:
  /// **'People and invitations'**
  String get sectionMore;

  /// No description provided for @sectionMore2.
  ///
  /// In en, this message translates to:
  /// **'Duties, tasks and schedules'**
  String get sectionMore2;

  /// No description provided for @tileCreateDuty.
  ///
  /// In en, this message translates to:
  /// **'Duties'**
  String get tileCreateDuty;

  /// No description provided for @tileCreateTask.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tileCreateTask;

  /// No description provided for @tileScheduling.
  ///
  /// In en, this message translates to:
  /// **'Create schedule'**
  String get tileScheduling;

  /// No description provided for @tileViewSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedules'**
  String get tileViewSchedule;

  /// No description provided for @tileAddMember.
  ///
  /// In en, this message translates to:
  /// **'Add member'**
  String get tileAddMember;

  /// No description provided for @schedulePostsOf.
  ///
  /// In en, this message translates to:
  /// **'Posts of {duty}'**
  String schedulePostsOf(String duty);

  /// No description provided for @memberCanBeScheduled.
  ///
  /// In en, this message translates to:
  /// **'Can be scheduled'**
  String get memberCanBeScheduled;

  /// No description provided for @memberNotScheduled.
  ///
  /// In en, this message translates to:
  /// **'Not put on duties'**
  String get memberNotScheduled;

  /// No description provided for @shiftWord.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get shiftWord;

  /// No description provided for @postShiftCount.
  ///
  /// In en, this message translates to:
  /// **'Number of shifts'**
  String get postShiftCount;

  /// No description provided for @postExtraCount.
  ///
  /// In en, this message translates to:
  /// **'Create other posts like this'**
  String get postExtraCount;

  /// No description provided for @postExtraHelp.
  ///
  /// In en, this message translates to:
  /// **'They get the same shifts and are named \"Name 2\", \"Name 3\" and so on. Open each one afterwards to rename it or change its shifts.'**
  String get postExtraHelp;

  /// No description provided for @postsCreated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Post created} other{{count} posts created}}'**
  String postsCreated(int count);

  /// No description provided for @groupDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get groupDelete;

  /// No description provided for @groupDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String groupDeleteTitle(String name);

  /// No description provided for @groupDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The group and everything in it is deleted for all members: duties, schedules, tasks and chats. This cannot be undone.'**
  String get groupDeleteBody;

  /// No description provided for @groupDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get groupDeleteConfirm;

  /// No description provided for @postCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get postCompleted;

  /// No description provided for @slotOpen.
  ///
  /// In en, this message translates to:
  /// **'Not chosen yet: tap to choose a member'**
  String get slotOpen;

  /// No description provided for @slotAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign'**
  String get slotAssign;

  /// No description provided for @slotChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get slotChange;

  /// No description provided for @viewGridTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show the full grid'**
  String get viewGridTooltip;

  /// No description provided for @viewPostsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show the posts'**
  String get viewPostsTooltip;

  /// No description provided for @warnObey.
  ///
  /// In en, this message translates to:
  /// **'Do not assign'**
  String get warnObey;

  /// No description provided for @warnIgnore.
  ///
  /// In en, this message translates to:
  /// **'Ignore and assign'**
  String get warnIgnore;

  /// No description provided for @warnDefaultReason.
  ///
  /// In en, this message translates to:
  /// **'Confirmed by the scheduler'**
  String get warnDefaultReason;

  /// No description provided for @shareButton.
  ///
  /// In en, this message translates to:
  /// **'Share with group'**
  String get shareButton;

  /// No description provided for @slotPerson.
  ///
  /// In en, this message translates to:
  /// **'Person {n}'**
  String slotPerson(int n);

  /// No description provided for @pickerNobodyFree.
  ///
  /// In en, this message translates to:
  /// **'Nobody is free for this place.'**
  String get pickerNobodyFree;

  /// No description provided for @pickerMore.
  ///
  /// In en, this message translates to:
  /// **'Already assigned or not allowed ({count})'**
  String pickerMore(int count);

  /// No description provided for @scheduleOneDay.
  ///
  /// In en, this message translates to:
  /// **'One day'**
  String get scheduleOneDay;

  /// No description provided for @scheduleOneWeek.
  ///
  /// In en, this message translates to:
  /// **'One week'**
  String get scheduleOneWeek;

  /// No description provided for @scheduleDateOfDuty.
  ///
  /// In en, this message translates to:
  /// **'Date of the duty'**
  String get scheduleDateOfDuty;

  /// No description provided for @scheduleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get scheduleEdit;

  /// No description provided for @slotSwap.
  ///
  /// In en, this message translates to:
  /// **'Swap with another person'**
  String get slotSwap;

  /// No description provided for @slotSwapNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody else is placed yet to swap with.'**
  String get slotSwapNobody;

  /// No description provided for @taskDaysAndPeople.
  ///
  /// In en, this message translates to:
  /// **'Days and people'**
  String get taskDaysAndPeople;

  /// No description provided for @slotSwapWith.
  ///
  /// In en, this message translates to:
  /// **'Swap {name} with…'**
  String slotSwapWith(String name);

  /// No description provided for @taskStartsOn.
  ///
  /// In en, this message translates to:
  /// **'Starts on'**
  String get taskStartsOn;

  /// No description provided for @taskEndsOn.
  ///
  /// In en, this message translates to:
  /// **'Ends on'**
  String get taskEndsOn;

  /// No description provided for @taskSameDay.
  ///
  /// In en, this message translates to:
  /// **'The same day (a one-day task)'**
  String get taskSameDay;

  /// No description provided for @taskSaveAndShare.
  ///
  /// In en, this message translates to:
  /// **'Save and share with them'**
  String get taskSaveAndShare;

  /// No description provided for @taskShared.
  ///
  /// In en, this message translates to:
  /// **'Saved. The people were told they have this task.'**
  String get taskShared;

  /// No description provided for @chatFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get chatFilterAll;

  /// No description provided for @chatFilterGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get chatFilterGroups;

  /// No description provided for @chatFilterFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get chatFilterFavorites;

  /// No description provided for @chatNoFavorites.
  ///
  /// In en, this message translates to:
  /// **'No favorite chats yet. Tap the star on a chat to add it here.'**
  String get chatNoFavorites;

  /// No description provided for @chatFavorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get chatFavorite;

  /// No description provided for @taskPostInChat.
  ///
  /// In en, this message translates to:
  /// **'Also post it in the group chat'**
  String get taskPostInChat;

  /// No description provided for @taskPostInChatHelp.
  ///
  /// In en, this message translates to:
  /// **'Everybody in the group sees the task and who has it. The people chosen are told in any case.'**
  String get taskPostInChatHelp;

  /// No description provided for @taskGroupMessage.
  ///
  /// In en, this message translates to:
  /// **'New task: {title}. Assigned to: {names}.'**
  String taskGroupMessage(String title, String names);

  /// No description provided for @imageView.
  ///
  /// In en, this message translates to:
  /// **'View image'**
  String get imageView;

  /// No description provided for @groupView.
  ///
  /// In en, this message translates to:
  /// **'View group'**
  String get groupView;

  /// No description provided for @groupChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change group picture'**
  String get groupChangePhoto;

  /// No description provided for @groupChangeBanner.
  ///
  /// In en, this message translates to:
  /// **'Change banner image'**
  String get groupChangeBanner;

  /// No description provided for @groupInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Group info'**
  String get groupInfoTitle;

  /// No description provided for @communityInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Community info'**
  String get communityInfoTitle;

  /// No description provided for @drawerMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get drawerMenu;

  /// No description provided for @drawerDutiesSection.
  ///
  /// In en, this message translates to:
  /// **'Duties and scheduling'**
  String get drawerDutiesSection;

  /// No description provided for @drawerPeopleSection.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get drawerPeopleSection;

  /// No description provided for @drawerTaskList.
  ///
  /// In en, this message translates to:
  /// **'Task list'**
  String get drawerTaskList;

  /// No description provided for @memberProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get memberProfileTitle;

  /// No description provided for @memberPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get memberPhone;

  /// No description provided for @memberDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get memberDisabled;

  /// No description provided for @memberEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled in the group'**
  String get memberEnabled;

  /// No description provided for @memberEnabledHelp.
  ///
  /// In en, this message translates to:
  /// **'Sees the group and can be scheduled and given tasks.'**
  String get memberEnabledHelp;

  /// No description provided for @memberDisabledHelp.
  ///
  /// In en, this message translates to:
  /// **'The group is closed to them until you enable them again.'**
  String get memberDisabledHelp;

  /// No description provided for @memberDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get memberDisable;

  /// No description provided for @memberDisableBody.
  ///
  /// In en, this message translates to:
  /// **'They no longer see the group or its chat, nothing new reaches them, and they cannot be put on a schedule or given a task. You can enable them again at any time.'**
  String get memberDisableBody;

  /// No description provided for @railShowLabels.
  ///
  /// In en, this message translates to:
  /// **'Show names'**
  String get railShowLabels;

  /// No description provided for @railHideLabels.
  ///
  /// In en, this message translates to:
  /// **'Hide names'**
  String get railHideLabels;

  /// No description provided for @memberDisableTitle.
  ///
  /// In en, this message translates to:
  /// **'Disable {name}?'**
  String memberDisableTitle(String name);

  /// No description provided for @navMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get navMembers;

  /// No description provided for @cropBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop the banner'**
  String get cropBannerTitle;

  /// No description provided for @cropPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop the group picture'**
  String get cropPhotoTitle;

  /// No description provided for @cropHelp.
  ///
  /// In en, this message translates to:
  /// **'Drag and pinch to choose the part of the picture that is kept.'**
  String get cropHelp;

  /// No description provided for @cropPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get cropPreview;

  /// No description provided for @cropPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'How it will look'**
  String get cropPreviewTitle;

  /// No description provided for @cropNotSavedYet.
  ///
  /// In en, this message translates to:
  /// **'Not saved yet. Press Save to use this picture, or go back to change it.'**
  String get cropNotSavedYet;

  /// No description provided for @cropDiscard.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get cropDiscard;

  /// No description provided for @memberMakeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get memberMakeAdmin;

  /// No description provided for @memberMakeAdminHelp.
  ///
  /// In en, this message translates to:
  /// **'Gives them every responsibility of the group (duties, schedules, tasks, members, settings).'**
  String get memberMakeAdminHelp;

  /// No description provided for @memberRemoveAdminRole.
  ///
  /// In en, this message translates to:
  /// **'Remove admin role'**
  String get memberRemoveAdminRole;

  /// No description provided for @memberHandOver.
  ///
  /// In en, this message translates to:
  /// **'Hand over the group (make owner)'**
  String get memberHandOver;

  /// No description provided for @chatDeleted.
  ///
  /// In en, this message translates to:
  /// **'This message was deleted'**
  String get chatDeleted;

  /// No description provided for @chatReplyPrivately.
  ///
  /// In en, this message translates to:
  /// **'Reply privately'**
  String get chatReplyPrivately;

  /// No description provided for @chatReplyNow.
  ///
  /// In en, this message translates to:
  /// **'Reply now'**
  String get chatReplyNow;

  /// No description provided for @chatSeenBy.
  ///
  /// In en, this message translates to:
  /// **'Seen by'**
  String get chatSeenBy;

  /// No description provided for @chatDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete message'**
  String get chatDeleteMessage;

  /// No description provided for @chatDeleteMessageTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this message?'**
  String get chatDeleteMessageTitle;

  /// No description provided for @chatDeleteMessageBody.
  ///
  /// In en, this message translates to:
  /// **'It disappears for everybody in the chat. The people it was sent to will see that a message was deleted.'**
  String get chatDeleteMessageBody;

  /// No description provided for @chatNobodyYet.
  ///
  /// In en, this message translates to:
  /// **'Nobody has received it yet.'**
  String get chatNobodyYet;

  /// No description provided for @chatReaders.
  ///
  /// In en, this message translates to:
  /// **'Who got your message'**
  String get chatReaders;

  /// No description provided for @chatRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get chatRead;

  /// No description provided for @chatDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered, not read yet'**
  String get chatDelivered;

  /// No description provided for @imageViewProfile.
  ///
  /// In en, this message translates to:
  /// **'View profile image'**
  String get imageViewProfile;

  /// No description provided for @profileUsername.
  ///
  /// In en, this message translates to:
  /// **'User name (optional)'**
  String get profileUsername;

  /// No description provided for @profileUsernameHelp.
  ///
  /// In en, this message translates to:
  /// **'Shown with your name in chats, like @name. 3 to 24 letters, digits, dots or underscores.'**
  String get profileUsernameHelp;

  /// No description provided for @memberUsername.
  ///
  /// In en, this message translates to:
  /// **'User name'**
  String get memberUsername;

  /// No description provided for @schedulePostsOn.
  ///
  /// In en, this message translates to:
  /// **'{on} of {total} posts on'**
  String schedulePostsOn(int on, int total);

  /// No description provided for @shareDutiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Duties in this schedule'**
  String get shareDutiesTitle;

  /// No description provided for @shareDutyLine.
  ///
  /// In en, this message translates to:
  /// **'{dates}'**
  String shareDutyLine(Object dates);

  /// No description provided for @sharedAllDuties.
  ///
  /// In en, this message translates to:
  /// **'All duties'**
  String get sharedAllDuties;

  /// No description provided for @communityTabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get communityTabOverview;

  /// No description provided for @communityTabGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get communityTabGroups;

  /// No description provided for @communityTabLibrary.
  ///
  /// In en, this message translates to:
  /// **'Duties & Tasks'**
  String get communityTabLibrary;

  /// No description provided for @communityTabAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get communityTabAnnouncements;

  /// No description provided for @communitySuperAdmin.
  ///
  /// In en, this message translates to:
  /// **'You are the admin of this community'**
  String get communitySuperAdmin;

  /// No description provided for @communitySuperAdminHelp.
  ///
  /// In en, this message translates to:
  /// **'You make the groups and choose their admins, give them duties and tasks, and send announcements.'**
  String get communitySuperAdminHelp;

  /// No description provided for @communityQuickStart.
  ///
  /// In en, this message translates to:
  /// **'Start here'**
  String get communityQuickStart;

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Duties & tasks'**
  String get libraryTitle;

  /// No description provided for @libraryNew.
  ///
  /// In en, this message translates to:
  /// **'New duty or task'**
  String get libraryNew;

  /// No description provided for @libraryNewDuty.
  ///
  /// In en, this message translates to:
  /// **'Duty'**
  String get libraryNewDuty;

  /// No description provided for @libraryNewDutyHelp.
  ///
  /// In en, this message translates to:
  /// **'Posts, shifts and how many people; each chosen group gets its own copy.'**
  String get libraryNewDutyHelp;

  /// No description provided for @libraryNewTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get libraryNewTask;

  /// No description provided for @libraryNewTaskHelp.
  ///
  /// In en, this message translates to:
  /// **'What and when; each group admin chooses the people.'**
  String get libraryNewTaskHelp;

  /// No description provided for @libraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing has been made for the groups yet.'**
  String get libraryEmpty;

  /// No description provided for @libraryEmptyAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make a duty or a task here once and give it to the groups you choose. Each group admin then manages their own copy.'**
  String get libraryEmptyAdmin;

  /// No description provided for @libraryNoGroups.
  ///
  /// In en, this message translates to:
  /// **'Not given to any group yet'**
  String get libraryNoGroups;

  /// No description provided for @libraryGivenTo.
  ///
  /// In en, this message translates to:
  /// **'Given to these groups'**
  String get libraryGivenTo;

  /// No description provided for @libraryGiveMore.
  ///
  /// In en, this message translates to:
  /// **'Give to more groups'**
  String get libraryGiveMore;

  /// No description provided for @librarySend.
  ///
  /// In en, this message translates to:
  /// **'Give to the groups'**
  String get librarySend;

  /// No description provided for @libraryChooseGroups.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one group.'**
  String get libraryChooseGroups;

  /// No description provided for @libraryGiveTo.
  ///
  /// In en, this message translates to:
  /// **'Give it to these groups'**
  String get libraryGiveTo;

  /// No description provided for @libraryAllGroups.
  ///
  /// In en, this message translates to:
  /// **'Choose all groups'**
  String get libraryAllGroups;

  /// No description provided for @libraryTaskPeopleNote.
  ///
  /// In en, this message translates to:
  /// **'The task arrives without people; each group admin chooses who does it.'**
  String get libraryTaskPeopleNote;

  /// No description provided for @libraryPosts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 post} other{{count} posts}}'**
  String libraryPosts(int count);

  /// No description provided for @libraryGiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Give {title} to…'**
  String libraryGiveTitle(String title);

  /// No description provided for @librarySent.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Given to 1 group} other{Given to {count} groups}}'**
  String librarySent(int count);

  /// No description provided for @libraryEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit and save'**
  String get libraryEditTitle;

  /// No description provided for @librarySave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get librarySave;

  /// No description provided for @librarySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. The copies in the groups were updated.'**
  String get librarySaved;

  /// No description provided for @announceTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get announceTitle;

  /// No description provided for @announceBody.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get announceBody;

  /// No description provided for @announceSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get announceSend;

  /// No description provided for @announceNew.
  ///
  /// In en, this message translates to:
  /// **'New announcement'**
  String get announceNew;

  /// No description provided for @announceNewCommunity.
  ///
  /// In en, this message translates to:
  /// **'Announcement to group admins'**
  String get announceNewCommunity;

  /// No description provided for @announceNewGroup.
  ///
  /// In en, this message translates to:
  /// **'Announcement to the group'**
  String get announceNewGroup;

  /// No description provided for @announceToAdmins.
  ///
  /// In en, this message translates to:
  /// **'Send to the admins of these groups'**
  String get announceToAdmins;

  /// No description provided for @announceNote.
  ///
  /// In en, this message translates to:
  /// **'Add a note for your members (optional)'**
  String get announceNote;

  /// No description provided for @announceForward.
  ///
  /// In en, this message translates to:
  /// **'Send to members'**
  String get announceForward;

  /// No description provided for @announceForwardTo.
  ///
  /// In en, this message translates to:
  /// **'Forward to my members'**
  String get announceForwardTo;

  /// No description provided for @announceForwarded.
  ///
  /// In en, this message translates to:
  /// **'Sent to the members of the group.'**
  String get announceForwarded;

  /// No description provided for @announceForwardedBadge.
  ///
  /// In en, this message translates to:
  /// **'Forwarded'**
  String get announceForwardedBadge;

  /// No description provided for @announceWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the admin'**
  String get announceWaiting;

  /// No description provided for @announceEmptyAdmin.
  ///
  /// In en, this message translates to:
  /// **'Nothing announced yet. Tap Announce to write to the admins of the groups you choose; they pass it on to their members.'**
  String get announceEmptyAdmin;

  /// No description provided for @announceEmptyMember.
  ///
  /// In en, this message translates to:
  /// **'Announcements from the community to your group admin appear here. Announcements for your group are in the group menu.'**
  String get announceEmptyMember;

  /// No description provided for @announceFromCommunity.
  ///
  /// In en, this message translates to:
  /// **'From the community'**
  String get announceFromCommunity;

  /// No description provided for @groupAnnouncementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get groupAnnouncementsTitle;

  /// No description provided for @groupAnnouncementsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No announcements for this group yet.'**
  String get groupAnnouncementsEmpty;

  /// No description provided for @notifLibraryPublished.
  ///
  /// In en, this message translates to:
  /// **'New from your community: {title}. It is in your group.'**
  String notifLibraryPublished(String title);

  /// No description provided for @notifLibraryUpdated.
  ///
  /// In en, this message translates to:
  /// **'{title} was changed by the community. Your copy was kept because a schedule uses it.'**
  String notifLibraryUpdated(String title);

  /// No description provided for @notifJointInvited.
  ///
  /// In en, this message translates to:
  /// **'{host} invited your group to schedule together: {name}.'**
  String notifJointInvited(String host, String name);

  /// No description provided for @notifAnnouncementReceived.
  ///
  /// In en, this message translates to:
  /// **'Community announcement for {group}: {title}. You can forward it to your members.'**
  String notifAnnouncementReceived(String group, String title);

  /// No description provided for @notifGroupAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Announcement in {group}: {title}'**
  String notifGroupAnnouncement(String group, String title);

  /// No description provided for @announceSentToAdmins.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Sent to 1 group admin} other{Sent to {count} group admins}}'**
  String announceSentToAdmins(int count);

  /// No description provided for @announceForwardTitle.
  ///
  /// In en, this message translates to:
  /// **'Send to the members of {group}'**
  String announceForwardTitle(String group);

  /// No description provided for @communityPhotoChange.
  ///
  /// In en, this message translates to:
  /// **'Community picture'**
  String get communityPhotoChange;

  /// No description provided for @communityBannerChange.
  ///
  /// In en, this message translates to:
  /// **'Community banner'**
  String get communityBannerChange;

  /// No description provided for @libraryDutiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Duties'**
  String get libraryDutiesTitle;

  /// No description provided for @libraryNewDutyFab.
  ///
  /// In en, this message translates to:
  /// **'New duty'**
  String get libraryNewDutyFab;

  /// No description provided for @libraryGroupsWithDuty.
  ///
  /// In en, this message translates to:
  /// **'Groups that have this duty'**
  String get libraryGroupsWithDuty;

  /// No description provided for @libraryGiveOthers.
  ///
  /// In en, this message translates to:
  /// **'Give it to other groups'**
  String get libraryGiveOthers;

  /// No description provided for @libraryRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get libraryRemove;

  /// No description provided for @libraryRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'The group loses this duty with its posts. This is refused if the group already used it in a schedule.'**
  String get libraryRemoveBody;

  /// No description provided for @notifLibraryRemoved.
  ///
  /// In en, this message translates to:
  /// **'{title} was taken back by the community.'**
  String notifLibraryRemoved(String title);

  /// No description provided for @libraryRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Take the duty back from {group}?'**
  String libraryRemoveTitle(String group);

  /// No description provided for @dutyFromCommunity.
  ///
  /// In en, this message translates to:
  /// **'Duty from the community'**
  String get dutyFromCommunity;

  /// No description provided for @dutyFromCommunityHelp.
  ///
  /// In en, this message translates to:
  /// **'You can switch posts on or off and change the number of people. Adding, removing or renaming posts is done by the community admin.'**
  String get dutyFromCommunityHelp;

  /// No description provided for @shiftPeopleEdit.
  ///
  /// In en, this message translates to:
  /// **'People on {shift}'**
  String shiftPeopleEdit(String shift);

  /// No description provided for @libraryEditButton.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get libraryEditButton;

  /// No description provided for @libraryPostsHeading.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get libraryPostsHeading;

  /// No description provided for @libraryGiveToOptional.
  ///
  /// In en, this message translates to:
  /// **'Give it to groups now (you can also do it later)'**
  String get libraryGiveToOptional;

  /// No description provided for @communityHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get communityHome;

  /// No description provided for @communityChatsRow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 group} other{{count} groups}}'**
  String communityChatsRow(int count);

  /// No description provided for @libraryGroupCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 group} other{{count} groups}}'**
  String libraryGroupCount(int count);

  /// No description provided for @announceNewCommunityHelp.
  ///
  /// In en, this message translates to:
  /// **'Write the announcement, then choose the groups. Only the admins of those groups receive it; each admin can forward it to their own members.'**
  String get announceNewCommunityHelp;

  /// No description provided for @announceNewGroupHelp.
  ///
  /// In en, this message translates to:
  /// **'Every member of your group will see this in the group announcements and in the chat.'**
  String get announceNewGroupHelp;

  /// No description provided for @slotsSchedulingDay.
  ///
  /// In en, this message translates to:
  /// **'You are scheduling'**
  String get slotsSchedulingDay;

  /// No description provided for @slotsToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get slotsToday;

  /// No description provided for @slotsSameEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Same people on every day'**
  String get slotsSameEveryDay;

  /// No description provided for @notifTaskToday.
  ///
  /// In en, this message translates to:
  /// **'Today you have the task: {task}'**
  String notifTaskToday(String task);

  /// No description provided for @taskDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get taskDelete;

  /// No description provided for @rosterChoosePeople.
  ///
  /// In en, this message translates to:
  /// **'Who does the task?'**
  String get rosterChoosePeople;

  /// No description provided for @rosterAddPeople.
  ///
  /// In en, this message translates to:
  /// **'Choose people'**
  String get rosterAddPeople;

  /// No description provided for @rosterNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody yet'**
  String get rosterNobody;

  /// No description provided for @rosterNoDays.
  ///
  /// In en, this message translates to:
  /// **'The task has no day in this period.'**
  String get rosterNoDays;

  /// No description provided for @rosterConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm and save'**
  String get rosterConfirm;

  /// No description provided for @rosterAuto.
  ///
  /// In en, this message translates to:
  /// **'Fill automatically'**
  String get rosterAuto;

  /// No description provided for @rosterAutoTitle.
  ///
  /// In en, this message translates to:
  /// **'Fill automatically'**
  String get rosterAutoTitle;

  /// No description provided for @rosterAutoHelp.
  ///
  /// In en, this message translates to:
  /// **'Everybody gets a fair turn. People who were not on this task in the period before come first, so the same people are not put on the same days again; nobody who is away is chosen. You can still change any day before saving.'**
  String get rosterAutoHelp;

  /// No description provided for @rosterPerDay.
  ///
  /// In en, this message translates to:
  /// **'People each day'**
  String get rosterPerDay;

  /// No description provided for @rosterAutoRun.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get rosterAutoRun;

  /// No description provided for @rosterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear the week'**
  String get rosterClear;

  /// No description provided for @rosterPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get rosterPickDate;

  /// No description provided for @rosterPrevWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous period'**
  String get rosterPrevWeek;

  /// No description provided for @rosterNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next period'**
  String get rosterNextWeek;

  /// No description provided for @rosterSavedShare.
  ///
  /// In en, this message translates to:
  /// **'Saved. Share it?'**
  String get rosterSavedShare;

  /// No description provided for @rosterShareBoth.
  ///
  /// In en, this message translates to:
  /// **'The group and each person'**
  String get rosterShareBoth;

  /// No description provided for @rosterShareGroup.
  ///
  /// In en, this message translates to:
  /// **'The group chat only'**
  String get rosterShareGroup;

  /// No description provided for @rosterSharePeople.
  ///
  /// In en, this message translates to:
  /// **'Each person only'**
  String get rosterSharePeople;

  /// No description provided for @rosterShareLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get rosterShareLater;

  /// No description provided for @rosterSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get rosterSaved;

  /// No description provided for @rosterSavedAndShared.
  ///
  /// In en, this message translates to:
  /// **'Saved and shared.'**
  String get rosterSavedAndShared;

  /// No description provided for @taskModeDayByDay.
  ///
  /// In en, this message translates to:
  /// **'Day by day'**
  String get taskModeDayByDay;

  /// No description provided for @notifTaskWeek.
  ///
  /// In en, this message translates to:
  /// **'{task}: you are on {days}'**
  String notifTaskWeek(String task, String days);

  /// No description provided for @rosterDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Done} =1{Done · 1 person} other{Done · {count} people}}'**
  String rosterDone(int count);

  /// No description provided for @rosterPickInterval.
  ///
  /// In en, this message translates to:
  /// **'Pick an interval'**
  String get rosterPickInterval;

  /// No description provided for @rosterIntervalMax.
  ///
  /// In en, this message translates to:
  /// **'Choose an interval of up to 62 days.'**
  String get rosterIntervalMax;

  /// No description provided for @assignedTitle.
  ///
  /// In en, this message translates to:
  /// **'Assigned tasks'**
  String get assignedTitle;

  /// No description provided for @assignedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No task has people assigned yet. Open a task and choose who does it on each day.'**
  String get assignedEmpty;

  /// No description provided for @assignedNotShared.
  ///
  /// In en, this message translates to:
  /// **'Saved, not shared yet'**
  String get assignedNotShared;

  /// No description provided for @assignedSentPeople.
  ///
  /// In en, this message translates to:
  /// **'Sent to the people'**
  String get assignedSentPeople;

  /// No description provided for @assignedSharedGroup.
  ///
  /// In en, this message translates to:
  /// **'Shared with the group'**
  String get assignedSharedGroup;

  /// No description provided for @assignedEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit assignment'**
  String get assignedEdit;

  /// No description provided for @assignedShare.
  ///
  /// In en, this message translates to:
  /// **'Share again'**
  String get assignedShare;

  /// No description provided for @assignedDeleteTask.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get assignedDeleteTask;

  /// No description provided for @assignedAllAccepted.
  ///
  /// In en, this message translates to:
  /// **'Everybody accepted'**
  String get assignedAllAccepted;

  /// No description provided for @assignedNobodyAccepted.
  ///
  /// In en, this message translates to:
  /// **'Nobody has accepted yet'**
  String get assignedNobodyAccepted;

  /// No description provided for @statusSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved, not sent'**
  String get statusSaved;

  /// No description provided for @statusSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get statusSent;

  /// No description provided for @statusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get statusAccepted;

  /// No description provided for @statusNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Not saved yet'**
  String get statusNotSaved;

  /// No description provided for @taskAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get taskAccept;

  /// No description provided for @taskAccepted.
  ///
  /// In en, this message translates to:
  /// **'You accepted this task.'**
  String get taskAccepted;

  /// No description provided for @taskWaitingYou.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you to accept'**
  String get taskWaitingYou;

  /// No description provided for @notifTaskAccepted.
  ///
  /// In en, this message translates to:
  /// **'{name} accepted the task {task}.'**
  String notifTaskAccepted(String name, String task);

  /// No description provided for @assignedPeopleDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}} · {people, plural, =1{1 person} other{{people} people}}'**
  String assignedPeopleDays(int days, int people);

  /// No description provided for @assignedAcceptedOf.
  ///
  /// In en, this message translates to:
  /// **'Accepted {accepted} of {total}'**
  String assignedAcceptedOf(int accepted, int total);

  /// No description provided for @overviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Today in the community'**
  String get overviewTitle;

  /// No description provided for @overviewCovered.
  ///
  /// In en, this message translates to:
  /// **'Places filled today'**
  String get overviewCovered;

  /// No description provided for @overviewNoPlaces.
  ///
  /// In en, this message translates to:
  /// **'No places to fill today.'**
  String get overviewNoPlaces;

  /// No description provided for @overviewOpen.
  ///
  /// In en, this message translates to:
  /// **'Open places'**
  String get overviewOpen;

  /// No description provided for @overviewAway.
  ///
  /// In en, this message translates to:
  /// **'People away'**
  String get overviewAway;

  /// No description provided for @overviewReplace.
  ///
  /// In en, this message translates to:
  /// **'Need a replacement'**
  String get overviewReplace;

  /// No description provided for @overviewAllGood.
  ///
  /// In en, this message translates to:
  /// **'Everything is covered today.'**
  String get overviewAllGood;

  /// No description provided for @overviewGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get overviewGroups;

  /// No description provided for @overviewSchedules.
  ///
  /// In en, this message translates to:
  /// **'Shared schedules'**
  String get overviewSchedules;

  /// No description provided for @overviewNoSchedule.
  ///
  /// In en, this message translates to:
  /// **'No schedule today'**
  String get overviewNoSchedule;

  /// No description provided for @communitySchedulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Shared schedules'**
  String get communitySchedulesTitle;

  /// No description provided for @communitySchedulesHelp.
  ///
  /// In en, this message translates to:
  /// **'The schedules the groups have shared. You can read them; only the group schedulers change them.'**
  String get communitySchedulesHelp;

  /// No description provided for @communitySchedulesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No group has shared a schedule yet.'**
  String get communitySchedulesEmpty;

  /// No description provided for @overviewFilledOf.
  ///
  /// In en, this message translates to:
  /// **'{filled} of {required}'**
  String overviewFilledOf(int filled, int required);

  /// No description provided for @communityTabNotices.
  ///
  /// In en, this message translates to:
  /// **'Notices'**
  String get communityTabNotices;

  /// No description provided for @myTasksNew.
  ///
  /// In en, this message translates to:
  /// **'New assignments'**
  String get myTasksNew;

  /// No description provided for @myTaskDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String myTaskDays(int count);

  /// No description provided for @scheduleCreateDuty.
  ///
  /// In en, this message translates to:
  /// **'Create a duty'**
  String get scheduleCreateDuty;

  /// No description provided for @menuSectionPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get menuSectionPeople;

  /// No description provided for @menuSectionWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get menuSectionWork;

  /// No description provided for @menuSectionMe.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get menuSectionMe;

  /// No description provided for @menuAddPeople.
  ///
  /// In en, this message translates to:
  /// **'Add people'**
  String get menuAddPeople;

  /// No description provided for @menuInviteLink.
  ///
  /// In en, this message translates to:
  /// **'Invite by link or QR code'**
  String get menuInviteLink;

  /// No description provided for @menuJoinRequests.
  ///
  /// In en, this message translates to:
  /// **'People asking to join'**
  String get menuJoinRequests;

  /// No description provided for @menuDuties.
  ///
  /// In en, this message translates to:
  /// **'Duties, posts and shifts'**
  String get menuDuties;

  /// No description provided for @menuSwaps.
  ///
  /// In en, this message translates to:
  /// **'Shift swaps'**
  String get menuSwaps;

  /// No description provided for @menuRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests to confirm'**
  String get menuRequests;

  /// No description provided for @menuStats.
  ///
  /// In en, this message translates to:
  /// **'Group statistics'**
  String get menuStats;

  /// No description provided for @menuJoinCode.
  ///
  /// In en, this message translates to:
  /// **'Join a joint schedule with a code'**
  String get menuJoinCode;

  /// No description provided for @menuMyAvailability.
  ///
  /// In en, this message translates to:
  /// **'My availability (sick or break)'**
  String get menuMyAvailability;

  /// No description provided for @menuMyStats.
  ///
  /// In en, this message translates to:
  /// **'My statistics'**
  String get menuMyStats;

  /// No description provided for @menuNewGroup.
  ///
  /// In en, this message translates to:
  /// **'Create a new group'**
  String get menuNewGroup;

  /// No description provided for @joinCommunityHelp.
  ///
  /// In en, this message translates to:
  /// **'Put this group inside an organisation (community) with a code.'**
  String get joinCommunityHelp;

  /// No description provided for @startTitle.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get startTitle;

  /// No description provided for @startStepGroup.
  ///
  /// In en, this message translates to:
  /// **'Make a group'**
  String get startStepGroup;

  /// No description provided for @startStepGroupHelp.
  ///
  /// In en, this message translates to:
  /// **'Each group has its own admin, members, chat, duties and tasks.'**
  String get startStepGroupHelp;

  /// No description provided for @startStepDuty.
  ///
  /// In en, this message translates to:
  /// **'Make a duty for your groups'**
  String get startStepDuty;

  /// No description provided for @startStepDutyHelp.
  ///
  /// In en, this message translates to:
  /// **'Name the posts and shifts once and give the duty to the groups you choose.'**
  String get startStepDutyHelp;

  /// No description provided for @startStepAnnounce.
  ///
  /// In en, this message translates to:
  /// **'Tell the group admins'**
  String get startStepAnnounce;

  /// No description provided for @startStepAnnounceHelp.
  ///
  /// In en, this message translates to:
  /// **'Send an announcement to the admins; they pass it on to their members.'**
  String get startStepAnnounceHelp;

  /// No description provided for @groupStartPeople.
  ///
  /// In en, this message translates to:
  /// **'Add the people of the group'**
  String get groupStartPeople;

  /// No description provided for @groupStartDuty.
  ///
  /// In en, this message translates to:
  /// **'Make a duty with its posts and shifts'**
  String get groupStartDuty;

  /// No description provided for @groupStartSchedule.
  ///
  /// In en, this message translates to:
  /// **'Make a schedule and share it'**
  String get groupStartSchedule;

  /// No description provided for @firstRunTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to DutyLink'**
  String get firstRunTitle;

  /// No description provided for @firstRunBody.
  ///
  /// In en, this message translates to:
  /// **'Chat with your team, plan who covers which post and shift, and give out tasks. Begin by making a group, or join one you were invited to.'**
  String get firstRunBody;

  /// No description provided for @firstRunGroup.
  ///
  /// In en, this message translates to:
  /// **'Create a group'**
  String get firstRunGroup;

  /// No description provided for @firstRunCommunity.
  ///
  /// In en, this message translates to:
  /// **'Create a community for an organisation'**
  String get firstRunCommunity;

  /// No description provided for @firstRunJoin.
  ///
  /// In en, this message translates to:
  /// **'Join with a link or code'**
  String get firstRunJoin;

  /// No description provided for @chatJointTitle.
  ///
  /// In en, this message translates to:
  /// **'Joint schedule · {name}'**
  String chatJointTitle(String name);

  /// No description provided for @taskActions.
  ///
  /// In en, this message translates to:
  /// **'Task actions'**
  String get taskActions;

  /// No description provided for @taskAssignPeople.
  ///
  /// In en, this message translates to:
  /// **'Assign people'**
  String get taskAssignPeople;

  /// No description provided for @taskPause.
  ///
  /// In en, this message translates to:
  /// **'Pause this task'**
  String get taskPause;

  /// No description provided for @taskResume.
  ///
  /// In en, this message translates to:
  /// **'Resume this task'**
  String get taskResume;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @attentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Needs your attention'**
  String get attentionTitle;

  /// No description provided for @attentionNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing waits for you. All caught up.'**
  String get attentionNone;

  /// No description provided for @quickSick.
  ///
  /// In en, this message translates to:
  /// **'Report sick or break'**
  String get quickSick;

  /// No description provided for @quickSwap.
  ///
  /// In en, this message translates to:
  /// **'Ask for a swap'**
  String get quickSwap;

  /// No description provided for @quickWhichGroup.
  ///
  /// In en, this message translates to:
  /// **'Which group?'**
  String get quickWhichGroup;

  /// No description provided for @attnJoin.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person asks to join} other{{count} people ask to join}}'**
  String attnJoin(int count);

  /// No description provided for @attnAvailability.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sick or break request to decide} other{{count} sick or break requests to decide}}'**
  String attnAvailability(int count);

  /// No description provided for @attnOpenPlaces.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 place needs a replacement} other{{count} places need a replacement}}'**
  String attnOpenPlaces(int count);

  /// No description provided for @attnSwapsApprove.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 swap to approve} other{{count} swaps to approve}}'**
  String attnSwapsApprove(int count);

  /// No description provided for @attnSwapsForMe.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{A colleague asks you to swap} other{{count} colleagues ask you to swap}}'**
  String attnSwapsForMe(int count);

  /// No description provided for @attnDrafts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 schedule starts soon and is not shared} other{{count} schedules start soon and are not shared}}'**
  String attnDrafts(int count);

  /// No description provided for @attnTasksReassign.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task day needs another person} other{{count} task days need another person}}'**
  String attnTasksReassign(int count);

  /// No description provided for @attnTasksUnaccepted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task day is not accepted yet} other{{count} task days are not accepted yet}}'**
  String attnTasksUnaccepted(int count);

  /// No description provided for @attnFrom.
  ///
  /// In en, this message translates to:
  /// **'from {date}'**
  String attnFrom(String date);

  /// No description provided for @menuWeekTables.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get menuWeekTables;

  /// No description provided for @permManageTables.
  ///
  /// In en, this message translates to:
  /// **'Can make and fill tables'**
  String get permManageTables;

  /// No description provided for @requestTypesTitle.
  ///
  /// In en, this message translates to:
  /// **'Kinds of request'**
  String get requestTypesTitle;

  /// No description provided for @requestTypesSettingsHelp.
  ///
  /// In en, this message translates to:
  /// **'What members can ask for (sick, break, …) and who confirms each'**
  String get requestTypesSettingsHelp;

  /// No description provided for @requestTypeNew.
  ///
  /// In en, this message translates to:
  /// **'New kind'**
  String get requestTypeNew;

  /// No description provided for @requestTypesHelp.
  ///
  /// In en, this message translates to:
  /// **'Members choose one of these when they ask to be away. For each kind, choose who confirms it. When nobody is chosen, the leaders who handle requests confirm it.'**
  String get requestTypesHelp;

  /// No description provided for @requestTypeHandlersConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirmed by the leaders who handle requests'**
  String get requestTypeHandlersConfirm;

  /// No description provided for @requestTypeConfirmedBy.
  ///
  /// In en, this message translates to:
  /// **'Confirmed by {names}'**
  String requestTypeConfirmedBy(String names);

  /// No description provided for @requestTypeKeepsWorking.
  ///
  /// In en, this message translates to:
  /// **'Does not take the person off duty'**
  String get requestTypeKeepsWorking;

  /// No description provided for @requestTypeNotUsed.
  ///
  /// In en, this message translates to:
  /// **'Not used'**
  String get requestTypeNotUsed;

  /// No description provided for @requestTypeNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Write a name.'**
  String get requestTypeNameRequired;

  /// No description provided for @requestTypeName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get requestTypeName;

  /// No description provided for @requestTypeNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example: Training, Family event'**
  String get requestTypeNameHint;

  /// No description provided for @requestTypeBlocks.
  ///
  /// In en, this message translates to:
  /// **'Takes the person off duty'**
  String get requestTypeBlocks;

  /// No description provided for @requestTypeBlocksHelp.
  ///
  /// In en, this message translates to:
  /// **'While it lasts, nobody can place this person on a schedule or a task.'**
  String get requestTypeBlocksHelp;

  /// No description provided for @requestTypeActive.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get requestTypeActive;

  /// No description provided for @requestTypeWhoConfirms.
  ///
  /// In en, this message translates to:
  /// **'Who confirms it'**
  String get requestTypeWhoConfirms;

  /// No description provided for @requestTypeWhoConfirmsHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose one or more members. Leave it empty and the leaders who handle requests confirm it.'**
  String get requestTypeWhoConfirmsHelp;

  /// No description provided for @requestOtherHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose the days. The people who confirm this kind of request get it at once.'**
  String get requestOtherHelp;

  /// No description provided for @requestNoteOther.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get requestNoteOther;

  /// No description provided for @notifRosterShared.
  ///
  /// In en, this message translates to:
  /// **'You are on \"{roster}\": {days}'**
  String notifRosterShared(String roster, String days);

  /// No description provided for @weekTablesTitle.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get weekTablesTitle;

  /// No description provided for @weekTablesWhoCanMake.
  ///
  /// In en, this message translates to:
  /// **'Who can make tables'**
  String get weekTablesWhoCanMake;

  /// No description provided for @weekTablesWhoCanMakeHelp.
  ///
  /// In en, this message translates to:
  /// **'Only you make tables, unless you give the right to a member here. Turn someone on to give it, off to take it back.'**
  String get weekTablesWhoCanMakeHelp;

  /// No description provided for @weekTablesAdminAlways.
  ///
  /// In en, this message translates to:
  /// **'Admin · always can'**
  String get weekTablesAdminAlways;

  /// No description provided for @weekTablesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No table yet.'**
  String get weekTablesEmpty;

  /// No description provided for @weekTablesEmptyMaker.
  ///
  /// In en, this message translates to:
  /// **'No table yet. Make one for anything you plan with people: cleaning by day of the week, the gate by date, teams or rooms…'**
  String get weekTablesEmptyMaker;

  /// No description provided for @weekTableNew.
  ///
  /// In en, this message translates to:
  /// **'New table'**
  String get weekTableNew;

  /// No description provided for @weekTableLastShared.
  ///
  /// In en, this message translates to:
  /// **'Last shared: {period}'**
  String weekTableLastShared(String period);

  /// No description provided for @weekTableEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Change the table'**
  String get weekTableEditTitle;

  /// No description provided for @weekTableNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Write a name.'**
  String get weekTableNameRequired;

  /// No description provided for @weekTableDaysRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one day.'**
  String get weekTableDaysRequired;

  /// No description provided for @weekTableColumnNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give every column a name.'**
  String get weekTableColumnNameRequired;

  /// No description provided for @weekTablePoolRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one person.'**
  String get weekTablePoolRequired;

  /// No description provided for @weekTableDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String weekTableDeleteTitle(String name);

  /// No description provided for @weekTableDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The table and all its sheets are deleted. Tables already shared stay in the chat.'**
  String get weekTableDeleteBody;

  /// No description provided for @weekTableName.
  ///
  /// In en, this message translates to:
  /// **'Table name'**
  String get weekTableName;

  /// No description provided for @weekTableNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example: Cleaning'**
  String get weekTableNameHint;

  /// No description provided for @weekTableDays.
  ///
  /// In en, this message translates to:
  /// **'Days (one row each)'**
  String get weekTableDays;

  /// No description provided for @weekTableColumns.
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get weekTableColumns;

  /// No description provided for @weekTableColumnsHelp.
  ///
  /// In en, this message translates to:
  /// **'What each column holds (a list of your data, or members) and how many in each place.'**
  String get weekTableColumnsHelp;

  /// No description provided for @weekTableColumnName.
  ///
  /// In en, this message translates to:
  /// **'Column name'**
  String get weekTableColumnName;

  /// No description provided for @weekTableFewerPeople.
  ///
  /// In en, this message translates to:
  /// **'Fewer'**
  String get weekTableFewerPeople;

  /// No description provided for @weekTableMorePeople.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get weekTableMorePeople;

  /// No description provided for @weekTablePeopleCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person} other{{count} people}}'**
  String weekTablePeopleCount(int count);

  /// No description provided for @weekTableAddColumn.
  ///
  /// In en, this message translates to:
  /// **'Add a column'**
  String get weekTableAddColumn;

  /// No description provided for @weekTableWho.
  ///
  /// In en, this message translates to:
  /// **'Who can be placed'**
  String get weekTableWho;

  /// No description provided for @weekTableEveryone.
  ///
  /// In en, this message translates to:
  /// **'Every member'**
  String get weekTableEveryone;

  /// No description provided for @weekTableChosenPeople.
  ///
  /// In en, this message translates to:
  /// **'Only the people I choose'**
  String get weekTableChosenPeople;

  /// No description provided for @weekTableChooseUpTo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Choose 1 person} other{Choose up to {count} people}}'**
  String weekTableChooseUpTo(int count);

  /// No description provided for @weekTableDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get weekTableDone;

  /// No description provided for @weekTableFillHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap a place to fill it, fill it automatically (fair, at random), copy a past sheet, or move and swap.'**
  String get weekTableFillHelp;

  /// No description provided for @weekTableSavedShare.
  ///
  /// In en, this message translates to:
  /// **'Saved. Share it?'**
  String get weekTableSavedShare;

  /// No description provided for @weekTableShareBoth.
  ///
  /// In en, this message translates to:
  /// **'The group and each person'**
  String get weekTableShareBoth;

  /// No description provided for @weekTableShareGroup.
  ///
  /// In en, this message translates to:
  /// **'The group chat only'**
  String get weekTableShareGroup;

  /// No description provided for @weekTableSharePeople.
  ///
  /// In en, this message translates to:
  /// **'Each person only'**
  String get weekTableSharePeople;

  /// No description provided for @weekTableShareLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get weekTableShareLater;

  /// No description provided for @weekTableSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get weekTableSaved;

  /// No description provided for @weekTableSavedAndShared.
  ///
  /// In en, this message translates to:
  /// **'Saved and shared.'**
  String get weekTableSavedAndShared;

  /// No description provided for @weekTablePrevWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get weekTablePrevWeek;

  /// No description provided for @weekTableNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get weekTableNextWeek;

  /// No description provided for @weekTableWeekOf.
  ///
  /// In en, this message translates to:
  /// **'Week of {date}'**
  String weekTableWeekOf(String date);

  /// No description provided for @weekTableStatusShared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get weekTableStatusShared;

  /// No description provided for @weekTableStatusSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved, not shared'**
  String get weekTableStatusSaved;

  /// No description provided for @weekTableStatusNew.
  ///
  /// In en, this message translates to:
  /// **'Not filled yet'**
  String get weekTableStatusNew;

  /// No description provided for @weekTableAuto.
  ///
  /// In en, this message translates to:
  /// **'Fill automatically'**
  String get weekTableAuto;

  /// No description provided for @weekTableClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get weekTableClear;

  /// No description provided for @weekTableNotShared.
  ///
  /// In en, this message translates to:
  /// **'This sheet has not been shared yet.'**
  String get weekTableNotShared;

  /// No description provided for @weekTableNobody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Nobody yet (1 place)} other{Nobody yet ({count} places)}}'**
  String weekTableNobody(int count);

  /// No description provided for @weekTableSaveAndShare.
  ///
  /// In en, this message translates to:
  /// **'Save and share'**
  String get weekTableSaveAndShare;

  /// No description provided for @weekTableAlreadyIn.
  ///
  /// In en, this message translates to:
  /// **'Already in {column}'**
  String weekTableAlreadyIn(String column);

  /// No description provided for @weekTablePeriod.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String weekTablePeriod(String from, String to);

  /// No description provided for @weekTableRowsKind.
  ///
  /// In en, this message translates to:
  /// **'What are the rows?'**
  String get weekTableRowsKind;

  /// No description provided for @weekTableRowsWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Days of the week'**
  String get weekTableRowsWeekdays;

  /// No description provided for @weekTableRowsWeekdaysHelp.
  ///
  /// In en, this message translates to:
  /// **'One row per day you choose. Each sheet is one week.'**
  String get weekTableRowsWeekdaysHelp;

  /// No description provided for @weekTableRowsDates.
  ///
  /// In en, this message translates to:
  /// **'Calendar days'**
  String get weekTableRowsDates;

  /// No description provided for @weekTableRowsDatesHelp.
  ///
  /// In en, this message translates to:
  /// **'You choose the dates of each sheet: one row per day.'**
  String get weekTableRowsDatesHelp;

  /// No description provided for @weekTableRowsCustom.
  ///
  /// In en, this message translates to:
  /// **'My own rows'**
  String get weekTableRowsCustom;

  /// No description provided for @weekTableRowsCustomHelp.
  ///
  /// In en, this message translates to:
  /// **'Rows you name, like teams, rooms or places. You choose the dates each sheet covers.'**
  String get weekTableRowsCustomHelp;

  /// No description provided for @weekTableDatesDays.
  ///
  /// In en, this message translates to:
  /// **'Days of the week to include'**
  String get weekTableDatesDays;

  /// No description provided for @weekTableRowNames.
  ///
  /// In en, this message translates to:
  /// **'Rows'**
  String get weekTableRowNames;

  /// No description provided for @weekTableRowName.
  ///
  /// In en, this message translates to:
  /// **'Row name'**
  String get weekTableRowName;

  /// No description provided for @weekTableAddRow.
  ///
  /// In en, this message translates to:
  /// **'Add a row'**
  String get weekTableAddRow;

  /// No description provided for @weekTableRowsRequired.
  ///
  /// In en, this message translates to:
  /// **'Give every row a different name.'**
  String get weekTableRowsRequired;

  /// No description provided for @weekTableChangeDates.
  ///
  /// In en, this message translates to:
  /// **'Change the dates'**
  String get weekTableChangeDates;

  /// No description provided for @weekTableDatesMax.
  ///
  /// In en, this message translates to:
  /// **'Choose at most 62 days.'**
  String get weekTableDatesMax;

  /// No description provided for @weekTablePrevPeriod.
  ///
  /// In en, this message translates to:
  /// **'Previous sheet'**
  String get weekTablePrevPeriod;

  /// No description provided for @weekTableNextPeriod.
  ///
  /// In en, this message translates to:
  /// **'Next sheet'**
  String get weekTableNextPeriod;

  /// No description provided for @weekTableCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy a past sheet'**
  String get weekTableCopy;

  /// No description provided for @weekTableCopyTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy which sheet?'**
  String get weekTableCopyTitle;

  /// No description provided for @weekTableNoPastSheets.
  ///
  /// In en, this message translates to:
  /// **'No saved sheet yet.'**
  String get weekTableNoPastSheets;

  /// No description provided for @weekTableCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied. Check it, then save.'**
  String get weekTableCopied;

  /// No description provided for @weekTableSwap.
  ///
  /// In en, this message translates to:
  /// **'Move or swap'**
  String get weekTableSwap;

  /// No description provided for @weekTableSwapStop.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get weekTableSwapStop;

  /// No description provided for @weekTableSwapHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap a filled cell, then another cell: they swap, or it moves where there is room.'**
  String get weekTableSwapHelp;

  /// No description provided for @weekTableHistory.
  ///
  /// In en, this message translates to:
  /// **'Saved sheets'**
  String get weekTableHistory;

  /// No description provided for @weekTableSheetFilled.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{empty} =1{1 place filled} other{{count} places filled}}'**
  String weekTableSheetFilled(int count);

  /// No description provided for @weekTableMoveHere.
  ///
  /// In en, this message translates to:
  /// **'Move here'**
  String get weekTableMoveHere;

  /// No description provided for @joinScan.
  ///
  /// In en, this message translates to:
  /// **'Scan the QR code'**
  String get joinScan;

  /// No description provided for @joinScanHelp.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the group\'s QR code.'**
  String get joinScanHelp;

  /// No description provided for @joinCameraProblem.
  ///
  /// In en, this message translates to:
  /// **'The camera cannot be used here. Go back and paste the invite link instead.'**
  String get joinCameraProblem;

  /// No description provided for @joinOr.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get joinOr;

  /// No description provided for @joinContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get joinContinue;

  /// No description provided for @joinAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin: {name}'**
  String joinAdmin(String name);

  /// No description provided for @joinMembers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String joinMembers(int count);

  /// No description provided for @joinAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'You are already a member of this group.'**
  String get joinAlreadyMember;

  /// No description provided for @joinAlreadyAsked.
  ///
  /// In en, this message translates to:
  /// **'You already asked to join. The admin has not answered yet.'**
  String get joinAlreadyAsked;

  /// No description provided for @joinApprovalNote.
  ///
  /// In en, this message translates to:
  /// **'The admin checks your request. You join the group once it is accepted.'**
  String get joinApprovalNote;

  /// No description provided for @joinNote.
  ///
  /// In en, this message translates to:
  /// **'A note for the admin (optional)'**
  String get joinNote;

  /// No description provided for @joinNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Who you are: your rank, unit or role'**
  String get joinNoteHint;

  /// No description provided for @joinUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update my request'**
  String get joinUpdate;

  /// No description provided for @joinOtherLink.
  ///
  /// In en, this message translates to:
  /// **'Use another QR code or link'**
  String get joinOtherLink;

  /// No description provided for @joinSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get joinSentTitle;

  /// No description provided for @joinSentBody.
  ///
  /// In en, this message translates to:
  /// **'The admin of {group} will check it. You will be told when you are accepted.'**
  String joinSentBody(String group);

  /// No description provided for @joinDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get joinDone;

  /// No description provided for @requestsHelp.
  ///
  /// In en, this message translates to:
  /// **'People who used the QR code or invite link. They join only when you accept.'**
  String get requestsHelp;

  /// No description provided for @requestsNoNote.
  ///
  /// In en, this message translates to:
  /// **'No note'**
  String get requestsNoNote;

  /// No description provided for @notifJoinRequest.
  ///
  /// In en, this message translates to:
  /// **'{name} asks to join {group}.'**
  String notifJoinRequest(String name, String group);

  /// No description provided for @notifJoinApproved.
  ///
  /// In en, this message translates to:
  /// **'Your request to join a group was accepted.'**
  String get notifJoinApproved;

  /// No description provided for @tablesData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get tablesData;

  /// No description provided for @tablesMakeData.
  ///
  /// In en, this message translates to:
  /// **'Create data'**
  String get tablesMakeData;

  /// No description provided for @tablesSteps.
  ///
  /// In en, this message translates to:
  /// **'Two steps:\n1. Make a table, like in a word processor: rows, columns, merged cells, titles and dates.\n2. Tap a cell and check what goes in it. Type a new value and tap Add: it joins the data of the table and is ready for every cell. Fill by hand or automatically, then share.'**
  String get tablesSteps;

  /// No description provided for @dataHelp.
  ///
  /// In en, this message translates to:
  /// **'Lists of values you fill tables with, like meals, rooms or tasks. Make a list once and use it in any table.'**
  String get dataHelp;

  /// No description provided for @dataEmpty.
  ///
  /// In en, this message translates to:
  /// **'No data yet. Tap \"New data\" to make your first list.'**
  String get dataEmpty;

  /// No description provided for @dataNew.
  ///
  /// In en, this message translates to:
  /// **'New data'**
  String get dataNew;

  /// No description provided for @dataName.
  ///
  /// In en, this message translates to:
  /// **'Name of the data'**
  String get dataName;

  /// No description provided for @dataNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example: Meals, Rooms, Tasks'**
  String get dataNameHint;

  /// No description provided for @dataValues.
  ///
  /// In en, this message translates to:
  /// **'Values'**
  String get dataValues;

  /// No description provided for @dataValuesHint.
  ///
  /// In en, this message translates to:
  /// **'One value per line, for example:\nRice\nBeans\nChapati'**
  String get dataValuesHint;

  /// No description provided for @dataValuesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No value yet} =1{1 value} other{{count} values}}'**
  String dataValuesCount(int count);

  /// No description provided for @dataNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Write a name.'**
  String get dataNameRequired;

  /// No description provided for @dataValuesRequired.
  ///
  /// In en, this message translates to:
  /// **'Write at least one value.'**
  String get dataValuesRequired;

  /// No description provided for @dataValuesTwice.
  ///
  /// In en, this message translates to:
  /// **'A value is written twice.'**
  String get dataValuesTwice;

  /// No description provided for @dataUsedBy.
  ///
  /// In en, this message translates to:
  /// **'Used by: {tables}'**
  String dataUsedBy(String tables);

  /// No description provided for @dataNotUsed.
  ///
  /// In en, this message translates to:
  /// **'Not used by a table yet'**
  String get dataNotUsed;

  /// No description provided for @dataDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String dataDeleteTitle(String name);

  /// No description provided for @dataDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Tables already filled keep what they show.'**
  String get dataDeleteBody;

  /// No description provided for @weekTableLines.
  ///
  /// In en, this message translates to:
  /// **'Lines in each row'**
  String get weekTableLines;

  /// No description provided for @weekTableLinesHelp.
  ///
  /// In en, this message translates to:
  /// **'Split each row into lines in the other columns, for example Morning and Evening.'**
  String get weekTableLinesHelp;

  /// No description provided for @weekTableLinesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 line} other{{count} lines}}'**
  String weekTableLinesCount(int count);

  /// No description provided for @weekTableFewerLines.
  ///
  /// In en, this message translates to:
  /// **'Fewer lines'**
  String get weekTableFewerLines;

  /// No description provided for @weekTableMoreLines.
  ///
  /// In en, this message translates to:
  /// **'More lines'**
  String get weekTableMoreLines;

  /// No description provided for @weekTableLineNames.
  ///
  /// In en, this message translates to:
  /// **'Names of the lines (optional: name all, or none)'**
  String get weekTableLineNames;

  /// No description provided for @weekTableLineName.
  ///
  /// In en, this message translates to:
  /// **'Line {number}'**
  String weekTableLineName(int number);

  /// No description provided for @weekTableLineHintFirst.
  ///
  /// In en, this message translates to:
  /// **'For example: Morning'**
  String get weekTableLineHintFirst;

  /// No description provided for @weekTableLineHintNext.
  ///
  /// In en, this message translates to:
  /// **'For example: Evening'**
  String get weekTableLineHintNext;

  /// No description provided for @weekTableLineNamesRequired.
  ///
  /// In en, this message translates to:
  /// **'Name every line, or none.'**
  String get weekTableLineNamesRequired;

  /// No description provided for @weekTableHolds.
  ///
  /// In en, this message translates to:
  /// **'Holds'**
  String get weekTableHolds;

  /// No description provided for @weekTableHoldsList.
  ///
  /// In en, this message translates to:
  /// **'{name} ({count} values)'**
  String weekTableHoldsList(String name, int count);

  /// No description provided for @weekTableHoldsPeople.
  ///
  /// In en, this message translates to:
  /// **'Members of the group'**
  String get weekTableHoldsPeople;

  /// No description provided for @weekTableChooseData.
  ///
  /// In en, this message translates to:
  /// **'Choose the data'**
  String get weekTableChooseData;

  /// No description provided for @weekTableDataRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose what every column holds.'**
  String get weekTableDataRequired;

  /// No description provided for @weekTableHowMany.
  ///
  /// In en, this message translates to:
  /// **'How many in each place'**
  String get weekTableHowMany;

  /// No description provided for @weekTableNoData.
  ///
  /// In en, this message translates to:
  /// **'First create the data this table is filled with (meals, rooms, tasks…).'**
  String get weekTableNoData;

  /// No description provided for @weekTableEditData.
  ///
  /// In en, this message translates to:
  /// **'Create or change data'**
  String get weekTableEditData;

  /// No description provided for @weekTableChooseValues.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Choose 1} other{Choose up to {count}}}'**
  String weekTableChooseValues(int count);

  /// No description provided for @weekTableNotFilled.
  ///
  /// In en, this message translates to:
  /// **'Not filled yet'**
  String get weekTableNotFilled;

  /// No description provided for @tableAddHere.
  ///
  /// In en, this message translates to:
  /// **'Add it here too'**
  String get tableAddHere;

  /// No description provided for @tableAlign.
  ///
  /// In en, this message translates to:
  /// **'Align'**
  String get tableAlign;

  /// No description provided for @tableApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get tableApply;

  /// No description provided for @tableBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get tableBold;

  /// No description provided for @tableCellText.
  ///
  /// In en, this message translates to:
  /// **'What the cell says'**
  String get tableCellText;

  /// No description provided for @tableClearCell.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get tableClearCell;

  /// No description provided for @tableColLeft.
  ///
  /// In en, this message translates to:
  /// **'Column left'**
  String get tableColLeft;

  /// No description provided for @tableColRight.
  ///
  /// In en, this message translates to:
  /// **'Column right'**
  String get tableColRight;

  /// No description provided for @tableColumnNumber.
  ///
  /// In en, this message translates to:
  /// **'column {number}'**
  String tableColumnNumber(int number);

  /// No description provided for @tableDayOfSheet.
  ///
  /// In en, this message translates to:
  /// **'Day {number} of the sheet'**
  String tableDayOfSheet(int number);

  /// No description provided for @tableDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get tableDayTitle;

  /// No description provided for @tableDeleteCols.
  ///
  /// In en, this message translates to:
  /// **'Delete columns'**
  String get tableDeleteCols;

  /// No description provided for @tableDeleteRows.
  ///
  /// In en, this message translates to:
  /// **'Delete rows'**
  String get tableDeleteRows;

  /// No description provided for @tableEditCell.
  ///
  /// In en, this message translates to:
  /// **'Edit the cell'**
  String get tableEditCell;

  /// No description provided for @tableEditCells.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Edit the cell} other{Edit {count} cells}}'**
  String tableEditCells(int count);

  /// No description provided for @tableEveryDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Sheets of 1 day} other{Sheets of {count} days}}'**
  String tableEveryDays(int count);

  /// No description provided for @tableFillDataRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose the data of every place to fill (Cell → Edit).'**
  String get tableFillDataRequired;

  /// No description provided for @tableFollowingDays.
  ///
  /// In en, this message translates to:
  /// **'Following days, one per cell'**
  String get tableFollowingDays;

  /// No description provided for @tableHeaderCols.
  ///
  /// In en, this message translates to:
  /// **'Title columns'**
  String get tableHeaderCols;

  /// No description provided for @tableHeaderMerge.
  ///
  /// In en, this message translates to:
  /// **'Merged cells cannot cross the title rows or columns.'**
  String get tableHeaderMerge;

  /// No description provided for @tableHeaderRows.
  ///
  /// In en, this message translates to:
  /// **'Title rows'**
  String get tableHeaderRows;

  /// No description provided for @tableHeaders.
  ///
  /// In en, this message translates to:
  /// **'Titles'**
  String get tableHeaders;

  /// No description provided for @tableHeadersHelp.
  ///
  /// In en, this message translates to:
  /// **'Title rows and columns stay in view while the rest scrolls.'**
  String get tableHeadersHelp;

  /// No description provided for @tableHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap a cell to choose it, tap it again to edit it. Use the tools below like in a word processor.'**
  String get tableHelp;

  /// No description provided for @tableLastCol.
  ///
  /// In en, this message translates to:
  /// **'A table keeps at least one column.'**
  String get tableLastCol;

  /// No description provided for @tableLastRow.
  ///
  /// In en, this message translates to:
  /// **'A table keeps at least one row.'**
  String get tableLastRow;

  /// No description provided for @tableMaxCols.
  ///
  /// In en, this message translates to:
  /// **'A table has at most {count} columns.'**
  String tableMaxCols(int count);

  /// No description provided for @tableMaxRows.
  ///
  /// In en, this message translates to:
  /// **'A table has at most {count} rows.'**
  String tableMaxRows(int count);

  /// No description provided for @tableMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get tableMerge;

  /// No description provided for @tableMoveFirst.
  ///
  /// In en, this message translates to:
  /// **'Tap a filled place first.'**
  String get tableMoveFirst;

  /// No description provided for @tableMoveSameKind.
  ///
  /// In en, this message translates to:
  /// **'It can only go to a place that holds the same kind of thing.'**
  String get tableMoveSameKind;

  /// No description provided for @tableMoveWhere.
  ///
  /// In en, this message translates to:
  /// **'Put it where?'**
  String get tableMoveWhere;

  /// No description provided for @tableMoveWhich.
  ///
  /// In en, this message translates to:
  /// **'Move which one?'**
  String get tableMoveWhich;

  /// No description provided for @tableNarrower.
  ///
  /// In en, this message translates to:
  /// **'Narrower'**
  String get tableNarrower;

  /// No description provided for @tablePeriod.
  ///
  /// In en, this message translates to:
  /// **'Sheet days'**
  String get tablePeriod;

  /// No description provided for @tablePeriodDays.
  ///
  /// In en, this message translates to:
  /// **'Days in a sheet'**
  String get tablePeriodDays;

  /// No description provided for @tablePeriodHelp.
  ///
  /// In en, this message translates to:
  /// **'Each filled copy of the table (a sheet) covers these days. Date cells show its days.'**
  String get tablePeriodHelp;

  /// No description provided for @tablePeriodMonday.
  ///
  /// In en, this message translates to:
  /// **'A sheet starts on a Monday'**
  String get tablePeriodMonday;

  /// No description provided for @tableRowAbove.
  ///
  /// In en, this message translates to:
  /// **'Row above'**
  String get tableRowAbove;

  /// No description provided for @tableRowBelow.
  ///
  /// In en, this message translates to:
  /// **'Row below'**
  String get tableRowBelow;

  /// No description provided for @tableSelectMore.
  ///
  /// In en, this message translates to:
  /// **'Select more'**
  String get tableSelectMore;

  /// No description provided for @tableSelectMoreHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap another cell: the block between is chosen (to merge, style or edit them together).'**
  String get tableSelectMoreHelp;

  /// No description provided for @tableShade.
  ///
  /// In en, this message translates to:
  /// **'Shading'**
  String get tableShade;

  /// No description provided for @tableSize.
  ///
  /// In en, this message translates to:
  /// **'{rows} × {cols}'**
  String tableSize(int rows, int cols);

  /// No description provided for @tableSplit.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get tableSplit;

  /// No description provided for @tableStarterBlank.
  ///
  /// In en, this message translates to:
  /// **'Blank table'**
  String get tableStarterBlank;

  /// No description provided for @tableStarterBlankHelp.
  ///
  /// In en, this message translates to:
  /// **'Rows and columns to shape freely.'**
  String get tableStarterBlankHelp;

  /// No description provided for @tableStarterCalendarHelp.
  ///
  /// In en, this message translates to:
  /// **'One row for each day of a sheet, with its date.'**
  String get tableStarterCalendarHelp;

  /// No description provided for @tableStarterColumns.
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get tableStarterColumns;

  /// No description provided for @tableStarterNamedHelp.
  ///
  /// In en, this message translates to:
  /// **'Rows you name yourself: teams, rooms, places…'**
  String get tableStarterNamedHelp;

  /// No description provided for @tableStarterRows.
  ///
  /// In en, this message translates to:
  /// **'Rows'**
  String get tableStarterRows;

  /// No description provided for @tableStarterWeekHelp.
  ///
  /// In en, this message translates to:
  /// **'The days you choose as rows, each split into lines if you want (morning, evening).'**
  String get tableStarterWeekHelp;

  /// No description provided for @tableStartersHelp.
  ///
  /// In en, this message translates to:
  /// **'Start from one of these; afterwards change anything: add or delete rows and columns, merge cells, write titles.'**
  String get tableStartersHelp;

  /// No description provided for @tableSwapWith.
  ///
  /// In en, this message translates to:
  /// **'Swap with {name}'**
  String tableSwapWith(String name);

  /// No description provided for @tableTabCell.
  ///
  /// In en, this message translates to:
  /// **'Cell'**
  String get tableTabCell;

  /// No description provided for @tableTabLayout.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get tableTabLayout;

  /// No description provided for @tableTabSheet.
  ///
  /// In en, this message translates to:
  /// **'Sheet'**
  String get tableTabSheet;

  /// No description provided for @tableTabStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get tableTabStyle;

  /// No description provided for @tableTapToFill.
  ///
  /// In en, this message translates to:
  /// **'Tap to fill'**
  String get tableTapToFill;

  /// No description provided for @tableTypeDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get tableTypeDate;

  /// No description provided for @tableTypeDateHelp.
  ///
  /// In en, this message translates to:
  /// **'Shows the date of a day of each sheet.'**
  String get tableTypeDateHelp;

  /// No description provided for @tableTypeFill.
  ///
  /// In en, this message translates to:
  /// **'To fill'**
  String get tableTypeFill;

  /// No description provided for @tableTypeFillHelp.
  ///
  /// In en, this message translates to:
  /// **'A place filled on each sheet: from your data, with members, or typed.'**
  String get tableTypeFillHelp;

  /// No description provided for @tableTypeHere.
  ///
  /// In en, this message translates to:
  /// **'Write in this place'**
  String get tableTypeHere;

  /// No description provided for @tableTypeText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get tableTypeText;

  /// No description provided for @tableTypeTextHelp.
  ///
  /// In en, this message translates to:
  /// **'A title or label that stays the same on every sheet.'**
  String get tableTypeTextHelp;

  /// No description provided for @tableTyped.
  ///
  /// In en, this message translates to:
  /// **'Typed by hand'**
  String get tableTyped;

  /// No description provided for @tableUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get tableUndo;

  /// No description provided for @tableWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get tableWeekly;

  /// No description provided for @tableWider.
  ///
  /// In en, this message translates to:
  /// **'Wider'**
  String get tableWider;

  /// No description provided for @tableUseStarter.
  ///
  /// In en, this message translates to:
  /// **'Use this'**
  String get tableUseStarter;

  /// No description provided for @tableCellAt.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, column {col}'**
  String tableCellAt(int row, int col);

  /// No description provided for @tableClosePanel.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get tableClosePanel;

  /// No description provided for @tableColumnHolds.
  ///
  /// In en, this message translates to:
  /// **'Column holds…'**
  String get tableColumnHolds;

  /// No description provided for @tableLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get tableLeave;

  /// No description provided for @tableManySelected.
  ///
  /// In en, this message translates to:
  /// **'Several cells are chosen: merge or style them with Layout and Style, or tap one cell to fill it.'**
  String get tableManySelected;

  /// No description provided for @tableMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get tableMembers;

  /// No description provided for @tableNextCell.
  ///
  /// In en, this message translates to:
  /// **'Next cell'**
  String get tableNextCell;

  /// No description provided for @tableNoMembers.
  ///
  /// In en, this message translates to:
  /// **'No member to choose.'**
  String get tableNoMembers;

  /// No description provided for @tableNoValues.
  ///
  /// In en, this message translates to:
  /// **'This data has no values yet.'**
  String get tableNoValues;

  /// No description provided for @tablePickAuto.
  ///
  /// In en, this message translates to:
  /// **'Filled automatically with'**
  String get tablePickAuto;

  /// No description provided for @tableRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get tableRename;

  /// No description provided for @tableSaveFirst.
  ///
  /// In en, this message translates to:
  /// **'Save the table first, then fill it automatically.'**
  String get tableSaveFirst;

  /// No description provided for @tableShowDate.
  ///
  /// In en, this message translates to:
  /// **'Show a date of the sheet'**
  String get tableShowDate;

  /// No description provided for @tableTabFill.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get tableTabFill;

  /// No description provided for @tableTabTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get tableTabTable;

  /// No description provided for @tableTapHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap a cell: check what goes in it, or write a title. Use the tabs below to change the table like in a word processor.'**
  String get tableTapHelp;

  /// No description provided for @tableTitleText.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get tableTitleText;

  /// No description provided for @tableUnsavedBody.
  ///
  /// In en, this message translates to:
  /// **'What you changed since the last save will be lost.'**
  String get tableUnsavedBody;

  /// No description provided for @tableUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving?'**
  String get tableUnsavedTitle;

  /// No description provided for @tableWrite.
  ///
  /// In en, this message translates to:
  /// **'Write'**
  String get tableWrite;

  /// No description provided for @tableWriteHere.
  ///
  /// In en, this message translates to:
  /// **'Write in this cell'**
  String get tableWriteHere;

  /// No description provided for @tableCellFull.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This cell holds 1 value.} other{This cell holds at most {count} values.}}'**
  String tableCellFull(int count);

  /// Chip and tool: the values a table is filled with.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get tableData;

  /// No description provided for @tableDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Data of this table'**
  String get tableDataTitle;

  /// No description provided for @tableDataHelp.
  ///
  /// In en, this message translates to:
  /// **'What the cells of this table are filled with, one per line: meals, rooms, names, tasks.'**
  String get tableDataHelp;

  /// No description provided for @tableDataEmpty.
  ///
  /// In en, this message translates to:
  /// **'No data yet. Type a value below and tap Add: it goes in this cell and stays in the data of the table.'**
  String get tableDataEmpty;

  /// No description provided for @tableDataAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get tableDataAdd;

  /// No description provided for @tableDataAddHint.
  ///
  /// In en, this message translates to:
  /// **'New value, for example Rice'**
  String get tableDataAddHint;

  /// No description provided for @tableDataTooMany.
  ///
  /// In en, this message translates to:
  /// **'A table holds up to {count} values.'**
  String tableDataTooMany(int count);

  /// No description provided for @tableDataTooLong.
  ///
  /// In en, this message translates to:
  /// **'A value has at most {count} characters.'**
  String tableDataTooLong(int count);

  /// No description provided for @homeGoodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get homeGoodMorning;

  /// No description provided for @homeGoodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get homeGoodAfternoon;

  /// No description provided for @homeGoodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get homeGoodEvening;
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
      <String>['en', 'fr', 'rw'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
    case 'rw':
      return AppLocalizationsRw();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
