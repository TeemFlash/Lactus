import 'dart:math' as math;

import 'island_pixels.dart' show PixelImage;
import 'moon_ground.dart';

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

/// The skyline of the Moon below the ball, column by column: a curve with
/// low hills, leaving room above it for what grows there.
List<int> lunarSkyline({
  required int width,
  required int height,
  required int seed,
}) {
  final random = math.Random(seed);
  final hills = [
    for (var i = 0; i < 4; i++)
      (
        x: random.nextDouble() * width,
        width: 30 + random.nextDouble() * 50,
        rise: 2 + random.nextDouble() * 5,
      ),
  ];
  return [
    for (var x = 0; x < width; x++)
      () {
        final u = x / math.max(1, width - 1) - 0.5;
        var top = height * 0.66 - u * u * height * 0.8;
        for (final hill in hills) {
          final d = (x - hill.x) / hill.width;
          if (d.abs() < 1) top += hill.rise * (1 - d * d) * (1 - d * d);
        }
        return height - top.round().clamp(1, height);
      }(),
  ];
}

/// The ground of the Moon far below the ball, [height] pixels tall.
PixelImage lunarHorizon({
  required int width,
  required int height,
  required int seed,
}) => moonGround(
  height: height,
  tops: lunarSkyline(width: width, height: height, seed: seed),
  seed: seed,
  far: true,
);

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
/// deeper down, and glints in it.
PixelImage groundFill({
  required int height,
  required List<int> tops,
  required List<int> colors,
  required int seed,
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
  for (var i = 0; i < width ~/ 3; i++) {
    final x = random.nextInt(width);
    final y = tops[x] + 2 + random.nextInt(14);
    if (y < height) image.put(x, y, colors[0]);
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
