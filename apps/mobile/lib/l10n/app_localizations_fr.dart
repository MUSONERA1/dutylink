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
  String get tabSettings => 'Paramètres';

  @override
  String get apiChecking => 'Vérification de l\'API…';

  @override
  String get apiConnected => 'API connectée';

  @override
  String get apiUnreachable => 'API injoignable';

  @override
  String get apiRetry => 'Réessayer';

  @override
  String get notConfiguredTitle => 'Supabase n\'est pas configuré';

  @override
  String get notConfiguredBody =>
      'Copiez env.example.json vers env.json, indiquez l\'URL du projet et la clé anon, puis lancez avec --dart-define-from-file=env.json.';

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
  String get phoneNumber => 'Numéro de téléphone';

  @override
  String get phoneContinue => 'Envoyer le code';

  @override
  String get phoneInvalid => 'Entrez un numéro valide pour le pays choisi.';

  @override
  String get phoneSearchCountry => 'Rechercher un pays';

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
      'L\'envoi des codes n\'est pas encore configuré pour ce projet.';

  @override
  String get authNetwork =>
      'Impossible de joindre le serveur. Vérifiez votre connexion internet.';

  @override
  String get authInvalidLogin => 'Le numéro ou le mot de passe est incorrect.';

  @override
  String get authGeneric => 'Une erreur est survenue. Veuillez réessayer.';

  @override
  String get profileTitle => 'Créez votre profil';

  @override
  String get profileEditTitle => 'Modifier le profil';

  @override
  String get profileName => 'Votre nom';

  @override
  String get profileAbout => 'À propos (facultatif)';

  @override
  String get profileAddPhoto => 'Ajouter une photo';

  @override
  String get profileChangePhoto => 'Changer la photo';

  @override
  String get profileSave => 'Continuer';

  @override
  String get profileSaveEdit => 'Enregistrer';

  @override
  String get profileNameRequired => 'Veuillez saisir votre nom.';

  @override
  String get profileSaved => 'Profil enregistré';

  @override
  String get contactsTitle => 'Contacts';

  @override
  String get contactsBody =>
      'DutyLink peut vérifier vos contacts pour montrer qui utilise déjà l\'application. Les numéros servent uniquement à cette vérification et ne sont jamais conservés.';

  @override
  String get contactsAllow => 'Autoriser l\'accès aux contacts';

  @override
  String get contactsSkip => 'Pas maintenant';

  @override
  String get contactsOnTitle => 'Contacts sur DutyLink';

  @override
  String get contactsEmpty =>
      'Aucun de vos contacts n\'est encore sur DutyLink.';

  @override
  String get contactsNoPermission =>
      'Autorisez l\'accès à vos contacts pour voir qui est sur DutyLink.';

  @override
  String get contactsRefresh => 'Actualiser';

  @override
  String get contactsFailed =>
      'Impossible de vérifier vos contacts. Réessayez.';

  @override
  String get contactsBlock => 'Bloquer';

  @override
  String contactsBlocked(String name) {
    return '$name a été bloqué';
  }

  @override
  String get settingsEditProfile => 'Modifier le profil';

  @override
  String get settingsContacts => 'Contacts sur DutyLink';

  @override
  String get settingsBlocked => 'Utilisateurs bloqués';

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get settingsLanguageValue => 'Français';

  @override
  String get settingsPush => 'Notifications push';

  @override
  String get settingsPushDev =>
      'Mode développement (Firebase n\'est pas configuré)';

  @override
  String get settingsSignOut => 'Se déconnecter';

  @override
  String get settingsDelete => 'Supprimer le compte';

  @override
  String get settingsDeleteTitle => 'Supprimer votre compte ?';

  @override
  String get settingsDeleteBody =>
      'Votre nom, votre photo et votre numéro sont supprimés. Vos anciennes gardes restent dans vos groupes sous « Ancien membre ». Action irréversible.';

  @override
  String get settingsDeleteConfirm => 'Supprimer';

  @override
  String get settingsDeleteFailed =>
      'Impossible de supprimer le compte. Réessayez.';

  @override
  String get blockedTitle => 'Utilisateurs bloqués';

  @override
  String get blockedEmpty => 'Vous n\'avez bloqué personne.';

  @override
  String get unblock => 'Débloquer';

  @override
  String get splashRetry => 'Réessayer';

  @override
  String get splashFailed => 'Impossible de charger votre compte.';

  @override
  String get devSignInTitle =>
      'Connexion développeur (versions de test uniquement)';

  @override
  String get devEmail => 'E-mail';

  @override
  String get devPassword => 'Mot de passe';

  @override
  String get devSignIn => 'Se connecter';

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
  String get groupsNew => 'Nouveau groupe';

  @override
  String get groupsJoinWithLink => 'Rejoindre un groupe (QR code ou lien)';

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
  String get createGroupTitle => 'Nouveau groupe';

  @override
  String get groupName => 'Nom du groupe';

  @override
  String get groupDescription => 'Description (facultative)';

  @override
  String get groupTimezone => 'Fuseau horaire';

  @override
  String get groupCreate => 'Créer le groupe';

  @override
  String get groupNameRequired => 'Veuillez saisir un nom de groupe.';

  @override
  String get groupAddPhoto => 'Ajouter une photo de groupe';

  @override
  String groupMembers(int count) {
    return 'Membres ($count)';
  }

  @override
  String get groupAdminLabel => 'Administrateur';

  @override
  String get groupInviteLink => 'Lien d\'invitation / QR code';

  @override
  String get groupLeave => 'Quitter le groupe';

  @override
  String get groupLeaveTitle => 'Quitter ce groupe ?';

  @override
  String get groupLeaveBody =>
      'Vous n\'aurez plus accès à ses plannings ni à sa discussion.';

  @override
  String get groupLeaveConfirm => 'Quitter';

  @override
  String get groupAdminMustTransfer =>
      'Vous êtes l\'administrateur. Nommez un autre membre administrateur avant de partir.';

  @override
  String groupTransferTitle(String name) {
    return 'Nommer $name administrateur ?';
  }

  @override
  String get groupTransferBody =>
      'Cette personne gérera le groupe. Vous restez membre.';

  @override
  String get groupTransferConfirm => 'Nommer administrateur';

  @override
  String get groupRemoveMember => 'Retirer du groupe';

  @override
  String groupRemoveTitle(String name) {
    return 'Retirer $name ?';
  }

  @override
  String get groupRemoveBody =>
      'Cette personne perd immédiatement l\'accès au groupe.';

  @override
  String get groupRemoveConfirm => 'Retirer';

  @override
  String get inviteTitle => 'Inviter depuis les contacts';

  @override
  String get inviteNone =>
      'Aucun de vos contacts sur DutyLink ne peut être invité pour le moment.';

  @override
  String inviteSend(int count) {
    return 'Inviter ($count)';
  }

  @override
  String inviteSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invitations envoyées',
      one: '1 invitation envoyée',
    );
    return '$_temp0';
  }

  @override
  String get inviteNoneSent => 'Aucune invitation envoyée.';

  @override
  String get linkTitle => 'Lien d\'invitation';

  @override
  String get linkBody =>
      'Toute personne ayant ce lien peut demander à rejoindre. Vous acceptez chaque demande.';

  @override
  String get linkCreate => 'Créer un lien';

  @override
  String get linkNew => 'Nouveau lien (l\'ancien ne fonctionnera plus)';

  @override
  String get linkRevoke => 'Révoquer le lien';

  @override
  String get linkCopy => 'Copier le lien';

  @override
  String get linkCopied => 'Lien copié';

  @override
  String get linkNone => 'Aucun lien actif.';

  @override
  String get requestsTitle => 'Demandes d\'adhésion';

  @override
  String get requestsEmpty => 'Aucune demande en attente.';

  @override
  String get approve => 'Approuver';

  @override
  String get reject => 'Refuser';

  @override
  String get invitationsTitle => 'Invitations';

  @override
  String get invitationsEmpty => 'Vous n\'avez aucune invitation en attente.';

  @override
  String invitationFrom(String name) {
    return '$name vous a invité';
  }

  @override
  String invitationExpires(String date) {
    return 'Expire le $date';
  }

  @override
  String get accept => 'Accepter';

  @override
  String get decline => 'Décliner';

  @override
  String get joinTitle => 'Rejoindre un groupe';

  @override
  String get joinBody =>
      'Demandez à l\'administrateur du groupe son QR code ou son lien d\'invitation. Rejoindre est une demande : vous entrez une fois qu\'il l\'accepte.';

  @override
  String get joinField => 'Lien d\'invitation';

  @override
  String get joinSend => 'Envoyer ma demande';

  @override
  String get joinInvalid => 'Ce lien n\'est pas valide.';

  @override
  String get permManageMembers =>
      'Peut ajouter, retirer et classer les membres';

  @override
  String get permManageRoles =>
      'Peut créer et attribuer des rôles de responsable';

  @override
  String get permManageDuties => 'Peut créer les gardes, postes et quarts';

  @override
  String get permSchedule => 'Peut préparer et partager les plannings';

  @override
  String get permManageTasks => 'Peut créer et attribuer des tâches';

  @override
  String get permHandleRequests =>
      'Peut approuver les demandes de maladie, de pause et d\'échange';

  @override
  String get permViewStats => 'Peut voir les statistiques des membres';

  @override
  String get permJointSchedule =>
      'Peut organiser des gardes communes avec d\'autres groupes';

  @override
  String get permManageGroupSettings =>
      'Peut modifier les paramètres du groupe';

  @override
  String get rolesTitle => 'Responsables et rôles';

  @override
  String get rolesEmpty =>
      'Aucun rôle de responsable. Créez-en un, par exemple Responsable 1 pour le planificateur.';

  @override
  String get roleNew => 'Nouveau rôle';

  @override
  String get roleEdit => 'Modifier le rôle';

  @override
  String get roleName => 'Nom du rôle (par exemple Responsable 1)';

  @override
  String get roleNameRequired => 'Veuillez saisir un nom de rôle.';

  @override
  String get roleRank => 'Rang (1 est le plus élevé)';

  @override
  String get roleRankInvalid => 'Le rang doit être un nombre de 1 à 99.';

  @override
  String get roleResponsibilities => 'Responsabilités';

  @override
  String get roleSave => 'Enregistrer le rôle';

  @override
  String get roleDelete => 'Supprimer le rôle';

  @override
  String roleDeleteTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get roleDeleteBody =>
      'Les personnes ayant ce rôle redeviennent membres simples et perdent ses responsabilités immédiatement.';

  @override
  String roleMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes',
      one: '1 personne',
      zero: 'Personne',
    );
    return '$_temp0';
  }

  @override
  String roleRankLabel(int rank) {
    return 'Rang $rank';
  }

  @override
  String roleResponsibilityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count responsabilités',
      one: '1 responsabilité',
      zero: 'Aucune responsabilité',
    );
    return '$_temp0';
  }

  @override
  String get memberSetRole => 'Rôle et rang';

  @override
  String get memberRole => 'Rôle de responsable';

  @override
  String get memberNoRole => 'Aucun rôle (membre simple)';

  @override
  String get memberRankTitle => 'Grade ou titre (par exemple Sergent)';

  @override
  String get memberTags =>
      'Qualifications, séparées par des virgules (par exemple Armé, Chauffeur)';

  @override
  String get memberSave => 'Enregistrer';

  @override
  String get memberSaved => 'Enregistré';

  @override
  String get settingsGroupTitle => 'Paramètres du groupe';

  @override
  String get settingsGroupMenu => 'Paramètres du groupe';

  @override
  String get settingsAdminsOnlyChat =>
      'Seuls l\'administrateur et les responsables peuvent envoyer des messages';

  @override
  String get settingsSave => 'Enregistrer les paramètres';

  @override
  String get settingsSaved => 'Paramètres enregistrés';

  @override
  String get soonBadge => 'Bientôt';

  @override
  String get comingSoonTitle => 'Bientôt disponible';

  @override
  String get comingSoonBody =>
      'Cette partie de DutyLink arrive dans une prochaine étape.';

  @override
  String get tileDuties => 'Gardes';

  @override
  String get tileSchedules => 'Plannings';

  @override
  String get tileTasks => 'Tâches';

  @override
  String get tileRequests => 'Demandes';

  @override
  String get tileStats => 'Statistiques';

  @override
  String get tileDirectory => 'Annuaire';

  @override
  String get tileAddGroup => 'Ajouter un groupe';

  @override
  String get tileLinkGroup => 'Lier un groupe existant';

  @override
  String get tileCoAdmins => 'Administrateurs de la communauté';

  @override
  String get tileCommunitySettings => 'Paramètres de la communauté';

  @override
  String get tileArchive => 'Archiver la communauté';

  @override
  String get communitiesEmpty =>
      'Vous ne faites partie d\'aucune communauté. Créez-en une pour votre organisation.';

  @override
  String get communityNew => 'Nouvelle communauté';

  @override
  String get communityName => 'Nom de la communauté';

  @override
  String get communityDescription => 'Description (facultative)';

  @override
  String get communityNameRequired => 'Veuillez saisir un nom de communauté.';

  @override
  String get communityCreate => 'Créer la communauté';

  @override
  String get communityAdminLabel => 'Administrateur de la communauté';

  @override
  String get communityArchivedLabel => 'Archivée';

  @override
  String communityGroupsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groupes',
      one: '1 groupe',
    );
    return '$_temp0';
  }

  @override
  String communityPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes',
      one: '1 personne',
    );
    return '$_temp0';
  }

  @override
  String get communitySettingsTitle => 'Paramètres de la communauté';

  @override
  String get communitySaved => 'Enregistré';

  @override
  String communityArchiveTitle(String name) {
    return 'Archiver $name ?';
  }

  @override
  String get communityArchiveBody =>
      'Elle passe en lecture seule. Impossible d\'annuler ici.';

  @override
  String get communityArchiveConfirm => 'Archiver';

  @override
  String get communityGroupsTitle => 'Groupes';

  @override
  String get notAMember => 'Non membre';

  @override
  String groupAdminName(String name) {
    return 'Administrateur : $name';
  }

  @override
  String get changeAdmin => 'Changer d\'administrateur';

  @override
  String get removeFromCommunity => 'Retirer de la communauté';

  @override
  String removeFromCommunityTitle(String name) {
    return 'Retirer $name de la communauté ?';
  }

  @override
  String get removeFromCommunityBody =>
      'Le groupe garde ses membres et devient indépendant.';

  @override
  String get adminChangeRequested =>
      'Demande envoyée. Le nouvel administrateur doit accepter.';

  @override
  String get directoryTitle => 'Annuaire';

  @override
  String get directorySearch => 'Rechercher des personnes';

  @override
  String get directoryEmpty => 'Personne trouvée.';

  @override
  String get addGroupTitle => 'Ajouter un groupe';

  @override
  String get addGroupAdmin => 'Administrateur du groupe';

  @override
  String get addGroupAdminSelf => 'Moi (je gère le groupe)';

  @override
  String get addGroupAdminNote =>
      'La personne choisie doit accepter. En attendant, c\'est vous qui gérez le groupe.';

  @override
  String get pickPersonTitle => 'Choisir une personne';

  @override
  String get linksTitle => 'Lier un groupe existant';

  @override
  String get linkCodeTitle => 'Code de la communauté';

  @override
  String get linkCodeBody =>
      'Donnez ce code à l\'administrateur d\'un groupe. Il le saisit dans son groupe pour demander à rejoindre.';

  @override
  String get linkInviteTitle => 'Inviter un groupe';

  @override
  String get linkInviteBody =>
      'Saisissez le code d\'invitation du groupe (sur l\'écran « Lien d\'invitation » du groupe).';

  @override
  String get linkInviteField => 'Code d\'invitation du groupe';

  @override
  String get linkInviteSend => 'Envoyer l\'invitation';

  @override
  String get linkInviteSent =>
      'Invitation envoyée. L\'administrateur du groupe doit accepter.';

  @override
  String get linkRequestsTitle => 'Demandes des groupes';

  @override
  String get linkRequestsEmpty => 'Aucune demande en attente.';

  @override
  String linkRequestFrom(String name) {
    return '$name souhaite rejoindre';
  }

  @override
  String linkInvitedGroup(String name) {
    return '$name (invité)';
  }

  @override
  String get coAdminsTitle => 'Administrateurs de la communauté';

  @override
  String get coAdminCreator => 'Créateur';

  @override
  String get coAdminAdd => 'Ajouter un administrateur';

  @override
  String get coAdminRemove => 'Retirer l\'administrateur';

  @override
  String partOfCommunity(String name) {
    return 'Membre de $name';
  }

  @override
  String get leaveCommunity => 'Quitter la communauté';

  @override
  String leaveCommunityTitle(String name) {
    return 'Quitter $name ?';
  }

  @override
  String get leaveCommunityBody =>
      'Votre groupe devient indépendant. Rien n\'est supprimé.';

  @override
  String get joinCommunity => 'Rejoindre une communauté';

  @override
  String get joinCommunityBody =>
      'Saisissez le code que l\'administrateur de la communauté vous a donné. Il examinera votre demande.';

  @override
  String get joinCommunityField => 'Code de la communauté';

  @override
  String get joinCommunitySend => 'Envoyer la demande';

  @override
  String get joinCommunitySent =>
      'Demande envoyée. L\'administrateur de la communauté va l\'examiner.';

  @override
  String get invitationsAdminRequests => 'Demandes d\'administration de groupe';

  @override
  String get invitationsCommunityInvites => 'Invitations de communautés';

  @override
  String assignmentTitle(String group) {
    return 'Administrateur de $group';
  }

  @override
  String assignmentBody(String name, String community) {
    return '$name vous demande d\'administrer ce groupe dans $community.';
  }

  @override
  String communityInviteBody(String community) {
    return '$community a invité votre groupe à rejoindre.';
  }

  @override
  String get errorNotFound => 'Introuvable.';

  @override
  String get save => 'Enregistrer';

  @override
  String get delete => 'Supprimer';

  @override
  String get dutyNew => 'Nouvelle garde';

  @override
  String get dutyEdit => 'Modifier la garde';

  @override
  String get dutyDelete => 'Supprimer la garde';

  @override
  String get dutyName => 'Nom de la garde';

  @override
  String get dutyNameRequired => 'Saisissez un nom pour la garde.';

  @override
  String get dutyDescription => 'Description (facultative)';

  @override
  String get dutyColor => 'Couleur';

  @override
  String get dutyDisabled => 'En pause';

  @override
  String get dutyJoint => 'Commune';

  @override
  String dutyPostCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count postes',
      one: '1 poste',
      zero: 'Aucun poste',
    );
    return '$_temp0';
  }

  @override
  String get dutiesEmpty => 'Aucune garde n\'a encore été créée.';

  @override
  String get dutiesEmptyAdmin =>
      'Aucune garde. Créez une garde (par exemple « Sécurité du poste »), puis ajoutez une fois ses postes et quarts. Chaque planning les réutilise.';

  @override
  String dutyDeleteTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get dutyDeleteBody =>
      'La garde, ses postes et ses quarts sont supprimés. Mettez-la en pause si vous pourriez en avoir encore besoin.';

  @override
  String get postNew => 'Nouveau poste';

  @override
  String get postEdit => 'Modifier le poste';

  @override
  String get postName => 'Nom du poste';

  @override
  String get postNameRequired => 'Saisissez un nom pour le poste.';

  @override
  String get postsEmpty => 'Cette garde n\'a pas encore de postes.';

  @override
  String get postsEmptyAdmin =>
      'Aucun poste. Ajoutez un poste, par exemple « Entrée principale », puis donnez-lui des quarts.';

  @override
  String postDeleteTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get postDeleteBody => 'Le poste et ses quarts sont supprimés.';

  @override
  String get shiftsTitle => 'Quarts';

  @override
  String get shiftsNone => 'Aucun quart.';

  @override
  String get shiftNew => 'Ajouter un quart';

  @override
  String get shiftEdit => 'Modifier le quart';

  @override
  String get shiftName => 'Nom du quart';

  @override
  String get shiftNameRequired => 'Saisissez un nom pour le quart.';

  @override
  String get shiftStart => 'Début';

  @override
  String get shiftEnd => 'Fin';

  @override
  String get shiftEndsNextDay => '(finit le lendemain)';

  @override
  String get shiftTimesEqual =>
      'Les heures de début et de fin doivent être différentes.';

  @override
  String get shiftManpower => 'Nombre de personnes';

  @override
  String shiftPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes',
      one: '1 personne',
    );
    return '$_temp0';
  }

  @override
  String shiftDeleteTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get shiftDeleteBody => 'Le quart est retiré de ce poste.';

  @override
  String get routineRepeat => 'Répéter';

  @override
  String get routineDaily => 'Chaque jour';

  @override
  String get routineWeekly => 'Chaque semaine';

  @override
  String get routineMonthly => 'Chaque mois';

  @override
  String get routineEvery => 'Tous les';

  @override
  String get routineDays => 'jour(s)';

  @override
  String get routineWeeks => 'semaine(s)';

  @override
  String get routineMonths => 'mois';

  @override
  String get routineFewer => 'Moins';

  @override
  String get routineMore => 'Plus';

  @override
  String get routineMonthDays => 'Jour du mois';

  @override
  String get routineMonthWeekday => 'Jour de la semaine';

  @override
  String get routineLastDay => 'dernier jour';

  @override
  String get routineStarts => 'Commence le';

  @override
  String get routineEnds => 'Se termine le';

  @override
  String get routineNoEnd => 'Sans date de fin';

  @override
  String get routineSkipDates => 'Ignorer ces dates (jours fériés)';

  @override
  String get routineAddSkipDate => 'Ajouter une date';

  @override
  String get routineNextDates => 'Prochaines dates :';

  @override
  String get routineNoDates => 'Aucune date sur cette période.';

  @override
  String routineUnitDay(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Tous les $n jours',
      one: 'Chaque jour',
    );
    return '$_temp0';
  }

  @override
  String routineUnitWeek(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Toutes les $n semaines',
      one: 'Chaque semaine',
    );
    return '$_temp0';
  }

  @override
  String routineUnitMonth(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Tous les $n mois',
      one: 'Chaque mois',
    );
    return '$_temp0';
  }

  @override
  String routineOnDays(String base, String days) {
    return '$base le $days';
  }

  @override
  String routineOnDayOfMonth(String base, String days) {
    return '$base le jour $days';
  }

  @override
  String routineOnNth(String base, String days) {
    return '$base le $days';
  }

  @override
  String routinePosition(String pos) {
    String _temp0 = intl.Intl.selectLogic(pos, {
      'p1': 'premier',
      'p2': 'deuxième',
      'p3': 'troisième',
      'p4': 'quatrième',
      'p5': 'cinquième',
      'm1': 'dernier',
      'm2': 'avant-dernier',
      'm3': 'antépénultième',
      'm4': 'quatrième avant la fin',
      'm5': 'cinquième avant la fin',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get schedulesDrafts => 'Brouillons';

  @override
  String get schedulesShared => 'Partagés';

  @override
  String get schedulesArchived => 'Archivés';

  @override
  String get schedulesEmpty => 'Rien ici pour le moment.';

  @override
  String get scheduleNew => 'Nouveau planning';

  @override
  String get scheduleName => 'Nom du planning (facultatif)';

  @override
  String get scheduleChooseDuties => 'Quelles gardes ?';

  @override
  String get scheduleChooseDuty => 'Choisissez au moins une garde.';

  @override
  String get scheduleNoDuties =>
      'Créez d\'abord une garde avec ses postes et quarts. Le planning est construit à partir d\'eux.';

  @override
  String get scheduleStartDate => 'Date de début';

  @override
  String get scheduleCreate => 'Créer le planning';

  @override
  String get periodWeek => 'Semaine du';

  @override
  String get periodDay => 'Jour';

  @override
  String scheduleEditing(String name) {
    return 'en cours de modification par $name';
  }

  @override
  String get scheduleDelete => 'Supprimer le brouillon';

  @override
  String scheduleDeleteTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get scheduleDeleteBody =>
      'Le brouillon et tout ce qui y est affecté sont supprimés. Action irréversible.';

  @override
  String get scheduleArchive => 'Archiver';

  @override
  String scheduleArchiveTitle(String name) {
    return 'Archiver $name ?';
  }

  @override
  String get scheduleArchiveBody =>
      'Il passe dans l\'onglet Archivés et ne peut plus être modifié.';

  @override
  String get boardUndo => 'Annuler';

  @override
  String get boardRedo => 'Rétablir';

  @override
  String get boardSaveDraft => 'Enregistrer le brouillon';

  @override
  String boardFilled(int filled, int total) {
    return '$filled sur $total pourvues';
  }

  @override
  String get boardOpenSlot => 'Libre';

  @override
  String get boardNoSlots =>
      'Les gardes choisies n\'ont pas de quarts ces jours-là.';

  @override
  String boardReadOnly(String name) {
    return 'Lecture seule : en cours de modification par $name';
  }

  @override
  String get boardSharedNote =>
      'Partagé avec le groupe. Les changements après partage sont suivis comme des révisions.';

  @override
  String get boardArchivedNote => 'Archivé : lecture seule.';

  @override
  String get boardSwapHint => 'Touchez la place avec laquelle échanger.';

  @override
  String get boardRemove => 'Retirer la personne';

  @override
  String get boardLock => 'Verrouiller la place';

  @override
  String get boardUnlock => 'Déverrouiller la place';

  @override
  String get boardSwapWith => 'Échanger avec une autre place';

  @override
  String get pickerAvailable => 'Disponibles';

  @override
  String get pickerAssignedHere => 'Déjà à cette place';

  @override
  String get pickerAssignedElsewhere => 'Déjà affectés';

  @override
  String get pickerUnavailable => 'Indisponibles';

  @override
  String get pickerNotEligible => 'Non autorisés pour ce poste';

  @override
  String get pickerRest => 'Problème de repos';

  @override
  String get pickerMaxShifts => 'Trop de quarts';

  @override
  String get pickerNobody => 'Aucun membre actif.';

  @override
  String pickerDuties(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gardes',
      one: '1 garde',
      zero: 'aucune garde',
    );
    return '$_temp0';
  }

  @override
  String problemSick(String until) {
    return 'Malade jusqu\'au $until';
  }

  @override
  String problemBreak(String until) {
    return 'En pause jusqu\'au $until';
  }

  @override
  String problemLeave(String until) {
    return 'En congé jusqu\'au $until';
  }

  @override
  String problemOverlapHere(String post, String shift, String when) {
    return 'Déjà sur $post, $shift ($when)';
  }

  @override
  String problemOverlapGroup(String group, String when) {
    return 'Occupé dans $group ($when)';
  }

  @override
  String get problemNotEligible => 'Non autorisé pour ce poste';

  @override
  String problemRest(int hours, String when) {
    return 'Moins de $hours h de repos autour de $when';
  }

  @override
  String problemMaxDay(int count, int max) {
    return '$count quarts ce jour-là (limite $max)';
  }

  @override
  String problemMaxWeek(int count, int max) {
    return '$count quarts cette semaine (limite $max)';
  }

  @override
  String get warnTitle => 'Vérifier avant d\'affecter';

  @override
  String get warnReasonHelp =>
      'Vous pouvez respecter la règle (ne pas affecter) ou l\'ignorer et affecter quand même. Une raison est facultative et enregistrée dans le journal.';

  @override
  String get warnReason => 'Raison';

  @override
  String get autoFill => 'Remplir automatiquement';

  @override
  String get autoFillExplain =>
      'Remplit les places vides équitablement : chacun tient un poste une fois avant que quiconque le tienne à nouveau, et le repos, les maladies, les autres groupes et les limites sont respectés. Les places manuelles et verrouillées ne changent jamais.';

  @override
  String get autoFillRedo =>
      'Refaire aussi le remplissage automatique précédent';

  @override
  String get autoFillRedoHelp =>
      'Les places remplies par un remplissage automatique précédent sont refaites. Les places manuelles et verrouillées restent.';

  @override
  String get autoFillDays => 'Seulement ces jours (aucun = tous)';

  @override
  String get autoFillRun => 'Remplir maintenant';

  @override
  String get autoFillDone => 'Remplissage automatique terminé';

  @override
  String autoFillFilled(int filled, int total) {
    return '$filled places sur $total remplies.';
  }

  @override
  String autoFillKept(int count) {
    return '$count places manuelles ou verrouillées ont été gardées.';
  }

  @override
  String autoFillUnfilled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places n\'ont pas pu être remplies :',
      one: '1 place n\'a pas pu être remplie :',
    );
    return '$_temp0';
  }

  @override
  String get autoFillUndoHint =>
      'Un seul appui sur Annuler défait tout le remplissage.';

  @override
  String get reasonNoEligible => 'personne n\'est autorisé pour ce poste';

  @override
  String get reasonAllUnavailable =>
      'toutes les personnes autorisées sont indisponibles';

  @override
  String get reasonAllBusy => 'tout le monde est occupé ou doit se reposer';

  @override
  String get reasonLimits => 'tout le monde a atteint la limite de quarts';

  @override
  String get shareSchedule => 'Partager avec le groupe';

  @override
  String get shareTitle => 'Partager ce planning ?';

  @override
  String get shareBody =>
      'Tous les membres du groupe pourront le voir, et chaque personne affectée est prévenue.';

  @override
  String get shareAllGood => 'Aucun problème trouvé.';

  @override
  String shareUnfilled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places sont encore vides.',
      one: '1 place est encore vide.',
    );
    return '$_temp0';
  }

  @override
  String shareOverAssigned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes sont prévues deux fois en même temps.',
      one: '1 personne est prévue deux fois en même temps.',
    );
    return '$_temp0';
  }

  @override
  String shareWithWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count affectations ont des avertissements (repos, maladie ou autorisation).',
      one: '1 affectation a un avertissement (repos, maladie ou autorisation).',
    );
    return '$_temp0';
  }

  @override
  String shareNeedsReplacement(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes doivent être remplacées.',
      one: '1 personne doit être remplacée.',
    );
    return '$_temp0';
  }

  @override
  String get shareConfirm => 'Partager maintenant';

  @override
  String get shareDone =>
      'Partagé avec le groupe. Chaque personne affectée a été prévenue.';

  @override
  String get viewByDay => 'Par jour';

  @override
  String get viewByPost => 'Par poste';

  @override
  String get viewByMember => 'Par personne';

  @override
  String get viewNobody => 'Personne n\'est encore affecté.';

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
  String get remindersEveningHelp => 'Un rappel la veille de chaque garde.';

  @override
  String get remindersEveningAt => 'Me rappeler à';

  @override
  String get remindersHour => 'Une heure avant';

  @override
  String get remindersHourHelp =>
      'Un rappel une heure avant le début de chaque garde.';

  @override
  String get remindersNote =>
      'Les heures suivent le fuseau horaire de chaque groupe.';

  @override
  String get tileJoinCode => 'Rejoindre avec un code';

  @override
  String get jointCode => 'Code';

  @override
  String jointHostedBy(String group) {
    return 'Organisé par $group';
  }

  @override
  String get jointStageCollecting => 'Les groupes remplissent les places';

  @override
  String get jointStageFinal => 'Finalisé';

  @override
  String jointFilled(int count) {
    return '$count placés';
  }

  @override
  String get jointWaiting => 'en attente';

  @override
  String get jointSchedulingFor => 'Planifier pour';

  @override
  String get jointCopy => 'Copier le code';

  @override
  String get jointCopied => 'Code copié';

  @override
  String get jointRegenerate => 'Nouveau code (l\'ancien ne fonctionnera plus)';

  @override
  String get jointRegenerated => 'Nouveau code créé.';

  @override
  String jointExpires(String date) {
    return 'Le code est valable jusqu\'au $date';
  }

  @override
  String get jointRequireApproval => 'J\'approuve chaque groupe qui rejoint';

  @override
  String jointWantsToJoin(String group) {
    return '$group souhaite rejoindre';
  }

  @override
  String get jointAccept => 'Accepter';

  @override
  String get jointDecline => 'Refuser';

  @override
  String jointMarkReady(String group) {
    return 'Marquer $group prêt';
  }

  @override
  String jointNotReady(String group) {
    return 'Pas prêt : $group';
  }

  @override
  String get jointFinalize => 'Finaliser';

  @override
  String get jointFinalizeTitle => 'Finaliser le planning commun ?';

  @override
  String get jointFinalizeBody =>
      'Personne ne pourra plus le modifier et le code cessera de fonctionner. Ensuite, chaque groupe le partage avec ses membres.';

  @override
  String get jointFinalized =>
      'Finalisé. Chaque groupe peut maintenant le partager avec ses membres.';

  @override
  String jointShareTo(String group) {
    return 'Partager avec $group';
  }

  @override
  String get jointReopen => 'Rouvrir';

  @override
  String get jointLeave => 'Quitter';

  @override
  String jointLeaveTitle(String group) {
    return 'Quitter avec $group ?';
  }

  @override
  String get jointLeaveBody =>
      'Les personnes placées par votre groupe sont retirées de ce planning.';

  @override
  String jointOtherGroup(String group) {
    return 'Rempli par $group. Seul ce groupe peut le modifier.';
  }

  @override
  String get jointShareWithCode =>
      'Partager avec d\'autres groupes de ma communauté (code)';

  @override
  String get jointShareWithCodeHelp =>
      'Les planificateurs d\'autres groupes de la même communauté saisissent le code, rejoignent et remplissent les places libres avec leurs propres membres.';

  @override
  String get jointBadge => 'Commun';

  @override
  String get joinCodeTitle => 'Rejoindre avec un code';

  @override
  String get joinCodeHelp =>
      'Saisissez le code donné par le groupe organisateur. Il ne fonctionne que pour les groupes de la même communauté.';

  @override
  String get joinCodeEnter => 'Saisissez le code.';

  @override
  String get joinCodeNotFound => 'Code introuvable.';

  @override
  String get joinCodeLookUp => 'Rechercher';

  @override
  String get joinCodeJoin => 'Rejoindre';

  @override
  String joinCodePosts(String posts) {
    return 'Postes : $posts';
  }

  @override
  String joinCodeGroups(String groups) {
    return 'Groupes : $groups';
  }

  @override
  String joinCodeSlots(int count) {
    return '$count places à remplir';
  }

  @override
  String get joinCodeNeedsApproval =>
      'L\'organisateur doit approuver votre groupe.';

  @override
  String get joinCodeAlready => 'Votre groupe a déjà rejoint.';

  @override
  String get joinCodePending =>
      'Demande envoyée. L\'organisateur doit approuver votre groupe.';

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
      'En attente qu\'un responsable confirme votre retour.';

  @override
  String get statusRequestWaiting => 'Votre demande attend un responsable.';

  @override
  String get statusImBack => 'Je suis de retour';

  @override
  String get statusHistory => 'Mes demandes';

  @override
  String get statusNoHistory => 'Aucune demande pour le moment.';

  @override
  String get requestPending => 'En attente';

  @override
  String get requestApproved => 'Approuvée';

  @override
  String get requestRejected => 'Refusée';

  @override
  String get requestCancelled => 'Annulée';

  @override
  String get requestEnded => 'Terminée';

  @override
  String get requestFrom => 'Du';

  @override
  String get requestTo => 'Jusqu\'au';

  @override
  String get requestPhotoAdded => 'Photo ajoutée';

  @override
  String get requestHasPhoto => 'Un certificat médical est joint.';

  @override
  String get requestSend => 'Envoyer la demande';

  @override
  String get requestSent => 'Demande envoyée aux responsables.';

  @override
  String get inboxWaiting => 'En attente';

  @override
  String get inboxDecided => 'Traitées';

  @override
  String get inboxNoneWaiting => 'Aucune demande en attente.';

  @override
  String get inboxNoneDecided => 'Rien n\'a encore été traité.';

  @override
  String get inboxSaysBack => 'dit être de retour';

  @override
  String get inboxComment => 'Commentaire (facultatif)';

  @override
  String get inboxApprove => 'Approuver';

  @override
  String get inboxReject => 'Refuser';

  @override
  String get inboxConfirmBack => 'Confirmer son retour';

  @override
  String get inboxEndNow => 'Terminer maintenant';

  @override
  String notifRequestNew(String name, String kind) {
    return '$name demande : $kind.';
  }

  @override
  String notifRequestDecided(String answer, String comment) {
    return 'Votre demande a été $answer.$comment';
  }

  @override
  String notifRequestBack(String name) {
    return '$name dit être de retour au travail.';
  }

  @override
  String get notifRequestEnded => 'Votre statut est revenu à la normale.';

  @override
  String get answerApproved => 'approuvée';

  @override
  String get answerRejected => 'refusée';

  @override
  String get chatsMyGroups => 'Mes groupes';

  @override
  String get chatNoMessages => 'Aucun message';

  @override
  String get chatPhoto => 'Photo';

  @override
  String get chatAnnouncements => 'Annonces';

  @override
  String get chatMute => 'Couper les notifications';

  @override
  String get chatUnmute => 'Rétablir les notifications';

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
    return '$names écrit…';
  }

  @override
  String get chatOnlyAdminsPost =>
      'Seuls les administrateurs de la communauté peuvent publier des annonces.';

  @override
  String get chatOnlyLeadersWrite =>
      'Seuls les administrateurs et les responsables peuvent écrire ici.';

  @override
  String get chatAttach => 'Envoyer une photo';

  @override
  String get chatMessageHint => 'Message';

  @override
  String get chatSend => 'Envoyer';

  @override
  String get chatEmpty => 'Aucun message. Dites bonjour !';

  @override
  String get chatReply => 'Répondre';

  @override
  String get chatNotSent => 'Non envoyé. Nouvel essai à venir.';

  @override
  String get chatMessageMember => 'Message';

  @override
  String get chatJointChat => 'Discussion de coordination';

  @override
  String get taskNew => 'Nouvelle tâche';

  @override
  String get taskEdit => 'Modifier la tâche';

  @override
  String get taskTitle => 'Titre';

  @override
  String get taskTitleRequired => 'Saisissez un titre pour la tâche.';

  @override
  String get taskHigh => 'Priorité haute';

  @override
  String get taskOnce => 'Une fois';

  @override
  String get taskRoutine => 'Régulière';

  @override
  String get taskModeFixed => 'Personnes';

  @override
  String get taskModeRotate => 'À tour de rôle';

  @override
  String get taskModePostShift => 'Poste et quart';

  @override
  String get taskFilterAll => 'Toutes';

  @override
  String get taskFilterRoutine => 'Régulières';

  @override
  String get taskFilterOnce => 'Une fois';

  @override
  String get taskFilterOverdue => 'En retard';

  @override
  String get tasksEmpty => 'Aucune tâche ici.';

  @override
  String get tasksEmptyLeader =>
      'Aucune tâche. Créez-en une et choisissez qui la fait.';

  @override
  String taskCounts(int done, int pending, int overdue) {
    return '$done faites · $pending à faire · $overdue en retard';
  }

  @override
  String get taskChecklist => 'Liste de contrôle';

  @override
  String get taskTimes => 'Horaires (facultatifs)';

  @override
  String get taskStartTime => 'Commence à';

  @override
  String get taskEndTime => 'Se termine à';

  @override
  String get taskDeadline => 'Échéance';

  @override
  String get taskNoTime => 'Non défini';

  @override
  String taskDeleteTitle(String title) {
    return 'Supprimer $title ?';
  }

  @override
  String get taskDeleteBody =>
      'La tâche et tout ce qui a été fait dessus sont supprimés.';

  @override
  String get taskProgressMembers => 'Voir qui l\'a faite';

  @override
  String get taskProgressDays => 'Jour par jour';

  @override
  String get taskNobodyYet => 'Personne n\'a encore eu cette tâche.';

  @override
  String get taskNobody => 'Personne';

  @override
  String get taskDone => 'Terminée';

  @override
  String get taskOverdue => 'En retard';

  @override
  String get taskNeedsReassign => 'doit être confiée à quelqu\'un d\'autre';

  @override
  String get taskReopen => 'Rouvrir';

  @override
  String get taskReassign => 'Confier à quelqu\'un d\'autre';

  @override
  String get myTasksTitle => 'Mes tâches';

  @override
  String taskDueAt(String time) {
    return 'à faire pour $time';
  }

  @override
  String get taskNote => 'Note (facultatif)';

  @override
  String get taskAddPhoto => 'Ajouter une photo';

  @override
  String get taskMarkDone => 'Marquer comme terminée';

  @override
  String notifTaskAssigned(String task) {
    return 'Vous avez une nouvelle tâche : $task.';
  }

  @override
  String notifTaskOverdue(String task) {
    return 'En retard : $task.';
  }

  @override
  String notifTaskReminder(String task) {
    return 'À faire dans l\'heure : $task.';
  }

  @override
  String notifTaskDone(String by, String task) {
    return '$by a terminé $task.';
  }

  @override
  String notifTaskNeedsReassign(String task, String date) {
    return '$task doit être confiée à quelqu\'un d\'autre le $date.';
  }

  @override
  String get notifTaskReopened => 'Une tâche a été rouverte pour vous.';

  @override
  String get tileSwaps => 'Échanges';

  @override
  String get statsTitle => 'Statistiques';

  @override
  String statsDays(int count) {
    return '$count derniers jours';
  }

  @override
  String get statsNobody => 'Aucun membre.';

  @override
  String statsRowLine(int count, String hours, int free) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gardes',
      one: '1 garde',
    );
    return '$_temp0 · $hours h · $free jours libres';
  }

  @override
  String get statsScheduled => 'Fois planifié';

  @override
  String get statsHours => 'Heures';

  @override
  String get statsDaysFree => 'Jours sans planning';

  @override
  String get statsTasksDone => 'Tâches faites';

  @override
  String get statsTasksOverdue => 'Tâches en retard';

  @override
  String get statsLastDuty => 'Dernière garde';

  @override
  String get statsNever => 'Aucune garde encore';

  @override
  String get statsStatus => 'Statut aujourd\'hui';

  @override
  String get statsPerPost => 'Gardes par poste';

  @override
  String get swapsMine => 'Les miens';

  @override
  String get swapsInbox => 'À approuver';

  @override
  String get swapsNone => 'Aucune demande d\'échange.';

  @override
  String get swapWaitingColleague => 'En attente du collègue';

  @override
  String get swapWaitingScheduler => 'En attente d\'un planificateur';

  @override
  String swapGiveLine(String requester, String target) {
    return '$requester cède une garde à $target';
  }

  @override
  String swapExchangeLine(String requester, String target) {
    return '$requester et $target échangent leurs gardes';
  }

  @override
  String get swapAccept => 'Accepter';

  @override
  String get swapDecline => 'Refuser';

  @override
  String get swapRequestTitle => 'Demander un échange';

  @override
  String get swapNote => 'Note (facultative)';

  @override
  String get swapTakeOver => 'Reprend ma garde';

  @override
  String swapExchangeWith(String duty) {
    return 'Échanger contre $duty';
  }

  @override
  String get swapSent => 'Demande d\'échange envoyée.';

  @override
  String get swapRequestAction => 'Demander un échange';

  @override
  String notScheduledTitle(int count) {
    return 'Non planifiés ($count)';
  }

  @override
  String get notScheduledHelp =>
      'Membres sans garde dans ce planning. Ceux qui sont malades ou en pause sont signalés.';

  @override
  String get notScheduledNobody => 'Tout le monde a une garde.';

  @override
  String get notScheduledAssign => 'Affecter';

  @override
  String get notScheduledPickSlot => 'Quelle place libre ?';

  @override
  String get notScheduledNoOpen => 'Il n\'y a aucune place libre.';

  @override
  String get notScheduledButton => 'Non planifiés';

  @override
  String get revisionsTitle => 'Révisions';

  @override
  String get revisionsNone => 'Ce planning n\'a pas changé depuis son partage.';

  @override
  String revisionNumber(int n) {
    return 'Révision $n';
  }

  @override
  String revisionCounts(int added, int removed) {
    return '$added ajoutés · $removed retirés';
  }

  @override
  String get revisionsHistory => 'Historique';

  @override
  String get boardEditShared => 'Modifier (crée une nouvelle révision)';

  @override
  String get boardEditingShared =>
      'Vous modifiez un planning partagé. Chaque changement crée une révision et seules les personnes concernées sont prévenues.';

  @override
  String get boardDoneEditing => 'Terminer';

  @override
  String get boardChanged => 'Modifié';

  @override
  String get exportPdf => 'Exporter en PDF';

  @override
  String notifSwapRequest(String requester, String what) {
    return '$requester vous demande de prendre une garde : $what.';
  }

  @override
  String notifSwapAnswered(String answer) {
    return 'Votre demande d\'échange a été $answer.';
  }

  @override
  String get notifSwapWaiting =>
      'Une demande d\'échange attend votre approbation.';

  @override
  String notifScheduleRevised(String name, int n, String what) {
    return 'Le planning « $name » a changé (révision $n) : $what';
  }

  @override
  String revisedAdded(String what) {
    return 'vous êtes maintenant sur $what';
  }

  @override
  String revisedRemoved(String what) {
    return 'vous n\'êtes plus sur $what';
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
  String get tileCreateTask => 'Tâches';

  @override
  String get tileScheduling => 'Créer un planning';

  @override
  String get tileViewSchedule => 'Plannings';

  @override
  String get tileAddMember => 'Ajouter un membre';

  @override
  String schedulePostsOf(String duty) {
    return 'Postes de $duty';
  }

  @override
  String get memberCanBeScheduled => 'Peut être planifié';

  @override
  String get shiftWord => 'Quart';

  @override
  String get postShiftCount => 'Nombre de quarts';

  @override
  String get postExtraCount => 'Créer d\'autres postes comme celui-ci';

  @override
  String get postExtraHelp =>
      'Ils ont les mêmes quarts et s\'appellent « Nom 2 », « Nom 3 », etc. Ouvrez chacun ensuite pour le renommer ou changer ses quarts.';

  @override
  String postsCreated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count postes créés',
      one: 'Poste créé',
    );
    return '$_temp0';
  }

  @override
  String get groupDelete => 'Supprimer le groupe';

  @override
  String groupDeleteTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get groupDeleteBody =>
      'Le groupe et tout son contenu sont supprimés pour tous les membres : gardes, plannings, tâches et discussions. Action irréversible.';

  @override
  String get groupDeleteConfirm => 'Supprimer le groupe';

  @override
  String get postCompleted => 'Complet';

  @override
  String get slotOpen => 'Pas encore choisi : touchez pour choisir un membre';

  @override
  String get viewGridTooltip => 'Afficher la grille complète';

  @override
  String get viewPostsTooltip => 'Afficher les postes';

  @override
  String get warnObey => 'Ne pas affecter';

  @override
  String get warnIgnore => 'Ignorer et affecter';

  @override
  String get warnDefaultReason => 'Confirmé par le planificateur';

  @override
  String get shareButton => 'Partager avec le groupe';

  @override
  String slotPerson(int n) {
    return 'Personne $n';
  }

  @override
  String get pickerNobodyFree => 'Personne n\'est libre pour cette place.';

  @override
  String pickerMore(int count) {
    return 'Déjà affectés ou non autorisés ($count)';
  }

  @override
  String get scheduleOneDay => 'Un jour';

  @override
  String get scheduleOneWeek => 'Une semaine';

  @override
  String get scheduleDateOfDuty => 'Date de la garde';

  @override
  String get scheduleEdit => 'Modifier';

  @override
  String get slotSwap => 'Échanger avec une autre personne';

  @override
  String get slotSwapNobody =>
      'Personne d\'autre n\'est encore placé pour un échange.';

  @override
  String get taskDaysAndPeople => 'Jours et personnes';

  @override
  String slotSwapWith(String name) {
    return 'Échanger $name avec…';
  }

  @override
  String get taskStartsOn => 'Commence le';

  @override
  String get taskEndsOn => 'Se termine le';

  @override
  String get taskSameDay => 'Le même jour (tâche d\'un jour)';

  @override
  String get chatFilterAll => 'Toutes';

  @override
  String get chatFilterGroups => 'Groupes';

  @override
  String get chatFilterFavorites => 'Favoris';

  @override
  String get chatNoFavorites =>
      'Aucune discussion favorite. Touchez l\'étoile d\'une discussion pour l\'ajouter ici.';

  @override
  String get chatFavorite => 'Favori';

  @override
  String get imageView => 'Voir l\'image';

  @override
  String get groupView => 'Voir le groupe';

  @override
  String get groupChangePhoto => 'Changer la photo du groupe';

  @override
  String get groupChangeBanner => 'Changer la bannière';

  @override
  String get groupInfoTitle => 'Infos du groupe';

  @override
  String get communityInfoTitle => 'Infos de la communauté';

  @override
  String get drawerMenu => 'Menu';

  @override
  String get memberProfileTitle => 'Membre';

  @override
  String get memberPhone => 'Numéro de téléphone';

  @override
  String get memberDisabled => 'Désactivé';

  @override
  String get memberEnabled => 'Actif dans le groupe';

  @override
  String get memberEnabledHelp =>
      'Voit le groupe et peut être planifié et recevoir des tâches.';

  @override
  String get memberDisabledHelp =>
      'Le groupe lui est fermé jusqu\'à ce que vous le réactiviez.';

  @override
  String get memberDisable => 'Désactiver';

  @override
  String get memberDisableBody =>
      'Il ne voit plus le groupe ni sa discussion, ne reçoit plus rien de nouveau et ne peut plus être planifié ni recevoir de tâche. Vous pouvez le réactiver à tout moment.';

  @override
  String memberDisableTitle(String name) {
    return 'Désactiver $name ?';
  }

  @override
  String get navMembers => 'Membres';

  @override
  String get cropBannerTitle => 'Recadrer la bannière';

  @override
  String get cropPhotoTitle => 'Recadrer la photo du groupe';

  @override
  String get cropHelp =>
      'Faites glisser et pincez pour choisir la partie de l\'image à garder.';

  @override
  String get cropPreview => 'Aperçu';

  @override
  String get cropPreviewTitle => 'Rendu final';

  @override
  String get cropNotSavedYet =>
      'Pas encore enregistré. Appuyez sur Enregistrer pour utiliser cette image, ou revenez pour la changer.';

  @override
  String get cropDiscard => 'Retour';

  @override
  String get memberMakeAdmin => 'Nommer administrateur';

  @override
  String get memberMakeAdminHelp =>
      'Lui donne toutes les responsabilités du groupe (gardes, plannings, tâches, membres, paramètres).';

  @override
  String get memberRemoveAdminRole => 'Retirer le rôle d\'administrateur';

  @override
  String get memberHandOver => 'Céder le groupe (nommer propriétaire)';

  @override
  String get chatDeleted => 'Ce message a été supprimé';

  @override
  String get chatReplyPrivately => 'Répondre en privé';

  @override
  String get chatReplyNow => 'Répondre maintenant';

  @override
  String get chatSeenBy => 'Vu par';

  @override
  String get chatDeleteMessage => 'Supprimer le message';

  @override
  String get chatDeleteMessageTitle => 'Supprimer ce message ?';

  @override
  String get chatDeleteMessageBody =>
      'Il disparaît pour tout le monde dans la discussion. Les destinataires verront qu\'un message a été supprimé.';

  @override
  String get chatNobodyYet => 'Personne ne l\'a encore reçu.';

  @override
  String get chatReaders => 'Qui a reçu votre message';

  @override
  String get chatRead => 'Lu';

  @override
  String get chatDelivered => 'Distribué, pas encore lu';

  @override
  String get imageViewProfile => 'Voir la photo de profil';

  @override
  String get profileUsername => 'Nom d\'utilisateur (facultatif)';

  @override
  String get profileUsernameHelp =>
      'Affiché avec votre nom dans les discussions, comme @nom. 3 à 24 lettres, chiffres, points ou tirets bas.';

  @override
  String schedulePostsOn(int on, int total) {
    return '$on postes actifs sur $total';
  }

  @override
  String get shareDutiesTitle => 'Gardes de ce planning';

  @override
  String get communityTabOverview => 'Aperçu';

  @override
  String get communityTabGroups => 'Groupes';

  @override
  String get communityTabLibrary => 'Gardes et tâches';

  @override
  String get communityTabAnnouncements => 'Annonces';

  @override
  String get communitySuperAdmin =>
      'Vous êtes l\'administrateur de cette communauté';

  @override
  String get libraryTitle => 'Gardes et tâches';

  @override
  String get libraryNew => 'Nouvelle garde ou tâche';

  @override
  String get libraryNewDuty => 'Garde';

  @override
  String get libraryNewDutyHelp =>
      'Postes, quarts et nombre de personnes ; chaque groupe choisi reçoit sa propre copie.';

  @override
  String get libraryNewTask => 'Tâche';

  @override
  String get libraryNewTaskHelp =>
      'Quoi et quand ; chaque administrateur de groupe choisit les personnes.';

  @override
  String get libraryEmpty => 'Rien n\'a encore été créé pour les groupes.';

  @override
  String get libraryEmptyAdmin =>
      'Créez ici une garde ou une tâche une seule fois et donnez-la aux groupes de votre choix. Chaque administrateur de groupe gère ensuite sa propre copie.';

  @override
  String get libraryNoGroups => 'Pas encore donnée à un groupe';

  @override
  String get libraryGivenTo => 'Donnée à ces groupes';

  @override
  String get libraryGiveMore => 'Donner à d\'autres groupes';

  @override
  String get librarySend => 'Donner aux groupes';

  @override
  String get libraryChooseGroups => 'Choisissez au moins un groupe.';

  @override
  String get libraryGiveTo => 'La donner à ces groupes';

  @override
  String get libraryAllGroups => 'Choisir tous les groupes';

  @override
  String get libraryTaskPeopleNote =>
      'La tâche arrive sans personnes ; chaque administrateur de groupe choisit qui la fait.';

  @override
  String libraryPosts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count postes',
      one: '1 poste',
    );
    return '$_temp0';
  }

  @override
  String libraryGiveTitle(String title) {
    return 'Donner $title à…';
  }

  @override
  String librarySent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Donnée à $count groupes',
      one: 'Donnée à 1 groupe',
    );
    return '$_temp0';
  }

  @override
  String get libraryEditTitle => 'Modifier et enregistrer';

  @override
  String get librarySave => 'Enregistrer les modifications';

  @override
  String get librarySaved =>
      'Enregistré. Les copies des groupes ont été mises à jour.';

  @override
  String get announceTitle => 'Titre';

  @override
  String get announceBody => 'Message';

  @override
  String get announceSend => 'Envoyer';

  @override
  String get announceNew => 'Nouvelle annonce';

  @override
  String get announceNewCommunity => 'Annonce aux administrateurs de groupe';

  @override
  String get announceNewGroup => 'Annonce au groupe';

  @override
  String get announceToAdmins => 'Envoyer aux administrateurs de ces groupes';

  @override
  String get announceNote => 'Ajouter une note pour vos membres (facultatif)';

  @override
  String get announceForward => 'Envoyer aux membres';

  @override
  String get announceForwardTo => 'Transférer à mes membres';

  @override
  String get announceForwarded => 'Envoyé aux membres du groupe.';

  @override
  String get announceForwardedBadge => 'Transférée';

  @override
  String get announceWaiting => 'En attente de l\'administrateur';

  @override
  String get announceEmptyAdmin =>
      'Aucune annonce pour le moment. Touchez Annoncer pour écrire aux administrateurs des groupes choisis ; ils la transmettent à leurs membres.';

  @override
  String get announceEmptyMember =>
      'Les annonces de la communauté à l\'administrateur de votre groupe apparaissent ici. Les annonces pour votre groupe sont dans le menu du groupe.';

  @override
  String get announceFromCommunity => 'De la communauté';

  @override
  String get groupAnnouncementsTitle => 'Annonces';

  @override
  String get groupAnnouncementsEmpty => 'Aucune annonce pour ce groupe.';

  @override
  String notifLibraryPublished(String title) {
    return 'Nouveau de votre communauté : $title. C\'est dans votre groupe.';
  }

  @override
  String notifLibraryUpdated(String title) {
    return '$title a été modifié par la communauté. Votre copie a été gardée car un planning l\'utilise.';
  }

  @override
  String notifJointInvited(String host, String name) {
    return '$host a invité votre groupe à planifier ensemble : $name.';
  }

  @override
  String notifAnnouncementReceived(String group, String title) {
    return 'Annonce de la communauté pour $group : $title. Vous pouvez la transférer à vos membres.';
  }

  @override
  String notifGroupAnnouncement(String group, String title) {
    return 'Annonce dans $group : $title';
  }

  @override
  String announceSentToAdmins(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Envoyée à $count administrateurs de groupe',
      one: 'Envoyée à 1 administrateur de groupe',
    );
    return '$_temp0';
  }

  @override
  String announceForwardTitle(String group) {
    return 'Envoyer aux membres de $group';
  }

  @override
  String get communityPhotoChange => 'Photo de la communauté';

  @override
  String get communityBannerChange => 'Bannière de la communauté';

  @override
  String get libraryDutiesTitle => 'Gardes';

  @override
  String get libraryNewDutyFab => 'Nouvelle garde';

  @override
  String get libraryGroupsWithDuty => 'Groupes qui ont cette garde';

  @override
  String get libraryGiveOthers => 'La donner à d\'autres groupes';

  @override
  String get libraryRemove => 'Retirer';

  @override
  String get libraryRemoveBody =>
      'Le groupe perd cette garde et ses postes. C\'est refusé si le groupe l\'a déjà utilisée dans un planning.';

  @override
  String notifLibraryRemoved(String title) {
    return '$title a été repris par la communauté.';
  }

  @override
  String libraryRemoveTitle(String group) {
    return 'Reprendre la garde à $group ?';
  }

  @override
  String get dutyFromCommunity => 'Garde de la communauté';

  @override
  String get dutyFromCommunityHelp =>
      'Vous pouvez activer ou désactiver des postes et changer le nombre de personnes. Ajouter, supprimer ou renommer des postes est fait par l\'administrateur de la communauté.';

  @override
  String shiftPeopleEdit(String shift) {
    return 'Personnes sur $shift';
  }

  @override
  String get libraryEditButton => 'Modifier';

  @override
  String get libraryPostsHeading => 'Postes';

  @override
  String get libraryGiveToOptional =>
      'La donner aux groupes maintenant (possible aussi plus tard)';

  @override
  String get communityHome => 'Accueil';

  @override
  String communityChatsRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groupes',
      one: '1 groupe',
    );
    return '$_temp0';
  }

  @override
  String libraryGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groupes',
      one: '1 groupe',
    );
    return '$_temp0';
  }

  @override
  String get announceNewCommunityHelp =>
      'Rédigez l\'annonce, puis choisissez les groupes. Seuls les administrateurs de ces groupes la reçoivent ; chacun peut la transférer à ses membres.';

  @override
  String get announceNewGroupHelp =>
      'Chaque membre de votre groupe la verra dans les annonces du groupe et dans la discussion.';

  @override
  String get slotsSchedulingDay => 'Vous planifiez';

  @override
  String get slotsToday => 'Aujourd\'hui';

  @override
  String get slotsSameEveryDay => 'Les mêmes personnes chaque jour';

  @override
  String notifTaskToday(String task) {
    return 'Aujourd\'hui vous avez la tâche : $task';
  }

  @override
  String get taskDelete => 'Supprimer la tâche';

  @override
  String get rosterChoosePeople => 'Qui fait la tâche ?';

  @override
  String get rosterAddPeople => 'Choisir des personnes';

  @override
  String get rosterNobody => 'Personne pour l\'instant';

  @override
  String get rosterNoDays => 'La tâche n\'a aucun jour sur cette période.';

  @override
  String get rosterConfirm => 'Confirmer et enregistrer';

  @override
  String get rosterAuto => 'Remplir automatiquement';

  @override
  String get rosterAutoTitle => 'Remplir automatiquement';

  @override
  String get rosterAutoHelp =>
      'Chacun a son tour équitablement. Ceux qui n\'avaient pas cette tâche sur la période précédente passent en premier, pour que les mêmes personnes ne retombent pas sur les mêmes jours ; personne d\'absent n\'est choisi. Vous pouvez encore changer chaque jour avant d\'enregistrer.';

  @override
  String get rosterPerDay => 'Personnes par jour';

  @override
  String get rosterAutoRun => 'Remplir';

  @override
  String get rosterClear => 'Vider la semaine';

  @override
  String get rosterPickDate => 'Choisir une date';

  @override
  String get rosterPrevWeek => 'Période précédente';

  @override
  String get rosterNextWeek => 'Période suivante';

  @override
  String get rosterSavedShare => 'Enregistré. Le partager ?';

  @override
  String get rosterShareBoth => 'Le groupe et chaque personne';

  @override
  String get rosterShareGroup => 'Seulement la discussion du groupe';

  @override
  String get rosterSharePeople => 'Seulement chaque personne';

  @override
  String get rosterShareLater => 'Pas maintenant';

  @override
  String get rosterSaved => 'Enregistré.';

  @override
  String get rosterSavedAndShared => 'Enregistré et partagé.';

  @override
  String get taskModeDayByDay => 'Jour par jour';

  @override
  String notifTaskWeek(String task, String days) {
    return '$task : vous êtes de service $days';
  }

  @override
  String rosterDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Terminé · $count personnes',
      one: 'Terminé · 1 personne',
      zero: 'Terminé',
    );
    return '$_temp0';
  }

  @override
  String get rosterPickInterval => 'Choisir une période';

  @override
  String get rosterIntervalMax => 'Choisissez une période de 62 jours au plus.';

  @override
  String get assignedTitle => 'Tâches attribuées';

  @override
  String get assignedEmpty =>
      'Aucune tâche n\'a encore de personnes. Ouvrez une tâche et choisissez qui la fait chaque jour.';

  @override
  String get assignedNotShared => 'Enregistré, pas encore partagé';

  @override
  String get assignedSentPeople => 'Envoyé aux personnes';

  @override
  String get assignedSharedGroup => 'Partagé avec le groupe';

  @override
  String get assignedEdit => 'Modifier l\'attribution';

  @override
  String get assignedShare => 'Partager à nouveau';

  @override
  String get assignedDeleteTask => 'Supprimer la tâche';

  @override
  String get assignedAllAccepted => 'Tout le monde a accepté';

  @override
  String get assignedNobodyAccepted => 'Personne n\'a encore accepté';

  @override
  String get statusSaved => 'Enregistré, non envoyé';

  @override
  String get statusSent => 'Envoyé';

  @override
  String get statusAccepted => 'Accepté';

  @override
  String get taskAccept => 'Accepter';

  @override
  String get taskWaitingYou => 'Attend votre acceptation';

  @override
  String notifTaskAccepted(String name, String task) {
    return '$name a accepté la tâche $task.';
  }

  @override
  String assignedPeopleDays(int days, int people) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours',
      one: '1 jour',
    );
    String _temp1 = intl.Intl.pluralLogic(
      people,
      locale: localeName,
      other: '$people personnes',
      one: '1 personne',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String assignedAcceptedOf(int accepted, int total) {
    return '$accepted sur $total ont accepté';
  }

  @override
  String get overviewTitle => 'Aujourd\'hui dans la communauté';

  @override
  String get overviewCovered => 'Places pourvues aujourd\'hui';

  @override
  String get overviewNoPlaces => 'Aucune place à pourvoir aujourd\'hui.';

  @override
  String get overviewOpen => 'Places libres';

  @override
  String get overviewAway => 'Personnes absentes';

  @override
  String get overviewReplace => 'À remplacer';

  @override
  String get overviewAllGood => 'Tout est couvert aujourd\'hui.';

  @override
  String get overviewGroups => 'Groupes';

  @override
  String get overviewSchedules => 'Plannings partagés';

  @override
  String get overviewNoSchedule => 'Aucun planning aujourd\'hui';

  @override
  String get communitySchedulesTitle => 'Plannings partagés';

  @override
  String get communitySchedulesHelp =>
      'Les plannings partagés par les groupes. Vous pouvez les lire ; seuls les planificateurs des groupes les modifient.';

  @override
  String get communitySchedulesEmpty =>
      'Aucun groupe n\'a encore partagé de planning.';

  @override
  String overviewFilledOf(int filled, int required) {
    return '$filled sur $required';
  }

  @override
  String get communityTabNotices => 'Avis';

  @override
  String get myTasksNew => 'Nouvelles attributions';

  @override
  String myTaskDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String get scheduleCreateDuty => 'Créer une garde';

  @override
  String get menuSectionPeople => 'Personnes';

  @override
  String get menuSectionWork => 'Travail';

  @override
  String get menuSectionMe => 'Moi';

  @override
  String get menuAddPeople => 'Ajouter des personnes';

  @override
  String get menuInviteLink => 'Inviter par lien ou code QR';

  @override
  String get menuJoinRequests => 'Demandes d\'adhésion';

  @override
  String get menuDuties => 'Gardes, postes et quarts';

  @override
  String get menuSwaps => 'Échanges de quarts';

  @override
  String get menuRequests => 'Demandes à confirmer';

  @override
  String get menuStats => 'Statistiques du groupe';

  @override
  String get menuJoinCode => 'Rejoindre un planning commun avec un code';

  @override
  String get menuMyAvailability => 'Ma disponibilité';

  @override
  String get menuMyStats => 'Mes statistiques';

  @override
  String get menuNewGroup => 'Créer un nouveau groupe';

  @override
  String get joinCommunityHelp =>
      'Placez ce groupe dans une organisation (communauté) avec un code.';

  @override
  String get startTitle => 'Pour commencer';

  @override
  String get startStepGroup => 'Créer un groupe';

  @override
  String get startStepGroupHelp =>
      'Chaque groupe a son administrateur, ses membres, sa discussion, ses gardes et ses tâches.';

  @override
  String get startStepDuty => 'Créer une garde pour vos groupes';

  @override
  String get startStepDutyHelp =>
      'Nommez les postes et quarts une fois et donnez la garde aux groupes de votre choix.';

  @override
  String get startStepAnnounce => 'Prévenir les administrateurs de groupe';

  @override
  String get startStepAnnounceHelp =>
      'Envoyez une annonce aux administrateurs ; ils la transmettent à leurs membres.';

  @override
  String get groupStartPeople => 'Ajouter les personnes du groupe';

  @override
  String get groupStartDuty => 'Créer une garde avec ses postes et quarts';

  @override
  String get groupStartSchedule => 'Créer un planning et le partager';

  @override
  String get firstRunTitle => 'Bienvenue sur DutyLink';

  @override
  String get firstRunBody =>
      'Discutez avec votre équipe, planifiez qui tient quel poste et quel quart, et distribuez des tâches. Commencez par créer un groupe, ou rejoignez celui où vous êtes invité.';

  @override
  String get firstRunGroup => 'Créer un groupe';

  @override
  String get firstRunCommunity => 'Créer une communauté pour une organisation';

  @override
  String get firstRunJoin => 'Rejoindre avec un lien ou un code';

  @override
  String chatJointTitle(String name) {
    return 'Planning commun · $name';
  }

  @override
  String get taskActions => 'Actions de la tâche';

  @override
  String get taskAssignPeople => 'Attribuer des personnes';

  @override
  String get taskPause => 'Mettre cette tâche en pause';

  @override
  String get taskResume => 'Reprendre cette tâche';

  @override
  String get tabHome => 'Accueil';

  @override
  String get attentionTitle => 'À traiter';

  @override
  String get attentionNone => 'Rien ne vous attend. Tout est à jour.';

  @override
  String get quickSick => 'Envoyer une demande';

  @override
  String get quickSwap => 'Demander un échange';

  @override
  String get quickWhichGroup => 'Quel groupe ?';

  @override
  String attnJoin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes demandent à rejoindre',
      one: '1 personne demande à rejoindre',
    );
    return '$_temp0';
  }

  @override
  String attnAvailability(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count signalements à confirmer',
      one: '1 signalement à confirmer',
    );
    return '$_temp0';
  }

  @override
  String attnOpenPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places doivent être remplacées',
      one: '1 place doit être remplacée',
    );
    return '$_temp0';
  }

  @override
  String attnSwapsApprove(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count échanges à approuver',
      one: '1 échange à approuver',
    );
    return '$_temp0';
  }

  @override
  String attnSwapsForMe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collègues vous demandent un échange',
      one: 'Un collègue vous demande un échange',
    );
    return '$_temp0';
  }

  @override
  String attnDrafts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plannings commencent bientôt et ne sont pas partagés',
      one: '1 planning commence bientôt et n\'est pas partagé',
    );
    return '$_temp0';
  }

  @override
  String attnTasksReassign(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours de tâche ont besoin d\'une autre personne',
      one: '1 jour de tâche a besoin d\'une autre personne',
    );
    return '$_temp0';
  }

  @override
  String attnTasksUnaccepted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours de tâche ne sont pas encore acceptés',
      one: '1 jour de tâche n\'est pas encore accepté',
    );
    return '$_temp0';
  }

  @override
  String attnFrom(String date) {
    return 'à partir du $date';
  }

  @override
  String get requestTypesTitle => 'Formulaires de demande';

  @override
  String get requestTypesSettingsHelp =>
      'Les formulaires que les membres remplissent pour demander quelque chose, et qui confirme chacun';

  @override
  String get requestTypeNew => 'Nouveau formulaire';

  @override
  String get requestTypesHelp =>
      'Les formulaires que les membres de ce groupe remplissent pour demander quelque chose : un congé maladie, une permission, du matériel, tout ce dont le groupe a besoin. Seul l\'administrateur du groupe les crée. Pour chaque formulaire, choisissez qui le confirme ; si personne n\'est choisi, l\'administrateur et les responsables qui gèrent les demandes le confirment.';

  @override
  String get requestTypeHandlersConfirm =>
      'Confirmé par les responsables qui gèrent les demandes';

  @override
  String requestTypeConfirmedBy(String names) {
    return 'Confirmé par $names';
  }

  @override
  String get requestTypeKeepsWorking => 'Ne retire pas la personne du service';

  @override
  String get requestTypeNotUsed => 'Non utilisé';

  @override
  String get requestTypeNameRequired => 'Saisissez un nom.';

  @override
  String get requestTypeName => 'Nom du formulaire';

  @override
  String get requestTypeNameHint =>
      'Par exemple : Congé maladie, Permission, Matériel';

  @override
  String get requestTypeBlocks => 'Retire la personne du service';

  @override
  String get requestTypeBlocksHelp =>
      'Tant qu\'il dure, personne ne peut placer cette personne sur un planning ou une tâche.';

  @override
  String get requestTypeActive => 'Utilisé';

  @override
  String get requestTypeWhoConfirms => 'Qui le confirme';

  @override
  String get requestTypeWhoConfirmsHelp =>
      'Choisissez un ou plusieurs membres. Laissez vide et les responsables qui gèrent les demandes le confirment.';

  @override
  String get requestOtherHelp =>
      'Remplissez le formulaire. Les personnes qui le confirment le reçoivent aussitôt.';

  @override
  String get requestNoteOther => 'Note (facultative)';

  @override
  String get joinScan => 'Scanner le code QR';

  @override
  String get joinScanHelp => 'Pointez la caméra vers le code QR du groupe.';

  @override
  String get joinCameraProblem =>
      'La caméra ne peut pas être utilisée ici. Revenez en arrière et collez plutôt le lien d\'invitation.';

  @override
  String get joinOr => 'ou';

  @override
  String get joinContinue => 'Continuer';

  @override
  String joinAdmin(String name) {
    return 'Administrateur : $name';
  }

  @override
  String joinMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count membres',
      one: '1 membre',
    );
    return '$_temp0';
  }

  @override
  String get joinAlreadyMember => 'Vous êtes déjà membre de ce groupe.';

  @override
  String get joinAlreadyAsked =>
      'Vous avez déjà demandé à rejoindre. L\'administrateur n\'a pas encore répondu.';

  @override
  String get joinApprovalNote =>
      'L\'administrateur examine votre demande. Vous rejoignez le groupe une fois acceptée.';

  @override
  String get joinNote => 'Une note pour l\'administrateur (facultative)';

  @override
  String get joinNoteHint => 'Qui vous êtes : grade, unité ou rôle';

  @override
  String get joinUpdate => 'Mettre à jour ma demande';

  @override
  String get joinOtherLink => 'Utiliser un autre code QR ou lien';

  @override
  String get joinSentTitle => 'Demande envoyée';

  @override
  String joinSentBody(String group) {
    return 'L\'administrateur de $group va l\'examiner. Vous serez prévenu une fois accepté.';
  }

  @override
  String get joinDone => 'Terminé';

  @override
  String get requestsHelp =>
      'Personnes ayant utilisé le code QR ou le lien d\'invitation. Elles ne rejoignent que si vous acceptez.';

  @override
  String get requestsNoNote => 'Aucune note';

  @override
  String notifJoinRequest(String name, String group) {
    return '$name demande à rejoindre $group.';
  }

  @override
  String get notifJoinApproved =>
      'Votre demande pour rejoindre un groupe a été acceptée.';

  @override
  String get homeGoodMorning => 'Bonjour';

  @override
  String get homeGoodAfternoon => 'Bon après-midi';

  @override
  String get homeGoodEvening => 'Bonsoir';

  @override
  String cellFilled(int filled, int total) {
    return '$filled sur $total';
  }

  @override
  String cellFull(int count) {
    return 'Les $count places sont prises : décochez d\'abord quelqu\'un.';
  }

  @override
  String cellLocked(String name) {
    return '$name est verrouillé à cette place : déverrouillez d\'abord (appui long sur la place).';
  }

  @override
  String cellInHere(int count) {
    return 'Dans ce quart ($count)';
  }

  @override
  String get cellDone => 'Terminé';

  @override
  String dutyShiftCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count quarts',
      one: '1 quart',
    );
    return '$_temp0';
  }

  @override
  String dutyPeopleADay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes par jour',
      one: '1 personne par jour',
    );
    return '$_temp0';
  }

  @override
  String get dutyRunning => 'Active';

  @override
  String get dutyPaused => 'En pause';

  @override
  String get dutyMakeSchedule => 'Créer un planning';

  @override
  String get dutiesSteps =>
      '1. Créez une garde, par exemple Sécurité du poste.\n2. Ajoutez ses postes (Entrée principale, Patrouille) avec leurs quarts et le nombre de personnes nécessaires.\n3. Créez un planning : remplissez-le automatiquement, ou touchez le quart d\'un jour et cochez ses personnes. Partagez-le ensuite avec le groupe.';

  @override
  String get postDays => 'Quels jours';

  @override
  String get schedulePeriod => 'Durée';

  @override
  String get scheduleTwoWeeks => 'Deux semaines';

  @override
  String get scheduleOneMonth => 'Un mois';

  @override
  String get periodTwoWeeks => 'Deux semaines à partir du';

  @override
  String get periodMonth => 'Mois à partir du';

  @override
  String get contactsSearch => 'Rechercher un nom ou un numéro';

  @override
  String contactsOnDutyLink(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sur DutyLink ($count)',
      one: 'Sur DutyLink (1)',
      zero: 'Sur DutyLink',
    );
    return '$_temp0';
  }

  @override
  String contactsToInvite(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Inviter sur DutyLink ($count)',
      one: 'Inviter sur DutyLink (1)',
    );
    return '$_temp0';
  }

  @override
  String get contactsInvite => 'Inviter';

  @override
  String get contactsMore => 'Plus';

  @override
  String inviteSmsText(String link) {
    return 'Utilisons DutyLink pour nos plannings de garde, nos tâches et la discussion d\'équipe. Téléchargez-le ici : $link';
  }

  @override
  String get inviteSmsNoApp =>
      'Aucune application SMS n\'a pu être ouverte sur ce téléphone.';

  @override
  String get addByNumber => 'Ajouter par numéro de téléphone';

  @override
  String get addByNumberHelp => 'Quelqu\'un qui n\'est pas dans vos contacts';

  @override
  String get addByNumberHint => '0788 123 456 ou +250 788 123 456';

  @override
  String get addByNumberFind => 'Rechercher';

  @override
  String get addNumberNotFoundTitle => 'Pas encore sur DutyLink';

  @override
  String addNumberNotFound(String number) {
    return 'Personne n\'utilise encore DutyLink avec le $number. Envoyez-lui un SMS avec le lien de l\'application ; une fois connecté avec ce numéro, vous pourrez l\'ajouter.';
  }

  @override
  String addNumberAlreadyMember(String name) {
    return '$name est déjà dans ce groupe.';
  }

  @override
  String get chatsNewChat => 'Nouvelle discussion';

  @override
  String get contactsSeeAll => 'Tout voir';

  @override
  String get contactsFindFriends =>
      'Voyez lesquels de vos contacts utilisent DutyLink, et invitez les autres.';

  @override
  String get contactsAllowShort => 'Autoriser';

  @override
  String get welcomeFeatureRosters =>
      'Des plannings de garde équitables, en quelques gestes';

  @override
  String get welcomeFeatureTasks =>
      'Tâches, rappels et demandes au même endroit';

  @override
  String get welcomeFeatureChat =>
      'Discutez avec votre équipe, comme sur WhatsApp';

  @override
  String get lockReason => 'Ouvrir DutyLink';

  @override
  String get lockTitle => 'DutyLink est verrouillé';

  @override
  String get lockBody =>
      'Utilisez votre empreinte, votre visage ou le verrouillage d\'écran de ce téléphone pour l\'ouvrir.';

  @override
  String get lockUnlock => 'Déverrouiller';

  @override
  String get lockNeedsScreenLock =>
      'Définissez d\'abord un verrouillage d\'écran (code, schéma ou empreinte) sur ce téléphone.';

  @override
  String get settingsPrivacy => 'Confidentialité et sécurité';

  @override
  String get settingsAppLock => 'Verrouillage de l\'application';

  @override
  String get settingsAppLockHelp =>
      'Demander votre empreinte, votre visage ou le verrouillage d\'écran pour ouvrir DutyLink.';

  @override
  String get settingsLockAfter => 'Verrouiller après';

  @override
  String get lockAfterNow => 'Immédiatement';

  @override
  String get lockAfterMinute => 'Après 1 minute';

  @override
  String get lockAfter30 => 'Après 30 minutes';

  @override
  String get settingsLockedChatsHelp =>
      'Pour verrouiller une discussion, ouvrez-la et choisissez Verrouiller dans son menu.';

  @override
  String get chatLock => 'Verrouiller la discussion';

  @override
  String get chatUnlock => 'Déverrouiller la discussion';

  @override
  String get chatLockedDone =>
      'Discussion verrouillée. Retrouvez-la dans Discussions verrouillées en haut des Discussions.';

  @override
  String get chatUnlockedDone => 'Discussion déverrouillée.';

  @override
  String lockedChats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Discussions verrouillées ($count)',
      one: 'Discussions verrouillées (1)',
    );
    return '$_temp0';
  }

  @override
  String get lockedChatsTitle => 'Discussions verrouillées';

  @override
  String get lockedChatsReason => 'Ouvrir les discussions verrouillées';

  @override
  String get chatLockedBody => 'Cette discussion est verrouillée.';

  @override
  String get chatDisappearing => 'Messages éphémères';

  @override
  String get disappearHelp =>
      'Les nouveaux messages de cette discussion disparaissent pour tout le monde après la durée choisie.';

  @override
  String get disappearOff => 'Désactivé';

  @override
  String get disappear24h => '24 heures';

  @override
  String get disappear7d => '7 jours';

  @override
  String get disappear90d => '90 jours';

  @override
  String get requestTypesNone =>
      'Aucun formulaire pour le moment : les membres ne peuvent rien demander tant que vous n\'en créez pas.';

  @override
  String get requestTypeDelete => 'Supprimer ce formulaire';

  @override
  String requestTypeDeleteTitle(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String get requestTypeDeleteBody =>
      'Les membres ne peuvent plus l\'envoyer. Les demandes déjà envoyées gardent leurs réponses.';

  @override
  String get statusNoKinds =>
      'Votre groupe n\'a pas encore de formulaire de demande. L\'administrateur du groupe les crée.';

  @override
  String get chatUnreadable =>
      'Ce message ne peut pas être lu sur ce téléphone (il a été chiffré pour la clé d\'un autre téléphone).';

  @override
  String get chatEncrypted =>
      'Les messages sont chiffrés de bout en bout. Personne en dehors de cette discussion, pas même DutyLink, ne peut les lire.';

  @override
  String get chatNotEncrypted =>
      'Les messages ne sont pas encore chiffrés de bout en bout : quelqu\'un dans cette discussion utilise une ancienne version de DutyLink.';

  @override
  String get settingsAppearance => 'Apparence';

  @override
  String get settingsLook => 'Thème';

  @override
  String get lookSystem => 'Comme le téléphone';

  @override
  String get lookLight => 'Clair';

  @override
  String get lookDark => 'Sombre';

  @override
  String get settingsWallpaper => 'Fond d\'écran des discussions';

  @override
  String get wallpaperPlain => 'Uni';

  @override
  String get wallpaperSky => 'Ciel';

  @override
  String get wallpaperMint => 'Menthe';

  @override
  String get wallpaperSand => 'Sable';

  @override
  String get wallpaperLavender => 'Lavande';

  @override
  String get wallpaperSunset => 'Coucher de soleil';

  @override
  String get wallpaperDots => 'Points';

  @override
  String get wallpaperNight => 'Nuit';

  @override
  String get chatsSearch => 'Rechercher des discussions';

  @override
  String get chatFilterUnread => 'Non lues';

  @override
  String get requestFormsSend => 'Envoyer une demande';

  @override
  String get requestTypeDescription =>
      'Ce que les membres doivent savoir (facultatif)';

  @override
  String get requestTypeDescriptionHint =>
      'Par exemple : ajoutez une photo du certificat médical.';

  @override
  String get requestTypeAsksDates => 'Demander les jours (du – au)';

  @override
  String get requestTypeAsksDatesHelp =>
      'Désactivez pour les demandes qui ne concernent pas des jours, comme du matériel ou un document.';

  @override
  String get requestTypeNoDays => 'Sans jours';

  @override
  String get requestTypeQuestions => 'Questions';

  @override
  String get requestTypeQuestionsHelp =>
      'Les membres y répondent en envoyant la demande ; les personnes qui la confirment voient les réponses.';

  @override
  String get requestTypeNoQuestions =>
      'Aucune question : les membres ajoutent seulement une note.';

  @override
  String get questionAdd => 'Ajouter une question';

  @override
  String get questionNew => 'Nouvelle question';

  @override
  String get questionEdit => 'Modifier la question';

  @override
  String get questionLabel => 'Question';

  @override
  String get questionLabelHint => 'Par exemple : Où serez-vous ?';

  @override
  String get questionLabelRequired => 'Écrivez la question.';

  @override
  String get questionTypeTitle => 'Type de réponse';

  @override
  String get questionTypeText => 'Réponse courte';

  @override
  String get questionTypeLongText => 'Paragraphe';

  @override
  String get questionTypeNumber => 'Nombre';

  @override
  String get questionTypeDate => 'Date';

  @override
  String get questionTypeYesNo => 'Oui ou non';

  @override
  String get questionTypeChoice => 'Un choix dans une liste';

  @override
  String get questionTypePhoto => 'Photo';

  @override
  String get questionRequired => 'Réponse obligatoire';

  @override
  String get questionOptions => 'Choix, un par ligne';

  @override
  String get questionOptionsTooFew => 'Écrivez au moins deux choix différents.';

  @override
  String get questionDone => 'Terminé';

  @override
  String get questionMoveUp => 'Monter';

  @override
  String get questionDelete => 'Retirer la question';

  @override
  String questionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '1 question',
      zero: 'Aucune question',
    );
    return '$_temp0';
  }

  @override
  String formAnswerMissing(String question) {
    return 'Veuillez répondre : $question';
  }

  @override
  String get formYes => 'Oui';

  @override
  String get formNo => 'Non';

  @override
  String get formChooseDate => 'Choisir une date';

  @override
  String get formChoosePhoto => 'Choisir une photo';

  @override
  String get formPhotoChosen => 'Photo ajoutée';

  @override
  String get chatOnline => 'en ligne';

  @override
  String get chatTypingShort => 'écrit…';

  @override
  String chatLastSeenToday(String time) {
    return 'vu aujourd\'hui à $time';
  }

  @override
  String chatLastSeenYesterday(String time) {
    return 'vu hier à $time';
  }

  @override
  String chatLastSeenOn(String date, String time) {
    return 'vu $date à $time';
  }

  @override
  String get settingsLastSeenOnline => 'Vu à et en ligne';

  @override
  String get lastSeenWho => 'Qui peut voir quand je me suis connecté';

  @override
  String get onlineWho => 'Qui peut voir quand je suis en ligne';

  @override
  String get seenEveryone => 'Tout le monde';

  @override
  String get seenContacts => 'Mes contacts';

  @override
  String get seenNobody => 'Personne';

  @override
  String get onlineSameAsLastSeen => 'Comme « vu à »';

  @override
  String get lastSeenNote =>
      'Si vous ne partagez pas votre « vu à » et votre statut en ligne, vous ne verrez pas ceux des autres.';

  @override
  String get settingsTyping => 'Montrer quand j\'écris';

  @override
  String get settingsTypingHelp =>
      'Désactivé, les personnes de vos discussions ne voient pas « écrit… » pendant que vous écrivez.';

  @override
  String get questionTypeTime => 'Heure';

  @override
  String get questionTypeMultiChoice => 'Plusieurs choix';

  @override
  String get questionTypeFullName => 'Nom complet (rempli)';

  @override
  String get questionTypeMemberId => 'Identifiant (rempli)';

  @override
  String get questionTypePhone => 'Numéro de téléphone (rempli)';

  @override
  String get questionTypeSection => 'Texte pour les membres (sans réponse)';

  @override
  String get questionAutoHelp =>
      'Rempli automatiquement depuis le profil du membre.';

  @override
  String get questionSectionLabel => 'Texte';

  @override
  String get formFromCommunity => 'De la communauté';

  @override
  String get formFromCommunityHelp =>
      'Ce formulaire a été créé par l\'administrateur de la communauté. Vous choisissez qui le confirme et s\'il est ouvert ; si la communauté change ses questions, elles changent ici aussi.';

  @override
  String get formPreview => 'Voir comme un membre';

  @override
  String get formPreviewNoSend => 'Ceci est un aperçu';

  @override
  String get formOpen => 'Ouvert';

  @override
  String get formOpenHelp => 'Les membres peuvent le remplir.';

  @override
  String get formClosedHelp =>
      'Fermé : les membres le voient mais ne peuvent pas le remplir.';

  @override
  String get formClosed => 'Fermé par l\'administrateur';

  @override
  String get formClosedTitle => 'Ce formulaire est fermé';

  @override
  String formClosedBody(String name) {
    return 'L\'administrateur a fermé « $name » pour le moment. Réessayez quand il sera ouvert.';
  }

  @override
  String get formOk => 'OK';

  @override
  String get formChooseTime => 'Choisir une heure';

  @override
  String formFeedbackCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count retours',
      one: '1 retour',
    );
    return '$_temp0';
  }

  @override
  String get formStatusWaiting => 'En attente';

  @override
  String get formStatusReceived => 'Reçu, en attente de réponse';

  @override
  String get formStatusConfirmed => 'Confirmé';

  @override
  String get formStatusRejected => 'Refusé';

  @override
  String get formConfirm => 'Confirmer';

  @override
  String get formConfirmTitle => 'Confirmer cette demande ?';

  @override
  String formConfirmBody(String name) {
    return 'Les informations de ce formulaire sont confirmées. $name verra que sa demande est confirmée.';
  }

  @override
  String get formConfirmedDone => 'Confirmé. Le membre a été prévenu.';

  @override
  String get formReject => 'Refuser';

  @override
  String get formRejectTitle => 'Refuser cette demande ?';

  @override
  String formRejectBody(String name) {
    return 'Écrivez pourquoi. $name le lira.';
  }

  @override
  String get formRejectReason => 'Raison du refus';

  @override
  String get formSaveAndSend => 'Enregistrer et envoyer';

  @override
  String get formRejectedDone => 'Refusé. Le membre lit votre raison.';

  @override
  String formRejectedBecause(String reason) {
    return 'Refusé : $reason';
  }

  @override
  String get formReceived => 'Reçu';

  @override
  String get formReceivedTitle => 'Marquer comme reçu ?';

  @override
  String formReceivedBody(String name) {
    return '$name verra que la demande est arrivée et attend votre réponse. Vous pourrez envoyer un retour plus tard.';
  }

  @override
  String get formReceivedDone => 'Marqué comme reçu.';

  @override
  String get formFeedback => 'Retour';

  @override
  String get formFeedbackTitle => 'Envoyer un retour';

  @override
  String formFeedbackBody(String name) {
    return '$name le lira sous la demande.';
  }

  @override
  String get formFeedbackSent => 'Retour envoyé.';

  @override
  String get formFeedbackHeading => 'Retours';

  @override
  String get formSend => 'Envoyer';

  @override
  String get formWriteSomething => 'Écrivez d\'abord quelque chose.';

  @override
  String formSentOn(String date) {
    return 'Envoyé le $date';
  }

  @override
  String get formDays => 'Jours';

  @override
  String get formEndedDone => 'Terminé.';

  @override
  String get formResponsesHelp =>
      'Touchez un formulaire rempli pour le lire, puis confirmez, refusez, marquez-le reçu ou envoyez un retour.';

  @override
  String get formsTitle => 'Formulaires';

  @override
  String get formsManage => 'Gérer';

  @override
  String get formsFill => 'Remplir';

  @override
  String get formsMine => 'Mes demandes';

  @override
  String get formsResponses => 'Réponses';

  @override
  String get libraryNewForm => 'Formulaire';

  @override
  String get libraryNewFormHelp =>
      'Des questions que les membres remplissent ; chaque groupe choisi reçoit sa propre copie, gérée par son administrateur.';

  @override
  String get libraryFormHelp =>
      'Créez le formulaire une fois et donnez-le aux groupes choisis. Chaque administrateur de groupe choisit qui le confirme et peut le fermer ; vos changements de questions atteignent chaque copie.';

  @override
  String get libraryFormSent =>
      'Formulaire créé. Les groupes choisis l\'ont reçu.';

  @override
  String get libraryFormKind => 'Formulaire';

  @override
  String get readyTitle => 'Prêts à être planifiés';

  @override
  String get readyHelp =>
      'Désactivez un membre et personne ne peut le mettre dans un planning, à la main ou automatiquement, jusqu\'à ce que vous le réactiviez.';

  @override
  String readyCount(int ready, int total) {
    return '$ready sur $total prêts';
  }

  @override
  String get readyAllOn => 'Tous activés';

  @override
  String get readyAllOff => 'Tous désactivés';

  @override
  String get readyOn => 'Prêt';

  @override
  String get readyOff => 'Non planifié';

  @override
  String notifRequestReceived(String form) {
    return 'Votre demande « $form » a été reçue. Attendez la réponse.';
  }

  @override
  String notifRequestFeedback(String name, String form, String body) {
    return '$name a répondu sur « $form » : $body';
  }

  @override
  String get chatPinMessage => 'Épingler';

  @override
  String get chatUnpinMessage => 'Désépingler';

  @override
  String get chatPinHowLong => 'Épingler pour combien de temps ?';

  @override
  String get chatPin30d => '30 jours';

  @override
  String get chatPinned => 'Message épinglé';

  @override
  String chatPinnedCount(int n, int total) {
    return 'Message épinglé $n sur $total';
  }

  @override
  String get chatPinChat => 'Épingler la discussion';

  @override
  String get chatUnpinChat => 'Désépingler la discussion';

  @override
  String lockAfterMinutes(int n) {
    return 'Après $n minutes';
  }

  @override
  String get lockAfterHour => 'Après 1 heure';

  @override
  String get lockAfterIdleHelp => 'quand vous la quittez ou ne la touchez pas';

  @override
  String get notificationsDeleteAll => 'Tout supprimer';

  @override
  String get notificationsDeleteAllTitle =>
      'Supprimer toutes les notifications ?';

  @override
  String get notificationsDeleteAllBody =>
      'Elles sont supprimées de cette liste. Glissez-en une vers la gauche pour ne supprimer qu\'elle.';

  @override
  String get announceDeleteTitle => 'Supprimer cette annonce ?';

  @override
  String get announceDeleteBody =>
      'Elle est supprimée pour tout le monde. Les copies déjà envoyées aux groupes restent.';

  @override
  String get taskHide => 'Retirer';

  @override
  String taskHideTitle(String title) {
    return 'Retirer « $title » de votre liste ?';
  }

  @override
  String get taskHideBody =>
      'Seule votre liste change ; la personne qui a donné la tâche garde tout.';

  @override
  String get homeCommunityAdmin => 'Mes communautés';

  @override
  String get homeManageGroups => 'Groupes';

  @override
  String get homeManageGroupAdmins => 'Administrateurs des groupes';

  @override
  String get homeCommunityTasks => 'Tâches données aux groupes';

  @override
  String get homeCommunityDuties => 'Gardes et postes';

  @override
  String get homeCommunityForms => 'Formulaires donnés aux groupes';

  @override
  String get libraryTasksTitle => 'Tâches données aux groupes';

  @override
  String get libraryFormsTitle => 'Formulaires donnés aux groupes';

  @override
  String get questionTypeFile => 'Joindre un fichier';

  @override
  String get questionTypeFirstName => 'Prénom';

  @override
  String get questionTypeLastName => 'Nom';

  @override
  String get partTitle => 'Titre';

  @override
  String get partFullName => 'Nom complet';

  @override
  String get partUserId => 'Identifiant';

  @override
  String get partPhone => 'Téléphone';

  @override
  String get partMessage => 'Message';

  @override
  String get partImage => 'Joindre une image';

  @override
  String get partFile => 'Joindre un fichier';

  @override
  String get formParts => 'Parties du formulaire';

  @override
  String get formPartsHelp =>
      'Cochez ce dont votre formulaire a besoin ; vous pouvez ajouter vos propres questions plus bas et tout changer plus tard.';

  @override
  String get formChooseFile => 'Choisir un fichier';

  @override
  String get formFileTooBig => 'Le fichier est trop gros (10 Mo au plus).';

  @override
  String get formFileNotOpened => 'Le fichier n\'a pas pu être ouvert.';

  @override
  String get formEdit => 'Modifier';

  @override
  String get formDisable => 'Fermer le formulaire';

  @override
  String get formEnable => 'Ouvrir le formulaire';

  @override
  String get registerTitle => 'Créez votre compte';

  @override
  String get registerBody =>
      'Vos nom complet, votre numéro de téléphone et votre e-mail. Nous envoyons un code à l\'e-mail pour confirmer le compte. Les gens vous trouvent sur DutyLink par votre numéro.';

  @override
  String get registerName => 'Nom complet';

  @override
  String get registerNameRequired => 'Écrivez votre nom complet.';

  @override
  String get registerSubmit => 'Créer un compte';

  @override
  String get registerHaveAccount => 'J\'ai déjà un compte';

  @override
  String get authPassword => 'Mot de passe';

  @override
  String get authPasswordConfirm => 'Retapez le mot de passe';

  @override
  String authPasswordShort(int n) {
    return 'Au moins $n caractères.';
  }

  @override
  String get authPasswordsDiffer => 'Les deux mots de passe sont différents.';

  @override
  String get authShowPassword => 'Afficher le mot de passe';

  @override
  String get authAlreadyRegistered =>
      'Cet e-mail a déjà un compte. Connectez-vous plutôt.';

  @override
  String get authWeakPassword =>
      'Ce mot de passe est trop facile. Choisissez-en un plus long.';

  @override
  String get loginTitle => 'Connexion';

  @override
  String get loginBody =>
      'Avec votre numéro de téléphone (ou votre e-mail) et votre mot de passe.';

  @override
  String get loginSubmit => 'Se connecter';

  @override
  String get loginForgot => 'Mot de passe oublié ?';

  @override
  String get loginWithCode => 'Se connecter avec un code';

  @override
  String get loginNoAccount => 'Créer un compte';

  @override
  String get authForgotTitle => 'Mot de passe oublié';

  @override
  String get authForgotBody =>
      'Écrivez l\'e-mail de votre compte. Nous y envoyons un code ; ensuite, vous choisissez un nouveau mot de passe.';

  @override
  String get setPasswordTitle => 'Choisissez un mot de passe';

  @override
  String get setPasswordBody =>
      'Vous vous connectez avec votre numéro et ce mot de passe.';

  @override
  String get setPasswordSave => 'Enregistrer le mot de passe';

  @override
  String get passwordSaved => 'Mot de passe enregistré.';

  @override
  String get settingsPassword => 'Mot de passe';

  @override
  String get settingsPasswordHelp =>
      'Définir ou changer votre mot de passe de connexion';

  @override
  String get authEmail => 'E-mail';

  @override
  String get authEmailInvalid => 'Entrez une adresse e-mail valide.';

  @override
  String get loginUseEmail => 'Utiliser mon e-mail';

  @override
  String get loginUsePhone => 'Utiliser mon numéro de téléphone';

  @override
  String otpSentToEmail(String email) {
    return 'Nous avons envoyé un code à 6 chiffres à $email. S\'il n\'est pas dans votre boîte de réception, regardez dans les spams.';
  }

  @override
  String get otpChangeEmail => 'Changer l\'e-mail';

  @override
  String get addPhoneTitle => 'Votre numéro de téléphone';

  @override
  String get addPhoneBody =>
      'Les personnes qui ont votre numéro vous trouvent sur DutyLink grâce à lui, comme sur WhatsApp. Vous vous connectez aussi avec lui et votre mot de passe.';

  @override
  String get addPhoneSave => 'Enregistrer le numéro';

  @override
  String get authPhoneTaken =>
      'Ce numéro a déjà un compte. Connectez-vous avec lui, ou écrivez un autre numéro.';

  @override
  String get authEmailNotConfirmed =>
      'Confirmez d\'abord votre e-mail, avec le code que nous y avons envoyé.';
}
