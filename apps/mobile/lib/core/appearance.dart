import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme.dart';
import 'offline.dart';

/// Light, dark, or as the phone is set.
enum AppLook { system, light, dark }

/// The wallpapers of chats, as in WhatsApp: a plain colour, soft gradients, or a pattern of dots.
/// Each draws in both looks (darker in the dark one).
enum ChatWallpaper { plain, sky, mint, sand, lavender, sunset, dots, night }

class Appearance {
  const Appearance({
    this.look = AppLook.system,
    this.wallpaper = ChatWallpaper.dots,
  });

  final AppLook look;
  final ChatWallpaper wallpaper;

  Appearance copyWith({AppLook? look, ChatWallpaper? wallpaper}) => Appearance(
    look: look ?? this.look,
    wallpaper: wallpaper ?? this.wallpaper,
  );
}

/// Kept on the phone ("settings." files stay when the person signs out).
class AppearanceController extends StateNotifier<Appearance> {
  AppearanceController(this._store) : super(const Appearance()) {
    _load();
  }

  final OfflineStore _store;
  static const _lookKey = 'settings.look';
  static const _wallpaperKey = 'settings.wallpaper';

  Future<void> _load() async {
    try {
      final look = await _store.get(_lookKey);
      final wall = await _store.get(_wallpaperKey);
      state = Appearance(
        look:
            AppLook.values.where((l) => l.name == look).firstOrNull ??
            AppLook.system,
        wallpaper:
            ChatWallpaper.values.where((w) => w.name == wall).firstOrNull ??
            ChatWallpaper.dots,
      );
    } catch (_) {
      // Nothing kept: the phone's look and the default wallpaper.
    }
  }

  Future<void> setLook(AppLook look) async {
    state = state.copyWith(look: look);
    try {
      await _store.put(_lookKey, look.name);
    } catch (_) {}
  }

  Future<void> setWallpaper(ChatWallpaper wallpaper) async {
    state = state.copyWith(wallpaper: wallpaper);
    try {
      await _store.put(_wallpaperKey, wallpaper.name);
    } catch (_) {}
  }
}

final appearanceProvider =
    StateNotifierProvider<AppearanceController, Appearance>(
      (ref) => AppearanceController(ref.watch(offlineStoreProvider)),
    );

/// The background of a chat.
class WallpaperView extends StatelessWidget {
  const WallpaperView({super.key, required this.wallpaper, this.child});

  final ChatWallpaper wallpaper;
  final Widget? child;

  static List<Color> colorsOf(ChatWallpaper w, bool dark) => switch (w) {
    ChatWallpaper.plain => [canvas, canvas],
    ChatWallpaper.sky =>
      dark
          ? const [Color(0xFF0E2233), Color(0xFF0B1A2A)]
          : const [Color(0xFFE3F3FC), Color(0xFFF4FAFE)],
    ChatWallpaper.mint =>
      dark
          ? const [Color(0xFF0E2A22), Color(0xFF0B1C17)]
          : const [Color(0xFFE2F5EC), Color(0xFFF5FBF8)],
    ChatWallpaper.sand =>
      dark
          ? const [Color(0xFF2B2416), Color(0xFF1C1810)]
          : const [Color(0xFFFBF1DD), Color(0xFFFFFAF0)],
    ChatWallpaper.lavender =>
      dark
          ? const [Color(0xFF221D3A), Color(0xFF17142A)]
          : const [Color(0xFFEEE9FC), Color(0xFFF8F6FE)],
    ChatWallpaper.sunset =>
      dark
          ? const [Color(0xFF2E1A24), Color(0xFF1E1420)]
          : const [Color(0xFFFFE3EA), Color(0xFFFFF4E0)],
    ChatWallpaper.dots =>
      dark
          ? const [Color(0xFF111824), Color(0xFF111824)]
          : const [Color(0xFFEFF2F8), Color(0xFFEFF2F8)],
    ChatWallpaper.night => const [Color(0xFF1B3168), Color(0xFF0E1A3A)],
  };

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = colorsOf(wallpaper, dark);
    return CustomPaint(
      key: Key('wallpaper-${wallpaper.name}'),
      painter: _WallpaperPainter(
        colors,
        dots:
            wallpaper == ChatWallpaper.dots || wallpaper == ChatWallpaper.night,
        dark: dark || wallpaper == ChatWallpaper.night,
      ),
      child: child ?? const SizedBox.expand(),
    );
  }
}

class _WallpaperPainter extends CustomPainter {
  _WallpaperPainter(this.colors, {required this.dots, required this.dark});

  final List<Color> colors;
  final bool dots;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(rect),
    );
    if (!dots) return;
    // A quiet pattern of dots and small rings, like a chat doodle.
    final dot = Paint()
      ..color = dark ? const Color(0x14FFFFFF) : const Color(0x141B3168);
    final ring = Paint()
      ..color = dot.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const step = 28.0;
    var row = 0;
    for (var y = 8.0; y < size.height; y += step, row++) {
      for (var x = (row.isEven ? 8.0 : 22.0); x < size.width; x += step) {
        if ((x ~/ step + row) % 5 == 0) {
          canvas.drawCircle(Offset(x, y), 4, ring);
        } else {
          canvas.drawCircle(Offset(x, y), 1.6, dot);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_WallpaperPainter old) =>
      old.colors != colors || old.dots != dots || old.dark != dark;
}
