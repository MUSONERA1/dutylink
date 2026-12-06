// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'DutyLink';

  @override
  String get cancel => 'Annuler';

  @override
  String get tabChats => 'Discussions';

  @override
  String get tabCommunities => 'Communautés';

  @override
  String get tabDuties => 'Mes services et tâches';

  @override
  String get tabSettings => 'Paramètres';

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
  String get apiRetry => 'Réessayer';

  @override
  String get notConfiguredTitle => 'Supabase is not configured';

  @override
  String get notConfiguredBody =>
      'Copy env.example.json to env.json, fill in your project URL and anon key, then run with --dart-define-from-file=env.json.';

  @override
  String get welcomeTitle => 'Bienvenue sur DutyLink';

  @override
  String get welcomeBody =>
      'Planifiez les services, partagez les plannings et échangez avec votre équipe, au même endroit.';

  @override
  String get welcomeContinue => 'Commencer';

  @override
  String get phoneTitle => 'Votre numéro de téléphone';

  @override
  String get phoneBody =>
      'Nous vous enverrons un code à 6 chiffres pour vérifier votre numéro.';

  @override
  String get phoneCountry => 'Country';

  @override
  String get phoneNumber => 'Numéro de téléphone';

  @override
  String get phoneContinue => 'Envoyer le code';

  @override
  String get phoneInvalid => 'Entrez un numéro valide pour le pays choisi.';

  @override
  String get phoneSearchCountry => 'Search country';

  @override
  String get otpTitle => 'Entrez le code';

  @override
  String otpSentTo(String phone) {
    return 'Nous avons envoyé un code à 6 chiffres au $phone';
  }

  @override
  String get otpVerify => 'Vérifier';

  @override
  String otpResendIn(int seconds) {
    return 'Renvoyer le code dans $seconds s';
  }

  @override
  String get otpResend => 'Renvoyer le code';

  @override
  String get otpChangeNumber => 'Changer de numéro';

  @override
  String get otpResent => 'Un nouveau code a été envoyé.';

  @override
  String get authWrongCode => 'Code erroné ou expiré. Veuillez réessayer.';

  @override
  String get authTooMany =>
      'Trop de codes demandés. Patientez un moment puis réessayez.';

  @override
  String get authNotEnabled =>
      'Phone login is not enabled for this project yet.';

  @override
  String get authNetwork =>
      'Impossible de joindre le serveur. Vérifiez votre connexion internet.';

  @override
  String get authInvalidLogin => 'E-mail ou mot de passe incorrect.';

  @override
  String get authGeneric => 'Une erreur est survenue. Veuillez réessayer.';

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
  String get settingsEditProfile => 'Modifier le profil';

  @override
  String get settingsContacts => 'Contacts on DutyLink';

  @override
  String get settingsBlocked => 'Blocked users';

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get settingsLanguageValue => 'Français';

  @override
  String get settingsPush => 'Push notifications';

  @override
  String get settingsPushDev => 'Development mode (Firebase is not configured)';

  @override
  String get settingsSignOut => 'Se déconnecter';

  @override
  String get settingsDelete => 'Supprimer le compte';

  @override
  String get settingsDeleteTitle => 'Delete your account?';

  @override
  String get settingsDeleteBody =>
      'Your name, photo and phone number are removed. Your past duties stay in your groups as \"Former member\". This cannot be undone.';

  @override
  String get settingsDeleteConfirm => 'Supprimer';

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
  String get splashRetry => 'Réessayer';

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
  String get errorForbidden => 'Vous n\'avez pas la permission de faire cela.';

  @override
  String get errorGeneric => 'Une erreur est survenue. Veuillez réessayer.';

  @override
  String get copy => 'Copier';

  @override
  String get groupsTitle => 'Vos groupes';

  @override
  String get groupsEmpty =>
      'Vous n\'êtes dans aucun groupe. Créez-en un ou demandez à un administrateur de vous inviter.';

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
      other: '$count membres',
      one: '1 membre',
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
  String get groupAdminLabel => 'Administrateur';

  @override
  String get groupInviteContacts => 'Invite from contacts';

  @override
  String get groupInviteLink => 'Invite link / QR code';

  @override
  String get groupJoinRequests => 'Join requests';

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
  String get groupTransferAdmin => 'Make admin';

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
  String get approve => 'Approuver';

  @override
  String get reject => 'Refuser';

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
  String get accept => 'Accepter';

  @override
  String get decline => 'Décliner';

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
  String get joinSent => 'Request sent. The group admin will review it.';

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
  String get settingsRestHours => 'Minimum rest between shifts (hours)';

  @override
  String get settingsMaxPerDay => 'Maximum shifts per day';

  @override
  String get settingsMaxPerWeek => 'Maximum shifts per week';

  @override
  String get settingsAdminsOnlyChat =>
      'Only the admin and leaders can send messages';

  @override
  String get settingsSave => 'Save settings';

  @override
  String get settingsSaved => 'Settings saved';

  @override
  String get sectionMembers => 'Members';

  @override
  String get sectionManage => 'Manage';

  @override
  String get sectionPlanning => 'Duties and tasks';

  @override
  String get sectionAdminTools => 'Admin tools';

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
  String get tileShareDuty => 'Share duty with code';

  @override
  String get tileGroups => 'Groups';

  @override
  String get tileDirectory => 'Directory';

  @override
  String get tileAnnouncements => 'Announcements';

  @override
  String get tileOverview => 'Overview';

  @override
  String get tileJoint => 'Joint duties';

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
  String get errorNotFound => 'Introuvable.';

  @override
  String get groupTileMembers => 'Invite and members';

  @override
  String get groupTileRoles => 'Leaders & roles';

  @override
  String get save => 'Enregistrer';

  @override
  String get delete => 'Supprimer';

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
  String get dutyFrom => 'Starts';

  @override
  String get dutyUntil => 'Ends';

  @override
  String get dutyAnyTime => 'No start date';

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
  String get postLocation => 'Place (optional)';

  @override
  String get postsEmpty => 'This duty has no posts yet.';

  @override
  String get postsEmptyAdmin =>
      'No posts yet. Add a post, for example \"Main Gate\", then give it shifts.';

  @override
  String get postCreatedAddShifts => 'Post created. Now add its shifts.';

  @override
  String postDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get postDeleteBody => 'The post and its shifts are removed.';

  @override
  String get postWho => 'Who can be put on this post';

  @override
  String get postWhoEveryone => 'Everyone';

  @override
  String get postWhoMembers => 'Selected';

  @override
  String get postWhoTags => 'With tag';

  @override
  String get postWhoTagsHint => 'Qualification tags';

  @override
  String get postWhoTagsHelp =>
      'Separate with commas, for example Armed, Driver';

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
  String get warnAssignAnyway => 'Assign anyway';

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
  String get myDutiesList => 'Vue en liste';

  @override
  String get myDutiesCalendar => 'Vue calendrier';

  @override
  String get myDutiesNone => 'Aucun service sur cette période.';

  @override
  String get myDutiesNow => 'De service maintenant';

  @override
  String get myDutiesNext => 'Prochain service';

  @override
  String get myDutiesToday => 'Aujourd\'hui';

  @override
  String get myDutiesFree => 'Aucun service à venir';

  @override
  String myDutiesUntil(String time) {
    return 'Jusqu\'à $time';
  }

  @override
  String myDutiesStartsIn(String when) {
    return 'Commence dans $when';
  }

  @override
  String get myDutiesTodayHeading => 'Aujourd\'hui';

  @override
  String get myDutiesTomorrow => 'Demain';

  @override
  String get myDutiesAlone => 'Personne d\'autre n\'est sur ce créneau.';

  @override
  String get myDutiesWith => 'Avec vous';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '1 jour',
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
  String get notificationsMarkAll => 'Tout marquer comme lu';

  @override
  String get notificationsEmpty => 'Aucune notification.';

  @override
  String notifAssigned(String group, int count, String what, String when) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count services',
      one: '1 service',
    );
    return '$group : vous avez $_temp0. Premier : $what ($when).';
  }

  @override
  String notifReminderEvening(String what, String group) {
    return 'Demain : $what dans $group.';
  }

  @override
  String notifReminderHour(String what, String group) {
    return 'Début dans environ une heure : $what dans $group.';
  }

  @override
  String get notifNeedsReplacement =>
      'Une personne d\'un planning n\'est plus disponible et doit être remplacée.';

  @override
  String get remindersTitle => 'Rappels de service';

  @override
  String get remindersEvening => 'La veille au soir';

  @override
  String get remindersEveningHelp => 'A reminder the evening before each duty.';

  @override
  String get remindersEveningAt => 'Remind me at';

  @override
  String get remindersHour => 'Une heure avant';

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
  String get jointNotMine => 'You schedule only your own group.';

  @override
  String get jointShareWithCode =>
      'Share with other groups of my community (code)';

  @override
  String get jointShareWithCodeHelp =>
      'Schedulers of other groups of the same community enter the code, join, and fill open slots with their own members.';

  @override
  String jointCodeCreated(String code) {
    return 'Code $code. Share it with the other groups.';
  }

  @override
  String get jointOnlyCommunity =>
      'Only for groups that belong to a community.';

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
  String get tileMyStatus => 'Mon statut';

  @override
  String get myStatusTitle => 'Mon statut';

  @override
  String get statusNormal => 'Normal';

  @override
  String get statusSick => 'Malade';

  @override
  String get statusBreak => 'En pause';

  @override
  String statusUntil(String date) {
    return 'Jusqu\'au $date';
  }

  @override
  String get statusBackWaiting =>
      'Waiting for a leader to confirm that you are back.';

  @override
  String get statusRequestWaiting => 'Your request is waiting for a leader.';

  @override
  String get statusImSick => 'Je suis malade';

  @override
  String get statusRequestBreak => 'Demander une pause';

  @override
  String get statusImBack => 'Je suis de retour';

  @override
  String get statusHistory => 'My requests';

  @override
  String get statusNoHistory => 'No requests yet.';

  @override
  String get requestPending => 'En attente';

  @override
  String get requestApproved => 'Approuvée';

  @override
  String get requestRejected => 'Refusée';

  @override
  String get requestCancelled => 'Cancelled';

  @override
  String get requestEnded => 'Ended';

  @override
  String get requestSickHelp =>
      'Tell the leaders until when you will be sick. You will not be scheduled once they approve.';

  @override
  String get requestBreakHelp =>
      'Ask for time off. You will not be scheduled once a leader approves.';

  @override
  String get requestFrom => 'From';

  @override
  String get requestTo => 'Until';

  @override
  String get requestNoteSick => 'What is wrong (optional)';

  @override
  String get requestNoteBreak => 'Reason (optional)';

  @override
  String get requestAddPhoto => 'Add a medical note (photo)';

  @override
  String get requestPhotoAdded => 'Photo added';

  @override
  String get requestHasPhoto => 'A medical note is attached.';

  @override
  String get requestSend => 'Envoyer la demande';

  @override
  String get requestSent => 'Demande envoyée aux responsables.';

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
      other: '$count messages en attente d\'envoi',
      one: '1 message en attente d\'envoi',
    );
    return '$_temp0';
  }

  @override
  String get chatRetry => 'Réessayer maintenant';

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
  String get chatSend => 'Envoyer';

  @override
  String get chatEmpty => 'Aucun message. Dites bonjour !';

  @override
  String get chatReply => 'Reply';

  @override
  String get chatNotSent => 'Not sent. It will be tried again.';

  @override
  String get chatMessageMember => 'Message';

  @override
  String get chatJointChat => 'Coordination chat';

  @override
  String get chatAnnouncementsOpen => 'Announcements';

  @override
  String get taskNew => 'New task';

  @override
  String get taskEdit => 'Edit task';

  @override
  String get taskTitle => 'Title';

  @override
  String get taskTitleRequired => 'Enter a title for the task.';

  @override
  String get taskNormal => 'Normale';

  @override
  String get taskHigh => 'Priorité haute';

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
  String get taskModeFixedHelp =>
      'Everybody you choose gets the task every time.';

  @override
  String get taskModeRotateHelp =>
      'One person from the chosen people gets each day, fairly in turns. People who are sick or on a break are skipped.';

  @override
  String get taskModePostShiftHelp =>
      'Everybody who works the chosen post and shift that day gets the task.';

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
  String taskChecklistItem(int n) {
    return 'Item $n';
  }

  @override
  String get taskAddChecklist => 'Add an item';

  @override
  String get taskDate => 'Date';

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
  String get taskWho => 'Who does it?';

  @override
  String get taskPickPost => 'Choose a post';

  @override
  String get taskPickShift => 'Choose a shift';

  @override
  String get taskChoosePeople => 'Choose at least one person.';

  @override
  String get taskChoosePostShift => 'Choose a post and a shift.';

  @override
  String get taskNotifyCreator => 'Tell me when it is done';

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
  String get taskDone => 'Terminée';

  @override
  String get taskOverdue => 'En retard';

  @override
  String get taskNeedsReassign => 'needs somebody else';

  @override
  String get taskReopen => 'Open again';

  @override
  String get taskReassign => 'Give to somebody else';

  @override
  String get myTasksTitle => 'Mes tâches';

  @override
  String taskDueAt(String time) {
    return 'à faire pour $time';
  }

  @override
  String get taskNote => 'Note (facultatif)';

  @override
  String get taskAddPhoto => 'Add a photo';

  @override
  String get taskMarkDone => 'Marquer comme terminée';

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
  String get tileMyStats => 'My statistics';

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
      'Vous êtes hors ligne. Affichage de la dernière copie enregistrée.';

  @override
  String offlineWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actions en attente d\'envoi',
      one: '1 action en attente d\'envoi',
    );
    return '$_temp0';
  }

  @override
  String get languagePickTitle => 'Langue';

  @override
  String get languageSystem => 'Langue du téléphone';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageKinyarwanda => 'Kinyarwanda';

  @override
  String get languageFrench => 'Français';

  @override
  String get sectionGroup => 'Group';

  @override
  String get sectionMore => 'People and invitations';

  @override
  String get sectionMore2 => 'Duties, tasks and schedules';

  @override
  String get tileCreateDuty => 'Duties';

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
  String get memberNotScheduled => 'Not put on duties';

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
  String get slotAssign => 'Assign';

  @override
  String get slotChange => 'Change';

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
  String get taskSaveAndShare => 'Save and share with them';

  @override
  String get taskShared => 'Saved. The people were told they have this task.';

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
  String get taskPostInChat => 'Also post it in the group chat';

  @override
  String get taskPostInChatHelp =>
      'Everybody in the group sees the task and who has it. The people chosen are told in any case.';

  @override
  String taskGroupMessage(String title, String names) {
    return 'New task: $title. Assigned to: $names.';
  }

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
  String get drawerDutiesSection => 'Duties and scheduling';

  @override
  String get drawerPeopleSection => 'People';

  @override
  String get drawerTaskList => 'Task list';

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
  String get railShowLabels => 'Show names';

  @override
  String get railHideLabels => 'Hide names';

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
  String get memberUsername => 'User name';

  @override
  String schedulePostsOn(int on, int total) {
    return '$on of $total posts on';
  }

  @override
  String get shareDutiesTitle => 'Duties in this schedule';

  @override
  String shareDutyLine(Object dates) {
    return '$dates';
  }

  @override
  String get sharedAllDuties => 'All duties';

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
  String get communitySuperAdminHelp =>
      'You make the groups and choose their admins, give them duties and tasks, and send announcements.';

  @override
  String get communityQuickStart => 'Start here';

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
  String get statusNotSaved => 'Not saved yet';

  @override
  String get taskAccept => 'Accept';

  @override
  String get taskAccepted => 'You accepted this task.';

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
  String get menuMyAvailability => 'My availability (sick or break)';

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
  String get quickSick => 'Report sick or break';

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
      other: '$count sick or break requests to decide',
      one: '1 sick or break request to decide',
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
  String get menuWeekTables => 'Tables';

  @override
  String get permManageTables => 'Can make and fill tables';

  @override
  String get requestTypesTitle => 'Kinds of request';

  @override
  String get requestTypesSettingsHelp =>
      'What members can ask for (sick, break, …) and who confirms each';

  @override
  String get requestTypeNew => 'New kind';

  @override
  String get requestTypesHelp =>
      'Members choose one of these when they ask to be away. For each kind, choose who confirms it. When nobody is chosen, the leaders who handle requests confirm it.';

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
  String get requestTypeName => 'Name';

  @override
  String get requestTypeNameHint => 'For example: Training, Family event';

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
      'Choose the days. The people who confirm this kind of request get it at once.';

  @override
  String get requestNoteOther => 'Note (optional)';

  @override
  String notifRosterShared(String roster, String days) {
    return 'You are on \"$roster\": $days';
  }

  @override
  String get weekTablesTitle => 'Tables';

  @override
  String get weekTablesWhoCanMake => 'Who can make tables';

  @override
  String get weekTablesWhoCanMakeHelp =>
      'Only you make tables, unless you give the right to a member here. Turn someone on to give it, off to take it back.';

  @override
  String get weekTablesAdminAlways => 'Admin · always can';

  @override
  String get weekTablesEmpty => 'No table yet.';

  @override
  String get weekTablesEmptyMaker =>
      'No table yet. Make one for anything you plan with people: cleaning by day of the week, the gate by date, teams or rooms…';

  @override
  String get weekTableNew => 'New table';

  @override
  String weekTableLastShared(String period) {
    return 'Last shared: $period';
  }

  @override
  String get weekTableEditTitle => 'Change the table';

  @override
  String get weekTableNameRequired => 'Write a name.';

  @override
  String get weekTableDaysRequired => 'Choose at least one day.';

  @override
  String get weekTableColumnNameRequired => 'Give every column a name.';

  @override
  String get weekTablePoolRequired => 'Choose at least one person.';

  @override
  String weekTableDeleteTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get weekTableDeleteBody =>
      'The table and all its sheets are deleted. Tables already shared stay in the chat.';

  @override
  String get weekTableName => 'Table name';

  @override
  String get weekTableNameHint => 'For example: Cleaning';

  @override
  String get weekTableDays => 'Days (one row each)';

  @override
  String get weekTableColumns => 'Columns';

  @override
  String get weekTableColumnsHelp =>
      'What each column holds (a list of your data, or members) and how many in each place.';

  @override
  String get weekTableColumnName => 'Column name';

  @override
  String get weekTableFewerPeople => 'Fewer';

  @override
  String get weekTableMorePeople => 'More';

  @override
  String weekTablePeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get weekTableAddColumn => 'Add a column';

  @override
  String get weekTableWho => 'Who can be placed';

  @override
  String get weekTableEveryone => 'Every member';

  @override
  String get weekTableChosenPeople => 'Only the people I choose';

  @override
  String weekTableChooseUpTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Choose up to $count people',
      one: 'Choose 1 person',
    );
    return '$_temp0';
  }

  @override
  String get weekTableDone => 'Done';

  @override
  String get weekTableFillHelp =>
      'Tap a place to fill it, fill it automatically (fair, at random), copy a past sheet, or move and swap.';

  @override
  String get weekTableSavedShare => 'Saved. Share it?';

  @override
  String get weekTableShareBoth => 'The group and each person';

  @override
  String get weekTableShareGroup => 'The group chat only';

  @override
  String get weekTableSharePeople => 'Each person only';

  @override
  String get weekTableShareLater => 'Not now';

  @override
  String get weekTableSaved => 'Saved.';

  @override
  String get weekTableSavedAndShared => 'Saved and shared.';

  @override
  String get weekTablePrevWeek => 'Previous week';

  @override
  String get weekTableNextWeek => 'Next week';

  @override
  String weekTableWeekOf(String date) {
    return 'Week of $date';
  }

  @override
  String get weekTableStatusShared => 'Shared';

  @override
  String get weekTableStatusSaved => 'Saved, not shared';

  @override
  String get weekTableStatusNew => 'Not filled yet';

  @override
  String get weekTableAuto => 'Fill automatically';

  @override
  String get weekTableClear => 'Clear';

  @override
  String get weekTableNotShared => 'This sheet has not been shared yet.';

  @override
  String weekTableNobody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nobody yet ($count places)',
      one: 'Nobody yet (1 place)',
    );
    return '$_temp0';
  }

  @override
  String get weekTableSaveAndShare => 'Save and share';

  @override
  String weekTableAlreadyIn(String column) {
    return 'Already in $column';
  }

  @override
  String weekTablePeriod(String from, String to) {
    return '$from – $to';
  }

  @override
  String get weekTableRowsKind => 'What are the rows?';

  @override
  String get weekTableRowsWeekdays => 'Days of the week';

  @override
  String get weekTableRowsWeekdaysHelp =>
      'One row per day you choose. Each sheet is one week.';

  @override
  String get weekTableRowsDates => 'Calendar days';

  @override
  String get weekTableRowsDatesHelp =>
      'You choose the dates of each sheet: one row per day.';

  @override
  String get weekTableRowsCustom => 'My own rows';

  @override
  String get weekTableRowsCustomHelp =>
      'Rows you name, like teams, rooms or places. You choose the dates each sheet covers.';

  @override
  String get weekTableDatesDays => 'Days of the week to include';

  @override
  String get weekTableRowNames => 'Rows';

  @override
  String get weekTableRowName => 'Row name';

  @override
  String get weekTableAddRow => 'Add a row';

  @override
  String get weekTableRowsRequired => 'Give every row a different name.';

  @override
  String get weekTableChangeDates => 'Change the dates';

  @override
  String get weekTableDatesMax => 'Choose at most 62 days.';

  @override
  String get weekTablePrevPeriod => 'Previous sheet';

  @override
  String get weekTableNextPeriod => 'Next sheet';

  @override
  String get weekTableCopy => 'Copy a past sheet';

  @override
  String get weekTableCopyTitle => 'Copy which sheet?';

  @override
  String get weekTableNoPastSheets => 'No saved sheet yet.';

  @override
  String get weekTableCopied => 'Copied. Check it, then save.';

  @override
  String get weekTableSwap => 'Move or swap';

  @override
  String get weekTableSwapStop => 'Done';

  @override
  String get weekTableSwapHelp =>
      'Tap a filled cell, then another cell: they swap, or it moves where there is room.';

  @override
  String get weekTableHistory => 'Saved sheets';

  @override
  String weekTableSheetFilled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places filled',
      one: '1 place filled',
      zero: 'empty',
    );
    return '$_temp0';
  }

  @override
  String get weekTableMoveHere => 'Move here';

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
  String get tablesData => 'Data';

  @override
  String get tablesMakeData => 'Create data';

  @override
  String get tablesSteps =>
      'Two steps:\n1. Make a table, like in a word processor: rows, columns, merged cells, titles and dates.\n2. Tap a cell and check what goes in it. Type a new value and tap Add: it joins the data of the table and is ready for every cell. Fill by hand or automatically, then share.';

  @override
  String get dataHelp =>
      'Lists of values you fill tables with, like meals, rooms or tasks. Make a list once and use it in any table.';

  @override
  String get dataEmpty =>
      'No data yet. Tap \"New data\" to make your first list.';

  @override
  String get dataNew => 'New data';

  @override
  String get dataName => 'Name of the data';

  @override
  String get dataNameHint => 'For example: Meals, Rooms, Tasks';

  @override
  String get dataValues => 'Values';

  @override
  String get dataValuesHint =>
      'One value per line, for example:\nRice\nBeans\nChapati';

  @override
  String dataValuesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values',
      one: '1 value',
      zero: 'No value yet',
    );
    return '$_temp0';
  }

  @override
  String get dataNameRequired => 'Write a name.';

  @override
  String get dataValuesRequired => 'Write at least one value.';

  @override
  String get dataValuesTwice => 'A value is written twice.';

  @override
  String dataUsedBy(String tables) {
    return 'Used by: $tables';
  }

  @override
  String get dataNotUsed => 'Not used by a table yet';

  @override
  String dataDeleteTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get dataDeleteBody => 'Tables already filled keep what they show.';

  @override
  String get weekTableLines => 'Lines in each row';

  @override
  String get weekTableLinesHelp =>
      'Split each row into lines in the other columns, for example Morning and Evening.';

  @override
  String weekTableLinesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '1 line',
    );
    return '$_temp0';
  }

  @override
  String get weekTableFewerLines => 'Fewer lines';

  @override
  String get weekTableMoreLines => 'More lines';

  @override
  String get weekTableLineNames =>
      'Names of the lines (optional: name all, or none)';

  @override
  String weekTableLineName(int number) {
    return 'Line $number';
  }

  @override
  String get weekTableLineHintFirst => 'For example: Morning';

  @override
  String get weekTableLineHintNext => 'For example: Evening';

  @override
  String get weekTableLineNamesRequired => 'Name every line, or none.';

  @override
  String get weekTableHolds => 'Holds';

  @override
  String weekTableHoldsList(String name, int count) {
    return '$name ($count values)';
  }

  @override
  String get weekTableHoldsPeople => 'Members of the group';

  @override
  String get weekTableChooseData => 'Choose the data';

  @override
  String get weekTableDataRequired => 'Choose what every column holds.';

  @override
  String get weekTableHowMany => 'How many in each place';

  @override
  String get weekTableNoData =>
      'First create the data this table is filled with (meals, rooms, tasks…).';

  @override
  String get weekTableEditData => 'Create or change data';

  @override
  String weekTableChooseValues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Choose up to $count',
      one: 'Choose 1',
    );
    return '$_temp0';
  }

  @override
  String get weekTableNotFilled => 'Not filled yet';

  @override
  String get tableAddHere => 'Add it here too';

  @override
  String get tableAlign => 'Align';

  @override
  String get tableApply => 'Apply';

  @override
  String get tableBold => 'Bold';

  @override
  String get tableCellText => 'What the cell says';

  @override
  String get tableClearCell => 'Clear';

  @override
  String get tableColLeft => 'Column left';

  @override
  String get tableColRight => 'Column right';

  @override
  String tableColumnNumber(int number) {
    return 'column $number';
  }

  @override
  String tableDayOfSheet(int number) {
    return 'Day $number of the sheet';
  }

  @override
  String get tableDayTitle => 'Day';

  @override
  String get tableDeleteCols => 'Delete columns';

  @override
  String get tableDeleteRows => 'Delete rows';

  @override
  String get tableEditCell => 'Edit the cell';

  @override
  String tableEditCells(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Edit $count cells',
      one: 'Edit the cell',
    );
    return '$_temp0';
  }

  @override
  String tableEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sheets of $count days',
      one: 'Sheets of 1 day',
    );
    return '$_temp0';
  }

  @override
  String get tableFillDataRequired =>
      'Choose the data of every place to fill (Cell → Edit).';

  @override
  String get tableFollowingDays => 'Following days, one per cell';

  @override
  String get tableHeaderCols => 'Title columns';

  @override
  String get tableHeaderMerge =>
      'Merged cells cannot cross the title rows or columns.';

  @override
  String get tableHeaderRows => 'Title rows';

  @override
  String get tableHeaders => 'Titles';

  @override
  String get tableHeadersHelp =>
      'Title rows and columns stay in view while the rest scrolls.';

  @override
  String get tableHelp =>
      'Tap a cell to choose it, tap it again to edit it. Use the tools below like in a word processor.';

  @override
  String get tableLastCol => 'A table keeps at least one column.';

  @override
  String get tableLastRow => 'A table keeps at least one row.';

  @override
  String tableMaxCols(int count) {
    return 'A table has at most $count columns.';
  }

  @override
  String tableMaxRows(int count) {
    return 'A table has at most $count rows.';
  }

  @override
  String get tableMerge => 'Merge';

  @override
  String get tableMoveFirst => 'Tap a filled place first.';

  @override
  String get tableMoveSameKind =>
      'It can only go to a place that holds the same kind of thing.';

  @override
  String get tableMoveWhere => 'Put it where?';

  @override
  String get tableMoveWhich => 'Move which one?';

  @override
  String get tableNarrower => 'Narrower';

  @override
  String get tablePeriod => 'Sheet days';

  @override
  String get tablePeriodDays => 'Days in a sheet';

  @override
  String get tablePeriodHelp =>
      'Each filled copy of the table (a sheet) covers these days. Date cells show its days.';

  @override
  String get tablePeriodMonday => 'A sheet starts on a Monday';

  @override
  String get tableRowAbove => 'Row above';

  @override
  String get tableRowBelow => 'Row below';

  @override
  String get tableSelectMore => 'Select more';

  @override
  String get tableSelectMoreHelp =>
      'Tap another cell: the block between is chosen (to merge, style or edit them together).';

  @override
  String get tableShade => 'Shading';

  @override
  String tableSize(int rows, int cols) {
    return '$rows × $cols';
  }

  @override
  String get tableSplit => 'Split';

  @override
  String get tableStarterBlank => 'Blank table';

  @override
  String get tableStarterBlankHelp => 'Rows and columns to shape freely.';

  @override
  String get tableStarterCalendarHelp =>
      'One row for each day of a sheet, with its date.';

  @override
  String get tableStarterColumns => 'Columns';

  @override
  String get tableStarterNamedHelp =>
      'Rows you name yourself: teams, rooms, places…';

  @override
  String get tableStarterRows => 'Rows';

  @override
  String get tableStarterWeekHelp =>
      'The days you choose as rows, each split into lines if you want (morning, evening).';

  @override
  String get tableStartersHelp =>
      'Start from one of these; afterwards change anything: add or delete rows and columns, merge cells, write titles.';

  @override
  String tableSwapWith(String name) {
    return 'Swap with $name';
  }

  @override
  String get tableTabCell => 'Cell';

  @override
  String get tableTabLayout => 'Layout';

  @override
  String get tableTabSheet => 'Sheet';

  @override
  String get tableTabStyle => 'Style';

  @override
  String get tableTapToFill => 'Tap to fill';

  @override
  String get tableTypeDate => 'Date';

  @override
  String get tableTypeDateHelp => 'Shows the date of a day of each sheet.';

  @override
  String get tableTypeFill => 'To fill';

  @override
  String get tableTypeFillHelp =>
      'A place filled on each sheet: from your data, with members, or typed.';

  @override
  String get tableTypeHere => 'Write in this place';

  @override
  String get tableTypeText => 'Text';

  @override
  String get tableTypeTextHelp =>
      'A title or label that stays the same on every sheet.';

  @override
  String get tableTyped => 'Typed by hand';

  @override
  String get tableUndo => 'Undo';

  @override
  String get tableWeekly => 'Weekly';

  @override
  String get tableWider => 'Wider';

  @override
  String get tableUseStarter => 'Use this';

  @override
  String tableCellAt(int row, int col) {
    return 'Row $row, column $col';
  }

  @override
  String get tableClosePanel => 'Close';

  @override
  String get tableColumnHolds => 'Column holds…';

  @override
  String get tableLeave => 'Leave';

  @override
  String get tableManySelected =>
      'Several cells are chosen: merge or style them with Layout and Style, or tap one cell to fill it.';

  @override
  String get tableMembers => 'Members';

  @override
  String get tableNextCell => 'Next cell';

  @override
  String get tableNoMembers => 'No member to choose.';

  @override
  String get tableNoValues => 'This data has no values yet.';

  @override
  String get tablePickAuto => 'Filled automatically with';

  @override
  String get tableRename => 'Rename';

  @override
  String get tableSaveFirst =>
      'Save the table first, then fill it automatically.';

  @override
  String get tableShowDate => 'Show a date of the sheet';

  @override
  String get tableTabFill => 'Fill';

  @override
  String get tableTabTable => 'Table';

  @override
  String get tableTapHelp =>
      'Tap a cell: check what goes in it, or write a title. Use the tabs below to change the table like in a word processor.';

  @override
  String get tableTitleText => 'Title';

  @override
  String get tableUnsavedBody =>
      'What you changed since the last save will be lost.';

  @override
  String get tableUnsavedTitle => 'Leave without saving?';

  @override
  String get tableWrite => 'Write';

  @override
  String get tableWriteHere => 'Write in this cell';

  @override
  String tableCellFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This cell holds at most $count values.',
      one: 'This cell holds 1 value.',
    );
    return '$_temp0';
  }

  @override
  String get tableData => 'Data';

  @override
  String get tableDataTitle => 'Data of this table';

  @override
  String get tableDataHelp =>
      'What the cells of this table are filled with, one per line: meals, rooms, names, tasks.';

  @override
  String get tableDataEmpty =>
      'No data yet. Type a value below and tap Add: it goes in this cell and stays in the data of the table.';

  @override
  String get tableDataAdd => 'Add';

  @override
  String get tableDataAddHint => 'New value, for example Rice';

  @override
  String tableDataTooMany(int count) {
    return 'A table holds up to $count values.';
  }

  @override
  String tableDataTooLong(int count) {
    return 'A value has at most $count characters.';
  }

  @override
  String get homeGoodMorning => 'Good morning';

  @override
  String get homeGoodAfternoon => 'Good afternoon';

  @override
  String get homeGoodEvening => 'Good evening';
}
