import 'dart:math' as math;
import 'dart:ui';

import '../../game_core/worlds.dart';
import 'forms.dart';
import 'ice_art.dart';
import 'myth_art.dart';
import 'noise.dart';
import 'pixel_image.dart';
import 'sky_pixels.dart';
import 'world_skies.dart';

/// The backdrop of one of the worlds of myth: a painted sky, a few layers
/// that sink away as the ball climbs, and what moves among them.
abstract class MythSky extends WorldSky {
  /// The sky of [world]; null for a world that is none of myth.
  static MythSky? of(WorldId world) => switch (world) {
    WorldId.olympus => OlympusSky(),
    WorldId.asgard => AsgardSky(),
    WorldId.atlantis => AtlantisSky(),
    WorldId.underworld => UnderworldSky(),
    WorldId.sands => SandsSky(),
    WorldId.tengri => TengriSky(),
    WorldId.spirits => SpiritsSky(),
    WorldId.sun => SunSky(),
    _ => null,
  };

  late Image _sky;
  final _layers = <({Image image, int rows, double parallax})>[];

  PixelImage paintSky(int width, int height);

  /// Paints the layers, the farthest first, through [layer].
  void paintLayers(int width, int height);

  /// Adds a layer [rows] art pixels tall that stands on the bottom edge.
  void layer(
    int width,
    int rows,
    double parallax,
    void Function(FormPainter) paint,
  ) {
    final image = mythLayer(width, rows);
    paint(mythPainter(image, seed: rows));
    addLayer(image, rows, parallax);
  }

  void addLayer(PixelImage image, int rows, double parallax) =>
      _layers.add((image: keep(image), rows: rows, parallax: parallax));

  @override
  void build(int width, int height) {
    _layers.clear();
    _sky = keep(paintSky(width, height));
    paintLayers(width, height);
  }

  @override
  void draw(Canvas canvas, SkyFrame frame) {
    blit(canvas, _sky, 0, 0, frame.pixel);
    behind(canvas, frame);
    for (var i = 0; i < _layers.length; i++) {
      final layer = _layers[i];
      final y = topOf(i, frame);
      if (y < frame.height) {
        final scale = layer.image.height ~/ layer.rows;
        blit(canvas, layer.image, 0, y, frame.pixel, scale: scale);
      }
      among(canvas, frame, i);
    }
  }

  /// The row where layer [i] starts now.
  int topOf(int i, SkyFrame frame) =>
      frame.height -
      _layers[i].rows +
      (frame.climb * _layers[i].parallax).floor();

  /// What moves in the sky, behind every layer.
  void behind(Canvas canvas, SkyFrame frame) {}

  /// What moves just in front of layer [i].
  void among(Canvas canvas, SkyFrame frame, int i) {}

  /// A trip across the screen every [every] seconds that takes [time]: how
  /// far along it is, 0 to 1, and which one it is; null between trips.
  static ({double along, int trip})? trip(
    double now, {
    required double every,
    required double time,
    double first = 0,
  }) {
    final t = now - first;
    if (t < 0) return null;
    final trip = (t / every).floor();
    final into = t - trip * every;
    return into > time ? null : (along: into / time, trip: trip);
  }
}

// ── Olympus ───────────────────────────────────────────────────────────────

/// The mountain of the gods above the clouds: marble temples, the thunderer
/// with his bolt, and lightning out of a clear sky.
class OlympusSky extends MythSky {
  static const _marble = [
    0xFFFFFFFF,
    0xFFF8F0E2,
    0xFFE6DACB,
    0xFFC6BAB6,
    0xFFA098A6,
    0xFF7C7892,
    0xFF5C5A7C,
  ];
  static const _gold = [
    0xFFFFF8C8,
    0xFFFFDC6A,
    0xFFE8AC36,
    0xFFB47A22,
    0xFF6E4A24,
  ];
  static const _rock = [
    0xFFF0E4DA,
    0xFFCFC4C8,
    0xFFABA4B4,
    0xFF8C889E,
    0xFF706E8A,
    0xFF5A5A78,
    0xFF484A68,
  ];
  static const _cloud = [
    0xFFFFFFFF,
    0xFFFFFAF0,
    0xFFF4F0F4,
    0xFFDCE4F2,
    0xFFBCD0EA,
    0xFF9CB8DE,
  ];

  late List<Image> _clouds;

  @override
  PixelImage paintSky(int width, int height) {
    final sky = bandedSky(width, height, const [
      0xFF2456B0,
      0xFF2F6CC6,
      0xFF4488D8,
      0xFF66A6E6,
      0xFF92C4EE,
      0xFFC4DEF0,
      0xFFF4E8D0,
      0xFFFFDCA0,
    ], seam: height ~/ 11);
    skyDisc(
      sky,
      cx: width * 0.8,
      cy: height * 0.2,
      r: 17,
      disc: const [0xFFFFFFFF, 0xFFFFFBE0, 0xFFFFF0A8],
      glow: const [0xFFE8EEDC, 0xFFB4D6EC, 0xFF86BCEA],
      reach: 2.6,
    );
    return sky;
  }

  @override
  void paintLayers(int width, int height) {
    final w = width.toDouble();
    _clouds = [
      for (var i = 0; i < 4; i++)
        keep(smallCloud(54 + i * 14, 26 + i * 4, _cloud, 40 + i)),
    ];
    final peak = (height * 0.5).round();
    layer(width, peak, 0.05, (f) {
      final h = peak.toDouble();
      // Farther peaks of the range, blue with distance.
      crag(
        f,
        [
          (-4, h * 0.72),
          (w * 0.1, h * 0.5),
          (w * 0.18, h * 0.58),
          (w * 0.3, h * 0.4),
          (w * 0.42, h * 0.66),
          (w * 0.7, h * 0.7),
          (w * 0.84, h * 0.46),
          (w * 0.93, h * 0.55),
          (w + 4, h * 0.48),
        ],
        h,
        const [0xFFDCE6F4, 0xFFBCD0EA, 0xFFA2BCDF, 0xFF8CA8D2, 0xFF7A96C4],
      );
      // The holy mountain, flat on top for the temple.
      crag(
        f,
        [
          (w * 0.16, h),
          (w * 0.24, h * 0.74),
          (w * 0.3, h * 0.7),
          (w * 0.36, h * 0.47),
          (w * 0.4, h * 0.42),
          (w * 0.8, h * 0.42),
          (w * 0.83, h * 0.5),
          (w * 0.88, h * 0.56),
          (w * 0.93, h * 0.78),
          (w * 1.02, h),
        ],
        h,
        _rock,
      );
      // Zigzag stairs down the front.
      var x = w * 0.6;
      var y = h * 0.42;
      var side = -1;
      while (y < h * 0.86) {
        final run = 16.0 + (y - h * 0.42) * 0.16;
        for (var k = 0.0; k < run; k += 1.5) {
          f.dab(x + side * k, y + k * 0.42, _marble[1], w: 5, h: 1);
          f.dab(x + side * k, y + k * 0.42 + 0.5, _marble[4], w: 5, h: 1);
        }
        x += side * run;
        y += run * 0.42;
        side = -side;
      }
      templeFront(
        f,
        cx: w * 0.6,
        base: h * 0.425,
        w: w * 0.33,
        h: h * 0.27,
        columns: 8,
        stone: _marble,
        gold: _gold,
      );
      templeFront(
        f,
        cx: w * 0.3,
        base: h * 0.7,
        w: w * 0.13,
        h: h * 0.12,
        columns: 5,
        stone: _marble,
        gold: _gold,
      );
      _thunderer(f, w * 0.87, h * 0.565, h * 0.0042);
      // Cypresses.
      for (final (cx, cy) in [
        (0.41, 0.425),
        (0.435, 0.425),
        (0.775, 0.425),
        (0.225, 0.79),
        (0.375, 0.72),
        (0.4, 0.735),
      ]) {
        f.form(
          blob([
            (w * cx, h * cy - 17),
            (w * cx + 3, h * cy - 5),
            (w * cx + 1.6, h * cy),
            (w * cx - 1.6, h * cy),
            (w * cx - 3, h * cy - 5),
          ]),
          const [0xFF8AB07A, 0xFF5E8C62, 0xFF3E6C54, 0xFF2C5048, 0xFF223E40],
          round: 3,
        );
      }
    });
    final far = (height * 0.2).round();
    layer(
      width,
      far,
      0.09,
      (f) => cloudBank(
        f,
        width: w,
        base: far * 0.9,
        tall: far * 0.85,
        seed: 5,
        ramp: const [
          0xFFFFFDF4,
          0xFFFBECDA,
          0xFFEADCE0,
          0xFFC8CCE4,
          0xFFA8B8DC,
          0xFF8CA4D0,
        ],
        step: 22,
      ),
    );
    final near = (height * 0.13).round();
    layer(
      width,
      near,
      0.15,
      (f) => cloudBank(
        f,
        width: w,
        base: near * 0.95,
        tall: near * 0.95,
        seed: 9,
        ramp: _cloud,
        step: 34,
      ),
    );
  }

  /// A statue of the god of thunder with a golden bolt in his raised hand,
  /// [s] times the size it is drawn at.
  void _thunderer(FormPainter f, double x, double y, double s) {
    Spot at(double dx, double dy) => (x + dx * s, y - dy * s);
    f.form(box(x - 11 * s, y - 7 * s, x + 11 * s, y), _marble, round: 2);
    f.form(box(x - 9 * s, y - 10 * s, x + 9 * s, y - 7 * s), _gold, round: 1);
    // Robe, bare chest, arms, bearded head with a wreath.
    f.form(
      blob([
        at(-7, 10),
        at(-6, 24),
        at(-5, 32),
        at(5, 33),
        at(7, 22),
        at(8, 10),
      ]),
      _marble,
      round: 5 * s,
      tone: (px, py) => math.sin((px - x) * 1.7 / s) * 0.7,
    );
    f.form(
      blob([at(-5, 30), at(-7, 42), at(0, 44), at(7, 42), at(5, 30)]),
      _marble,
      round: 5 * s,
    );
    f.form(
      tube([at(6, 41), at(13, 46), at(12, 55)], 2.2 * s, 1.7 * s),
      _marble,
    );
    f.form(
      tube([at(-6, 41), at(-12, 34), at(-9, 27)], 2.2 * s, 1.7 * s),
      _marble,
    );
    f.form(oval(x, y - 50 * s, 4 * s, 5 * s), _marble, round: 4 * s);
    f.form(
      blob([at(-4, 49), at(-3, 43), at(0, 40), at(3, 43), at(4, 49)]),
      _marble,
      base: 1,
    );
    f.wire([at(-4, 53), at(0, 55), at(4, 53)], _gold[1], thick: 2);
    f.form(
      polygon([
        at(8, 66),
        at(14, 66),
        at(12, 59),
        at(17, 59),
        at(9, 45),
        at(11, 55),
        at(6, 55),
      ]),
      _gold,
      round: 2,
    );
  }

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    for (var i = 0; i < _clouds.length; i++) {
      final cloud = _clouds[i];
      final span = frame.width + cloud.width / mythScale;
      final x = (hash01(i, 3) * span + frame.time * (1.6 + i * 0.7)) % span;
      blit(
        canvas,
        cloud,
        (x - cloud.width / mythScale).round(),
        (frame.height * (0.06 + 0.1 * i)).round() +
            (frame.climb * 0.02).floor(),
        frame.pixel,
        scale: mythScale,
      );
    }
    _lightning(canvas, frame);
  }

  /// A bolt every few seconds, down a new way each time.
  void _lightning(Canvas canvas, SkyFrame frame) {
    final bolt = MythSky.trip(frame.time, every: 6.5, time: 0.45, first: 3);
    if (bolt == null) return;
    final fade = 1 - bolt.along;
    block(
      canvas,
      0,
      0,
      frame.width,
      frame.height,
      const Color(0xFFFFFFFF),
      0.22 * fade * fade,
      frame.pixel,
    );
    var x = frame.width * (0.12 + hash01(bolt.trip, 71) * 0.76);
    final end = frame.height * 0.55;
    final branch = (end * (0.25 + hash01(bolt.trip, 72) * 0.3)).round();
    for (var y = 0; y < end; y += 3) {
      x += (hash01(bolt.trip, y, 73) - 0.5) * 9;
      final px = x.round();
      block(
        canvas,
        px - 2,
        y,
        6,
        3,
        const Color(0xFFFFE27A),
        0.35 * fade,
        frame.pixel,
      );
      block(canvas, px, y, 2, 3, const Color(0xFFFFFDE8), fade, frame.pixel);
      if (y < branch || y > branch + 60) continue;
      final off = (y - branch) * 0.7;
      final side = bolt.trip.isEven ? 1 : -1;
      block(
        canvas,
        px + (side * off + hash01(bolt.trip, y, 74) * 5).round(),
        y,
        1,
        3,
        const Color(0xFFFFF4B0),
        fade * 0.8,
        frame.pixel,
      );
    }
  }
}

// ── Asgard ────────────────────────────────────────────────────────────────

/// The world tree at dusk, the rainbow bridge to the golden halls, and two
/// ravens.
class AsgardSky extends MythSky {
  static const _bark = [
    0xFFC8A88C,
    0xFF9A7C6C,
    0xFF785E5C,
    0xFF5C4850,
    0xFF453644,
    0xFF322836,
    0xFF221C2A,
  ];
  static const _leaves = [
    0xFFE8FFB0,
    0xFFA8E89A,
    0xFF62C08C,
    0xFF3A9484,
    0xFF286E74,
    0xFF1E505E,
    0xFF183A4A,
  ];
  static const _gold = [
    0xFFFFF6BC,
    0xFFFFD85A,
    0xFFE4A030,
    0xFFA86A24,
    0xFF5E3A28,
  ];
  static const _wood = [
    0xFFC89A6E,
    0xFF96684A,
    0xFF6C483C,
    0xFF4A3234,
    0xFF2A1E28,
  ];
  static const _stone = [
    0xFFA8AEC8,
    0xFF7E86A6,
    0xFF606888,
    0xFF4A506E,
    0xFF383E58,
    0xFF2A2E44,
  ];

  late List<Image> _raven;
  late List<Image> _ravenBack;

  @override
  PixelImage paintSky(int width, int height) {
    final sky = bandedSky(width, height, const [
      0xFF141238,
      0xFF1E1C52,
      0xFF2E2C70,
      0xFF464488,
      0xFF6C5E9C,
      0xFFA07CA4,
      0xFFDCA08C,
      0xFFFFD090,
    ], seam: height ~/ 11);
    scatterStars(sky, count: width ~/ 2, seed: 71, reach: 0.55);
    starCrosses(sky, count: 9, seed: 72, reach: 0.45);
    // The rainbow bridge: a wide arch of light, ragged at the edges.
    const bands = [
      0xFFFF7A7A,
      0xFFFFAE62,
      0xFFFFE57A,
      0xFF8EEB9A,
      0xFF72DCF2,
      0xFF8C9CFF,
      0xFFC98CF4,
    ];
    final cx = width * 1.02;
    final cy = height * 0.74;
    final r = width * 0.86;
    for (var y = 0; y < height * 0.75; y++) {
      for (var x = 0; x < width; x++) {
        final dx = x - cx;
        final dy = (y - cy) * 0.86;
        final band = (r - math.sqrt(dx * dx + dy * dy)) / 3.6;
        if (band < 0 || band >= bands.length) continue;
        final edge = math.min(band, bands.length - band);
        final solid = 0.42 + edge * 0.14;
        if (bayer(x, y) < solid) sky.put(x, y, bands[band.floor()]);
      }
    }
    return sky;
  }

  @override
  void paintLayers(int width, int height) {
    final w = width.toDouble();
    _raven = [for (var i = 0; i < 4; i++) keep(raven(i))];
    _ravenBack = [for (var i = 0; i < 4; i++) keep(mirrored(raven(i)))];
    final far = (height * 0.24).round();
    addLayer(
      alpineRange(
        width: width,
        height: far,
        seed: 77,
        low: 0.4,
        high: 0.95,
        snowDepth: 0.32,
        haze: 0.45,
        colors: const AlpineColors(
          snow: 0xFFFFD9C4,
          snowShade: 0xFFB498C0,
          rock: 0xFF80709E,
          rockShade: 0xFF62588A,
          rockDark: 0xFF50497A,
          haze: 0xFFB08AA8,
        ),
      ),
      far,
      0.04,
    );
    final tall = (height * 0.72).round();
    layer(width, tall, 0.07, (f) {
      final h = tall.toDouble();
      _halls(f, w, h);
      _tree(f, w, h);
    });
    final near = (height * 0.09).round();
    addLayer(pineForest(width: width, height: near, seed: 19), near, 0.16);
  }

  /// Halls with golden roofs on a rock that floats at the end of the bridge.
  void _halls(FormPainter f, double w, double h) {
    final x = w * 0.8;
    final y = h * 0.47;
    f.form(
      blob([
        (x - 50, y),
        (x - 30, y - 3),
        (x + 30, y - 3),
        (x + 56, y),
        (x + 44, y + 18),
        (x + 16, y + 40),
        (x + 4, y + 58),
        (x - 12, y + 34),
        (x - 36, y + 16),
      ]),
      _stone,
      round: 10,
      tone: (px, py) =>
          f.noise(px + py * 0.4, py * 0.3, 5) * 3 + f.noise(px, py, 2) * 1.2,
    );
    void hall(double cx, double base, double hw, double tall) {
      f.form(box(cx - hw, base - tall * 0.42, cx + hw, base), _wood, round: 2);
      for (var k = -hw + 2.0; k < hw; k += 4) {
        f.dab(cx + k, base - tall * 0.4, _wood[3], h: (tall * 0.75).round());
      }
      for (var tier = 0; tier < 2; tier++) {
        final up = base - tall * (0.4 + tier * 0.32);
        final half = (hw + 4) * (1 - tier * 0.42);
        f.form(
          polygon([
            (cx - half, up),
            (cx - half * 0.45, up - tall * 0.34),
            (cx + half * 0.45, up - tall * 0.34),
            (cx + half, up),
          ]),
          _gold,
          round: 2,
          tone: (px, py) =>
              ((px + (py * 0.5).floor() * 1.5) % 3 < 0.8 ? 0.8 : 0) +
              (py % 2 < 0.6 ? 0.6 : 0),
        );
        for (final side in [-1.0, 1.0]) {
          f.form(
            tube(
              [
                (cx + side * half, up),
                (cx + side * (half + 3), up - 3),
                (cx + side * (half + 2.4), up - 6),
              ],
              0.9,
              0.6,
            ),
            _gold,
            outline: false,
          );
        }
      }
      f.form(box(cx - 2, base - tall * 0.26, cx + 2, base), const [
        0xFFFFF0A0,
        0xFFFFC850,
        0xFF6A3A28,
      ]);
    }

    hall(x - 26, y - 1, 13, 34);
    hall(x + 30, y - 1, 13, 38);
    hall(x + 1, y - 1, 18, 62);
  }

  void _tree(FormPainter f, double w, double h) {
    final x = w * 0.24;
    double bark(double px, double py) =>
        f.noise(px * 1.4 + py * 0.12, py * 0.12, 2.4) * 3 +
        f.noise(px, py, 1.5) * 0.7;
    // The crown behind the boughs.
    final random = math.Random(14);
    void crown(int count, double base, double size) {
      for (var i = 0; i < count; i++) {
        final a = math.pi * (1.02 + random.nextDouble() * 0.96);
        final far = math.sqrt(random.nextDouble());
        final cx = x + math.cos(a) * w * 0.44 * far;
        final cy = h * 0.3 + math.sin(a) * h * 0.24 * far;
        final r = size * (0.7 + random.nextDouble() * 0.6);
        f.form(
          oval(cx, cy, r * 1.25, r),
          _leaves,
          round: r * 0.8,
          base: base,
          outline: false,
          tone: (px, py) =>
              f.noise(px, py, 2.2) * 3.4 + f.noise(px, py, 1) * 1.2,
        );
      }
    }

    crown(26, 1.8, 17);
    for (final bough in [
      [(x - 2, h * 0.5), (x - 30, h * 0.34), (x - 66, h * 0.27)],
      [(x + 3, h * 0.46), (x + 34, h * 0.32), (x + 82, h * 0.25)],
      [(x, h * 0.44), (x - 14, h * 0.26), (x - 30, h * 0.13)],
      [(x + 2, h * 0.42), (x + 14, h * 0.22), (x + 36, h * 0.1)],
    ]) {
      f.form(tube(bough, 7, 1.6), _bark, round: 5, tone: bark, base: 0.8);
    }
    f.form(
      blob([
        (x - 13, h * 0.42),
        (x + 13, h * 0.4),
        (x + 14, h * 0.6),
        (x + 20, h * 0.78),
        (x + 48, h * 0.96),
        (x + 60, h * 1.05),
        (x - 60, h * 1.05),
        (x - 40, h * 0.94),
        (x - 19, h * 0.78),
        (x - 15, h * 0.6),
      ]),
      _bark,
      round: 13,
      tone: bark,
    );
    // Runes glow in the trunk.
    for (final (dx, dy, rune) in [
      (-6.0, 0.55, ['c..', 'cc.', 'c.c', 'cc.', 'c..']),
      (2.0, 0.61, ['c.c', 'c.c', 'ccc', 'c.c', 'c.c']),
      (-5.0, 0.68, ['.c.', 'ccc', 'c.c', '.c.', '.c.']),
      (4.0, 0.74, ['c..', 'c.c', 'cc.', 'c.c', 'c..']),
    ]) {
      for (var j = 0; j < rune.length; j++) {
        for (var i = 0; i < 3; i++) {
          if (rune[j][i] == 'c') {
            f.dab(x + dx + i, h * dy + j, 0xFF9CF8FF, w: 2, h: 2);
          }
        }
      }
    }
    crown(20, 0.2, 11);
    // Lights among the leaves.
    for (var i = 0; i < 40; i++) {
      final a = math.pi * (1 + random.nextDouble());
      final far = math.sqrt(random.nextDouble());
      f.dab(
        x + math.cos(a) * w * 0.44 * far,
        h * 0.3 + math.sin(a) * h * 0.24 * far,
        0xFFFFF2A0,
        w: 2,
        h: 2,
      );
    }
  }

  @override
  void among(Canvas canvas, SkyFrame frame, int i) {
    if (i != 1) return;
    for (var bird = 0; bird < 2; bird++) {
      final t = frame.time * 0.34 + bird * 2.6;
      final right = math.cos(t) > 0;
      final image = (right
          ? _raven
          : _ravenBack)[(frame.time * 7 + bird * 2).floor() % 4];
      blit(
        canvas,
        image,
        (frame.width * (0.5 + math.sin(t) * 0.42)).round() - 12,
        (frame.height * (0.2 + bird * 0.07) + math.sin(t * 2.3) * 14).round(),
        frame.pixel,
        scale: mythScale,
      );
    }
    // Leaves come off the tree.
    for (var k = 0; k < 16; k++) {
      final life = (frame.time * 0.09 + hash01(k, 61)) % 1;
      block(
        canvas,
        (frame.width * (0.1 + hash01(k, 62) * 0.4) +
                life * 120 +
                math.sin(life * 14 + k) * 6)
            .round(),
        (frame.height * (0.36 + life * 0.6)).round(),
        k.isEven ? 2 : 1,
        1,
        Color(_leaves[k % 4]),
        math.sin(life * math.pi),
        frame.pixel,
      );
    }
  }
}

/// A raven in flight, one of four beats of its wings.
PixelImage raven(int beat) {
  final image = mythLayer(26, 20);
  final f = mythPainter(image);
  const black = [0xFF7C84B0, 0xFF4A4E74, 0xFF2C2E4C, 0xFF1C1C34, 0xFF100F20];
  final lift = const [-8.0, -2.0, 5.0, -1.0][beat];
  f.form(
    polygon([(12, 9), (4, 9 + lift), (2, 12 + lift), (8, 12), (14, 11)]),
    black,
    base: 1,
  );
  f.form(
    blob([(4, 11), (0, 10), (1, 13), (8, 13), (17, 12), (18, 9), (12, 8)]),
    black,
    round: 3,
  );
  f.form(oval(18.5, 9, 3, 2.6), black, round: 2);
  f.form(polygon([(21, 8.4), (25, 9.6), (21, 10.4)]), black);
  f.dab(19, 8, 0xFFFFE27A);
  f.form(
    polygon([
      (9, 10),
      (15, 10),
      (13, 9 + lift * 0.6),
      (8, 10 + lift * 1.15),
      (3, 9 + lift),
    ]),
    black,
  );
  return image;
}

// ── Atlantis ──────────────────────────────────────────────────────────────

/// The sunken city: shafts of light, domes grown over with weed, the lord of
/// the sea with his trident, shoals and a whale far off.
class AtlantisSky extends MythSky {
  static const _wall = [
    0xFFD8FFE8,
    0xFFA0E4D2,
    0xFF6CC0BC,
    0xFF489AA4,
    0xFF33768A,
    0xFF25586E,
    0xFF1A4058,
  ];
  static const _far = [
    0xFF4AA8BC,
    0xFF3C94AE,
    0xFF32809E,
    0xFF2A6E8E,
    0xFF245E7E,
  ];
  static const _gold = [
    0xFFFFFAC8,
    0xFFF2DC7A,
    0xFFC2A848,
    0xFF7E7A3A,
    0xFF3A4A3C,
  ];

  late Image _whale;
  late List<Image> _fish;
  late List<Image> _fishBack;

  @override
  PixelImage paintSky(int width, int height) {
    final sky = bandedSky(width, height, const [
      0xFFA8F4EA,
      0xFF66DCE0,
      0xFF3CBCD2,
      0xFF269ABE,
      0xFF1C7AA6,
      0xFF175E8C,
      0xFF134670,
      0xFF0E3256,
    ], seam: height ~/ 10);
    // The surface far above, broken by waves.
    for (var y = 0; y < height * 0.1; y++) {
      for (var x = 0; x < width; x++) {
        final wave =
            math.sin(x * 0.16 + y * 0.9) + math.sin(x * 0.07 - y * 1.7);
        if (wave > 0.9 + y * 0.03) sky.put(x, y, 0xFFE8FFFA);
      }
    }
    return sky;
  }

  @override
  void paintLayers(int width, int height) {
    final w = width.toDouble();
    _whale = keep(whale());
    _fish = [for (var i = 0; i < 6; i++) keep(fish(i ~/ 2, i.isOdd))];
    _fishBack = [
      for (var i = 0; i < 6; i++) keep(mirrored(fish(i ~/ 2, i.isOdd))),
    ];
    final far = (height * 0.42).round();
    layer(width, far, 0.04, (f) {
      final h = far.toDouble();
      for (final (cx, half, tall) in [
        (0.08, 16.0, 0.6),
        (0.25, 11.0, 0.78),
        (0.4, 20.0, 0.5),
        (0.6, 12.0, 0.9),
        (0.78, 22.0, 0.62),
        (0.96, 14.0, 0.8),
      ]) {
        final x = w * cx;
        final top = h * (1 - tall);
        f.form(
          box(x - half, top + half, x + half, h) |
              oval(x, top + half, half, half) |
              box(x - 1, top - 9, x + 1, top + 2) |
              oval(x, top - 8, 2.2, 2.2),
          _far,
          round: 7,
          outline: false,
          base: 0.4,
        );
        // Tall arches between buttresses, and weed hanging from the dome.
        for (var k = -half + 4; k < half - 4; k += 8) {
          f.form(
            box(x + k, top + half + 14, x + k + 4, h) |
                oval(x + k + 2, top + half + 14, 2, 3.4),
            const [0xFF2C7490, 0xFF27698A, 0xFF236080],
            outline: false,
          );
        }
        f.form(
          box(x - half - 2, top + half + 2, x + half + 2, top + half + 6),
          _far,
          outline: false,
        );
      }
    });
    final city = (height * 0.4).round();
    layer(width, city, 0.08, (f) {
      final h = city.toDouble();
      hills(
        f,
        width: w,
        top: h * 0.8,
        bottom: h,
        swell: 6,
        seed: 3,
        ramp: const [
          0xFF9CD8C0,
          0xFF6EB4AA,
          0xFF4C9094,
          0xFF356E7C,
          0xFF265468,
        ],
      );
      // The great domed temple.
      final x = w * 0.34;
      final base = h * 0.84;
      f.form(
        oval(x, base - 66, 30, 29),
        _wall,
        round: 24,
        tone: (px, py) {
          final rib = ((px - x) / 30 * 5).abs() % 1 < 0.16 ? 1.0 : 0.0;
          return rib + f.noise(px, py, 3) * 1.4;
        },
      );
      f.form(box(x - 2, base - 104, x + 2, base - 92), _gold);
      f.form(oval(x, base - 105, 4, 4), _gold, round: 3);
      f.form(box(x - 34, base - 68, x + 34, base - 58), _wall, round: 2);
      templeFront(
        f,
        cx: x,
        base: base,
        w: 84,
        h: 76,
        columns: 7,
        stone: _wall,
        gold: _gold,
        inside: 0xFF123A54,
      );
      // Columns without a roof.
      templeFront(
        f,
        cx: w * 0.9,
        base: h * 0.93,
        w: 54,
        h: 84,
        columns: 4,
        stone: _wall,
        gold: _gold,
        broken: 1,
      );
      _seaLord(f, w * 0.69, h * 0.9, h * 0.0046);
      // Weed on everything.
      final random = math.Random(8);
      for (var i = 0; i < 34; i++) {
        final sx = random.nextDouble() * w;
        final sy = h * (0.84 + random.nextDouble() * 0.16);
        final tall = 12 + random.nextDouble() * 26;
        f.wire(
          [
            (sx, sy),
            (sx + 3, sy - tall * 0.35),
            (sx - 2, sy - tall * 0.7),
            (sx + 2, sy - tall),
          ],
          i % 3 == 0 ? 0xFF63C08A : (i.isEven ? 0xFF2E8674 : 0xFF1E6468),
          thick: 2,
        );
      }
    });
    final reef = (height * 0.1).round();
    layer(width, reef, 0.16, (f) {
      final h = reef.toDouble();
      hills(
        f,
        width: w,
        top: h * 0.62,
        bottom: h,
        swell: 9,
        seed: 6,
        ramp: const [
          0xFF3E8E92,
          0xFF276A7A,
          0xFF1C5064,
          0xFF143C52,
          0xFF0F2E44,
        ],
        length: 40,
      );
      final random = math.Random(21);
      const kinds = [
        [0xFFFFC2B4, 0xFFF08478, 0xFFBE4E62, 0xFF7E3050, 0xFF3C1C3A],
        [0xFFFFE9A0, 0xFFF0B04A, 0xFFB87434, 0xFF704434, 0xFF35242E],
        [0xFFE8B8FF, 0xFFAE76E0, 0xFF7848AC, 0xFF4C3078, 0xFF241C46],
      ];
      for (var i = 0; i < 22; i++) {
        final cx = random.nextDouble() * w;
        final cy = h * (0.62 + random.nextDouble() * 0.3);
        final ramp = kinds[i % 3];
        for (var b = 0; b < 4; b++) {
          final a = -math.pi * (0.2 + 0.2 * b);
          final long = 6 + random.nextDouble() * 10;
          f.form(
            tube(
              [
                (cx, cy + 3),
                (cx + math.cos(a) * long * 0.4, cy + math.sin(a) * long * 0.6),
                (cx + math.cos(a) * long, cy + math.sin(a) * long),
              ],
              1.6,
              1.1,
            ),
            ramp,
            round: 1.6,
          );
        }
      }
    });
  }

  /// A statue of the lord of the sea, waist-deep in the sand.
  void _seaLord(FormPainter f, double x, double y, double s) {
    Spot at(double dx, double dy) => (x + dx * s, y - dy * s);
    f.form(
      blob([
        at(-12, 0),
        at(-9, 20),
        at(-6, 30),
        at(6, 30),
        at(9, 18),
        at(13, 0),
      ]),
      _wall,
      round: 7 * s,
      tone: (px, py) =>
          ((px + py) % 3 < 1 || (px - py).abs() % 3 < 1 ? 0.6 : -0.2),
    );
    f.form(
      blob([at(-6, 27), at(-10, 41), at(0, 45), at(10, 41), at(6, 27)]),
      _wall,
      round: 6 * s,
    );
    f.form(tube([at(8, 41), at(16, 40), at(17, 48)], 2.8 * s, 2.2 * s), _wall);
    f.form(
      tube([at(-8, 41), at(-14, 32), at(-8, 26)], 2.8 * s, 2.2 * s),
      _wall,
    );
    f.form(oval(x, y - 52 * s, 5 * s, 6 * s), _wall, round: 5 * s);
    f.form(
      blob([at(-5, 51), at(-5, 42), at(0, 34), at(5, 42), at(5, 51)]),
      _wall,
      round: 3 * s,
      base: 0.8,
    );
    f.form(
      polygon([
        at(-5, 56),
        at(-7, 64),
        at(-3, 60),
        at(0, 66),
        at(3, 60),
        at(7, 64),
        at(5, 56),
      ]),
      _gold,
      round: 1.5,
    );
    // The trident.
    f.form(box(x + 16.2 * s, y - 74 * s, x + 18.2 * s, y), _gold, round: 1);
    f.form(box(x + 10 * s, y - 75 * s, x + 24.4 * s, y - 73 * s), _gold);
    for (final dx in [10.0, 16.2, 22.4]) {
      f.form(
        polygon([
          at(dx, 74),
          at(dx - 1.2, 84),
          at(dx + 1, 90),
          at(dx + 3.2, 84),
          at(dx + 2, 74),
        ]),
        _gold,
      );
    }
  }

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    // Shafts of light sway down from the surface.
    for (var i = 0; i < 6; i++) {
      final lean = 0.3 + math.sin(frame.time * 0.22 + i * 1.7) * 0.14;
      final from = frame.width * (i / 5.0 * 1.3 - 0.35);
      final glow = 0.1 + 0.05 * math.sin(frame.time * 0.7 + i * 2.1);
      for (var y = 0; y < frame.height * 0.72; y += 8) {
        final fade = 1 - y / (frame.height * 0.72);
        block(
          canvas,
          (from + y * lean).round(),
          y,
          10 + i % 3 * 6 + y ~/ 22,
          8,
          const Color(0xFFD8FFF4),
          glow * fade,
          frame.pixel,
        );
      }
    }
    final far = MythSky.trip(frame.time, every: 40, time: 32, first: 2);
    if (far != null) {
      blit(
        canvas,
        _whale,
        (frame.width - far.along * (frame.width + 110)).round(),
        (frame.height * 0.24 + math.sin(frame.time * 0.5) * 6).round(),
        frame.pixel,
        scale: mythScale,
      );
    }
  }

  @override
  void among(Canvas canvas, SkyFrame frame, int i) {
    if (i > 1) return;
    // Shoals, each fish on its own beat.
    for (var shoal = i; shoal < 4; shoal += 2) {
      final right = shoal.isEven;
      final span = frame.width + 80;
      final lead =
          (frame.time * (9 + shoal * 2) + hash01(shoal, 5) * span) % span;
      for (var k = 0; k < 9; k++) {
        final dx = hash01(shoal, k, 6) * 46;
        final dy =
            hash01(shoal, k, 7) * 24 + math.sin(frame.time * 2 + k) * 1.5;
        final x = right ? lead - dx - 14 : frame.width - lead + dx;
        final beat = (frame.time * 5 + k).floor().isEven ? 0 : 1;
        blit(
          canvas,
          (right ? _fish : _fishBack)[shoal % 3 * 2 + beat],
          x.round(),
          (frame.height * (0.4 + shoal * 0.11) + dy).round(),
          frame.pixel,
          scale: mythScale,
        );
      }
    }
    if (i != 1) return;
    for (var k = 0; k < 34; k++) {
      final rise =
          (frame.time * (0.05 + hash01(k, 9) * 0.05) + hash01(k, 8)) % 1;
      final size = 1 + (hash01(k, 10) * 3).floor();
      final x = (hash01(k, 11) * frame.width + math.sin(rise * 20 + k) * 3)
          .round();
      final y = (frame.height * (1 - rise)).round();
      const pale = Color(0xFFCFFFF6);
      block(canvas, x, y, size, size, pale, 0.45, frame.pixel);
      block(canvas, x, y, 1, 1, const Color(0xFFFFFFFF), 0.9, frame.pixel);
    }
  }
}

/// A little fish; the tail is out on one beat and in on the other.
PixelImage fish(int kind, bool beat) {
  final image = mythLayer(12, 8);
  final f = mythPainter(image);
  final ramp = const [
    [0xFFFFF6C0, 0xFFFFC84A, 0xFFE88A2C, 0xFF8E4A30],
    [0xFFFFFFFF, 0xFFB4F0FF, 0xFF58B8E0, 0xFF25608E],
    [0xFFFFD4E4, 0xFFFF86A8, 0xFFD04A78, 0xFF6E2A56],
  ][kind];
  final wag = beat ? 1.0 : -0.6;
  f.form(polygon([(4, 4), (0.4, 1.2 + wag), (0.4, 6 + wag)]), ramp);
  f.form(oval(6.8, 4, 4, 2.4), ramp, round: 2.4);
  f.dab(9, 3, 0xFF14202E, w: 2, h: 2);
  return image;
}

/// A whale far off in the blue, swimming left.
PixelImage whale() {
  final image = mythLayer(104, 50);
  final f = mythPainter(image, seed: 4);
  const blue = [
    0xFF74CCDC,
    0xFF52B0CA,
    0xFF3C96B6,
    0xFF2F80A2,
    0xFF276C8E,
    0xFF226082,
  ];
  f.form(
    blob([
      (3, 24),
      (12, 12),
      (34, 8),
      (60, 12),
      (84, 20),
      (92, 20),
      (90, 25),
      (66, 31),
      (40, 38),
      (16, 36),
    ]),
    blue,
    round: 14,
    tone: (x, y) => y > 28 && x < 52 ? ((y % 3) < 1 ? 1 : -1.6) : 0,
  );
  f.form(
    blob([(88, 22), (96, 12), (103, 9), (99, 20), (103, 32), (95, 27)]),
    blue,
    round: 3,
  );
  f.form(blob([(34, 32), (44, 34), (50, 46), (42, 45)]), blue, round: 3);
  f.dab(14, 25, 0xFF0F3048, w: 3, h: 3);
  return image;
}

// ── the Underworld ────────────────────────────────────────────────────────

/// The cavern of the dead: a fortress behind its gate, the three-headed
/// hound, and the ferryman on a river that glows.
class UnderworldSky extends MythSky {
  static const _rock = [
    0xFF6E5C94,
    0xFF52447A,
    0xFF3E3460,
    0xFF2E274A,
    0xFF221D38,
    0xFF191529,
  ];
  static const _keep = [
    0xFF9488BC,
    0xFF6A5E92,
    0xFF4C4270,
    0xFF383054,
    0xFF28223E,
    0xFF181428,
  ];
  static const _hound = [
    0xFF7A6488,
    0xFF52405E,
    0xFF382A44,
    0xFF261C32,
    0xFF181022,
    0xFF0E0916,
  ];

  late Image _roof;
  late Image _boat;
  var _river = 0;

  @override
  PixelImage paintSky(int width, int height) {
    final sky = bandedSky(width, height, const [
      0xFF0C0818,
      0xFF120D24,
      0xFF1A1334,
      0xFF231B46,
      0xFF2A2A58,
      0xFF28456A,
      0xFF246874,
      0xFF3A9484,
    ], seam: height ~/ 10);
    starCrosses(
      sky,
      count: 26,
      seed: 31,
      reach: 0.7,
      core: 0xFF9CF4E0,
      ray: 0xFF3C6C84,
    );
    return sky;
  }

  @override
  void paintLayers(int width, int height) {
    final w = width.toDouble();
    final roof = (height * 0.26).round();
    final ceiling = mythLayer(width, roof);
    final top = mythPainter(ceiling, seed: 2);
    final random = math.Random(12);
    for (var row = 0; row < 2; row++) {
      for (var x = -6.0; x < w + 6; x += 9 + random.nextDouble() * 12) {
        final long =
            roof * (0.2 + random.nextDouble() * (row == 0 ? 0.75 : 0.5));
        final half = 5 + random.nextDouble() * 7;
        top.form(
          polygon([
            (x - half, -3),
            (x + half, -3),
            (x + half * 0.35, long * 0.45),
            (x + 0.4, long),
            (x - half * 0.4, long * 0.4),
          ]),
          _rock,
          round: 5,
          base: row == 0 ? 1.6 : 0.2,
          outline: row == 1,
          tone: (px, py) => top.noise(px, py * 0.3, 2) * 2.4,
        );
      }
    }
    _roof = keep(ceiling);
    _boat = keep(ferry());
    final far = (height * 0.4).round();
    layer(width, far, 0.05, (f) {
      final h = far.toDouble();
      // The fortress, pointed towers with cold light in the windows.
      void tower(double cx, double half, double tall) {
        final x = w * cx;
        final up = h * (1 - tall);
        f.form(
          box(x - half, up, x + half, h),
          _keep,
          round: half,
          tone: (px, py) {
            final row = (py / 3).floor();
            return (py % 3 < 0.6 || (px + (row.isOdd ? 2.5 : 0)) % 5 < 0.6)
                ? 0.8
                : f.noise(px, py, 2);
          },
        );
        f.form(
          polygon([
            (x - half - 2.5, up + 1),
            (x, up - half * 3.4),
            (x + half + 2.5, up + 1),
          ]),
          const [0xFF7CC8C4, 0xFF44888E, 0xFF2C5C6C, 0xFF20404E, 0xFF122430],
          round: 4,
          tone: (px, py) => py % 2.4 < 0.7 ? 0.8 : 0,
        );
        for (var y = up + 7; y < h - 24; y += 15) {
          f.form(box(x - 1.6, y, x + 1.6, y + 6) | oval(x, y, 1.6, 2), const [
            0xFFE8FFF4,
            0xFF7CF4D4,
            0xFF2C9C98,
            0xFF123A44,
          ], round: 2);
        }
      }

      tower(0.3, 7, 0.58);
      tower(0.72, 7, 0.62);
      tower(0.4, 9, 0.72);
      tower(0.62, 9, 0.7);
      tower(0.51, 13, 0.84);
      f.form(box(w * 0.26, h * 0.62, w * 0.76, h), _keep, round: 3, base: 0.6);
      for (var x = w * 0.26; x < w * 0.75; x += 7) {
        f.form(box(x, h * 0.58, x + 4, h * 0.63), _keep, round: 1.5);
      }
      f.form(
        box(w * 0.51 - 12, h * 0.76, w * 0.51 + 12, h) |
            oval(w * 0.51, h * 0.76, 12, 12),
        const [0xFFCFFFF0, 0xFF62E0C4, 0xFF2A9A98, 0xFF1A5A6A, 0xFF10303E],
        round: 14,
      );
      for (var x = -10.0; x <= 10; x += 4) {
        f.dab(w * 0.51 + x, h * 0.72, 0xFF10182A, w: 2, h: (h * 0.56).round());
      }
      crag(
        f,
        [
          (-4, h * 0.55),
          (w * 0.07, h * 0.6),
          (w * 0.14, h * 0.78),
          (w * 0.26, h * 0.9),
          (w * 0.27, h),
        ],
        h,
        _rock,
      );
      crag(
        f,
        [
          (w * 0.74, h),
          (w * 0.78, h * 0.88),
          (w * 0.88, h * 0.74),
          (w * 0.94, h * 0.5),
          (w + 4, h * 0.44),
        ],
        h,
        _rock,
      );
      _guard(f, w * 0.17, h * 0.99, 0.74);
    });
    _river = (height * 0.13).round();
    addLayer(_styx(width, _river), _river, 0.1);
    final near = (height * 0.05).round();
    layer(
      width,
      near,
      0.16,
      (f) => crag(
        f,
        [
          for (var i = 0; i <= 18; i++)
            (w * i / 18, near * (0.2 + hash01(i, 88) * 0.5)),
        ],
        near.toDouble(),
        _rock.sublist(1),
      ),
    );
  }

  PixelImage _styx(int width, int rows) {
    final image = PixelImage(width, rows);
    const water = [
      0xFFC8FFE8,
      0xFF6CECC8,
      0xFF38BCA8,
      0xFF248A8C,
      0xFF1C6474,
      0xFF17475C,
    ];
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < width; x++) {
        final n =
            smoothNoise(x / 9, y / 1.6, period: 512, seed: 9) * 2.6 +
            smoothNoise(x / 3, y / 1.1, period: 512, seed: 10) * 1.4;
        final tone = y == 0 ? 1.0 : 0.6 + n + y / rows * 1.8;
        image.put(
          x,
          y,
          water[(tone + (bayer(x, y) - 0.5) * 0.6).round().clamp(0, 5)],
        );
      }
    }
    return image;
  }

  /// The hound of three heads, sitting by the gate.
  void _guard(FormPainter f, double x, double y, double s) {
    Spot at(double dx, double dy) => (x + dx * s, y - dy * s);
    f.form(tube([at(-20, 4), at(-32, 8), at(-34, 20)], 3 * s, 1.4 * s), _hound);
    f.form(
      blob([
        at(-22, 0),
        at(-23, 16),
        at(-12, 34),
        at(4, 46),
        at(17, 40),
        at(17, 20),
        at(14, 0),
      ]),
      _hound,
      round: 11 * s,
      tone: (px, py) => f.noise(px * 1.5, py * 0.6, 1.8) * 2,
    );
    f.form(tube([at(9, 28), at(11, 12), at(12, 1)], 4 * s, 3.4 * s), _hound);
    f.form(oval(x - 13 * s, y - 9 * s, 10 * s, 10 * s), _hound, round: 8 * s);
    for (final dx in [-14.0, 8.0, 17.0]) {
      f.form(oval(x + dx * s, y - 1.5 * s, 5 * s, 2.4 * s), _hound, round: 2);
    }
    for (final (hx, hy, turn) in [
      (-10.0, 57.0, -1.0),
      (22.0, 58.0, 1.0),
      (6.0, 66.0, 1.0),
    ]) {
      f.form(tube([at(6, 40), at(hx * 0.8, hy - 6)], 6 * s, 5 * s), _hound);
      f.form(
        polygon([
          at(hx - turn * 6, hy + 4),
          at(hx - turn * 5, hy + 14),
          at(hx - turn * 1, hy + 6),
        ]),
        _hound,
      );
      f.form(
        blob([
          at(hx - turn * 7, hy + 3),
          at(hx + turn * 2, hy + 7),
          at(hx + turn * 13, hy + 1),
          at(hx + turn * 13, hy - 3),
          at(hx + turn * 2, hy - 5),
          at(hx - turn * 6, hy - 4),
        ]),
        _hound,
        round: 4 * s,
      );
      f.dab(x + (hx + turn * 3) * s, y - (hy + 3) * s, 0xFFFF5A3C, w: 3, h: 2);
      f.dab(x + (hx + turn * 3) * s, y - (hy + 3) * s, 0xFFFFE08A);
      f.dab(x + (hx + turn * 9) * s, y - (hy - 2) * s, 0xFFF4ECDC, h: 3);
      f.dab(x + (hx + turn * 11) * s, y - (hy - 2) * s, 0xFFF4ECDC, h: 2);
    }
  }

  @override
  void behind(Canvas canvas, SkyFrame frame) => blit(
    canvas,
    _roof,
    0,
    -(frame.climb * 0.01).floor().clamp(0, 8),
    frame.pixel,
    scale: mythScale,
  );

  @override
  void among(Canvas canvas, SkyFrame frame, int i) {
    if (i == 0) {
      // Souls drift up out of the river.
      for (var k = 0; k < 9; k++) {
        final life = (frame.time * 0.05 + hash01(k, 41)) % 1;
        final x =
            frame.width * hash01(k, 42) + math.sin(frame.time * 0.8 + k) * 9;
        final y = frame.height * (0.86 - life * 0.62);
        final glow = math.sin(life * math.pi) * 0.75;
        for (var j = 0; j < 14; j++) {
          final sway = math.sin(frame.time * 3 + k - j * 0.5) * j * 0.22;
          final half = j < 5 ? 2.6 : 2.6 - (j - 5) * 0.26;
          block(
            canvas,
            (x + sway - half).round(),
            (y + j).round(),
            math.max(1, (half * 2).round()),
            1,
            j < 6 ? const Color(0xFFE4FFF8) : const Color(0xFF7CE8D8),
            glow * (1 - j / 15),
            frame.pixel,
          );
        }
        block(
          canvas,
          (x - 1).round(),
          (y + 2).round(),
          1,
          1,
          const Color(0xFF143848),
          glow,
          frame.pixel,
        );
        block(
          canvas,
          (x + 1).round(),
          (y + 2).round(),
          1,
          1,
          const Color(0xFF143848),
          glow,
          frame.pixel,
        );
      }
    }
    if (i != 1) return;
    final top = topOf(1, frame);
    for (var k = 0; k < 26; k++) {
      final x =
          (hash01(k, 51) * frame.width + frame.time * (4 + k % 4)) %
          (frame.width + 14);
      block(
        canvas,
        x.round() - 14,
        top + 2 + (hash01(k, 52) * (_river - 4)).floor(),
        5 + k % 8,
        1,
        const Color(0xFFD8FFF0),
        0.35 + 0.3 * math.sin(frame.time * 2 + k),
        frame.pixel,
      );
    }
    final ride = (frame.time * 0.018 + 0.55) % 1;
    blit(
      canvas,
      _boat,
      (ride * (frame.width + 70)).round() - 60,
      top - 33 + (math.sin(frame.time * 1.4) * 1.4).round(),
      frame.pixel,
      scale: mythScale,
    );
  }
}

/// The ferryman in his boat, a lantern at the bow.
PixelImage ferry() {
  final image = mythLayer(58, 46);
  final f = mythPainter(image);
  const wood = [0xFF9A80A4, 0xFF6E5880, 0xFF4C3C60, 0xFF342844, 0xFF1A1426];
  const cloak = [0xFF7C70A0, 0xFF544A78, 0xFF3A3256, 0xFF28223E, 0xFF120E1E];
  f.form(
    blob([
      (2, 26),
      (6, 34),
      (14, 40),
      (42, 40),
      (50, 35),
      (56, 24),
      (50, 29),
      (42, 33),
      (14, 33),
      (7, 30),
    ]),
    wood,
    round: 4,
    tone: (x, y) => y % 2.5 < 0.7 ? 1 : 0,
  );
  f.form(
    blob([(18, 35), (17, 22), (20, 12), (25, 9), (29, 13), (30, 24), (31, 35)]),
    cloak,
    round: 5,
    tone: (x, y) => math.sin(x * 2) * 0.6,
  );
  f.form(oval(26, 14, 2.4, 3), const [0xFF120C1C, 0xFF120C1C, 0xFF0A0612]);
  f.dab(26, 13, 0xFF7CF4D4);
  f.dab(27.5, 13, 0xFF7CF4D4);
  f.wire([(33, 2), (31, 20), (28, 45)], 0xFF8C789C, thick: 2);
  f.form(tube([(26, 20), (30, 21), (32, 18)], 1.8), cloak);
  f.wire([(50, 30), (51, 18), (54, 15)], 0xFF4C3C60, thick: 2);
  f.glow(54, 20, 8, 8, 0x5562F0D0);
  f.form(box(52, 16, 56, 23), const [
    0xFFFFFFFF,
    0xFFB0FFE8,
    0xFF48D0B8,
    0xFF1C4A54,
  ], round: 2.5);
  return image;
}

// ── the Sands of Ra ───────────────────────────────────────────────────────

/// The pyramids under a huge sun, with the sphinx before them and the boat
/// of the sun on its way over the sky.
class SandsSky extends MythSky {
  static const _stone = [
    0xFFFFF0B8,
    0xFFFAD890,
    0xFFECB668,
    0xFFC88850,
    0xFFA2644A,
    0xFF824E48,
    0xFF643C42,
  ];
  static const _haze = [
    0xFFFFD890,
    0xFFF8BC78,
    0xFFE89E6C,
    0xFFD0846A,
    0xFFB87068,
    0xFFA46266,
  ];
  static const _gold = [
    0xFFFFFFE0,
    0xFFFFE868,
    0xFFF4B632,
    0xFFB87424,
    0xFF643A24,
  ];
  static const _blue = [
    0xFF9CECF4,
    0xFF4ABAD8,
    0xFF2A7EB0,
    0xFF1E5488,
    0xFF182E50,
  ];

  late Image _barque;

  @override
  PixelImage paintSky(int width, int height) {
    final sky = bandedSky(width, height, const [
      0xFF3A2A6C,
      0xFF6A3A7C,
      0xFFA04C78,
      0xFFD4686A,
      0xFFF28E58,
      0xFFFFB45C,
      0xFFFFD478,
      0xFFFFE8A0,
    ], seam: height ~/ 10);
    scatterStars(sky, count: width ~/ 5, seed: 91, reach: 0.25);
    final cx = width * 0.52;
    final cy = height * 0.46;
    final r = width * 0.27;
    // Rays first, the disc over them.
    for (var y = 0; y < height * 0.8; y++) {
      for (var x = 0; x < width; x++) {
        final dx = x - cx;
        final dy = y - cy;
        final d = math.sqrt(dx * dx + dy * dy) / r;
        if (d < 1 || d > 3.2) continue;
        final ray = math.sin(math.atan2(dy, dx) * 18);
        if (ray > 0.25 && bayer(x, y) < (3.2 - d) * 0.2) {
          sky.put(x, y, d < 1.7 ? 0xFFFFE08A : 0xFFFFB070);
        }
      }
    }
    skyDisc(
      sky,
      cx: cx,
      cy: cy,
      r: r,
      disc: const [0xFFFFFFF4, 0xFFFFFAD0, 0xFFFFF09A, 0xFFFFE070, 0xFFFFCC58],
      glow: const [0xFFFFD880, 0xFFFFC070],
      reach: 1.35,
    );
    return sky;
  }

  @override
  void paintLayers(int width, int height) {
    final w = width.toDouble();
    _barque = keep(sunBoat(_gold, _blue));
    final far = (height * 0.42).round();
    layer(width, far, 0.05, (f) {
      final h = far.toDouble();
      pyramid(
        f,
        cx: w * 0.86,
        base: h,
        w: w * 0.62,
        h: h * 0.56,
        ramp: _haze,
        cap: _gold,
      );
      pyramid(f, cx: w * 0.56, base: h, w: w * 0.36, h: h * 0.32, ramp: _haze);
      pyramid(
        f,
        cx: w * 0.24,
        base: h,
        w: w * 0.92,
        h: h * 0.86,
        ramp: _stone,
        cap: _gold,
      );
    });
    final mid = (height * 0.25).round();
    layer(width, mid, 0.09, (f) {
      final h = mid.toDouble();
      hills(
        f,
        width: w,
        top: h * 0.72,
        bottom: h,
        swell: 9,
        seed: 2,
        ramp: _stone,
      );
      for (final (x, tall) in [(0.36, 0.72), (0.93, 0.92)]) {
        _obelisk(f, w * x, h * 0.84, h * tall);
      }
      _sphinx(f, w * 0.63, h * 0.9, h / 92);
      for (final (x, y, s) in [
        (0.1, 0.84, 1.0),
        (0.17, 0.88, 0.8),
        (0.45, 0.9, 0.75),
      ]) {
        _palm(f, w * x, h * y, h * 0.5 * s);
      }
    });
    final near = (height * 0.1).round();
    layer(
      width,
      near,
      0.15,
      (f) => hills(
        f,
        width: w,
        top: near * 0.42,
        bottom: near.toDouble(),
        swell: 13,
        seed: 5,
        ramp: const [
          0xFFFFE4A0,
          0xFFF0BC70,
          0xFFD4925A,
          0xFFAE6C50,
          0xFF8A524C,
          0xFF6A4048,
        ],
        length: 74,
      ),
    );
  }

  void _obelisk(FormPainter f, double x, double y, double tall) {
    f.form(box(x - 8, y - 5, x + 8, y), _stone, round: 2);
    f.form(
      polygon([
        (x - 5, y - 5),
        (x - 3.4, y - tall),
        (x + 3.4, y - tall),
        (x + 5, y - 5),
      ]),
      _stone,
      round: 3,
      tone: (px, py) => px > x + 1 ? 1.6 : 0,
    );
    f.form(
      polygon([(x - 3.6, y - tall), (x, y - tall - 7), (x + 3.6, y - tall)]),
      _gold,
    );
    final random = math.Random(x.round());
    for (var up = 10.0; up < tall - 4; up += 4.5) {
      final sign = random.nextInt(4);
      for (var i = 0; i < 4; i++) {
        for (var j = 0; j < 5; j++) {
          if ((i * sign + j * 3 + sign) % 3 == 0) {
            f.dab(x - 2 + i * 0.8, y - up + j * 0.6, 0xFF8E5440);
          }
        }
      }
    }
  }

  /// The sphinx in profile, facing left, in a striped blue and gold cloth.
  void _sphinx(FormPainter f, double x, double y, double s) {
    Spot at(double dx, double dy) => (x + dx * s, y - dy * s);
    f.form(box(x - 46 * s, y - 6 * s, x + 44 * s, y + 3), _stone, round: 2);
    double worn(double px, double py) =>
        f.noise(px * 0.5, py, 3) * 1.8 + (py % 4 < 0.6 ? 0.6 : 0);
    f.form(
      blob([
        at(-20, 6),
        at(-22, 26),
        at(-10, 33),
        at(14, 30),
        at(30, 32),
        at(40, 24),
        at(42, 6),
      ]),
      _stone,
      round: 11 * s,
      tone: worn,
    );
    f.form(
      oval(x + 29 * s, y - 17 * s, 11 * s, 12 * s),
      _stone,
      round: 9 * s,
      tone: worn,
    );
    f.form(
      blob([at(-16, 6), at(-16, 15), at(-38, 15), at(-46, 12), at(-46, 6)]),
      _stone,
      round: 5 * s,
      tone: worn,
    );
    f.form(
      tube([at(40, 10), at(48, 14), at(45, 26)], 2.4 * s, 1.5 * s),
      _stone,
    );
    // The headcloth, then the face.
    f.form(
      blob([
        at(-24, 58),
        at(-12, 62),
        at(-2, 54),
        at(3, 30),
        at(-6, 25),
        at(-14, 30),
        at(-24, 40),
      ]),
      _gold,
      round: 6 * s,
      color: (px, py, tone) => ((py + (px - x) * 0.35) % 4.4 < 2)
          ? f.pick(_blue, tone * 0.8, f.px(px), f.py(py))
          : null,
    );
    f.form(
      blob([
        at(-24, 56),
        at(-30, 50),
        at(-32, 45),
        at(-29, 42),
        at(-29, 36),
        at(-22, 34),
        at(-15, 38),
        at(-14, 54),
      ]),
      _stone,
      round: 6 * s,
    );
    f.form(tube([at(-27, 35), at(-29, 26)], 1.7 * s), _blue);
    f.dab(x - 27 * s, y - 50 * s, 0xFF3A2430, w: 4, h: 2);
    f.dab(x - 29 * s, y - 40.5 * s, 0xFF8E5440, w: 4);
    f.form(tube([at(-25, 58), at(-29, 62), at(-27, 66)], 1.4 * s), _gold);
  }

  void _palm(FormPainter f, double x, double y, double tall) {
    const bark = [0xFFC88E5E, 0xFF96603E, 0xFF6C4234, 0xFF46282A];
    const leaf = [0xFFD8E07C, 0xFF96B454, 0xFF5C8848, 0xFF3A6240, 0xFF22403A];
    final lean = tall * 0.12;
    f.form(
      tube(
        [(x, y), (x + lean * 0.3, y - tall * 0.5), (x + lean, y - tall)],
        2.2,
        1.4,
      ),
      bark,
      round: 2,
      tone: (px, py) => py % 2.6 < 0.8 ? 1 : 0,
    );
    for (var i = 0; i < 8; i++) {
      final a = math.pi * (1.02 + i * 0.137);
      final out = tall * 0.42;
      f.form(
        tube(
          [
            (x + lean, y - tall),
            (
              x + lean + math.cos(a) * out * 0.6,
              y - tall + math.sin(a) * out * 0.5,
            ),
            (
              x + lean + math.cos(a) * out,
              y - tall + math.sin(a) * out * 0.35 + out * 0.34,
            ),
          ],
          1.9,
          0.7,
        ),
        leaf,
        round: 1.6,
        base: i.isEven ? 0.8 : 0,
      );
    }
    for (var i = 0; i < 3; i++) {
      f.form(oval(x + lean - 2 + i * 2, y - tall + 2.4, 1.5, 1.7), const [
        0xFFF0A050,
        0xFFB05E34,
        0xFF5E2E2A,
      ]);
    }
  }

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    final ride = (frame.time * 0.012 + 0.3) % 1;
    blit(
      canvas,
      _barque,
      (ride * (frame.width + 90)).round() - 84,
      (frame.height * (0.25 - math.sin(ride * math.pi) * 0.1) +
              math.sin(frame.time) * 1.6)
          .round(),
      frame.pixel,
      scale: mythScale,
    );
  }

  @override
  void among(Canvas canvas, SkyFrame frame, int i) {
    if (i != 2) return;
    for (var k = 0; k < 46; k++) {
      final speed = 26 + hash01(k, 21) * 34;
      final x =
          (hash01(k, 22) * frame.width + frame.time * speed) % frame.width;
      final y =
          frame.height * (0.7 + hash01(k, 23) * 0.3) +
          math.sin(frame.time * 1.6 + k) * 4;
      block(
        canvas,
        x.round(),
        y.round(),
        2 + k % 4,
        1,
        const Color(0xFFFFEAB0),
        0.25 + hash01(k, 24) * 0.4,
        frame.pixel,
      );
    }
  }
}

/// The boat that carries the sun: a papyrus hull with a shrine and the disc.
PixelImage sunBoat(List<int> gold, List<int> blue) {
  final image = mythLayer(82, 50);
  final f = mythPainter(image);
  f.glow(42, 15, 24, 16, 0x66FFF2A0);
  f.form(
    blob([
      (4, 12),
      (9, 26),
      (20, 37),
      (60, 37),
      (72, 26),
      (78, 9),
      (73, 7),
      (64, 24),
      (56, 30),
      (24, 30),
      (13, 22),
      (8, 9),
    ]),
    gold,
    round: 5,
    color: (x, y, tone) =>
        (x % 9 < 2) && y > 26 ? f.pick(blue, tone, f.px(x), f.py(y)) : null,
  );
  for (final x in [6.0, 76.0]) {
    f.form(oval(x, 7, 4, 3.4), blue, round: 3);
  }
  f.form(box(33, 21, 51, 31), gold, round: 2);
  f.form(box(36, 24, 48, 31), blue, round: 2, base: 1);
  f.form(box(31, 19, 53, 22), blue, round: 1);
  f.form(oval(42, 11, 8, 8), const [
    0xFFFFFFFF,
    0xFFFFE27A,
    0xFFFF9A3C,
    0xFFE0522C,
    0xFF8E2C28,
  ], round: 8);
  // Oars trail behind.
  for (var i = 0; i < 4; i++) {
    f.wire([(24 + i * 9.0, 34), (19 + i * 9.0, 46)], 0xFFB87424, thick: 2);
  }
  return image;
}

// ── the sky of Tengri ─────────────────────────────────────────────────────

/// The great blue sky over the steppe: snow peaks, the tree of life with a
/// golden egg in its crown, felt yurts, and a winged horse.
class TengriSky extends MythSky {
  static const _white = [
    0xFFFFFFFF,
    0xFFF6EEE0,
    0xFFE2D4C2,
    0xFFC0B0A8,
    0xFF948896,
    0xFF544C62,
  ];
  static const _gold = [
    0xFFFFFFE4,
    0xFFFFEC84,
    0xFFFFC23A,
    0xFFD88A20,
    0xFF7C4A24,
  ];

  late List<Image> _horse;
  late List<Image> _horseBack;
  late List<Image> _clouds;

  @override
  PixelImage paintSky(int width, int height) {
    final sky = bandedSky(width, height, const [
      0xFF0A6CB4,
      0xFF0E84C8,
      0xFF1E9CD6,
      0xFF3CB4DE,
      0xFF66CAE2,
      0xFF9CDEE4,
      0xFFD4EEDC,
      0xFFFFF0C0,
    ], seam: height ~/ 10);
    final cx = width * 0.24;
    final cy = height * 0.2;
    for (var y = 0; y < cy * 2; y++) {
      for (var x = 0; x < width; x++) {
        final dx = x - cx;
        final dy = y - cy;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d < 24 || d > 48) continue;
        // Thirty-two rays shaped like grains, round the sun.
        final a = (math.atan2(dy, dx) / (2 * math.pi) * 32) % 1 - 0.5;
        final half = math.sin((d - 24) / 24 * math.pi) * 0.3;
        if (a.abs() < half) sky.put(x, y, d < 34 ? 0xFFFFE36A : 0xFFFFD24A);
      }
    }
    skyDisc(
      sky,
      cx: cx,
      cy: cy,
      r: 20,
      disc: const [0xFFFFFFF0, 0xFFFFF4A8, 0xFFFFDE58],
      glow: const [],
      reach: 1.01,
    );
    return sky;
  }

  @override
  void paintLayers(int width, int height) {
    final w = width.toDouble();
    _horse = [for (var i = 0; i < 4; i++) keep(wingedHorse(i))];
    _horseBack = [for (var i = 0; i < 4; i++) keep(mirrored(wingedHorse(i)))];
    _clouds = [
      for (var i = 0; i < 3; i++)
        keep(
          smallCloud(60 + i * 16, 24 + i * 4, const [
            0xFFFFFFFF,
            0xFFFFFFFF,
            0xFFEAF8FA,
            0xFFC4E6EE,
            0xFF9AD2E4,
          ], 60 + i),
        ),
    ];
    final far = (height * 0.3).round();
    addLayer(
      alpineRange(
        width: width,
        height: far,
        seed: 104,
        low: 0.4,
        high: 0.96,
        snowDepth: 0.45,
        haze: 0.4,
        colors: const AlpineColors(
          snow: 0xFFFFFFFF,
          snowShade: 0xFFB4D0E8,
          rock: 0xFF8EA8C4,
          rockShade: 0xFF6C88AC,
          rockDark: 0xFF5C789C,
          haze: 0xFFB8DCE0,
        ),
      ),
      far,
      0.04,
    );
    final mid = (height * 0.44).round();
    layer(width, mid, 0.08, (f) {
      final h = mid.toDouble();
      hills(
        f,
        width: w,
        top: h * 0.76,
        bottom: h,
        swell: 9,
        seed: 1,
        ramp: const [
          0xFFF4F0A0,
          0xFFDCDC78,
          0xFFB8C45C,
          0xFF92A64E,
          0xFF6E8646,
          0xFF56703E,
        ],
        length: 80,
      );
      _treeOfLife(f, w * 0.72, h * 0.82, h * 0.0062);
      _yurt(f, w * 0.17, h * 0.86, 23);
      _yurt(f, w * 0.38, h * 0.82, 16);
    });
    final near = (height * 0.1).round();
    layer(width, near, 0.16, (f) {
      hills(
        f,
        width: w,
        top: near * 0.45,
        bottom: near.toDouble(),
        swell: 8,
        seed: 4,
        ramp: const [
          0xFFE8E88C,
          0xFFBCC85C,
          0xFF8EA44A,
          0xFF6A8440,
          0xFF4E6838,
          0xFF3C5434,
        ],
        length: 52,
      );
      final random = math.Random(33);
      for (var i = 0; i < 120; i++) {
        final x = random.nextDouble() * w;
        final y = near * (0.5 + random.nextDouble() * 0.5);
        f.wire([
          (x, y),
          (x + 1.5, y - 6),
        ], i % 4 == 0 ? 0xFFF8F4C8 : 0xFF9CB050);
        if (i % 5 == 0) {
          f.dab(x, y - 8, i.isEven ? 0xFFE8402E : 0xFFFFC83A, w: 4, h: 4);
          f.dab(x + 0.5, y - 8, 0xFFFFE8A0, w: 1, h: 1);
        }
      }
    });
  }

  /// The tree of life: a white trunk, boughs that open like a bowl, and the
  /// golden egg of the bird of happiness in them.
  void _treeOfLife(FormPainter f, double x, double y, double s) {
    Spot at(double dx, double dy) => (x + dx * s, y - dy * s);
    const leaf = [
      0xFFF4FFA8,
      0xFFBCE070,
      0xFF7CB852,
      0xFF4C904C,
      0xFF326C48,
      0xFF265244,
    ];
    final random = math.Random(3);
    for (var i = 0; i < 24; i++) {
      final a = math.pi * (0.96 + random.nextDouble() * 1.08);
      final out = 34 + random.nextDouble() * 13;
      final r = (7 + random.nextDouble() * 5) * s;
      final (cx, cy) = at(math.cos(a) * out, 92 - math.sin(a) * out * 0.62);
      f.form(
        oval(cx, cy, r * 1.2, r),
        leaf,
        round: r * 0.8,
        outline: false,
        base: random.nextDouble() * 1.4,
        tone: (px, py) => f.noise(px, py, 2) * 3,
      );
    }
    for (var i = -3; i <= 3; i++) {
      f.form(
        tube(
          [
            at(i * 1.6, 36),
            at(i * 6.0, 62),
            at(i * 12.5, 84 - i.abs() * 2.0),
            at(i * 13.5, 102 - i.abs() * 5.0),
          ],
          3 * s,
          1 * s,
        ),
        _white,
        round: 2.4 * s,
        base: i > 0 ? 0.8 : 0,
      );
    }
    f.form(
      blob([
        at(-6, 48),
        at(6, 48),
        at(7, 20),
        at(15, 2),
        at(24, -4),
        at(-24, -4),
        at(-15, 2),
        at(-7, 20),
      ]),
      _white,
      round: 7 * s,
      tone: (px, py) => f.noise(px * 1.6, py * 0.2, 2) * 2,
    );
    f.glow(x, y - 96 * s, 24 * s, 26 * s, 0x77FFF6B0);
    f.form(oval(x, y - 96 * s, 14 * s, 17 * s), _gold, round: 15 * s);
    // A nest under it, and the bird over it with its wings spread.
    for (var i = 0; i < 9; i++) {
      f.wire(
        [
          at(-15 + i.toDouble(), 80 - i % 3),
          at(0, 76 + i % 4),
          at(15 - i % 5, 82),
        ],
        i.isEven ? 0xFFB4824C : 0xFF7E5636,
        thick: 2,
      );
    }
    const feather = [
      0xFFFFF4B0,
      0xFFFFC04A,
      0xFFE8702E,
      0xFFB03A34,
      0xFF5E2234,
    ];
    for (final side in [-1.0, 1.0]) {
      f.form(
        polygon([
          at(0, 122),
          at(side * 12, 134),
          at(side * 30, 138),
          at(side * 26, 131),
          at(side * 24, 127),
          at(side * 17, 124),
          at(side * 14, 119),
          at(side * 5, 116),
        ]),
        feather,
        round: 4,
        tone: (px, py) => (px - x).abs() % 3.4 < 0.8 ? 1 : 0,
      );
    }
    f.form(
      blob([
        at(-4, 122),
        at(0, 127),
        at(4, 122),
        at(2, 113),
        at(0, 106),
        at(-2, 113),
      ]),
      feather,
      round: 3,
    );
    f.form(oval(x, y - 128 * s, 2.8 * s, 3 * s), feather, round: 2);
    f.form(polygon([at(2, 129), at(6, 127.6), at(2, 126.4)]), _gold);
  }

  void _yurt(FormPainter f, double x, double y, double r) {
    f.form(box(x - r, y - r * 0.62, x + r, y), _white, round: r * 0.7);
    f.form(
      blob([
        (x - r - 1.5, y - r * 0.58),
        (x - r * 0.62, y - r * 1.0),
        (x - r * 0.18, y - r * 1.24),
        (x + r * 0.18, y - r * 1.24),
        (x + r * 0.62, y - r * 1.0),
        (x + r + 1.5, y - r * 0.58),
      ]),
      _white,
      round: r * 0.6,
    );
    for (var k = -r + 1; k < r; k += 1) {
      final on = (k * 0.8).floor().isEven;
      f.dab(x + k, y - r * 0.6, on ? 0xFFD83A32 : 0xFFFFD24A, w: 2, h: 3);
      f.dab(x + k, y - r * 0.5, on ? 0xFF1E9CB8 : 0xFFD83A32, w: 2, h: 2);
      f.dab(x + k, y - 1.6, on ? 0xFFD83A32 : 0xFF1E9CB8, w: 2, h: 3);
    }
    f.form(box(x - r * 0.2, y - r * 0.55, x + r * 0.2, y), const [
      0xFFFF8A5C,
      0xFFD83A32,
      0xFF9C2630,
      0xFF561A28,
    ], round: 2);
    f.dab(x - 1, y - r * 0.35, 0xFFFFD24A, w: 4, h: 4);
    f.form(box(x - r * 0.2, y - r * 1.32, x + r * 0.2, y - r * 1.2), const [
      0xFFB4824C,
      0xFF7E5636,
      0xFF4A3028,
    ]);
  }

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    for (var i = 0; i < _clouds.length; i++) {
      final cloud = _clouds[i];
      final wide = cloud.width / mythScale;
      final span = frame.width + wide;
      final x = (hash01(i, 15) * span + frame.time * (2.2 + i)) % span;
      blit(
        canvas,
        cloud,
        (x - wide).round(),
        (frame.height * (0.32 - 0.12 * i)).round(),
        frame.pixel,
        scale: mythScale,
      );
    }
  }

  @override
  void among(Canvas canvas, SkyFrame frame, int i) {
    if (i == 0) {
      final ride = MythSky.trip(frame.time, every: 17, time: 11, first: 1);
      if (ride == null) return;
      final right = ride.trip.isEven;
      final step = (frame.time * 9).floor() % 4;
      final span = frame.width + 76.0;
      final x = right
          ? ride.along * span - 72
          : frame.width - ride.along * span;
      final y =
          frame.height * (0.36 - math.sin(ride.along * math.pi) * 0.12) +
          math.sin(frame.time * 7) * 2;
      for (var k = 1; k < 16; k++) {
        block(
          canvas,
          (right ? x + 8 - k * 4 : x + 64 + k * 4).round(),
          (y + 34 + math.sin(k * 0.9 + frame.time * 5) * 5).round(),
          k.isEven ? 2 : 1,
          k.isEven ? 2 : 1,
          k % 3 == 0 ? const Color(0xFFFFFFFF) : const Color(0xFFFFE27A),
          (1 - k / 16) * 0.9,
          frame.pixel,
        );
      }
      blit(
        canvas,
        (right ? _horse : _horseBack)[step],
        x.round(),
        y.round(),
        frame.pixel,
        scale: mythScale,
      );
    }
    if (i != 1) return;
    // Smoke from the yurts.
    for (final (x, y) in [(0.17, 0.86), (0.38, 0.82)]) {
      for (var k = 0; k < 8; k++) {
        final life = (frame.time * 0.12 + k / 8) % 1;
        block(
          canvas,
          (frame.width * x + math.sin(life * 5 + k) * 3 + life * 9).round(),
          (topOf(1, frame) + frame.height * 0.44 * y - 30 - life * 46).round(),
          2 + (life * 4).floor(),
          2 + (life * 3).floor(),
          const Color(0xFFF4F0EA),
          0.5 * (1 - life),
          frame.pixel,
        );
      }
    }
  }
}

/// A white winged horse at a gallop, one of four steps, running right.
PixelImage wingedHorse(int step) {
  final image = mythLayer(72, 56);
  final f = mythPainter(image, seed: 6);
  const coat = [
    0xFFFFFFFF,
    0xFFF4F0F0,
    0xFFDCD8E4,
    0xFFB8B8D0,
    0xFF8C90B4,
    0xFF4C5480,
  ];
  const mane = [0xFFFFF4B8, 0xFFFFD25A, 0xFFE89A30, 0xFFA85E2C, 0xFF5E3634];
  final swing = const [1.0, 0.35, -0.8, -0.1][step];
  final lift = const [0.0, -1.0, -2.0, -1.0][step];
  Spot at(double x, double y) => (x, y + lift);
  // Legs on the far side, a beat behind.
  void leg(double x, double way, double base) => f.form(
    tube(
      [
        at(x, 35),
        at(x + way * 5, 42),
        at(x + way * 11, 45 - way.abs() * 1.5),
        at(x + way * 14, 49 - way.abs() * 3),
      ],
      2.6,
      1.3,
    ),
    coat,
    round: 2,
    base: base,
  );
  leg(25, -swing * 0.8, 1.6);
  leg(47, swing * 0.8, 1.6);
  f.form(
    tube([at(18, 30), at(9, 30), at(2, 37 + swing * 2)], 3.4, 1.2),
    mane,
    round: 3,
  );
  final wing = const [-1.0, -0.3, 0.7, 0.1][step];
  void feathers(double base, double dx) => f.form(
    polygon([
      at(43 + dx, 27),
      at(38 + dx, 25 + wing * 10),
      at(26 + dx, 24 + wing * 21),
      at(12 + dx, 21 + wing * 20),
      at(17 + dx, 24 + wing * 14),
      at(15 + dx, 27 + wing * 11),
      at(22 + dx, 28 + wing * 7),
      at(23 + dx, 31 + wing * 4),
      at(32 + dx, 31),
    ]),
    coat,
    round: 4,
    base: base,
    tone: (x, y) => (x * 0.8 + y * 0.6) % 4 < 0.9 ? 1.2 : 0,
  );
  feathers(1.6, 5);
  f.form(
    blob([
      at(17, 30),
      at(24, 25),
      at(36, 27),
      at(48, 24),
      at(53, 30),
      at(48, 38),
      at(34, 37),
      at(22, 38),
    ]),
    coat,
    round: 7,
  );
  f.form(
    blob([
      at(44, 29),
      at(50, 16),
      at(56, 11),
      at(60, 14),
      at(55, 24),
      at(52, 34),
    ]),
    coat,
    round: 5,
  );
  f.form(
    blob([
      at(54, 9),
      at(60, 8),
      at(69, 17),
      at(68, 21),
      at(64, 21),
      at(56, 17),
    ]),
    coat,
    round: 4,
  );
  f.form(polygon([at(54, 10), at(55, 4), at(58, 9)]), coat);
  f.form(
    blob([
      at(54, 6),
      at(48, 11),
      at(42, 22),
      at(40, 28),
      at(47, 23),
      at(53, 13),
    ]),
    mane,
    round: 3,
    tone: (x, y) => (x + y) % 3 < 0.9 ? 1 : 0,
  );
  f.dab(60, 12 + lift, 0xFF2A2444, w: 2, h: 3);
  leg(22, swing, 0);
  leg(49, -swing, 0);
  feathers(0, 0);
  return image;
}

// ── the Land of Spirits ───────────────────────────────────────────────────

/// A spring night by a lake as still as a mirror: a great moon, a snowy
/// cone, a pagoda, a red gate in the water, cherry boughs and lanterns.
class SpiritsSky extends MythSky {
  static const _red = [
    0xFFFFB08C,
    0xFFF46A4C,
    0xFFCC3C38,
    0xFF962A38,
    0xFF641E34,
    0xFF34142A,
  ];
  static const _roof = [
    0xFF9CA0D0,
    0xFF6A6CA4,
    0xFF484A7E,
    0xFF32325C,
    0xFF1C1A3A,
  ];
  static const _bloom = [
    0xFFFFFFFF,
    0xFFFFDCE8,
    0xFFFFB0CC,
    0xFFEC7CA8,
    0xFFB85488,
    0xFF7C3C70,
  ];

  late Image _boughs;
  late Image _lantern;

  @override
  PixelImage paintSky(int width, int height) {
    final sky = bandedSky(width, height, const [
      0xFF151038,
      0xFF22184E,
      0xFF382264,
      0xFF582E78,
      0xFF823E88,
      0xFFB25490,
      0xFFE07C98,
      0xFFFFB4A4,
    ], seam: height ~/ 10);
    scatterStars(sky, count: width ~/ 3, seed: 55, reach: 0.5);
    final cx = width * 0.64;
    final cy = height * 0.3;
    final r = width * 0.24;
    skyDisc(
      sky,
      cx: cx,
      cy: cy,
      r: r,
      disc: const [0xFFFFFFF4, 0xFFFFFAE4, 0xFFFFF0D0],
      glow: const [0xFFB878B0, 0xFF7C4890, 0xFF5A3480],
      reach: 1.7,
    );
    // The seas of the Moon, faintly.
    for (var y = (cy - r).floor(); y < cy + r; y++) {
      for (var x = (cx - r).floor(); x < cx + r; x++) {
        if (math.pow(x - cx, 2) + math.pow(y - cy, 2) > r * r * 0.94) continue;
        final sea = smoothNoise(x / 17, y / 15, period: 512, seed: 6);
        if (sea > 0.58 && bayer(x, y) < (sea - 0.5) * 3) {
          sky.put(x, y, 0xFFF0D8CC);
        }
      }
    }
    return sky;
  }

  @override
  void paintLayers(int width, int height) {
    final w = width.toDouble();
    _boughs = keep(_cherryBoughs(width));
    _lantern = keep(paperLantern());
    final rows = (height * 0.36).round();
    final water = (height * 0.17).round();
    final shore = mythLayer(width, rows);
    final f = mythPainter(shore, seed: 8);
    final h = rows.toDouble();
    // The cone of the sleeping mountain, snow running down its gullies.
    final cx = w * 0.3;
    f.form(
      polygon([
        (w * -0.3, h + 2),
        (cx - 60, h * 0.6),
        (cx - 26, h * 0.26),
        (cx - 13, h * 0.13),
        (cx - 4, h * 0.15),
        (cx + 6, h * 0.13),
        (cx + 13, h * 0.14),
        (cx + 28, h * 0.28),
        (cx + 64, h * 0.62),
        (w * 0.95, h + 2),
      ]),
      const [
        0xFFB892CC,
        0xFF9874B8,
        0xFF785CA2,
        0xFF5E488A,
        0xFF4A3A74,
        0xFF3C3064,
      ],
      round: 10,
      outline: false,
      tone: (x, y) => f.noise((x - cx) / (y + 8) * 40, y * 0.2, 2) * 2.2,
      color: (x, y, tone) {
        final gully = f.noise((x - cx) / (y + 8) * 60, 1, 3, 5);
        if (y > h * (0.42 + gully * 0.42)) return null;
        return f.pick(
          const [
            0xFFFFFFFF,
            0xFFFFEEF0,
            0xFFF0D0E4,
            0xFFC8A4D0,
            0xFFA080BC,
            0xFFA080BC,
          ],
          tone * 0.9,
          f.px(x),
          f.py(y),
        );
      },
    );
    cloudBank(
      f,
      width: w,
      base: h * 0.8,
      tall: h * 0.12,
      seed: 4,
      ramp: const [0xFFFFD8D0, 0xFFF0A8B4, 0xFFCC80A8, 0xFF9E6098, 0xFF7A4C88],
      step: 20,
    );
    hills(
      f,
      width: w,
      top: h * 0.86,
      bottom: h,
      swell: 5,
      seed: 2,
      ramp: const [0xFF8C6CA0, 0xFF5C4C80, 0xFF443A68, 0xFF332C54, 0xFF282244],
    );
    _pagoda(f, w * 0.83, h * 0.92, h * 0.74);
    addLayer(shore, rows, 0.05);
    // The lake holds the whole of it upside down.
    final lake = reflection(shore, water * mythScale, 0xFF3A2A66, 0.3);
    // The shore floats over the lake: it is drawn in the same layer.
    _lakeRows = water;
    addLayer(lake, water, 0.05);
    final gate = (height * 0.27).round();
    layer(
      width,
      gate,
      0.09,
      (f) => _gate(f, w * 0.36, gate * 0.86, gate * 0.8),
    );
  }

  var _lakeRows = 0;

  @override
  int topOf(int i, SkyFrame frame) =>
      super.topOf(i, frame) - (i == 0 ? _lakeRows : 0);

  void _pagoda(FormPainter f, double x, double y, double tall) {
    f.form(box(x - 24, y - 4, x + 24, y + 2), const [
      0xFFC0B4D0,
      0xFF8478A4,
      0xFF5C5080,
      0xFF342C54,
    ]);
    final floor = tall / 6.2;
    for (var i = 0; i < 5; i++) {
      final base = y - 4 - i * floor;
      final half = 19.0 - i * 2.6;
      f.form(
        box(x - half * 0.7, base - floor, x + half * 0.7, base),
        _red,
        round: 3,
      );
      for (var k = -2; k <= 2; k++) {
        f.form(
          box(
            x + k * half * 0.26 - 1.6,
            base - floor * 0.6,
            x + k * half * 0.26 + 1.6,
            base - 2,
          ),
          const [0xFFFFFFD8, 0xFFFFE488, 0xFFFFB84C, 0xFF7C3430],
          round: 2,
        );
      }
      final up = base - floor * 0.72;
      f.form(
        blob([
          (x - half - 7, up - 3.5),
          (x - half, up + 1.5),
          (x, up + 2.2),
          (x + half, up + 1.5),
          (x + half + 7, up - 3.5),
          (x + half * 0.7, up - floor * 0.36),
          (x, up - floor * 0.5),
          (x - half * 0.7, up - floor * 0.36),
        ]),
        _roof,
        round: 4,
        tone: (px, py) => (px - x).abs() % 2.4 < 0.7 ? 0.9 : 0,
      );
      for (final side in [-1, 1]) {
        f.dab(x + side * (half + 6), up - 2, 0xFFFFD27A, w: 2, h: 4);
      }
    }
    final top = y - 4 - 5 * floor;
    f.form(box(x - 0.9, top - floor * 0.9, x + 0.9, top + 2), const [
      0xFFFFF4B8,
      0xFFFFC04A,
      0xFFA8642C,
      0xFF4A2A34,
    ]);
    for (var k = 0; k < 4; k++) {
      f.form(oval(x, top - 3 - k * 2.8, 2.8 - k * 0.4, 0.9), const [
        0xFFFFF4B8,
        0xFFFFC04A,
        0xFFA8642C,
      ]);
    }
  }

  /// The red gate that stands in the water.
  void _gate(FormPainter f, double x, double y, double tall) {
    final half = tall * 0.44;
    for (final side in [-1.0, 1.0]) {
      final foot = x + side * half * 0.8;
      f.form(
        polygon([
          (foot - 4.5, y),
          (foot - 3.4 - side, y - tall * 0.9),
          (foot + 3.4 - side, y - tall * 0.9),
          (foot + 4.5, y),
        ]),
        _red,
        round: 4,
        tone: (px, py) => f.noise(px * 2, py * 0.3, 2) * 1.4,
      );
      f.form(box(foot - 6, y - 7, foot + 6, y), _roof, round: 3);
    }
    f.form(
      box(x - half, y - tall * 0.68, x + half, y - tall * 0.61),
      _red,
      round: 3,
    );
    f.form(box(x - 4, y - tall * 0.84, x + 4, y - tall * 0.66), const [
      0xFFFFF0A8,
      0xFFF0B84A,
      0xFF4A2C44,
      0xFF2A1830,
    ], round: 3);
    f.form(
      blob([
        (x - half * 1.22, y - tall * 0.95),
        (x - half * 0.5, y - tall * 0.86),
        (x + half * 0.5, y - tall * 0.86),
        (x + half * 1.22, y - tall * 0.95),
        (x + half * 1.14, y - tall * 0.82),
        (x, y - tall * 0.79),
        (x - half * 1.14, y - tall * 0.82),
      ]),
      _red,
      round: 3,
    );
    f.form(
      blob([
        (x - half * 1.32, y - tall),
        (x - half * 0.5, y - tall * 0.91),
        (x + half * 0.5, y - tall * 0.91),
        (x + half * 1.32, y - tall),
        (x + half * 1.24, y - tall * 0.92),
        (x, y - tall * 0.85),
        (x - half * 1.24, y - tall * 0.92),
      ]),
      _roof,
      round: 3,
    );
    // Its broken reflection.
    for (var j = 0; j < tall * 0.16; j++) {
      for (final side in [-1.0, 1.0]) {
        if (j % 4 == 3) continue;
        f.dab(
          x + side * half * 0.8 - 4 + math.sin(j * 1.3) * 2,
          y + j + 1,
          j.isEven ? 0xFF8C2C40 : 0xFF5C2450,
          w: 15,
          h: 2,
        );
      }
    }
    // A rope with paper streamers.
    f.wire(
      [
        (x - half * 0.78, y - tall * 0.6),
        (x, y - tall * 0.52),
        (x + half * 0.78, y - tall * 0.6),
      ],
      0xFFF4DCA0,
      thick: 3,
    );
    for (var k = -2; k <= 2; k++) {
      final px = x + k * half * 0.3;
      final py = y - tall * (0.53 + k * k * 0.015);
      for (var j = 0; j < 5; j++) {
        f.dab(px + (j.isEven ? 0 : 1.5), py + j * 2, 0xFFFFFFFF, w: 4, h: 4);
      }
    }
  }

  PixelImage _cherryBoughs(int width) {
    const rows = 90;
    final image = mythLayer(width, rows);
    final f = mythPainter(image, seed: 17);
    const bark = [0xFF9C707C, 0xFF6C4860, 0xFF482E4C, 0xFF2A1A34];
    final random = math.Random(6);
    final tips = <Spot>[];
    void bough(List<Spot> line, double r) {
      f.form(tube(line, r, 0.8), bark, round: r);
      tips.addAll(curve(line).skip(6));
    }

    final w = width.toDouble();
    bough([(-4, 8), (28, 20), (58, 20), (92, 38)], 4.5);
    bough([(24, 18), (40, 38), (46, 62)], 2.4);
    bough([(56, 20), (78, 14), (104, 18)], 2);
    bough([(w + 4, 2), (w - 26, 14), (w - 50, 12), (w - 74, 26)], 3.6);
    bough([(w - 24, 14), (w - 34, 34), (w - 30, 52)], 2);
    for (var i = 0; i < 150; i++) {
      final (tx, ty) = tips[random.nextInt(tips.length)];
      final r = 2 + random.nextDouble() * 4.5;
      f.form(
        oval(
          tx + (random.nextDouble() - 0.5) * 17,
          ty + (random.nextDouble() - 0.5) * 13,
          r * 1.2,
          r,
        ),
        _bloom,
        round: r,
        outline: false,
        base: random.nextDouble() * 1.6,
        tone: (x, y) => f.noise(x, y, 1.6) * 3,
      );
    }
    return image;
  }

  @override
  void among(Canvas canvas, SkyFrame frame, int i) {
    if (i == 1) {
      final top = topOf(1, frame);
      for (var k = 0; k < 24; k++) {
        final glow = 0.2 + 0.25 * math.sin(frame.time * 1.3 + k * 1.9);
        block(
          canvas,
          (hash01(k, 31) * frame.width + math.sin(frame.time * 0.5 + k) * 6)
              .round(),
          top + 2 + (hash01(k, 32) * (_lakeRows - 4)).floor(),
          6 + k % 14,
          1,
          const Color(0xFFFFE4DC),
          glow,
          frame.pixel,
        );
      }
      return;
    }
    if (i != 2) return;
    // Lanterns let go for the spirits.
    for (var k = 0; k < 7; k++) {
      final life = (frame.time * 0.022 + k / 7) % 1;
      blitFine(
        canvas,
        _lantern,
        (frame.width * hash01(k, 35) + math.sin(frame.time * 0.5 + k) * 9)
            .round(),
        (frame.height * (0.98 - life * 1.05)).round(),
        frame.pixel,
      );
    }
    blit(
      canvas,
      _boughs,
      0,
      (frame.climb * 0.05).floor().clamp(-90, 0),
      frame.pixel,
      scale: mythScale,
    );
    for (var k = 0; k < 36; k++) {
      final life =
          (frame.time * (0.05 + hash01(k, 36) * 0.04) + hash01(k, 37)) % 1;
      final x =
          (hash01(k, 38) * frame.width +
              life * 60 +
              math.sin(life * 16 + k) * 8) %
          frame.width;
      block(
        canvas,
        x.round(),
        (life * frame.height).round(),
        (frame.time * 3 + k).floor().isEven ? 2 : 1,
        1,
        Color(_bloom[1 + k % 3]),
        0.9,
        frame.pixel,
      );
    }
  }

  void blitFine(Canvas canvas, Image image, int x, int y, double pixel) =>
      blit(canvas, image, x, y, pixel, scale: mythScale);
}

PixelImage paperLantern() {
  final image = mythLayer(16, 20);
  final f = mythPainter(image);
  f.glow(8, 10, 8, 10, 0x55FFC870);
  f.form(
    blob([(4, 4), (12, 4), (13, 10), (11, 16), (5, 16), (3, 10)]),
    const [0xFFFFFFE0, 0xFFFFE08A, 0xFFFFB04C, 0xFFE8743C, 0xFF9C3C40],
    round: 5,
    tone: (x, y) => y % 3 < 0.7 ? 0.8 : 0,
  );
  f.dab(5, 16, 0xFF4A2A44, w: 12, h: 2);
  return image;
}

// ── the City of the Sun ───────────────────────────────────────────────────

/// A stepped pyramid in the jungle at dawn, a stone calendar turning in the
/// sky behind it, and the feathered serpent winding across.
class SunSky extends MythSky {
  static const _stone = [
    0xFFFFF2C4,
    0xFFECCF98,
    0xFFC8A47C,
    0xFFA07E70,
    0xFF7A6068,
    0xFF5A4A5E,
    0xFF40384E,
  ];
  static const _gold = [
    0xFFFFFFD0,
    0xFFFFE066,
    0xFFF4AC30,
    0xFFB46E24,
    0xFF5E3828,
  ];

  static const _teeth = 20;
  static const _turns = 5;
  late List<Image> _wheel;
  late List<Image> _heart;
  var _wheelSize = 0;
  var _heartSize = 0;

  @override
  PixelImage paintSky(int width, int height) {
    final sky = bandedSky(width, height, const [
      0xFF0F4A6E,
      0xFF18687E,
      0xFF2C8A8A,
      0xFF5CAE90,
      0xFFA0CC90,
      0xFFE4DC84,
      0xFFFFC868,
      0xFFFFA45C,
    ], seam: height ~/ 10);
    scatterStars(
      sky,
      count: width ~/ 6,
      seed: 81,
      reach: 0.2,
      colors: const [0xFF5CA0B0, 0xFFA8DCD8, 0xFFFFFFFF],
    );
    return sky;
  }

  @override
  void paintLayers(int width, int height) {
    final w = width.toDouble();
    _wheelSize = (width * 0.62).round();
    _heartSize = (_wheelSize * 0.56).round();
    _wheel = [
      for (var i = 0; i < _turns; i++)
        keep(_ring(_wheelSize, i / _turns / _teeth)),
    ];
    _heart = [
      for (var i = 0; i < _turns; i++)
        keep(_calendarHeart(_heartSize, -i / _turns / 16)),
    ];
    final far = (height * 0.24).round();
    layer(width, far, 0.04, (f) {
      hills(
        f,
        width: w,
        top: far * 0.4,
        bottom: far.toDouble(),
        swell: 16,
        seed: 3,
        ramp: const [
          0xFFB8D098,
          0xFF86B08C,
          0xFF639484,
          0xFF4A7C7A,
          0xFF3A686E,
        ],
        length: 46,
      );
    });
    final mid = (height * 0.5).round();
    layer(width, mid, 0.07, (f) => _pyramidOfTheSun(f, w, mid.toDouble()));
    final near = (height * 0.16).round();
    layer(width, near, 0.14, (f) => _jungle(f, w, near.toDouble()));
  }

  /// The outer wheel of the calendar, turned by [turn] of a circle.
  PixelImage _ring(int size, double turn) {
    final image = PixelImage(size, size);
    final c = (size - 1) / 2;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final dx = x - c;
        final dy = y - c;
        final d = math.sqrt(dx * dx + dy * dy) / c;
        if (d > 1) continue;
        final a = (math.atan2(dy, dx) / (2 * math.pi) + 1 - turn) * _teeth % 1;
        final tooth = a > 0.25 && a < 0.75;
        if (d > 0.91 && !tooth || d < 0.56) continue;
        final light = -(dx + dy) / c * 0.9;
        var tone = 2.4 - light;
        // Carved panels between two raised rims.
        if ((d - 0.86).abs() < 0.02 || (d - 0.6).abs() < 0.02) tone -= 1.4;
        if (d > 0.64 && d < 0.83) {
          final across = (d - 0.64) / 0.19;
          final edge = a < 0.09 || a > 0.91;
          final sign =
              (across - 0.5).abs() < 0.12 && (a - 0.5).abs() < 0.26 ||
              (a - 0.5).abs() < 0.07 ||
              (across - 0.85).abs() < 0.07 && (a - 0.5).abs() < 0.26;
          tone += edge ? 1.8 : (sign ? 1.6 : -0.3);
        }
        image.put(
          x,
          y,
          _stone[(tone + (bayer(x, y) - 0.5) * 0.7).round().clamp(0, 6)],
        );
      }
    }
    return image;
  }

  /// The inner disc with rays and, held still in the middle, a face.
  PixelImage _calendarHeart(int size, double turn) {
    final image = PixelImage(size, size);
    final c = (size - 1) / 2;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final dx = x - c;
        final dy = y - c;
        final d = math.sqrt(dx * dx + dy * dy) / c;
        if (d > 1) continue;
        final light = -(dx + dy) / c * 0.8;
        final a = (math.atan2(dy, dx) / (2 * math.pi) + 1 - turn) * 16 % 1;
        final ray = d > 0.5 && (a - 0.5).abs() < (1 - d) * 0.95;
        final ramp = ray || d < 0.5 ? _gold : _stone;
        var tone = (ramp == _gold ? 1.4 : 3.2) - light;
        if (d > 0.95) tone += 1;
        if ((d - 0.5).abs() < 0.035) tone += 1.6;
        image.put(
          x,
          y,
          ramp[(tone + (bayer(x, y) - 0.5) * 0.6).round().clamp(
            0,
            ramp.length - 1,
          )],
        );
      }
    }
    void dab(double x, double y, double w, double h, int color) {
      for (var j = 0; j < h * c; j++) {
        for (var i = 0; i < w * c; i++) {
          image.put((c + x * c + i).round(), (c + y * c + j).round(), color);
        }
      }
    }

    for (final side in [-1, 1]) {
      dab(side * 0.2 - 0.09, -0.17, 0.18, 0.12, 0xFF4A2A28);
      dab(side * 0.2 - 0.04, -0.15, 0.08, 0.08, 0xFF4CE0C0);
    }
    dab(-0.05, -0.08, 0.1, 0.18, 0xFFB46E24);
    dab(-0.2, 0.17, 0.4, 0.13, 0xFF4A2A28);
    dab(-0.06, 0.2, 0.12, 0.2, 0xFFE8503E);
    return image;
  }

  void _pyramidOfTheSun(FormPainter f, double w, double h) {
    final x = w * 0.5;
    final base = h * 0.94;
    const steps = 7;
    final tier = h * 0.074;
    double joints(double px, double py) {
      final row = (py / 3.4).floor();
      return (py % 3.4 < 0.6 || (px + (row.isOdd ? 3 : 0)) % 6 < 0.6
              ? 0.9
              : 0) +
          f.noise(px, py, 4) * 1.4;
    }

    for (var i = 0; i < steps; i++) {
      final half = w * (0.46 - i * 0.05);
      final y = base - i * tier;
      f.form(
        polygon([
          (x - half, y),
          (x - half + 4, y - tier),
          (x + half - 4, y - tier),
          (x + half, y),
        ]),
        _stone,
        round: 4,
        tone: (px, py) => joints(px, py) + (px > x ? 1.0 : 0),
      );
      // Moss runs over the edges of the terraces.
      for (var k = -half + 5; k < half - 6; k += 1) {
        final hang = f.noise(k + i * 40, 0, 5) * 12;
        if (hang > 0.6) {
          f.dab(
            x + k,
            y - tier,
            i.isEven ? 0xFF5E9450 : 0xFF7CB456,
            w: 2,
            h: (hang * 1.8).round(),
          );
        }
      }
      for (final side in [-1.0, 1.0]) {
        f.form(
          box(
            x + side * (half * 0.66) - 3,
            y - tier * 0.72,
            x + side * (half * 0.66) + 3,
            y - tier * 0.25,
          ),
          _gold,
          round: 2,
        );
      }
    }
    final top = base - steps * tier;
    // The stair up the middle, with serpents down both sides.
    for (var y = top; y < base; y += 1) {
      final half = 11 + (y - top) * 0.045;
      for (var k = -half; k <= half; k += 0.5) {
        final row = (y * 2).round() % 4;
        f.dab(
          x + k,
          y,
          k.abs() > half - 2.4
              ? _gold[1 + ((y / 3).floor() % 3)]
              : _stone[row < 2 ? 0 : 3],
          w: 1,
          h: 2,
        );
      }
    }
    for (final side in [-1.0, 1.0]) {
      final sx = x + side * (11 + (base - top) * 0.045);
      f.form(
        blob([
          (sx - 6, base),
          (sx - 6, base - 8),
          (sx, base - 12),
          (sx + 6, base - 8),
          (sx + 6, base),
        ]),
        const [0xFFB8FFE8, 0xFF58D8B8, 0xFF249C90, 0xFF1C6470, 0xFF143848],
        round: 5,
      );
      f.dab(sx - 3, base - 8, 0xFFFFE066, w: 4, h: 4);
      f.dab(sx + 1.5, base - 8, 0xFFFFE066, w: 4, h: 4);
      f.dab(sx - 4, base - 3, 0xFFFFFFFF, w: 16, h: 2);
    }
    // The house of the sun on top.
    f.form(box(x - 24, top - 20, x + 24, top), _stone, round: 3, tone: joints);
    for (final dx in [-14.0, 0.0, 14.0]) {
      f.form(box(x + dx - 3.6, top - 13, x + dx + 3.6, top), const [
        0xFFFFC860,
        0xFF8E4A34,
        0xFF3A2434,
        0xFF241828,
      ], round: 5);
    }
    f.form(box(x - 27, top - 24, x + 27, top - 19), _gold, round: 2);
    f.form(
      polygon([
        (x - 19, top - 24),
        (x - 15, top - 40),
        (x + 15, top - 40),
        (x + 19, top - 24),
      ]),
      _stone,
      round: 3,
      tone: (px, py) => ((px - x).abs() % 6 < 2.4) == (py % 6 < 3) ? 1.6 : -0.2,
    );
    f.form(oval(x, top - 32, 6, 6), _gold, round: 5);
  }

  void _jungle(FormPainter f, double w, double h) {
    final random = math.Random(44);
    const leaf = [
      0xFFDCF88C,
      0xFF9CD860,
      0xFF5CAC50,
      0xFF3A8250,
      0xFF28604A,
      0xFF1C4440,
    ];
    for (var row = 0; row < 3; row++) {
      for (var x = -8.0; x < w + 8; x += 11) {
        final r = 8 + random.nextDouble() * 9;
        f.form(
          oval(
            x + random.nextDouble() * 9,
            h * (0.42 + row * 0.24) + random.nextDouble() * 9,
            r * 1.2,
            r,
          ),
          leaf,
          round: r * 0.8,
          base: 1.8 - row * 0.2 + random.nextDouble(),
          outline: false,
          tone: (px, py) => f.noise(px, py, 2.2) * 3.6,
        );
      }
    }
    // Broad leaves in front, and flowers.
    for (var i = 0; i < 16; i++) {
      final x = random.nextDouble() * w;
      for (var k = 0; k < 5; k++) {
        final a = -math.pi * (0.12 + k * 0.19);
        final out = 13 + random.nextDouble() * 9;
        f.form(
          tube(
            [
              (x, h),
              (x + math.cos(a) * out * 0.6, h + math.sin(a) * out * 0.9),
              (x + math.cos(a) * out * 1.2, h + math.sin(a) * out * 0.8),
            ],
            2.6,
            0.7,
          ),
          leaf,
          round: 2,
          base: k.isEven ? 0.4 : 1.4,
        );
      }
      if (i.isEven) {
        f.form(oval(x + 5, h * 0.62, 3, 3), const [
          0xFFFFE8A0,
          0xFFFF7A6A,
          0xFFD83A5C,
          0xFF7C2448,
        ], round: 3);
      }
    }
  }

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    // The wheel moves in ticks, the inner disc against it.
    final beat = (frame.time * 2).floor();
    final x = (frame.width - _wheelSize) ~/ 2;
    final y = (frame.height * 0.13).round() + (frame.climb * 0.03).floor();
    blit(canvas, _wheel[beat % _turns], x, y, frame.pixel);
    final inset = (_wheelSize - _heartSize) ~/ 2;
    blit(canvas, _heart[beat % _turns], x + inset, y + inset, frame.pixel);
    _serpent(canvas, frame);
  }

  /// The feathered serpent: a wave of green scales with a gold belly and a
  /// crest of red and blue plumes.
  void _serpent(Canvas canvas, SkyFrame frame) {
    final ride = MythSky.trip(frame.time, every: 21, time: 16, first: 1);
    if (ride == null) return;
    const links = 66;
    final right = ride.trip.isEven;
    final way = right ? 1 : -1;
    final lead = ride.along * (frame.width + 190) - 20;
    for (var i = links; i >= 0; i--) {
      final back = lead - i * 2.4;
      final x = right ? back : frame.width - back;
      final y =
          frame.height * 0.33 +
          math.sin(back * 0.045 - frame.time * 0.6) * 22 +
          math.sin(back * 0.021) * 14;
      final r = i < 3 ? 5.0 : 4.6 * (1 - i / (links * 1.15));
      final size = math.max(2, (r * 2).round());
      final px = (x - r).round();
      final py = (y - r).round();
      void dab(int dx, int dy, int w, int h, int color) =>
          block(canvas, px + dx, py + dy, w, h, Color(color), 1, frame.pixel);
      if (i % 3 == 0 && i > 2) {
        final up = 3 + (math.sin(frame.time * 6 - i) * 1.4).round();
        dab(size ~/ 2, -up, 2, up, i % 2 == 0 ? 0xFFF2503E : 0xFF3C8CF0);
        dab(size ~/ 2, -up, 1, 1, 0xFFFFF0A8);
      }
      dab(-1, 1, size + 2, size - 2, 0xFF123C44);
      dab(0, 0, size, size, i % 4 < 2 ? 0xFF34C08C : 0xFF1E9C84);
      dab(0, 0, size, 1, 0xFF9CF4B0);
      dab(0, size - 2, size, 2, i.isEven ? 0xFFF6C23C : 0xFFFFE488);
      if (i != 0) continue;
      // The head, in a ruff of plumes.
      final front = right ? size - 1 : -7;
      for (var k = 0; k < 7; k++) {
        final a = math.pi * (0.55 + k * 0.15);
        final fx = (way * math.cos(a) * 11).round() + size ~/ 2;
        final fy = (-math.sin(a) * 11).round() + size ~/ 2;
        dab(fx - 1, fy - 1, 3, 3, k.isEven ? 0xFFF2503E : 0xFF3C8CF0);
        dab(fx ~/ 2 + 2, fy ~/ 2 + 2, 3, 3, 0xFF4CE0A0);
      }
      dab(front, 1, 8, 4, 0xFF34C08C);
      dab(front, 1, 8, 1, 0xFF9CF4B0);
      dab(front, 6, 6, 2, 0xFFF6C23C);
      dab(right ? size + 1 : -3, 5, 1, 2, 0xFFFFFFFF);
      dab(right ? size + 4 : -6, 5, 1, 2, 0xFFFFFFFF);
      dab(right ? size - 3 : 1, 2, 2, 2, 0xFFFFF4A0);
      dab(right ? size - 2 : 1, 2, 1, 2, 0xFF241420);
      if ((frame.time * 3).floor().isEven) {
        dab(right ? size + 7 : -11, 5, 4, 1, 0xFFF2503E);
      }
    }
  }
}
