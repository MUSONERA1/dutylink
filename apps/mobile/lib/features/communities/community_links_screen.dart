import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import 'communities_api.dart';

/// Link an existing group: share the community code, invite a group by its invite
/// code, and answer requests from groups.
class CommunityLinksScreen extends ConsumerStatefulWidget {
  const CommunityLinksScreen({super.key, required this.communityId});

  final String communityId;

  @override
  ConsumerState<CommunityLinksScreen> createState() =>
      _CommunityLinksScreenState();
}

class _CommunityLinksScreenState extends ConsumerState<CommunityLinksScreen> {
  final _groupCode = TextEditingController();

  @override
  void dispose() {
    _groupCode.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, {String? done}) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      ref.invalidate(communityCodeProvider(widget.communityId));
      ref.invalidate(linkRequestsProvider(widget.communityId));
      ref.invalidate(communityGroupsProvider(widget.communityId));
      ref.invalidate(communityProvider(widget.communityId));
      ref.invalidate(myGroupsProvider);
      if (done != null) messenger.showSnackBar(SnackBar(content: Text(done)));
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final api = ref.watch(communitiesApiProvider);
    final code = ref.watch(communityCodeProvider(widget.communityId));
    final requests = ref.watch(linkRequestsProvider(widget.communityId));
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.linksTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(l10n.linkCodeTitle, style: text.titleMedium),
          const SizedBox(height: 4),
          Text(l10n.linkCodeBody),
          const SizedBox(height: 12),
          code.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(groupErrorMessage(l10n, e)),
            data: (token) => token == null
                ? FilledButton(
                    onPressed: () =>
                        _run(() => api.createCommunityCode(widget.communityId)),
                    child: Text(l10n.linkCreate),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: SelectableText(token),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: compactButton,
                              onPressed: () async {
                                final messenger = ScaffoldMessenger.of(context);
                                await Clipboard.setData(
                                  ClipboardData(text: token),
                                );
                                messenger.showSnackBar(
                                  SnackBar(content: Text(l10n.linkCopied)),
                                );
                              },
                              icon: const Icon(Icons.copy),
                              label: Text(l10n.copy),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _run(
                                () =>
                                    api.createCommunityCode(widget.communityId),
                              ),
                              child: Text(l10n.linkNew),
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () => _run(
                          () => api.revokeCommunityCode(widget.communityId),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.error,
                        ),
                        child: Text(l10n.linkRevoke),
                      ),
                    ],
                  ),
          ),
          const Divider(height: 40),
          Text(l10n.linkInviteTitle, style: text.titleMedium),
          const SizedBox(height: 4),
          Text(l10n.linkInviteBody),
          const SizedBox(height: 12),
          TextField(
            controller: _groupCode,
            decoration: InputDecoration(labelText: l10n.linkInviteField),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () async {
              final value = _groupCode.text.trim();
              if (value.isEmpty) return;
              await _run(
                () => api.inviteGroup(widget.communityId, value),
                done: l10n.linkInviteSent,
              );
              _groupCode.clear();
            },
            child: Text(l10n.linkInviteSend),
          ),
          const Divider(height: 40),
          Text(l10n.linkRequestsTitle, style: text.titleMedium),
          const SizedBox(height: 8),
          requests.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(groupErrorMessage(l10n, e)),
            data: (list) {
              final incoming = list
                  .where((r) => r.direction == 'GROUP_REQUEST')
                  .toList();
              final invited = list
                  .where((r) => r.direction == 'COMMUNITY_INVITE')
                  .toList();
              if (list.isEmpty) return Text(l10n.linkRequestsEmpty);
              return Column(
                children: [
                  for (final r in incoming)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.linkRequestFrom(r.groupName)),
                      subtitle: Text(r.requestedByName),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l10n.reject,
                            onPressed: () => _run(
                              () => api.decideLinkRequest(r.id, approve: false),
                            ),
                            icon: const Icon(Icons.close),
                          ),
                          IconButton.filled(
                            tooltip: l10n.approve,
                            onPressed: () => _run(
                              () => api.decideLinkRequest(r.id, approve: true),
                            ),
                            icon: const Icon(Icons.check),
                          ),
                        ],
                      ),
                    ),
                  for (final r in invited)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.linkInvitedGroup(r.groupName)),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
