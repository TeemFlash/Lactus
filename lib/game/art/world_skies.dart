import 'dart:math' as math;
import 'dart:ui';

import 'island_pixels.dart' show PixelImage;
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
  });

  final Size size;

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

/// Ice Peak at night: a deep blue sky with stars and the northern lights,
/// snowy ranges that sink away as the ball climbs, and falling snow.
class IceSky extends WorldSky {
  static const _stops = [
    0xFF07122B,
    0xFF0A1A3B,
    0xFF0F284F,
    0xFF153764,
    0xFF1D4A7B,
    0xFF285F92,
    0xFF3776A6,
  ];

  late Image _sky;
  late Image _far;
  late Image _near;
  late int _farHeight;
  late int _nearHeight;

  @override
  void build(int width, int height) {
    final sky = bandedSky(width, height, _stops, seam: height ~/ 14);
    scatterStars(
      sky,
      count: width ~/ 3,
      seed: 11,
      reach: 0.6,
      colors: const [0xFF5E78B0, 0xFF9DB4E6, 0xFFE9F2FF],
    );
    _sky = keep(sky);
    _farHeight = math.max(24, (height * 0.26).round());
    _far = keep(
      mountainRange(
        width: width,
        height: _farHeight,
        seed: 23,
        colors: const RangeColors(
          rockLit: 0xFF3A5D8C,
          rockShade: 0xFF2C4874,
          snowLit: 0xFFBBD5F0,
          snowShade: 0xFF88A6CC,
        ),
        low: _farHeight * 0.55,
        high: _farHeight * 0.98,
      ),
    );
    _nearHeight = math.max(16, (height * 0.18).round());
    _near = keep(
      mountainRange(
        width: width,
        height: _nearHeight,
        seed: 41,
        colors: const RangeColors(
          rockLit: 0xFF4C6890,
          rockShade: 0xFF2C3F62,
          snowLit: 0xFFF3F9FF,
          snowShade: 0xFFB2C7E3,
          ground: [0xFFFFFFFF, 0xFFE4F0FC, 0xFFC7DCF3, 0xFFA9C6E8],
        ),
        low: _nearHeight * 0.45,
        high: _nearHeight * 0.95,
      ),
    );
  }

  @override
  void draw(Canvas canvas, SkyFrame frame) {
    final pixel = frame.pixel;
    final height = frame.height;
    blit(canvas, _sky, 0, 0, pixel);
    _aurora(canvas, frame);
    final farY = height - _farHeight + (frame.climb * 0.08).floor();
    if (farY < height) blit(canvas, _far, 0, farY, pixel);
    final nearY = height - _nearHeight + (frame.climb * 0.15).floor();
    if (nearY < height) blit(canvas, _near, 0, nearY, pixel);
    _snow(canvas, frame);
  }

  /// Two curtains of light that sway and shimmer in vertical rays: a pale
  /// green hem, green and teal folds and a violet fringe on top.
  void _aurora(Canvas canvas, SkyFrame frame) {
    final width = frame.width;
    final height = frame.height;
    final pixel = frame.pixel;
    final t = frame.time;
    for (var band = 0; band < 2; band++) {
      final phase = band * 2.3;
      final strength = band == 0 ? 1.0 : 0.55;
      final base = height * (0.21 + band * 0.09);
      for (var x = 0; x < width; x += 2) {
        final u = x / width;
        final wave =
            math.sin(u * 5.2 + t * 0.22 + phase) * height * 0.045 +
            math.sin(u * 12.5 - t * 0.37 + phase * 1.7) * height * 0.014;
        final bottom = (base + wave).round();
        final rays =
            0.55 +
            0.45 *
                math.sin(u * 46 + t * 0.8 + phase) *
                math.sin(u * 15 - t * 0.31 + phase);
        final swell = 0.5 + 0.5 * math.sin(u * 2.7 - t * 0.17 + phase);
        final glow = strength * rays * (0.25 + 0.75 * swell);
        if (glow < 0.06) continue;
        final tall = (height * (0.08 + 0.09 * swell)).round();
        final low = (tall * 0.35).round();
        final mid = (tall * 0.35).round();
        final top = tall - low - mid;
        var y = bottom - 2;
        block(canvas, x, y, 2, 2, const Color(0xFFC8FFE4), 0.8 * glow, pixel);
        y -= low;
        block(canvas, x, y, 2, low, const Color(0xFF45F0A4), 0.5 * glow, pixel);
        y -= mid;
        block(canvas, x, y, 2, mid, const Color(0xFF2CC4B8), 0.3 * glow, pixel);
        y -= top;
        block(
          canvas,
          x,
          y,
          2,
          top,
          const Color(0xFF8A6CF0),
          0.16 * glow,
          pixel,
        );
      }
    }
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
    _surface = keep(
      lunarHorizon(width: width, height: _surfaceHeight, seed: 5),
    );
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
    if (y < frame.height) blit(canvas, _surface, 0, y, pixel);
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
