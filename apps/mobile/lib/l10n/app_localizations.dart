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

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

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
  /// **'Sending codes is not set up for this project yet.'**
  String get authNotEnabled;

  /// No description provided for @authNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check your internet connection.'**
  String get authNetwork;

  /// No description provided for @authInvalidLogin.
  ///
  /// In en, this message translates to:
  /// **'The phone number or the password is wrong.'**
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

  /// No description provided for @contactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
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

  /// No description provided for @groupInviteLink.
  ///
  /// In en, this message translates to:
  /// **'Invite link / QR code'**
  String get groupInviteLink;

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

  /// No description provided for @tileDirectory.
  ///
  /// In en, this message translates to:
  /// **'Directory'**
  String get tileDirectory;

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

  /// No description provided for @taskAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get taskAccept;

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
  /// **'My availability'**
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
  /// **'Send a request'**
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
  /// **'{count, plural, =1{1 report to confirm} other{{count} reports to confirm}}'**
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

  /// No description provided for @requestTypesTitle.
  ///
  /// In en, this message translates to:
  /// **'Request forms'**
  String get requestTypesTitle;

  /// No description provided for @requestTypesSettingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Forms members fill in to ask for something, and who confirms each'**
  String get requestTypesSettingsHelp;

  /// No description provided for @requestTypeNew.
  ///
  /// In en, this message translates to:
  /// **'New form'**
  String get requestTypeNew;

  /// No description provided for @requestTypesHelp.
  ///
  /// In en, this message translates to:
  /// **'The forms members of this group fill in to ask for something: sick leave, a permission, equipment, anything the group needs. Only the group admin makes them. For each form, choose who confirms it; when nobody is chosen, the admin and the leaders who handle requests confirm it.'**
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
  /// **'Form name'**
  String get requestTypeName;

  /// No description provided for @requestTypeNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example: Sick leave, Permission, Equipment'**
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
  /// **'Fill in the form. The people who confirm it get it at once.'**
  String get requestOtherHelp;

  /// No description provided for @requestNoteOther.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get requestNoteOther;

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

  /// No description provided for @cellFilled.
  ///
  /// In en, this message translates to:
  /// **'{filled} of {total}'**
  String cellFilled(int filled, int total);

  /// No description provided for @cellFull.
  ///
  /// In en, this message translates to:
  /// **'All {count} places are taken: untick someone first.'**
  String cellFull(int count);

  /// No description provided for @cellLocked.
  ///
  /// In en, this message translates to:
  /// **'{name} is locked in this place: unlock first (press and hold the place).'**
  String cellLocked(String name);

  /// No description provided for @cellInHere.
  ///
  /// In en, this message translates to:
  /// **'In this shift ({count})'**
  String cellInHere(int count);

  /// No description provided for @cellDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get cellDone;

  /// No description provided for @dutyShiftCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 shift} other{{count} shifts}}'**
  String dutyShiftCount(int count);

  /// No description provided for @dutyPeopleADay.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person a day} other{{count} people a day}}'**
  String dutyPeopleADay(int count);

  /// No description provided for @dutyRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get dutyRunning;

  /// No description provided for @dutyPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get dutyPaused;

  /// No description provided for @dutyMakeSchedule.
  ///
  /// In en, this message translates to:
  /// **'Make a schedule'**
  String get dutyMakeSchedule;

  /// No description provided for @dutiesSteps.
  ///
  /// In en, this message translates to:
  /// **'1. Make a duty, for example Station Security.\n2. Add its posts (Main Gate, Patrol) with their shifts and how many people each needs.\n3. Make a schedule: fill it automatically, or tap a shift of a day and tick its people. Then share it with the group.'**
  String get dutiesSteps;

  /// No description provided for @postDays.
  ///
  /// In en, this message translates to:
  /// **'Which days'**
  String get postDays;

  /// No description provided for @schedulePeriod.
  ///
  /// In en, this message translates to:
  /// **'How long'**
  String get schedulePeriod;

  /// No description provided for @scheduleTwoWeeks.
  ///
  /// In en, this message translates to:
  /// **'Two weeks'**
  String get scheduleTwoWeeks;

  /// No description provided for @scheduleOneMonth.
  ///
  /// In en, this message translates to:
  /// **'One month'**
  String get scheduleOneMonth;

  /// No description provided for @periodTwoWeeks.
  ///
  /// In en, this message translates to:
  /// **'Two weeks from'**
  String get periodTwoWeeks;

  /// No description provided for @periodMonth.
  ///
  /// In en, this message translates to:
  /// **'Month from'**
  String get periodMonth;

  /// No description provided for @contactsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search a name or number'**
  String get contactsSearch;

  /// No description provided for @contactsOnDutyLink.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{On DutyLink} =1{On DutyLink (1)} other{On DutyLink ({count})}}'**
  String contactsOnDutyLink(int count);

  /// No description provided for @contactsToInvite.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Invite to DutyLink (1)} other{Invite to DutyLink ({count})}}'**
  String contactsToInvite(int count);

  /// No description provided for @contactsInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get contactsInvite;

  /// No description provided for @contactsMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get contactsMore;

  /// No description provided for @inviteSmsText.
  ///
  /// In en, this message translates to:
  /// **'Let\'s use DutyLink for our duty rosters, tasks and team chat. Get it here: {link}'**
  String inviteSmsText(String link);

  /// No description provided for @inviteSmsNoApp.
  ///
  /// In en, this message translates to:
  /// **'No SMS app could be opened on this phone.'**
  String get inviteSmsNoApp;

  /// No description provided for @addByNumber.
  ///
  /// In en, this message translates to:
  /// **'Add by phone number'**
  String get addByNumber;

  /// No description provided for @addByNumberHelp.
  ///
  /// In en, this message translates to:
  /// **'Someone who is not in your contacts'**
  String get addByNumberHelp;

  /// No description provided for @addByNumberHint.
  ///
  /// In en, this message translates to:
  /// **'0788 123 456 or +250 788 123 456'**
  String get addByNumberHint;

  /// No description provided for @addByNumberFind.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get addByNumberFind;

  /// No description provided for @addNumberNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Not on DutyLink yet'**
  String get addNumberNotFoundTitle;

  /// No description provided for @addNumberNotFound.
  ///
  /// In en, this message translates to:
  /// **'Nobody uses DutyLink with {number} yet. Send them an SMS with the link to the app; once they sign in with this number you can add them.'**
  String addNumberNotFound(String number);

  /// No description provided for @addNumberAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'{name} is already in this group.'**
  String addNumberAlreadyMember(String name);

  /// No description provided for @chatsNewChat.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get chatsNewChat;

  /// No description provided for @contactsSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get contactsSeeAll;

  /// No description provided for @contactsFindFriends.
  ///
  /// In en, this message translates to:
  /// **'See which of your contacts use DutyLink, and invite the others.'**
  String get contactsFindFriends;

  /// No description provided for @contactsAllowShort.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get contactsAllowShort;

  /// No description provided for @welcomeFeatureRosters.
  ///
  /// In en, this message translates to:
  /// **'Duty rosters filled fairly, in a few taps'**
  String get welcomeFeatureRosters;

  /// No description provided for @welcomeFeatureTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks, reminders and requests in one place'**
  String get welcomeFeatureTasks;

  /// No description provided for @welcomeFeatureChat.
  ///
  /// In en, this message translates to:
  /// **'Chat with your team, like WhatsApp'**
  String get welcomeFeatureChat;

  /// No description provided for @lockReason.
  ///
  /// In en, this message translates to:
  /// **'Open DutyLink'**
  String get lockReason;

  /// No description provided for @lockTitle.
  ///
  /// In en, this message translates to:
  /// **'DutyLink is locked'**
  String get lockTitle;

  /// No description provided for @lockBody.
  ///
  /// In en, this message translates to:
  /// **'Use your fingerprint, face or the screen lock of this phone to open it.'**
  String get lockBody;

  /// No description provided for @lockUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get lockUnlock;

  /// No description provided for @lockNeedsScreenLock.
  ///
  /// In en, this message translates to:
  /// **'Set a screen lock (PIN, pattern or fingerprint) on this phone first.'**
  String get lockNeedsScreenLock;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy and security'**
  String get settingsPrivacy;

  /// No description provided for @settingsAppLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get settingsAppLock;

  /// No description provided for @settingsAppLockHelp.
  ///
  /// In en, this message translates to:
  /// **'Ask for your fingerprint, face or screen lock to open DutyLink.'**
  String get settingsAppLockHelp;

  /// No description provided for @settingsLockAfter.
  ///
  /// In en, this message translates to:
  /// **'Lock after'**
  String get settingsLockAfter;

  /// No description provided for @lockAfterNow.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get lockAfterNow;

  /// No description provided for @lockAfterMinute.
  ///
  /// In en, this message translates to:
  /// **'After 1 minute'**
  String get lockAfterMinute;

  /// No description provided for @lockAfter30.
  ///
  /// In en, this message translates to:
  /// **'After 30 minutes'**
  String get lockAfter30;

  /// No description provided for @settingsLockedChatsHelp.
  ///
  /// In en, this message translates to:
  /// **'To lock a chat, open it and choose Lock chat in its menu.'**
  String get settingsLockedChatsHelp;

  /// No description provided for @chatLock.
  ///
  /// In en, this message translates to:
  /// **'Lock chat'**
  String get chatLock;

  /// No description provided for @chatUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock chat'**
  String get chatUnlock;

  /// No description provided for @chatLockedDone.
  ///
  /// In en, this message translates to:
  /// **'Chat locked. Find it in Locked chats at the top of Chats.'**
  String get chatLockedDone;

  /// No description provided for @chatUnlockedDone.
  ///
  /// In en, this message translates to:
  /// **'Chat unlocked.'**
  String get chatUnlockedDone;

  /// No description provided for @lockedChats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Locked chats (1)} other{Locked chats ({count})}}'**
  String lockedChats(int count);

  /// No description provided for @lockedChatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Locked chats'**
  String get lockedChatsTitle;

  /// No description provided for @lockedChatsReason.
  ///
  /// In en, this message translates to:
  /// **'Open locked chats'**
  String get lockedChatsReason;

  /// No description provided for @chatLockedBody.
  ///
  /// In en, this message translates to:
  /// **'This chat is locked.'**
  String get chatLockedBody;

  /// No description provided for @chatDisappearing.
  ///
  /// In en, this message translates to:
  /// **'Disappearing messages'**
  String get chatDisappearing;

  /// No description provided for @disappearHelp.
  ///
  /// In en, this message translates to:
  /// **'New messages in this chat disappear for everyone after the time you choose.'**
  String get disappearHelp;

  /// No description provided for @disappearOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get disappearOff;

  /// No description provided for @disappear24h.
  ///
  /// In en, this message translates to:
  /// **'24 hours'**
  String get disappear24h;

  /// No description provided for @disappear7d.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get disappear7d;

  /// No description provided for @disappear90d.
  ///
  /// In en, this message translates to:
  /// **'90 days'**
  String get disappear90d;

  /// No description provided for @requestTypesNone.
  ///
  /// In en, this message translates to:
  /// **'No form yet: members cannot send a request until you make one.'**
  String get requestTypesNone;

  /// No description provided for @requestTypeDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete this form'**
  String get requestTypeDelete;

  /// No description provided for @requestTypeDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String requestTypeDeleteTitle(String name);

  /// No description provided for @requestTypeDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Members can no longer send it. Requests already sent keep their answers.'**
  String get requestTypeDeleteBody;

  /// No description provided for @statusNoKinds.
  ///
  /// In en, this message translates to:
  /// **'Your group has no request forms yet. The group admin makes them.'**
  String get statusNoKinds;

  /// No description provided for @chatUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This message can\'t be read on this phone (it was locked for another phone\'s key).'**
  String get chatUnreadable;

  /// No description provided for @chatEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Messages are end-to-end encrypted. No one outside this chat, not even DutyLink, can read them.'**
  String get chatEncrypted;

  /// No description provided for @chatNotEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Messages are not end-to-end encrypted yet: someone in this chat uses an older DutyLink.'**
  String get chatNotEncrypted;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsLook.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get settingsLook;

  /// No description provided for @lookSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as the phone'**
  String get lookSystem;

  /// No description provided for @lookLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lookLight;

  /// No description provided for @lookDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get lookDark;

  /// No description provided for @settingsWallpaper.
  ///
  /// In en, this message translates to:
  /// **'Chat wallpaper'**
  String get settingsWallpaper;

  /// No description provided for @wallpaperPlain.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get wallpaperPlain;

  /// No description provided for @wallpaperSky.
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get wallpaperSky;

  /// No description provided for @wallpaperMint.
  ///
  /// In en, this message translates to:
  /// **'Mint'**
  String get wallpaperMint;

  /// No description provided for @wallpaperSand.
  ///
  /// In en, this message translates to:
  /// **'Sand'**
  String get wallpaperSand;

  /// No description provided for @wallpaperLavender.
  ///
  /// In en, this message translates to:
  /// **'Lavender'**
  String get wallpaperLavender;

  /// No description provided for @wallpaperSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get wallpaperSunset;

  /// No description provided for @wallpaperDots.
  ///
  /// In en, this message translates to:
  /// **'Dots'**
  String get wallpaperDots;

  /// No description provided for @wallpaperNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get wallpaperNight;

  /// No description provided for @chatsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search chats'**
  String get chatsSearch;

  /// No description provided for @chatFilterUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get chatFilterUnread;

  /// No description provided for @requestFormsSend.
  ///
  /// In en, this message translates to:
  /// **'Send a request'**
  String get requestFormsSend;

  /// No description provided for @requestTypeDescription.
  ///
  /// In en, this message translates to:
  /// **'What members should know (optional)'**
  String get requestTypeDescription;

  /// No description provided for @requestTypeDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'For example: add a photo of the medical note.'**
  String get requestTypeDescriptionHint;

  /// No description provided for @requestTypeAsksDates.
  ///
  /// In en, this message translates to:
  /// **'Ask for the days (from – to)'**
  String get requestTypeAsksDates;

  /// No description provided for @requestTypeAsksDatesHelp.
  ///
  /// In en, this message translates to:
  /// **'Turn this off for requests that are not about days, like equipment or a document.'**
  String get requestTypeAsksDatesHelp;

  /// No description provided for @requestTypeNoDays.
  ///
  /// In en, this message translates to:
  /// **'No days'**
  String get requestTypeNoDays;

  /// No description provided for @requestTypeQuestions.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get requestTypeQuestions;

  /// No description provided for @requestTypeQuestionsHelp.
  ///
  /// In en, this message translates to:
  /// **'Members answer these when they send the request; the people who confirm it see the answers.'**
  String get requestTypeQuestionsHelp;

  /// No description provided for @requestTypeNoQuestions.
  ///
  /// In en, this message translates to:
  /// **'No questions: members only add a note.'**
  String get requestTypeNoQuestions;

  /// No description provided for @questionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a question'**
  String get questionAdd;

  /// No description provided for @questionNew.
  ///
  /// In en, this message translates to:
  /// **'New question'**
  String get questionNew;

  /// No description provided for @questionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit the question'**
  String get questionEdit;

  /// No description provided for @questionLabel.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get questionLabel;

  /// No description provided for @questionLabelHint.
  ///
  /// In en, this message translates to:
  /// **'For example: Where will you be?'**
  String get questionLabelHint;

  /// No description provided for @questionLabelRequired.
  ///
  /// In en, this message translates to:
  /// **'Write the question.'**
  String get questionLabelRequired;

  /// No description provided for @questionTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Kind of answer'**
  String get questionTypeTitle;

  /// No description provided for @questionTypeText.
  ///
  /// In en, this message translates to:
  /// **'Short answer'**
  String get questionTypeText;

  /// No description provided for @questionTypeLongText.
  ///
  /// In en, this message translates to:
  /// **'Paragraph'**
  String get questionTypeLongText;

  /// No description provided for @questionTypeNumber.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get questionTypeNumber;

  /// No description provided for @questionTypeDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get questionTypeDate;

  /// No description provided for @questionTypeYesNo.
  ///
  /// In en, this message translates to:
  /// **'Yes or no'**
  String get questionTypeYesNo;

  /// No description provided for @questionTypeChoice.
  ///
  /// In en, this message translates to:
  /// **'One of a list'**
  String get questionTypeChoice;

  /// No description provided for @questionTypePhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get questionTypePhoto;

  /// No description provided for @questionRequired.
  ///
  /// In en, this message translates to:
  /// **'Must be answered'**
  String get questionRequired;

  /// No description provided for @questionOptions.
  ///
  /// In en, this message translates to:
  /// **'Choices, one per line'**
  String get questionOptions;

  /// No description provided for @questionOptionsTooFew.
  ///
  /// In en, this message translates to:
  /// **'Write at least two different choices.'**
  String get questionOptionsTooFew;

  /// No description provided for @questionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get questionDone;

  /// No description provided for @questionMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get questionMoveUp;

  /// No description provided for @questionDelete.
  ///
  /// In en, this message translates to:
  /// **'Remove the question'**
  String get questionDelete;

  /// No description provided for @questionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No questions} =1{1 question} other{{count} questions}}'**
  String questionCount(int count);

  /// No description provided for @formAnswerMissing.
  ///
  /// In en, this message translates to:
  /// **'Please answer: {question}'**
  String formAnswerMissing(String question);

  /// No description provided for @formYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get formYes;

  /// No description provided for @formNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get formNo;

  /// No description provided for @formChooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get formChooseDate;

  /// No description provided for @formChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get formChoosePhoto;

  /// No description provided for @formPhotoChosen.
  ///
  /// In en, this message translates to:
  /// **'Photo added'**
  String get formPhotoChosen;

  /// No description provided for @chatOnline.
  ///
  /// In en, this message translates to:
  /// **'online'**
  String get chatOnline;

  /// No description provided for @chatTypingShort.
  ///
  /// In en, this message translates to:
  /// **'typing…'**
  String get chatTypingShort;

  /// No description provided for @chatLastSeenToday.
  ///
  /// In en, this message translates to:
  /// **'last seen today at {time}'**
  String chatLastSeenToday(String time);

  /// No description provided for @chatLastSeenYesterday.
  ///
  /// In en, this message translates to:
  /// **'last seen yesterday at {time}'**
  String chatLastSeenYesterday(String time);

  /// No description provided for @chatLastSeenOn.
  ///
  /// In en, this message translates to:
  /// **'last seen {date} at {time}'**
  String chatLastSeenOn(String date, String time);

  /// No description provided for @settingsLastSeenOnline.
  ///
  /// In en, this message translates to:
  /// **'Last seen and online'**
  String get settingsLastSeenOnline;

  /// No description provided for @lastSeenWho.
  ///
  /// In en, this message translates to:
  /// **'Who can see my last seen'**
  String get lastSeenWho;

  /// No description provided for @onlineWho.
  ///
  /// In en, this message translates to:
  /// **'Who can see when I\'m online'**
  String get onlineWho;

  /// No description provided for @seenEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get seenEveryone;

  /// No description provided for @seenContacts.
  ///
  /// In en, this message translates to:
  /// **'My contacts'**
  String get seenContacts;

  /// No description provided for @seenNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get seenNobody;

  /// No description provided for @onlineSameAsLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Same as last seen'**
  String get onlineSameAsLastSeen;

  /// No description provided for @lastSeenNote.
  ///
  /// In en, this message translates to:
  /// **'If you don\'t share your last seen and online, you won\'t be able to see other people\'s last seen and online.'**
  String get lastSeenNote;

  /// No description provided for @settingsTyping.
  ///
  /// In en, this message translates to:
  /// **'Show when I\'m typing'**
  String get settingsTyping;

  /// No description provided for @settingsTypingHelp.
  ///
  /// In en, this message translates to:
  /// **'When off, the people in your chats do not see \"typing…\" while you write.'**
  String get settingsTypingHelp;

  /// No description provided for @questionTypeTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get questionTypeTime;

  /// No description provided for @questionTypeMultiChoice.
  ///
  /// In en, this message translates to:
  /// **'Several of a list'**
  String get questionTypeMultiChoice;

  /// No description provided for @questionTypeFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name (filled in)'**
  String get questionTypeFullName;

  /// No description provided for @questionTypeMemberId.
  ///
  /// In en, this message translates to:
  /// **'Member ID (filled in)'**
  String get questionTypeMemberId;

  /// No description provided for @questionTypePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number (filled in)'**
  String get questionTypePhone;

  /// No description provided for @questionTypeSection.
  ///
  /// In en, this message translates to:
  /// **'Text for members (no answer)'**
  String get questionTypeSection;

  /// No description provided for @questionAutoHelp.
  ///
  /// In en, this message translates to:
  /// **'Filled in automatically from the member\'s profile.'**
  String get questionAutoHelp;

  /// No description provided for @questionSectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get questionSectionLabel;

  /// No description provided for @formFromCommunity.
  ///
  /// In en, this message translates to:
  /// **'From the community'**
  String get formFromCommunity;

  /// No description provided for @formFromCommunityHelp.
  ///
  /// In en, this message translates to:
  /// **'This form was made by the community admin. You choose who confirms it and whether it is open; when the community changes its questions, they change here too.'**
  String get formFromCommunityHelp;

  /// No description provided for @formPreview.
  ///
  /// In en, this message translates to:
  /// **'See as a member'**
  String get formPreview;

  /// No description provided for @formPreviewNoSend.
  ///
  /// In en, this message translates to:
  /// **'This is a preview'**
  String get formPreviewNoSend;

  /// No description provided for @formOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get formOpen;

  /// No description provided for @formOpenHelp.
  ///
  /// In en, this message translates to:
  /// **'Members can fill it in.'**
  String get formOpenHelp;

  /// No description provided for @formClosedHelp.
  ///
  /// In en, this message translates to:
  /// **'Closed: members see it but cannot fill it in.'**
  String get formClosedHelp;

  /// No description provided for @formClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed by the admin'**
  String get formClosed;

  /// No description provided for @formClosedTitle.
  ///
  /// In en, this message translates to:
  /// **'This form is closed'**
  String get formClosedTitle;

  /// No description provided for @formClosedBody.
  ///
  /// In en, this message translates to:
  /// **'The admin closed \"{name}\" for now. Try again when it is open.'**
  String formClosedBody(String name);

  /// No description provided for @formOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get formOk;

  /// No description provided for @formChooseTime.
  ///
  /// In en, this message translates to:
  /// **'Choose a time'**
  String get formChooseTime;

  /// No description provided for @formFeedbackCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 feedback} other{{count} feedbacks}}'**
  String formFeedbackCount(int count);

  /// No description provided for @formStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get formStatusWaiting;

  /// No description provided for @formStatusReceived.
  ///
  /// In en, this message translates to:
  /// **'Received, waiting for an answer'**
  String get formStatusReceived;

  /// No description provided for @formStatusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get formStatusConfirmed;

  /// No description provided for @formStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get formStatusRejected;

  /// No description provided for @formConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get formConfirm;

  /// No description provided for @formConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm this request?'**
  String get formConfirmTitle;

  /// No description provided for @formConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The information in this form is confirmed. {name} will see that the request was confirmed.'**
  String formConfirmBody(String name);

  /// No description provided for @formConfirmedDone.
  ///
  /// In en, this message translates to:
  /// **'Confirmed. The member was told.'**
  String get formConfirmedDone;

  /// No description provided for @formReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get formReject;

  /// No description provided for @formRejectTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject this request?'**
  String get formRejectTitle;

  /// No description provided for @formRejectBody.
  ///
  /// In en, this message translates to:
  /// **'Write why. {name} will read it.'**
  String formRejectBody(String name);

  /// No description provided for @formRejectReason.
  ///
  /// In en, this message translates to:
  /// **'Reason of the rejection'**
  String get formRejectReason;

  /// No description provided for @formSaveAndSend.
  ///
  /// In en, this message translates to:
  /// **'Save and send'**
  String get formSaveAndSend;

  /// No description provided for @formRejectedDone.
  ///
  /// In en, this message translates to:
  /// **'Rejected. The member reads your reason.'**
  String get formRejectedDone;

  /// No description provided for @formRejectedBecause.
  ///
  /// In en, this message translates to:
  /// **'Rejected: {reason}'**
  String formRejectedBecause(String reason);

  /// No description provided for @formReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get formReceived;

  /// No description provided for @formReceivedTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark as received?'**
  String get formReceivedTitle;

  /// No description provided for @formReceivedBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will see that the request arrived and waits for your answer. You can send feedback later.'**
  String formReceivedBody(String name);

  /// No description provided for @formReceivedDone.
  ///
  /// In en, this message translates to:
  /// **'Marked as received.'**
  String get formReceivedDone;

  /// No description provided for @formFeedback.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get formFeedback;

  /// No description provided for @formFeedbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get formFeedbackTitle;

  /// No description provided for @formFeedbackBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will read it under the request.'**
  String formFeedbackBody(String name);

  /// No description provided for @formFeedbackSent.
  ///
  /// In en, this message translates to:
  /// **'Feedback sent.'**
  String get formFeedbackSent;

  /// No description provided for @formFeedbackHeading.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get formFeedbackHeading;

  /// No description provided for @formSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get formSend;

  /// No description provided for @formWriteSomething.
  ///
  /// In en, this message translates to:
  /// **'Write something first.'**
  String get formWriteSomething;

  /// No description provided for @formSentOn.
  ///
  /// In en, this message translates to:
  /// **'Sent {date}'**
  String formSentOn(String date);

  /// No description provided for @formDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get formDays;

  /// No description provided for @formEndedDone.
  ///
  /// In en, this message translates to:
  /// **'Ended.'**
  String get formEndedDone;

  /// No description provided for @formResponsesHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap a filled form to read it, then confirm, reject, mark it received or send feedback.'**
  String get formResponsesHelp;

  /// No description provided for @formsTitle.
  ///
  /// In en, this message translates to:
  /// **'Forms'**
  String get formsTitle;

  /// No description provided for @formsManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get formsManage;

  /// No description provided for @formsFill.
  ///
  /// In en, this message translates to:
  /// **'Fill in'**
  String get formsFill;

  /// No description provided for @formsMine.
  ///
  /// In en, this message translates to:
  /// **'My requests'**
  String get formsMine;

  /// No description provided for @formsResponses.
  ///
  /// In en, this message translates to:
  /// **'Responses'**
  String get formsResponses;

  /// No description provided for @libraryNewForm.
  ///
  /// In en, this message translates to:
  /// **'Form'**
  String get libraryNewForm;

  /// No description provided for @libraryNewFormHelp.
  ///
  /// In en, this message translates to:
  /// **'Questions members fill in; each chosen group gets its own copy, managed by its admin.'**
  String get libraryNewFormHelp;

  /// No description provided for @libraryFormHelp.
  ///
  /// In en, this message translates to:
  /// **'Make the form once and give it to the groups you choose. Each group admin chooses who confirms it and can close it; your changes to the questions reach every copy.'**
  String get libraryFormHelp;

  /// No description provided for @libraryFormSent.
  ///
  /// In en, this message translates to:
  /// **'Form made. The chosen groups have it.'**
  String get libraryFormSent;

  /// No description provided for @libraryFormKind.
  ///
  /// In en, this message translates to:
  /// **'Form'**
  String get libraryFormKind;

  /// No description provided for @readyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to be scheduled'**
  String get readyTitle;

  /// No description provided for @readyHelp.
  ///
  /// In en, this message translates to:
  /// **'Switch a member off and nobody can put them on a schedule, by hand or automatically, until you switch them on again.'**
  String get readyHelp;

  /// No description provided for @readyCount.
  ///
  /// In en, this message translates to:
  /// **'{ready} of {total} ready'**
  String readyCount(int ready, int total);

  /// No description provided for @readyAllOn.
  ///
  /// In en, this message translates to:
  /// **'All on'**
  String get readyAllOn;

  /// No description provided for @readyAllOff.
  ///
  /// In en, this message translates to:
  /// **'All off'**
  String get readyAllOff;

  /// No description provided for @readyOn.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get readyOn;

  /// No description provided for @readyOff.
  ///
  /// In en, this message translates to:
  /// **'Not scheduled'**
  String get readyOff;

  /// No description provided for @notifRequestReceived.
  ///
  /// In en, this message translates to:
  /// **'Your request \"{form}\" was received. Wait for the answer.'**
  String notifRequestReceived(String form);

  /// No description provided for @notifRequestFeedback.
  ///
  /// In en, this message translates to:
  /// **'{name} answered on \"{form}\": {body}'**
  String notifRequestFeedback(String name, String form, String body);

  /// No description provided for @chatPinMessage.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get chatPinMessage;

  /// No description provided for @chatUnpinMessage.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get chatUnpinMessage;

  /// No description provided for @chatPinHowLong.
  ///
  /// In en, this message translates to:
  /// **'Pin for how long?'**
  String get chatPinHowLong;

  /// No description provided for @chatPin30d.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get chatPin30d;

  /// No description provided for @chatPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned message'**
  String get chatPinned;

  /// No description provided for @chatPinnedCount.
  ///
  /// In en, this message translates to:
  /// **'Pinned message {n} of {total}'**
  String chatPinnedCount(int n, int total);

  /// No description provided for @chatPinChat.
  ///
  /// In en, this message translates to:
  /// **'Pin chat'**
  String get chatPinChat;

  /// No description provided for @chatUnpinChat.
  ///
  /// In en, this message translates to:
  /// **'Unpin chat'**
  String get chatUnpinChat;

  /// No description provided for @lockAfterMinutes.
  ///
  /// In en, this message translates to:
  /// **'After {n} minutes'**
  String lockAfterMinutes(int n);

  /// No description provided for @lockAfterHour.
  ///
  /// In en, this message translates to:
  /// **'After 1 hour'**
  String get lockAfterHour;

  /// No description provided for @lockAfterIdleHelp.
  ///
  /// In en, this message translates to:
  /// **'when you leave it or do not touch it'**
  String get lockAfterIdleHelp;

  /// No description provided for @notificationsDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get notificationsDeleteAll;

  /// No description provided for @notificationsDeleteAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all notifications?'**
  String get notificationsDeleteAllTitle;

  /// No description provided for @notificationsDeleteAllBody.
  ///
  /// In en, this message translates to:
  /// **'They are deleted from this list. Swipe one to the left to delete only it.'**
  String get notificationsDeleteAllBody;

  /// No description provided for @announceDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this announcement?'**
  String get announceDeleteTitle;

  /// No description provided for @announceDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'It is deleted for everybody. Copies already sent to groups stay.'**
  String get announceDeleteBody;

  /// No description provided for @taskHide.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get taskHide;

  /// No description provided for @taskHideTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{title}\" from your list?'**
  String taskHideTitle(String title);

  /// No description provided for @taskHideBody.
  ///
  /// In en, this message translates to:
  /// **'Only your list changes; the person who gave the task keeps everything.'**
  String get taskHideBody;

  /// No description provided for @homeCommunityAdmin.
  ///
  /// In en, this message translates to:
  /// **'Communities I run'**
  String get homeCommunityAdmin;

  /// No description provided for @homeManageGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get homeManageGroups;

  /// No description provided for @homeManageGroupAdmins.
  ///
  /// In en, this message translates to:
  /// **'Group admins'**
  String get homeManageGroupAdmins;

  /// No description provided for @homeCommunityTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks given to groups'**
  String get homeCommunityTasks;

  /// No description provided for @homeCommunityDuties.
  ///
  /// In en, this message translates to:
  /// **'Duties and posts'**
  String get homeCommunityDuties;

  /// No description provided for @homeCommunityForms.
  ///
  /// In en, this message translates to:
  /// **'Forms given to groups'**
  String get homeCommunityForms;

  /// No description provided for @libraryTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks given to groups'**
  String get libraryTasksTitle;

  /// No description provided for @libraryFormsTitle.
  ///
  /// In en, this message translates to:
  /// **'Forms given to groups'**
  String get libraryFormsTitle;

  /// No description provided for @questionTypeFile.
  ///
  /// In en, this message translates to:
  /// **'Attach a file'**
  String get questionTypeFile;

  /// No description provided for @questionTypeFirstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get questionTypeFirstName;

  /// No description provided for @questionTypeLastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get questionTypeLastName;

  /// No description provided for @partTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get partTitle;

  /// No description provided for @partFullName.
  ///
  /// In en, this message translates to:
  /// **'Full names'**
  String get partFullName;

  /// No description provided for @partUserId.
  ///
  /// In en, this message translates to:
  /// **'User ID'**
  String get partUserId;

  /// No description provided for @partPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get partPhone;

  /// No description provided for @partMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get partMessage;

  /// No description provided for @partImage.
  ///
  /// In en, this message translates to:
  /// **'Attach an image'**
  String get partImage;

  /// No description provided for @partFile.
  ///
  /// In en, this message translates to:
  /// **'Attach a file'**
  String get partFile;

  /// No description provided for @formParts.
  ///
  /// In en, this message translates to:
  /// **'Parts of the form'**
  String get formParts;

  /// No description provided for @formPartsHelp.
  ///
  /// In en, this message translates to:
  /// **'Tick what your form needs; you can add your own questions below and change all of it later.'**
  String get formPartsHelp;

  /// No description provided for @formChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get formChooseFile;

  /// No description provided for @formFileTooBig.
  ///
  /// In en, this message translates to:
  /// **'The file is too big (10 MB at most).'**
  String get formFileTooBig;

  /// No description provided for @formFileNotOpened.
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened.'**
  String get formFileNotOpened;

  /// No description provided for @formEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get formEdit;

  /// No description provided for @formDisable.
  ///
  /// In en, this message translates to:
  /// **'Close the form'**
  String get formDisable;

  /// No description provided for @formEnable.
  ///
  /// In en, this message translates to:
  /// **'Open the form'**
  String get formEnable;

  /// No description provided for @registerTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get registerTitle;

  /// No description provided for @registerBody.
  ///
  /// In en, this message translates to:
  /// **'Your full names, your phone number and your email. We send a code to the email to confirm the account. People find you on DutyLink by your phone number.'**
  String get registerBody;

  /// No description provided for @registerName.
  ///
  /// In en, this message translates to:
  /// **'Full names'**
  String get registerName;

  /// No description provided for @registerNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Write your full names.'**
  String get registerNameRequired;

  /// No description provided for @registerSubmit.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get registerSubmit;

  /// No description provided for @registerHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get registerHaveAccount;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authPasswordConfirm.
  ///
  /// In en, this message translates to:
  /// **'Type the password again'**
  String get authPasswordConfirm;

  /// No description provided for @authPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'At least {n} characters.'**
  String authPasswordShort(int n);

  /// No description provided for @authPasswordsDiffer.
  ///
  /// In en, this message translates to:
  /// **'The two passwords are not the same.'**
  String get authPasswordsDiffer;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show the password'**
  String get authShowPassword;

  /// No description provided for @authAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'This email already has an account. Log in instead.'**
  String get authAlreadyRegistered;

  /// No description provided for @authWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'This password is too easy to guess. Choose a longer one.'**
  String get authWeakPassword;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get loginTitle;

  /// No description provided for @loginBody.
  ///
  /// In en, this message translates to:
  /// **'With your phone number (or your email) and your password.'**
  String get loginBody;

  /// No description provided for @loginSubmit.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get loginSubmit;

  /// No description provided for @loginForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot the password?'**
  String get loginForgot;

  /// No description provided for @loginWithCode.
  ///
  /// In en, this message translates to:
  /// **'Log in with a code instead'**
  String get loginWithCode;

  /// No description provided for @loginNoAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get loginNoAccount;

  /// No description provided for @authForgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgotten password'**
  String get authForgotTitle;

  /// No description provided for @authForgotBody.
  ///
  /// In en, this message translates to:
  /// **'Write the email of your account. We send a code to it; after it, you choose a new password.'**
  String get authForgotBody;

  /// No description provided for @setPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a password'**
  String get setPasswordTitle;

  /// No description provided for @setPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'You log in with your phone number and this password.'**
  String get setPasswordBody;

  /// No description provided for @setPasswordSave.
  ///
  /// In en, this message translates to:
  /// **'Save the password'**
  String get setPasswordSave;

  /// No description provided for @passwordSaved.
  ///
  /// In en, this message translates to:
  /// **'Password saved.'**
  String get passwordSaved;

  /// No description provided for @settingsPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get settingsPassword;

  /// No description provided for @settingsPasswordHelp.
  ///
  /// In en, this message translates to:
  /// **'Set or change the password you log in with'**
  String get settingsPasswordHelp;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get authEmailInvalid;

  /// No description provided for @loginUseEmail.
  ///
  /// In en, this message translates to:
  /// **'Use my email instead'**
  String get loginUseEmail;

  /// No description provided for @loginUsePhone.
  ///
  /// In en, this message translates to:
  /// **'Use my phone number instead'**
  String get loginUsePhone;

  /// No description provided for @otpSentToEmail.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {email}. If it is not in your inbox, look in Spam.'**
  String otpSentToEmail(String email);

  /// No description provided for @otpChangeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change the email'**
  String get otpChangeEmail;

  /// No description provided for @addPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Your phone number'**
  String get addPhoneTitle;

  /// No description provided for @addPhoneBody.
  ///
  /// In en, this message translates to:
  /// **'People who have your number find you on DutyLink with it, as on WhatsApp. You also log in with it and your password.'**
  String get addPhoneBody;

  /// No description provided for @addPhoneSave.
  ///
  /// In en, this message translates to:
  /// **'Save the number'**
  String get addPhoneSave;

  /// No description provided for @authPhoneTaken.
  ///
  /// In en, this message translates to:
  /// **'This number already has an account. Log in with it, or write another number.'**
  String get authPhoneTaken;

  /// No description provided for @authEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email first, with the code we sent to it.'**
  String get authEmailNotConfirmed;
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
