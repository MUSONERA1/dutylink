import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../chat/chat_api.dart';
import '../groups/group_widgets.dart';
import '../profile/avatar_view.dart';
import 'blocks_repository.dart';
import 'contacts_service.dart';
import 'invite_sms.dart';

/// My contacts, as WhatsApp shows them: the people of my phone who use DutyLink (under the name I
/// saved them with; tap one to chat), then the others, each with an Invite button that writes an
/// SMS with the link to the app.
class ContactsScreen extends ConsumerStatefulWidget {
  const ContactsScreen({super.key});

  @override
  ConsumerState<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends ConsumerState<ContactsScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(String name, String? phone) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final digits = q.replaceAll(RegExp(r'[^0-9]'), '');
    return name.toLowerCase().contains(q) ||
        (digits.isNotEmpty && (phone ?? '').contains(digits));
  }

  Future<void> _chat(ContactMatch c) async {
    try {
      final id = await ref.read(chatApiProvider).directConversation(c.id);
      if (mounted) context.push('/chat/$id');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final access = ref.watch(contactsAccessProvider);
    final book = ref.watch(addressBookProvider);

    Widget header(String label) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Text(label, style: text.titleSmall?.copyWith(color: textMuted)),
    );

    Widget body;
    if (access.valueOrNull == ContactsAccess.denied) {
      body = _Message(
        text: l10n.contactsNoPermission,
        action: FilledButton(
          onPressed: () async {
            await ref.read(contactsServiceProvider).requestAccess();
            ref.invalidate(contactsAccessProvider);
            ref.invalidate(addressBookProvider);
          },
          child: Text(l10n.contactsAllow),
        ),
      );
    } else {
      body = book.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _Message(
          text: l10n.contactsFailed,
          action: OutlinedButton(
            onPressed: () => ref.invalidate(addressBookProvider),
            child: Text(l10n.apiRetry),
          ),
        ),
        data: (all) {
          final on = all.onDutyLink
              .where((c) => _matches(c.name, c.phone))
              .toList();
          final invite = all.toInvite
              .where((c) => _matches(c.name, c.phone))
              .toList();
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: TextField(
                  key: const Key('contacts-search'),
                  controller: _search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: l10n.contactsSearch,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              header(l10n.contactsOnDutyLink(all.onDutyLink.length)),
              if (all.onDutyLink.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(l10n.contactsEmpty, style: text.bodyMedium),
                ),
              for (final c in on) _OnDutyLinkTile(match: c, onTap: _chat),
              if (all.toInvite.isNotEmpty) ...[
                header(l10n.contactsToInvite(all.toInvite.length)),
                for (final c in invite)
                  ListTile(
                    key: Key('invite-${c.phone}'),
                    leading: CircleAvatar(
                      backgroundColor: surfaceSoft,
                      child: Text(
                        c.name.isEmpty ? '?' : c.name[0].toUpperCase(),
                        style: const TextStyle(color: textMuted),
                      ),
                    ),
                    title: Text(c.name),
                    subtitle: Text(c.phone),
                    trailing: TextButton(
                      key: Key('invite-sms-${c.phone}'),
                      onPressed: () => inviteBySms(context, c.phone),
                      child: Text(l10n.contactsInvite),
                    ),
                  ),
              ],
            ],
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.contactsTitle),
        actions: [
          IconButton(
            tooltip: l10n.contactsRefresh,
            onPressed: () => ref.invalidate(addressBookProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: body,
    );
  }
}

class _OnDutyLinkTile extends ConsumerWidget {
  const _OnDutyLinkTile({required this.match, required this.onTap});

  final ContactMatch match;
  final ValueChanged<ContactMatch> onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = match;
    // Under my name for them, the line they wrote about themselves (or their own name, or number).
    final line = c.about?.trim().isNotEmpty == true
        ? c.about!
        : (c.displayName != c.name ? '~ ${c.displayName}' : (c.phone ?? ''));
    return ListTile(
      key: Key('contact-${c.id}'),
      leading: AvatarView(name: c.name, photoPath: c.photoPath),
      title: Text(c.name),
      subtitle: line.isEmpty ? null : Text(line, maxLines: 1),
      onTap: () => onTap(c),
      trailing: PopupMenuButton<String>(
        tooltip: l10n.contactsMore,
        onSelected: (_) async {
          final messenger = ScaffoldMessenger.of(context);
          await ref.read(blocksRepositoryProvider).block(c.id);
          ref.invalidate(addressBookProvider);
          ref.invalidate(blockedUsersProvider);
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.contactsBlocked(c.name))),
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
