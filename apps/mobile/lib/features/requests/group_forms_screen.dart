import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../groups/groups_api.dart';
import '../groups/permissions.dart';
import '../profile/profile.dart';
import 'my_status_screen.dart';
import 'request_types.dart';
import 'requests_api.dart';
import 'requests_inbox_screen.dart';

/// The forms of a group, opened from the links bar of its chat: the forms to fill in, my requests
/// with their answers and feedback, and, for the admin and the people who confirm forms, every
/// filled form to answer. The admin also manages the forms from here.
class GroupFormsScreen extends ConsumerWidget {
  const GroupFormsScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final admin =
        ref
            .watch(myGroupsProvider)
            .valueOrNull
            ?.where((g) => g.id == groupId)
            .firstOrNull
            ?.isAdmin ??
        false;
    final perms = ref.watch(permissionsProvider(groupId)).valueOrNull;
    final me = ref.watch(profileProvider).valueOrNull?.id;
    final forms =
        ref.watch(requestTypesProvider(groupId)).valueOrNull ??
        const <RequestType>[];
    // Who may answer: the admin, the leaders who handle requests, and the people a form names.
    final answers =
        admin ||
        (perms?.can(GroupPermission.handleRequests) ?? false) ||
        forms.any((f) => f.approvers.any((a) => a.id == me));
    final waiting = answers
        ? ref.watch(pendingRequestCountProvider(groupId)).valueOrNull ?? 0
        : 0;

    void refresh() {
      ref.invalidate(myRequestsProvider(groupId));
      ref.invalidate(myStatusProvider(groupId));
    }

    return DefaultTabController(
      length: answers ? 3 : 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.formsTitle),
          bottom: TabBar(
            tabs: [
              Tab(
                key: const Key('forms-tab-fill'),
                text: admin ? l10n.formsTitle : l10n.formsFill,
              ),
              Tab(key: const Key('forms-tab-mine'), text: l10n.formsMine),
              if (answers)
                Tab(
                  key: const Key('forms-tab-responses'),
                  child: Badge(
                    isLabelVisible: waiting > 0,
                    label: Text('$waiting'),
                    offset: const Offset(14, -6),
                    child: Text(l10n.formsResponses),
                  ),
                ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // The admin manages the forms here (new, edit, open/close, delete); members fill them in.
            if (admin)
              FormsManageList(
                groupId: groupId,
                header: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FilledButton.icon(
                    key: const Key('form-new'),
                    onPressed: () =>
                        editRequestType(context, ref, groupId, null),
                    icon: const Icon(Icons.add),
                    label: Text(l10n.requestTypeNew),
                  ),
                ),
              )
            else
              RefreshIndicator(
                onRefresh: () async =>
                    ref.refresh(requestTypesProvider(groupId).future),
                child: ListView(
                  padding: const EdgeInsets.only(top: 16, bottom: 24),
                  children: [FormCards(groupId: groupId, onDone: refresh)],
                ),
              ),
            RefreshIndicator(
              onRefresh: () async =>
                  ref.refresh(myRequestsProvider(groupId).future),
              child: ListView(
                padding: const EdgeInsets.only(top: 8, bottom: 24),
                children: [
                  MyRequestsList(groupId: groupId, onChanged: refresh),
                ],
              ),
            ),
            if (answers) ResponsesList(groupId: groupId),
          ],
        ),
      ),
    );
  }
}
