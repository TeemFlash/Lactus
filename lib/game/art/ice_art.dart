import 'dart:math' as math;

import 'island_pixels.dart' show PixelImage;
import 'noise.dart';
import 'sky_pixels.dart' show bayer;

/// Pixel art of Ice Peak: the northern lights and Santa's sleigh.
/// Pure Dart, measured in art pixels.

/// One curtain of northern lights, to be cut into strips one pixel wide:
/// [columns] strips of [rows] rows of light over the hem, then [glow] rows
/// of glow under it. Each strip is a ray with a brightness and a reach of
/// its own. Top to bottom the light runs from a faint violet through blue
/// and teal to green, brightest just over the mint hem, its fade dithered
/// in steps of an eighth.
PixelImage auroraCurtain({
  required int columns,
  required int rows,
  required int seed,
  int glow = 5,
}) {
  final image = PixelImage(columns, rows + glow);
  double ray(int c) => hash01(c % columns, seed, 1);
  int tint(int rgb, double alpha, int x, int y) {
    final steps = (alpha.clamp(0.0, 1.0) * 8 + bayer(x, y) - 0.5).round();
    if (steps <= 0) return 0;
    return (math.min(255, steps * 32) << 24) | rgb;
  }

  for (var c = 0; c < columns; c++) {
    final bright = 0.35 + 0.65 * (ray(c - 1) + ray(c) * 2 + ray(c + 1)) / 4;
    final reach = 0.5 + 0.5 * hash01(c, seed, 2);
    for (var y = 0; y < rows; y++) {
      final v = y / math.max(1, rows - 1);
      final up = 1 - v;
      final fade = (1 - (up - reach) / 0.18).clamp(0.0, 1.0);
      final alpha = (0.08 + 0.92 * math.pow(v, 1.7)) * bright * fade * 0.9;
      final d = (bayer(c, y) - 0.5) * 0.12;
      final rgb = v + d < 0.16
          ? 0xB45CE8
          : (v + d < 0.3
                ? 0x5A86E8
                : (v + d < 0.45
                      ? 0x22C9B4
                      : (v + d < 0.86 ? 0x34F0A2 : 0x9CFFC8)));
      image.put(c, y, tint(rgb, y == rows - 1 ? 0.95 * bright : alpha, c, y));
    }
    image.put(c, rows - 1, tint(0xE4FFF0, 0.9 * bright + 0.1, c, rows - 1));
    for (var g = 1; g <= glow; g++) {
      final alpha = 0.4 * (1 - g / (glow + 1)) * bright;
      image.put(c, rows - 1 + g, tint(0x7CFFB8, alpha, c, rows - 1 + g));
    }
  }
  return image;
}

/// Santa's sleigh pulled by four reindeer, facing right; one image per
/// frame of the reindeer's gallop ([frame] 0 or 1).
PixelImage sleigh(int frame) {
  const w = 86;
  const h = 22;
  final image = PixelImage(w, h);
  void rect(int x, int y, int width, int height, int color) {
    for (var dy = 0; dy < height; dy++) {
      for (var dx = 0; dx < width; dx++) {
        image.put(x + dx, y + dy, color);
      }
    }
  }

  const red = 0xFFD42A2A;
  const redDark = 0xFF8E1717;
  const gold = 0xFFFFC94A;
  const white = 0xFFF4F4F4;
  const skin = 0xFFFFC9A0;
  const brown = 0xFF7A4A26;
  const brownDark = 0xFF4E2E16;
  const black = 0xFF1A1414;
  const sack = 0xFF8A6A3A;

  // The sleigh: a curled runner under a red body with a gold rim.
  rect(2, 19, 24, 1, gold);
  image.put(1, 18, gold);
  image.put(26, 18, gold);
  image.put(27, 17, gold);
  image.put(27, 16, gold);
  for (final x in [6, 18]) {
    rect(x, 17, 1, 2, gold);
  }
  rect(2, 11, 22, 6, red);
  rect(2, 15, 22, 2, redDark);
  rect(2, 11, 22, 1, gold);
  rect(23, 9, 3, 8, red);
  rect(23, 9, 3, 1, gold);
  // The sack of presents behind.
  rect(3, 5, 7, 6, sack);
  rect(4, 4, 5, 1, sack);
  image.put(6, 3, 0xFFB0864A);
  image.put(5, 7, 0xFF3FAE5A);
  image.put(7, 6, 0xFF3D6FD0);
  // Santa: red coat, white trim and beard, a hat with a bobble.
  rect(12, 5, 8, 6, red);
  rect(12, 9, 8, 1, white);
  rect(15, 2, 4, 3, skin);
  rect(14, 4, 6, 3, white);
  rect(14, 0, 5, 2, red);
  rect(13, 1, 7, 1, white);
  image.put(12, 1, white);
  image.put(11, 2, white);
  image.put(16, 2, black);
  // His arm holds the reins.
  rect(20, 6, 3, 2, red);
  image.put(23, 7, white);
  // Reins to the reindeer.
  for (var x = 24; x < 34; x++) {
    image.put(x, 7 + (x - 24) ~/ 4, brownDark);
  }
  // Four reindeer in pairs, galloping.
  for (var i = 0; i < 2; i++) {
    final x0 = 34 + i * 25;
    for (final back in [true, false]) {
      final dx = x0 + (back ? 0 : 5);
      final dy = back ? 9 : 11;
      final body = back ? brownDark : brown;
      rect(dx, dy, 12, 4, body);
      rect(dx + 1, dy + 3, 10, 1, back ? brownDark : 0xFFC8A070);
      // Neck and head, antlers.
      rect(dx + 11, dy - 3, 3, 4, body);
      rect(dx + 12, dy - 4, 5, 3, body);
      image.put(dx + 16, dy - 3, i == 1 && !back ? red : black);
      image.put(dx + 14, dy - 4, black);
      for (final (ax, ay) in [
        (12, -5),
        (11, -6),
        (13, -6),
        (11, -7),
        (14, -7),
      ]) {
        image.put(dx + ax, dy + ay, 0xFFC8A070);
      }
      // Legs: stretched out, then tucked under.
      final stretched = frame == 0;
      for (final leg in [1, 9]) {
        if (stretched) {
          image.put(dx + leg - 1, dy + 4, body);
          image.put(dx + leg - 2, dy + 5, body);
          image.put(dx + leg + 1, dy + 4, body);
          image.put(dx + leg + 2, dy + 5, body);
        } else {
          image.put(dx + leg, dy + 4, body);
          image.put(dx + leg, dy + 5, body);
          image.put(dx + leg + 1, dy + 5, body);
        }
      }
      // A little tail.
      image.put(dx - 1, dy, white);
    }
    // The harness between the pairs.
    rect(x0 - 3, 12, 4, 1, gold);
  }
  return image;
}

/// [image] mirrored left to right.
PixelImage mirrored(PixelImage image) {
  final out = PixelImage(image.width, image.height);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      out.put(image.width - 1 - x, y, image.at(x, y));
    }
  }
  return out;
}
