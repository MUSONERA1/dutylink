import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/health/api_status.dart';
import '../features/shell/home_shell.dart';
import '../features/shell/placeholder_screen.dart';
import '../l10n/app_localizations.dart';

// Phase 1 will add a redirect to onboarding when there is no session.
GoRouter buildRouter() => GoRouter(
  initialLocation: '/chats',
  routes: [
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
              path: '/groups',
              builder: (context, _) {
                final l10n = AppLocalizations.of(context);
                return PlaceholderScreen(
                  title: l10n.tabGroups,
                  description: l10n.placeholderGroups,
                );
              },
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              builder: (context, _) {
                final l10n = AppLocalizations.of(context);
                return PlaceholderScreen(
                  title: l10n.tabSettings,
                  description: l10n.placeholderSettings,
                  footer: const ApiStatus(),
                );
              },
            ),
          ],
        ),
      ],
    ),
  ],
  errorBuilder: (context, state) =>
      const Scaffold(body: Center(child: Icon(Icons.error))),
);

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
