import 'dart:math' as math;

import 'island_pixels.dart' show PixelImage;
import 'noise.dart';
import 'sky_pixels.dart' show bayer;

/// Pixel art of the Wizard Castle: the stone wall of a tall hall with
/// arched windows, portraits, banners and torch brackets, the staircases
/// that swing in the gloom behind the climb, and floating candles. Pure
/// Dart, measured in art pixels. Everything here is original: a generic
/// castle of the fairy-tale kind.

/// Flagstones under the start of the climb.
const castleGround = [
  0xFFD8CDB6,
  0xFF8E8377,
  0xFF6E655D,
  0xFF57504B,
  0xFF443E3C,
  0xFF332E30,
];

/// Where the still wall puts things that move: the flame of each torch,
/// in wall pixels.
class CastleWall {
  CastleWall(this.image, this.torches);

  final PixelImage image;
  final List<(int, int)> torches;
}

int _mix(int a, int b, double t) {
  final k = t.clamp(0.0, 1.0);
  int channel(int shift) {
    final x = (a >> shift) & 255;
    final y = (b >> shift) & 255;
    return (x + (y - x) * k).round() & 255;
  }

  return 0xFF000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
}

/// A tile of the hall's wall, [width] by [height]; its top and bottom edges
/// meet, so the wall can repeat up the tower for ever.
///
/// Dark courses of stone, lit warm from below and cold from the windows;
/// pillars frame both sides. Two tall pointed windows show the night with
/// leaded panes and throw a shaft of moonlight. Gold-framed portraits,
/// striped banners and iron torch brackets hang between them.
CastleWall castleWall({
  required int width,
  required int height,
  required int seed,
}) {
  // Whole courses of stone, so the tile repeats without a seam.
  final h = (height / 6).ceil() * 6;
  final image = PixelImage(width, h);
  final random = math.Random(seed);
  const mortar = 0xFF0F0C16;
  const stoneDark = 0xFF1B1726;
  const stoneLight = 0xFF332B3C;

  // Stone courses.
  for (var y = 0; y < h; y++) {
    final course = y ~/ 6;
    final shift = course.isOdd ? 7 : 0;
    for (var x = 0; x < width; x++) {
      final brick = (x + shift) ~/ 14;
      final inX = (x + shift) % 14;
      final inY = y % 6;
      if (inX == 0 || inY == 0) {
        image.put(x, y, mortar);
        continue;
      }
      final tone =
          hash01(brick, course, seed) * 0.55 +
          0.25 * (1 - (x - width / 2).abs() / (width / 2));
      var c = _mix(stoneDark, stoneLight, tone);
      if (inY == 1) c = _mix(c, 0xFF4A4052, 0.5);
      if (inY == 5 || inX == 13) c = _mix(c, mortar, 0.35);
      // Worn chips.
      if (hash01(x, y, seed + 1) < 0.025) c = _mix(c, mortar, 0.6);
      image.put(x, y, c);
    }
  }

  // Pillars on both sides.
  final pillar = math.max(10, width ~/ 12);
  for (final left in [true, false]) {
    for (var i = 0; i < pillar; i++) {
      final x = left ? i : width - 1 - i;
      // Round, lit from the middle of the hall.
      final u = i / (pillar - 1);
      final lit = left ? u : u;
      for (var y = 0; y < h; y++) {
        var c = _mix(0xFF231D2C, 0xFF5A4E5E, math.sin(lit * math.pi * 0.9));
        if (i % 4 == 1) c = _mix(c, 0xFF120E18, 0.35);
        if (y % 36 == 0 || y % 36 == 1) c = _mix(c, 0xFF7A6C78, 0.4);
        image.put(x, y, c);
      }
    }
  }

  void rect(int x, int y, int w, int hh, int color) {
    for (var dy = 0; dy < hh; dy++) {
      for (var dx = 0; dx < w; dx++) {
        image.put(x + dx, y + dy, color);
      }
    }
  }

  // Two tall pointed windows with a shaft of moonlight.
  final windowW = math.max(18, width ~/ 7);
  final windowH = math.max(46, h ~/ 3);
  final windows = [
    (x: (width * 0.27).round() - windowW ~/ 2, y: (h * 0.12).round()),
    (x: (width * 0.73).round() - windowW ~/ 2, y: (h * 0.56).round()),
  ];
  for (final (index, win) in windows.indexed) {
    final cx = win.x + windowW / 2;
    final arch = windowW * 0.75;
    bool inside(int x, int y, double grow) {
      final dx = (x + 0.5 - cx).abs();
      if (dx > windowW / 2 + grow) return false;
      final y0 = win.y - grow;
      if (y > win.y + windowH + grow) return false;
      if (y >= win.y + arch) return y >= y0;
      // A pointed arch: two circles that meet at the top.
      final r = windowW * 0.85 + grow;
      final ox = cx + (x + 0.5 < cx ? 1 : -1) * (r - windowW / 2 - grow);
      final oy = win.y + arch;
      final ddx = x + 0.5 - ox;
      final ddy = y + 0.5 - oy;
      return ddx * ddx + ddy * ddy <= r * r && y >= y0 - arch;
    }

    // Shaft of light down to the right.
    for (var y = win.y; y < win.y + windowH * 2.2 && y < h; y++) {
      final drop = y - win.y;
      for (var x = pillar; x < width - pillar; x++) {
        final dx = x - (win.x + drop * 0.45);
        if (dx < 0 || dx > windowW) continue;
        final fade = 1 - drop / (windowH * 2.2);
        if (bayer(x, y) < 0.32 * fade) {
          image.put(x, y, _mix(image.at(x, y), 0xFF8E9BC8, 0.22));
        }
      }
    }
    for (var y = win.y - windowW; y <= win.y + windowH + 3; y++) {
      for (var x = win.x - 4; x < win.x + windowW + 4; x++) {
        if (inside(x, y, 0)) {
          // The night outside, deepest at the top.
          final t = (y - (win.y - arch)) / (windowH + arch);
          var c = _mix(0xFF0A1030, 0xFF2A3A78, t);
          if (hash01(x, y, 40 + index) < 0.03) c = 0xFFCFD8FF;
          // Leaded panes: a diamond lattice.
          final a = (x - win.x + y) % 6;
          final b = (x - win.x - y) % 6;
          if (a == 0 || b == 0) c = _mix(c, 0xFF05060C, 0.75);
          // The mullion.
          if ((x + 0.5 - cx).abs() < 1) c = 0xFF2C2632;
          image.put(x, y, c);
        } else if (inside(x, y, 2.2)) {
          // Carved stone frame, lit on the left.
          image.put(x, y, x + 0.5 < cx ? 0xFF8C7E86 : 0xFF5C5060);
        }
      }
    }
    // The moon looks in at the first window.
    if (index == 0) {
      final mx = (cx + windowW * 0.18).round();
      final my = win.y + 6;
      for (var dy = -4; dy <= 4; dy++) {
        for (var dx = -4; dx <= 4; dx++) {
          if (dx * dx + dy * dy > 17) continue;
          if (!inside(mx + dx, my + dy, 0)) continue;
          final shade = (dx + 2) * (dx + 2) + (dy + 1) * (dy + 1) > 13;
          image.put(mx + dx, my + dy, shade ? 0xFFB8B6C8 : 0xFFF2EEDC);
        }
      }
    }
    // A sill.
    rect(win.x - 4, win.y + windowH + 3, windowW + 8, 2, 0xFF7A6C76);
    rect(win.x - 3, win.y + windowH + 5, windowW + 6, 1, 0xFF201A26);
  }

  // Portraits in gold frames: a sitter against a warm ground, or a little
  // landscape.
  final portraits = [
    (x: (width * 0.62).round(), y: (h * 0.16).round(), w: 16, h: 20),
    (x: (width * 0.16).round(), y: (h * 0.62).round(), w: 18, h: 22),
    (x: (width * 0.44).round(), y: (h * 0.82).round(), w: 22, h: 14),
  ];
  for (final (index, frame) in portraits.indexed) {
    final fx = frame.x;
    final fy = frame.y;
    // Frame.
    for (var dy = -3; dy < frame.h + 3; dy++) {
      for (var dx = -3; dx < frame.w + 3; dx++) {
        final edge = dx < 0 || dy < 0 || dx >= frame.w || dy >= frame.h;
        if (!edge) continue;
        final ring = math.min(
          math.min(dx + 3, frame.w + 2 - dx),
          math.min(dy + 3, frame.h + 2 - dy),
        );
        const golds = [0xFF6A4A1A, 0xFFE8B84A, 0xFFB0802A];
        image.put(fx + dx, fy + dy, golds[ring.clamp(0, 2)]);
      }
    }
    final grounds = [
      (0xFF4A1E22, 0xFF7A3A2E),
      (0xFF1E2E3A, 0xFF35546A),
      (0xFF2A3A24, 0xFF8CB0D0),
    ];
    final (dark, light) = grounds[index % grounds.length];
    for (var dy = 0; dy < frame.h; dy++) {
      for (var dx = 0; dx < frame.w; dx++) {
        final t = dy / frame.h;
        var c = _mix(light, dark, t + bayer(dx, dy) * 0.2);
        if (index == 2) {
          // A landscape: sky, a hill and a little tower.
          final hill = frame.h * 0.6 + math.sin(dx * 0.4) * 2;
          c = dy > hill
              ? _mix(0xFF3E5A2E, 0xFF22341C, (dy - hill) / 6)
              : _mix(0xFF9CC0E0, 0xFFE8D8B0, t * 1.4);
          if (dx >= frame.w - 7 && dx <= frame.w - 5 && dy > hill - 6) {
            c = 0xFF5A5060;
          }
        } else {
          // A sitter: head and shoulders.
          final cx = frame.w / 2;
          final head =
              math.pow((dx + 0.5 - cx) / 3.2, 2) +
              math.pow((dy + 0.5 - frame.h * 0.36) / 3.8, 2);
          final shoulders =
              dy > frame.h * 0.6 &&
              (dx + 0.5 - cx).abs() < 3 + (dy - frame.h * 0.6) * 1.2;
          if (shoulders) c = index == 0 ? 0xFF2A2038 : 0xFF3A1A1E;
          if (head <= 1) c = dx < cx ? 0xFFE8C0A0 : 0xFFC49A80;
          if (head <= 1.5 && head > 1 && dy < frame.h * 0.36) {
            c = 0xFF3A2418;
          }
        }
        image.put(fx + dx, fy + dy, c);
      }
    }
  }

  // Banners: long striped cloth with a pointed tail.
  final banners = [
    (
      x: (width * 0.5).round() - 5,
      y: (h * 0.36).round(),
      a: 0xFF4A2A72,
      b: 0xFFE0B040,
    ),
    (
      x: (width * 0.84).round() - 5,
      y: (h * 0.04).round(),
      a: 0xFF233A78,
      b: 0xFFF2E6C8,
    ),
  ];
  for (final banner in banners) {
    const bw = 11;
    final bh = math.max(30, h ~/ 7);
    rect(banner.x - 2, banner.y - 2, bw + 4, 2, 0xFF2C2420);
    for (var dy = 0; dy < bh + bw ~/ 2; dy++) {
      for (var dx = 0; dx < bw; dx++) {
        // The tail is a V cut into the bottom.
        if (dy >= bh && (dx - bw ~/ 2).abs() < dy - bh + 1) continue;
        var c = (dx >= 4 && dx <= 6) ? banner.b : banner.a;
        if (dy % 10 == 4 && dx != 5) c = banner.b;
        // Folds.
        if (dx == 2 || dx == 8) c = _mix(c, 0xFF000000, 0.3);
        if (dx == 0 || dx == bw - 1) c = _mix(c, 0xFF000000, 0.45);
        image.put(banner.x + dx, banner.y + dy, c);
      }
    }
    // A star on the cloth.
    final sx = banner.x + bw ~/ 2;
    final sy = banner.y + bh ~/ 3;
    for (final (dx, dy) in [
      (0, -2),
      (0, -1),
      (-1, 0),
      (0, 0),
      (1, 0),
      (-2, 0),
      (2, 0),
      (0, 1),
      (0, 2),
    ]) {
      image.put(sx + dx, sy + dy, banner.b);
    }
  }

  // Iron brackets for torches; the flames are drawn as they flicker.
  final torches = <(int, int)>[];
  for (final (fx, fy) in [
    (pillar + 3, (h * 0.3).round()),
    (width - pillar - 4, (h * 0.42).round()),
    (pillar + 3, (h * 0.8).round()),
    (width - pillar - 4, (h * 0.92).round()),
  ]) {
    rect(fx - 1, fy, 3, 5, 0xFF2A2428);
    rect(fx - 2, fy - 1, 5, 1, 0xFF4A4048);
    image.put(fx, fy + 5, 0xFF2A2428);
    image.put(fx, fy + 6, 0xFF2A2428);
    // Warm light on the stone round the torch.
    for (var dy = -14; dy <= 10; dy++) {
      for (var dx = -14; dx <= 14; dx++) {
        final d = math.sqrt(dx * dx + dy * dy) / 14;
        if (d >= 1) continue;
        final x = fx + dx;
        final y = fy - 3 + dy;
        if (!image.contains(x, y)) continue;
        if (bayer(x, y) < (1 - d) * 0.55) {
          image.put(x, y, _mix(image.at(x, y), 0xFFB0602A, 0.3 * (1 - d)));
        }
      }
    }
    torches.add((fx, fy - 2));
  }
  random.nextInt(1);
  return CastleWall(image, torches);
}

/// One of the far staircases swinging in the gloom: a flight of [steps]
/// steps climbing to the right, dark stone with a pale rail.
PixelImage farStaircase({required int steps, int tone = 0}) {
  const run = 6;
  const rise = 4;
  final width = steps * run + 2;
  final height = steps * rise + 10;
  final image = PixelImage(width, height);
  final lit = [0xFF2E2838, 0xFF28222F][tone % 2];
  final body = [0xFF1D1824, 0xFF18141E][tone % 2];
  const edge = 0xFF110E16;
  const rail = 0xFF3A3242;
  for (var x = 0; x < width; x++) {
    final step = math.min(steps - 1, x ~/ run);
    final tread = height - 6 - (step + 1) * rise;
    final under = height - 1 - (x * rise / run).round();
    for (var y = tread; y <= under && y < height; y++) {
      final c = y == tread
          ? lit
          : (y >= under - 1 || x == 0 || x == width - 1 ? edge : body);
      image.put(x, y, c);
    }
    // The rail runs along above the steps on posts.
    final railY = height - 6 - (x * rise / run).round() - rise - 6;
    if (railY >= 0) image.put(x, railY, rail);
    if (x % run == 3) {
      for (var y = railY + 1; y < tread; y++) {
        image.put(x, y, rail);
      }
    }
  }
  return image;
}

/// The image of [image] seen in a mirror.
PixelImage flipped(PixelImage image) {
  final out = PixelImage(image.width, image.height);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      out.put(image.width - 1 - x, y, image.at(x, y));
    }
  }
  return out;
}
