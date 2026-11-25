import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/offline.dart';
import '../../l10n/app_localizations.dart';

/// A thin line under the top of every tab while answers come from the saved
/// copy, or while actions wait to be sent. Icon + words, never colour alone.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(offlineProvider);
    final waiting = ref.watch(outboxCountProvider);
    if (!offline && waiting == 0) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final text = [
      if (offline) l10n.offlineBanner,
      if (waiting > 0) l10n.offlineWaiting(waiting),
    ].join(' ');
    return Semantics(
      liveRegion: true,
      container: true,
      child: Material(
        color: surfaceSoft,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.cloud_off_outlined, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(text)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
