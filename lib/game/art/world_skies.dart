import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'island_pixels.dart' show PixelImage;
import 'castaway.dart';
import 'moon_art.dart';
import 'island_sprites.dart' show rasterizePixels;
import 'noise.dart';
import 'sky_pixels.dart';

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
    final map = StarMap(frame.width, frame.height);
    paintEarths(canvas, frame, map.earthX, map.earthY);
    final y = frame.height - _surfaceHeight + (frame.climb * 0.12).floor();
    if (y < frame.height) {
      if (_flagX >= 0) {
        paintFlag(canvas, frame, _flagX, y + _flagGround);
        // The castaway is in sight wherever the flag is.
        final x = _castawayX;
        paintCastaway(
          canvas,
          frame,
          x,
          y + _skyline[x + castawayWidth ~/ 2] + 4,
        );
      }
      blit(canvas, _surface, 0, y, pixel);
    }
  }

  /// The flag with its left edge at column [x] and its foot on row [ground].
  void paintFlag(Canvas canvas, SkyFrame frame, int x, int ground) => blit(
    canvas,
    _flag,
    x,
    ground - _flag.height ~/ kazakhFlagScale + 1,
    frame.pixel,
    scale: kazakhFlagScale,
  );

  /// The dancing castaway, his left edge at column [x], standing on [ground].
  void paintCastaway(Canvas canvas, SkyFrame frame, int x, int ground) => blit(
    canvas,
    _castaway[castawayFrame(frame.time)],
    x,
    ground - castawayHeight,
    frame.pixel,
    scale: castawayScale,
  );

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

  /// Both Earths, ours with its middle at ([x], [middle]). They are far away,
  /// so they stay put on the screen while the ball climbs.
  void paintEarths(Canvas canvas, SkyFrame frame, int x, int middle) {
    final image = earth;
    if (image == null) return;
    final since = frame.since;
    final index = earthFrame(since);
    final met = collided(since);
    // Both shudder while one sinks into the other.
    final crash = met && since < approachTime + crashTime;
    final shake = crash && hash01((since * 14).floor(), 5) < 0.4 ? 1 : 0;
    final y = middle + shake;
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
