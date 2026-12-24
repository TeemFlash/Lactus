import 'dart:math' as math;

import 'forms.dart';
import 'pixel_image.dart';

/// What floats over the Moon for the ball to jump on: things that came
/// loose from somewhere, or somewhen, and are not quite what they seem. None
/// has a level top; the ball hops and rolls on the outline itself.
enum MoonObject {
  /// A time machine somebody built from a sofa.
  sofa,

  /// A pocket watch whose time is running out.
  watch,

  /// A tourist's suitcase, and the tourist.
  suitcase,

  /// A toaster that has flown further than it should.
  toaster,

  /// A town at night under a glass dome, with a key to wind it up.
  town,

  /// A visitor asleep in a disguise that fools nobody.
  sleeper,

  /// A telephone that looks back.
  telephone,

  /// A hat with a crew.
  bowler,

  /// A snail that carries a clockwork shell.
  snail,

  /// A pastry with portholes.
  croissant,
}

/// The object an island of this [seed] is over the Moon.
MoonObject moonObjectOf(int seed) =>
    MoonObject.values[seed % MoonObject.values.length];

/// They are drawn finer than the rest: this many pixels to an art pixel.
const moonObjectScale = 2;

/// A painted object: its pixels and which of them the ball bounces off. Row
/// [top] is about its highest and [left] the column of its left end.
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
  int side = 8,
  int above = 30,
}) {
  const s = moonObjectScale;
  final art = MoonObjectArt(
    (width + side * 2) * s,
    (above + 34 + width ~/ 2) * s,
    left: side * s,
    top: above * s,
  );
  final o = _Things(art, width * s / 100, math.Random(seed));
  switch (object) {
    case MoonObject.sofa:
      o.sofa();
    case MoonObject.watch:
      o.watch();
    case MoonObject.suitcase:
      o.suitcase();
    case MoonObject.toaster:
      o.toaster();
    case MoonObject.town:
      o.town();
    case MoonObject.sleeper:
      o.sleeper();
    case MoonObject.telephone:
      o.telephone();
    case MoonObject.bowler:
      o.bowler();
    case MoonObject.snail:
      o.snail();
    case MoonObject.croissant:
      o.croissant();
  }
  return art;
}

const _brass = [
  0xFFFFF9D6, 0xFFFFE592, 0xFFF3C255, 0xFFD69A38, 0xFFAD7029, 0xFF7E4D20, //
  0xFF553217, 0xFF2A170C,
];
const _steel = [
  0xFFFFFFFF, 0xFFDDE6F0, 0xFFB4C0D0, 0xFF8895AA, 0xFF616C83, 0xFF434B60, //
  0xFF2D3244, 0xFF141722,
];
const _dark = [
  0xFF9AA0B4, 0xFF676D84, 0xFF484D62, 0xFF343848, 0xFF262936, 0xFF1B1D27, //
  0xFF13141C, 0xFF08080D,
];
const _wine = [
  0xFFFFB0A8, 0xFFEC6A72, 0xFFC93F58, 0xFFA02A4B, 0xFF781E40, 0xFF531533, //
  0xFF360F26, 0xFF1C0815,
];
const _wood = [
  0xFFEDBE8A, 0xFFC98D58, 0xFFA2683C, 0xFF7E4C2C, 0xFF5C3522, 0xFF40241A, //
  0xFF2B1713, 0xFF160B09,
];
const _paper = [
  0xFFFFFEF4, 0xFFFBF3DC, 0xFFEDDDB8, 0xFFD5BD90, 0xFFB2956A, 0xFF8A6E4D, //
  0xFF634C38, 0xFF2E211A,
];
const _leather = [
  0xFFFFD9A0, 0xFFE9A95F, 0xFFC97F3E, 0xFFA35D2D, 0xFF7C4124, 0xFF592C1D, //
  0xFF3B1C17, 0xFF1D0D0C,
];
const _slime = [
  0xFFF0FFC4, 0xFFB9F07C, 0xFF7BD35B, 0xFF4BAE53, 0xFF30864E, 0xFF206247, //
  0xFF16433A, 0xFF0A211F,
];
const _aqua = [
  0xFFE2FFF6, 0xFF9FF2DF, 0xFF5CD6C8, 0xFF36ADAF, 0xFF278291, 0xFF1D5C72, //
  0xFF153E54, 0xFF0A1D2C,
];
const _violet = [
  0xFFF4D6FF, 0xFFCFA0F4, 0xFFA672DC, 0xFF7E4DBC, 0xFF5C3594, 0xFF40246C, //
  0xFF2A184A, 0xFF150B28,
];
const _coat = [
  0xFFFFF0CE, 0xFFE8CD9C, 0xFFCAA873, 0xFFA88555, 0xFF836442, 0xFF5E4633, //
  0xFF3F2F27, 0xFF1F1614,
];
const _felt = [
  0xFFB4B8E8, 0xFF7C82C0, 0xFF565C9A, 0xFF3F4478, 0xFF2E325C, 0xFF212443, //
  0xFF17192F, 0xFF0B0C18,
];
const _crust = [
  0xFFFFF0B8, 0xFFFFD27A, 0xFFF3AC4C, 0xFFD98433, 0xFFB46027, 0xFF864120, //
  0xFF5B2A19, 0xFF2C130D,
];
const _toast = [
  0xFFFFF1C8, 0xFFF8D995, 0xFFE9BA68, 0xFFCB9147, 0xFFA36A34, 0xFF774926, //
  0xFF4D2E1B, 0xFF27160E,
];
const _pink = [
  0xFFFFF0F0, 0xFFFFC4C8, 0xFFF795A4, 0xFFDB6A86, 0xFFB0486D, 0xFF7F3154, //
  0xFF52203B, 0xFF290F1F,
];
const _white = [
  0xFFFFFFFF, 0xFFF6F8FC, 0xFFDDE3EE, 0xFFB8C1D3, 0xFF8E98B0, 0xFF69728C, //
  0xFF4A516A, 0xFF171A28,
];
const _flame = [0xFFFFFFF0, 0xFFFFF2A0, 0xFFFFC24A, 0xFFFF7E2E, 0xFFD9482A];
const _plasma = [0xFFFFFFFF, 0xFFC8FFF6, 0xFF6BF0E4, 0xFF2FB8D8, 0xFF2670B8];

const _ink = 0xFF0C0A14;
const _shine = 0xFFFFFFFF;

class _Things extends FormPainter {
  _Things(MoonObjectArt art, double scale, this.random)
    : super(
        art.image,
        left: art.left,
        top: art.top,
        scale: scale,
        solid: art.solid,
        seed: random.nextInt(1 << 16),
      );

  final math.Random random;

  // ── parts ───────────────────────────────────────────────────────────────

  /// A flame or a jet pointing down from ([x], [y]).
  void jet(double x, double y, double r, double length, List<int> ramp) {
    for (var iy = py(y); iy <= py(y + length); iy++) {
      final t = (((iy + 0.5 - top) / scale - y) / length).clamp(0.0, 1.0);
      final wide = r * math.pow(1 - t, 0.7) * (1 + 0.25 * noise(t * 9, x, 1));
      for (var ix = px(x - wide); ix <= px(x + wide); ix++) {
        final u = ((ix + 0.5 - left) / scale - x) / math.max(wide, 0.1);
        final tone = u.abs() * 2.6 + t * 2.4;
        if (t > 0.55 && (ix + iy).isOdd && t + u.abs() > 1) continue;
        image.put(ix, iy, ramp[tone.round().clamp(0, ramp.length - 1)]);
      }
    }
  }

  /// A round window in a riveted rim. [inside] paints what is behind it.
  void porthole(
    double x,
    double y,
    double r,
    List<int> rim, {
    bool lit = true,
    void Function()? inside,
  }) {
    form(oval(x, y, r, r), rim, round: r * 0.4);
    form(
      oval(x, y, r * 0.68, r * 0.68),
      lit
          ? const [0xFFFFFBD8, 0xFFFFE58E, 0xFFF9BC55, 0xFFDB8636, 0xFF4A2412]
          : const [0xFF8FD6E8, 0xFF3F88A8, 0xFF23506E, 0xFF142F48, 0xFF08121E],
      round: r,
      tone: (px, py) => (py - y) / r * 1.2,
    );
    inside?.call();
    dab(x - r * 0.38, y - r * 0.42, _shine, w: 2);
    dab(x - r * 0.42, y - r * 0.3, _shine);
  }

  /// An eye that looks towards ([dx], [dy]) of its own radius.
  void eye(
    double x,
    double y,
    double r, {
    int iris = 0xFFB65CE0,
    int deep = 0xFF5E2596,
    double dx = 0,
    double dy = 0,
    bool slit = false,
  }) {
    form(oval(x, y, r, r), const [
      0xFFFFFFFF, 0xFFF4F1FF, 0xFFD4CDE8, 0xFFA79EC4, 0xFF1A1226, //
    ], round: r);
    final ix = x + dx * r;
    final iy = y + dy * r;
    form(
      oval(ix, iy, r * 0.58, r * 0.58),
      [iris, iris, deep, deep, _ink],
      round: r,
      outline: r * scale > 9,
    );
    form(
      slit ? oval(ix, iy, r * 0.16, r * 0.46) : oval(ix, iy, r * 0.27, r * 0.3),
      const [_ink, _ink, _ink],
      outline: false,
    );
    dab(ix - r * 0.3, iy - r * 0.36, _shine, w: r * scale > 6 ? 2 : 1);
  }

  /// A small round dial with [ticks] marks and a hand.
  void dial(double x, double y, double r, double hand, {int ticks = 8}) {
    form(oval(x, y, r, r), _brass, round: r * 0.35);
    form(oval(x, y, r * 0.74, r * 0.74), _paper, round: r * 0.3);
    for (var i = 0; i < ticks; i++) {
      final a = i / ticks * math.pi * 2;
      dab(x + math.cos(a) * r * 0.56, y + math.sin(a) * r * 0.56, 0xFF6B4630);
    }
    wire([
      (x, y),
      (x + math.cos(hand) * r * 0.5, y + math.sin(hand) * r * 0.5),
    ], 0xFFC02B3C);
    dab(x, y, _ink);
  }

  /// A toothed wheel.
  void gear(
    double x,
    double y,
    double r,
    int teeth,
    List<int> ramp, [
    double turn = 0,
  ]) {
    form(
      Shape(
            (px, py) {
              final dx = px - x;
              final dy = py - y;
              final d = math.sqrt(dx * dx + dy * dy);
              final a = (math.atan2(dy, dx) + turn) / math.pi / 2 * teeth;
              return d < ((a - a.floor()) < 0.5 ? r : r * 0.78);
            },
            x - r,
            y - r,
            x + r,
            y + r,
          ) -
          oval(x, y, r * 0.24, r * 0.24),
      ramp,
      round: r * 0.3,
    );
  }

  /// Screws or studs: a light pixel over a dark one.
  void stud(double x, double y, List<int> ramp) {
    dab(x, y, ramp[0], w: 2);
    image.put(px(x) + 1, py(y) + 1, ramp[5]);
    image.put(px(x), py(y) + 1, ramp[4]);
  }

  // ── things ──────────────────────────────────────────────────────────────

  void sofa() {
    // Exhausts and springs under it.
    for (final (x, length) in [(24.0, 17.0), (50.0, 21.0), (76.0, 17.0)]) {
      jet(x, 48, 4.4, length, _plasma);
      form(
        polygon([(x - 4, 42), (x + 4, 42), (x + 7, 51), (x - 7, 51)]),
        _brass,
        round: 5,
        tone: (x, y) => y > 48.6 ? 1.6 : 0,
      );
    }
    // The back: buttoned velvet in a carved frame, with a clock for a crest.
    form(
      blob([
        (12, 30), (9, 4), (14, -9), (30, -13), (42, -18), (50, -20), //
        (58, -18), (70, -13), (86, -9), (91, 4), (88, 30),
      ]),
      _wood,
      round: 5,
    );
    double tuft(double x, double y) {
      final row = ((y + 14) / 7).round();
      final cx = ((x - (row.isOdd ? 6 : 0)) / 12).round() * 12 + row % 2 * 6;
      final dx = x - cx;
      final dy = (y + 14 - row * 7) * 1.4;
      final d = math.sqrt(dx * dx + dy * dy);
      return d < 1.5 ? 2.4 : (d < 4 ? 1 : -0.4) + (dx + dy) * 0.12;
    }

    form(
      blob([
        (16, 28), (14, 4), (18, -5), (32, -9), (50, -13), (68, -9), //
        (82, -5), (86, 4), (84, 28),
      ]),
      _wine,
      round: 7,
      tone: tuft,
    );
    dial(50, -17, 8.5, -0.9, ticks: 12);
    // A lamp on a bent neck, and a lever with a red knob.
    wire([(90, 6), (95, -8), (90, -20), (84, -22)], _brass[4], thick: 2);
    wire([(89.4, 6), (94.4, -8), (89.4, -20), (84, -22.4)], _brass[1]);
    form(polygon([(80, -24), (87, -24), (91, -15), (76, -15)]), _aqua);
    form(oval(83.5, -14, 4, 2.4), _flame + const [0xFF6E2A14], round: 3);
    wire([(8, 4), (5, -8), (9, -15)], _steel[2], thick: 2);
    bulb(9.4, -17, 3.2, _wine);
    // The seat sags in the middle; the arms are stuffed fat.
    form(
      blob([
        (6, 26), (10, 13), (22, 12.6), (36, 14), (50, 15), (64, 14), //
        (78, 12.6), (90, 13), (94, 26), (92, 42), (50, 44), (8, 42),
      ]),
      _wine,
      round: 9,
      firm: true,
      tone: (x, y) => ((x - 36).abs() < 0.7 || (x - 64).abs() < 0.7) && y < 27
          ? 2.4
          : (y - 27.5).abs() < 0.8
          ? 2.6
          : noise(x, y, 5) * 0.9,
    );
    for (final x in [8.6, 91.4]) {
      form(
        blob([
          (x - 7, 6), (x - 3, 0.6), (x + 3, 0.6), (x + 7, 6), (x + 8, 16), //
          (x + 7, 42), (x - 7, 42), (x - 8, 16),
        ]),
        _wine,
        round: 8,
        firm: true,
      );
      // The rolled end, a spiral of piping.
      for (var a = 0.0; a < 15; a += 0.12) {
        final r = 0.6 + a * 0.36;
        dab(
          x + math.cos(a) * r,
          9 + math.sin(a) * r * 0.95,
          a % 6.28 > 3.6 ? _brass[1] : _brass[4],
        );
      }
      for (var y = 19.0; y < 40; y += 3.4) {
        stud(x - 5.4, y, _brass);
        stud(x + 4.4, y, _brass);
      }
    }
    // The works under the seat.
    form(
      box(17, 30, 83, 42),
      _wood,
      round: 3,
      tone: (x, y) {
        return noise(x * 0.3, y * 2, 2) * 2;
      },
    );
    dial(26, 36, 4.6, 2.2);
    dial(37, 36, 4.6, -0.4);
    gear(50, 36.4, 6, 9, _brass);
    gear(58, 34, 4, 7, _steel, 0.4);
    for (var i = 0; i < 6; i++) {
      final lamp = [0xFF7CFF9A, 0xFFFF6A5A, 0xFFFFD860][(i + seed) % 3];
      dab(66 + i * 2.6, 33.4, lamp, w: 2, h: 2);
    }
    for (final x in [67.0, 71.0, 75.0, 79.0]) {
      wire([(x, 37), (x + 0.8, 40.6)], _steel[1]);
      dab(x - 0.4, 36.4, 0xFFFF6A5A, w: 2, h: 2);
    }
    // A stuffing spring that got out, and a loose plug.
    for (var a = 0.0; a < 26; a += 0.2) {
      dab(
        88 + a * 0.32 + math.cos(a) * 1.8,
        43 + a * 0.45 + math.sin(a) * 1.1,
        math.sin(a) > 0 ? _steel[1] : _steel[4],
      );
    }
    wire([(14, 42), (10, 50), (15, 55), (9, 61)], _dark[2], thick: 2);
    form(box(6.4, 60, 11.4, 65), _paper, round: 2);
    dab(7.4, 65, _brass[1], h: 3);
    dab(10, 65, _brass[1], h: 3);
  }

  void watch() {
    const turn = -0.07;
    // Time runs out of the crack: sand, light and loose numerals.
    for (var i = 0; i < 520; i++) {
      final t = math.pow(random.nextDouble(), 0.8).toDouble();
      final spread = 1.4 + t * 6;
      final x =
          68 + t * 5 + (random.nextDouble() + random.nextDouble() - 1) * spread;
      dab(
        x,
        46 + t * 32,
        _plasma[(t * 3 + random.nextDouble() * 1.4).floor().clamp(0, 4)],
        w: random.nextInt(9) == 0 ? 2 : 1,
      );
    }
    // The chain, drifting.
    for (var i = 0; i < 13; i++) {
      final t = i / 12;
      final x = 8 + math.sin(t * 5) * 7 + t * 6;
      final y = 36 + t * 34;
      form(
        oval(x, y, i.isEven ? 2.8 : 1.6, 2.6) - oval(x, y, 1.2, 1),
        _brass,
        round: 1.4,
      );
    }
    form(oval(12, 72, 4, 4) - oval(12, 72, 2.2, 2.2), _brass, round: 1.6);
    // The lid hangs open behind it.
    form(oval(28, 47, 25, 12, 0.5), _brass, round: 4, base: 1.2);
    form(oval(29, 48, 20, 8.6, 0.5), _brass, round: 14, base: 2.6);
    // The case, soft and heavy, with drops hanging off it.
    for (final (x, y, r) in [(38.0, 59.0, 3.4), (52.0, 64.0, 4.2)]) {
      form(tube([(x, 48), (x, y - 3), (x, y)], 1.6, r), _brass, round: 4);
    }
    form(oval(50, 28, 50, 28, turn), _brass, round: 8, firm: true);
    for (var i = 0; i < 90; i++) {
      final a = i / 90 * math.pi * 2;
      final u = math.cos(a) * 46.6;
      final v = math.sin(a) * 25.2;
      dab(
        50 + u * math.cos(turn) - v * math.sin(turn),
        28 + u * math.sin(turn) + v * math.cos(turn),
        i.isEven ? _brass[5] : _brass[0],
      );
    }
    Spot on(double a, double far) {
      final u = math.cos(a) * 40 * far;
      final v = math.sin(a) * 20.4 * far;
      return (
        50 + u * math.cos(turn) - v * math.sin(turn),
        28 + u * math.sin(turn) + v * math.cos(turn),
      );
    }

    form(oval(50, 28, 42.6, 22.4, turn), _wood, round: 2, base: 1);
    form(
      oval(50, 28, 40.6, 20.8, turn),
      _paper,
      round: 4,
      tone: (x, y) => noise(x, y, 9) * 1.4 + (x + y - 78) * 0.012,
    );
    for (var i = 0; i < 60; i++) {
      final (x, y) = on(i / 60 * math.pi * 2, 0.95);
      dab(x, y, 0xFF5B4030, w: i % 5 == 0 ? 2 : 1, h: i % 5 == 0 ? 2 : 1);
    }
    // The hours: strokes that slide off towards the crack.
    for (var i = 0; i < 12; i++) {
      final a = (i / 12) * math.pi * 2 - math.pi / 2;
      final near = math.max(0.0, 1 - ((i - 4.4).abs() / 2.4));
      final (hx, hy) = on(a + near * 0.12, 0.78);
      _numeral(hx, hy + near * 5, 1 + i % 4, i == 0 || i == 6);
    }
    // A second face within the first, and clockwork showing through it.
    form(oval(37, 33, 11, 7), _dark, round: 2);
    gear(34, 33, 5, 9, _brass);
    gear(41.6, 32.4, 4, 7, _steel, 0.3);
    gear(38.6, 36.6, 2.6, 6, _brass, 0.2);
    // Hands bent like spoons.
    wire([(50, 28), (56, 20), (64, 16), (70, 17)], _ink, thick: 2);
    form(oval(70, 17, 3, 1.8, 0.3), _dark, round: 2);
    wire([(50, 28), (44, 21), (43, 15)], _ink, thick: 2);
    form(oval(43, 14.6, 1.8, 2.6), _dark, round: 2);
    wire([(50, 28), (62, 36)], 0xFFD03A48);
    bulb(50, 28, 2.6, _brass);
    // The crack, bright inside.
    final crack = [
      (62.0, 30.0), (65.0, 36.0), (62.6, 40.0), (67.0, 44.0), (66.0, 49.0), //
      (69.0, 54.0),
    ];
    wire(crack, _ink, thick: 5);
    wire([for (final (x, y) in crack) (x + 0.6, y)], _plasma[2], thick: 3);
    wire([for (final (x, y) in crack) (x + 1, y)], _plasma[0]);
    wire([(63, 34), (56, 38), (53, 43)], _ink);
    wire([(66, 41), (74, 39), (80, 42)], _ink);
    // Glass, gleaming.
    for (final (from, far, thick) in [(3.5, 0.9, 2), (3.72, 0.82, 1)]) {
      wire(
        [for (var k = 0; k < 6; k++) on(from + k * 0.16, far)],
        _shine,
        thick: thick,
      );
    }
    // Numerals adrift.
    for (var i = 0; i < 4; i++) {
      _numeral(
        76 + i * 4.0 - (i % 2) * 11,
        54 + i * 6.0,
        1 + i,
        false,
        color: 0xFFE8FFFB,
      );
    }
  }

  void _numeral(
    double x,
    double y,
    int strokes,
    bool bold, {
    int color = 0xFF3A2622,
  }) {
    for (var i = 0; i < strokes; i++) {
      dab(
        x + (i - strokes / 2) * 2.1,
        y - 2,
        color,
        h: (4.6 * scale).round(),
        w: bold ? 2 : 1,
      );
    }
    dab(
      x - strokes / 2 * 2.1 - 0.8,
      y - 2.4,
      color,
      w: ((strokes - 1) * 2.1 * scale + 1.6 * scale + 1).round(),
    );
  }

  void suitcase() {
    // A tentacle that would not fit, and a striped sock.
    form(
      tube([(88, 40), (97, 46), (95, 56), (88, 60), (90, 66)], 4, 1.4),
      _violet,
      round: 4,
      tone: (x, y) => (y * 0.8).floor() % 4 == 0 ? 0.8 : 0,
    );
    form(
      tube([(20, 48), (19, 58), (24, 64)], 3.4),
      _white,
      round: 3,
      tone: (x, y) => 0,
      color: (x, y, tone) => (y / 2.6).floor().isEven
          ? pick(_wine, tone + 0.8, px(x), py(y))
          : null,
    );
    // Handle on its brackets, in the dip.
    final body = blob([
      (2, 20), (5, 7), (16, 1.4), (30, 0.4), (42, 4.6), (50, 6.4), //
      (58, 4.6), (70, 0.4), (84, 1.4), (95, 7), (98, 20), (99, 40), //
      (94, 50), (74, 53), (50, 54), (26, 53), (6, 50), (1, 40),
    ]);
    form(
      body,
      _leather,
      round: 11,
      firm: true,
      tone: (x, y) => noise(x, y, 3) * 1.1 + noise(x, y, 11, 3) * 1.6,
    );
    // It will not close: eyes in the gap.
    form(
      blob([
        (3, 21), (26, 18.6), (50, 18), (74, 18.6), (97, 21), //
        (96, 27), (74, 28.6), (50, 29), (26, 28.6), (4, 27),
      ]),
      const [0xFF2A1430, 0xFF1C0D24, 0xFF120818, _ink, _ink],
      round: 4,
    );
    for (final (x, r, dx) in [
      (31.0, 4.2, 0.3),
      (42.0, 3.2, 0.1),
      (71.0, 4.0, -0.3),
    ]) {
      eye(x, 23.6, r, iris: 0xFFFFD84A, deep: 0xFFE08A1C, dx: dx, slit: true);
    }
    for (final x in [54.0, 57.6, 61.2]) {
      form(polygon([(x, 27.6), (x + 1.7, 24), (x + 3.4, 27.6)]), _white);
    }
    // Seams either side of it.
    for (var x = 6.0; x < 95; x += 2.6) {
      final bow = math.pow((x - 50) / 46, 2) * 2.6;
      dab(x, 15.6 + bow, _leather[0], w: 2);
      dab(x, 31.4 - bow, _leather[0], w: 2);
    }
    // Straps, buckles, corners.
    for (final x in [20.0, 80.0]) {
      form(
        polygon([(x - 4, -2), (x + 4, -2), (x + 4.4, 56), (x - 4.4, 56)]) &
            body,
        _wood,
        round: 3,
        tone: (sx, y) =>
            (sx - x).abs() > 2.6 && (y * 0.9).floor().isEven ? -1.4 : 0,
      );
      form(
        box(x - 5.6, 33, x + 5.6, 41) - box(x - 2.8, 35.4, x + 2.8, 38.6),
        _brass,
        round: 2.4,
      );
      wire([(x, 34), (x, 40)], _brass[0], thick: 2);
    }
    for (final (x, y) in [(4.0, 46.0), (96.0, 46.0)]) {
      form(oval(x, y, 11, 10) & body, _brass, round: 4);
      stud(x < 50 ? x + 3 : x - 4, y - 3, _brass);
    }
    form(
      tube([(38, 5), (40, 0.4), (50, -1.4), (60, 0.4), (62, 5)], 2),
      _wood,
      round: 2,
      firm: true,
    );
    for (final x in [38.0, 62.0]) {
      form(oval(x, 5.4, 3.2, 2.6), _brass, round: 2);
    }
    // Where it has been: a ringed planet, a stripy moon, a small saucer.
    form(oval(32, 42, 6.6, 6.6), _aqua, round: 1);
    form(oval(32, 42, 3.4, 3.4), _brass, round: 3);
    wire([(26.6, 44), (32, 42.6), (37.4, 39.6)], _shine);
    form(
      polygon([(44, 35), (60, 34), (60.6, 45), (44.6, 46)]),
      _paper,
      round: 1,
    );
    form(oval(52, 40, 5, 1.9), _wine, round: 2);
    form(oval(52, 38.4, 2.4, 2), _aqua, round: 2);
    for (final x in [48.0, 52.0, 56.0]) {
      dab(x, 43, 0xFF4B5AA8, h: 2);
    }
    form(
      polygon([(65, 43), (72, 37), (74.6, 46), (67, 51)]),
      _violet,
      round: 1,
    );
    form(
      oval(70, 44.4, 2.6, 2.6),
      _white,
      round: 2,
      tone: (x, y) => (y * 1.2).floor().isEven ? 1.6 : 0,
    );
    // A luggage label.
    wire([(62, 4), (66, 9), (65, 11)], _paper[1]);
    form(polygon([(61, 11), (68, 10), (70, 17), (63, 18)]), _paper, round: 1);
    dab(63.4, 13, 0xFFB43A4A, w: 5);
    dab(64, 15, 0xFF5B4B7A, w: 6);
  }

  void toaster() {
    for (final x in [22.0, 78.0]) {
      jet(x, 55, 6, 19, _flame);
      form(
        polygon([(x - 5, 48), (x + 5, 48), (x + 8, 57), (x - 8, 57)]),
        _dark,
        round: 5,
      );
    }
    jet(50, 54, 4, 12, _flame);
    // Fins.
    for (final side in [-1, 1]) {
      form(
        blob([
          (50 + side * 40, 28), (50 + side * 49, 40), (50 + side * 52, 56), //
          (50 + side * 44, 53), (50 + side * 36, 46),
        ]),
        _wine,
        round: 4,
      );
    }
    // Toast, just done.
    for (final (x, y) in [(38.0, 0.6), (61.0, 2.2)]) {
      final slice = blob([
        (x - 11, y + 6), (x - 9, y + 1), (x - 4, y), (x, y + 1), //
        (x + 4, y), (x + 9, y + 1), (x + 11, y + 6), (x + 9, y + 11), //
        (x + 9, y + 24), (x - 9, y + 24), (x - 9, y + 11),
      ]);
      form(slice, _toast, round: 3, base: 1.6, firm: true);
      form(
        blob([
          (x - 8.4, y + 6), (x - 6.6, y + 3), (x, y + 3.4), (x + 6.6, y + 3), //
          (x + 8.4, y + 6), (x + 6.8, y + 10), (x + 6.8, y + 24), //
          (x - 6.8, y + 24), (x - 6.8, y + 10),
        ]),
        _toast,
        round: 3,
        outline: false,
        tone: (tx, ty) =>
            noise(tx, ty, 2.2) * 3 + (noise(tx, ty, 5, 2) > 0.18 ? 1.4 : -0.4),
      );
    }
    // The chrome body: the sky above, the Moon below, a dark line between.
    form(
      blob([
        (3, 40), (3.4, 24), (9, 14), (20, 9.6), (36, 8.8), (50, 9), //
        (64, 8.8), (80, 9.6), (91, 14), (96.6, 24), (97, 40), (94, 49), //
        (50, 51), (6, 49),
      ]),
      _steel,
      round: 13,
      firm: true,
      tone: (x, y) {
        final bow = math.pow((x - 50) / 48, 2) * 4;
        final v = y - 27 - bow + math.sin(x * 0.21) * 1.2;
        if (v > -2.4 && v < 1.6) return 2.6 - v.abs() * 0.4;
        return v < 0 ? -0.5 + (v + 14).clamp(0, 9) * 0.1 : 0.9 - v * 0.07;
      },
    );
    // Slots, still glowing.
    form(
      oval(38, 12.4, 13, 2),
      const [
        0xFFFFF0A8, 0xFFFFB347, 0xFFE8622A, 0xFF8A2A1A, 0xFF241018, //
      ],
      round: 2,
      base: 0.6,
    );
    form(
      oval(63, 12.4, 13, 2),
      const [
        0xFFFFF0A8, 0xFFFFB347, 0xFFE8622A, 0xFF8A2A1A, 0xFF241018, //
      ],
      round: 2,
      base: 0.6,
    );
    // The crew.
    porthole(
      50,
      30,
      9.4,
      _brass,
      inside: () {
        form(oval(50, 32.4, 4.4, 4), _slime, round: 4);
        for (final x in [47.6, 52.4]) {
          wire([(x, 30), (x - 0.4, 27)], _slime[3]);
          eye(x, 26.6, 1.7, iris: _ink, deep: _ink);
        }
        wire([(48.4, 33.6), (50, 34.6), (51.8, 33.6)], _ink);
      },
    );
    porthole(27, 31, 5.4, _brass, lit: seed.isEven);
    porthole(73, 31, 5.4, _brass, lit: seed.isOdd);
    // The browning dial, the lever, a stripe and rivets.
    form(box(5, 41.6, 95, 45.4), _wine, round: 2);
    for (var x = 9.0; x < 94; x += 5.4) {
      stud(x, 47, _steel);
    }
    dial(88, 27, 4.4, -2.2);
    form(box(9, 22, 12, 38), _dark, round: 1);
    form(oval(9.4, 27, 5, 2.8), _wine, round: 3);
    for (var i = 0; i < 3; i++) {
      dab(
        16 + i * 2.4,
        38,
        [0xFF7CFF9A, 0xFFFFD860, 0xFFFF6A5A][i],
        w: 2,
        h: 2,
      );
    }
    // The cord, unplugged long ago.
    wire([(95, 46), (102, 54), (92, 62), (98, 70)], _dark[1], thick: 2);
  }

  void town() {
    // The rock it was cut out with: pipes, roots of brass, the key.
    form(
      blob([
        (14, 44), (18, 54), (30, 60), (40, 66), (50, 71), (58, 65), //
        (72, 60), (82, 53), (87, 44),
      ]),
      _violet,
      round: 9,
      base: 1.2,
      tone: (x, y) =>
          noise(x, y, 6) * 3.2 + ((x * 0.7 + y).floor() % 9 == 0 ? 1.4 : 0),
    );
    wire([(26, 50), (27, 60), (34, 64), (34, 74)], _brass[4], thick: 3);
    wire([(26, 50), (27, 60), (34, 64), (34, 74)], _brass[1]);
    wire([(68, 50), (70, 62), (63, 68)], _brass[4], thick: 3);
    wire([(68, 50), (70, 62), (63, 68)], _brass[1]);
    form(box(48.4, 66, 51.6, 76), _brass, round: 2);
    form(
      (oval(43.6, 78, 6, 4.4) | oval(56.4, 78, 6, 4.4)) -
          (oval(43.6, 78, 2.6, 1.8) | oval(56.4, 78, 2.6, 1.8)),
      _brass,
      round: 2.4,
    );
    // Night under the glass.
    final dome = blob([
      (4, 38), (4, 26), (9, 13), (20, 5), (35, 1.4), (50, 0.4), //
      (65, 1.4), (80, 5), (91, 13), (96, 26), (96, 38), (50, 40),
    ]);
    form(
      dome,
      const [
        0xFFE6FBFF, 0xFF8FC4E8, 0xFF4B76B8, 0xFF31508E, 0xFF263A72, //
        0xFF1E2B5A, 0xFF182046, 0xFF9FE4F4,
      ],
      round: 5,
      base: 2.4,
      firm: true,
      tone: (x, y) => (18 - y) * 0.09,
    );
    for (var i = 0; i < 26; i++) {
      final x = 12 + random.nextDouble() * 76;
      final y = 5 + random.nextDouble() * 16;
      if (dome.has(x, y - 3)) {
        dab(x, y, i % 4 == 0 ? _shine : 0xFFB8D4FF);
      }
    }
    form(oval(27, 14, 4.4, 4.4) - oval(29.2, 13, 3.8, 3.8), _brass, round: 3);
    // Streets of houses, back to front.
    for (final (row, floor) in [(0, 38.0), (1, 40.0)]) {
      var x = 9.0 + row * 3;
      while (x < 86 - row * 3) {
        final wide = 5 + random.nextDouble() * 4.6;
        final middle = 1 - ((x + wide / 2 - 50) / 48).abs();
        final tall =
            (row == 0 ? 11 : 6) + middle * 11 + random.nextDouble() * 5;
        final up = floor - tall;
        final wall = row == 0
            ? const [0xFF5A6CA8, 0xFF46568E, 0xFF364474, 0xFF2A355C, 0xFF141A34]
            : [_wine, _aqua, _violet, _coat][random.nextInt(4)].sublist(3);
        form(box(x, up, x + wide, floor + 3), wall, round: 2);
        final roof = random.nextInt(4);
        final cx = x + wide / 2;
        if (roof == 0) {
          form(
            polygon([
              (x - 0.8, up + 0.6),
              (cx, up - 5),
              (x + wide + 0.8, up + 0.6),
            ]),
            row == 0 ? _felt : _leather,
            round: 2,
          );
        } else if (roof == 1) {
          form(oval(cx, up + 0.4, wide / 2, 3.4), _aqua, round: 3);
          dab(cx, up - 5, _brass[1], h: 3);
        } else if (roof == 2) {
          wire([(cx, up), (cx, up - 5)], _steel[2]);
          dab(cx, up - 5.6, 0xFFFF6A5A, w: 2, h: 2);
        }
        for (var wy = up + 2.4; wy < floor - 1; wy += 3.1) {
          for (var wx = x + 1.4; wx < x + wide - 1.6; wx += 2.5) {
            if (random.nextDouble() < 0.32) continue;
            dab(
              wx,
              wy,
              random.nextInt(6) == 0 ? 0xFF8FF0FF : 0xFFFFD978,
              w: 2,
              h: 2,
            );
          }
        }
        x += wide + 0.4 + random.nextDouble() * 1.4;
      }
    }
    // A tram on a wire between them.
    wire([(8, 25), (50, 28), (92, 25)], 0xFF9FB4D8);
    form(blob([(58, 28), (68, 28), (69, 33), (57, 33)]), _wine, round: 2);
    for (final x in [59.6, 62.8, 66.0]) {
      dab(x, 29.8, 0xFFFFF0B0, w: 2, h: 2);
    }
    // The glass itself.
    wire([(11, 26), (16, 16), (25, 9.4), (35, 5.8)], _shine, thick: 2);
    wire([(14, 29), (18, 20), (24, 14.6)], 0xFFD4F2FF);
    wire([(84, 17), (89, 25), (90, 32)], 0xFFA8DCF4);
    dab(39, 4.8, _shine, w: 3, h: 2);
    // The stand.
    form(
      blob([
        (2, 38), (12, 36.4), (50, 38.4), (88, 36.4), (98, 38), (99, 43), //
        (90, 48), (50, 51), (10, 48), (1, 43),
      ]),
      _brass,
      round: 5,
      firm: true,
      tone: (x, y) => (y - 41 - math.pow((x - 50) / 50, 2) * -2).abs() < 0.7
          ? 2
          : noise(x, y, 4) * 0.8,
    );
    for (var x = 10.0; x < 92; x += 8) {
      final bow = 45.4 - math.pow((x - 50) / 50, 2) * 2.4;
      stud(x, bow, _brass);
    }
    form(box(40, 42.4, 60, 48), _dark, round: 1.4);
    for (var i = 0; i < 6; i++) {
      dab(42 + i * 2.8, 44, 0xFFFFE08A, w: i % 3 == 2 ? 3 : 2);
      dab(42 + i * 2.8, 46, 0xFFC98A3A, w: i.isEven ? 3 : 1);
    }
  }

  void sleeper() {
    // Feet that are not feet.
    for (final (x, bend) in [
      (17.0, -5.0), (31.0, 3.0), (46.0, -3.0), (60.0, 4.0), (72.0, -2.0), //
    ]) {
      form(
        tube(
          [(x, 44), (x + bend * 0.4, 54), (x + bend * 1.6, 59), (x + bend, 64)],
          4.4,
          1.6,
        ),
        _slime,
        round: 4,
      );
      for (var k = 0; k < 3; k++) {
        dab(x + bend * (0.4 + k * 0.4), 50 + k * 4.4, 0xFFFFC4C8, w: 2, h: 2);
      }
    }
    // The coat, bought by somebody who had only had people described to
    // them.
    form(
      blob([
        (1, 36), (3, 24), (10, 12), (22, 4), (36, 1), (48, 3.4), (58, 9), //
        (66, 14), (74, 20), (80, 34), (78, 47), (58, 50), (34, 51), //
        (10, 49), (2, 44),
      ]),
      _coat,
      round: 14,
      firm: true,
      tone: (x, y) {
        // Herringbone, and folds.
        final weave = ((x + ((y * 0.5).floor().isEven ? y : -y)) * 0.8).floor();
        return (weave % 4 == 0 ? 0.55 : 0) + noise(x, y * 0.5, 9) * 1.8;
      },
    );
    form(
      blob([
        (5, 35), (30, 33), (55, 33.6), (79, 36), (79, 40), (55, 38), //
        (30, 38), (4, 40),
      ]),
      _leather,
      round: 2,
      base: 0.6,
    );
    form(box(37, 32, 46, 40) - box(39.4, 34, 43.6, 38), _brass, round: 2);
    for (final (x, y) in [(25.0, 14.0), (24.0, 23.0), (24.0, 44.0)]) {
      form(oval(x, y, 1.8, 1.8), _wood, round: 1);
    }
    wire([(20, 6), (18, 20), (19, 32)], _coat[5]);
    form(
      polygon([(48, 20), (60, 21.6), (59, 25), (48, 23.6)]),
      _coat,
      round: 1.4,
      base: 1,
    );
    // The head on its paws: two eyes shut and one, on the brow, not quite.
    form(
      blob([
        (62, 20), (66, 8), (74, 2.4), (83, 1.8), (92, 6), (98.6, 16), //
        (99, 30), (95, 42), (84, 47), (70, 45), (62, 34),
      ]),
      _slime,
      round: 12,
      firm: true,
      tone: (x, y) => noise(x, y, 4, 2) > 0.2 ? 1.1 : 0,
    );
    form(
      blob([(60, 17), (66, 12), (68, 24), (72, 38), (68, 49), (60, 42)]),
      _coat,
      round: 4,
      base: 0.8,
    );
    for (final (x, y, r) in [
      (90.0, 10.0, 1.6),
      (94.0, 21.0, 2.2),
      (71.0, 9.0, 1.8),
    ]) {
      form(oval(x, y, r, r * 0.8), _slime, round: 2, base: 2);
    }
    eye(81, 11, 5.2, iris: 0xFFFFB23E, deep: 0xFFC05A1A, dx: -0.3, dy: 0.2);
    form(oval(81, 8, 5.6, 3.6), _slime, round: 3);
    wire([(75.8, 10.4), (81, 11.6), (86.2, 10.4)], _slime[6], thick: 2);
    // Party spectacles with a nose and a moustache: the whole disguise.
    form(oval(76, 23, 6, 5.4) - oval(76, 23, 4.2, 3.8), _dark, round: 1.4);
    form(oval(91, 23, 6, 5.4) - oval(91, 23, 4.2, 3.8), _dark, round: 1.4);
    wire([(81.6, 22), (85.4, 22)], _dark[2], thick: 2);
    for (final x in [76.0, 91.0]) {
      wire([(x - 3, 23), (x, 25), (x + 3, 23)], _slime[7], thick: 2);
    }
    form(
      blob([
        (83.6, 22), (87, 28), (87.6, 32), (83, 34), (79, 31.6), //
        (81.4, 27),
      ]),
      _pink,
      round: 5,
    );
    form(
      blob([
        (83, 33), (89, 33.4), (96, 38), (98, 36), (94, 41.6), (87, 40), //
        (83, 37), (79, 40), (71, 41.6), (68, 36), (71, 38), (77, 33.4),
      ]),
      _wood,
      round: 3,
      base: 1,
      tone: (x, y) => (x * 1.4 + y).floor() % 3 == 0 ? -1.4 : 0,
    );
    // A tag round its neck, a paper cup, and what it dreams of.
    wire([(64, 38), (66, 45)], _paper[1]);
    form(polygon([(62, 44), (70, 45), (69, 53), (61, 52)]), _paper, round: 1);
    dab(63.4, 46.6, 0xFFB43A4A, w: 6, h: 2);
    dab(63.4, 49.4, 0xFF5B4B7A, w: 5);
    for (var i = 0; i < 3; i++) {
      final x = 90 + i * 4.0;
      final y = -4 - i * 7.0;
      final z = 2 + i * 0.9;
      wire([(x, y), (x + z, y)], 0xFFD8F4FF);
      wire([(x + z, y), (x, y + z)], 0xFFD8F4FF);
      wire([(x, y + z), (x + z, y + z)], 0xFFD8F4FF);
    }
  }

  void telephone() {
    // The cord coils off into nothing, still sparking.
    for (var a = 0.0; a < 60; a += 0.16) {
      final t = a / 60;
      dab(
        78 + t * 14 + math.sin(t * 7) * 4 + math.cos(a) * 2.6,
        52 + t * 24 + math.sin(a) * 1.3,
        math.sin(a) > 0 ? _dark[0] : _dark[3],
      );
    }
    for (final (x, y) in [
      (88.0, 78.0),
      (92.0, 81.0),
      (86.0, 82.0),
      (94.0, 77.0),
    ]) {
      dab(x, y, _flame[1], w: 2);
    }
    // Two aerials with rings that hum.
    for (final (x, tilt) in [(30.0, -5.0), (70.0, 5.0)]) {
      wire([(x, 14), (x + tilt, -14)], _steel[4], thick: 2);
      wire([(x, 14), (x + tilt, -14)], _steel[1]);
      for (var k = 0; k < 3; k++) {
        form(
          oval(x + tilt * (0.5 + k * 0.2), -2 - k * 4.4, 4.4 - k, 1.6) -
              oval(x + tilt * (0.5 + k * 0.2), -2 - k * 4.4, 2.8 - k, 0.6),
          _brass,
          round: 1,
        );
      }
      bulb(x + tilt, -16, 2.6, _aqua);
    }
    // The body.
    form(
      blob([
        (31, 14), (50, 12.6), (69, 14), (76, 24), (86, 36), (95, 45), //
        (96, 53), (88, 57), (50, 58.6), (12, 57), (4, 53), (5, 45), //
        (14, 36), (24, 24),
      ]),
      _wine,
      round: 13,
      firm: true,
      tone: (x, y) => noise(x, y, 14) * 0.9,
    );
    wire(
      [(8, 50), (30, 52.4), (50, 53), (70, 52.4), (92, 50)],
      _brass[2],
      thick: 2,
    );
    // The dial: marks nobody can read, and an eye that reads you.
    form(oval(50, 35, 19, 17), _brass, round: 3);
    form(oval(50, 35, 16.6, 14.8), _paper, round: 3);
    for (var i = 0; i < 10; i++) {
      final a = i / 10 * math.pi * 2 - 1.2;
      final x = 50 + math.cos(a) * 11.8;
      final y = 35 + math.sin(a) * 10.4;
      form(oval(x, y, 3.1, 2.9), _dark, round: 2);
      final mark = (i * 7 + seed) % 5;
      final glyph = [0xFF7CF0FF, 0xFFFFC860, 0xFFFF8AC0][i % 3];
      dab(x - 1, y - 1, glyph, w: 3);
      if (mark.isEven) dab(x - 1, y + 0.8, glyph, w: 2);
      if (mark > 1) dab(x, y - 1, glyph, h: 4);
      if (mark == 3) dab(x + 1, y, glyph, h: 3);
    }
    eye(
      50,
      35,
      6.6,
      iris: 0xFF5CE0B8,
      deep: 0xFF1F8A86,
      dx: 0.12,
      dy: -0.2,
      slit: true,
    );
    form(oval(50, 30.8, 6.8, 3), _wine, round: 3);
    // Prongs of the cradle.
    for (final x in [28.0, 72.0]) {
      form(
        blob([(x - 5, 18), (x - 4, 9), (x + 4, 9), (x + 5, 18)]),
        _brass,
        round: 3,
      );
    }
    // The receiver: two fat ends and a sagging back between them.
    form(
      blob([
        (1.4, 13), (4, 4), (11, 0.6), (19, 1.4), (27, 5), (38, 7.6), //
        (50, 8.4), (62, 7.6), (73, 5), (81, 1.4), (89, 0.6), (96, 4), //
        (98.6, 13), (98, 23), (92, 28), (82, 28), (76, 23), (72, 17), //
        (62, 16.6), (50, 17.4), (38, 16.6), (28, 17), (24, 23), (18, 28), //
        (8, 28), (2, 23),
      ]),
      _wine,
      round: 7,
      firm: true,
      tone: (x, y) => (y - 24.6).abs() < 0.8 ? 1.8 : -0.2,
    );
    for (final x in [13.0, 87.0]) {
      form(oval(x, 28, 9, 2.6), _dark, round: 2);
      for (var k = -2; k <= 2; k++) {
        dab(x + k * 2.8, 28, 0xFF7CF0FF);
      }
    }
    wire([(33, 9.4), (50, 11), (67, 9.4)], _wine[0]);
    // Somebody is on the line.
    for (var k = 0; k < 3; k++) {
      final r = 5.0 + k * 4;
      wire([
        for (var i = 0; i < 5; i++)
          (
            2 - math.cos(-0.7 + i * 0.35) * r * 0.5,
            27 + math.sin(-0.7 + i * 0.35) * r + 6,
          ),
      ], _plasma[1 + k]);
    }
  }

  void bowler() {
    // The beam, and a cup of tea on its way up.
    for (var y = py(42); y <= py(80); y++) {
      final v = ((y + 0.5 - top) / scale - 42) / 38;
      final wide = 15 + v * 13;
      for (var x = px(50 - wide); x <= px(50 + wide); x++) {
        final u = (((x + 0.5 - left) / scale - 50) / wide).abs();
        final lit = (1 - v) * (0.95 - u * 0.55);
        final grid = ((x * 5 + y * 3) % 8 + (x ~/ 2 + y) % 2 * 4) / 12;
        if (lit > grid * 0.95) {
          image.put(x, y, lit > 0.72 ? 0xFFE8FFD8 : 0xFF9CF0B4);
        }
      }
    }
    form(oval(50, 69, 9, 2.4), _white, round: 2);
    form(
      blob([(43.6, 60), (56.4, 60), (55, 67), (50, 69), (45, 67)]),
      _white,
      round: 4,
    );
    form(oval(50, 60.4, 6, 1.6), _leather, round: 2, base: 1);
    form(oval(57.6, 63, 3, 2.6) - oval(57.6, 63, 1.4, 1.2), _white, round: 1);
    wire([(45, 64), (50, 65.4), (55, 64)], 0xFF5C8AE0);
    wire([(48, 57), (49.6, 54), (47.6, 51)], _shine);
    wire([(52, 57), (53.6, 54), (51.8, 51)], 0xFFD8F4FF);
    // Works under the brim.
    form(
      blob([(16, 34), (50, 32), (84, 34), (74, 43), (50, 46.6), (26, 43)]),
      _steel,
      round: 5,
      firm: true,
      tone: (x, y) => (x * 0.32).floor().isEven ? 0.6 : 0,
    );
    form(oval(50, 44, 13, 3), _plasma + const [0xFF1D4A78], round: 3);
    for (var i = 0; i < 7; i++) {
      final x = 23 + i * 9.0;
      final y = 38.6 + (1 - math.pow((x - 50) / 30, 2)) * 2.4;
      bulb(
        x,
        y,
        2.4,
        [
          _aqua,
          const [0xFFFFFFFF, 0xFFFFE9A0, 0xFFFFC24A, 0xFFE07A2A, 0xFF6E2A14],
          _pink,
        ][i % 3],
      );
    }
    // The crown, and the brim that curls up at both ends.
    final crown = blob([
      (17, 28), (18, 14), (25, 4.6), (37, 0.8), (50, 0.4), (63, 0.8), //
      (75, 4.6), (82, 14), (83, 28), (50, 34),
    ]);
    form(
      crown,
      _felt,
      round: 15,
      firm: true,
      tone: (x, y) => noise(x, y, 1.6) * 1.2 + noise(x, y, 12, 4) * 0.8,
    );
    form(
      blob([(17, 18), (50, 22.6), (83, 18), (83.6, 27), (50, 32), (16.4, 27)]) &
          crown,
      _wine,
      round: 5,
      tone: (x, y) => (y * 1.1).floor().isEven ? 0.4 : 0,
    );
    form(
      blob([
        (0.6, 22), (3, 17.4), (7, 18.6), (12, 23.6), (24, 28.4), (50, 31.4), //
        (76, 28.4), (88, 23.6), (93, 18.6), (97, 17.4), (99.4, 22), //
        (95, 31), (80, 37), (50, 39.6), (20, 37), (5, 31),
      ]),
      _felt,
      round: 5,
      firm: true,
      tone: (x, y) => noise(x, y, 1.6) * 1.2 - 0.4,
    );
    wire([
      (3, 20), (12, 27), (28, 32), (50, 34.4), (72, 32), (88, 27), //
      (97, 20),
    ], _felt[0]);
    // Portholes in the band and a hatch with the captain looking out.
    for (final x in [28.0, 39.0, 61.0, 72.0]) {
      form(oval(x, 25.4 - math.pow((x - 50) / 30, 2) * 2, 2.6, 2.4), const [
        0xFFFFFFE8,
        0xFFFFE58E,
        0xFFF0A040,
        0xFF4A2412,
      ], round: 2);
    }
    porthole(
      50,
      13,
      8,
      _brass,
      inside: () {
        form(oval(50, 15.6, 4, 4), _violet, round: 4);
        eye(50, 12.6, 3, iris: 0xFF6BE08C, deep: 0xFF2A8A5C, dx: -0.1);
        form(oval(50, 9.4, 3, 1.2), _dark, round: 1);
      },
    );
    // A feather for an aerial.
    wire([(80, 20), (88, 6), (91, -10)], _steel[1]);
    for (var k = 0; k < 9; k++) {
      final y = 2 - k * 2.0;
      wire([(88.6 + k * 0.4, y), (93 + k * 0.3, y - 3)], _aqua[1 + k % 3]);
      wire([(88.6 + k * 0.4, y), (85.4 + k * 0.6, y - 3)], _aqua[2 + k % 2]);
    }
    bulb(91.6, -17, 1.8, _wine);
  }

  void snail() {
    // The shell.
    // Eyes on stalks, first, as they stand behind.
    for (final (x, y, dx) in [(83.0, -7.0, -0.2), (96.0, -4.0, 0.25)]) {
      form(
        tube([(88, 20), ((88 + x) / 2, 8), (x, y)], 2.4, 1.6),
        _pink,
        round: 2,
      );
      eye(x, y - 2, 4.4, iris: 0xFF5CC8FF, deep: 0xFF1F5CA8, dx: dx, dy: 0.1);
    }
    // The foot, sliding on nothing, and drops it leaves.
    form(
      blob([
        (0.6, 46), (8, 43), (20, 42), (50, 43), (68, 41), (74, 32), //
        (76, 20), (82, 13.4), (90, 13), (97, 18), (99, 27), (96, 37), //
        (90, 46), (82, 52), (60, 54), (30, 54), (10, 51),
      ]),
      _pink,
      round: 8,
      firm: true,
      tone: (x, y) => noise(x, y, 3) > 0.22 ? 1 : (y > 49 ? 0.8 : 0),
    );
    for (var x = 6.0; x < 84; x += 5) {
      final y = 50.4 - math.pow((x - 45) / 45, 4) * 3;
      wire([(x, y), (x + 1.4, y + 2.4)], _pink[5]);
    }
    for (final (x, y, r) in [
      (14.0, 58.0, 1.6),
      (30.0, 60.0, 2.2),
      (55.0, 59.0, 1.4),
    ]) {
      form(oval(x, y, r, r * 1.4), _plasma + const [0xFF1D4A78], round: 2);
    }
    // A smile, a cheek, a bow tie.
    wire([(88, 29), (92, 31.6), (96, 29.4)], _pink[6], thick: 2);
    form(
      oval(86.6, 26, 2.4, 1.6),
      const [0xFFFF9AA8, 0xFFF47C92, 0xFFE8687F, 0xFFD85A74],
      round: 2,
      outline: false,
    );
    for (final side in [-1, 1]) {
      form(
        polygon([(86, 41), (86 + side * 7, 37), (86 + side * 7, 45)]),
        _aqua,
        round: 2,
      );
    }
    form(oval(86, 41, 1.8, 1.8), _aqua, round: 2);
    // The shell: a wound-up dial that turns inwards.
    const cx = 40.0;
    const cy = 25.0;
    final shell = blob([
      (5, 30), (6, 18), (13, 8), (25, 1.8), (39, 0.4), (53, 2.6), (65, 9), //
      (72, 19), (73, 30), (69, 40), (58, 47), (40, 49), (20, 47), (9, 40),
    ]);
    form(shell, _brass, round: 6, firm: true);
    double spiral(double x, double y) {
      final dx = (x - cx) / 34;
      final dy = (y - cy) / 24.6;
      final d = math.sqrt(dx * dx + dy * dy);
      final a = math.atan2(dy, dx) / math.pi / 2;
      return math.log(math.max(d, 0.02)) / math.log(1.9) - a;
    }

    form(
      Shape(
        (x, y) {
          final dx = (x - cx - 0.4) / 30;
          final dy = (y - cy) / 21;
          return dx * dx + dy * dy < 1;
        },
        9,
        3,
        72,
        47,
      ),
      _aqua,
      round: 5,
      color: (x, y, tone) {
        final s = spiral(x, y);
        final f = s - s.floor();
        if (f < 0.1) return _brass[6];
        if (f < 0.24) return pick(_brass, tone + (f - 0.17) * 16, px(x), py(y));
        // Each turn of it a band of the dial, with the hours marked.
        final a = math.atan2((y - cy) / 24.6, (x - cx) / 34) / math.pi * 12;
        final tick = (a - a.floor()) < 0.16 && f > 0.5;
        if (tick) return _aqua[6];
        final round = (f - 0.62) * 5.4;
        return pick(_aqua, tone + round + 0.4, px(x), py(y));
      },
    );
    dial(cx, cy, 6.4, 0.7, ticks: 12);
    for (var i = 0; i < 18; i++) {
      final a = i / 18 * math.pi * 2;
      stud(cx - 0.8 + math.cos(a) * 32, cy + math.sin(a) * 22.8, _brass);
    }
    // The key in its back.
    form(tube([(12, 14), (5, 8)], 1.8), _steel, round: 1.6);
    form(
      (oval(4, 1.6, 3.6, 3.6) | oval(-1, 9.6, 3.6, 3.6)) -
          (oval(4, 1.6, 1.5, 1.5) | oval(-1, 9.6, 1.5, 1.5)),
      _steel,
      round: 1.8,
    );
  }

  void croissant() {
    for (final (x, y) in [(17.0, 38.0), (83.0, 38.0)]) {
      jet(x, y + 6, 4.4, 20, _plasma);
      form(
        polygon([
          (x - 4, y - 3), (x + 4, y - 3), (x + 6, y + 7), //
          (x - 6, y + 7),
        ]),
        _steel,
        round: 4,
      );
    }
    jet(50, 56, 5, 18, _plasma);
    form(polygon([(45, 49), (55, 49), (58, 58), (42, 58)]), _steel, round: 5);
    // Horns up, like a boat, ridge behind ridge.
    final body = blob([
      (2.4, 4), (7, 0.6), (13, 3), (19, 10.6), (28, 15.4), (39, 17.6), //
      (50, 18.2), (61, 17.6), (72, 15.4), (81, 10.6), (87, 3), (93, 0.6), //
      (97.6, 4), (99, 14), (95, 28), (86, 41), (70, 50.6), (50, 54), //
      (30, 50.6), (14, 41), (5, 28), (1, 14),
    ]);
    double ridge(double x) {
      // Seams crowd together towards the horns.
      final u = (x - 50) / 50;
      return u * (1.4 + u.abs() * 1.6) * 1.5;
    }

    form(
      body,
      _crust,
      round: 13,
      firm: true,
      tone: (x, y) {
        final lean = (y - 34) * 0.012 * (x < 50 ? -1 : 1);
        final s = ridge(x + lean * 26) + 0.5;
        final f = s - s.floor();
        final seam = f < 0.07 ? 2.8 : (f < 0.2 ? -1.2 : (f - 0.45) * 2.2);
        final flake = noise(x * 0.5, y * 1.4, 2.4) * 2.2;
        return seam + flake;
      },
    );
    // Portholes baked in, and a door.
    porthole(
      50,
      35,
      8.4,
      _brass,
      inside: () {
        form(oval(50, 38, 5, 4.4), _pink, round: 4);
        eye(47.8, 36, 2, iris: _ink, deep: _ink);
        eye(52.6, 36, 2, iris: _ink, deep: _ink);
        // A chef's hat, or what they take for one.
        form(
          oval(50, 31.6, 3.6, 2.2) | box(47.6, 31, 52.4, 33.6),
          _white,
          round: 2,
        );
      },
    );
    porthole(29.6, 31.4, 5.4, _brass, lit: seed.isOdd);
    porthole(70.4, 31.4, 5.4, _brass, lit: seed.isEven);
    porthole(14.4, 19.6, 3.8, _brass, lit: seed.isEven);
    porthole(85.6, 19.6, 3.8, _brass, lit: seed.isOdd);
    // Jam on the loose.
    form(
      blob([
        (35, 48), (42, 47), (46, 50), (44, 57), (41, 61), (38.6, 56), //
        (35, 53),
      ]),
      _wine,
      round: 4,
    );
    dab(38.4, 50, _wine[0], w: 3);
    form(oval(41, 66, 1.8, 2.4), _wine, round: 2);
    // Crumbs keep it company.
    for (var i = 0; i < 9; i++) {
      final x = 6 + random.nextDouble() * 88;
      final y = 54 + random.nextDouble() * 14;
      form(oval(x, y, 1.2, 0.9), _crust, round: 1, base: 1);
    }
    // Lamps at the tips.
    bulb(7.4, -2.4, 2.2, _wine);
    bulb(92.6, -2.4, 2.2, _slime);
  }
}
