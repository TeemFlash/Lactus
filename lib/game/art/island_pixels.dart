import 'dart:math' as math;
import 'dart:typed_data';

import 'noise.dart';
import 'sky_pixels.dart' show bayer;

/// A small ARGB raster measured in art pixels, not screen pixels. Pure Dart,
/// so islands can be generated (and tested) without a Flutter engine.
class PixelImage {
  PixelImage(this.width, this.height) : pixels = Uint32List(width * height);

  final int width;
  final int height;
  final Uint32List pixels;

  bool contains(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;

  int at(int x, int y) => contains(x, y) ? pixels[y * width + x] : 0;

  void put(int x, int y, int color) {
    if (contains(x, y)) pixels[y * width + x] = color;
  }

  /// Paints only where nothing has been painted yet.
  void under(int x, int y, int color) {
    if (contains(x, y) && pixels[y * width + x] == 0) {
      pixels[y * width + x] = color;
    }
  }
}

/// Colours of one family of floating islands, lightest to darkest.
class IslandPalette {
  const IslandPalette({
    required this.grassOutline,
    required this.grass,
    required this.soil,
    required this.soilOutline,
    required this.rock,
    required this.rockOutline,
    required this.root,
    required this.flowers,
    this.mushroom = const [0xFFD9483B, 0xFFF4E9DA, 0xFFE6D3B8],
  });

  final int grassOutline;

  /// Shine, light, base, mid, dark, shadow.
  final List<int> grass;

  /// Seven tones from the lit rim to the dark core.
  final List<int> soil;
  final int soilOutline;

  /// Shine, light, base, shadow.
  final List<int> rock;
  final int rockOutline;

  /// Light, base, dark.
  final List<int> root;

  /// Pairs of petal and centre colours.
  final List<(int, int)> flowers;

  /// Cap, spots, stem.
  final List<int> mushroom;
}

/// Sampled from the owner's Gemini picture of Pixel Lands.
const pixelLandsIslands = IslandPalette(
  grassOutline: 0xFF12301F,
  grass: [
    0xFF7BE39A,
    0xFF5CD483,
    0xFF46B866,
    0xFF33A055,
    0xFF1F7A3C,
    0xFF1E5534,
  ],
  soil: [
    0xFFC1946F,
    0xFFAA815F,
    0xFF946D50,
    0xFF876348,
    0xFF77573F,
    0xFF634834,
    0xFF4C392B,
  ],
  soilOutline: 0xFF2E1D14,
  rock: [0xFFC9CBCD, 0xFFA2A4A6, 0xFF808280, 0xFF616356],
  rockOutline: 0xFF34372F,
  root: [0xFF957257, 0xFF7A5B43, 0xFF553F2F],
  flowers: [
    (0xFFF6D743, 0xFFFFF4A8),
    (0xFFE88BB8, 0xFFFFD2E6),
    (0xFFB79BE8, 0xFFF1E7FF),
    (0xFFFFFFFF, 0xFFF6D743),
  ],
);

/// Snow over glacier ice, with icicles instead of roots.
const iceIslands = IslandPalette(
  grassOutline: 0xFF1E2F5C,
  grass: [
    0xFFFFFFFF,
    0xFFF1F7FF,
    0xFFDCEBFA,
    0xFFBFD6F2,
    0xFF97B6E0,
    0xFF6F8FC4,
  ],
  soil: [
    0xFFBFF3FF,
    0xFF8FDDF5,
    0xFF68C3EA,
    0xFF4CA6DB,
    0xFF3A88C6,
    0xFF2D6BAA,
    0xFF22508A,
  ],
  soilOutline: 0xFF152B57,
  rock: [0xFFD5DEE8, 0xFFA9B6C6, 0xFF7F8EA3, 0xFF5A687E],
  rockOutline: 0xFF26324A,
  root: [0xFFF2FDFF, 0xFFA6E4F7, 0xFF5FB4DE],
  flowers: [(0xFF8FF0FF, 0xFFFFFFFF), (0xFFB8C8FF, 0xFFFFFFFF)],
);

/// Meteorites: dark, pitted stone of brown-grey crust under pale dust.
const moonIslands = IslandPalette(
  grassOutline: 0xFF1C1E26,
  grass: [
    0xFFEDEDE8,
    0xFFD3D3CE,
    0xFFB8B8B4,
    0xFF9E9E9B,
    0xFF818285,
    0xFF65676D,
  ],
  soil: [
    0xFF948B84,
    0xFF776E68,
    0xFF5E5651,
    0xFF4A4440,
    0xFF3A3533,
    0xFF2C2828,
    0xFF201D1F,
  ],
  soilOutline: 0xFF141215,
  rock: [0xFFCBCBC8, 0xFFA5A5A3, 0xFF808183, 0xFF5F6065],
  rockOutline: 0xFF22232A,
  root: [0xFF9C9EA4, 0xFF7C7E85, 0xFF585A61],
  flowers: [(0xFF7DF0FF, 0xFFE9FFFF), (0xFFC59BFF, 0xFFF3E9FF)],
);

/// Cooled lava over dark basalt lit orange from below, with glowing seams
/// and lava dripping off the underside.
const fireIslands = IslandPalette(
  grassOutline: 0xFF140A0C,
  grass: [
    0xFFB0948A,
    0xFF8A7470,
    0xFF6A5A58,
    0xFF564848,
    0xFF433838,
    0xFF332A2C,
  ],
  soil: [
    0xFFB65A36,
    0xFF7E4436,
    0xFF5E3A36,
    0xFF4A3032,
    0xFF3C282C,
    0xFF2F2026,
    0xFF241A20,
  ],
  soilOutline: 0xFF120A0E,
  rock: [0xFF8C80A0, 0xFF5C5270, 0xFF403852, 0xFF2C263A],
  rockOutline: 0xFF120E18,
  root: [0xFFFFE27A, 0xFFFFA02E, 0xFFE0521C],
  flowers: [(0xFFFFC04A, 0xFFFFF2B0), (0xFFFF6A3A, 0xFFFFD0A0)],
);

/// A broom held up by a spell: a wooden handle with brass bindings and a
/// bundle of straw.
const broomIslands = IslandPalette(
  grassOutline: 0xFF2A160C,
  grass: [
    0xFFEDC28A,
    0xFFCC9660,
    0xFFAA7646,
    0xFF8C5C36,
    0xFF6E4429,
    0xFF52311E,
  ],
  soil: [
    0xFFFFE8A8,
    0xFFF2CC72,
    0xFFDCAE52,
    0xFFC08E3C,
    0xFF9C6E2C,
    0xFF7A5222,
    0xFF5A3A18,
  ],
  soilOutline: 0xFF2E1A0A,
  rock: [0xFFFFF0B0, 0xFFE8B84A, 0xFFB07A22, 0xFF6E4A14],
  rockOutline: 0xFF2A1A08,
  root: [0xFFE8FFF8, 0xFF8FE3D0, 0xFF3AA89A],
  flowers: [(0xFFFFE8A8, 0xFFFFFFFF), (0xFF8FE3D0, 0xFFE8FFF8)],
);

/// The look of an island in each world.
enum IslandStyle { pixelLands, ice, moon, fire, broom }

/// One generated island: its pixels plus where the walkable top sits.
class IslandPixels {
  IslandPixels(
    this.image, {
    required this.originX,
    required this.surfaceY,
    List<int>? solidTop,
    List<int>? solidBottom,
  }) : solidTop = solidTop ?? List.filled(image.width, -1),
       solidBottom = solidBottom ?? List.filled(image.width, -1);

  final PixelImage image;

  /// The solid rock of each column of [image], in rows below [surfaceY]:
  /// from [solidTop] down to [solidBottom], both included; -1 where the
  /// column is air. Hanging roots, icicles and the like are left out. The
  /// game bounces the ball off this outline, pixel for pixel.
  final List<int> solidTop;
  final List<int> solidBottom;

  /// Column under the island's centre.
  final int originX;

  /// Row of the top outline; the ball rests on its upper edge.
  final int surfaceY;
}

/// Builds a floating island. In the Pixel Lands style it has a thick bumpy
/// grass cap, a tapered soil body with a dark core, hanging roots, rocks,
/// vines, tall grass and flowers. On Ice Peak the same shape is snow over
/// glacier ice with icicles and snowy pines; on the Moon it is dust over
/// cratered rock with pebbles floating under it. Every [seed] gives a
/// different island, and the same seed the same shape in every style.
IslandPixels generateIsland({
  required int seed,
  required int width,
  IslandStyle style = IslandStyle.pixelLands,
  bool cracked = false,
}) {
  final key = (seed, width, style, cracked);
  final cached = _islandCache.remove(key);
  if (cached != null) return _islandCache[key] = cached;
  final island = _IslandBuilder(
    math.Random(seed),
    math.max(16, width),
    islandPalette(style),
    style,
    cracked: cracked,
    crackSeed: seed * 31 + 7,
  ).build();
  _islandCache[key] = island;
  if (_islandCache.length > 96) _islandCache.remove(_islandCache.keys.first);
  return island;
}

/// The last islands generated: the game and its collisions ask for the same
/// few islands over and over.
final _islandCache = <(int, int, IslandStyle, bool), IslandPixels>{};

IslandPalette islandPalette(IslandStyle style) => switch (style) {
  IslandStyle.pixelLands => pixelLandsIslands,
  IslandStyle.ice => iceIslands,
  IslandStyle.moon => moonIslands,
  IslandStyle.fire => fireIslands,
  IslandStyle.broom => broomIslands,
};

class _IslandBuilder {
  _IslandBuilder(
    this.random,
    this.w,
    this.p,
    this.style, {
    this.cracked = false,
    this.crackSeed = 0,
  });

  final bool cracked;
  final int crackSeed;
  final math.Random random;
  final int w;
  final IslandPalette p;
  final IslandStyle style;

  static const _top = 15;
  static const _side = 5;

  late final int thickness = 5 + (w >= 44 ? 1 : 0) + random.nextInt(2);
  late final int bodyDepth = (w * (0.30 + random.nextDouble() * 0.14))
      .round()
      .clamp(8, 28);
  late final PixelImage image = PixelImage(
    w + 2 * side,
    _top +
        thickness +
        bodyDepth +
        30 +
        // A meteorite is a round boulder, deeper than an island.
        (style == IslandStyle.moon ? (w * 0.55).round() : 0),
  );

  /// Cap rows per column, relative to the walkable line (row 0).
  late final List<int> capTop = List.filled(w, 0);
  late final List<int> capBottom = List.filled(w, 0);
  late final List<int> bodyBottom = List.filled(w, -1);

  /// 1 = cap, 2 = soil.
  late final List<int> kind = List.filled(image.width * image.height, 0);

  int _kind(int x, int y) =>
      image.contains(x, y) ? kind[y * image.width + x] : 0;

  /// Room beside the top: a meteorite bulges out wider than its top.
  late final int side = style == IslandStyle.moon
      ? _side + (w * 0.14).round()
      : _side;

  int get x0 => side;
  int get y0 => _top;

  IslandPixels build() {
    if (style == IslandStyle.moon) {
      _meteoriteShape();
    } else if (style == IslandStyle.broom) {
      _broomShape();
    } else {
      _shape();
    }
    final solidTop = List.filled(image.width, -1);
    final solidBottom = List.filled(image.width, -1);
    for (var x = 0; x < image.width; x++) {
      for (var y = 0; y < image.height; y++) {
        final k = _kind(x, y);
        if (k != 1 && k != 2) continue;
        if (solidTop[x] < 0) solidTop[x] = y - y0;
        solidBottom[x] = y - y0;
      }
    }
    switch (style) {
      case IslandStyle.pixelLands:
        _paintSoil();
        _paintCap();
        _mossySide();
        _moss();
        _roots();
        if (random.nextDouble() < 0.55) _rock();
        _vines();
        _grass();
      case IslandStyle.ice:
        _paintIce();
        _paintSnow();
        _icicles();
        if (random.nextDouble() < 0.3) _rock();
        _snowTop();
      case IslandStyle.moon:
        _paintMeteorite();
        _paintDust();
        _pebbles();
        _moonTop();
      case IslandStyle.fire:
        _paintSoil();
        _lavaVeins();
        _paintCrust();
        _lavaDrips();
        if (random.nextDouble() < 0.45) _rock();
        _fireTop();
      case IslandStyle.broom:
        _paintBroom();
    }
    if (cracked) _cracks();
    return IslandPixels(
      image,
      originX: x0 + w ~/ 2,
      surfaceY: y0,
      solidTop: solidTop,
      solidBottom: solidBottom,
    );
  }

  /// A crumbling island: dark cracks split it from the top down, with a
  /// lit lip along one side, and a few chips have already broken off its
  /// underside. They come from their own random numbers, so the island
  /// keeps its look otherwise.
  void _cracks() {
    final random = math.Random(crackSeed);
    final dark = p.soilOutline;
    final lip = p.soil.first;
    final count = 2 + (w >= 44 ? 1 : 0);
    for (var i = 0; i < count; i++) {
      var x = x0 + ((i + 0.5) / count * w).round() + random.nextInt(5) - 2;
      var y = y0;
      var length = 0;
      final drift = random.nextBool() ? 1 : -1;
      while (_kind(x, y) != 0 || y <= y0 + 1) {
        if (_kind(x, y) == 0 && y > y0 + 1) break;
        image.put(x, y, dark);
        if (_kind(x + 1, y) != 0 && image.at(x + 1, y) != dark) {
          image.put(x + 1, y, lip);
        }
        // Branches.
        if (length > 3 && random.nextDouble() < 0.12) {
          final side = random.nextBool() ? 1 : -1;
          for (var b = 1; b <= 2 + random.nextInt(3); b++) {
            final bx = x + side * b;
            final by = y + b ~/ 2;
            if (_kind(bx, by) == 0) break;
            image.put(bx, by, dark);
          }
        }
        y += 1;
        length += 1;
        if (random.nextDouble() < 0.45) {
          x += random.nextDouble() < 0.7 ? drift : -drift;
        }
        if (length > 60) break;
      }
    }
    // Chips missing from the outline of the underside.
    for (var i = 0; i < 3 + w ~/ 16; i++) {
      final x = x0 + random.nextInt(w);
      var y = image.height - 1;
      while (y > y0 && _kind(x, y) == 0) {
        y--;
      }
      if (y <= y0 + 3) continue;
      image.put(x, y, 0);
      if (random.nextBool()) image.put(x + 1, y, 0);
      // The chip hangs just below, about to fall.
      image.under(x, y + 2 + random.nextInt(2), dark);
    }
  }

  int _range(int min, int max) => min + random.nextInt(max - min + 1);

  // ── brooms ──────────────────────────────────────────────────────────────

  /// Which end the straw is at: 1 the right, -1 the left.
  late final int _bristleSide = random.nextBool() ? 1 : -1;

  /// Columns of the top, from the handle's tip, where the straw begins.
  late final int _bristleStart = (w * (0.6 + random.nextDouble() * 0.06))
      .round();

  /// Column [x] of the top counted from the tip of the handle.
  int _fromTip(int x) => _bristleSide == 1 ? x : w - 1 - x;

  /// Image column of the column [along] counted from the tip.
  int _broomX(int along) => x0 + (_bristleSide == 1 ? along : w - 1 - along);

  /// A broom seen from the side, lying level: a round wooden handle along
  /// the top that thickens towards the straw, and a bundle of straw that
  /// fans out below and past the end of the top, twig tips ragged.
  void _broomShape() {
    final iw = image.width;
    for (var x = 0; x < w; x++) {
      final along = _fromTip(x);
      // The handle: six rows thick, five near its rounded tip.
      final thick = along < w * 0.25 ? 5 : 6;
      final round = along == 0 ? 1 : 0;
      for (var y = round; y < thick - round; y++) {
        kind[(y0 + y) * iw + x0 + x] = y < 2 ? 1 : 2;
      }
      capTop[x] = round;
      capBottom[x] = 2;
      bodyBottom[x] = thick - round;
    }
    // The straw: from the binding it fans out downwards to the end, and
    // its twigs run on a few pixels past the end of the top.
    final length = w - _bristleStart;
    final past = side - 1;
    for (var k = 0; k < length + past; k++) {
      final along = _bristleStart + k;
      final share = k / (length + past);
      // The bundle swells fast past the binding, then fans out slowly.
      final depth = (7 + 10 * math.sqrt(share) + math.sin(k * 1.7) * 1.2)
          .round();
      final top = share < 0.8 ? 0 : ((share - 0.8) * 10).round();
      final x = _broomX(along);
      if (x < 0 || x >= iw) continue;
      // Ragged twig ends at the far end.
      final ragged = share > 0.85 ? (hash01(k, 3, 81) * 4).floor() : 0;
      for (var y = top; y < depth - ragged; y++) {
        kind[(y0 + y) * iw + x] = y < 2 && along < w ? 1 : 2;
      }
      if (along < w) {
        final cx = x - x0;
        bodyBottom[cx] = math.max(bodyBottom[cx], depth - ragged);
      }
    }
  }

  void _paintBroom() {
    final iw = image.width;
    final g = p.grass;
    final straw = p.soil;
    bool air(int x, int y) => _kind(x, y) == 0;
    final length = w - _bristleStart;
    // Straw first: twigs fan out from the binding, each its own shade, lit
    // along the top and dark underneath.
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < iw; x++) {
        if (_kind(x, y) == 0) continue;
        final along = _bristleSide == 1 ? x - x0 : w - 1 - (x - x0);
        if (along < _bristleStart) continue;
        final k = along - _bristleStart;
        final row = y - y0;
        // Which twig: twigs leave the binding and fan out, so a twig is a
        // line of constant slope from there.
        final slope = row / (k + 4.0);
        final twig = (slope * 14).floor();
        final tone = hash01(twig, 0, 77);
        var c = straw[(1 + tone * 3.6).floor().clamp(1, 4)];
        // The top twigs catch the light; the underside is in shade.
        if (row <= 1) c = straw[0];
        if (twig == 0) c = straw[1];
        final under = _airBelow(x, y);
        if (under <= 2) c = straw[5];
        // A few dark gaps between twigs.
        if (hash01(twig, (k / 3).floor(), 78) < 0.12) c = straw[6];
        image.put(x, y, c);
      }
    }
    // The handle over it: rounded wood with a long grain and a knot.
    for (var x = 0; x < w; x++) {
      final along = _fromTip(x);
      if (along >= _bristleStart + 2) continue;
      final px = x0 + x;
      for (var row = 0; row < bodyBottom[x] && row < 6; row++) {
        final y = y0 + row;
        if (_kind(px, y) == 0) continue;
        var c = switch (row) {
          1 => g[0],
          2 => g[1],
          3 => g[2],
          _ => g[3],
        };
        // Grain runs along the handle in long streaks.
        if (row >= 2 && hash01(along ~/ 5, row, 79) < 0.3) c = g[4];
        image.put(px, y, c);
      }
    }
    final knot = _range(3, math.max(4, _bristleStart - 6));
    image.put(_broomX(knot), y0 + 3, g[5]);
    image.put(_broomX(knot + 1), y0 + 3, g[4]);
    image.put(_broomX(knot), y0 + 2, g[4]);
    // A dark outline round all of it.
    final outline = <(int, int)>[];
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < iw; x++) {
        if (air(x, y)) continue;
        if (air(x - 1, y) || air(x + 1, y) || air(x, y - 1) || air(x, y + 1)) {
          outline.add((x, y));
        }
      }
    }
    for (final (x, y) in outline) {
      final along = _bristleSide == 1 ? x - x0 : w - 1 - (x - x0);
      image.put(x, y, along < _bristleStart ? p.grassOutline : p.soilOutline);
    }
    // Twig tips poke out past the outline at the end of the bundle.
    for (var row = 2; row < 15; row += 2) {
      final end = _bristleStart + length + side - 2;
      final x = _broomX(math.min(end - (hash01(row, 1, 80) * 3).floor(), end));
      image.under(x + _bristleSide, y0 + row, straw[3]);
    }
    // Brass bindings where the straw is tied on, and a cord round it.
    for (final at in [_bristleStart - 2, _bristleStart + 1]) {
      for (var dx = 0; dx < 2; dx++) {
        final x = _broomX(at + dx);
        final depth = at + dx < _bristleStart ? 6 : 8;
        for (var row = 0; row < depth; row++) {
          final y = y0 + row;
          if (_kind(x, y) == 0) continue;
          final edge = row == 0 || row == depth - 1;
          image.put(
            x,
            y,
            edge ? p.rockOutline : (row == 1 ? p.rock[0] : p.rock[dx + 1]),
          );
        }
      }
    }
    final cord = _bristleStart + (length * 0.45).round();
    for (var row = 1; row < 12; row++) {
      final x = _broomX(cord + (row ~/ 4));
      if (_kind(x, y0 + row) == 0) continue;
      image.put(x, y0 + row, row.isEven ? p.rock[2] : p.rock[3]);
    }
    // The tip of the handle is carved round, with a shine.
    final tip = _broomX(0);
    image.put(tip, y0 + 2, g[1]);
  }

  // ── silhouette ──────────────────────────────────────────────────────────

  void _shape() {
    // Rounded ends of the top.
    final corner = w >= 40 && random.nextBool() ? [3, 1] : [2, 1];
    for (var i = 0; i < corner.length; i++) {
      capTop[i] = corner[i];
      capTop[w - 1 - i] = corner[i];
    }
    // Drips: grass hangs over the soil in uneven runs.
    var drip = 0;
    for (var x = 0; x < w; x++) {
      if (random.nextDouble() < 0.45) {
        drip = (drip + _range(-1, 1)).clamp(0, 2);
      }
      capBottom[x] = thickness + drip;
      if (random.nextDouble() < 0.07) capBottom[x] += _range(2, 3);
    }
    // Lobes: the cap swells and wraps down around both ends.
    for (final left in [true, false]) {
      if (random.nextDouble() < 0.12) continue;
      final lobe = _range(5, math.max(6, w ~/ 4));
      final depth = thickness + _range(3, 7);
      for (var i = 0; i < lobe; i++) {
        final t = (i + 0.5) / lobe;
        final round = math.sqrt(1 - math.pow(2 * t - 1, 2).toDouble());
        final bottom = thickness + ((depth - thickness) * round).round();
        final x = left ? i : w - 1 - i;
        capBottom[x] = math.max(capBottom[x], bottom);
      }
    }
    // Ends of the cap are rounded at the bottom as well.
    capBottom[0] = math.max(capTop[0] + 2, capBottom[0] - 1);
    capBottom[w - 1] = math.max(capTop[w - 1] + 2, capBottom[w - 1] - 1);

    // Soil body: a rounded wedge with an off-centre point and bumpy steps.
    final inset = w >= 40 ? 2 : 1;
    final left = inset + random.nextInt(2);
    final right = w - 1 - inset - random.nextInt(2);
    final peak = 0.36 + random.nextDouble() * 0.28;
    final fullness = 1.5 + random.nextDouble() * 1.2;
    var wobble = 0;
    var hold = 0;
    var last = 0;
    for (var x = left; x <= right; x++) {
      final u = (x - left) / math.max(1, right - left);
      final t = u <= peak ? u / peak : (1 - u) / (1 - peak);
      final f = 1 - math.pow(1 - t.clamp(0.0, 1.0), fullness).toDouble();
      if (hold > 0) {
        hold--;
      } else {
        wobble = (wobble + _range(-1, 1)).clamp(-2, 2);
        hold = random.nextInt(3);
        last = thickness + 1 + (bodyDepth * f).round() + wobble;
      }
      bodyBottom[x] = math.max(capBottom[x] + 1, last);
    }
    // Keep the outline free of one-pixel spikes.
    for (var x = left + 1; x < right; x++) {
      final a = bodyBottom[x - 1];
      final b = bodyBottom[x + 1];
      if (bodyBottom[x] > a + 1 && bodyBottom[x] > b + 1) {
        bodyBottom[x] = math.max(a, b) + 1;
      }
    }

    for (var x = 0; x < w; x++) {
      for (var y = capTop[x]; y < capBottom[x]; y++) {
        kind[(y0 + y) * image.width + x0 + x] = 1;
      }
      for (var y = capBottom[x]; y < bodyBottom[x]; y++) {
        kind[(y0 + y) * image.width + x0 + x] = 2;
      }
    }
  }

  // ── soil ────────────────────────────────────────────────────────────────

  void _paintSoil() {
    final distance = _distanceToAir(2);
    final grain = _grain();
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        if (_kind(x, y) != 2) continue;
        final edge = distance[y * image.width + x];
        if (edge == 1) {
          image.put(x, y, p.soilOutline);
          continue;
        }
        // Mid tones with a dark core deep inside the bigger islands.
        var tone = switch (edge) {
          2 => 1.6,
          3 => 2.1,
          4 => 2.6,
          5 => 3.1,
          6 => 3.7,
          7 => 4.4,
          8 => 5.0,
          _ => 5.6,
        };
        // Reflected light along the underside.
        final below = _airBelow(x, y);
        if (below == 2) tone = 0;
        if (below == 3) tone = 0.8;
        if (below == 4) tone = math.min(tone, 1.6);
        // Shade right under the grass.
        if (_kind(x, y - 1) == 1) tone += 1.0;
        tone += grain[y * image.width + x] * 1.1;
        final speck = random.nextDouble();
        if (speck < 0.035) tone -= 2;
        if (speck > 0.97) tone += 2;
        image.put(x, y, p.soil[tone.round().clamp(0, p.soil.length - 1)]);
      }
    }
  }

  /// Pixels to the air straight below; the outline itself is 1.
  int _airBelow(int x, int y) {
    var n = 0;
    while (_kind(x, y + n) == 2) {
      n++;
    }
    return n;
  }

  /// Smoothed random field in -1..1: irregular clumps two or three pixels
  /// wide, like the mottled dirt in the reference.
  List<double> _grain() {
    final width = image.width;
    final height = image.height;
    var field = List.generate(
      width * height,
      (_) => random.nextDouble() * 2 - 1,
    );
    for (var pass = 0; pass < 2; pass++) {
      final next = List.filled(width * height, 0.0);
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          var sum = 0.0;
          var count = 0;
          for (var dy = -1; dy <= 1; dy++) {
            for (var dx = -1; dx <= 1; dx++) {
              final nx = x + dx;
              final ny = y + dy;
              if (nx < 0 || ny < 0 || nx >= width || ny >= height) continue;
              sum += field[ny * width + nx];
              count++;
            }
          }
          next[y * width + x] = sum / count;
        }
      }
      field = next;
    }
    // Stretch back to the full range after blurring.
    return [for (final v in field) (v * 2.6).clamp(-1.0, 1.0)];
  }

  /// Steps to the nearest pixel that is not [target] (and not cap); 1 means
  /// the pixel touches the air.
  List<int> _distanceToAir(int target) {
    final width = image.width;
    final result = List.filled(width * image.height, 0);
    final queue = <int>[];
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < width; x++) {
        if (_kind(x, y) != target) continue;
        final touches = [
          (x - 1, y),
          (x + 1, y),
          (x, y + 1),
          (x, y - 1),
        ].any((n) => _kind(n.$1, n.$2) == 0);
        if (touches) {
          result[y * width + x] = 1;
          queue.add(y * width + x);
        }
      }
    }
    for (var head = 0; head < queue.length; head++) {
      final index = queue[head];
      final x = index % width;
      final y = index ~/ width;
      for (final (nx, ny) in [(x - 1, y), (x + 1, y), (x, y + 1), (x, y - 1)]) {
        if (_kind(nx, ny) != target) continue;
        final next = ny * width + nx;
        if (result[next] != 0) continue;
        result[next] = result[index] + 1;
        queue.add(next);
      }
    }
    return result;
  }

  // ── grass cap ───────────────────────────────────────────────────────────

  void _paintCap() {
    final g = p.grass;
    for (var cx = 0; cx < w; cx++) {
      final x = x0 + cx;
      final top = y0 + capTop[cx];
      final bottom = y0 + capBottom[cx];
      for (var y = top; y < bottom; y++) {
        final row = y - top;
        final fromBottom = bottom - 1 - y;
        final airAbove = _kind(x, y - 1) == 0;
        final airSide = _kind(x - 1, y) == 0 || _kind(x + 1, y) == 0;
        final airBelow = _kind(x, y + 1) == 0;
        int color;
        if (airAbove) {
          // The crenellated top: dark tufts with greener gaps.
          color = random.nextDouble() < 0.22 ? g[4] : p.grassOutline;
        } else if (airSide || airBelow) {
          color = p.grassOutline;
        } else if (row == 1) {
          color = random.nextDouble() < 0.2 ? g[0] : g[1];
        } else if (fromBottom == 0) {
          color = random.nextDouble() < 0.6 ? g[5] : g[4];
        } else if (fromBottom == 1) {
          color = random.nextDouble() < 0.6 ? g[3] : g[4];
        } else if (row == 2) {
          color = random.nextDouble() < 0.45 ? g[1] : g[2];
        } else {
          final r = random.nextDouble();
          color = r < 0.22 ? g[1] : (r < 0.4 ? g[3] : g[2]);
        }
        image.put(x, y, color);
      }
      // Tufts poking above the outline.
      if (capTop[cx] == 0 && random.nextDouble() < 0.2) {
        image.put(x, top - 1, random.nextBool() ? p.grassOutline : g[4]);
      }
    }
    // Grass drips into the soil just under the cap.
    for (var cx = 1; cx < w - 1; cx++) {
      if (random.nextDouble() > 0.16) continue;
      final x = x0 + cx;
      final y = y0 + capBottom[cx];
      if (_kind(x, y) != 2 || _kind(x, y + 1) != 2) continue;
      image.put(x, y, p.grass[4]);
      if (random.nextBool() && _kind(x, y + 2) == 2) {
        image.put(x, y + 1, p.grass[5]);
      }
    }
  }

  // ── details ─────────────────────────────────────────────────────────────

  void _moss() {
    final count = random.nextInt(w ~/ 22 + 2);
    for (var i = 0; i < count; i++) {
      final cx = _range(w ~/ 5, w - 1 - w ~/ 5);
      final depth = bodyBottom[cx] - capBottom[cx];
      if (depth < 6) continue;
      final x = x0 + cx;
      final y = y0 + capBottom[cx] + _range(2, depth - 3);
      final g = p.grass;
      for (final (dx, dy, c) in [
        (0, 0, g[3]),
        (1, 0, g[4]),
        (0, 1, g[4]),
        (-1, -1, g[3]),
        (1, -1, g[2]),
      ]) {
        if (_kind(x + dx, y + dy) == 2 && random.nextDouble() < 0.85) {
          image.put(x + dx, y + dy, c);
        }
      }
    }
  }

  void _roots() {
    final count = _range(3, 4 + w ~/ 18);
    final used = <int>{};
    for (var i = 0; i < count; i++) {
      final cx = _range(1, w - 2);
      if (used.any((u) => (u - cx).abs() < 3)) continue;
      used.add(cx);
      final bottom = bodyBottom[cx] >= 0 ? bodyBottom[cx] : capBottom[cx];
      final length = _range(5, 10 + w ~/ 5);
      _root(x0 + cx, y0 + bottom, length, random.nextBool() ? 1 : -1, 2);
    }
  }

  void _root(int x, int y, int length, int lean, int forks) {
    final light = p.root[0];
    final base = p.root[1];
    final dark = p.root[2];
    for (var i = 0; i < length; i++) {
      final color = i < 2
          ? dark
          : (i > length - 3
                ? light
                : (random.nextDouble() < 0.3 ? dark : base));
      image.under(x, y + i, color);
      // A thicker start, then a hairline.
      if (i < length ~/ 3 && random.nextDouble() < 0.6) {
        image.under(x - lean, y + i, dark);
      }
      if (random.nextDouble() < 0.3) x += lean;
      if (random.nextDouble() < 0.12) lean = -lean;
      if (forks > 0 && i > 2 && i < length - 3 && random.nextDouble() < 0.16) {
        forks--;
        _root(x - lean, y + i + 1, _range(3, 6), -lean, 0);
      }
    }
  }

  void _rock() {
    final cx = _range(w ~/ 4, w - 1 - w ~/ 4);
    final rw = _range(6, math.min(11, 5 + w ~/ 8));
    final rh = _range(5, math.min(8, rw - 1));
    final top = y0 + bodyBottom[cx] - _range(2, 3);
    final left = x0 + cx - rw ~/ 2;
    final cxr = (rw - 1) / 2;
    final cyr = (rh - 1) / 2;
    bool inside(int i, int j) {
      final dx = (i - cxr) / (rw / 2);
      final dy = (j - cyr) / (rh / 2);
      return dx * dx + dy * dy <= 1.0;
    }

    for (var j = -1; j <= rh; j++) {
      for (var i = -1; i <= rw; i++) {
        final x = left + i;
        final y = top + j;
        if (!inside(i, j)) {
          final edge = [
            (i - 1, j),
            (i + 1, j),
            (i, j - 1),
            (i, j + 1),
          ].any((n) => inside(n.$1, n.$2));
          // The outline only shows where the rock hangs in the air.
          if (edge && _kind(x, y) == 0) image.put(x, y, p.rockOutline);
          continue;
        }
        final shade = (i - cxr) / rw + (j - cyr) / rh;
        final r = p.rock;
        var color = shade < -0.45 ? r[0] : (shade < -0.1 ? r[1] : r[2]);
        if (shade > 0.35) color = r[3];
        if (random.nextDouble() < 0.08) color = r[3];
        image.put(x, y, color);
        kind[y * image.width + x] = 3;
      }
    }
  }

  void _vines() {
    final count = random.nextDouble() < 0.4 ? 0 : _range(1, 2);
    final g = p.grass;
    for (var i = 0; i < count; i++) {
      final nearLeft = random.nextBool();
      final reach = math.max(1, w ~/ 7);
      final cx = nearLeft ? _range(0, reach) : _range(w - 1 - reach, w - 1);
      var x = x0 + cx;
      final y = y0 + capBottom[cx] - 1;
      final length = _range(7, 10 + w ~/ 4);
      for (var k = 0; k < length; k++) {
        image.put(x, y + k, k.isEven ? g[4] : g[5]);
        // Leaves on alternating sides, lighter on top.
        if (k % 2 == 1 && k < length - 1) {
          final side = (k ~/ 2).isEven ? 1 : -1;
          image.put(x + side, y + k, g[2]);
          image.put(x + side, y + k - 1, g[1]);
          if (random.nextDouble() < 0.45) image.put(x + side * 2, y + k, g[3]);
        }
        if (random.nextDouble() < 0.1) x += random.nextBool() ? 1 : -1;
      }
      image.put(x, y + length, g[2]);
      image.put(x + 1, y + length, g[3]);
      image.put(x, y + length + 1, g[4]);
    }
  }

  /// Grass creeping down one side of a big island.
  void _mossySide() {
    if (w < 48 || random.nextDouble() > 0.4) return;
    final left = random.nextBool();
    final g = p.grass;
    for (var cx = 0; cx < w; cx++) {
      final column = left ? cx : w - 1 - cx;
      if (column > w * 0.3 && column < w * 0.7) continue;
      final x = x0 + (left ? cx : w - 1 - cx);
      final bottom = bodyBottom[left ? cx : w - 1 - cx];
      if (bottom < 0) continue;
      // The outer soil pixels of this column become a grassy rim.
      final y = y0 + bottom - 1;
      final band = column < w * 0.18 || column > w * 0.82 ? 3 : 2;
      for (var k = 0; k < band; k++) {
        if (_kind(x, y - k) != 2) break;
        image.put(x, y - k, k == 0 ? p.grassOutline : (k == 1 ? g[2] : g[1]));
      }
    }
  }

  void _grass() {
    final g = p.grass;
    var cx = _range(0, 4);
    while (cx < w) {
      if (capTop[cx] != 0) {
        cx++;
        continue;
      }
      final roll = random.nextDouble();
      if (roll < 0.24) {
        // A clump of blades, the middle one tallest.
        final blades = _range(1, 4);
        final tall = _range(5, 13);
        for (var b = 0; b < blades && cx + b < w; b++) {
          final middle = (b - (blades - 1) / 2).abs();
          final height = math.max(2, tall - (middle * _range(1, 3)).round());
          _blade(x0 + cx + b, y0 - 1, height);
        }
        cx += blades + _range(2, 5);
      } else if (roll < 0.29) {
        _flower(x0 + cx, y0 - 1);
        cx += _range(3, 6);
      } else if (roll < 0.297 && w >= 34) {
        _mushroom(x0 + cx, y0 - 1);
        cx += _range(5, 8);
      } else {
        cx += _range(1, 3);
      }
    }
    // Short tufts all along the edge keep the top from looking cut.
    for (var c = 0; c < w; c++) {
      if (capTop[c] == 0 && random.nextDouble() < 0.16) {
        image.under(x0 + c, y0 - 1, random.nextBool() ? g[3] : g[4]);
      }
    }
  }

  void _blade(int x, int y, int height) {
    final g = p.grass;
    final lean = random.nextInt(3) - 1;
    final curl = height >= 7 && random.nextDouble() < 0.3;
    final dark = random.nextDouble() < 0.2;
    for (var i = 0; i < height; i++) {
      final t = i / height;
      final color = dark
          ? (t < 0.5 ? g[5] : g[4])
          : (t < 0.2 ? g[3] : (t < 0.65 ? g[2] : g[1]));
      image.under(x, y - i, color);
      if (lean != 0 && i == (height * 0.6).floor()) x += lean;
    }
    if (curl) {
      final side = lean == 0 ? 1 : lean;
      image.under(x + side, y - height, g[2]);
      image.under(x + side * 2, y - height + 1, g[1]);
      image.under(x + side * 2, y - height + 2, g[2]);
    } else if (!dark) {
      image.under(x, y - height, g[1]);
    }
  }

  void _flower(int x, int y) {
    final (petal, centre) = p.flowers[random.nextInt(p.flowers.length)];
    final stem = _range(2, 5);
    for (var i = 0; i < stem; i++) {
      image.under(x, y - i, p.grass[i < 2 ? 4 : 3]);
    }
    final top = y - stem;
    if (random.nextBool()) {
      // A round head.
      image.put(x, top, centre);
      image.put(x - 1, top, petal);
      image.put(x + 1, top, petal);
      image.put(x, top - 1, petal);
      image.put(x, top + 1, petal);
    } else {
      // A small cluster.
      image.put(x, top, petal);
      image.put(x + 1, top, petal);
      image.put(x, top - 1, centre);
      image.put(x + 1, top - 1, petal);
    }
    if (random.nextBool()) image.under(x + 1, y - 1, p.grass[2]);
  }

  void _mushroom(int x, int y) {
    final red = random.nextBool();
    final cap = red ? p.mushroom[0] : 0xFFC08A5A;
    final spot = red ? p.mushroom[1] : 0xFFE0B482;
    final stem = p.mushroom[2];
    image.under(x, y, stem);
    image.under(x, y - 1, stem);
    for (var i = -2; i <= 2; i++) {
      image.put(x + i, y - 2, i.abs() == 2 ? p.soilOutline : cap);
    }
    for (var i = -1; i <= 1; i++) {
      image.put(x + i, y - 3, i == 0 ? spot : cap);
    }
    image.put(x - 1, y - 2, spot);
  }

  // ── Ice Peak ────────────────────────────────────────────────────────────

  /// Glacier ice: light towards the rim, deep blue inside, crossed by a
  /// lattice of bright cracks and a few dark ones.
  void _paintIce() {
    final distance = _distanceToAir(2);
    final slant = random.nextInt(7);
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        if (_kind(x, y) != 2) continue;
        final edge = distance[y * image.width + x];
        if (edge == 1) {
          image.put(x, y, p.soilOutline);
          continue;
        }
        var tone = switch (edge) {
          2 => 1.2,
          3 => 2.0,
          4 => 2.8,
          5 => 3.6,
          6 => 4.4,
          _ => 5.2,
        };
        final below = _airBelow(x, y);
        if (below == 2) tone = 0.4;
        if (below == 3) tone = math.min(tone, 1.2);
        if (_kind(x, y - 1) == 1) tone += 1.2;
        // A lattice of bright cracks crossing each other both ways, as in
        // old glacier ice; where two meet the light flares white.
        final band = (x + slant - y * 0.7) % 9;
        final cross = (x + slant * 2 + y * 0.8) % 11;
        final one = band < 1;
        final other = cross < 1;
        if (one) tone -= 2.2;
        if (other) tone -= 1.9;
        if (one && other) tone = 0;
        if (!one && band < 1.8) tone -= 0.8;
        if (!other && cross < 1.8) tone -= 0.6;
        if (random.nextDouble() < 0.012) tone = 0;
        image.put(x, y, p.soil[tone.round().clamp(0, p.soil.length - 1)]);
      }
    }
    // Cracks wander down through the ice.
    final cracks = random.nextInt(w ~/ 20 + 2);
    for (var i = 0; i < cracks; i++) {
      var x = x0 + _range(3, w - 4);
      var y = y0 + capBottom[x - x0] + 1;
      for (var k = 0; k < _range(3, 7); k++) {
        if (_kind(x, y) != 2) break;
        image.put(x, y, p.soil[6]);
        y += 1;
        if (random.nextDouble() < 0.5) x += random.nextBool() ? 1 : -1;
      }
    }
  }

  /// A thick cap of snow: a crisp outline, bright on top and blue in the
  /// shade where it overhangs the ice.
  void _paintSnow() {
    final g = p.grass;
    for (var cx = 0; cx < w; cx++) {
      final x = x0 + cx;
      final top = y0 + capTop[cx];
      final bottom = y0 + capBottom[cx];
      for (var y = top; y < bottom; y++) {
        final row = y - top;
        final fromBottom = bottom - 1 - y;
        final airAbove = _kind(x, y - 1) == 0;
        final airSide = _kind(x - 1, y) == 0 || _kind(x + 1, y) == 0;
        final airBelow = _kind(x, y + 1) == 0;
        int color;
        if (airAbove || airSide || airBelow) {
          color = p.grassOutline;
        } else if (row == 1) {
          color = random.nextDouble() < 0.7 ? g[0] : g[1];
        } else if (fromBottom == 0) {
          color = random.nextDouble() < 0.6 ? g[5] : g[4];
        } else if (fromBottom == 1) {
          color = g[4];
        } else if (row == 2) {
          color = g[1];
        } else {
          color = random.nextDouble() < 0.25 ? g[3] : g[2];
        }
        image.put(x, y, color);
      }
    }
    // Sparkles in the snow.
    for (var i = 0; i < w ~/ 6; i++) {
      final cx = _range(1, w - 2);
      final y = y0 + capTop[cx] + _range(2, 3);
      if (_kind(x0 + cx, y) == 1 && y < y0 + capBottom[cx] - 2) {
        image.put(x0 + cx, y, g[0]);
      }
    }
  }

  /// Icicles hang from the underside and from the snow at both ends.
  void _icicles() {
    final count = _range(4, 5 + w ~/ 10);
    final used = <int>{};
    for (var i = 0; i < count; i++) {
      final cx = _range(1, w - 2);
      if (used.any((u) => (u - cx).abs() < 2)) continue;
      used.add(cx);
      final fromIce = bodyBottom[cx] >= 0;
      final bottom = fromIce ? bodyBottom[cx] : capBottom[cx];
      final length = fromIce ? _range(3, 6 + w ~/ 9) : _range(2, 4);
      _icicle(x0 + cx, y0 + bottom, length);
    }
  }

  void _icicle(int x, int y, int length) {
    final c = p.root;
    for (var i = 0; i < length; i++) {
      final wide = i < length ~/ 2;
      image.under(x, y + i, i == length - 1 ? c[0] : c[1]);
      if (wide) image.under(x + 1, y + i, c[2]);
    }
    image.under(x - 1, y, c[2]);
  }

  /// Snowy pines, ice crystals and drifts on top.
  void _snowTop() {
    var cx = _range(1, 5);
    while (cx < w - 1) {
      if (capTop[cx] != 0) {
        cx++;
        continue;
      }
      final roll = random.nextDouble();
      if (roll < 0.11 && cx > 3 && cx < w - 4) {
        _pine(x0 + cx, y0 - 1, _range(6, 11));
        cx += _range(6, 9);
      } else if (roll < 0.2) {
        _crystal(x0 + cx, y0 - 1);
        cx += _range(3, 6);
      } else if (roll < 0.42) {
        // A low drift: one or two pixels of snow above the line.
        final length = _range(2, 4);
        for (var k = 0; k < length && cx + k < w; k++) {
          image.under(x0 + cx + k, y0 - 1, p.grass[k == 0 ? 2 : 1]);
        }
        cx += length + _range(2, 4);
      } else {
        cx += _range(1, 3);
      }
    }
  }

  void _pine(int x, int y, int height) {
    const needles = [0xFF1D5A4A, 0xFF143F37, 0xFF0D2B28];
    const trunk = 0xFF4A3426;
    image.under(x, y, trunk);
    final tiers = height - 1;
    for (var i = 0; i < tiers; i++) {
      final row = y - 1 - i;
      // Three stacked cones, wider at the bottom of each.
      final inTier = i % (tiers ~/ 3 + 1);
      final half = math.max(0, (tiers - i) ~/ 2 - inTier ~/ 2);
      for (var dx = -half; dx <= half; dx++) {
        final edge = dx.abs() == half;
        final top = inTier == tiers ~/ 3 || i == tiers - 1;
        final color = top || (edge && i.isEven)
            ? p.grass[1]
            : (dx < 0 ? needles[0] : (dx == 0 ? needles[1] : needles[2]));
        image.under(x + dx, row, color);
      }
    }
    image.under(x, y - tiers - 1, p.grass[0]);
  }

  void _crystal(int x, int y) {
    final (shine, core) = p.flowers[random.nextInt(p.flowers.length)];
    final height = _range(2, 4);
    for (var i = 0; i < height; i++) {
      image.under(x, y - i, i == height - 1 ? core : shine);
    }
    if (random.nextBool()) {
      image.under(x + 1, y, shine);
      image.under(x + 1, y - 1, core);
    }
    image.under(x - 1, y, p.root[2]);
  }

  // ── Moon ────────────────────────────────────────────────────────────────

  /// A meteorite: an irregular boulder of dark, pitted stone. Its top was
  /// sheared flat where the ball lands; below that it bulges out wider than
  /// the top and rounds off underneath. The outline runs through a ring of
  /// uneven corners, softened, so every rock is lumpy in its own way.
  void _meteoriteShape() {
    final corner = w >= 40 ? [2, 1] : [1];
    for (var i = 0; i < corner.length; i++) {
      capTop[i] = corner[i];
      capTop[w - 1 - i] = corner[i];
    }
    for (var x = 0; x < w; x++) {
      capBottom[x] = capTop[x] + 2 + (random.nextDouble() < 0.3 ? 1 : 0);
    }
    final half = w / 2;
    final bulge = (w * 0.14).round().clamp(2, side - 2);
    final a = half + bulge;
    var b = a * (0.68 + random.nextDouble() * 0.2);
    var c = b * math.sqrt(1 - (half / a) * (half / a));
    final room = image.height - y0 - 9;
    if (c + b > room) {
      final k = room / (c + b);
      b *= k;
      c *= k;
    }
    // Uneven corners round the rock, softened into lumps and flats.
    final corners = 8 + random.nextInt(5);
    var radii = [
      for (var i = 0; i < corners; i++) 0.8 + random.nextDouble() * 0.24,
    ];
    radii = [
      for (var i = 0; i < corners; i++)
        (radii[(i - 1 + corners) % corners] +
                radii[i] * 2 +
                radii[(i + 1) % corners]) /
            4,
    ];
    final phase = random.nextDouble() * math.pi * 2;
    double reach(double angle) {
      final t = (angle / (2 * math.pi) % 1) * corners;
      final i = t.floor();
      final f = t - i;
      final from = radii[i % corners];
      final to = radii[(i + 1) % corners];
      return from + (to - from) * f + 0.025 * math.sin(angle * 13 + phase);
    }

    final centre = x0 + half;
    final middle = y0 + c;
    for (var y = y0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final dx = (x + 0.5 - centre) / a;
        final dy = (y + 0.5 - middle) / b;
        final d = math.sqrt(dx * dx + dy * dy);
        final cx = x - x0;
        final top = cx >= 0 && cx < w;
        if (d > reach(math.atan2(dy, dx))) {
          // The walkable top always reaches down into the rock.
          if (!top || y - y0 >= capBottom[cx] + 2) continue;
        }
        final row = y - y0;
        if (top && row < capTop[cx]) continue;
        kind[y * image.width + x] = top && row < capBottom[cx] ? 1 : 2;
        if (top) bodyBottom[cx] = math.max(bodyBottom[cx], row + 1);
      }
    }
    for (var cx = 0; cx < w; cx++) {
      bodyBottom[cx] = math.max(bodyBottom[cx], capBottom[cx] + 2);
    }
  }

  /// The rock of a meteorite, lit like a real boulder. Every pixel gets a
  /// height: a rounded dome over the whole rock, broad lumps and fine grit
  /// on it, and shallow thumbprint pits where it melted on the way down.
  /// The slope of that relief, lit from the upper left, picks the tone, so
  /// lumps, pits and edges catch the light and cast their own shade.
  void _paintMeteorite() {
    final width = image.width;
    final height = image.height;
    final solid = [for (final k in kind) k != 0];
    // How far each pixel is from the air: a chamfer distance.
    final far = List<double>.filled(width * height, 0);
    for (var i = 0; i < far.length; i++) {
      far[i] = solid[i] ? 1e9 : 0;
    }
    void relax(int i, int j, double step) {
      if (far[j] + step < far[i]) far[i] = far[j] + step;
    }

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final i = y * width + x;
        if (!solid[i]) continue;
        if (x == 0 || y == 0) {
          far[i] = 1;
          continue;
        }
        relax(i, i - 1, 1);
        relax(i, i - width, 1);
        relax(i, i - width - 1, 1.41);
        if (x < width - 1) relax(i, i - width + 1, 1.41);
      }
    }
    for (var y = height - 1; y >= 0; y--) {
      for (var x = width - 1; x >= 0; x--) {
        final i = y * width + x;
        if (!solid[i]) continue;
        if (x == width - 1 || y == height - 1) {
          far[i] = 1;
          continue;
        }
        relax(i, i + 1, 1);
        relax(i, i + width, 1);
        relax(i, i + width + 1, 1.41);
        if (x > 0) relax(i, i + width - 1, 1.41);
      }
    }
    // Soft value noise for the lumps.
    final seed = random.nextInt(1 << 20);
    double noise(double x, double y, int salt) {
      final ix = x.floor();
      final iy = y.floor();
      final fx = x - ix;
      final fy = y - iy;
      double s(double k) => k * k * (3 - 2 * k);
      final a = hash01(ix, iy, seed + salt);
      final b = hash01(ix + 1, iy, seed + salt);
      final c = hash01(ix, iy + 1, seed + salt);
      final d = hash01(ix + 1, iy + 1, seed + salt);
      final top = a + (b - a) * s(fx);
      final bottom = c + (d - c) * s(fx);
      return top + (bottom - top) * s(fy);
    }

    final relief = List<double>.filled(width * height, -9);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final i = y * width + x;
        if (!solid[i]) continue;
        relief[i] =
            math.sqrt(far[i]) * 2.6 +
            (noise(x / 9, y / 9, 1) - 0.5) * 3.2 +
            (noise(x / 3.5, y / 3.5, 2) - 0.5) * 1.3 +
            (hash01(x, y, seed + 3) - 0.5) * 0.35;
      }
    }
    // Thumbprint pits, each with a slightly raised lip.
    final pits = <(double, double, double)>[];
    final count = 3 + w ~/ 7;
    for (var tries = 0; tries < count * 8 && pits.length < count; tries++) {
      final r = 1.4 + random.nextDouble() * 2.2;
      final px = random.nextInt(width);
      final py = y0 + 4 + random.nextInt(math.max(1, height - y0 - 4));
      final i = py * width + px;
      if (!solid[i] || far[i] < r + 1.5) continue;
      if (pits.any((q) => (q.$1 - px).abs() + (q.$2 - py).abs() < q.$3 + r)) {
        continue;
      }
      pits.add((px + 0.5, py + 0.5, r));
      final depth = r * (0.55 + random.nextDouble() * 0.35);
      for (var y = (py - r - 1).floor(); y <= py + r + 1; y++) {
        for (var x = (px - r - 1).floor(); x <= px + r + 1; x++) {
          if (!image.contains(x, y) || !solid[y * width + x]) continue;
          final d = math.sqrt(
            math.pow(x + 0.5 - px - 0.5, 2) + math.pow(y + 0.5 - py - 0.5, 2),
          );
          if (d < r) {
            relief[y * width + x] -= depth * (1 - (d / r) * (d / r));
          } else if (d < r + 1) {
            relief[y * width + x] += 0.35;
          }
        }
      }
    }
    double at(int x, int y, double fallback) {
      if (!image.contains(x, y)) return fallback;
      final v = relief[y * width + x];
      return v < -8 ? fallback : v;
    }

    // Light from the upper left and a little in front.
    const lx = -0.6, ly = -0.52, lz = 0.6;
    final tones = p.soil;
    // The rock as a whole is a ball: its far side, lower right, is in
    // shadow whatever the lumps do.
    var top = height;
    var bottom = 0;
    for (var i = 0; i < solid.length; i++) {
      if (!solid[i]) continue;
      top = math.min(top, i ~/ width);
      bottom = math.max(bottom, i ~/ width);
    }
    final middleX = x0 + w / 2;
    final middleY = (top + bottom) / 2;
    final spanX = w / 2 + side - x0 + 1.0;
    final spanY = math.max(1.0, (bottom - top) / 2);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final i = y * width + x;
        if (kind[i] != 2) continue;
        final h = relief[i];
        final gx = (at(x + 1, y, h - 2.5) - at(x - 1, y, h - 2.5)) / 2;
        final gy = (at(x, y + 1, h - 2.5) - at(x, y - 1, h - 2.5)) / 2;
        final len = math.sqrt(gx * gx + gy * gy + 1);
        final nx = -gx / len;
        final ny = -gy / len;
        final nz = 1 / len;
        final lambert = math.max(0.0, nx * lx + ny * ly + nz * lz);
        // Folds and pits hold shadow.
        final around =
            (at(x + 1, y, h) +
                at(x - 1, y, h) +
                at(x, y + 1, h) +
                at(x, y - 1, h)) /
            4;
        final hollow = (around - h).clamp(0.0, 2.0);
        final ball =
            ((x - middleX) / spanX * 0.75 + (y - middleY) / spanY * 0.9).clamp(
              -1.0,
              1.3,
            );
        var shade =
            (1 - lambert) * 5.0 +
            ball * 2.1 +
            1.2 +
            hollow * 0.9 +
            (bayer(x, y) - 0.5) * 0.7;
        // Light thrown back from the ground below catches the underside.
        if (ny > 0.5 && far[i] < 3) shade -= 1.2;
        var tone = shade.round().clamp(0, tones.length - 1);
        final edge = far[i] < 1.2;
        if (edge) {
          // A dark rim, softer on the lit shoulder.
          tone = lambert > 0.55 ? math.max(tone, 4) : -1;
        }
        image.put(x, y, tone < 0 ? p.soilOutline : tones[tone]);
      }
    }
    // Some are still warm from their fall: a dull glow deep in the pits on
    // the lower right.
    if (random.nextDouble() < 0.45) {
      for (final (px, py, r) in pits) {
        if (px < x0 + w * 0.45 || r < 2) continue;
        final x = px.floor();
        final y = py.floor();
        image.put(x, y, 0xFFB8461E);
        image.put(x + 1, y, 0xFF7A2C1A);
        image.put(x, y + 1, 0xFF7A2C1A);
      }
    }
  }

  /// Grey dust settled on the flat top: a crisp outline, a lit surface
  /// and a ragged lower edge where it spills over the rock.
  void _paintDust() {
    final g = p.grass;
    for (var cx = 0; cx < w; cx++) {
      final x = x0 + cx;
      final top = y0 + capTop[cx];
      final bottom = y0 + capBottom[cx];
      for (var y = top; y < bottom; y++) {
        final row = y - top;
        final air =
            _kind(x, y - 1) == 0 ||
            _kind(x - 1, y) == 0 ||
            _kind(x + 1, y) == 0 ||
            _kind(x, y + 1) == 0;
        int color;
        if (air) {
          color = p.grassOutline;
        } else if (row == 1) {
          color = random.nextDouble() < 0.2 ? g[1] : g[2];
        } else {
          color = random.nextDouble() < 0.3 ? g[4] : g[3];
        }
        image.put(x, y, color);
      }
      // Dust trickles a pixel or two down into the rock.
      final spill = random.nextDouble() < 0.35 ? _range(1, 2) : 0;
      for (var k = 0; k < spill; k++) {
        final y = bottom + k;
        if (_kind(x, y) != 2 || _kind(x, y + 1) == 0) break;
        image.put(x, y, k == 0 ? g[4] : g[5]);
      }
    }
  }

  /// Small rocks drift under the island, held by nothing.
  void _pebbles() {
    final count = _range(1, 2 + w ~/ 16);
    for (var i = 0; i < count; i++) {
      final cx = _range(2, w - 4);
      if (bodyBottom[cx] < 0) continue;
      final x = x0 + cx;
      final y = y0 + bodyBottom[cx] + _range(3, 8);
      final wide = random.nextBool() ? 3 : 2;
      for (var dy = 0; dy < 2; dy++) {
        for (var dx = 0; dx < wide; dx++) {
          final lit = dy == 0 && dx < wide - 1;
          image.under(x + dx, y + dy, lit ? p.root[0] : p.root[2]);
        }
      }
      if (wide == 3) image.put(x + 1, y + 1, p.root[1]);
    }
  }

  /// Boulders and the odd glowing crystal on the dust.
  void _moonTop() {
    var cx = _range(1, 6);
    while (cx < w - 1) {
      if (capTop[cx] != 0) {
        cx++;
        continue;
      }
      final roll = random.nextDouble();
      if (roll < 0.09) {
        final size = _range(2, 3);
        for (var dy = 0; dy < size; dy++) {
          for (var dx = 0; dx <= size; dx++) {
            final edge = dy == size - 1 || dx == 0 || dx == size;
            image.under(
              x0 + cx + dx,
              y0 - 1 - dy,
              edge ? p.rockOutline : (dx < size / 2 ? p.rock[0] : p.rock[2]),
            );
          }
        }
        cx += size + _range(3, 6);
      } else if (roll < 0.3) {
        image.under(x0 + cx, y0 - 1, p.grass[3]);
        cx += _range(2, 4);
      } else {
        cx += _range(1, 3);
      }
    }
  }

  // ── Ember Lands ─────────────────────────────────────────────────────────

  /// A crust of cooled lava: a crisp outline, a warm lit rim and dark crust
  /// split by glowing seams.
  void _paintCrust() {
    final g = p.grass;
    for (var cx = 0; cx < w; cx++) {
      final x = x0 + cx;
      final top = y0 + capTop[cx];
      final bottom = y0 + capBottom[cx];
      for (var y = top; y < bottom; y++) {
        final row = y - top;
        final fromBottom = bottom - 1 - y;
        final air =
            _kind(x, y - 1) == 0 ||
            _kind(x - 1, y) == 0 ||
            _kind(x + 1, y) == 0 ||
            _kind(x, y + 1) == 0;
        int color;
        if (air) {
          color = p.grassOutline;
        } else if (row == 1) {
          color = random.nextDouble() < 0.3 ? g[0] : g[1];
        } else if (fromBottom <= 1) {
          color = fromBottom == 0 ? g[5] : g[4];
        } else {
          final r = random.nextDouble();
          color = r < 0.15 ? g[1] : (r < 0.55 ? g[3] : g[2]);
        }
        image.put(x, y, color);
      }
    }
    // Seams of lava still glowing through the crust.
    final seams = _range(1, 2 + w ~/ 16);
    for (var i = 0; i < seams; i++) {
      var cx = _range(2, w - 3);
      var y = y0 + capTop[cx] + 2;
      final step = random.nextBool() ? 1 : -1;
      final length = _range(4, 9);
      for (var k = 0; k < length; k++) {
        final x = x0 + cx;
        if (cx < 1 || cx > w - 2) break;
        final here = image.at(x, y);
        if (_kind(x, y) != 1 || here == p.grassOutline) break;
        final end = k == 0 || k == length - 1;
        image.put(x, y, end ? p.root[2] : (k.isEven ? p.root[0] : p.root[1]));
        cx += step;
        if (random.nextDouble() < 0.35) y += 1;
        if (y >= y0 + capBottom[cx.clamp(0, w - 1)] - 1) y -= 1;
      }
    }
  }

  /// Veins of lava wander down through the basalt.
  void _lavaVeins() {
    final count = _range(1, 2 + w ~/ 18);
    for (var i = 0; i < count; i++) {
      var x = x0 + _range(3, w - 4);
      var y = y0 + capBottom[x - x0] + 1;
      final length = _range(4, 10);
      for (var k = 0; k < length; k++) {
        if (_kind(x, y) != 2 || image.at(x, y) == p.soilOutline) break;
        image.put(x, y, k.isEven ? p.root[1] : p.root[0]);
        if (_kind(x + 1, y) == 2 && image.at(x + 1, y) != p.soilOutline) {
          image.put(x + 1, y, p.root[2]);
        }
        y += 1;
        if (random.nextDouble() < 0.45) x += random.nextBool() ? 1 : -1;
      }
    }
  }

  /// Lava drips off the underside, hot at the tip, some as falling drops.
  void _lavaDrips() {
    final count = _range(2, 3 + w ~/ 14);
    final used = <int>{};
    for (var i = 0; i < count; i++) {
      final cx = _range(2, w - 3);
      if (bodyBottom[cx] < 0 || used.any((u) => (u - cx).abs() < 3)) continue;
      used.add(cx);
      final x = x0 + cx;
      final y = y0 + bodyBottom[cx];
      final length = _range(2, 5);
      for (var k = 0; k < length; k++) {
        final tip = k == length - 1;
        image.under(
          x,
          y + k,
          tip ? p.root[0] : (k == 0 ? p.root[2] : p.root[1]),
        );
      }
      if (random.nextBool()) {
        image.under(x, y + length + _range(1, 2), p.root[0]);
      }
    }
  }

  /// Small flames, obsidian shards, charred trees and embers on top.
  void _fireTop() {
    var cx = _range(1, 5);
    while (cx < w - 1) {
      if (capTop[cx] != 0) {
        cx++;
        continue;
      }
      final x = x0 + cx;
      final roll = random.nextDouble();
      if (roll < 0.1 && cx > 2 && cx < w - 3) {
        _flame(x, y0 - 1, _range(3, 5));
        cx += _range(4, 7);
      } else if (roll < 0.17 && cx > 3 && cx < w - 4) {
        _charredTree(x, y0 - 1, _range(5, 8));
        cx += _range(6, 9);
      } else if (roll < 0.26) {
        // An obsidian shard with a glint.
        final height = _range(2, 4);
        for (var k = 0; k < height; k++) {
          image.under(x, y0 - 1 - k, k == height - 1 ? p.rock[0] : p.rock[2]);
        }
        image.under(x + 1, y0 - 1, p.rock[3]);
        cx += _range(3, 5);
      } else if (roll < 0.34) {
        image.under(x, y0 - _range(2, 5), p.root[random.nextInt(2)]);
        cx += _range(2, 4);
      } else {
        cx += _range(1, 3);
      }
    }
  }

  void _flame(int x, int y, int height) {
    final c = p.root;
    for (var k = 0; k < height; k++) {
      final up = y - k;
      final tip = k == height - 1;
      image.under(x, up, tip ? c[0] : (k == 0 ? c[2] : c[1]));
      if (!tip && k < height - 2) {
        image.under(x - 1, up, k == 0 ? c[2] : c[1]);
        image.under(x + 1, up, c[2]);
      }
    }
    image.under(x + 1, y - height + 1, c[0]);
  }

  void _charredTree(int x, int y, int height) {
    const bark = 0xFF1A1014;
    const lit = 0xFF4A3638;
    for (var k = 0; k < height; k++) {
      image.under(x, y - k, k.isEven ? bark : lit);
    }
    final fork = y - height + 2;
    image.under(x - 1, fork, bark);
    image.under(x - 2, fork - 1, bark);
    image.under(x + 1, fork - 1, lit);
    image.under(x + 2, fork - 2, bark);
    image.under(x + 1, y - height + 1, bark);
  }
}
