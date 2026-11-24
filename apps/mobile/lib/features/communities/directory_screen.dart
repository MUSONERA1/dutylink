import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../profile/avatar_view.dart';
import 'communities_api.dart';

/// Everyone in the community: name, photo, rank and groups. Never phone numbers.
class DirectoryScreen extends ConsumerStatefulWidget {
  const DirectoryScreen({super.key, required this.communityId});

  final String communityId;

  @override
  ConsumerState<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends ConsumerState<DirectoryScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final people = ref.watch(directoryProvider((widget.communityId, _query)));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.directoryTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                labelText: l10n.directorySearch,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: people.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
              data: (list) => list.isEmpty
                  ? Center(child: Text(l10n.directoryEmpty))
                  : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final p = list[i];
                        return ListTile(
                          leading: AvatarView(
                            name: p.displayName,
                            photoPath: p.photoPath,
                          ),
                          title: Text(p.displayName),
                          subtitle: Text(
                            [
                              if (p.rankTitle != null) p.rankTitle!,
                              if (p.groupNames.isNotEmpty)
                                p.groupNames.join(', '),
                            ].join(' · '),
                          ),
                          trailing: p.isCommunityAdmin
                              ? Chip(label: Text(l10n.communityAdminLabel))
                              : null,
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
