import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../contacts/contacts_service.dart';
import '../profile/avatar_view.dart';
import 'communities_api.dart';

/// A person chosen in [pickPerson].
class PickedPerson {
  const PickedPerson({required this.id, required this.name});

  final String id;
  final String name;
}

/// Choose someone from the community directory and from "Contacts on DutyLink".
/// Only people the server can already show to you appear here (V-6).
Future<PickedPerson?> pickPerson(
  BuildContext context, {
  required String communityId,
}) {
  return showModalBottomSheet<PickedPerson>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _PersonPicker(communityId: communityId),
  );
}

class _PersonPicker extends ConsumerWidget {
  const _PersonPicker({required this.communityId});

  final String communityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final directory = ref.watch(directoryProvider((communityId, '')));
    final contacts = ref.watch(contactsOnDutyLinkProvider);

    final seen = <String>{};
    final people = <PickedPerson>[];
    for (final d in directory.valueOrNull ?? const []) {
      if (seen.add(d.userId)) {
        people.add(PickedPerson(id: d.userId, name: d.displayName));
      }
    }
    for (final c in contacts.valueOrNull ?? const []) {
      if (seen.add(c.id)) {
        people.add(PickedPerson(id: c.id, name: c.displayName));
      }
    }

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.pickPersonTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Expanded(
              child: (directory.isLoading && people.isEmpty)
                  ? const Center(child: CircularProgressIndicator())
                  : people.isEmpty
                  ? Center(child: Text(l10n.directoryEmpty))
                  : ListView.builder(
                      itemCount: people.length,
                      itemBuilder: (context, i) => ListTile(
                        leading: AvatarView(name: people[i].name),
                        title: Text(people[i].name),
                        onTap: () => Navigator.of(context).pop(people[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
