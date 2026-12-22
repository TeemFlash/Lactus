import 'dart:math' as math;

import 'island_pixels.dart' show PixelImage;
import 'noise.dart';
import 'sky_pixels.dart' show bayer;

/// Pixel art of the country round the Wizard Stadium on a summer day:
/// heaped white clouds, green mountains with forest climbing their slopes,
/// a wood of round trees and pines, and the citadel of the wizards on a
/// rock that floats in the sky. Pure Dart, in art pixels.

int _mix(int a, int b, double t) {
  final k = t.clamp(0.0, 1.0);
  int channel(int shift) {
    final x = (a >> shift) & 255;
    final y = (b >> shift) & 255;
    return (x + (y - x) * k).round() & 255;
  }

  return 0xFF000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
}

/// Fades every painted pixel of [image] towards [color] by [amount].
void hazed(PixelImage image, int color, double amount) {
  for (var i = 0; i < image.pixels.length; i++) {
    final c = image.pixels[i];
    if (c >>> 24 == 0) continue;
    image.pixels[i] = _mix(c, color, amount);
  }
}

// The light comes from the upper left, a little in front.
const _lx = -0.45;
const _ly = -0.7;
const _lz = 0.55;

/// A heaped summer cloud [width] by [height] pixels on a flat base.
///
/// Round puffs are piled up, highest in the middle, with a row of smaller
/// ones along the bottom in front. Each puff is lit like a ball by the sun
/// in the upper left: white on top, then pale blue, and blue-grey in its
/// own shade and along the flat underside. A puff in front shows its lit
/// top against the shaded bottom of the one behind, so the heap reads as
/// round bumps. [tint] fades the whole cloud into the sky behind it.
PixelImage cumulus({
  required int width,
  required int height,
  required int seed,
  int tint = 0xFF9CCBF7,
  double fade = 0,
}) {
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  final base = height - 1.0;
  final puffs = <({double x, double y, double r})>[];
  final back = math.max(3, (width / 12).round());
  for (var i = 0; i < back; i++) {
    final u = (i + 0.5) / back;
    final hump = math.sin(u * math.pi);
    final r = height * (0.2 + 0.32 * hump) * (0.85 + random.nextDouble() * 0.3);
    puffs.add((
      x: width * (0.08 + 0.84 * u) + (random.nextDouble() - 0.5) * 4,
      y: base - r * 0.6 - height * 0.3 * hump,
      r: r,
    ));
  }
  final front = math.max(2, (width / 16).round());
  for (var i = 0; i < front; i++) {
    final u = (i + 0.5) / front;
    final r = height * (0.2 + 0.1 * random.nextDouble());
    puffs.add((
      x: width * (0.12 + 0.76 * u) + (random.nextDouble() - 0.5) * 6,
      y: base - r * 0.5,
      r: r,
    ));
  }
  // Higher puffs are further back: paint them first.
  puffs.sort((a, b) => a.y.compareTo(b.y));
  final top = puffs.fold(height.toDouble(), (t, p) => math.min(t, p.y - p.r));
  const white = 0xFFFFFFFF;
  const pale = 0xFFEAF2FC;
  const mid = 0xFFCCDCF2;
  const shade = 0xFFA9C0E4;
  const deep = 0xFF90AADA;
  for (final p in puffs) {
    for (var y = (p.y - p.r).floor(); y <= math.min(base, p.y + p.r); y++) {
      for (var x = (p.x - p.r).floor(); x <= (p.x + p.r).ceil(); x++) {
        final dx = (x + 0.5 - p.x) / p.r;
        final dy = (y + 0.5 - p.y) / p.r;
        final d2 = dx * dx + dy * dy;
        if (d2 > 1) continue;
        final dz = math.sqrt(1 - d2);
        var light = dx * _lx + dy * _ly + dz * _lz;
        // Low in the heap is in the shade of the puffs above.
        light -= (y - top) / math.max(1, base - top) * 0.32;
        final tone = light + (bayer(x, y) - 0.5) * 0.14;
        final c = tone > 0.5
            ? white
            : (tone > 0.3 ? pale : (tone > 0.1 ? mid : shade));
        image.put(x, y, c);
      }
    }
  }
  // The flat underside: a blue-grey seam along the bottom of each column.
  for (var x = 0; x < width; x++) {
    var bottom = -1;
    for (var y = height - 1; y >= 0; y--) {
      if (image.at(x, y) != 0) {
        bottom = y;
        break;
      }
    }
    if (bottom < 0) continue;
    image.put(x, bottom, deep);
    if (image.at(x, bottom - 1) != 0 && bayer(x, bottom) < 0.5) {
      image.put(x, bottom - 1, shade);
    }
  }
  if (fade > 0) hazed(image, tint, fade);
  return image;
}

/// Colours of a range of green mountains, each list lightest first.
class HighlandColors {
  const HighlandColors({
    required this.grass,
    required this.rock,
    required this.forest,
    required this.haze,
  });

  /// Four tones of the grassy slopes.
  final List<int> grass;

  /// Four tones of bare rock on the summits and crags.
  final List<int> rock;

  /// Three tones of the pine forest on the lower slopes.
  final List<int> forest;

  /// The air at the foot of the range, which it fades into.
  final int haze;
}

/// Green mountains [height] pixels tall on the bottom edge.
///
/// Peaks with rounded summits overlap. As on the alpine ranges, every
/// pixel gets a height from how far it is from the sky, with spurs and
/// gullies over it, and the slope of that relief lit from the upper left
/// picks the tone. The summits are bare rock, which runs down the faces in
/// streaks [streaks] rows long; grass covers the slopes below; and a pine
/// forest climbs from the foot, its edge ragged with the tips of single
/// trees. The foot fades into [HighlandColors.haze]. A [detail] under 1
/// smooths the relief, for ranges far away.
PixelImage highlandRange({
  required int width,
  required int height,
  required int seed,
  required HighlandColors colors,
  double low = 0.4,
  double high = 0.95,
  double rocky = 0.3,
  double forest = 0.5,
  double haze = 0.3,
  double streaks = 8,
  double detail = 1,
}) {
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  final peaks = <({double x, double top, double left, double right})>[];
  var x = -random.nextDouble() * 24;
  while (x < width + 40) {
    peaks.add((
      x: x,
      top: (low + random.nextDouble() * (high - low)) * height,
      left: 0.5 + random.nextDouble() * 0.45,
      right: 0.55 + random.nextDouble() * 0.5,
    ));
    x += 26 + random.nextDouble() * 38;
  }
  final jag = List<double>.filled(width, 0);
  var walk = 0.0;
  for (var i = 0; i < width; i++) {
    walk = (walk + (random.nextDouble() - 0.5) * 1.6).clamp(-1.5, 1.5);
    jag[i] = walk;
  }
  final skyline = List<int>.filled(width, height);
  final summit = List<double>.filled(width, 0);
  for (var cx = 0; cx < width; cx++) {
    var best = -1e9;
    var top = 0.0;
    for (final peak in peaks) {
      final dx = (cx - peak.x).abs();
      final slope = cx < peak.x ? peak.left : peak.right;
      // A tent with its tip rounded off.
      final y = peak.top - slope * (math.sqrt(dx * dx + 9) - 3);
      if (y > best) {
        best = y;
        top = peak.top;
      }
    }
    skyline[cx] = height - (best + jag[cx]).round().clamp(0, height);
    summit[cx] = top;
  }
  final far = _fromSky(width, height, skyline);
  final relief = List<double>.filled(width * height, 0);
  for (var py = 0; py < height; py++) {
    for (var px = 0; px < width; px++) {
      final i = py * width + px;
      if (py < skyline[px]) continue;
      final d = far[i];
      final n = smoothNoise(px / 7, py / 8, period: 4096, seed: seed + 3);
      final spur = 1 - (2 * n - 1).abs();
      final grit = smoothNoise(px / 2.4, py / 2.4, period: 4096, seed: seed);
      relief[i] = d + (spur * 4 * math.min(1, d / 6) + grit * 0.3) * detail;
    }
  }
  double at(int px, int py) =>
      relief[py.clamp(0, height - 1) * width + px.clamp(0, width - 1)];
  final lights = List<double>.filled(width * height, 0);
  for (var py = 0; py < height; py++) {
    for (var px = 0; px < width; px++) {
      final i = py * width + px;
      if (py < skyline[px]) continue;
      final gx = (at(px + 1, py) - at(px - 1, py)) * 0.7;
      final gy = (at(px, py + 1) - at(px, py - 1)) * 0.7;
      final length = math.sqrt(gx * gx + gy * gy + 1);
      final light = (-gx * -0.64 - gy * -0.46 + 0.62) / length;
      lights[i] = light;
      final tone = light + (bayer(px, py) - 0.5) * 0.06;
      final up = height - 1 - py;
      final fromTop = summit[px] - up;
      final streak = smoothNoise(
        px / 3.5,
        py / 9,
        period: 4096,
        seed: seed + 7,
      );
      final cap = smoothNoise(px / 18, 0, period: 4096, seed: seed);
      final bare =
          fromTop <
              summit[px] * rocky * (0.6 + 0.8 * cap) +
                  (streak - 0.5) * streaks ||
          smoothNoise(px / 5, py / 4, period: 4096, seed: seed + 9) >
              0.8 + (1 - detail);
      int pick(List<int> tones) => tone > 0.8
          ? tones[0]
          : (tone > 0.6 ? tones[1] : (tone > 0.44 ? tones[2] : tones[3]));
      image.put(px, py, bare ? pick(colors.rock) : pick(colors.grass));
    }
  }
  // The forest: rows of little pines climbing from the foot, each a tip
  // over tiers lit on its left, on the dark floor of the wood. The rows
  // overlap like a real wood, and its edge is ragged with the tips of
  // single trees.
  double treeLine(int px) =>
      summit[px] *
      forest *
      (0.7 + 0.6 * smoothNoise(px / 16, 0, period: 4096, seed: seed + 5));
  for (var py = 0; py < height; py++) {
    for (var px = 0; px < width; px++) {
      if (py < skyline[px] + 3) continue;
      if (height - 1 - py >= treeLine(px) - 3) continue;
      final shaded = lights[py * width + px] < 0.5;
      image.put(
        px,
        py,
        shaded ? _mix(colors.forest[2], 0xFF000000, 0.22) : colors.forest[2],
      );
    }
  }
  for (var row = 0; row * 3 < height; row++) {
    for (var cell = -1; cell * 4 < width + 4; cell++) {
      if (hash01(cell, row, seed + 24) < 0.1) continue;
      final cx =
          cell * 4 +
          (row.isOdd ? 2 : 0) +
          (hash01(cell, row, seed + 21) * 3).floor() -
          1;
      if (cx < 0 || cx >= width) continue;
      final ty = row * 3 + (hash01(cell, row, seed + 22) * 2).floor();
      if (ty < skyline[cx] + 2 || ty >= height) continue;
      if (height - 1 - ty >= treeLine(cx)) continue;
      final light = lights[math.min(height - 1, ty + 3) * width + cx];
      final shaded = light < 0.5;
      final pale = hash01(cell, row, seed + 25) < 0.3;
      var lit = shaded ? colors.forest[1] : colors.forest[0];
      if (pale && !shaded) lit = _mix(lit, 0xFFFFFFFF, 0.12);
      final body = shaded ? colors.forest[2] : colors.forest[1];
      final dark = shaded
          ? _mix(colors.forest[2], 0xFF000000, 0.22)
          : colors.forest[2];
      final tall = 5 + (hash01(cell, row, seed + 23) * 3).floor();
      image.put(cx, ty, lit);
      for (var k = 1; k < tall; k++) {
        final half = k < 3 ? 1 : 2;
        for (var dx = -half; dx <= half; dx++) {
          final px = cx + dx;
          if (px < 0 || px >= width || ty + k < skyline[px]) continue;
          image.put(px, ty + k, dx < 0 ? lit : (dx == 0 ? body : dark));
        }
      }
    }
  }
  // A lit rim along the skyline where the sun catches the ridge.
  for (var px = 1; px < width - 1; px++) {
    final py = skyline[px];
    if (py >= height) continue;
    if (skyline[px - 1] > py || bayer(px, py) < 0.5) {
      final c = image.at(px, py);
      image.put(px, py, _mix(c, 0xFFFFFFFF, 0.25));
    }
  }
  // The foot fades into the haze in four steps, each dithered into the
  // next, so it melts away without a seam.
  for (var py = 0; py < height; py++) {
    final below = (height - 1 - py) / math.max(1, height);
    if (below >= haze) continue;
    final fog = (1 - below / haze) * 4;
    for (var px = 0; px < width; px++) {
      if (py < skyline[px]) continue;
      final step = (fog + bayer(px, py) - 0.5).round().clamp(0, 4);
      if (step == 0) continue;
      image.put(px, py, _mix(image.at(px, py), colors.haze, step / 4));
    }
  }
  return image;
}

/// How far each pixel under [skyline] is from the sky, by a chamfer pass
/// each way. The sides and the bottom go on beyond the picture.
List<double> _fromSky(int width, int height, List<int> skyline) {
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
  return far;
}

const _leaves = [
  0xFFA6D866,
  0xFF80BE52,
  0xFF5EA446,
  0xFF428640,
  0xFF2E6838,
  0xFF1F4C2E,
];
const _needles = [0xFF3F8048, 0xFF2B6440, 0xFF1C4A30];
const _bark = 0xFF5A3A22;
const _barkDark = 0xFF3A2414;

/// A wood along the bottom edge, [height] pixels tall: round leafy trees
/// and dark pines in two rows on a green bank. The crowns are heaps of
/// round clumps of leaves, lit like the clouds from the upper left, with
/// the leaves breaking up their light; the pines are stacks of drooping
/// tiers. The back row is smaller and paler in the haze, and a meadow
/// runs under them along the bottom.
PixelImage woodland({
  required int width,
  required int height,
  required int seed,
  int haze = 0xFF9CCBF7,
}) {
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  final bank = height - 3;

  void round(int cx, int base, double r, double fade) {
    final trunkTop = base - (r * 1.2).round();
    for (var y = trunkTop; y <= base; y++) {
      image.put(cx - 1, y, _mix(_bark, haze, fade));
      image.put(cx, y, _mix(_bark, haze, fade));
      image.put(cx + 1, y, _mix(_barkDark, haze, fade));
    }
    final cy = trunkTop - r * 0.7;
    final clumps = <({double x, double y, double r})>[
      (x: cx - r * 0.55, y: cy + r * 0.25, r: r * 0.72),
      (x: cx + r * 0.6, y: cy + r * 0.3, r: r * 0.68),
      (
        x: cx + (random.nextDouble() - 0.5) * r * 0.4,
        y: cy - r * 0.45,
        r: r * 0.7,
      ),
      (x: cx.toDouble(), y: cy, r: r),
    ];
    for (final p in clumps) {
      for (var y = (p.y - p.r).floor(); y <= (p.y + p.r).ceil(); y++) {
        for (var x = (p.x - p.r).floor(); x <= (p.x + p.r).ceil(); x++) {
          final dx = (x + 0.5 - p.x) / p.r;
          final dy = (y + 0.5 - p.y) / p.r;
          final d2 = dx * dx + dy * dy;
          if (d2 > 1) continue;
          final dz = math.sqrt(1 - d2);
          var light = dx * _lx + dy * _ly + dz * _lz;
          // Clumps of leaves: bright bumps and dark holes.
          light +=
              (smoothNoise(x / 2.2, y / 2.2, period: 4096, seed: seed) - 0.5) *
              0.5;
          final tone = light + (bayer(x, y) - 0.5) * 0.1;
          final k = tone > 0.72
              ? 0
              : (tone > 0.52
                    ? 1
                    : (tone > 0.32
                          ? 2
                          : (tone > 0.12 ? 3 : (tone > -0.1 ? 4 : 5))));
          image.put(x, y, _mix(_leaves[k], haze, fade));
        }
      }
    }
  }

  void pine(int cx, int base, int tall, double fade) {
    final half = math.max(3, (tall * 0.3).round());
    final tip = base - tall;
    final tiers = math.max(3, tall ~/ 6);
    final tierRows = tall / tiers;
    for (var y = tip; y <= base - 2; y++) {
      final t = (y - tip) / math.max(1, tall);
      final f = ((y - tip) / tierRows) % 1;
      final w = (half * (0.2 + 0.8 * t) * (0.45 + 0.55 * f)).round();
      for (var dx = -w; dx <= w; dx++) {
        final side = dx / math.max(1, w);
        var c = side < -0.3
            ? _needles[0]
            : (side < 0.35 ? _needles[1] : _needles[2]);
        // The lit edge of each tier on the left.
        if (f > 0.8 && side < 0 && bayer(cx + dx, y) < 0.6) c = _leaves[2];
        image.put(cx + dx, y, _mix(c, haze, fade));
      }
    }
    image.put(cx, tip - 1, _mix(_needles[0], haze, fade));
    for (var y = base - 2; y <= base; y++) {
      image.put(cx, y, _mix(_barkDark, haze, fade));
    }
  }

  for (final row in [0, 1]) {
    final fade = row == 0 ? 0.28 : 0.0;
    var x = -6.0 + row * 5;
    while (x < width + 8) {
      final cx = x.round();
      final scale = row == 0 ? 0.75 : 1.0;
      if (random.nextDouble() < 0.58) {
        final r = (5 + random.nextDouble() * 5) * scale;
        final base = bank - (row == 0 ? 6 : 0) - random.nextInt(3);
        round(cx, base, r, fade);
        x += r * (1.2 + random.nextDouble() * 0.6);
      } else {
        final tall = ((height * (0.35 + random.nextDouble() * 0.3)) * scale)
            .round();
        final base = bank - (row == 0 ? 6 : 0) - random.nextInt(3);
        pine(cx, base, tall, fade);
        x += tall * 0.3 * (1.1 + random.nextDouble() * 0.5);
      }
    }
  }
  // The meadow under the trees.
  for (var px = 0; px < width; px++) {
    final top = bank + (math.sin(px * 0.11 + seed) * 1.2).round();
    for (var y = top; y < height; y++) {
      var c = y == top ? _leaves[2] : _leaves[3];
      if (y > top && hash01(px, y, seed + 1) < 0.08) c = _leaves[2];
      image.put(px, y, c);
    }
  }
  return image;
}

/// The citadel of the wizards on its floating rock, and where its
/// waterfall runs, for the shimmer drawn over it.
class FloatingCitadel {
  FloatingCitadel(this.image, this.fall);

  final PixelImage image;

  /// The waterfall: its left column, its width, and the rows it runs down
  /// from the lip of the rock until it is lost in spray.
  final ({int x, int width, int top, int bottom}) fall;
}

const _stone = [0xFFF6F0E4, 0xFFE0D6C4, 0xFFC2B4A0, 0xFF9C8E7C, 0xFF6E6254];
const _copper = [0xFF7ED6C0, 0xFF4FB4A0, 0xFF358C80, 0xFF22625C, 0xFF16423E];
const _rock = [0xFFC2A684, 0xFFA08466, 0xFF7E6650, 0xFF5E4C3E, 0xFF42362E];
const _turf = [0xFFA6DA6A, 0xFF7EC052, 0xFF5AA044, 0xFF3E7E3A];
const _gold = 0xFFF0C850;
const _goldDark = 0xFFB07A22;
const _glass = 0xFF34406A;
const _glassLight = 0xFF8FB4E8;

/// The citadel of the wizards: an observatory with a copper dome on a
/// round keep, towers with pointed copper roofs and walls with battlements,
/// built on a rock that floats in the sky. Grass covers the top of the
/// rock, roots hang from under it and a waterfall pours over its edge and
/// is lost in spray on the way down.
FloatingCitadel floatingCitadel({int seed = 3}) {
  const width = 76;
  const height = 100;
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  void put(int x, int y, int c) => image.put(x, y, c);
  const lip = 54;

  // A round tower from column [left], [w] wide, its body from [top] down
  // to the grass: lit on the left like a drum, with courses of stone and
  // narrow windows.
  void drum(int left, int w, int top) {
    for (var y = top; y < lip + 1; y++) {
      for (var i = 0; i < w; i++) {
        final u = (i + 0.5) / w * 2 - 1;
        final light = 0.55 - u * 0.6 + (bayer(left + i, y) - 0.5) * 0.16;
        var k = light > 0.85
            ? 0
            : (light > 0.6 ? 1 : (light > 0.3 ? 2 : (light > 0.05 ? 3 : 4)));
        // Courses of stone, the joints staggered.
        final course = (y - top) ~/ 3;
        if ((y - top) % 3 == 2 && k < 4) k += 1;
        if ((i + course * 2) % 5 == 0 && (y - top) % 3 == 1 && k < 4) k += 1;
        put(left + i, y, _stone[k.clamp(0, 4)]);
      }
    }
  }

  // A pointed roof over a drum: a cone from [tip] down to [eave], lit on
  // the left, in rows of copper tiles, with a gold knob on top.
  void cone(int cx, int half, int tip, int eave) {
    for (var y = tip; y <= eave; y++) {
      final k = (y - tip) / math.max(1, eave - tip);
      final h = (k * half).round();
      for (var dx = -h; dx <= h; dx++) {
        final u = dx / math.max(1, h);
        final light = 0.55 - u * 0.65 + (bayer(cx + dx, y) - 0.5) * 0.2;
        var t = light > 0.8 ? 0 : (light > 0.5 ? 1 : (light > 0.2 ? 2 : 3));
        if ((y - tip) % 3 == 2 && t < 4) t += 1;
        if (dx.abs() == h) t = 4;
        put(cx + dx, y, _copper[t]);
      }
    }
    put(cx, tip - 1, _gold);
    put(cx, tip - 2, _goldDark);
  }

  void window(int x, int y, int tall) {
    for (var k = 0; k < tall; k++) {
      put(x, y + k, _glass);
    }
    put(x, y, _glassLight);
  }

  // Walls with battlements, from [left] to [right] at [top].
  void wall(int left, int right, int top) {
    for (var y = top; y < lip + 1; y++) {
      for (var x = left; x <= right; x++) {
        var k = x - left < 2 ? 1 : 2;
        if ((y - top) % 3 == 2) k = 3;
        if ((x + ((y - top) ~/ 3) * 2) % 4 == 0 && (y - top) % 3 == 1) k = 3;
        put(x, y, _stone[k]);
      }
    }
    for (var x = left; x <= right; x++) {
      if ((x - left) % 3 == 0) {
        put(x, top - 1, _stone[1]);
        put(x, top - 2, _stone[1]);
        put(x + 1, top - 1, _stone[2]);
        put(x + 1, top - 2, _stone[2]);
      }
    }
  }

  // Behind: the walls.
  wall(20, 33, 40);
  wall(44, 58, 43);
  // The left tower with a tall roof and a pennant.
  drum(13, 10, 28);
  cone(17, 7, 12, 28);
  for (var y = 5; y < 11; y++) {
    put(17, y, 0xFF8A7A6A);
  }
  for (var k = 0; k < 5; k++) {
    put(18 + k, 5 + k ~/ 3, 0xFF2E9C8C);
    put(18 + k, 6 + k ~/ 3, k < 4 ? 0xFF2E9C8C : 0xFF1F6E66);
  }
  window(16, 33, 3);
  window(18, 42, 3);
  // The keep with its gallery and the copper dome of the observatory.
  drum(30, 16, 26);
  for (var x = 28; x < 48; x++) {
    put(x, 25, x < 34 ? _stone[0] : _stone[2]);
    put(x, 26, _stone[3]);
    if ((x - 28) % 2 == 0) {
      put(x, 24, x < 34 ? _stone[1] : _stone[3]);
    }
  }
  const domeX = 37.5;
  const domeY = 24.0;
  const domeR = 8.5;
  for (var y = (domeY - domeR).floor(); y <= domeY; y++) {
    for (var x = (domeX - domeR).floor(); x <= (domeX + domeR).ceil(); x++) {
      final dx = (x + 0.5 - domeX) / domeR;
      final dy = (y + 0.5 - domeY) / domeR;
      final d2 = dx * dx + dy * dy;
      if (d2 > 1) continue;
      final dz = math.sqrt(1 - d2);
      final light = dx * _lx + dy * _ly + dz * _lz + (bayer(x, y) - 0.5) * 0.15;
      var t = light > 0.75 ? 0 : (light > 0.45 ? 1 : (light > 0.15 ? 2 : 3));
      if (d2 > 0.86) t = 4;
      // The ribs of the dome.
      if ((x - 37).abs() % 3 == 0 && t < 4 && dz > 0.35) t += 1;
      put(x, y, _copper[t]);
    }
  }
  // The slit of the telescope, and the telescope peeping out.
  for (var y = 17; y < 23; y++) {
    put(39, y, _glass);
  }
  put(40, 16, 0xFF8A7A6A);
  put(41, 15, 0xFF8A7A6A);
  put(42, 14, _gold);
  // A gold spire with a star.
  for (var y = 10; y < 16; y++) {
    put(37, y, y < 13 ? _gold : _goldDark);
  }
  put(37, 8, 0xFFFFF4C0);
  put(36, 9, _gold);
  put(38, 9, _gold);
  put(37, 7, _gold);
  put(37, 9, 0xFFFFF4C0);
  window(33, 31, 4);
  window(41, 31, 4);
  window(37, 40, 4);
  // A teal banner with a gold star under the gallery.
  for (var y = 27; y < 36; y++) {
    for (var x = 35; x < 40; x++) {
      if (y == 35 && x != 37) continue;
      if (y == 34 && (x == 35 || x == 39)) continue;
      put(x, y, x == 35 ? 0xFF3AB4A2 : (x == 39 ? 0xFF1F6E66 : 0xFF2E9C8C));
    }
  }
  put(37, 29, _gold);
  put(36, 30, _gold);
  put(37, 30, 0xFFFFF4C0);
  put(38, 30, _gold);
  put(37, 31, _gold);
  // The gate of the keep.
  for (var y = 47; y < lip + 1; y++) {
    for (var x = 35; x < 40; x++) {
      if (y == 47 && (x == 35 || x == 39)) continue;
      put(x, y, y == 47 || x == 35 ? 0xFF4A3424 : 0xFF2A1C14);
    }
  }
  // The right tower, shorter, and a little turret at the end.
  drum(52, 8, 32);
  cone(55, 5, 20, 32);
  window(55, 37, 3);
  drum(61, 6, 42);
  cone(63, 4, 34, 42);

  // The rock: grass on top, overhanging in tufts, and the rock under it
  // narrowing to a point, in strata lit from the left.
  final depth = List<int>.filled(width, 0);
  for (var x = 4; x < 72; x++) {
    final u = (x - 37.5) / 34;
    final shape = math.pow(1 - u.abs(), 1.3).toDouble();
    depth[x] =
        (shape * 36 * (0.8 + 0.4 * hash01(x ~/ 3, seed, 4)) +
                hash01(x, seed, 5) * 2)
            .round();
  }
  for (var x = 4; x < 72; x++) {
    for (var y = lip + 1; y < lip + 1 + depth[x]; y++) {
      final u = (x - 37.5) / 34;
      final light = 0.5 - u * 0.55 - (y - lip) / 60 + (bayer(x, y) - 0.5) * 0.2;
      var k = light > 0.6 ? 0 : (light > 0.35 ? 1 : (light > 0.1 ? 2 : 3));
      // Strata: darker bands across the rock.
      final band = smoothNoise(
        x / 14,
        (y - lip) / 2.2,
        period: 4096,
        seed: seed,
      );
      if (band > 0.72 && k < 4) k += 1;
      if (y == lip + depth[x] - 1) k = 4;
      put(x, y, _rock[k]);
    }
  }
  for (var x = 3; x < 73; x++) {
    final u = (x - 37.5) / 35;
    if (u.abs() > 1) continue;
    put(x, lip, _turf[x < 30 ? 0 : 1]);
    put(x, lip + 1, _turf[2]);
    put(x, lip + 2, _turf[3]);
    if (hash01(x, seed, 7) < 0.35) put(x, lip + 3, _turf[3]);
    if (hash01(x, seed, 8) < 0.2) put(x, lip - 1, _turf[1]);
  }
  // Bushes along the top.
  for (final bx in [7, 11, 26, 49, 69]) {
    for (var dy = -2; dy <= 0; dy++) {
      for (var dx = -2; dx <= 2; dx++) {
        if (dx * dx + dy * dy * 2 > 5) continue;
        put(
          bx + dx,
          lip - 1 + dy,
          _turf[dx < 0 && dy < 0 ? 0 : (dx > 0 ? 2 : 1)],
        );
      }
    }
  }
  // Roots hanging from under the rock.
  for (var i = 0; i < 9; i++) {
    final x = 10 + random.nextInt(56);
    final start = lip + depth[x];
    final long = 3 + random.nextInt(8);
    var rx = x;
    for (var k = 0; k < long; k++) {
      if (k % 3 == 2) rx += random.nextBool() ? 1 : -1;
      put(rx, start + k, k == long - 1 ? 0xFF6A4A2E : 0xFF4A3424);
    }
  }
  // The waterfall: from a spring at the lip, down past the rock, breaking
  // into spray.
  const fallX = 60;
  const fallWidth = 4;
  const fallTop = lip + 1;
  const fallBottom = height - 1;
  for (var y = fallTop; y <= fallBottom; y++) {
    final spray = (y - (lip + 22)) / (fallBottom - lip - 22);
    for (var i = 0; i < fallWidth; i++) {
      final x = fallX + i;
      if (spray > 0 && bayer(x, y) < spray * 1.1) continue;
      final streak = hash01(x, y ~/ 3, seed + 9);
      final c = i == 0
          ? 0xFFFFFFFF
          : (streak < 0.3
                ? 0xFFFFFFFF
                : (i == fallWidth - 1 ? 0xFF9CCAEE : 0xFFCDE6FA));
      put(x, y, c);
    }
  }
  // The spring where the water leaves the rock.
  put(fallX - 1, lip, 0xFFCDE6FA);
  put(fallX + fallWidth, lip + 1, 0xFF9CCAEE);
  return FloatingCitadel(image, (
    x: fallX,
    width: fallWidth,
    top: fallTop,
    bottom: lip + 30,
  ));
}
