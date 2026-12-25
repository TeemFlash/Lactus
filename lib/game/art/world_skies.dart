import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'island_pixels.dart' show PixelImage;
import 'ice_art.dart';
import 'castaway.dart';
import 'moon_art.dart';
import 'island_sprites.dart' show rasterizePixels;
import 'noise.dart';
import 'sky_pixels.dart';
import 'smoke_art.dart';

/// What a far backdrop needs from the game for one frame.
class SkyFrame {
  const SkyFrame({
    required this.size,
    required this.pixel,
    required this.climb,
    required this.time,
    this.since = 0,
    this.turn = 0,
    this.eruption,
  });

  final Size size;

  /// How far an eruption of the volcano has got, 0 to 1; null when quiet.
  final double? eruption;

  /// Screen pixels per art pixel.
  final double pixel;

  /// Art pixels the camera has climbed since the ball arrived in this world.
  final double climb;

  /// Seconds of play, for the animation; it stops while the game is paused.
  final double time;

  /// Seconds of play since the ball came to this world.
  final double since;

  /// Art pixels the view has turned to the right, in a world painted all the
  /// way round.
  final double turn;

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

  /// Lets go of an image kept by [keep].
  void drop(Image image) {
    _images.remove(image);
    image.dispose();
  }

  /// Draws [image] with its top left corner on art pixel ([x], [y]).
  /// An image drawn finer has [scale] pixels to an art pixel.
  void blit(
    Canvas canvas,
    Image image,
    int x,
    int y,
    double pixel, {
    int scale = 1,
  }) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(
        x * pixel,
        y * pixel,
        image.width * pixel / scale,
        image.height * pixel / scale,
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

/// Space over the Moon: a black and indigo sky with the real stars and
/// constellations, the Milky Way where it runs among them, the Earth turning
/// slowly in the upper right and the grey
/// curve of the Moon below, which sinks away as the ball climbs.
class MoonSky extends WorldSky {
  /// The turning Earth: [earthFrames] cells of [earthCell] pixels in
  /// [earthColumns] columns (tool/pixel_earth.py).
  Image? earth;

  /// The other Earth, from another reality, run into ours, and what
  /// happens where they touch (tool/pixel_earth.py too).
  Image? otherEarth;
  Image? impact;

  static const otherCell = 70;
  static const impactWidth = 200;
  static const impactHeight = 160;
  static const impactColumns = 8;

  /// Frames of the crash, played once, and of the slow loop after it.
  static const crashFrames = 20;
  static const restFrames = 24;

  /// Pieces of both Earths: a kind to a row, a step of its turning to a
  /// column.
  Image? shards;
  static const shardCell = 24;
  static const shardKinds = 14;
  static const shardTurns = 16;

  /// Seconds the other Earth takes to drift in from out of sight, to sink
  /// into ours, and for one loop of what is left.
  static const approachTime = 26.0;
  static const crashTime = 2.6;
  static const restLoop = 6.0;

  /// The middle of the other Earth at rest, from the middle of ours.
  static const otherAt = (-61, -23);

  /// The middle of our Earth in a frame of the impact.
  static const _impactAt = (142, 88);

  static final double _restApart = math.sqrt(
    otherAt.$1 * otherAt.$1 + otherAt.$2 * otherAt.$2,
  );
  static const _touchApart = (84 + 66) / 2;

  /// Whether the two have met, [since] the ball came to the Moon.
  static bool collided(double since) => since >= approachTime;

  /// How far apart their middles are: an unhurried drift, a little slower
  /// towards the end, and then as deep as the frames of the crash show it.
  static double apart(double since) {
    if (!collided(since)) {
      final left = 1 - math.max(0, since) / approachTime;
      return _touchApart + 190 * math.pow(left, 1.15);
    }
    final grown = (impactFrame(since) + 1) / crashFrames;
    final k = 1 - math.min(1, grown);
    return _touchApart + (_restApart - _touchApart) * (1 - k * k);
  }

  /// The frame of the impact, once they have [collided].
  static int impactFrame(double since) {
    final t = since - approachTime;
    if (t < crashTime) return (t / crashTime * crashFrames).floor();
    return crashFrames +
        ((t - crashTime) / restLoop * restFrames).floor() % restFrames;
  }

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
  Float32List? _lines;
  var _linesPixel = 0.0;
  final _line = Paint()
    ..color = const Color(0x249DB4E8)
    ..strokeCap = StrokeCap.round;
  late Image _surface;
  late int _surfaceHeight;
  late List<int> _skyline;
  late Image _flag;
  late List<Image> _castaway;
  var _flagX = 0;
  var _flagGround = 0;

  /// The Earth frame shown at [time]; both stop turning when they collide.
  static int earthFrame(double time) =>
      (math.min(time, approachTime) / earthTurn * earthFrames).floor() %
      earthFrames;

  /// Height of the pole on a screen [height] art pixels tall.
  static int _poleOn(int height) => math.max(40, (height * 0.085).round());

  /// Plants the flag for a screen of [width] by [height] art pixels where
  /// none of [rocks], in art pixels too, hides it; without any, or when they
  /// leave no room, where it shows most. Null takes it away: it stands on
  /// the hill then.
  void plantFlag(int width, int height, List<Rect>? rocks) {
    prepare(width, height);
    if (rocks == null) {
      _flagX = -1;
      return;
    }
    final top = height - _surfaceHeight - _poleOn(height) + 3;
    final x = clearFlagSpot(
      from: 3,
      to: width - kazakhFlagWidth - 3,
      near: (width * 0.2).round(),
      topAt: (x) => top + _skyline[x + 1],
      rocks: rocks,
    );
    _plant(x);
  }

  /// The top left corner of the flag after a climb of [climb] art pixels.
  (int, int) flagSpot(double climb) =>
      (_flagX, _flagTop(_height - _surfaceHeight + (climb * 0.12).floor()));

  int _flagTop(int surfaceTop) =>
      surfaceTop + _flagGround - _flag.height ~/ kazakhFlagScale + 1;

  /// Digs the flag in at column [x].
  void _plant(int x) {
    _flagX = x;
    _flagGround = _skyline[x + 1] + 3;
  }

  /// He keeps to the other side of the flag.
  int get _castawayX => _flagX < _width ~/ 2 ? _width - castawayWidth - 8 : 8;

  /// The frame of the dancing castaway at [time].
  static int castawayFrame(double time) =>
      (time * castawayRate).floor() % castawayFrames;

  @override
  void build(int width, int height) {
    final sky = bandedSky(width, height, _stops, seam: height ~/ 12);
    final map = StarMap(width, height);
    paintMilkyWay(sky, map);
    paintStars(sky, map);
    _sky = keep(sky);
    _lines = null;
    _surfaceHeight = math.max(16, (height * 0.19).round());
    _skyline = lunarSkyline(width: width, height: _surfaceHeight, seed: 5);
    _surface = keep(
      lunarHorizon(width: width, height: _surfaceHeight, seed: 5),
    );
    // The flag stands on the near slope, left of the middle, until
    // [plantFlag] finds it a better place.
    _plant((width * 0.2).round());
    _castaway = [for (var i = 0; i < castawayFrames; i++) keep(castaway(i))];
    _flag = keep(kazakhFlag(poleHeight: _poleOn(height)));
  }

  @override
  void draw(Canvas canvas, SkyFrame frame) {
    final pixel = frame.pixel;
    blit(canvas, _sky, 0, 0, pixel);
    _constellations(canvas, frame);
    _earth(canvas, frame);
    final y = frame.height - _surfaceHeight + (frame.climb * 0.12).floor();
    if (y < frame.height) {
      if (_flagX >= 0) {
        blit(canvas, _flag, _flagX, _flagTop(y), pixel, scale: kazakhFlagScale);
        // The castaway is in sight wherever the flag is.
        final x = _castawayX;
        blit(
          canvas,
          _castaway[castawayFrame(frame.time)],
          x,
          y + _skyline[x + castawayWidth ~/ 2] + 4 - castawayHeight,
          pixel,
          scale: castawayScale,
        );
      }
      blit(canvas, _surface, 0, y, pixel);
    }
  }

  /// Thin, straight and barely there: seen by whoever looks for them.
  void _constellations(Canvas canvas, SkyFrame frame) {
    final pixel = frame.pixel;
    if (_lines == null || _linesPixel != pixel) {
      _lines = figureLines(StarMap(frame.width, frame.height), pixel);
      _linesPixel = pixel;
    }
    _line.strokeWidth = pixel * 0.3;
    canvas.drawRawPoints(PointMode.lines, _lines!, _line);
  }

  /// Far away, so it stays put on the screen while the ball climbs.
  void _earth(Canvas canvas, SkyFrame frame) {
    final image = earth;
    if (image == null) return;
    final since = frame.since;
    final index = earthFrame(since);
    final map = StarMap(frame.width, frame.height);
    final met = collided(since);
    // Both shudder while one sinks into the other.
    final crash = met && since < approachTime + crashTime;
    final shake = crash && hash01((since * 14).floor(), 5) < 0.4 ? 1 : 0;
    final x = map.earthX;
    final y = map.earthY + shake;
    final far = apart(since) / _restApart;
    final otherX = x + (otherAt.$1 * far).round();
    final otherY = y + (otherAt.$2 * far).round();
    void cell(
      Image sheet,
      int frameIndex,
      int columns,
      int w,
      int h,
      Offset at,
    ) {
      canvas.drawImageRect(
        sheet,
        Rect.fromLTWH(
          (frameIndex % columns) * w * 1.0,
          (frameIndex ~/ columns) * h * 1.0,
          w * 1.0,
          h * 1.0,
        ),
        Rect.fromLTWH(
          at.dx * frame.pixel,
          at.dy * frame.pixel,
          w * frame.pixel,
          h * frame.pixel,
        ),
        _image,
      );
    }

    if (otherEarth case final other?) {
      cell(
        other,
        index,
        earthColumns,
        otherCell,
        otherCell,
        Offset(otherX - otherCell / 2, otherY - otherCell / 2),
      );
    }
    cell(
      image,
      index,
      earthColumns,
      earthCell,
      earthCell,
      Offset(x - earthCell / 2, y - earthCell / 2),
    );
    if (!met) return;
    if (impact case final blaze?) {
      cell(
        blaze,
        impactFrame(since),
        impactColumns,
        impactWidth,
        impactHeight,
        Offset(x - _impactAt.$1 * 1.0, y - _impactAt.$2 * 1.0),
      );
    }
    _shards(canvas, frame, x, y, since - approachTime);
  }

  /// Pieces break off along the seam, slow down as they spread and then
  /// hang about for good, turning and drifting a little, [age] seconds
  /// after the two met.
  void _shards(Canvas canvas, SkyFrame frame, int x, int y, double age) {
    final image = shards;
    if (image == null) return;
    // The seam: its middle, and the way along it.
    final seamX = x + otherAt.$1 * 0.58;
    final seamY = y + otherAt.$2 * 0.58;
    final ux = -otherAt.$2 / _restApart;
    final uy = otherAt.$1 / _restApart;
    for (var i = 0; i < shardCount; i++) {
      final t = age - 0.25 - hash01(i, 71) * 1.6;
      if (t < 0) continue;
      final side = i.isEven ? 1 : -1;
      final spread = 1 - math.exp(-t / (5 + hash01(i, 72) * 6));
      final out = 22 + (14 + hash01(i, 73) * 66) * spread;
      final lean = (hash01(i, 74) - 0.5) * 92 * spread;
      final sway = 2 * math.pi * (age / (11 + hash01(i, 75) * 9));
      final px =
          seamX + ux * out * side + uy * lean + math.cos(sway + i) * 3 * spread;
      final py =
          seamY +
          uy * out * side -
          ux * lean +
          math.sin(sway * 0.8 + i * 2) * 4 * spread;
      if (i >= shardKinds) {
        // Crumbs.
        final tone = hash01(i, 76);
        block(
          canvas,
          px.round(),
          py.round(),
          i % 5 == 0 ? 2 : 1,
          i % 5 == 0 ? 2 : 1,
          Color(
            tone < 0.35
                ? 0xFF9A7C6C
                : tone < 0.6
                ? 0xFF5C8EC8
                : tone < 0.8
                ? 0xFF8A5CB4
                : 0xFFE07A34,
          ),
          0.9,
          frame.pixel,
        );
        continue;
      }
      final turn = age / (14 + hash01(i, 77) * 16) * (i % 3 == 0 ? -1 : 1);
      final step = ((turn + hash01(i, 78)) * shardTurns).floor() % shardTurns;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(
          step * shardCell * 1.0,
          i * shardCell * 1.0,
          shardCell * 1.0,
          shardCell * 1.0,
        ),
        Rect.fromLTWH(
          (px - shardCell / 2).round() * frame.pixel,
          (py - shardCell / 2).round() * frame.pixel,
          shardCell * frame.pixel,
          shardCell * frame.pixel,
        ),
        _image,
      );
    }
  }

  /// Pieces in all, crumbs included.
  static const shardCount = 60;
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
