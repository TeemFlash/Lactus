import 'dart:math' as math;

import 'pixel_image.dart';
import 'sky_pixels.dart' show bayer;

/// Art pixels across the castaway with his wreck, and frames of his waving.
const castawayWidth = 72;
const castawayHeight = 50;
const castawayFrames = 6;

/// He is drawn finer than the rest: this many pixels to an art pixel.
const castawayScale = 2;

const _ink = 0xFF170C1E;
const _brass = [
  0xFFFFF8D0, 0xFFFFE08C, 0xFFEDB653, 0xFFCC8B37, 0xFF9F6428, 0xFF70421D, //
  0xFF462814,
];
const _plum = [
  0xFFE7B6F5, 0xFFB978D8, 0xFF9250B6, 0xFF723A95, 0xFF542873, 0xFF3A1A53, //
];
const _cream = [0xFFFFFBEC, 0xFFF6EACB, 0xFFE2CFA2, 0xFFBFA678, 0xFF927B56];
const _teal = [
  0xFFA5F0E4, 0xFF5CCBBF, 0xFF339C99, 0xFF237478, 0xFF175158, 0xFF0D333B, //
];
const _skin = [0xFFFFE6D0, 0xFFFAC7A4, 0xFFE5A07C, 0xFFBC7458, 0xFF8B4F40];

/// Baron Crater, a hapless villain of the game's own: he set off round the
/// Earth in a rocket built from a brass teapot, for a bet, and came down on
/// the wrong ball. Round as a barrel, in a plum tailcoat and a tall teal hat
/// over his glass helmet, he waves a handkerchief at every ball that goes
/// by. The last row of the image is the ground; [frame] runs from 0 to
/// [castawayFrames].
PixelImage castaway(int frame) {
  final image = PixelImage(
    castawayWidth * castawayScale,
    castawayHeight * castawayScale,
  );
  final ground = image.height - 1;
  _teapotRocket(image, ground);
  _baron(image, 40, ground, frame);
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
  const cx = 98.0;
  final cy = ground - 27.0;

  /// Half as thick as the rocket is, [a] along it from its middle.
  double half(double a) {
    if (a < -41 || a > 35) return -1;
    if (a < -22) return 4.6 + (a + 41) * 0.17;
    if (a < 22) return 22 * math.sqrt(1 - math.pow(a / 25, 2));
    return 10.4 + (a - 22) * 0.5;
  }

  for (var y = 0; y <= ground; y++) {
    for (var x = 50; x < image.width; x++) {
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
  _ball(image, 119, cy - 25, 8, 4, _brass, outline: _brass[6]);
  _ball(image, 119, cy - 31, 2.6, 2.6, _brass, outline: _brass[6]);
  // Dust heaped where it dug in, with clods.
  const dust = [0xFFF4F3EF, 0xFFC0BFBD, 0xFF8B8B8E, 0xFF595A60];
  for (var x = 50; x < 100; x++) {
    final top = 9.6 - math.pow((x - 72) / 9.5, 2) + math.sin(x * 1.3) * 0.9;
    for (var k = 0; k < top; k++) {
      image.put(
        x,
        ground - k,
        k > top - 1.3
            ? dust[0]
            : _pick(dust, 1 + (x - 62) / 18 + (x * 7 + k * 3) % 5 * 0.2, x, k),
      );
    }
  }
}

void _baron(PixelImage image, int cx, int ground, int frame) {
  void rect(int x, int y, int w, int h, int color) {
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        image.put(x + i, y + j, color);
      }
    }
  }

  /// A limb from one point to another, round and outlined.
  void limb(double x0, double y0, double x1, double y1, double r) {
    for (final (grow, ink) in const [(1.0, true), (0.0, false)]) {
      for (var i = 0; i <= 24; i++) {
        final x = x0 + (x1 - x0) * i / 24;
        final y = y0 + (y1 - y0) * i / 24;
        for (var dy = -r - 1; dy <= r + 1; dy++) {
          for (var dx = -r - 1; dx <= r + 1; dx++) {
            if (dx * dx + dy * dy > (r + grow) * (r + grow)) continue;
            final px = (x + dx).round();
            final py = (y + dy).round();
            image.put(
              px,
              py,
              ink ? _ink : _pick(_plum, 2 + (dx + dy) / r * 1.3, px, py),
            );
          }
        }
      }
    }
  }

  // Thin legs in striped trousers and pointed, buckled boots.
  for (final x in [cx - 11, cx + 6]) {
    for (var y = ground - 13; y < ground - 4; y++) {
      for (var k = 0; k < 6; k++) {
        image.put(
          x + k,
          y,
          k == 0 || k == 5
              ? _ink
              : (k.isEven ? _cream[k == 4 ? 2 : 1] : 0xFF4A3D5E),
        );
      }
    }
    rect(x - 3, ground - 4, 10, 5, _ink);
    rect(x - 6, ground - 2, 4, 3, _ink);
    rect(x - 7, ground - 4, 2, 2, _ink);
    rect(x - 2, ground - 3, 6, 1, 0xFF5E4A70);
    rect(x + 1, ground - 4, 3, 3, _brass[1]);
    image.put(x + 2, ground - 3, _ink);
  }
  // Tails of the coat, lined with pink.
  for (var k = 0; k < 11; k++) {
    rect(cx + 13 + k ~/ 2, ground - 21 + k, 8 - k ~/ 2, 1, _plum[4]);
    image.put(cx + 13 + k ~/ 2, ground - 21 + k, 0xFFE58AB0);
    image.put(cx + 21, ground - 21 + k, _ink);
  }
  // The great round middle: coat, waistcoat with a diamond weave, chain.
  final by = ground - 27.0;
  _ball(
    image,
    cx + 0.0,
    by,
    22,
    19,
    _plum,
    outline: _ink,
    grain: (x, y) => (x + y * 2) % 9 == 0 ? 0.5 : 0,
  );
  _ball(
    image,
    cx - 2.0,
    by + 2,
    11.5,
    15.5,
    _cream,
    grain: (x, y) => (x + y) % 6 == 0 || (x - y) % 6 == 0 ? 0.9 : 0,
  );
  // Lapels.
  for (var k = 0; k < 15; k++) {
    final open = 4 + (k * 0.62).round();
    for (final side in const [-1, 1]) {
      for (var i = 0; i < 4 - k ~/ 5; i++) {
        image.put(
          cx - 2 + side * (open + i),
          (by - 16 + k).round(),
          i == 0 ? _ink : _plum[side < 0 ? 0 : 2],
        );
      }
    }
  }
  for (var k = 0; k < 4; k++) {
    final y = (by - 5 + k * 5).round();
    rect(cx - 3, y, 3, 3, _brass[3]);
    rect(cx - 3, y, 2, 2, _brass[0]);
    image.put(cx - 1, y + 2, _brass[5]);
  }
  for (var k = 0; k <= 10; k++) {
    final y = (by + 3 + math.sin(k / 10 * math.pi) * 4).round();
    image.put(cx - 1 + k, y, k.isEven ? _brass[0] : _brass[3]);
  }
  // A medal he gave himself.
  rect(cx + 11, by.round() - 9, 4, 4, 0xFFD8425A);
  rect(cx + 12, by.round() - 9, 1, 4, 0xFFFFF0F0);
  _ball(image, cx + 12.5, by - 3, 2.6, 2.6, _brass, outline: _brass[5]);
  // One arm on his hip.
  limb(cx + 19, by - 9, cx + 27, by + 1, 3.4);
  limb(cx + 27, by + 1, cx + 19, by + 8, 3);
  _ball(image, cx + 18.0, by + 9, 4, 3.4, _cream, outline: _ink);
  // The other one waves a spotted handkerchief.
  final t = frame % castawayFrames / castawayFrames * math.pi * 2;
  final swing = math.sin(t);
  final hx = cx - 28 - swing * 4;
  final hy = ground - 58 + swing.abs() * 2;
  limb(cx - 18, by - 9, cx - 25, by - 16, 3.4);
  limb(cx - 25, by - 16, hx, hy + 4, 3);
  _ball(image, hx, hy + 1, 4, 4, _cream, outline: _ink);
  for (var j = 0; j < 14; j++) {
    final wave = math.sin(t - j * 0.45) * (j * 0.28);
    final wide = 5 + j * 0.55;
    for (var i = 0; i < wide; i++) {
      final x = (hx - wide / 2 + i - wave).round();
      final y = (hy - 3 - j + math.sin(i * 0.8 + t) * 0.8).round();
      final spot = (i + 1) % 5 < 2 && (j + (i ~/ 5) * 3) % 6 < 2;
      final edge = i == 0 || i >= wide - 1 || j == 13;
      image.put(
        x,
        y,
        edge
            ? 0xFF5E1024
            : spot
            ? 0xFFFFF4F0
            : _pick(
                const [0xFFFF8494, 0xFFE84A60, 0xFFC03048, 0xFF8E2038],
                1 + math.sin(i * 0.9 + t) * 1.1,
                x,
                y,
              ),
      );
    }
  }
  // A cravat, then the brass collar the helmet screws into.
  final head = ground - 58.0;
  rect(cx - 5, ground - 45, 9, 4, 0xFFF4F0F8);
  rect(cx - 4, ground - 42, 7, 3, 0xFFCFC8DA);
  for (var x = cx - 14; x <= cx + 14; x++) {
    for (var y = ground - 47; y < ground - 42; y++) {
      final u = (x - cx + 14) / 28;
      final rim = y == ground - 47 || y == ground - 43 || u == 0 || u == 1;
      image.put(
        x,
        y,
        rim
            ? _brass[6]
            : _pick(_brass, 0.6 + u * 4 + ((x - cx) % 5 == 0 ? 1.6 : 0), x, y),
      );
    }
  }
  // The glass, and his head in it.
  _ball(image, cx + 0.0, head, 17, 15, const [
    0xFF7FA6C6, 0xFF557C9E, 0xFF3C5C7C, 0xFF2A425E, 0xFF1D3048, //
  ], outline: 0xFFC9F4FF);
  _ball(image, cx + 0.0, head + 1, 11.6, 11.4, _skin);
  for (final side in const [-1, 1]) {
    _ball(
      image,
      cx + side * 11.6,
      head + 2,
      2.4,
      3.2,
      _skin,
      outline: _skin[4],
    );
    // Bushy brows that meet in a frown, and tired eyes.
    for (var k = 0; k < 7; k++) {
      final x = cx + side * (2 + k);
      final y = (head - 6 - k * 0.35 + (k > 4 ? 1 : 0)).round();
      rect(x, y, 1, 2, 0xFFFFFFFF);
      image.put(x, y + 2, 0xFFBDB4CC);
    }
    rect(cx + side * 5 - 1, (head - 2).round(), 4, 3, 0xFFFFFFFF);
    rect(cx + side * 5, (head - 2).round(), 2, 3, 0xFF3A6E5C);
    image.put(cx + side * 5, (head - 2).round(), _ink);
    image.put(cx + side * 5 + 1, (head - 1).round(), _ink);
    rect(cx + side * 5 - 1, (head + 1).round(), 4, 1, _skin[3]);
    // Red cheeks.
    for (final (dx, dy) in const [(8, 3), (9, 3), (8, 4), (7, 4), (9, 4)]) {
      image.put(cx + side * dx, (head + dy).round(), 0xFFEE8478);
    }
  }
  // A monocle on a cord.
  for (var k = 0; k < 28; k++) {
    final a = k / 28 * math.pi * 2;
    image.put(
      (cx + 6 + math.cos(a) * 4).round(),
      (head - 0.6 + math.sin(a) * 4).round(),
      _brass[a > math.pi ? 1 : 3],
    );
  }
  for (var k = 0; k < 8; k++) {
    image.put(cx + 10 + k ~/ 5, (head + 2 + k).round(), _brass[4]);
  }
  // The nose, and a moustache as wide as his head, waxed to points.
  _ball(image, cx + 0.0, head + 2, 3.2, 3, const [
    0xFFFFB4A2, 0xFFEE7F72, 0xFFCB5652, 0xFF9A3B40, //
  ]);
  for (var k = 0; k <= 13; k++) {
    final sag = k < 7 ? 5 + k * 0.45 : 8.2 - math.pow(k - 7, 2) * 0.17;
    final thick = k < 9 ? 5 - (k - 3).abs() * 0.35 : 3.4 - (k - 9) * 0.6;
    for (var j = 0; j < math.max(1.0, thick); j++) {
      for (final side in const [-1, 1]) {
        final x = side < 0 ? cx - k : cx + k;
        image.put(
          x,
          (head + sag + j - 1).round(),
          j == 0
              ? 0xFFFFFFFF
              : (k + j * 2) % 4 == 0
              ? 0xFFB9B0C8
              : j > thick - 2
              ? 0xFFD3CCE0
              : 0xFFF6F3FA,
        );
      }
    }
  }
  // Light slides over the glass, which has a chip out of it.
  for (var k = 0; k < 13; k++) {
    final a = 3.5 + k * 0.075;
    for (var r = 12.4; r < 14.8; r += 0.8) {
      image.put(
        (cx + math.cos(a) * r).round(),
        (head + math.sin(a) * r * 0.88).round(),
        0xFFF4FFFF,
      );
    }
  }
  for (final (dx, dy) in const [
    (12, -7), (11, -6), (12, -5), (10, -5), (11, -4), (13, -4), (9, -4), //
  ]) {
    image.put(cx + dx, (head + dy).round(), 0xFFD8F6FF);
  }
  // The hat, outside the helmet where it does him no good.
  final brim = (head - 16).round();
  for (var x = cx - 14; x <= cx + 15; x++) {
    final lift = ((x - cx).abs() > 10) ? 1 : 0;
    image.put(x, brim - 1 - lift, _teal[1]);
    image.put(x, brim - lift, _teal[3]);
    image.put(x, brim + 1 - lift, _teal[5]);
  }
  for (var y = brim - 19; y < brim - 1; y++) {
    final flare = y < brim - 14 ? 1 : 0;
    for (var x = cx - 9 - flare; x <= cx + 10 + flare; x++) {
      final u = (x - cx + 9) / 19;
      final edge =
          x == cx - 9 - flare || x == cx + 10 + flare || y == brim - 19;
      final band = y >= brim - 7;
      var tone = u < 0.2 ? 1.4 - u * 5 : (u - 0.2) * 5.4;
      if ((x * 3 + y * 5) % 13 == 0) tone += 0.7;
      image.put(
        x,
        y,
        edge
            ? _teal[5]
            : _pick(band ? _brass : _teal, band ? tone + 0.5 : tone, x, y),
      );
    }
  }
  // A buckle and a bent feather.
  rect(cx - 3, brim - 7, 7, 6, _ink);
  rect(cx - 2, brim - 6, 5, 4, _brass[0]);
  rect(cx - 1, brim - 5, 3, 2, _teal[5]);
  for (var k = 0; k < 15; k++) {
    final x = (cx + 9 + k * 0.55 + math.pow(k / 9, 3)).round();
    rect(x, brim - 5 - k, 3 - k ~/ 7, 1, k.isEven ? 0xFFF6F3FA : 0xFFD8425A);
    image.put(x, brim - 5 - k, 0xFFB9B0C8);
  }
}
