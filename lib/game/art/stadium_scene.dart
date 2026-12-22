import 'dart:math' as math;

import 'island_pixels.dart' show PixelImage;
import 'noise.dart';
import 'sky_pixels.dart' show bayer;
import 'stadium_art.dart';

/// The Wizard Stadium seen from the end of its pitch, as one picture the
/// width of the screen, on the fine grid of the stadium's backdrop.
///
/// Eight towers hung with chequered cloth stand round the pitch, each with
/// a booth of spectators under a pointed roof and a flag on top: the
/// tallest at both edges, two behind the stands on each side, a third at
/// each end of the long wall and two tall ones in front of it, right and
/// left of the middle. On each side a wooden walkway runs between the
/// towers in two tiers, with picket fences, braces and banners hanging
/// under it, over benches full of spectators; a curved palisade hung with
/// banners closes off the pitch, with a gate and two torches under the
/// third tower; a shed full of crates stands under each corner tower; and
/// the scoreboard sits on the wall. The pitch is mown in stripes and
/// chalked, sandy at both ends, where three gold rings on tall gold poles
/// stand; under its front edge the earth runs down into the dark.
///
/// Everything is laid out on a design [_designWidth] across, from
/// [_designTop] (the tips of the flag poles) down to [_designBottom], and
/// scaled to the width. Pure Dart, in pixels.

const _designWidth = 1344.0;
const _designTop = 50.0;
const _designBottom = 756.0;
const _middle = _designWidth / 2;

/// How tall the scene is when it is [width] pixels across.
int stadiumSceneHeight(int width) =>
    ((_designBottom - _designTop) * width / _designWidth).round();

/// Where the height [designY] of the design falls in a scene [width]
/// pixels across, from its top: for the layers behind the stands.
double stadiumSceneY(int width, double designY) =>
    (designY - _designTop) * width / _designWidth;

/// The scoreboard's display, in pixels: room for four digits and a colon.
const stadiumBoardWidth = 17;
const stadiumBoardHeight = 7;

/// The stadium, and where its moving parts go.
class StadiumScene {
  StadiumScene({
    required this.image,
    required this.flags,
    required this.crowd,
    required this.lamps,
    required this.torches,
    required this.board,
  });

  final PixelImage image;

  /// The top of each flag pole, where its flag is tied, and the index of
  /// the team in [stadiumTeams].
  final List<(int, int, int)> flags;

  /// The top left of the head of every spectator who can jump up and
  /// cheer, and the colours of their skin and their shirt.
  final List<({int x, int y, int skin, int shirt})> crowd;

  /// Lanterns that glow in the booths and on the sheds.
  final List<(int, int)> lamps;

  /// The tip of every torch, where its flame burns.
  final List<(int, int)> torches;

  /// The top left of the scoreboard's display, [stadiumBoardWidth] by
  /// [stadiumBoardHeight].
  final (int, int) board;
}

/// The stadium [width] pixels across, [stadiumSceneHeight] tall.
StadiumScene stadiumScene({required int width, int seed = 5}) {
  final scene = _Scene(width, seed)..paint();
  return StadiumScene(
    image: scene.image,
    flags: scene.flags,
    crowd: scene.crowd,
    lamps: scene.lamps,
    torches: scene.torches,
    board: scene.board,
  );
}

int _mix(int a, int b, double t) {
  final k = t.clamp(0.0, 1.0);
  int channel(int shift) {
    final x = (a >> shift) & 255;
    final y = (b >> shift) & 255;
    return (x + (y - x) * k).round() & 255;
  }

  return 0xFF000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
}

const _black = 0xFF000000;
const _white = 0xFFFFFFFF;
const _woodHi = 0xFFC48C56;
const _woodLight = 0xFFA87244;
const _wood = 0xFF8C5A34;
const _woodMid = 0xFF74482A;
const _woodDark = 0xFF573620;
const _woodDeep = 0xFF3A2414;
const _woodShadow = 0xFF26170D;
const _gold = 0xFFE8BE48;
const _goldHi = 0xFFFFF2B0;
const _goldLight = 0xFFF8D870;
const _goldDark = 0xFFAE8022;
const _goldEdge = 0xFF5A3E10;
const _chalk = 0xFFF2F6EA;
const _lampGlass = 0xFFFFD060;
const _shingles = [0xFFA4503A, 0xFF86402C, 0xFF6A3022, 0xFF4E2218];
const _skins = [0xFFF6D0A8, 0xFFE8B890, 0xFFC48A5C, 0xFF8E5C38];
const _hairs = [
  0xFF3A2418,
  0xFF6A3E1E,
  0xFFB8642A,
  0xFFE0A048,
  0xFF22222E,
  0xFFC8C4C0,
  0xFF8A3A1E,
];
const _hats = [0xFF4A2E86, 0xFF2A3A6A, 0xFF26222E, 0xFF1F6E66, 0xFF6A2A4A];
const _shirts = [
  0xFF22907E,
  0xFFE47A2C,
  0xFF6E48BE,
  0xFF3E80DA,
  0xFFCC4478,
  0xFFEDE4CC,
  0xFF8A5A34,
  0xFF5A6A8A,
  0xFFE8C048,
  0xFF4E8A3A,
];

/// The roof of a tower: tiles of one colour, a harlequin of diamonds in
/// the team's two colours, or its colour on top and the second below.
enum _Roof { tiles, harlequin, twoTone }

/// A tower in design pixels: its sides, the tip of its roof, the eave, the
/// floor of its booth and its foot.
typedef _Tower = ({
  double l,
  double r,
  double apex,
  double eave,
  double floor,
  double foot,
});

/// The towers of the left half; the right half mirrors them.
const _behind = (
  l: 148.0,
  r: 236.0,
  apex: 160.0,
  eave: 206.0,
  floor: 274.0,
  foot: 440.0,
);
const _end = (
  l: 330.0,
  r: 420.0,
  apex: 192.0,
  eave: 240.0,
  floor: 300.0,
  foot: 502.0,
);
const _corner = (
  l: -8.0,
  r: 90.0,
  apex: 106.0,
  eave: 160.0,
  floor: 248.0,
  foot: 542.0,
);
const _front = (
  l: 548.0,
  r: 606.0,
  apex: 198.0,
  eave: 240.0,
  floor: 306.0,
  foot: 556.0,
);

/// The rings at the left end: across, the middle of the ring and the foot
/// of the pole. The right end mirrors them.
const _rings = [
  (240.0, 455.0, 628.0),
  (283.0, 405.0, 612.0),
  (320.0, 455.0, 597.0),
];

class _Scene {
  _Scene(int width, int seed)
    : k = width / _designWidth,
      seed = seed,
      random = math.Random(seed),
      image = PixelImage(width, stadiumSceneHeight(width));

  final double k;
  final int seed;
  final math.Random random;
  final PixelImage image;
  final flags = <(int, int, int)>[];
  final crowd = <({int x, int y, int skin, int shirt})>[];
  final lamps = <(int, int)>[];
  final torches = <(int, int)>[];
  var board = (0, 0);

  int get width => image.width;
  int get height => image.height;

  // ── design to pixels ───────────────────────────────────────────────────

  int x(double design) => (design * k).round();
  int y(double design) => ((design - _designTop) * k).round();
  int len(double design) => math.max(1, (design * k).round());

  /// [design] across on the given [side]: 1 on the left, -1 mirrored on
  /// the right.
  double across(double design, int side) =>
      side > 0 ? design : _designWidth - design;

  /// The pixels from [l] to [r] across on [side], left to right.
  (int, int) span(double l, double r, int side) => side > 0
      ? (x(l), x(r) - 1)
      : (x(_designWidth - r), x(_designWidth - l) - 1);

  // ── pixels ─────────────────────────────────────────────────────────────

  void put(int px, int py, int c) => image.put(px, py, c);
  int at(int px, int py) => image.at(px, py);

  void rect(int px, int py, int w, int h, int c) {
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        put(px + i, py + j, c);
      }
    }
  }

  void hline(int x0, int x1, int py, int c) {
    for (var px = x0; px <= x1; px++) {
      put(px, py, c);
    }
  }

  void vline(int px, int y0, int y1, int c) {
    for (var py = y0; py <= y1; py++) {
      put(px, py, c);
    }
  }

  void line(int x0, int y0, int x1, int y1, int c, {int thick = 1}) {
    final steps = math.max((x1 - x0).abs(), (y1 - y0).abs());
    for (var i = 0; i <= steps; i++) {
      final t = steps == 0 ? 0.0 : i / steps;
      rect(
        (x0 + (x1 - x0) * t).round(),
        (y0 + (y1 - y0) * t).round(),
        thick,
        thick,
        c,
      );
    }
  }

  void darken(int px, int py, double amount) {
    final c = at(px, py);
    if (c != 0) put(px, py, _mix(c, _black, amount));
  }

  // ── the whole stadium ──────────────────────────────────────────────────

  void paint() {
    for (final side in const [1, -1]) {
      _underWalkway(side);
      _tower(_behind, side, 0, _Roof.harlequin, post: 3, fans: 3);
      _tower(_end, side, 1, _Roof.harlequin, post: 3, fans: 3);
      _gatehouse(side);
      _benches(side);
      _walkway(side);
      _hangingBanners(side);
      _tower(_corner, side, side > 0 ? 2 : 3, _Roof.tiles, post: 3, fans: 2);
      _shed(side);
      _sideWall(side);
    }
    _middleWall();
    for (final side in const [1, -1]) {
      _tower(_front, side, side > 0 ? 3 : 2, _Roof.twoTone, post: 2, fans: 2);
    }
    _scoreboard();
    _pitch();
    for (final side in const [1, -1]) {
      for (final (cx, cy, foot) in _rings) {
        _ring(across(cx, side), cy, foot);
      }
    }
    _earth();
    // Spectators hidden behind something nearer cannot cheer.
    crowd.retainWhere((fan) => at(fan.x + 2, fan.y + 2) == fan.skin);
  }

  // ── people and lamps ───────────────────────────────────────────────────

  /// A spectator, the top left of the head at ([px], [py]): hair or a
  /// pointed hat, a face with two eyes, and shoulders in a shirt lit on
  /// the left, all darker by [dim] in the shade.
  void person(int px, int py, {double dim = 0, double hats = 0.22}) {
    int d(int c) => dim > 0 ? _mix(c, _black, dim) : c;
    final skin = d(_skins[random.nextInt(_skins.length)]);
    final hair = d(_hairs[random.nextInt(_hairs.length)]);
    final shirt = _shirts[random.nextInt(_shirts.length)];
    final long = random.nextDouble() < 0.4;
    final eye = d(0xFF2A1A12);
    for (var j = 5; j <= 8; j++) {
      for (var i = -1; i <= 5; i++) {
        if (j == 5 && (i == -1 || i == 5)) continue;
        final c = i <= 0
            ? _mix(shirt, _white, 0.18)
            : (i >= 4 ? _mix(shirt, _black, 0.3) : shirt);
        put(px + i, py + j, d(c));
      }
    }
    for (var i = 1; i <= 3; i++) {
      put(px + i, py, hair);
    }
    for (var i = 0; i <= 4; i++) {
      put(px + i, py + 1, hair);
    }
    for (var j = 2; j <= 4; j++) {
      for (var i = 0; i <= 4; i++) {
        final side = i == 0 || i == 4;
        if (side && j == 4 && !long) continue;
        put(px + i, py + j, side && (long || j == 2) ? hair : skin);
      }
    }
    put(px + 1, py + 3, eye);
    put(px + 3, py + 3, eye);
    if (random.nextDouble() < hats) {
      final hat = d(_hats[random.nextInt(_hats.length)]);
      final lit = _mix(hat, _white, 0.25);
      for (var i = -1; i <= 5; i++) {
        put(px + i, py + 1, hat);
      }
      for (var i = 1; i <= 3; i++) {
        put(px + i, py, i == 1 ? lit : hat);
        put(px + i, py - 1, i == 1 ? lit : hat);
      }
      put(px + 2, py - 2, lit);
      put(px + 3, py - 2, hat);
      put(px + 3, py - 3, hat);
      put(px + 4, py - 4, hat);
    }
    crowd.add((x: px, y: py, skin: skin, shirt: d(shirt)));
  }

  /// A lantern hanging from ([px], [py]), its glass below.
  void lantern(int px, int py) {
    put(px, py, _woodDeep);
    put(px, py + 1, _woodDeep);
    rect(px - 1, py + 2, 3, 1, _woodDeep);
    rect(px - 1, py + 3, 3, 3, _lampGlass);
    put(px, py + 4, 0xFFFFF6D0);
    put(px + 1, py + 5, 0xFFE89A30);
    rect(px - 1, py + 6, 3, 1, _woodDeep);
    lamps.add((px, py + 4));
  }

  /// A torch on a bracket at ([px], [py]): the flame burns above it.
  void torch(int px, int py) {
    put(px - 1, py + 4, _woodDeep);
    put(px, py + 3, _woodDeep);
    rect(px, py, 1, 4, 0xFF6E4428);
    put(px, py, 0xFF3A2414);
    torches.add((px, py - 1));
  }

  // ── wood ───────────────────────────────────────────────────────────────

  /// An upright beam [w] wide from [top] to [bottom], lit on its left.
  void post(int px, int top, int bottom, int w) {
    for (var py = top; py <= bottom; py++) {
      for (var i = 0; i < w; i++) {
        put(px + i, py, i == 0 ? _woodLight : (i == w - 1 ? _woodDeep : _wood));
      }
    }
  }

  /// A beam lying across from [x0] to [x1], its top at [py].
  void beam(int x0, int x1, int py) {
    hline(x0, x1, py, _woodHi);
    hline(x0, x1, py + 1, _wood);
    hline(x0, x1, py + 2, _woodDeep);
  }

  /// Planks standing upright in a column, between [top] and [bottom]:
  /// each plank three pixels wide with a shade of its own, a dark seam,
  /// grain and now and then a knot.
  void plankColumn(int px, int top, int bottom, {double shade = 0}) {
    final plank = (px / 3).floor();
    final seam = px % 3 == 0;
    final tone = hash01(plank, 7, seed);
    final base = tone < 0.33 ? _wood : (tone < 0.7 ? _woodMid : _woodLight);
    for (var py = top; py <= bottom; py++) {
      var c = seam ? _woodDeep : base;
      if (!seam && hash01(px, py ~/ 3, seed + 2) < 0.12) {
        c = _mix(c, _black, 0.18);
      }
      if (!seam && hash01(plank, py ~/ 9, seed + 4) < 0.03) c = _woodDark;
      put(px, py, shade > 0 ? _mix(c, _black, shade) : c);
    }
  }

  /// A picket fence from [x0] to [x1] standing on [base] (a row for every
  /// column), [tall] pixels high: pointed pickets two pixels wide with a
  /// gap, on two rails behind.
  void fence(int x0, int x1, int Function(int px) base, int tall) {
    for (var px = x0; px <= x1; px++) {
      final b = base(px);
      put(px, b - tall + 3, _woodDark);
      put(px, b - 3, _woodDark);
      put(px, b - 2, _woodDeep);
    }
    for (var px = x0; px <= x1; px++) {
      final i = (px - x0) % 3;
      if (i == 2) continue;
      final b = base(px);
      final top = b - tall + (i == 1 ? 1 : 0);
      for (var py = top; py < b; py++) {
        put(px, py, i == 0 ? _woodLight : _wood);
      }
      put(px, top, i == 0 ? _woodHi : _woodLight);
      put(px, b - 1, _woodDark);
    }
  }

  // ── towers ─────────────────────────────────────────────────────────────

  /// A tower of team [teamIndex]: a flag on a pole, a pointed roof over a
  /// booth of spectators, and cloth chequered in the team's colours down
  /// to its foot between two corner posts [post] wide.
  void _tower(
    _Tower tower,
    int side,
    int teamIndex,
    _Roof style, {
    required int post,
    required int fans,
  }) {
    final team = stadiumTeams[teamIndex];
    final (left, right) = span(tower.l, tower.r, side);
    final cx = (left + right + 1) ~/ 2;
    final apex = y(tower.apex);
    final eave = y(tower.eave);
    final floor = y(tower.floor);
    final foot = y(tower.foot);
    final inner = right - left + 1 - 2 * post;
    final cell = math.max(5, inner ~/ 2);
    _cloth(team, left + post, floor + 3, inner, foot - floor - 2, cell);
    this.post(left, eave + 3, foot, post);
    this.post(right - post + 1, eave + 3, foot, post);
    _booth(team, left, right, eave + 3, floor, post, fans);
    beam(left - 1, right + 1, floor + 1);
    _roof(team, cx, apex, eave, (right - left) ~/ 2 + 2, style);
    final poleTop = apex - len(44);
    vline(cx, poleTop, apex, 0xFF9C8C7C);
    put(cx, poleTop - 1, _goldLight);
    flags.add((cx + 1, poleTop, teamIndex));
  }

  /// Chequered cloth over a rectangle, in squares of [cell]: the team's
  /// emblem on its own colour, a little pattern on the second colour, a
  /// stripe now and then, seams between the squares, lit on the left and
  /// shaded towards the right.
  void _cloth(StadiumTeam team, int left, int top, int w, int h, int cell) {
    final motif = _mix(team.check, team.cloth, 0.3);
    for (var py = top; py < top + h; py++) {
      for (var px = left; px < left + w; px++) {
        final cx = (px - left) ~/ cell;
        final cy = (py - top) ~/ cell;
        final lx = (px - left) % cell;
        final ly = (py - top) % cell;
        final own = (cx + cy).isEven;
        var c = own ? team.cloth : team.check;
        final striped =
            own && cy > 0 && hash01(cx, cy, team.cloth & 0xFFFF) < 0.2;
        if (striped) {
          c = (lx + ly) % 6 < 3 ? team.check : team.cloth;
        } else if (own && cell >= 7) {
          final u = (lx + 0.5 - cell / 2) / (cell * 0.38);
          final v = (ly + 0.5 - cell / 2) / (cell * 0.38);
          if (emblemCovers(team.emblem, u, v)) c = team.mark;
        } else if (!own && lx % 4 == 2 && ly % 4 == 2) {
          c = motif;
        }
        if (lx == 0 || ly == 0) c = _mix(c, _black, 0.14);
        final u = (px - left) / math.max(1, w - 1);
        if (px == left) {
          c = _mix(c, _white, 0.16);
        } else if (u > 0.55) {
          c = _mix(c, _black, (u - 0.55) * 0.42);
        }
        put(px, py, c);
      }
    }
  }

  /// The booth at the top of a tower: cloth round an opening with its
  /// corners cut, spectators leaning on a rail inside, and a lantern.
  void _booth(
    StadiumTeam team,
    int left,
    int right,
    int top,
    int floor,
    int post,
    int fans,
  ) {
    final inL = left + post;
    final inR = right - post;
    final openL = inL + 2;
    final openR = inR - 2;
    final openT = top + 2;
    final openB = floor - 1;
    const cut = 3;
    bool open(int px, int py) =>
        px >= openL &&
        px <= openR &&
        py >= openT &&
        py <= openB &&
        (px - openL) + (py - openT) >= cut &&
        (openR - px) + (py - openT) >= cut;
    final back = _mix(team.cloth, _black, 0.6);
    for (var py = top; py <= floor; py++) {
      for (var px = inL; px <= inR; px++) {
        if (open(px, py)) {
          final depth = (py - openT) / math.max(1, openB - openT);
          put(px, py, _mix(back, _black, 0.3 * (1 - depth)));
          continue;
        }
        final edge =
            open(px - 1, py) ||
            open(px + 1, py) ||
            open(px, py - 1) ||
            open(px, py + 1);
        var c = px * 2 < inL + inR
            ? _mix(team.cloth, _white, 0.1)
            : _mix(team.cloth, _black, 0.16);
        if (edge) c = _mix(team.cloth, _black, 0.5);
        put(px, py, c);
      }
    }
    hline(inL, inR, top, _woodDark);
    hline(inL, inR, top + 1, _wood);
    final rail = floor - 4;
    final room = openR - openL + 1;
    final count = math.min(fans, math.max(1, (room - 1) ~/ 7));
    final start = openL + (room - count * 7) ~/ 2 + 1;
    for (var i = 0; i < count; i++) {
      person(start + i * 7, rail - 6 + random.nextInt(2), dim: 0.08);
    }
    hline(openL - 1, openR + 1, rail, _woodHi);
    hline(openL - 1, openR + 1, rail + 1, _woodMid);
    for (var px = openL; px <= openR; px += 3) {
      vline(px, rail + 2, floor, _wood);
    }
    lantern(openL + room ~/ 4, openT);
  }

  /// A pointed roof from [apex] down to [eave], [half] to each side at the
  /// eave: tiles in rows, the face on the left lit and the right in shade,
  /// dark edges and a beam under the eave.
  void _roof(
    StadiumTeam team,
    int cx,
    int apex,
    int eave,
    int half,
    _Roof style,
  ) {
    final rows = math.max(1, eave - apex);
    final size = math.max(4, rows ~/ 3);
    for (var py = apex; py <= eave; py++) {
      final t = (py - apex) / rows;
      final w = (half * t).round();
      for (var px = cx - w; px <= cx + w; px++) {
        final u = px - cx;
        final v = py - apex;
        var c = switch (style) {
          _Roof.tiles => team.roof,
          _Roof.harlequin =>
            (((u + v) / size).floor() + ((v - u) / size).floor()).isEven
                ? team.cloth
                : team.check,
          _Roof.twoTone => t < 0.55 ? team.roof : team.check,
        };
        c = px < cx ? _mix(c, _white, 0.1) : _mix(c, _black, 0.14);
        if (v % 3 == 2) {
          c = _mix(c, _black, 0.2);
        } else if (v % 3 == 1 && (px + (v ~/ 3) * 2) % 4 == 0) {
          c = _mix(c, _black, 0.1);
        }
        if (px == cx - w || px == cx + w) c = _mix(c, _black, 0.45);
        put(px, py, c);
      }
    }
    hline(cx - half - 1, cx + half + 1, eave + 1, _woodLight);
    hline(cx - half - 1, cx + half + 1, eave + 2, _woodDeep);
  }

  // ── the stands ─────────────────────────────────────────────────────────

  /// The dark inside of the stands under the walkway, and a sloping roof
  /// of shingles over the benches.
  void _underWalkway(int side) {
    final (left, right) = span(88, 357, side);
    for (var px = left; px <= right; px++) {
      plankColumn(px, y(330), y(418), shade: 0.55);
    }
    final (l2, r2) = span(88, 332, side);
    final top = y(334);
    final bottom = y(360);
    for (var py = top; py <= bottom; py++) {
      final row = (py - top) ~/ 3;
      for (var px = l2; px <= r2; px++) {
        var c = _shingles[(py - top) % 3 == 2 ? 2 : (row.isEven ? 0 : 1)];
        if ((py - top) % 3 != 2 && (px + row * 2) % 5 == 0) c = _shingles[3];
        if (py == top) c = _woodDark;
        put(px, py, c);
      }
    }
    hline(l2, r2, bottom + 1, _woodDeep);
  }

  /// The gatehouse under the tower at the end of the wall: planks, an
  /// arched door bound in iron, and a torch to each side.
  void _gatehouse(int side) {
    final (left, right) = span(357, 418, side);
    final top = y(498);
    final bottom = y(562);
    for (var py = top; py <= bottom; py++) {
      for (var px = left; px <= right; px++) {
        var c = (py - top) % 4 == 0 ? _woodDeep : _woodMid;
        if ((py - top) % 4 == 1) c = _wood;
        if (hash01(px ~/ 6, py ~/ 4, seed + 11) < 0.15) {
          c = _mix(c, _black, 0.12);
        }
        put(px, py, c);
      }
    }
    post(left, top, bottom, 2);
    post(right - 1, top, bottom, 2);
    beam(left - 1, right + 1, top - 2);
    final cx = x(across(381, side));
    final doorTop = y(516);
    final half = len(11);
    for (var py = doorTop; py <= bottom; py++) {
      final arch = py - doorTop;
      final w = arch >= half
          ? half
          : (math.sqrt(half * half - (half - arch) * (half - arch))).round();
      for (var px = cx - w; px <= cx + w; px++) {
        var c = (px - cx + 99) % 3 == 0 ? _woodShadow : _woodDeep;
        if (py == doorTop + half + 3 || py == bottom - 4) c = 0xFF4A4A52;
        if (px == cx - w || px == cx + w) c = _woodShadow;
        put(px, py, c);
      }
    }
    put(cx + half - 2, y(540), 0xFF8A8A92);
    torch(x(across(363, side)), y(522));
    torch(x(across(399, side)), y(522));
  }

  /// Rows of benches under the walkway, with spectators sitting here and
  /// there, a flight of steps at the outer end and a rail along the top.
  void _benches(int side) {
    final (left, right) = span(88, 357, side);
    final top = y(418);
    final bottom = y(520);
    const row = 6;
    for (var py = top; py <= bottom; py++) {
      final k = (py - top) % row;
      for (var px = left; px <= right; px++) {
        var c = switch (k) {
          0 => _woodHi,
          1 => _wood,
          _ => (px - left) % 10 == 0 ? _woodDeep : _woodMid,
        };
        if (k > 1) c = _mix(c, _black, 0.18);
        put(px, py, c);
      }
    }
    // The steps up at the outer end.
    final steps = len(70);
    for (var py = top; py <= bottom; py++) {
      final reach = ((py - top) * 0.75).round();
      for (var i = 0; i < steps ~/ 2; i++) {
        final px = side > 0 ? left + reach + i : right - reach - i;
        if (px < left || px > right) continue;
        put(px, py, (py - top) % 3 == 0 ? _woodHi : _woodMid);
      }
    }
    for (var r = 0; top + (r + 1) * row <= bottom; r++) {
      final seat = top + r * row;
      for (var px = left + steps; px < right - 6; px += 8) {
        if (random.nextDouble() < 0.55) continue;
        person(px + random.nextInt(3), seat - 9, dim: 0.06);
      }
    }
    hline(left, right, top - 1, _woodLight);
    hline(left, right, top, _woodDeep);
  }

  /// The walkway on [side]: a short upper deck by the corner tower, steps
  /// down and a long lower deck to the tower at the end of the wall, with
  /// standing spectators behind their picket fences and posts and braces
  /// down to the benches.
  void _walkway(int side) {
    final upper = y(284);
    final lower = y(330);
    final (ul, ur) = span(84, 152, side);
    final (ll, lr) = span(150, 442, side);
    // Posts and braces under the decks.
    for (final dx in const [118.0, 178.0, 262.0, 318.0]) {
      final px = x(across(dx, side));
      final deck = dx < 152 ? upper : lower;
      post(px - 1, deck + 3, y(418), 3);
      final reach = len(30);
      line(px, deck + reach + 3, px - reach, deck + 3, _wood, thick: 2);
      line(px, deck + reach + 3, px + reach, deck + 3, _wood, thick: 2);
    }
    // Spectators standing behind the fences.
    for (final (dx, deck) in [
      (96.0, upper),
      (130.0, upper),
      (196.0, lower),
      (230.0, lower),
      (268.0, lower),
      (300.0, lower),
    ]) {
      if (random.nextDouble() < 0.15) continue;
      person(x(across(dx, side)) - 2, deck - len(36) - 6, hats: 0.4);
    }
    fence(ul, ur, (_) => upper, len(36));
    fence(ll, lr, (_) => lower, len(32));
    beam(ul - 1, ur + 1, upper);
    beam(ll - 1, lr + 1, lower);
    // The stringer of the steps between the decks.
    final s0 = x(across(132, side));
    final s1 = x(across(184, side));
    line(s0, upper + 2, s1, lower + 2, _woodLight, thick: 2);
    line(s0, upper + 4, s1, lower + 4, _woodDeep);
  }

  /// A banner hanging from [top], [length] long, [w] wide, centred on
  /// [cx]: the team's colour with a border of its second colour, its
  /// emblem, a swallowtail at the bottom, and a rod above.
  void banner(int teamIndex, int cx, int top, int length, {int w = 9}) {
    final team = stadiumTeams[teamIndex];
    final left = cx - w ~/ 2;
    hline(left - 1, left + w, top, _woodDeep);
    for (var py = top + 1; py <= top + length; py++) {
      final fromEnd = top + length - py;
      for (var i = 0; i < w; i++) {
        final notch = (i - (w - 1) / 2).abs();
        if (fromEnd < 3 && notch < 3 - fromEnd) continue;
        var c = i == 0 || i == w - 1 ? team.check : team.cloth;
        if (i == 1) c = _mix(c, _white, 0.14);
        if (i == w - 2) c = _mix(c, _black, 0.2);
        put(left + i, py, c);
      }
    }
    final size = (w - 3) / 2;
    final mid = top + 1 + (length * 0.42).round();
    for (var j = -w; j <= w; j++) {
      for (var i = 0; i < w; i++) {
        final u = (i - (w - 1) / 2) / size;
        final v = j / size;
        if (u.abs() > 1 || v.abs() > 1) continue;
        if (emblemCovers(team.emblem, u, v)) put(left + i, mid + j, team.mark);
      }
    }
  }

  /// Banners hanging under the walkway.
  void _hangingBanners(int side) {
    for (final (dx, top, length, team) in const [
      (111.0, 288.0, 64.0, 2),
      (172.0, 334.0, 46.0, 4),
      (206.0, 336.0, 44.0, 3),
      (431.0, 336.0, 48.0, 1),
    ]) {
      banner(
        (team + (side > 0 ? 0 : 2)) % stadiumTeams.length,
        x(across(dx, side)),
        y(top),
        len(length),
      );
    }
  }

  /// The shed under the corner tower: walls of planks lying across under a
  /// beam, two braces meeting under it, two lanterns and crates stacked by
  /// the door.
  void _shed(int side) {
    final (left, right) = span(-8, 92, side);
    final top = y(540);
    final bottom = y(658);
    for (var py = top; py <= bottom; py++) {
      final k = (py - top) % 4;
      for (var px = left; px <= right; px++) {
        var c = k == 0 ? _woodDeep : (k == 1 ? _woodLight : _wood);
        if (k > 1 && hash01(px ~/ 7, (py - top) ~/ 4, seed + 13) < 0.3) {
          c = _woodMid;
        }
        put(px, py, c);
      }
    }
    beam(left, right, top);
    post(side > 0 ? right - 2 : left, top, bottom, 3);
    // Braces under the beam, meeting in the middle.
    final mid = (left + right) ~/ 2;
    final drop = len(46);
    line(left + 2, top + drop, mid, top + 3, _woodDark, thick: 2);
    line(right - 2, top + drop, mid, top + 3, _woodDark, thick: 2);
    lantern(left + (right - left) ~/ 3, top + 4);
    lantern(left + (right - left) * 2 ~/ 3, top + 4);
    // Crates.
    final c = len(22);
    final base = bottom - 1;
    for (final (i, j) in const [(0, 0), (1, 0), (0, 1)]) {
      final cx0 = side > 0
          ? left + 4 + i * (c + 1)
          : right - 4 - (i + 1) * c - i;
      final cy0 = base - (j + 1) * c - j;
      for (var py = cy0; py < cy0 + c; py++) {
        for (var px = cx0; px < cx0 + c; px++) {
          final edge =
              px == cx0 || px == cx0 + c - 1 || py == cy0 || py == cy0 + c - 1;
          final cross =
              (px - cx0 - (py - cy0)).abs() < 1 ||
              (px - cx0 + (py - cy0) - (c - 1)).abs() < 1;
          put(px, py, edge || cross ? _woodDark : _woodLight);
        }
      }
    }
  }

  /// How far down the far edge of the grass reaches at [dx] across: level
  /// behind the middle, curving forward at both ends.
  double backEdge(double dx) {
    final d = (dx - _middle).abs();
    if (d <= 315) return 556;
    final s = ((d - 315) / 269).clamp(0.0, 1.0);
    return 562 + 90 * math.pow(s, 1.6).toDouble();
  }

  /// The top of the palisade at [dx] across.
  double wallTop(double dx) {
    final d = (dx - _middle).abs();
    if (d <= 315) return 500;
    final s = ((d - 315) / 269).clamp(0.0, 1.0);
    return 502 + 28 * math.pow(s, 1.3).toDouble();
  }

  /// The curved palisade at the end of the pitch on [side], a picket fence
  /// on top and banners hung along it.
  void _sideWall(int side) {
    final (left, right) = span(88, 357, side);
    for (var px = left; px <= right; px++) {
      final dx = px / k;
      final top = y(wallTop(dx));
      final bottom = y(backEdge(dx));
      plankColumn(px, top, bottom);
      put(px, top, _woodHi);
      put(px, top + len(14), _woodDark);
      put(px, top + len(14) + 1, _woodLight);
      for (var py = bottom - 2; py <= bottom; py++) {
        darken(px, py, 0.3);
      }
    }
    fence(left, right, (px) => y(wallTop(px / k)), len(26));
    for (final (dx, length, team) in const [
      (115.0, 64.0, 4),
      (155.0, 60.0, 3),
      (201.0, 54.0, 1),
      (262.0, 46.0, 3),
      (309.0, 40.0, 0),
    ]) {
      final at = across(dx, side);
      banner(
        side > 0 ? team : (team + 1) % stadiumTeams.length,
        x(at),
        y(wallTop(at)) + len(20),
        len(length),
        w: len(22),
      );
    }
  }

  /// The long wall behind the middle of the pitch, a rail of balusters on
  /// top and banners along it.
  void _middleWall() {
    final left = x(404);
    final right = x(_designWidth - 404);
    final railTop = y(470);
    final top = y(500);
    final bottom = y(556);
    for (var px = left; px <= right; px++) {
      plankColumn(px, top, bottom);
      put(px, top, _woodHi);
      put(px, top + 1, _woodDark);
      for (var py = bottom - 2; py <= bottom; py++) {
        darken(px, py, 0.3);
      }
    }
    // The rail: a top bar and balusters, on a bottom bar.
    for (var px = left; px <= right; px++) {
      put(px, railTop, _woodHi);
      put(px, railTop + 1, _wood);
      put(px, railTop + 2, _woodDeep);
      final i = (px - left) % 3;
      for (var py = railTop + 3; py < top - 2; py++) {
        if (i < 2) put(px, py, i == 0 ? _woodLight : _woodMid);
      }
      put(px, top - 2, _woodLight);
      put(px, top - 1, _woodDeep);
    }
    for (final (dx, team) in const [
      (450.0, 4),
      (502.0, 1),
      (842.0, 3),
      (894.0, 0),
    ]) {
      banner(team, x(dx), top + len(6), len(40), w: len(20));
    }
  }

  /// The scoreboard on the wall: a wooden hut with a gable roof, a slate
  /// board for the clock and braces under it.
  void _scoreboard() {
    final left = x(866);
    final right = left + stadiumBoardWidth + 3;
    final roofTop = y(398);
    final top = y(420);
    final boardTop = top + 2;
    final bottom = y(470);
    final cx = (left + right) ~/ 2;
    for (var py = top; py <= bottom; py++) {
      for (var px = left; px <= right; px++) {
        final k = (px - left) % 3;
        put(px, py, k == 0 ? _wood : (k == 2 ? _woodDark : _woodMid));
      }
    }
    for (var py = boardTop; py < boardTop + stadiumBoardHeight + 2; py++) {
      for (var px = left + 1; px <= right - 1; px++) {
        final frame =
            py == boardTop ||
            py == boardTop + stadiumBoardHeight + 1 ||
            px == left + 1 ||
            px == right - 1;
        put(px, py, frame ? _woodDeep : 0xFF1E262E);
      }
    }
    board = (left + 2, boardTop + 1);
    final braceTop = boardTop + stadiumBoardHeight + 3;
    line(left + 1, braceTop, right - 1, bottom - 1, _woodDeep);
    line(right - 1, braceTop, left + 1, bottom - 1, _woodDeep);
    for (var py = roofTop; py < top; py++) {
      final w =
          ((py - roofTop) / math.max(1, top - roofTop) * (right - left) / 2 + 2)
              .round();
      for (var px = cx - w; px <= cx + w; px++) {
        var c = px < cx ? _woodLight : _wood;
        if ((py - roofTop) % 2 == 1) c = _mix(c, _black, 0.2);
        if ((px - cx).abs() >= w - 1) c = _woodDeep;
        put(px, py, c);
      }
    }
    hline(left - 2, right + 2, top, _woodDeep);
  }

  // ── the pitch ──────────────────────────────────────────────────────────

  /// Where the chalk line round the pitch runs across at height [dy] at
  /// the left end: from the far corner forward and out to the near one.
  double endLine(double dy) {
    final t = ((dy - 568) / 95).clamp(0.0, 1.0);
    return 357 - 207 * math.pow(t, 0.75).toDouble();
  }

  /// Whether ([dx], [dy]) is sand: the half oval at either end of the
  /// pitch, inside the chalk.
  bool sand(double dx, double dy) {
    final d = (dx - _middle).abs();
    final ex = (d - (_middle - 150)) / 232;
    final ey = (dy - 616) / 48;
    return ex * ex + ey * ey < 1 && _middle - d > endLine(dy) + 3;
  }

  void _pitch() {
    final front = y(668);
    for (var px = 0; px < width; px++) {
      final dx = px / k;
      final d = (dx - _middle).abs();
      if (d > _middle - 90) continue;
      final top = y(backEdge(dx)) + 1;
      final bottom = front + (hash01(px ~/ 3, 5, seed) * 2).floor();
      for (var py = top; py <= bottom; py++) {
        final dy = py / k + _designTop;
        // Stripes, wider towards the front.
        final band = 60 * (1 + (dy - 556) / 260);
        final stripe = ((dx - _middle) / band).floor().isEven;
        var c = stripe ? 0xFF66B84C : 0xFF56A640;
        final n = hash01(px, py, seed + 21);
        if (n < 0.08) c = _mix(c, _black, 0.12);
        if (n > 0.94) c = _mix(c, _white, 0.12);
        if (py - top < 3) c = _mix(c, _black, 0.22 - (py - top) * 0.06);
        if (sand(dx, dy)) {
          final s = hash01(px, py, seed + 23);
          c = s < 0.2 ? 0xFFD8BE84 : (s > 0.9 ? 0xFFF6E8BC : 0xFFE8D29A);
        }
        put(px, py, c);
      }
    }
    // The chalk: the line round the pitch, the middle line and the circle,
    // and the edge of the sand.
    void chalk(double dx, double dy) {
      final px = x(dx);
      final py = y(dy);
      if (at(px, py) != 0) put(px, py, _chalk);
    }

    for (var dx = 150.0; dx <= _designWidth - 150; dx += 1) {
      chalk(dx, 663);
      chalk(dx, 663 + 1 / k);
    }
    for (var dx = 357.0; dx <= _designWidth - 357; dx += 1) {
      chalk(dx, 568);
    }
    for (var dy = 568.0; dy <= 663; dy += 0.5) {
      chalk(endLine(dy), dy);
      chalk(_designWidth - endLine(dy), dy);
    }
    for (var dy = 568.0; dy <= 663; dy += 1) {
      chalk(_middle, dy);
      chalk(_middle + 1 / k, dy);
    }
    for (var a = 0.0; a < math.pi * 2; a += 0.01) {
      chalk(_middle + math.cos(a) * 68, 615 + math.sin(a) * 22);
    }
    chalk(_middle, 615);
    for (final side in const [1, -1]) {
      for (var a = -math.pi / 2; a <= math.pi / 2; a += 0.004) {
        final dx = 150 + math.cos(a) * 232;
        final dy = 616 + math.sin(a) * 48;
        if (dx > endLine(dy) + 3) chalk(across(dx, side), dy);
      }
    }
  }

  /// A gold ring on a tall gold pole, standing on a foot in the sand: the
  /// ring an upright oval, lit on its upper left.
  void _ring(double dx, double dy, double footY) {
    final cx = x(dx);
    final cy = y(dy);
    final rx = len(17) + 0.5;
    final ry = len(30) + 0.5;
    final foot = y(footY);
    final baseTall = len(22);
    // The shadow of the foot on the sand.
    for (var i = -4; i <= 4; i++) {
      for (var j = 0; j <= 1; j++) {
        darken(cx + i + 2, foot + j, 0.25);
      }
    }
    // The pole, the collar under the ring and the foot.
    for (var py = cy + ry.round(); py < foot - baseTall; py++) {
      put(cx - 1, py, _goldLight);
      put(cx, py, _gold);
      put(cx + 1, py, _goldDark);
    }
    rect(cx - 2, cy + ry.round() - 1, 5, 3, _gold);
    hline(cx - 2, cx + 2, cy + ry.round() - 1, _goldLight);
    for (var py = foot - baseTall; py <= foot; py++) {
      for (var i = -2; i <= 2; i++) {
        var c = i < 0 ? _goldLight : (i == 2 ? _goldDark : _gold);
        if (py == foot - baseTall) c = _goldHi;
        if (py == foot) c = _goldEdge;
        put(cx + i, py, c);
      }
    }
    // The ring.
    const inner = 3.0;
    for (var py = (cy - ry - 1).floor(); py <= (cy + ry + 1).ceil(); py++) {
      for (var px = (cx - rx - 1).floor(); px <= (cx + rx + 1).ceil(); px++) {
        final u = (px - cx) / rx;
        final v = (py - cy) / ry;
        final outer = u * u + v * v;
        final ui = (px - cx) / (rx - inner);
        final vi = (py - cy) / (ry - inner);
        if (outer > 1 || ui * ui + vi * vi < 1) continue;
        final lit = -u * 0.6 - v * 0.8;
        var c = lit > 0.35 ? _goldLight : (lit > -0.3 ? _gold : _goldDark);
        if (outer > 0.82 || ui * ui + vi * vi < 1.25) {
          c = lit > 0.5 ? _gold : _goldEdge;
        }
        put(px, py, c);
      }
    }
  }

  /// The earth under the front edge of the pitch: grass hanging over it,
  /// layers of soil with stones and roots, sinking into darkness.
  void _earth() {
    for (var px = 0; px < width; px++) {
      final dx = px / k;
      final d = (dx - _middle).abs();
      final under = d > _middle - 90;
      var top = under ? y(658) + 1 : y(668) + 1;
      while (top > 0 && at(px, top - 1) == 0) {
        top -= 1;
      }
      for (var py = top; py < height; py++) {
        final depth = py - top;
        final down = (py - top) / math.max(1, height - top);
        final n = smoothNoise(px / 6, py / 2.5, period: 4096, seed: seed + 31);
        var c = n < 0.35 ? 0xFF5A3A22 : (n < 0.7 ? 0xFF6A4628 : 0xFF4A2E1A);
        if (hash01(px, py, seed + 33) < 0.04) c = 0xFF8A6A4A;
        if (hash01(px ~/ 3, py ~/ 2, seed + 35) < 0.03) c = 0xFF2E1C10;
        if (depth < 2 + (hash01(px, 1, seed) * 3).floor() && !under) {
          c = depth == 0 ? 0xFF3E8A34 : 0xFF2C6A28;
        }
        // Into the dark: dithered darker and darker towards the bottom.
        final dark = math.max(0.0, (down - 0.25) / 0.75);
        if (dark > 0) {
          c = _mix(c, 0xFF0A0604, (dark + (bayer(px, py) - 0.5) * 0.2) * 1.1);
        }
        put(px, py, c);
      }
    }
    // Tall grass and flowers along the front of the pitch.
    for (var px = x(96); px < x(_designWidth - 96); px++) {
      if (hash01(px, 3, seed + 41) > 0.3) continue;
      final base = y(668);
      final tall = 2 + (hash01(px, 4, seed + 41) * 4).floor();
      for (var j = 0; j < tall; j++) {
        put(
          px + (j > 2 ? 1 : 0),
          base - j,
          j == tall - 1 ? 0xFF8ED062 : 0xFF3E8A34,
        );
      }
    }
    for (final (dx, dy) in const [
      (210.0, 660.0),
      (492.0, 662.0),
      (858.0, 662.0),
      (1086.0, 660.0),
      (300.0, 600.0),
      (1180.0, 610.0),
      (130.0, 640.0),
    ]) {
      final px = x(dx);
      final py = y(dy);
      vline(px, py + 1, py + 3, 0xFF3E8A34);
      put(px, py, 0xFFFFE04A);
      put(px - 1, py, 0xFFF0C030);
      put(px + 1, py, 0xFFF0C030);
      put(px, py - 1, 0xFFF0C030);
      put(px, py + 1 - 1, 0xFFB87A10);
    }
  }
}
