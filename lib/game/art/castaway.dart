import 'dart:math' as math;

import 'forms.dart';
import 'pixel_image.dart';
import 'sky_pixels.dart' show bayer;

/// Art pixels across the castaway with his wreck, and frames of his dance.
const castawayWidth = 86;
const castawayHeight = 68;
const castawayFrames = 16;

/// Frames of it a second.
const castawayRate = 8;

/// He is drawn finer than the rest: this many pixels to an art pixel.
const castawayScale = 2;

const _ink = 0xFF170C1E;
const _brass = [
  0xFFFFF8D0, 0xFFFFE08C, 0xFFEDB653, 0xFFCC8B37, 0xFF9F6428, 0xFF70421D, //
  0xFF462814,
];
const _suit = [
  0xFFD8FFF4, 0xFF7FF0DC, 0xFF3CCFC4, 0xFF239FA8, 0xFF1B7489, 0xFF164F69, //
  0xFF112F48, 0xFF0A1424,
];
const _cape = [
  0xFFFFD0F4, 0xFFF48AD8, 0xFFCB55C0, 0xFF9438A6, 0xFF642988, 0xFF431D66, //
  0xFF2A1346, 0xFF140A24,
];
const _hair = [
  0xFFFFFFFF, 0xFFE9E4FF, 0xFFC4BCF0, 0xFF988FD4, 0xFF6F66AE, 0xFF4B447F, //
  0xFF2E2954, 0xFF161330,
];
const _skin = [
  0xFFFFE6D0, 0xFFFAC7A4, 0xFFEDAE88, 0xFFD38E6C, 0xFFAF6B52, 0xFF834A40, //
  0xFF35191E,
];
const _gold = [
  0xFFFFFCE0, 0xFFFFEC9A, 0xFFFFCB52, 0xFFE89C32, 0xFFB56D26, 0xFF7C451E, //
  0xFF321A12,
];
const _cream = [
  0xFFFFFFFF, 0xFFFFF7E6, 0xFFF0DDBE, 0xFFCDB493, 0xFF9C8268, 0xFF33262A, //
];

/// Baron Crater, a hapless villain of the game's own: he set off round the
/// Earth in a rocket built from a brass teapot, for a bet, and came down on
/// the wrong ball. Nobody came for him, so he became the Moon's first pop
/// star: round as a barrel, with star-shaped spectacles, a ringed quiff and a
/// comet for a cape. A sixth of the gravity does wonders for his leaps. The
/// last row of the image is the ground; [frame] runs from 0 to
/// [castawayFrames].
PixelImage castaway(int frame) {
  final image = PixelImage(
    castawayWidth * castawayScale,
    castawayHeight * castawayScale,
  );
  final ground = image.height - 1;
  _teapotRocket(image, ground);
  _music(image, ground, frame % castawayFrames);
  _star(image, 42, ground.toDouble(), frame % castawayFrames);
  return image;
}

int _pick(List<int> ramp, double tone, int x, int y) =>
    ramp[(tone + (bayer(x, y) - 0.5) * 0.7).round().clamp(0, ramp.length - 1)];

void _ball(
  PixelImage image,
  double cx,
  double cy,
  double rx,
  double ry,
  List<int> ramp, {
  int? outline,
  double Function(int x, int y)? grain,
}) {
  bool within(int x, int y) =>
      math.pow((x - cx) / rx, 2) + math.pow((y - cy) / ry, 2) <= 1;
  for (var y = (cy - ry).floor(); y <= cy + ry; y++) {
    for (var x = (cx - rx).floor(); x <= cx + rx; x++) {
      if (!within(x, y)) continue;
      final edge =
          outline != null &&
          !(within(x - 1, y) &&
              within(x + 1, y) &&
              within(x, y - 1) &&
              within(x, y + 1));
      final u = (x - cx) / rx;
      final v = (y - cy) / ry;
      // Lit from the upper left, with light bounced back below.
      final lit = -(u * 0.6 + v * 0.62);
      final z = math.sqrt(math.max(0, 1 - u * u - v * v));
      var tone = (1 - (lit + z * 0.55)) / 1.7 * ramp.length;
      if (v > 0.72 && u > 0) tone -= 1;
      tone += grain?.call(x, y) ?? 0;
      image.put(x, y, edge ? outline : _pick(ramp, tone, x, y));
    }
  }
}

/// The rocket: a pot-bellied brass teapot with fins, spout down in the dust.
void _teapotRocket(PixelImage image, int ground) {
  const angle = 0.62;
  final cos = math.cos(angle);
  final sin = math.sin(angle);
  const cx = 120.0;
  final cy = ground - 27.0;

  /// Half as thick as the rocket is, [a] along it from its middle.
  double half(double a) {
    if (a < -41 || a > 35) return -1;
    if (a < -22) return 4.6 + (a + 41) * 0.17;
    if (a < 22) return 22 * math.sqrt(1 - math.pow(a / 25, 2));
    return 10.4 + (a - 22) * 0.5;
  }

  for (var y = 0; y <= ground; y++) {
    for (var x = 72; x < image.width; x++) {
      final a = (x - cx) * cos - (y - cy) * sin;
      final b = (x - cx) * sin + (y - cy) * cos;
      final h = half(a);
      if (h < 0) continue;
      final v = b / math.max(1, h);
      // Fins, riveted on, with a chequered edge.
      final fin = h + (a - 18) * 0.95;
      if (a > 18 && b.abs() >= h && b.abs() < fin) {
        final rim = fin - b.abs() < 1.3 || a > 33.6;
        final band = fin - b.abs() < 5;
        image.put(
          x,
          y,
          rim
              ? 0xFF2C0B16
              : band
              ? ((a ~/ 3).isEven ? 0xFFF4E8D8 : 0xFFB63A48)
              : _pick(
                  const [0xFFE8707A, 0xFFC94656, 0xFF9E2F44, 0xFF6E2034],
                  b < 0 ? 0.8 : 2.2,
                  x,
                  y,
                ),
        );
        continue;
      }
      // The handle, a curl on its back.
      final ring = math.sqrt(math.pow(a - 2, 2) + math.pow(b + 25, 2));
      if (v < -1 && (ring - 13).abs() < 2.8) {
        final t = (ring - 10.2) / 5.6;
        image.put(
          x,
          y,
          (ring - 13).abs() > 2
              ? _brass[6]
              : _pick(_brass, b < -30 ? 3.6 - t * 3.4 : 1 + t * 3, x, y),
        );
        continue;
      }
      if (v.abs() > 1) continue;
      final edge = b.abs() > h - 1.1 || a < -40 || a > 34;
      // Round, polished, with a dent or two.
      var tone = v < -0.55
          ? 1.6 + (v + 1) * -2
          : v < -0.2
          ? 0.5
          : 1 + (v + 0.2) * 4.6;
      final dent = math.pow((a - 11) / 5, 2) + math.pow((b - 8) / 4, 2);
      if (dent < 1) tone += b < 8 ? 1.5 : -1.5;
      for (final seam in const [-22, -12, 12, 22]) {
        final off = a - seam;
        if (off.abs() < 0.6) tone = 5.4;
        if (off > 0.6 && off < 1.7) tone -= 1.1;
        // Rivets both sides of the seam.
        if ((off.abs() - 3).abs() < 0.7 && b.round() % 5 == 0) tone -= 1.8;
        if ((off.abs() - 3).abs() < 0.7 && b.round() % 5 == 1) tone += 1.6;
      }
      // Soot at the engine end, a green tinge of verdigris on the spout.
      if (a > 24) tone += (a - 24) * 0.22;
      var color = edge ? _brass[6] : _pick(_brass, tone, x, y);
      if (!edge && a < -26 && bayer(x, y) < 0.22) color = 0xFF5E9C82;
      image.put(x, y, color);
      // The porthole: a bolted rim, cracked glass, and a curtain within.
      final port = math.sqrt(a * a + b * b);
      if (port < 11) {
        final bolt = (math.atan2(b, a) / math.pi * 6 + 12) % 1 < 0.3;
        image.put(
          x,
          y,
          port > 10
              ? _brass[6]
              : port > 7.4
              ? (bolt && port > 8 && port < 9.6
                    ? _brass[5]
                    : _pick(_brass, 1.4 + (a + b) * 0.16, x, y))
              : port > 6.6
              ? _ink
              : (a + b * 1.4).abs() < 0.7 ||
                    (a - b * 0.6 - 1).abs() < 0.6 && b > 0
              ? 0xFFF4FFFF
              : a > 2.4
              ? (a.round().isEven ? 0xFFC04A5A : 0xFF8E2F44)
              : b < -1
              ? 0xFF8FDCEC
              : 0xFF3A7896,
        );
      }
    }
  }
  // The lid on its belly has sprung open on a chain.
  _ball(image, 141, cy - 25, 8, 4, _brass, outline: _brass[6]);
  _ball(image, 141, cy - 31, 2.6, 2.6, _brass, outline: _brass[6]);
  // Dust heaped where it dug in, with clods.
  const dust = [0xFFF4F3EF, 0xFFC0BFBD, 0xFF8B8B8E, 0xFF595A60];
  for (var x = 72; x < 122; x++) {
    final top = 9.6 - math.pow((x - 94) / 9.5, 2) + math.sin(x * 1.3) * 0.9;
    for (var k = 0; k < top; k++) {
      image.put(
        x,
        ground - k,
        k > top - 1.3
            ? dust[0]
            : _pick(dust, 1 + (x - 84) / 18 + (x * 7 + k * 3) % 5 * 0.2, x, k),
      );
    }
  }
}

/// The teapot sings along: notes and rings of sound off its lid.
void _music(PixelImage image, int ground, int frame) {
  final pen = FormPainter(image, left: 0, top: 0, scale: 1);
  const colors = [0xFFFF9AD8, 0xFF8FF5E4, 0xFFFFE27A];
  for (var i = 0; i < 3; i++) {
    final t = (frame / castawayFrames + i / 3) % 1;
    final x = 146 + math.sin(t * 9 + i) * 5 + t * 8;
    final y = ground - 62 - t * 50;
    if (t > 0.9) continue;
    pen.form(oval(x, y, 2.8, 2.1, -0.4), [
      0xFFFFFFFF,
      colors[i],
      colors[i],
      _ink,
    ], round: 2);
    pen.wire([(x + 2, y), (x + 2, y - 8)], colors[i]);
    pen.wire([(x + 2, y - 8), (x + 5, y - 5.4)], colors[i], thick: 2);
  }
}

/// One moment of the dance: how far off the ground he is, how deep his
/// knees are bent and his hips swung; then hands from his shoulders and feet
/// from under his hips.
typedef _Pose = ({
  double lift,
  double bend,
  double sway,
  Spot left,
  Spot right,
  Spot footLeft,
  Spot footRight,
});

_Pose _pose(
  double lift,
  double bend,
  double sway,
  Spot left,
  Spot right,
  Spot footLeft,
  Spot footRight,
) => (
  lift: lift,
  bend: bend,
  sway: sway,
  left: left,
  right: right,
  footLeft: footLeft,
  footRight: footRight,
);

/// Hips to one side and the other, a crouch, a leap that lasts and lasts
/// with his legs flung wide, and down again with a stagger.
final _dance = [
  _pose(0, 0, -4, (-19, 6), (16, -14), (-11, 0), (9, 0)),
  _pose(0, 3, 0, (-20, -2), (20, -4), (-11, 0), (9, 0)),
  _pose(0, 0, 4, (-16, -14), (19, 6), (-9, 0), (11, 0)),
  _pose(0, 3, 0, (-20, -4), (20, -2), (-9, 0), (11, 0)),
  _pose(0, 0, -4, (-14, -18), (16, 8), (-11, 0), (9, 0)),
  _pose(0, 4, 0, (-18, 8), (18, 8), (-11, 0), (10, 0)),
  _pose(0, 9, 0, (-15, 14), (15, 14), (-12, 0), (12, 0)),
  _pose(8, 0, 0, (-19, 0), (19, 0), (-7, -1), (7, -1)),
  _pose(17, 0, 1, (-20, -12), (20, -12), (-17, -8), (17, -8)),
  _pose(23, 0, 2, (-15, -19), (15, -19), (-24, -15), (24, -15)),
  _pose(25, 0, 2, (-20, -13), (20, -13), (-25, -17), (25, -17)),
  _pose(22, 0, 1, (-22, -4), (22, -4), (-20, -12), (20, -12)),
  _pose(14, 0, 0, (-21, 2), (21, 2), (-11, -4), (12, -4)),
  _pose(4, 0, -1, (-20, -6), (20, -6), (-9, 0), (9, 0)),
  _pose(0, 9, -3, (-21, 3), (21, -3), (-13, 0), (12, 0)),
  _pose(0, 3, -5, (-20, 6), (18, -10), (-12, 0), (9, 0)),
];

void _star(PixelImage image, double cx, double ground, int frame) {
  final pen = FormPainter(image, left: 0, top: 0, scale: 1, seed: 11);
  final pose = _dance[frame];
  final before = _dance[(frame + castawayFrames - 1) % castawayFrames];
  final x = cx + pose.sway;
  final y = ground - 40 - pose.lift + pose.bend;
  final hip = y + 9;
  final shoulder = y - 11;

  /// Sequins catch the light in turn.
  double sequins(double px, double py) {
    final cell = px.floor() ~/ 2 * 7 + py.floor() ~/ 2 * 13 + frame * 3;
    return cell % 11 == 0 ? -2.6 : (cell % 5 == 0 ? 0.7 : 0);
  }

  // The cape trails behind whatever he does, and scatters stars.
  final drag = (before.sway - pose.sway) * 1.6;
  final rise = (pose.lift - before.lift) * 1.1;
  final wave = math.sin(frame / castawayFrames * math.pi * 4) * 3;
  pen.form(
    blob([
      (x - 11, shoulder - 3),
      (x + 11, shoulder - 3),
      (x + 20 + drag, y + 4 - rise * 0.4),
      (x + 25 + drag * 1.6 + wave, y + 19 + rise),
      (x + 16 + drag, y + 23 + rise),
      (x + 6 + drag, y + 20 + rise),
      (x - 6 + drag, y + 24 + rise),
      (x - 17 + drag, y + 21 + rise),
      (x - 25 + drag * 1.6 + wave, y + 18 + rise),
      (x - 20 + drag, y + 4 - rise * 0.4),
    ]),
    _cape,
    round: 7,
    base: 1,
    tone: (px, py) =>
        math.sin((px - x) * 0.55 + (py - y) * 0.06) * 1.3 +
        ((px.floor() * 5 + py.floor() * 11) % 37 == 0 ? -4 : 0),
  );
  // Flared trousers and boots with soles that glow.
  for (final (side, foot) in [(-1, pose.footLeft), (1, pose.footRight)]) {
    final fx = x - pose.sway * 0.6 + foot.$1;
    final fy = ground - pose.lift + foot.$2 - 5;
    final from = (x + side * 6.0, hip);
    final knee = (
      (from.$1 + fx) / 2 + side * (1.5 + pose.bend * 0.7),
      (hip + fy) / 2 - pose.bend * 0.2,
    );
    pen.form(
      tube([from, knee, (fx, fy - 2)], 5.2, 7.4),
      _suit,
      round: 5,
      tone: sequins,
    );
    pen.form(
      blob([
        (fx - 6, fy - 1),
        (fx + 5, fy - 1),
        (fx + 6 + side * 2, fy + 3),
        (fx - 5 + side * 3, fy + 3),
      ]),
      _cream,
      round: 3,
    );
    pen.form(
      box(fx - 6 + side * 2, fy + 2, fx + 6 + side * 2, fy + 5.6),
      const [0xFFFFFFFF, 0xFFFFE27A, 0xFFFF9A4A, 0xFFE8506A, 0xFF4A1430],
      round: 2,
      tone: (px, py) => ((px - fx).floor() + frame) % 6 < 3 ? -0.6 : 1,
    );
    // Moon dust when he comes down.
    if (pose.bend >= 9 && before.lift > 0) {
      for (var i = 0; i < 7; i++) {
        pen.dab(
          fx + side * (6 + i * 1.8),
          ground - 1 - (i * 5 % 7),
          i.isEven ? 0xFFE8E6E2 : 0xFF9A9A9E,
          w: 2,
        );
      }
    }
  }

  void arm(int side, Spot hand, {required bool microphone}) {
    final sx = x + side * 14.0;
    final hx = x + side * 13 + hand.$1;
    final hy = shoulder + 2 + hand.$2;
    final elbow = ((sx + hx) / 2 + side * 2.4, (shoulder + 2 + hy) / 2 + 4.0);
    pen.form(
      tube([(sx, shoulder + 2), elbow, (hx, hy)], 4.4, 4),
      _suit,
      round: 4,
      tone: sequins,
    );
    // Fringe along the sleeve swings with it.
    for (var i = 0; i < 6; i++) {
      final t = i / 6;
      final px = sx + (hx - sx) * t;
      final py = shoulder + 2 + (hy - shoulder - 2) * t + 6 * (1 - t) * t * 4;
      pen.wire([
        (px, py + 3),
        (px - rise * 0.1 - drag * 0.2, py + 8 + i % 2),
      ], i.isEven ? _gold[1] : _gold[3]);
    }
    pen.form(oval(hx, hy, 4.6, 4.2), _gold, round: 2);
    final reach = math.sqrt(hand.$1 * hand.$1 + hand.$2 * hand.$2);
    final ux = hand.$1 / reach;
    final uy = hand.$2 / reach;
    pen.form(oval(hx + ux * 4, hy + uy * 4, 3.8, 3.6), _skin, round: 4);
    if (!microphone) {
      // Fingers spread.
      for (final turn in const [-0.7, 0.0, 0.7]) {
        final fx = ux * math.cos(turn) - uy * math.sin(turn);
        final fy = ux * math.sin(turn) + uy * math.cos(turn);
        pen.form(
          tube([
            (hx + ux * 5 + fx, hy + uy * 5 + fy),
            (hx + ux * 5 + fx * 5, hy + uy * 5 + fy * 5),
          ], 1.5),
          _skin,
          round: 2,
        );
      }
      return;
    }
    // A microphone made from the spout, with a star on it.
    final mx = hx + ux * 5;
    final my = hy + uy * 5;
    pen.form(tube([(mx, my + 3), (mx, my - 6)], 1.6), _brass, round: 2);
    pen.form(_starShape(mx, my - 9, 5.4, frame * 0.2), _gold, round: 3);
  }

  arm(-1, pose.left, microphone: false);
  // The great round middle.
  pen.form(oval(x, y, 18.5, 17.5), _suit, round: 15, tone: sequins);
  // A shirt open further than it ought to be, a chain and a small planet.
  pen.form(
    blob([
      (x - 7, y - 16),
      (x + 7, y - 16),
      (x + 4, y - 3),
      (x, y + 4),
      (x - 4, y - 3),
    ]),
    _skin,
    round: 8,
  );
  for (final (dx, dy) in const [(-2, -6), (1, -4), (2, -8), (0, -1)]) {
    pen.wire([
      (x + dx, y + dy),
      (x + dx + 1, y + dy + 1.6),
    ], const [0xFF8A6A6E, 0xFF6E4E56][dx.abs() % 2]);
  }
  pen.wire([(x - 6, y - 14), (x, y - 5), (x + 6, y - 14)], _gold[1]);
  pen.form(oval(x, y - 4, 2.8, 2.8), _cape, round: 3);
  pen.wire([(x - 4, y - 3), (x + 4, y - 5)], _gold[0]);
  // Lightning down his sides, a belt with a ringed buckle.
  for (final side in const [-1, 1]) {
    pen.wire(
      [
        (x + side * 13, y - 9),
        (x + side * 9, y - 1),
        (x + side * 13, y),
        (x + side * 9, y + 8),
      ],
      _gold[1],
      thick: 2,
    );
  }
  pen.form(
    blob([
          (x - 18, y + 7),
          (x, y + 11),
          (x + 18, y + 7),
          (x + 17, y + 12),
          (x, y + 16),
          (x - 17, y + 12),
        ]) &
        oval(x, y, 18.5, 17.5),
    _cape,
    round: 3,
  );
  pen.form(oval(x, y + 12.4, 5, 4.4), _gold, round: 4);
  pen.form(
    oval(x, y + 12.4, 9, 2.2, -0.3) - oval(x, y + 12, 6.4, 1.2, -0.3),
    _gold,
    round: 1.4,
    base: 1,
  );
  // A collar like a pair of wings.
  for (final side in const [-1, 1]) {
    pen.form(
      polygon([
        (x + side * 2, shoulder + 1),
        (x + side * 9, shoulder - 6),
        (x + side * 25, shoulder - 13),
        (x + side * 20, shoulder - 5),
        (x + side * 23, shoulder - 2),
        (x + side * 13, shoulder + 5),
        (x + side * 6, shoulder + 8),
      ]),
      _gold,
      round: 4,
      tone: (px, py) => ((px - x).abs() + py - y).floor() % 5 == 0 ? 1.4 : 0,
    );
  }

  // The head, nodding to the beat.
  final nod = frame.isOdd ? 1.0 : 0.0;
  final hx = x + pose.sway * 0.4;
  final hy = shoulder - 15 + nod;
  // A quiff that turns over like a wave, with a ring round it.
  final ring = oval(hx + 1, hy - 14, 19, 4.6, -0.18);
  final hole = oval(hx + 1, hy - 14.4, 15.6, 2.4, -0.18);
  pen.form(ring - hole, _gold, round: 1.6, base: 0.6);
  pen.form(
    blob([
      (hx - 12, hy + 1),
      (hx - 13, hy - 9),
      (hx - 9, hy - 19),
      (hx + 1, hy - 25),
      (hx + 12, hy - 24 - rise * 0.2),
      (hx + 18, hy - 17 - rise * 0.3),
      (hx + 14, hy - 13),
      (hx + 11, hy - 16),
      (hx + 13, hy - 6),
      (hx + 12, hy + 1),
    ]),
    _hair,
    round: 6,
    tone: (px, py) =>
        math.sin(
          math.sqrt(math.pow(px - hx - 12, 2) + math.pow(py - hy + 10, 2)) *
              1.7,
        ) *
        1.2,
  );
  pen.form(
    (ring - hole) & box(hx - 30, hy - 15.4 + 1, hx + 30, hy),
    _gold,
    round: 1.6,
  );
  for (final side in const [-1, 1]) {
    pen.form(oval(hx + side * 12, hy + 2, 2.8, 3.6), _skin, round: 3);
  }
  pen.form(
    blob([
      (hx - 11.4, hy - 6),
      (hx - 5, hy - 9),
      (hx + 5, hy - 9),
      (hx + 11.4, hy - 6),
      (hx + 12, hy + 3),
      (hx + 8, hy + 11),
      (hx, hy + 13.4),
      (hx - 8, hy + 11),
      (hx - 12, hy + 3),
    ]),
    _skin,
    round: 9,
  );
  for (final side in const [-1, 1]) {
    pen.form(
      oval(hx + side * 8.4, hy + 4.4, 2.6, 1.8),
      const [0xFFFFA79C, 0xFFF48E88, 0xFFE67C7C, 0xFFD26A70],
      round: 2,
      outline: false,
    );
    // Bushy brows, up and down in turn.
    final up = (frame ~/ 2).isEven == (side < 0) ? 1.0 : 0.0;
    pen.wire(
      [
        (hx + side * 1.6, hy - 5.4 - up),
        (hx + side * 6, hy - 8 - up),
        (hx + side * 10, hy - 6 - up),
      ],
      _hair[1],
      thick: 2,
    );
    // Star-shaped spectacles.
    pen.form(_starShape(hx + side * 5.6, hy - 1, 6.4, 0), _cape, round: 3);
    pen.form(
      _starShape(hx + side * 5.6, hy - 1, 4.2, 0),
      const [0xFFFFFFFF, 0xFFB0F8FF, 0xFF4CC8E8, 0xFF2A6CB0, 0xFF1C2C66],
      round: 3,
      outline: false,
    );
    pen.dab(hx + side * 5.6 - 2, hy - 3, 0xFFFFFFFF, w: 2);
  }
  // A grin under the moustache he came with, waxed to points.
  pen.form(
    blob([
      (hx - 5, hy + 7), (hx + 5, hy + 7), (hx + 3, hy + 11), //
      (hx - 3, hy + 11),
    ]),
    const [0xFFFFFFFF, 0xFFFFFFFF, 0xFFF0E8F4, _ink],
    round: 2,
  );
  pen.form(
    blob([
      (hx, hy + 4),
      (hx + 6, hy + 4),
      (hx + 12, hy + 7),
      (hx + 17, hy + 3),
      (hx + 15, hy + 9),
      (hx + 8, hy + 9.6),
      (hx, hy + 7.4),
      (hx - 8, hy + 9.6),
      (hx - 15, hy + 9),
      (hx - 17, hy + 3),
      (hx - 12, hy + 7),
      (hx - 6, hy + 4),
    ]),
    _hair,
    round: 3,
    tone: (px, py) => (px + py).floor() % 3 == 0 ? 0.8 : 0,
  );
  pen.form(oval(hx, hy + 2.6, 3, 2.6), const [
    0xFFFFC8B8, 0xFFF59A8A, 0xFFDE746C, 0xFFB5524F, 0xFF4E1D26, //
  ], round: 3);
  arm(1, pose.right, microphone: true);
  // Glints that go off all over him.
  for (var i = 0; i < 2; i++) {
    final a = (frame * 5 + i * 7) % 16 / 16 * math.pi * 2;
    final gx = x + math.cos(a) * 14;
    final gy = y + math.sin(a) * 12;
    pen.wire([(gx - 3, gy), (gx + 3, gy)], 0xFFFFFFFF);
    pen.wire([(gx, gy - 3), (gx, gy + 3)], 0xFFFFFFFF);
  }
}

Shape _starShape(double cx, double cy, double r, double turn) => polygon([
  for (var i = 0; i < 10; i++)
    (
      cx + math.sin(i * math.pi / 5 + turn) * (i.isEven ? r : r * 0.52),
      cy - math.cos(i * math.pi / 5 + turn) * (i.isEven ? r : r * 0.52),
    ),
]);
