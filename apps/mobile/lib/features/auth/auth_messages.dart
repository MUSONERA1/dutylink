import '../../l10n/app_localizations.dart';
import 'auth_repository.dart';

String authFailureMessage(AppLocalizations l10n, Object error) {
  final kind = error is AuthFailure ? error.kind : AuthFailureKind.other;
  switch (kind) {
    case AuthFailureKind.wrongCode:
      return l10n.authWrongCode;
    case AuthFailureKind.invalidLogin:
      return l10n.authInvalidLogin;
    case AuthFailureKind.alreadyRegistered:
      return l10n.authAlreadyRegistered;
    case AuthFailureKind.weakPassword:
      return l10n.authWeakPassword;
    case AuthFailureKind.phoneTaken:
      return l10n.authPhoneTaken;
    case AuthFailureKind.emailNotConfirmed:
      return l10n.authEmailNotConfirmed;
    case AuthFailureKind.tooManyRequests:
      return l10n.authTooMany;
    case AuthFailureKind.notEnabled:
      return l10n.authNotEnabled;
    case AuthFailureKind.network:
      return l10n.authNetwork;
    case AuthFailureKind.other:
      return l10n.authGeneric;
  }
}
