import 'dart:math' as math;

import 'noise.dart';
import 'pixel_image.dart';
import 'sky_pixels.dart' show bayer;

/// What floats over the Moon for the ball to jump on: craft and pieces of
/// craft that went astray there. All of them have a level top.
enum MoonObject {
  lander,
  satellite,
  station,
  telescope,
  mirror,
  rover,
  capsule,
  engines,
  stage,
  rocket,
}

/// The object an island of this [seed] is over the Moon.
MoonObject moonObjectOf(int seed) =>
    MoonObject.values[seed % MoonObject.values.length];

/// They are drawn finer than the rest: this many pixels to an art pixel.
const moonObjectScale = 2;

/// A painted object: its pixels and which of them the ball bounces off. The
/// level top is row [top] and its left end column [left].
class MoonObjectArt {
  MoonObjectArt(int width, int height, {required this.left, required this.top})
    : image = PixelImage(width, height),
      solid = List.filled(width * height, false);

  final PixelImage image;
  final List<bool> solid;
  final int left;
  final int top;

  bool isSolid(int x, int y) =>
      image.contains(x, y) && solid[y * image.width + x];
}

/// Paints [object], [width] art pixels wide, with [side] art pixels of room
/// at both ends and [above] over its top.
MoonObjectArt paintMoonObject(
  MoonObject object, {
  required int width,
  required int seed,
  int side = 5,
  int above = 15,
}) {
  const s = moonObjectScale;
  final art = MoonObjectArt(
    (width + side * 2) * s,
    (above + 52) * s,
    left: side * s,
    top: above * s,
  );
  final o = _Painter(art, width * s, math.Random(seed));
  switch (object) {
    case MoonObject.lander:
      o.lander();
    case MoonObject.satellite:
      o.satellite();
    case MoonObject.station:
      o.station();
    case MoonObject.telescope:
      o.telescope();
    case MoonObject.mirror:
      o.mirror();
    case MoonObject.rover:
      o.rover();
    case MoonObject.capsule:
      o.capsule();
    case MoonObject.engines:
      o.engines();
    case MoonObject.stage:
      o.stage();
    case MoonObject.rocket:
      o.rocket();
  }
  return art;
}

// Eight tones each, lightest first; the last one is the outline.
const _white = [
  0xFFFFFFFF, 0xFFF1F3F6, 0xFFDADEE6, 0xFFBBC1CD, 0xFF979EAE, 0xFF72798B, //
  0xFF4F5566, 0xFF1C1F2A,
];
const _steel = [
  0xFFE4E9EF, 0xFFBEC5D0, 0xFF989FAE, 0xFF767D8D, 0xFF5A6070, 0xFF424756, //
  0xFF2E323E, 0xFF12141B,
];
const _dark = [
  0xFF9BA1B2, 0xFF6C7182, 0xFF4B4F5E, 0xFF363945, 0xFF282A34, 0xFF1D1F27, //
  0xFF14151B, 0xFF08080C,
];
const _gold = [
  0xFFFFF9D2, 0xFFFFE389, 0xFFF7BE48, 0xFFDB942D, 0xFFB26D20, 0xFF834B19, //
  0xFF573015, 0xFF26130A,
];
const _copper = [
  0xFFFFE2C4, 0xFFF2B488, 0xFFD38A5E, 0xFFAD6745, 0xFF864B35, 0xFF613428, //
  0xFF41221D, 0xFF1C0D0C,
];
const _cell = [
  0xFFB8DCFF, 0xFF6FA8F0, 0xFF4279D0, 0xFF2D5AAC, 0xFF214488, 0xFF183366, //
  0xFF112548, 0xFF080F20,
];
const _orange = [
  0xFFFFE0B0, 0xFFFFB464, 0xFFF38A35, 0xFFD06722, 0xFFA34C1C, 0xFF763518, //
  0xFF4E2213, 0xFF210D08,
];
const _char = [
  0xFFD0A184, 0xFFA17358, 0xFF7A523F, 0xFF5B3C31, 0xFF432C27, 0xFF30201F, //
  0xFF211718, 0xFF0D0909,
];

const _redLamp = 0xFFFF5A4A;
const _greenLamp = 0xFF6BF08C;
const _warm = 0xFFFFD98A;
const _warmLight = 0xFFFFF6D2;
const _stripe = 0xFFC93A34;
const _navy = 0xFF2C4F96;

class _Painter {
  _Painter(this.art, this.w, this.random) : seed = random.nextInt(1 << 16);

  final MoonObjectArt art;

  /// Pixels across the level top.
  final int w;
  final math.Random random;
  final int seed;

  /// How deep a body hangs: a [share] of its width, never too thin to land on.
  int deep(double share, int most) =>
      math.min(most, math.max(18, (w * share).round()));

  double noise(num x, num y, double cell, [int salt = 0]) =>
      smoothNoise(x / cell, y / cell, period: 9973, seed: seed + salt) - 0.5;

  void dot(int x, int y, int color, {bool solid = false}) {
    final px = art.left + x;
    final py = art.top + y;
    if (!art.image.contains(px, py)) return;
    art.image.put(px, py, color);
    if (solid) art.solid[py * art.image.width + px] = true;
  }

  /// Repaints a pixel without changing whether it is solid.
  void on(int x, int y, int color) {
    if (art.image.at(art.left + x, art.top + y) != 0) {
      art.image.put(art.left + x, art.top + y, color);
    }
  }

  int pick(List<int> ramp, double tone, int x, int y) =>
      ramp[(tone + (bayer(x + 256, y + 256) - 0.5) * 0.7).round().clamp(0, 6)];

  void shape(
    List<int> ramp,
    int left,
    int top,
    int right,
    int bottom,
    double Function(int x, int y) tone, {
    bool Function(int x, int y)? inside,
    bool solid = true,
    bool outline = true,
  }) {
    bool within(int x, int y) =>
        x >= left &&
        x <= right &&
        y >= top &&
        y <= bottom &&
        (inside == null || inside(x, y));
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        if (!within(x, y)) continue;
        final edge =
            outline &&
            (!within(x - 1, y) ||
                !within(x + 1, y) ||
                !within(x, y - 1) ||
                !within(x, y + 1));
        dot(x, y, edge ? ramp[7] : pick(ramp, tone(x, y), x, y), solid: solid);
      }
    }
  }

  /// How a cylinder is lit across itself, [v] from 0 at its lit edge to 1:
  /// a bright band, the shaded side, and light bounced back at the far edge.
  static double round(double v) {
    if (v < 0.1) return 2.2 - v * 8;
    if (v < 0.3) return 0.6 + (v - 0.1).abs() * 2;
    if (v < 0.88) return 1 + (v - 0.3) * 7.4;
    return 5.3 - (v - 0.88) * 12;
  }

  /// A cylinder lying on its side, clad in riveted panels.
  void tube(
    List<int> ramp,
    int left,
    int top,
    int right,
    int bottom, {
    int panel = 18,
    bool solid = true,
  }) => shape(ramp, left, top, right, bottom, (x, y) {
    final v = (y - top) / math.max(1, bottom - top);
    var tone = round(v);
    // Each panel took its own share of sun and dust.
    final column = (x - left) ~/ panel;
    final row = v < 0.45 ? 0 : 1;
    tone += (hash01(column, row, seed) - 0.5) * 0.9 + noise(x, y, 7) * 0.7;
    final i = (x - left) % panel;
    if (i == 0) tone += 2;
    if (i == 1) tone -= 0.9;
    if ((i == 3 || i == panel - 3) && (y - top) % 5 == 2) tone += 1.5;
    final seam = top + ((bottom - top) * 0.45).round();
    if (y == seam) tone += 1.6;
    if (y == seam + 1) tone -= 0.6;
    return tone;
  }, solid: solid);

  /// A cylinder standing upright.
  void drum(
    List<int> ramp,
    int left,
    int top,
    int right,
    int bottom, {
    int band = 12,
    bool solid = true,
  }) => shape(ramp, left, top, right, bottom, (x, y) {
    final u = (x - left) / math.max(1, right - left);
    var tone = round(u) + noise(x, y, 6) * 0.7;
    final i = (y - top) % band;
    if (i == 0) tone += 1.8;
    if (i == 1) tone -= 0.8;
    return tone;
  }, solid: solid);

  void box(
    List<int> ramp,
    int left,
    int top,
    int right,
    int bottom, {
    double base = 2,
    bool solid = true,
  }) => shape(ramp, left, top, right, bottom, (x, y) {
    if (y == top + 1) return base - 1.7;
    if (x == left + 1) return base - 1.1;
    if (y == bottom - 1) return base + 1.6;
    if (x == right - 1) return base + 1.2;
    return base +
        (y - top) / math.max(1, bottom - top) * 1.1 +
        noise(x, y, 5) * 0.8;
  }, solid: solid);

  /// Crumpled foil: facets that each catch the light their own way.
  double foil(int x, int y) {
    final a = noise(x + y * 0.6, y, 6, 3);
    final b = noise(x - y * 0.8, y * 1.3, 4, 4);
    final fold = (a * 9).floorToDouble() / 9;
    return 2.9 + fold * 6.5 + b * 3.4 + ((a * 40).floor() % 7 == 0 ? -1.6 : 0);
  }

  void line(int x0, int y0, int x1, int y1, List<int> ramp, {int thick = 2}) {
    final steps = math.max(1, math.max((x1 - x0).abs(), (y1 - y0).abs()));
    final steep = (y1 - y0).abs() > (x1 - x0).abs();
    for (var i = 0; i <= steps; i++) {
      final x = x0 + ((x1 - x0) * i / steps).round();
      final y = y0 + ((y1 - y0) * i / steps).round();
      for (var k = 0; k < thick; k++) {
        final tone = thick == 1 ? 2 : 1 + (k * 4 / (thick - 1)).round();
        dot(steep ? x + k : x, steep ? y : y + k, ramp[tone]);
      }
    }
  }

  /// Solar cells between white bars, with the sun's glint across them.
  void solar(
    int left,
    int top,
    int right,
    int bottom, {
    int cell = 7,
    bool solid = true,
  }) {
    shape(_cell, left, top, right, bottom, (x, y) {
      final i = (x - left) % cell;
      final j = (y - top) % cell;
      if (i == 0 || j == 0) return 0.6;
      final slope = (x - left) + (y - top) * 1.6;
      final glint = (slope % 64) < 9 ? -1.9 : ((slope % 64) < 13 ? -0.9 : 0.0);
      return 3.4 +
          glint +
          (hash01((x - left) ~/ cell, (y - top) ~/ cell, seed) - 0.5) * 1.5 +
          (i == 1 || j == 1 ? -0.7 : 0) +
          (i == cell ~/ 2 ? 0.5 : 0);
    }, solid: solid);
    for (var x = left; x <= right; x++) {
      dot(x, top, _white[1], solid: solid);
      dot(x, bottom, _white[4], solid: solid);
    }
  }

  /// An engine bell hanging down, with cooling tubes and a scorched lip.
  void bell(int cx, int top, int high, int throat, int mouth) {
    double half(int y) {
      final t = (y - top) / high;
      return throat + (mouth - throat) * math.pow(t, 0.62).toDouble();
    }

    shape(
      _copper,
      cx - mouth,
      top,
      cx + mouth,
      top + high,
      (x, y) {
        final t = (y - top) / high;
        final u = (x - cx + half(y)) / (2 * half(y));
        var tone = round(u) + (((u * 14).floor()).isEven ? 0.5 : -0.4);
        if ((y - top) % 9 == 0) tone -= 1.4;
        if (t > 0.86) tone += 1.7;
        return tone;
      },
      inside: (x, y) => (x - cx).abs() <= half(y),
      solid: false,
    );
    // The heat has turned the metal blue above the lip.
    for (var x = cx - mouth; x <= cx + mouth; x++) {
      for (var y = top + (high * 0.62).round(); y < top + high * 0.76; y++) {
        if ((x - cx).abs() < half(y) - 1 && bayer(x + 256, y + 256) < 0.55) {
          on(x, y, x < cx ? 0xFF8C9BD8 : 0xFF46508E);
        }
      }
      // Looking a little way up inside.
      if ((x - cx).abs() < mouth - 2) {
        on(x, top + high - 1, _dark[5]);
        on(x, top + high - 2, _dark[x < cx ? 6 : 4]);
      }
    }
  }

  /// A round window with a thick rim; [lit] when someone is home.
  void porthole(int cx, int cy, int r, {required bool lit}) {
    for (var dy = -r - 2; dy <= r + 2; dy++) {
      for (var dx = -r - 2; dx <= r + 2; dx++) {
        final d = math.sqrt(dx * dx + dy * dy);
        if (d > r + 1.6) continue;
        final int color;
        if (d > r + 0.5) {
          color = _white[dx + dy < 0 ? 5 : 1];
        } else if (d > r - 0.6) {
          color = _dark[6];
        } else if (lit) {
          color = dx + dy < -r * 0.4
              ? _warmLight
              : (dy > r * 0.35 ? 0xFFD98A3C : _warm);
        } else {
          color = dx + dy < -r * 0.7
              ? 0xFFD6F4FF
              : (dx + dy < 0 ? 0xFF3F6E92 : 0xFF1B3148);
        }
        on(cx + dx, cy + dy, color);
      }
    }
  }

  /// The deck every craft shares: a plate with a rounded lip, bolts, and
  /// yellow and black at both ends. The ball rests on it.
  void deck(List<int> ramp, int high, {bool marks = true}) {
    shape(ramp, 0, 0, w - 1, high, (x, y) {
      if (y == 1) return 0.2;
      if (y == 2) return 1;
      if (y == high - 1) return 5;
      if (x % 16 == 0) return 5;
      if (x % 16 == 1) return 1;
      if (y == high ~/ 2 + 1 && (x % 16 == 4 || x % 16 == 12)) return 5.4;
      return 2.2 + noise(x, y, 6) * 1.2;
    });
    if (!marks) return;
    for (var y = 3; y < high - 1; y++) {
      for (var x = 2; x < 14; x++) {
        for (final at in [x, w - 1 - x]) {
          on(at, y, (at + y) % 6 < 3 ? 0xFFF2BE3C : _dark[5]);
        }
      }
    }
  }

  /// Loose wires, some sparking at the end.
  void wire(int x, int y, int length, int light, int shade) {
    var cx = x.toDouble();
    var lean = random.nextDouble() - 0.5;
    for (var k = 0; k < length; k++) {
      lean += (random.nextDouble() - 0.5) * 0.35;
      cx += lean.clamp(-0.8, 0.8);
      dot(cx.round(), y + k, light);
      dot(cx.round() + 1, y + k, shade);
    }
    if (random.nextBool()) {
      final at = cx.round();
      dot(at, y + length, _warmLight);
      dot(at + 1, y + length, _warmLight);
      for (final (dx, dy) in const [(-2, 1), (3, 0), (0, 3), (2, 2)]) {
        dot(at + dx, y + length + dy, 0xFFFFB03A);
      }
    }
  }

  /// A dish [reach] pixels to each side, open upwards, its feed on struts.
  void dish(int cx, int top, int reach, {bool down = false}) {
    final high = (reach * 0.55).round();
    for (var i = 0; i <= high; i++) {
      final y = down ? top + high - i : top + i;
      final half = (reach * math.sqrt(1 - math.pow(i / (high + 1), 2))).round();
      for (var dx = -half; dx <= half; dx++) {
        final u = (dx + half) / (2 * half + 1);
        final edge = dx.abs() == half || i == high;
        final rib =
            (dx * 5 ~/ math.max(1, half)) !=
            ((dx + 1) * 5 ~/ math.max(1, half));
        dot(
          cx + dx,
          y,
          edge
              ? _white[7]
              : i == 0
              ? _white[dx < 0 ? 0 : 2]
              : pick(_white, 0.8 + u * 4 + (rib ? 1.2 : 0), cx + dx, y),
        );
      }
    }
    final rim = down ? top + high : top;
    final tip = down ? rim + high : rim - high;
    line(cx - reach ~/ 2, rim, cx, tip, _steel, thick: 1);
    line(cx + reach ~/ 2, rim, cx, tip, _steel, thick: 1);
    for (final (dx, dy) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) {
      dot(cx + dx, tip + dy, dy == 0 ? _redLamp : 0xFF9C2A28);
    }
  }

  void aerial(int x, int high, {int lamp = _redLamp}) {
    line(x, -1, x, -high, _steel);
    for (var y = -high + 4; y < -3; y += 5) {
      dot(x - 1, y, _steel[2]);
      dot(x + 2, y, _steel[5]);
    }
    dot(x, -high - 1, lamp);
    dot(x + 1, -high - 1, lamp);
    dot(x, -high - 2, 0xFFFFFFFF);
    dot(x + 1, -high - 2, lamp);
  }

  // ── the objects ─────────────────────────────────────────────────────────

  /// The descent stage of a lander: foil, tanks, an engine and four legs.
  void lander() {
    final depth = deep(0.4, 54);
    final left = (w * 0.15).round();
    final right = w - 1 - left;
    final mid = w ~/ 2;
    final sole = depth + 20;
    for (final side in const [-1, 1]) {
      final hip = side < 0 ? left + 4 : right - 6;
      final foot = side < 0 ? 5 : w - 7;
      // The leg, its two braces and a sleeve of foil.
      line(hip, 14, foot, sole, _steel, thick: 3);
      line(hip, depth - 4, foot, sole - 14, _steel);
      line(hip - side * 6, depth - 8, foot, sole - 4, _dark);
      for (var k = 0; k < 9; k++) {
        final t = 0.32 + k * 0.03;
        final x = (hip + (foot - hip) * t).round();
        final y = (14 + (sole - 14) * t).round();
        for (var j = -1; j < 4; j++) {
          dot(x + j, y, _gold[(1 + j + k % 2).clamp(0, 6)]);
        }
      }
      shape(
        _gold,
        foot - 8,
        sole,
        foot + 9,
        sole + 5,
        (x, y) {
          return 1 + (x - foot + 8) / 5 + (y - sole);
        },
        inside: (x, y) => (x - foot).abs() < 10 - (y - sole),
        solid: false,
      );
      // The probe that feels for the ground.
      line(foot, sole + 6, foot + side, sole + 14, _steel, thick: 1);
    }
    bell(mid, depth - 2, 16, 5, math.max(9, w ~/ 9));
    final cut = math.max(6, w ~/ 9);
    shape(
      _gold,
      left,
      8,
      right,
      depth,
      (x, y) {
        // Four faces, the side ones turned away.
        final face = x < left + cut * 1.4
            ? -0.7
            : (x > right - cut * 1.4 ? 1.5 : 0.0);
        return foil(x, y) + face + (y - 8) / depth * 1.4;
      },
      inside: (x, y) {
        final low = y - (depth - cut);
        return low <= 0 || (x - left >= low && right - x >= low);
      },
    );
    for (final x in [left + (cut * 1.4).round(), right - (cut * 1.4).round()]) {
      for (var y = 10; y < depth; y++) {
        on(x, y, _gold[6]);
        on(x + 1, y, _gold[1]);
      }
    }
    // Bays with equipment behind them.
    final bay = math.max(10, w ~/ 7);
    box(_dark, left + 5, 14, left + 5 + bay, 14 + bay, base: 2.6);
    for (var k = 0; k < 3; k++) {
      line(left + 8, 18 + k * 4, left + 2 + bay, 18 + k * 4, _dark, thick: 1);
    }
    on(left + 8, 12 + bay, _greenLamp);
    on(left + 10, 12 + bay, _redLamp);
    box(_white, right - 5 - bay, 14, right - 5, 12 + bay, base: 1.4);
    // A small striped patch.
    for (var y = 0; y < 6; y++) {
      for (var x = 0; x < 8; x++) {
        on(right - 2 - bay + x, 17 + y, [_navy, _white[0], _stripe][y ~/ 2]);
      }
    }
    // The ladder.
    for (var y = 9; y < depth + 12; y++) {
      for (final x in [mid - 6, mid + 5]) {
        dot(x, y, _white[1], solid: y <= depth);
        dot(x + 1, y, _white[5], solid: y <= depth);
      }
      if (y % 5 < 2) {
        for (var x = mid - 4; x < mid + 5; x++) {
          dot(x, y, _white[y % 5 == 0 ? 0 : 4], solid: y <= depth);
        }
      }
    }
    deck(_steel, 9);
    dish(14, -20, 9);
    line(13, -14, 14, -1, _steel);
    aerial(w - 14, 22);
    box(_gold, w - 34, -8, w - 23, -1, solid: false);
  }

  /// A communications satellite on its two wings of solar cells.
  void satellite() {
    final body = math.max(24, (w * 0.3).round());
    final left = (w - body) ~/ 2;
    final right = left + body - 1;
    final depth = deep(0.36, 52);
    final mid = w ~/ 2;
    // Dishes under the body and at its sides.
    drum(_steel, mid - 3, depth - 1, mid + 3, depth + 7, solid: false);
    dish(mid, depth + 6, math.max(11, w ~/ 7), down: true);
    for (final (from, to) in [(0, left - 8), (right + 8, w - 1)]) {
      solar(from, 0, to, 17);
      // Frames between the leaves of the wing.
      for (var x = from; x <= to; x += math.max(1, (to - from) ~/ 2)) {
        for (var y = 0; y <= 17; y++) {
          dot(x, y, _white[y < 9 ? 1 : 3], solid: true);
          if (x + 1 <= to) dot(x + 1, y, _white[5], solid: true);
        }
      }
    }
    for (final (from, to) in [(left - 7, left - 1), (right + 1, right + 7)]) {
      box(_steel, from, 0, to, 7);
      line(from, 8, to, 14, _steel, thick: 1);
      line(from, 14, to, 8, _steel, thick: 1);
    }
    shape(_gold, left, 0, right, depth, (x, y) {
      final u = (x - left) / body;
      return foil(x, y) + (u > 0.72 ? 1.5 : 0) - 0.3;
    });
    final edge = left + (body * 0.72).round();
    for (var y = 2; y < depth; y++) {
      on(edge, y, _gold[6]);
      on(edge - 1, y, _gold[1]);
    }
    box(_white, left, 0, right, 7, base: 1.2);
    // Louvres of a radiator, a star tracker and thrusters.
    box(_dark, left + 4, 12, edge - 4, 12 + depth ~/ 3, base: 3);
    for (var y = 14; y < 11 + depth ~/ 3; y += 3) {
      for (var x = left + 6; x < edge - 5; x++) {
        on(x, y, _steel[2]);
        on(x, y + 1, _dark[6]);
      }
    }
    if (depth > 40) porthole(left + 9, depth - 9, 4, lit: false);
    on(left + 17, depth - 10, _greenLamp);
    on(left + 20, depth - 10, _redLamp);
    for (final y in [depth - 12, depth - 6]) {
      box(_dark, right - 1, y, right + 5, y + 4, solid: false);
    }
    dish(left + 5, -17, 8);
    line(left + 4, -12, left + 5, -1, _steel);
    aerial(right - 4, 20, lamp: _greenLamp);
  }

  /// A cabin of a space station between two docking rings.
  void station() {
    final depth = deep(0.38, 54);
    final ring = math.max(9, w ~/ 9);
    // Radiators below, white and thin.
    for (var i = 0; i < 3; i++) {
      final from = w ~/ 4 + i * (w ~/ 6 + 2);
      shape(_white, from, depth + 5, from + w ~/ 6, depth + 17, (x, y) {
        return 1 + (x - from) % 5 * 0.5 + (y - depth) * 0.1;
      }, solid: false);
      line(from + w ~/ 12, depth, from + w ~/ 12, depth + 5, _steel);
    }
    // Docking rings, stepped, with latches.
    for (final right in const [false, true]) {
      int at(int x) => right ? w - 1 - x : x;
      final a = at(0);
      final b = at(ring + 3);
      tube(_steel, math.min(a, b), 8, math.max(a, b), depth - 8, panel: 6);
      final c = at(3);
      final d = at(7);
      tube(_dark, math.min(c, d), 5, math.max(c, d), depth - 5, panel: 99);
    }
    tube(_white, ring, 0, w - 1 - ring, depth, panel: 22);
    // Bands of insulation at both ends.
    for (final x0 in [ring + 2, w - 12 - ring]) {
      for (var x = x0; x < x0 + 9; x++) {
        for (var y = 2; y < depth - 1; y++) {
          final v = y / depth;
          on(x, y, pick(_gold, round(v) * 0.75 + foil(x, y) * 0.5, x, y));
        }
      }
    }
    // Portholes.
    final r = math.max(4, depth ~/ 9);
    final gap = r * 2 + 11;
    final from = ring + 14 + r;
    final count = (w - 1 - from * 2) ~/ gap + 1;
    final start = w ~/ 2 - (count - 1) * gap ~/ 2;
    for (var i = 0; i < count; i++) {
      porthole(
        start + i * gap,
        (depth * 0.42).round() + 1,
        r,
        lit: random.nextDouble() < 0.7,
      );
    }
    // A stripe, a hatch number and vents.
    for (var x = ring + 13; x < w - 13 - ring; x++) {
      on(x, depth - depth ~/ 4, _navy);
      on(x, depth - depth ~/ 4 + 1, 0xFF1D356A);
      if (x % 9 < 5) on(x, depth - depth ~/ 4 + 4, _white[5]);
    }
    // Walkways carry the level top out over the rings.
    for (final (a, b) in [(0, ring + 1), (w - 2 - ring, w - 1)]) {
      box(_steel, a, 0, b, 6);
    }
    for (var x = ring; x < w - ring; x++) {
      dot(x, 0, _white[7], solid: true);
      on(x, 1, _white[1]);
    }
    // Handrails.
    for (var x = ring + 6; x + 16 < w - ring; x += 24) {
      line(x, -5, x + 15, -5, _gold);
      line(x, -4, x, -1, _gold);
      line(x + 14, -4, x + 14, -1, _gold);
    }
    aerial(w - ring - 5, 24);
    wire(4, depth - 8, 14 + random.nextInt(10), 0xFFE2564A, 0xFF8E2A2A);
    wire(9, depth - 8, 10 + random.nextInt(8), _steel[1], _steel[4]);
    wire(w - 8, depth - 8, 14 + random.nextInt(12), 0xFF5AA0E8, 0xFF2A5490);
  }

  /// A space telescope: a silver tube, its lid open to the stars.
  void telescope() {
    final depth = deep(0.36, 50);
    final rear = (w * 0.34).round();
    // A wing of cells hangs beneath on an arm.
    line(w ~/ 2, depth - 2, w ~/ 2, depth + 6, _steel, thick: 3);
    solar(w ~/ 4, depth + 6, w * 3 ~/ 4, depth + 21, solid: false);
    // The open end: a black mouth with baffles and the lid on its hinge.
    tube(_steel, rear - 4, 3, w - 5, depth - 3, panel: 16);
    for (var y = 5; y < depth - 4; y++) {
      final v = (y - 3) / (depth - 6);
      final bulge = (math.sqrt(math.max(0, 0.25 - (v - 0.5) * (v - 0.5))) * 12)
          .round();
      for (var k = 0; k <= bulge; k++) {
        on(w - 6 - k, y, k == bulge ? _steel[0] : _dark[k.isEven ? 6 : 5]);
      }
    }
    line(w - 5, depth - 4, w + 6, depth + 12, _steel, thick: 4);
    // Creases in the silver blanket.
    for (var i = 0; i < w ~/ 5; i++) {
      final x = rear + random.nextInt(math.max(1, w - rear - 18));
      final y = 8 + random.nextInt(math.max(1, depth - 16));
      for (var k = 0; k < 2 + random.nextInt(5); k++) {
        on(x + k, y + k ~/ 2, _steel[y < depth * 0.4 ? 0 : 2]);
        on(x + k, y + k ~/ 2 + 1, _steel[y < depth * 0.4 ? 3 : 5]);
      }
    }
    // The wide rear end with its instruments.
    tube(_steel, 0, 0, rear, depth, panel: 14);
    for (var x = rear - 5; x < rear - 1; x++) {
      for (var y = 2; y < depth - 1; y++) {
        on(x, y, pick(_gold, round(y / depth), x, y));
      }
    }
    box(_dark, 7, 13, rear ~/ 2, depth ~/ 2 + 5, base: 2.6);
    on(10, 17, _greenLamp);
    on(13, 17, _greenLamp);
    on(16, 17, _redLamp);
    box(_white, rear ~/ 2 + 4, 13, rear - 9, depth ~/ 2 + 2, base: 1.4);
    // A flat rail along the top, level from end to end.
    deck(_steel, 6, marks: false);
    for (final x in [w ~/ 5, w ~/ 2, w * 4 ~/ 5]) {
      box(_dark, x, 5, x + 7, 9);
    }
    dish(rear, -18, 8);
    line(rear - 1, -13, rear, -1, _steel);
    for (var x = 8; x + 14 < rear - 6; x += 20) {
      line(x, -4, x + 11, -4, _gold);
      line(x, -3, x, -1, _gold);
      line(x + 10, -3, x + 10, -1, _gold);
    }
  }

  /// A mirror telescope lying on its sunshield: thin silver sheets on top,
  /// gold hexagons beneath.
  void mirror() {
    final depth = deep(0.4, 56);
    final mid = w ~/ 2;
    // The mirror hangs under the shield.
    final r = math.max(5.0, w / 20);
    final rows = math.max(2, ((depth - 14) / (r * 1.5)).floor());
    shape(
      _dark,
      mid - (r * 4.6).round(),
      12,
      mid + (r * 4.6).round(),
      15 + (rows * r * 1.5).round(),
      (x, y) => 3 + noise(x, y, 5),
      inside: (x, y) => (x - mid).abs() < r * 4.6 - (y - 12) * 0.42,
    );
    for (var row = 0; row < rows; row++) {
      final count = 5 - row;
      for (var i = 0; i < math.max(2, count); i++) {
        final cx = mid + (i - (math.max(2, count) - 1) / 2) * r * 1.76;
        final cy = 15 + r + row * r * 1.53;
        final own = hash01(row, i, seed);
        for (var y = (cy - r).floor(); y <= cy + r; y++) {
          for (var x = (cx - r).floor(); x <= cx + r; x++) {
            final dx = (x - cx).abs() / (r * 0.866);
            final dy = (y - cy).abs() / r;
            if (dx > 1 || dy + dx * 0.5 > 1) continue;
            final rim = dx > 0.84 || dy + dx * 0.5 > 0.86;
            // Every segment mirrors the sky at its own angle.
            final sweep = ((x - cx) - (y - cy)) / r;
            final tone = rim
                ? (y < cy ? 0.4 : 5.0)
                : 2 + own * 1.4 + sweep * 0.7 + (sweep.abs() < 0.16 ? -1.9 : 0);
            dot(x, y, pick(_gold, tone, x, y), solid: true);
          }
        }
      }
    }
    // The arm and the small mirror that looks back at the big one.
    final low = 17 + (rows * r * 1.53 + r * 0.4).round();
    line(mid - (r * 3).round(), 22, mid, low + 16, _dark);
    line(mid + (r * 3).round(), 22, mid, low + 16, _dark);
    shape(_gold, mid - 5, low + 14, mid + 6, low + 18, (x, y) {
      return 1 + (x - mid + 5) / 3;
    }, solid: false);
    // Five sheets of the shield, each a little shorter.
    for (var i = 4; i >= 0; i--) {
      final inset = i * math.max<int>(3, w ~/ 26);
      final int top = i * 3;
      shape(i.isEven ? _white : _steel, inset, top, w - 1 - inset, top + 3, (
        x,
        y,
      ) {
        return (y == top + 1 ? 0.2 : 2) +
            noise(x, i * 9, 9) * 3.4 +
            (x / w) * 1.4;
      });
    }
    // Pink and violet shine on the top sheet.
    for (var x = 2; x < w - 2; x++) {
      final n = noise(x, 3, 14, 8);
      if (n > 0.08) on(x, 2, n > 0.22 ? 0xFFE3A8D8 : 0xFFC7B4EE);
    }
    // The bus of the craft on the sunny side: a box, a dish and masts.
    box(_gold, mid - 14, -9, mid + 14, -1, solid: false);
    for (var x = mid - 11; x < mid + 12; x += 5) {
      line(x, -7, x, -3, _gold, thick: 1);
    }
    dish(mid + 30 < w ? mid + 26 : w - 12, -16, 8);
    line(
      mid + 30 < w ? mid + 25 : w - 13,
      -11,
      mid + 30 < w ? mid + 26 : w - 12,
      -1,
      _steel,
    );
    aerial(9, 18);
  }

  /// A six-wheeled rover with cells for a roof.
  void rover() {
    final depth = deep(0.22, 32);
    final wheel = math.max(8, w ~/ 11);
    final axle = depth + wheel;
    final spots = [wheel + 3, w ~/ 2, w - 4 - wheel];
    // Rocker arms.
    line(w ~/ 3, depth - 4, spots[0], axle, _steel, thick: 3);
    line(w ~/ 3, depth - 4, spots[1], axle, _steel, thick: 3);
    line(w * 2 ~/ 3, depth - 4, spots[2], axle, _steel, thick: 3);
    for (final cx in spots) {
      for (var dy = -wheel; dy <= wheel; dy++) {
        for (var dx = -wheel; dx <= wheel; dx++) {
          final d = math.sqrt(dx * dx + dy * dy);
          if (d > wheel + 0.3) continue;
          final angle = math.atan2(dy, dx);
          final spoke = (angle / math.pi * 5 + 10) % 1 < 0.26;
          final int color;
          if (d > wheel - 1) {
            // Cleats.
            color = (angle * wheel / 2.4).round().isEven ? _dark[6] : _steel[2];
          } else if (d > wheel - 3.6) {
            color = pick(_steel, 2.4 + (dx + dy) / wheel * 2.2, dx, dy);
          } else if (d < 2.6) {
            color = _gold[dx + dy < 0 ? 1 : 4];
          } else {
            color = spoke
                ? _steel[dx + dy < 0 ? 1 : 3]
                : (d > wheel - 4.8 ? _dark[6] : _dark[5]);
          }
          dot(cx + dx, axle + dy, color);
        }
      }
    }
    // The chassis under the roof: foil, boxes, pipes.
    final left = w ~/ 7;
    final right = w - 1 - w ~/ 9;
    shape(
      _gold,
      left,
      7,
      right,
      depth,
      (x, y) {
        return foil(x, y) + (y - 7) / depth * 2;
      },
      inside: (x, y) =>
          x - left >= (y - depth + 7) && right - x >= (y - depth + 7),
    );
    final bay = (right - left) ~/ 4;
    box(_white, left + 6, 11, left + 6 + bay, depth - 4, base: 1.3);
    for (var x = left + 9; x < left + 4 + bay; x += 3) {
      on(x, 15, _white[5]);
      on(x, 17, _white[4]);
    }
    box(_dark, left + 12 + bay, 11, left + 12 + bay * 2, depth - 4, base: 2.6);
    on(left + 16 + bay, 15, _greenLamp);
    on(left + 19 + bay, 15, _greenLamp);
    on(left + 22 + bay, 15, _redLamp);
    line(left + 16 + bay * 2, depth - 7, right - 6, depth - 7, _copper);
    line(left + 16 + bay * 2, 13, right - 6, 13, _steel);
    // The arm folded in front, with a drill.
    line(right - 2, 14, right + 8, 24, _steel, thick: 3);
    line(right + 8, 24, right + 1, 36, _steel, thick: 3);
    box(_orange, right - 3, 35, right + 6, 42, solid: false);
    line(right + 1, 43, right + 1, 49, _steel);
    // The roof.
    solar(0, 0, w - 1, 8, cell: 8);
    // The mast with its camera eyes.
    final mast = w - 1 - w ~/ 5;
    line(mast, -18, mast, -1, _white, thick: 3);
    box(_white, mast - 7, -27, mast + 10, -18, base: 1.2, solid: false);
    for (final x in [mast - 3, mast + 5]) {
      for (var dy = -2; dy <= 2; dy++) {
        for (var dx = -2; dx <= 2; dx++) {
          if (dx * dx + dy * dy > 5) continue;
          dot(
            x + dx,
            -22 + dy,
            dx + dy < -1
                ? 0xFFBFF0FF
                : (dx * dx + dy * dy > 3 ? _dark[3] : _dark[6]),
          );
        }
      }
    }
    dish(w ~/ 5, -17, 8);
    line(w ~/ 5 - 1, -12, w ~/ 5, -1, _steel);
    aerial(w ~/ 2, 13, lamp: _greenLamp);
  }

  /// A crew capsule that came back heat shield up, its parachute lost.
  void capsule() {
    final depth = deep(0.44, 60);
    final mid = (w - 1) / 2;
    double half(int y) {
      final t = (y - 11) / (depth - 11);
      return w * 0.45 - t.clamp(0.0, 1.0) * w * 0.27;
    }

    // Cords of the parachute trail from the nose.
    for (var i = 0; i < 5; i++) {
      final x = (mid - 10 + i * 5).round();
      wire(x, depth + 4, 16 + random.nextInt(14), _orange[1], _orange[4]);
    }
    // The docking ring on the nose.
    final nose = (w * 0.13).round();
    drum(
      _steel,
      (mid - nose).round(),
      depth - 1,
      (mid + nose).round(),
      depth + 5,
      band: 4,
      solid: false,
    );
    shape(_white, 0, 11, w - 1, depth, (x, y) {
      final h = half(y);
      final u = (x - mid + h) / (2 * h);
      var tone = round(u) * 0.95 + noise(x, y, 7) * 0.9;
      // Tiles, foreshortened towards both sides.
      final turn = math.asin((2 * u - 1).clamp(-1.0, 1.0)) * 7;
      if ((turn - turn.floorToDouble()) < 0.09) tone += 1.5;
      if ((y - 11) % 11 == 0) tone += 1.5;
      if ((y - 11) % 11 == 1) tone -= 0.6;
      // Scorched by the way back, more towards the shield.
      tone += math.max(0, 1 - (y - 11) / 15) * 2.4;
      return tone;
    }, inside: (x, y) => (x - mid).abs() <= half(y));
    // Windows, a hatch, thrusters.
    final eye = 11 + ((depth - 11) * 0.42).round();
    final r = math.max(4, w ~/ 22);
    box(
      _steel,
      mid.round() - r - 5,
      eye - r - 5,
      mid.round() + r + 5,
      eye + r + 5,
      base: 1.6,
    );
    porthole(mid.round(), eye, r, lit: true);
    porthole((mid - w * 0.24).round(), eye + 1, r - 1, lit: true);
    porthole((mid + w * 0.24).round(), eye + 1, r - 1, lit: false);
    for (final x in [mid - w * 0.34, mid + w * 0.33]) {
      for (final dy in const [0, 5]) {
        for (var k = 0; k < 6; k++) {
          on(
            x.round() + k ~/ 2 * 2,
            17 + dy + k % 2,
            _dark[k % 2 == 0 ? 6 : 3],
          );
        }
      }
    }
    for (var y = depth - 9; y < depth - 5; y++) {
      for (var x = (mid - half(y)).ceil() + 1; x < mid + half(y) - 1; x++) {
        on(x, y, x < mid ? _stripe : 0xFF8C2626);
      }
    }
    // The heat shield: charred blocks under a level face.
    shape(_char, 0, 0, w - 1, 12, (x, y) {
      var tone = y == 1 ? 0.6 : 2 + y * 0.28;
      if ((x + (y ~/ 4) % 2 * 4) % 9 == 0) tone += 1.6;
      if (y % 4 == 0) tone += 1;
      tone += noise(x, y, 5) * 3;
      return tone;
    }, inside: (x, y) => y <= 5 || math.min(x, w - 1 - x) >= (y - 5) * 0.8);
    // Embers still in it.
    for (var i = 0; i < w ~/ 9; i++) {
      final x = 5 + random.nextInt(w - 10);
      final y = 3 + random.nextInt(6);
      on(x, y, 0xFFFFB04A);
      on(x + 1, y, 0xFFE0561E);
    }
  }

  /// The engine bay of a great rocket: a thrust plate and its bells.
  void engines() {
    final depth = deep(0.24, 34);
    final count = w >= 120 ? 4 : 3;
    final room = (w - 12) / count;
    final mouth = (room * 0.44).floor();
    final high = math.min(36, (mouth * 2.1).round());
    for (var i = 0; i < count; i++) {
      final cx = (6 + room * (i + 0.5)).round();
      // Turbopump and pipes above every bell.
      bell(cx, depth + 5, high, math.max(3, mouth ~/ 3), mouth);
      drum(_steel, cx - 5, depth - 2, cx + 5, depth + 6, band: 4, solid: false);
      line(cx - 9, depth - 2, cx - 5, depth + 9, _copper);
      line(cx + 9, depth - 2, cx + 6, depth + 9, _steel);
    }
    // The skirt, with stringers all round it.
    shape(_white, 3, 7, w - 4, depth, (x, y) {
      final u = (x - 3) / (w - 7);
      var tone = round(u) * 0.8 + 0.4 + noise(x, y, 7) * 0.9;
      final i = (x - 3) % 7;
      if (i == 0) tone += 1.7;
      if (i == 1) tone -= 0.8;
      if ((y - 7) % 12 == 0) tone += 1.6;
      return tone + math.max(0, (y - depth + 9) / 9) * 2;
    });
    // Black and white blocks for the cameras to follow it by.
    final block = w ~/ 6;
    for (var i = 0; i < 2; i++) {
      final from = w ~/ 5 + i * block * 2;
      for (var x = from; x < from + block; x++) {
        for (var y = 9; y < depth - 6; y++) {
          on(x, y, pick(_dark, 2 + (x - from) / block * 2, x, y));
        }
      }
    }
    box(_dark, w - w ~/ 5, 11, w - w ~/ 5 + 13, depth - 8, base: 2.4);
    on(w - w ~/ 5 + 4, 15, _redLamp);
    on(w - w ~/ 5 + 8, 15, _greenLamp);
    deck(_steel, 9);
    // Torn fuel lines on top.
    for (final x in [w ~/ 6, w ~/ 6 + 13, w - w ~/ 5]) {
      drum(_copper, x, -9, x + 7, -1, band: 4, solid: false);
      for (var k = 1; k < 7; k++) {
        dot(x + k, -9, _dark[k < 4 ? 6 : 4]);
        if (k.isEven) dot(x + k, -10 - k % 3, _copper[2]);
      }
    }
    aerial(w ~/ 2, 16);
  }

  /// A rocket stage torn open: skin, ribs, and the tank inside.
  void stage() {
    final depth = deep(0.4, 56);
    final torn = (w * 0.6).round();
    // Inside: dark, with round frames and an orange tank.
    shape(_dark, torn - 6, 0, w - 1, depth, (x, y) {
      return 4.4 + noise(x, y, 6);
    });
    shape(
      _orange,
      torn - 10,
      8,
      w - 8,
      depth - 8,
      (x, y) {
        final v = (y - 8) / (depth - 16);
        var tone = round(v) + noise(x, y, 5) * 1.5;
        if ((x - torn) % 12 == 0) tone += 1.3;
        return tone;
      },
      inside: (x, y) {
        final u = (x - (w - 8 - depth * 0.3)) / (depth * 0.3);
        final v = (y - depth / 2) / (depth / 2 - 8);
        return u <= 0 || u * u + v * v <= 1;
      },
    );
    for (var x = torn + 6; x < w - 1; x += 13) {
      for (var y = 1; y < depth; y++) {
        dot(x, y, _steel[y < depth * 0.4 ? 1 : 3], solid: true);
        dot(x + 1, y, _steel[y < depth * 0.4 ? 3 : 5], solid: true);
        dot(x + 2, y, _dark[6], solid: true);
      }
    }
    // The skin that is left, its edge ragged and burnt.
    int rag(int y) =>
        torn + (noise(y, 2, 4, 6) * 22).round() + (y % 7 < 2 ? 3 : 0);
    tube(_white, 0, 0, torn - 14, depth, panel: 20);
    for (var y = 0; y <= depth; y++) {
      final end = rag(y);
      for (var x = torn - 15; x <= end; x++) {
        final v = y / depth;
        final near = end - x;
        dot(
          x,
          y,
          y == 0 || y == depth || near == 0
              ? _white[7]
              : near < 3
              ? _dark[near + 1]
              : pick(
                  _white,
                  round(v) + noise(x, y, 7) + math.max(0, 6 - near) * 0.5,
                  x,
                  y,
                ),
          solid: true,
        );
      }
    }
    // Colours of the rocket: a broad band and a stripe.
    for (var y = 2; y < depth - 1; y++) {
      final v = y / depth;
      for (var x = 14; x < 25; x++) {
        on(x, y, pick(_orange, round(v) + 0.6, x, y));
      }
      for (var x = 28; x < 31; x++) {
        on(x, y, pick(_dark, round(v) * 0.6 + 1.6, x, y));
      }
    }
    // The interstage ring at the whole end.
    tube(_dark, 0, 0, 8, depth, panel: 4);
    // Stencils.
    for (var k = 0; k < 5; k++) {
      final x = 36 + k * 5;
      if (x > torn - 22) break;
      for (var y = 0; y < 5; y++) {
        if (hash01(k, y, seed) < 0.62) on(x, depth ~/ 2 + 6 + y, _navy);
        if (hash01(k, y, seed + 1) < 0.62) on(x + 1, depth ~/ 2 + 6 + y, _navy);
        if (hash01(k, y, seed + 2) < 0.5) on(x + 2, depth ~/ 2 + 6 + y, _navy);
      }
    }
    // The top keel runs the whole length, level.
    deck(_steel, 6, marks: false);
    wire(w - 9, depth, 14 + random.nextInt(12), _copper[1], _copper[4]);
    wire(w - 22, depth, 10 + random.nextInt(12), 0xFFE2564A, 0xFF8E2A2A);
    wire(torn + 2, depth, 8 + random.nextInt(8), _steel[1], _steel[4]);
    // Strips of skin float off above it.
    for (var i = 0; i < 4; i++) {
      final x = torn + random.nextInt(math.max(1, w - torn - 8));
      final y = -6 - random.nextInt(14);
      for (var k = 0; k < 4 + random.nextInt(4); k++) {
        dot(x + k, y + k ~/ 2, _white[1]);
        dot(x + k, y + k ~/ 2 + 1, _white[4]);
      }
    }
  }

  /// A small rocket slung whole beneath a cargo truss.
  void rocket() {
    final body = deep(0.27, 38);
    const hang = 16;
    final low = hang + body;
    final tail = (w * 0.16).round();
    final shoulder = (w * 0.68).round();
    // The bell and its fins, at the left.
    shape(
      _copper,
      2,
      hang + 2,
      tail,
      low - 2,
      (x, y) {
        final v = (y - hang - 2) / (body - 4);
        return round(v) + ((x - 2) % 5 == 0 ? -1.3 : 0) + (x < 6 ? 1.6 : 0);
      },
      inside: (x, y) {
        final half = body * 0.44 - (x - 2) / tail * body * 0.2;
        return (y - hang - body / 2).abs() <= half;
      },
    );
    for (final up in const [true, false]) {
      shape(
        _orange,
        tail - 4,
        up ? hang - 3 : low - 1,
        tail + body,
        up ? hang + 1 : low + 12,
        (x, y) => (up ? 1.4 : 3) + (x - tail) / body * 1.4,
        inside: (x, y) {
          final out = up ? hang + 1 - y : y - low + 1;
          return x >= tail - 4 + out * 0.2 && x <= tail + body - out * 2.4;
        },
        solid: false,
      );
    }
    tube(_white, tail - 2, hang, shoulder, low, panel: 21);
    // The nose, an ogive.
    shape(
      _orange,
      shoulder,
      hang,
      w - 3,
      low,
      (x, y) {
        final t = (x - shoulder) / (w - 3 - shoulder);
        final half = body / 2 * math.sqrt(math.max(0.01, 1 - t * t));
        final v = (y - hang - body / 2 + half) / (2 * half);
        return round(v.clamp(0.0, 1.0)) + noise(x, y, 6) * 0.8;
      },
      inside: (x, y) {
        final t = (x - shoulder) / (w - 3 - shoulder);
        return (y - hang - body / 2).abs() <=
            body / 2 * math.sqrt(math.max(0, 1 - t * t));
      },
    );
    for (var y = hang + 2; y < low - 1; y++) {
      final v = (y - hang) / body;
      for (final (from, wide, ramp) in [
        (shoulder - 5, 4, _dark),
        (tail + 6, 7, _orange),
        (tail + 15, 3, _dark),
      ]) {
        for (var x = from; x < from + wide; x++) {
          on(x, y, pick(ramp, round(v) * 0.8 + 0.9, x, y));
        }
      }
    }
    final r = math.max(4, body ~/ 7);
    final cy = hang + (body * 0.45).round();
    for (var i = 0; i < 3; i++) {
      final x = shoulder - 13 - r - i * (r * 2 + 9);
      if (x < tail + 24) break;
      porthole(x, cy, r, lit: i != 1);
    }
    // Slings.
    for (final x in [tail + 28, shoulder - 9]) {
      for (var y = 10; y < hang + 2; y++) {
        dot(x, y, _steel[1], solid: true);
        dot(x + 1, y, _steel[4], solid: true);
      }
    }
    // The truss: chords, posts and crossed braces.
    for (var x = 2; x < w - 2; x++) {
      final i = x % 14;
      for (var y = 5; y < 10; y++) {
        final k = y - 5;
        final brace =
            (i - k * 2.6).abs() < 1.2 || (14 - i - k * 2.6).abs() < 1.2;
        if (brace) dot(x, y, _steel[k < 2 ? 1 : 3], solid: true);
      }
    }
    box(_steel, 0, 9, w - 1, 12);
    deck(_steel, 5, marks: false);
    for (var x = 6; x + 4 < w; x += 22) {
      dot(x, 3, _warmLight, solid: true);
      dot(x + 1, 3, _warm, solid: true);
    }
    aerial(8, 16);
    aerial(w - 10, 12, lamp: _greenLamp);
  }
}
