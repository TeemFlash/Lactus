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
/// smooths the relief, for ranges far away. [peaks] places the summits:
/// across and how high up from the bottom, in pixels, and how steep each
/// side falls; without them they are picked from [seed].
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
  List<({double x, double top, double left, double right})>? peaks,
}) {
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  if (peaks == null) {
    peaks = [];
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
/// runs under them along the bottom. [scale] makes every tree bigger, for
/// a finer grid.
PixelImage woodland({
  required int width,
  required int height,
  required int seed,
  int haze = 0xFF9CCBF7,
  double scale = 1,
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
      final size = (row == 0 ? 0.75 : 1.0) * scale;
      if (random.nextDouble() < 0.58) {
        final r = (5 + random.nextDouble() * 5) * size;
        final base =
            bank - (row == 0 ? (6 * scale).round() : 0) - random.nextInt(3);
        round(cx, base, r, fade);
        x += r * (1.2 + random.nextDouble() * 0.6);
      } else {
        final tall = ((height * (0.35 + random.nextDouble() * 0.3)) * size)
            .round();
        final base =
            bank - (row == 0 ? (6 * scale).round() : 0) - random.nextInt(3);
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

/// The castle on its cliff, and where its waterfall runs, for the shimmer
/// drawn over it.
class CliffCastle {
  CliffCastle(this.image, this.fall);

  final PixelImage image;

  /// The waterfall: its left column, its width, and the rows it runs down
  /// from the top of the cliff until it is lost in spray.
  final ({int x, int width, int top, int bottom}) fall;
}

const _stone = [0xFFEDE2C6, 0xFFD8C8A4, 0xFFBCA984, 0xFF968464, 0xFF6A5C44];
const _slate = [0xFF7C94C2, 0xFF6078AA, 0xFF4A6090, 0xFF364A74, 0xFF26344F];
const _cliff = [0xFFC4C6C0, 0xFFA4A8A4, 0xFF868C8A, 0xFF686F70, 0xFF4A5054];
const _turf = [0xFFA6DA6A, 0xFF7EC052, 0xFF5AA044, 0xFF3E7E3A];
const _gold = 0xFFF0C850;
const _window = 0xFF2E3450;
const _windowLit = 0xFFFFD878;

/// A castle of the wizards on a grey cliff above the woods: a tall round
/// tower with a pointed slate roof on the left, a square keep with
/// battlements, corner turrets and a gate in the middle, a second round
/// tower and a little turret on the right, joined by walls with
/// battlements; banners hang from the keep. Moss grows on the ledges of
/// the cliff and a waterfall pours down its right side into spray. 112 by
/// 112 pixels; an original design.
CliffCastle cliffCastle({int seed = 3}) {
  const width = 112;
  const height = 112;
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  void put(int x, int y, int c) => image.put(x, y, c);
  const ground = 62;

  int stone(double light, int px, int py, int top) {
    var k = light > 0.85
        ? 0
        : (light > 0.6 ? 1 : (light > 0.32 ? 2 : (light > 0.08 ? 3 : 4)));
    // Courses of stone, the joints staggered.
    final course = (py - top) ~/ 3;
    if ((py - top) % 3 == 2 && k < 4) k += 1;
    if ((px + course * 3) % 6 == 0 && (py - top) % 3 == 1 && k < 4) k += 1;
    return _stone[k];
  }

  // A round tower centred on [cx], [r] wide to each side, from [top] down
  // to the ground: lit on the left like a drum.
  void drum(int cx, int r, int top) {
    for (var py = top; py <= ground; py++) {
      for (var px = cx - r; px <= cx + r; px++) {
        final u = (px + 0.5 - cx) / (r + 0.5);
        final light = 0.6 - u * 0.62 + (bayer(px, py) - 0.5) * 0.14;
        put(px, py, stone(light, px, py, top));
      }
    }
  }

  // A square block from [left] to [right], [top] down to the ground: its
  // front lit evenly, a lit left edge and a shaded right one.
  void block(int left, int right, int top) {
    for (var py = top; py <= ground; py++) {
      for (var px = left; px <= right; px++) {
        final light = px == left
            ? 0.9
            : (px >= right - 1 ? 0.2 : 0.62 + (bayer(px, py) - 0.5) * 0.1);
        put(px, py, stone(light, px, py, top));
      }
    }
  }

  // Battlements along [top] from [left] to [right]: merlons two wide.
  void crenels(int left, int right, int top) {
    for (var px = left; px <= right; px++) {
      final merlon = (px - left) % 4 < 2;
      if (merlon) {
        put(px, top - 2, px == left ? _stone[0] : _stone[1]);
        put(px, top - 1, _stone[2]);
      }
      put(px, top, _stone[3]);
    }
  }

  // A pointed roof: a cone from [tip] down to [base], [half] wide at the
  // base, lit on the left, in rows of slate, with a gold knob.
  void cone(int cx, int half, int tip, int base) {
    for (var py = tip; py <= base; py++) {
      final t = (py - tip) / math.max(1, base - tip);
      final w = (half * t + 0.4).round();
      for (var px = cx - w; px <= cx + w; px++) {
        final u = w == 0 ? 0.0 : (px - cx) / w;
        var k = u < -0.45 ? 0 : (u < 0.1 ? 1 : (u < 0.6 ? 2 : 3));
        if ((py - tip) % 3 == 2) k = math.min(4, k + 1);
        put(px, py, _slate[k]);
      }
    }
    for (var px = cx - half - 1; px <= cx + half + 1; px++) {
      put(px, base + 1, _slate[4]);
    }
    put(cx, tip - 1, _gold);
    put(cx, tip - 2, _gold);
  }

  // A narrow arched window, lit inside now and then.
  void window(int px, int py) {
    final lit = random.nextDouble() < 0.35;
    final c = lit ? _windowLit : _window;
    put(px, py, c);
    put(px, py + 1, c);
    put(px, py + 2, c);
    put(px + 1, py + 1, lit ? _windowLit : _window);
    put(px + 1, py + 2, c);
    put(px, py + 3, _stone[4]);
    put(px + 1, py + 3, _stone[4]);
  }

  // The cliff: grey rock falling away from the top, in tall faces lit
  // from the left, cracked, with moss on its ledges.
  int cliffLeft(int py) => (22 - (py - ground) * 0.42).round();
  int cliffRight(int py) => (100 + (py - ground) * 0.22).round();
  for (var py = ground - 2; py < height; py++) {
    for (var px = cliffLeft(py); px <= cliffRight(py); px++) {
      final face = smoothNoise(px / 5, py / 22, period: 4096, seed: seed);
      final grain = smoothNoise(px / 2, py / 3, period: 4096, seed: seed + 1);
      final u =
          (px - cliffLeft(py)) / math.max(1, cliffRight(py) - cliffLeft(py));
      var light = 0.75 - u * 0.5 + (face - 0.5) * 0.7 + (grain - 0.5) * 0.25;
      if (px - cliffLeft(py) < 2) light -= 0.35;
      light += (bayer(px, py) - 0.5) * 0.12;
      final k = light > 0.8
          ? 0
          : (light > 0.55 ? 1 : (light > 0.32 ? 2 : (light > 0.1 ? 3 : 4)));
      var c = _cliff[k];
      // Ledges where moss grows.
      final ledge = smoothNoise(px / 9, py / 1.6, period: 4096, seed: seed + 2);
      if (ledge > 0.78 && grain > 0.4) c = _turf[ledge > 0.86 ? 2 : 3];
      if (hash01(px, py, seed + 3) < 0.03) c = _cliff[4];
      put(px, py, c);
    }
  }
  // Grass along the top of the cliff.
  for (var px = cliffLeft(ground) - 1; px <= cliffRight(ground) + 1; px++) {
    final tuft = (hash01(px, 1, seed) * 3).floor();
    for (var py = ground - 2 - tuft; py <= ground + 1; py++) {
      put(
        px,
        py,
        py <= ground - 1 - tuft ? _turf[0] : _turf[1 + (py + px) % 2],
      );
    }
  }

  // The walls, the keep and the towers, back to front.
  block(30, 47, 42);
  crenels(30, 47, 42);
  block(64, 80, 44);
  crenels(64, 80, 44);
  block(88, 98, 48);
  crenels(88, 98, 48);
  // The keep: battlements, two turrets on its corners and a gate.
  block(44, 66, 20);
  crenels(44, 66, 20);
  for (final cx in const [45, 65]) {
    drum(cx, 3, 14);
    cone(cx, 4, 6, 13);
  }
  for (var py = 50; py <= ground; py++) {
    final arch = py - 50;
    final w = arch >= 4 ? 4 : (math.sqrt(16 - (4 - arch) * (4 - arch))).round();
    for (var px = 55 - w; px <= 55 + w; px++) {
      put(px, py, (px + py).isEven ? 0xFF2A2420 : 0xFF4A4038);
    }
  }
  for (final (px, py) in const [
    (49, 26),
    (55, 26),
    (61, 26),
    (49, 36),
    (61, 36),
  ]) {
    window(px, py);
  }
  // A flag on the keep, in the stadium's teal.
  for (var py = 5; py < 18; py++) {
    put(55, py, 0xFF8A7A6A);
  }
  for (var i = 0; i < 7; i++) {
    put(56 + i, 6 + i ~/ 3, 0xFF22907E);
    put(56 + i, 7 + i ~/ 3, i < 5 ? 0xFF22907E : 0xFF1A6A5E);
    put(56 + i, 8 + i ~/ 3, 0xFFF0C850);
  }
  // Banners hanging down the keep.
  for (final (px, cloth) in const [(47, 0xFF6E48BE), (62, 0xFF22907E)]) {
    for (var py = 23; py < 34; py++) {
      put(px, py, cloth);
      put(px + 1, py, py < 32 ? cloth : 0);
      if (py == 27) put(px, py, _gold);
    }
  }
  // The tall round tower on the left and its roof.
  drum(24, 7, 12);
  cone(24, 9, 0, 12);
  for (final (px, py) in const [(22, 18), (25, 30), (22, 42)]) {
    window(px, py);
  }
  // The second round tower and the little turret on the right.
  drum(84, 6, 26);
  cone(84, 8, 12, 25);
  window(83, 32);
  window(83, 44);
  drum(100, 3, 38);
  cone(100, 4, 29, 37);

  // The waterfall: from a spring under the right tower down the side of
  // the cliff, breaking into spray at the bottom.
  const fallX = 92;
  const fallTop = ground + 1;
  const fallBottom = height - 6;
  for (var py = fallTop; py < height; py++) {
    for (var i = 0; i < 4; i++) {
      final spray = py > fallBottom;
      if (spray && hash01(i, py, seed + 4) < 0.45) continue;
      final c = i == 0 || (py + i) % 5 == 0 ? 0xFFFFFFFF : 0xFFBEE0F4;
      put(
        fallX + i + (spray ? (hash01(i, py, seed) * 3).floor() - 1 : 0),
        py,
        c,
      );
    }
  }
  return CliffCastle(image, (
    x: fallX,
    width: 4,
    top: fallTop,
    bottom: fallBottom,
  ));
}
