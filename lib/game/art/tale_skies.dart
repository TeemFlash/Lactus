import 'dart:math' as math;
import 'dart:ui';

import '../../game_core/worlds.dart';
import 'myth_skies.dart';
import 'noise.dart';
import 'world_skies.dart';

// What moves in the worlds of tales. The columns and rows are those of the
// pictures that `tool/scenes/` makes of them.

/// The green hills: smoke over round doors, lanterns over the party table,
/// swallows, butterflies, and a firework now and then.
class HillsSky extends RealmSky {
  HillsSky() : super(Realm.hills, RealmSky.open);

  static const _bursts = [0xFFFFE27A, 0xFFFF7A6A, 0xFF8CE8FF];

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    final show = MythSky.trip(frame.time, every: 7, time: 2.4, first: 1);
    if (show == null) return;
    final x = 590 + show.trip * 67 % 130 - 60;
    final y = 150 + show.trip * 31 % 50;
    if (show.along < 0.35) {
      final up = show.along / 0.35;
      block(
        canvas,
        around(x, frame),
        skyRow((300 - (300 - y) * up).round(), frame),
        1,
        4,
        const Color(0xFFFFF6D0),
        1,
        frame.pixel,
      );
      return;
    }
    final open = (show.along - 0.35) / 0.65;
    for (var k = 0; k < 40; k++) {
      final a = k / 20 * math.pi;
      final far = math.sqrt(open) * (k.isEven ? 34 : 20);
      block(
        canvas,
        around(x + math.cos(a) * far, frame),
        skyRow((y + math.sin(a) * far + open * open * 16).round(), frame),
        2,
        2,
        Color(_bursts[(show.trip + k % 2) % 3]),
        1 - open,
        frame.pixel,
      );
    }
  }

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      butterflies(
        canvas,
        frame,
        name,
        452,
        count: 18,
        colors: const [0xFFFFE27A, 0xFFFFFFFF, 0xFFFF9AB0],
      );
      return;
    }
    if (name != 'land') return;
    for (final (x, y) in const [(103, 298), (163, 306)]) {
      smoke(canvas, frame, name, x, y, high: 50);
    }
    gleam(canvas, frame, name, const [
      (548, 364),
      (566, 366),
      (584, 363),
      (604, 365),
      (624, 363),
      (106, 330),
      (158, 330),
    ]);
    birds(canvas, frame, name, 330, 270, wide: 80);
    birds(canvas, frame, name, 820, 250, wide: 70);
  }
}

/// The old wood: fireflies between the trunks, motes in the green light, the
/// trees that look back, and a spider that lets itself down on its thread.
class OldwoodSky extends RealmSky {
  OldwoodSky() : super(Realm.oldwood, RealmSky.deep);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 40,
        fall: 5,
        sway: 12,
        colors: const [0xFFE8FFB0, 0xFFB8E87A],
      );
      return;
    }
    if (name != 'land') return;
    for (var k = 0; k < 40; k++) {
      final glow = math.sin(frame.time * (0.6 + hash01(k, 45)) + k * 2.1);
      if (glow < 0) continue;
      block(
        canvas,
        around(
          hash01(k, 43) * ring + math.sin(frame.time * 0.4 + k) * 14,
          frame,
        ),
        rowOf(
          name,
          330 +
              (hash01(k, 44) * 90 + math.cos(frame.time * 0.5 + k) * 8).round(),
          frame,
        ),
        glow > 0.7 ? 2 : 1,
        glow > 0.7 ? 2 : 1,
        const Color(0xFFF0FF8A),
        glow,
        frame.pixel,
      );
    }
    ripples(
      canvas,
      frame,
      name,
      from: 490,
      to: 600,
      top: 397,
      bottom: 408,
      count: 14,
      color: 0xFFB8F0C0,
    );
    gleam(canvas, frame, name, const [(127, 360), (142, 360)], every: 2);
    gleam(canvas, frame, name, const [(815, 401), (825, 401)]);
  }
}

/// The valley of waterfalls: water that comes down in streaks and turns to
/// mist, leaves on the wind, light on the river.
class FallsSky extends RealmSky {
  FallsSky() : super(Realm.falls, RealmSky.deep);

  /// Column, half width, and the rows a fall runs between.
  static const _falls = [
    (60, 7, 250, 372),
    (227, 10, 232, 372),
    (352, 6, 190, 372),
    (640, 10, 198, 372),
    (930, 8, 200, 372),
  ];

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 46,
        fall: 16,
        sway: 18,
        colors: const [0xFFF08C3C, 0xFFFFD060, 0xFFD8583A],
      );
      return;
    }
    if (name != 'land') return;
    for (final (x, wide, top, foot) in _falls) {
      for (var k = 0; k < 16; k++) {
        final life = (frame.time * (0.55 + hash01(k, x) * 0.25) + k * 0.31) % 1;
        block(
          canvas,
          around(x + (hash01(k, x, 1) - 0.5) * 2 * wide, frame),
          rowOf(name, top + (life * life * (foot - top)).round(), frame),
          1,
          4 + (life * 8).round(),
          const Color(0xFFFFFFFF),
          0.8,
          frame.pixel,
        );
      }
      for (var k = 0; k < 8; k++) {
        final mist = (frame.time * 0.35 + k * 0.29) % 1;
        block(
          canvas,
          around(x + (hash01(k, x, 2) - 0.5) * 5 * wide, frame),
          rowOf(name, foot - (mist * 20).round(), frame),
          4 + k % 4,
          2,
          const Color(0xFFF4FFFF),
          0.5 * (1 - mist),
          frame.pixel,
        );
      }
    }
    ripples(
      canvas,
      frame,
      name,
      from: 0,
      to: 1080,
      top: 403,
      bottom: 415,
      count: 70,
      color: 0xFFD8F4FF,
    );
    birds(canvas, frame, name, 500, 260, light: 0xFFFFFFFF, dark: 0xFFB8B0A8);
    gleam(canvas, frame, name, const [
      (110, 356),
      (190, 360),
      (590, 358),
      (688, 310),
    ]);
  }
}

/// The halls under the mountain: bats about the pillars, runes that catch
/// the light, dust in the beam over the tomb, and fire under the bridge.
class HallsSky extends RealmSky {
  HallsSky() : super(Realm.halls, RealmSky.deep);

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    for (var k = 0; k < 8; k++) {
      final t = frame.time * (0.5 + hash01(k, 65) * 0.4) + k * 2;
      letters(
        canvas,
        _bat[(frame.time * 9 + k).floor() % 2],
        const {'b': 0xFF56607C},
        around(k * 135 + 40 + math.sin(t) * 38, frame),
        skyRow(
          150 + (hash01(k, 66) * 90 + math.sin(t * 2.2) * 9).round(),
          frame,
        ),
        frame,
      );
    }
  }

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name != 'land') return;
    for (var k = 0; k < 26; k++) {
      final life = (frame.time * 0.06 + hash01(k, 31)) % 1;
      block(
        canvas,
        around(108 + hash01(k, 32) * 54 + math.sin(life * 9 + k) * 4, frame),
        rowOf(name, 260 + (life * 118).round(), frame),
        1,
        1,
        const Color(0xFFE4F4FF),
        math.sin(life * math.pi) * 0.9,
        frame.pixel,
      );
    }
    sparks(canvas, frame, name, 640, 402, count: 26, high: 70, spread: 70);
    sparks(canvas, frame, name, 701, 385, count: 14, high: 40, spread: 12);
    gleam(canvas, frame, name, const [
      (5, 394),
      (480, 394),
      (1066, 394),
      (350, 322),
      (330, 350),
      (371, 350),
      (820, 392),
      (912, 382),
    ]);
    gleam(canvas, frame, name, const [(697, 311), (704, 311)], every: 3);
  }
}

/// The golden wood: leaves that never stop falling, lamps among the
/// branches, and light on the river round the swan boat.
class GoldwoodSky extends RealmSky {
  GoldwoodSky() : super(Realm.goldwood, RealmSky.deep);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 70,
        fall: 15,
        sway: 16,
        colors: const [0xFFFFE88A, 0xFFF0B030, 0xFFFFFFFF],
      );
      return;
    }
    if (name != 'land') return;
    gleam(canvas, frame, name, const [
      (176, 365),
      (468, 374),
      (942, 367),
      (128, 332),
      (70, 323),
      (198, 330),
      (420, 330),
      (900, 330),
      (118, 332),
      (138, 332),
    ]);
    ripples(
      canvas,
      frame,
      name,
      from: 565,
      to: 730,
      top: 395,
      bottom: 406,
      count: 24,
      color: 0xFFFFFFFF,
    );
    birds(
      canvas,
      frame,
      name,
      520,
      230,
      light: 0xFFFFFFFF,
      dark: 0xFFD8C8A0,
      count: 2,
    );
  }
}

/// The plains of the riders: grass and seeds on the wind, smoke over the
/// huts, the beacon, and eagles high over the hall.
class PlainsSky extends RealmSky {
  PlainsSky() : super(Realm.plains, RealmSky.open);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 50,
        fall: 3,
        sway: 30,
        colors: const [0xFFFFF4C0, 0xFFE8D070],
      );
      return;
    }
    if (name != 'land') return;
    smoke(canvas, frame, name, 48, 332, lean: 26);
    smoke(canvas, frame, name, 95, 326, lean: 26);
    smoke(canvas, frame, name, 215, 352, lean: 24);
    sparks(canvas, frame, name, 889, 336, count: 14, high: 30);
    smoke(
      canvas,
      frame,
      name,
      889,
      328,
      high: 90,
      lean: 34,
      size: 7,
      color: 0xFF6A6460,
    );
    gleam(canvas, frame, name, const [(97, 280), (176, 280), (135, 296)]);
    gleam(canvas, frame, name, const [(520, 343), (571, 342), (602, 341)]);
    birds(canvas, frame, name, 135, 190, count: 2, wide: 70);
    birds(canvas, frame, name, 700, 210, count: 2, wide: 90);
  }
}

/// The white city: gulls over the river between the kings of stone, blossom
/// from the white tree, the beacon on its hill.
class WhitecitySky extends RealmSky {
  WhitecitySky() : super(Realm.whitecity, RealmSky.open);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 26,
        fall: 9,
        sway: 14,
        colors: const [0xFFFFFFFF, 0xFFF0F4FF],
      );
      return;
    }
    if (name != 'land') return;
    ripples(
      canvas,
      frame,
      name,
      from: 505,
      to: 785,
      top: 392,
      bottom: 410,
      count: 46,
      color: 0xFFE8F8FF,
    );
    birds(
      canvas,
      frame,
      name,
      640,
      290,
      light: 0xFFFFFFFF,
      dark: 0xFFC8D4E0,
      wide: 70,
    );
    birds(canvas, frame, name, 470, 310, light: 0xFFFFFFFF, dark: 0xFFC8D4E0);
    sparks(canvas, frame, name, 930, 286, count: 14, high: 30);
    smoke(
      canvas,
      frame,
      name,
      930,
      280,
      high: 90,
      lean: 30,
      size: 7,
      color: 0xFF7A7470,
    );
    gleam(canvas, frame, name, const [
      (137, 226),
      (112, 310),
      (160, 322),
      (138, 350),
    ]);
    for (var k = 0; k < 14; k++) {
      final life = (frame.time * 0.08 + hash01(k, 61)) % 1;
      block(
        canvas,
        around(
          306 + hash01(k, 62) * 60 + life * 26 + math.sin(life * 14 + k) * 5,
          frame,
        ),
        rowOf(name, 310 + (life * 90).round(), frame),
        2,
        1,
        const Color(0xFFFFFFFF),
        life < 0.9 ? 1 : 0,
        frame.pixel,
      );
    }
  }
}

/// The black land: the eye on the tower that never rests, lights of the dead
/// in the marsh, ash in the wind.
class BlacklandSky extends RealmSky {
  BlacklandSky() : super(Realm.blackland, RealmSky.open);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 70,
        fall: 14,
        sway: 16,
        colors: const [0xFF8A7468, 0xFFFF9A4C, 0xFF5A4A48],
      );
      return;
    }
    if (name != 'land') return;
    // The eye looks to and fro, and its glow beats.
    final look = (math.sin(frame.time * 0.7) * 2).round();
    final beat = 0.55 + 0.2 * math.sin(frame.time * 2.3);
    final (x, y) = (around(134, frame), rowOf(name, 217, frame));
    for (final (r, shine) in const [(15, 0.16), (11, 0.22), (8, 0.35)]) {
      for (var dy = -r; dy <= r; dy++) {
        final half = math.sqrt(r * r - dy * dy).round();
        block(
          canvas,
          x - half,
          y + dy,
          half * 2 + 1,
          1,
          const Color(0xFFFF6A1C),
          shine * beat,
          frame.pixel,
        );
      }
    }
    for (final (dy, half) in const [
      (-3, 2),
      (-2, 5),
      (-1, 7),
      (0, 8),
      (1, 7),
      (2, 5),
      (3, 2),
    ]) {
      block(
        canvas,
        x - half,
        y + dy,
        half * 2 + 1,
        1,
        const Color(0xFFFF8A24),
        1,
        frame.pixel,
      );
      block(
        canvas,
        x - half ~/ 2,
        y + dy,
        half ~/ 2 * 2 + 1,
        1,
        const Color(0xFFFFE27A),
        1,
        frame.pixel,
      );
    }
    block(
      canvas,
      x + look,
      y - 3,
      1,
      7,
      const Color(0xFF1C0808),
      1,
      frame.pixel,
    );
    for (var k = 0; k < 16; k++) {
      final glow = math.sin(frame.time * (0.5 + hash01(k, 45)) + k * 2.1);
      if (glow < 0) continue;
      final row = rowOf(name, 382 + (hash01(k, 44) * 30).round(), frame);
      final column = around(690 + hash01(k, 43) * 230, frame);
      block(
        canvas,
        column,
        row,
        1,
        4,
        const Color(0xFFB8FFF0),
        glow,
        frame.pixel,
      );
      block(
        canvas,
        column - 1,
        row + 1,
        3,
        2,
        const Color(0xFF7CF0E0),
        glow * 0.7,
        frame.pixel,
      );
    }
    sparks(canvas, frame, name, 20, 378, count: 5, high: 30);
    sparks(canvas, frame, name, 105, 382, count: 5, high: 30);
    sparks(canvas, frame, name, 160, 376, count: 5, high: 30);
    birds(
      canvas,
      frame,
      name,
      500,
      250,
      light: 0xFF2A1A1C,
      dark: 0xFF0C0608,
      count: 2,
      wide: 90,
    );
  }
}

/// The mountain of fire: smoke and stones from the crater, melt that runs,
/// embers in the air, and the ring that shines on its stone.
class DoomSky extends RealmSky {
  DoomSky() : super(Realm.doom, RealmSky.open);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 70,
        fall: -30,
        sway: 8,
        colors: const [0xFFFFC040, 0xFFFF7A24, 0xFFFFEFA0],
      );
      return;
    }
    if (name == 'far') {
      smoke(
        canvas,
        frame,
        name,
        135,
        174,
        high: 120,
        lean: 60,
        size: 14,
        color: 0xFF3A1A18,
        opacity: 0.6,
      );
      sparks(canvas, frame, name, 135, 176, count: 26, high: 70, spread: 46);
      gleam(canvas, frame, name, const [(136, 202)], every: 2);
      return;
    }
    if (name != 'land') return;
    ripples(
      canvas,
      frame,
      name,
      from: 150,
      to: 300,
      top: 402,
      bottom: 412,
      count: 20,
      color: 0xFFFFFFD0,
    );
    ripples(
      canvas,
      frame,
      name,
      from: 415,
      to: 470,
      top: 394,
      bottom: 405,
      count: 8,
      color: 0xFFFFFFD0,
    );
    ripples(
      canvas,
      frame,
      name,
      from: 540,
      to: 690,
      top: 398,
      bottom: 410,
      count: 20,
      color: 0xFFFFFFD0,
    );
    ripples(
      canvas,
      frame,
      name,
      from: 910,
      to: 1000,
      top: 400,
      bottom: 406,
      count: 10,
      color: 0xFFFFFFD0,
    );
    sparks(canvas, frame, name, 225, 406, count: 5, high: 34);
    sparks(canvas, frame, name, 600, 402, count: 5, high: 34);
    sparks(canvas, frame, name, 330, 370, count: 5, high: 34);
    sparks(canvas, frame, name, 780, 370, count: 5, high: 34);
    sparks(canvas, frame, name, 960, 370, count: 5, high: 34);
    sparks(canvas, frame, name, 440, 398, count: 5, high: 34);
    gleam(canvas, frame, name, const [(603, 384), (616, 386), (609, 382)]);
  }
}

/// The Corsair Sea by moonlight: the swell, gulls, the lighthouse whose light
/// goes round, the skull whose eyes glow, and gold on an island.
class CorsairSky extends MythSky {
  CorsairSky() : super(WorldId.corsairs, RealmSky.deep);

  @override
  int get ring => 1080;

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    // Shooting stars.
    final fall = MythSky.trip(frame.time, every: 6, time: 0.7, first: 2);
    if (fall == null) return;
    for (var k = 0; k < 14; k++) {
      final far = fall.along * 60 + k * 1.6;
      block(
        canvas,
        around(fall.trip * 217 % 1080 + far, frame),
        skyRow((60 + fall.trip * 37 % 70 + far * 0.45).round(), frame),
        2,
        1,
        const Color(0xFFFFFFFF),
        k / 14,
        frame.pixel,
      );
    }
  }

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 34,
        fall: 4,
        sway: 20,
        colors: const [0xFFE8FFF4, 0xFF9CE8D0],
      );
      return;
    }
    if (name != 'land') return;
    // The lamp of the lighthouse goes round.
    final turn = math.cos(frame.time * 0.9);
    final (lampX, lampY) = (
      around(536, frame, wide: 200),
      rowOf(name, 323, frame),
    );
    for (var k = 6; k < 90; k += 3) {
      final wide = 2 + k ~/ 9;
      block(
        canvas,
        lampX + (turn * k).round() - 1,
        lampY - wide ~/ 2 + k ~/ 14,
        3,
        wide,
        const Color(0xFFFFF4C0),
        0.42 * (1 - k / 92) * turn.abs(),
        frame.pixel,
      );
    }
    ripples(
      canvas,
      frame,
      name,
      from: 0,
      to: 1080,
      top: 368,
      bottom: 440,
      count: 110,
      color: 0xFFA8F0E0,
    );
    ripples(
      canvas,
      frame,
      name,
      from: 180,
      to: 240,
      top: 370,
      bottom: 450,
      count: 20,
      color: 0xFFF0FFE8,
    );
    gleam(canvas, frame, name, const [(627, 339), (661, 339)], every: 3);
    gleam(canvas, frame, name, const [
      (985, 387),
      (978, 391),
      (993, 390),
      (420, 395),
      (50, 359),
    ]);
    birds(
      canvas,
      frame,
      name,
      420,
      270,
      light: 0xFFE8F4F0,
      dark: 0xFF8AA8B0,
      wide: 80,
    );
    birds(canvas, frame, name, 960, 280, light: 0xFFE8F4F0, dark: 0xFF8AA8B0);
    sparks(
      canvas,
      frame,
      name,
      742,
      378,
      count: 4,
      high: 10,
      spread: 7,
      colors: const [0xFFFFFFFF, 0xFFA8E8E0],
    );
    sparks(
      canvas,
      frame,
      name,
      762,
      378,
      count: 4,
      high: 10,
      spread: 7,
      colors: const [0xFFFFFFFF, 0xFFA8E8E0],
    );
    sparks(
      canvas,
      frame,
      name,
      886,
      378,
      count: 4,
      high: 10,
      spread: 7,
      colors: const [0xFFFFFFFF, 0xFFA8E8E0],
    );
    sparks(
      canvas,
      frame,
      name,
      200,
      388,
      count: 4,
      high: 10,
      spread: 7,
      colors: const [0xFFFFFFFF, 0xFFA8E8E0],
    );
    sparks(
      canvas,
      frame,
      name,
      60,
      388,
      count: 4,
      high: 10,
      spread: 7,
      colors: const [0xFFFFFFFF, 0xFFA8E8E0],
    );
  }
}

/// The Winter behind the Door: snow that falls on one half of the ring and
/// petals on the other, the lamp in the wood, smoke over the lodge.
class WinterSky extends MythSky {
  WinterSky() : super(WorldId.winter, RealmSky.open);

  @override
  int get ring => 1080;

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      // It snows but where the thaw has come.
      for (var k = 0; k < 170; k++) {
        final close = hash01(k, 71);
        final column =
            hash01(k, 73) * ring + math.sin(frame.time * (0.5 + close) + k) * 9;
        final spring = ((column - 830 + 540) % 1080 - 540).abs() < 150;
        final high = frame.height + 12;
        final y =
            (hash01(k, 72) * high +
                frame.time * (spring ? 9 : 22) * (0.5 + close)) %
            high;
        block(
          canvas,
          around(column, frame),
          y.floor() - 6,
          close > 0.6 ? 2 : 1,
          close > 0.6 && !spring ? 2 : 1,
          Color(spring ? (k.isEven ? 0xFFFFB4D0 : 0xFFFFE4EE) : 0xFFFFFFFF),
          0.5 + close * 0.5,
          frame.pixel,
        );
      }
      return;
    }
    if (name != 'land') return;
    // The lamp flickers.
    final glow =
        0.2 +
        0.05 * math.sin(frame.time * 9) +
        0.04 * math.sin(frame.time * 23);
    for (final (r, share) in const [(20, 0.4), (13, 0.7), (7, 1.0)]) {
      for (var dy = -r; dy <= r; dy++) {
        final half = math.sqrt(r * r - dy * dy).round();
        block(
          canvas,
          around(134, frame) - half,
          rowOf(name, 336, frame) + dy,
          half * 2 + 1,
          1,
          const Color(0xFFFFD880),
          glow * share,
          frame.pixel,
        );
      }
    }
    smoke(canvas, frame, name, 624, 366, high: 50);
    gleam(canvas, frame, name, const [
      (419, 266),
      (398, 282),
      (440, 280),
      (376, 310),
      (464, 310),
      (419, 350),
    ]);
    birds(canvas, frame, name, 900, 260, light: 0xFFFFFFFF, dark: 0xFFB0B8C8);
    ripples(
      canvas,
      frame,
      name,
      from: 850,
      to: 945,
      top: 370,
      bottom: 382,
      count: 14,
      color: 0xFFFFFFFF,
    );
    gleam(canvas, frame, name, const [(376, 379), (358, 379)]);
    butterflies(
      canvas,
      frame,
      name,
      390,
      count: 9,
      colors: const [0xFFFFFFFF, 0xFFFFE27A],
    );
  }
}

/// The Jungle Game: macaws, butterflies, the glass in the board that swirls,
/// the stampede in its dust, and eyes in the river.
class JungleSky extends MythSky {
  JungleSky() : super(WorldId.jungle, RealmSky.deep);

  @override
  int get ring => 1080;

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      butterflies(
        canvas,
        frame,
        name,
        440,
        count: 20,
        colors: const [0xFF5CC8FF, 0xFFFF9A3C, 0xFFFFE27A],
      );
      specks(
        canvas,
        frame,
        count: 24,
        fall: -4,
        sway: 14,
        colors: const [0xFFF4FFB0],
      );
      return;
    }
    if (name != 'land') return;
    // The glass swirls green.
    for (var k = 0; k < 26; k++) {
      final life = (frame.time * 0.35 + k / 26) % 1;
      final a = life * 9 + k * 2.4;
      block(
        canvas,
        around(133 + math.cos(a) * 11 * (1 - life), frame),
        rowOf(name, (353 + math.sin(a) * 10 * (1 - life)).round(), frame),
        k % 3 == 0 ? 2 : 1,
        1,
        Color(k.isEven ? 0xFFFFFFFF : 0xFF5CF08A),
        1,
        frame.pixel,
      );
    }
    smoke(
      canvas,
      frame,
      name,
      478,
      394,
      high: 26,
      lean: -30,
      size: 9,
      color: 0xFFD8C8A0,
      opacity: 0.6,
    );
    smoke(
      canvas,
      frame,
      name,
      526,
      394,
      high: 26,
      lean: -30,
      size: 9,
      color: 0xFFD8C8A0,
      opacity: 0.6,
    );
    smoke(
      canvas,
      frame,
      name,
      566,
      394,
      high: 26,
      lean: -30,
      size: 9,
      color: 0xFFD8C8A0,
      opacity: 0.6,
    );
    smoke(
      canvas,
      frame,
      name,
      592,
      394,
      high: 26,
      lean: -30,
      size: 9,
      color: 0xFFD8C8A0,
      opacity: 0.6,
    );
    smoke(
      canvas,
      frame,
      name,
      618,
      394,
      high: 26,
      lean: -30,
      size: 9,
      color: 0xFFD8C8A0,
      opacity: 0.6,
    );
    gleam(canvas, frame, name, const [(722, 339), (751, 339)], every: 3);
    ripples(
      canvas,
      frame,
      name,
      from: 785,
      to: 900,
      top: 385,
      bottom: 410,
      count: 22,
      color: 0xFFC8F8D8,
    );
    birds(
      canvas,
      frame,
      name,
      300,
      240,
      count: 4,
      wide: 80,
      high: 26,
      light: 0xFFF04C3C,
      dark: 0xFF2C6CE0,
    );
    birds(
      canvas,
      frame,
      name,
      900,
      250,
      count: 3,
      wide: 70,
      high: 26,
      light: 0xFFFFC83C,
      dark: 0xFF1E8CC8,
    );
    gleam(canvas, frame, name, const [
      (394, 340),
      (430, 342),
      (188, 390),
      (206, 388),
    ]);
  }
}

/// The City of the Lamp at nightfall: stars, a carpet that flies over the
/// roofs, lit lanterns, the smoke of the lamp and the gold in the cave.
class LampSky extends MythSky {
  LampSky() : super(WorldId.lamp, RealmSky.open);

  @override
  int get ring => 1080;

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    for (var k = 0; k < 60; k++) {
      final shine = math.sin(frame.time * (0.8 + hash01(k, 21)) + k * 1.7);
      if (shine < 0.4) continue;
      block(
        canvas,
        around(hash01(k, 22) * ring, frame),
        skyRow((hash01(k, 23) * 190).round() - 20, frame),
        1,
        1,
        const Color(0xFFFFFFFF),
        shine,
        frame.pixel,
      );
    }
    // The carpet waves as it flies, and leaves sparks behind it.
    final ride = MythSky.trip(frame.time, every: 17, time: 13, first: 1);
    if (ride == null) return;
    final right = ride.trip.isEven;
    final way = right ? 1 : -1;
    final x = around(
      (right ? -40 : 310) + way * ride.along * 390 + ride.trip * 230,
      frame,
      wide: 120,
    );
    final y = skyRow(190, frame) + (math.sin(ride.along * 9) * 16).round();
    for (var i = 0; i < 26; i++) {
      final wave = (math.sin(i * 0.5 - frame.time * 7) * 2).round();
      final color = i < 2 || i > 23
          ? 0xFFFFD84A
          : i % 6 < 3
          ? 0xFFC8304C
          : 0xFF3C50B8;
      block(canvas, x + i, y + wave, 1, 3, Color(color), 1, frame.pixel);
      block(
        canvas,
        x + i,
        y + wave + 3,
        1,
        1,
        const Color(0xFF3A1430),
        1,
        frame.pixel,
      );
    }
    for (var k = 0; k < 12; k++) {
      final life = (frame.time * 0.8 + k / 12) % 1;
      block(
        canvas,
        x + (right ? -life * 34 : 26 + life * 34).round(),
        y + (math.sin(k * 2.0) * 4 + life * 8).round(),
        1,
        1,
        Color(k.isEven ? 0xFFFFF0A0 : 0xFF8CE8FF),
        1 - life,
        frame.pixel,
      );
    }
  }

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 30,
        fall: 3,
        sway: 26,
        colors: const [0xFFFFE0A8, 0xFFFFFFFF],
      );
      return;
    }
    if (name != 'land') return;
    sparks(
      canvas,
      frame,
      name,
      490,
      342,
      count: 16,
      high: 90,
      spread: 20,
      colors: const [0xFFE8FBFF, 0xFF8CD8FF, 0xFFFFF0A0],
    );
    sparks(
      canvas,
      frame,
      name,
      653,
      368,
      count: 12,
      high: 30,
      spread: 20,
      colors: const [0xFFFFF0A0, 0xFFFFC040],
    );
    gleam(canvas, frame, name, const [
      (134, 249),
      (60, 250),
      (208, 250),
      (105, 276),
      (165, 276),
      (440, 350),
      (452, 344),
      (653, 358),
    ]);
    gleam(canvas, frame, name, const [(633, 299), (671, 299)], every: 3);
    ripples(
      canvas,
      frame,
      name,
      from: 890,
      to: 985,
      top: 392,
      bottom: 404,
      count: 16,
      color: 0xFFC8F0F8,
    );
    birds(
      canvas,
      frame,
      name,
      320,
      300,
      count: 2,
      light: 0xFF5A3A70,
      dark: 0xFF2C1A44,
    );
  }
}

const _bat = [
  ['b     b', 'bb b bb', ' bbbbb ', '   b   '],
  ['       ', '  b b  ', 'bbbbbbb', 'b  b  b'],
];
