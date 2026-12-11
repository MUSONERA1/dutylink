import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/app_gate.dart';
import '../features/auth/otp_screen.dart';
import '../features/auth/phone_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/contacts/blocked_users_screen.dart';
import '../features/contacts/contacts_permission_screen.dart';
import '../features/contacts/contacts_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/chat/chats_screen.dart';
import '../features/communities/add_community_group_screen.dart';
import '../features/communities/communities_list_screen.dart';
import '../features/communities/community_admins_screen.dart';
import '../features/communities/community_groups_screen.dart';
import '../features/communities/community_home_screen.dart';
import '../features/communities/community_links_screen.dart';
import '../features/communities/community_schedules_screen.dart';
import '../features/communities/announcements_screens.dart';
import '../features/communities/library_api.dart';
import '../features/communities/library_detail_screen.dart';
import '../features/communities/library_screens.dart';
import '../features/communities/community_settings_screen.dart';
import '../features/communities/create_community_screen.dart';
import '../features/communities/directory_screen.dart';
import '../features/communities/join_community_screen.dart';
import '../features/duties/duties_screen.dart';
import '../features/duties/duty_detail_screen.dart';
import '../features/duties/post_editor_screen.dart';
import '../features/groups/create_group_screen.dart';
import '../features/myduties/my_duties_screen.dart';
import '../features/insights/schedule_tools.dart';
import '../features/insights/stats_screens.dart';
import '../features/insights/swaps_screen.dart';
import '../features/requests/my_status_screen.dart';
import '../features/tasks/task_assignments_screen.dart';
import '../features/tasks/task_roster_screen.dart';
import '../features/tasks/task_editor_screen.dart';
import '../features/tasks/task_progress_screen.dart';
import '../features/tasks/tasks_screen.dart';
import '../features/requests/requests_inbox_screen.dart';
import '../features/requests/request_types.dart';
import '../features/requests/group_forms_screen.dart';
import '../features/communities/library_form_editor.dart';
import '../features/schedules/ready_to_schedule_screen.dart';
import '../features/myduties/notifications_screen.dart';
import '../features/myduties/reminder_settings_screen.dart';
import '../features/groups/groups_api.dart';
import '../features/groups/permissions.dart';
import '../features/schedules/join_with_code_screen.dart';
import '../features/schedules/new_schedule_screen.dart';
import '../features/schedules/schedule_board_screen.dart';
import '../features/schedules/schedules_list_screen.dart';
import '../features/groups/group_info_screen.dart';
import '../features/groups/member_profile_screen.dart';
import '../features/groups/members_screen.dart';
import '../features/groups/group_settings_screen.dart';
import '../features/groups/groups_list_screen.dart';
import '../features/groups/role_editor_screen.dart';
import '../features/groups/roles_screen.dart';
import '../features/groups/invitations_screen.dart';
import '../features/groups/invite_contacts_screen.dart';
import '../features/groups/invite_link_screen.dart';
import '../features/groups/join_requests_screen.dart';
import '../features/groups/join_screen.dart';
import '../features/profile/profile_setup_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/shell/splash_screen.dart';
import '../l10n/app_localizations.dart';
import '../features/auth/account_screens.dart';

/// The app router. It listens to [appGateProvider] and sends the user to the
/// right place: sign-in screens, profile setup, contacts step, or the app.
final routerProvider = Provider<GoRouter>((ref) {
  final gate = ValueNotifier<AppGate>(ref.read(appGateProvider));
  ref.listen<AppGate>(appGateProvider, (_, next) => gate.value = next);
  ref.onDispose(gate.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: gate,
    redirect: (context, state) =>
        redirectFor(gate.value, state.matchedLocation),
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/phone', builder: (_, _) => const PhoneScreen()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(path: '/add-phone', builder: (_, _) => const AddPhoneScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: '/set-password',
        builder: (_, _) => const SetPasswordScreen(),
      ),
      GoRoute(
        path: '/otp',
        builder: (_, state) => switch (state.extra) {
          final OtpArgs a => OtpScreen(sentTo: a.sentTo, mode: a.mode),
          final String phone => OtpScreen(sentTo: phone),
          _ => const SizedBox.shrink(),
        },
        redirect: (_, state) =>
            state.extra is OtpArgs || state.extra is String ? null : '/phone',
      ),
      GoRoute(
        path: '/profile-setup',
        builder: (_, _) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: '/contacts-permission',
        builder: (_, _) => const ContactsPermissionScreen(),
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (_, _) => const ProfileSetupScreen(editing: true),
      ),
      GoRoute(path: '/contacts', builder: (_, _) => const ContactsScreen()),
      GoRoute(path: '/blocked', builder: (_, _) => const BlockedUsersScreen()),
      GoRoute(
        path: '/groups/new',
        builder: (_, _) => const CreateGroupScreen(),
      ),
      GoRoute(
        path: '/groups/:id',
        builder: (_, state) =>
            GroupInfoScreen(groupId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'announcements',
            builder: (_, state) =>
                GroupAnnouncementsScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'invite',
            builder: (_, state) =>
                InviteContactsScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'invite-link',
            builder: (_, state) =>
                InviteLinkScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'duties',
            builder: (_, state) =>
                DutiesScreen(groupId: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: ':dutyId',
                builder: (_, state) => DutyDetailScreen(
                  groupId: state.pathParameters['id']!,
                  dutyId: state.pathParameters['dutyId']!,
                ),
                routes: [
                  GoRoute(
                    path: 'posts/new',
                    builder: (_, state) => PostEditorScreen(
                      groupId: state.pathParameters['id']!,
                      dutyId: state.pathParameters['dutyId']!,
                    ),
                  ),
                  GoRoute(
                    path: 'posts/:postId',
                    builder: (_, state) => PostEditorScreen(
                      groupId: state.pathParameters['id']!,
                      dutyId: state.pathParameters['dutyId']!,
                      postId: state.pathParameters['postId'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: 'stats',
            builder: (_, state) =>
                GroupStatsScreen(groupId: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: ':userId',
                builder: (_, state) => MemberStatsScreen(
                  groupId: state.pathParameters['id']!,
                  userId: state.pathParameters['userId']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'swaps',
            builder: (_, state) =>
                SwapsScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'members',
            builder: (_, state) =>
                MembersScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'members/:userId',
            builder: (_, state) => MemberProfileScreen(
              groupId: state.pathParameters['id']!,
              userId: state.pathParameters['userId']!,
            ),
          ),
          GoRoute(
            path: 'tasks',
            builder: (_, state) =>
                TasksScreen(groupId: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'new',
                builder: (_, state) =>
                    TaskEditorScreen(groupId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: 'assigned',
                builder: (_, state) =>
                    TaskAssignmentsScreen(groupId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: ':taskId/assign',
                builder: (_, state) => TaskRosterScreen(
                  groupId: state.pathParameters['id']!,
                  taskId: state.pathParameters['taskId']!,
                ),
              ),
              GoRoute(
                path: ':taskId',
                builder: (_, state) => TaskProgressScreen(
                  groupId: state.pathParameters['id']!,
                  taskId: state.pathParameters['taskId']!,
                ),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, state) => TaskEditorScreen(
                      groupId: state.pathParameters['id']!,
                      taskId: state.pathParameters['taskId'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: 'my-status',
            builder: (_, state) =>
                MyStatusScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'handle-requests',
            builder: (_, state) =>
                RequestsInboxScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'request-types',
            builder: (_, state) =>
                RequestTypesScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'forms',
            builder: (_, state) =>
                GroupFormsScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'ready',
            builder: (_, state) =>
                ReadyToScheduleScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'join-code',
            builder: (_, state) =>
                JoinWithCodeScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'schedules',
            builder: (_, state) =>
                SchedulesListScreen(groupId: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'new',
                builder: (_, state) =>
                    NewScheduleScreen(groupId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: ':scheduleId',
                builder: (context, state) => _ScheduleBoardRoute(
                  groupId: state.pathParameters['id']!,
                  scheduleId: state.pathParameters['scheduleId']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'roles',
            builder: (_, state) =>
                RolesScreen(groupId: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'new',
                builder: (_, state) =>
                    RoleEditorScreen(groupId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: ':roleId',
                builder: (_, state) => RoleEditorScreen(
                  groupId: state.pathParameters['id']!,
                  roleId: state.pathParameters['roleId'],
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'settings',
            builder: (_, state) =>
                GroupSettingsScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'join-community',
            builder: (_, state) =>
                JoinCommunityScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'requests',
            builder: (_, state) =>
                JoinRequestsScreen(groupId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/communities/new',
        builder: (_, _) => const CreateCommunityScreen(),
      ),
      GoRoute(
        path: '/communities/:id',
        builder: (_, state) =>
            CommunityHomeScreen(communityId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'groups',
            builder: (_, state) =>
                CommunityGroupsScreen(communityId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'library',
            builder: (_, state) =>
                LibraryScreen(communityId: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'duties',
                builder: (_, state) => LibraryScreen(
                  communityId: state.pathParameters['id']!,
                  dutiesOnly: true,
                ),
              ),
              GoRoute(
                path: 'tasks',
                builder: (_, state) => LibraryScreen(
                  communityId: state.pathParameters['id']!,
                  only: 'TASK',
                ),
              ),
              GoRoute(
                path: 'forms',
                builder: (_, state) => LibraryScreen(
                  communityId: state.pathParameters['id']!,
                  only: 'FORM',
                ),
              ),
              GoRoute(
                path: 'new-duty',
                builder: (_, state) =>
                    LibraryDutyEditor(communityId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: 'edit',
                builder: (_, state) {
                  final item = state.extra! as LibraryItem;
                  final id = state.pathParameters['id']!;
                  return item.isDuty
                      ? LibraryDutyEditor(communityId: id, item: item)
                      : item.isForm
                      ? LibraryFormEditor(communityId: id, item: item)
                      : LibraryTaskEditor(communityId: id, item: item);
                },
              ),
              GoRoute(
                path: 'new-task',
                builder: (_, state) =>
                    LibraryTaskEditor(communityId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: 'new-form',
                builder: (_, state) =>
                    LibraryFormEditor(communityId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: ':itemId',
                builder: (_, state) => LibraryDutyDetailScreen(
                  communityId: state.pathParameters['id']!,
                  itemId: state.pathParameters['itemId']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'schedules',
            builder: (_, state) => CommunitySchedulesScreen(
              communityId: state.pathParameters['id']!,
              groupId: state.uri.queryParameters['group'],
            ),
          ),
          GoRoute(
            path: 'announcements',
            builder: (_, state) => CommunityAnnouncementsScreen(
              communityId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: 'directory',
            builder: (_, state) =>
                DirectoryScreen(communityId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'add-group',
            builder: (_, state) => AddCommunityGroupScreen(
              communityId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: 'links',
            builder: (_, state) =>
                CommunityLinksScreen(communityId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'admins',
            builder: (_, state) =>
                CommunityAdminsScreen(communityId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'settings',
            builder: (_, state) => CommunitySettingsScreen(
              communityId: state.pathParameters['id']!,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (_, state) => ChatScreen(
          conversationId: state.pathParameters['id']!,
          initialText: state.uri.queryParameters['quote'],
        ),
      ),
      GoRoute(path: '/my-groups', builder: (_, _) => const GroupsListScreen()),
      GoRoute(
        path: '/schedules/:id/revisions',
        builder: (_, state) =>
            RevisionsScreen(scheduleId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/reminders',
        builder: (_, _) => const ReminderSettingsScreen(),
      ),
      GoRoute(
        path: '/invitations',
        builder: (_, _) => const InvitationsScreen(),
      ),
      GoRoute(path: '/join', builder: (_, _) => const JoinScreen()),
      GoRoute(
        path: '/join/:token',
        builder: (_, state) =>
            JoinScreen(initialToken: state.pathParameters['token']),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/chats', builder: (_, _) => const ChatsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, _) => const MyDutiesScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/communities',
                builder: (_, _) => const CommunitiesListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, _) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) =>
        const Scaffold(body: Center(child: Icon(Icons.error))),
  );
});

/// Shown instead of the app when env.json was not supplied.
class NotConfiguredScreen extends StatelessWidget {
  const NotConfiguredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.notConfiguredTitle,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(l10n.notConfiguredBody),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a schedule; people with the SCHEDULE responsibility can edit drafts.
class _ScheduleBoardRoute extends ConsumerWidget {
  const _ScheduleBoardRoute({required this.groupId, required this.scheduleId});

  final String groupId;
  final String scheduleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perms = ref.watch(permissionsProvider(groupId)).valueOrNull;
    if (perms == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return ScheduleBoardScreen(
      scheduleId: scheduleId,
      canEdit:
          perms.can(GroupPermission.schedule) ||
          perms.can(GroupPermission.jointSchedule),
    );
  }
}
