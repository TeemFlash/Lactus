import 'dart:math' as math;
import 'dart:typed_data';

import 'noise.dart';
import 'pixel_image.dart';
import 'sky_pixels.dart' show bayer;

/// The dust of the Moon in low sunlight, lightest first.
const moonDust = [
  0xFFF4F3EF, 0xFFDBDAD6, 0xFFC0BFBD, 0xFFA5A5A5, 0xFF8B8B8E, //
  0xFF717276, 0xFF595A60, 0xFF43444B, 0xFF2F3037, 0xFF1D1E25,
];

/// Heights of the ground in pixels, [width] by [depth], as if seen from
/// above: rolling dust pitted by craters of every size.
class _Relief {
  _Relief(this.width, this.depth, math.Random random, {required double size})
    : heights = Float32List(width * depth) {
    final seed = random.nextInt(1 << 16);
    for (var z = 0; z < depth; z++) {
      for (var x = 0; x < width; x++) {
        heights[z * width + x] =
            smoothNoise(x / 46, z / 46, period: 4096, seed: seed) * 9 +
            smoothNoise(x / 15, z / 15, period: 4096, seed: seed + 1) * 2.6 +
            smoothNoise(x / 4.5, z / 4.5, period: 4096, seed: seed + 2) * 0.8;
      }
    }
    // A few big old craters, many small fresh ones.
    final area = width * depth / 10000;
    for (final (count, from, to) in [
      (area * 0.55, 24.0, 40.0),
      (area * 2.2, 10.0, 20.0),
      (area * 9, 4.0, 8.0),
      (area * 30, 1.6, 3.4),
    ]) {
      for (var i = 0; i < count; i++) {
        _crater(
          random.nextDouble() * width,
          random.nextDouble() * depth,
          (from + random.nextDouble() * (to - from)) * size,
          0.6 + random.nextDouble() * 0.6,
        );
      }
    }
  }

  final int width;
  final int depth;
  final Float32List heights;

  double at(int x, int z) =>
      heights[z.clamp(0, depth - 1) * width + x.clamp(0, width - 1)];

  void _crater(double cx, double cz, double radius, double fresh) {
    final reach = radius * 1.7;
    final deep = radius * 0.42 * fresh;
    final peak = radius > 18;
    for (
      var z = math.max(0, (cz - reach).floor());
      z <= math.min(depth - 1, cz + reach);
      z++
    ) {
      for (
        var x = math.max(0, (cx - reach).floor());
        x <= math.min(width - 1, cx + reach);
        x++
      ) {
        final dx = x - cx;
        final dz = z - cz;
        // The rim is never a perfect circle.
        final bump =
            1 +
            (smoothNoise(
                      x / (radius * 0.6),
                      z / (radius * 0.6),
                      period: 4096,
                      seed: cx.floor(),
                    ) -
                    0.5) *
                0.22;
        final r = math.sqrt(dx * dx + dz * dz) / radius * bump;
        if (r >= 1.7) continue;
        final i = z * width + x;
        final rim = deep * 0.42;
        if (r < 1) {
          // A bowl with a flat floor, the big ones with a peak inside.
          final bowl = math.min(1.0, (1 - r * r) * 1.35);
          var h = rim - (deep + rim) * bowl;
          if (peak && r < 0.22) h += deep * 0.5 * (1 - r / 0.22);
          heights[i] = heights[i] * (1 - 0.6 * bowl) + h + 0.6 * bowl * 5;
        } else {
          final k = (1.7 - r) / 0.7;
          heights[i] += rim * k * k * k;
        }
      }
    }
  }
}

/// The ground of the Moon, bare and grey: dust in low sunlight from the
/// left, craters inside craters with lit walls and black shadows, boulders,
/// and the tracks of whoever came before. Column x starts at row [tops][x];
/// boulders on the skyline need a little room above. [far] ground lies at a
/// distance: smaller, dimmer and with nothing on it but craters and rocks.
PixelImage moonGround({
  required int height,
  required List<int> tops,
  required int seed,
  bool far = false,
  int trackFrom = 54,
}) {
  final width = tops.length;
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  // The ground is seen at a slant: one row down is several steps nearer.
  final slant = far ? 3.4 : 2.5;
  final depth = ((height + 40) * slant).ceil();
  final relief = _Relief(width, depth, random, size: far ? 0.7 : 1);
  final skyline = tops.reduce(math.min);

  for (var x = 0; x < width; x++) {
    for (var y = math.max(0, tops[x]); y < height; y++) {
      final d = y - tops[x];
      // Rows crowd together towards the skyline.
      final z = ((y - skyline) * slant + 60 / (1 + d * 0.16)).round();
      final here = relief.at(x, z);
      final slope =
          (relief.at(x + 1, z) - relief.at(x - 1, z)) * 0.62 +
          (relief.at(x, z + 1) - relief.at(x, z - 1)) * 0.3;
      var tone = 3.7 - slope * 2.5;
      // Steep walls to the left throw a shadow over the floor.
      for (var k = 2; k < 26; k += 2) {
        if (relief.at(x - k, z) - here > k * 0.44 + 0.7) {
          tone = math.max(tone, 7.6);
          break;
        }
      }
      // Dark and light patches of dust, and its grain.
      tone +=
          (smoothNoise(x / 34, z / 60, period: 4096, seed: seed + 9) - 0.5) *
          1.7;
      final grain = hash01(x, y, seed);
      if (grain < 0.05) tone += 1.1;
      if (grain > 0.96) tone -= 1.1;
      tone = math.max(tone, 0.6);
      // Light catches the skyline.
      if (d == 0) tone = math.min(tone, 0.6);
      if (d == 1) tone -= 0.8;
      // Nearer ground falls into shade towards the bottom of the screen.
      tone += math.max(0, d - (far ? 26 : 70)) / (far ? 26 : 34);
      tone += (bayer(x, y) - 0.5) * 0.8;
      image.put(x, y, moonDust[tone.round().clamp(0, moonDust.length - 1)]);
    }
  }

  // Boulders, on the skyline and down the slope.
  for (var i = 0; i < width ~/ (far ? 20 : 10); i++) {
    final x = 3 + random.nextInt(math.max(1, width - 6));
    final down = random.nextInt(3) == 0 ? 0 : random.nextInt(far ? 24 : 90);
    final y = tops[x] + down;
    final wide = far
        ? 2 + random.nextInt(3)
        : 3 +
              (random.nextDouble() * random.nextDouble() * (6 + down * 0.12))
                  .round();
    paintBoulder(image, x, y, wide, seed: seed + i);
  }
  if (!far) {
    _bootprints(image, tops, width, trackFrom);
    _wheelTracks(image, tops, width);
  }
  if (far) {
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        _tint(image, x, y, 0xFF10101E, 0.38);
      }
    }
  }
  return image;
}

/// Lays [color] over what is there, [alpha] strong; the air stays clear.
void _tint(PixelImage image, int x, int y, int color, double alpha) {
  final under = image.at(x, y);
  if (under == 0) return;
  int mix(int shift) {
    final a = under >> shift & 255;
    final b = color >> shift & 255;
    return (a + (b - a) * alpha).round() << shift;
  }

  image.put(x, y, 0xFF000000 | mix(16) | mix(8) | mix(0));
}

/// A boulder [wide] pixels across resting on row [base], lit from the left,
/// with its long shadow on the dust to the right.
void paintBoulder(
  PixelImage image,
  int x,
  int base,
  int wide, {
  required int seed,
}) {
  final high = math.max(2, (wide * 0.72).round());
  for (var k = 0; k < wide * 1.6; k++) {
    final thick = math.max(1, (high * 0.45 * (1 - k / (wide * 1.6))).round());
    for (var j = 0; j < thick; j++) {
      _tint(image, x + wide ~/ 2 + k, base + j, 0xFF14151B, 0.62);
    }
  }
  for (var dy = 0; dy <= high; dy++) {
    final v = dy / high;
    final half =
        wide / 2 * math.sqrt(math.max(0, 1 - math.pow(v, 2.6))) +
        (hash01(dy, seed) - 0.5) * wide * 0.12;
    for (var px = (x - half).round(); px <= (x + half).round(); px++) {
      final u = (px - x) / math.max(1.0, wide / 2);
      // Broken faces rather than a ball.
      final face =
          (smoothNoise(px / 2.6, dy / 2.6, period: 4096, seed: seed) - 0.5) *
          2.6;
      final tone = 3.6 + u * 3 - v * 2.2 + face + (bayer(px, dy) - 0.5) * 0.7;
      image.put(px, base - dy, moonDust[tone.round().clamp(0, 9)]);
    }
  }
}

/// Bootprints, left and right, wandering down from the flag.
void _bootprints(PixelImage image, List<int> tops, int width, int from) {
  for (var i = 0; i < 17; i++) {
    final x = (from + i * 5.7).round();
    final row = 9 + (i * 1.7 + math.sin(i * 0.8) * 2).round();
    if (x >= width - 4) return;
    final y = tops[x] + row + (i.isEven ? 0 : 3);
    for (var k = 0; k < 4; k++) {
      _tint(image, x + k, y, 0xFF17181E, k == 2 ? 0.35 : 0.62);
      _tint(image, x + k, y + 1, 0xFFFFFFFF, 0.3);
    }
  }
}

/// Two ribbed wheel tracks that cross the ground and leave the picture.
void _wheelTracks(PixelImage image, List<int> tops, int width) {
  for (var x = (width * 0.42).round(); x < width; x++) {
    final t = (x - width * 0.42) / (width * 0.58);
    for (final gap in const [0, 1]) {
      final y =
          tops[x] +
          (58 - 26 * t + math.sin(t * 5) * 4 + gap * (13 - 5 * t)).round();
      for (var k = 0; k < 3; k++) {
        final rib = (x + k) % 3 == 0;
        _tint(image, x, y + k, 0xFF17181E, rib ? 0.55 : 0.28);
      }
      _tint(image, x, y + 3, 0xFFFFFFFF, 0.2);
    }
  }
}
