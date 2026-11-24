import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import 'group_widgets.dart';
import 'groups_api.dart';

/// Invitations I received. Accept to join; decline to ignore (FR-7).
class InvitationsScreen extends ConsumerWidget {
  const InvitationsScreen({super.key});

  Future<void> _respond(
    BuildContext context,
    WidgetRef ref,
    String id, {
    required bool accept,
  }) async {
    try {
      await ref.read(groupsApiProvider).respond(id, accept: accept);
      ref.invalidate(myInvitationsProvider);
      ref.invalidate(myGroupsProvider);
    } catch (e) {
      if (context.mounted) showError(context, e);
      ref.invalidate(myInvitationsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final invitations = ref.watch(myInvitationsProvider);
    final dateFormat = DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.invitationsTitle)),
      body: invitations.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (list) => list.isEmpty
            ? Center(child: Text(l10n.invitationsEmpty))
            : ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final inv = list[i];
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            GroupAvatar(
                              name: inv.groupName,
                              photoPath: inv.groupPhotoPath,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    inv.groupName,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  Text(l10n.invitationFrom(inv.invitedByName)),
                                  Text(
                                    l10n.invitationExpires(
                                      dateFormat.format(
                                        inv.expiresAt.toLocal(),
                                      ),
                                    ),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _respond(
                                  context,
                                  ref,
                                  inv.id,
                                  accept: false,
                                ),
                                child: Text(l10n.decline),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton(
                                onPressed: () => _respond(
                                  context,
                                  ref,
                                  inv.id,
                                  accept: true,
                                ),
                                child: Text(l10n.accept),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
