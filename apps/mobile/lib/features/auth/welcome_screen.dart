import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/hero_banner.dart';
import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';

/// Welcome: a full-screen hero (photograph under the navy tint) with white text.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: navy,
      body: HeroBanner(
        fill: true,
        padding: EdgeInsets.zero,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Readable(
                  maxWidth: Breakpoints.form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(),
                      const Icon(Icons.groups_2, size: 96, color: white),
                      const SizedBox(height: 24),
                      Text(
                        l10n.welcomeTitle,
                        style: text.headlineMedium?.copyWith(
                          color: white,
                          fontWeight: FontWeight.w800,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      const Center(child: AccentBar()),
                      const SizedBox(height: 16),
                      Text(
                        l10n.welcomeBody,
                        style: text.bodyLarge?.copyWith(color: white),
                        textAlign: TextAlign.center,
                      ),
                      const Spacer(),
                      // On the navy hero the primary action is inverted: white block, navy text.
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: white,
                          foregroundColor: navy,
                        ),
                        onPressed: () => context.go('/phone'),
                        child: Text(l10n.welcomeContinue),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
