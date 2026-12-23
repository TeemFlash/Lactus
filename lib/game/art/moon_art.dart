import 'dart:math' as math;
import 'dart:typed_data';

import 'dart:ui' show Rect;

import 'island_pixels.dart' show PixelImage;
import 'noise.dart';
import 'sky_pixels.dart' show bayer;
import 'star_data.dart';

/// Art pixels across the flag with its pole, and down its cloth.
const kazakhFlagWidth = 48;
const kazakhFlagCloth = 25;

/// It is drawn finer than the rest: this many pixels to an art pixel.
const kazakhFlagScale = 2;

/// Where to plant the flag: the column from [from] to [to] nearest to [near]
/// where none of [rocks] covers it, or the one where they cover it least.
/// [topAt] is the top of the flag planted at a column, all in art pixels.
int clearFlagSpot({
  required int from,
  required int to,
  required int near,
  required int Function(int x) topAt,
  required List<Rect> rocks,
}) {
  var best = near;
  var least = double.infinity;
  for (var x = from; x <= to; x += 2) {
    final cloth = Rect.fromLTWH(
      x - 2.0,
      topAt(x) - 2.0,
      kazakhFlagWidth + 4.0,
      kazakhFlagCloth + 4.0,
    );
    var cost = (x - near).abs() * 0.001;
    for (final rock in rocks) {
      final over = cloth.intersect(rock);
      if (over.width > 0 && over.height > 0) cost += over.width * over.height;
    }
    if (cost < least) {
      least = cost;
      best = x;
    }
  }
  return best;
}

/// The flag of Kazakhstan planted on the Moon, the way flags have been left
/// there: on a pole with a rod along the top that holds it out, since
/// there is no wind, and creased from being packed. A sky blue field with
/// the golden sun and its thirty-two rays, the steppe eagle soaring under it and the
/// national ornament along the pole. [poleHeight] art pixels of pole stand
/// above the ground row, which is the image's last row.
PixelImage kazakhFlag({int poleHeight = 44}) {
  const width = 92;
  const height = 46;
  const left = 4;
  const top = 4;
  const blues = [0xFF7FE3F2, 0xFF43CBE2, 0xFF17B2D0, 0xFF0E97B8, 0xFF0A7898];
  const golds = [0xFFFFF0A0, 0xFFFFD53E, 0xFFF4B51E, 0xFFC08410];
  final image = PixelImage(
    kazakhFlagWidth * kazakhFlagScale,
    (poleHeight + 1) * kazakhFlagScale,
  );

  /// How the cloth is folded at a point: below 0 faces the light. It was
  /// packed small, so creases cross it both ways, and it sags off the rod.
  double fold(int x, int y) {
    final wave = math.sin(x * 0.21 + math.sin(y * 0.09) * 0.8) * 0.75;
    final column = x % 23;
    final row = y % 16;
    final crease = column == 0
        ? 1.3
        : column == 1
        ? -1.1
        : row == 0
        ? 0.7
        : row == 1
        ? -0.6
        : 0.0;
    return wave + crease;
  }

  int dye(List<int> ramp, double tone, int x, int y) =>
      ramp[(tone + (bayer(x, y) - 0.5) * 0.8).round().clamp(
        0,
        ramp.length - 1,
      )];

  void gild(int x, int y, [double tone = 1.2]) {
    if (x < 0 || y < 0 || x >= width || y >= height) return;
    image.put(left + x, top + y, dye(golds, tone + fold(x, y) * 0.6, x, y));
  }

  for (var x = 0; x < width; x++) {
    // The lower hem hangs in shallow scallops, lower away from the pole.
    final hem = height - 1 - (math.sin(x * 0.27) * 1.2 + 1).round();
    for (var y = 0; y <= hem; y++) {
      final edge = y == hem || x == width - 1;
      image.put(
        left + x,
        top + y,
        edge ? blues[4] : dye(blues, 2 + fold(x, y), x, y),
      );
      // The seam of the hem.
      if (y == hem - 2 && x.isEven) image.put(left + x, top + y, blues[3]);
    }
  }

  // The ornament along the pole: ram's horns curling out of a stem, between
  // two thin lines.
  const horns = [
    '....##....',
    '...####...',
    '..##..##..',
    '.##.##.##.',
    '.#.#..#.#.',
    '.##.##.##.',
    '..#.##.#..',
    '....##....',
    '.########.',
    '#...##...#',
    '#.#.##.#.#',
    '.##.##.##.',
    '....##....',
    '...#..#...',
  ];
  for (var y = 1; y < height - 3; y++) {
    gild(2, y, 1.6);
    gild(15, y, 1.6);
    final row = horns[(y + 5) % horns.length];
    for (var x = 0; x < row.length; x++) {
      if (row[x] == '#') gild(4 + x, y);
    }
  }

  // The sun, a disc with thirty-two rays shaped like grains.
  const sunX = 54.0;
  const sunY = 15.0;
  for (var y = 0; y < height; y++) {
    for (var x = 18; x < width; x++) {
      final dx = x + 0.5 - sunX;
      final dy = y + 0.5 - sunY;
      final r = math.sqrt(dx * dx + dy * dy);
      if (r < 7.6) {
        gild(x, y, r > 6.8 ? 2.2 : 0.6 + (dx + dy) * 0.09);
      } else if (r > 8.6 && r < 14.2) {
        final turn = (math.atan2(dy, dx) / math.pi * 16 + 32) % 1;
        // Widest in the middle, pointed at both ends.
        final wide = 0.36 * (1 - math.pow((r - 11) / 3.4, 2));
        if ((turn - 0.5).abs() < wide) gild(x, y, r > 12.6 ? 1.8 : 1);
      }
    }
  }

  // The steppe eagle under it: wings spread from tip to tip, feathers at
  // their ends, a fanned tail and a head turned to the pole.
  const eagleY = 28.0;
  for (var x = -27; x <= 27; x++) {
    final u = x.abs() / 27;
    final lead = eagleY - 6.5 * math.pow(u, 1.5) + math.sin(u * math.pi) * 2.6;
    final deep = 5.6 * math.sqrt(math.max(0, 1 - u * u * 0.96)) + 0.8;
    // Feathers part along the trailing edge.
    final notch = u > 0.22 ? (x.abs() % 4 == 0 ? 2.2 : 0.0) : 0.0;
    for (var y = lead.round(); y < lead + deep - notch; y++) {
      final along = (y - lead) / deep;
      gild(
        (sunX + x).round(),
        y,
        along < 0.25 ? 0.4 : (x.abs() % 4 == 1 ? 2.4 : 1.2 + along),
      );
    }
  }
  for (var k = 0; k < 9; k++) {
    final wide = k < 4 ? 2 : k - 2;
    for (var x = -wide; x <= wide; x++) {
      if (k > 5 && x.abs() % 3 == 2) continue;
      gild((sunX + x).round(), (eagleY + 4 + k).round(), 1.2 + x * 0.2);
    }
  }
  for (final (dx, dy) in const [
    (-1, -1), (0, -1), (1, -1), (-2, 0), (-1, 0), (0, 0), (1, 0), //
    (-3, 0), (-3, 1), (-1, 1), (0, 1), (1, 1), (0, 2), (1, 2),
  ]) {
    gild((sunX + dx).round(), (eagleY - 1 + dy).round(), 0.4);
  }
  image.put(left + sunX.round() - 1, top + eagleY.round() - 1, golds[3]);

  // The pole, a tube with joints and a ball on top, and the rod that holds
  // the cloth out where there is no wind.
  const metal = [0xFFFFFFFF, 0xFFD9DEE7, 0xFFA5ACBA, 0xFF676E7E];
  for (var y = 2; y < image.height; y++) {
    for (var x = 0; x < 4; x++) {
      final joint = y % 26 == 24;
      image.put(x, y, metal[joint ? 3 : x]);
    }
  }
  for (final (x, y, c) in const [
    (1, 0, 0), (2, 0, 1), (0, 1, 0), (1, 1, 0), (2, 1, 2), (3, 1, 3), //
  ]) {
    image.put(x, y, c == 0 ? golds[0] : golds[c]);
  }
  for (var x = 4; x < image.width; x++) {
    image.put(x, 2, metal[0]);
    image.put(x, 3, metal[2]);
    // Rings hold the cloth to it.
    if (x % 12 == 6) {
      image.put(x, 4, metal[1]);
      image.put(x, 5, metal[3]);
    }
  }
  return image;
}

/// The real sky round the Earth on a screen of art pixels: where a point of
/// `star_data.dart`, in degrees from the middle of the Earth, falls.
class StarMap {
  StarMap(this.width, this.height)
    : scale = width / 60,
      earthX = (width * 0.74).round(),
      earthY = (height * 0.3).round();

  final int width;
  final int height;

  /// Art pixels per degree: the screen is sixty degrees wide.
  final double scale;

  /// The middle of the Earth, which hangs on the ecliptic in Aries.
  final int earthX;
  final int earthY;

  (int, int) at(double x, double y) =>
      ((earthX + x * scale).round(), (earthY + y * scale).round());
}

/// Star colours, from blue-white to orange, by their B-V.
int starColor(double bv) => switch (bv) {
  < 0.0 => 0xFFBFD4FF,
  < 0.3 => 0xFFE4ECFF,
  < 0.7 => 0xFFFFFDF2,
  < 1.2 => 0xFFFFE6B8,
  _ => 0xFFFFB987,
};

/// Lays [color] over what is there, [alpha] strong.
void _blend(PixelImage image, int x, int y, int color, double alpha) {
  if (!image.contains(x, y)) return;
  final under = image.at(x, y);
  int mix(int shift) {
    final a = under >> shift & 255;
    final b = color >> shift & 255;
    return (a + (b - a) * alpha).round() << shift;
  }

  image.put(x, y, 0xFF000000 | mix(16) | mix(8) | mix(0));
}

/// The glow of the Milky Way where it really runs: beside Orion, up through
/// Auriga and Perseus. Two tones, dithered.
void paintMilkyWay(PixelImage sky, StarMap map) {
  double glow(int gx, int gy) =>
      gy < 0 || gy >= milkyWay.length || gx < 0 || gx >= milkyWay.first.length
      ? 0
      : (milkyWay[gy].codeUnitAt(gx) - 48) / 9;
  for (var y = 0; y < sky.height; y++) {
    for (var x = 0; x < sky.width; x++) {
      final gx = (x - map.earthX) / map.scale - milkyWayLeft - 0.5;
      final gy = (y - map.earthY) / map.scale - milkyWayTop - 0.5;
      final ix = gx.floor();
      final iy = gy.floor();
      final fx = gx - ix;
      final fy = gy - iy;
      final top = glow(ix, iy) * (1 - fx) + glow(ix + 1, iy) * fx;
      final bottom = glow(ix, iy + 1) * (1 - fx) + glow(ix + 1, iy + 1) * fx;
      final light = top * (1 - fy) + bottom * fy;
      if (light < 0.02) continue;
      // Clumps of dust and unresolved stars.
      final k =
          light * (0.7 + 1.1 * smoothNoise(x / 9, y / 9, period: 512, seed: 3));
      final b = bayer(x, y);
      if (b < k * 1.5) {
        sky.put(x, y, b < k * 1.5 - 0.55 ? 0xFF2B2763 : 0xFF1A1945);
      }
      if (hash01(x, y, 4) < k * 0.03) sky.put(x, y, 0xFF555394);
    }
  }
}

/// The constellations whose lines are drawn: those that show whole, or
/// nearly, on a phone.
const shownFigures = [
  'Ori',
  'Tau',
  'Per',
  'CMa',
  'Aur',
  'Ari',
  'Lep',
  'And',
  'Tri',
];

/// The lines of [shownFigures] as pairs of points, x and y, for
/// `Canvas.drawRawPoints`: straight from star to star, short of each by a
/// little, [pixel] screen pixels to an art pixel. They are not pixel art on
/// purpose: a slanting line one art pixel thick would climb in steps.
Float32List figureLines(StarMap map, double pixel) {
  const gap = 4.0;
  final points = <double>[];
  for (final name in shownFigures) {
    for (final (ax, ay, bx, by) in moonFigures[name]!) {
      final (x0, y0) = map.at(ax, ay);
      final (x1, y1) = map.at(bx, by);
      final dx = (x1 - x0).toDouble();
      final dy = (y1 - y0).toDouble();
      final length = math.sqrt(dx * dx + dy * dy);
      if (length <= gap * 2 + 1) continue;
      final k = gap / length;
      points.addAll([
        (x0 + 0.5 + dx * k) * pixel,
        (y0 + 0.5 + dy * k) * pixel,
        (x1 + 0.5 - dx * k) * pixel,
        (y1 + 0.5 - dy * k) * pixel,
      ]);
    }
  }
  return Float32List.fromList(points);
}

/// Every star the naked eye sees, in its place, as bright and as blue or
/// orange as it is. They hold still: without air stars do not twinkle.
void paintStars(PixelImage sky, StarMap map) {
  // The brightest last, over their fainter neighbours.
  for (final (sx, sy, mag, bv) in moonStars.reversed) {
    final (x, y) = map.at(sx, sy);
    final color = starColor(bv);
    void ring(int r, double alpha) {
      _blend(sky, x - r, y, color, alpha);
      _blend(sky, x + r, y, color, alpha);
      _blend(sky, x, y - r, color, alpha);
      _blend(sky, x, y + r, color, alpha);
    }

    void corners(double alpha) {
      for (final (dx, dy) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
        _blend(sky, x + dx, y + dy, color, alpha);
      }
    }

    if (mag < 1.3) {
      ring(1, 0.7);
      corners(0.25);
      ring(2, 0.25);
    } else if (mag < 2.2) {
      ring(1, 0.4);
    } else if (mag < 3.1) {
      ring(1, 0.15);
    }
    final core = mag < 2.2 ? 0xFFFFFFFF : color;
    _blend(sky, x, y, core, (1.25 - mag * 0.17).clamp(0.3, 1));
  }
}
