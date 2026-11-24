import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../profile/avatar_view.dart';
import 'group_widgets.dart';
import 'groups_api.dart';

/// Requests that came in through the invite link, for the admin to approve or reject.
class JoinRequestsScreen extends ConsumerWidget {
  const JoinRequestsScreen({super.key, required this.groupId});

  final String groupId;

  Future<void> _decide(
    BuildContext context,
    WidgetRef ref,
    String requestId, {
    required bool approve,
  }) async {
    try {
      await ref
          .read(groupsApiProvider)
          .decideJoinRequest(requestId, approve: approve);
      ref.invalidate(joinRequestsProvider(groupId));
      ref.invalidate(groupMembersProvider(groupId));
      ref.invalidate(myGroupsProvider);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final requests = ref.watch(joinRequestsProvider(groupId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.requestsTitle)),
      body: requests.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (list) => list.isEmpty
            ? Center(child: Text(l10n.requestsEmpty))
            : ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final r = list[i];
                  return ListTile(
                    leading: AvatarView(
                      name: r.displayName,
                      photoPath: r.photoPath,
                    ),
                    title: Text(r.displayName),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: l10n.reject,
                          onPressed: () =>
                              _decide(context, ref, r.id, approve: false),
                          icon: const Icon(Icons.close),
                        ),
                        IconButton.filled(
                          tooltip: l10n.approve,
                          onPressed: () =>
                              _decide(context, ref, r.id, approve: true),
                          icon: const Icon(Icons.check),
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
