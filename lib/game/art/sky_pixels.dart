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

/// The curve of the Moon under the ball, [height] pixels tall at the middle,
/// seen low across the ground: rolling grey dust with craters squashed by
/// perspective, larger nearer the viewer, low rugged highlands on the far
/// curve and boulders strewn about.
///
/// Every pixel gets a height, and the sun low on the left lights its slope:
/// the far walls of the craters and the faces of the hills turned to the
/// sun are bright, the walls turned away are dark, and the rims cast long
/// shadows into the bowls. Darker seas of old lava lie in patches, and a
/// young crater throws bright rays over the dust.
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
  // Rugged highlands on the far curve.
  final peaks = [
    for (var i = 0; i < 3 + width ~/ 70; i++)
      (
        x: random.nextDouble() * width,
        rise: 2 + random.nextDouble() * 5,
        slope: 0.35 + random.nextDouble() * 0.4,
      ),
  ];
  final skyline = List<int>.filled(width, height);
  final ridge = List<double>.filled(width, 0);
  for (var x = 0; x < width; x++) {
    final u = x / math.max(1, width - 1) - 0.5;
    var top = height * 0.72 - u * u * height * 0.9;
    for (final hill in hills) {
      final d = (x - hill.x) / hill.width;
      if (d.abs() < 1) top += hill.rise * (1 - d * d);
    }
    var peak = 0.0;
    for (final p in peaks) {
      peak = math.max(peak, p.rise - (x - p.x).abs() * p.slope);
    }
    peak += (hash01(x ~/ 2, seed, 9) - 0.5) * 1.2 * math.min(1, peak);
    ridge[x] = peak;
    final rows = (top + math.max(0, peak)).round().clamp(1, height);
    skyline[x] = height - rows;
  }

  // The height of the ground: rolling dust, highlands and craters.
  final relief = List<double>.filled(width * height, 0);
  double near(int y) => (y / height).clamp(0.0, 1.0);
  for (var y = 0; y < height; y++) {
    final s = 0.35 + 0.65 * near(y);
    for (var x = 0; x < width; x++) {
      if (y < skyline[x]) continue;
      final roll = smoothNoise(
        x / (16 * s),
        y / (5 * s),
        period: 4096,
        seed: seed + 1,
      );
      final grit = smoothNoise(x / 1.6, y / 1.2, period: 4096, seed: seed + 2);
      // The highlands stand up from the far curve.
      final rise = math.max(0.0, ridge[x] - (y - skyline[x]) * 0.6);
      relief[y * width + x] = roll * 3 * s + grit * 0.5 + rise * 1.4;
    }
  }
  final craters = <({double x, double y, double r, double squash})>[];
  for (var i = 0; i < 9 + width ~/ 30; i++) {
    final x = random.nextDouble() * width;
    final cx = x.floor().clamp(0, width - 1);
    final room = height - 1 - skyline[cx];
    if (room < 8) continue;
    final y = skyline[cx] + 3 + random.nextDouble() * (room - 4);
    final k = near(y.round());
    final r = (2.5 + k * 11) * (0.6 + random.nextDouble() * 0.8);
    craters.add((x: x, y: y, r: r, squash: 0.26 + 0.16 * k));
  }
  for (final c in craters) {
    final ry = c.r * c.squash;
    for (var y = (c.y - ry * 1.8).floor(); y <= (c.y + ry * 1.8).ceil(); y++) {
      for (
        var x = (c.x - c.r * 1.8).floor();
        x <= (c.x + c.r * 1.8).ceil();
        x++
      ) {
        if (x < 0 || x >= width || y < 0 || y >= height) continue;
        if (y < skyline[x]) continue;
        final dx = (x - c.x) / c.r;
        final dy = (y - c.y) / ry;
        final d = math.sqrt(dx * dx + dy * dy);
        var h = 0.0;
        if (d < 1) h -= c.r * 0.45 * (1 - d * d);
        h += c.r * 0.28 * math.exp(-math.pow((d - 1) / 0.2, 2));
        relief[y * width + x] += h;
      }
    }
  }
  double at(int x, int y) {
    final cx = x.clamp(0, width - 1);
    final cy = y.clamp(0, height - 1);
    if (cy < skyline[cx]) return relief[(skyline[cx]) * width + cx];
    return relief[cy * width + cx];
  }

  // Seas of old lava: broad, darker patches.
  double sea(int x, int y) {
    final s = 0.35 + 0.65 * near(y);
    final n = smoothNoise(x / (40 * s), y / (12 * s), period: 4096, seed: seed);
    return ((n - 0.55) * 3).clamp(0.0, 1.0);
  }

  const lx = -0.82;
  const ly = -0.2;
  const lz = 0.54;
  const tanSun = 0.85;
  const shadow = 0xFF3C3E48;
  for (var y = 0; y < height; y++) {
    final k = near(y);
    // Perspective squashes the ground: a row is worth several columns.
    final squash = 1 / (0.26 + 0.16 * k);
    for (var x = 0; x < width; x++) {
      if (y < skyline[x]) continue;
      final h = at(x, y);
      final gx = (at(x + 1, y) - at(x - 1, y)) / 2;
      final gy = (at(x, y + 1) - at(x, y - 1)) / 2 / squash;
      final length = math.sqrt(gx * gx + gy * gy + 1);
      var light = (-gx * lx - gy * ly + lz) / length;
      // Long shadows from whatever stands between this pixel and the sun.
      var shade = false;
      for (var step = 1; step <= 16; step++) {
        if (at(x - step, y) > h + step * tanSun) {
          shade = true;
          break;
        }
      }
      light -= sea(x, y) * 0.14 + k * 0.1;
      light += (hash01(x, y, seed + 5) - 0.5) * 0.08;
      int color;
      if (shade) {
        color = light > 0.5 ? lunarSurface[5] : shadow;
      } else {
        final t = light + (bayer(x, y) - 0.5) * 0.05;
        color = t > 0.78
            ? lunarSurface[0]
            : (t > 0.64
                  ? lunarSurface[1]
                  : (t > 0.52
                        ? lunarSurface[2]
                        : (t > 0.42
                              ? lunarSurface[3]
                              : (t > 0.32
                                    ? lunarSurface[4]
                                    : lunarSurface[5]))));
      }
      image.put(x, y, color);
    }
  }
  // A young crater throws bright rays over the dust.
  if (craters.isNotEmpty) {
    final young = craters.reduce(
      (a, b) => a.r > b.r && a.y < height * 0.8 ? a : b,
    );
    final rays = 7 + random.nextInt(4);
    for (var i = 0; i < rays; i++) {
      final angle = i / rays * math.pi * 2 + random.nextDouble() * 0.4;
      final reach = young.r * (2.2 + random.nextDouble() * 2.4);
      for (var d = young.r * 1.2; d < reach; d += 0.7) {
        final x = (young.x + math.cos(angle) * d).round();
        final y = (young.y + math.sin(angle) * d * young.squash).round();
        if (x < 0 || x >= width || y < 0 || y >= height) continue;
        if (y <= skyline[x]) continue;
        if (bayer(x, y) > 1 - (d - young.r) / reach * 0.9) continue;
        final c = image.at(x, y);
        if (c == shadow) continue;
        image.put(x, y, c == lunarSurface[0] ? c : lunarSurface[1]);
      }
    }
  }
  // Boulders, each with a lit top and a shadow trailing away from the sun.
  for (var i = 0; i < 10 + width ~/ 25; i++) {
    final x = random.nextInt(width);
    final room = height - 1 - skyline[x];
    if (room < 4) continue;
    final y = skyline[x] + 2 + random.nextInt(room - 2);
    final size = 1 + (near(y) * 2.5 * random.nextDouble()).round();
    for (var dy = 0; dy < size; dy++) {
      for (var dx = 0; dx < size + 1; dx++) {
        image.put(
          x + dx,
          y - dy,
          dy == size - 1 && dx < size ? lunarSurface[0] : lunarSurface[2],
        );
      }
    }
    for (var k = 0; k < size * 2 + 1; k++) {
      image.put(x + size + 1 + k, y, shadow);
    }
  }
  // The far rim catches the sun.
  for (var x = 0; x < width; x++) {
    if (skyline[x] < height) image.put(x, skyline[x], lunarSurface[0]);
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

/// Long, thin banks of cloud across a fiery sky, layered like the streaks
/// of a sunset: dark on top, their undersides lit orange by the lava below,
/// with a bright hem and wisps trailing from the ends.
void emberClouds(
  PixelImage image, {
  required int count,
  required int seed,
  double from = 0.08,
  double to = 0.7,
}) {
  final random = math.Random(seed);
  for (var i = 0; i < count; i++) {
    final cx = random.nextDouble() * image.width;
    final along = from + random.nextDouble() * (to - from);
    final cy = along * image.height;
    final rx = 26 + random.nextDouble() * 60;
    final ry = 2.5 + random.nextDouble() * 3.5;
    // Lower clouds are lit more strongly.
    final warm = ((along - from) / math.max(0.01, to - from)).clamp(0.0, 1.0);
    final top = warm > 0.5 ? 0xFF3A1416 : 0xFF2A0E12;
    final mid = warm > 0.5 ? 0xFF5A1C16 : 0xFF441614;
    final lit = warm > 0.5 ? 0xFFB4441A : 0xFF8A3016;
    final hem = warm > 0.5 ? 0xFFF08A30 : 0xFFC85A20;
    final bumps = [
      for (var b = 0; b < 2 + random.nextInt(4); b++)
        (
          x: cx + (random.nextDouble() * 1.6 - 0.8) * rx,
          r: ry * (0.8 + random.nextDouble() * 1.2),
        ),
    ];
    for (var x = (cx - rx).floor(); x <= (cx + rx).ceil(); x++) {
      final u = (x - cx) / rx;
      if (u.abs() >= 1) continue;
      final px = x % image.width;
      var rise = ry * math.sqrt(1 - u * u) * 0.7;
      for (final bump in bumps) {
        final d = (x - bump.x).abs();
        if (d < bump.r) {
          rise = math.max(rise, ry * 0.4 + math.sqrt(bump.r * bump.r - d * d));
        }
      }
      final up = (cy - rise).round();
      final down = (cy + ry * 0.5 * math.sqrt(1 - u * u)).round();
      for (var y = up; y <= down; y++) {
        if (y < 0 || y >= image.height) continue;
        // Thin at the ends: some pixels let the sky through.
        if (u.abs() > 0.75 && bayer(px, y) < (u.abs() - 0.75) * 4) continue;
        final f = (y - up) / math.max(1, down - up);
        final t = f + (bayer(px, y) - 0.5) * 0.3;
        var c = t > 0.78 ? lit : (t > 0.4 ? mid : top);
        if (y == down) c = bayer(px, y) < 0.55 ? hem : lit;
        image.put(px, y, c);
      }
    }
    // Wisps trailing from both ends.
    for (final side in [-1, 1]) {
      final y = (cy + ry * 0.3).round();
      final start = (cx + side * rx * 0.85).round();
      final reach = 8 + random.nextInt(20);
      for (var k = 0; k < reach; k++) {
        if (bayer(k, y) < k / reach) continue;
        image.put((start + side * k) % image.width, y, k.isEven ? lit : mid);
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
  const farRidge = 0xFF38202A;
  const farDeep = 0xFF1C1014;
  const farRim = 0xFF4A2626;
  const heat = 0xFF5A2218;
  const warm = 0xFF46201C;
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
      final y = height - 1 - up;
      // Faint ribs run down the far peaks; the sky's glow rims their tops.
      final rib = smoothNoise(cx / 2.5, up / 9, period: 4096, seed: seed + 4);
      var color = lit
          ? (rib > 0.62 ? farRidge : farLit)
          : (rib < 0.35 ? farDeep : farShade);
      if (up == ridge - 1) color = lit ? farRim : farLit;
      image.put(cx, y, color);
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
      // Streaks of rock and ash run straight down from the summit: noise
      // stretched along each spoke, so it reads as gullies and ribs.
      final reach = (y - apex).toDouble();
      final spoke = (cx - peakX) / reach;
      final rib = smoothNoise(
        spoke * 60,
        reach / 14,
        period: 4096,
        seed: seed + 1,
      );
      final fine = smoothNoise(
        spoke * 150,
        reach / 6,
        period: 4096,
        seed: seed + 2,
      );
      final grain = hash01(cx, y, seed + 3);
      final v = rib * 0.65 + fine * 0.35 + (grain - 0.5) * 0.18;
      // Light from the upper left falls across the flank: brightest near
      // the edge on the left, deepest on the right.
      final across = (cx - peakX) / math.max(1, (reach * 0.9));
      final light = left ? 0.62 - across * 0.25 : 0.38 - across * 0.3;
      final t = light + (v - 0.5) * 0.55 + (bayer(cx, y) - 0.5) * 0.06;
      final int color;
      if (t > 0.82) {
        color = rockRidge;
      } else if (t > 0.6) {
        color = rockLit;
      } else if (t > 0.42) {
        color = rockMid;
      } else if (t > 0.24) {
        color = rockShade;
      } else {
        color = rockDeep;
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
    // The glow reaches a little further over the rock, in a dither.
    for (final (gx, k) in [
      (px - 2, 0.6),
      (px + span + 1, 0.6),
      (px - 3, 0.25),
    ]) {
      if (rock(gx, py) && bayer(gx, py) < k && tone < 3) {
        image.put(gx, py, warm);
      }
    }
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
