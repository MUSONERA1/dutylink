import 'package:flutter/material.dart';

import 'theme.dart';
import 'ui.dart';
import '../core/pictures.dart';

/// Hero / page-title banner: a background photograph under a semi-transparent
/// deep-navy tint (rgba(27, 49, 104, 0.85)), with a bold white heading and a
/// short white accent bar. Replace assets/images/hero.png with a real photograph
/// and the same navy tint is applied to it.
class HeroBanner extends StatelessWidget {
  const HeroBanner({
    super.key,
    this.title,
    this.children = const [],
    this.padding = const EdgeInsets.fromLTRB(24, 24, 24, 28),
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.fill = false,
    this.backgroundUrl,
    this.minHeight,
    this.coverSeed,
  });

  /// Without a [backgroundUrl]: a cover in the colour of this name (a group's or community's own
  /// header) instead of the stock photograph.
  final String? coverSeed;

  final String? title;

  /// Content shown under the heading and accent bar (white text on the tint).
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final CrossAxisAlignment crossAxisAlignment;

  /// Stretch to fill the available height (full-screen hero).
  final bool fill;

  /// A picture to use instead of the default one (a group's banner), under the same tint.
  final String? backgroundUrl;

  /// Least height (a banner picture needs room to show).
  final double? minHeight;

  /// The tinted photograph itself, for places that only need the background.
  static BoxDecoration get decoration => BoxDecoration(
    color: navy,
    image: const DecorationImage(
      image: AssetImage('assets/images/hero.png'),
      fit: BoxFit.cover,
      colorFilter: ColorFilter.mode(heroOverlay, BlendMode.srcOver),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final header = _header(context);
    if (backgroundUrl != null || coverSeed == null) return header;
    return Stack(
      children: [
        Positioned.fill(child: DefaultCover(seed: coverSeed!)),
        header,
      ],
    );
  }

  Widget _header(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cover = backgroundUrl == null && coverSeed != null;
    return Container(
      width: double.infinity,
      height: fill ? double.infinity : null,
      constraints: minHeight == null
          ? null
          : BoxConstraints(minHeight: minHeight!),
      decoration: cover
          ? null
          : backgroundUrl == null
          ? decoration
          : BoxDecoration(
              color: navy,
              image: DecorationImage(
                image: StoredNetworkImage(backgroundUrl!),
                fit: BoxFit.cover,
              ),
            ),
      // The picture shows in full; the navy only deepens towards the bottom, behind the text.
      foregroundDecoration: backgroundUrl == null
          ? null
          : const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x331B3168), Color(0xCC1B3168)],
              ),
            ),
      padding: padding,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: onBrand),
        child: IconTheme(
          data: const IconThemeData(color: onBrand),
          child: Column(
            mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: crossAxisAlignment,
            children: [
              if (title != null) ...[
                Text(
                  title!,
                  style: text.headlineMedium?.copyWith(
                    color: onBrand,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                const AccentBar(),
              ],
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// The short white horizontal bar under hero headings.
class AccentBar extends StatelessWidget {
  const AccentBar({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 56,
    height: 4,
    decoration: BoxDecoration(
      color: onBrand,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}
