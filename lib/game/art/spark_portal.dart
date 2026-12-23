import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../../config/game_config.dart';
import 'noise.dart';

/// A portal cut into the air with fire: a spark races round and draws a
/// ring, the ring bursts into a wheel of sparks that fly off along its edge
/// and fall in arcs, and inside it opens a view of the world beyond.
///
/// Everything follows from the time alone, so nothing has to be kept
/// between frames, and it is drawn on the art grid of the islands.
class SparkPortal {
  /// The ring's radius in art pixels.
  static const radius =
      GameConfig.portalRadius * GameConfig.islandPixelsPerUnit;

  /// Side of the square view of the world beyond, in art pixels.
  static const viewSize = 46;

  /// Share of the opening in which the spark draws the ring.
  static const _drawn = 0.6;
  static const _spin = 7.0;
  static const _fall = 120.0;
  static const _sparks = 84;
  static const _burst = 70;

  /// White hot down to dying red.
  static const _heat = [
    Color(0xFFFFFBE0),
    Color(0xFFFFE27A),
    Color(0xFFFFB52E),
    Color(0xFFFF7E14),
    Color(0xFFF05A0A),
    Color(0xFFC23A06),
  ];

  final _points = List.generate(_heat.length, (_) => <double>[]);
  final _paint = Paint()
    ..isAntiAlias = false
    ..strokeWidth = 1
    ..strokeCap = StrokeCap.square;
  final _view = Paint()..filterQuality = FilterQuality.none;
  final _glow = Paint();
  final _discs = <int, Path>{};

  /// Draws the portal around [center], [age] seconds after it began to
  /// open. [left] is the time until it is gone, for one that closes.
  void paint(
    Canvas canvas, {
    required Offset center,
    required double pixel,
    required double time,
    required double age,
    double left = double.infinity,
    Image? view,
  }) {
    const open = GameConfig.portalAppearTime;
    final p = (age / open).clamp(0.0, 1.0);
    final shut = (left / GameConfig.portalCloseTime).clamp(0.0, 1.0);
    final size = _sizeAt(age) * shut * (2 - shut);
    if (size < 1) return;
    canvas
      ..save()
      ..translate(center.dx.roundToDouble(), center.dy.roundToDouble())
      ..scale(pixel);

    // The way through opens behind the spark.
    final iris = ((p - 0.42) / 0.3).clamp(0.0, 1.0);
    final hole = ((size - 1) * iris * (2 - iris)).round();
    if (hole > 1) {
      canvas
        ..save()
        ..clipPath(_disc(hole), doAntiAlias: false);
      if (view == null) {
        canvas.drawColor(const Color(0xFF1B0F2E), BlendMode.srcOver);
      } else {
        canvas.drawImageRect(
          view,
          Rect.fromLTWH(0, 0, view.width.toDouble(), view.height.toDouble()),
          Rect.fromCenter(
            center: Offset.zero,
            width: viewSize.toDouble(),
            height: viewSize.toDouble(),
          ),
          _view,
        );
      }
      canvas.restore();
    }

    final flicker = 0.85 + 0.15 * hash01((time * 18).floor(), 5);
    _glow.shader = Gradient.radial(
      Offset.zero,
      size * 1.7,
      [
        const Color(0x00FF7A10),
        Color.fromRGBO(255, 122, 16, 0.12 * p * flicker),
        Color.fromRGBO(255, 132, 20, 0.6 * p * flicker),
        const Color(0x00FF7A10),
      ],
      const [0, 0.42, 0.59, 1],
    );
    canvas.drawCircle(Offset.zero, size * 1.7, _glow);

    for (final list in _points) {
      list.clear();
    }
    _ring(size, p, time);
    _flySparks(age, time, shut);
    for (var i = _heat.length - 1; i >= 0; i--) {
      if (_points[i].isEmpty) continue;
      _paint.color = _heat[i];
      canvas.drawRawPoints(
        PointMode.points,
        Float32List.fromList(_points[i]),
        _paint,
      );
    }
    canvas.restore();
  }

  /// The ring swells while it is drawn, with a little overshoot.
  static double _sizeAt(double age) {
    final p = (age / GameConfig.portalAppearTime).clamp(0.0, 1.0);
    final grow = 1 - math.pow(1 - p, 3).toDouble();
    return radius * (0.5 + 0.5 * grow + 0.08 * math.sin(p * math.pi));
  }

  /// Where the spark that draws the ring is, as an angle; it starts at the
  /// top and goes round clockwise.
  static double _headAt(double age) {
    final q = age / (GameConfig.portalAppearTime * _drawn);
    return -math.pi / 2 + 2 * math.pi * q.clamp(0.0, 1.0);
  }

  void _dot(double x, double y, double heat) {
    final tone = ((1 - heat) * _heat.length).floor();
    if (tone >= _heat.length) return;
    _points[math.max(0, tone)]
      ..add(x.floorToDouble() + 0.5)
      ..add(y.floorToDouble() + 0.5);
  }

  void _ring(double size, double p, double time) {
    final q = p / _drawn;
    final step = (time * 24).floor();
    final around = math.max(24, (size * 2 * math.pi * 1.15).round());
    for (var i = 0; i < around; i++) {
      final part = i / around;
      if (part > q) break;
      final a = -math.pi / 2 + part * 2 * math.pi;
      // Fresh fire behind the spark, then bright streaks that race round.
      final fresh = q < 1.4 ? (1 - (q - part) * 1.6).clamp(0.0, 1.0) : 0.0;
      final race = math.sin(3 * (a - _spin * time)) * 0.5 + 0.5;
      final race2 = math.sin(5 * (a - _spin * 1.6 * time) + 1) * 0.5 + 0.5;
      final heat = math.max(fresh, 0.38 + 0.4 * race * race + 0.22 * race2);
      final cos = math.cos(a);
      final sin = math.sin(a);
      // A ragged band: hottest in the middle, licking outwards.
      final lick = hash01(i, step, 11);
      final depth = 2 + (lick * 2.6 * heat).floor();
      for (var d = -1; d < depth; d++) {
        final cool = d <= 0 ? d.abs() * 0.3 : d * 0.22;
        final r = size + d;
        _dot(
          cos * r,
          sin * r,
          (heat - cool + (hash01(i, d, step) - 0.5) * 0.25).clamp(0.01, 1.0),
        );
      }
    }
  }

  /// Sparks leave the ring along its edge and fall in arcs; most of all
  /// while it is being drawn.
  void _flySparks(double age, double time, double shut) {
    const open = GameConfig.portalAppearTime;
    final count = age < open + 1.1 ? _sparks + _burst : _sparks;
    for (var i = 0; i < count; i++) {
      final life = 0.45 + hash01(i, 21) * 0.6;
      final turns = time / life + hash01(i, 22);
      final n = turns.floor();
      final old = (turns - n) * life;
      final born = age - old;
      if (born < 0) continue;
      if (i >= _sparks && born > open) continue;
      if (shut < 1 && hash01(i, n, 28) > shut) continue;
      final q = born / (open * _drawn);
      final a = q < 1
          ? _headAt(born) - hash01(i, n, 23) * 0.5 * q
          : hash01(i, n, 23) * 2 * math.pi;
      final from = _sizeAt(born);
      final along = 45 + hash01(i, n, 24) * 75;
      final out = 4 + hash01(i, n, 25) * 30;
      final cos = math.cos(a);
      final sin = math.sin(a);
      final vx = -sin * along + cos * out;
      final vy = cos * along + sin * out;
      final heat = 1 - old / life;
      // A short tail behind each one.
      final tail = 4 + (hash01(i, 26) * 5).floor();
      final thick = hash01(i, 27) < 0.45;
      for (var k = 0; k < tail; k++) {
        final t = old - k * 0.014;
        if (t < 0) break;
        final x = cos * from + vx * t;
        final y = sin * from + vy * t + _fall * t * t / 2;
        _dot(x, y, heat - k * 0.09);
        // The bigger ones are two pixels across at the head.
        if (thick && k < 3 && heat > 0.3) {
          _dot(x + 1, y, heat - k * 0.09);
          _dot(x, y + 1, heat - k * 0.09);
        }
      }
    }
  }

  /// A round hole of whole art pixels.
  Path _disc(int r) => _discs.putIfAbsent(r, () {
    final path = Path();
    for (var y = -r; y < r; y++) {
      final half = math.sqrt(r * r - (y + 0.5) * (y + 0.5)).roundToDouble();
      path.addRect(Rect.fromLTRB(-half, y.toDouble(), half, y + 1.0));
    }
    return path;
  });
}
