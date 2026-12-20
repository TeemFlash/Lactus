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
/// Peaks of different heights overlap, each with a ragged ridge. Inside,
/// every pixel gets a height from how far it is from the sky, with spurs and
/// gullies laid over it, and the slope of that relief lit from the upper
/// left picks the tone: faces turned to the light are bright, those turned
/// away are in shadow, and ridges and spurs part them with crisp edges.
/// Snow caps the summits and runs down the faces in streaks along the fall
/// line, with icicles where it ends; dark streaks of rock show between, and
/// the foot of the range fades into [AlpineColors.haze] with a dither.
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
  // The skyline, and the summit and snow cap of the peak in front.
  final skyline = List<int>.filled(width, height);
  final summit = List<double>.filled(width, 0);
  final cap = List<double>.filled(width, 0);
  // The fall line of the face in front: down and away from the summit.
  final fallX = List<double>.filled(width, 0);
  final fallY = List<double>.filled(width, 1);
  for (var cx = 0; cx < width; cx++) {
    var best = -1e9;
    var top = 0.0;
    var owner = 0;
    var side = 0.0;
    for (var i = 0; i < peaks.length; i++) {
      final peak = peaks[i];
      final dx = cx - peak.x;
      final y = dx < 0 ? peak.top + dx * peak.left : peak.top - dx * peak.right;
      if (y > best) {
        best = y;
        top = peak.top;
        owner = i;
        side = dx < 0 ? -peak.left : peak.right;
      }
    }
    final norm = math.sqrt(side * side + 1);
    fallX[cx] = side / norm;
    fallY[cx] = 1 / norm;
    final ridge = (best + jag[cx]).round().clamp(0, height);
    skyline[cx] = height - ridge;
    summit[cx] = top;
    cap[cx] =
        top * snowDepth * (0.75 + 0.5 * hash01(owner, seed, 2)) +
        math.sin(cx * 0.7 + owner) * 1.5;
  }
  // How far each pixel is from the sky. The sides and the bottom go on
  // beyond the picture, so they are not edges.
  final far = List<double>.filled(width * height, 0);
  bool solid(int px, int py) => py >= skyline[px];
  for (var py = 0; py < height; py++) {
    for (var px = 0; px < width; px++) {
      final i = py * width + px;
      if (!solid(px, py)) continue;
      var d = py == 0 ? 1.0 : 1e9;
      if (py > 0) {
        d = math.min(d, far[i - width] + 1);
        if (px > 0) d = math.min(d, far[i - width - 1] + 1.41);
        if (px < width - 1) d = math.min(d, far[i - width + 1] + 1.41);
      }
      if (px > 0) d = math.min(d, far[i - 1] + 1);
      far[i] = d;
    }
  }
  for (var py = height - 1; py >= 0; py--) {
    for (var px = width - 1; px >= 0; px--) {
      final i = py * width + px;
      if (!solid(px, py)) continue;
      var d = far[i];
      if (px < width - 1) d = math.min(d, far[i + 1] + 1);
      if (py < height - 1) {
        d = math.min(d, far[i + width] + 1);
        if (px < width - 1) d = math.min(d, far[i + width + 1] + 1.41);
        if (px > 0) d = math.min(d, far[i + width - 1] + 1.41);
      }
      far[i] = d;
    }
  }
  // The relief: spurs and gullies over the faces, grit over all.
  final relief = List<double>.filled(width * height, 0);
  for (var py = 0; py < height; py++) {
    for (var px = 0; px < width; px++) {
      final i = py * width + px;
      if (!solid(px, py)) continue;
      final d = far[i];
      final n = smoothNoise(px / 6, py / 9, period: 4096, seed: seed + 3);
      final spur = 1 - (2 * n - 1).abs();
      final grit = smoothNoise(px / 2.2, py / 2.2, period: 4096, seed: seed);
      relief[i] = d + spur * 5 * math.min(1, d / 6) + grit * 0.35;
    }
  }
  double height01(int px, int py) {
    final cx = px.clamp(0, width - 1);
    final cy = py.clamp(0, height - 1);
    return relief[cy * width + cx];
  }

  const lx = -0.64;
  const ly = -0.46;
  const lz = 0.62;
  final mid = _blend(colors.rock, colors.rockShade);
  final snowMid = _blend(colors.snow, colors.snowShade);
  final snowy = List<bool>.filled(width * height, false);
  for (var py = 0; py < height; py++) {
    for (var px = 0; px < width; px++) {
      final i = py * width + px;
      if (!solid(px, py)) continue;
      final gx = (height01(px + 1, py) - height01(px - 1, py)) * 0.7;
      final gy = (height01(px, py + 1) - height01(px, py - 1)) * 0.7;
      final length = math.sqrt(gx * gx + gy * gy + 1);
      final light = (-gx * lx - gy * ly + lz) / length;
      // Snow and rock lie in streaks along the fall line of the face.
      final along = px * fallX[px] + py * fallY[px];
      final across = px * fallY[px] - py * fallX[px];
      final coarse = smoothNoise(
        along * 0.06,
        across * 0.3,
        period: 4096,
        seed: seed + 7,
      );
      final fine = smoothNoise(
        along * 0.16,
        across * 0.8,
        period: 4096,
        seed: seed + 9,
      );
      final streak = coarse * 0.6 + fine * 0.4;
      final up = height - 1 - py;
      final fromTop = summit[px] - up;
      final snow =
          1 -
              fromTop / math.max(4, cap[px]) +
              (streak - 0.5) * 1.3 +
              (light - 0.6) * 0.4 >
          0;
      snowy[i] = snow;
      final tone = light + (bayer(px, py) - 0.5) * 0.06;
      int color;
      if (snow) {
        color = tone > 0.8
            ? colors.snow
            : (tone > 0.56 ? snowMid : colors.snowShade);
      } else {
        color = tone > 0.8
            ? colors.rock
            : (tone > 0.6
                  ? mid
                  : (tone > 0.42 ? colors.rockShade : colors.rockDark));
        // Dark streaks of bare rock.
        if (fine < 0.28) {
          color = tone > 0.6 ? colors.rockShade : colors.rockDark;
        }
      }
      // The lit edge of a snowy ridge.
      if (py == skyline[px] && snow && light > 0.75) color = 0xFFFFFFFF;
      image.put(px, py, color);
    }
  }
  // Icicles hang where the snow gives way to rock.
  for (var px = 0; px < width; px++) {
    var run = 0;
    for (var py = skyline[px]; py < height - 1; py++) {
      final i = py * width + px;
      run = snowy[i] ? run + 1 : 0;
      if (run < 3 || snowy[i + width]) continue;
      if (hash01(px, py, seed + 11) > 0.45) continue;
      final long = 1 + (hash01(px, py, seed + 12) * 4).floor();
      for (var k = 1; k <= long && py + k < height; k++) {
        image.put(px, py + k, k == long ? colors.snow : colors.snowShade);
      }
    }
  }
  // The foot fades into the haze: solid low down, dithered above.
  for (var py = 0; py < height; py++) {
    final below = (height - 1 - py) / math.max(1, height);
    if (below >= haze) continue;
    final fog = 1 - below / haze;
    for (var px = 0; px < width; px++) {
      if (!solid(px, py)) continue;
      if (fog > 0.6 || bayer(px, py) < fog * 1.4 - 0.2) {
        image.put(px, py, colors.haze);
      }
    }
  }
  return image;
}

int _blend(int a, int b) {
  int channel(int shift) => (((a >> shift) & 255) + ((b >> shift) & 255)) ~/ 2;
  return 0xFF000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
}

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

/// A row of snowy pines along the bottom edge, [height] pixels tall, on a
/// bank of snow. Each pine is a stack of drooping tiers, lit on the left,
/// with snow heaped on every tier, a cap on the tip and lumps falling off
/// the tips of the branches.
PixelImage pineForest({
  required int width,
  required int height,
  required int seed,
  int dark = 0xFF0C2229,
  int mid = 0xFF143A3A,
  int light = 0xFF1F5248,
  int snow = 0xFFEAF3FF,
  int snowShade = 0xFFA6BEDF,
}) {
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  // A snowbank under the trees.
  final bankTop = List<int>.filled(width, height);
  for (var x = 0; x < width; x++) {
    final bank =
        (4 + math.sin(x * 0.09 + seed) * 1.5 + hash01(x ~/ 5, seed) * 1.5)
            .round();
    bankTop[x] = height - bank;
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
    final tiers = math.max(3, tall ~/ 7);
    final tierRows = tall / tiers;
    for (var y = tip; y <= base; y++) {
      final t = (y - tip) / math.max(1, tall);
      final f = (t * tiers) % 1;
      final inTier = ((y - tip) - (t * tiers).floor() * tierRows).round();
      // Each tier droops: narrow at its top, flaring out at its bottom.
      final w = (half * (0.2 + 0.8 * t) * (0.5 + 0.5 * f)).round();
      for (var dx = -w; dx <= w; dx++) {
        final px = cx + dx;
        final side = dx / math.max(1, w);
        var color = side < -0.35 ? light : (side < 0.3 ? mid : dark);
        // Snow heaped on the top rows of each tier, more on the lit side.
        if (inTier == 0 && side < 0.5 ||
            inTier == 1 && side < -0.1 && bayer(px, y) < 0.7) {
          color = side < 0.1 ? snow : snowShade;
        }
        // The edge of a tier: lumps of snow at the tips of the branches.
        if (f > 0.75 && dx.abs() == w && hash01(px, y, seed) < 0.5) {
          color = side < 0 ? snow : snowShade;
        }
        image.put(px, y, color);
      }
    }
    // A cap of snow on the tip, and the trunk.
    image.put(cx, tip - 1, snow);
    image.put(cx, tip, snow);
    image.put(cx, base + 1, 0xFF2A1A12);
    image.put(cx, base + 2, 0xFF2A1A12);
    x += half * (1.1 + random.nextDouble() * 0.9);
  }
  // The bank over the feet of the trees: lit on top, bluer in the hollows.
  for (var px = 0; px < width; px++) {
    for (var y = bankTop[px]; y < height; y++) {
      final c = y == bankTop[px]
          ? snow
          : (bayer(px, y) < 0.3 ? snowShade : _blend(snow, snowShade));
      image.put(px, y, c);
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
