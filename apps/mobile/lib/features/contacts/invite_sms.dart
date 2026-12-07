import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';

/// Where people get the app. Set at build time (--dart-define=APP_LINK=...) when the store page or
/// another download page exists; the Google Play page of the app otherwise.
const appLink = String.fromEnvironment(
  'APP_LINK',
  defaultValue: 'https://play.google.com/store/apps/details?id=rw.dutylink',
);

/// Opens the phone's SMS app to [phone] with an invitation to DutyLink already written, as WhatsApp
/// does for contacts who do not use it yet. Nothing is sent without the person pressing Send.
Future<void> inviteBySms(BuildContext context, String phone) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final uri = Uri.parse(
    'sms:$phone?body=${Uri.encodeComponent(l10n.inviteSmsText(appLink))}',
  );
  var opened = false;
  try {
    opened = await launchUrl(uri);
  } catch (_) {
    opened = false;
  }
  if (!opened) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.inviteSmsNoApp)));
  }
}
