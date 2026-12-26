import 'dart:math' as math;
import 'dart:ui';

import '../../game_core/worlds.dart';
import 'ice_art.dart';
import 'myth_skies.dart';
import 'noise.dart';
import 'world_skies.dart';

/// Ice Peak at night (tool/scenes/ice.py): a village under the snow, skaters
/// on the lake, bears, monkeys in a hot spring. Curtains of northern lights
/// hang in the sky, snow falls, and now and then Santa's sleigh goes over.
class IceSky extends MythSky {
  IceSky()
    : super(WorldId.ice, const {'far': 0.03, 'land': 0.06, 'near': 0.12});

  @override
  int get ring => 1080;

  /// Santa crosses the sky every [santaEvery] seconds, taking [santaTime].
  static const santaEvery = 26.0;
  static const santaTime = 9.0;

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
  void behind(Canvas canvas, SkyFrame frame) {
    _aurora(canvas, frame);
    _santa(canvas, frame);
  }

  static const _chimneys = [(24, 332), (58, 338), (92, 352), (190, 348)];

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') return _snow(canvas, frame);
    if (name != 'land') return;
    for (final (x, y) in _chimneys) {
      smoke(canvas, frame, name, x, y, high: 38, color: 0xFFC8D4EC, size: 3);
    }
    // The lamps on the fir go on and off by turns.
    for (var k = 0; k < 26; k++) {
      final down = hash01(k, 91);
      if (math.sin(frame.time * 2.2 + k * 2.4) < 0.3) continue;
      block(
        canvas,
        around(118 + (hash01(k, 92) - 0.5) * 40 * down, frame),
        rowOf(name, (366 + down * 82).round(), frame),
        2,
        2,
        const [Color(0xFFFFF6C8), Color(0xFFFF7A5A), Color(0xFF8CE0FF)][k % 3],
        0.9,
        frame.pixel,
      );
    }
    // Steam over the hot spring.
    for (var k = 0; k < 6; k++) {
      smoke(
        canvas,
        frame,
        name,
        660 + k * 12,
        472 - k % 2 * 5,
        high: 30 + hash01(k, 93) * 18,
        color: 0xFFD8F4FF,
        opacity: 0.3,
      );
    }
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
        final u = (x + frame.turn) / width;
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
        final column = (x + drift + frame.turn.floor()) % _curtainColumns;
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
