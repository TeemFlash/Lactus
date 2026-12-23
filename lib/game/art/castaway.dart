import 'dart:math' as math;

import 'pixel_image.dart';
import 'sky_pixels.dart' show bayer;

/// Art pixels across the castaway with his wreck, and frames of his waving.
const castawayWidth = 66;
const castawayHeight = 48;
const castawayFrames = 4;

/// Baron Crater, a hapless villain of the game's own: he set off round the
/// Earth in a rocket built from a brass teapot, for a bet, and came down on
/// the wrong ball. Round as a barrel, in a plum tailcoat and a tall teal hat over
/// his glass helmet, he waves a handkerchief at every ball that goes by.
/// The last row of the image is the ground; [frame] runs from 0 to
/// [castawayFrames].
PixelImage castaway(int frame) {
  final image = PixelImage(castawayWidth, castawayHeight);
  const ground = castawayHeight - 1;
  _teapotRocket(image, ground);
  _baron(image, 16, ground, frame);
  return image;
}

void _ellipse(
  PixelImage image,
  double cx,
  double cy,
  double rx,
  double ry,
  List<int> ramp, {
  int? outline,
}) {
  for (var y = (cy - ry - 1).floor(); y <= cy + ry + 1; y++) {
    for (var x = (cx - rx - 1).floor(); x <= cx + rx + 1; x++) {
      final u = (x - cx) / rx;
      final v = (y - cy) / ry;
      final r = u * u + v * v;
      if (r > 1) continue;
      final edge = r > 1 - 1.7 / math.min(rx, ry);
      final tone = (u * 0.8 + v * 0.7 + 1) / 2 * (ramp.length - 0.6);
      image.put(
        x,
        y,
        edge && outline != null
            ? outline
            : ramp[(tone + (bayer(x, y) - 0.5) * 0.6).round().clamp(
                0,
                ramp.length - 1,
              )],
      );
    }
  }
}

/// The rocket: a pot-bellied brass teapot with fins, spout down in the dust.
void _teapotRocket(PixelImage image, int ground) {
  const brass = [0xFFFFF0B8, 0xFFF6C863, 0xFFD2933A, 0xFF9C6226, 0xFF66391A];
  const dark = 0xFF2A150C;
  const angle = 0.62;
  final cos = math.cos(angle);
  final sin = math.sin(angle);
  const cx = 46.0;
  final cy = ground - 13.0;
  for (var y = 0; y <= ground; y++) {
    for (var x = 24; x < castawayWidth; x++) {
      // Along the rocket, from the spout (negative) to the engine.
      final a = (x - cx) * cos - (y - cy) * sin;
      final b = (x - cx) * sin + (y - cy) * cos;
      double half(double a) {
        if (a < -20 || a > 17) return -1;
        if (a < -11) return 2.4 + (a + 20) * 0.16;
        if (a < 11) return 11 * math.sqrt(1 - math.pow(a / 12.4, 2));
        return 5.0 + (a - 11) * 0.5;
      }

      final h = half(a);
      final v = b / math.max(1, h);
      // Fins of patched steel at the engine.
      if (h > 0 && a > 9 && b.abs() < h + (a - 9) * 0.9 && b.abs() >= h) {
        image.put(
          x,
          y,
          b.abs() > h + (a - 9) * 0.9 - 1 ? 0xFF3A1020 : 0xFFB23A4A,
        );
        continue;
      }
      // The handle, a ring on its back.
      final ring = math.sqrt(math.pow(a - 1, 2) + math.pow(b + 12, 2));
      if (h > 0 && v < -1 && (ring - 6.5).abs() < 1.5) {
        image.put(x, y, ring > 6.6 ? brass[1] : brass[3]);
        continue;
      }
      if (h <= 0 || v.abs() > 1) continue;
      final edge = b.abs() > h - 1.1 || a < -19 || a > 16;
      var tone = 1.9 + v * 2.1 + (bayer(x, y) - 0.5) * 0.7;
      if (a.round() == -11 || a.round() == 11) tone = 4;
      if (a.round() == 5 || a.round() == -5) {
        tone += b.round() % 4 == 0 ? -1.6 : 1;
      }
      image.put(
        x,
        y,
        edge ? dark : brass[tone.round().clamp(0, brass.length - 1)],
      );
      // A porthole with a crack across it.
      final port = math.sqrt(a * a + b * b);
      if (port < 5) {
        image.put(
          x,
          y,
          port > 3.7
              ? dark
              : (a + b).abs() < 0.8
              ? 0xFFF2FFFF
              : (b < 0 ? 0xFF7FD6E8 : 0xFF34708F),
        );
      }
    }
  }
  // Dust heaped where it dug in.
  for (var x = 23; x < 46; x++) {
    final heap = (4.6 - math.pow((x - 33) / 5.4, 2)).round();
    for (var k = 0; k < heap; k++) {
      image.put(
        x,
        ground - k,
        k == heap - 1 ? 0xFFDBDAD6 : (x < 33 ? 0xFFA5A5A5 : 0xFF717276),
      );
    }
  }
}

void _baron(PixelImage image, int cx, int ground, int frame) {
  const ink = 0xFF1A0E22;
  const coat = [0xFFC78BE0, 0xFF9350B8, 0xFF6E3392, 0xFF4C2169];
  void rect(int x, int y, int w, int h, int color) {
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        image.put(x + i, y + j, color);
      }
    }
  }

  // Thin striped legs in pointed boots.
  for (final x in [cx - 5, cx + 3]) {
    for (var y = ground - 6; y < ground - 1; y++) {
      rect(x, y, 3, 1, y.isEven ? 0xFFF2E9D2 : 0xFF3F3550);
    }
    rect(x - 2, ground - 1, 5, 2, ink);
    image.put(x - 3, ground - 1, ink);
  }
  // Tails of the coat, then the great round middle with a cream waistcoat.
  rect(cx + 7, ground - 9, 4, 4, coat[3]);
  _ellipse(image, cx + 0.0, ground - 13.0, 11, 9.4, coat, outline: ink);
  _ellipse(image, cx - 1.0, ground - 12.0, 5.4, 7, const [
    0xFFFFF7DE,
    0xFFF0E0B6,
    0xFFCDB585,
  ]);
  for (final y in [ground - 15, ground - 12, ground - 9]) {
    image.put(cx - 2, y, 0xFFE3A02C);
    image.put(cx - 1, y, 0xFF8A5418);
  }
  // One arm on his hip.
  for (final (dx, dy) in const [
    (9, -17),
    (10, -16),
    (11, -15),
    (12, -14),
    (12, -13),
    (11, -12),
    (10, -11), //
  ]) {
    rect(cx + dx, ground + dy, 2, 2, coat[2]);
  }
  rect(cx + 8, ground - 11, 3, 2, 0xFFF4F0F8);
  // The other one waves a red spotted handkerchief.
  final swing = const [0, 1, 2, 1][frame % castawayFrames];
  final hand = (cx - 13 - swing, ground - 27 + swing);
  for (var k = 0; k <= 9; k++) {
    final x = (cx - 9 + (hand.$1 - cx + 9) * k / 9).round();
    final y = (ground - 17 + (hand.$2 - ground + 17) * k / 9).round();
    rect(x, y, 2, 2, coat[k < 5 ? 1 : 0]);
  }
  rect(hand.$1, hand.$2 - 1, 3, 2, 0xFFF4F0F8);
  for (var j = 0; j < 6; j++) {
    for (var i = 0; i < 6 - j ~/ 2; i++) {
      final lift = ((i + frame) % 4 == 0) ? 1 : 0;
      image.put(
        hand.$1 - 1 + i - (swing == 2 ? 1 : 0),
        hand.$2 - 7 + j + lift,
        (i + j * 2) % 5 == 0 ? 0xFFFFF0F0 : (i > 3 ? 0xFFA82436 : 0xFFE2465A),
      );
    }
  }
  // His head in the glass helmet: a red nose, small cross eyes and an
  // enormous white moustache that curls up at both ends.
  final hy = ground - 26;
  _ellipse(image, cx + 0.0, hy + 0.0, 8.4, 7.6, const [
    0xFF4C6E92,
    0xFF34506F,
    0xFF25394F,
  ], outline: 0xFFBFF0FF);
  _ellipse(image, cx + 0.0, hy + 0.4, 5.6, 5.6, const [
    0xFFFFDCC0,
    0xFFF2B690,
    0xFFC98460,
  ]);
  rect(cx - 4, hy - 3, 3, 1, 0xFFF4F0F8);
  rect(cx + 2, hy - 3, 3, 1, 0xFFF4F0F8);
  image.put(cx - 2, hy - 1, ink);
  image.put(cx + 2, hy - 1, ink);
  rect(cx - 1, hy, 2, 2, 0xFFE2605A);
  for (final (dx, dy) in const [
    (0, 2), (1, 2), (2, 2), (3, 3), (4, 3), (5, 2), (6, 1), (6, 0), //
    (1, 3), (2, 3), (3, 2), (4, 2), (5, 3), (2, 4), (1, 4),
  ]) {
    image.put(cx + dx, hy + dy, dy == 4 ? 0xFFCFC8DA : 0xFFFFFFFF);
    image.put(cx - 1 - dx, hy + dy, dy == 4 ? 0xFFCFC8DA : 0xFFFFFFFF);
  }
  image.put(cx - 5, hy - 5, 0xFFFFFFFF);
  image.put(cx - 6, hy - 4, 0xFFFFFFFF);
  // The hat, outside the helmet where it does him no good.
  final brim = hy - 8;
  rect(cx - 7, brim, 15, 2, 0xFF0A2B30);
  rect(cx - 6, brim, 12, 1, 0xFF2E9A98);
  for (var y = brim - 9; y < brim; y++) {
    for (var x = cx - 4; x <= cx + 5; x++) {
      final edge = x == cx - 4 || x == cx + 5 || y == brim - 9;
      final band = y >= brim - 3;
      image.put(
        x,
        y,
        edge
            ? 0xFF0A2B30
            : band
            ? (x < cx ? 0xFFFFD257 : 0xFFC98427)
            : (x < cx - 1
                  ? 0xFF63D0C4
                  : (x < cx + 3 ? 0xFF2E9A98 : 0xFF1B686C)),
      );
    }
  }
}
