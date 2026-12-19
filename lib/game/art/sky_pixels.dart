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
