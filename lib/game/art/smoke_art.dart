import 'dart:math' as math;

import 'island_pixels.dart' show PixelImage;
import 'noise.dart';
import 'sky_pixels.dart' show bayer;

/// A column of smoke boiling up out of a crater, as pixel art: lumps of
/// smoke in front of lumps, each shaded like a ball, cool grey where the sky
/// lights it from the upper left and orange where the fire lights it from
/// below, with dark creases between them. Pure Dart, in art pixels.

/// Dark smoke, from the deepest shadow to the lit tops.
const smokeGreys = [
  0xFF1E1415,
  0xFF2C1C1C,
  0xFF3C2624,
  0xFF4E322E,
  0xFF62403A,
  0xFF765650,
  0xFF8C7470,
];

/// Smoke lit by the fire below, from dim to hot.
const smokeEmbers = [
  0xFF3A201E,
  0xFF5A2A20,
  0xFF7E3A22,
  0xFFA84E28,
  0xFFD06E30,
  0xFFF0984A,
];

/// One lump of smoke.
typedef _Puff = ({double x, double y, double r, double u, double fade});

/// The frames of a seamless loop of a smoke column [width] by [height]
/// pixels; the crater is at the middle of the bottom edge.
///
/// The lumps rise along a fixed, gently winding path that leans with the
/// wind, growing as they go, and spread into a wide head at the top where
/// they thin out. Each lump's size and shape depend only on how far up the
/// path it is, so after a loop every lump stands where the one above it
/// started and the loop has no seam. [strength] 0 is a lazy plume; 1 is an
/// eruption: a thicker, darker column lit hotter from below.
List<PixelImage> smokeColumn({
  required int width,
  required int height,
  required int seed,
  int frames = 12,
  double strength = 0,
}) => [
  for (var f = 0; f < frames; f++)
    _smokeFrame(
      width: width,
      height: height,
      seed: seed,
      t: f / frames,
      strength: strength,
    ),
];

PixelImage _smokeFrame({
  required int width,
  required int height,
  required int seed,
  required double t,
  required double strength,
}) {
  final image = PixelImage(width, height);
  final phase1 = hash01(seed, 1) * 6.28;
  final phase2 = hash01(seed, 2) * 6.28;
  final lean = (hash01(seed, 3) < 0.5 ? -1 : 1) * width * 0.07;
  final cx = width / 2;
  final rise = height * 0.84;
  final r0 = 5.0 + strength * 2;
  final r1 = width * (0.16 + strength * 0.03);

  double smooth(double a, double b, double x) {
    final k = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return k * k * (3 - 2 * k);
  }

  // Where along its path a lump at height u stands, and how big it is.
  _Puff at(double u, {double side = 0}) {
    final swell = 0.82 + 0.36 * (0.5 + 0.5 * math.sin(u * 19 + phase1 * 2));
    final r = (r0 + (r1 - r0) * math.pow(u, 0.7)) * swell;
    final wobble =
        (2 + u * width * 0.05) *
        (math.sin(u * 9 + phase1) * 0.6 + math.sin(u * 17 + phase2) * 0.4);
    final spread = width * 0.2 * smooth(0.45, 1.0, u);
    final fade = smooth(0.0, 0.04, u) * (1 - smooth(0.94, 1.0, u));
    // At the very top the lumps thin out and shrink away.
    final thin = 1 - 0.6 * smooth(0.84, 1.0, u);
    return (
      x: cx + wobble + lean * u * u + side * spread,
      y: height - 3 - u * rise + side.abs() * r * 0.4,
      r:
          (side == 0 ? r : r * (side.abs() > 1 ? 0.62 : 0.8)) *
          (0.4 + 0.6 * smooth(0, 0.06, u)) *
          thin,
      u: u,
      fade: fade,
    );
  }

  const slots = 15;
  // Smooth stand-ins for random numbers: they change slowly with u, so
  // the loop stays seamless.
  double wave(double u, int k, double f) =>
      0.5 + 0.5 * math.sin(u * f + k * 2.39 + phase2 * (k + 1));
  final lumps = <_Puff>[];
  for (var i = 0; i < slots; i++) {
    final step = (i + t) / slots;
    final u = math.pow(step, 1.3).toDouble();
    final centre = at(u);
    // Lumps zigzag a little either side of the path.
    final main = (
      x: centre.x + centre.r * 0.38 * math.cos(step * slots * math.pi),
      y: centre.y,
      r: centre.r,
      u: centre.u,
      fade: centre.fade,
    );
    final group = <_Puff>[];
    if (u > 0.45) {
      // The head spreads out wide.
      if (u > 0.62) {
        group.add(at(u, side: -2));
        group.add(at(u, side: 2));
      }
      group.add(at(u, side: -1));
      group.add(at(u, side: 1));
    }
    group.add(main);
    // Smaller lumps billow round the top and sides of each one, and tiny
    // ones crowd their rims like the florets of a cauliflower.
    var n = 0;
    for (final base in [...group]) {
      n++;
      for (var k = 0; k < 4; k++) {
        final angle = -math.pi / 2 + (wave(u, k + n * 5, 23) * 2 - 1) * 1.55;
        final reach = base.r * (0.5 + 0.35 * wave(u, k + n * 7, 31));
        final size = base.r * (0.3 + 0.36 * wave(u, k + n * 3, 41));
        group.add((
          x: base.x + math.cos(angle) * reach,
          y: base.y + math.sin(angle) * reach,
          r: size,
          u: base.u,
          fade: base.fade,
        ));
      }
      for (var k = 0; k < 7; k++) {
        final angle =
            -math.pi / 2 +
            (k - 3) * 0.62 +
            (wave(u, k + n * 11, 29) - 0.5) * 0.5;
        final reach = base.r * (0.78 + 0.12 * wave(u, k + n * 13, 37));
        final size = base.r * (0.2 + 0.14 * wave(u, k + n * 17, 43));
        group.add((
          x: base.x + math.cos(angle) * reach,
          y: base.y + math.sin(angle) * reach,
          r: size,
          u: base.u,
          fade: base.fade,
        ));
      }
    }
    lumps.addAll(group);
  }
  // The smoke as a relief: every lump is a dome, and each pixel takes the
  // highest dome over it, so lumps merge with a crease where they meet.
  final relief = List<double>.filled(width * height, -1);
  final fades = List<double>.filled(width * height, 0);
  for (final (n, lump) in lumps.indexed) {
    final r = lump.r;
    if (r < 0.8 || lump.fade <= 0) continue;
    // Some lumps stand a little proud of the rest.
    final lift = r * 0.12 * math.sin(n * 2.17 + lump.u * 9);
    for (
      var y = math.max(0, (lump.y - r).floor());
      y <= math.min(height - 1, (lump.y + r).ceil());
      y++
    ) {
      for (
        var x = math.max(0, (lump.x - r).floor());
        x <= math.min(width - 1, (lump.x + r).ceil());
        x++
      ) {
        final dx = x + 0.5 - lump.x;
        final dy = y + 0.5 - lump.y;
        final d2 = dx * dx + dy * dy;
        if (d2 > r * r) continue;
        final h = lift + math.sqrt(r * r - d2);
        final i = y * width + x;
        if (h > relief[i]) {
          relief[i] = h;
          fades[i] = lump.fade;
        }
      }
    }
  }
  // A little soft noise on the relief, so the light breaks up into
  // swirls.
  double noise(double x, double y) {
    final ix = x.floor();
    final iy = y.floor();
    final fx = x - ix;
    final fy = y - iy;
    double s(double k) => k * k * (3 - 2 * k);
    final a = hash01(ix, iy, seed + 21);
    final b = hash01(ix + 1, iy, seed + 21);
    final c = hash01(ix, iy + 1, seed + 21);
    final d = hash01(ix + 1, iy + 1, seed + 21);
    final top = a + (b - a) * s(fx);
    final bottom = c + (d - c) * s(fx);
    return top + (bottom - top) * s(fy);
  }

  // Where lumps meet, the relief folds in: a crease. Found before the
  // blur below smooths them over.
  final crease = List<double>.filled(width * height, 0);
  for (var y = 1; y < height - 1; y++) {
    for (var x = 1; x < width - 1; x++) {
      final i = y * width + x;
      final h = relief[i];
      if (h < 0) continue;
      var sum = 0.0;
      var inside = 0;
      for (final o in [-1, 1, -width, width]) {
        final v = relief[i + o];
        if (v < 0) continue;
        sum += v;
        inside++;
      }
      if (inside == 4) crease[i] = (sum / 4 - h).clamp(0.0, 4.0);
    }
  }

  // Soften the creases: smoke is puffy, not rock. A few passes of a box
  // blur over the inside of the column, with a little noise to swirl the
  // light.
  for (var pass = 0; pass < 3; pass++) {
    final soft = List<double>.of(relief);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final i = y * width + x;
        if (relief[i] < 0) continue;
        var sum = 0.0;
        for (var oy = -1; oy <= 1; oy++) {
          for (var ox = -1; ox <= 1; ox++) {
            final px = x + ox;
            final py = y + oy;
            final v = px < 0 || py < 0 || px >= width || py >= height
                ? -1.0
                : relief[py * width + px];
            sum += v < 0 ? 0 : v;
          }
        }
        soft[i] = sum / 9;
      }
    }
    relief.setAll(0, soft);
  }
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final i = y * width + x;
      if (relief[i] < 0) continue;
      relief[i] += (noise(x / 6, y / 6) - 0.5) * 1.2;
    }
  }

  double at2(int x, int y) {
    if (x < 0 || y < 0 || x >= width || y >= height) return -1;
    return relief[y * width + x];
  }

  for (var y = 0; y < height; y++) {
    // The fire lights the column from below, less the higher it goes.
    final above = ((height - 3 - y) / rise).clamp(0.0, 1.0);
    final glow = math.pow(1 - above * 0.85, 1.5) * (1.35 + 0.4 * strength);
    for (var x = 0; x < width; x++) {
      final h = relief[y * width + x];
      if (h < 0) continue;
      final b = bayer(x, y);
      if (b >= fades[y * width + x]) continue;
      // The slope of the relief, from its neighbours; past the edge the
      // relief drops away steeply.
      double side(int sx, int sy) {
        final v = at2(x + sx, y + sy);
        return v < 0 ? h - 3 : v;
      }

      final gx = (side(1, 0) - side(-1, 0)) / 2;
      final gy = (side(0, 1) - side(0, -1)) / 2;
      final len = math.sqrt(gx * gx + gy * gy + 1);
      final nx = -gx / len;
      final ny = -gy / len;
      final nz = 1 / len;
      // Sky light from the upper left and the front; fire from below.
      final sky = math.max(0.0, -0.5 * nx - 0.78 * ny + 0.3 * nz);
      final fire = math.max(0.0, 0.98 * ny + 0.12 * nz) * glow;
      final dither = (b - 0.5) * 0.1;
      final grain = (hash01(x ~/ 2, y ~/ 2, seed + 9) - 0.5) * 0.06;
      final fold = crease[y * width + x];
      final light =
          0.02 +
          sky * (0.95 + 0.25 * above) -
          0.08 * strength -
          (fold > 0.35 ? 0.16 + fold * 0.08 : 0) +
          dither +
          grain;
      if (fire > 0.16 + dither && fire > light * 0.8) {
        final k = (fire * smokeEmbers.length * 0.85 + dither).floor().clamp(
          0,
          smokeEmbers.length - 1,
        );
        image.put(x, y, smokeEmbers[k]);
      } else {
        final k = (light * smokeGreys.length).floor().clamp(
          0,
          smokeGreys.length - 1,
        );
        image.put(x, y, smokeGreys[k]);
      }
    }
  }
  return image;
}
