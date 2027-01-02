import 'dart:math' as math;

import 'island_pixels.dart';
import 'myth_islands.dart';
import 'noise.dart';

/// Rows above the surface of [mythGround] for what stands on it.
const mythGroundRoom = 14;

/// The hill a round in a world of myth starts on, cut through like the
/// ground of a digging game: turf, earth with pockets of stone, seams of
/// ore, and hollows with a dark back wall and a light burning in them.
/// Column x starts at row [tops][x]; nothing stands between columns
/// [clearFrom] and [clearTo], where the ball starts.
PixelImage mythGround({
  required int height,
  required List<int> tops,
  required IslandStyle style,
  int clearFrom = 80,
  int clearTo = 122,
}) {
  final width = tops.length;
  final image = PixelImage(width, height);
  final p = islandPalette(style);
  final props = islandProps(style)!;
  final random = math.Random(style.index * 131 + 7);
  final seed = style.index * 17;
  final built = props.masonry == Masonry.brick
      ? Masonry.brick
      : Masonry.boulders;

  double field(int x, int y, double wide, double tall, int k) =>
      smoothNoise(x / wide, y / tall, period: 512, seed: seed + k);

  // Hollows: a few long ovals with ragged edges.
  final hollows = <(double, double, double, double)>[];
  final many = 9 * math.max(1, width ~/ 270);
  for (var i = 0; i < many; i++) {
    hollows.add((
      (i * 0.382 + 0.17) % 1 * width,
      46.0 + i % 9 * 24 + random.nextInt(10),
      20.0 + random.nextInt(22),
      8.0 + random.nextInt(6),
    ));
  }
  // Only those near a column are looked at.
  final near = [
    for (var x = 0; x < width; x++)
      [
        for (final oval in hollows)
          if ((x - oval.$1).abs() < oval.$3 * 1.3) oval,
      ],
  ];
  bool hollow(int x, int y) {
    if (x < 0 || x >= width || y - tops[x] < 26) return false;
    final down = y - tops[x];
    final ragged = field(x, y, 6, 5, 4) * 0.7 - 0.35;
    for (final (cx, cy, rx, ry) in near[x]) {
      final u = (x - cx) / rx;
      // A flat floor, a round ceiling.
      final v = (down - cy) / (down > cy ? ry * 0.6 : ry);
      if (u * u + v * v + ragged < 1) return true;
    }
    return false;
  }

  int back(int x, int y) {
    final stone = stoneShade(built, x, y, seed: seed + 5);
    return _dim(p.soil[(4.6 + stone * 0.5).round().clamp(3, 6)], 0.62);
  }

  for (var x = 0; x < width; x++) {
    final turf =
        5 + (field(x, 0, 7, 1, 3) * 4).floor() + (hash01(x, 5) < 0.1 ? 3 : 0);
    for (var y = math.max(0, tops[x]); y < height; y++) {
      final deep = y - tops[x];
      if (deep < turf) {
        final roll = hash01(x, y, seed);
        final tone = switch (deep) {
          0 => -1,
          1 => roll < 0.75 ? 0 : 1,
          _ when deep == turf - 1 => 5,
          _ when deep == turf - 2 => 4,
          2 => roll < 0.6 ? 1 : 2,
          _ => roll < 0.75 ? 2 : 3,
        };
        image.put(x, y, tone < 0 ? p.grassOutline : p.grass[tone]);
        continue;
      }
      if (hollow(x, y)) {
        image.put(x, y, back(x, y));
        continue;
      }
      if (hollow(x, y - 1) || hollow(x - 1, y) || hollow(x + 1, y)) {
        image.put(x, y, p.soil[hollow(x, y - 1) ? 0 : 2]);
        continue;
      }
      if (hollow(x, y + 1)) {
        image.put(x, y, p.soilOutline);
        continue;
      }
      // Clods of earth in flat tones, darker further down.
      final depth = math.min(1.6, deep * 0.008) + (deep < turf + 2 ? 1.5 : 0);
      final clod = field(x, y, 5, 4, 7) * 2.4 + field(x, y, 2, 2, 8) * 0.9;
      final roll = hash01(x, y, seed + 9);
      final crumb = roll < 0.03 ? -1.2 : (roll > 0.975 ? 1.4 : 0);
      var tone = 1.2 + depth + clod + crumb;
      // Pockets of stone, and nothing but stone where the islands are too.
      final pocket = field(x, y, 26, 13, 10) + field(x, y, 7, 6, 11) * 0.22;
      final edge = props.masonry == Masonry.earth ? 0.7 : 0.42;
      if (pocket > edge) {
        final stone = stoneShade(built, x, y, seed: seed + 2);
        tone = 2.1 + depth + stone + field(x, y, 9, 7, 7) * 0.6;
      } else if (pocket > edge - 0.035) {
        tone += 1.8;
      }
      image.put(x, y, p.soil[tone.round().clamp(0, 6)]);
    }
  }

  // Ore in small clumps, each with a dark rim.
  for (var i = 0; i < width ~/ 10; i++) {
    final cx = random.nextInt(width);
    final cy = tops[cx] + 18 + random.nextInt(height);
    final size = 2 + random.nextInt(3);
    bool ore(int i, int j) =>
        i * i + j * j * 1.5 + hash01(cx + i, cy + j, seed) * 7 <
        size * size + 3;
    for (var j = -size - 2; j <= size + 2; j++) {
      for (var k = -size - 2; k <= size + 2; k++) {
        final x = cx + k;
        final y = cy + j;
        if (image.at(x, y) == 0 || hollow(x, y)) continue;
        if (ore(k, j)) {
          final lit = hash01(x, y, seed + 3);
          final tone = lit < 0.2 ? 0 : (lit < 0.5 ? 1 : (lit < 0.85 ? 2 : 3));
          image.put(x, y, p.rock[tone]);
        } else if (ore(k - 1, j) ||
            ore(k + 1, j) ||
            ore(k, j - 1) ||
            ore(k, j + 1)) {
          image.put(x, y, p.soil[6]);
        }
      }
    }
  }

  void stamp(Sprite sprite, int left, int top) {
    for (var j = 0; j < sprite.height; j++) {
      for (var i = 0; i < sprite.width; i++) {
        final color = sprite.at(i, j);
        if (color != 0) image.put(left + i, top + j, color);
      }
    }
  }

  // Something stands in every hollow, in a pool of light.
  final all = [...props.small, ...props.large];
  for (var i = 0; i < hollows.length; i++) {
    final (hx, hy, _, _) = hollows[i];
    final cx = hx.round().clamp(12, width - 13);
    var floor = tops[cx] + hy.round();
    if (!hollow(cx, floor)) continue;
    while (hollow(cx, floor)) {
      floor++;
    }
    const reach = 17;
    for (var y = floor - reach; y < floor + reach; y++) {
      for (var x = cx - reach; x <= cx + reach; x++) {
        final u = x - cx;
        final v = y - floor + 6;
        final d = math.sqrt(u * u + v * v) / reach;
        final now = image.at(x, y);
        if (d >= 1 || now == 0) continue;
        // Three flat rings of light.
        final strength = d < 0.4 ? 0.34 : (d < 0.7 ? 0.2 : 0.09);
        image.put(x, y, _blend(now, _glow(style), strength));
      }
    }
    final thing = all[i % all.length];
    stamp(thing, cx - thing.width ~/ 2, floor - thing.height);
  }

  // What stands on top.
  var x = 3 + random.nextInt(8);
  while (x < width - 4) {
    final list = random.nextDouble() < 0.45 ? props.large : props.small;
    final thing = list[random.nextInt(list.length)];
    if (x + thing.width >= width) break;
    if (x + thing.width < clearFrom || x > clearTo) {
      var ground = 0;
      for (var k = 0; k < thing.width; k++) {
        ground = math.max(ground, tops[x + k]);
      }
      stamp(thing, x, ground + 1 - thing.height);
    }
    x += thing.width + 9 + random.nextInt(26);
  }
  return image;
}

int _glow(IslandStyle style) => switch (style) {
  IslandStyle.atlantis => 0xFF7CFFE8,
  IslandStyle.underworld => 0xFF56E0C8,
  IslandStyle.asgard => 0xFF8CD8FF,
  IslandStyle.jotunheim => 0xFF7CF0FF,
  IslandStyle.alfheim => 0xFFE0C8FF,
  _ => 0xFFFFC46A,
};

int _dim(int color, double by) => _blend(0xFF05060C, color, by);

int _blend(int from, int to, double by) {
  int mix(int shift) {
    final a = (from >> shift) & 255;
    final b = (to >> shift) & 255;
    return (a + (b - a) * by).round() << shift;
  }

  return 0xFF000000 | mix(16) | mix(8) | mix(0);
}
