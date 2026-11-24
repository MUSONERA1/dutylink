import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../profile/avatar_view.dart';
import 'blocks_repository.dart';
import 'contacts_service.dart';

/// "Contacts on DutyLink": people from the address book who use the app.
/// Later phases reuse this list as the invite picker for groups and chats.
class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final access = ref.watch(contactsAccessProvider);
    final matches = ref.watch(contactsOnDutyLinkProvider);

    Widget body;
    if (access.valueOrNull == ContactsAccess.denied) {
      body = _Message(
        text: l10n.contactsNoPermission,
        action: FilledButton(
          onPressed: () async {
            await ref.read(contactsServiceProvider).requestAccess();
            ref.invalidate(contactsAccessProvider);
            ref.invalidate(contactsOnDutyLinkProvider);
          },
          child: Text(l10n.contactsAllow),
        ),
      );
    } else {
      body = matches.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _Message(
          text: l10n.contactsFailed,
          action: OutlinedButton(
            onPressed: () => ref.invalidate(contactsOnDutyLinkProvider),
            child: Text(l10n.apiRetry),
          ),
        ),
        data: (list) => list.isEmpty
            ? _Message(text: l10n.contactsEmpty)
            : ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) => _ContactTile(match: list[i]),
              ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.contactsOnTitle),
        actions: [
          IconButton(
            tooltip: l10n.contactsRefresh,
            onPressed: () => ref.invalidate(contactsOnDutyLinkProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: body,
    );
  }
}

class _ContactTile extends ConsumerWidget {
  const _ContactTile({required this.match});

  final ContactMatch match;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      leading: AvatarView(name: match.displayName, photoPath: match.photoPath),
      title: Text(match.displayName),
      subtitle: match.about == null ? null : Text(match.about!),
      trailing: PopupMenuButton<String>(
        onSelected: (_) async {
          final messenger = ScaffoldMessenger.of(context);
          await ref.read(blocksRepositoryProvider).block(match.id);
          ref.invalidate(contactsOnDutyLinkProvider);
          ref.invalidate(blockedUsersProvider);
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.contactsBlocked(match.displayName))),
          );
        },
        itemBuilder: (_) => [
          PopupMenuItem(value: 'block', child: Text(l10n.contactsBlock)),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
