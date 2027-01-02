import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../game/art/myth_islands.dart';
import '../game/art/myth_looks.dart';
import '../game_core/island_bodies.dart';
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
  /// rings, the teal of the towers and the wood of the stands.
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

  /// Olympus: marble, sky and gold.
  static const olympus = WorldMenuTheme(
    background: Color(0xFF26344A),
    card: Color(0xFF36485E),
    cardBorder: Color(0xFFE8A83C),
    ink: Color(0xFFFFFFFF),
    muted: Color(0xFFC9CDCB),
    title: Color(0xFFFFE08A),
    primary: Color(0xFFC0761E),
    secondary: Color(0xFF5A7890),
    accent: Color(0xFFFFC24E),
    choice: Color(0xFF2E4056),
    choiceSelected: Color(0xFF4E6278),
    choiceBorder: Color(0xFF8494A0),
    switchThumb: Color(0xFFFFF0B0),
    switchTrack: Color(0xFFC0761E),
    switchOff: Color(0xFF66707C),
    titleFont: 'PressStart2P',
    scenery: WorldId.olympus,
  );

  /// Asgard: dusk, runes and golden roofs.
  static const asgard = WorldMenuTheme(
    background: Color(0xFF1F2C3E),
    card: Color(0xFF2F4056),
    cardBorder: Color(0xFFE2B04A),
    ink: Color(0xFFF4F2EA),
    muted: Color(0xFFB4C0CC),
    title: Color(0xFFFFE39A),
    primary: Color(0xFFA87420),
    secondary: Color(0xFF4A6C8C),
    accent: Color(0xFFFFD067),
    choice: Color(0xFF283A50),
    choiceSelected: Color(0xFF46607C),
    choiceBorder: Color(0xFF7C93A8),
    switchThumb: Color(0xFFFFE39A),
    switchTrack: Color(0xFFA87420),
    switchOff: Color(0xFF5A6878),
    titleFont: 'PressStart2P',
    scenery: WorldId.asgard,
  );

  /// Atlantis: deep water, coral and light.
  static const atlantis = WorldMenuTheme(
    background: Color(0xFF0E3256),
    card: Color(0xFF17506E),
    cardBorder: Color(0xFF66DCE0),
    ink: Color(0xFFE8FFFA),
    muted: Color(0xFF8CC4CC),
    title: Color(0xFFFFF3CC),
    primary: Color(0xFF1E8CAC),
    secondary: Color(0xFFC85A62),
    accent: Color(0xFFFF9A8A),
    choice: Color(0xFF144460),
    choiceSelected: Color(0xFF22688A),
    choiceBorder: Color(0xFF34809E),
    switchThumb: Color(0xFFFFF3CC),
    switchTrack: Color(0xFF1E8CAC),
    switchOff: Color(0xFF3E6478),
    titleFont: 'PressStart2P',
    scenery: WorldId.atlantis,
  );

  /// The Underworld: violet dark and cold fire.
  static const underworld = WorldMenuTheme(
    background: Color(0xFF120D24),
    card: Color(0xFF251D42),
    cardBorder: Color(0xFF56E0C8),
    ink: Color(0xFFEEE8F8),
    muted: Color(0xFF9A8EB8),
    title: Color(0xFFC8FFF0),
    primary: Color(0xFF228C8E),
    secondary: Color(0xFF6A3CB8),
    accent: Color(0xFF56E0C8),
    choice: Color(0xFF1E1838),
    choiceSelected: Color(0xFF382C5E),
    choiceBorder: Color(0xFF4C3E76),
    switchThumb: Color(0xFFC8FFF0),
    switchTrack: Color(0xFF228C8E),
    switchOff: Color(0xFF443A60),
    titleFont: 'PressStart2P',
    scenery: WorldId.underworld,
  );

  /// The Sands of Ra: the dusk over the Nile and gold.
  static const sands = WorldMenuTheme(
    background: Color(0xFF1F4552),
    card: Color(0xFF2C5C68),
    cardBorder: Color(0xFFF0C56E),
    ink: Color(0xFFFFF2DC),
    muted: Color(0xFFBFD0C8),
    title: Color(0xFFFFE27A),
    primary: Color(0xFFC4762C),
    secondary: Color(0xFF3A8494),
    accent: Color(0xFFFFE05A),
    choice: Color(0xFF24505C),
    choiceSelected: Color(0xFF3F7480),
    choiceBorder: Color(0xFF5C909A),
    switchThumb: Color(0xFFFFE27A),
    switchTrack: Color(0xFFC4762C),
    switchOff: Color(0xFF4C7078),
    titleFont: 'PressStart2P',
    scenery: WorldId.sands,
  );

  /// Tengri: the great blue sky and the sun.
  static const tengri = WorldMenuTheme(
    background: Color(0xFF0A5A8C),
    card: Color(0xFF1674A8),
    cardBorder: Color(0xFFFFD84A),
    ink: Color(0xFFF4FCFF),
    muted: Color(0xFFA8D8E8),
    title: Color(0xFFFFE98A),
    primary: Color(0xFF00A0BC),
    secondary: Color(0xFFC04434),
    accent: Color(0xFFFFD84A),
    choice: Color(0xFF106698),
    choiceSelected: Color(0xFF2286B8),
    choiceBorder: Color(0xFF48A0CC),
    switchThumb: Color(0xFFFFE98A),
    switchTrack: Color(0xFF00AFCA),
    switchOff: Color(0xFF3E7898),
    titleFont: 'PressStart2P',
    scenery: WorldId.tengri,
  );

  /// The Land of Spirits: a spring night and red lacquer.
  static const spirits = WorldMenuTheme(
    background: Color(0xFF22184E),
    card: Color(0xFF3A2468),
    cardBorder: Color(0xFFFFB0CC),
    ink: Color(0xFFFFF0F6),
    muted: Color(0xFFC0A0CC),
    title: Color(0xFFFFDCE8),
    primary: Color(0xFFC23860),
    secondary: Color(0xFF6A4C9C),
    accent: Color(0xFFFFB84C),
    choice: Color(0xFF301E5A),
    choiceSelected: Color(0xFF542E7E),
    choiceBorder: Color(0xFF74489A),
    switchThumb: Color(0xFFFFDCE8),
    switchTrack: Color(0xFFC23860),
    switchOff: Color(0xFF5A4678),
    titleFont: 'PressStart2P',
    scenery: WorldId.spirits,
  );

  /// The City of the Sun: jungle, stone and gold.
  static const sun = WorldMenuTheme(
    background: Color(0xFF12403E),
    card: Color(0xFF1E5A50),
    cardBorder: Color(0xFFF6C23C),
    ink: Color(0xFFFBF4DC),
    muted: Color(0xFF9CC4A4),
    title: Color(0xFFFFE066),
    primary: Color(0xFF2E8C4A),
    secondary: Color(0xFFB46E24),
    accent: Color(0xFFF6C23C),
    choice: Color(0xFF184C46),
    choiceSelected: Color(0xFF2A6E58),
    choiceBorder: Color(0xFF44886C),
    switchThumb: Color(0xFFFFE066),
    switchTrack: Color(0xFF2E8C4A),
    switchOff: Color(0xFF4A6E64),
    titleFont: 'PressStart2P',
    scenery: WorldId.sun,
  );

  /// The Long Road: green hills, leather and gold.
  static const road = WorldMenuTheme(
    background: Color(0xFF1E3420),
    card: Color(0xFF2C4A2C),
    cardBorder: Color(0xFFE8C04C),
    ink: Color(0xFFFFF8E0),
    muted: Color(0xFFA8C098),
    title: Color(0xFFFFE27A),
    primary: Color(0xFF4C8A38),
    secondary: Color(0xFF8A5C34),
    accent: Color(0xFFF0C850),
    choice: Color(0xFF24402A),
    choiceSelected: Color(0xFF3E6A3A),
    choiceBorder: Color(0xFF6A9458),
    switchThumb: Color(0xFFFFE27A),
    switchTrack: Color(0xFF4C8A38),
    switchOff: Color(0xFF5A6E54),
    titleFont: 'PressStart2P',
    scenery: WorldId.road,
  );

  /// The Corsair Sea: night water, tar and old gold.
  static const corsairs = WorldMenuTheme(
    background: Color(0xFF0E2A3C),
    card: Color(0xFF163C50),
    cardBorder: Color(0xFFF0C048),
    ink: Color(0xFFF4FFF8),
    muted: Color(0xFF88B4B8),
    title: Color(0xFFFFDC78),
    primary: Color(0xFF1E7C84),
    secondary: Color(0xFF7E4E30),
    accent: Color(0xFFF0C048),
    choice: Color(0xFF123244),
    choiceSelected: Color(0xFF24586A),
    choiceBorder: Color(0xFF3C7C88),
    switchThumb: Color(0xFFFFDC78),
    switchTrack: Color(0xFF1E7C84),
    switchOff: Color(0xFF46606C),
    titleFont: 'PressStart2P',
    scenery: WorldId.corsairs,
  );

  /// The Winter behind the Door: snow blue and lamplight.
  static const winter = WorldMenuTheme(
    background: Color(0xFF24386A),
    card: Color(0xFF34508C),
    cardBorder: Color(0xFFCFE4FA),
    ink: Color(0xFFFFFFFF),
    muted: Color(0xFFA4BCE4),
    title: Color(0xFFFFE4A0),
    primary: Color(0xFF4C78C8),
    secondary: Color(0xFFA84458),
    accent: Color(0xFFFFD880),
    choice: Color(0xFF2A4278),
    choiceSelected: Color(0xFF466CB0),
    choiceBorder: Color(0xFF6C90D0),
    switchThumb: Color(0xFFFFE4A0),
    switchTrack: Color(0xFF4C78C8),
    switchOff: Color(0xFF566A98),
    titleFont: 'PressStart2P',
    scenery: WorldId.winter,
  );

  /// The Jungle Game: deep green, ivory and old wood.
  static const jungle = WorldMenuTheme(
    background: Color(0xFF12341E),
    card: Color(0xFF1E4C2A),
    cardBorder: Color(0xFFE8DCB8),
    ink: Color(0xFFFFFCE8),
    muted: Color(0xFF98C4A0),
    title: Color(0xFF7CF4A0),
    primary: Color(0xFF2E8C44),
    secondary: Color(0xFF8A5230),
    accent: Color(0xFF5CF08A),
    choice: Color(0xFF183E24),
    choiceSelected: Color(0xFF2C6A3C),
    choiceBorder: Color(0xFF4C8C58),
    switchThumb: Color(0xFF7CF4A0),
    switchTrack: Color(0xFF2E8C44),
    switchOff: Color(0xFF4A6A50),
    titleFont: 'PressStart2P',
    scenery: WorldId.jungle,
  );

  /// The City of the Lamp: dusk violet and lamp gold.
  static const lamp = WorldMenuTheme(
    background: Color(0xFF2C1A50),
    card: Color(0xFF44287A),
    cardBorder: Color(0xFFFFD04A),
    ink: Color(0xFFFFF4E4),
    muted: Color(0xFFBCA0DC),
    title: Color(0xFFFFDC6C),
    primary: Color(0xFFA03C88),
    secondary: Color(0xFF1E8488),
    accent: Color(0xFFFFD04A),
    choice: Color(0xFF361F62),
    choiceSelected: Color(0xFF5E3A98),
    choiceBorder: Color(0xFF8058BC),
    switchThumb: Color(0xFFFFDC6C),
    switchTrack: Color(0xFFA03C88),
    switchOff: Color(0xFF64508A),
    titleFont: 'PressStart2P',
    scenery: WorldId.lamp,
  );

  /// The World of Fitness: violet rubber, hot pink and yellow.
  static const fitness = WorldMenuTheme(
    background: Color(0xFF3A1E68),
    card: Color(0xFF552C96),
    cardBorder: Color(0xFFFF6AA8),
    ink: Color(0xFFFFFFFF),
    muted: Color(0xFFCDB4F0),
    title: Color(0xFFFFDC4C),
    primary: Color(0xFFD02C74),
    secondary: Color(0xFF0E8488),
    accent: Color(0xFF3CD4C8),
    choice: Color(0xFF462480),
    choiceSelected: Color(0xFF7840C0),
    choiceBorder: Color(0xFF9C64E8),
    switchThumb: Color(0xFFFFDC4C),
    switchTrack: Color(0xFFD02C74),
    switchOff: Color(0xFF74589C),
    titleFont: 'PressStart2P',
    scenery: WorldId.fitness,
  );

  static WorldMenuTheme of(WorldId world) => switch (world) {
    WorldId.home => home,
    WorldId.ice => ice,
    WorldId.moon => moon,
    WorldId.fire => fire,
    WorldId.stadium => stadium,
    WorldId.olympus => olympus,
    WorldId.asgard => asgard,
    WorldId.atlantis => atlantis,
    WorldId.underworld => underworld,
    WorldId.sands => sands,
    WorldId.tengri => tengri,
    WorldId.spirits => spirits,
    WorldId.sun => sun,
    WorldId.road => road,
    WorldId.corsairs => corsairs,
    WorldId.winter => winter,
    WorldId.jungle => jungle,
    WorldId.lamp => lamp,
    WorldId.fitness => fitness,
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
      final myth => (
        48,
        [
          for (final color in mythLook(myth)!.ride.take(2))
            Color(color).withValues(alpha: 0.4),
        ],
      ),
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
    if (world.isMyth) _landmark(size, dot);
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

  /// Something that stands on the islands of a world of myth, large, in the
  /// corner.
  void _landmark(
    Size size,
    void Function(double, double, Color, [double]) dot,
  ) {
    final sprite = islandProps(islandStyleOf(world))!.large.first;
    final left = size.width - (sprite.width + 4) * _pixel;
    final top = size.height - (sprite.height + 6) * _pixel;
    for (var y = 0; y < sprite.height; y++) {
      for (var x = 0; x < sprite.width; x++) {
        final color = sprite.at(x, y);
        if (color != 0) {
          dot(left + x * _pixel, top + y * _pixel, Color(color));
        }
      }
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
      final myth => (
        Color(mythLook(myth)!.ground[0]),
        Color(mythLook(myth)!.ground[4]),
        Color(mythLook(myth)!.ground[2]),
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
