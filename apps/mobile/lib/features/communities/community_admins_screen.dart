import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../profile/avatar_view.dart';
import 'communities_api.dart';
import 'person_picker.dart';

/// Community admins (the creator and co-admins).
class CommunityAdminsScreen extends ConsumerWidget {
  const CommunityAdminsScreen({super.key, required this.communityId});

  final String communityId;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final person = await pickPerson(context, communityId: communityId);
    if (person == null || !context.mounted) return;
    try {
      await ref.read(communitiesApiProvider).addAdmin(communityId, person.id);
      ref.invalidate(communityAdminsProvider(communityId));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    String userId,
  ) async {
    try {
      await ref.read(communitiesApiProvider).removeAdmin(communityId, userId);
      ref.invalidate(communityAdminsProvider(communityId));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final admins = ref.watch(communityAdminsProvider(communityId));
    final canEdit =
        ref.watch(communityProvider(communityId)).valueOrNull?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.coAdminsTitle)),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => _add(context, ref),
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(l10n.coAdminAdd),
            )
          : null,
      body: admins.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (list) => ListView.separated(
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final a = list[i];
            return ListTile(
              leading: AvatarView(name: a.displayName, photoPath: a.photoPath),
              title: Text(a.displayName),
              trailing: a.isCreator
                  ? Chip(label: Text(l10n.coAdminCreator))
                  : canEdit
                  ? IconButton(
                      tooltip: l10n.coAdminRemove,
                      onPressed: () => _remove(context, ref, a.userId),
                      icon: const Icon(Icons.person_remove_outlined),
                    )
                  : null,
            );
          },
        ),
      ),
    );
  }
}
