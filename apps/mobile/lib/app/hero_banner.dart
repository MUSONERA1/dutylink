import 'package:flutter/material.dart';

import 'theme.dart';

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
  });

  final String? title;

  /// Content shown under the heading and accent bar (white text on the tint).
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final CrossAxisAlignment crossAxisAlignment;

  /// Stretch to fill the available height (full-screen hero).
  final bool fill;

  /// A picture to use instead of the default one (a group's banner), under the same tint.
  final String? backgroundUrl;

  /// The tinted photograph itself, for places that only need the background.
  static const decoration = BoxDecoration(
    color: navy,
    image: DecorationImage(
      image: AssetImage('assets/images/hero.png'),
      fit: BoxFit.cover,
      colorFilter: ColorFilter.mode(heroOverlay, BlendMode.srcOver),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      height: fill ? double.infinity : null,
      decoration: backgroundUrl == null
          ? decoration
          : BoxDecoration(
              color: navy,
              image: DecorationImage(
                image: NetworkImage(backgroundUrl!),
                fit: BoxFit.cover,
                colorFilter: const ColorFilter.mode(
                  heroOverlay,
                  BlendMode.srcOver,
                ),
              ),
            ),
      padding: padding,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: white),
        child: IconTheme(
          data: const IconThemeData(color: white),
          child: Column(
            mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: crossAxisAlignment,
            children: [
              if (title != null) ...[
                Text(
                  title!,
                  style: text.headlineMedium?.copyWith(
                    color: white,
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
      color: white,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}
