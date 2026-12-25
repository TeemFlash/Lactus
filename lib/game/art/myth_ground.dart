import 'dart:math' as math;

import 'island_pixels.dart';
import 'myth_islands.dart';
import 'noise.dart';
import 'sky_pixels.dart' show bayer;

/// Rows above the surface of [mythGround] for what stands on it.
const mythGroundRoom = 14;

/// The hill a round in a world of myth starts on: the same turf, stone and
/// carvings as its islands, cut through, with old things buried in it.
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
  const stoneWide = 18;
  const stoneTall = 11;
  for (var x = 0; x < width; x++) {
    final turf =
        6 +
        (smoothNoise(x / 7, 0, period: 512, seed: 3) * 5).floor() +
        (hash01(x, 5) < 0.12 ? 3 : 0);
    for (var y = math.max(0, tops[x]); y < height; y++) {
      final deep = y - tops[x];
      final mottle =
          smoothNoise(x / 9, y / 5, period: 512, seed: 11) * 2.2 +
          smoothNoise(x / 3, y / 2, period: 512, seed: 12) * 1.2;
      if (deep < turf) {
        final tone = switch (deep) {
          0 => -1.0,
          1 => 0.6,
          _ => 1.2 + deep / turf * 2.6 + mottle * 0.4 - 0.6,
        };
        image.put(
          x,
          y,
          tone < 0
              ? p.grassOutline
              : p.grass[(tone + bayer(x, y) - 0.5).round().clamp(0, 5)],
        );
        continue;
      }
      var tone = 1.4 + deep * 0.022 + mottle;
      if (deep < turf + 3) tone += 1.6;
      if (props.blocks) {
        final row = y ~/ stoneTall;
        final inRow = y % stoneTall;
        final across = x + (row.isOdd ? stoneWide ~/ 2 : 0);
        final inStone = across % stoneWide;
        tone += hash01(across ~/ stoneWide, row, 21) * 1.4 - 0.7;
        if (inRow == 0 || inStone == 0) {
          tone += 2.4;
        } else if (inRow == 1 || inStone == 1) {
          tone -= 1.1;
        }
      } else {
        // Layers of earth, bent like the hill.
        final layer = (deep + math.sin(x * 0.05) * 5) % 26;
        if (layer < 2) tone += 1.8;
        if (layer >= 2 && layer < 4) tone -= 0.9;
      }
      image.put(
        x,
        y,
        p.soil[(tone + (bayer(x, y) - 0.5) * 0.8).round().clamp(0, 6)],
      );
    }
  }

  void stamp(Sprite sprite, int left, int top, {double fade = 0}) {
    for (var j = 0; j < sprite.height; j++) {
      for (var i = 0; i < sprite.width; i++) {
        final color = sprite.at(i, j);
        if (color == 0) continue;
        if (fade > 0 && bayer(left + i, top + j) < fade) continue;
        image.put(left + i, top + j, color);
      }
    }
  }

  // A frieze of carvings, or things lost in the earth.
  if (props.glyphs.isNotEmpty) {
    for (var band = 0; band < 5; band++) {
      final down = 26 + band * 33;
      var x = random.nextInt(18);
      while (x < width - 8) {
        final glyph = props.glyphs[random.nextInt(props.glyphs.length)];
        if (random.nextDouble() < 0.8) {
          stamp(glyph, x, tops[x] + down, fade: band * 0.1);
        }
        x += glyph.width + 5 + random.nextInt(12);
      }
    }
  }
  final all = [...props.large, ...props.small];
  for (var i = 0; i < 11; i++) {
    final thing = all[random.nextInt(all.length)];
    final x = random.nextInt(math.max(1, width - thing.width));
    final y = tops[x] + 40 + random.nextInt(150);
    // A hollow round it, darker than the rock.
    for (var j = -3; j < thing.height + 3; j++) {
      for (var k = -3; k < thing.width + 3; k++) {
        final u = (k - thing.width / 2) / (thing.width / 2 + 3);
        final v = (j - thing.height / 2) / (thing.height / 2 + 3);
        if (u * u + v * v < 1 && image.at(x + k, y + j) != 0) {
          image.put(x + k, y + j, p.soil[6]);
        }
      }
    }
    stamp(thing, x, y, fade: 0.12);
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
    x += thing.width + 5 + random.nextInt(20);
  }
  return image;
}
