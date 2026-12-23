import 'dart:math' as math;

import 'noise.dart';
import 'sky_pixels.dart' show bayer;

/// What floats over the Moon for the ball to jump on: machines left there
/// and things flung off the two Earths. All of them have a level top.
enum MoonObject {
  lander,
  satellite,
  station,
  saucer,
  metro,
  street,
  piano,
  books,
  bathtub,
}

/// The object an island of this [seed] is over the Moon.
MoonObject moonObjectOf(int seed) =>
    MoonObject.values[seed % MoonObject.values.length];

typedef PutPixel = void Function(
  int x,
  int y,
  int color, {
  required bool solid,
});

/// Paints [object], [w] pixels wide: column 0 is its left end and row 0 its
/// top, where the ball rests. The pixels the ball bounces off are put as
/// solid; wires, legs, lamps and the like are not.
void paintMoonObject(
  MoonObject object, {
  required int w,
  required math.Random random,
  required PutPixel put,
}) {
  final o = _Painter(w, random, put);
  switch (object) {
    case MoonObject.lander:
      o.lander();
    case MoonObject.satellite:
      o.satellite();
    case MoonObject.station:
      o.station();
    case MoonObject.saucer:
      o.saucer();
    case MoonObject.metro:
      o.metro();
    case MoonObject.street:
      o.street();
    case MoonObject.piano:
      o.piano();
    case MoonObject.books:
      o.books();
    case MoonObject.bathtub:
      o.bathtub();
  }
}

// Ramps, lightest first; the last tone is the outline.
const _white = [
  0xFFFFFFFF,
  0xFFE3E6EC,
  0xFFBFC4D0,
  0xFF969CAC,
  0xFF6B7182,
  0xFF20232E,
];
const _steel = [
  0xFFD5DAE2,
  0xFFA7AEBB,
  0xFF7C8494,
  0xFF59606F,
  0xFF3D4350,
  0xFF171A22,
];
const _gold = [
  0xFFFFF1B0,
  0xFFFFD257,
  0xFFE3A02C,
  0xFFB06F1C,
  0xFF774415,
  0xFF331A0C,
];
const _panel = [
  0xFF9CC7FF,
  0xFF4F86E0,
  0xFF2F5CB8,
  0xFF22438E,
  0xFF182F68,
  0xFF0B1430,
];
const _red = [
  0xFFFF9C82,
  0xFFE8503E,
  0xFFC02F30,
  0xFF8E2029,
  0xFF5E1621,
  0xFF260A12,
];
const _green = [
  0xFFB9F2A4,
  0xFF63C46A,
  0xFF36944F,
  0xFF236A40,
  0xFF174A32,
  0xFF081D15,
];
const _blue = [
  0xFFA9E4FF,
  0xFF4BB0E8,
  0xFF2A7FC4,
  0xFF1E5A98,
  0xFF163F6E,
  0xFF081A30,
];
const _black = [
  0xFFC9CEDC,
  0xFF6A6F82,
  0xFF3A3D4C,
  0xFF252733,
  0xFF181A23,
  0xFF08090D,
];
const _earth = [
  0xFFB98458,
  0xFF92613E,
  0xFF744A31,
  0xFF5A3827,
  0xFF42291E,
  0xFF1D110D,
];
const _asphalt = [
  0xFF8E919B,
  0xFF6C6F7A,
  0xFF555862,
  0xFF44464F,
  0xFF33353D,
  0xFF16171C,
];
const _wood = [
  0xFFE9B679,
  0xFFC78748,
  0xFFA0652F,
  0xFF7A4822,
  0xFF573118,
  0xFF25130A,
];
const _paper = [
  0xFFFFFBEA,
  0xFFF1E6C8,
  0xFFD8C8A2,
  0xFFB5A37E,
  0xFF8C7B5C,
  0xFF3A2F20,
];
const _enamel = [
  0xFFFFFFFF,
  0xFFF0F6FA,
  0xFFCFDDE8,
  0xFFA3B7C9,
  0xFF768BA2,
  0xFF26323F,
];

const _lampLight = 0xFFFFF3B8;
const _lamp = 0xFFFFC94E;
const _glass = [0xFFDDFBFF, 0xFF8FE4F2, 0xFF4FB4CC, 0xFF2B7A96];

class _Painter {
  _Painter(this.w, this.random, this.put);

  final int w;
  final math.Random random;
  final PutPixel put;

  /// How far down an object of this width goes.
  int deep(double share, int most) =>
      (w * share).round().clamp(8, most).toInt();

  void dot(int x, int y, int color, {bool solid = false}) =>
      put(x, y, color, solid: solid);

  /// Fills the pixels from ([left], [top]) to ([right], [bottom]) that are
  /// [inside], shaded by [tone] (0 lightest) and outlined.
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
        put(
          x,
          y,
          edge
              ? ramp.last
              : ramp[(tone(x, y) + (bayer(x + 64, y + 64) - 0.5) * 0.55)
                    .round()
                    .clamp(0, ramp.length - 2)],
          solid: solid,
        );
      }
    }
  }

  /// A plain box, lit along its top and left and shaded below.
  void box(
    List<int> ramp,
    int left,
    int top,
    int right,
    int bottom, {
    bool solid = true,
    double base = 1.8,
    int round = 0,
  }) => shape(
    ramp,
    left,
    top,
    right,
    bottom,
    (x, y) {
      final v = (y - top) / math.max(1, bottom - top);
      if (y == top + 1) return base - 1.6;
      if (x == left + 1) return base - 1;
      if (y == bottom - 1) return base + 1.6;
      if (x == right - 1) return base + 1.1;
      return base - 0.5 + v * 1.3;
    },
    inside: round == 0
        ? null
        : (x, y) {
            final dx = math.max(left + round - x, x - (right - round));
            final dy = math.max(top + round - y, y - (bottom - round));
            return dx <= 0 || dy <= 0 || dx + dy <= round;
          },
    solid: solid,
  );

  void line(int x0, int y0, int x1, int y1, int color, {int? shade}) {
    final steps = math.max((x1 - x0).abs(), (y1 - y0).abs());
    for (var i = 0; i <= steps; i++) {
      final t = steps == 0 ? 0.0 : i / steps;
      final x = (x0 + (x1 - x0) * t).round();
      final y = (y0 + (y1 - y0) * t).round();
      dot(x, y, color);
      if (shade != null) dot(x + 1, y, shade);
    }
  }

  /// A wire hanging from ([x], [y]), some with a spark at the end.
  void wire(int x, int y, int length, int color) {
    var cx = x;
    for (var k = 0; k < length; k++) {
      if (k > 1 && random.nextDouble() < 0.28) {
        cx += random.nextBool() ? 1 : -1;
      }
      dot(cx, y + k, color);
    }
    if (random.nextBool()) {
      dot(cx, y + length, _lampLight);
      dot(cx + 1, y + length + 1, _lamp);
      dot(cx - 1, y + length + 1, _lamp);
    }
  }

  // ── machines ────────────────────────────────────────────────────────────

  /// The lower half of a landing craft: a deck over a body wrapped in
  /// crumpled gold foil, with an engine bell and four legs.
  void lander() {
    final depth = deep(0.4, 28);
    final inset = (w * 0.14).round();
    final left = inset;
    final right = w - 1 - inset;
    final seed = random.nextInt(1 << 16);
    // The legs, behind the body.
    for (final side in const [-1, 1]) {
      final hip = side < 0 ? left + 2 : right - 2;
      final foot = side < 0 ? 1 : w - 2;
      final sole = depth + 9;
      line(hip, 6, foot, sole, _steel[1], shade: _steel[3]);
      line(hip, depth - 4, foot, sole - 4, _steel[2]);
      for (var k = -3; k <= 3; k++) {
        dot(foot + k, sole + 1, _gold[1]);
        dot(foot + k, sole + 2, _gold[3]);
      }
    }
    // The bell of the engine.
    final middle = w ~/ 2;
    final bell = math.max(3, w ~/ 11);
    shape(
      _black,
      middle - bell - 2,
      depth - 2,
      middle + bell + 2,
      depth + 6,
      (x, y) => 1.2 + (x - middle + bell) / bell * 1.2,
      inside: (x, y) => (x - middle).abs() <= bell - 1 + (y - depth) ~/ 2,
      solid: false,
    );
    // Foil: creases catch the light every which way.
    final cut = math.max(3, w ~/ 10);
    shape(
      _gold,
      left,
      4,
      right,
      depth,
      (x, y) {
        final crease =
            smoothNoise(
              (x + y) / 3.2,
              (x - y) / 5 + 40,
              period: 999,
              seed: seed,
            ) -
            0.5;
        final fold = smoothNoise(x / 2.1, y / 2.1, period: 999, seed: seed + 1);
        return 2 + crease * 4.6 + (fold - 0.5) * 2 + (y - 4) / depth * 1.3;
      },
      inside: (x, y) {
        final low = y - (depth - cut);
        return low <= 0 || (x - left >= low && right - x >= low);
      },
    );
    // Panels over the foil: a hatch, a plaque and stowage.
    final panel = math.max(4, w ~/ 7);
    box(_black, left + 3, 7, left + 3 + panel, 7 + panel);
    box(_white, right - 4 - panel, 7, right - 4, 5 + panel);
    dot(right - 2 - panel, 9, _red[1], solid: true);
    dot(right - 1 - panel, 9, _blue[1], solid: true);
    // The ladder.
    for (var y = 6; y < depth + 6; y++) {
      dot(middle - 3, y, _white[2], solid: y <= depth - 1);
      dot(middle + 2, y, _white[4], solid: y <= depth - 1);
      if (y % 3 == 0) {
        for (var x = middle - 2; x < middle + 2; x++) {
          dot(x, y, _white[1], solid: y <= depth - 1);
        }
      }
    }
    // The deck the ball lands on.
    box(_steel, 0, 0, w - 1, 5, base: 1.6);
    for (var x = 4; x < w - 3; x += 6) {
      dot(x, 3, _steel[4], solid: true);
    }
    // A dish and an aerial on the deck.
    line(4, -1, 4, -6, _steel[1]);
    for (final (x, y, c) in const [
      (2, -9, 0), (3, -8, 1), (4, -7, 1), (5, -6, 2), (6, -6, 3), //
      (3, -10, 0), (5, -8, 0), (7, -7, 3), (6, -9, 4),
    ]) {
      dot(x, y, _white[c]);
    }
    line(w - 5, -1, w - 5, -11, _steel[2]);
    dot(w - 5, -12, _red[1]);
  }

  /// A satellite: solar panels to both sides of a foil box with a dish.
  void satellite() {
    final body = math.max(10, (w * 0.3).round());
    final left = (w - body) ~/ 2;
    final right = left + body - 1;
    final depth = deep(0.34, 26);
    // The dish hangs under the box.
    final middle = w ~/ 2;
    final reach = math.max(5, w ~/ 6);
    line(middle, depth, middle, depth + 5, _steel[2], shade: _steel[4]);
    shape(
      _white,
      middle - reach,
      depth + 4,
      middle + reach,
      depth + 4 + reach ~/ 2 + 1,
      (x, y) => 1.6 + (x - middle) / reach * 1.8,
      inside: (x, y) {
        final u = (x - middle) / (reach + 0.4);
        final v = (y - depth - 4) / (reach / 2 + 1);
        return u * u + (1 - v) * (1 - v) <= 1;
      },
      solid: false,
    );
    line(middle, depth + 6, middle, depth + 8 + reach ~/ 2, _steel[1]);
    dot(middle, depth + 9 + reach ~/ 2, _red[1]);
    // The panels: cells of dark blue glass in a white frame.
    for (final (from, to) in [(0, left - 3), (right + 3, w - 1)]) {
      shape(_panel, from, 0, to, 8, (x, y) {
        final cell = (x - from) % 5 == 0 || y == 4;
        if (cell) return 0.4;
        return 2.2 + ((x - from) % 5 + y % 4) * 0.35 - (x + y) % 9 * 0.12;
      });
      for (var x = from; x <= to; x++) {
        dot(x, 0, _white[1], solid: true);
        dot(x, 8, _white[3], solid: true);
      }
    }
    // Hinges.
    for (final x in [left - 2, left - 1, right + 1, right + 2]) {
      for (var y = 0; y < 6; y++) {
        dot(x, y, y == 0 ? _steel[0] : _steel[2 + y % 2], solid: true);
      }
    }
    final seed = random.nextInt(1 << 16);
    shape(
      _gold,
      left,
      0,
      right,
      depth,
      (x, y) =>
          1.7 +
          (smoothNoise(x / 2.6, y / 3.4, period: 999, seed: seed) - 0.5) * 3.6 +
          (x - left) / body,
    );
    for (var x = left; x <= right; x++) {
      dot(x, 0, _white[1], solid: true);
    }
    box(_black, left + 2, 4, right - 2, 4 + depth ~/ 3);
    // Lights and a lens.
    dot(left + 4, 6, _green[1], solid: true);
    dot(left + 6, 6, _red[1], solid: true);
    dot(right - 4, 6, _glass[1], solid: true);
    dot(right - 5, 6, _glass[2], solid: true);
    line(right - 1, -1, right + 3, -9, _steel[1]);
    dot(right + 3, -10, _lamp);
  }

  /// A cabin of a space station with lit windows and handrails.
  void station() {
    final depth = deep(0.36, 27);
    final cap = math.max(4, w ~/ 9);
    double barrel(int y) {
      final v = y / depth;
      return v < 0.12 ? 0.6 : (v < 0.3 ? 0.2 : 0.4 + v * 3.4);
    }

    // The ends, where the next cabins were torn off.
    box(_steel, 0, 3, cap + 2, depth - 3, base: 2.4);
    box(_steel, w - cap - 3, 3, w - 1, depth - 3, base: 2.8);
    shape(_white, cap, 0, w - 1 - cap, depth, (x, y) {
      // Hoops round the barrel.
      final hoop = (x - cap) % 13;
      if (hoop == 0) return barrel(y) + 1.6;
      if (hoop == 1) return barrel(y) - 0.8;
      return barrel(y);
    });
    // Walkways level the top out over both ends.
    box(_steel, 0, 0, cap + 1, 4, base: 1.4);
    box(_steel, w - cap - 2, 0, w - 1, 4, base: 1.6);
    // Windows, some with someone's light on.
    final size = math.max(4, depth ~/ 4);
    for (var x = cap + 4; x + size < w - cap - 3; x += size + 5) {
      final lit = random.nextDouble() < 0.7;
      shape(
        lit
            ? const [
                _lampLight,
                _lampLight,
                _lamp,
                0xFFE09030,
                0xFFB46A22,
                0xFF20232E,
              ]
            : const [
                0xFF8FE4F2,
                0xFF3A6C8C,
                0xFF24465F,
                0xFF183044,
                0xFF10202E,
                0xFF20232E,
              ],
        x,
        depth ~/ 3,
        x + size,
        depth ~/ 3 + size,
        (px, py) => 0.4 + (px - x + py - depth ~/ 3) / size * 1.5,
        inside: (px, py) {
          final corner =
              (px == x || px == x + size) &&
              (py == depth ~/ 3 || py == depth ~/ 3 + size);
          return !corner;
        },
      );
    }
    // A red stripe and stencilled dashes under the windows.
    for (var x = cap + 1; x < w - 1 - cap; x++) {
      dot(x, depth - depth ~/ 4, _red[2], solid: true);
      if (x % 7 < 3) dot(x, depth - depth ~/ 4 + 2, _white[4], solid: true);
    }
    // Handrails above, a radiator and loose cables below.
    for (var x = cap + 2; x < w - cap - 2; x++) {
      final k = (x - cap - 2) % 11;
      if (k == 0 || k == 5) dot(x, -1, _gold[2]);
      if (k <= 5) dot(x, -2, _gold[1]);
    }
    for (var x = w ~/ 3; x < w * 2 ~/ 3; x++) {
      for (var y = depth + 1; y < depth + 6; y++) {
        dot(x, y, y == depth + 5 || x % 4 == 0 ? _white[4] : _white[1]);
      }
    }
    wire(2, depth - 2, 7 + random.nextInt(6), _red[2]);
    wire(4, depth - 2, 5 + random.nextInt(8), _steel[3]);
    wire(w - 3, depth - 2, 6 + random.nextInt(8), _blue[2]);
  }

  /// A flying saucer drifting upside down, its pilot still at the wheel.
  void saucer() {
    final middle = (w - 1) / 2;
    final hull = math.max(8, (w * 0.17).round());
    final dome = math.max(6, (w * 0.19).round());
    // The glass dome and the pilot hanging in it.
    final wide = w * 0.27;
    bool inDome(int x, int y) {
      final u = (x - middle) / wide;
      final v = (y - hull + 2) / (dome + 2);
      return v >= 0 && u * u + v * v <= 1;
    }

    shape(
      const [
        0xFFB6F4FF,
        0xFF5FA9C4,
        0xFF356E8E,
        0xFF26526F,
        0xFF1B3C55,
        0xFFBDEFFF,
      ],
      (middle - wide).floor(),
      hull - 2,
      (middle + wide).ceil(),
      hull + dome,
      (x, y) => 2.4 + (x - middle) / wide * 1.2,
      inside: inDome,
    );
    final mx = middle.round();
    final head = math.max(2, dome ~/ 3);
    for (var dy = -head; dy <= head; dy++) {
      for (var dx = -head - 1; dx <= head + 1; dx++) {
        final r = dx * dx / ((head + 1) * (head + 1)) + dy * dy / (head * head);
        if (r > 1.05) continue;
        dot(
          mx + dx,
          hull + head + 1 + dy,
          _green[dx < 0 ? 0 : (dx == 0 ? 1 : 2)],
          solid: true,
        );
      }
    }
    // Three eyes, one of them shut.
    dot(mx - 2, hull + head + 1, _black[5], solid: true);
    dot(mx, hull + head + 2, _black[5], solid: true);
    dot(mx + 2, hull + head + 1, _green[4], solid: true);
    // The hull, a flat-topped lens of steel.
    shape(
      _steel,
      0,
      0,
      w - 1,
      hull,
      (x, y) {
        final u = (x - middle) / middle;
        final rib = (math.asin(u.clamp(-1.0, 1.0)) * 9).abs() % 1 < 0.14;
        return 1.1 + u * 1.3 + y / hull * 1.4 + (rib ? 1.2 : 0);
      },
      inside: (x, y) {
        final u = ((x - middle) / (middle + 0.5)).abs();
        final v = (y - 3) / (hull - 2.5);
        return y <= 4 || u * u * u + math.max(0.0, v) * math.max(0, v) <= 1;
      },
    );
    // Violet trim and a row of lamps.
    for (var x = 1; x < w - 1; x++) {
      dot(x, 1, const [0xFFE2C6FF, 0xFFB484F0][x % 9 < 5 ? 0 : 1], solid: true);
      dot(x, 2, 0xFF7A48C2, solid: true);
      dot(x, 4, _steel[4], solid: true);
    }
    for (var x = 4; x < w - 4; x += 7) {
      final c = const [_lamp, 0xFFFF6A5E, 0xFF6CF0C0][(x ~/ 7) % 3];
      dot(x, 5, c, solid: true);
      dot(x + 1, 5, c, solid: true);
      dot(x, 6, _lampLight, solid: true);
      dot(x + 1, 6, c, solid: true);
    }
    // Smoke from a broken engine.
    for (var k = 0; k < 8; k++) {
      final x = w - 7 + random.nextInt(4);
      dot(x, hull - 2 + k * 2, _asphalt[1 + k ~/ 3]);
      if (k < 5) dot(x + 1, hull - 1 + k * 2, _asphalt[2 + k ~/ 3]);
    }
  }

  // ── flung off the Earths ────────────────────────────────────────────────

  /// A metro carriage torn out of its tunnel, the lights still on.
  void metro() {
    final depth = deep(0.38, 27);
    final paint = random.nextBool() ? _blue : _green;
    // Bogies.
    for (final at in [w ~/ 5, w - 1 - w ~/ 5]) {
      box(_black, at - 6, depth - 1, at + 6, depth + 3, solid: false);
      for (final wheel in [at - 4, at + 4]) {
        shape(
          _steel,
          wheel - 3,
          depth,
          wheel + 3,
          depth + 6,
          (x, y) => 1.4 + (x - wheel + y - depth) * 0.25,
          inside: (x, y) {
            final dx = x - wheel;
            final dy = y - depth - 3;
            return dx * dx + dy * dy <= 11;
          },
          solid: false,
        );
      }
    }
    box(paint, 0, 0, w - 1, depth, round: 2, base: 1.7);
    // The roof and a cream band round the windows.
    for (var x = 1; x < w - 1; x++) {
      dot(x, 1, _white[0], solid: true);
      dot(x, 2, _white[2], solid: true);
      dot(x, 3, _white[4], solid: true);
    }
    final top = 5;
    final sill = top + math.max<int>(5, depth ~/ 2 - 1);
    for (var x = 1; x < w - 1; x++) {
      for (var y = top - 1; y <= sill + 1; y++) {
        dot(x, y, _paper[y == sill + 1 ? 3 : 1], solid: true);
      }
      dot(x, sill + 3, _paper[0], solid: true);
    }
    // Doors and windows by turns.
    var x = 3;
    var door = false;
    while (x + 6 < w - 1) {
      final wide = door ? 6 : 8;
      if (x + wide >= w - 2) break;
      if (door) {
        box(paint, x, top - 1, x + wide, depth - 1, base: 1.2);
        for (var y = top + 1; y < sill; y++) {
          for (final dx in const [2, 4]) {
            dot(x + dx, y, _glass[y < top + 3 ? 0 : 1], solid: true);
          }
          dot(x + 3, y, paint[4], solid: true);
        }
      } else {
        final lit = random.nextDouble() < 0.75;
        for (var y = top; y <= sill; y++) {
          for (var k = 0; k <= wide; k++) {
            final edge = y == top || y == sill || k == 0 || k == wide;
            final streak = (k + y) % 9 < 2;
            dot(
              x + k,
              y,
              edge
                  ? _black[4]
                  : lit
                  ? (streak ? _lampLight : _lamp)
                  : (streak ? _glass[2] : _black[2]),
              solid: true,
            );
          }
        }
        // Someone left a scarf, a bag or themselves on the seat.
        if (lit && random.nextBool()) {
          final at = x + 3 + random.nextInt(3);
          for (var y = sill - 3; y < sill; y++) {
            dot(at, y, _black[3], solid: true);
            dot(at + 1, y, _black[3], solid: true);
          }
          dot(at, sill - 4, _black[2], solid: true);
        }
      }
      x += wide + 2;
      door = !door;
    }
    // One end is torn open, with cables out of it.
    for (var y = 4; y < depth; y++) {
      final bite = 1 + (hash01(y, w) * 3).floor();
      for (var k = 0; k <= bite; k++) {
        dot(w - 1 - k, y, k == bite ? _lamp : _black[5], solid: true);
      }
    }
    wire(w - 2, depth - 3, 8 + random.nextInt(6), _red[1]);
    wire(w - 4, depth, 6 + random.nextInt(7), _steel[2]);
  }

  /// A piece of a city street with everything that runs beneath it.
  void street() {
    final depth = deep(0.42, 30);
    final seed = random.nextInt(1 << 16);
    final peak = 0.35 + random.nextDouble() * 0.3;
    int under(int x) {
      final u = x / (w - 1);
      final t = u < peak ? u / peak : (1 - u) / (1 - peak);
      final f = 1 - math.pow(1 - t, 1.9);
      return 7 +
          ((depth - 7) * f +
                  (smoothNoise(x / 3.5, 1, period: 999, seed: seed) - 0.5) * 5)
              .round()
              .clamp(0, depth - 7);
    }

    shape(_earth, 0, 0, w - 1, depth, (x, y) {
      final below = under(x) - y;
      final grain = smoothNoise(x / 2.2, y / 2.2, period: 999, seed: seed + 1);
      return 2.7 +
          (grain - 0.5) * 3.2 +
          (below < 3 ? -1.4 : 0) +
          (y < 10 ? 1 : 0);
    }, inside: (x, y) => y <= under(x));
    // Stones and bones in the soil.
    for (var i = 0; i < w ~/ 9; i++) {
      final x = 5 + random.nextInt(math.max(1, w - 12));
      final y = 10 + random.nextInt(math.max(1, depth - 10));
      if (y + 2 >= under(x) || y + 2 >= under(x + 2)) continue;
      dot(x, y, _steel[1], solid: true);
      dot(x + 1, y, _steel[2], solid: true);
      dot(x, y + 1, _steel[3], solid: true);
      dot(x + 1, y + 1, _steel[4], solid: true);
    }
    // A water main cut through, and bricks of a drain.
    final pipe = 13;
    for (var x = 2; x < w - 2; x++) {
      if (pipe + 3 >= under(x)) continue;
      for (var k = 0; k < 4; k++) {
        final joint = x % 12 < 2;
        dot(
          x,
          pipe + k,
          joint ? _green[k] : _green[(k + 1).clamp(1, 4)],
          solid: true,
        );
      }
    }
    // Asphalt with a white line, and a kerb at one end.
    for (var x = 0; x < w; x++) {
      for (var y = 0; y < 7; y++) {
        final kerb = x < w ~/ 4;
        final grit = hash01(x, y, seed);
        final int color;
        if (x == 0 || x == w - 1) {
          color = _asphalt.last;
        } else if (y == 0) {
          color = kerb ? _white[1] : _asphalt[0];
        } else if (kerb) {
          color = y > 4 || x % 8 == 0 ? _white[4] : _white[2];
        } else if (y == 1 && x % 12 > 4) {
          color = _white[0];
        } else if (y == 6) {
          color = _asphalt[4];
        } else {
          color = _asphalt[grit < 0.2 ? 1 : (grit > 0.8 ? 3 : 2)];
        }
        dot(x, y, color, solid: true);
      }
    }
    // Cables and roots under it.
    wire(w ~/ 3, under(w ~/ 3) + 1, 6 + random.nextInt(6), _wood[2]);
    wire(w ~/ 2, under(w ~/ 2) + 1, 8 + random.nextInt(6), _red[2]);
    wire(w * 3 ~/ 4, under(w * 3 ~/ 4) + 1, 5 + random.nextInt(6), _wood[3]);
    // A lamp still lit, and a hydrant.
    final post = math.max(3, w ~/ 9);
    line(post, -1, post, -13, _black[2], shade: _black[4]);
    line(post, -14, post + 5, -14, _black[2]);
    for (var k = 4; k < 8; k++) {
      dot(post + k, -13, _lampLight);
      if (k > 4 && k < 7) dot(post + k, -12, _lamp);
    }
    final hydrant = w - 1 - math.max<int>(4, w ~/ 8);
    for (var y = -6; y < 0; y++) {
      dot(hydrant, y, _red[y == -6 ? 0 : 1]);
      dot(hydrant + 1, y, _red[2]);
      dot(hydrant + 2, y, _red[3]);
    }
    dot(hydrant - 1, -4, _red[1]);
    dot(hydrant + 3, -4, _red[4]);
    dot(hydrant + 1, -7, _red[1]);
  }

  /// A concert grand, its lid down and its candles still burning.
  void piano() {
    final depth = deep(0.3, 21);
    final keys = (w * 0.3).round();
    // Legs with brass casters.
    for (final x in [keys ~/ 2, w * 3 ~/ 5, w - 6]) {
      for (var y = depth - 2; y < depth + 11; y++) {
        final thick = y < depth + 3 ? 2 : 1;
        for (var k = -thick; k <= thick; k++) {
          dot(x + k, y, _black[k == -thick ? 1 : (k == thick ? 5 : 3)]);
        }
      }
      dot(x - 1, depth + 11, _gold[1]);
      dot(x, depth + 11, _gold[1]);
      dot(x + 1, depth + 11, _gold[3]);
    }
    // Pedals.
    final lyre = w * 2 ~/ 5;
    line(lyre, depth, lyre, depth + 7, _black[2], shade: _black[4]);
    for (final k in const [-2, 0, 2]) {
      dot(lyre + k, depth + 8, _gold[1]);
    }
    // The case, glossy: a long reflection runs along it.
    shape(
      _black,
      0,
      3,
      w - 1,
      depth,
      (x, y) {
        final v = (y - 3) / (depth - 3);
        final shine = (v - 0.3 - math.sin(x / w * 5) * 0.08).abs();
        return shine < 0.07 ? 0.7 : (shine < 0.14 ? 1.7 : 2.6 + v);
      },
      inside: (x, y) {
        // The tail curves up to the right.
        final u = (x - w * 0.62) / (w * 0.38);
        return u <= 0 || y - 3 <= (depth - 3) * (1 - 0.45 * u * u);
      },
    );
    // The keyboard.
    final row = depth ~/ 2 - 1;
    for (var x = 2; x < keys; x++) {
      for (var y = row; y < row + 6; y++) {
        final black = y < row + 3 && const [1, 3, 7, 9, 11].contains(x % 14);
        dot(
          x,
          y,
          black
              ? _black[5]
              : (x.isEven ? _paper[0] : (y == row + 5 ? _paper[3] : _paper[1])),
          solid: true,
        );
      }
    }
    for (var x = 1; x <= keys; x++) {
      dot(x, row - 1, _red[3], solid: true);
      dot(x, row + 6, _gold[2], solid: true);
    }
    // The lid, with a gold edge.
    box(_black, 0, 0, w - 1, 3, base: 1.3);
    for (var x = 1; x < w - 1; x++) {
      dot(x, 1, x % 17 < 6 ? _black[0] : _black[1], solid: true);
      dot(x, 3, _gold[x % 11 == 0 ? 0 : 2], solid: true);
    }
    // A candlestick and sheets of music that drift away.
    final stick = w - 1 - w ~/ 6;
    for (final (dx, high) in const [(-3, 7), (0, 9), (3, 7)]) {
      for (var y = -high; y < -4; y++) {
        dot(stick + dx, y, _paper[0]);
      }
      dot(stick + dx, -high - 1, _lamp);
      dot(stick + dx, -high - 2, _lampLight);
      dot(stick + dx, -4, _gold[1]);
    }
    line(stick - 3, -3, stick + 3, -3, _gold[2]);
    line(stick, -2, stick, -1, _gold[3]);
    for (final (x, y) in [(w ~/ 4, -9), (w ~/ 2, -6)]) {
      for (var j = 0; j < 5; j++) {
        for (var i = 0; i < 4; i++) {
          dot(x + i + j ~/ 2, y + j, _paper[j.isOdd && i < 3 ? 3 : 0]);
        }
      }
    }
  }

  /// Three huge old books, one on another.
  void books() {
    final covers = [_red, _blue, _green, _wood]..shuffle(random);
    final each = math.max(6, deep(0.4, 30) ~/ 3);
    for (var i = 2; i >= 0; i--) {
      final top = i * each;
      final left = i == 0 ? 0 : random.nextInt(math.max(1, w ~/ 9));
      final right = i == 0
          ? w - 1
          : w - 1 - random.nextInt(math.max(1, w ~/ 8));
      final cover = covers[i];
      final spine = random.nextBool();
      box(cover, left, top, right, top + each, round: 1, base: 1.6);
      // The pages show on every side but the spine.
      final from = spine ? left + math.max<int>(5, w ~/ 7) : left + 1;
      final to = spine ? right - 1 : right - math.max<int>(5, w ~/ 7);
      for (var x = from; x <= to; x++) {
        for (var y = top + 2; y < top + each - 1; y++) {
          final end = spine ? x == to : x == from;
          dot(
            x,
            y,
            end
                ? _paper[3]
                : _paper[y == top + 2
                      ? 3
                      : (y.isEven ? 0 : (x % 7 == 0 ? 2 : 1))],
            solid: true,
          );
        }
      }
      // Gold bands on the spine.
      for (final band in const [2, 4]) {
        final x = spine ? left + band : right - band;
        for (var y = top + 1; y < top + each; y++) {
          dot(x, y, _gold[y == top + 1 ? 0 : 2], solid: true);
        }
      }
    }
    // Gold corners on the top cover.
    for (final x in [1, 2, w - 3, w - 2]) {
      dot(x, 1, _gold[0], solid: true);
    }
    // A ribbon hangs out; a reading lamp and glasses were left on top.
    final low = each * 3;
    for (var k = 0; k < 9; k++) {
      dot(w ~/ 3 + (k ~/ 3) % 2, low + 1 + k, _red[1]);
      dot(w ~/ 3 + 1 + (k ~/ 3) % 2, low + 1 + k, _red[3]);
    }
    final lamp = w - 1 - w ~/ 6;
    line(lamp - 2, -1, lamp + 2, -1, _gold[3]);
    line(lamp, -2, lamp, -7, _gold[2]);
    for (var y = 0; y < 4; y++) {
      for (var x = -1 - y; x <= 1 + y; x++) {
        dot(lamp + x, -11 + y, _green[x < 0 ? 1 : 2]);
      }
    }
    line(lamp - 3, -7, lamp + 3, -7, _lampLight);
    final x = w ~/ 5;
    for (final dx in const [0, 5]) {
      for (final (i, j) in const [
        (0, 0),
        (1, 0),
        (2, 0),
        (0, 1),
        (2, 1),
        (1, 2),
      ]) {
        dot(x + dx + i, -3 + j, _gold[1]);
      }
      dot(x + dx + 1, -2, _glass[0]);
    }
    dot(x + 3, -3, _gold[2]);
    dot(x + 4, -3, _gold[2]);
  }

  /// An enamel bathtub, the water frozen level with its rim, and the duck.
  void bathtub() {
    final depth = deep(0.38, 27);
    // Claw feet of brass.
    for (final (x, side) in [(w ~/ 5, -1), (w - 1 - w ~/ 5, 1)]) {
      for (var y = 0; y < 7; y++) {
        for (var k = 0; k < 4 - y ~/ 3; k++) {
          dot(
            x + side * (k + (y > 4 ? y - 4 : 0)),
            depth - 2 + y,
            _gold[k == 0 ? 1 : (k == 3 ? 4 : 2)],
          );
        }
      }
    }
    final middle = (w - 1) / 2;
    shape(
      _enamel,
      1,
      3,
      w - 2,
      depth,
      (x, y) {
        final u = (x - middle) / middle;
        final v = (y - 3) / (depth - 3);
        if ((u + 0.62).abs() < 0.05 && v > 0.15 && v < 0.6) return 0;
        return 1 + u * 0.9 + v * 2.2 + (u.abs() > 0.8 ? 0.8 : 0);
      },
      inside: (x, y) {
        final u = ((x - middle) / middle).abs();
        final v = (y - 3) / (depth - 3);
        return math.pow(u, 5) + math.pow(v, 3.2) <= 1;
      },
    );
    // A row of painted flowers.
    for (var x = w ~/ 5; x < w * 4 ~/ 5; x += 7) {
      final y = 3 + (depth - 3) ~/ 2;
      dot(x, y, _blue[1], solid: true);
      dot(x - 1, y - 1, _blue[2], solid: true);
      dot(x + 1, y - 1, _blue[2], solid: true);
      dot(x, y + 1, _green[2], solid: true);
      dot(x, y + 2, _green[3], solid: true);
    }
    // The rolled rim, and the ice.
    box(_enamel, 0, 0, w - 1, 4, round: 1, base: 1.2);
    for (var x = 4; x < w - 4; x++) {
      dot(x, 0, _glass[x % 9 < 3 ? 0 : 1], solid: true);
      dot(x, 1, _glass[x % 9 == 4 ? 0 : 2], solid: true);
    }
    // Foam frozen at one end.
    for (var i = 0; i < 9; i++) {
      final x = 5 + random.nextInt(math.max(1, w ~/ 5));
      final y = -1 - random.nextInt(3);
      dot(x, y, _enamel[0]);
      dot(x + 1, y, _enamel[1]);
      dot(x, y + 1 > -1 ? -1 : y + 1, _enamel[2]);
    }
    // The tap.
    final tap = w - 5;
    line(tap, -1, tap, -8, _gold[1], shade: _gold[3]);
    line(tap - 4, -9, tap + 1, -9, _gold[0]);
    line(tap - 4, -8, tap - 1, -8, _gold[3]);
    dot(tap - 4, -7, _gold[2]);
    dot(tap, -10, _red[1]);
    dot(tap + 1, -10, _red[2]);
    dot(tap - 4, -5, _glass[1]);
    // The duck.
    final duck = w * 3 ~/ 5;
    const yellow = [0xFFFFF3A6, 0xFFFFD83A, 0xFFE0A21E];
    for (final (y, from, to) in const [
      (-8, 1, 3), (-7, 0, 4), (-6, 0, 4), (-5, 1, 4), //
      (-4, 1, 9), (-3, 0, 10), (-2, 0, 9), (-1, 1, 8),
    ]) {
      for (var x = from; x <= to; x++) {
        dot(duck + x, y, yellow[x == from ? 0 : (y > -3 || x == to ? 2 : 1)]);
      }
    }
    dot(duck + 1, -7, 0xFF20140A);
    dot(duck - 1, -6, 0xFFFF7A2A);
    dot(duck - 2, -6, 0xFFE85A1A);
  }
}
