import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import '../settings/language_picker.dart';

/// Welcome: the first screen people see. Navy into sky blue, the app's four kinds of work as bright
/// bubbles, what it does in three short lines, and one white button to start.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: navy,
        body: Container(
          decoration: BoxDecoration(gradient: brandGradient),
          child: SafeArea(
            child: Readable(
              maxWidth: Breakpoints.form,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        // The DutyLink mark on a white tile.
                        Container(
                          key: const Key('welcome-logo'),
                          width: 40,
                          height: 40,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: onBrand,
                            borderRadius: BorderRadius.circular(Radii.m),
                          ),
                          child: Image.asset('assets/images/logo_mark.png'),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'DutyLink',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleLarge?.copyWith(
                              color: onBrand,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // The language before anything else, so nobody has to sign in
                        // in a language they cannot read.
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 180),
                          child: OutlinedButton.icon(
                            key: const Key('welcome-language'),
                            onPressed: () => showLanguagePicker(context, ref),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: onBrand,
                              side: const BorderSide(color: Color(0x80FFFFFF)),
                              shape: const StadiumBorder(),
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: const Icon(Icons.language, size: 18),
                            label: Text(
                              l10n.settingsLanguageValue,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const _Bubbles(),
                    const SizedBox(height: 28),
                    Text(
                      l10n.welcomeTitle,
                      key: const Key('welcome-title'),
                      style: text.headlineMedium?.copyWith(
                        color: onBrand,
                        fontWeight: FontWeight.w800,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.welcomeBody,
                      style: text.bodyLarge?.copyWith(
                        color: const Color(0xE6FFFFFF),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    for (final (icon, tone, line) in [
                      (
                        Icons.calendar_month_rounded,
                        sky,
                        l10n.welcomeFeatureRosters,
                      ),
                      (Icons.task_alt_rounded, leaf, l10n.welcomeFeatureTasks),
                      (
                        Icons.chat_bubble_rounded,
                        violet,
                        l10n.welcomeFeatureChat,
                      ),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: white,
                                borderRadius: BorderRadius.circular(Radii.s),
                              ),
                              child: Icon(icon, size: 18, color: tone),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                line,
                                style: text.bodyMedium?.copyWith(
                                  color: onBrand,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Spacer(),
                    // On the navy hero the primary action is inverted: white block, navy text.
                    FilledButton.icon(
                      key: const Key('welcome-start'),
                      style: FilledButton.styleFrom(
                        backgroundColor: white,
                        foregroundColor: navy,
                      ),
                      onPressed: () => context.go('/phone'),
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: Text(l10n.welcomeContinue),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Four bright circles around the team: duties, tasks, chat and requests.
class _Bubbles extends StatelessWidget {
  const _Bubbles();

  @override
  Widget build(BuildContext context) {
    Widget bubble(IconData icon, Color color, double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: white, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: onBrand, size: size * 0.48),
    );
    return SizedBox(
      height: 170,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              color: white,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Icon(Icons.groups_2_rounded, color: navy, size: 60),
          ),
          Align(
            alignment: const Alignment(-0.62, -0.85),
            child: bubble(Icons.calendar_month_rounded, sky, 54),
          ),
          Align(
            alignment: const Alignment(0.6, -0.95),
            child: bubble(Icons.task_alt_rounded, leaf, 46),
          ),
          Align(
            alignment: const Alignment(0.68, 0.8),
            child: bubble(Icons.chat_bubble_rounded, violet, 52),
          ),
          Align(
            alignment: const Alignment(-0.6, 0.85),
            child: bubble(Icons.healing_rounded, rose, 44),
          ),
        ],
      ),
    );
  }
}
