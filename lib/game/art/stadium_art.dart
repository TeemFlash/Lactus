import 'dart:math' as math;

import 'island_pixels.dart' show PixelImage;
import 'noise.dart';
import 'sky_pixels.dart' show bayer;

/// Pixel art of the Wizard Stadium: the field of a flying broom sport on a
/// summer day. Wooden stands full of spectators run between towers hung
/// with chequered cloth; gold goal rings stand on tall poles over the sandy
/// ends of a striped pitch; riders in pointed hats fly over it on brooms;
/// and a wizard on the judges' tower holds the brooms up with a spell. Pure
/// Dart, in art pixels. It is an original design of a fairy-tale sport,
/// with none of any book's or film's names, emblems or colours.

/// The grass of the pitch, under the start of the climb.
const stadiumGround = [
  0xFF9AE28A,
  0xFF5CB866,
  0xFF46A052,
  0xFF388A44,
  0xFF2C7036,
  0xFF22582A,
];

/// The sky on a clear summer day, top to bottom: deep blue overhead,
/// paler towards the mountains.
const stadiumDay = [
  0xFF2A56C8,
  0xFF3161D0,
  0xFF396DD8,
  0xFF437ADF,
  0xFF4E88E5,
  0xFF5B97EB,
  0xFF6BA7F0,
  0xFF7FB7F4,
  0xFF96C8F7,
];

/// The air at the horizon, which the far mountains fade into.
const stadiumHaze = 0xFFA6D2F6;

int _mix(int a, int b, double t) {
  final k = t.clamp(0.0, 1.0);
  int channel(int shift) {
    final x = (a >> shift) & 255;
    final y = (b >> shift) & 255;
    return (x + (y - x) * k).round() & 255;
  }

  return 0xFF000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
}

/// The colours of a team of the stadium: its cloth, chequered with a
/// second colour, the tiles of its roofs and its emblem, sewn on the cloth.
class StadiumTeam {
  const StadiumTeam(this.cloth, this.check, this.roof, this.mark, this.emblem);

  final int cloth;
  final int check;
  final int roof;

  /// The colour of the emblem.
  final int mark;

  /// Five rows of five: '#' where the emblem is.
  final List<String> emblem;
}

const _star = ['..#..', '.###.', '#####', '.###.', '.#.#.'];
const _sun = ['#.#.#', '.###.', '#####', '.###.', '#.#.#'];
const _moon = ['..##.', '.##..', '.#...', '.##..', '..##.'];
const _diamond = ['..#..', '.###.', '##.##', '.###.', '..#..'];
const _ring = ['.###.', '#...#', '#...#', '#...#', '.###.'];

/// The teams whose colours hang round the stadium: teal with a gold star
/// (the stadium's own), orange with a sun, violet with a crescent, sky blue
/// with a diamond and rose with a ring.
const stadiumTeams = [
  StadiumTeam(0xFF2A9A8A, 0xFFF4EAD0, 0xFF1F6E66, 0xFFF0C850, _star),
  StadiumTeam(0xFFEA8030, 0xFFFFF2DC, 0xFFB4501C, 0xFFFFF2DC, _sun),
  StadiumTeam(0xFF7450C4, 0xFFF2CE58, 0xFF4A2E86, 0xFFF2CE58, _moon),
  StadiumTeam(0xFF4A8EE4, 0xFFFFFFFF, 0xFF2A5CB0, 0xFFFFFFFF, _diamond),
  StadiumTeam(0xFFD24C7E, 0xFFFCE8EE, 0xFF8E2C52, 0xFFFCE8EE, _ring),
];

/// The stands, the pitch and the rings, and where the moving parts go.
class StadiumStands {
  StadiumStands(this.image, this.flags, this.wizard, this.crowd, this.lamps);

  final PixelImage image;

  /// The foot of each flag on a pole, and the index of its team.
  final List<(int, int, int)> flags;

  /// Where the wizard stands on the judges' tower: under the middle of his
  /// feet.
  final (int, int) wizard;

  /// The top left of the head of every spectator who can jump up and
  /// cheer, and the colour of their skin.
  final List<(int, int, int)> crowd;

  /// Lanterns that glow on the towers and by the gates.
  final List<(int, int)> lamps;
}

const _skin = [0xFFF6D0A8, 0xFFE4B088, 0xFFB47C52, 0xFF7E5234];
const _hair = [
  0xFF3A2418,
  0xFF6A3E1E,
  0xFFE0903A,
  0xFFF0D890,
  0xFF22222E,
  0xFFC8C4C0,
];
const _hats = [0xFF4A2E86, 0xFF2A3A6A, 0xFF22222E, 0xFF1F6E66, 0xFF8E2C52];
const _shirts = [
  0xFF2A9A8A,
  0xFFEA8030,
  0xFF7450C4,
  0xFF4A8EE4,
  0xFFD24C7E,
  0xFFF4EAD0,
  0xFF8A5A34,
  0xFF5A6A8A,
  0xFFF2CE58,
];

const _woodLight = 0xFFD49A62;
const _wood = 0xFFAE7444;
const _woodMid = 0xFF8A5A34;
const _woodDark = 0xFF5E3A20;
const _woodDeep = 0xFF3A2414;
const _shadow = 0xFF2C1C14;
const _gold = 0xFFF0C850;
const _goldLight = 0xFFFFF0B0;
const _goldDark = 0xFFB07A22;
const _goldEdge = 0xFF5A3E10;
const _chalk = 0xFFF4F8EC;
const _lampGlass = 0xFFFFD060;

/// The stands of the stadium, [height] pixels tall on the bottom edge of a
/// screen [width] pixels wide.
///
/// From the back: towers hung with chequered cloth in the teams' colours,
/// each with a gallery of spectators under a pointed roof and a flag on
/// top; a walkway along the top of the stands, its picket fence lined with
/// standing spectators; rows of benches full of seated ones; and a wooden
/// wall in front, hung with banners, with two gates and lanterns. Two big
/// towers stand on the pitch itself: the judges' tower, where the wizard
/// stands under a striped canopy, and a team's tower. The scoreboard sits
/// on the wall between them. The pitch is mown in stripes, chalked with a
/// centre circle, sandy at both ends where three gold rings on gold poles
/// stand, and its front edge shows the earth under the grass.
StadiumStands stadiumStands({
  required int width,
  required int height,
  required int seed,
}) {
  final image = PixelImage(width, height);
  final random = math.Random(seed);
  final dirt = math.max(8, (height * 0.06).round());
  final pitch = math.max(18, (height * 0.13).round());
  final wall = math.max(14, (height * 0.1).round());
  final seats = math.max(18, (height * 0.17).round());
  final front = height - dirt;
  final ground = front - pitch;
  final wallTop = ground - wall;
  final walk = wallTop - seats;
  final flags = <(int, int, int)>[];
  final crowd = <(int, int, int)>[];
  final lamps = <(int, int)>[];

  void put(int x, int y, int color) => image.put(x, y, color);
  void rect(int x, int y, int w, int h, int color) {
    for (var dy = 0; dy < h; dy++) {
      for (var dx = 0; dx < w; dx++) {
        put(x + dx, y + dy, color);
      }
    }
  }

  void darken(int x, int y, double amount) {
    final c = image.at(x, y);
    if (c != 0) put(x, y, _mix(c, 0xFF000000, amount));
  }

  // A spectator, the top left of the head at ([x], [y]): hair or a pointed
  // hat, a face, and a shirt lit on its left, darker by [shade] in the
  // shadow of the walkway. Returns the colour of the skin, for the hands
  // when they cheer.
  int fan(int x, int y, {int? shirt, double shade = 0}) {
    int dim(int c) => shade > 0 ? _mix(c, 0xFF000000, shade) : c;
    final body = shirt ?? _shirts[random.nextInt(_shirts.length)];
    final skin = dim(_skin[random.nextInt(_skin.length)]);
    final hair = dim(_hair[random.nextInt(_hair.length)]);
    put(x, y, hair);
    put(x + 1, y, hair);
    put(x + 2, y, hair);
    put(x, y + 1, random.nextDouble() < 0.4 ? hair : skin);
    put(x + 1, y + 1, skin);
    put(x + 2, y + 1, skin);
    if (random.nextDouble() < 0.25) {
      final hat = dim(_hats[random.nextInt(_hats.length)]);
      put(x - 1, y, hat);
      put(x, y, hat);
      put(x + 1, y, hat);
      put(x + 2, y, hat);
      put(x + 3, y, hat);
      put(x + 1, y - 1, hat);
      put(x + 2, y - 1, hat);
      put(x + 2, y - 2, hat);
      put(x + 3, y - 3, hat);
    }
    put(x, y + 2, dim(_mix(body, 0xFFFFFFFF, 0.2)));
    put(x + 1, y + 2, dim(body));
    put(x + 2, y + 2, dim(_mix(body, 0xFF000000, 0.25)));
    put(x, y + 3, dim(body));
    put(x + 1, y + 3, dim(body));
    put(x + 2, y + 3, dim(_mix(body, 0xFF000000, 0.3)));
    return skin;
  }

  // A lantern hanging at ([x], [y]), its glass under it.
  void lantern(int x, int y) {
    put(x, y, _woodDeep);
    rect(x - 1, y + 1, 3, 1, _woodDeep);
    rect(x - 1, y + 2, 3, 3, _lampGlass);
    put(x, y + 3, 0xFFFFF4C0);
    put(x + 1, y + 4, 0xFFE89A30);
    rect(x - 1, y + 5, 3, 1, _woodDeep);
    lamps.add((x, y + 3));
  }

  // An emblem of [team] five pixels square, its top left at ([x], [y]).
  void emblem(StadiumTeam team, int x, int y, {double shade = 0}) {
    for (var row = 0; row < 5; row++) {
      for (var col = 0; col < 5; col++) {
        if (team.emblem[row][col] == '#') {
          put(x + col, y + row, _mix(team.mark, 0xFF000000, shade));
        }
      }
    }
  }

  // Chequered cloth of [team] over a rectangle, in squares of [cell]
  // pixels, an emblem on some, lit on the left and shaded on the right.
  void cloth(StadiumTeam team, int left, int top, int w, int h, int cell) {
    for (var y = top; y < top + h; y++) {
      for (var x = left; x < left + w; x++) {
        final cx = (x - left) ~/ cell;
        final cy = (y - top) ~/ cell;
        var c = (cx + cy).isEven ? team.cloth : team.check;
        final u = (x - left) / math.max(1, w - 1);
        if (x == left) {
          c = _mix(c, 0xFFFFFFFF, 0.2);
        } else if (u > 0.7) {
          c = _mix(c, 0xFF000000, (u - 0.7) * 0.6);
        }
        put(x, y, c);
      }
    }
    if (cell < 7) return;
    for (var cy = 0; cy * cell < h - cell + 1; cy++) {
      for (var cx = 0; cx * cell < w - cell + 1; cx++) {
        if ((cx + cy).isOdd || cy.isOdd) continue;
        final u = (cx * cell) / math.max(1, w - 1);
        emblem(
          team,
          left + cx * cell + (cell - 5) ~/ 2,
          top + cy * cell + (cell - 5) ~/ 2,
          shade: u > 0.6 ? 0.2 : 0,
        );
      }
    }
  }

  // A pointed roof from [top] down to [base], [half] pixels to each side
  // at its eave: tiles in rows, lit on the left, edged dark.
  void roof(StadiumTeam team, int x, int top, int base, int half) {
    final lit = _mix(team.roof, 0xFFFFFFFF, 0.28);
    final dark = _mix(team.roof, 0xFF000000, 0.5);
    for (var y = top; y <= base; y++) {
      final k = (y - top) / math.max(1, base - top);
      final h = (k * half).round();
      for (var px = x - h; px <= x + h; px++) {
        var c = px < x ? lit : team.roof;
        final row = (y - top) ~/ 3;
        if ((y - top) % 3 == 2 ||
            (px + row * 2) % 4 == 0 && (y - top) % 3 == 1) {
          c = _mix(c, 0xFF000000, 0.22);
        }
        if (px == x - h || px == x + h) c = dark;
        put(px, y, c);
      }
    }
    // The eave: a dark edge and a trim of the second colour.
    rect(x - half, base + 1, half * 2 + 1, 1, dark);
    rect(x - half + 1, base + 2, half * 2 - 1, 1, team.check);
  }

  // A tower of [team] centred on [x], [w] wide, from the tip of its roof
  // at [top] down to [bottom]: a flag on a pole, a pointed roof, a gallery
  // of spectators with a lantern and chequered cloth below.
  void tower(
    int teamIndex,
    int x,
    int w,
    int top,
    int bottom, {
    required int cell,
  }) {
    final team = stadiumTeams[teamIndex];
    final left = x - w ~/ 2;
    final right = left + w - 1;
    final half = w ~/ 2 + 2;
    final roofBase = top + (w * 0.8).round();
    final galleryTop = roofBase + 3;
    final galleryHeight = w >= 22 ? 11 : 8;
    final galleryBottom = galleryTop + galleryHeight;
    // The cloth, then the gallery over it. Beams of the frame cross tall
    // cloth, and a tower on the pitch stands on a wooden plinth.
    cloth(team, left, galleryBottom + 2, w, bottom - galleryBottom - 2, cell);
    if (cell >= 6) {
      for (
        var y = galleryBottom + 2 + cell * 5;
        y < bottom - 8;
        y += cell * 5
      ) {
        rect(left - 1, y, w + 2, 1, _woodLight);
        rect(left - 1, y + 1, w + 2, 1, _woodDark);
      }
    }
    if (bottom > ground) {
      for (var y = bottom - 7; y < bottom; y++) {
        for (var px = left - 1; px <= right + 1; px++) {
          final k = (px - left + 1) % 4;
          var c = k == 0 ? _wood : (k == 3 ? _woodDark : _woodMid);
          if (y == bottom - 7) c = _woodLight;
          put(px, y, c);
        }
      }
    }
    rect(left, galleryTop, w, galleryHeight, _shadow);
    rect(left + 2, galleryTop, w - 4, 2, 0xFF3E2A1C);
    final heads = galleryTop + galleryHeight - 7;
    for (var px = left + 2; px < right - 2; px += 4) {
      if (random.nextDouble() < 0.15) continue;
      fan(px, heads);
    }
    // The rail and balusters in front of them, posts at the sides.
    rect(left, galleryBottom - 4, w, 1, _woodLight);
    rect(left, galleryBottom - 3, w, 1, _woodMid);
    for (var px = left + 1; px < right; px += 2) {
      rect(px, galleryBottom - 2, 1, 2, _wood);
    }
    rect(left, galleryTop, 2, galleryHeight, _wood);
    rect(left, galleryTop, 1, galleryHeight, _woodLight);
    rect(right - 1, galleryTop, 2, galleryHeight, _woodDark);
    // The floor of the gallery.
    rect(left - 1, galleryBottom, w + 2, 1, _woodLight);
    rect(left - 1, galleryBottom + 1, w + 2, 1, _woodDark);
    roof(team, x, top, roofBase, half);
    lantern(right - 4, galleryTop);
    // The flag pole; the flag is drawn as it flaps.
    final pole = w >= 22 ? 10 : 7;
    for (var y = top - pole; y < top; y++) {
      put(x, y, 0xFF8A7A6A);
    }
    put(x, top - pole - 1, _gold);
    flags.add((x + 1, top - pole, teamIndex));
  }

  final cx = width ~/ 2;
  final judgeX = (width * 0.37).round();
  final rivalX = (width * 0.64).round();

  // 1. The far towers behind the stands.
  tower(3, (width * 0.2).round(), 18, (height * 0.25).round(), walk, cell: 5);
  tower(4, (width * 0.82).round(), 18, (height * 0.27).round(), walk, cell: 5);

  // 2. The walkway along the top of the stands: spectators standing at its
  // picket fence, the floor on a beam, and posts with braces under it.
  for (var x = 0; x < width - 2; x += 4) {
    if (random.nextDouble() < 0.18) continue;
    final y = walk - 11 + (random.nextDouble() < 0.3 ? 1 : 0);
    final fx = x + random.nextInt(2);
    crowd.add((fx, y, fan(fx, y)));
  }
  for (var x = 0; x < width; x++) {
    for (var y = walk - 5; y < walk; y++) {
      if (image.at(x, y) == 0) put(x, y, _shadow);
    }
    if (x % 3 == 0) {
      put(x, walk - 9, _woodMid);
      for (var y = walk - 8; y < walk; y++) {
        put(x, y, y < walk - 5 ? _woodLight : _wood);
      }
    }
    put(x, walk - 7, _woodLight);
    put(x, walk - 3, _wood);
    put(x, walk, _woodLight);
    put(x, walk + 1, _woodMid);
    put(x, walk + 2, _woodDark);
  }

  // 3. Rows of benches below, with seated spectators, an aisle of steps
  // now and then, and a fence along the front over the wall. Each row is
  // the board behind the seat, the seat and its shadow; the rows under
  // the walkway are in its shade.
  final rowsTop = walk + 3;
  const rowHeight = 7;
  for (var y = rowsTop; y < wallTop; y++) {
    final k = (y - rowsTop) % rowHeight;
    for (var x = 0; x < width; x++) {
      var c = k == 4
          ? _woodLight
          : (k == 5 ? _wood : (k == 6 ? _woodDeep : _woodMid));
      if (k < 4 && x % 9 == 0) c = _woodDark;
      put(x, y, c);
    }
  }
  const aisle = 66;
  bool inAisle(int x) => (x + 30) % aisle < 8;
  for (var x = 0; x < width; x++) {
    final k = (x + 30) % aisle;
    if (k < 1 || k > 6) continue;
    for (var y = rowsTop; y < wallTop; y++) {
      final step = (y - rowsTop) % 3;
      var c = step == 0 ? _woodLight : (step == 1 ? _wood : _woodMid);
      if (k == 1 || k == 6) c = _woodDark;
      put(x, y, c);
    }
  }
  double shadeAt(int y) => 0.45 * (1 - (y - rowsTop) / 8).clamp(0.0, 1.0);
  for (var y = rowsTop; y < wallTop; y++) {
    final shade = shadeAt(y);
    if (shade <= 0) continue;
    for (var x = 0; x < width; x++) {
      darken(x, y, shade);
    }
  }
  for (var row = 0; rowsTop + row * rowHeight + 5 < wallTop; row++) {
    final y = rowsTop + row * rowHeight;
    final shade = shadeAt(y + 2);
    for (var x = 1 + (row % 2) * 2; x < width - 2; x += 5) {
      if (inAisle(x) || inAisle(x + 2)) continue;
      if (random.nextDouble() < 0.22) continue;
      crowd.add((x, y, fan(x, y, shade: shade)));
      // Legs over the front of the seat.
      final legs = _mix(
        random.nextBool() ? 0xFF3A3446 : 0xFF5A3A24,
        0xFF000000,
        shade,
      );
      put(x, y + 4, legs);
      put(x + 1, y + 4, legs);
      put(x + 2, y + 4, legs);
      put(x, y + 5, 0xFF22202A);
      put(x + 2, y + 5, 0xFF22202A);
    }
  }
  // The fence along the front of the stands.
  for (var x = 0; x < width; x++) {
    put(x, wallTop - 5, _woodLight);
    put(x, wallTop - 4, _woodMid);
    if (x % 4 == 0) {
      for (var y = wallTop - 3; y < wallTop; y++) {
        put(x, y, _wood);
      }
      put(x, wallTop - 6, _woodMid);
    }
  }
  // Posts under the walkway, each with two braces.
  for (var x = 14; x < width; x += 40) {
    rect(x, walk + 3, 2, wallTop - walk - 3, _woodMid);
    rect(x, walk + 3, 1, wallTop - walk - 3, _wood);
    for (var k = 0; k < 5; k++) {
      put(x - 1 - k, walk + 7 - k, _woodMid);
      put(x + 2 + k, walk + 7 - k, _woodMid);
    }
  }

  // 4. The corner towers, tall, in front of the stands.
  tower(2, 9, 24, (height * 0.05).round(), wallTop, cell: 6);
  tower(2, width - 10, 24, (height * 0.07).round(), wallTop, cell: 6);

  // 5. The wall in front: upright planks under a rail, a batten across
  // them, banners in the teams' colours and two gates with lanterns.
  for (var y = wallTop; y < ground; y++) {
    for (var x = 0; x < width; x++) {
      final plank = x ~/ 4;
      final k = x % 4;
      var c = k == 0 ? _wood : (k == 3 ? _woodDeep : _woodMid);
      if (k == 1 && hash01(plank, 3, seed) < 0.5) c = _wood;
      if (k != 3 && hash01(plank, y ~/ 5, seed + 1) < 0.06) c = _woodDark;
      put(x, y, c);
    }
  }
  for (var x = 0; x < width; x++) {
    put(x, wallTop, _woodLight);
    put(x, wallTop + 1, _wood);
    put(x, wallTop + 2, _woodDeep);
    final batten = wallTop + wall * 3 ~/ 5;
    put(x, batten, _wood);
    put(x, batten + 1, _woodDark);
    if (x % 4 == 1) put(x, batten, _woodDeep);
    darken(x, ground - 1, 0.35);
    darken(x, ground - 2, 0.15);
  }
  final gates = [(width * 0.25).round(), (width * 0.75).round()];
  for (final gx in gates) {
    final gateTop = wallTop + 5;
    for (var y = gateTop; y < ground; y++) {
      for (var x = gx - 5; x <= gx + 5; x++) {
        final edge = x == gx - 5 || x == gx + 5 || y == gateTop;
        if (y == gateTop && (x - gx).abs() > 3) continue;
        if (y == gateTop + 1 && (x - gx).abs() > 4) continue;
        put(x, y, edge ? _woodLight : 0xFF1E120C);
      }
    }
    for (var y = gateTop + 2; y < ground; y++) {
      put(gx, y, 0xFF2E1E14);
    }
    lantern(gx - 8, wallTop + 3);
    lantern(gx + 8, wallTop + 3);
  }
  var team = seed;
  for (var bx = 4; bx < width - 8; bx += 20) {
    final mid = bx + 4;
    if (gates.any((g) => (mid - g).abs() < 15)) continue;
    if ((mid - cx).abs() < 18) continue;
    final t = stadiumTeams[team++ % stadiumTeams.length];
    final top = wallTop + 3;
    final long = wall - 5;
    for (var y = top; y < top + long; y++) {
      for (var x = bx; x < bx + 9; x++) {
        final tip = top + long - 1 - y;
        // A swallowtail cut at the bottom.
        if (tip < 3 && (x - mid).abs() < 3 - tip) continue;
        var c = t.cloth;
        if (y == top || y == top + 1 && (x == bx || x == bx + 8)) c = t.check;
        if (x == bx) c = _mix(t.cloth, 0xFFFFFFFF, 0.22);
        if (x == bx + 8) c = _mix(t.cloth, 0xFF000000, 0.25);
        put(x, y, c);
      }
    }
    rect(bx - 1, top - 1, 11, 1, _woodDeep);
    put(bx - 1, top - 2, _gold);
    put(bx + 9, top - 2, _gold);
    emblem(t, bx + 2, top + (long - 7) ~/ 2);
  }

  // 6. The pitch: mown in stripes, chalked, with sand at both ends.
  final midY = (ground + front) / 2;
  for (var y = ground; y < front; y++) {
    for (var x = 0; x < width; x++) {
      final band = ((x - cx) / 15).floor();
      var c = band.isEven ? 0xFF62BC4E : 0xFF52A844;
      final n = hash01(x, y, seed + 2);
      if (n < 0.05) c = 0xFF7ACC5C;
      if (n > 0.96) c = 0xFF3E9038;
      if (y - ground < 2) c = _mix(c, 0xFF1E3E1A, y == ground ? 0.4 : 0.2);
      put(x, y, c);
    }
  }
  // The sand at each end, under the rings.
  final sandRx = width * 0.24;
  final sandRy = pitch * 0.46;
  for (final end in [0, 1]) {
    final sx = end == 0 ? -2.0 : width + 1.0;
    for (var y = ground + 1; y < front; y++) {
      for (var x = 0; x < width; x++) {
        final u = (x - sx) / sandRx;
        final v = (y - midY) / sandRy;
        final d = u * u + v * v;
        if (d > 1.06) continue;
        if (d > 1) {
          put(x, y, _chalk);
          continue;
        }
        var c = 0xFFE8D29C;
        if (bayer(x, y) < 0.25 && d < 0.7) c = 0xFFF2E0B0;
        if (d > 0.88) c = 0xFFD8BE88;
        if (hash01(x, y, seed + 3) < 0.07) c = 0xFFC8AA74;
        put(x, y, c);
      }
    }
  }
  // The chalk: a line round the pitch, the halfway line and the circle.
  for (var x = 4; x < width - 4; x++) {
    if (image.at(x, ground + 2) != 0xFFE8D29C) put(x, ground + 2, _chalk);
    put(x, front - 3, _chalk);
  }
  for (var y = ground + 2; y <= front - 3; y++) {
    put(cx, y, _chalk);
  }
  final circleRx = width * 0.085;
  final circleRy = pitch * 0.3;
  for (var a = 0.0; a < math.pi * 2; a += 0.01) {
    put(
      (cx + math.cos(a) * circleRx).round(),
      (midY + math.sin(a) * circleRy).round(),
      _chalk,
    );
  }
  rect(cx - 1, midY.round(), 3, 1, _chalk);
  // Little flowers in the grass along the front.
  for (var i = 0; i < width ~/ 14; i++) {
    final x = random.nextInt(width);
    final y = front - 2 - random.nextInt(4);
    final c = image.at(x, y);
    if (c == 0xFFE8D29C || c == _chalk) continue;
    put(x, y, random.nextBool() ? 0xFFFFE04A : 0xFFFFFFFF);
  }

  // 7. The earth under the pitch, the grass hanging over its edge, with
  // clods, stones and roots, darker deeper down.
  for (var y = front; y < height; y++) {
    final deep = (y - front) / math.max(1, dirt - 1);
    for (var x = 0; x < width; x++) {
      final n = smoothNoise(x / 3, y / 2, period: 4096, seed: seed + 4);
      var c = deep < 0.3
          ? 0xFF8A5E3A
          : (deep < 0.6 ? 0xFF6E4A2E : (deep < 0.85 ? 0xFF563820 : 0xFF3E2816));
      if (n > 0.66) c = _mix(c, 0xFFB07E50, 0.35);
      if (n < 0.28) c = _mix(c, 0xFF000000, 0.2);
      put(x, y, c);
    }
  }
  for (var x = 0; x < width; x++) {
    put(x, front, 0xFF3E9038);
    final hang = hash01(x ~/ 2, seed, 6);
    if (hang < 0.5) put(x, front + 1, 0xFF4AA444);
    if (hang < 0.18) put(x, front + 2, 0xFF3E9038);
    if (hash01(x, seed, 7) < 0.03) {
      rect(
        x,
        front + 4 + random.nextInt(math.max(1, dirt - 7)),
        2,
        1,
        0xFF9A948A,
      );
    }
  }
  for (var i = 0; i < width ~/ 30; i++) {
    var x = random.nextInt(width);
    final long = 3 + random.nextInt(4);
    for (var k = 0; k < long; k++) {
      if (k % 2 == 1) x += random.nextBool() ? 1 : -1;
      put(x, front + 2 + k, 0xFF3A2414);
    }
  }

  // 8. The two towers on the pitch: the judges' tower and a team's tower,
  // each casting a shadow on the grass.
  void shadowAt(int x, int w) {
    for (var dx = -w ~/ 2; dx <= w ~/ 2 + 8; dx++) {
      for (var dy = 1; dy < 4; dy++) {
        final px = x + dx;
        if (bayer(px, ground + dy) < 0.6) darken(px, ground + 2 + dy, 0.35);
      }
    }
  }

  shadowAt(rivalX, 26);
  tower(1, rivalX, 26, (height * 0.16).round(), ground + 4, cell: 7);
  shadowAt(judgeX, 26);
  final wizard = _judgesTower(
    image,
    x: judgeX,
    w: 26,
    deck: (height * 0.33).round(),
    bottom: ground + 4,
    cloth: (left, top, w, h) => cloth(stadiumTeams[0], left, top, w, h, 7),
    lantern: lantern,
    flags: flags,
  );

  // 9. The scoreboard on the wall between them.
  _scoreboard(image, cx, wallTop);

  // 10. Three gold rings on gold poles at each end, standing in the sand.
  for (final end in [0, 1]) {
    const lift = [0.2, 0.3, 0.24];
    for (var i = 0; i < 3; i++) {
      final at = 0.065 + i * 0.058;
      final x = (end == 0 ? width * at : width - 1 - width * at).round();
      final r = i == 1 ? 8 : 7;
      final foot = (midY + 3 + (i == 1 ? -2 : 0)).round();
      final ringY = ground - (height * lift[i]).round();
      for (var y = ringY + r + 1; y < foot; y++) {
        put(x - 1, y, 0xFFFFE6A0);
        put(x, y, 0xFFE0AA40);
        put(x + 1, y, 0xFF9A6A1C);
      }
      for (var k = 2; k < 7; k++) {
        darken(x + k, foot - k ~/ 3, 0.25);
      }
      rect(x - 2, foot - 1, 5, 2, _goldDark);
      rect(x - 2, foot - 1, 2, 1, _gold);
      for (var dy = -r - 2; dy <= r + 2; dy++) {
        for (var dx = -r - 2; dx <= r + 2; dx++) {
          final d = math.sqrt(dx * dx + dy * dy);
          final ring = d <= r + 0.5 && d >= r - 1.5;
          final edge =
              !ring &&
              (d <= r + 1.4 && d > r + 0.5 || d >= r - 2.4 && d < r - 1.5);
          if (edge) {
            put(x + dx, ringY + dy, _goldEdge);
          } else if (ring) {
            final lit = dx + dy < -r * 0.4;
            final dark = dx + dy > r * 0.5;
            put(
              x + dx,
              ringY + dy,
              lit ? _goldLight : (dark ? _goldDark : 0xFFE8B84A),
            );
          }
        }
      }
    }
  }
  // Only spectators still in sight can cheer: towers, rings and posts
  // hide some of them.
  crowd.retainWhere((fan) => image.at(fan.$1 + 1, fan.$2 + 1) == fan.$3);
  return StadiumStands(image, flags, wizard, crowd, lamps);
}

/// The judges' tower: chequered cloth of the stadium's own team up to a
/// deck with a rail at the back, and over it a striped canopy on posts
/// with a pointed roof, a flag and lanterns at its corners. Returns where
/// the wizard stands.
(int, int) _judgesTower(
  PixelImage image, {
  required int x,
  required int w,
  required int deck,
  required int bottom,
  required void Function(int left, int top, int w, int h) cloth,
  required void Function(int x, int y) lantern,
  required List<(int, int, int)> flags,
}) {
  void put(int px, int py, int color) => image.put(px, py, color);
  void rect(int px, int py, int rw, int rh, int color) {
    for (var dy = 0; dy < rh; dy++) {
      for (var dx = 0; dx < rw; dx++) {
        put(px + dx, py + dy, color);
      }
    }
  }

  const teal = 0xFF2A9A8A;
  const tealDark = 0xFF1F6E66;
  const cream = 0xFFF4EAD0;
  final left = x - w ~/ 2;
  final right = left + w - 1;
  cloth(left, deck + 3, w, bottom - deck - 3);
  // Beams of the frame across the cloth, and a wooden plinth.
  for (var y = deck + 3 + 35; y < bottom - 8; y += 35) {
    rect(left - 1, y, w + 2, 1, _woodLight);
    rect(left - 1, y + 1, w + 2, 1, _woodDark);
  }
  for (var y = bottom - 7; y < bottom; y++) {
    for (var px = left - 1; px <= right + 1; px++) {
      final k = (px - left + 1) % 4;
      var c = k == 0 ? _wood : (k == 3 ? _woodDark : _woodMid);
      if (y == bottom - 7) c = _woodLight;
      put(px, y, c);
    }
  }
  // The deck, a little wider than the tower, on brackets.
  rect(left - 3, deck, w + 6, 1, _woodLight);
  rect(left - 3, deck + 1, w + 6, 1, _wood);
  rect(left - 3, deck + 2, w + 6, 1, _woodDark);
  for (var px = left - 3; px < right + 4; px += 5) {
    put(px, deck + 1, _woodDark);
  }
  for (final bx in [left - 2, right + 2]) {
    put(bx, deck + 3, _woodDark);
    put(bx + (bx < x ? 1 : -1), deck + 4, _woodDark);
  }
  // A rail along the back of the deck: the wizard stands in front of it.
  rect(left - 2, deck - 9, w + 4, 1, _woodLight);
  rect(left - 2, deck - 8, w + 4, 1, _woodDark);
  for (var px = left - 1; px < right + 2; px += 3) {
    rect(px, deck - 7, 1, 7, _wood);
  }
  // The canopy on two posts: a valance cut in scallops under a low
  // pointed roof, striped teal and cream, with a flag on top.
  final valance = deck - 30;
  for (final pole in [left - 2, right + 1]) {
    rect(pole, valance, 2, deck - valance, _woodDark);
    put(pole, valance + 2, _wood);
  }
  for (var y = valance - 5; y <= valance; y++) {
    for (var px = left - 5; px <= right + 5; px++) {
      final stripe = ((px - left + 5) ~/ 4).isEven ? teal : cream;
      put(px, y, y == valance - 5 ? tealDark : stripe);
    }
  }
  for (var px = left - 5; px <= right + 5; px++) {
    final scallop = (px - left + 5) % 4;
    if (scallop == 1 || scallop == 2) {
      final stripe = ((px - left + 5) ~/ 4).isEven ? teal : cream;
      put(px, valance + 1, _mix(stripe, 0xFF000000, 0.15));
    }
  }
  final roof = (w * 0.5).round();
  for (var y = 0; y < roof; y++) {
    final half = ((y + 1) / roof * (w / 2 + 6)).round();
    final py = valance - 6 - roof + y + 1;
    for (var px = x - half; px <= x + half; px++) {
      final stripe = ((px - x + 64) ~/ 4).isEven ? teal : cream;
      var c = px < x ? _mix(stripe, 0xFFFFFFFF, 0.15) : stripe;
      if (px == x - half || px == x + half) c = tealDark;
      put(px, py, c);
    }
  }
  final knob = valance - 6 - roof;
  for (var y = knob - 8; y <= knob; y++) {
    put(x, y, 0xFF8A7A6A);
  }
  put(x, knob - 9, _gold);
  flags.add((x + 1, knob - 8, 0));
  lantern(left - 1, valance + 1);
  lantern(right, valance + 1);
  return (x + w ~/ 6, deck);
}

/// The scoreboard: a wooden hut on the wall, [cx] its middle and [wallTop]
/// the rail it stands on, with a slate board showing both teams' points
/// and a little gable roof.
void _scoreboard(PixelImage image, int cx, int wallTop) {
  void put(int px, int py, int color) => image.put(px, py, color);
  const digits = {
    '0': ['###', '#.#', '#.#', '#.#', '###'],
    '1': ['.#.', '##.', '.#.', '.#.', '###'],
    '2': ['###', '..#', '###', '#..', '###'],
    '4': ['#.#', '#.#', '###', '..#', '..#'],
    '7': ['###', '..#', '.#.', '.#.', '.#.'],
  };
  final left = cx - 12;
  final right = cx + 11;
  final top = wallTop - 14;
  for (var y = top; y < wallTop + 1; y++) {
    for (var x = left; x <= right; x++) {
      final k = (x - left) % 3;
      put(x, y, k == 0 ? _wood : (k == 2 ? _woodDark : _woodMid));
    }
  }
  // The board, framed.
  for (var y = top + 2; y < top + 11; y++) {
    for (var x = left + 2; x <= right - 2; x++) {
      final frame =
          y == top + 2 || y == top + 10 || x == left + 2 || x == right - 2;
      put(x, y, frame ? _woodDeep : 0xFF263038);
    }
  }
  void number(String text, int x, int y, int color) {
    for (var i = 0; i < text.length; i++) {
      final glyph = digits[text[i]]!;
      for (var row = 0; row < 5; row++) {
        for (var col = 0; col < 3; col++) {
          if (glyph[row][col] == '#') put(x + i * 4 + col, y + row, color);
        }
      }
    }
  }

  number('12', left + 4, top + 4, 0xFF8AF0DC);
  put(cx, top + 5, 0xFFF4EAD0);
  put(cx, top + 7, 0xFFF4EAD0);
  number('07', cx + 2, top + 4, 0xFFFFB870);
  // The roof: two slopes of shingles over the hut.
  final ridge = top - 7;
  for (var y = ridge; y < top; y++) {
    final half = (y - ridge) * 2 + 2;
    for (var x = cx - half; x <= cx + half; x++) {
      if (x < left - 2 || x > right + 2) continue;
      var c = x < cx ? _woodLight : _wood;
      if ((y - ridge) % 2 == 1) c = _mix(c, 0xFF000000, 0.2);
      if ((x - cx).abs() >= half - 1) c = _woodDeep;
      put(x, y, c);
    }
  }
  for (var x = left - 2; x <= right + 2; x++) {
    put(x, top, _woodDeep);
  }
  for (var y = ridge - 6; y < ridge; y++) {
    put(cx, y, 0xFF8A7A6A);
  }
  for (var k = 0; k < 4; k++) {
    put(cx + 1 + k, ridge - 6 + k ~/ 2, 0xFFEA8030);
    put(cx + 1 + k, ridge - 5 + k ~/ 2, k < 3 ? 0xFFEA8030 : 0xFFB4501C);
  }
}

/// A two-coloured flag on a pole, flapping, with a forked end: [frame] 0
/// to 2; [color] on top and [trim] below.
PixelImage pennant(int frame, int color, int trim) {
  final image = PixelImage(12, 9);
  final light = _mix(color, 0xFFFFFFFF, 0.25);
  final dark = _mix(trim, 0xFF000000, 0.3);
  for (var x = 0; x < 12; x++) {
    final wave = (math.sin(x * 0.75 - frame * 2.1) * (x / 11) * 1.6).round();
    for (var y = 0; y < 6; y++) {
      // The fork at the free end.
      if (x >= 9 && (y == 2 || y == 3) && x - 9 >= (y == 2 ? 1 : 0)) {
        continue;
      }
      if (x == 11 && (y == 1 || y == 4)) continue;
      final c = y == 0 ? light : (y < 3 ? color : (y == 5 ? dark : trim));
      image.put(x, (y + 1 + wave).clamp(0, 8), c);
    }
  }
  return image;
}

/// A rider on a flying broom, leaning into the flight to the right: a
/// pointed hat with a wide brim, a scarf and a cape streaming behind, the
/// straw of the broom at the back. [frame] 0 or 1 flutters the cape and
/// the scarf.
PixelImage broomRider(
  int frame, {
  required int robe,
  required int hat,
  required int scarf,
  required int hair,
}) {
  const w = 28;
  const h = 18;
  final image = PixelImage(w, h);
  void put(int x, int y, int c) => image.put(x, y, c);
  const straw = 0xFFDCAE52;
  const strawDark = 0xFF9C6E2C;
  const skin = 0xFFF2C8A0;
  final robeDark = _mix(robe, 0xFF000000, 0.4);
  final robeLight = _mix(robe, 0xFFFFFFFF, 0.25);
  final hatLight = _mix(hat, 0xFFFFFFFF, 0.25);
  final hatDark = _mix(hat, 0xFF000000, 0.4);
  // The broom: a handle along the bottom with straw at the back.
  for (var x = 6; x < w; x++) {
    put(x, 13, _woodLight);
    put(x, 14, _woodDark);
  }
  put(w - 1, 13, _wood);
  for (var x = 0; x < 8; x++) {
    final spread = 1 + (7 - x) ~/ 2;
    for (var y = 13 - spread; y <= 14 + spread; y++) {
      put(x, y, (x + y).isEven ? straw : strawDark);
    }
  }
  put(8, 13, _gold);
  put(8, 14, _goldDark);
  // The cape, streaming out behind from the shoulders.
  for (var i = 0; i < 8; i++) {
    final y = 8 + i ~/ 3 + (frame == 0 ? (i ~/ 3) % 2 : -((i ~/ 4) % 2));
    put(11 - i, y, robeDark);
    put(11 - i, y + 1, robe);
    if (i < 5) put(11 - i, y + 2, robeDark);
  }
  // Legs along the handle and a boot.
  for (var x = 11; x < 19; x++) {
    put(x, 12, robeDark);
  }
  put(19, 12, 0xFF3A2418);
  put(19, 11, 0xFF3A2418);
  // The body, leaning forward.
  for (var y = 7; y < 12; y++) {
    final lean = (12 - y) ~/ 2;
    for (var x = 11 + lean; x < 16 + lean; x++) {
      put(x, y, x == 11 + lean ? robeDark : (y < 9 ? robeLight : robe));
    }
  }
  // Arms forward to the handle.
  for (var x = 16; x < 21; x++) {
    put(x, 9 + (x - 16) ~/ 2, robe);
  }
  put(21, 12, skin);
  // The head, with hair falling back under the hat.
  for (var y = 5; y < 7; y++) {
    for (var x = 15; x < 19; x++) {
      put(x, y, skin);
    }
  }
  put(14, 5, hair);
  put(14, 6, hair);
  put(13, 7, hair);
  put(18, 6, 0xFF3A2418);
  // A scarf at the neck, its end flying back.
  for (var x = 14; x < 19; x++) {
    put(x, 7, scarf);
  }
  for (var i = 0; i < 4; i++) {
    put(13 - i, 7 + (frame == 0 ? i % 2 : (i + 1) % 2), scarf);
  }
  // The pointed hat: a wide brim and a tall crown bent back at its tip.
  for (var x = 12; x < 22; x++) {
    put(x, 4, x == 12 || x == 21 ? hatDark : hat);
  }
  for (var x = 14; x < 19; x++) {
    put(x, 3, x < 16 ? hatLight : hat);
  }
  for (var x = 14; x < 18; x++) {
    put(x, 2, x < 15 ? hatLight : hat);
  }
  put(14, 1, hatLight);
  put(15, 1, hat);
  put(13, 0, hat);
  put(14, 0, hatDark);
  put(16, 3, _gold);
  return image;
}

/// The wizard who holds the brooms up: a tall pointed hat with a star, a
/// long white beard and a robe sewn with stars, wand in hand. [frame] 0
/// holds the wand forward; 1 raises it to cast.
PixelImage wizardSprite(int frame) {
  const w = 16;
  const h = 26;
  final image = PixelImage(w, h);
  const robe = 0xFF5A3AB0;
  const robeLight = 0xFF7C5ED0;
  const robeDark = 0xFF36226E;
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
