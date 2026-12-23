import 'dart:ui' show Rect;

import 'island_pixels.dart' show PixelImage;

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
