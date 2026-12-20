import 'dart:math' as math;

import 'island_pixels.dart' show PixelImage;
import 'noise.dart';

/// Pure Dart pixel art for the far layers of Ice Peak and the Moon: skies,
/// mountain ranges and the lunar horizon. Measured in art pixels, like the
/// islands, so tests can check them without a Flutter engine.

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

/// A 4×4 ordered dither threshold in [0, 1).
double bayer(int x, int y) => _bayer[(y & 3) * 4 + (x & 3)] / 16;

/// A vertical gradient through [stops], top to bottom: one flat band per
/// colour, meeting the next in a dithered seam [seam] rows tall.
PixelImage bandedSky(int width, int height, List<int> stops, {int seam = 8}) {
  assert(stops.isNotEmpty);
  final image = PixelImage(width, height);
  final spans = stops.length - 1;
  final rowsPerBand = height / math.max(1, spans);
  final ramp = (seam / rowsPerBand).clamp(0.05, 1.0);
  for (var y = 0; y < height; y++) {
    final s = spans == 0 ? 0.0 : y / math.max(1, height - 1) * spans;
    final lower = s.floor().clamp(0, math.max(0, spans - 1)).toInt();
    final f = s - lower;
    final k = ((f - (1 - ramp) / 2) / ramp).clamp(0.0, 1.0);
    for (var x = 0; x < width; x++) {
      final next = spans > 0 && bayer(x, y) < k;
      image.put(x, y, stops[next ? lower + 1 : lower]);
    }
  }
  return image;
}

/// Scatters [count] stars over the top [reach] of [image], thicker near the
/// top. Some of the bright ones get a four-point sparkle.
void scatterStars(
  PixelImage image, {
  required int count,
  required int seed,
  double reach = 1,
  List<int> colors = const [0xFF7F86B8, 0xFFB7C2F0, 0xFFFFFFFF],
}) {
  for (var i = 0; i < count; i++) {
    final x = (hash01(i, seed, 1) * image.width).floor();
    final along = hash01(i, seed, 2);
    final y = (along * along * reach * image.height).floor();
    final tone = hash01(i, seed, 3);
    final color = colors[(tone * colors.length).floor()];
    image.put(x, y, color);
    if (tone > 0.93) {
      final glow = colors[math.max(0, colors.length - 2)];
      image.put(x - 1, y, glow);
      image.put(x + 1, y, glow);
      image.put(x, y - 1, glow);
      image.put(x, y + 1, glow);
    }
  }
}

/// Stars as little crosses: a bright core with four faint points.
void starCrosses(
  PixelImage image, {
  required int count,
  required int seed,
  double reach = 0.5,
  int core = 0xFFFFF6E8,
  int ray = 0xFFB8A6E0,
}) {
  for (var i = 0; i < count; i++) {
    final x = (hash01(i, seed, 11) * image.width).floor();
    final along = hash01(i, seed, 12);
    final y = (along * along * reach * image.height).floor();
    final big = hash01(i, seed, 13) > 0.6;
    final behind = image.at(x, y - 3);
    image.put(x, y, core);
    final arm = big ? 2 : 1;
    for (var k = 1; k <= arm; k++) {
      final color = k == 1 ? ray : _half(ray, behind);
      image.put(x - k, y, color);
      image.put(x + k, y, color);
      image.put(x, y - k, color);
      image.put(x, y + k, color);
    }
  }
}

int _half(int a, int b) {
  int channel(int shift) => (((a >> shift) & 255) + ((b >> shift) & 255)) ~/ 2;
  return 0xFF000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
}

/// Colours of a mountain range: rock and snow, each lit and in shadow.
class RangeColors {
  const RangeColors({
    required this.rockLit,
    required this.rockShade,
    required this.snowLit,
    required this.snowShade,
    this.ground,
  });

  final int rockLit;
  final int rockShade;
  final int snowLit;
  final int snowShade;

  /// Snowfield along the bottom, lightest first; none for a far range.
  final List<int>? ground;
}

/// A row of snowy peaks [height] pixels tall at most, standing on the bottom
/// edge. Each peak is a pair of slopes; the face towards the light (the upper
/// left, as in the rest of the game) is lit, the other is in shadow, and the
/// snow line wanders down the gullies.
PixelImage mountainRange({
  required int width,
  required int height,
  required int seed,
  required RangeColors colors,
  required double low,
  required double high,
}) {
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  final peaks = <({double x, double top, double left, double right})>[];
  var x = -random.nextDouble() * 30;
  while (x < width + 40) {
    peaks.add((
      x: x,
      top: low + random.nextDouble() * (high - low),
      left: 0.5 + random.nextDouble() * 0.55,
      right: 0.6 + random.nextDouble() * 0.6,
    ));
    x += 22 + random.nextDouble() * 40;
  }
  final ground = colors.ground;
  for (var cx = 0; cx < width; cx++) {
    var best = 0.0;
    var lit = true;
    var summit = 0.0;
    for (final peak in peaks) {
      final d = cx - peak.x;
      final y = d < 0 ? peak.top + d * peak.left : peak.top - d * peak.right;
      if (y > best) {
        best = y;
        lit = d < 0;
        summit = peak.top;
      }
    }
    // A ragged ridge: steps of a pixel or two every few columns.
    final ridge = (best + (hash01(cx ~/ 3, seed, 5) - 0.5) * 2.4).round();
    final snowLine =
        summit -
        (5 + hash01(cx ~/ 2, seed, 6) * 9 + math.sin(cx * 0.4 + seed) * 2);
    for (var up = 0; up < ridge && up < height; up++) {
      final y = height - 1 - up;
      // Snow runs down a few gullies below the caps.
      final gully = hash01(cx + up ~/ 2, seed, 7) < 0.07;
      final snowy = up >= snowLine || (gully && up >= snowLine - 12);
      final color = snowy
          ? (lit ? colors.snowLit : colors.snowShade)
          : (lit ? colors.rockLit : colors.rockShade);
      image.put(cx, y, color);
    }
    if (ground != null) {
      // Drifts along the foot of the range.
      final depth =
          (9 + math.sin(cx * 0.05 + seed) * 3 + hash01(cx ~/ 4, seed, 8) * 2)
              .round();
      for (var up = 0; up < depth; up++) {
        final band = ((depth - 1 - up) / depth * ground.length).floor();
        image.put(
          cx,
          height - 1 - up,
          ground[band.clamp(0, ground.length - 1)],
        );
      }
    }
  }
  return image;
}

/// Colours of the lunar horizon, lit rim first.
const lunarSurface = [
  0xFFD6D7DE,
  0xFFA9ABB4,
  0xFF8E909A,
  0xFF767883,
  0xFF62646F,
  0xFF50525D,
];

/// The curve of the Moon under the ball, [height] pixels tall at the middle:
/// grey dust with low hills and craters squashed by perspective.
PixelImage lunarHorizon({
  required int width,
  required int height,
  required int seed,
}) {
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  final hills = [
    for (var i = 0; i < 4; i++)
      (
        x: random.nextDouble() * width,
        width: 30 + random.nextDouble() * 50,
        rise: 3 + random.nextDouble() * 6,
      ),
  ];
  final tops = List<int>.filled(width, 0);
  for (var x = 0; x < width; x++) {
    final u = x / math.max(1, width - 1) - 0.5;
    var top = height * 0.72 - u * u * height * 0.9;
    for (final hill in hills) {
      final d = (x - hill.x) / hill.width;
      if (d.abs() < 1) top += hill.rise * (1 - d * d);
    }
    tops[x] = top.round().clamp(1, height);
    for (var up = 0; up < tops[x]; up++) {
      final depth = tops[x] - 1 - up;
      final y = height - 1 - up;
      final color = switch (depth) {
        0 => lunarSurface[0],
        1 || 2 => lunarSurface[1],
        _ =>
          lunarSurface[(2 + depth / height * 6 + bayer(x, y) * 1.2)
              .floor()
              .clamp(2, lunarSurface.length - 1)],
      };
      image.put(x, y, color);
    }
  }
  // Craters, larger nearer the viewer.
  for (var i = 0; i < 9; i++) {
    final cx = random.nextInt(width);
    final depthFromTop = 4 + random.nextDouble() * (tops[cx] - 8);
    if (tops[cx] < 10) continue;
    final cy = height - tops[cx] + depthFromTop.round();
    final near = depthFromTop / tops[cx];
    final rx = (3 + near * 9 + random.nextDouble() * 3).round();
    final ry = math.max(1, (rx * 0.32).round());
    for (var dy = -ry - 1; dy <= ry + 1; dy++) {
      for (var dx = -rx - 1; dx <= rx + 1; dx++) {
        final px = cx + dx;
        final py = cy + dy;
        if (image.at(px, py) == 0) continue;
        final d = math.sqrt(
          math.pow(dx / (rx + 0.5), 2) + math.pow(dy / (ry + 0.5), 2),
        );
        if (d <= 0.78) {
          // The bowl: its far wall faces the light, the near one is dark.
          image.put(px, py, dy <= 0 ? lunarSurface[3] : lunarSurface[5]);
        } else if (d <= 1.12) {
          image.put(px, py, dy > 0 ? lunarSurface[1] : lunarSurface[4]);
        }
      }
    }
  }
  return image;
}

/// Snow over ice, lightest first: the start hill on Ice Peak.
const snowGround = [
  0xFFFFFFFF,
  0xFFEAF4FD,
  0xFFD3E6F8,
  0xFFBDD6F0,
  0xFFA3C3E6,
  0xFF89AEDA,
];

/// Solid ground under a surface line: column x starts at row [tops][x] and
/// goes down to the bottom edge, with a lit rim and darker dithered layers
/// deeper down. [craters] pits it like the Moon; otherwise it glints.
PixelImage groundFill({
  required int height,
  required List<int> tops,
  required List<int> colors,
  required int seed,
  bool craters = false,
}) {
  final width = tops.length;
  final image = PixelImage(width, height);
  const layer = 9;
  for (var x = 0; x < width; x++) {
    for (var y = math.max(0, tops[x]); y < height; y++) {
      final depth = y - tops[x];
      final color = switch (depth) {
        0 => colors[0],
        1 || 2 => colors[1],
        _ =>
          colors[(2 + (depth - 3) / layer + bayer(x, y) * 0.9).floor().clamp(
            2,
            colors.length - 1,
          )],
      };
      image.put(x, y, color);
    }
  }
  final random = math.Random(seed);
  if (craters) {
    for (var i = 0; i < width ~/ 14; i++) {
      final cx = random.nextInt(width);
      final cy = tops[cx] + 5 + random.nextInt(math.max(1, height - tops[cx]));
      final rx = 2 + random.nextInt(5);
      final ry = math.max(1, (rx * 0.45).round());
      for (var dy = -ry - 1; dy <= ry + 1; dy++) {
        for (var dx = -rx - 1; dx <= rx + 1; dx++) {
          final px = cx + dx;
          final py = cy + dy;
          if (px < 0 || px >= width || py < tops[px] + 3) continue;
          final d = math.sqrt(
            math.pow(dx / (rx + 0.5), 2) + math.pow(dy / (ry + 0.5), 2),
          );
          if (d <= 0.78) {
            image.put(px, py, dy <= 0 ? colors[3] : colors[colors.length - 1]);
          } else if (d <= 1.12) {
            image.put(px, py, dy > 0 ? colors[1] : colors[4]);
          }
        }
      }
    }
  } else {
    for (var i = 0; i < width ~/ 3; i++) {
      final x = random.nextInt(width);
      final y = tops[x] + 2 + random.nextInt(14);
      if (y < height) image.put(x, y, colors[0]);
    }
  }
  return image;
}

/// Basalt under a glowing rim: the start hill in the Ember Lands. The rim
/// colour also marks embers caught in the rock.
const fireGround = [
  0xFFFF9A3A,
  0xFF6A4A44,
  0xFF4E3634,
  0xFF3E2A2C,
  0xFF322226,
  0xFF261A20,
];

/// Smoke and ash hanging in the sky: dark, ragged clouds whose undersides
/// are lit by the lava below.
void ashClouds(
  PixelImage image, {
  required int count,
  required int seed,
  int dark = 0xFF2A1416,
  int lit = 0xFF5A2418,
  double reach = 0.75,
}) {
  final random = math.Random(seed);
  for (var i = 0; i < count; i++) {
    final cx = random.nextDouble() * image.width;
    final cy = (0.05 + random.nextDouble() * reach) * image.height;
    final rx = 30 + random.nextDouble() * 60;
    final ry = 5 + random.nextDouble() * 9;
    for (var y = (cy - ry - 3).floor(); y <= (cy + ry + 3).ceil(); y++) {
      for (var x = (cx - rx - 6).floor(); x <= (cx + rx + 6).ceil(); x++) {
        final px = x % image.width;
        if (y < 0 || y >= image.height) continue;
        final u = (x - cx) / rx;
        final v = (y - cy) / ry;
        // A lumpy top edge and a flatter bottom.
        final lump =
            hash01(x ~/ 5, i, seed) * 0.35 + hash01(x ~/ 11, i, 9) * 0.3;
        final d = u * u + (v < 0 ? v * v * (1 - lump) : v * v * 1.4);
        if (d > 1) continue;
        final fade = 1 - d;
        if (bayer(px, y) > fade * 2.2) continue;
        final underside = v > 0.45 && d > 0.35;
        image.put(px, y, underside ? lit : dark);
      }
    }
  }
}

/// A great volcano on the horizon with smaller peaks around it: dark rock
/// lit from the upper left, a glowing crater and lava running down its
/// flanks. [crater] receives where the crater is, in image pixels.
PixelImage volcanoRange({
  required int width,
  required int height,
  required int seed,
  void Function(int x, int y)? crater,
}) {
  const rockRidge = 0xFF4E3032;
  const rockLit = 0xFF3E2428;
  const rockMid = 0xFF331D22;
  const rockShade = 0xFF28171C;
  const rockDeep = 0xFF1F1116;
  const farLit = 0xFF2E1A20;
  const farShade = 0xFF221318;
  const heat = 0xFF5A2218;
  const lava = [0xFFFFE27A, 0xFFFFA02E, 0xFFE0521C, 0xFF9A2E16];
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  // Small far peaks first, then the volcano in front of them.
  final peaks = <({double x, double top, double left, double right})>[];
  var x = -random.nextDouble() * 20;
  while (x < width + 30) {
    peaks.add((
      x: x,
      top: height * (0.25 + random.nextDouble() * 0.25),
      left: 0.7 + random.nextDouble() * 0.6,
      right: 0.7 + random.nextDouble() * 0.6,
    ));
    x += 18 + random.nextDouble() * 30;
  }
  for (var cx = 0; cx < width; cx++) {
    var best = 0.0;
    var lit = true;
    for (final peak in peaks) {
      final d = cx - peak.x;
      final y = d < 0 ? peak.top + d * peak.left : peak.top - d * peak.right;
      if (y > best) {
        best = y;
        lit = d < 0;
      }
    }
    final ridge = (best + (hash01(cx ~/ 2, seed, 5) - 0.5) * 2).round();
    for (var up = 0; up < ridge && up < height; up++) {
      image.put(cx, height - 1 - up, lit ? farLit : farShade);
    }
  }
  // The volcano: a wide cone with a flat, broken top. Gullies fan out from
  // the summit, with ridges caught by the light on the left flank.
  final peakX = width * (0.3 + random.nextDouble() * 0.15);
  final summit = height * 0.92;
  final mouth = width * 0.045;
  final slope = summit / (width * 0.38);
  final apex = height - summit - mouth * 1.5;
  final tops = List<int>.filled(width, 0);
  for (var cx = 0; cx < width; cx++) {
    final d = (cx - peakX).abs();
    final rise = d < mouth
        ? summit - (mouth - d) * 0.5
        : summit - (d - mouth) * slope;
    final top = (rise + (hash01(cx ~/ 3, seed, 6) - 0.5) * 2.5).round();
    tops[cx] = top;
    final left = cx < peakX;
    for (var up = 0; up < top && up < height; up++) {
      final y = height - 1 - up;
      final spoke = (cx - peakX) / (y - apex);
      final band = spoke * 8 + (hash01(cx ~/ 2, y ~/ 3, seed + 1) - 0.5) * 0.4;
      final within = band - band.floor();
      final gully = hash01(band.floor(), seed, 7) < 0.45;
      final int color;
      if (left) {
        color = within < 0.2 ? rockRidge : (gully ? rockMid : rockLit);
      } else {
        color = within > 0.82 || gully ? rockDeep : rockShade;
      }
      image.put(cx, y, color);
    }
  }
  final craterX = peakX.round();
  final craterY = height - 1 - tops[craterX];
  crater?.call(craterX, craterY);
  // The crater glows.
  for (var dx = -mouth.round(); dx <= mouth.round(); dx++) {
    final cx = craterX + dx;
    if (cx < 0 || cx >= width) continue;
    final y = height - tops[cx];
    image.put(cx, y, dx.abs() < mouth * 0.5 ? lava[0] : lava[1]);
    image.put(cx, y + 1, lava[2]);
  }
  // Lava spills over the rim and runs down the gullies: wide and bright at
  // the top, thinner and cooler further down, warming the rock beside it.
  bool rock(int px, int py) {
    if (px < 0 || px >= width || py < 0 || py >= height) return false;
    final color = image.at(px, py);
    return color != 0 && !lava.contains(color);
  }

  void flow(int px, int py, int span, int tone) {
    if (rock(px - 1, py)) image.put(px - 1, py, heat);
    if (rock(px + span, py)) image.put(px + span, py, heat);
    for (var dx = 0; dx < span; dx++) {
      if (image.at(px + dx, py) == 0) continue;
      final edge = span > 1 && dx == span - 1 ? 1 : 0;
      image.put(px + dx, py, lava[math.min(lava.length - 1, tone + edge)]);
    }
  }

  const spokes = [-0.5, -0.1, 0.35];
  for (final aim in spokes) {
    final spoke = aim + (random.nextDouble() - 0.5) * 0.12;
    final start = craterY + 1;
    final length = (height - start) * (0.55 + random.nextDouble() * 0.4);
    final phase = random.nextDouble() * 6;
    int? last;
    for (var py = start; py < height; py++) {
      final k = (py - start) / length;
      if (k > 1) break;
      final wander = math.sin((py - start) * 0.11 + phase) * (1 + k * 3);
      final px = (peakX + spoke * (py - apex) + wander).round();
      final span = k < 0.35 ? 3 : (k < 0.75 ? 2 : 1);
      final tone = k < 0.2 ? 0 : (k < 0.55 ? 1 : (k < 0.85 ? 2 : 3));
      final from = last == null ? px : math.min(last, px);
      final to = last == null ? px : math.max(last, px);
      for (var fx = from; fx <= to; fx++) {
        if (fx >= 0 && fx < width) flow(fx, py, span, tone);
      }
      last = px;
    }
  }
  return image;
}
