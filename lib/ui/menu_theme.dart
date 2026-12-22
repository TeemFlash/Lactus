import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../game_core/worlds.dart';

/// What the pause and settings pages look like in each world.
///
/// The start screen keeps [classic]; once a round is on, the menus over it
/// take the colours, the pixel font and a little scenery of the world the
/// ball is in, so a pause on the Moon still feels like the Moon.
@immutable
class WorldMenuTheme {
  const WorldMenuTheme({
    required this.background,
    required this.card,
    required this.cardBorder,
    required this.ink,
    required this.muted,
    required this.title,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.choice,
    required this.choiceSelected,
    required this.choiceBorder,
    required this.switchThumb,
    required this.switchTrack,
    required this.switchOff,
    this.titleFont,
    this.scenery,
  });

  /// The page behind everything.
  final Color background;

  /// Panels such as the settings cards.
  final Color card;
  final Color cardBorder;

  /// Body text, quieter text and page titles.
  final Color ink;
  final Color muted;
  final Color title;

  /// The main button (resume), the other buttons, and highlights.
  final Color primary;
  final Color secondary;
  final Color accent;

  /// Ball and background choices.
  final Color choice;
  final Color choiceSelected;
  final Color choiceBorder;

  /// Switches.
  final Color switchThumb;
  final Color switchTrack;
  final Color switchOff;

  /// The font of page titles; null keeps the body font.
  final String? titleFont;

  /// The world drawn faintly behind the page; null for none.
  final WorldId? scenery;

  /// The look of the start screen.
  static const classic = WorldMenuTheme(
    background: Color(0xFFE8E8E8),
    card: Colors.white,
    cardBorder: Color(0x00000000),
    ink: Color(0xFF606060),
    muted: Color(0xFFA4A4A4),
    title: Color(0xFF383642),
    primary: Color(0xFF12AFEC),
    secondary: Color(0xFFFF8C00),
    accent: Color(0xFFFF8C00),
    choice: Color(0xFFF1F1F1),
    choiceSelected: Color(0xFFFFE9CD),
    choiceBorder: Color(0xFFD5D5D5),
    switchThumb: Color(0xFFFF762E),
    switchTrack: Color(0xFFFFBE98),
    switchOff: Color(0xFFB5B2B5),
  );

  /// Pixel Lands: a forest night, wooden buttons and fresh grass.
  static const home = WorldMenuTheme(
    background: Color(0xFF12301F),
    card: Color(0xFF1C4A2E),
    cardBorder: Color(0xFF5CD483),
    ink: Color(0xFFF4EBD0),
    muted: Color(0xFF9CC9A6),
    title: Color(0xFFFFF6C8),
    primary: Color(0xFF3FAE5A),
    secondary: Color(0xFFB0682C),
    accent: Color(0xFFFFD84A),
    choice: Color(0xFF214F33),
    choiceSelected: Color(0xFF2E6B43),
    choiceBorder: Color(0xFF3C7A52),
    switchThumb: Color(0xFFFFD84A),
    switchTrack: Color(0xFF3FAE5A),
    switchOff: Color(0xFF4A6B55),
    titleFont: 'PressStart2P',
    scenery: WorldId.home,
  );

  /// Ice Peak: deep cold blue, frost and snowflakes.
  static const ice = WorldMenuTheme(
    background: Color(0xFF0F2547),
    card: Color(0xFF1B3A6B),
    cardBorder: Color(0xFF8FDDF5),
    ink: Color(0xFFEAF7FF),
    muted: Color(0xFF8FB8D8),
    title: Color(0xFFFFFFFF),
    primary: Color(0xFF2FA4DD),
    secondary: Color(0xFF5B6FD0),
    accent: Color(0xFF8FDDF5),
    choice: Color(0xFF1F4272),
    choiceSelected: Color(0xFF2A5A93),
    choiceBorder: Color(0xFF3A6699),
    switchThumb: Color(0xFFFFFFFF),
    switchTrack: Color(0xFF2FA4DD),
    switchOff: Color(0xFF41608A),
    titleFont: 'PressStart2P',
    scenery: WorldId.ice,
  );

  /// The Moon: space violet, stars and a glowing meteorite orange.
  static const moon = WorldMenuTheme(
    background: Color(0xFF0B0B1E),
    card: Color(0xFF221A3F),
    cardBorder: Color(0xFFC59BFF),
    ink: Color(0xFFF1EAFF),
    muted: Color(0xFFA99BC9),
    title: Color(0xFFFFF6C8),
    primary: Color(0xFF7C4DE8),
    secondary: Color(0xFFE0531E),
    accent: Color(0xFFFF9A3C),
    choice: Color(0xFF1E1838),
    choiceSelected: Color(0xFF33285E),
    choiceBorder: Color(0xFF4A3D78),
    switchThumb: Color(0xFFFF9A3C),
    switchTrack: Color(0xFF7C4DE8),
    switchOff: Color(0xFF443A63),
    titleFont: 'PressStart2P',
    scenery: WorldId.moon,
  );

  /// Ember Lands: dark ash, hot orange and rising sparks.
  static const fire = WorldMenuTheme(
    background: Color(0xFF2A0B0D),
    card: Color(0xFF4A1612),
    cardBorder: Color(0xFFFF8A2A),
    ink: Color(0xFFFFEBD6),
    muted: Color(0xFFD49A80),
    title: Color(0xFFFFE08A),
    primary: Color(0xFFF06A12),
    secondary: Color(0xFFB8321E),
    accent: Color(0xFFFFB347),
    choice: Color(0xFF3F1411),
    choiceSelected: Color(0xFF5E1F16),
    choiceBorder: Color(0xFF7A2C1C),
    switchThumb: Color(0xFFFFE08A),
    switchTrack: Color(0xFFF06A12),
    switchOff: Color(0xFF6B3A30),
    titleFont: 'PressStart2P',
    scenery: WorldId.fire,
  );

  /// The Wizard Stadium: the deep blue of its summer sky, gold like the
  /// goal rings, the teal of the judges' tower and the wood of the stands.
  static const stadium = WorldMenuTheme(
    background: Color(0xFF1B3A8A),
    card: Color(0xFF24489E),
    cardBorder: Color(0xFFE8B84A),
    ink: Color(0xFFF4F8FF),
    muted: Color(0xFFB4C8EC),
    title: Color(0xFFFFE6A0),
    primary: Color(0xFF23897C),
    secondary: Color(0xFFAE7444),
    accent: Color(0xFFE8B84A),
    choice: Color(0xFF1F4294),
    choiceSelected: Color(0xFF2C56B0),
    choiceBorder: Color(0xFF4A6CC0),
    switchThumb: Color(0xFFFFE6A0),
    switchTrack: Color(0xFF23897C),
    switchOff: Color(0xFF4A5E94),
    titleFont: 'PressStart2P',
    scenery: WorldId.stadium,
  );

  static WorldMenuTheme of(WorldId world) => switch (world) {
    WorldId.home => home,
    WorldId.ice => ice,
    WorldId.moon => moon,
    WorldId.fire => fire,
    WorldId.stadium => stadium,
  };
}

/// A few pixels of the world behind a menu page: grass and fireflies at
/// home, snowflakes and a frozen ridge on the ice, stars and a meteorite on
/// the Moon, sparks over lava in the Ember Lands, sparkles and a goal ring
/// in the Wizard Stadium. It is still, so it never pulls the eye from the
/// buttons.
class MenuScenery extends CustomPainter {
  const MenuScenery(this.world);

  final WorldId world;

  static const _pixel = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(world.index * 97 + 13);
    final paint = Paint()..isAntiAlias = false;
    void dot(double x, double y, Color color, [double scale = 1]) {
      paint.color = color;
      final s = _pixel * scale;
      canvas.drawRect(
        Rect.fromLTWH(
          (x / _pixel).floorToDouble() * _pixel,
          (y / _pixel).floorToDouble() * _pixel,
          s,
          s,
        ),
        paint,
      );
    }

    final (specks, speckColors) = switch (world) {
      WorldId.home => (26, const [Color(0x66FFE97A), Color(0x44B8F28A)]),
      WorldId.ice => (60, const [Color(0x66FFFFFF), Color(0x448FDDF5)]),
      WorldId.moon => (90, const [Color(0x88FFFFFF), Color(0x55C59BFF)]),
      WorldId.fire => (44, const [Color(0x88FFB347), Color(0x66FF6A1A)]),
      WorldId.stadium => (40, const [Color(0x99FFE9A0), Color(0x88FFFFFF)]),
    };
    for (var i = 0; i < specks; i++) {
      final x = random.nextDouble() * size.width;
      // Sparks and fireflies hang low, snow and stars fill the sky.
      final low = world == WorldId.fire || world == WorldId.home;
      final y = low
          ? size.height * (0.35 + 0.6 * math.sqrt(random.nextDouble()))
          : random.nextDouble() * size.height * 0.9;
      final color = speckColors[random.nextInt(speckColors.length)];
      dot(x, y, color, random.nextDouble() < 0.2 ? 2 : 1);
      if (world == WorldId.ice && random.nextDouble() < 0.25) {
        // A little cross-shaped flake.
        for (final (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
          dot(x + dx * _pixel, y + dy * _pixel, color);
        }
      }
    }

    if (world == WorldId.moon) _meteorite(canvas, size, dot);
    if (world == WorldId.stadium) _ring(size, dot);
    _ground(canvas, size, random, dot);
  }

  /// A small burning rock falling across the top corner.
  void _meteorite(
    Canvas canvas,
    Size size,
    void Function(double, double, Color, [double]) dot,
  ) {
    final cx = size.width * 0.82;
    final cy = size.height * 0.16;
    for (var i = 1; i <= 9; i++) {
      final alpha = (0xAA * (1 - i / 10)).round();
      dot(cx - i * 7.0, cy - i * 5.0, Color(alpha << 24 | 0xFF9A3C), 1.5);
    }
    for (var y = -3; y <= 3; y++) {
      for (var x = -3; x <= 3; x++) {
        if (x * x + y * y > 10) continue;
        final hot = x + y >= 2;
        dot(
          cx + x * _pixel,
          cy + y * _pixel,
          hot ? const Color(0xFFE0531E) : const Color(0xFF857E7B),
        );
      }
    }
  }

  /// A gold goal ring on a white pole, standing on the pitch in the corner.
  void _ring(Size size, void Function(double, double, Color, [double]) dot) {
    final cx = size.width - 9 * _pixel;
    final cy = size.height - 30 * _pixel;
    for (var y = -6; y <= 6; y++) {
      for (var x = -6; x <= 6; x++) {
        final d = math.sqrt(x * x + y * y);
        if (d > 5.6 || d < 3.6) continue;
        final lit = x + y < -2;
        dot(
          cx + x * _pixel,
          cy + y * _pixel,
          lit ? const Color(0xFFFFF0B0) : const Color(0xFFE8B84A),
        );
      }
    }
    for (var y = 6; y < 30; y++) {
      dot(cx, cy + y * _pixel, const Color(0xFFF2EEE4));
      dot(cx + _pixel, cy + y * _pixel, const Color(0xFFC8BEB0));
    }
  }

  /// A strip of the world's ground along the bottom edge.
  void _ground(
    Canvas canvas,
    Size size,
    math.Random random,
    void Function(double, double, Color, [double]) dot,
  ) {
    final (top, body, speck) = switch (world) {
      WorldId.home => (
        const Color(0xFF5CD483),
        const Color(0xFF6B4423),
        const Color(0xFF8A5A30),
      ),
      WorldId.ice => (
        const Color(0xFFEAF7FF),
        const Color(0xFF5E8FC4),
        const Color(0xFF8FDDF5),
      ),
      WorldId.moon => (
        const Color(0xFFB9B4C6),
        const Color(0xFF5E5870),
        const Color(0xFF433E52),
      ),
      WorldId.fire => (
        const Color(0xFFFFB347),
        const Color(0xFF3A0E0A),
        const Color(0xFFE0531E),
      ),
      WorldId.stadium => (
        const Color(0xFF9AE28A),
        const Color(0xFF388A44),
        const Color(0xFF5CB866),
      ),
    };
    var height = 7;
    for (var x = 0.0; x < size.width; x += _pixel) {
      if (random.nextDouble() < 0.3) {
        height = (height + random.nextInt(3) - 1).clamp(5, 9);
      }
      for (var row = 0; row < height; row++) {
        final y = size.height - (height - row) * _pixel;
        final color = row == 0
            ? top
            : (random.nextDouble() < 0.12 ? speck : body);
        dot(x, y, color.withValues(alpha: row == 0 ? 0.9 : 0.75));
      }
    }
  }

  @override
  bool shouldRepaint(MenuScenery oldDelegate) => oldDelegate.world != world;
}
