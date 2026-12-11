// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kinyarwanda (`rw`).
class AppLocalizationsRw extends AppLocalizations {
  AppLocalizationsRw([String locale = 'rw']) : super(locale);

  @override
  String get appName => 'DutyLink';

  @override
  String get cancel => 'Hagarika';

  @override
  String get tabChats => 'Ibiganiro';

  @override
  String get tabCommunities => 'Imiryango';

  @override
  String get tabSettings => 'Igenamiterere';

  @override
  String get apiChecking => 'Turagenzura API…';

  @override
  String get apiConnected => 'API irakora';

  @override
  String get apiUnreachable => 'API ntiboneka';

  @override
  String get apiRetry => 'Ongera ugerageze';

  @override
  String get notConfiguredTitle => 'Supabase ntiragenwa';

  @override
  String get notConfiguredBody =>
      'Koporora env.example.json uyite env.json, wuzuzemo aderesi y\'umushinga n\'urufunguzo rwa anon, hanyuma utangize ukoresheje --dart-define-from-file=env.json.';

  @override
  String get welcomeTitle => 'Murakaza neza kuri DutyLink';

  @override
  String get welcomeBody =>
      'Tegura inshingano, sangiza gahunda kandi muganire n’itsinda ryanyu, byose ahantu hamwe.';

  @override
  String get welcomeContinue => 'Tangira';

  @override
  String get phoneTitle => 'Nimero ya telefoni yawe';

  @override
  String get phoneBody => 'Turaguha kode y’imibare 6 yo kugenzura nimero yawe.';

  @override
  String get phoneNumber => 'Nimero ya telefoni';

  @override
  String get phoneContinue => 'Ohereza kode';

  @override
  String get phoneInvalid => 'Andika nimero nyayo y’igihugu wahisemo.';

  @override
  String get phoneSearchCountry => 'Shakisha igihugu';

  @override
  String get otpTitle => 'Andika kode';

  @override
  String otpSentTo(String phone) {
    return 'Twohereje kode y’imibare 6 kuri $phone';
  }

  @override
  String get otpVerify => 'Emeza';

  @override
  String otpResendIn(int seconds) {
    return 'Ongera wohereze kode nyuma y’amasegonda $seconds';
  }

  @override
  String get otpResend => 'Ongera wohereze kode';

  @override
  String get otpChangeNumber => 'Hindura nimero';

  @override
  String get otpResent => 'Kode nshya yoherejwe.';

  @override
  String get authWrongCode =>
      'Kode siyo cyangwa yararangiye. Ongera ugerageze.';

  @override
  String get authTooMany =>
      'Wasabye kode nyinshi cyane. Tegereza gato wongere ugerageze.';

  @override
  String get authNotEnabled =>
      'Kohereza kode ntibiratunganywa kuri uyu mushinga.';

  @override
  String get authNetwork =>
      'Ntibishoboye kugera kuri seriveri. Reba interineti yawe.';

  @override
  String get authInvalidLogin => 'Nimero cyangwa ijambo ry\'ibanga si byo.';

  @override
  String get authGeneric => 'Habaye ikibazo. Ongera ugerageze.';

  @override
  String get profileTitle => 'Tegura umwirondoro wawe';

  @override
  String get profileEditTitle => 'Hindura umwirondoro';

  @override
  String get profileName => 'Izina ryawe';

  @override
  String get profileAbout => 'Ibikwerekeyeho (si ngombwa)';

  @override
  String get profileAddPhoto => 'Shyiraho ifoto';

  @override
  String get profileChangePhoto => 'Hindura ifoto';

  @override
  String get profileSave => 'Komeza';

  @override
  String get profileSaveEdit => 'Bika';

  @override
  String get profileNameRequired => 'Andika izina ryawe.';

  @override
  String get profileSaved => 'Umwirondoro wabitswe';

  @override
  String get contactsTitle => 'Nimero zawe';

  @override
  String get contactsBody =>
      'DutyLink ishobora kureba nimero zawe ikakwereka abasanzwe bakoresha porogaramu. Nimero zikoreshwa gusa kuri iryo genzura kandi ntizibikwa.';

  @override
  String get contactsAllow => 'Emera kureba nimero zawe';

  @override
  String get contactsSkip => 'Ubu oya';

  @override
  String get contactsOnTitle => 'Abo uzi bari kuri DutyLink';

  @override
  String get contactsEmpty => 'Nta n\'umwe mu bo uzi uri kuri DutyLink.';

  @override
  String get contactsNoPermission =>
      'Emera kureba nimero zawe kugira ngo urebe abari kuri DutyLink.';

  @override
  String get contactsRefresh => 'Vugurura';

  @override
  String get contactsFailed =>
      'Ntibyashobotse kureba nimero zawe. Ongera ugerageze.';

  @override
  String get contactsBlock => 'Hagarika';

  @override
  String contactsBlocked(String name) {
    return '$name yahagaritswe';
  }

  @override
  String get settingsEditProfile => 'Hindura umwirondoro';

  @override
  String get settingsContacts => 'Abo uzi bari kuri DutyLink';

  @override
  String get settingsBlocked => 'Abo wahagaritse';

  @override
  String get settingsLanguage => 'Ururimi';

  @override
  String get settingsLanguageValue => 'Ikinyarwanda';

  @override
  String get settingsPush => 'Imenyesha';

  @override
  String get settingsPushDev => 'Uburyo bw\'igerageza (Firebase ntiragenwa)';

  @override
  String get settingsSignOut => 'Sohoka';

  @override
  String get settingsDelete => 'Siba konti';

  @override
  String get settingsDeleteTitle => 'Gusiba konti yawe?';

  @override
  String get settingsDeleteBody =>
      'Izina ryawe, ifoto na nimero bisibwa. Inshingano wakoze zigumaho mu matsinda yawe nk\'\"Uwahoze ari umunyamuryango\". Ntibisubirwaho.';

  @override
  String get settingsDeleteConfirm => 'Siba';

  @override
  String get settingsDeleteFailed =>
      'Ntibyashobotse gusiba konti. Ongera ugerageze.';

  @override
  String get blockedTitle => 'Abo wahagaritse';

  @override
  String get blockedEmpty => 'Nta muntu wahagaritse.';

  @override
  String get unblock => 'Kurekura';

  @override
  String get splashRetry => 'Ongera ugerageze';

  @override
  String get splashFailed => 'Ntibyashobotse gufungura konti yawe.';

  @override
  String get devSignInTitle =>
      'Kwinjira kw\'abakora porogaramu (igerageza gusa)';

  @override
  String get devEmail => 'Imeyili';

  @override
  String get devPassword => 'Ijambo ry\'ibanga';

  @override
  String get devSignIn => 'Injira';

  @override
  String get errorForbidden => 'Nta burenganzira ufite bwo kubikora.';

  @override
  String get errorGeneric => 'Habaye ikibazo. Ongera ugerageze.';

  @override
  String get copy => 'Koporora';

  @override
  String get groupsTitle => 'Amatsinda yawe';

  @override
  String get groupsEmpty =>
      'Nta tsinda urimo. Rema rimwe cyangwa usabe umuyobozi w’itsinda kugutumira.';

  @override
  String get groupsNew => 'Itsinda rishya';

  @override
  String get groupsJoinWithLink => 'Injira mu itsinda (QR cyangwa ihuza)';

  @override
  String get groupsInvitations => 'Ubutumire';

  @override
  String groupMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'abanyamuryango $count',
      one: 'umunyamuryango 1',
    );
    return '$_temp0';
  }

  @override
  String get createGroupTitle => 'Itsinda rishya';

  @override
  String get groupName => 'Izina ry\'itsinda';

  @override
  String get groupDescription => 'Ibisobanuro (si ngombwa)';

  @override
  String get groupTimezone => 'Isaha y\'akarere';

  @override
  String get groupCreate => 'Rema itsinda';

  @override
  String get groupNameRequired => 'Andika izina ry\'itsinda.';

  @override
  String get groupAddPhoto => 'Shyiraho ifoto y\'itsinda';

  @override
  String groupMembers(int count) {
    return 'Abanyamuryango ($count)';
  }

  @override
  String get groupAdminLabel => 'Umuyobozi';

  @override
  String get groupInviteLink => 'Ihuza ry\'ubutumire / QR';

  @override
  String get groupLeave => 'Va mu itsinda';

  @override
  String get groupLeaveTitle => 'Kuva muri iri tsinda?';

  @override
  String get groupLeaveBody =>
      'Ntuzongera kubona gahunda zaryo n\'ibiganiro byaryo.';

  @override
  String get groupLeaveConfirm => 'Vamo';

  @override
  String get groupAdminMustTransfer =>
      'Ni wowe muyobozi. Banza ugire undi munyamuryango umuyobozi mbere yo kuvamo.';

  @override
  String groupTransferTitle(String name) {
    return 'Kugira $name umuyobozi?';
  }

  @override
  String get groupTransferBody =>
      'Azayobora iri tsinda. Wowe ugumamo uri umunyamuryango.';

  @override
  String get groupTransferConfirm => 'Mugire umuyobozi';

  @override
  String get groupRemoveMember => 'Kura mu itsinda';

  @override
  String groupRemoveTitle(String name) {
    return 'Gukura $name?';
  }

  @override
  String get groupRemoveBody => 'Ahita atakaza uburenganzira ku itsinda.';

  @override
  String get groupRemoveConfirm => 'Kuramo';

  @override
  String get inviteTitle => 'Tumira abo uzi';

  @override
  String get inviteNone =>
      'Nta muntu mu bo uzi bari kuri DutyLink ushobora gutumirwa ubu.';

  @override
  String inviteSend(int count) {
    return 'Tumira ($count)';
  }

  @override
  String inviteSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ubutumire $count bwoherejwe',
      one: 'Ubutumire 1 bwoherejwe',
    );
    return '$_temp0';
  }

  @override
  String get inviteNoneSent => 'Nta butumire bwoherejwe.';

  @override
  String get linkTitle => 'Ihuza ry\'ubutumire';

  @override
  String get linkBody =>
      'Ufite iri huza wese ashobora gusaba kwinjira. Wowe wemeza buri busabe.';

  @override
  String get linkCreate => 'Rema ihuza';

  @override
  String get linkNew => 'Ihuza rishya (irya kera ntirizongera gukora)';

  @override
  String get linkRevoke => 'Hagarika ihuza';

  @override
  String get linkCopy => 'Koporora ihuza';

  @override
  String get linkCopied => 'Ihuza ryakoporowe';

  @override
  String get linkNone => 'Nta huza rikora rihari.';

  @override
  String get requestsTitle => 'Abasaba kwinjira';

  @override
  String get requestsEmpty => 'Nta busabe butegereje.';

  @override
  String get approve => 'Emeza';

  @override
  String get reject => 'Anga';

  @override
  String get invitationsTitle => 'Ubutumire';

  @override
  String get invitationsEmpty => 'Nta butumire butegereje ufite.';

  @override
  String invitationFrom(String name) {
    return '$name yagutumiye';
  }

  @override
  String invitationExpires(String date) {
    return 'Burarangira $date';
  }

  @override
  String get accept => 'Emera';

  @override
  String get decline => 'Bireke';

  @override
  String get joinTitle => 'Injira mu itsinda';

  @override
  String get joinBody =>
      'Saba umuyobozi w\'itsinda QR cyangwa ihuza ry\'ubutumire. Kwinjira ni ubusabe: winjira iyo umuyobozi abwemeye.';

  @override
  String get joinField => 'Ihuza ry\'ubutumire';

  @override
  String get joinSend => 'Ohereza ubusabe bwanjye';

  @override
  String get joinInvalid => 'Iri huza ntiryemewe.';

  @override
  String get permManageMembers =>
      'Ashobora kongera, gukura no gushyira abanyamuryango ku ntera';

  @override
  String get permManageRoles =>
      'Ashobora gushyiraho no gutanga inshingano z\'abayobozi';

  @override
  String get permManageDuties =>
      'Ashobora gushyiraho inshingano, imyanya n\'ibihe by\'akazi';

  @override
  String get permSchedule => 'Ashobora gutegura no gusangiza gahunda';

  @override
  String get permManageTasks => 'Ashobora gushyiraho no gutanga imikoro';

  @override
  String get permHandleRequests =>
      'Ashobora kwemeza ubusabe bw\'uburwayi, ikiruhuko no guhana umwanya';

  @override
  String get permViewStats => 'Ashobora kureba imibare y\'abanyamuryango';

  @override
  String get permJointSchedule =>
      'Ashobora gutegura inshingano zihuriweho n\'andi matsinda';

  @override
  String get permManageGroupSettings =>
      'Ashobora guhindura igenamiterere ry\'itsinda';

  @override
  String get rolesTitle => 'Abayobozi n\'inshingano zabo';

  @override
  String get rolesEmpty =>
      'Nta nshingano z\'ubuyobozi zirashyirwaho. Shyiraho imwe, urugero Umuyobozi 1 utegura gahunda.';

  @override
  String get roleNew => 'Inshingano nshya';

  @override
  String get roleEdit => 'Hindura inshingano';

  @override
  String get roleName => 'Izina ry\'inshingano (urugero Umuyobozi 1)';

  @override
  String get roleNameRequired => 'Andika izina ry\'inshingano.';

  @override
  String get roleRank => 'Urwego (1 ni rwo rukuru)';

  @override
  String get roleRankInvalid =>
      'Urwego rugomba kuba umubare kuva kuri 1 kugeza kuri 99.';

  @override
  String get roleResponsibilities => 'Ibyo ashinzwe';

  @override
  String get roleSave => 'Bika inshingano';

  @override
  String get roleDelete => 'Siba inshingano';

  @override
  String roleDeleteTitle(String name) {
    return 'Gusiba $name?';
  }

  @override
  String get roleDeleteBody =>
      'Abafite izi nshingano basubira kuba abanyamuryango basanzwe bagahita batakaza ibyo bari bashinzwe.';

  @override
  String roleMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Abantu $count',
      one: 'Umuntu 1',
      zero: 'Nta muntu',
    );
    return '$_temp0';
  }

  @override
  String roleRankLabel(int rank) {
    return 'Urwego $rank';
  }

  @override
  String roleResponsibilityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ashinzwe $count',
      one: 'Ashinzwe 1',
      zero: 'Nta cyo ashinzwe',
    );
    return '$_temp0';
  }

  @override
  String get memberSetRole => 'Inshingano n\'urwego';

  @override
  String get memberRole => 'Inshingano y\'ubuyobozi';

  @override
  String get memberNoRole => 'Nta nshingano (umunyamuryango usanzwe)';

  @override
  String get memberRankTitle => 'Ipeti cyangwa umwanya (urugero Serija)';

  @override
  String get memberTags =>
      'Ubushobozi, butandukanyijwe n\'akitso (urugero Ufite intwaro, Umushoferi)';

  @override
  String get memberSave => 'Bika';

  @override
  String get memberSaved => 'Byabitswe';

  @override
  String get settingsGroupTitle => 'Igenamiterere ry\'itsinda';

  @override
  String get settingsGroupMenu => 'Igenamiterere ry\'itsinda';

  @override
  String get settingsAdminsOnlyChat =>
      'Umuyobozi n\'abayobozi bonyine ni bo bohereza ubutumwa';

  @override
  String get settingsSave => 'Bika igenamiterere';

  @override
  String get settingsSaved => 'Igenamiterere ryabitswe';

  @override
  String get soonBadge => 'Vuba';

  @override
  String get comingSoonTitle => 'Biraza vuba';

  @override
  String get comingSoonBody => 'Iki gice cya DutyLink kizakorwa nyuma.';

  @override
  String get tileDuties => 'Inshingano';

  @override
  String get tileSchedules => 'Gahunda';

  @override
  String get tileTasks => 'Imikoro';

  @override
  String get tileRequests => 'Ubusabe';

  @override
  String get tileStats => 'Imibare';

  @override
  String get tileDirectory => 'Urutonde rw\'abantu';

  @override
  String get tileAddGroup => 'Ongeraho itsinda';

  @override
  String get tileLinkGroup => 'Huza itsinda risanzwe';

  @override
  String get tileCoAdmins => 'Abayobozi b\'umuryango';

  @override
  String get tileCommunitySettings => 'Igenamiterere ry\'umuryango';

  @override
  String get tileArchive => 'Bika umuryango mu bubiko';

  @override
  String get communitiesEmpty =>
      'Ntabwo uri mu muryango n\'umwe. Shyiraho umwe w\'ikigo cyawe.';

  @override
  String get communityNew => 'Umuryango mushya';

  @override
  String get communityName => 'Izina ry\'umuryango';

  @override
  String get communityDescription => 'Ibisobanuro (si ngombwa)';

  @override
  String get communityNameRequired => 'Andika izina ry\'umuryango.';

  @override
  String get communityCreate => 'Rema umuryango';

  @override
  String get communityAdminLabel => 'Umuyobozi w\'umuryango';

  @override
  String get communityArchivedLabel => 'Uri mu bubiko';

  @override
  String communityGroupsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Amatsinda $count',
      one: 'Itsinda 1',
    );
    return '$_temp0';
  }

  @override
  String communityPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Abantu $count',
      one: 'Umuntu 1',
    );
    return '$_temp0';
  }

  @override
  String get communitySettingsTitle => 'Igenamiterere ry\'umuryango';

  @override
  String get communitySaved => 'Byabitswe';

  @override
  String communityArchiveTitle(String name) {
    return 'Gushyira $name mu bubiko?';
  }

  @override
  String get communityArchiveBody => 'Uzajya usomwa gusa. Ntibisubirwaho hano.';

  @override
  String get communityArchiveConfirm => 'Shyira mu bubiko';

  @override
  String get communityGroupsTitle => 'Amatsinda';

  @override
  String get notAMember => 'Si umunyamuryango';

  @override
  String groupAdminName(String name) {
    return 'Umuyobozi: $name';
  }

  @override
  String get changeAdmin => 'Hindura umuyobozi';

  @override
  String get removeFromCommunity => 'Kura mu muryango';

  @override
  String removeFromCommunityTitle(String name) {
    return 'Gukura $name mu muryango?';
  }

  @override
  String get removeFromCommunityBody =>
      'Itsinda rigumana abanyamuryango baryo rikaba ryigenga.';

  @override
  String get adminChangeRequested =>
      'Ubusabe bwoherejwe. Umuyobozi mushya agomba kwemera.';

  @override
  String get directoryTitle => 'Urutonde rw\'abantu';

  @override
  String get directorySearch => 'Shakisha abantu';

  @override
  String get directoryEmpty => 'Nta muntu wabonetse.';

  @override
  String get addGroupTitle => 'Ongeraho itsinda';

  @override
  String get addGroupAdmin => 'Umuyobozi w\'itsinda';

  @override
  String get addGroupAdminSelf => 'Jyewe (nzayobora itsinda)';

  @override
  String get addGroupAdminNote =>
      'Uwo uhitamo arasabwa kwemera. Kugeza icyo gihe ni wowe uyobora itsinda.';

  @override
  String get pickPersonTitle => 'Hitamo umuntu';

  @override
  String get linksTitle => 'Huza itsinda risanzwe';

  @override
  String get linkCodeTitle => 'Kode y\'umuryango';

  @override
  String get linkCodeBody =>
      'Ha iyi kode umuyobozi w\'itsinda. Ayandika mu itsinda rye kugira ngo asabe kwinjira.';

  @override
  String get linkInviteTitle => 'Tumira itsinda';

  @override
  String get linkInviteBody =>
      'Andika kode y\'ubutumire y\'itsinda (iri ku rupapuro rw\'\"Ihuza ry\'ubutumire\" rw\'itsinda).';

  @override
  String get linkInviteField => 'Kode y\'ubutumire y\'itsinda';

  @override
  String get linkInviteSend => 'Ohereza ubutumire';

  @override
  String get linkInviteSent =>
      'Ubutumire bwoherejwe. Umuyobozi w\'itsinda agomba kwemera.';

  @override
  String get linkRequestsTitle => 'Ubusabe bw\'amatsinda';

  @override
  String get linkRequestsEmpty => 'Nta busabe butegereje.';

  @override
  String linkRequestFrom(String name) {
    return '$name irashaka kwinjira';
  }

  @override
  String linkInvitedGroup(String name) {
    return '$name (ryatumiwe)';
  }

  @override
  String get coAdminsTitle => 'Abayobozi b\'umuryango';

  @override
  String get coAdminCreator => 'Uwawushinze';

  @override
  String get coAdminAdd => 'Ongeraho umuyobozi';

  @override
  String get coAdminRemove => 'Kura umuyobozi';

  @override
  String partOfCommunity(String name) {
    return 'Riri muri $name';
  }

  @override
  String get leaveCommunity => 'Va mu muryango';

  @override
  String leaveCommunityTitle(String name) {
    return 'Kuva muri $name?';
  }

  @override
  String get leaveCommunityBody =>
      'Itsinda ryawe riba ryigenga. Nta kintu gisibwa.';

  @override
  String get joinCommunity => 'Injira mu muryango';

  @override
  String get joinCommunityBody =>
      'Andika kode umuyobozi w\'umuryango yaguhaye. Umuyobozi azasuzuma ubusabe bwawe.';

  @override
  String get joinCommunityField => 'Kode y\'umuryango';

  @override
  String get joinCommunitySend => 'Ohereza ubusabe';

  @override
  String get joinCommunitySent =>
      'Ubusabe bwoherejwe. Umuyobozi w\'umuryango azabusuzuma.';

  @override
  String get invitationsAdminRequests => 'Ubusabe bwo kuyobora amatsinda';

  @override
  String get invitationsCommunityInvites => 'Ubutumire bw\'imiryango';

  @override
  String assignmentTitle(String group) {
    return 'Umuyobozi wa $group';
  }

  @override
  String assignmentBody(String name, String community) {
    return '$name yagusabye kuyobora iri tsinda muri $community.';
  }

  @override
  String communityInviteBody(String community) {
    return '$community yatumiye itsinda ryawe kwinjira.';
  }

  @override
  String get errorNotFound => 'Ntibyabonetse.';

  @override
  String get save => 'Bika';

  @override
  String get delete => 'Siba';

  @override
  String get dutyNew => 'Inshingano nshya';

  @override
  String get dutyEdit => 'Hindura inshingano';

  @override
  String get dutyDelete => 'Siba inshingano';

  @override
  String get dutyName => 'Izina ry\'inshingano';

  @override
  String get dutyNameRequired => 'Andika izina ry\'inshingano.';

  @override
  String get dutyDescription => 'Ibisobanuro (si ngombwa)';

  @override
  String get dutyColor => 'Ibara';

  @override
  String get dutyDisabled => 'Yahagaritswe by\'agateganyo';

  @override
  String get dutyJoint => 'Ihuriweho';

  @override
  String dutyPostCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imyanya $count',
      one: 'Umwanya 1',
      zero: 'Nta mwanya',
    );
    return '$_temp0';
  }

  @override
  String get dutiesEmpty => 'Nta nshingano zirashyirwaho.';

  @override
  String get dutiesEmptyAdmin =>
      'Nta nshingano zirashyirwaho. Shyiraho inshingano (urugero \"Umutekano wa sitasiyo\"), hanyuma wongeremo rimwe imyanya n\'ibihe by\'akazi. Buri gahunda izabikoresha.';

  @override
  String dutyDeleteTitle(String name) {
    return 'Gusiba $name?';
  }

  @override
  String get dutyDeleteBody =>
      'Inshingano, imyanya yayo n\'ibihe by\'akazi birasibwa. Yihagarike by\'agateganyo niba ushobora kongera kuyikenera.';

  @override
  String get postNew => 'Umwanya mushya';

  @override
  String get postEdit => 'Hindura umwanya';

  @override
  String get postName => 'Izina ry\'umwanya';

  @override
  String get postNameRequired => 'Andika izina ry\'umwanya.';

  @override
  String get postsEmpty => 'Iyi nshingano nta myanya irabona.';

  @override
  String get postsEmptyAdmin =>
      'Nta myanya irashyirwaho. Ongeraho umwanya, urugero \"Irembo rikuru\", hanyuma uwuhe ibihe by\'akazi.';

  @override
  String postDeleteTitle(String name) {
    return 'Gusiba $name?';
  }

  @override
  String get postDeleteBody => 'Umwanya n\'ibihe byawo by\'akazi birasibwa.';

  @override
  String get shiftsTitle => 'Ibihe by\'akazi';

  @override
  String get shiftsNone => 'Nta gihe cy\'akazi kirashyirwaho.';

  @override
  String get shiftNew => 'Ongeraho igihe cy\'akazi';

  @override
  String get shiftEdit => 'Hindura igihe cy\'akazi';

  @override
  String get shiftName => 'Izina ry\'igihe cy\'akazi';

  @override
  String get shiftNameRequired => 'Andika izina ry\'igihe cy\'akazi.';

  @override
  String get shiftStart => 'Gitangira';

  @override
  String get shiftEnd => 'Kirangira';

  @override
  String get shiftEndsNextDay => '(kirangira bukeye)';

  @override
  String get shiftTimesEqual =>
      'Isaha yo gutangira n\'iyo kurangira zigomba gutandukana.';

  @override
  String get shiftManpower => 'Umubare w\'abantu';

  @override
  String shiftPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Abantu $count',
      one: 'Umuntu 1',
    );
    return '$_temp0';
  }

  @override
  String shiftDeleteTitle(String name) {
    return 'Gusiba $name?';
  }

  @override
  String get shiftDeleteBody => 'Iki gihe cy\'akazi gikurwa kuri uyu mwanya.';

  @override
  String get routineRepeat => 'Gusubiramo';

  @override
  String get routineDaily => 'Buri munsi';

  @override
  String get routineWeekly => 'Buri cyumweru';

  @override
  String get routineMonthly => 'Buri kwezi';

  @override
  String get routineEvery => 'Buri';

  @override
  String get routineDays => 'umunsi/iminsi';

  @override
  String get routineWeeks => 'icyumweru/ibyumweru';

  @override
  String get routineMonths => 'ukwezi/amezi';

  @override
  String get routineFewer => 'Bike';

  @override
  String get routineMore => 'Byinshi';

  @override
  String get routineMonthDays => 'Itariki y\'ukwezi';

  @override
  String get routineMonthWeekday => 'Umunsi w\'icyumweru';

  @override
  String get routineLastDay => 'umunsi wa nyuma';

  @override
  String get routineStarts => 'Bitangira ku wa';

  @override
  String get routineEnds => 'Birangira ku wa';

  @override
  String get routineNoEnd => 'Nta tariki yo kurangira';

  @override
  String get routineSkipDates => 'Simbuka izi tariki (iminsi mikuru)';

  @override
  String get routineAddSkipDate => 'Ongeraho itariki';

  @override
  String get routineNextDates => 'Amatariki akurikira:';

  @override
  String get routineNoDates => 'Nta tariki muri iki gihe.';

  @override
  String routineUnitDay(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Buri minsi $n',
      one: 'Buri munsi',
    );
    return '$_temp0';
  }

  @override
  String routineUnitWeek(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Buri byumweru $n',
      one: 'Buri cyumweru',
    );
    return '$_temp0';
  }

  @override
  String routineUnitMonth(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Buri mezi $n',
      one: 'Buri kwezi',
    );
    return '$_temp0';
  }

  @override
  String routineOnDays(String base, String days) {
    return '$base ku wa $days';
  }

  @override
  String routineOnDayOfMonth(String base, String days) {
    return '$base ku itariki ya $days';
  }

  @override
  String routineOnNth(String base, String days) {
    return '$base ku $days';
  }

  @override
  String routinePosition(String pos) {
    String _temp0 = intl.Intl.selectLogic(pos, {
      'p1': 'wa mbere',
      'p2': 'wa kabiri',
      'p3': 'wa gatatu',
      'p4': 'wa kane',
      'p5': 'wa gatanu',
      'm1': 'wa nyuma',
      'm2': 'ubanziriza uwa nyuma',
      'm3': 'wa gatatu uvuye ku iherezo',
      'm4': 'wa kane uvuye ku iherezo',
      'm5': 'wa gatanu uvuye ku iherezo',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get schedulesDrafts => 'Imishinga';

  @override
  String get schedulesShared => 'Zasangijwe';

  @override
  String get schedulesArchived => 'Mu bubiko';

  @override
  String get schedulesEmpty => 'Nta kintu kiri hano.';

  @override
  String get scheduleNew => 'Gahunda nshya';

  @override
  String get scheduleName => 'Izina rya gahunda (si ngombwa)';

  @override
  String get scheduleChooseDuties => 'Izihe nshingano?';

  @override
  String get scheduleChooseDuty => 'Hitamo nibura inshingano imwe.';

  @override
  String get scheduleNoDuties =>
      'Banza ushyireho inshingano n\'imyanya yayo n\'ibihe by\'akazi. Gahunda ikorwa uhereye kuri byo.';

  @override
  String get scheduleStartDate => 'Itariki yo gutangira';

  @override
  String get scheduleCreate => 'Rema gahunda';

  @override
  String get periodWeek => 'Icyumweru cya';

  @override
  String get periodDay => 'Umunsi';

  @override
  String scheduleEditing(String name) {
    return 'iri guhindurwa na $name';
  }

  @override
  String get scheduleDelete => 'Siba umushinga';

  @override
  String scheduleDeleteTitle(String name) {
    return 'Gusiba $name?';
  }

  @override
  String get scheduleDeleteBody =>
      'Umushinga n\'ibyashyizwemo byose birasibwa. Ntibisubirwaho.';

  @override
  String get scheduleArchive => 'Shyira mu bubiko';

  @override
  String scheduleArchiveTitle(String name) {
    return 'Gushyira $name mu bubiko?';
  }

  @override
  String get scheduleArchiveBody =>
      'Ijya mu gice cy\'\"Mu bubiko\" ntiyongera guhindurwa.';

  @override
  String get boardUndo => 'Subiza inyuma';

  @override
  String get boardRedo => 'Garura';

  @override
  String get boardSaveDraft => 'Bika umushinga';

  @override
  String boardFilled(int filled, int total) {
    return '$filled kuri $total byujujwe';
  }

  @override
  String get boardOpenSlot => 'Hirahira';

  @override
  String get boardNoSlots =>
      'Inshingano zatoranyijwe nta bihe by\'akazi zifite kuri iyi minsi.';

  @override
  String boardReadOnly(String name) {
    return 'Gusoma gusa: iri guhindurwa na $name';
  }

  @override
  String get boardSharedNote =>
      'Yasangijwe itsinda. Impinduka zikozwe nyuma zibikwa nk\'amasubiramo.';

  @override
  String get boardArchivedNote => 'Iri mu bubiko: gusoma gusa.';

  @override
  String get boardSwapHint => 'Kanda umwanya ushaka kuguranamo.';

  @override
  String get boardRemove => 'Kuramo umuntu';

  @override
  String get boardLock => 'Funga umwanya';

  @override
  String get boardUnlock => 'Fungura umwanya';

  @override
  String get boardSwapWith => 'Gurana n\'undi mwanya';

  @override
  String get pickerAvailable => 'Bahari';

  @override
  String get pickerAssignedHere => 'Basanzwe kuri uyu mwanya';

  @override
  String get pickerAssignedElsewhere => 'Bafite ahandi bashyizwe';

  @override
  String get pickerUnavailable => 'Ntibahari';

  @override
  String get pickerNotEligible => 'Ntibemerewe uyu mwanya';

  @override
  String get pickerRest => 'Ikibazo cy\'ikiruhuko';

  @override
  String get pickerMaxShifts => 'Ibihe by\'akazi byinshi cyane';

  @override
  String get pickerNobody => 'Nta munyamuryango ukora uhari.';

  @override
  String pickerDuties(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'inshingano $count',
      one: 'inshingano 1',
      zero: 'nta nshingano',
    );
    return '$_temp0';
  }

  @override
  String problemSick(String until) {
    return 'Arwaye kugeza $until';
  }

  @override
  String problemBreak(String until) {
    return 'Ari mu kiruhuko kugeza $until';
  }

  @override
  String problemLeave(String until) {
    return 'Ari mu kiruhuko kirekire kugeza $until';
  }

  @override
  String problemOverlapHere(String post, String shift, String when) {
    return 'Asanzwe kuri $post, $shift ($when)';
  }

  @override
  String problemOverlapGroup(String group, String when) {
    return 'Afite akazi muri $group ($when)';
  }

  @override
  String get problemNotEligible => 'Ntiyemerewe uyu mwanya';

  @override
  String problemRest(int hours, String when) {
    return 'Ikiruhuko kiri munsi y\'amasaha $hours hafi ya $when';
  }

  @override
  String problemMaxDay(int count, int max) {
    return 'Ibihe by\'akazi $count uwo munsi (ntarengwa $max)';
  }

  @override
  String problemMaxWeek(int count, int max) {
    return 'Ibihe by\'akazi $count icyo cyumweru (ntarengwa $max)';
  }

  @override
  String get warnTitle => 'Reba mbere yo gushyiraho';

  @override
  String get warnReasonHelp =>
      'Ushobora kubahiriza itegeko (ntushyireho) cyangwa ukaryirengagiza ugashyiraho. Impamvu si ngombwa, ibikwa mu bubiko bw\'ibikorwa.';

  @override
  String get warnReason => 'Impamvu';

  @override
  String get autoFill => 'Uzuza byikora';

  @override
  String get autoFillExplain =>
      'Yuzuza imyanya irimo ubusa mu buryo buringaniye: buri wese akora ku mwanya rimwe mbere y\'uko hagira undi uwusubiraho, kandi ikiruhuko, uburwayi, andi matsinda n\'imbibi birubahirizwa. Imyanya yashyizweho n\'intoki cyangwa ifunze ntihindurwa.';

  @override
  String get autoFillRedo => 'Ongera ukore n\'ibyuzujwe byikora mbere';

  @override
  String get autoFillRedoHelp =>
      'Imyanya yuzujwe byikora mbere irongera ikuzuzwa. Iyashyizweho n\'intoki n\'ifunze iguma.';

  @override
  String get autoFillDays => 'Iyi minsi gusa (nta na umwe = yose)';

  @override
  String get autoFillRun => 'Uzuza ubu';

  @override
  String get autoFillDone => 'Kuzuza byikora byarangiye';

  @override
  String autoFillFilled(int filled, int total) {
    return 'Hujujwe imyanya $filled kuri $total.';
  }

  @override
  String autoFillKept(int count) {
    return 'Imyanya $count yashyizweho n\'intoki cyangwa ifunze yagumishijweho.';
  }

  @override
  String autoFillUnfilled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imyanya $count ntiyashoboye kuzuzwa:',
      one: 'Umwanya 1 ntiwashoboye kuzuzwa:',
    );
    return '$_temp0';
  }

  @override
  String get autoFillUndoHint =>
      'Gukanda rimwe kuri \"Subiza inyuma\" bisubiza ibyuzujwe byose.';

  @override
  String get reasonNoEligible => 'nta wemerewe uyu mwanya';

  @override
  String get reasonAllUnavailable => 'abemerewe bose ntibahari';

  @override
  String get reasonAllBusy => 'bose bafite akazi cyangwa bakeneye ikiruhuko';

  @override
  String get reasonLimits =>
      'bose bageze ku mubare ntarengwa w\'ibihe by\'akazi';

  @override
  String get shareSchedule => 'Sangiza itsinda';

  @override
  String get shareTitle => 'Gusangiza iyi gahunda?';

  @override
  String get shareBody =>
      'Buri munyamuryango w\'itsinda azashobora kuyibona, kandi buri wese uyirimo azamenyeshwa.';

  @override
  String get shareAllGood => 'Nta kibazo cyabonetse.';

  @override
  String shareUnfilled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imyanya $count iracyari ubusa.',
      one: 'Umwanya 1 uracyari ubusa.',
    );
    return '$_temp0';
  }

  @override
  String shareOverAssigned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Abantu $count bashyizwe kabiri icyarimwe.',
      one: 'Umuntu 1 ashyizwe kabiri icyarimwe.',
    );
    return '$_temp0';
  }

  @override
  String shareWithWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ishyirwaho $count rifite imiburo (ikiruhuko, uburwayi cyangwa uburenganzira).',
      one:
          'Ishyirwaho 1 rifite umuburo (ikiruhuko, uburwayi cyangwa uburenganzira).',
    );
    return '$_temp0';
  }

  @override
  String shareNeedsReplacement(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Abantu $count bakeneye gusimburwa.',
      one: 'Umuntu 1 akeneye gusimburwa.',
    );
    return '$_temp0';
  }

  @override
  String get shareConfirm => 'Sangiza ubu';

  @override
  String get shareDone => 'Yasangijwe itsinda. Abayirimo bose bamenyeshejwe.';

  @override
  String get viewByDay => 'Ku munsi';

  @override
  String get viewByPost => 'Ku mwanya';

  @override
  String get viewByMember => 'Ku muntu';

  @override
  String get viewNobody => 'Nta muntu urashyirwaho.';

  @override
  String get myDutiesList => 'Ikurikirana';

  @override
  String get myDutiesCalendar => 'Kalendari';

  @override
  String get myDutiesNone => 'Nta nshingano muri iki gihe.';

  @override
  String get myDutiesNow => 'Uri ku nshingano ubu';

  @override
  String get myDutiesNext => 'Inshingano ikurikira';

  @override
  String get myDutiesToday => 'Uyu munsi';

  @override
  String get myDutiesFree => 'Nta nshingano ziri imbere';

  @override
  String myDutiesUntil(String time) {
    return 'Kugeza saa $time';
  }

  @override
  String myDutiesStartsIn(String when) {
    return 'Itangira nyuma ya $when';
  }

  @override
  String get myDutiesTodayHeading => 'Uyu munsi';

  @override
  String get myDutiesTomorrow => 'Ejo';

  @override
  String get myDutiesAlone => 'Nta wundi uri kuri iyi nshingano.';

  @override
  String get myDutiesWith => 'Muri kumwe';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'iminsi $count',
      one: 'umunsi 1',
    );
    return '$_temp0';
  }

  @override
  String countdownHours(int hours, int minutes) {
    return 'amasaha $hours n’iminota $minutes';
  }

  @override
  String countdownMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'iminota $count',
      one: 'umunota 1',
    );
    return '$_temp0';
  }

  @override
  String get notificationsTitle => 'Ibimenyeshwa';

  @override
  String get notificationsMarkAll => 'Ibimenyeshwa byose bisomwe';

  @override
  String get notificationsEmpty => 'Nta bimenyeshwa bihari.';

  @override
  String notifAssigned(String group, int count, String what, String when) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'inshingano $count',
      one: 'inshingano 1',
    );
    return '$group: ufite $_temp0. Iya mbere: $what ($when).';
  }

  @override
  String notifReminderEvening(String what, String group) {
    return 'Ejo: $what muri $group.';
  }

  @override
  String notifReminderHour(String what, String group) {
    return 'Itangira nyuma y’isaha nk’imwe: $what muri $group.';
  }

  @override
  String get notifNeedsReplacement =>
      'Umuntu uri kuri gahunda ntakiboneka, akeneye umusimbura.';

  @override
  String get remindersTitle => 'Ibyibutsa by’inshingano';

  @override
  String get remindersEvening => 'Nimugoroba ejo hashize';

  @override
  String get remindersEveningHelp =>
      'Ukwibutsa nimugoroba mbere ya buri nshingano.';

  @override
  String get remindersEveningAt => 'Unyibutse saa';

  @override
  String get remindersHour => 'Isaha imwe mbere';

  @override
  String get remindersHourHelp =>
      'Ukwibutsa isaha imwe mbere y\'uko buri nshingano itangira.';

  @override
  String get remindersNote =>
      'Amasaha akurikiza isaha y\'akarere ka buri tsinda.';

  @override
  String get tileJoinCode => 'Injira ukoresheje kode';

  @override
  String get jointCode => 'Kode';

  @override
  String jointHostedBy(String group) {
    return 'Yateguwe na $group';
  }

  @override
  String get jointStageCollecting => 'Amatsinda ari kuzuza imyanya';

  @override
  String get jointStageFinal => 'Byarangiye';

  @override
  String jointFilled(int count) {
    return 'Bashyizweho $count';
  }

  @override
  String get jointWaiting => 'birategereje';

  @override
  String get jointSchedulingFor => 'Gutegurira';

  @override
  String get jointCopy => 'Koporora kode';

  @override
  String get jointCopied => 'Kode yakoporowe';

  @override
  String get jointRegenerate => 'Kode nshya (iya kera ntizongera gukora)';

  @override
  String get jointRegenerated => 'Kode nshya yakozwe.';

  @override
  String jointExpires(String date) {
    return 'Kode ikora kugeza $date';
  }

  @override
  String get jointRequireApproval => 'Nemeza buri tsinda ryinjiye';

  @override
  String jointWantsToJoin(String group) {
    return '$group irashaka kwinjira';
  }

  @override
  String get jointAccept => 'Emera';

  @override
  String get jointDecline => 'Wanga';

  @override
  String jointMarkReady(String group) {
    return 'Erekana ko $group yiteguye';
  }

  @override
  String jointNotReady(String group) {
    return 'Ntiriteguye: $group';
  }

  @override
  String get jointFinalize => 'Soza';

  @override
  String get jointFinalizeTitle => 'Gusoza gahunda ihuriweho?';

  @override
  String get jointFinalizeBody =>
      'Nta wuzongera kuyihindura kandi kode irahagarara. Hanyuma buri tsinda riyisangiza abanyamuryango baryo.';

  @override
  String get jointFinalized =>
      'Byasojwe. Buri tsinda rishobora kuyisangiza abanyamuryango baryo.';

  @override
  String jointShareTo(String group) {
    return 'Sangiza $group';
  }

  @override
  String get jointReopen => 'Ongera ufungure';

  @override
  String get jointLeave => 'Vamo';

  @override
  String jointLeaveTitle(String group) {
    return 'Kuvamo hamwe na $group?';
  }

  @override
  String get jointLeaveBody =>
      'Abo itsinda ryawe ryashyizeho bakurwa kuri iyi gahunda.';

  @override
  String jointOtherGroup(String group) {
    return 'Byujujwe na $group. Iryo tsinda gusa ni ryo rishobora kubihindura.';
  }

  @override
  String get jointShareWithCode =>
      'Sangiza andi matsinda yo mu muryango wanjye (kode)';

  @override
  String get jointShareWithCodeHelp =>
      'Abategura gahunda b\'andi matsinda yo mu muryango umwe bandika kode, bakinjira, bakuzuza imyanya irimo ubusa n\'abanyamuryango babo.';

  @override
  String get jointBadge => 'Ihuriweho';

  @override
  String get joinCodeTitle => 'Injira ukoresheje kode';

  @override
  String get joinCodeHelp =>
      'Andika kode itsinda ryateguye ryaguhaye. Ikora gusa ku matsinda yo mu muryango umwe.';

  @override
  String get joinCodeEnter => 'Andika kode.';

  @override
  String get joinCodeNotFound => 'Kode ntiyabonetse.';

  @override
  String get joinCodeLookUp => 'Shakisha';

  @override
  String get joinCodeJoin => 'Injira';

  @override
  String joinCodePosts(String posts) {
    return 'Imyanya: $posts';
  }

  @override
  String joinCodeGroups(String groups) {
    return 'Amatsinda: $groups';
  }

  @override
  String joinCodeSlots(int count) {
    return 'Imyanya $count yo kuzuza';
  }

  @override
  String get joinCodeNeedsApproval => 'Uwateguye agomba kwemeza itsinda ryawe.';

  @override
  String get joinCodeAlready => 'Itsinda ryawe ryamaze kwinjira.';

  @override
  String get joinCodePending =>
      'Ubusabe bwoherejwe. Uwateguye agomba kwemeza itsinda ryawe.';

  @override
  String get myStatusTitle => 'Uko meze';

  @override
  String get statusNormal => 'Meze neza';

  @override
  String get statusSick => 'Ndarwaye';

  @override
  String get statusBreak => 'Ndi mu kiruhuko';

  @override
  String statusUntil(String date) {
    return 'Kugeza ku wa $date';
  }

  @override
  String get statusBackWaiting =>
      'Turategereje ko umuyobozi yemeza ko wagarutse.';

  @override
  String get statusRequestWaiting => 'Ubusabe bwawe butegereje umuyobozi.';

  @override
  String get statusImBack => 'Nagarutse';

  @override
  String get statusHistory => 'Ubusabe bwanjye';

  @override
  String get statusNoHistory => 'Nta busabe burabaho.';

  @override
  String get requestPending => 'Birategerejwe';

  @override
  String get requestApproved => 'Byemewe';

  @override
  String get requestRejected => 'Byanzwe';

  @override
  String get requestCancelled => 'Bwahagaritswe';

  @override
  String get requestEnded => 'Bwarangiye';

  @override
  String get requestFrom => 'Kuva';

  @override
  String get requestTo => 'Kugeza';

  @override
  String get requestPhotoAdded => 'Ifoto yongeweho';

  @override
  String get requestHasPhoto => 'Icyemezo cya muganga cyometseho.';

  @override
  String get requestSend => 'Ohereza icyifuzo';

  @override
  String get requestSent => 'Icyifuzo cyoherejwe ku bayobozi.';

  @override
  String get inboxWaiting => 'Bitegereje';

  @override
  String get inboxDecided => 'Byafashweho icyemezo';

  @override
  String get inboxNoneWaiting => 'Nta busabe butegereje.';

  @override
  String get inboxNoneDecided => 'Nta cyemezo kirafatwa.';

  @override
  String get inboxSaysBack => 'avuga ko yagarutse';

  @override
  String get inboxComment => 'Igitekerezo (si ngombwa)';

  @override
  String get inboxApprove => 'Emeza';

  @override
  String get inboxReject => 'Wanga';

  @override
  String get inboxConfirmBack => 'Emeza ko yagarutse';

  @override
  String get inboxEndNow => 'Rangiza ubu';

  @override
  String notifRequestNew(String name, String kind) {
    return '$name arasaba $kind.';
  }

  @override
  String notifRequestDecided(String answer, String comment) {
    return 'Ubusabe bwawe bwa$answer.$comment';
  }

  @override
  String notifRequestBack(String name) {
    return '$name avuga ko yagarutse mu kazi.';
  }

  @override
  String get notifRequestEnded => 'Uko uhagaze kwasubiye mu buryo busanzwe.';

  @override
  String get answerApproved => 'emejwe';

  @override
  String get answerRejected => 'nzwe';

  @override
  String get chatsMyGroups => 'Amatsinda yanjye';

  @override
  String get chatNoMessages => 'Nta butumwa burabaho';

  @override
  String get chatPhoto => 'Ifoto';

  @override
  String get chatAnnouncements => 'Amatangazo';

  @override
  String get chatMute => 'Hagarika imenyesha';

  @override
  String get chatUnmute => 'Subizaho imenyesha';

  @override
  String chatWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ubutumwa $count butegereje koherezwa',
      one: 'ubutumwa 1 butegereje koherezwa',
    );
    return '$_temp0';
  }

  @override
  String get chatRetry => 'Ongera ugerageze nonaha';

  @override
  String chatTyping(String names) {
    return '$names ari kwandika…';
  }

  @override
  String get chatOnlyAdminsPost =>
      'Abayobozi b\'umuryango gusa ni bo batangaza amatangazo.';

  @override
  String get chatOnlyLeadersWrite =>
      'Abayobozi bonyine ni bo bandika muri iki kiganiro.';

  @override
  String get chatAttach => 'Ohereza ifoto';

  @override
  String get chatMessageHint => 'Ubutumwa';

  @override
  String get chatSend => 'Ohereza';

  @override
  String get chatEmpty => 'Nta butumwa buhari. Muramutse!';

  @override
  String get chatReply => 'Subiza';

  @override
  String get chatNotSent => 'Ntibyoherejwe. Biraza kongera kugeragezwa.';

  @override
  String get chatMessageMember => 'Ubutumwa';

  @override
  String get chatJointChat => 'Ikiganiro cyo guhuza ibikorwa';

  @override
  String get taskNew => 'Umukoro mushya';

  @override
  String get taskEdit => 'Hindura umukoro';

  @override
  String get taskTitle => 'Umutwe';

  @override
  String get taskTitleRequired => 'Andika umutwe w\'umukoro.';

  @override
  String get taskHigh => 'Ikomeye cyane';

  @override
  String get taskOnce => 'Rimwe';

  @override
  String get taskRoutine => 'Uhoraho';

  @override
  String get taskModeFixed => 'Abantu';

  @override
  String get taskModeRotate => 'Mu buryo bwo gusimburana';

  @override
  String get taskModePostShift => 'Umwanya n\'igihe cy\'akazi';

  @override
  String get taskFilterAll => 'Yose';

  @override
  String get taskFilterRoutine => 'Ihoraho';

  @override
  String get taskFilterOnce => 'Rimwe';

  @override
  String get taskFilterOverdue => 'Yarengeje igihe';

  @override
  String get tasksEmpty => 'Nta mukoro uri hano.';

  @override
  String get tasksEmptyLeader =>
      'Nta mukoro urashyirwaho. Shyiraho umwe uhitemo uzawukora.';

  @override
  String taskCounts(int done, int pending, int overdue) {
    return '$done yakozwe · $pending yo gukora · $overdue yarengeje igihe';
  }

  @override
  String get taskChecklist => 'Urutonde rw\'ibyo gukora';

  @override
  String get taskTimes => 'Amasaha (si ngombwa)';

  @override
  String get taskStartTime => 'Utangira saa';

  @override
  String get taskEndTime => 'Urangira saa';

  @override
  String get taskDeadline => 'Igihe ntarengwa';

  @override
  String get taskNoTime => 'Ntibyashyizweho';

  @override
  String taskDeleteTitle(String title) {
    return 'Gusiba $title?';
  }

  @override
  String get taskDeleteBody => 'Umukoro n\'ibyakozwe byose kuri wo birasibwa.';

  @override
  String get taskProgressMembers => 'Reba abawukoze';

  @override
  String get taskProgressDays => 'Umunsi ku wundi';

  @override
  String get taskNobodyYet => 'Nta n\'umwe urahabwa uyu mukoro.';

  @override
  String get taskNobody => 'Nta muntu';

  @override
  String get taskDone => 'Yarangiye';

  @override
  String get taskOverdue => 'Yatinze';

  @override
  String get taskNeedsReassign => 'akeneye guhabwa undi';

  @override
  String get taskReopen => 'Ongera ufungure';

  @override
  String get taskReassign => 'Ha undi muntu';

  @override
  String get myTasksTitle => 'Imirimo yanjye';

  @override
  String taskDueAt(String time) {
    return 'igomba kurangira $time';
  }

  @override
  String get taskNote => 'Icyitonderwa (si ngombwa)';

  @override
  String get taskAddPhoto => 'Ongeraho ifoto';

  @override
  String get taskMarkDone => 'Yarangiye';

  @override
  String notifTaskAssigned(String task) {
    return 'Ufite umukoro mushya: $task.';
  }

  @override
  String notifTaskOverdue(String task) {
    return 'Wararengeje igihe: $task.';
  }

  @override
  String notifTaskReminder(String task) {
    return 'Ugomba gukorwa mu isaha imwe: $task.';
  }

  @override
  String notifTaskDone(String by, String task) {
    return '$by yarangije $task.';
  }

  @override
  String notifTaskNeedsReassign(String task, String date) {
    return '$task ikeneye guhabwa undi muntu ku wa $date.';
  }

  @override
  String get notifTaskReopened => 'Umukoro wongeye gufungurirwa.';

  @override
  String get tileSwaps => 'Kugurana';

  @override
  String get statsTitle => 'Imibare';

  @override
  String statsDays(int count) {
    return 'Iminsi $count ishize';
  }

  @override
  String get statsNobody => 'Nta banyamuryango.';

  @override
  String statsRowLine(int count, String hours, int free) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Inshingano $count',
      one: 'Inshingano 1',
    );
    return '$_temp0 · amasaha $hours · iminsi $free y\'ikiruhuko';
  }

  @override
  String get statsScheduled => 'Inshuro yashyizwe muri gahunda';

  @override
  String get statsHours => 'Amasaha';

  @override
  String get statsDaysFree => 'Iminsi atari muri gahunda';

  @override
  String get statsTasksDone => 'Imikoro yakozwe';

  @override
  String get statsTasksOverdue => 'Imikoro yarengeje igihe';

  @override
  String get statsLastDuty => 'Inshingano iheruka';

  @override
  String get statsNever => 'Nta nshingano arakora';

  @override
  String get statsStatus => 'Uko ahagaze uyu munsi';

  @override
  String get statsPerPost => 'Inshingano kuri buri mwanya';

  @override
  String get swapsMine => 'Ibyanjye';

  @override
  String get swapsInbox => 'Ibyo kwemeza';

  @override
  String get swapsNone => 'Nta busabe bwo kugurana.';

  @override
  String get swapWaitingColleague => 'Bitegereje mugenzi wawe';

  @override
  String get swapWaitingScheduler => 'Bitegereje utegura gahunda';

  @override
  String swapGiveLine(String requester, String target) {
    return '$requester ahaye $target inshingano';
  }

  @override
  String swapExchangeLine(String requester, String target) {
    return '$requester na $target baragurana inshingano';
  }

  @override
  String get swapAccept => 'Emera';

  @override
  String get swapDecline => 'Wanga';

  @override
  String get swapRequestTitle => 'Saba kugurana';

  @override
  String get swapNote => 'Icyitonderwa (si ngombwa)';

  @override
  String get swapTakeOver => 'Ansimbure ku nshingano yanjye';

  @override
  String swapExchangeWith(String duty) {
    return 'Gurana na $duty';
  }

  @override
  String get swapSent => 'Ubusabe bwo kugurana bwoherejwe.';

  @override
  String get swapRequestAction => 'Saba kugurana';

  @override
  String notScheduledTitle(int count) {
    return 'Batari muri gahunda ($count)';
  }

  @override
  String get notScheduledHelp =>
      'Abanyamuryango badafite inshingano muri iyi gahunda. Abarwaye cyangwa bari mu kiruhuko baragaragazwa.';

  @override
  String get notScheduledNobody => 'Buri wese afite inshingano.';

  @override
  String get notScheduledAssign => 'Shyiraho';

  @override
  String get notScheduledPickSlot => 'Uwuhe mwanya urimo ubusa?';

  @override
  String get notScheduledNoOpen => 'Nta mwanya urimo ubusa uhari.';

  @override
  String get notScheduledButton => 'Batari muri gahunda';

  @override
  String get revisionsTitle => 'Amasubiramo';

  @override
  String get revisionsNone => 'Iyi gahunda ntiyahindutse kuva yasangizwa.';

  @override
  String revisionNumber(int n) {
    return 'Isubiramo rya $n';
  }

  @override
  String revisionCounts(int added, int removed) {
    return '$added bongeweho · $removed bakuweho';
  }

  @override
  String get revisionsHistory => 'Amateka';

  @override
  String get boardEditShared => 'Hindura (bikora isubiramo rishya)';

  @override
  String get boardEditingShared =>
      'Uri guhindura gahunda yasangijwe. Buri mpinduka ikora isubiramo rishya kandi abo ireba bonyine ni bo bamenyeshwa.';

  @override
  String get boardDoneEditing => 'Ndarangije';

  @override
  String get boardChanged => 'Byahinduwe';

  @override
  String get exportPdf => 'Bika nka PDF';

  @override
  String notifSwapRequest(String requester, String what) {
    return '$requester agusaba gufata inshingano: $what.';
  }

  @override
  String notifSwapAnswered(String answer) {
    return 'Ubusabe bwawe bwo kugurana bwa$answer.';
  }

  @override
  String get notifSwapWaiting => 'Ubusabe bwo kugurana butegereje ko ubwemeza.';

  @override
  String notifScheduleRevised(String name, int n, String what) {
    return 'Gahunda \"$name\" yahindutse (isubiramo rya $n): $what';
  }

  @override
  String revisedAdded(String what) {
    return 'ubu uri kuri $what';
  }

  @override
  String revisedRemoved(String what) {
    return 'wakuwe kuri $what';
  }

  @override
  String get offlineBanner => 'Nta interineti. Hagaragara ibyabitswe ubushize.';

  @override
  String offlineWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ibikorwa $count bitegereje koherezwa',
      one: 'igikorwa 1 gitegereje koherezwa',
    );
    return '$_temp0';
  }

  @override
  String get languagePickTitle => 'Ururimi';

  @override
  String get languageSystem => 'Ururimi rwa telefoni';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageKinyarwanda => 'Ikinyarwanda';

  @override
  String get languageFrench => 'Français';

  @override
  String get tileCreateTask => 'Imikoro';

  @override
  String get tileScheduling => 'Kora gahunda';

  @override
  String get tileViewSchedule => 'Gahunda';

  @override
  String get tileAddMember => 'Ongeramo umunyamuryango';

  @override
  String schedulePostsOf(String duty) {
    return 'Imyanya ya $duty';
  }

  @override
  String get memberCanBeScheduled => 'Ashobora gushyirwa muri gahunda';

  @override
  String get shiftWord => 'Igihe cy\'akazi';

  @override
  String get postShiftCount => 'Umubare w\'ibihe by\'akazi';

  @override
  String get postExtraCount => 'Kora indi myanya nk\'uyu';

  @override
  String get postExtraHelp =>
      'Ihabwa ibihe by\'akazi bimwe, ikitwa \"Izina 2\", \"Izina 3\" n\'ibindi. Nyuma fungura buri umwe uwuhe irindi zina cyangwa uhindure ibihe byawo.';

  @override
  String postsCreated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imyanya $count yashyizweho',
      one: 'Umwanya washyizweho',
    );
    return '$_temp0';
  }

  @override
  String get groupDelete => 'Siba itsinda';

  @override
  String groupDeleteTitle(String name) {
    return 'Gusiba $name?';
  }

  @override
  String get groupDeleteBody =>
      'Itsinda n\'ibirimo byose birasibwa ku banyamuryango bose: inshingano, gahunda, imikoro n\'ibiganiro. Ntibisubirwaho.';

  @override
  String get groupDeleteConfirm => 'Siba itsinda';

  @override
  String get postCompleted => 'Byuzuye';

  @override
  String get slotOpen => 'Ntiharatoranywa: kanda uhitemo umunyamuryango';

  @override
  String get viewGridTooltip => 'Erekana imbonerahamwe yose';

  @override
  String get viewPostsTooltip => 'Erekana imyanya';

  @override
  String get warnObey => 'Ntushyireho';

  @override
  String get warnIgnore => 'Birengagize ushyireho';

  @override
  String get warnDefaultReason => 'Byemejwe n\'utegura gahunda';

  @override
  String get shareButton => 'Sangiza itsinda';

  @override
  String slotPerson(int n) {
    return 'Umuntu wa $n';
  }

  @override
  String get pickerNobodyFree => 'Nta muntu uboneka kuri uyu mwanya.';

  @override
  String pickerMore(int count) {
    return 'Abasanzwe bashyizweho cyangwa batemerewe ($count)';
  }

  @override
  String get scheduleOneDay => 'Umunsi umwe';

  @override
  String get scheduleOneWeek => 'Icyumweru kimwe';

  @override
  String get scheduleDateOfDuty => 'Itariki y\'inshingano';

  @override
  String get scheduleEdit => 'Hindura';

  @override
  String get slotSwap => 'Gurana n\'undi muntu';

  @override
  String get slotSwapNobody => 'Nta wundi urashyirwaho ngo mugurane.';

  @override
  String get taskDaysAndPeople => 'Iminsi n\'abantu';

  @override
  String slotSwapWith(String name) {
    return 'Gurana $name na…';
  }

  @override
  String get taskStartsOn => 'Utangira ku wa';

  @override
  String get taskEndsOn => 'Urangira ku wa';

  @override
  String get taskSameDay => 'Umunsi umwe (umukoro w\'umunsi umwe)';

  @override
  String get chatFilterAll => 'Byose';

  @override
  String get chatFilterGroups => 'Amatsinda';

  @override
  String get chatFilterFavorites => 'Ibyo nkunda';

  @override
  String get chatNoFavorites =>
      'Nta kiganiro ukunda kirashyirwamo. Kanda inyenyeri ku kiganiro kugira ngo ukishyire hano.';

  @override
  String get chatFavorite => 'Nkunda';

  @override
  String get imageView => 'Reba ifoto';

  @override
  String get groupView => 'Reba itsinda';

  @override
  String get groupChangePhoto => 'Hindura ifoto y\'itsinda';

  @override
  String get groupChangeBanner => 'Hindura ifoto yo hejuru';

  @override
  String get groupInfoTitle => 'Amakuru y\'itsinda';

  @override
  String get communityInfoTitle => 'Amakuru y\'umuryango';

  @override
  String get drawerMenu => 'Menu';

  @override
  String get memberProfileTitle => 'Umunyamuryango';

  @override
  String get memberPhone => 'Nimero ya telefoni';

  @override
  String get memberDisabled => 'Yahagaritswe';

  @override
  String get memberEnabled => 'Arakora mu itsinda';

  @override
  String get memberEnabledHelp =>
      'Abona itsinda, ashobora gushyirwa muri gahunda no guhabwa imikoro.';

  @override
  String get memberDisabledHelp =>
      'Itsinda rimufungiwe kugeza wongeye kumukomorera.';

  @override
  String get memberDisable => 'Hagarika';

  @override
  String get memberDisableBody =>
      'Ntazongera kubona itsinda cyangwa ikiganiro cyaryo, nta kintu gishya kizamugeraho, kandi ntashobora gushyirwa muri gahunda cyangwa guhabwa umukoro. Ushobora kongera kumukomorera igihe icyo ari cyo cyose.';

  @override
  String memberDisableTitle(String name) {
    return 'Guhagarika $name?';
  }

  @override
  String get navMembers => 'Abanyamuryango';

  @override
  String get cropBannerTitle => 'Kata ifoto yo hejuru';

  @override
  String get cropPhotoTitle => 'Kata ifoto y\'itsinda';

  @override
  String get cropHelp =>
      'Kurura kandi ukoreshe intoki ebyiri uhitemo igice cy\'ifoto kigumaho.';

  @override
  String get cropPreview => 'Igaragazwa';

  @override
  String get cropPreviewTitle => 'Uko bizagaragara';

  @override
  String get cropNotSavedYet =>
      'Ntibirabikwa. Kanda Bika ukoreshe iyi foto, cyangwa usubire inyuma uyihindure.';

  @override
  String get cropDiscard => 'Subira inyuma';

  @override
  String get memberMakeAdmin => 'Mugire umuyobozi';

  @override
  String get memberMakeAdminHelp =>
      'Bimuha inshingano zose z\'itsinda (inshingano, gahunda, imikoro, abanyamuryango, igenamiterere).';

  @override
  String get memberRemoveAdminRole => 'Mukureho ubuyobozi';

  @override
  String get memberHandOver => 'Mwegurire itsinda (mugire nyiraryo)';

  @override
  String get chatDeleted => 'Ubu butumwa bwasibwe';

  @override
  String get chatReplyPrivately => 'Subiza mu ibanga';

  @override
  String get chatReplyNow => 'Subiza ubu';

  @override
  String get chatSeenBy => 'Bwabonywe na';

  @override
  String get chatDeleteMessage => 'Siba ubutumwa';

  @override
  String get chatDeleteMessageTitle => 'Gusiba ubu butumwa?';

  @override
  String get chatDeleteMessageBody =>
      'Burazimira ku bantu bose bari mu kiganiro. Abo bwoherejweho bazabona ko ubutumwa bwasibwe.';

  @override
  String get chatNobodyYet => 'Nta n\'umwe urabubona.';

  @override
  String get chatReaders => 'Ababonye ubutumwa bwawe';

  @override
  String get chatRead => 'Bwasomwe';

  @override
  String get chatDelivered => 'Bwageze, ntiburasomwa';

  @override
  String get imageViewProfile => 'Reba ifoto y\'umwirondoro';

  @override
  String get profileUsername => 'Izina ukoresha (si ngombwa)';

  @override
  String get profileUsernameHelp =>
      'Rigaragara iruhande rw\'izina ryawe mu biganiro, nka @izina. Inyuguti, imibare, utudomo cyangwa utunyerezo (_) kuva kuri 3 kugeza kuri 24.';

  @override
  String schedulePostsOn(int on, int total) {
    return 'Imyanya $on kuri $total irakora';
  }

  @override
  String get shareDutiesTitle => 'Inshingano ziri muri iyi gahunda';

  @override
  String get communityTabOverview => 'Incamake';

  @override
  String get communityTabGroups => 'Amatsinda';

  @override
  String get communityTabLibrary => 'Inshingano n\'imikoro';

  @override
  String get communityTabAnnouncements => 'Amatangazo';

  @override
  String get communitySuperAdmin => 'Ni wowe muyobozi w\'uyu muryango';

  @override
  String get libraryTitle => 'Inshingano n\'imikoro';

  @override
  String get libraryNew => 'Inshingano cyangwa umukoro mushya';

  @override
  String get libraryNewDuty => 'Inshingano';

  @override
  String get libraryNewDutyHelp =>
      'Imyanya, ibihe by\'akazi n\'umubare w\'abantu; buri tsinda ryatoranyijwe ribona kopi yaryo.';

  @override
  String get libraryNewTask => 'Umukoro';

  @override
  String get libraryNewTaskHelp =>
      'Icyo gukora n\'igihe; buri muyobozi w\'itsinda ahitamo abantu.';

  @override
  String get libraryEmpty => 'Nta kintu kirakorerwa amatsinda.';

  @override
  String get libraryEmptyAdmin =>
      'Kora hano inshingano cyangwa umukoro rimwe uwuhe amatsinda uhisemo. Buri muyobozi w\'itsinda acunga kopi ye.';

  @override
  String get libraryNoGroups => 'Ntiharahabwa itsinda na rimwe';

  @override
  String get libraryGivenTo => 'Yahawe aya matsinda';

  @override
  String get libraryGiveMore => 'Ha andi matsinda';

  @override
  String get librarySend => 'Ha amatsinda';

  @override
  String get libraryChooseGroups => 'Hitamo nibura itsinda rimwe.';

  @override
  String get libraryGiveTo => 'Bihe aya matsinda';

  @override
  String get libraryAllGroups => 'Hitamo amatsinda yose';

  @override
  String get libraryTaskPeopleNote =>
      'Umukoro ugera nta bantu ufite; buri muyobozi w\'itsinda ahitamo uzawukora.';

  @override
  String libraryPosts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imyanya $count',
      one: 'Umwanya 1',
    );
    return '$_temp0';
  }

  @override
  String libraryGiveTitle(String title) {
    return 'Guha $title…';
  }

  @override
  String librarySent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Byahawe amatsinda $count',
      one: 'Byahawe itsinda 1',
    );
    return '$_temp0';
  }

  @override
  String get libraryEditTitle => 'Hindura ubike';

  @override
  String get librarySave => 'Bika impinduka';

  @override
  String get librarySaved => 'Byabitswe. Kopi ziri mu matsinda zavuguruwe.';

  @override
  String get announceTitle => 'Umutwe';

  @override
  String get announceBody => 'Ubutumwa';

  @override
  String get announceSend => 'Ohereza';

  @override
  String get announceNew => 'Itangazo rishya';

  @override
  String get announceNewCommunity => 'Itangazo ku bayobozi b\'amatsinda';

  @override
  String get announceNewGroup => 'Itangazo ku itsinda';

  @override
  String get announceToAdmins => 'Ohereza ku bayobozi b\'aya matsinda';

  @override
  String get announceNote =>
      'Ongeraho icyitonderwa ku banyamuryango bawe (si ngombwa)';

  @override
  String get announceForward => 'Ohereza ku banyamuryango';

  @override
  String get announceForwardTo => 'Bigeze ku banyamuryango banjye';

  @override
  String get announceForwarded => 'Byoherejwe ku banyamuryango b\'itsinda.';

  @override
  String get announceForwardedBadge => 'Ryoherejwe';

  @override
  String get announceWaiting => 'Bitegereje umuyobozi';

  @override
  String get announceEmptyAdmin =>
      'Nta tangazo rirashyirwaho. Kanda Tangaza wandikire abayobozi b\'amatsinda uhisemo; na bo barigeza ku banyamuryango babo.';

  @override
  String get announceEmptyMember =>
      'Amatangazo y\'umuryango agenewe umuyobozi w\'itsinda ryawe agaragara hano. Amatangazo agenewe itsinda ryawe ari muri menu y\'itsinda.';

  @override
  String get announceFromCommunity => 'Biturutse ku muryango';

  @override
  String get groupAnnouncementsTitle => 'Amatangazo';

  @override
  String get groupAnnouncementsEmpty => 'Nta tangazo ry\'iri tsinda rirabaho.';

  @override
  String notifLibraryPublished(String title) {
    return 'Igishya kivuye ku muryango wawe: $title. Kiri mu itsinda ryawe.';
  }

  @override
  String notifLibraryUpdated(String title) {
    return '$title yahinduwe n\'umuryango. Kopi yawe yagumyeho kuko hari gahunda iyikoresha.';
  }

  @override
  String notifJointInvited(String host, String name) {
    return '$host yatumiye itsinda ryawe gutegurira hamwe: $name.';
  }

  @override
  String notifAnnouncementReceived(String group, String title) {
    return 'Itangazo ry\'umuryango rigenewe $group: $title. Ushobora kurigeza ku banyamuryango bawe.';
  }

  @override
  String notifGroupAnnouncement(String group, String title) {
    return 'Itangazo muri $group: $title';
  }

  @override
  String announceSentToAdmins(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ryoherejwe ku bayobozi $count b\'amatsinda',
      one: 'Ryoherejwe ku muyobozi 1 w\'itsinda',
    );
    return '$_temp0';
  }

  @override
  String announceForwardTitle(String group) {
    return 'Ohereza ku banyamuryango ba $group';
  }

  @override
  String get communityPhotoChange => 'Ifoto y\'umuryango';

  @override
  String get communityBannerChange => 'Ifoto yo hejuru y\'umuryango';

  @override
  String get libraryDutiesTitle => 'Inshingano';

  @override
  String get libraryNewDutyFab => 'Inshingano nshya';

  @override
  String get libraryGroupsWithDuty => 'Amatsinda afite iyi nshingano';

  @override
  String get libraryGiveOthers => 'Yihe andi matsinda';

  @override
  String get libraryRemove => 'Kuraho';

  @override
  String get libraryRemoveBody =>
      'Itsinda ritakaza iyi nshingano n\'imyanya yayo. Ibi byangirwa niba itsinda ryarayikoresheje muri gahunda.';

  @override
  String notifLibraryRemoved(String title) {
    return '$title yisubijwe n\'umuryango.';
  }

  @override
  String libraryRemoveTitle(String group) {
    return 'Kwambura $group iyi nshingano?';
  }

  @override
  String get dutyFromCommunity => 'Inshingano ivuye ku muryango';

  @override
  String get dutyFromCommunityHelp =>
      'Ushobora gukoresha cyangwa guhagarika imyanya no guhindura umubare w\'abantu. Kongeraho, gusiba cyangwa guhindura amazina y\'imyanya bikorwa n\'umuyobozi w\'umuryango.';

  @override
  String shiftPeopleEdit(String shift) {
    return 'Abantu kuri $shift';
  }

  @override
  String get libraryEditButton => 'Hindura';

  @override
  String get libraryPostsHeading => 'Imyanya';

  @override
  String get libraryGiveToOptional =>
      'Yihe amatsinda ubu (ushobora no kubikora nyuma)';

  @override
  String get communityHome => 'Ahabanza';

  @override
  String communityChatsRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Amatsinda $count',
      one: 'Itsinda 1',
    );
    return '$_temp0';
  }

  @override
  String libraryGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Amatsinda $count',
      one: 'Itsinda 1',
    );
    return '$_temp0';
  }

  @override
  String get announceNewCommunityHelp =>
      'Andika itangazo, hanyuma uhitemo amatsinda. Abayobozi b\'ayo matsinda bonyine ni bo barihabwa; buri wese ashobora kurigeza ku banyamuryango be.';

  @override
  String get announceNewGroupHelp =>
      'Buri munyamuryango w\'itsinda ryawe azaribona mu matangazo y\'itsinda no mu kiganiro.';

  @override
  String get slotsSchedulingDay => 'Uri gutegura';

  @override
  String get slotsToday => 'Uyu munsi';

  @override
  String get slotsSameEveryDay => 'Abantu bamwe buri munsi';

  @override
  String notifTaskToday(String task) {
    return 'Uyu munsi ufite umukoro: $task';
  }

  @override
  String get taskDelete => 'Siba umukoro';

  @override
  String get rosterChoosePeople => 'Ni nde ukora umukoro?';

  @override
  String get rosterAddPeople => 'Hitamo abantu';

  @override
  String get rosterNobody => 'Nta muntu urajyaho';

  @override
  String get rosterNoDays => 'Umukoro nta munsi ufite muri iki gihe.';

  @override
  String get rosterConfirm => 'Emeza ubike';

  @override
  String get rosterAuto => 'Uzuza byikora';

  @override
  String get rosterAutoTitle => 'Uzuza byikora';

  @override
  String get rosterAutoHelp =>
      'Buri wese ahabwa igihe cye mu buryo buringaniye. Abatari kuri uyu mukoro mu gihe gishize baza mbere, kugira ngo abantu bamwe badasubira ku minsi imwe; nta muntu udahari utoranywa. Ushobora guhindura umunsi uwo ari wo wose mbere yo kubika.';

  @override
  String get rosterPerDay => 'Abantu buri munsi';

  @override
  String get rosterAutoRun => 'Uzuza';

  @override
  String get rosterClear => 'Siba icyumweru';

  @override
  String get rosterPickDate => 'Hitamo itariki';

  @override
  String get rosterPrevWeek => 'Igihe kibanziriza';

  @override
  String get rosterNextWeek => 'Igihe gikurikira';

  @override
  String get rosterSavedShare => 'Byabitswe. Ubisangize?';

  @override
  String get rosterShareBoth => 'Itsinda na buri muntu';

  @override
  String get rosterShareGroup => 'Ikiganiro cy\'itsinda gusa';

  @override
  String get rosterSharePeople => 'Buri muntu gusa';

  @override
  String get rosterShareLater => 'Si ubu';

  @override
  String get rosterSaved => 'Byabitswe.';

  @override
  String get rosterSavedAndShared => 'Byabitswe kandi birasangizwa.';

  @override
  String get taskModeDayByDay => 'Umunsi ku wundi';

  @override
  String notifTaskWeek(String task, String days) {
    return '$task: uri ku kazi $days';
  }

  @override
  String rosterDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Byarangiye · abantu $count',
      one: 'Byarangiye · umuntu 1',
      zero: 'Byarangiye',
    );
    return '$_temp0';
  }

  @override
  String get rosterPickInterval => 'Hitamo igihe';

  @override
  String get rosterIntervalMax => 'Hitamo igihe kitarenze iminsi 62.';

  @override
  String get assignedTitle => 'Imikoro yatanzwe';

  @override
  String get assignedEmpty =>
      'Nta mukoro urahabwa abantu. Fungura umukoro uhitemo uzawukora buri munsi.';

  @override
  String get assignedNotShared => 'Byabitswe, ntibirasangizwa';

  @override
  String get assignedSentPeople => 'Byoherejwe ku bantu';

  @override
  String get assignedSharedGroup => 'Byasangijwe itsinda';

  @override
  String get assignedEdit => 'Hindura abahawe umukoro';

  @override
  String get assignedShare => 'Ongera usangize';

  @override
  String get assignedDeleteTask => 'Siba umukoro';

  @override
  String get assignedAllAccepted => 'Bose bemeye';

  @override
  String get assignedNobodyAccepted => 'Nta n\'umwe uremera';

  @override
  String get statusSaved => 'Byabitswe, ntibyoherejwe';

  @override
  String get statusSent => 'Byoherejwe';

  @override
  String get statusAccepted => 'Byemewe';

  @override
  String get taskAccept => 'Emera';

  @override
  String get taskWaitingYou => 'Bitegereje ko ubyemera';

  @override
  String notifTaskAccepted(String name, String task) {
    return '$name yemeye umukoro $task.';
  }

  @override
  String assignedPeopleDays(int days, int people) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Iminsi $days',
      one: 'Umunsi 1',
    );
    String _temp1 = intl.Intl.pluralLogic(
      people,
      locale: localeName,
      other: 'abantu $people',
      one: 'umuntu 1',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String assignedAcceptedOf(int accepted, int total) {
    return 'Bemeye $accepted kuri $total';
  }

  @override
  String get overviewTitle => 'Uyu munsi mu muryango';

  @override
  String get overviewCovered => 'Imyanya yujujwe uyu munsi';

  @override
  String get overviewNoPlaces => 'Nta mwanya wo kuzuza uyu munsi.';

  @override
  String get overviewOpen => 'Imyanya irimo ubusa';

  @override
  String get overviewAway => 'Abadahari';

  @override
  String get overviewReplace => 'Bakeneye gusimburwa';

  @override
  String get overviewAllGood => 'Byose byujujwe uyu munsi.';

  @override
  String get overviewGroups => 'Amatsinda';

  @override
  String get overviewSchedules => 'Gahunda zasangijwe';

  @override
  String get overviewNoSchedule => 'Nta gahunda uyu munsi';

  @override
  String get communitySchedulesTitle => 'Gahunda zasangijwe';

  @override
  String get communitySchedulesHelp =>
      'Gahunda amatsinda yasangije. Ushobora kuzisoma; abategura gahunda b\'amatsinda bonyine ni bo bazihindura.';

  @override
  String get communitySchedulesEmpty => 'Nta tsinda rirasangiza gahunda.';

  @override
  String overviewFilledOf(int filled, int required) {
    return '$filled kuri $required';
  }

  @override
  String get communityTabNotices => 'Amatangazo';

  @override
  String get myTasksNew => 'Imikoro mishya wahawe';

  @override
  String myTaskDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Iminsi $count',
      one: 'Umunsi 1',
    );
    return '$_temp0';
  }

  @override
  String get scheduleCreateDuty => 'Shyiraho inshingano';

  @override
  String get menuSectionPeople => 'Abantu';

  @override
  String get menuSectionWork => 'Akazi';

  @override
  String get menuSectionMe => 'Njyewe';

  @override
  String get menuAddPeople => 'Ongeramo abantu';

  @override
  String get menuInviteLink => 'Tumira ukoresheje ihuza cyangwa kode ya QR';

  @override
  String get menuJoinRequests => 'Abasaba kwinjira';

  @override
  String get menuDuties => 'Inshingano, imyanya n\'ibihe by\'akazi';

  @override
  String get menuSwaps => 'Kugurana ibihe by\'akazi';

  @override
  String get menuRequests => 'Ubusabe bwo kwemeza';

  @override
  String get menuStats => 'Imibare y\'itsinda';

  @override
  String get menuJoinCode => 'Injira muri gahunda ihuriweho ukoresheje kode';

  @override
  String get menuMyAvailability => 'Uko mboneka';

  @override
  String get menuMyStats => 'Imibare yanjye';

  @override
  String get menuNewGroup => 'Rema itsinda rishya';

  @override
  String get joinCommunityHelp =>
      'Shyira iri tsinda mu kigo (umuryango) ukoresheje kode.';

  @override
  String get startTitle => 'Tangira';

  @override
  String get startStepGroup => 'Rema itsinda';

  @override
  String get startStepGroupHelp =>
      'Buri tsinda rifite umuyobozi waryo, abanyamuryango, ikiganiro, inshingano n\'imikoro.';

  @override
  String get startStepDuty => 'Shyiraho inshingano y\'amatsinda yawe';

  @override
  String get startStepDutyHelp =>
      'Vuga amazina y\'imyanya n\'ibihe by\'akazi rimwe, uhe inshingano amatsinda uhisemo.';

  @override
  String get startStepAnnounce => 'Menyesha abayobozi b\'amatsinda';

  @override
  String get startStepAnnounceHelp =>
      'Oherereza abayobozi itangazo; na bo barigeza ku banyamuryango babo.';

  @override
  String get groupStartPeople => 'Ongeramo abantu b\'itsinda';

  @override
  String get groupStartDuty =>
      'Shyiraho inshingano n\'imyanya yayo n\'ibihe by\'akazi';

  @override
  String get groupStartSchedule => 'Kora gahunda uyisangize';

  @override
  String get firstRunTitle => 'Murakaza neza kuri DutyLink';

  @override
  String get firstRunBody =>
      'Ganira n\'itsinda ryawe, tegura uzakora ku mwanya n\'igihe cy\'akazi, kandi utange imikoro. Tangira urema itsinda, cyangwa winjire mu ryo watumiwemo.';

  @override
  String get firstRunGroup => 'Rema itsinda';

  @override
  String get firstRunCommunity => 'Rema umuryango w\'ikigo';

  @override
  String get firstRunJoin => 'Injira ukoresheje ihuza cyangwa kode';

  @override
  String chatJointTitle(String name) {
    return 'Gahunda ihuriweho · $name';
  }

  @override
  String get taskActions => 'Ibikorwa ku mukoro';

  @override
  String get taskAssignPeople => 'Shyiraho abantu';

  @override
  String get taskPause => 'Hagarika uyu mukoro by\'agateganyo';

  @override
  String get taskResume => 'Komeza uyu mukoro';

  @override
  String get tabHome => 'Ahabanza';

  @override
  String get attentionTitle => 'Ibigutegereje';

  @override
  String get attentionNone => 'Nta kigutegereje. Byose biri ku murongo.';

  @override
  String get quickSick => 'Ohereza ubusabe';

  @override
  String get quickSwap => 'Saba kugurana';

  @override
  String get quickWhichGroup => 'Irihe tsinda?';

  @override
  String attnJoin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Abantu $count barasaba kwinjira',
      one: 'Umuntu 1 arasaba kwinjira',
    );
    return '$_temp0';
  }

  @override
  String attnAvailability(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Raporo $count zo kwemeza',
      one: 'Raporo 1 yo kwemeza',
    );
    return '$_temp0';
  }

  @override
  String attnOpenPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imyanya $count ikeneye abasimbura',
      one: 'Umwanya 1 ukeneye usimbura',
    );
    return '$_temp0';
  }

  @override
  String attnSwapsApprove(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kugurana $count kwo kwemeza',
      one: 'Kugurana 1 kwo kwemeza',
    );
    return '$_temp0';
  }

  @override
  String attnSwapsForMe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bagenzi bawe $count bagusaba kugurana',
      one: 'Mugenzi wawe agusaba kugurana',
    );
    return '$_temp0';
  }

  @override
  String attnDrafts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Gahunda $count ziratangira vuba kandi ntirasangizwa',
      one: 'Gahunda 1 iratangira vuba kandi ntirasangizwa',
    );
    return '$_temp0';
  }

  @override
  String attnTasksReassign(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Iminsi $count y\'imikoro ikeneye abandi bantu',
      one: 'Umunsi 1 w\'umukoro ukeneye undi muntu',
    );
    return '$_temp0';
  }

  @override
  String attnTasksUnaccepted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Iminsi $count y\'imikoro ntiyemerwa',
      one: 'Umunsi 1 w\'umukoro ntiwemerwa',
    );
    return '$_temp0';
  }

  @override
  String attnFrom(String date) {
    return 'guhera $date';
  }

  @override
  String get requestTypesTitle => 'Impapuro z\'ubusabe';

  @override
  String get requestTypesSettingsHelp =>
      'Impapuro abanyamuryango buzuza basaba ikintu, n\'uwemeza buri rupapuro';

  @override
  String get requestTypeNew => 'Urupapuro rushya';

  @override
  String get requestTypesHelp =>
      'Impapuro abanyamuryango b\'iri tsinda buzuza basaba ikintu: ikiruhuko cy\'uburwayi, uruhushya, ibikoresho, icyo itsinda rikeneye cyose. Umuyobozi w\'itsinda wenyine ni we uzikora. Kuri buri rupapuro, hitamo urwemeza; nihatagira utoranywa, umuyobozi n\'abayobozi bakurikirana ubusabe ni bo barwemeza.';

  @override
  String get requestTypeHandlersConfirm =>
      'Byemezwa n\'abayobozi bakurikirana ubusabe';

  @override
  String requestTypeConfirmedBy(String names) {
    return 'Byemezwa na $names';
  }

  @override
  String get requestTypeKeepsWorking => 'Ntibikura umuntu ku kazi';

  @override
  String get requestTypeNotUsed => 'Ntibikoreshwa';

  @override
  String get requestTypeNameRequired => 'Andika izina.';

  @override
  String get requestTypeName => 'Izina ry\'urupapuro';

  @override
  String get requestTypeNameHint =>
      'Urugero: Ikiruhuko cy\'uburwayi, Uruhushya, Ibikoresho';

  @override
  String get requestTypeBlocks => 'Bikura umuntu ku kazi';

  @override
  String get requestTypeBlocksHelp =>
      'Mu gihe bikimara, nta wushobora gushyira uyu muntu muri gahunda cyangwa ku mukoro.';

  @override
  String get requestTypeActive => 'Birakoreshwa';

  @override
  String get requestTypeWhoConfirms => 'Ubyemeza';

  @override
  String get requestTypeWhoConfirmsHelp =>
      'Hitamo umunyamuryango umwe cyangwa benshi. Nubireka ubusa, abayobozi bakurikirana ubusabe ni bo babyemeza.';

  @override
  String get requestOtherHelp =>
      'Uzuza urupapuro. Abarwemeza barubona ako kanya.';

  @override
  String get requestNoteOther => 'Icyitonderwa (si ngombwa)';

  @override
  String get joinScan => 'Sikana kode ya QR';

  @override
  String get joinScanHelp => 'Erekeza kamera kuri kode ya QR y\'itsinda.';

  @override
  String get joinCameraProblem =>
      'Kamera ntishobora gukoreshwa hano. Subira inyuma ushyiremo ihuza ry\'ubutumire.';

  @override
  String get joinOr => 'cyangwa';

  @override
  String get joinContinue => 'Komeza';

  @override
  String joinAdmin(String name) {
    return 'Umuyobozi: $name';
  }

  @override
  String joinMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Abanyamuryango $count',
      one: 'Umunyamuryango 1',
    );
    return '$_temp0';
  }

  @override
  String get joinAlreadyMember => 'Usanzwe uri umunyamuryango w\'iri tsinda.';

  @override
  String get joinAlreadyAsked =>
      'Wamaze gusaba kwinjira. Umuyobozi ntarasubiza.';

  @override
  String get joinApprovalNote =>
      'Umuyobozi arareba ubusabe bwawe. Winjira mu itsinda bumaze kwemerwa.';

  @override
  String get joinNote => 'Icyitonderwa ku muyobozi (si ngombwa)';

  @override
  String get joinNoteHint =>
      'Uwo uri we: ipeti ryawe, ishami cyangwa inshingano';

  @override
  String get joinUpdate => 'Vugurura ubusabe bwanjye';

  @override
  String get joinOtherLink => 'Koresha indi kode ya QR cyangwa irindi huza';

  @override
  String get joinSentTitle => 'Ubusabe bwoherejwe';

  @override
  String joinSentBody(String group) {
    return 'Umuyobozi wa $group azabureba. Uzamenyeshwa nubwemerwa.';
  }

  @override
  String get joinDone => 'Ndangije';

  @override
  String get requestsHelp =>
      'Abantu bakoresheje kode ya QR cyangwa ihuza ry\'ubutumire. Binjira ari uko ubemeye.';

  @override
  String get requestsNoNote => 'Nta cyitonderwa';

  @override
  String notifJoinRequest(String name, String group) {
    return '$name arasaba kwinjira muri $group.';
  }

  @override
  String get notifJoinApproved =>
      'Ubusabe bwawe bwo kwinjira mu itsinda bwemewe.';

  @override
  String get homeGoodMorning => 'Mwaramutse';

  @override
  String get homeGoodAfternoon => 'Mwiriwe';

  @override
  String get homeGoodEvening => 'Mwiriwe';

  @override
  String cellFilled(int filled, int total) {
    return '$filled kuri $total';
  }

  @override
  String cellFull(int count) {
    return 'Imyanya yose $count yafashwe: banza ukureho umuntu.';
  }

  @override
  String cellLocked(String name) {
    return '$name afungiwe kuri uyu mwanya: banza umufungure (kanda ku mwanya umaraho akanya).';
  }

  @override
  String cellInHere(int count) {
    return 'Muri iki gihe cy\'akazi ($count)';
  }

  @override
  String get cellDone => 'Ndangije';

  @override
  String dutyShiftCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ibihe by\'akazi $count',
      one: 'Igihe cy\'akazi 1',
    );
    return '$_temp0';
  }

  @override
  String dutyPeopleADay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Abantu $count ku munsi',
      one: 'Umuntu 1 ku munsi',
    );
    return '$_temp0';
  }

  @override
  String get dutyRunning => 'Irakora';

  @override
  String get dutyPaused => 'Yahagaritswe';

  @override
  String get dutyMakeSchedule => 'Kora gahunda';

  @override
  String get dutiesSteps =>
      '1. Shyiraho inshingano, urugero Umutekano wa Sitasiyo.\n2. Ongeraho imyanya yayo (Irembo Rikuru, Irondo) n\'ibihe byayo by\'akazi n\'umubare w\'abantu buri mwanya ukeneye.\n3. Kora gahunda: yuzuze byikora, cyangwa ukande ku gihe cy\'akazi cy\'umunsi uhitemo abantu bacyo. Hanyuma uyisangize itsinda.';

  @override
  String get postDays => 'Iyihe minsi';

  @override
  String get schedulePeriod => 'Igihe bimara';

  @override
  String get scheduleTwoWeeks => 'Ibyumweru bibiri';

  @override
  String get scheduleOneMonth => 'Ukwezi kumwe';

  @override
  String get periodTwoWeeks => 'Ibyumweru bibiri guhera';

  @override
  String get periodMonth => 'Ukwezi guhera';

  @override
  String get contactsSearch => 'Shakisha izina cyangwa nimero';

  @override
  String contactsOnDutyLink(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bari kuri DutyLink ($count)',
      one: 'Bari kuri DutyLink (1)',
      zero: 'Bari kuri DutyLink',
    );
    return '$_temp0';
  }

  @override
  String contactsToInvite(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tumira kuri DutyLink ($count)',
      one: 'Tumira kuri DutyLink (1)',
    );
    return '$_temp0';
  }

  @override
  String get contactsInvite => 'Tumira';

  @override
  String get contactsMore => 'Ibindi';

  @override
  String inviteSmsText(String link) {
    return 'Reka dukoreshe DutyLink kuri gahunda z\'akazi, imikoro n\'ikiganiro cy\'itsinda. Yibone hano: $link';
  }

  @override
  String get inviteSmsNoApp =>
      'Nta porogaramu ya SMS yashoboye gufunguka kuri iyi telefoni.';

  @override
  String get addByNumber => 'Ongeramo ukoresheje nimero ya telefoni';

  @override
  String get addByNumberHelp => 'Umuntu utari muri nimero zawe';

  @override
  String get addByNumberHint => '0788 123 456 cyangwa +250 788 123 456';

  @override
  String get addByNumberFind => 'Shakisha';

  @override
  String get addNumberNotFoundTitle => 'Ntaraba kuri DutyLink';

  @override
  String addNumberNotFound(String number) {
    return 'Nta muntu urakoresha DutyLink kuri $number. Mwoherereze SMS irimo ihuza rya porogaramu; namara kwinjira akoresheje iyi nimero uzashobora kumwongeramo.';
  }

  @override
  String addNumberAlreadyMember(String name) {
    return '$name asanzwe ari muri iri tsinda.';
  }

  @override
  String get chatsNewChat => 'Ikiganiro gishya';

  @override
  String get contactsSeeAll => 'Reba bose';

  @override
  String get contactsFindFriends =>
      'Reba abo muri nimero zawe bakoresha DutyLink, kandi utumire abandi.';

  @override
  String get contactsAllowShort => 'Emera';

  @override
  String get welcomeFeatureRosters =>
      'Gahunda z\'akazi zuzuzwa mu buryo buringaniye, mu kanya gato';

  @override
  String get welcomeFeatureTasks => 'Imikoro, kwibutsa n\'ubusabe ahantu hamwe';

  @override
  String get welcomeFeatureChat => 'Ganira n\'itsinda ryawe, nko kuri WhatsApp';

  @override
  String get lockReason => 'Fungura DutyLink';

  @override
  String get lockTitle => 'DutyLink irafunze';

  @override
  String get lockBody =>
      'Koresha igikumwe cyawe, isura cyangwa ifunga rya ekarani ry\'iyi telefoni kugira ngo uyifungure.';

  @override
  String get lockUnlock => 'Fungura';

  @override
  String get lockNeedsScreenLock =>
      'Banza ushyire ifunga rya ekarani (PIN, igishushanyo cyangwa igikumwe) kuri iyi telefoni.';

  @override
  String get settingsPrivacy => 'Ibanga n\'umutekano';

  @override
  String get settingsAppLock => 'Gufunga porogaramu';

  @override
  String get settingsAppLockHelp =>
      'Saba igikumwe, isura cyangwa ifunga rya ekarani kugira ngo DutyLink ifunguke.';

  @override
  String get settingsLockAfter => 'Ifunge nyuma ya';

  @override
  String get lockAfterNow => 'Ako kanya';

  @override
  String get lockAfterMinute => 'Nyuma y\'umunota 1';

  @override
  String get lockAfter30 => 'Nyuma y\'iminota 30';

  @override
  String get settingsLockedChatsHelp =>
      'Kugira ngo ufunge ikiganiro, gifungure maze uhitemo Funga ikiganiro muri menu yacyo.';

  @override
  String get chatLock => 'Funga ikiganiro';

  @override
  String get chatUnlock => 'Fungura ikiganiro';

  @override
  String get chatLockedDone =>
      'Ikiganiro cyafunzwe. Ukibona mu Biganiro bifunze hejuru mu Biganiro.';

  @override
  String get chatUnlockedDone => 'Ikiganiro cyafunguwe.';

  @override
  String lockedChats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ibiganiro bifunze ($count)',
      one: 'Ibiganiro bifunze (1)',
    );
    return '$_temp0';
  }

  @override
  String get lockedChatsTitle => 'Ibiganiro bifunze';

  @override
  String get lockedChatsReason => 'Fungura ibiganiro bifunze';

  @override
  String get chatLockedBody => 'Iki kiganiro kirafunze.';

  @override
  String get chatDisappearing => 'Ubutumwa buzimira';

  @override
  String get disappearHelp =>
      'Ubutumwa bushya muri iki kiganiro buzimira ku bantu bose nyuma y\'igihe uhitamo.';

  @override
  String get disappearOff => 'Ntibikora';

  @override
  String get disappear24h => 'Amasaha 24';

  @override
  String get disappear7d => 'Iminsi 7';

  @override
  String get disappear90d => 'Iminsi 90';

  @override
  String get requestTypesNone =>
      'Nta rupapuro rurakorwa: abanyamuryango ntibashobora kohereza ubusabe kugeza ukoze rumwe.';

  @override
  String get requestTypeDelete => 'Siba uru rupapuro';

  @override
  String requestTypeDeleteTitle(String name) {
    return 'Gusiba \"$name\"?';
  }

  @override
  String get requestTypeDeleteBody =>
      'Abanyamuryango ntibazongera kurwohereza. Ubusabe bwamaze koherezwa bugumana ibisubizo byabwo.';

  @override
  String get statusNoKinds =>
      'Itsinda ryawe nta mpapuro z\'ubusabe rirashyiraho. Umuyobozi w\'itsinda ni we uzikora.';

  @override
  String get chatUnreadable =>
      'Ubu butumwa ntibushobora gusomerwa kuri iyi telefoni (bwafunzwe n\'urufunguzo rw\'indi telefoni).';

  @override
  String get chatEncrypted =>
      'Ubutumwa burinzwe kuva ku wohereje kugeza ku wakira. Nta muntu utari muri iki kiganiro, ndetse na DutyLink, ushobora kubusoma.';

  @override
  String get chatNotEncrypted =>
      'Ubutumwa ntiburarindwa kuva ku wohereje kugeza ku wakira: hari umuntu muri iki kiganiro ukoresha DutyLink ishaje.';

  @override
  String get settingsAppearance => 'Imigaragarire';

  @override
  String get settingsLook => 'Insanganyamatsiko';

  @override
  String get lookSystem => 'Nk\'uko telefoni imeze';

  @override
  String get lookLight => 'Urumuri';

  @override
  String get lookDark => 'Umwijima';

  @override
  String get settingsWallpaper => 'Ishusho y\'inyuma y\'ikiganiro';

  @override
  String get wallpaperPlain => 'Nta shusho';

  @override
  String get wallpaperSky => 'Ijuru';

  @override
  String get wallpaperMint => 'Icyatsi';

  @override
  String get wallpaperSand => 'Umucanga';

  @override
  String get wallpaperLavender => 'Isine';

  @override
  String get wallpaperSunset => 'Izuba rirenga';

  @override
  String get wallpaperDots => 'Utudomo';

  @override
  String get wallpaperNight => 'Ijoro';

  @override
  String get chatsSearch => 'Shakisha ibiganiro';

  @override
  String get chatFilterUnread => 'Bitarasomwa';

  @override
  String get requestFormsSend => 'Ohereza ubusabe';

  @override
  String get requestTypeDescription =>
      'Ibyo abanyamuryango bakwiye kumenya (si ngombwa)';

  @override
  String get requestTypeDescriptionHint =>
      'Urugero: ongeraho ifoto y\'icyemezo cya muganga.';

  @override
  String get requestTypeAsksDates => 'Saba iminsi (kuva – kugeza)';

  @override
  String get requestTypeAsksDatesHelp =>
      'Bihagarike ku busabe butareba iminsi, nk\'ibikoresho cyangwa inyandiko.';

  @override
  String get requestTypeNoDays => 'Nta minsi';

  @override
  String get requestTypeQuestions => 'Ibibazo';

  @override
  String get requestTypeQuestionsHelp =>
      'Abanyamuryango babisubiza bohereza ubusabe; ababwemeza babona ibisubizo.';

  @override
  String get requestTypeNoQuestions =>
      'Nta bibazo: abanyamuryango bongeraho icyitonderwa gusa.';

  @override
  String get questionAdd => 'Ongeraho ikibazo';

  @override
  String get questionNew => 'Ikibazo gishya';

  @override
  String get questionEdit => 'Hindura ikibazo';

  @override
  String get questionLabel => 'Ikibazo';

  @override
  String get questionLabelHint => 'Urugero: Uzaba uri he?';

  @override
  String get questionLabelRequired => 'Andika ikibazo.';

  @override
  String get questionTypeTitle => 'Ubwoko bw\'igisubizo';

  @override
  String get questionTypeText => 'Igisubizo kigufi';

  @override
  String get questionTypeLongText => 'Igisubizo kirekire';

  @override
  String get questionTypeNumber => 'Umubare';

  @override
  String get questionTypeDate => 'Itariki';

  @override
  String get questionTypeYesNo => 'Yego cyangwa oya';

  @override
  String get questionTypeChoice => 'Kimwe mu byo guhitamo';

  @override
  String get questionTypePhoto => 'Ifoto';

  @override
  String get questionRequired => 'Kigomba gusubizwa';

  @override
  String get questionOptions => 'Ibyo guhitamo, kimwe ku murongo';

  @override
  String get questionOptionsTooFew =>
      'Andika nibura ibintu bibiri bitandukanye byo guhitamo.';

  @override
  String get questionDone => 'Ndangije';

  @override
  String get questionMoveUp => 'Zamura';

  @override
  String get questionDelete => 'Kuraho ikibazo';

  @override
  String questionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ibibazo $count',
      one: 'Ikibazo 1',
      zero: 'Nta bibazo',
    );
    return '$_temp0';
  }

  @override
  String formAnswerMissing(String question) {
    return 'Subiza iki kibazo: $question';
  }

  @override
  String get formYes => 'Yego';

  @override
  String get formNo => 'Oya';

  @override
  String get formChooseDate => 'Hitamo itariki';

  @override
  String get formChoosePhoto => 'Hitamo ifoto';

  @override
  String get formPhotoChosen => 'Ifoto yongeweho';

  @override
  String get chatOnline => 'ari ku murongo';

  @override
  String get chatTypingShort => 'ari kwandika…';

  @override
  String chatLastSeenToday(String time) {
    return 'aheruka kuboneka uyu munsi saa $time';
  }

  @override
  String chatLastSeenYesterday(String time) {
    return 'aheruka kuboneka ejo saa $time';
  }

  @override
  String chatLastSeenOn(String date, String time) {
    return 'aheruka kuboneka $date saa $time';
  }

  @override
  String get settingsLastSeenOnline => 'Uheruka kuboneka n\'uri ku murongo';

  @override
  String get lastSeenWho => 'Ni nde ubona igihe nheruka kuboneka';

  @override
  String get onlineWho => 'Ni nde ubona igihe ndi ku murongo';

  @override
  String get seenEveryone => 'Bose';

  @override
  String get seenContacts => 'Abari muri nimero zanjye';

  @override
  String get seenNobody => 'Nta n\'umwe';

  @override
  String get onlineSameAsLastSeen => 'Kimwe n\'uheruka kuboneka';

  @override
  String get lastSeenNote =>
      'Nudasangiza igihe uheruka kuboneka n\'igihe uri ku murongo, nawe ntuzabona iby\'abandi.';

  @override
  String get settingsTyping => 'Erekana igihe ndi kwandika';

  @override
  String get settingsTypingHelp =>
      'Nibihagarikwa, abo muganira ntibazabona \"ari kwandika…\" igihe wandika.';

  @override
  String get questionTypeTime => 'Isaha';

  @override
  String get questionTypeMultiChoice => 'Byinshi mu byo guhitamo';

  @override
  String get questionTypeFullName => 'Amazina yose (yuzuzwa)';

  @override
  String get questionTypeMemberId => 'Umwirondoro w\'umunyamuryango (wuzuzwa)';

  @override
  String get questionTypePhone => 'Nimero ya telefoni (yuzuzwa)';

  @override
  String get questionTypeSection =>
      'Inyandiko y\'abanyamuryango (nta gisubizo)';

  @override
  String get questionAutoHelp =>
      'Byuzuzwa byikora bivuye ku mwirondoro w\'umunyamuryango.';

  @override
  String get questionSectionLabel => 'Inyandiko';

  @override
  String get formFromCommunity => 'Bivuye ku muryango';

  @override
  String get formFromCommunityHelp =>
      'Uru rupapuro rwakozwe n\'umuyobozi w\'umuryango. Ni wowe uhitamo urwemeza n\'uko rufunguye; umuryango nuhindura ibibazo byarwo, bihinduka no hano.';

  @override
  String get formPreview => 'Reba nk\'umunyamuryango';

  @override
  String get formPreviewNoSend => 'Iri ni igaragazwa gusa';

  @override
  String get formOpen => 'Rurafunguye';

  @override
  String get formOpenHelp => 'Abanyamuryango bashobora kuruzuza.';

  @override
  String get formClosedHelp =>
      'Rurafunze: abanyamuryango barabona ariko ntibashobora kuruzuza.';

  @override
  String get formClosed => 'Rwafunzwe n\'umuyobozi';

  @override
  String get formClosedTitle => 'Uru rupapuro rurafunze';

  @override
  String formClosedBody(String name) {
    return 'Umuyobozi yafunze \"$name\" by\'agateganyo. Uzongere ugerageze rufunguwe.';
  }

  @override
  String get formOk => 'Sawa';

  @override
  String get formChooseTime => 'Hitamo isaha';

  @override
  String formFeedbackCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ibisubizo $count',
      one: 'Igisubizo 1',
    );
    return '$_temp0';
  }

  @override
  String get formStatusWaiting => 'Bitegereje';

  @override
  String get formStatusReceived => 'Byakiriwe, bitegereje igisubizo';

  @override
  String get formStatusConfirmed => 'Byemejwe';

  @override
  String get formStatusRejected => 'Byanzwe';

  @override
  String get formConfirm => 'Emeza';

  @override
  String get formConfirmTitle => 'Kwemeza ubu busabe?';

  @override
  String formConfirmBody(String name) {
    return 'Amakuru ari kuri uru rupapuro aremejwe. $name azabona ko ubusabe bwe bwemejwe.';
  }

  @override
  String get formConfirmedDone => 'Byemejwe. Umunyamuryango yamenyeshejwe.';

  @override
  String get formReject => 'Wanga';

  @override
  String get formRejectTitle => 'Kwanga ubu busabe?';

  @override
  String formRejectBody(String name) {
    return 'Andika impamvu. $name azayisoma.';
  }

  @override
  String get formRejectReason => 'Impamvu y\'ukwanga';

  @override
  String get formSaveAndSend => 'Bika wohereze';

  @override
  String get formRejectedDone =>
      'Byanzwe. Umunyamuryango arasoma impamvu yawe.';

  @override
  String formRejectedBecause(String reason) {
    return 'Byanzwe: $reason';
  }

  @override
  String get formReceived => 'Byakiriwe';

  @override
  String get formReceivedTitle => 'Kwerekana ko byakiriwe?';

  @override
  String formReceivedBody(String name) {
    return '$name azabona ko ubusabe bwageze kandi butegereje igisubizo cyawe. Ushobora kohereza igisubizo nyuma.';
  }

  @override
  String get formReceivedDone => 'Byerekanywe ko byakiriwe.';

  @override
  String get formFeedback => 'Igisubizo';

  @override
  String get formFeedbackTitle => 'Ohereza igisubizo';

  @override
  String formFeedbackBody(String name) {
    return '$name azagisoma munsi y\'ubusabe.';
  }

  @override
  String get formFeedbackSent => 'Igisubizo cyoherejwe.';

  @override
  String get formFeedbackHeading => 'Ibisubizo';

  @override
  String get formSend => 'Ohereza';

  @override
  String get formWriteSomething => 'Banza wandike ikintu.';

  @override
  String formSentOn(String date) {
    return 'Byoherejwe $date';
  }

  @override
  String get formDays => 'Iminsi';

  @override
  String get formEndedDone => 'Byarangiye.';

  @override
  String get formResponsesHelp =>
      'Kanda ku rupapuro rwuzuye urusome, hanyuma wemeze, wange, werekane ko rwakiriwe cyangwa wohereze igisubizo.';

  @override
  String get formsTitle => 'Impapuro';

  @override
  String get formsManage => 'Cunga';

  @override
  String get formsFill => 'Kuzuza';

  @override
  String get formsMine => 'Ubusabe bwanjye';

  @override
  String get formsResponses => 'Ibyuzujwe';

  @override
  String get libraryNewForm => 'Urupapuro';

  @override
  String get libraryNewFormHelp =>
      'Ibibazo abanyamuryango buzuza; buri tsinda ryatoranyijwe ribona kopi yaryo, icungwa n\'umuyobozi waryo.';

  @override
  String get libraryFormHelp =>
      'Kora urupapuro rimwe uruhe amatsinda uhisemo. Buri muyobozi w\'itsinda ahitamo urwemeza kandi ashobora kurufunga; impinduka ukoze ku bibazo zigera kuri buri kopi.';

  @override
  String get libraryFormSent =>
      'Urupapuro rwakozwe. Amatsinda yatoranyijwe yararubonye.';

  @override
  String get libraryFormKind => 'Urupapuro';

  @override
  String get readyTitle => 'Biteguye gushyirwa muri gahunda';

  @override
  String get readyHelp =>
      'Hagarika umunyamuryango nta wuzashobora kumushyira muri gahunda, n\'intoki cyangwa byikora, kugeza wongeye kumukomorera.';

  @override
  String readyCount(int ready, int total) {
    return '$ready kuri $total biteguye';
  }

  @override
  String get readyAllOn => 'Bose bakore';

  @override
  String get readyAllOff => 'Bose bahagarare';

  @override
  String get readyOn => 'Ariteguye';

  @override
  String get readyOff => 'Ntashyirwa muri gahunda';

  @override
  String notifRequestReceived(String form) {
    return 'Ubusabe bwawe \"$form\" bwakiriwe. Tegereza igisubizo.';
  }

  @override
  String notifRequestFeedback(String name, String form, String body) {
    return '$name yasubije kuri \"$form\": $body';
  }

  @override
  String get chatPinMessage => 'Shyira hejuru';

  @override
  String get chatUnpinMessage => 'Kura hejuru';

  @override
  String get chatPinHowLong => 'Gishyirwa hejuru igihe kingana iki?';

  @override
  String get chatPin30d => 'Iminsi 30';

  @override
  String get chatPinned => 'Ubutumwa bwashyizwe hejuru';

  @override
  String chatPinnedCount(int n, int total) {
    return 'Ubutumwa bwashyizwe hejuru $n kuri $total';
  }

  @override
  String get chatPinChat => 'Shyira ikiganiro hejuru';

  @override
  String get chatUnpinChat => 'Kura ikiganiro hejuru';

  @override
  String lockAfterMinutes(int n) {
    return 'Nyuma y\'iminota $n';
  }

  @override
  String get lockAfterHour => 'Nyuma y\'isaha 1';

  @override
  String get lockAfterIdleHelp => 'iyo uyivuyemo cyangwa utayikoraho';

  @override
  String get notificationsDeleteAll => 'Siba byose';

  @override
  String get notificationsDeleteAllTitle => 'Gusiba imenyesha ryose?';

  @override
  String get notificationsDeleteAllBody =>
      'Arasibwa kuri uru rutonde. Kurura rimwe ujya ibumoso kugira ngo usibe iryo gusa.';

  @override
  String get announceDeleteTitle => 'Gusiba iri tangazo?';

  @override
  String get announceDeleteBody =>
      'Rirasibwa kuri bose. Kopi zamaze koherezwa mu matsinda ziguma.';

  @override
  String get taskHide => 'Kuraho';

  @override
  String taskHideTitle(String title) {
    return 'Gukura \"$title\" ku rutonde rwawe?';
  }

  @override
  String get taskHideBody =>
      'Urutonde rwawe gusa ni rwo ruhinduka; uwatanze umukoro agumana byose.';

  @override
  String get homeCommunityAdmin => 'Imiryango nyobora';

  @override
  String get homeManageGroups => 'Amatsinda';

  @override
  String get homeManageGroupAdmins => 'Abayobozi b\'amatsinda';

  @override
  String get homeCommunityTasks => 'Imikoro yahawe amatsinda';

  @override
  String get homeCommunityDuties => 'Inshingano n\'imyanya';

  @override
  String get homeCommunityForms => 'Impapuro zahawe amatsinda';

  @override
  String get libraryTasksTitle => 'Imikoro yahawe amatsinda';

  @override
  String get libraryFormsTitle => 'Impapuro zahawe amatsinda';

  @override
  String get questionTypeFile => 'Ometseho dosiye';

  @override
  String get questionTypeFirstName => 'Izina ry\'irikirisitu';

  @override
  String get questionTypeLastName => 'Izina ry\'umuryango';

  @override
  String get partTitle => 'Umutwe';

  @override
  String get partFullName => 'Amazina yose';

  @override
  String get partUserId => 'Umwirondoro';

  @override
  String get partPhone => 'Telefoni';

  @override
  String get partMessage => 'Ubutumwa';

  @override
  String get partImage => 'Ometseho ifoto';

  @override
  String get partFile => 'Ometseho dosiye';

  @override
  String get formParts => 'Ibice by\'urupapuro';

  @override
  String get formPartsHelp =>
      'Hitamo ibyo urupapuro rwawe rukeneye; ushobora kongeraho ibibazo byawe hepfo no guhindura byose nyuma.';

  @override
  String get formChooseFile => 'Hitamo dosiye';

  @override
  String get formFileTooBig => 'Dosiye ni nini cyane (MB 10 ntarengwa).';

  @override
  String get formFileNotOpened => 'Dosiye ntiyashoboye gufunguka.';

  @override
  String get formEdit => 'Hindura';

  @override
  String get formDisable => 'Funga urupapuro';

  @override
  String get formEnable => 'Fungura urupapuro';

  @override
  String get registerTitle => 'Fungura konti yawe';

  @override
  String get registerBody =>
      'Amazina yawe yose, nimero yawe ya telefoni n\'imeyili yawe. Twohereza kode kuri imeyili kugira ngo twemeze konti. Abantu bakubona kuri DutyLink bakoresheje nimero yawe.';

  @override
  String get registerName => 'Amazina yose';

  @override
  String get registerNameRequired => 'Andika amazina yawe yose.';

  @override
  String get registerSubmit => 'Fungura konti';

  @override
  String get registerHaveAccount => 'Nsanzwe mfite konti';

  @override
  String get authPassword => 'Ijambo ry\'ibanga';

  @override
  String get authPasswordConfirm => 'Ongera wandike ijambo ry\'ibanga';

  @override
  String authPasswordShort(int n) {
    return 'Nibura inyuguti $n.';
  }

  @override
  String get authPasswordsDiffer => 'Amagambo y\'ibanga yombi ntasa.';

  @override
  String get authShowPassword => 'Erekana ijambo ry\'ibanga';

  @override
  String get authAlreadyRegistered =>
      'Iyi imeyili isanzwe ifite konti. Injira aho kuyifungura.';

  @override
  String get authWeakPassword =>
      'Iri jambo ry\'ibanga ryoroshye cyane. Hitamo irirerire.';

  @override
  String get loginTitle => 'Injira';

  @override
  String get loginBody =>
      'Ukoresheje nimero yawe ya telefoni (cyangwa imeyili yawe) n\'ijambo ry\'ibanga.';

  @override
  String get loginSubmit => 'Injira';

  @override
  String get loginForgot => 'Wibagiwe ijambo ry\'ibanga?';

  @override
  String get loginWithCode => 'Injira ukoresheje kode';

  @override
  String get loginNoAccount => 'Fungura konti';

  @override
  String get authForgotTitle => 'Ijambo ry\'ibanga ryibagiranye';

  @override
  String get authForgotBody =>
      'Andika imeyili ya konti yawe. Tuyoherezaho kode; nyuma yayo, uhitamo ijambo ry\'ibanga rishya.';

  @override
  String get setPasswordTitle => 'Hitamo ijambo ry\'ibanga';

  @override
  String get setPasswordBody =>
      'Winjira ukoresheje nimero yawe n\'iri jambo ry\'ibanga.';

  @override
  String get setPasswordSave => 'Bika ijambo ry\'ibanga';

  @override
  String get passwordSaved => 'Ijambo ry\'ibanga ryabitswe.';

  @override
  String get settingsPassword => 'Ijambo ry\'ibanga';

  @override
  String get settingsPasswordHelp =>
      'Shyiraho cyangwa uhindure ijambo ry\'ibanga winjiriraho';

  @override
  String get authEmail => 'Imeyili';

  @override
  String get authEmailInvalid => 'Andika imeyili nyayo.';

  @override
  String get loginUseEmail => 'Koresha imeyili yanjye';

  @override
  String get loginUsePhone => 'Koresha nimero yanjye ya telefoni';

  @override
  String otpSentToEmail(String email) {
    return 'Twohereje kode y\'imibare 6 kuri $email. Niba utayibona mu butumwa bwinjiye, reba muri Spam.';
  }

  @override
  String get otpChangeEmail => 'Hindura imeyili';

  @override
  String get addPhoneTitle => 'Nimero yawe ya telefoni';

  @override
  String get addPhoneBody =>
      'Abafite nimero yawe bakubona kuri DutyLink bayikoresheje, nk\'uko bigenda kuri WhatsApp. Ni nayo winjiriraho hamwe n\'ijambo ry\'ibanga.';

  @override
  String get addPhoneSave => 'Bika nimero';

  @override
  String get authPhoneTaken =>
      'Iyi nimero isanzwe ifite konti. Yinjiriraho, cyangwa wandike indi nimero.';

  @override
  String get authEmailNotConfirmed =>
      'Banza wemeze imeyili yawe, ukoresheje kode twayoherejeho.';
}
