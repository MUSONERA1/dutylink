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
  String get tabSettings => 'Settings';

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
      'Sending codes is not set up for this project yet.';

  @override
  String get authNetwork =>
      'Could not reach the server. Check your internet connection.';

  @override
  String get authInvalidLogin => 'The phone number or the password is wrong.';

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
  String get contactsTitle => 'Contacts';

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

  @override
  String get devSignInTitle => 'Developer sign-in (debug builds only)';

  @override
  String get devEmail => 'Email';

  @override
  String get devPassword => 'Password';

  @override
  String get devSignIn => 'Sign in';

  @override
  String get errorForbidden => 'You do not have permission to do that.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get copy => 'Copy';

  @override
  String get groupsTitle => 'Your groups';

  @override
  String get groupsEmpty =>
      'You are not in any group yet. Create one, or ask a group admin to invite you.';

  @override
  String get groupsNew => 'New group';

  @override
  String get groupsJoinWithLink => 'Join a group (QR code or link)';

  @override
  String get groupsInvitations => 'Invitations';

  @override
  String groupMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String get createGroupTitle => 'New group';

  @override
  String get groupName => 'Group name';

  @override
  String get groupDescription => 'Description (optional)';

  @override
  String get groupTimezone => 'Time zone';

  @override
  String get groupCreate => 'Create group';

  @override
  String get groupNameRequired => 'Please enter a group name.';

  @override
  String get groupAddPhoto => 'Add group photo';

  @override
  String groupMembers(int count) {
    return 'Members ($count)';
  }

  @override
  String get groupAdminLabel => 'Admin';

  @override
  String get groupInviteLink => 'Invite link / QR code';

  @override
  String get groupLeave => 'Leave group';

  @override
  String get groupLeaveTitle => 'Leave this group?';

  @override
  String get groupLeaveBody =>
      'You will lose access to its schedules and chat.';

  @override
  String get groupLeaveConfirm => 'Leave';

  @override
  String get groupAdminMustTransfer =>
      'You are the admin. Make another member the admin before you leave.';

  @override
  String groupTransferTitle(String name) {
    return 'Make $name the admin?';
  }

  @override
  String get groupTransferBody =>
      'They will manage this group. You stay a member.';

  @override
  String get groupTransferConfirm => 'Make admin';

  @override
  String get groupRemoveMember => 'Remove from group';

  @override
  String groupRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get groupRemoveBody => 'They lose access to the group immediately.';

  @override
  String get groupRemoveConfirm => 'Remove';

  @override
  String get inviteTitle => 'Invite from contacts';

  @override
  String get inviteNone =>
      'None of your contacts on DutyLink can be invited right now.';

  @override
  String inviteSend(int count) {
    return 'Invite ($count)';
  }

  @override
  String inviteSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invitations sent',
      one: '1 invitation sent',
    );
    return '$_temp0';
  }

  @override
  String get inviteNoneSent => 'No invitation was sent.';

  @override
  String get linkTitle => 'Invite link';

  @override
  String get linkBody =>
      'Anyone with this link can ask to join. You approve every request.';

  @override
  String get linkCreate => 'Create link';

  @override
  String get linkNew => 'New link (the old one stops working)';

  @override
  String get linkRevoke => 'Revoke link';

  @override
  String get linkCopy => 'Copy link';

  @override
  String get linkCopied => 'Link copied';

  @override
  String get linkNone => 'There is no active link.';

  @override
  String get requestsTitle => 'Join requests';

  @override
  String get requestsEmpty => 'No pending requests.';

  @override
  String get approve => 'Approve';

  @override
  String get reject => 'Reject';

  @override
  String get invitationsTitle => 'Invitations';

  @override
  String get invitationsEmpty => 'You have no pending invitations.';

  @override
  String invitationFrom(String name) {
    return '$name invited you';
  }

  @override
  String invitationExpires(String date) {
    return 'Expires $date';
  }

  @override
  String get accept => 'Accept';

  @override
  String get decline => 'Decline';

  @override
  String get joinTitle => 'Join a group';

  @override
  String get joinBody =>
      'Ask the group\'s admin for its QR code or invite link. Joining is a request: you join once the admin accepts it.';

  @override
  String get joinField => 'Invite link';

  @override
  String get joinSend => 'Send my request';

  @override
  String get joinInvalid => 'That link is not valid.';

  @override
  String get permManageMembers => 'Can add, remove and rank members';

  @override
  String get permManageRoles => 'Can create and assign leader roles';

  @override
  String get permManageDuties => 'Can create duties, posts and shifts';

  @override
  String get permSchedule => 'Can build and share schedules';

  @override
  String get permManageTasks => 'Can create and assign tasks';

  @override
  String get permHandleRequests => 'Can approve sick, break and swap requests';

  @override
  String get permViewStats => 'Can see member statistics';

  @override
  String get permJointSchedule => 'Can set up joint duties with other groups';

  @override
  String get permManageGroupSettings => 'Can change group settings';

  @override
  String get rolesTitle => 'Leaders & roles';

  @override
  String get rolesEmpty =>
      'No leader roles yet. Create one, for example Leader 1 for the scheduler.';

  @override
  String get roleNew => 'New role';

  @override
  String get roleEdit => 'Edit role';

  @override
  String get roleName => 'Role name (for example Leader 1)';

  @override
  String get roleNameRequired => 'Please enter a role name.';

  @override
  String get roleRank => 'Rank (1 is the highest)';

  @override
  String get roleRankInvalid => 'Rank must be a number from 1 to 99.';

  @override
  String get roleResponsibilities => 'Responsibilities';

  @override
  String get roleSave => 'Save role';

  @override
  String get roleDelete => 'Delete role';

  @override
  String roleDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get roleDeleteBody =>
      'People with this role become normal members and lose its responsibilities immediately.';

  @override
  String roleMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
      zero: 'No one',
    );
    return '$_temp0';
  }

  @override
  String roleRankLabel(int rank) {
    return 'Rank $rank';
  }

  @override
  String roleResponsibilityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count responsibilities',
      one: '1 responsibility',
      zero: 'No responsibilities',
    );
    return '$_temp0';
  }

  @override
  String get memberSetRole => 'Role and rank';

  @override
  String get memberRole => 'Leader role';

  @override
  String get memberNoRole => 'No role (normal member)';

  @override
  String get memberRankTitle => 'Rank or title (for example Sergeant)';

  @override
  String get memberTags =>
      'Qualifications, separated by commas (for example Armed, Driver)';

  @override
  String get memberSave => 'Save';

  @override
  String get memberSaved => 'Saved';

  @override
  String get settingsGroupTitle => 'Group settings';

  @override
  String get settingsGroupMenu => 'Group settings';

  @override
  String get settingsAdminsOnlyChat =>
      'Only the admin and leaders can send messages';

  @override
  String get settingsSave => 'Save settings';

  @override
  String get settingsSaved => 'Settings saved';

  @override
  String get soonBadge => 'Soon';

  @override
  String get comingSoonTitle => 'Coming soon';

  @override
  String get comingSoonBody =>
      'This part of DutyLink is built in a later step.';

  @override
  String get tileDuties => 'Duties';

  @override
  String get tileSchedules => 'Schedules';

  @override
  String get tileTasks => 'Tasks';

  @override
  String get tileRequests => 'Requests';

  @override
  String get tileStats => 'Statistics';

  @override
  String get tileDirectory => 'Directory';

  @override
  String get tileAddGroup => 'Add a group';

  @override
  String get tileLinkGroup => 'Link an existing group';

  @override
  String get tileCoAdmins => 'Community admins';

  @override
  String get tileCommunitySettings => 'Community settings';

  @override
  String get tileArchive => 'Archive community';

  @override
  String get communitiesEmpty =>
      'You are not part of any community yet. Create one for your organisation.';

  @override
  String get communityNew => 'New community';

  @override
  String get communityName => 'Community name';

  @override
  String get communityDescription => 'Description (optional)';

  @override
  String get communityNameRequired => 'Please enter a community name.';

  @override
  String get communityCreate => 'Create community';

  @override
  String get communityAdminLabel => 'Community admin';

  @override
  String get communityArchivedLabel => 'Archived';

  @override
  String communityGroupsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups',
      one: '1 group',
    );
    return '$_temp0';
  }

  @override
  String communityPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get communitySettingsTitle => 'Community settings';

  @override
  String get communitySaved => 'Saved';

  @override
  String communityArchiveTitle(String name) {
    return 'Archive $name?';
  }

  @override
  String get communityArchiveBody =>
      'It becomes read-only. This cannot be undone here.';

  @override
  String get communityArchiveConfirm => 'Archive';

  @override
  String get communityGroupsTitle => 'Groups';

  @override
  String get notAMember => 'Not a member';

  @override
  String groupAdminName(String name) {
    return 'Admin: $name';
  }

  @override
  String get changeAdmin => 'Change admin';

  @override
  String get removeFromCommunity => 'Remove from community';

  @override
  String removeFromCommunityTitle(String name) {
    return 'Remove $name from the community?';
  }

  @override
  String get removeFromCommunityBody =>
      'The group keeps its members and becomes a standalone group.';

  @override
  String get adminChangeRequested => 'Request sent. The new admin must accept.';

  @override
  String get directoryTitle => 'Directory';

  @override
  String get directorySearch => 'Search people';

  @override
  String get directoryEmpty => 'No one found.';

  @override
  String get addGroupTitle => 'Add a group';

  @override
  String get addGroupAdmin => 'Group admin';

  @override
  String get addGroupAdminSelf => 'Me (I will run the group)';

  @override
  String get addGroupAdminNote =>
      'The person you choose is asked to accept. Until then you run the group.';

  @override
  String get pickPersonTitle => 'Choose a person';

  @override
  String get linksTitle => 'Link an existing group';

  @override
  String get linkCodeTitle => 'Community code';

  @override
  String get linkCodeBody =>
      'Give this code to the admin of a group. They enter it in their group to ask to join.';

  @override
  String get linkInviteTitle => 'Invite a group';

  @override
  String get linkInviteBody =>
      'Enter the invite code of the group (it is on the group\'s \"Invite link\" screen).';

  @override
  String get linkInviteField => 'Group invite code';

  @override
  String get linkInviteSend => 'Send invitation';

  @override
  String get linkInviteSent => 'Invitation sent. The group admin must accept.';

  @override
  String get linkRequestsTitle => 'Requests from groups';

  @override
  String get linkRequestsEmpty => 'No pending requests.';

  @override
  String linkRequestFrom(String name) {
    return '$name wants to join';
  }

  @override
  String linkInvitedGroup(String name) {
    return '$name (invited)';
  }

  @override
  String get coAdminsTitle => 'Community admins';

  @override
  String get coAdminCreator => 'Creator';

  @override
  String get coAdminAdd => 'Add an admin';

  @override
  String get coAdminRemove => 'Remove admin';

  @override
  String partOfCommunity(String name) {
    return 'Part of $name';
  }

  @override
  String get leaveCommunity => 'Leave community';

  @override
  String leaveCommunityTitle(String name) {
    return 'Leave $name?';
  }

  @override
  String get leaveCommunityBody =>
      'Your group becomes a standalone group. Nothing is deleted.';

  @override
  String get joinCommunity => 'Join a community';

  @override
  String get joinCommunityBody =>
      'Enter the community code its admin gave you. The community admin will review your request.';

  @override
  String get joinCommunityField => 'Community code';

  @override
  String get joinCommunitySend => 'Send request';

  @override
  String get joinCommunitySent =>
      'Request sent. The community admin will review it.';

  @override
  String get invitationsAdminRequests => 'Group admin requests';

  @override
  String get invitationsCommunityInvites => 'Community invitations';

  @override
  String assignmentTitle(String group) {
    return 'Admin of $group';
  }

  @override
  String assignmentBody(String name, String community) {
    return '$name asked you to administer this group in $community.';
  }

  @override
  String communityInviteBody(String community) {
    return '$community invited your group to join.';
  }

  @override
  String get errorNotFound => 'This could not be found.';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get dutyNew => 'New duty';

  @override
  String get dutyEdit => 'Edit duty';

  @override
  String get dutyDelete => 'Delete duty';

  @override
  String get dutyName => 'Duty name';

  @override
  String get dutyNameRequired => 'Enter a name for the duty.';

  @override
  String get dutyDescription => 'Description (optional)';

  @override
  String get dutyColor => 'Colour';

  @override
  String get dutyDisabled => 'Paused';

  @override
  String get dutyJoint => 'Joint';

  @override
  String dutyPostCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count posts',
      one: '1 post',
      zero: 'No posts',
    );
    return '$_temp0';
  }

  @override
  String get dutiesEmpty => 'No duties have been set up yet.';

  @override
  String get dutiesEmptyAdmin =>
      'No duties yet. Create a duty (for example \"Station Security\"), then add its posts and shifts once. Every schedule reuses them.';

  @override
  String dutyDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get dutyDeleteBody =>
      'The duty, its posts and shifts are removed. Pause it instead if you may need it again.';

  @override
  String get postNew => 'New post';

  @override
  String get postEdit => 'Edit post';

  @override
  String get postName => 'Post name';

  @override
  String get postNameRequired => 'Enter a name for the post.';

  @override
  String get postsEmpty => 'This duty has no posts yet.';

  @override
  String get postsEmptyAdmin =>
      'No posts yet. Add a post, for example \"Main Gate\", then give it shifts.';

  @override
  String postDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get postDeleteBody => 'The post and its shifts are removed.';

  @override
  String get shiftsTitle => 'Shifts';

  @override
  String get shiftsNone => 'No shifts yet.';

  @override
  String get shiftNew => 'Add shift';

  @override
  String get shiftEdit => 'Edit shift';

  @override
  String get shiftName => 'Shift name';

  @override
  String get shiftNameRequired => 'Enter a name for the shift.';

  @override
  String get shiftStart => 'Starts';

  @override
  String get shiftEnd => 'Ends';

  @override
  String get shiftEndsNextDay => '(ends next day)';

  @override
  String get shiftTimesEqual => 'The start and end times must be different.';

  @override
  String get shiftManpower => 'Number of people';

  @override
  String shiftPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String shiftDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get shiftDeleteBody => 'The shift is removed from this post.';

  @override
  String get routineRepeat => 'Repeat';

  @override
  String get routineDaily => 'Daily';

  @override
  String get routineWeekly => 'Weekly';

  @override
  String get routineMonthly => 'Monthly';

  @override
  String get routineEvery => 'Every';

  @override
  String get routineDays => 'day(s)';

  @override
  String get routineWeeks => 'week(s)';

  @override
  String get routineMonths => 'month(s)';

  @override
  String get routineFewer => 'Fewer';

  @override
  String get routineMore => 'More';

  @override
  String get routineMonthDays => 'Day of month';

  @override
  String get routineMonthWeekday => 'Weekday';

  @override
  String get routineLastDay => 'last day';

  @override
  String get routineStarts => 'Starts on';

  @override
  String get routineEnds => 'Ends on';

  @override
  String get routineNoEnd => 'No end date';

  @override
  String get routineSkipDates => 'Skip these dates (holidays)';

  @override
  String get routineAddSkipDate => 'Add date';

  @override
  String get routineNextDates => 'Next dates:';

  @override
  String get routineNoDates => 'No dates in this period.';

  @override
  String routineUnitDay(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Every $n days',
      one: 'Every day',
    );
    return '$_temp0';
  }

  @override
  String routineUnitWeek(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Every $n weeks',
      one: 'Every week',
    );
    return '$_temp0';
  }

  @override
  String routineUnitMonth(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Every $n months',
      one: 'Every month',
    );
    return '$_temp0';
  }

  @override
  String routineOnDays(String base, String days) {
    return '$base on $days';
  }

  @override
  String routineOnDayOfMonth(String base, String days) {
    return '$base on day $days';
  }

  @override
  String routineOnNth(String base, String days) {
    return '$base on the $days';
  }

  @override
  String routinePosition(String pos) {
    String _temp0 = intl.Intl.selectLogic(pos, {
      'p1': 'first',
      'p2': 'second',
      'p3': 'third',
      'p4': 'fourth',
      'p5': 'fifth',
      'm1': 'last',
      'm2': 'second to last',
      'm3': 'third to last',
      'm4': 'fourth to last',
      'm5': 'fifth to last',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get schedulesDrafts => 'Drafts';

  @override
  String get schedulesShared => 'Shared';

  @override
  String get schedulesArchived => 'Archived';

  @override
  String get schedulesEmpty => 'Nothing here yet.';

  @override
  String get scheduleNew => 'New schedule';

  @override
  String get scheduleName => 'Schedule name (optional)';

  @override
  String get scheduleChooseDuties => 'Which duties?';

  @override
  String get scheduleChooseDuty => 'Choose at least one duty.';

  @override
  String get scheduleNoDuties =>
      'Create a duty with posts and shifts first. The schedule is built from them.';

  @override
  String get scheduleStartDate => 'Start date';

  @override
  String get scheduleCreate => 'Create schedule';

  @override
  String get periodWeek => 'Week of';

  @override
  String get periodDay => 'Day';

  @override
  String scheduleEditing(String name) {
    return 'being edited by $name';
  }

  @override
  String get scheduleDelete => 'Delete draft';

  @override
  String scheduleDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get scheduleDeleteBody =>
      'The draft and everything assigned in it is removed. This cannot be undone.';

  @override
  String get scheduleArchive => 'Archive';

  @override
  String scheduleArchiveTitle(String name) {
    return 'Archive $name?';
  }

  @override
  String get scheduleArchiveBody =>
      'It moves to the Archived tab and can no longer be edited.';

  @override
  String get boardUndo => 'Undo';

  @override
  String get boardRedo => 'Redo';

  @override
  String get boardSaveDraft => 'Save draft';

  @override
  String boardFilled(int filled, int total) {
    return '$filled of $total filled';
  }

  @override
  String get boardOpenSlot => 'Open';

  @override
  String get boardNoSlots => 'The chosen duties have no shifts on these days.';

  @override
  String boardReadOnly(String name) {
    return 'Read only: being edited by $name';
  }

  @override
  String get boardSharedNote =>
      'Shared with the group. Changes after sharing are tracked as revisions.';

  @override
  String get boardArchivedNote => 'Archived: read only.';

  @override
  String get boardSwapHint => 'Tap the slot to swap with.';

  @override
  String get boardRemove => 'Remove person';

  @override
  String get boardLock => 'Lock slot';

  @override
  String get boardUnlock => 'Unlock slot';

  @override
  String get boardSwapWith => 'Swap with another slot';

  @override
  String get pickerAvailable => 'Available';

  @override
  String get pickerAssignedHere => 'Already in this slot';

  @override
  String get pickerAssignedElsewhere => 'Already assigned';

  @override
  String get pickerUnavailable => 'Unavailable';

  @override
  String get pickerNotEligible => 'Not eligible for this post';

  @override
  String get pickerRest => 'Rest rule problem';

  @override
  String get pickerMaxShifts => 'Too many shifts';

  @override
  String get pickerNobody => 'No active members.';

  @override
  String pickerDuties(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count duties',
      one: '1 duty',
      zero: 'no duties yet',
    );
    return '$_temp0';
  }

  @override
  String problemSick(String until) {
    return 'Sick until $until';
  }

  @override
  String problemBreak(String until) {
    return 'On break until $until';
  }

  @override
  String problemLeave(String until) {
    return 'On leave until $until';
  }

  @override
  String problemOverlapHere(String post, String shift, String when) {
    return 'Already on $post, $shift ($when)';
  }

  @override
  String problemOverlapGroup(String group, String when) {
    return 'Busy in $group ($when)';
  }

  @override
  String get problemNotEligible => 'Not eligible for this post';

  @override
  String problemRest(int hours, String when) {
    return 'Less than $hours h rest around $when';
  }

  @override
  String problemMaxDay(int count, int max) {
    return '$count shifts that day (limit $max)';
  }

  @override
  String problemMaxWeek(int count, int max) {
    return '$count shifts that week (limit $max)';
  }

  @override
  String get warnTitle => 'Check before assigning';

  @override
  String get warnReasonHelp =>
      'You may leave the rule alone (do not assign) or ignore it and assign anyway. A reason is optional and is saved in the audit log.';

  @override
  String get warnReason => 'Reason';

  @override
  String get autoFill => 'Auto-fill';

  @override
  String get autoFillExplain =>
      'Fills the empty slots fairly: everybody serves a post once before anyone serves it again, and rest, sickness, other groups and limits are respected. Manual and locked slots are never changed.';

  @override
  String get autoFillRedo => 'Also redo earlier auto-fill';

  @override
  String get autoFillRedoHelp =>
      'Slots filled by an earlier auto-fill are filled again. Manual and locked slots stay.';

  @override
  String get autoFillDays => 'Only these days (none = all days)';

  @override
  String get autoFillRun => 'Fill now';

  @override
  String get autoFillDone => 'Auto-fill finished';

  @override
  String autoFillFilled(int filled, int total) {
    return 'Filled $filled of $total slots.';
  }

  @override
  String autoFillKept(int count) {
    return '$count manual or locked slots were kept.';
  }

  @override
  String autoFillUnfilled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slots could not be filled:',
      one: '1 slot could not be filled:',
    );
    return '$_temp0';
  }

  @override
  String get autoFillUndoHint =>
      'One tap on Undo takes the whole auto-fill back.';

  @override
  String get reasonNoEligible => 'nobody is eligible for this post';

  @override
  String get reasonAllUnavailable => 'everybody eligible is unavailable';

  @override
  String get reasonAllBusy => 'everybody is busy or needs rest';

  @override
  String get reasonLimits => 'everybody has reached the shift limit';

  @override
  String get shareSchedule => 'Share with group';

  @override
  String get shareTitle => 'Share this schedule?';

  @override
  String get shareBody =>
      'Every member of the group will be able to see it, and each person on it is told.';

  @override
  String get shareAllGood => 'No problems found.';

  @override
  String shareUnfilled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slots are still empty.',
      one: '1 slot is still empty.',
    );
    return '$_temp0';
  }

  @override
  String shareOverAssigned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people are booked twice at the same time.',
      one: '1 person is booked twice at the same time.',
    );
    return '$_temp0';
  }

  @override
  String shareWithWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count assignments have warnings (rest rule, sickness or eligibility).',
      one: '1 assignment has a warning (rest rule, sickness or eligibility).',
    );
    return '$_temp0';
  }

  @override
  String shareNeedsReplacement(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people need a replacement.',
      one: '1 person needs a replacement.',
    );
    return '$_temp0';
  }

  @override
  String get shareConfirm => 'Share now';

  @override
  String get shareDone =>
      'Shared with the group. Everyone on it has been notified.';

  @override
  String get viewByDay => 'By day';

  @override
  String get viewByPost => 'By post';

  @override
  String get viewByMember => 'By person';

  @override
  String get viewNobody => 'Nobody is assigned yet.';

  @override
  String get myDutiesList => 'List view';

  @override
  String get myDutiesCalendar => 'Calendar view';

  @override
  String get myDutiesNone => 'No duties in this period.';

  @override
  String get myDutiesNow => 'On duty now';

  @override
  String get myDutiesNext => 'Next duty';

  @override
  String get myDutiesToday => 'Today';

  @override
  String get myDutiesFree => 'No duties coming up';

  @override
  String myDutiesUntil(String time) {
    return 'Until $time';
  }

  @override
  String myDutiesStartsIn(String when) {
    return 'Starts in $when';
  }

  @override
  String get myDutiesTodayHeading => 'Today';

  @override
  String get myDutiesTomorrow => 'Tomorrow';

  @override
  String get myDutiesAlone => 'Nobody else is on this shift.';

  @override
  String get myDutiesWith => 'Working with you';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String countdownHours(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String countdownMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsMarkAll => 'Mark all read';

  @override
  String get notificationsEmpty => 'No notifications yet.';

  @override
  String notifAssigned(String group, int count, String what, String when) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count duties',
      one: '1 duty',
    );
    return '$group: you are on $_temp0. First: $what ($when).';
  }

  @override
  String notifReminderEvening(String what, String group) {
    return 'Tomorrow: $what in $group.';
  }

  @override
  String notifReminderHour(String what, String group) {
    return 'Starting in about an hour: $what in $group.';
  }

  @override
  String get notifNeedsReplacement =>
      'A person on a schedule became unavailable and needs a replacement.';

  @override
  String get remindersTitle => 'Duty reminders';

  @override
  String get remindersEvening => 'Evening before';

  @override
  String get remindersEveningHelp => 'A reminder the evening before each duty.';

  @override
  String get remindersEveningAt => 'Remind me at';

  @override
  String get remindersHour => 'One hour before';

  @override
  String get remindersHourHelp =>
      'A reminder one hour before each duty starts.';

  @override
  String get remindersNote => 'Times follow the time zone of each group.';

  @override
  String get tileJoinCode => 'Join with code';

  @override
  String get jointCode => 'Code';

  @override
  String jointHostedBy(String group) {
    return 'Hosted by $group';
  }

  @override
  String get jointStageCollecting => 'Groups are filling slots';

  @override
  String get jointStageFinal => 'Finalized';

  @override
  String jointFilled(int count) {
    return '$count placed';
  }

  @override
  String get jointWaiting => 'waiting';

  @override
  String get jointSchedulingFor => 'Scheduling for';

  @override
  String get jointCopy => 'Copy code';

  @override
  String get jointCopied => 'Code copied';

  @override
  String get jointRegenerate => 'New code (the old one stops working)';

  @override
  String get jointRegenerated => 'New code created.';

  @override
  String jointExpires(String date) {
    return 'Code works until $date';
  }

  @override
  String get jointRequireApproval => 'I approve each group that joins';

  @override
  String jointWantsToJoin(String group) {
    return '$group wants to join';
  }

  @override
  String get jointAccept => 'Accept';

  @override
  String get jointDecline => 'Decline';

  @override
  String jointMarkReady(String group) {
    return 'Mark $group ready';
  }

  @override
  String jointNotReady(String group) {
    return 'Not ready: $group';
  }

  @override
  String get jointFinalize => 'Finalize';

  @override
  String get jointFinalizeTitle => 'Finalize the joint schedule?';

  @override
  String get jointFinalizeBody =>
      'Nobody can change it afterwards and the code stops working. Then each group shares it with its own members.';

  @override
  String get jointFinalized =>
      'Finalized. Each group can now share it with its members.';

  @override
  String jointShareTo(String group) {
    return 'Share to $group';
  }

  @override
  String get jointReopen => 'Reopen';

  @override
  String get jointLeave => 'Leave';

  @override
  String jointLeaveTitle(String group) {
    return 'Leave with $group?';
  }

  @override
  String get jointLeaveBody =>
      'The people your group placed are taken off this schedule.';

  @override
  String jointOtherGroup(String group) {
    return 'Filled by $group. Only that group can change it.';
  }

  @override
  String get jointShareWithCode =>
      'Share with other groups of my community (code)';

  @override
  String get jointShareWithCodeHelp =>
      'Schedulers of other groups of the same community enter the code, join, and fill open slots with their own members.';

  @override
  String get jointBadge => 'Joint';

  @override
  String get joinCodeTitle => 'Join with code';

  @override
  String get joinCodeHelp =>
      'Enter the code the host group gave you. It works only for groups of the same community.';

  @override
  String get joinCodeEnter => 'Enter the code.';

  @override
  String get joinCodeNotFound => 'Code not found.';

  @override
  String get joinCodeLookUp => 'Look up';

  @override
  String get joinCodeJoin => 'Join';

  @override
  String joinCodePosts(String posts) {
    return 'Posts: $posts';
  }

  @override
  String joinCodeGroups(String groups) {
    return 'Groups: $groups';
  }

  @override
  String joinCodeSlots(int count) {
    return '$count places to fill';
  }

  @override
  String get joinCodeNeedsApproval => 'The host must approve your group.';

  @override
  String get joinCodeAlready => 'Your group has already joined.';

  @override
  String get joinCodePending =>
      'Request sent. The host has to approve your group.';

  @override
  String get myStatusTitle => 'My status';

  @override
  String get statusNormal => 'Normal';

  @override
  String get statusSick => 'Sick';

  @override
  String get statusBreak => 'On a break';

  @override
  String statusUntil(String date) {
    return 'Until $date';
  }

  @override
  String get statusBackWaiting =>
      'Waiting for a leader to confirm that you are back.';

  @override
  String get statusRequestWaiting => 'Your request is waiting for a leader.';

  @override
  String get statusImBack => 'I am back';

  @override
  String get statusHistory => 'My requests';

  @override
  String get statusNoHistory => 'No requests yet.';

  @override
  String get requestPending => 'Waiting';

  @override
  String get requestApproved => 'Approved';

  @override
  String get requestRejected => 'Rejected';

  @override
  String get requestCancelled => 'Cancelled';

  @override
  String get requestEnded => 'Ended';

  @override
  String get requestFrom => 'From';

  @override
  String get requestTo => 'Until';

  @override
  String get requestPhotoAdded => 'Photo added';

  @override
  String get requestHasPhoto => 'A medical note is attached.';

  @override
  String get requestSend => 'Send request';

  @override
  String get requestSent => 'Request sent to the leaders.';

  @override
  String get inboxWaiting => 'Waiting';

  @override
  String get inboxDecided => 'Decided';

  @override
  String get inboxNoneWaiting => 'No requests are waiting.';

  @override
  String get inboxNoneDecided => 'Nothing decided yet.';

  @override
  String get inboxSaysBack => 'says they are back';

  @override
  String get inboxComment => 'Comment (optional)';

  @override
  String get inboxApprove => 'Approve';

  @override
  String get inboxReject => 'Reject';

  @override
  String get inboxConfirmBack => 'Confirm they are back';

  @override
  String get inboxEndNow => 'End now';

  @override
  String notifRequestNew(String name, String kind) {
    return '$name asks for $kind.';
  }

  @override
  String notifRequestDecided(String answer, String comment) {
    return 'Your request was $answer.$comment';
  }

  @override
  String notifRequestBack(String name) {
    return '$name says they are back at work.';
  }

  @override
  String get notifRequestEnded => 'Your status is back to normal.';

  @override
  String get answerApproved => 'approved';

  @override
  String get answerRejected => 'rejected';

  @override
  String get chatsMyGroups => 'My groups';

  @override
  String get chatNoMessages => 'No messages yet';

  @override
  String get chatPhoto => 'Photo';

  @override
  String get chatAnnouncements => 'Announcements';

  @override
  String get chatMute => 'Mute notifications';

  @override
  String get chatUnmute => 'Unmute notifications';

  @override
  String chatWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages are waiting to be sent',
      one: '1 message is waiting to be sent',
    );
    return '$_temp0';
  }

  @override
  String get chatRetry => 'Retry now';

  @override
  String chatTyping(String names) {
    return '$names is typing…';
  }

  @override
  String get chatOnlyAdminsPost =>
      'Only community admins can post announcements.';

  @override
  String get chatOnlyLeadersWrite =>
      'Only admins and leaders can write in this chat.';

  @override
  String get chatAttach => 'Send a picture';

  @override
  String get chatMessageHint => 'Message';

  @override
  String get chatSend => 'Send';

  @override
  String get chatEmpty => 'No messages yet. Say hello!';

  @override
  String get chatReply => 'Reply';

  @override
  String get chatNotSent => 'Not sent. It will be tried again.';

  @override
  String get chatMessageMember => 'Message';

  @override
  String get chatJointChat => 'Coordination chat';

  @override
  String get taskNew => 'New task';

  @override
  String get taskEdit => 'Edit task';

  @override
  String get taskTitle => 'Title';

  @override
  String get taskTitleRequired => 'Enter a title for the task.';

  @override
  String get taskHigh => 'High priority';

  @override
  String get taskOnce => 'Once';

  @override
  String get taskRoutine => 'Routine';

  @override
  String get taskModeFixed => 'People';

  @override
  String get taskModeRotate => 'Take turns';

  @override
  String get taskModePostShift => 'Post and shift';

  @override
  String get taskFilterAll => 'All';

  @override
  String get taskFilterRoutine => 'Routine';

  @override
  String get taskFilterOnce => 'Once';

  @override
  String get taskFilterOverdue => 'Overdue';

  @override
  String get tasksEmpty => 'There are no tasks here.';

  @override
  String get tasksEmptyLeader =>
      'No tasks yet. Create one and choose who does it.';

  @override
  String taskCounts(int done, int pending, int overdue) {
    return '$done done · $pending to do · $overdue overdue';
  }

  @override
  String get taskChecklist => 'Checklist';

  @override
  String get taskTimes => 'Times (optional)';

  @override
  String get taskStartTime => 'Starts at';

  @override
  String get taskEndTime => 'Ends at';

  @override
  String get taskDeadline => 'Deadline';

  @override
  String get taskNoTime => 'Not set';

  @override
  String taskDeleteTitle(String title) {
    return 'Delete $title?';
  }

  @override
  String get taskDeleteBody => 'The task and everything done on it is removed.';

  @override
  String get taskProgressMembers => 'See who did it';

  @override
  String get taskProgressDays => 'Day by day';

  @override
  String get taskNobodyYet => 'Nobody has had this task yet.';

  @override
  String get taskNobody => 'Nobody';

  @override
  String get taskDone => 'Done';

  @override
  String get taskOverdue => 'Overdue';

  @override
  String get taskNeedsReassign => 'needs somebody else';

  @override
  String get taskReopen => 'Open again';

  @override
  String get taskReassign => 'Give to somebody else';

  @override
  String get myTasksTitle => 'My tasks';

  @override
  String taskDueAt(String time) {
    return 'due $time';
  }

  @override
  String get taskNote => 'Note (optional)';

  @override
  String get taskAddPhoto => 'Add a photo';

  @override
  String get taskMarkDone => 'Mark as done';

  @override
  String notifTaskAssigned(String task) {
    return 'You have a new task: $task.';
  }

  @override
  String notifTaskOverdue(String task) {
    return 'Overdue: $task.';
  }

  @override
  String notifTaskReminder(String task) {
    return 'Due within the hour: $task.';
  }

  @override
  String notifTaskDone(String by, String task) {
    return '$by finished $task.';
  }

  @override
  String notifTaskNeedsReassign(String task, String date) {
    return '$task needs somebody else on $date.';
  }

  @override
  String get notifTaskReopened => 'A task was opened again for you.';

  @override
  String get tileSwaps => 'Swaps';

  @override
  String get statsTitle => 'Statistics';

  @override
  String statsDays(int count) {
    return 'Last $count days';
  }

  @override
  String get statsNobody => 'No members.';

  @override
  String statsRowLine(int count, String hours, int free) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count duties',
      one: '1 duty',
    );
    return '$_temp0 · $hours h · $free free days';
  }

  @override
  String get statsScheduled => 'Times scheduled';

  @override
  String get statsHours => 'Hours';

  @override
  String get statsDaysFree => 'Days not scheduled';

  @override
  String get statsTasksDone => 'Tasks done';

  @override
  String get statsTasksOverdue => 'Tasks overdue';

  @override
  String get statsLastDuty => 'Last duty';

  @override
  String get statsNever => 'No duty yet';

  @override
  String get statsStatus => 'Status today';

  @override
  String get statsPerPost => 'Duties per post';

  @override
  String get swapsMine => 'Mine';

  @override
  String get swapsInbox => 'To approve';

  @override
  String get swapsNone => 'No swap requests.';

  @override
  String get swapWaitingColleague => 'Waiting for the colleague';

  @override
  String get swapWaitingScheduler => 'Waiting for a scheduler';

  @override
  String swapGiveLine(String requester, String target) {
    return '$requester hands a duty to $target';
  }

  @override
  String swapExchangeLine(String requester, String target) {
    return '$requester and $target exchange duties';
  }

  @override
  String get swapAccept => 'Accept';

  @override
  String get swapDecline => 'Decline';

  @override
  String get swapRequestTitle => 'Request a swap';

  @override
  String get swapNote => 'Note (optional)';

  @override
  String get swapTakeOver => 'Takes over my duty';

  @override
  String swapExchangeWith(String duty) {
    return 'Exchange for $duty';
  }

  @override
  String get swapSent => 'Swap request sent.';

  @override
  String get swapRequestAction => 'Request swap';

  @override
  String notScheduledTitle(int count) {
    return 'Not scheduled ($count)';
  }

  @override
  String get notScheduledHelp =>
      'Members with no duty in this schedule. Those who are sick or on a break are marked.';

  @override
  String get notScheduledNobody => 'Everybody has a duty.';

  @override
  String get notScheduledAssign => 'Assign';

  @override
  String get notScheduledPickSlot => 'Which open slot?';

  @override
  String get notScheduledNoOpen => 'There are no open slots.';

  @override
  String get notScheduledButton => 'Not scheduled';

  @override
  String get revisionsTitle => 'Revisions';

  @override
  String get revisionsNone =>
      'This schedule has not been changed since it was shared.';

  @override
  String revisionNumber(int n) {
    return 'Revision $n';
  }

  @override
  String revisionCounts(int added, int removed) {
    return '$added added · $removed removed';
  }

  @override
  String get revisionsHistory => 'History';

  @override
  String get boardEditShared => 'Edit (makes a new revision)';

  @override
  String get boardEditingShared =>
      'You are editing a shared schedule. Each change makes a new revision and only the people it touches are told.';

  @override
  String get boardDoneEditing => 'Done editing';

  @override
  String get boardChanged => 'Changed';

  @override
  String get exportPdf => 'Export PDF';

  @override
  String notifSwapRequest(String requester, String what) {
    return '$requester asks you to take a duty: $what.';
  }

  @override
  String notifSwapAnswered(String answer) {
    return 'Your swap request was $answer.';
  }

  @override
  String get notifSwapWaiting => 'A swap request is waiting for your approval.';

  @override
  String notifScheduleRevised(String name, int n, String what) {
    return 'Schedule \"$name\" changed (revision $n): $what';
  }

  @override
  String revisedAdded(String what) {
    return 'you are now on $what';
  }

  @override
  String revisedRemoved(String what) {
    return 'you are off $what';
  }

  @override
  String get offlineBanner =>
      'You are offline. Showing what was saved last time.';

  @override
  String offlineWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actions waiting to be sent',
      one: '1 action waiting to be sent',
    );
    return '$_temp0';
  }

  @override
  String get languagePickTitle => 'Language';

  @override
  String get languageSystem => 'Phone language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageKinyarwanda => 'Kinyarwanda';

  @override
  String get languageFrench => 'Français';

  @override
  String get tileCreateTask => 'Tasks';

  @override
  String get tileScheduling => 'Create schedule';

  @override
  String get tileViewSchedule => 'Schedules';

  @override
  String get tileAddMember => 'Add member';

  @override
  String schedulePostsOf(String duty) {
    return 'Posts of $duty';
  }

  @override
  String get memberCanBeScheduled => 'Can be scheduled';

  @override
  String get shiftWord => 'Shift';

  @override
  String get postShiftCount => 'Number of shifts';

  @override
  String get postExtraCount => 'Create other posts like this';

  @override
  String get postExtraHelp =>
      'They get the same shifts and are named \"Name 2\", \"Name 3\" and so on. Open each one afterwards to rename it or change its shifts.';

  @override
  String postsCreated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count posts created',
      one: 'Post created',
    );
    return '$_temp0';
  }

  @override
  String get groupDelete => 'Delete group';

  @override
  String groupDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get groupDeleteBody =>
      'The group and everything in it is deleted for all members: duties, schedules, tasks and chats. This cannot be undone.';

  @override
  String get groupDeleteConfirm => 'Delete group';

  @override
  String get postCompleted => 'Completed';

  @override
  String get slotOpen => 'Not chosen yet: tap to choose a member';

  @override
  String get viewGridTooltip => 'Show the full grid';

  @override
  String get viewPostsTooltip => 'Show the posts';

  @override
  String get warnObey => 'Do not assign';

  @override
  String get warnIgnore => 'Ignore and assign';

  @override
  String get warnDefaultReason => 'Confirmed by the scheduler';

  @override
  String get shareButton => 'Share with group';

  @override
  String slotPerson(int n) {
    return 'Person $n';
  }

  @override
  String get pickerNobodyFree => 'Nobody is free for this place.';

  @override
  String pickerMore(int count) {
    return 'Already assigned or not allowed ($count)';
  }

  @override
  String get scheduleOneDay => 'One day';

  @override
  String get scheduleOneWeek => 'One week';

  @override
  String get scheduleDateOfDuty => 'Date of the duty';

  @override
  String get scheduleEdit => 'Edit';

  @override
  String get slotSwap => 'Swap with another person';

  @override
  String get slotSwapNobody => 'Nobody else is placed yet to swap with.';

  @override
  String get taskDaysAndPeople => 'Days and people';

  @override
  String slotSwapWith(String name) {
    return 'Swap $name with…';
  }

  @override
  String get taskStartsOn => 'Starts on';

  @override
  String get taskEndsOn => 'Ends on';

  @override
  String get taskSameDay => 'The same day (a one-day task)';

  @override
  String get chatFilterAll => 'All';

  @override
  String get chatFilterGroups => 'Groups';

  @override
  String get chatFilterFavorites => 'Favorites';

  @override
  String get chatNoFavorites =>
      'No favorite chats yet. Tap the star on a chat to add it here.';

  @override
  String get chatFavorite => 'Favorite';

  @override
  String get imageView => 'View image';

  @override
  String get groupView => 'View group';

  @override
  String get groupChangePhoto => 'Change group picture';

  @override
  String get groupChangeBanner => 'Change banner image';

  @override
  String get groupInfoTitle => 'Group info';

  @override
  String get communityInfoTitle => 'Community info';

  @override
  String get drawerMenu => 'Menu';

  @override
  String get memberProfileTitle => 'Member';

  @override
  String get memberPhone => 'Phone number';

  @override
  String get memberDisabled => 'Disabled';

  @override
  String get memberEnabled => 'Enabled in the group';

  @override
  String get memberEnabledHelp =>
      'Sees the group and can be scheduled and given tasks.';

  @override
  String get memberDisabledHelp =>
      'The group is closed to them until you enable them again.';

  @override
  String get memberDisable => 'Disable';

  @override
  String get memberDisableBody =>
      'They no longer see the group or its chat, nothing new reaches them, and they cannot be put on a schedule or given a task. You can enable them again at any time.';

  @override
  String memberDisableTitle(String name) {
    return 'Disable $name?';
  }

  @override
  String get navMembers => 'Members';

  @override
  String get cropBannerTitle => 'Crop the banner';

  @override
  String get cropPhotoTitle => 'Crop the group picture';

  @override
  String get cropHelp =>
      'Drag and pinch to choose the part of the picture that is kept.';

  @override
  String get cropPreview => 'Preview';

  @override
  String get cropPreviewTitle => 'How it will look';

  @override
  String get cropNotSavedYet =>
      'Not saved yet. Press Save to use this picture, or go back to change it.';

  @override
  String get cropDiscard => 'Back';

  @override
  String get memberMakeAdmin => 'Make admin';

  @override
  String get memberMakeAdminHelp =>
      'Gives them every responsibility of the group (duties, schedules, tasks, members, settings).';

  @override
  String get memberRemoveAdminRole => 'Remove admin role';

  @override
  String get memberHandOver => 'Hand over the group (make owner)';

  @override
  String get chatDeleted => 'This message was deleted';

  @override
  String get chatReplyPrivately => 'Reply privately';

  @override
  String get chatReplyNow => 'Reply now';

  @override
  String get chatSeenBy => 'Seen by';

  @override
  String get chatDeleteMessage => 'Delete message';

  @override
  String get chatDeleteMessageTitle => 'Delete this message?';

  @override
  String get chatDeleteMessageBody =>
      'It disappears for everybody in the chat. The people it was sent to will see that a message was deleted.';

  @override
  String get chatNobodyYet => 'Nobody has received it yet.';

  @override
  String get chatReaders => 'Who got your message';

  @override
  String get chatRead => 'Read';

  @override
  String get chatDelivered => 'Delivered, not read yet';

  @override
  String get imageViewProfile => 'View profile image';

  @override
  String get profileUsername => 'User name (optional)';

  @override
  String get profileUsernameHelp =>
      'Shown with your name in chats, like @name. 3 to 24 letters, digits, dots or underscores.';

  @override
  String schedulePostsOn(int on, int total) {
    return '$on of $total posts on';
  }

  @override
  String get shareDutiesTitle => 'Duties in this schedule';

  @override
  String get communityTabOverview => 'Overview';

  @override
  String get communityTabGroups => 'Groups';

  @override
  String get communityTabLibrary => 'Duties & Tasks';

  @override
  String get communityTabAnnouncements => 'Announcements';

  @override
  String get communitySuperAdmin => 'You are the admin of this community';

  @override
  String get libraryTitle => 'Duties & tasks';

  @override
  String get libraryNew => 'New duty or task';

  @override
  String get libraryNewDuty => 'Duty';

  @override
  String get libraryNewDutyHelp =>
      'Posts, shifts and how many people; each chosen group gets its own copy.';

  @override
  String get libraryNewTask => 'Task';

  @override
  String get libraryNewTaskHelp =>
      'What and when; each group admin chooses the people.';

  @override
  String get libraryEmpty => 'Nothing has been made for the groups yet.';

  @override
  String get libraryEmptyAdmin =>
      'Make a duty or a task here once and give it to the groups you choose. Each group admin then manages their own copy.';

  @override
  String get libraryNoGroups => 'Not given to any group yet';

  @override
  String get libraryGivenTo => 'Given to these groups';

  @override
  String get libraryGiveMore => 'Give to more groups';

  @override
  String get librarySend => 'Give to the groups';

  @override
  String get libraryChooseGroups => 'Choose at least one group.';

  @override
  String get libraryGiveTo => 'Give it to these groups';

  @override
  String get libraryAllGroups => 'Choose all groups';

  @override
  String get libraryTaskPeopleNote =>
      'The task arrives without people; each group admin chooses who does it.';

  @override
  String libraryPosts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count posts',
      one: '1 post',
    );
    return '$_temp0';
  }

  @override
  String libraryGiveTitle(String title) {
    return 'Give $title to…';
  }

  @override
  String librarySent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Given to $count groups',
      one: 'Given to 1 group',
    );
    return '$_temp0';
  }

  @override
  String get libraryEditTitle => 'Edit and save';

  @override
  String get librarySave => 'Save changes';

  @override
  String get librarySaved => 'Saved. The copies in the groups were updated.';

  @override
  String get announceTitle => 'Title';

  @override
  String get announceBody => 'Message';

  @override
  String get announceSend => 'Send';

  @override
  String get announceNew => 'New announcement';

  @override
  String get announceNewCommunity => 'Announcement to group admins';

  @override
  String get announceNewGroup => 'Announcement to the group';

  @override
  String get announceToAdmins => 'Send to the admins of these groups';

  @override
  String get announceNote => 'Add a note for your members (optional)';

  @override
  String get announceForward => 'Send to members';

  @override
  String get announceForwardTo => 'Forward to my members';

  @override
  String get announceForwarded => 'Sent to the members of the group.';

  @override
  String get announceForwardedBadge => 'Forwarded';

  @override
  String get announceWaiting => 'Waiting for the admin';

  @override
  String get announceEmptyAdmin =>
      'Nothing announced yet. Tap Announce to write to the admins of the groups you choose; they pass it on to their members.';

  @override
  String get announceEmptyMember =>
      'Announcements from the community to your group admin appear here. Announcements for your group are in the group menu.';

  @override
  String get announceFromCommunity => 'From the community';

  @override
  String get groupAnnouncementsTitle => 'Announcements';

  @override
  String get groupAnnouncementsEmpty => 'No announcements for this group yet.';

  @override
  String notifLibraryPublished(String title) {
    return 'New from your community: $title. It is in your group.';
  }

  @override
  String notifLibraryUpdated(String title) {
    return '$title was changed by the community. Your copy was kept because a schedule uses it.';
  }

  @override
  String notifJointInvited(String host, String name) {
    return '$host invited your group to schedule together: $name.';
  }

  @override
  String notifAnnouncementReceived(String group, String title) {
    return 'Community announcement for $group: $title. You can forward it to your members.';
  }

  @override
  String notifGroupAnnouncement(String group, String title) {
    return 'Announcement in $group: $title';
  }

  @override
  String announceSentToAdmins(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sent to $count group admins',
      one: 'Sent to 1 group admin',
    );
    return '$_temp0';
  }

  @override
  String announceForwardTitle(String group) {
    return 'Send to the members of $group';
  }

  @override
  String get communityPhotoChange => 'Community picture';

  @override
  String get communityBannerChange => 'Community banner';

  @override
  String get libraryDutiesTitle => 'Duties';

  @override
  String get libraryNewDutyFab => 'New duty';

  @override
  String get libraryGroupsWithDuty => 'Groups that have this duty';

  @override
  String get libraryGiveOthers => 'Give it to other groups';

  @override
  String get libraryRemove => 'Remove';

  @override
  String get libraryRemoveBody =>
      'The group loses this duty with its posts. This is refused if the group already used it in a schedule.';

  @override
  String notifLibraryRemoved(String title) {
    return '$title was taken back by the community.';
  }

  @override
  String libraryRemoveTitle(String group) {
    return 'Take the duty back from $group?';
  }

  @override
  String get dutyFromCommunity => 'Duty from the community';

  @override
  String get dutyFromCommunityHelp =>
      'You can switch posts on or off and change the number of people. Adding, removing or renaming posts is done by the community admin.';

  @override
  String shiftPeopleEdit(String shift) {
    return 'People on $shift';
  }

  @override
  String get libraryEditButton => 'Edit';

  @override
  String get libraryPostsHeading => 'Posts';

  @override
  String get libraryGiveToOptional =>
      'Give it to groups now (you can also do it later)';

  @override
  String get communityHome => 'Home';

  @override
  String communityChatsRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups',
      one: '1 group',
    );
    return '$_temp0';
  }

  @override
  String libraryGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups',
      one: '1 group',
    );
    return '$_temp0';
  }

  @override
  String get announceNewCommunityHelp =>
      'Write the announcement, then choose the groups. Only the admins of those groups receive it; each admin can forward it to their own members.';

  @override
  String get announceNewGroupHelp =>
      'Every member of your group will see this in the group announcements and in the chat.';

  @override
  String get slotsSchedulingDay => 'You are scheduling';

  @override
  String get slotsToday => 'Today';

  @override
  String get slotsSameEveryDay => 'Same people on every day';

  @override
  String notifTaskToday(String task) {
    return 'Today you have the task: $task';
  }

  @override
  String get taskDelete => 'Delete task';

  @override
  String get rosterChoosePeople => 'Who does the task?';

  @override
  String get rosterAddPeople => 'Choose people';

  @override
  String get rosterNobody => 'Nobody yet';

  @override
  String get rosterNoDays => 'The task has no day in this period.';

  @override
  String get rosterConfirm => 'Confirm and save';

  @override
  String get rosterAuto => 'Fill automatically';

  @override
  String get rosterAutoTitle => 'Fill automatically';

  @override
  String get rosterAutoHelp =>
      'Everybody gets a fair turn. People who were not on this task in the period before come first, so the same people are not put on the same days again; nobody who is away is chosen. You can still change any day before saving.';

  @override
  String get rosterPerDay => 'People each day';

  @override
  String get rosterAutoRun => 'Fill';

  @override
  String get rosterClear => 'Clear the week';

  @override
  String get rosterPickDate => 'Pick a date';

  @override
  String get rosterPrevWeek => 'Previous period';

  @override
  String get rosterNextWeek => 'Next period';

  @override
  String get rosterSavedShare => 'Saved. Share it?';

  @override
  String get rosterShareBoth => 'The group and each person';

  @override
  String get rosterShareGroup => 'The group chat only';

  @override
  String get rosterSharePeople => 'Each person only';

  @override
  String get rosterShareLater => 'Not now';

  @override
  String get rosterSaved => 'Saved.';

  @override
  String get rosterSavedAndShared => 'Saved and shared.';

  @override
  String get taskModeDayByDay => 'Day by day';

  @override
  String notifTaskWeek(String task, String days) {
    return '$task: you are on $days';
  }

  @override
  String rosterDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Done · $count people',
      one: 'Done · 1 person',
      zero: 'Done',
    );
    return '$_temp0';
  }

  @override
  String get rosterPickInterval => 'Pick an interval';

  @override
  String get rosterIntervalMax => 'Choose an interval of up to 62 days.';

  @override
  String get assignedTitle => 'Assigned tasks';

  @override
  String get assignedEmpty =>
      'No task has people assigned yet. Open a task and choose who does it on each day.';

  @override
  String get assignedNotShared => 'Saved, not shared yet';

  @override
  String get assignedSentPeople => 'Sent to the people';

  @override
  String get assignedSharedGroup => 'Shared with the group';

  @override
  String get assignedEdit => 'Edit assignment';

  @override
  String get assignedShare => 'Share again';

  @override
  String get assignedDeleteTask => 'Delete task';

  @override
  String get assignedAllAccepted => 'Everybody accepted';

  @override
  String get assignedNobodyAccepted => 'Nobody has accepted yet';

  @override
  String get statusSaved => 'Saved, not sent';

  @override
  String get statusSent => 'Sent';

  @override
  String get statusAccepted => 'Accepted';

  @override
  String get taskAccept => 'Accept';

  @override
  String get taskWaitingYou => 'Waiting for you to accept';

  @override
  String notifTaskAccepted(String name, String task) {
    return '$name accepted the task $task.';
  }

  @override
  String assignedPeopleDays(int days, int people) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    String _temp1 = intl.Intl.pluralLogic(
      people,
      locale: localeName,
      other: '$people people',
      one: '1 person',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String assignedAcceptedOf(int accepted, int total) {
    return 'Accepted $accepted of $total';
  }

  @override
  String get overviewTitle => 'Today in the community';

  @override
  String get overviewCovered => 'Places filled today';

  @override
  String get overviewNoPlaces => 'No places to fill today.';

  @override
  String get overviewOpen => 'Open places';

  @override
  String get overviewAway => 'People away';

  @override
  String get overviewReplace => 'Need a replacement';

  @override
  String get overviewAllGood => 'Everything is covered today.';

  @override
  String get overviewGroups => 'Groups';

  @override
  String get overviewSchedules => 'Shared schedules';

  @override
  String get overviewNoSchedule => 'No schedule today';

  @override
  String get communitySchedulesTitle => 'Shared schedules';

  @override
  String get communitySchedulesHelp =>
      'The schedules the groups have shared. You can read them; only the group schedulers change them.';

  @override
  String get communitySchedulesEmpty => 'No group has shared a schedule yet.';

  @override
  String overviewFilledOf(int filled, int required) {
    return '$filled of $required';
  }

  @override
  String get communityTabNotices => 'Notices';

  @override
  String get myTasksNew => 'New assignments';

  @override
  String myTaskDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get scheduleCreateDuty => 'Create a duty';

  @override
  String get menuSectionPeople => 'People';

  @override
  String get menuSectionWork => 'Work';

  @override
  String get menuSectionMe => 'Me';

  @override
  String get menuAddPeople => 'Add people';

  @override
  String get menuInviteLink => 'Invite by link or QR code';

  @override
  String get menuJoinRequests => 'People asking to join';

  @override
  String get menuDuties => 'Duties, posts and shifts';

  @override
  String get menuSwaps => 'Shift swaps';

  @override
  String get menuRequests => 'Requests to confirm';

  @override
  String get menuStats => 'Group statistics';

  @override
  String get menuJoinCode => 'Join a joint schedule with a code';

  @override
  String get menuMyAvailability => 'My availability';

  @override
  String get menuMyStats => 'My statistics';

  @override
  String get menuNewGroup => 'Create a new group';

  @override
  String get joinCommunityHelp =>
      'Put this group inside an organisation (community) with a code.';

  @override
  String get startTitle => 'Get started';

  @override
  String get startStepGroup => 'Make a group';

  @override
  String get startStepGroupHelp =>
      'Each group has its own admin, members, chat, duties and tasks.';

  @override
  String get startStepDuty => 'Make a duty for your groups';

  @override
  String get startStepDutyHelp =>
      'Name the posts and shifts once and give the duty to the groups you choose.';

  @override
  String get startStepAnnounce => 'Tell the group admins';

  @override
  String get startStepAnnounceHelp =>
      'Send an announcement to the admins; they pass it on to their members.';

  @override
  String get groupStartPeople => 'Add the people of the group';

  @override
  String get groupStartDuty => 'Make a duty with its posts and shifts';

  @override
  String get groupStartSchedule => 'Make a schedule and share it';

  @override
  String get firstRunTitle => 'Welcome to DutyLink';

  @override
  String get firstRunBody =>
      'Chat with your team, plan who covers which post and shift, and give out tasks. Begin by making a group, or join one you were invited to.';

  @override
  String get firstRunGroup => 'Create a group';

  @override
  String get firstRunCommunity => 'Create a community for an organisation';

  @override
  String get firstRunJoin => 'Join with a link or code';

  @override
  String chatJointTitle(String name) {
    return 'Joint schedule · $name';
  }

  @override
  String get taskActions => 'Task actions';

  @override
  String get taskAssignPeople => 'Assign people';

  @override
  String get taskPause => 'Pause this task';

  @override
  String get taskResume => 'Resume this task';

  @override
  String get tabHome => 'Home';

  @override
  String get attentionTitle => 'Needs your attention';

  @override
  String get attentionNone => 'Nothing waits for you. All caught up.';

  @override
  String get quickSick => 'Send a request';

  @override
  String get quickSwap => 'Ask for a swap';

  @override
  String get quickWhichGroup => 'Which group?';

  @override
  String attnJoin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people ask to join',
      one: '1 person asks to join',
    );
    return '$_temp0';
  }

  @override
  String attnAvailability(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reports to confirm',
      one: '1 report to confirm',
    );
    return '$_temp0';
  }

  @override
  String attnOpenPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places need a replacement',
      one: '1 place needs a replacement',
    );
    return '$_temp0';
  }

  @override
  String attnSwapsApprove(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count swaps to approve',
      one: '1 swap to approve',
    );
    return '$_temp0';
  }

  @override
  String attnSwapsForMe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colleagues ask you to swap',
      one: 'A colleague asks you to swap',
    );
    return '$_temp0';
  }

  @override
  String attnDrafts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count schedules start soon and are not shared',
      one: '1 schedule starts soon and is not shared',
    );
    return '$_temp0';
  }

  @override
  String attnTasksReassign(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count task days need another person',
      one: '1 task day needs another person',
    );
    return '$_temp0';
  }

  @override
  String attnTasksUnaccepted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count task days are not accepted yet',
      one: '1 task day is not accepted yet',
    );
    return '$_temp0';
  }

  @override
  String attnFrom(String date) {
    return 'from $date';
  }

  @override
  String get requestTypesTitle => 'Request forms';

  @override
  String get requestTypesSettingsHelp =>
      'Forms members fill in to ask for something, and who confirms each';

  @override
  String get requestTypeNew => 'New form';

  @override
  String get requestTypesHelp =>
      'The forms members of this group fill in to ask for something: sick leave, a permission, equipment, anything the group needs. Only the group admin makes them. For each form, choose who confirms it; when nobody is chosen, the admin and the leaders who handle requests confirm it.';

  @override
  String get requestTypeHandlersConfirm =>
      'Confirmed by the leaders who handle requests';

  @override
  String requestTypeConfirmedBy(String names) {
    return 'Confirmed by $names';
  }

  @override
  String get requestTypeKeepsWorking => 'Does not take the person off duty';

  @override
  String get requestTypeNotUsed => 'Not used';

  @override
  String get requestTypeNameRequired => 'Write a name.';

  @override
  String get requestTypeName => 'Form name';

  @override
  String get requestTypeNameHint =>
      'For example: Sick leave, Permission, Equipment';

  @override
  String get requestTypeBlocks => 'Takes the person off duty';

  @override
  String get requestTypeBlocksHelp =>
      'While it lasts, nobody can place this person on a schedule or a task.';

  @override
  String get requestTypeActive => 'In use';

  @override
  String get requestTypeWhoConfirms => 'Who confirms it';

  @override
  String get requestTypeWhoConfirmsHelp =>
      'Choose one or more members. Leave it empty and the leaders who handle requests confirm it.';

  @override
  String get requestOtherHelp =>
      'Fill in the form. The people who confirm it get it at once.';

  @override
  String get requestNoteOther => 'Note (optional)';

  @override
  String get joinScan => 'Scan the QR code';

  @override
  String get joinScanHelp => 'Point the camera at the group\'s QR code.';

  @override
  String get joinCameraProblem =>
      'The camera cannot be used here. Go back and paste the invite link instead.';

  @override
  String get joinOr => 'or';

  @override
  String get joinContinue => 'Continue';

  @override
  String joinAdmin(String name) {
    return 'Admin: $name';
  }

  @override
  String joinMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String get joinAlreadyMember => 'You are already a member of this group.';

  @override
  String get joinAlreadyAsked =>
      'You already asked to join. The admin has not answered yet.';

  @override
  String get joinApprovalNote =>
      'The admin checks your request. You join the group once it is accepted.';

  @override
  String get joinNote => 'A note for the admin (optional)';

  @override
  String get joinNoteHint => 'Who you are: your rank, unit or role';

  @override
  String get joinUpdate => 'Update my request';

  @override
  String get joinOtherLink => 'Use another QR code or link';

  @override
  String get joinSentTitle => 'Request sent';

  @override
  String joinSentBody(String group) {
    return 'The admin of $group will check it. You will be told when you are accepted.';
  }

  @override
  String get joinDone => 'Done';

  @override
  String get requestsHelp =>
      'People who used the QR code or invite link. They join only when you accept.';

  @override
  String get requestsNoNote => 'No note';

  @override
  String notifJoinRequest(String name, String group) {
    return '$name asks to join $group.';
  }

  @override
  String get notifJoinApproved => 'Your request to join a group was accepted.';

  @override
  String get homeGoodMorning => 'Good morning';

  @override
  String get homeGoodAfternoon => 'Good afternoon';

  @override
  String get homeGoodEvening => 'Good evening';

  @override
  String cellFilled(int filled, int total) {
    return '$filled of $total';
  }

  @override
  String cellFull(int count) {
    return 'All $count places are taken: untick someone first.';
  }

  @override
  String cellLocked(String name) {
    return '$name is locked in this place: unlock first (press and hold the place).';
  }

  @override
  String cellInHere(int count) {
    return 'In this shift ($count)';
  }

  @override
  String get cellDone => 'Done';

  @override
  String dutyShiftCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shifts',
      one: '1 shift',
    );
    return '$_temp0';
  }

  @override
  String dutyPeopleADay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people a day',
      one: '1 person a day',
    );
    return '$_temp0';
  }

  @override
  String get dutyRunning => 'Running';

  @override
  String get dutyPaused => 'Paused';

  @override
  String get dutyMakeSchedule => 'Make a schedule';

  @override
  String get dutiesSteps =>
      '1. Make a duty, for example Station Security.\n2. Add its posts (Main Gate, Patrol) with their shifts and how many people each needs.\n3. Make a schedule: fill it automatically, or tap a shift of a day and tick its people. Then share it with the group.';

  @override
  String get postDays => 'Which days';

  @override
  String get schedulePeriod => 'How long';

  @override
  String get scheduleTwoWeeks => 'Two weeks';

  @override
  String get scheduleOneMonth => 'One month';

  @override
  String get periodTwoWeeks => 'Two weeks from';

  @override
  String get periodMonth => 'Month from';

  @override
  String get contactsSearch => 'Search a name or number';

  @override
  String contactsOnDutyLink(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'On DutyLink ($count)',
      one: 'On DutyLink (1)',
      zero: 'On DutyLink',
    );
    return '$_temp0';
  }

  @override
  String contactsToInvite(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Invite to DutyLink ($count)',
      one: 'Invite to DutyLink (1)',
    );
    return '$_temp0';
  }

  @override
  String get contactsInvite => 'Invite';

  @override
  String get contactsMore => 'More';

  @override
  String inviteSmsText(String link) {
    return 'Let\'s use DutyLink for our duty rosters, tasks and team chat. Get it here: $link';
  }

  @override
  String get inviteSmsNoApp => 'No SMS app could be opened on this phone.';

  @override
  String get addByNumber => 'Add by phone number';

  @override
  String get addByNumberHelp => 'Someone who is not in your contacts';

  @override
  String get addByNumberHint => '0788 123 456 or +250 788 123 456';

  @override
  String get addByNumberFind => 'Find';

  @override
  String get addNumberNotFoundTitle => 'Not on DutyLink yet';

  @override
  String addNumberNotFound(String number) {
    return 'Nobody uses DutyLink with $number yet. Send them an SMS with the link to the app; once they sign in with this number you can add them.';
  }

  @override
  String addNumberAlreadyMember(String name) {
    return '$name is already in this group.';
  }

  @override
  String get chatsNewChat => 'New chat';

  @override
  String get contactsSeeAll => 'See all';

  @override
  String get contactsFindFriends =>
      'See which of your contacts use DutyLink, and invite the others.';

  @override
  String get contactsAllowShort => 'Allow';

  @override
  String get welcomeFeatureRosters =>
      'Duty rosters filled fairly, in a few taps';

  @override
  String get welcomeFeatureTasks =>
      'Tasks, reminders and requests in one place';

  @override
  String get welcomeFeatureChat => 'Chat with your team, like WhatsApp';

  @override
  String get lockReason => 'Open DutyLink';

  @override
  String get lockTitle => 'DutyLink is locked';

  @override
  String get lockBody =>
      'Use your fingerprint, face or the screen lock of this phone to open it.';

  @override
  String get lockUnlock => 'Unlock';

  @override
  String get lockNeedsScreenLock =>
      'Set a screen lock (PIN, pattern or fingerprint) on this phone first.';

  @override
  String get settingsPrivacy => 'Privacy and security';

  @override
  String get settingsAppLock => 'App lock';

  @override
  String get settingsAppLockHelp =>
      'Ask for your fingerprint, face or screen lock to open DutyLink.';

  @override
  String get settingsLockAfter => 'Lock after';

  @override
  String get lockAfterNow => 'Immediately';

  @override
  String get lockAfterMinute => 'After 1 minute';

  @override
  String get lockAfter30 => 'After 30 minutes';

  @override
  String get settingsLockedChatsHelp =>
      'To lock a chat, open it and choose Lock chat in its menu.';

  @override
  String get chatLock => 'Lock chat';

  @override
  String get chatUnlock => 'Unlock chat';

  @override
  String get chatLockedDone =>
      'Chat locked. Find it in Locked chats at the top of Chats.';

  @override
  String get chatUnlockedDone => 'Chat unlocked.';

  @override
  String lockedChats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Locked chats ($count)',
      one: 'Locked chats (1)',
    );
    return '$_temp0';
  }

  @override
  String get lockedChatsTitle => 'Locked chats';

  @override
  String get lockedChatsReason => 'Open locked chats';

  @override
  String get chatLockedBody => 'This chat is locked.';

  @override
  String get chatDisappearing => 'Disappearing messages';

  @override
  String get disappearHelp =>
      'New messages in this chat disappear for everyone after the time you choose.';

  @override
  String get disappearOff => 'Off';

  @override
  String get disappear24h => '24 hours';

  @override
  String get disappear7d => '7 days';

  @override
  String get disappear90d => '90 days';

  @override
  String get requestTypesNone =>
      'No form yet: members cannot send a request until you make one.';

  @override
  String get requestTypeDelete => 'Delete this form';

  @override
  String requestTypeDeleteTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get requestTypeDeleteBody =>
      'Members can no longer send it. Requests already sent keep their answers.';

  @override
  String get statusNoKinds =>
      'Your group has no request forms yet. The group admin makes them.';

  @override
  String get chatUnreadable =>
      'This message can\'t be read on this phone (it was locked for another phone\'s key).';

  @override
  String get chatEncrypted =>
      'Messages are end-to-end encrypted. No one outside this chat, not even DutyLink, can read them.';

  @override
  String get chatNotEncrypted =>
      'Messages are not end-to-end encrypted yet: someone in this chat uses an older DutyLink.';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsLook => 'Look';

  @override
  String get lookSystem => 'Same as the phone';

  @override
  String get lookLight => 'Light';

  @override
  String get lookDark => 'Dark';

  @override
  String get settingsWallpaper => 'Chat wallpaper';

  @override
  String get wallpaperPlain => 'Plain';

  @override
  String get wallpaperSky => 'Sky';

  @override
  String get wallpaperMint => 'Mint';

  @override
  String get wallpaperSand => 'Sand';

  @override
  String get wallpaperLavender => 'Lavender';

  @override
  String get wallpaperSunset => 'Sunset';

  @override
  String get wallpaperDots => 'Dots';

  @override
  String get wallpaperNight => 'Night';

  @override
  String get chatsSearch => 'Search chats';

  @override
  String get chatFilterUnread => 'Unread';

  @override
  String get requestFormsSend => 'Send a request';

  @override
  String get requestTypeDescription => 'What members should know (optional)';

  @override
  String get requestTypeDescriptionHint =>
      'For example: add a photo of the medical note.';

  @override
  String get requestTypeAsksDates => 'Ask for the days (from – to)';

  @override
  String get requestTypeAsksDatesHelp =>
      'Turn this off for requests that are not about days, like equipment or a document.';

  @override
  String get requestTypeNoDays => 'No days';

  @override
  String get requestTypeQuestions => 'Questions';

  @override
  String get requestTypeQuestionsHelp =>
      'Members answer these when they send the request; the people who confirm it see the answers.';

  @override
  String get requestTypeNoQuestions => 'No questions: members only add a note.';

  @override
  String get questionAdd => 'Add a question';

  @override
  String get questionNew => 'New question';

  @override
  String get questionEdit => 'Edit the question';

  @override
  String get questionLabel => 'Question';

  @override
  String get questionLabelHint => 'For example: Where will you be?';

  @override
  String get questionLabelRequired => 'Write the question.';

  @override
  String get questionTypeTitle => 'Kind of answer';

  @override
  String get questionTypeText => 'Short answer';

  @override
  String get questionTypeLongText => 'Paragraph';

  @override
  String get questionTypeNumber => 'Number';

  @override
  String get questionTypeDate => 'Date';

  @override
  String get questionTypeYesNo => 'Yes or no';

  @override
  String get questionTypeChoice => 'One of a list';

  @override
  String get questionTypePhoto => 'Photo';

  @override
  String get questionRequired => 'Must be answered';

  @override
  String get questionOptions => 'Choices, one per line';

  @override
  String get questionOptionsTooFew => 'Write at least two different choices.';

  @override
  String get questionDone => 'Done';

  @override
  String get questionMoveUp => 'Move up';

  @override
  String get questionDelete => 'Remove the question';

  @override
  String questionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '1 question',
      zero: 'No questions',
    );
    return '$_temp0';
  }

  @override
  String formAnswerMissing(String question) {
    return 'Please answer: $question';
  }

  @override
  String get formYes => 'Yes';

  @override
  String get formNo => 'No';

  @override
  String get formChooseDate => 'Choose a date';

  @override
  String get formChoosePhoto => 'Choose a photo';

  @override
  String get formPhotoChosen => 'Photo added';

  @override
  String get chatOnline => 'online';

  @override
  String get chatTypingShort => 'typing…';

  @override
  String chatLastSeenToday(String time) {
    return 'last seen today at $time';
  }

  @override
  String chatLastSeenYesterday(String time) {
    return 'last seen yesterday at $time';
  }

  @override
  String chatLastSeenOn(String date, String time) {
    return 'last seen $date at $time';
  }

  @override
  String get settingsLastSeenOnline => 'Last seen and online';

  @override
  String get lastSeenWho => 'Who can see my last seen';

  @override
  String get onlineWho => 'Who can see when I\'m online';

  @override
  String get seenEveryone => 'Everyone';

  @override
  String get seenContacts => 'My contacts';

  @override
  String get seenNobody => 'Nobody';

  @override
  String get onlineSameAsLastSeen => 'Same as last seen';

  @override
  String get lastSeenNote =>
      'If you don\'t share your last seen and online, you won\'t be able to see other people\'s last seen and online.';

  @override
  String get settingsTyping => 'Show when I\'m typing';

  @override
  String get settingsTypingHelp =>
      'When off, the people in your chats do not see \"typing…\" while you write.';

  @override
  String get questionTypeTime => 'Time';

  @override
  String get questionTypeMultiChoice => 'Several of a list';

  @override
  String get questionTypeFullName => 'Full name (filled in)';

  @override
  String get questionTypeMemberId => 'Member ID (filled in)';

  @override
  String get questionTypePhone => 'Phone number (filled in)';

  @override
  String get questionTypeSection => 'Text for members (no answer)';

  @override
  String get questionAutoHelp =>
      'Filled in automatically from the member\'s profile.';

  @override
  String get questionSectionLabel => 'Text';

  @override
  String get formFromCommunity => 'From the community';

  @override
  String get formFromCommunityHelp =>
      'This form was made by the community admin. You choose who confirms it and whether it is open; when the community changes its questions, they change here too.';

  @override
  String get formPreview => 'See as a member';

  @override
  String get formPreviewNoSend => 'This is a preview';

  @override
  String get formOpen => 'Open';

  @override
  String get formOpenHelp => 'Members can fill it in.';

  @override
  String get formClosedHelp => 'Closed: members see it but cannot fill it in.';

  @override
  String get formClosed => 'Closed by the admin';

  @override
  String get formClosedTitle => 'This form is closed';

  @override
  String formClosedBody(String name) {
    return 'The admin closed \"$name\" for now. Try again when it is open.';
  }

  @override
  String get formOk => 'OK';

  @override
  String get formChooseTime => 'Choose a time';

  @override
  String formFeedbackCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count feedbacks',
      one: '1 feedback',
    );
    return '$_temp0';
  }

  @override
  String get formStatusWaiting => 'Waiting';

  @override
  String get formStatusReceived => 'Received, waiting for an answer';

  @override
  String get formStatusConfirmed => 'Confirmed';

  @override
  String get formStatusRejected => 'Rejected';

  @override
  String get formConfirm => 'Confirm';

  @override
  String get formConfirmTitle => 'Confirm this request?';

  @override
  String formConfirmBody(String name) {
    return 'The information in this form is confirmed. $name will see that the request was confirmed.';
  }

  @override
  String get formConfirmedDone => 'Confirmed. The member was told.';

  @override
  String get formReject => 'Reject';

  @override
  String get formRejectTitle => 'Reject this request?';

  @override
  String formRejectBody(String name) {
    return 'Write why. $name will read it.';
  }

  @override
  String get formRejectReason => 'Reason of the rejection';

  @override
  String get formSaveAndSend => 'Save and send';

  @override
  String get formRejectedDone => 'Rejected. The member reads your reason.';

  @override
  String formRejectedBecause(String reason) {
    return 'Rejected: $reason';
  }

  @override
  String get formReceived => 'Received';

  @override
  String get formReceivedTitle => 'Mark as received?';

  @override
  String formReceivedBody(String name) {
    return '$name will see that the request arrived and waits for your answer. You can send feedback later.';
  }

  @override
  String get formReceivedDone => 'Marked as received.';

  @override
  String get formFeedback => 'Feedback';

  @override
  String get formFeedbackTitle => 'Send feedback';

  @override
  String formFeedbackBody(String name) {
    return '$name will read it under the request.';
  }

  @override
  String get formFeedbackSent => 'Feedback sent.';

  @override
  String get formFeedbackHeading => 'Feedback';

  @override
  String get formSend => 'Send';

  @override
  String get formWriteSomething => 'Write something first.';

  @override
  String formSentOn(String date) {
    return 'Sent $date';
  }

  @override
  String get formDays => 'Days';

  @override
  String get formEndedDone => 'Ended.';

  @override
  String get formResponsesHelp =>
      'Tap a filled form to read it, then confirm, reject, mark it received or send feedback.';

  @override
  String get formsTitle => 'Forms';

  @override
  String get formsManage => 'Manage';

  @override
  String get formsFill => 'Fill in';

  @override
  String get formsMine => 'My requests';

  @override
  String get formsResponses => 'Responses';

  @override
  String get libraryNewForm => 'Form';

  @override
  String get libraryNewFormHelp =>
      'Questions members fill in; each chosen group gets its own copy, managed by its admin.';

  @override
  String get libraryFormHelp =>
      'Make the form once and give it to the groups you choose. Each group admin chooses who confirms it and can close it; your changes to the questions reach every copy.';

  @override
  String get libraryFormSent => 'Form made. The chosen groups have it.';

  @override
  String get libraryFormKind => 'Form';

  @override
  String get readyTitle => 'Ready to be scheduled';

  @override
  String get readyHelp =>
      'Switch a member off and nobody can put them on a schedule, by hand or automatically, until you switch them on again.';

  @override
  String readyCount(int ready, int total) {
    return '$ready of $total ready';
  }

  @override
  String get readyAllOn => 'All on';

  @override
  String get readyAllOff => 'All off';

  @override
  String get readyOn => 'Ready';

  @override
  String get readyOff => 'Not scheduled';

  @override
  String notifRequestReceived(String form) {
    return 'Your request \"$form\" was received. Wait for the answer.';
  }

  @override
  String notifRequestFeedback(String name, String form, String body) {
    return '$name answered on \"$form\": $body';
  }

  @override
  String get chatPinMessage => 'Pin';

  @override
  String get chatUnpinMessage => 'Unpin';

  @override
  String get chatPinHowLong => 'Pin for how long?';

  @override
  String get chatPin30d => '30 days';

  @override
  String get chatPinned => 'Pinned message';

  @override
  String chatPinnedCount(int n, int total) {
    return 'Pinned message $n of $total';
  }

  @override
  String get chatPinChat => 'Pin chat';

  @override
  String get chatUnpinChat => 'Unpin chat';

  @override
  String lockAfterMinutes(int n) {
    return 'After $n minutes';
  }

  @override
  String get lockAfterHour => 'After 1 hour';

  @override
  String get lockAfterIdleHelp => 'when you leave it or do not touch it';

  @override
  String get notificationsDeleteAll => 'Delete all';

  @override
  String get notificationsDeleteAllTitle => 'Delete all notifications?';

  @override
  String get notificationsDeleteAllBody =>
      'They are deleted from this list. Swipe one to the left to delete only it.';

  @override
  String get announceDeleteTitle => 'Delete this announcement?';

  @override
  String get announceDeleteBody =>
      'It is deleted for everybody. Copies already sent to groups stay.';

  @override
  String get taskHide => 'Remove';

  @override
  String taskHideTitle(String title) {
    return 'Remove \"$title\" from your list?';
  }

  @override
  String get taskHideBody =>
      'Only your list changes; the person who gave the task keeps everything.';

  @override
  String get homeCommunityAdmin => 'Communities I run';

  @override
  String get homeManageGroups => 'Groups';

  @override
  String get homeManageGroupAdmins => 'Group admins';

  @override
  String get homeCommunityTasks => 'Tasks given to groups';

  @override
  String get homeCommunityDuties => 'Duties and posts';

  @override
  String get homeCommunityForms => 'Forms given to groups';

  @override
  String get libraryTasksTitle => 'Tasks given to groups';

  @override
  String get libraryFormsTitle => 'Forms given to groups';

  @override
  String get questionTypeFile => 'Attach a file';

  @override
  String get questionTypeFirstName => 'First name';

  @override
  String get questionTypeLastName => 'Last name';

  @override
  String get partTitle => 'Title';

  @override
  String get partFullName => 'Full names';

  @override
  String get partUserId => 'User ID';

  @override
  String get partPhone => 'Phone';

  @override
  String get partMessage => 'Message';

  @override
  String get partImage => 'Attach an image';

  @override
  String get partFile => 'Attach a file';

  @override
  String get formParts => 'Parts of the form';

  @override
  String get formPartsHelp =>
      'Tick what your form needs; you can add your own questions below and change all of it later.';

  @override
  String get formChooseFile => 'Choose a file';

  @override
  String get formFileTooBig => 'The file is too big (10 MB at most).';

  @override
  String get formFileNotOpened => 'The file could not be opened.';

  @override
  String get formEdit => 'Edit';

  @override
  String get formDisable => 'Close the form';

  @override
  String get formEnable => 'Open the form';

  @override
  String get registerTitle => 'Create your account';

  @override
  String get registerBody =>
      'Your full names, your phone number and your email. We send a code to the email to confirm the account. People find you on DutyLink by your phone number.';

  @override
  String get registerName => 'Full names';

  @override
  String get registerNameRequired => 'Write your full names.';

  @override
  String get registerSubmit => 'Create an account';

  @override
  String get registerHaveAccount => 'I already have an account';

  @override
  String get authPassword => 'Password';

  @override
  String get authPasswordConfirm => 'Type the password again';

  @override
  String authPasswordShort(int n) {
    return 'At least $n characters.';
  }

  @override
  String get authPasswordsDiffer => 'The two passwords are not the same.';

  @override
  String get authShowPassword => 'Show the password';

  @override
  String get authAlreadyRegistered =>
      'This email already has an account. Log in instead.';

  @override
  String get authWeakPassword =>
      'This password is too easy to guess. Choose a longer one.';

  @override
  String get loginTitle => 'Log in';

  @override
  String get loginBody =>
      'With your phone number (or your email) and your password.';

  @override
  String get loginSubmit => 'Log in';

  @override
  String get loginForgot => 'Forgot the password?';

  @override
  String get loginWithCode => 'Log in with a code instead';

  @override
  String get loginNoAccount => 'Create an account';

  @override
  String get authForgotTitle => 'Forgotten password';

  @override
  String get authForgotBody =>
      'Write the email of your account. We send a code to it; after it, you choose a new password.';

  @override
  String get setPasswordTitle => 'Choose a password';

  @override
  String get setPasswordBody =>
      'You log in with your phone number and this password.';

  @override
  String get setPasswordSave => 'Save the password';

  @override
  String get passwordSaved => 'Password saved.';

  @override
  String get settingsPassword => 'Password';

  @override
  String get settingsPasswordHelp =>
      'Set or change the password you log in with';

  @override
  String get authEmail => 'Email';

  @override
  String get authEmailInvalid => 'Enter a valid email address.';

  @override
  String get loginUseEmail => 'Use my email instead';

  @override
  String get loginUsePhone => 'Use my phone number instead';

  @override
  String otpSentToEmail(String email) {
    return 'We sent a 6-digit code to $email. If it is not in your inbox, look in Spam.';
  }

  @override
  String get otpChangeEmail => 'Change the email';

  @override
  String get addPhoneTitle => 'Your phone number';

  @override
  String get addPhoneBody =>
      'People who have your number find you on DutyLink with it, as on WhatsApp. You also log in with it and your password.';

  @override
  String get addPhoneSave => 'Save the number';

  @override
  String get authPhoneTaken =>
      'This number already has an account. Log in with it, or write another number.';

  @override
  String get authEmailNotConfirmed =>
      'Confirm your email first, with the code we sent to it.';
}
