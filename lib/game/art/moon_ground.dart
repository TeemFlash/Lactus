import 'dart:math' as math;

import 'island_pixels.dart' show PixelImage, moonIslands;
import 'noise.dart';
import 'sky_pixels.dart' show bayer;

/// Light that grows on the Moon: crystals, mushrooms and the tips of vines,
/// lightest first.
const moonGlow = [0xFFE9FFFB, 0xFF8DF7E9, 0xFF3FCFD6, 0xFF1F8AA8];

/// The caps of the glowing mushrooms, lightest first, and their outline.
const mushroomCap = [
  0xFFD9F6FF, 0xFF8ADBFF, 0xFF4CA9F2, 0xFF2F73D2, 0xFF23499F, //
  0xFF101C48,
];
const mushroomStalk = [0xFFF1F3FF, 0xFFC3C9E6, 0xFF8D94BE, 0xFF1B1F3E];

/// Lays [color] over what is there, [alpha] strong; the air stays clear.
void tintPixel(PixelImage image, int x, int y, int color, double alpha) {
  final under = image.at(x, y);
  if (under == 0) return;
  int mix(int shift) {
    final a = under >> shift & 255;
    final b = color >> shift & 255;
    return (a + (b - a) * alpha.clamp(0.0, 1.0)).round() << shift;
  }

  image.put(x, y, 0xFF000000 | mix(16) | mix(8) | mix(0));
}

/// A glowing mushroom as tall as a tree or as small as a tuft: a pale stalk
/// from ([x], [base]) up, and a spotted cap [reach] pixels to each side.
void paintMushroom(
  PixelImage image,
  int x,
  int base, {
  required int height,
  required int reach,
  required int seed,
}) {
  final wide = reach > 9 ? 2 : (reach > 5 ? 1 : 0);
  final rise = math.max(2, (reach * 0.8).round());
  final under = base - height + rise;
  for (var y = base; y >= under; y--) {
    final flare = base - y < 3 && wide > 0 ? 3 - (base - y) : 0;
    final sway = wide == 0 ? 0 : (math.sin((base - y) * 0.09 + seed)).round();
    for (var dx = -wide - flare ~/ 2; dx <= wide + flare ~/ 2; dx++) {
      final tone = dx <= -wide + 0 && wide > 0 ? 0 : (dx < wide ? 1 : 2);
      image.put(x + sway + dx, y, mushroomStalk[wide == 0 ? 1 : tone]);
    }
    if (wide == 0) continue;
    // Rings on the stalk, and its outline.
    if ((base - y) % 7 == 4) {
      image.put(x + sway + wide, y, mushroomStalk[2]);
      image.put(x + sway + wide - 1, y, mushroomStalk[2]);
    }
    image.put(x + sway - wide - flare ~/ 2 - 1, y, mushroomStalk[3]);
    image.put(x + sway + wide + flare ~/ 2 + 1, y, mushroomStalk[3]);
  }
  final top = wide == 0 ? 0 : (math.sin((base - under) * 0.09 + seed)).round();
  final cx = x + top;
  for (var dy = -1; dy <= rise; dy++) {
    // The brim curls under.
    final half = dy < 0
        ? reach - 2
        : (reach * math.sqrt(math.max(0, 1 - math.pow(dy / (rise + 0.6), 2))))
              .round();
    for (var dx = -half; dx <= half; dx++) {
      final y = under - dy;
      final edge =
          dx.abs() == half || dy == rise || (dy < 0 && dx.abs() > half - 2);
      int color;
      if (edge) {
        color = mushroomCap[5];
      } else if (dy < 0) {
        // Gills, lit from inside.
        color = dx.isEven ? moonGlow[1] : mushroomCap[3];
      } else if (dy == 0) {
        color = mushroomCap[4];
      } else {
        final light = dy / rise * 1.7 - dx / reach * 0.9;
        color =
            mushroomCap[(2.9 - light * 1.7 + (bayer(cx + dx, y) - 0.5) * 0.5)
                .round()
                .clamp(0, 4)];
      }
      image.put(cx + dx, y, color);
    }
  }
  if (reach < 6) {
    if (reach > 2) image.put(cx - 1, under - rise + 1, mushroomCap[0]);
    return;
  }
  // Glowing spots.
  final random = math.Random(seed);
  for (var i = 0; i < reach ~/ 3; i++) {
    final dx = random.nextInt(reach * 2 - 5) - reach + 3;
    final dy = 2 + random.nextInt(math.max(1, rise - 3));
    if (math.pow(dx / reach, 2) + math.pow(dy / rise, 2) > 0.6) continue;
    image.put(cx + dx, under - dy, moonGlow[0]);
    image.put(cx + dx + 1, under - dy, moonGlow[1]);
    if (reach > 10) {
      image.put(cx + dx, under - dy + 1, moonGlow[1]);
      image.put(cx + dx + 1, under - dy + 1, moonGlow[2]);
    }
  }
}

/// A clump of crystals standing on ([x], [base]).
void paintCrystals(PixelImage image, int x, int base, int height) {
  for (final (dx, part, lean) in const [
    (-4, 0.5, -0.4),
    (4, 0.6, 0.4),
    (0, 1.0, 0.1),
  ]) {
    final tall = math.max(2, (height * part).round());
    final at = height < 6 ? dx ~/ 2 : dx;
    for (var k = 0; k < tall; k++) {
      final half = tall - k <= 2 ? 0 : 1;
      final cx = x + at + (lean * k).round();
      image.put(cx - half - 1, base - k, 0xFF0F3550);
      image.put(cx + half + 1, base - k, 0xFF0F3550);
      for (var i = -half; i <= half; i++) {
        image.put(
          cx + i,
          base - k,
          k == tall - 1 ? moonGlow[0] : moonGlow[i < 0 ? 0 : (i == 0 ? 1 : 2)],
        );
      }
    }
    image.put(x + at + (lean * tall).round(), base - tall, 0xFF0F3550);
  }
}

/// A nugget of ore in the rock: a few lumps with a dark rim and a glint.
void paintOre(PixelImage image, int x, int y, math.Random random) {
  final tones = random.nextInt(3) == 0
      ? const [0xFFFFE7A6, 0xFFE3A94B, 0xFF9A6230]
      : const [0xFFC9FFF6, 0xFF4FD6D2, 0xFF217E97];
  for (var i = 0; i < 2 + random.nextInt(3); i++) {
    final cx = x + random.nextInt(9) - 4;
    final cy = y + random.nextInt(7) - 3;
    for (var dy = -2; dy <= 2; dy++) {
      for (var dx = -2; dx <= 2; dx++) {
        final far = dx.abs() + dy.abs();
        if (far > 3 || image.at(cx + dx, cy + dy) == 0) continue;
        if (!tones.contains(image.at(cx + dx, cy + dy)) || far < 3) {
          image.put(
            cx + dx,
            cy + dy,
            far == 3 || (far == 2 && dx * dy == 0)
                ? moonIslands.soil[6]
                : tones[dx + dy < 0 ? 0 : (dx + dy == 0 ? 1 : 2)],
          );
        }
      }
    }
  }
}

/// The ground of the Moon cut open and seen from the side, like the hill at
/// home: a bumpy crust of pale dust on mottled rock that sinks into the
/// dark, with cobbles, ore, and hollows where crystals and mushrooms glow.
/// Column x starts at row [tops][x]; what grows on it needs room above.
/// [far] ground has no hollows and small plants, and fades into the sky.
PixelImage moonGround({
  required int height,
  required List<int> tops,
  required int seed,
  bool far = false,
}) {
  final width = tops.length;
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  final soil = moonIslands.soil;
  final dust = moonIslands.grass;
  int topAt(int x) => tops[x.clamp(0, width - 1)];
  double noise(num x, num y, int salt) =>
      smoothNoise(x * 1.0, y * 1.0, period: 4096, seed: seed + salt);

  // Where the rock is cobbled, and the crust's lower edge.
  final crust = <int>[];
  var drip = 0;
  for (var x = 0; x < width; x++) {
    if (random.nextDouble() < 0.4) {
      drip = (drip + random.nextInt(3) - 1).clamp(0, 3);
    }
    final lobe = (noise(x / 13, 0, 1) * 5).round();
    crust.add(
      (far ? 4 : 6) + drip + lobe + (random.nextDouble() < 0.07 ? 2 : 0),
    );
  }
  for (var x = 0; x < width; x++) {
    for (var y = math.max(0, topAt(x)); y < height; y++) {
      final depth = y - topAt(x);
      final air = depth == 0 || y < topAt(x - 1) || y < topAt(x + 1);
      int color;
      if (depth < crust[x]) {
        final up = crust[x] - 1 - depth;
        final r = random.nextDouble();
        if (air) {
          color = r < 0.22 ? dust[4] : moonIslands.grassOutline;
        } else if (depth == 1) {
          color = r < 0.25 ? dust[0] : dust[1];
        } else if (up == 0) {
          color = r < 0.6 ? dust[5] : dust[4];
        } else if (up == 1) {
          color = r < 0.6 ? dust[3] : dust[4];
        } else {
          color = r < 0.25 ? dust[1] : (r < 0.42 ? dust[3] : dust[2]);
        }
      } else {
        final under = depth - crust[x];
        var tone =
            2.7 +
            (noise(x / 24, y / 17, 2) - 0.5) * 2.6 +
            (noise(x / 2.3, y / 2.3, 3) - 0.5) * 2.4;
        if (under < 3) tone += 1.6 - under * 0.4;
        // The weave of the rock.
        if ((x + y * 2) % 6 == 0) tone += 0.6;
        final speck = random.nextDouble();
        if (speck < 0.03) tone -= 1.6;
        if (speck > 0.975) tone += 1.6;
        // Cobbles in patches.
        if (noise(x / 30, y / 16, 5) > 0.62 && under > 5) {
          final row = y ~/ 6;
          final cx =
              (x + (row.isOdd ? 4 : 0) + (hash01(row, seed) * 3).floor());
          final i = cx % 9;
          final j = y % 6;
          final corner = (i == 0 || i == 8) && (j <= 1 || j == 5);
          if (j == 0 || i == 0 || corner) {
            tone = 5.6;
          } else {
            tone =
                1.4 +
                hash01(cx ~/ 9, row, seed) * 1.2 +
                (j == 1 || i == 1 ? -0.8 : 0) +
                (j == 5 || i == 8 ? 1.4 : 0);
          }
        }
        color = soil[tone.round().clamp(0, soil.length - 1)];
      }
      image.put(x, y, color);
    }
  }
  // Ore.
  for (var i = 0; i < width ~/ (far ? 40 : 18); i++) {
    final x = 5 + random.nextInt(width - 10);
    paintOre(image, x, topAt(x) + 18 + random.nextInt(far ? 24 : 60), random);
  }
  // Down there it is dark.
  final lit = far ? 26 : 62;
  for (var x = 0; x < width; x++) {
    for (var y = math.max(0, topAt(x) + lit ~/ 2); y < height; y++) {
      final k =
          (y - topAt(x) - lit ~/ 2 + (noise(x / 20, 0, 7) - 0.5) * 18) / lit;
      if (k <= 0) continue;
      final step = ((k + (bayer(x, y) - 0.5) * 0.16) * 7).floor() / 7;
      tintPixel(image, x, y, 0xFF05060C, step);
    }
  }
  if (!far) {
    _hollow(image, tops, (width * 0.24).round(), 47, 38, 15, seed + 11);
    _hollow(image, tops, (width * 0.76).round(), 43, 31, 13, seed + 12);
  }
  _plants(image, tops, random, far: far);
  if (far) {
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        tintPixel(image, x, y, 0xFF15173A, 0.42);
      }
    }
  }
  return image;
}

/// A cave [down] pixels under the surface: a dark back wall, dust on its
/// floor, vines from its roof, and crystals and mushrooms that light it.
void _hollow(
  PixelImage image,
  List<int> tops,
  int cx,
  int down,
  int rx,
  int ry,
  int seed,
) {
  final random = math.Random(seed);
  final soil = moonIslands.soil;
  final dust = moonIslands.grass;
  final cy = tops[cx] + down;
  final roof = <int, int>{};
  final floor = <int, int>{};
  for (var dx = -rx; dx <= rx; dx++) {
    final x = cx + dx;
    final u = dx / rx;
    final k = math.sqrt(1 - u * u);
    final bump = smoothNoise(x / 5, 1, period: 999, seed: seed);
    final up = (ry * k * (0.7 + bump * 0.5)).round();
    final low =
        (ry * math.pow(k, 0.5) * 0.75 +
                smoothNoise(x / 9, 5, period: 999, seed: seed) * 3)
            .round();
    if (up + low < 4) continue;
    roof[x] = cy - up;
    floor[x] = cy + low;
  }
  bool open(int x, int y) =>
      roof.containsKey(x) && y >= roof[x]! && y < floor[x]!;
  // Its light on the rock around.
  for (var y = cy - ry * 2 - 8; y < cy + ry * 2 + 10; y++) {
    for (var x = cx - rx - 16; x < cx + rx + 16; x++) {
      final dx = (x - cx) / (rx + 14);
      final dy = (y - cy) / (ry + 14);
      final d = math.sqrt(dx * dx + dy * dy) + (bayer(x, y) - 0.5) * 0.12;
      if (d < 1) tintPixel(image, x, y, 0xFF2E7F9A, (1 - d) * 0.45);
    }
  }
  for (final x in roof.keys) {
    for (var y = roof[x]!; y < floor[x]!; y++) {
      final wall = smoothNoise(x / 3, y / 3, period: 999, seed: seed + 3);
      final low = (floor[x]! - y) / (ry * 1.6);
      image.put(
        x,
        y,
        wall > 0.68
            ? 0xFF25304A
            : (low < 0.45 + (bayer(x, y) - 0.5) * 0.3
                  ? 0xFF1D3049
                  : 0xFF171B2E),
      );
    }
    // The rim: dark over the roof, dust on the floor.
    image.put(x, roof[x]! - 1, moonIslands.soilOutline);
    for (var k = 0; k < 4; k++) {
      image.put(
        x,
        floor[x]! + k,
        k == 0 ? moonIslands.grassOutline : dust[k == 1 ? 1 : (k == 2 ? 3 : 5)],
      );
    }
    for (final side in const [-1, 1]) {
      for (var y = roof[x]!; y < floor[x]! + 1; y++) {
        if (!open(x + side, y) && !floor.containsKey(x + side)) {
          image.put(x + side, y, moonIslands.soilOutline);
          tintPixel(image, x + side * 2, y, soil[0], 0.3);
        }
      }
    }
  }
  // Vines with glowing tips.
  for (var i = 0; i < rx ~/ 5; i++) {
    final x = cx - rx + 5 + random.nextInt(rx * 2 - 10);
    if (roof[x] == null) continue;
    paintVine(image, x, roof[x]!, 4 + random.nextInt(ry - 4), random);
  }
  final spots = [
    for (var x = cx - rx + 9; x < cx + rx - 8; x += 9 + random.nextInt(7)) x,
  ];
  for (final (i, x) in spots.indexed) {
    if (floor[x] == null) continue;
    if (i.isEven) {
      paintCrystals(image, x, floor[x]! - 1, 7 + random.nextInt(5));
    } else {
      final reach = 3 + random.nextInt(3);
      paintMushroom(
        image,
        x,
        floor[x]! - 1,
        height: reach * 2 + 2,
        reach: reach,
        seed: seed + i,
      );
    }
  }
}

/// A thin vine hanging from ([x], [y]), alight at its end.
void paintVine(PixelImage image, int x, int y, int length, math.Random random) {
  var cx = x;
  for (var k = 0; k < length; k++) {
    if (k > 1 && random.nextDouble() < 0.2) cx += random.nextBool() ? 1 : -1;
    final end = k >= length - 2;
    image.put(
      cx,
      y + k,
      end ? moonGlow[1] : const [0xFF2B7F8C, 0xFF1D5A70][k % 2],
    );
    if (!end && k % 4 == 2) image.put(cx + 1, y + k, 0xFF3FB6B4);
  }
  image.put(cx, y + length, moonGlow[0]);
}

/// Mushroom trees, boulders, crystals and tufts on the surface.
void _plants(
  PixelImage image,
  List<int> tops,
  math.Random random, {
  required bool far,
}) {
  final width = tops.length;
  // The trees keep clear of the flag and of where the ball starts.
  final trees = far
      ? [
          (0.05, 17, 7),
          (0.47, 15, 6),
          (0.55, 21, 9),
          (0.8, 18, 7),
          (0.93, 23, 9),
        ]
      : [(0.035, 38, 11), (0.64, 34, 9), (0.8, 62, 15), (0.93, 46, 12)];
  for (final (at, height, reach) in trees) {
    final x = (width * at).round();
    paintMushroom(image, x, tops[x] + 1, height: height, reach: reach, seed: x);
  }
  bool taken(int x) =>
      trees.any((t) => (width * t.$1 - x).abs() < (far ? 5 : 8));
  var x = 4;
  while (x < width - 6) {
    final base = tops[x] - 1;
    final roll = random.nextDouble();
    if (taken(x) || (tops[x] - tops[math.min(width - 1, x + 4)]).abs() > 2) {
      x += 3;
      continue;
    }
    if (roll < 0.12 && !far) {
      paintCrystals(image, x, base + 1, 5 + random.nextInt(4));
      x += 11;
    } else if (roll < 0.3) {
      final reach = far ? 2 : 2 + random.nextInt(3);
      paintMushroom(
        image,
        x,
        base + 1,
        height: reach * 2 + 1 + random.nextInt(3),
        reach: reach,
        seed: x,
      );
      x += reach * 2 + 3;
    } else if (roll < 0.42) {
      paintBoulder(image, x, base, far ? 4 : 6 + random.nextInt(5));
      x += 14;
    } else if (roll < 0.75) {
      // A tuft of glowing threads.
      for (var i = 0; i < (far ? 1 : 3); i++) {
        final tall = 2 + random.nextInt(far ? 2 : 5);
        for (var k = 0; k < tall; k++) {
          image.under(
            x + i * 2,
            tops[math.min(width - 1, x + i * 2)] - 1 - k,
            k == tall - 1 ? moonGlow[1] : 0xFF2B7F8C,
          );
        }
      }
      x += 8;
    }
    x += 3 + random.nextInt(far ? 12 : 9);
  }
}

/// A rounded boulder [wide] pixels across on row [base].
void paintBoulder(PixelImage image, int x, int base, int wide) {
  final high = math.max(2, (wide * 0.62).round());
  final rock = moonIslands.rock;
  for (var dy = 0; dy <= high; dy++) {
    final half =
        wide / 2 * math.sqrt(math.max(0, 1 - math.pow(dy / (high + 0.5), 2)));
    final from = (x - half).round();
    final to = (x + half).round();
    for (var px = from; px <= to; px++) {
      final u = (px - x) / wide - dy / high * 0.5;
      image.put(
        px,
        base - dy,
        px == from || px == to || dy == high
            ? moonIslands.rockOutline
            : rock[(1.5 + u * 3.2).round().clamp(0, 3)],
      );
    }
  }
}
