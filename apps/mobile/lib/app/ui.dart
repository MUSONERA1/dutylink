import 'package:flutter/material.dart';

import 'theme.dart';

// ---------------------------------------------------------------------------------------------------
// DutyLink UI components: the few building blocks screens are made of, so every page looks and
// behaves the same. They draw only with the tokens of theme.dart.
// ---------------------------------------------------------------------------------------------------

/// How something stands: drives the colour of pills and icon tiles.
enum Tone { neutral, brand, ok, warn, bad, sky, sun, leaf, violet, rose }

(Color fg, Color bg) toneColors(Tone tone) => switch (tone) {
  Tone.brand => (navy, navySoft),
  Tone.ok => (statusOk, okSoft),
  Tone.warn => (statusWarn, warnSoft),
  Tone.bad => (statusBad, badSoft),
  Tone.neutral => (textMuted, surfaceSoft),
  Tone.sky => (sky, skySoft),
  Tone.sun => (sun, sunSoft),
  Tone.leaf => (leaf, leafSoft),
  Tone.violet => (violet, violetSoft),
  Tone.rose => (rose, roseSoft),
};

/// Colourful tones taken in turn (menus, lists of features), so neighbours never look alike.
const brightTones = [
  Tone.brand,
  Tone.sky,
  Tone.leaf,
  Tone.sun,
  Tone.violet,
  Tone.rose,
];

/// A round picture of initials on a colour of its own (a person or a group without a photo).
class InitialsPicture extends StatelessWidget {
  const InitialsPicture({super.key, required this.name, this.radius = 20});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final letters = words.isEmpty
        ? '?'
        : words.take(2).map((w) => w[0].toUpperCase()).join();
    return CircleAvatar(
      radius: radius,
      backgroundColor: pictureColorFor(name),
      child: Text(
        letters,
        style: TextStyle(
          fontFamily: appFont,
          color: onBrand,
          fontWeight: FontWeight.w700,
          fontSize: radius * (letters.length > 1 ? 0.7 : 0.8),
        ),
      ),
    );
  }
}

/// A titled part of a page: a heading, an optional action on the right, then its content.
class Section extends StatelessWidget {
  const Section({
    super.key,
    required this.title,
    required this.child,
    this.action,
    this.count,
    this.padding = const EdgeInsets.fromLTRB(Space.l, Space.xl, Space.l, 0),
  });

  final String title;
  final Widget child;
  final Widget? action;

  /// A number shown beside the title (how many wait).
  final int? count;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: text.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (count != null && count! > 0) ...[
                      const SizedBox(width: Space.s),
                      Pill(label: '$count', tone: Tone.warn),
                    ],
                  ],
                ),
              ),
              ?action,
            ],
          ),
          const SizedBox(height: Space.s),
          child,
        ],
      ),
    );
  }
}

/// A white layer on the canvas: a thin edge, a soft shadow, rounded corners; tappable when [onTap]
/// is given.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(Space.l),
    this.color,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  /// The layer colour of the look when not given.
  final Color? color;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? white,
    elevation: 1.5,
    shadowColor: layerShadow,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(Radii.l)),
      side: BorderSide(color: cardBorder),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// A rounded square with a tinted background and an icon.
class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    super.key,
    this.tone = Tone.brand,
    this.size = 40,
  });

  final IconData icon;
  final Tone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = toneColors(tone);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Radii.m),
      ),
      child: Icon(icon, color: fg, size: size * 0.55),
    );
  }
}

/// A small rounded label: a status, a count.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.tone = Tone.neutral,
    this.icon,
  });

  final String label;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = toneColors(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: appFont,
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row of a list inside a card: an icon tile, a title, a line under it, and what is on the right.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.tone = Tone.brand,
    this.leading,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Tone tone;

  /// Instead of the icon tile (an avatar, a colour).
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.l,
          vertical: Space.m,
        ),
        child: Row(
          children: [
            if (leading != null)
              leading!
            else if (icon != null)
              IconTile(icon!, tone: tone),
            if (leading != null || icon != null) const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: text.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: text.bodySmall?.copyWith(fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: Space.s),
              trailing!,
            ] else if (onTap != null)
              Icon(Icons.chevron_right_rounded, color: textMuted),
          ],
        ),
      ),
    );
  }
}

/// Rows in one card, with thin lines between them.
class RowsCard extends StatelessWidget {
  const RowsCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, c) in children.indexed) ...[
          if (i > 0)
            const Divider(height: 1, indent: Space.l, endIndent: Space.l),
          c,
        ],
      ],
    ),
  );
}

/// What a page shows when it has nothing yet: an icon, a title, a line, and what to do.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.xl,
        vertical: Space.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconTile(icon, size: 64),
          const SizedBox(height: Space.l),
          Text(title, style: text.titleMedium, textAlign: TextAlign.center),
          if (body != null) ...[
            const SizedBox(height: Space.s),
            Text(
              body!,
              style: text.bodyMedium?.copyWith(color: textMuted),
              textAlign: TextAlign.center,
            ),
          ],
          if (action != null) ...[const SizedBox(height: Space.l), action!],
        ],
      ),
    );
  }
}

/// A big tappable tile with an icon and a label (the things done most).
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.tone = Tone.brand,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Tone tone;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    onTap: onTap,
    padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.m),
    child: Row(
      children: [
        IconTile(icon, tone: tone, size: 36),
        const SizedBox(width: Space.s),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(color: navy),
          ),
        ),
      ],
    ),
  );
}

/// Grey shapes standing in for rows while they load.
class SkeletonRows extends StatefulWidget {
  const SkeletonRows({super.key, this.rows = 3});

  final int rows;

  @override
  State<SkeletonRows> createState() => _SkeletonRowsState();
}

class _SkeletonRowsState extends State<SkeletonRows>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: surfaceSoft,
        borderRadius: BorderRadius.circular(Radii.s),
      ),
    );
    return FadeTransition(
      opacity: Tween(begin: 0.5, end: 1.0).animate(_pulse),
      child: Column(
        key: const Key('skeleton'),
        children: [
          for (var i = 0; i < widget.rows; i++)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.l,
                vertical: Space.s,
              ),
              child: Row(
                children: [
                  bar(40, 40),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar(160, 12),
                        const SizedBox(height: 6),
                        bar(100, 10),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Keeps a page at a readable width on big screens (Chrome, tablets); full width on phones.
class Readable extends StatelessWidget {
  const Readable({
    super.key,
    required this.child,
    this.maxWidth = Breakpoints.readable,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// The cover of a group or community that has no banner yet: its own colour going into navy, with soft
/// circles, so every group has a header of its own from the first day.
class DefaultCover extends StatelessWidget {
  const DefaultCover({super.key, required this.seed});

  /// The name the colour comes from (the same as its picture).
  final String seed;

  @override
  Widget build(BuildContext context) => CustomPaint(
    key: const Key('default-cover'),
    painter: _CoverPainter(pictureColorFor(seed)),
    child: const SizedBox.expand(),
  );
}

class _CoverPainter extends CustomPainter {
  _CoverPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // The circles stay inside the header.
    canvas.clipRect(rect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, navy, navyHover],
          stops: const [0, 0.65, 1],
        ).createShader(rect),
    );
    final soft = Paint()..color = const Color(0x14FFFFFF);
    final w = size.width;
    final h = size.height;
    canvas.drawCircle(Offset(w * 0.92, h * 0.1), h * 0.55, soft);
    canvas.drawCircle(Offset(w * 0.08, h * 1.05), h * 0.45, soft);
    canvas.drawCircle(Offset(w * 0.62, h * 0.95), h * 0.18, soft);
  }

  @override
  bool shouldRepaint(_CoverPainter old) => old.color != color;
}
