import 'dart:math' as math;

import 'island_pixels.dart' show PixelImage;
import 'noise.dart';
import 'sky_pixels.dart' show bayer;

/// Pixel art of Ice Peak: alpine ranges, a pine forest and Santa's sleigh.
/// Pure Dart, measured in art pixels.

/// Colours of one alpine range, from the lit snow to the haze at its foot.
class AlpineColors {
  const AlpineColors({
    required this.snow,
    required this.snowShade,
    required this.rock,
    required this.rockShade,
    required this.rockDark,
    required this.haze,
  });

  final int snow;
  final int snowShade;
  final int rock;
  final int rockShade;
  final int rockDark;

  /// The air at the foot of the range, which the rock fades into.
  final int haze;
}

/// A jagged alpine range [height] pixels tall standing on the bottom edge.
///
/// Peaks of different heights overlap; each has a ragged ridge. The face
/// left of a summit catches the light from the upper left, the face right of
/// it is in shadow, and a crease splits the lit face into a bright and a
/// half-lit facet. Snow caps the summits with a ragged edge and runs down
/// gullies in streaks; the rock shows slanted strata, and the foot of the
/// range fades into [AlpineColors.haze] with a dither.
PixelImage alpineRange({
  required int width,
  required int height,
  required int seed,
  required AlpineColors colors,
  double low = 0.35,
  double high = 0.95,
  double snowDepth = 0.3,
  double haze = 0.35,
  double roughness = 0.55,
}) {
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  final peaks = <({double x, double top, double left, double right})>[];
  var x = -random.nextDouble() * 20;
  while (x < width + 40) {
    peaks.add((
      x: x,
      top: (low + random.nextDouble() * (high - low)) * height,
      left: 0.55 + random.nextDouble() * 0.5,
      right: 0.65 + random.nextDouble() * 0.55,
    ));
    x += 20 + random.nextDouble() * 34;
  }
  // A ragged edge: a random walk, two pixels at most either way.
  final jag = List<double>.filled(width, 0);
  var walk = 0.0;
  for (var i = 0; i < width; i++) {
    walk = (walk + (random.nextDouble() - 0.5) * 2.2 * roughness * 2).clamp(
      -2.5,
      2.5,
    );
    jag[i] = walk;
  }
  final mid = _blend(colors.rock, colors.rockShade);
  final snowMid = _blend(colors.snow, colors.snowShade);
  for (var cx = 0; cx < width; cx++) {
    var best = -1e9;
    var d = 0.0;
    var summit = 0.0;
    var peakIndex = 0;
    for (var i = 0; i < peaks.length; i++) {
      final peak = peaks[i];
      final dx = cx - peak.x;
      final y = dx < 0 ? peak.top + dx * peak.left : peak.top - dx * peak.right;
      if (y > best) {
        best = y;
        d = dx;
        summit = peak.top;
        peakIndex = i;
      }
    }
    final ridge = (best + jag[cx]).round();
    if (ridge <= 0) continue;
    final cap =
        summit * snowDepth * (0.75 + 0.5 * hash01(peakIndex, seed, 2)) +
        (hash01(cx ~/ 2, seed, 3) - 0.5) * 4 +
        math.sin(cx * 0.7 + peakIndex) * 1.5;
    for (var up = 0; up < ridge && up < height; up++) {
      final y = height - 1 - up;
      final fromTop = summit - up;
      // Lit, half-lit (between the crease and the summit) or shaded.
      final lit = d < 0;
      final crease = d > -fromTop * 0.22;
      final tone = !lit ? 2 : (crease ? 1 : 0);
      // Snow lies in a few gullies below the cap, in streaks that taper.
      final group = cx ~/ 2;
      final gully =
          hash01(group, seed, 5) < 0.16 &&
          fromTop < cap + summit * (0.05 + 0.16 * hash01(group, seed, 9)) &&
          (cx.isEven || fromTop < cap + summit * 0.08);
      final snowy = fromTop < cap || gully;
      int color;
      if (snowy) {
        color = switch (tone) {
          0 => colors.snow,
          1 => snowMid,
          _ => colors.snowShade,
        };
      } else {
        color = switch (tone) {
          0 => colors.rock,
          1 => mid,
          _ => colors.rockShade,
        };
        final strata = ((cx * 0.6 + y) / 4 + peakIndex * 1.3) % 3;
        if (strata < 0.4 && bayer(cx, y) < 0.55) {
          color = tone == 2 ? colors.rockDark : colors.rockShade;
        }
        if (hash01(cx ~/ 2, y ~/ 3, seed) < 0.025) color = colors.rockDark;
      }
      // The lit edge of a snowy ridge.
      if (up == ridge - 1 && lit && snowy) color = 0xFFFFFFFF;
      // The foot fades into the haze: solid low down, dithered above.
      final below = up / math.max(1, height);
      if (below < haze) {
        final fog = 1 - below / haze;
        if (fog > 0.6 || bayer(cx, y) < fog * 1.4 - 0.2) color = colors.haze;
      }
      image.put(cx, y, color);
    }
  }
  return image;
}

int _blend(int a, int b) {
  int channel(int shift) => (((a >> shift) & 255) + ((b >> shift) & 255)) ~/ 2;
  return 0xFF000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
}

/// A dark row of snowy pines along the bottom edge, [height] pixels tall.
PixelImage pineForest({
  required int width,
  required int height,
  required int seed,
  int dark = 0xFF0B1A33,
  int mid = 0xFF12284A,
  int snow = 0xFFDDEBFA,
  int snowShade = 0xFF9CB6D8,
}) {
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  // A snowbank under the trees.
  for (var x = 0; x < width; x++) {
    final bank =
        (4 + math.sin(x * 0.09 + seed) * 1.5 + hash01(x ~/ 5, seed) * 1.5)
            .round();
    for (var y = height - bank; y < height; y++) {
      image.put(x, y, y == height - bank ? snow : snowShade);
    }
  }
  var x = -4.0;
  while (x < width + 6) {
    final tall = (height * (0.45 + random.nextDouble() * 0.5)).round();
    final half = math.max(
      3,
      (tall * (0.3 + random.nextDouble() * 0.06)).round(),
    );
    final cx = x.round();
    final base = height - 3;
    final tip = base - tall;
    for (var y = tip; y <= base; y++) {
      final t = (y - tip) / math.max(1, tall);
      // Tiers: the outline steps in and out down the tree.
      final tier = (t * 4) % 1;
      final w = (half * t * (0.75 + 0.25 * tier)).round();
      for (var dx = -w; dx <= w; dx++) {
        final px = cx + dx;
        if (image.at(px, y) == snow || image.at(px, y) == snowShade) {
          if (y >= height - 3) continue;
        }
        var color = dx < 0 ? mid : dark;
        // Snow on the tiers' upper edges, more on the lit left.
        if (tier < 0.22 && (dx < 0 || bayer(px, y) < 0.3)) {
          color = dx < 0 ? snow : snowShade;
        }
        image.put(px, y, color);
      }
    }
    // The trunk.
    image.put(cx, base, 0xFF2A1A12);
    image.put(cx, base + 1, 0xFF2A1A12);
    x += half * (1.1 + random.nextDouble() * 0.9);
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
