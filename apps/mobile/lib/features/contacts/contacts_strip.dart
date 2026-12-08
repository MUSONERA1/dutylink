import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import '../chat/chat_api.dart';
import '../groups/group_widgets.dart';
import '../profile/avatar_view.dart';
import 'contacts_service.dart';

/// At the top of Chats: the people of my phone who use DutyLink, round pictures with their first
/// name (as saved in my phone); tap one to chat, or See all. Before contacts access is allowed, one
/// card asks for it. Nothing shows when it cannot be known (no contacts, no access to the plugin).
class ContactsStrip extends ConsumerWidget {
  const ContactsStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final access = ref.watch(contactsAccessProvider).valueOrNull;
    if (access == ContactsAccess.denied) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        child: SurfaceCard(
          key: const Key('contacts-allow-card'),
          padding: const EdgeInsets.all(12),
          onTap: () async {
            await ref.read(contactsServiceProvider).requestAccess();
            ref.invalidate(contactsAccessProvider);
            ref.invalidate(addressBookProvider);
          },
          child: Row(
            children: [
              const IconTile(Icons.contacts_outlined, tone: Tone.sky),
              const SizedBox(width: 12),
              Expanded(
                child: Text(l10n.contactsFindFriends, style: text.bodyMedium),
              ),
              Text(
                l10n.contactsAllowShort,
                style: text.labelLarge?.copyWith(color: sky),
              ),
            ],
          ),
        ),
      );
    }
    final people = ref.watch(addressBookProvider).valueOrNull?.onDutyLink;
    if (people == null || people.isEmpty) return const SizedBox.shrink();

    Future<void> chat(ContactMatch c) async {
      try {
        final id = await ref.read(chatApiProvider).directConversation(c.id);
        if (context.mounted) context.push('/chat/$id');
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    }

    return Column(
      key: const Key('contacts-strip'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.contactsOnDutyLink(people.length),
                  style: text.titleSmall,
                ),
              ),
              TextButton(
                key: const Key('contacts-see-all'),
                onPressed: () => context.push('/contacts'),
                child: Text(l10n.contactsSeeAll),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 92,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            children: [
              for (final c in people.take(20))
                InkWell(
                  key: Key('strip-${c.id}'),
                  borderRadius: BorderRadius.circular(Radii.m),
                  onTap: () => chat(c),
                  child: SizedBox(
                    width: 72,
                    child: Column(
                      children: [
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: brandGradient,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: white,
                              shape: BoxShape.circle,
                            ),
                            child: AvatarView(
                              name: c.name,
                              photoPath: c.photoPath,
                              radius: 24,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          c.name.split(' ').first,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
