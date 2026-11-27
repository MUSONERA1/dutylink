import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import 'announcements_api.dart';
import 'communities_api.dart';
import 'library_api.dart';

/// The first steps of a new community, for its admin: make a group, make a duty for the groups,
/// tell the group admins. Each step ticks itself off when it is done, and the card goes away when all
/// three are. A person new to the app never has to ask where to begin.
class CommunityGetStarted extends ConsumerWidget {
  const CommunityGetStarted({super.key, required this.communityId});

  final String communityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = ref.watch(communityGroupsProvider(communityId)).valueOrNull;
    final library = ref.watch(libraryItemsProvider(communityId)).valueOrNull;
    final announced = ref
        .watch(communityAnnouncementsProvider(communityId))
        .valueOrNull;
    // Wait until all three are known, so the card does not blink.
    if (groups == null || library == null || announced == null) {
      return const SizedBox.shrink();
    }
    final steps = [
      (
        key: 'step-group',
        done: groups.isNotEmpty,
        title: l10n.startStepGroup,
        help: l10n.startStepGroupHelp,
        button: l10n.tileAddGroup,
        path: '/communities/$communityId/add-group',
      ),
      (
        key: 'step-duty',
        done: library.any((i) => i.isDuty),
        title: l10n.startStepDuty,
        help: l10n.startStepDutyHelp,
        button: l10n.libraryNewDutyFab,
        path: '/communities/$communityId/library/new-duty',
      ),
      (
        key: 'step-announce',
        done: announced.isNotEmpty,
        title: l10n.startStepAnnounce,
        help: l10n.startStepAnnounceHelp,
        button: l10n.announceNew,
        path: '/communities/$communityId/announcements',
      ),
    ];
    if (steps.every((s) => s.done)) return const SizedBox.shrink();
    final next = steps.firstWhere((s) => !s.done);
    final text = Theme.of(context).textTheme;
    return Padding(
      key: const Key('get-started'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.startTitle, style: text.titleMedium),
              const SizedBox(height: 8),
              for (final s in steps)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        s.done
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        key: Key('${s.key}-${s.done ? 'done' : 'todo'}'),
                        size: 20,
                        color: s.done ? statusOk : navy,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.title,
                              style: text.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                decoration: s.done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            if (!s.done) Text(s.help, style: text.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('get-started-next'),
                  onPressed: () => context.push(next.path),
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(next.button),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
