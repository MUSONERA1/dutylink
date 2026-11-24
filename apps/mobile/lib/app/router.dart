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
import '../features/health/api_status.dart';
import '../features/profile/profile_setup_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/shell/placeholder_screen.dart';
import '../features/shell/splash_screen.dart';
import '../l10n/app_localizations.dart';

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
        path: '/otp',
        builder: (_, state) => OtpScreen(phone: state.extra as String? ?? ''),
        redirect: (_, state) => state.extra is String ? null : '/phone',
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
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/chats',
                builder: (context, _) {
                  final l10n = AppLocalizations.of(context);
                  return PlaceholderScreen(
                    title: l10n.tabChats,
                    description: l10n.placeholderChats,
                    footer: const ApiStatus(),
                    floatingAction: FloatingActionButton(
                      tooltip: l10n.settingsContacts,
                      onPressed: () => context.push('/contacts'),
                      child: const Icon(Icons.chat),
                    ),
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/communities',
                builder: (context, _) {
                  final l10n = AppLocalizations.of(context);
                  return PlaceholderScreen(
                    title: l10n.tabCommunities,
                    description: l10n.placeholderCommunities,
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/duties',
                builder: (context, _) {
                  final l10n = AppLocalizations.of(context);
                  return PlaceholderScreen(
                    title: l10n.tabDuties,
                    description: l10n.placeholderDuties,
                  );
                },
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
