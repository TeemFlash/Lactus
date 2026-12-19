import 'dart:math' as math;
import 'dart:typed_data';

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

/// How an island is dressed: grass and soil in Pixel Lands, a strip of
/// track on bricks in Rail Rush, a neon rooftop in Comic Verse.
enum IslandStyle { grass, track, rooftop }

/// One generated island: its pixels plus where the walkable top sits.
class IslandPixels {
  IslandPixels(this.image, {required this.originX, required this.surfaceY});

  final PixelImage image;

  /// Column under the island's centre.
  final int originX;

  /// Row of the top outline; the ball rests on its upper edge.
  final int surfaceY;
}

/// Builds a floating island. In the Pixel Lands style it has a thick bumpy
/// grass cap, a tapered soil body with a dark core, hanging roots, rocks,
/// vines, tall grass and flowers. Every [seed] gives a different island.
IslandPixels generateIsland({
  required int seed,
  required int width,
  IslandStyle style = IslandStyle.grass,
  IslandPalette palette = pixelLandsIslands,
}) => _IslandBuilder(
  math.Random(seed),
  math.max(16, width),
  palette,
  style,
).build();

class _IslandBuilder {
  _IslandBuilder(this.random, this.w, this.p, this.style);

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
    w + 2 * _side,
    _top + thickness + bodyDepth + 30,
  );

  /// Cap rows per column, relative to the walkable line (row 0).
  late final List<int> capTop = List.filled(w, 0);
  late final List<int> capBottom = List.filled(w, 0);
  late final List<int> bodyBottom = List.filled(w, -1);

  /// 1 = cap, 2 = soil.
  late final List<int> kind = List.filled(image.width * image.height, 0);

  int _kind(int x, int y) =>
      image.contains(x, y) ? kind[y * image.width + x] : 0;

  int get x0 => _side;
  int get y0 => _top;

  IslandPixels build() {
    _shape();
    switch (style) {
      case IslandStyle.grass:
        _paintSoil();
        _paintCap();
        _mossySide();
        _moss();
        _roots();
        if (random.nextDouble() < 0.55) _rock();
        _vines();
        _grass();
      case IslandStyle.track:
        _paintBricks();
        _paintTrack();
        _graffiti();
        _cables();
        _coins();
      case IslandStyle.rooftop:
        _paintBuilding();
        _paintRoof();
        _drips();
        _rooftopProps();
    }
    return IslandPixels(image, originX: x0 + w ~/ 2, surfaceY: y0);
  }

  int _range(int min, int max) => min + random.nextInt(max - min + 1);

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

  // ── Rail Rush: a strip of track on a chunk of brick wall ─────────────────

  static const _mortar = 0xFFF3D6C2;
  static const _bricks = [
    0xFFF08A6C,
    0xFFE47A5E,
    0xFFD46C52,
    0xFFC25E48,
    0xFFAD513F,
    0xFF934437,
    0xFF7A3A30,
  ];
  static const _brickOutline = 0xFF3A2026;

  void _paintBricks() {
    final distance = _distanceToAir(2);
    final grain = _grain();
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        if (_kind(x, y) != 2) continue;
        final edge = distance[y * image.width + x];
        if (edge == 1) {
          image.put(x, y, _brickOutline);
          continue;
        }
        // Courses two pixels high, bricks four wide, every other row offset.
        final row = (y - y0) ~/ 3;
        final mortar = (y - y0) % 3 == 2 || (x + (row.isOdd ? 2 : 0)) % 5 == 0;
        var tone = switch (edge) {
          2 => 1.0,
          3 => 1.6,
          4 => 2.2,
          5 => 2.8,
          6 => 3.4,
          _ => 4.2,
        };
        if (_airBelow(x, y) == 2) tone = 0.3;
        tone += grain[y * image.width + x] * 0.9;
        if (mortar) {
          image.put(x, y, tone > 3.2 ? _bricks[2] : _mortar);
        } else {
          // Each brick keeps one tone, with an odd darker one here and there.
          final brick = (x + (row.isOdd ? 2 : 0)) ~/ 5 * 31 + row * 17;
          final odd = ((brick * 2654435761) >> 7) & 7;
          if (odd == 0) tone += 1.2;
          image.put(x, y, _bricks[tone.round().clamp(0, _bricks.length - 1)]);
        }
      }
    }
  }

  void _paintTrack() {
    const outline = 0xFF2B2E3A;
    const railShine = 0xFFF2F6FC;
    const rail = 0xFFA9B4C6;
    const railDark = 0xFF6E7A8E;
    const sleeper = 0xFF8A5A36;
    const sleeperDark = 0xFF5E3C24;
    const ballast = [0xFFC9C0B6, 0xFFAFA59B, 0xFF8F857C];
    final sleeperPhase = random.nextInt(4);
    for (var cx = 0; cx < w; cx++) {
      final x = x0 + cx;
      final top = y0 + capTop[cx];
      final bottom = y0 + capBottom[cx];
      for (var y = top; y < bottom; y++) {
        final row = y - top;
        final airAbove = _kind(x, y - 1) == 0;
        final airSide = _kind(x - 1, y) == 0 || _kind(x + 1, y) == 0;
        final airBelow = _kind(x, y + 1) == 0;
        int color;
        if (airAbove || airSide || airBelow) {
          color = outline;
        } else if (row == 1) {
          color = railShine;
        } else if (row == 2) {
          color = rail;
        } else if (row == 3) {
          color = railDark;
        } else {
          // Sleepers stand in the gravel under the rail.
          final onSleeper = (cx + sleeperPhase) % 4 < 2;
          if (onSleeper) {
            color = row == 4 ? sleeper : sleeperDark;
          } else {
            color = ballast[(random.nextDouble() * 3).floor()];
          }
        }
        image.put(x, y, color);
      }
    }
  }

  void _graffiti() {
    if (random.nextDouble() < 0.35) return;
    const colors = [0xFFFF4FA0, 0xFF39C6FF, 0xFFFFD21F, 0xFF7CFF5B];
    final color = colors[random.nextInt(colors.length)];
    final cx = _range(w ~/ 4, w - 1 - w ~/ 4);
    final depth = bodyBottom[cx] - capBottom[cx];
    if (depth < 7) return;
    var x = x0 + cx - 5;
    var y = y0 + capBottom[cx] + _range(2, depth - 4);
    // A loopy tag, a few strokes long.
    for (var i = 0; i < 12; i++) {
      if (_kind(x, y) == 2) image.put(x, y, color);
      if (_kind(x, y + 1) == 2 && i.isEven) image.put(x, y + 1, 0xFFFFFFFF);
      x += 1;
      y += (i % 4 < 2) ? -1 : 1;
    }
  }

  void _cables() {
    const cable = 0xFF2B2E3A;
    const plug = 0xFFFFD21F;
    final count = _range(1, 2 + w ~/ 30);
    for (var i = 0; i < count; i++) {
      final cx = _range(2, w - 3);
      final length = _range(5, 9 + w ~/ 7);
      var x = x0 + cx;
      final y = y0 + bodyBottom[cx];
      final lean = random.nextBool() ? 1 : -1;
      for (var k = 0; k < length; k++) {
        image.under(x, y + k, cable);
        if (k > 2 && k % 5 == 0) x += lean;
      }
      image.under(x, y + length, plug);
      image.under(x + lean, y + length, plug);
    }
  }

  void _coins() {
    const gold = 0xFFFFD21F;
    const shine = 0xFFFFF4A8;
    const edge = 0xFFB8860B;
    var cx = _range(3, 8);
    while (cx < w - 3) {
      if (random.nextDouble() < 0.3) {
        final x = x0 + cx;
        final y = y0 - _range(4, 7);
        for (final (dx, dy, c) in [
          (0, -1, edge),
          (-1, 0, edge),
          (1, 0, edge),
          (0, 1, edge),
          (0, 0, gold),
          (-1, -1, shine),
        ]) {
          image.put(x + dx, y + dy, c);
        }
        cx += _range(5, 8);
      } else {
        cx += _range(3, 6);
      }
    }
  }

  // ── Comic Verse: a neon rooftop broken off a night-time block ───────────

  static const _inkLine = 0xFF0A0614;
  static const _wall = [
    0xFF4B3A8C,
    0xFF3E2F78,
    0xFF322664,
    0xFF281E52,
    0xFF1E1742,
    0xFF171234,
  ];

  void _paintBuilding() {
    final distance = _distanceToAir(2);
    final lit = random.nextDouble() * 0.25 + 0.25;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        if (_kind(x, y) != 2) continue;
        final edge = distance[y * image.width + x];
        if (edge == 1) {
          image.put(x, y, _inkLine);
          continue;
        }
        final below = _airBelow(x, y);
        if (below == 2) {
          // Neon underglow along the broken bottom edge.
          image.put(x, y, 0xFFFF3EA5);
          continue;
        }
        var tone = (edge / 2.2).clamp(0.0, 4.0);
        // Halftone: the dots grow denser towards the bottom.
        final depth = (y - y0) / math.max(1, thickness + bodyDepth);
        if ((x + y).isEven && depth > 0.45 && hash(x, y) < depth) tone += 1.5;
        var color = _wall[tone.round().clamp(0, _wall.length - 1)];
        // Windows: two by two, in a loose grid.
        final wx = (x - x0) % 5;
        final wy = (y - y0 - thickness - 1) % 5;
        if (wx >= 1 && wx <= 2 && wy >= 1 && wy <= 2 && edge > 2) {
          final window = ((x - x0) ~/ 5) * 7 + (y - y0) ~/ 5 * 13;
          final roll = hash(window, 3);
          color = roll < lit
              ? (roll < lit * 0.3 ? 0xFFFFD83A : 0xFF22E6FF)
              : 0xFF120D29;
        }
        image.put(x, y, color);
      }
    }
  }

  double hash(int a, int b) {
    var h = a * 374761393 + b * 668265263 + w * 2246822519;
    h = (h ^ (h >> 13)) * 1274126177;
    return ((h ^ (h >> 16)) & 0xFFFF) / 0xFFFF;
  }

  void _paintRoof() {
    const neon = 0xFFFF3EA5;
    const neonLight = 0xFFFFA8DA;
    const roof = [0xFF6A4CB0, 0xFF55399A, 0xFF432C80];
    for (var cx = 0; cx < w; cx++) {
      final x = x0 + cx;
      final top = y0 + capTop[cx];
      final bottom = y0 + capBottom[cx];
      for (var y = top; y < bottom; y++) {
        final row = y - top;
        final airAbove = _kind(x, y - 1) == 0;
        final airSide = _kind(x - 1, y) == 0 || _kind(x + 1, y) == 0;
        final airBelow = _kind(x, y + 1) == 0;
        int color;
        if (airAbove || airSide || airBelow) {
          color = _inkLine;
        } else if (row == 1) {
          color = random.nextDouble() < 0.15 ? neonLight : neon;
        } else if (bottom - 1 - y == 0) {
          color = _inkLine;
        } else {
          color = roof[math.min(roof.length - 1, (row - 2) ~/ 2)];
        }
        image.put(x, y, color);
      }
    }
  }

  void _drips() {
    const paints = [0xFFFF3EA5, 0xFF22E6FF, 0xFFB6FF2E, 0xFFFFD83A];
    final count = _range(2, 3 + w ~/ 18);
    for (var i = 0; i < count; i++) {
      final cx = _range(2, w - 3);
      final color = paints[random.nextInt(paints.length)];
      final x = x0 + cx;
      final y = y0 + bodyBottom[cx] - 1;
      final length = _range(2, 7 + w ~/ 10);
      for (var k = 0; k < length; k++) {
        image.put(x, y + k, color);
      }
      // A drop about to fall, outlined in ink.
      image.put(x, y + length, color);
      image.put(x + 1, y + length, color);
      image.under(x, y + length + 1, _inkLine);
      image.under(x + 1, y + length + 1, _inkLine);
      image.under(x + 2, y + length, _inkLine);
      image.under(x - 1, y + length, _inkLine);
    }
  }

  void _rooftopProps() {
    var cx = _range(2, 6);
    while (cx < w - 3) {
      final roll = random.nextDouble();
      final x = x0 + cx;
      final y = y0 - 1;
      if (roll < 0.16) {
        // An antenna with a blinking red tip.
        final height = _range(4, 9);
        for (var k = 0; k < height; k++) {
          image.under(x, y - k, _inkLine);
        }
        image.put(x, y - height, 0xFFFF2D55);
        image.under(x - 1, y - height + 2, _inkLine);
        image.under(x + 1, y - height + 2, _inkLine);
        cx += _range(4, 8);
      } else if (roll < 0.24 && cx < w - 9) {
        // A water tank on legs.
        for (var k = 0; k < 3; k++) {
          image.under(x + 1, y - k, _inkLine);
          image.under(x + 5, y - k, _inkLine);
        }
        for (var j = 3; j < 9; j++) {
          for (var i = 0; i < 7; i++) {
            final border = i == 0 || i == 6 || j == 3 || j == 8;
            image.put(
              x + i,
              y - j,
              border ? _inkLine : (i < 3 ? 0xFF8C6BD6 : 0xFF6A4CB0),
            );
          }
        }
        cx += _range(10, 14);
      } else if (roll < 0.3 && cx < w - 10) {
        // A small neon sign.
        for (var i = 0; i < 8; i++) {
          image.put(x + i, y - 5, 0xFF22E6FF);
          image.put(x + i, y - 2, 0xFF22E6FF);
        }
        image.put(x, y - 4, 0xFF22E6FF);
        image.put(x, y - 3, 0xFF22E6FF);
        image.put(x + 7, y - 4, 0xFF22E6FF);
        image.put(x + 7, y - 3, 0xFF22E6FF);
        image.under(x + 2, y - 1, _inkLine);
        image.under(x + 5, y - 1, _inkLine);
        cx += _range(11, 15);
      } else {
        cx += _range(2, 5);
      }
    }
  }
}
