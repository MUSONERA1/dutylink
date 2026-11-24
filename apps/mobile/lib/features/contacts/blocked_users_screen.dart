import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../profile/avatar_view.dart';
import 'blocks_repository.dart';
import 'contacts_service.dart';

class BlockedUsersScreen extends ConsumerWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final blocked = ref.watch(blockedUsersProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.blockedTitle)),
      body: blocked.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.authGeneric)),
        data: (list) => list.isEmpty
            ? Center(child: Text(l10n.blockedEmpty))
            : ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final user = list[i];
                  return ListTile(
                    leading: AvatarView(name: user.displayName),
                    title: Text(user.displayName),
                    trailing: TextButton(
                      onPressed: () async {
                        await ref
                            .read(blocksRepositoryProvider)
                            .unblock(user.id);
                        ref.invalidate(blockedUsersProvider);
                        ref.invalidate(contactsOnDutyLinkProvider);
                      },
                      child: Text(l10n.unblock),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
