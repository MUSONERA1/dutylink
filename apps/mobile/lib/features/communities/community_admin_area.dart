import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import 'communities_api.dart';

/// On Home, for each community I run: its groups, the admins of its groups, and what the
/// community gave the groups (tasks, duties with their posts, forms), one tap away.
class CommunityAdminArea extends ConsumerWidget {
  const CommunityAdminArea({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final mine = (ref.watch(myCommunitiesProvider).valueOrNull ?? const [])
        .where((c) => c.isAdmin)
        .toList();
    if (mine.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const Key('community-admin-area'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(l10n.homeCommunityAdmin, style: text.titleMedium),
        ),
        for (final c in mine)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SurfaceCard(
              key: Key('community-admin-${c.id}'),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => context.push('/communities/${c.id}'),
                    child: Row(
                      children: [
                        const IconTile(Icons.diversity_3, tone: Tone.violet),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            c.name,
                            style: text.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    // Tall enough for a picture and two lines, even on a small phone.
                    childAspectRatio: 0.9,
                    children: [
                      for (final (key, icon, tone, label, path) in [
                        (
                          'groups',
                          Icons.groups_2_outlined,
                          Tone.sky,
                          l10n.homeManageGroups,
                          '/communities/${c.id}/groups',
                        ),
                        (
                          'group-admins',
                          Icons.admin_panel_settings_outlined,
                          Tone.brand,
                          l10n.homeManageGroupAdmins,
                          '/communities/${c.id}/groups',
                        ),
                        (
                          'tasks',
                          Icons.task_alt,
                          Tone.leaf,
                          l10n.homeCommunityTasks,
                          '/communities/${c.id}/library/tasks',
                        ),
                        (
                          'duties',
                          Icons.assignment_outlined,
                          Tone.sun,
                          l10n.homeCommunityDuties,
                          '/communities/${c.id}/library/duties',
                        ),
                        (
                          'forms',
                          Icons.dynamic_form_outlined,
                          Tone.rose,
                          l10n.homeCommunityForms,
                          '/communities/${c.id}/library/forms',
                        ),
                        (
                          'announce',
                          Icons.campaign_outlined,
                          Tone.violet,
                          l10n.communityTabAnnouncements,
                          '/communities/${c.id}/announcements',
                        ),
                      ])
                        InkWell(
                          key: Key('community-admin-${c.id}-$key'),
                          borderRadius: BorderRadius.circular(Radii.m),
                          onTap: () => context.push(path),
                          child: Container(
                            decoration: BoxDecoration(
                              color: surfaceSoft,
                              borderRadius: BorderRadius.circular(Radii.m),
                            ),
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconTile(icon, tone: tone, size: 34),
                                const SizedBox(height: 6),
                                // One long word ("Announcements") shrinks to fit rather
                                // than breaking in the middle.
                                if (!label.contains(' '))
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(label, style: text.labelMedium),
                                  )
                                else
                                  Text(
                                    label,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.labelMedium,
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
