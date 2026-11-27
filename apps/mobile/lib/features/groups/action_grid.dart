import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';

/// One tile of a group or community dashboard. Tiles for parts that are built in
/// a later step are shown with a "Soon" badge instead of being hidden.
class ActionTile {
  const ActionTile({
    required this.icon,
    required this.label,
    this.onTap,
    this.soon = false,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// Not built yet: tapping explains that it is coming.
  final bool soon;

  /// Small count shown on the tile (for example pending requests).
  final int? badge;
}

/// A titled two-column grid of tiles on soft off-white cards (secondary surfaces).
class ActionSection extends StatelessWidget {
  const ActionSection({super.key, required this.title, required this.tiles});

  final String title;
  final List<ActionTile> tiles;

  @override
  Widget build(BuildContext context) {
    if (tiles.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final t in tiles)
                    SizedBox(
                      width: width,
                      child: _Tile(tile: t),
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

class _Tile extends StatelessWidget {
  const _Tile({required this.tile});

  final ActionTile tile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: tile.soon
            ? () => showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  scrollable: true,
                  title: Text(l10n.comingSoonTitle),
                  content: Text('${tile.label}: ${l10n.comingSoonBody}'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              )
            : tile.onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(tile.icon, color: tile.soon ? textDark : navy, size: 28),
                  if (tile.soon)
                    Text(
                      l10n.soonBadge,
                      style: Theme.of(context).textTheme.labelSmall,
                    )
                  else if ((tile.badge ?? 0) > 0)
                    Badge(label: Text('${tile.badge}')),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                tile.label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: tile.soon ? textDark.withValues(alpha: 0.7) : navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
