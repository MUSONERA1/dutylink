import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../contacts/contacts_service.dart';
import '../profile/avatar_view.dart';
import 'group_widgets.dart';
import 'groups_api.dart';

/// Pick people from "Contacts on DutyLink" to invite (multi-select).
class InviteContactsScreen extends ConsumerStatefulWidget {
  const InviteContactsScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<InviteContactsScreen> createState() =>
      _InviteContactsScreenState();
}

class _InviteContactsScreenState extends ConsumerState<InviteContactsScreen> {
  final _selected = <String>{};
  bool _sending = false;

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sending = true);
    try {
      final sent = await ref
          .read(groupsApiProvider)
          .invite(widget.groupId, _selected.toList());
      messenger.showSnackBar(
        SnackBar(
          content: Text(sent > 0 ? l10n.inviteSent(sent) : l10n.inviteNoneSent),
        ),
      );
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final contacts = ref.watch(contactsOnDutyLinkProvider);
    final members = ref.watch(groupMembersProvider(widget.groupId));
    final memberIds = members.valueOrNull?.map((m) => m.userId).toSet() ?? {};

    return Scaffold(
      appBar: AppBar(title: Text(l10n.inviteTitle)),
      body: contacts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.contactsFailed)),
        data: (all) {
          final list = all.where((c) => !memberIds.contains(c.id)).toList();
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.inviteNone, textAlign: TextAlign.center),
              ),
            );
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final c = list[i];
              return CheckboxListTile(
                value: _selected.contains(c.id),
                onChanged: (v) => setState(() {
                  if (v == true) {
                    _selected.add(c.id);
                  } else {
                    _selected.remove(c.id);
                  }
                }),
                secondary: AvatarView(
                  name: c.displayName,
                  photoPath: c.photoPath,
                ),
                title: Text(c.displayName),
                subtitle: c.about == null ? null : Text(c.about!),
              );
            },
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: (_selected.isEmpty || _sending) ? null : _send,
            child: Text(l10n.inviteSend(_selected.length)),
          ),
        ),
      ),
    );
  }
}
