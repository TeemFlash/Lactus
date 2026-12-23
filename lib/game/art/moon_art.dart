import 'dart:math' as math;
import 'dart:typed_data';

import 'dart:ui' show Rect;

import 'island_pixels.dart' show PixelImage;
import 'noise.dart';
import 'sky_pixels.dart' show bayer;
import 'star_data.dart';

/// Art pixels across the flag with its pole, and down its cloth.
const kazakhFlagWidth = 37;
const kazakhFlagCloth = 20;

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
/// the golden sun and its rays, the steppe eagle soaring under it and the
/// national ornament along the pole. [poleHeight] art pixels of pole stand
/// above the ground row, which is the image's last row.
PixelImage kazakhFlag({int poleHeight = 38}) {
  const flagWidth = 34;
  const flagHeight = 18;
  final image = PixelImage(flagWidth + 3, poleHeight + 1);
  const blue = 0xFF1BB4D2;
  const blueLight = 0xFF46CBE3;
  const blueShade = 0xFF0E8FAE;
  const gold = 0xFFFFC72C;
  const goldDark = 0xFFC98F12;
  const pole = 0xFFD9DCE3;
  const poleShade = 0xFF8C909C;

  // The pole, lit on its left, and the rod across the top.
  for (var y = 0; y <= poleHeight; y++) {
    image.put(0, y, pole);
    image.put(1, y, poleShade);
  }
  image.put(0, 0, 0xFFFFFFFF);
  for (var x = 0; x < flagWidth + 3; x++) {
    image.put(x, 1, x.isEven ? pole : 0xFFC4C8D2);
  }
  final left = 2;
  const top = 2;
  // The field, with soft vertical creases from being folded.
  for (var y = 0; y < flagHeight; y++) {
    for (var x = 0; x < flagWidth; x++) {
      var color = blue;
      final crease = x % 9;
      if (crease == 3) color = blueLight;
      if (crease == 4 || crease == 5) color = blueShade;
      // The lower edge droops a little away from the pole.
      if (y == flagHeight - 1 && x > flagWidth * 0.6 && x.isOdd) continue;
      image.put(left + x, top + y, color);
    }
  }
  // The ornament along the pole: a column of gold hooks.
  for (var y = 1; y < flagHeight - 1; y++) {
    final row = y % 4;
    image.put(left + 1, top + y, row == 0 ? goldDark : gold);
    if (row == 1 || row == 3) image.put(left + 2, top + y, gold);
    if (row == 2) image.put(left + 3, top + y, gold);
  }
  // The sun: a disc with a ring of rays.
  const sunX = 19;
  const sunY = 6;
  for (var dy = -3; dy <= 3; dy++) {
    for (var dx = -3; dx <= 3; dx++) {
      if (dx * dx + dy * dy <= 9) {
        image.put(left + sunX + dx, top + sunY + dy, gold);
      }
    }
  }
  for (final (dx, dy) in const [
    (0, -5),
    (2, -5),
    (4, -3),
    (5, -1),
    (5, 1),
    (4, 3),
    (-2, -5),
    (-4, -3),
    (-5, -1),
    (-5, 1),
    (-4, 3),
    (3, -4),
    (-3, -4),
  ]) {
    image.put(left + sunX + dx, top + sunY + dy, gold);
  }
  // The eagle, wings spread wide under the sun.
  for (final (dx, dy) in const [
    (-8, 0),
    (-7, 0),
    (-6, 1),
    (-5, 1),
    (-4, 1),
    (-3, 2),
    (-2, 2),
    (-1, 2),
    (0, 2),
    (1, 2),
    (2, 2),
    (3, 2),
    (4, 1),
    (5, 1),
    (6, 1),
    (7, 0),
    (8, 0),
    (-6, 0),
    (6, 0),
    (-7, -1),
    (7, -1),
    (0, 3),
    (-1, 3),
    (1, 3),
    (0, 1),
    (2, 1),
    (-2, 1),
    (1, 4),
    (2, 4),
  ]) {
    image.put(left + sunX + dx, top + 11 + dy, gold);
  }
  image.put(left + sunX + 2, top + 12, goldDark);
  return image;
}

/// Bootprints in the dust: rows of little dark ovals.
void bootprints(PixelImage ground, int x, int y, {int count = 7}) {
  for (var i = 0; i < count; i++) {
    final px = x + i * 4;
    final py = y + (i.isEven ? 0 : 1);
    ground.put(px, py, 0xFF62646F);
    ground.put(px + 1, py, 0xFF50525D);
  }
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
