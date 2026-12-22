import 'dart:math' as math;
import 'dart:ui';

import 'highland_art.dart';
import 'island_pixels.dart' show PixelImage;
import 'ice_art.dart';
import 'moon_art.dart';
import 'island_sprites.dart' show rasterizePixels;
import 'noise.dart';
import 'sky_pixels.dart';
import 'smoke_art.dart';
import 'stadium_art.dart';
import 'stadium_scene.dart';

/// What a far backdrop needs from the game for one frame.
class SkyFrame {
  const SkyFrame({
    required this.size,
    required this.pixel,
    required this.climb,
    required this.time,
    this.eruption,
    this.clock,
  });

  final Size size;

  /// Seconds left in the chase in the Wizard Stadium, for its scoreboard;
  /// null when there is none.
  final double? clock;

  /// How far an eruption of the volcano has got, 0 to 1; null when quiet.
  final double? eruption;

  /// Screen pixels per art pixel.
  final double pixel;

  /// Art pixels the camera has climbed since the ball arrived in this world.
  final double climb;

  /// Seconds of play, for the animation; it stops while the game is paused.
  final double time;

  int get width => (size.width / pixel).ceil();
  int get height => (size.height / pixel).ceil();
}

/// The backdrop of a world away from home, painted on the art grid like the
/// islands. Still layers are drawn once per screen size and kept as images;
/// the moving parts are a few hundred rectangles a frame.
abstract class WorldSky {
  int _width = 0;
  int _height = 0;
  final _images = <Image>[];
  final _image = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  final _dot = Paint()..isAntiAlias = false;
  final _faded = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  void paint(Canvas canvas, SkyFrame frame) {
    prepare(frame.width, frame.height);
    draw(canvas, frame);
  }

  /// Makes the still layers ahead of time, for example while a portal to
  /// this world is open, so the ride does not stall on them.
  void prepare(int width, int height) {
    if (width == _width && height == _height) return;
    _release();
    _width = width;
    _height = height;
    build(width, height);
  }

  /// Makes the still layers for a screen of [width] by [height] art pixels.
  void build(int width, int height);

  void draw(Canvas canvas, SkyFrame frame);

  Image keep(PixelImage pixels) {
    final image = rasterizePixels(pixels);
    _images.add(image);
    return image;
  }

  /// Draws [image] with its top left corner on art pixel ([x], [y]).
  void blit(Canvas canvas, Image image, int x, int y, double pixel) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(
        x * pixel,
        y * pixel,
        image.width * pixel,
        image.height * pixel,
      ),
      _image,
    );
  }

  /// Draws [image] like [blit], see-through by [alpha].
  void blitFaded(
    Canvas canvas,
    Image image,
    int x,
    int y,
    double pixel,
    double alpha,
  ) {
    if (alpha <= 0) return;
    _faded.color = Color.fromRGBO(0, 0, 0, alpha.clamp(0.0, 1.0));
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(
        x * pixel,
        y * pixel,
        image.width * pixel,
        image.height * pixel,
      ),
      _faded,
    );
  }

  /// A block of whole art pixels.
  void block(
    Canvas canvas,
    int x,
    int y,
    int width,
    int height,
    Color color,
    double alpha,
    double pixel,
  ) {
    if (width <= 0 || height <= 0 || alpha <= 0) return;
    _dot.color = color.withValues(alpha: alpha.clamp(0.0, 1.0));
    canvas.drawRect(
      Rect.fromLTWH(x * pixel, y * pixel, width * pixel, height * pixel),
      _dot,
    );
  }

  void _release() {
    for (final image in _images) {
      image.dispose();
    }
    _images.clear();
  }

  void dispose() {
    _release();
    _width = 0;
    _height = 0;
  }
}

/// Ice Peak at night: a deep blue sky with stars and curtains of northern
/// lights, three alpine ranges fading into the haze and a snowy pine forest
/// that sink away as the ball climbs, falling snow, and now and then Santa's
/// sleigh crossing the sky.
class IceSky extends WorldSky {
  static const _stops = [
    0xFF050C22,
    0xFF081331,
    0xFF0C1B42,
    0xFF112553,
    0xFF173166,
    0xFF1E3F79,
    0xFF284F8C,
  ];

  /// Santa crosses the sky every [santaEvery] seconds, taking [santaTime].
  static const santaEvery = 26.0;
  static const santaTime = 9.0;

  late Image _sky;
  late List<(Image, int, double)> _layers;
  late List<Image> _sleigh;
  late List<Image> _sleighBack;
  late Image _curtain;
  var _curtainRows = 0;
  static const _curtainColumns = 128;
  static const _curtainGlow = 5;
  final _strips = <RSTransform>[];
  final _cuts = <Rect>[];
  final _shades = <Color>[];
  final _atlas = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  @override
  void build(int width, int height) {
    final sky = bandedSky(width, height, _stops, seam: height ~/ 10);
    scatterStars(
      sky,
      count: width ~/ 2,
      seed: 11,
      reach: 0.75,
      colors: const [0xFF4A5F96, 0xFF8EA6DC, 0xFFE9F2FF],
    );
    starCrosses(
      sky,
      count: width ~/ 22,
      seed: 17,
      reach: 0.7,
      core: 0xFFF2F8FF,
      ray: 0xFF7F9CD8,
    );
    _sky = keep(sky);
    final far = math.max(30, (height * 0.34).round());
    final mid = math.max(24, (height * 0.25).round());
    final near = math.max(18, (height * 0.17).round());
    final trees = math.max(14, (height * 0.1).round());
    _layers = [
      (
        keep(
          alpineRange(
            width: width,
            height: far,
            seed: 23,
            low: 0.45,
            high: 0.98,
            snowDepth: 0.3,
            haze: 0.4,
            colors: const AlpineColors(
              snow: 0xFFAFC6E6,
              snowShade: 0xFF7F9AC6,
              rock: 0xFF5A73A2,
              rockShade: 0xFF4A6192,
              rockDark: 0xFF3F5586,
              haze: 0xFF33558E,
            ),
          ),
        ),
        far,
        0.05,
      ),
      (
        keep(
          alpineRange(
            width: width,
            height: mid,
            seed: 41,
            low: 0.4,
            high: 0.96,
            snowDepth: 0.3,
            haze: 0.3,
            colors: const AlpineColors(
              snow: 0xFFE3EEFB,
              snowShade: 0xFF9DB4DA,
              rock: 0xFF56688F,
              rockShade: 0xFF3F4E74,
              rockDark: 0xFF323F60,
              haze: 0xFF4A6A9E,
            ),
          ),
        ),
        mid,
        0.09,
      ),
      (
        keep(
          alpineRange(
            width: width,
            height: near,
            seed: 57,
            low: 0.35,
            high: 0.95,
            snowDepth: 0.28,
            haze: 0.22,
            roughness: 0.6,
            colors: const AlpineColors(
              snow: 0xFFF6FAFF,
              snowShade: 0xFFB4C8E6,
              rock: 0xFF4E5E84,
              rockShade: 0xFF36436A,
              rockDark: 0xFF283352,
              haze: 0xFF56739F,
            ),
          ),
        ),
        near,
        0.13,
      ),
      (keep(pineForest(width: width, height: trees, seed: 7)), trees, 0.18),
    ];
    _sleigh = [keep(sleigh(0)), keep(sleigh(1))];
    _sleighBack = [keep(mirrored(sleigh(0))), keep(mirrored(sleigh(1)))];
    _curtainRows = math.max(16, (height * 0.17).round());
    _curtain = keep(
      auroraCurtain(
        columns: _curtainColumns,
        rows: _curtainRows,
        glow: _curtainGlow,
        seed: 5,
      ),
    );
  }

  @override
  void draw(Canvas canvas, SkyFrame frame) {
    final pixel = frame.pixel;
    final height = frame.height;
    blit(canvas, _sky, 0, 0, pixel);
    _aurora(canvas, frame);
    _santa(canvas, frame);
    for (final (image, rows, parallax) in _layers) {
      final y = height - rows + (frame.climb * parallax).floor();
      if (y < height) blit(canvas, image, 0, y, pixel);
    }
    _snow(canvas, frame);
  }

  /// Where Santa is at [time]: null while he is away, else how far across
  /// (0 to 1) and which way, left to right on even trips.
  static ({double across, bool right})? santaAt(double time) {
    final trip = (time / santaEvery).floor();
    final into = time - trip * santaEvery - (santaEvery - santaTime) / 2;
    if (into < 0 || into > santaTime) return null;
    return (across: into / santaTime, right: trip.isEven);
  }

  /// Santa's sleigh and reindeer fly across the sky, rising and dipping a
  /// little, with a trail of sparkles behind.
  void _santa(Canvas canvas, SkyFrame frame) {
    final at = santaAt(frame.time);
    if (at == null) return;
    final pixel = frame.pixel;
    final width = frame.width;
    final image = (at.right
        ? _sleigh
        : _sleighBack)[(frame.time * 6).floor() % 2];
    final span = width + image.width * 2;
    final x = at.right
        ? (-image.width + at.across * span).round()
        : (width + image.width - at.across * span).round() - image.width;
    final y =
        (frame.height * 0.11 +
                math.sin(at.across * math.pi * 3) * 6 -
                math.sin(at.across * math.pi) * 10)
            .round();
    // Sparkles left behind the sleigh.
    for (var i = 1; i <= 14; i++) {
      final back = i * 3;
      final sx = at.right ? x - back : x + image.width + back;
      final sy =
          y +
          16 +
          (math.sin((at.across * span - back) * 0.12) * 3).round() +
          (hash01(i, (frame.time * 8).floor()) * 3).floor();
      final alpha = (1 - i / 15) * 0.9;
      block(
        canvas,
        sx,
        sy,
        1,
        1,
        i.isEven ? const Color(0xFFFFE9A0) : const Color(0xFFFFFFFF),
        alpha,
        pixel,
      );
    }
    blit(canvas, image, x, y, pixel);
  }

  /// Curtains of light hanging in the sky. Each is cut from a soft curtain
  /// of rays, one strip a column: the hem folds and sways, the strips reach
  /// higher where it folds and ripples run along it, brightening the rays,
  /// and the rays drift slowly along the curtain.
  void _aurora(Canvas canvas, SkyFrame frame) {
    final width = frame.width;
    final height = frame.height;
    final pixel = frame.pixel;
    final t = frame.time;
    final climb = (frame.climb * 0.03).floor();
    _strips.clear();
    _cuts.clear();
    _shades.clear();
    for (var curtain = 0; curtain < 3; curtain++) {
      final phase = curtain * 2.1;
      final strength = const [1.0, 0.72, 0.48][curtain];
      final base = height * (0.24 + curtain * 0.07) + climb;
      final reach = _curtainRows * (1 - curtain * 0.18);
      final drift = (t * (1.6 + curtain * 0.5)).floor() + curtain * 41;
      for (var x = 0; x < width; x++) {
        final u = x / width;
        final hem =
            base +
            math.sin(u * 4.1 + t * 0.18 + phase) * height * 0.05 +
            math.sin(u * 11.3 - t * 0.31 + phase * 1.3) * height * 0.018;
        // Folds: where the hem turns, the curtain is seen edge on.
        final slope =
            math.cos(u * 4.1 + t * 0.18 + phase) * 4.1 * 0.05 +
            math.cos(u * 11.3 - t * 0.31 + phase * 1.3) * 11.3 * 0.018;
        final fold = (slope.abs() * 2.2).clamp(0.0, 1.0);
        final ripple =
            0.5 +
            0.5 *
                math.sin(u * 9 - t * 1.1 + phase) *
                math.sin(u * 3.1 + t * 0.4);
        final glow = strength * (0.4 + 0.6 * ripple) * (1 + fold * 0.5);
        if (glow < 0.05) continue;
        final tall = (reach * (0.6 + 0.4 * ripple) * (1 + fold * 0.25))
            .round()
            .clamp(4, _curtainRows);
        final column = (x + drift) % _curtainColumns;
        _cuts.add(
          Rect.fromLTWH(
            column.toDouble(),
            (_curtainRows - tall).toDouble(),
            1,
            (tall + _curtainGlow).toDouble(),
          ),
        );
        _strips.add(
          RSTransform(pixel, 0, x * pixel, (hem.round() - tall + 1) * pixel),
        );
        _shades.add(Color.fromRGBO(255, 255, 255, glow.clamp(0.0, 1.0)));
      }
    }
    if (_strips.isEmpty) return;
    canvas.drawAtlas(
      _curtain,
      _strips,
      _cuts,
      _shades,
      BlendMode.modulate,
      null,
      _atlas,
    );
  }

  /// Flakes drift down and sway; near ones are bigger and faster, and all
  /// of them rush down a little as the camera climbs.
  void _snow(Canvas canvas, SkyFrame frame) {
    final width = frame.width;
    final height = frame.height;
    final count = (width * height / 2200).round();
    final span = height + 6;
    for (var i = 0; i < count; i++) {
      final near = i % 4 == 0;
      final fall = near ? 22 + hash01(i, 31) * 10 : 9 + hash01(i, 31) * 8;
      final parallax = near ? 0.45 : 0.2;
      final y =
          (hash01(i, 32) * span + frame.time * fall + frame.climb * parallax) %
              span -
          3;
      final sway =
          math.sin(frame.time * (0.5 + hash01(i, 33)) + i) *
          (2 + hash01(i, 34) * 5);
      final x = (hash01(i, 35) * width + sway) % width;
      final size = near ? 2 : 1;
      block(
        canvas,
        x.floor(),
        y.floor(),
        size,
        size,
        near ? const Color(0xFFFFFFFF) : const Color(0xFFD5E8FF),
        near ? 0.9 : 0.7,
        frame.pixel,
      );
    }
  }
}

/// Space over the Moon: a black and indigo sky with the Milky Way, stars
/// that twinkle, the Earth turning slowly in the upper right and the grey
/// curve of the Moon below, which sinks away as the ball climbs.
class MoonSky extends WorldSky {
  /// The turning Earth: [earthFrames] cells of [earthCell] pixels in
  /// [earthColumns] columns (tool/pixel_earth.py).
  Image? earth;

  static const earthCell = 88;
  static const earthColumns = 12;
  static const earthFrames = 120;

  /// One full turn of the Earth.
  static const earthTurn = 48.0;

  static const _stops = [
    0xFF03040A,
    0xFF060714,
    0xFF0A0B1F,
    0xFF0E0F2A,
    0xFF131336,
  ];

  late Image _sky;
  late Image _surface;
  late int _surfaceHeight;
  late Image _flag;
  var _flagX = 0;
  var _flagGround = 0;

  /// The Earth frame shown at [time].
  static int earthFrame(double time) =>
      (time / earthTurn * earthFrames).floor() % earthFrames;

  @override
  void build(int width, int height) {
    final sky = bandedSky(width, height, _stops, seam: height ~/ 12);
    _milkyWay(sky);
    scatterStars(
      sky,
      count: width ~/ 2,
      seed: 7,
      colors: const [0xFF363C66, 0xFF555C8E, 0xFF8890C2],
    );
    _sky = keep(sky);
    _surfaceHeight = math.max(16, (height * 0.16).round());
    final surface = lunarHorizon(width: width, height: _surfaceHeight, seed: 5);
    // The flag stands on the near slope, left of the middle.
    _flagX = (width * 0.2).round();
    var ground = 0;
    while (ground < surface.height - 1 && surface.at(_flagX + 1, ground) == 0) {
      ground++;
    }
    _flagGround = ground + 3;
    bootprints(surface, _flagX + 6, _flagGround + 2);
    bootprints(surface, _flagX - 26, _flagGround + 5, count: 5);
    // The pole's shadow across the dust.
    for (var i = 0; i < 12; i++) {
      surface.put(_flagX + 2 + i, _flagGround + 1, 0xFF50525D);
    }
    _surface = keep(surface);
    _flag = keep(kazakhFlag(poleHeight: math.max(26, (height * 0.07).round())));
  }

  /// A faint, clumpy band of dust and crowded stars from the upper left to
  /// the lower right.
  void _milkyWay(PixelImage sky) {
    final width = sky.width;
    final height = sky.height;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final line = height * 0.08 + x / width * height * 0.62;
        final d = (y - line).abs() / (height * 0.09);
        if (d >= 1) continue;
        final k = (1 - d) * (0.5 + 0.5 * hash01(x ~/ 6, y ~/ 6, 3));
        final b = bayer(x, y);
        if (b < k * 0.5) {
          sky.put(x, y, k > 0.65 && b < k * 0.2 ? 0xFF2B2763 : 0xFF1A1945);
        }
        if (hash01(x, y, 4) < k * 0.03) sky.put(x, y, 0xFFB9B4EE);
      }
    }
  }

  @override
  void draw(Canvas canvas, SkyFrame frame) {
    final pixel = frame.pixel;
    blit(canvas, _sky, 0, 0, pixel);
    _stars(canvas, frame);
    _earth(canvas, frame);
    final y = frame.height - _surfaceHeight + (frame.climb * 0.12).floor();
    if (y < frame.height) {
      blit(canvas, _flag, _flagX, y + _flagGround - _flag.height + 1, pixel);
      blit(canvas, _surface, 0, y, pixel);
    }
  }

  void _stars(Canvas canvas, SkyFrame frame) {
    final width = frame.width;
    final height = frame.height;
    final pixel = frame.pixel;
    final count = (width * height / 3600).round();
    const colors = [Color(0xFFFFFFFF), Color(0xFFFFF1C2), Color(0xFFBFD8FF)];
    for (var i = 0; i < count; i++) {
      final x = (hash01(i, 51) * width).floor();
      final y = ((hash01(i, 52) * height + frame.climb * 0.04) % height)
          .floor();
      final twinkle =
          0.5 +
          0.5 * math.sin(frame.time * (1 + hash01(i, 53) * 2.5) + i * 1.7);
      final color = colors[i % colors.length];
      block(canvas, x, y, 1, 1, color, 0.45 + 0.55 * twinkle, pixel);
      if (hash01(i, 54) > 0.72 && twinkle > 0.6) {
        final alpha = (twinkle - 0.6) / 0.4 * 0.7;
        block(canvas, x - 1, y, 1, 1, color, alpha, pixel);
        block(canvas, x + 1, y, 1, 1, color, alpha, pixel);
        block(canvas, x, y - 1, 1, 1, color, alpha, pixel);
        block(canvas, x, y + 1, 1, 1, color, alpha, pixel);
      }
    }
  }

  /// Far away, so it stays put on the screen while the ball climbs.
  void _earth(Canvas canvas, SkyFrame frame) {
    final image = earth;
    if (image == null) return;
    final index = earthFrame(frame.time);
    final left = (frame.width * 0.74).round() - earthCell ~/ 2;
    final top = (frame.height * 0.3).round() - earthCell ~/ 2;
    const cell = earthCell * 1.0;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(
        (index % earthColumns) * cell,
        (index ~/ earthColumns) * cell,
        cell,
        cell,
      ),
      Rect.fromLTWH(
        left * frame.pixel,
        top * frame.pixel,
        cell * frame.pixel,
        cell * frame.pixel,
      ),
      _image,
    );
  }
}

/// The Ember Lands: a sky of smoke glowing red over a great volcano whose
/// crater pulses and smokes, ash drifting down and embers rising.
class FireSky extends WorldSky {
  static const _stops = [
    0xFF0E0406,
    0xFF1C070A,
    0xFF2E0B0D,
    0xFF461210,
    0xFF621A10,
    0xFF7E2611,
    0xFF983614,
  ];

  late Image _sky;
  late Image _volcano;
  late int _volcanoHeight;
  var _craterX = 0;
  var _craterY = 0;

  /// The loop of the smoke column over the crater, and of the thicker one
  /// while it erupts.
  late List<Image> _plumeFrames;
  late List<Image> _eruptionFrames;

  /// Frames of the smoke loop shown a second.
  static const plumeRate = 6.0;

  @override
  void build(int width, int height) {
    final sky = bandedSky(width, height, _stops, seam: height ~/ 14);
    emberClouds(sky, count: 6, seed: 13, from: 0.06, to: 0.4);
    emberClouds(sky, count: 6, seed: 29, from: 0.35, to: 0.72);
    _sky = keep(sky);
    _volcanoHeight = math.max(24, (height * 0.3).round());
    _volcano = keep(
      volcanoRange(
        width: width,
        height: _volcanoHeight,
        seed: 17,
        crater: (x, y) {
          _craterX = x;
          _craterY = y;
        },
      ),
    );
    // The smoke rises from the crater most of the way up the sky.
    final rise = math.max(60, height - _volcanoHeight + _craterY - height ~/ 9);
    final plume = (width * 0.62).round();
    _plumeFrames = [
      for (final image in smokeColumn(width: plume, height: rise, seed: 7))
        keep(image),
    ];
    _eruptionFrames = [
      for (final image in smokeColumn(
        width: (plume * 1.2).round(),
        height: rise,
        seed: 11,
        strength: 1,
      ))
        keep(image),
    ];
  }

  @override
  void draw(Canvas canvas, SkyFrame frame) {
    final pixel = frame.pixel;
    final height = frame.height;
    blit(canvas, _sky, 0, 0, pixel);
    final top = height - _volcanoHeight + (frame.climb * 0.08).floor();
    final eruption = frame.eruption;
    if (top < height) {
      _smoke(canvas, frame, _craterX, top + _craterY, eruption);
      blit(canvas, _volcano, 0, top, pixel);
      _craterGlow(canvas, frame, _craterX, top + _craterY);
      if (eruption != null) {
        _erupt(canvas, frame, _craterX, top + _craterY, eruption);
      }
    }
    _embers(canvas, frame);
    if (eruption != null && eruption < 0.15) {
      // The blast lights the whole sky for a moment.
      block(
        canvas,
        0,
        0,
        frame.width,
        height,
        const Color(0xFFFF7A2A),
        0.22 * (1 - eruption / 0.15),
        pixel,
      );
    }
  }

  /// How strong an eruption is at [t]: it bursts, holds and dies down.
  static double eruptionStrength(double t) =>
      t < 0.1 ? t / 0.1 : (t > 0.7 ? (1 - t) / 0.3 : 1.0);

  /// Lava fountains out of the crater: glowing blobs fly up and fall back
  /// on the slopes, bombs trail smoke, and bright rivers run down the
  /// flanks.
  void _erupt(Canvas canvas, SkyFrame frame, int x, int y, double t) {
    final strength = eruptionStrength(t);
    final pixel = frame.pixel;
    const blobs = 64;
    const fall = 70.0;
    for (var i = 0; i < blobs; i++) {
      // Each blob is thrown once per cycle of its own length.
      final cycle = 0.9 + hash01(i, 61) * 0.8;
      final life = (t * 4 / cycle + hash01(i, 62)) % 1;
      final speed = (60 + hash01(i, 63) * 90) * strength;
      final angle = (hash01(i, 64) - 0.5) * 1.4;
      final time = life * cycle * 1.6;
      double ax(double s) => x + math.sin(angle) * speed * s;
      double ay(double s) => y - 3 - math.cos(angle) * speed * s + fall * s * s;
      final px = ax(time);
      final py = ay(time);
      if (py > y + 40) continue;
      final hot = life < 0.45;
      final size = i % 5 == 0 ? 3 : 2;
      // Every blob leaves a short trail: smoke behind bombs, sparks
      // behind the rest.
      for (var k = 1; k <= (size == 3 ? 5 : 2); k++) {
        final back = time - k * 0.035;
        if (back < 0) break;
        block(
          canvas,
          ax(back).floor(),
          ay(back).floor(),
          size == 3 ? 2 : 1,
          size == 3 ? 2 : 1,
          size == 3 ? const Color(0xFF3A2224) : const Color(0xFFFF8A24),
          0.6 * strength * (1 - k / 6),
          pixel,
        );
      }
      // A soft glow, then the blob with a bright core.
      block(
        canvas,
        px.floor() - 1,
        py.floor() - 1,
        size + 2,
        size + 2,
        const Color(0xFFFF5A1A),
        0.35 * strength,
        pixel,
      );
      block(
        canvas,
        px.floor(),
        py.floor(),
        size,
        size,
        hot ? const Color(0xFFFFB43A) : const Color(0xFFE0501A),
        (0.95 * strength).clamp(0.0, 1.0),
        pixel,
      );
      if (hot) {
        block(
          canvas,
          px.floor(),
          py.floor(),
          1,
          1,
          const Color(0xFFFFF4B0),
          strength,
          pixel,
        );
      }
    }
    // A fountain of lava over the vent, widest at its root.
    final jet = (34 * strength).round();
    for (var k = 0; k < jet; k++) {
      final share = k / math.max(1, jet);
      final wobble = (math.sin(frame.time * 18 + k * 0.4) * (1 + share * 2))
          .round();
      final w = (7 - share * 4).round();
      block(
        canvas,
        x - w ~/ 2 - 1 + wobble,
        y - 2 - k,
        w + 2,
        1,
        const Color(0xFFFF5A1A),
        0.4 * strength,
        pixel,
      );
      block(
        canvas,
        x - w ~/ 2 + wobble,
        y - 2 - k,
        w,
        1,
        share < 0.5 ? const Color(0xFFFFF0A0) : const Color(0xFFFFA02E),
        0.95 * strength,
        pixel,
      );
    }
    // Rivers of lava run down both flanks as the eruption goes on.
    for (final side in [-1, 1]) {
      final length = (t * 90).round();
      for (var k = 0; k < length; k++) {
        final rx = x + side * (2 + k * 0.9 + math.sin(k * 0.3 + side) * 2);
        final ry = y + 1 + k * 0.55;
        block(
          canvas,
          rx.floor() - 1,
          ry.floor(),
          5,
          2,
          const Color(0xFFFF5A1A),
          0.3 * strength,
          pixel,
        );
        block(
          canvas,
          rx.floor(),
          ry.floor(),
          3,
          1,
          k > length - 5 ? const Color(0xFFFFF0A0) : const Color(0xFFFF9A2A),
          0.9 * strength,
          pixel,
        );
      }
    }
  }

  /// A column of smoke boils up out of the crater, its lumps lit orange
  /// from below; while the volcano erupts a thicker, darker one rolls up
  /// faster over it.
  void _smoke(Canvas canvas, SkyFrame frame, int x, int y, double? eruption) {
    final pixel = frame.pixel;
    final calm =
        _plumeFrames[(frame.time * plumeRate).floor() % _plumeFrames.length];
    blit(canvas, calm, x - calm.width ~/ 2, y + 2 - calm.height, pixel);
    if (eruption == null) return;
    final boil =
        _eruptionFrames[(frame.time * plumeRate * 2).floor() %
            _eruptionFrames.length];
    blitFaded(
      canvas,
      boil,
      x - boil.width ~/ 2,
      y + 2 - boil.height,
      pixel,
      eruptionStrength(eruption),
    );
  }

  /// The crater breathes: its glow swells and fades.
  void _craterGlow(Canvas canvas, SkyFrame frame, int x, int y) {
    final pulse = 0.5 + 0.5 * math.sin(frame.time * 1.7);
    final pixel = frame.pixel;
    for (var ring = 0; ring < 4; ring++) {
      final half = 5 + ring * 4;
      block(
        canvas,
        x - half,
        y - 1 - ring * 2,
        half * 2 + 1,
        2 + ring * 2,
        const Color(0xFFFF8A2A),
        (0.22 - ring * 0.045) * (0.6 + 0.4 * pulse),
        pixel,
      );
    }
  }

  /// Embers rise from the lava far below and fade; ash drifts down.
  void _embers(Canvas canvas, SkyFrame frame) {
    final width = frame.width;
    final height = frame.height;
    final pixel = frame.pixel;
    final count = (width * height / 3000).round();
    final span = height + 8;
    for (var i = 0; i < count; i++) {
      final ash = i % 3 == 0;
      final speed = ash ? 6 + hash01(i, 41) * 6 : 14 + hash01(i, 41) * 16;
      final drift = frame.time * speed + frame.climb * (ash ? 0.3 : 0.15);
      final y = ash
          ? (hash01(i, 42) * span + drift) % span - 4
          : span - (hash01(i, 42) * span + drift) % span - 4;
      final sway =
          math.sin(frame.time * (0.7 + hash01(i, 43)) + i) *
          (2 + hash01(i, 44) * 4);
      final x = (hash01(i, 45) * width + sway) % width;
      final life = (y / height).clamp(0.0, 1.0);
      if (ash) {
        block(
          canvas,
          x.floor(),
          y.floor(),
          1,
          1,
          const Color(0xFF8A7A78),
          0.6,
          pixel,
        );
      } else {
        block(
          canvas,
          x.floor(),
          y.floor(),
          1,
          1,
          i % 2 == 0 ? const Color(0xFFFFC24A) : const Color(0xFFFF7A24),
          0.25 + 0.75 * life,
          pixel,
        );
      }
    }
  }
}

/// The lava of the Ember Lands, drawn in front of everything at the level
/// the game reports: a glow above it, a wavy bright surface, bubbles that
/// pop, and a molten body with darker crust that slowly flows sideways.
class LavaLayer {
  Image? _body;
  int _width = 0;
  static const bodyRows = 96;
  final _image = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  final _dot = Paint()..isAntiAlias = false;

  static const deep = Color(0xFF7A1E12);

  void _build(int width) {
    _body?.dispose();
    _width = width;
    final body = PixelImage(width, bodyRows);
    const tones = [
      0xFFFF9A2C,
      0xFFFF8A24,
      0xFFF06A1C,
      0xFFD8501A,
      0xFFB43C18,
      0xFF962E14,
      0xFF7A1E12,
    ];
    final last = tones.length - 1;
    // Rafts of cooling crust float in the melt, wider than they are tall
    // and ringed by brighter cracks. The pattern wraps across so the body
    // can scroll sideways without a seam.
    final cells = math.max(1, (width / 14).round());
    final cell = width / cells;
    for (var y = 0; y < bodyRows; y++) {
      final depth = y / (bodyRows - 1);
      final t = math.pow(depth, 0.8) * last;
      for (var x = 0; x < width; x++) {
        var tone = (t + bayer(x, y) - 0.5).round().clamp(0, last);
        final n = smoothNoise(
          x / cell,
          y / (cell * 0.45),
          period: cells,
          seed: 77,
        );
        if (n > 0.64) {
          tone = math.min(last, tone + 2);
        } else if (n > 0.58 && depth < 0.7) {
          tone = math.max(0, tone - 2);
        }
        var color = tones[tone];
        if (hash01(x, y, 78) < 0.012 * (1 - depth)) color = 0xFFFFE27A;
        body.put(x, y, color);
      }
    }
    _body = rasterizePixels(body);
  }

  /// Draws lava whose surface is at screen [surface] pixels from the top.
  void paint(
    Canvas canvas,
    Size size, {
    required double pixel,
    required double surface,
    required double time,
  }) {
    final width = (size.width / pixel).ceil();
    if (width != _width || _body == null) _build(width);
    final top = (surface / pixel).round();
    final height = (size.height / pixel).ceil();
    if (top - 14 > height) return;
    // Heat glow above the surface.
    for (var g = 1; g <= 14; g++) {
      final k = 1 - g / 15;
      _dot.color = const Color(0xFFFF6A1E).withValues(alpha: 0.3 * k * k);
      canvas.drawRect(
        Rect.fromLTWH(0, (top - g) * pixel, size.width, pixel),
        _dot,
      );
    }
    // The molten body flows slowly sideways.
    final body = _body!;
    final shift = (time * 3).floor() % _width;
    for (final offset in [-shift, _width - shift]) {
      canvas.drawImageRect(
        body,
        Rect.fromLTWH(0, 0, body.width.toDouble(), body.height.toDouble()),
        Rect.fromLTWH(
          offset * pixel,
          (top + 3) * pixel,
          body.width * pixel,
          body.height * pixel,
        ),
        _image,
      );
    }
    final below = top + 3 + bodyRows;
    if (below < height) {
      _dot.color = deep;
      canvas.drawRect(
        Rect.fromLTRB(0, below * pixel, size.width, size.height),
        _dot,
      );
    }
    // The surface rolls in waves.
    for (var x = 0; x < width; x += 2) {
      final wave =
          (1.6 * math.sin(x * 0.21 + time * 2.2) +
                  1.1 * math.sin(x * 0.07 - time * 1.3))
              .round();
      final y = top + wave;
      _column(canvas, x, y, 1, const Color(0xFFFFF0A0), pixel);
      _column(canvas, x, y + 1, 2, const Color(0xFFFFC24A), pixel);
      _column(canvas, x, y + 3, top + 4 - y, const Color(0xFFFF8A24), pixel);
    }
    // Bubbles swell and pop.
    for (var i = 0; i < 7; i++) {
      final phase = (time * (0.35 + hash01(i, 81) * 0.3) + hash01(i, 82)) % 1;
      final x = (hash01(i, 83) * width).floor();
      final y = top + 4 + (hash01(i, 84) * 6).floor();
      if (phase < 0.75) {
        final r = (phase / 0.75 * 2.5).ceil();
        _dot.color = const Color(0xFFFFE27A);
        canvas.drawRect(
          Rect.fromLTWH(
            (x - r) * pixel,
            (y - r) * pixel,
            (2 * r) * pixel,
            pixel,
          ),
          _dot,
        );
        _dot.color = const Color(0xFFB43C18);
        canvas.drawRect(
          Rect.fromLTWH(
            (x - r + 1) * pixel,
            (y - r + 1) * pixel,
            (2 * r - 2) * pixel,
            (r) * pixel,
          ),
          _dot,
        );
      } else {
        // The pop throws a few drops up.
        final k = (phase - 0.75) / 0.25;
        _dot.color = const Color(0xFFFFC24A).withValues(alpha: 1 - k);
        for (final dx in [-2, 0, 2]) {
          canvas.drawRect(
            Rect.fromLTWH(
              (x + dx * (1 + k * 2)) * pixel,
              (top - 1 - k * 6 + dx.abs() * k * 2) * pixel,
              pixel,
              pixel,
            ),
            _dot,
          );
        }
      }
    }
  }

  void _column(
    Canvas canvas,
    int x,
    int y,
    int rows,
    Color color,
    double pixel,
  ) {
    if (rows <= 0) return;
    _dot.color = color;
    canvas.drawRect(
      Rect.fromLTWH(x * pixel, y * pixel, 2 * pixel, rows * pixel),
      _dot,
    );
  }

  void dispose() {
    _body?.dispose();
    _body = null;
    _width = 0;
  }
}

/// The Wizard Stadium on a summer day, drawn twice as fine as the islands:
/// a deep blue sky with heaped white clouds drifting across it, far blue
/// mountains, the wizards' castle on its grey cliff, green mountains with
/// cliffs and pine woods, round trees, and the stadium along the bottom of
/// the screen (`stadium_scene.dart`). The far country sinks away more
/// slowly than the stands as the ball climbs. Flags flap on the towers,
/// the crowd jumps up and sends a wave along the stands, torches and
/// lanterns flicker, light runs down the waterfall, the scoreboard counts
/// down the chase, and now and then three riders sweep across the sky far
/// off.
class StadiumSky extends WorldSky {
  /// Pixels of the stadium to each art pixel of the islands, each way.
  static const fine = 2;

  /// The riders cross every [ridersEvery] seconds, taking [ridersTime].
  static const ridersEvery = 15.0;
  static const ridersTime = 5.5;

  /// A wave runs along the stands every [waveEvery] seconds, taking
  /// [waveTime] from one end to the other.
  static const waveEvery = 11.0;
  static const waveTime = 3.2;

  /// How far the stands sink for each pixel the ball climbs.
  static const sink = 0.06;

  static const _robes = [
    (robe: 0xFF6A3EA8, hat: 0xFF4A2A86, scarf: 0xFFEA8030, hair: 0xFFE0903A),
    (robe: 0xFF2A3A6A, hat: 0xFF1E2A50, scarf: 0xFF2A9A8A, hair: 0xFF3A2418),
    (robe: 0xFF3A3446, hat: 0xFF26222E, scarf: 0xFFD24C7E, hair: 0xFFF0D890),
  ];

  /// The clouds: size, seed, where each starts across, as a share of the
  /// screen, and how high it floats, as a share of the sky over the
  /// stands; its drift in pixels a second and how much it fades.
  static const _cloudKinds = [
    (w: 150, h: 44, seed: 1, x: 0.04, y: 0.06, drift: 1.4, fade: 0.0),
    (w: 116, h: 36, seed: 2, x: 0.58, y: 0.15, drift: 2.0, fade: 0.0),
    (w: 84, h: 28, seed: 3, x: 0.3, y: 0.29, drift: 2.6, fade: 0.0),
    (w: 164, h: 48, seed: 4, x: 0.74, y: 0.42, drift: 1.2, fade: 0.04),
    (w: 72, h: 24, seed: 5, x: 0.1, y: 0.53, drift: 2.2, fade: 0.04),
    (w: 132, h: 40, seed: 6, x: 0.44, y: 0.66, drift: 1.6, fade: 0.06),
    (w: 188, h: 56, seed: 7, x: 0.0, y: 0.8, drift: 1.0, fade: 0.08),
    (w: 150, h: 46, seed: 8, x: 0.64, y: 0.9, drift: 1.3, fade: 0.1),
  ];

  late Image _sky;
  late List<Image> _clouds;
  late int _sceneHeight;
  late List<({Image image, double top, double sink, Color fill})> _layers;
  late Image _castle;
  late double _castleTop;
  late int _castleX;
  late ({int x, int width, int top, int bottom}) _fall;
  late StadiumScene _scene;
  late Image _stands;
  late Map<int, List<Image>> _flags;
  late List<List<Image>> _riders;
  late List<List<Image>> _ridersBack;

  /// Where the riders are at [time]: null while they are away, else how far
  /// across (0 to 1) and which way, left to right on even passes.
  static ({double across, bool right})? ridersAt(double time) {
    final pass = (time / ridersEvery).floor();
    final into = time - pass * ridersEvery - (ridersEvery - ridersTime) / 2;
    if (into < 0 || into > ridersTime) return null;
    return (across: into / ridersTime, right: pass.isEven);
  }

  /// How far along the stands the wave has run at [time], 0 to 1, or null
  /// while the crowd is sitting.
  static double? waveAt(double time) {
    final into = time % waveEvery;
    if (into > waveTime) return null;
    return into / waveTime;
  }

  @override
  void prepare(int width, int height) =>
      super.prepare(width * fine, height * fine);

  @override
  void paint(Canvas canvas, SkyFrame frame) {
    prepare(frame.width, frame.height);
    draw(
      canvas,
      SkyFrame(
        size: frame.size,
        pixel: frame.pixel / fine,
        climb: frame.climb * fine,
        time: frame.time,
        clock: frame.clock,
      ),
    );
  }

  @override
  void build(int width, int height) {
    final sky = bandedSky(width, height, stadiumDay, seam: height ~/ 12);
    _sky = keep(sky);
    _clouds = [
      for (final c in _cloudKinds)
        keep(
          cumulus(
            width: c.w,
            height: c.h,
            seed: c.seed,
            tint: stadiumHaze,
            fade: c.fade,
          ),
        ),
    ];
    _scene = stadiumScene(width: width);
    _stands = keep(_scene.image);
    _sceneHeight = _scene.image.height;
    final k = width / 1344;
    // The layers behind the stands, placed on the design of the scene:
    // from [top] down, [tall] design pixels, with summits across and how
    // high up they stand.
    ({Image image, double top, double sink, Color fill}) range(
      double top,
      double tall,
      int seed,
      HighlandColors colors,
      List<(double, double, double, double)> summits, {
      double rocky = 0.3,
      double forest = 0.5,
      double haze = 0.3,
      double streaks = 8,
      double detail = 1,
      required double sink,
    }) {
      final h = (tall * k).round();
      return (
        image: keep(
          highlandRange(
            width: width,
            height: h,
            seed: seed,
            colors: colors,
            rocky: rocky,
            forest: forest,
            haze: haze,
            streaks: streaks,
            detail: detail,
            peaks: [
              for (final (x, y, left, right) in summits)
                (x: x * k, top: h - (y - top) * k, left: left, right: right),
            ],
          ),
        ),
        top: top,
        sink: sink,
        fill: Color(colors.haze),
      );
    }

    _layers = [
      range(
        150,
        330,
        5,
        const HighlandColors(
          grass: [0xFF9CC2B0, 0xFF8CB4A6, 0xFF7EA69C, 0xFF729892],
          rock: [0xFFC2CED8, 0xFFB0BEC8, 0xFFA0AEBC, 0xFF92A2B2],
          forest: [0xFF6A9890, 0xFF5A8A84, 0xFF4C7C78],
          haze: 0xFF9CC4E4,
        ),
        const [
          (-60, 250, 0.6, 0.6),
          (150, 166, 0.62, 0.55),
          (360, 262, 0.6, 0.6),
          (522, 204, 0.55, 0.62),
          (760, 236, 0.58, 0.6),
          (1060, 212, 0.6, 0.55),
          (1252, 192, 0.55, 0.6),
          (1420, 240, 0.6, 0.6),
        ],
        rocky: 0.3,
        forest: 0.45,
        haze: 0.35,
        streaks: 4,
        detail: 0.5,
        sink: 0.45,
      ),
      range(
        262,
        250,
        9,
        const HighlandColors(
          grass: [0xFFA8CE66, 0xFF86B656, 0xFF66984A, 0xFF4C7E44],
          rock: [0xFFCACEC6, 0xFFAAB0AC, 0xFF8A9190, 0xFF6A7174],
          forest: [0xFF4C8A48, 0xFF33683C, 0xFF224C30],
          haze: 0xFF6E9E7C,
        ),
        const [
          (40, 300, 0.7, 0.62),
          (250, 318, 0.6, 0.6),
          (440, 272, 0.62, 0.75),
          (660, 336, 0.6, 0.6),
          (900, 318, 0.62, 0.6),
          (1130, 296, 0.6, 0.6),
          (1330, 288, 0.6, 0.7),
        ],
        rocky: 0.42,
        forest: 0.72,
        haze: 0.2,
        streaks: 6,
        sink: 0.7,
      ),
      (
        image: keep(
          woodland(
            width: width,
            height: (130 * k).round(),
            seed: 4,
            haze: stadiumHaze,
            scale: 1.9,
          ),
        ),
        top: 380.0,
        sink: 0.85,
        fill: const Color(0xFF428640),
      ),
    ];
    final castle = cliffCastle();
    hazed(castle.image, stadiumHaze, 0.1);
    _castle = keep(castle.image);
    _fall = castle.fall;
    _castleX = (965 * k).round() - castle.image.width ~/ 2;
    _castleTop = 92;
    _flags = {};
    for (final (_, _, team) in _scene.flags) {
      _flags.putIfAbsent(team, () {
        final t = stadiumTeams[team];
        return [
          for (var f = 0; f < 3; f++) keep(towerFlag(f, t.cloth, t.check)),
        ];
      });
    }
    PixelImage rider(int i, int frame) {
      final image = broomRider(
        frame,
        robe: _robes[i].robe,
        hat: _robes[i].hat,
        scarf: _robes[i].scarf,
        hair: _robes[i].hair,
      );
      hazed(image, stadiumHaze, 0.22);
      return image;
    }

    _riders = [
      for (var i = 0; i < _robes.length; i++)
        [keep(rider(i, 0)), keep(rider(i, 1))],
    ];
    _ridersBack = [
      for (var i = 0; i < _robes.length; i++)
        [keep(mirrored(rider(i, 0))), keep(mirrored(rider(i, 1)))],
    ];
  }

  /// How far a layer that sinks [share] as fast as the stands has sunk
  /// once the ball has climbed [climb] pixels.
  int _sunk(double climb, double share) => (climb * sink * share).floor();

  @override
  void draw(Canvas canvas, SkyFrame frame) {
    final pixel = frame.pixel;
    final width = frame.width;
    final height = frame.height;
    final k = _stands.width / 1344;
    final top = height - _sceneHeight + _sunk(frame.climb, 1);
    blit(canvas, _sky, 0, 0, pixel);
    _drift(canvas, frame, top);
    for (var i = 0; i < _layers.length; i++) {
      final layer = _layers[i];
      final y =
          height -
          _sceneHeight +
          ((layer.top - 50) * k).round() +
          _sunk(frame.climb, layer.sink);
      if (y >= height) continue;
      blit(canvas, layer.image, 0, y, pixel);
      block(
        canvas,
        0,
        y + layer.image.height,
        width,
        height - y - layer.image.height,
        layer.fill,
        1,
        pixel,
      );
      // The castle stands on its cliff between the far mountains and the
      // green ones.
      if (i == 0) _castleOnCliff(canvas, frame, k);
    }
    _ridersPass(canvas, frame);
    if (top < height) {
      blit(canvas, _stands, 0, top, pixel);
      _flagsFlap(canvas, frame, top);
      _crowdCheers(canvas, frame, top);
      _lanterns(canvas, frame, top);
      _torches(canvas, frame, top);
      _clock(canvas, frame, top);
    }
    _magic(canvas, frame);
  }

  /// The clouds drift slowly across the sky, the low ones slower, and come
  /// round again from the other side.
  void _drift(Canvas canvas, SkyFrame frame, int standsTop) {
    final width = frame.width;
    final sky = frame.height - _sceneHeight;
    for (var i = 0; i < _clouds.length; i++) {
      final kind = _cloudKinds[i];
      final image = _clouds[i];
      final span = width + image.width;
      final x = (kind.x * span + frame.time * kind.drift) % span - image.width;
      final y = sky * kind.y + _sunk(frame.climb, 0.25);
      blit(canvas, image, x.round(), y.round(), frame.pixel);
    }
  }

  /// The castle on its cliff, light running down its waterfall.
  void _castleOnCliff(Canvas canvas, SkyFrame frame, double k) {
    final pixel = frame.pixel;
    final x = _castleX;
    final y =
        frame.height -
        _sceneHeight +
        ((_castleTop - 50) * k).round() +
        _sunk(frame.climb, 0.55);
    blit(canvas, _castle, x, y, pixel);
    final run = _fall.bottom - _fall.top;
    for (var i = 0; i < 6; i++) {
      final down = (frame.time * 22 + i * run / 6) % run;
      block(
        canvas,
        x + _fall.x + 1 + i % (_fall.width - 1),
        y + _fall.top + down.round(),
        1,
        2,
        const Color(0xFFFFFFFF),
        0.85 * (1 - down / run),
        pixel,
      );
    }
  }

  /// Three riders on brooms sweep across the sky far off, one after
  /// another, rising and dipping, sparkles trailing from the straw. The one
  /// in front carries the ball.
  void _ridersPass(Canvas canvas, SkyFrame frame) {
    final at = ridersAt(frame.time);
    if (at == null) return;
    final pixel = frame.pixel;
    final width = frame.width;
    const gap = 40;
    const length = 28;
    final span = width + length + gap * 2 + length;
    final lead = at.across * span;
    for (var i = 0; i < 3; i++) {
      final flutter = ((frame.time * 8).floor() + i) % 2;
      final image = (at.right ? _riders : _ridersBack)[i][flutter];
      final travelled = lead - i * gap;
      final x = at.right
          ? (travelled - length).round()
          : (width - travelled).round();
      final y =
          (frame.height * (0.14 + i * 0.03) +
                  math.sin(at.across * math.pi * 2 + i * 1.3) * 8 -
                  math.sin(at.across * math.pi) * 12)
              .round();
      for (var k = 1; k <= 7; k++) {
        final back = k * 3;
        final sx = at.right ? x - back : x + image.width + back - 1;
        final sy =
            y + 13 + (hash01(i, k, (frame.time * 10).floor()) * 3).floor() - 1;
        block(
          canvas,
          sx,
          sy,
          1,
          1,
          k.isEven ? const Color(0xFFFFE066) : const Color(0xFFFFFFFF),
          (1 - k / 8) * 0.8,
          pixel,
        );
      }
      blit(canvas, image, x, y, pixel);
      if (i == 0) {
        final bx = at.right ? x + 22 : x + image.width - 27;
        block(canvas, bx, y + 8, 4, 4, const Color(0xFFC8503E), 1, pixel);
        block(canvas, bx, y + 8, 2, 1, const Color(0xFFF08A70), 1, pixel);
      }
    }
  }

  /// A flag flaps on every tower.
  void _flagsFlap(Canvas canvas, SkyFrame frame, int top) {
    final flags = _scene.flags;
    for (var i = 0; i < flags.length; i++) {
      final (x, y, team) = flags[i];
      final f = (frame.time * 6 + i * 0.7).floor() % 3;
      blit(canvas, _flags[team]![f], x, top + y - 2, frame.pixel);
    }
  }

  /// Spectators jump up with their arms in the air: now and then one
  /// here and there, and every few seconds a wave runs along the stands.
  void _crowdCheers(Canvas canvas, SkyFrame frame, int top) {
    final pixel = frame.pixel;
    final crowd = _scene.crowd;
    final wave = waveAt(frame.time);
    final front = wave == null ? null : -24 + wave * (frame.width + 48);
    final beat = (frame.time * 2.5).floor();
    for (var i = 0; i < crowd.length; i++) {
      final fan = crowd[i];
      final inWave = front != null && (fan.x - front).abs() < 14;
      if (!inWave && hash01(i, beat, 71) > 0.04) continue;
      final y = top + fan.y;
      final shirt = Color(fan.shirt);
      final skin = Color(fan.skin);
      block(canvas, fan.x - 2, y + 1, 1, 4, shirt, 1, pixel);
      block(canvas, fan.x + 6, y + 1, 1, 4, shirt, 1, pixel);
      block(canvas, fan.x - 2, y, 1, 1, skin, 1, pixel);
      block(canvas, fan.x + 6, y, 1, 1, skin, 1, pixel);
    }
  }

  /// The lanterns glow softly, flickering, even by day.
  void _lanterns(Canvas canvas, SkyFrame frame, int top) {
    final pixel = frame.pixel;
    final lamps = _scene.lamps;
    for (var i = 0; i < lamps.length; i++) {
      final (x, y) = lamps[i];
      final flicker =
          math.sin(frame.time * 11 + i * 2.3) * 0.5 +
          math.sin(frame.time * 17 + i) * 0.3;
      block(
        canvas,
        x - 3,
        top + y - 3,
        7,
        7,
        const Color(0xFFFFC04A),
        0.12 + 0.05 * flicker,
        pixel,
      );
      block(
        canvas,
        x,
        top + y,
        1,
        1,
        const Color(0xFFFFF6D0),
        0.6 + 0.3 * flicker,
        pixel,
      );
    }
  }

  /// The torches by the gates burn, their flames leaping.
  void _torches(Canvas canvas, SkyFrame frame, int top) {
    final pixel = frame.pixel;
    final torches = _scene.torches;
    for (var i = 0; i < torches.length; i++) {
      final (x, y) = torches[i];
      final t = frame.time * 9 + i * 1.7;
      final leap = (math.sin(t) * 0.6 + math.sin(t * 1.9) * 0.4 + 1).round();
      final sway = (math.sin(t * 0.7) * 0.8).round();
      final ty = top + y;
      block(canvas, x - 3, ty - 5, 7, 7, const Color(0xFFFFB040), 0.16, pixel);
      block(canvas, x - 1, ty - 1, 3, 2, const Color(0xFFE8602A), 1, pixel);
      block(
        canvas,
        x - 1,
        ty - 2 - leap,
        3,
        1 + leap,
        const Color(0xFFFF9A30),
        1,
        pixel,
      );
      block(
        canvas,
        x + sway,
        ty - 3 - leap,
        1,
        2,
        const Color(0xFFFFE070),
        1,
        pixel,
      );
      block(
        canvas,
        x + sway,
        ty - 4 - leap,
        1,
        1,
        const Color(0xFFFFF6D0),
        0.8,
        pixel,
      );
    }
  }

  static const _digits = {
    '0': ['###', '#.#', '#.#', '#.#', '###'],
    '1': ['.#.', '##.', '.#.', '.#.', '###'],
    '2': ['###', '..#', '###', '#..', '###'],
    '3': ['###', '..#', '.##', '..#', '###'],
    '4': ['#.#', '#.#', '###', '..#', '..#'],
    '5': ['###', '#..', '###', '..#', '###'],
    '6': ['###', '#..', '###', '#.#', '###'],
    '7': ['###', '..#', '.#.', '.#.', '.#.'],
    '8': ['###', '#.#', '###', '#.#', '###'],
    '9': ['###', '#.#', '###', '..#', '###'],
  };

  /// What the scoreboard shows: the time left in the chase, minutes and
  /// seconds; when there is no chase, the time of the match.
  static String clockText(double? clock, double time) {
    final seconds = clock == null ? (time + 90).floor() : clock.ceil();
    final m = (seconds ~/ 60) % 10;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  /// The scoreboard counts down the time left in the chase, the last ten
  /// seconds in orange, blinking once it is up.
  void _clock(Canvas canvas, SkyFrame frame, int top) {
    final pixel = frame.pixel;
    final clock = frame.clock;
    if (clock != null && clock <= 0 && (frame.time * 3).floor().isEven) return;
    final text = clockText(clock, frame.time);
    final color = clock != null && clock <= 10
        ? const Color(0xFFFFB870)
        : const Color(0xFF8AF0DC);
    final (bx, by) = _scene.board;
    var x = bx + (stadiumBoardWidth - (text.length * 4 - 3)) ~/ 2 + 1;
    for (final char in text.split('')) {
      if (char == ':') {
        block(canvas, x - 1, top + by + 2, 1, 1, color, 1, pixel);
        block(canvas, x - 1, top + by + 4, 1, 1, color, 1, pixel);
        x += 1;
        continue;
      }
      final glyph = _digits[char]!;
      for (var row = 0; row < 5; row++) {
        for (var col = 0; col < 3; col++) {
          if (glyph[row][col] == '#') {
            block(canvas, x + col, top + by + 1 + row, 1, 1, color, 1, pixel);
          }
        }
      }
      x += 4;
    }
  }

  /// Specks of magic drift up through the air, twinkling.
  void _magic(Canvas canvas, SkyFrame frame) {
    final width = frame.width;
    final height = frame.height;
    final count = (width * height / 9600).round();
    final span = height + 4;
    for (var i = 0; i < count; i++) {
      final speed = 6 + hash01(i, 41) * 14;
      final y =
          (hash01(i, 42) * span - frame.time * speed + frame.climb * 0.3) %
              span -
          2;
      final x = (hash01(i, 43) * width + math.sin(frame.time * 0.7 + i) * 8)
          .round();
      final glint = 0.5 + 0.5 * math.sin(frame.time * 3 + i * 1.7);
      final color = i.isEven
          ? const Color(0xFFFFE066)
          : const Color(0xFFFFFFFF);
      final alpha = 0.25 + 0.6 * glint;
      block(canvas, x, y.round(), 2, 2, color, alpha * 0.5, frame.pixel);
      block(canvas, x, y.round(), 1, 1, color, alpha, frame.pixel);
    }
  }
}
