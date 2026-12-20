import 'dart:math' as math;

import 'island_pixels.dart' show PixelImage;
import 'noise.dart';
import 'sky_pixels.dart' show bayer;

/// Pixel art of the Wizard Stadium: the field of a flying broom sport at
/// dusk, with tall stands, goal rings on poles, riders on brooms and the
/// wizard whose spell holds the brooms up. Pure Dart, in art pixels. It is
/// an original design of a fairy-tale sport, with none of any book's or
/// film's names, emblems or colours.

/// The grass of the pitch, under the start of the climb.
const stadiumGround = [
  0xFF9AE28A,
  0xFF5CB866,
  0xFF46A052,
  0xFF388A44,
  0xFF2C7036,
  0xFF22582A,
];

/// The sky at dusk, top to bottom: deep violet with the first stars,
/// through purple and rose to the warm glow over the stands.
const stadiumDusk = [
  0xFF130E31,
  0xFF1C1543,
  0xFF291C55,
  0xFF3D2566,
  0xFF572E72,
  0xFF763878,
  0xFF97477A,
  0xFFB45A74,
  0xFFC8706A,
];

/// The colour of the sky at the horizon, which the far stands fade into.
const stadiumHaze = 0xFFC8706A;

int _mix(int a, int b, double t) {
  final k = t.clamp(0.0, 1.0);
  int channel(int shift) {
    final x = (a >> shift) & 255;
    final y = (b >> shift) & 255;
    return (x + (y - x) * k).round() & 255;
  }

  return 0xFF000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
}

/// The stands, the goal rings and the pitch, and where the moving parts go.
class StadiumStands {
  StadiumStands(this.image, this.flags, this.wizard, this.crowd, this.lamps);

  final PixelImage image;

  /// The foot of each pennant on a flag pole, and the pennant's colour.
  final List<(int, int, int)> flags;

  /// Where the wizard stands on the judges' tower: under the middle of his
  /// feet.
  final (int, int) wizard;

  /// Spots in the crowd where a light flashes now and then.
  final List<(int, int)> crowd;

  /// Lanterns that glow on the judges' tower.
  final List<(int, int)> lamps;
}

/// Colours of a stand's cloth: two stripes and its roof.
const _cloths = [
  (0xFF2E8C80, 0xFFF2E6C8, 0xFF1E5E58),
  (0xFFE07A2E, 0xFFFFF0D8, 0xFF9A4A1E),
  (0xFF6A4AB0, 0xFFF0C850, 0xFF3E2A70),
  (0xFF3A7ACC, 0xFFFFFFFF, 0xFF24508A),
  (0xFFB8344A, 0xFFF4E8E0, 0xFF7A1E30),
  (0xFF3E9A4E, 0xFFF2F0D0, 0xFF26663A),
];

const _skin = [0xFFF2C8A0, 0xFFD8A47A, 0xFFA8704A, 0xFF7A4E32];
const _shirts = [
  0xFFE07A2E,
  0xFF2E8C80,
  0xFF6A4AB0,
  0xFF3A7ACC,
  0xFFF0C850,
  0xFFB8344A,
  0xFFF2F0E8,
  0xFF3E9A4E,
];

const _wood = 0xFF8C5C36;
const _woodLight = 0xFFC8915A;
const _woodDark = 0xFF52311E;
const _woodDeep = 0xFF2E1A10;
const _gold = 0xFFF0C850;
const _goldDark = 0xFFB07A22;
const _teal = 0xFF23897C;
const _tealDark = 0xFF175E56;
const _cream = 0xFFF2E6C8;

/// The stands of the stadium, [height] pixels tall on the bottom edge of a
/// screen [width] pixels wide.
///
/// Tall towers of scaffolding hung with striped cloth stand behind rows of
/// seats full of spectators. Each tower has a gallery of spectators under a
/// pointed roof with a flag pole on top. In front stands the judges' tower,
/// nearer and so bigger, with a deck under a striped canopy where the
/// wizard stands. Three goal rings on white poles stand at each end of the
/// pitch, and the pitch itself is mown in stripes with chalk lines. The far
/// towers fade a little into the dusk.
StadiumStands stadiumStands({
  required int width,
  required int height,
  required int seed,
}) {
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  final pitch = math.max(14, (height * 0.15).round());
  final ground = height - pitch;
  final seats = math.max(20, (height * 0.24).round());
  final flags = <(int, int, int)>[];
  final crowd = <(int, int)>[];
  final lamps = <(int, int)>[];

  void put(int x, int y, int color) => image.put(x, y, color);
  void rect(int x, int y, int w, int h, int color) {
    for (var dy = 0; dy < h; dy++) {
      for (var dx = 0; dx < w; dx++) {
        put(x + dx, y + dy, color);
      }
    }
  }

  // The judges' tower stands in front, so no tower hides behind it.
  final judgeX = (width * 0.3).round();
  final judgeWidth = math.max(30, (width * 0.15).round());
  bool hidden(int x, int w) =>
      (x - judgeX).abs() < judgeWidth ~/ 2 + 8 + w ~/ 2;

  void tower(int x, int w, int top, int cloth, {required bool far}) {
    final (stripeA, stripeB, roofColor) = _cloths[cloth];
    final left = x - w ~/ 2;
    final right = left + w - 1;
    final roofHeight = (w * 0.9).round();
    final roofBase = top + roofHeight;
    final gallery = roofBase + 1;
    final galleryBottom = gallery + (far ? 7 : 11);
    final drapeBottom = ground - seats + 6;
    // The scaffolding: dark beams with cross braces, down to the seats.
    for (var y = galleryBottom; y < ground; y++) {
      for (final px in [left + 1, right - 1]) {
        put(px, y, 0xFF3A2418);
        put(px + (px == left + 1 ? 1 : -1), y, 0xFF2A1A12);
      }
      final span = right - left - 4;
      if (span > 0) {
        final k = (y - galleryBottom) % (span * 2);
        final bx = k < span ? left + 2 + k : right - 2 - (k - span);
        put(bx, y, 0xFF2A1A12);
      }
    }
    // Striped cloth hung from the gallery, with a scalloped hem. The folds
    // catch the glow of the sunset on their left.
    for (var y = galleryBottom; y < drapeBottom; y++) {
      for (var px = left; px <= right; px++) {
        final hem = drapeBottom - y;
        final scallop = (px - left) % 6;
        if (hem <= 3 && (scallop - 3).abs() > hem) continue;
        final stripe = ((px - left) ~/ 4).isEven ? stripeA : stripeB;
        final fold = (px - left) % 4;
        var c = _mix(stripe, 0xFF1C1030, 0.12 + (px - left) / w * 0.3);
        if (fold == 0) c = _mix(c, 0xFFFFD8B0, 0.18);
        if (fold == 3) c = _mix(c, 0xFF1C1030, 0.18);
        // Darker in the shade of the gallery.
        if (y - galleryBottom < 2) c = _mix(c, 0xFF1C1030, 0.35);
        put(px, y, c);
      }
    }
    // The gallery: spectators in the shade under the roof, a rail in
    // front and a post at each side.
    rect(left, gallery, w, galleryBottom - gallery, 0xFF1C1428);
    final heads = far ? gallery + 2 : gallery + 4;
    for (var px = left + 2; px < right - 1; px += 2) {
      final shirt = _shirts[random.nextInt(_shirts.length)];
      put(px, heads, _skin[random.nextInt(_skin.length)]);
      put(px, heads + 1, shirt);
      if (!far) put(px, heads + 2, shirt);
      if (!far && random.nextDouble() < 0.3) put(px, heads - 1, shirt);
      if (!far && random.nextDouble() < 0.15) crowd.add((px, heads));
    }
    rect(left, galleryBottom - 3, w, 1, 0xFFC8A070);
    rect(left, galleryBottom - 2, w, 2, 0xFF6A4428);
    rect(left, gallery, 2, galleryBottom - gallery, 0xFF4A3020);
    rect(right - 1, gallery, 2, galleryBottom - gallery, 0xFF4A3020);
    // A pointed roof, lit on the left, over a band of trim.
    rect(left - 2, roofBase, w + 4, 2, _mix(roofColor, 0xFF000000, 0.3));
    for (var y = top; y < roofBase; y++) {
      final k = (y - top) / roofHeight;
      final half = (k * (w / 2 + 2)).round();
      for (var px = x - half; px <= x + half; px++) {
        final edge = px == x - half || px == x + half;
        var c = px < x ? _mix(roofColor, 0xFFFFC8A0, 0.28) : roofColor;
        // Shingles in rows, offset like real ones.
        final row = (y - top) ~/ 3;
        if ((y - top) % 3 == 2 ||
            (px + row * 2) % 5 == 0 && (y - top) % 3 == 1) {
          c = _mix(c, 0xFF000000, 0.2);
        }
        put(px, y, edge ? _mix(roofColor, 0xFF000000, 0.55) : c);
      }
    }
    // The flag pole; the pennant is drawn as it flaps.
    final pole = far ? 4 : 9;
    for (var y = top - pole; y < top; y++) {
      put(x, y, 0xFF8A7A6A);
    }
    put(x, top - pole - 1, _gold);
    if (!far) flags.add((x + 1, top - pole, stripeA));
  }

  void haze(double amount) {
    for (var y = 0; y < ground - seats; y++) {
      for (var x = 0; x < width; x++) {
        final c = image.at(x, y);
        if (c != 0) image.put(x, y, _mix(c, stadiumHaze, amount));
      }
    }
  }

  // Two rows of towers: small ones far off in the haze, then tall ones
  // with pennants, spread along the stands with gaps for the sky.
  final count = math.max(5, width ~/ 44);
  final spacing = width / count;
  for (var i = 0; i <= count; i++) {
    final w = 12 + random.nextInt(5);
    final x = (i * spacing + (random.nextDouble() - 0.5) * 10).round();
    final top = (height * (0.3 + random.nextDouble() * 0.14)).round();
    if (hidden(x, w)) continue;
    tower(x, w, top, (i + seed + 3) % _cloths.length, far: true);
  }
  haze(0.3);
  for (var i = 0; i < count; i++) {
    final w = 18 + random.nextInt(9);
    final x = ((i + 0.5) * spacing + (random.nextDouble() - 0.5) * 12).round();
    final top = (height * (0.08 + random.nextDouble() * 0.24)).round();
    if (hidden(x, w)) continue;
    tower(x, w, top, (i + seed) % _cloths.length, far: false);
  }
  haze(0.12);

  // Rows of seats packed with spectators: a head over a shirt for each,
  // a wooden rail under each row, and an aisle of steps now and then. The
  // fans of each side sit together in their colours.
  final top = ground - seats;
  const aisle = 64;
  for (var y = top; y < ground; y++) {
    for (var x = 0; x < width; x++) {
      put(x, y, (y - top) % 4 == 3 ? 0xFF6A4428 : 0xFF241A2A);
    }
  }
  for (var row = 0; row * 4 < seats; row++) {
    final y = top + row * 4;
    for (var x = row % 3; x < width - 1; x += 3) {
      if ((x + 20) % aisle < 5) continue;
      if (random.nextDouble() < 0.06) continue;
      final side = x < width ~/ 2 ? 0 : 1;
      final shirt = random.nextDouble() < 0.55
          ? (side == 0 ? _teal : 0xFFE07A2E)
          : _shirts[random.nextInt(_shirts.length)];
      final skin = _skin[random.nextInt(_skin.length)];
      put(x, y, skin);
      if (random.nextDouble() < 0.4) put(x + 1, y, skin);
      if (random.nextDouble() < 0.25) put(x, y - 1, 0xFF3A2418);
      put(x, y + 1, _mix(shirt, 0xFFFFFFFF, 0.15));
      put(x + 1, y + 1, shirt);
      put(x, y + 2, shirt);
      put(x + 1, y + 2, _mix(shirt, 0xFF000000, 0.25));
      if (random.nextDouble() < 0.05) crowd.add((x, y));
      // Now and then a fan stands waving a scarf or a hand.
      if (random.nextDouble() < 0.05) {
        put(x + 2, y - 1, shirt);
        put(x + 2, y - 2, random.nextBool() ? _cream : shirt);
      }
    }
  }
  // Steps up the aisles.
  for (var x = 0; x < width; x++) {
    final k = (x + 20) % aisle;
    if (k >= 5) continue;
    for (var y = top; y < ground; y++) {
      final step = (y - top) % 4;
      put(x, y, step == 0 ? 0xFFA07850 : (step == 3 ? 0xFF4A3020 : 0xFF7A5232));
      if (k == 0 || k == 4) put(x, y, 0xFF3A2418);
    }
  }
  // Rows further back are in deeper shade.
  for (var y = top; y < ground; y++) {
    final back = 1 - (y - top) / seats;
    for (var x = 0; x < width; x++) {
      put(x, y, _mix(image.at(x, y), 0xFF1C1428, 0.1 + back * 0.3));
    }
  }
  // A painted wall in front of the seats.
  for (var x = 0; x < width; x++) {
    final panel = (x ~/ 24).isEven ? _teal : 0xFF6A4AB0;
    put(x, ground - 3, _cream);
    put(x, ground - 2, panel);
    put(x, ground - 1, _mix(panel, 0xFF000000, 0.35));
  }

  // The pitch: mown in slanted stripes, the stands' shadow along its far
  // edge, a chalk line and the centre circle.
  for (var y = ground; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final stripe = ((x + (y - ground) * 2) ~/ 12).isEven;
      var c = stripe ? 0xFF46A052 : 0xFF3C9048;
      if (y - ground < 3) c = _mix(c, 0xFF1C3018, 0.4);
      if (bayer(x, y) < 0.08) c = _mix(c, 0xFF2C7036, 0.6);
      if (hash01(x, y, seed) < 0.03) c = _mix(c, 0xFF9AE28A, 0.5);
      put(x, y, c);
    }
  }
  final chalk = ground + (pitch * 0.35).round();
  for (var x = 6; x < width - 6; x++) {
    put(x, chalk, 0xFFEFF5E8);
  }
  final cx = width / 2;
  final cy = chalk + (pitch * 0.35).round();
  final rx = width * 0.11;
  const ry = 3.2;
  for (var a = 0.0; a < math.pi * 2; a += 0.02) {
    put(
      (cx + math.cos(a) * rx).round(),
      (cy + math.sin(a) * ry).round(),
      0xFFEFF5E8,
    );
  }
  for (var y = chalk; y < height; y++) {
    put(cx.round(), y, 0xFFEFF5E8);
  }

  final wizard = _judgesTower(
    image,
    x: judgeX,
    w: judgeWidth,
    deck: ground - (height * 0.5).round(),
    ground: ground,
    lamps: lamps,
  );

  // Three goal rings on white poles at each end of the pitch.
  for (final end in [0, 1]) {
    const heights = [0.42, 0.6, 0.48];
    for (var i = 0; i < 3; i++) {
      final at = end == 0 ? 0.06 + i * 0.065 : 0.94 - (2 - i) * 0.065;
      final x = (width * at).round();
      final r = i == 1 ? 8 : 6;
      final ringY = ground - (height * heights[i]).round();
      // The pole, its shadow on the grass and a brass foot.
      for (var y = ringY + r; y < chalk + 2; y++) {
        put(x - 1, y, 0xFFF2EEE4);
        put(x, y, 0xFFC8BEB0);
        put(x + 1, y, 0xFF8A8278);
      }
      for (var k = 1; k < 6; k++) {
        put(x + 1 + k, chalk + 2 - k ~/ 3, 0xFF2C6A34);
      }
      rect(x - 2, chalk + 1, 5, 2, _goldDark);
      put(x - 2, chalk + 1, _gold);
      // The ring: gold, lit on the upper left, outlined dark.
      for (var dy = -r - 1; dy <= r + 1; dy++) {
        for (var dx = -r - 1; dx <= r + 1; dx++) {
          final d = math.sqrt(dx * dx + dy * dy);
          if (d > r + 0.6 || d < r - 1.6) {
            if (d <= r + 1.4 && d > r + 0.6 || d >= r - 2.4 && d < r - 1.6) {
              put(x + dx, ringY + dy, 0xFF3A2A10);
            }
            continue;
          }
          final lit = dx + dy < -r * 0.4;
          final dark = dx + dy > r * 0.5;
          put(
            x + dx,
            ringY + dy,
            lit ? 0xFFFFF0B0 : (dark ? _goldDark : 0xFFE8B84A),
          );
        }
      }
    }
  }
  return StadiumStands(image, flags, wizard, crowd, lamps);
}

/// The judges' tower: wooden legs braced with crossed beams, a banner with
/// a gold ring, a deck with a rail behind and a striped canopy on poles,
/// lanterns hanging from its corners. Returns where the wizard stands.
(int, int) _judgesTower(
  PixelImage image, {
  required int x,
  required int w,
  required int deck,
  required int ground,
  required List<(int, int)> lamps,
}) {
  void put(int px, int py, int color) => image.put(px, py, color);
  void rect(int px, int py, int rw, int rh, int color) {
    for (var dy = 0; dy < rh; dy++) {
      for (var dx = 0; dx < rw; dx++) {
        put(px + dx, py + dy, color);
      }
    }
  }

  final left = x - w ~/ 2;
  final right = left + w - 1;
  // Its shadow on the grass.
  for (var dx = -w ~/ 2 - 6; dx <= w ~/ 2 + 10; dx++) {
    for (var dy = 1; dy < 4; dy++) {
      final px = x + dx;
      if (bayer(px, ground + dy) < 0.6) {
        put(px, ground + dy, _mix(image.at(px, ground + dy), 0xFF10301A, 0.5));
      }
    }
  }
  // Two thick legs, lit on the left.
  for (var y = deck + 3; y < ground + 3; y++) {
    for (final leg in [left + 1, right - 3]) {
      put(leg, y, _woodLight);
      put(leg + 1, y, _wood);
      put(leg + 2, y, _woodDark);
    }
  }
  // Crossed braces in sections, a beam over each.
  final inner = left + 4;
  final span = right - 3 - inner;
  for (var top = deck + 3; top < ground - 2; top += span) {
    rect(left + 1, top, w - 2, 2, _wood);
    rect(left + 1, top + 1, w - 2, 1, _woodDark);
    for (var k = 0; k < span; k++) {
      final y = top + 2 + k;
      if (y >= ground) break;
      put(inner + k, y, _woodDark);
      put(inner + k + 1, y, _wood);
      put(right - 4 - k, y, _woodDark);
    }
  }
  // A ladder up the middle.
  final ladder = x - 2;
  for (var y = deck + 3; y < ground; y++) {
    put(ladder, y, _wood);
    put(ladder + 4, y, _wood);
    if ((y - deck) % 4 == 0) rect(ladder, y, 5, 1, _woodLight);
  }
  // The banner under the deck: teal with a gold border, a ring and a star,
  // its hem cut in points with a fringe.
  final bannerLeft = left + 5;
  final bannerRight = right - 5;
  final bannerBottom = deck + 3 + ((ground - deck) * 0.42).round();
  for (var y = deck + 3; y <= bannerBottom; y++) {
    for (var px = bannerLeft; px <= bannerRight; px++) {
      final hem = bannerBottom - y;
      final point = (px - bannerLeft) % 6;
      if (hem < 3 && (point - 3).abs() > hem) continue;
      final border =
          px == bannerLeft + 1 ||
          px == bannerRight - 1 ||
          y == deck + 5 ||
          hem == 2 && (point - 3).abs() <= 2;
      var c = border ? _gold : _teal;
      if (px == bannerLeft || px == bannerRight) c = _tealDark;
      if (!border && (px - bannerLeft) < 3) c = _mix(_teal, 0xFFFFFFFF, 0.12);
      if (!border && (bannerRight - px) < 3) c = _tealDark;
      put(px, y, c);
    }
    if (bannerBottom - y == 0) {
      for (var px = bannerLeft + 3; px <= bannerRight; px += 6) {
        put(px, y + 1, _gold);
      }
    }
  }
  final ringX = (bannerLeft + bannerRight) ~/ 2;
  final ringY = deck + 3 + (bannerBottom - deck - 3) ~/ 2;
  final ringR = math.max(3, (bannerRight - bannerLeft) ~/ 5);
  for (var dy = -ringR - 1; dy <= ringR + 1; dy++) {
    for (var dx = -ringR - 1; dx <= ringR + 1; dx++) {
      final d = math.sqrt(dx * dx + dy * dy);
      if ((d - ringR).abs() < 0.75) {
        put(ringX + dx, ringY + dy, dx + dy < 0 ? 0xFFFFF0B0 : _gold);
      }
    }
  }
  put(ringX, ringY, 0xFFFFF0B0);
  put(ringX - 1, ringY, _gold);
  put(ringX + 1, ringY, _gold);
  put(ringX, ringY - 1, _gold);
  put(ringX, ringY + 1, _gold);
  // The deck, a little wider than the legs.
  rect(left - 3, deck, w + 6, 1, _woodLight);
  rect(left - 3, deck + 1, w + 6, 1, _wood);
  rect(left - 3, deck + 2, w + 6, 1, _woodDark);
  for (var px = left - 3; px < right + 4; px += 5) {
    put(px, deck + 1, _woodDark);
  }
  // A rail along the back of the deck: the wizard stands in front of it.
  rect(left - 2, deck - 9, w + 4, 1, _woodLight);
  rect(left - 2, deck - 8, w + 4, 1, _woodDark);
  for (var px = left - 1; px < right + 2; px += 3) {
    rect(px, deck - 7, 1, 7, _wood);
  }
  // The canopy on two poles: a valance cut in scallops under a low
  // pointed roof, striped teal and cream, a gold knob on top.
  final valance = deck - 34;
  for (final pole in [left - 2, right + 1]) {
    rect(pole, valance, 2, deck - valance, _woodDark);
    put(pole, valance + 2, _wood);
  }
  for (var y = valance - 5; y <= valance; y++) {
    for (var px = left - 5; px <= right + 5; px++) {
      final stripe = ((px - left + 5) ~/ 4).isEven ? _teal : _cream;
      put(px, y, y == valance - 5 ? _tealDark : stripe);
    }
  }
  for (var px = left - 5; px <= right + 5; px++) {
    final scallop = (px - left + 5) % 4;
    if (scallop == 1 || scallop == 2) {
      final stripe = ((px - left + 5) ~/ 4).isEven ? _teal : _cream;
      put(px, valance + 1, _mix(stripe, 0xFF000000, 0.15));
    }
  }
  final roof = (w * 0.45).round();
  for (var y = 0; y < roof; y++) {
    final half = ((y + 1) / roof * (w / 2 + 6)).round();
    final py = valance - 6 - roof + y + 1;
    for (var px = x - half; px <= x + half; px++) {
      final stripe = ((px - x + 64) ~/ 4).isEven ? _teal : _cream;
      var c = px < x ? _mix(stripe, 0xFFFFD8B0, 0.18) : stripe;
      if (px == x - half || px == x + half) c = _tealDark;
      put(px, py, c);
    }
  }
  final knob = valance - 6 - roof;
  put(x, knob, _gold);
  put(x, knob - 1, 0xFFFFF0B0);
  put(x - 1, knob, _goldDark);
  put(x + 1, knob, _goldDark);
  // Lanterns hang from the corners of the canopy.
  for (final lamp in [left - 1, right]) {
    put(lamp, valance + 1, _woodDeep);
    put(lamp, valance + 2, _woodDeep);
    rect(lamp - 1, valance + 3, 3, 1, _woodDeep);
    rect(lamp - 1, valance + 4, 3, 3, 0xFFFFC04A);
    put(lamp, valance + 5, 0xFFFFF2B0);
    rect(lamp - 1, valance + 7, 3, 1, _woodDeep);
    lamps.add((lamp, valance + 5));
  }
  return (x + w ~/ 6, deck);
}

/// A crescent moon centred on ([cx], [cy]), [r] pixels in radius, in a soft
/// glow: pale gold, with a few faint seas.
void crescentMoon(PixelImage image, int cx, int cy, int r) {
  for (var dy = -r - 5; dy <= r + 5; dy++) {
    for (var dx = -r - 5; dx <= r + 5; dx++) {
      final x = cx + dx;
      final y = cy + dy;
      final d = math.sqrt(dx * dx + dy * dy);
      // The shadow: a disc a little up and to the left.
      final sx = dx + r * 0.5;
      final sy = dy + r * 0.32;
      final shade = math.sqrt(sx * sx + sy * sy);
      final lit = d <= r && shade > r * 0.92;
      if (lit) {
        final edge = shade - r * 0.92;
        var c = edge < 1.2 ? 0xFFE8C88E : 0xFFFFF2CC;
        if (d > r - 1.1) c = 0xFFFFF8E2;
        if (hash01(x ~/ 2, y ~/ 2, 5) < 0.18 && edge > 2) c = 0xFFE8D2A0;
        image.put(x, y, c);
        continue;
      }
      if (d <= r) continue;
      // The glow, in two dithered steps.
      final glow = d - r;
      if (glow > 5) continue;
      final k = glow < 2.5 ? 0.22 : 0.1;
      if (bayer(x, y) < (glow < 2.5 ? 0.75 : 0.5)) {
        image.put(x, y, _mix(image.at(x, y), 0xFFFFE6B8, k));
      }
    }
  }
}

/// Long clouds at dusk: violet on top, lit rose and gold underneath by the
/// sun that has just set. Lower clouds glow warmer.
void duskClouds(
  PixelImage image, {
  required int count,
  required int seed,
  double from = 0.15,
  double to = 0.6,
}) {
  final random = math.Random(seed);
  for (var i = 0; i < count; i++) {
    final cx = random.nextDouble() * image.width;
    final along = from + random.nextDouble() * (to - from);
    final cy = along * image.height;
    final rx = 20 + random.nextDouble() * 44;
    final ry = 2.5 + random.nextDouble() * 3;
    final warm = ((along - from) / math.max(0.01, to - from)).clamp(0.0, 1.0);
    final top = _mix(0xFF3E2768, 0xFF7A3E7E, warm);
    final mid = _mix(0xFF8A4A8E, 0xFFD0647A, warm);
    final lit = _mix(0xFFE88AA0, 0xFFFFC28A, warm);
    final rim = _mix(0xFFFFC0C8, 0xFFFFE6B0, warm);
    // Bumps along the top.
    final bumps = [
      for (var b = 0; b < 3 + random.nextInt(4); b++)
        (
          x: cx + (random.nextDouble() * 1.4 - 0.7) * rx,
          r: ry * (0.9 + random.nextDouble() * 1.1),
        ),
    ];
    for (var x = (cx - rx).floor(); x <= (cx + rx).ceil(); x++) {
      final u = (x - cx) / rx;
      if (u.abs() >= 1) continue;
      final px = x % image.width;
      var rise = ry * math.sqrt(1 - u * u) * 0.8;
      for (final bump in bumps) {
        final d = (x - bump.x).abs();
        if (d < bump.r) {
          rise = math.max(rise, ry * 0.5 + math.sqrt(bump.r * bump.r - d * d));
        }
      }
      final up = (cy - rise).round();
      final down = (cy + ry * 0.55 * math.sqrt(1 - u * u)).round();
      for (var y = up; y <= down; y++) {
        if (y < 0 || y >= image.height) continue;
        final f = (y - up) / math.max(1, down - up);
        final t = f + (bayer(px, y) - 0.5) * 0.35;
        final c = y == down ? rim : (t > 0.72 ? lit : (t > 0.4 ? mid : top));
        // Thin at the ends: some pixels let the sky through.
        if (u.abs() > 0.8 && bayer(px, y) < (u.abs() - 0.8) * 4) continue;
        image.put(px, y, c);
      }
    }
    // Wisps trailing from the ends.
    for (final side in [-1, 1]) {
      final y = (cy + ry * 0.3).round();
      final start = (cx + side * rx * 0.9).round();
      final reach = 6 + random.nextInt(14);
      for (var k = 0; k < reach; k++) {
        if (bayer(k, y) < k / reach) continue;
        image.put((start + side * k) % image.width, y, lit);
      }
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
      final color = k == 1 ? ray : _mix(ray, behind, 0.5);
      image.put(x - k, y, color);
      image.put(x + k, y, color);
      image.put(x, y - k, color);
      image.put(x, y + k, color);
    }
  }
}

/// A pennant on a pole, flapping: [frame] 0 to 2, [color] its cloth.
PixelImage pennant(int frame, int color) {
  final image = PixelImage(10, 7);
  final dark = _mix(color, 0xFF000000, 0.35);
  final light = _mix(color, 0xFFFFFFFF, 0.3);
  for (var x = 0; x < 10; x++) {
    final wave = (math.sin(x * 0.8 - frame * 2.1) * (x / 9) * 1.6).round();
    final half = 2 - x * 2 ~/ 9;
    for (var y = 3 - half; y <= 3 + half; y++) {
      final yy = (y + wave).clamp(0, 6);
      final c = y == 3 + half ? dark : (y == 3 - half ? light : color);
      image.put(x, yy, c);
    }
  }
  return image;
}

/// A rider on a flying broom, leaning into the flight to the right, cape
/// streaming behind; [frame] 0 or 1 flutters it. [robe] is the colour of
/// the robe.
PixelImage broomRider(int frame, int robe) {
  const w = 26;
  const h = 15;
  final image = PixelImage(w, h);
  const straw = 0xFFDCAE52;
  const strawDark = 0xFF9C6E2C;
  const skin = 0xFFF2C8A0;
  const hair = 0xFF4A2A18;
  final robeDark = _mix(robe, 0xFF000000, 0.4);
  final robeLight = _mix(robe, 0xFFFFFFFF, 0.25);
  // The broom: a handle along the bottom with straw at the back.
  for (var x = 4; x < w - 1; x++) {
    image.put(x, 11, _woodLight);
    image.put(x, 12, _woodDark);
  }
  image.put(w - 1, 11, _wood);
  for (var x = 0; x < 7; x++) {
    final spread = 1 + (6 - x) ~/ 2;
    for (var y = 11 - spread; y <= 12 + spread; y++) {
      image.put(x, y, (x + y).isEven ? straw : strawDark);
    }
  }
  image.put(7, 11, _gold);
  image.put(7, 12, _goldDark);
  // The rider: legs along the handle, body leaning forward, the head up.
  for (var x = 10; x < 16; x++) {
    image.put(x, 10, robeDark);
  }
  image.put(15, 11, 0xFF3A2418);
  for (var y = 4; y < 10; y++) {
    final lean = (10 - y) ~/ 2;
    for (var x = 11 + lean; x < 15 + lean; x++) {
      image.put(x, y, x == 11 + lean ? robeDark : (y < 6 ? robeLight : robe));
    }
  }
  // Arms forward to the handle.
  for (var x = 15; x < 19; x++) {
    image.put(x, 7 + (x - 15) ~/ 2, robe);
  }
  image.put(19, 10, skin);
  // Head with hair and goggles.
  for (var y = 1; y < 4; y++) {
    for (var x = 15; x < 18; x++) {
      image.put(x, y, y == 1 ? hair : skin);
    }
  }
  image.put(15, 2, hair);
  image.put(17, 2, 0xFF8FDDF5);
  // A cape streaming out behind.
  for (var i = 0; i < 7; i++) {
    final y = 4 + i ~/ 2 + (frame == 0 ? (i ~/ 3) : -(i ~/ 4));
    image.put(10 - i, y, robeDark);
    image.put(10 - i, y + 1, robe);
  }
  return image;
}

/// The wizard who holds the brooms up: a tall pointed hat with a star, a
/// long white beard and a robe sewn with stars, wand in hand. [frame] 0
/// holds the wand forward; 1 raises it to cast.
PixelImage wizardSprite(int frame) {
  const w = 16;
  const h = 26;
  final image = PixelImage(w, h);
  const robe = 0xFF2E3E9A;
  const robeLight = 0xFF4A5EC8;
  const robeDark = 0xFF1C2662;
  const beard = 0xFFF4F0E8;
  const beardShade = 0xFFC8C0B4;
  const skin = 0xFFF2C8A0;
  // The hat: a tall cone with a bent tip, a brim and a star.
  for (var y = 0; y < 9; y++) {
    final half = y ~/ 3;
    for (var x = 7 - half; x <= 8 + half; x++) {
      image.put(x + (y < 2 ? 1 : 0), y, x <= 7 ? robeLight : robe);
    }
  }
  for (var x = 3; x < 13; x++) {
    image.put(x, 9, robeDark);
  }
  image.put(7, 5, _gold);
  image.put(8, 6, _gold);
  // Face and beard.
  for (var x = 6; x < 10; x++) {
    image.put(x, 10, skin);
  }
  image.put(6, 11, 0xFF2A1A12);
  image.put(9, 11, 0xFF2A1A12);
  for (var y = 12; y < 19; y++) {
    final half = math.max(0, 2 - (y - 12) ~/ 3);
    for (var x = 6 - half; x <= 9 + half - (y > 16 ? 1 : 0); x++) {
      image.put(x, y, x > 8 ? beardShade : beard);
    }
  }
  // The robe, widening to the ground, sewn with stars.
  for (var y = 12; y < h; y++) {
    final half = 3 + (y - 12) ~/ 3;
    for (var x = 8 - half; x <= 7 + half; x++) {
      if (image.at(x, y) != 0) continue;
      image.put(x, y, x < 6 ? robeLight : (x > 10 ? robeDark : robe));
    }
  }
  for (final (x, y) in [(4, 20), (11, 17), (7, 23), (10, 24)]) {
    image.put(x, y, _gold);
  }
  // The wand arm: held forward, or raised high to cast.
  const wand = 0xFF6E4428;
  if (frame == 0) {
    for (var x = 10; x < 14; x++) {
      image.put(x, 15, robe);
    }
    image.put(14, 15, skin);
    image.put(15, 14, wand);
    image.put(15, 13, wand);
  } else {
    for (var y = 9; y < 14; y++) {
      image.put(12, y, robe);
    }
    image.put(12, 8, skin);
    image.put(13, 7, wand);
    image.put(14, 6, wand);
    image.put(15, 5, 0xFFFFF0B0);
  }
  return image;
}

/// Where the tip of the wand is in [wizardSprite] [frame].
(int, int) wandTip(int frame) => frame == 0 ? (15, 12) : (15, 5);
