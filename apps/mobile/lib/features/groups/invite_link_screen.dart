import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../l10n/app_localizations.dart';
import 'group_widgets.dart';
import 'groups_api.dart';
import 'groups_models.dart';

/// Invite link and QR code (FR-8). Using the link creates a join request.
class InviteLinkScreen extends ConsumerWidget {
  const InviteLinkScreen({super.key, required this.groupId});

  final String groupId;

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      ref.invalidate(inviteLinkProvider(groupId));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final api = ref.watch(groupsApiProvider);
    final link = ref.watch(inviteLinkProvider(groupId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.linkTitle)),
      body: link.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (token) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(l10n.linkBody, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 24),
            if (token == null) ...[
              Text(l10n.linkNone, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () =>
                    _run(context, ref, () => api.createInviteLink(groupId)),
                child: Text(l10n.linkCreate),
              ),
            ] else ...[
              Center(
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(12),
                  child: QrImageView(
                    data: inviteLinkFor(token),
                    size: 220,
                    semanticsLabel: l10n.groupInviteLink,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SelectableText(
                inviteLinkFor(token),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(
                    ClipboardData(text: inviteLinkFor(token)),
                  );
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.linkCopied)),
                  );
                },
                icon: const Icon(Icons.copy),
                label: Text(l10n.linkCopy),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () =>
                    _run(context, ref, () => api.createInviteLink(groupId)),
                child: Text(l10n.linkNew),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () =>
                    _run(context, ref, () => api.revokeInviteLink(groupId)),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                child: Text(l10n.linkRevoke),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
