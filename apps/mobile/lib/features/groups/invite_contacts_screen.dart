import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import '../contacts/contacts_service.dart';
import '../contacts/invite_sms.dart';
import '../profile/avatar_view.dart';
import 'group_widgets.dart';
import 'groups_api.dart';

/// Add people to a group, as in WhatsApp: tick contacts who use DutyLink (shown under the name saved
/// in the phone), or type a number that is not in the contacts. Each person gets an invitation to
/// accept. A number nobody uses yet can be invited to install DutyLink by SMS.
class InviteContactsScreen extends ConsumerStatefulWidget {
  const InviteContactsScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<InviteContactsScreen> createState() =>
      _InviteContactsScreenState();
}

class _InviteContactsScreenState extends ConsumerState<InviteContactsScreen> {
  final _selected = <String>{};

  /// People found by typing their number (not in my contacts).
  final _typed = <ContactMatch>[];
  final _search = TextEditingController();
  String _query = '';
  bool _sending = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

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

  Future<void> _addByNumber(Set<String> memberIds) async {
    final l10n = AppLocalizations.of(context);
    final typed = await showDialog<String>(
      context: context,
      builder: (_) => const _NumberDialog(),
    );
    if (typed == null || typed.trim().isEmpty || !mounted) return;
    final country = await ref.read(myCountryProvider.future);
    ContactMatch? found;
    try {
      found = await ref
          .read(contactsServiceProvider)
          .findNumber(typed, defaultCountry: country);
    } catch (e) {
      if (mounted) showError(context, e);
      return;
    }
    if (!mounted) return;
    if (found == null) {
      final invite = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.addNumberNotFoundTitle),
          content: Text(l10n.addNumberNotFound(typed.trim())),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('number-invite-sms'),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.contactsInvite),
            ),
          ],
        ),
      );
      if (invite == true && mounted) {
        await inviteBySms(context, typed.trim());
      }
      return;
    }
    final person = found;
    if (memberIds.contains(person.id)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(l10n.addNumberAlreadyMember(person.name))),
        );
      return;
    }
    setState(() {
      if (!_typed.any((t) => t.id == person.id)) _typed.add(person);
      _selected.add(person.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final book = ref.watch(addressBookProvider);
    final members = ref.watch(groupMembersProvider(widget.groupId));
    final memberIds = members.valueOrNull?.map((m) => m.userId).toSet() ?? {};
    final q = _query.trim().toLowerCase();
    final digits = q.replaceAll(RegExp(r'[^0-9]'), '');
    bool shown(String name, String? phone) =>
        q.isEmpty ||
        name.toLowerCase().contains(q) ||
        (digits.isNotEmpty && (phone ?? '').contains(digits));

    Widget person(ContactMatch c) => CheckboxListTile(
      key: Key('pick-${c.id}'),
      value: _selected.contains(c.id),
      onChanged: (v) => setState(() {
        if (v == true) {
          _selected.add(c.id);
        } else {
          _selected.remove(c.id);
        }
      }),
      secondary: AvatarView(name: c.name, photoPath: c.photoPath),
      title: Text(c.name),
      subtitle: Text(
        c.about?.trim().isNotEmpty == true ? c.about! : (c.phone ?? ''),
        maxLines: 1,
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.inviteTitle)),
      body: book.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.contactsFailed)),
        data: (all) {
          final typedIds = {for (final t in _typed) t.id};
          final list = all.onDutyLink
              .where(
                (c) =>
                    !memberIds.contains(c.id) &&
                    !typedIds.contains(c.id) &&
                    shown(c.name, c.phone),
              )
              .toList();
          return ListView(
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: TextField(
                  key: const Key('invite-search'),
                  controller: _search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: l10n.contactsSearch,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              ListTile(
                key: const Key('add-by-number'),
                leading: const CircleAvatar(
                  backgroundColor: navy,
                  child: Icon(Icons.dialpad, color: white),
                ),
                title: Text(l10n.addByNumber),
                subtitle: Text(l10n.addByNumberHelp),
                onTap: () => _addByNumber(memberIds),
              ),
              for (final t in _typed) person(t),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  l10n.contactsOnDutyLink(list.length),
                  style: text.titleSmall?.copyWith(color: textMuted),
                ),
              ),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(l10n.inviteNone),
                ),
              for (final c in list) person(c),
              // My contacts who do not use DutyLink yet: an SMS with the link, as in WhatsApp. Once
              // they sign in with that number they appear above, to add.
              if (all.toInvite.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text(
                    l10n.contactsToInvite(all.toInvite.length),
                    style: text.titleSmall?.copyWith(color: textMuted),
                  ),
                ),
                for (final c in all.toInvite.where(
                  (c) => shown(c.name, c.phone),
                ))
                  ListTile(
                    key: Key('group-invite-${c.phone}'),
                    leading: InitialsPicture(name: c.name),
                    title: Text(c.name),
                    subtitle: Text(c.phone),
                    trailing: TextButton(
                      key: Key('group-invite-sms-${c.phone}'),
                      onPressed: () => inviteBySms(context, c.phone),
                      child: Text(l10n.contactsInvite),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            key: const Key('invite-send'),
            onPressed: (_selected.isEmpty || _sending) ? null : _send,
            child: Text(l10n.inviteSend(_selected.length)),
          ),
        ),
      ),
    );
  }
}

/// Typing a phone number, with or without the country code (0788 123 456 or +250 788 123 456).
class _NumberDialog extends StatefulWidget {
  const _NumberDialog();

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  final _number = TextEditingController();

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.addByNumber),
      content: TextField(
        key: const Key('number-field'),
        controller: _number,
        autofocus: true,
        keyboardType: TextInputType.phone,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.phone),
          hintText: l10n.addByNumberHint,
        ),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('number-find'),
          onPressed: () => Navigator.pop(context, _number.text),
          child: Text(l10n.addByNumberFind),
        ),
      ],
    );
  }
}
