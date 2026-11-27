import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../l10n/app_localizations.dart';
import 'groups_api.dart';

/// Round group picture (signed URL from the private bucket) or the group's initial.
class GroupAvatar extends ConsumerWidget {
  const GroupAvatar({
    super.key,
    required this.name,
    this.photoPath,
    this.radius = 24,
  });

  final String name;
  final String? photoPath;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = photoPath == null
        ? null
        : ref.watch(groupPhotoUrlProvider(photoPath)).valueOrNull;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final scheme = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: radius,
      backgroundColor: scheme.secondaryContainer,
      foregroundColor: scheme.onSecondaryContainer,
      backgroundImage: url == null ? null : NetworkImage(url),
      child: url == null
          ? Text(initial, style: TextStyle(fontSize: radius * 0.8))
          : null,
    );
  }
}

/// Turns a failed call into a message: our own readable database messages
/// (P0001), "not allowed" (42501), otherwise a generic error.
String groupErrorMessage(AppLocalizations l10n, Object error) {
  if (error is PostgrestException) {
    if (error.code == '42501') return l10n.errorForbidden;
    if (error.code == 'PT404') return l10n.errorNotFound;
    if (error.code == 'P0001' || error.code == '22023') return error.message;
  }
  return l10n.errorGeneric;
}

/// Shows an error message in a snack bar.
void showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(groupErrorMessage(AppLocalizations.of(context), error)),
    ),
  );
}

/// A confirmation dialog; true when the user confirmed.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: destructive
              ? TextButton.styleFrom(
                  foregroundColor: Theme.of(ctx).colorScheme.error,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok == true;
}
