import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../core/appearance.dart';
import '../../l10n/app_localizations.dart';

String lookLabel(AppLocalizations l10n, AppLook look) => switch (look) {
  AppLook.system => l10n.lookSystem,
  AppLook.light => l10n.lookLight,
  AppLook.dark => l10n.lookDark,
};

String wallpaperLabel(AppLocalizations l10n, ChatWallpaper w) => switch (w) {
  ChatWallpaper.plain => l10n.wallpaperPlain,
  ChatWallpaper.sky => l10n.wallpaperSky,
  ChatWallpaper.mint => l10n.wallpaperMint,
  ChatWallpaper.sand => l10n.wallpaperSand,
  ChatWallpaper.lavender => l10n.wallpaperLavender,
  ChatWallpaper.sunset => l10n.wallpaperSunset,
  ChatWallpaper.dots => l10n.wallpaperDots,
  ChatWallpaper.night => l10n.wallpaperNight,
};

/// Settings → Appearance: light or dark, and the wallpaper of chats.
class AppearanceSettings extends ConsumerWidget {
  const AppearanceSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final a = ref.watch(appearanceProvider);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            l10n.settingsAppearance,
            style: text.titleSmall?.copyWith(color: textMuted),
          ),
        ),
        ListTile(
          key: const Key('appearance-look'),
          leading: const IconTile(Icons.dark_mode_outlined, tone: Tone.violet),
          title: Text(l10n.settingsLook),
          subtitle: Text(lookLabel(l10n, a.look)),
          onTap: () async {
            final picked = await showModalBottomSheet<AppLook>(
              context: context,
              builder: (ctx) => SafeArea(
                child: RadioGroup<AppLook>(
                  groupValue: a.look,
                  onChanged: (v) => Navigator.pop(ctx, v),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final look in AppLook.values)
                        RadioListTile<AppLook>(
                          key: Key('look-${look.name}'),
                          value: look,
                          title: Text(lookLabel(l10n, look)),
                        ),
                    ],
                  ),
                ),
              ),
            );
            if (picked != null) {
              await ref.read(appearanceProvider.notifier).setLook(picked);
            }
          },
        ),
        ListTile(
          key: const Key('chat-wallpaper'),
          leading: const IconTile(Icons.wallpaper_outlined, tone: Tone.sky),
          title: Text(l10n.settingsWallpaper),
          subtitle: Text(wallpaperLabel(l10n, a.wallpaper)),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const WallpaperScreen()),
          ),
        ),
      ],
    );
  }
}

/// The wallpapers side by side, each with two sample bubbles on it.
class WallpaperScreen extends ConsumerWidget {
  const WallpaperScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current = ref.watch(appearanceProvider).wallpaper;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsWallpaper)),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.62,
        children: [
          for (final w in ChatWallpaper.values)
            InkWell(
              key: Key('wallpaper-pick-${w.name}'),
              borderRadius: BorderRadius.circular(Radii.m),
              onTap: () async {
                await ref.read(appearanceProvider.notifier).setWallpaper(w);
                if (context.mounted) Navigator.of(context).pop();
              },
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Radii.m),
                        border: Border.all(
                          color: w == current ? navy : cardBorder,
                          width: w == current ? 3 : 1,
                        ),
                      ),
                      child: WallpaperView(
                        wallpaper: w,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              _sample(false),
                              const SizedBox(height: 6),
                              _sample(true),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    wallpaperLabel(l10n, w),
                    style: Theme.of(context).textTheme.labelMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _sample(bool mine) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      width: 56,
      height: 16,
      decoration: BoxDecoration(
        color: mine ? navy : white,
        borderRadius: BorderRadius.circular(8),
      ),
    ),
  );
}
