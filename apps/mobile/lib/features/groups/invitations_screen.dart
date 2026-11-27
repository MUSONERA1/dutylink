import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../app/theme.dart';

import '../../l10n/app_localizations.dart';
import '../communities/communities_api.dart';
import 'group_widgets.dart';
import 'groups_api.dart';

/// Everything waiting for my answer: group invitations, requests to administer a
/// group (from a community admin) and communities inviting one of my groups.
class InvitationsScreen extends ConsumerWidget {
  const InvitationsScreen({super.key});

  Future<void> _do(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
    ref.invalidate(myInvitationsProvider);
    ref.invalidate(myAssignmentsProvider);
    ref.invalidate(myCommunityInvitesProvider);
    ref.invalidate(myGroupsProvider);
    ref.invalidate(myCommunitiesProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groupApi = ref.watch(groupsApiProvider);
    final communityApi = ref.watch(communitiesApiProvider);
    final invitations = ref.watch(myInvitationsProvider);
    final assignments = ref.watch(myAssignmentsProvider);
    final communityInvites = ref.watch(myCommunityInvitesProvider);
    final dateFormat = DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    );
    final text = Theme.of(context).textTheme;

    final loading =
        invitations.isLoading ||
        assignments.isLoading ||
        communityInvites.isLoading;
    final error =
        invitations.error ?? assignments.error ?? communityInvites.error;
    final groupList = invitations.valueOrNull ?? const [];
    final adminList = assignments.valueOrNull ?? const [];
    final inviteList = communityInvites.valueOrNull ?? const [];
    final empty = groupList.isEmpty && adminList.isEmpty && inviteList.isEmpty;

    Widget answerRow(VoidCallback decline, VoidCallback accept) => Row(
      children: [
        Expanded(
          child: OutlinedButton(onPressed: decline, child: Text(l10n.decline)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            style: compactButton,
            onPressed: accept,
            child: Text(l10n.accept),
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.invitationsTitle)),
      body: loading && empty
          ? const Center(child: CircularProgressIndicator())
          : error != null && empty
          ? Center(child: Text(groupErrorMessage(l10n, error)))
          : empty
          ? Center(child: Text(l10n.invitationsEmpty))
          : ListView(
              children: [
                for (final inv in groupList)
                  Padding(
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
                                  Text(inv.groupName, style: text.titleMedium),
                                  Text(l10n.invitationFrom(inv.invitedByName)),
                                  Text(
                                    l10n.invitationExpires(
                                      dateFormat.format(
                                        inv.expiresAt.toLocal(),
                                      ),
                                    ),
                                    style: text.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        answerRow(
                          () => _do(
                            context,
                            ref,
                            () => groupApi.respond(inv.id, accept: false),
                          ),
                          () => _do(
                            context,
                            ref,
                            () => groupApi.respond(inv.id, accept: true),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (adminList.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Text(
                      l10n.invitationsAdminRequests,
                      style: text.titleMedium,
                    ),
                  ),
                  for (final a in adminList)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.assignmentTitle(a.groupName),
                            style: text.titleMedium,
                          ),
                          Text(
                            l10n.assignmentBody(
                              a.assignedByName,
                              a.communityName,
                            ),
                          ),
                          const SizedBox(height: 12),
                          answerRow(
                            () => _do(
                              context,
                              ref,
                              () => communityApi.respondAssignment(
                                a.id,
                                accept: false,
                              ),
                            ),
                            () => _do(
                              context,
                              ref,
                              () => communityApi.respondAssignment(
                                a.id,
                                accept: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                if (inviteList.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Text(
                      l10n.invitationsCommunityInvites,
                      style: text.titleMedium,
                    ),
                  ),
                  for (final c in inviteList)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.groupName, style: text.titleMedium),
                          Text(l10n.communityInviteBody(c.communityName)),
                          const SizedBox(height: 12),
                          answerRow(
                            () => _do(
                              context,
                              ref,
                              () => communityApi.respondCommunityInvite(
                                c.id,
                                accept: false,
                              ),
                            ),
                            () => _do(
                              context,
                              ref,
                              () => communityApi.respondCommunityInvite(
                                c.id,
                                accept: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}
