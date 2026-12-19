import 'dart:math' as math;
import 'dart:ui';

import 'noise.dart';

/// Rail Rush: a sunny subway yard seen from behind the runner. Three tracks
/// run to the horizon between graffiti walls; trains, coins and barriers rush
/// towards the camera. Everything is drawn in code.
void paintRailsWorld(Canvas canvas, Size size, double time) {
  final view = _View(size);
  final paint = Paint();
  final run = time * 7.5;
  _sky(canvas, view, time, paint);
  _city(canvas, view, paint);
  // Brick backdrop beyond the walls, so no gap shows at the sides.
  paint.color = const Color(0xFFB9826A);
  canvas.drawRect(
    Rect.fromLTRB(0, view.horizon, size.width, size.height),
    paint,
  );
  _bed(canvas, view, run, paint);
  _walls(canvas, view, run, paint);
  _things(canvas, view, run, time, paint);
  // Sunny wash keeps the hoops readable on top.
  paint.color = const Color(0x2EFFFFFF);
  canvas.drawRect(Offset.zero & size, paint);
}

/// Perspective: X is across the yard (lanes at -1, 0, 1), d is distance from
/// the camera and height goes up, all in "lane" units.
class _View {
  _View(this.size) : horizon = size.height * 0.27, vx = size.width / 2;

  final Size size;
  final double horizon;
  final double vx;
  static const far = 70.0;
  static const wallX = 1.62;
  static const wallHeight = 2.4;

  double f(double d) => 1 / (1 + math.max(d, -0.6) * 0.3);
  double get laneWidth => size.width * 0.4;

  Offset p(double x, double d, [double height = 0]) {
    final k = f(d);
    final ground = horizon + (size.height * 1.08 - horizon) * k;
    return Offset(vx + x * laneWidth * k, ground - height * laneWidth * k);
  }

  Path quad(Offset a, Offset b, Offset c, Offset e) => Path()
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy)
    ..lineTo(c.dx, c.dy)
    ..lineTo(e.dx, e.dy)
    ..close();

  /// A flat strip on the ground from x0 to x1, between depths d0 and d1.
  Path floor(double x0, double x1, double d0, double d1) =>
      quad(p(x0, d0), p(x1, d0), p(x1, d1), p(x0, d1));

  /// A vertical face at constant x, between depths and heights.
  Path side(double x, double d0, double d1, double h0, double h1) =>
      quad(p(x, d0, h0), p(x, d1, h0), p(x, d1, h1), p(x, d0, h1));

  /// A vertical face at constant depth (facing the camera).
  Path front(double x0, double x1, double d, double h0, double h1) =>
      quad(p(x0, d, h0), p(x1, d, h0), p(x1, d, h1), p(x0, d, h1));
}

void _sky(Canvas canvas, _View view, double time, Paint paint) {
  final size = view.size;
  paint.shader = Gradient.linear(
    Offset.zero,
    Offset(0, view.horizon),
    const [Color(0xFF2E9BF0), Color(0xFF7CCBFA), Color(0xFFD6F1FF)],
    const [0, 0.65, 1],
  );
  canvas.drawRect(Rect.fromLTWH(0, 0, size.width, view.horizon + 2), paint);
  paint.shader = null;
  // Sun with a soft halo.
  final sun = Offset(size.width * 0.8, view.horizon * 0.35);
  paint
    ..color = const Color(0x66FFF3B0)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.05);
  canvas.drawCircle(sun, size.width * 0.09, paint);
  paint.maskFilter = null;
  paint.color = const Color(0xFFFFF1A6);
  canvas.drawCircle(sun, size.width * 0.05, paint);
  // Puffy clouds drifting.
  for (var i = 0; i < 4; i++) {
    final r = size.width * (0.035 + hash01(i, 1) * 0.03);
    final x =
        (hash01(i, 2) * size.width + time * (6 + i * 3)) %
            (size.width + r * 8) -
        r * 4;
    final y = view.horizon * (0.2 + hash01(i, 3) * 0.5);
    paint.color = const Color(0xFFFFFFFF);
    for (final (dx, dy, k) in [
      (0.0, 0.0, 1.0),
      (1.3, 0.25, 0.8),
      (-1.2, 0.3, 0.75),
      (0.5, -0.5, 0.8),
    ]) {
      canvas.drawCircle(Offset(x + dx * r, y + dy * r), r * k, paint);
    }
    paint.color = const Color(0x33A9C8E8);
    canvas.drawRect(
      Rect.fromLTWH(x - r * 1.9, y + r * 0.55, r * 3.9, r * 0.35),
      paint,
    );
  }
}

void _city(Canvas canvas, _View view, Paint paint) {
  final w = view.size.width;
  final base = view.horizon + 1;
  const tones = [
    Color(0xFF8FB6DD),
    Color(0xFFA7C6E6),
    Color(0xFF9DB0D9),
    Color(0xFFB4D0EA),
  ];
  var x = -w * 0.02;
  var i = 0;
  while (x < w) {
    final bw = w * (0.05 + hash01(i, 11) * 0.07);
    final bh = view.horizon * (0.25 + hash01(i, 12) * 0.45);
    paint.color = tones[i % tones.length];
    canvas.drawRect(Rect.fromLTWH(x, base - bh, bw, bh), paint);
    paint.color = const Color(0x55FFFFFF);
    for (var wy = base - bh + bw * 0.25; wy < base - 4; wy += bw * 0.3) {
      canvas.drawRect(
        Rect.fromLTWH(x + bw * 0.2, wy, bw * 0.6, bw * 0.08),
        paint,
      );
    }
    if (hash01(i, 13) < 0.25) {
      // Water tower on a roof.
      paint.color = const Color(0xFF7E9CC0);
      canvas.drawRect(
        Rect.fromLTWH(x + bw * 0.3, base - bh - bw * 0.45, bw * 0.4, bw * 0.35),
        paint,
      );
    }
    x += bw + w * 0.004;
    i++;
  }
}

void _bed(Canvas canvas, _View view, double run, Paint paint) {
  const wall = _View.wallX;
  // Gravel with a darker strip under each track.
  paint.color = const Color(0xFFB7A893);
  canvas.drawPath(view.floor(-wall, wall, -0.6, _View.far), paint);
  paint.color = const Color(0xFF9B8C78);
  for (final lane in [-1.0, 0.0, 1.0]) {
    canvas.drawPath(
      view.floor(lane - 0.46, lane + 0.46, -0.6, _View.far),
      paint,
    );
  }
  // Gravel speckles stream with the run.
  paint.color = const Color(0xFF7F725F);
  for (var i = 0; i < 90; i++) {
    final x = (hash01(i, 21) - 0.5) * wall * 2;
    final d = (hash01(i, 22) * 30 - run) % 30;
    final at = view.p(x, d);
    final s = 3 * view.f(d);
    canvas.drawRect(
      Rect.fromCenter(center: at, width: s * 2, height: s),
      paint,
    );
  }
  // Sleepers, far to near.
  const gap = 0.55;
  final offset = run % gap;
  for (var d = _View.far - (_View.far % gap) - offset; d > -0.6; d -= gap) {
    if (d > 40) continue;
    for (final lane in [-1.0, 0.0, 1.0]) {
      paint.color = const Color(0xFF6E4A2E);
      canvas.drawPath(view.floor(lane - 0.42, lane + 0.42, d, d + 0.16), paint);
      paint.color = const Color(0xFF8C6240);
      canvas.drawPath(view.floor(lane - 0.42, lane + 0.42, d, d + 0.05), paint);
    }
  }
  // Steel rails with a bright top edge.
  for (final lane in [-1.0, 0.0, 1.0]) {
    for (final side in [-0.27, 0.27]) {
      final x = lane + side;
      paint.color = const Color(0xFF5F6670);
      canvas.drawPath(view.floor(x - 0.035, x + 0.035, -0.6, _View.far), paint);
      paint.color = const Color(0xFFDDE4EC);
      canvas.drawPath(view.floor(x - 0.012, x + 0.012, -0.6, _View.far), paint);
    }
  }
}

const _wallColors = [Color(0xFFD9CFC2), Color(0xFFCFC3B4), Color(0xFFE0D6C9)];
const _graffiti = [
  Color(0xFFFF4FA0),
  Color(0xFF29C7AC),
  Color(0xFFFFC233),
  Color(0xFF7B61FF),
  Color(0xFF2F7DE1),
  Color(0xFFFF7A1A),
];

void _walls(Canvas canvas, _View view, double run, Paint paint) {
  const panel = 2.4;
  const wall = _View.wallX;
  const top = _View.wallHeight;
  final first = (run / panel).floor();
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0xFF1C1C28);
  for (var n = first + 28; n >= first; n--) {
    final d0 = n * panel - run;
    final d1 = d0 + panel;
    if (d1 < -0.6) continue;
    for (final side in [-1.0, 1.0]) {
      final x = side * wall;
      paint.color = _wallColors[n.abs() % _wallColors.length];
      canvas.drawPath(view.side(x, d0, d1, 0, top), paint);
      // Concrete cap and a grime line at the bottom.
      paint.color = const Color(0xFFF2ECE3);
      canvas.drawPath(view.side(x, d0, d1, top - 0.12, top), paint);
      paint.color = const Color(0x33000000);
      canvas.drawPath(view.side(x, d0, d1, 0, 0.18), paint);
      // Graffiti piece: a fat bubble tag with outline and highlight.
      if (hash01(n, side.toInt(), 31) < 0.7 && d0 < 30) {
        final c1 = _graffiti[(hash01(n, side.toInt(), 32) * 6).floor()];
        final c2 = _graffiti[(hash01(n, side.toInt(), 33) * 6).floor()];
        final letters = 2 + (hash01(n, side.toInt(), 34) * 3).floor();
        final span = (d1 - d0) * 0.8;
        for (var l = 0; l < letters; l++) {
          final a = d0 + (d1 - d0) * 0.1 + span * l / letters;
          final b = a + span / letters * 0.92;
          final lift = 0.35 + 0.12 * math.sin(l * 2.1 + n);
          final path = view.side(
            x,
            a,
            b,
            lift,
            lift + 0.75 + 0.15 * hash01(n, l, 35),
          );
          paint.color = l.isEven ? c1 : c2;
          canvas.drawPath(path, paint);
          outline.strokeWidth = 3.2 * view.f(a);
          canvas.drawPath(path, outline);
          paint.color = const Color(0x88FFFFFF);
          canvas.drawPath(
            view.side(
              x,
              a + (b - a) * 0.15,
              a + (b - a) * 0.4,
              lift + 0.55,
              lift + 0.68,
            ),
            paint,
          );
        }
      }
      // Pillar between panels.
      paint.color = const Color(0xFF8E8A86);
      canvas.drawPath(view.side(x, d0, d0 + 0.22, 0, top + 0.1), paint);
    }
    // Overhead signal gantry every few panels.
    if (n % 5 == 0 && d0 > 0.5 && d0 < 45) {
      paint.color = const Color(0xFF4A5260);
      canvas.drawPath(
        view.front(-wall, wall, d0, top + 0.9, top + 1.05),
        paint,
      );
      for (final lane in [-1.0, 0.0, 1.0]) {
        paint.color = const Color(0xFF2A2F38);
        canvas.drawPath(
          view.front(lane - 0.12, lane + 0.12, d0, top + 0.55, top + 0.9),
          paint,
        );
        paint.color = hash01(n, lane.toInt(), 36) < 0.5
            ? const Color(0xFF3CFF6A)
            : const Color(0xFFFF4A3A);
        canvas.drawCircle(view.p(lane, d0, top + 0.72), 4 * view.f(d0), paint);
      }
    }
  }
}

abstract class _Thing {
  double get depth;
  void paint(Canvas canvas, _View view, Paint paint, double time);
}

class _Train extends _Thing {
  _Train(this.lane, this.depth, this.style);
  final double lane;
  @override
  final double depth;
  final int style;
  static const length = 7.0;
  static const height = 1.35;
  static const half = 0.44;

  static const bodies = [
    (Color(0xFFFFC928), Color(0xFF2F6FD6)),
    (Color(0xFF2FB7A0), Color(0xFFFFE066)),
    (Color(0xFFE8473C), Color(0xFFF4F1EA)),
    (Color(0xFF6E7BFF), Color(0xFFFF8FC2)),
  ];

  @override
  void paint(Canvas canvas, _View view, Paint paint, double time) {
    final (body, stripe) = bodies[style % bodies.length];
    final d0 = math.max(depth, -0.3);
    final d1 = depth + length;
    final x0 = lane - half;
    final x1 = lane + half;
    final dark = Color.lerp(body, const Color(0xFF000000), 0.28)!;
    // Side facing the middle of the yard.
    final sideX = lane < 0 ? x1 : x0;
    if (lane != 0) {
      paint.color = dark;
      canvas.drawPath(view.side(sideX, d0, d1, 0.12, height), paint);
      paint.color = Color.lerp(stripe, const Color(0xFF000000), 0.2)!;
      canvas.drawPath(view.side(sideX, d0, d1, 0.42, 0.55), paint);
      paint.color = const Color(0xFF1E2C44);
      for (var wnd = 0; wnd < 5; wnd++) {
        final a = d0 + 0.5 + wnd * 1.3;
        canvas.drawPath(view.side(sideX, a, a + 0.8, 0.72, 1.12), paint);
      }
      // A tag sprayed on the side.
      paint.color = _graffiti[(style * 2 + 1) % _graffiti.length];
      canvas.drawPath(view.side(sideX, d0 + 2.0, d0 + 4.2, 0.18, 0.4), paint);
    }
    // Roof.
    paint.color = const Color(0xFFB9C2CC);
    canvas.drawPath(
      view.quad(
        view.p(x0, d0, height),
        view.p(x1, d0, height),
        view.p(x1, d1, height),
        view.p(x0, d1, height),
      ),
      paint,
    );
    paint.color = const Color(0xFF8D96A1);
    canvas.drawPath(
      view.quad(
        view.p(lane - 0.15, d0 + 0.6, height + 0.06),
        view.p(lane + 0.15, d0 + 0.6, height + 0.06),
        view.p(lane + 0.15, d0 + 2.2, height + 0.06),
        view.p(lane - 0.15, d0 + 2.2, height + 0.06),
      ),
      paint,
    );
    // Front face.
    paint.color = body;
    canvas.drawPath(view.front(x0, x1, d0, 0.12, height), paint);
    paint.color = stripe;
    canvas.drawPath(view.front(x0, x1, d0, 0.42, 0.55), paint);
    paint.color = const Color(0xFF1E2C44);
    canvas.drawPath(
      view.front(x0 + 0.08, x1 - 0.08, d0, 0.7, height - 0.1),
      paint,
    );
    paint.color = const Color(0x55FFFFFF);
    canvas.drawPath(
      view.quad(
        view.p(x0 + 0.12, d0, height - 0.14),
        view.p(x0 + 0.3, d0, height - 0.14),
        view.p(x0 + 0.18, d0, 0.74),
        view.p(x0 + 0.12, d0, 0.74),
      ),
      paint,
    );
    // Headlights glow when close.
    final glow = (1 - depth / 30).clamp(0.2, 1.0);
    for (final x in [x0 + 0.13, x1 - 0.13]) {
      paint.color = Color.fromARGB((90 * glow).round(), 255, 245, 170);
      canvas.drawCircle(view.p(x, d0, 0.28), 13 * view.f(d0), paint);
      paint.color = const Color(0xFFFFF6C0);
      canvas.drawCircle(view.p(x, d0, 0.28), 5 * view.f(d0), paint);
    }
    // Bumper.
    paint.color = const Color(0xFF3A3F48);
    canvas.drawPath(view.front(x0, x1, d0, 0.0, 0.12), paint);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * view.f(d0)
      ..color = const Color(0x661C1C28);
    canvas.drawPath(view.front(x0, x1, d0, 0.0, height), edge);
  }
}

class _Coin extends _Thing {
  _Coin(this.lane, this.depth, this.spin);
  final double lane;
  @override
  final double depth;
  final double spin;

  @override
  void paint(Canvas canvas, _View view, Paint paint, double time) {
    final c = view.p(lane, depth, 0.5);
    final r = view.laneWidth * view.f(depth) * 0.13;
    final wide = math.cos(time * 5 + spin).abs();
    final rect = Rect.fromCenter(
      center: c,
      width: r * 2 * (0.25 + 0.75 * wide),
      height: r * 2,
    );
    paint.color = const Color(0xFFB8860B);
    canvas.drawOval(rect.inflate(r * 0.12), paint);
    paint.color = const Color(0xFFFFD21F);
    canvas.drawOval(rect, paint);
    paint.color = const Color(0xFFFFF3A0);
    canvas.drawOval(
      Rect.fromCenter(
        center: c - Offset(rect.width * 0.12, r * 0.25),
        width: rect.width * 0.35,
        height: r * 0.6,
      ),
      paint,
    );
  }
}

class _Barrier extends _Thing {
  _Barrier(this.lane, this.depth);
  final double lane;
  @override
  final double depth;

  @override
  void paint(Canvas canvas, _View view, Paint paint, double time) {
    const half = 0.42;
    paint.color = const Color(0xFF6B6F78);
    for (final x in [lane - half + 0.05, lane + half - 0.05]) {
      canvas.drawPath(view.front(x - 0.03, x + 0.03, depth, 0, 0.6), paint);
    }
    for (var s = 0; s < 6; s++) {
      final a = lane - half + s * half * 2 / 6;
      paint.color = s.isEven
          ? const Color(0xFFE8322A)
          : const Color(0xFFF7F7F7);
      canvas.drawPath(
        view.front(a, a + half * 2 / 6, depth, 0.38, 0.62),
        paint,
      );
    }
  }
}

void _things(Canvas canvas, _View view, double run, double time, Paint paint) {
  final things = <_Thing>[];
  // Trains on every lane, each on its own timetable, faster than the run.
  for (var lane = -1; lane <= 1; lane++) {
    final period = 5.5 + (lane + 1) * 1.6;
    final local = (time + (lane + 1) * 3.1) % period;
    final depth = 46 - local * 13;
    if (depth > -_Train.length && depth < 46) {
      things.add(
        _Train(
          lane.toDouble(),
          depth,
          ((time + (lane + 1) * 3.1) / period).floor() + lane,
        ),
      );
    }
  }
  // Coin lines and barriers belong to the ground, so they move with the run.
  const segment = 6.0;
  final first = (run / segment).floor();
  for (var n = first; n < first + 9; n++) {
    final lane = (hash01(n, 51) * 3).floor() - 1.0;
    final base = n * segment - run;
    if (hash01(n, 52) < 0.3) {
      things.add(_Barrier(lane, base + 2));
    } else {
      for (var c = 0; c < 5; c++) {
        final d = base + c * 0.9;
        if (d > 0.2) things.add(_Coin(lane, d, n + c * 0.6));
      }
    }
  }
  things.sort((a, b) => b.depth.compareTo(a.depth));
  for (final thing in things) {
    if (thing.depth > _View.far) continue;
    thing.paint(canvas, view, paint, time);
  }
}
