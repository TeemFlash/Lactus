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
  paint.color = const Color(0xFFE6B48C);
  canvas.drawRect(
    Rect.fromLTRB(0, view.horizon, size.width, size.height),
    paint,
  );
  _bed(canvas, view, run, paint);
  _buildings(canvas, view, run, paint);
  _things(canvas, view, run, time, paint);
  _bunting(canvas, view, run, time, paint);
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
  paint.color = const Color(0xFFF2A3A0);
  canvas.drawPath(view.floor(-wall, wall, -0.6, _View.far), paint);
  // Paving joints streaming past.
  paint.color = const Color(0xFFE08C8C);
  for (var d = 1.2 - run % 1.2; d < 40; d += 1.2) {
    canvas.drawPath(view.floor(-wall, wall, d, d + 0.06), paint);
  }
  paint.color = const Color(0xFFC98484);
  for (final lane in [-1.0, 0.0, 1.0]) {
    canvas.drawPath(
      view.floor(lane - 0.46, lane + 0.46, -0.6, _View.far),
      paint,
    );
  }
  // Gravel speckles stream with the run.
  paint.color = const Color(0xFFA86E70);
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

const _graffiti = [
  Color(0xFFFF4FA0),
  Color(0xFF29C7AC),
  Color(0xFFFFC233),
  Color(0xFF7B61FF),
  Color(0xFF2F7DE1),
  Color(0xFFFF7A1A),
];

const _facades = [
  Color(0xFFF2C27B),
  Color(0xFFE99A86),
  Color(0xFFB9A0DC),
  Color(0xFFF4E2B4),
  Color(0xFF93C4DC),
  Color(0xFFF0A9C4),
];

Color _shade(Color c, double k) => Color.lerp(c, const Color(0xFF3A2250), k)!;

/// Warm market houses on both sides of the yard: 3D blocks with windows,
/// striped awnings, wooden shelves and the odd graffiti piece.
void _buildings(Canvas canvas, _View view, double run, Paint paint) {
  const segment = 4.5;
  const wall = _View.wallX;
  const depth = 5.0;
  final first = (run / segment).floor();
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0xFF2A1C3A);
  for (var n = first + 15; n >= first; n--) {
    final d0 = n * segment - run;
    for (final side in [-1.0, 1.0]) {
      final id = side < 0 ? n * 2 : n * 2 + 1;
      final length = segment * (0.7 + hash01(id, 1) * 0.3);
      final d1 = d0 + length;
      if (d1 < -0.6) continue;
      final height = 2.6 + hash01(id, 2) * 3.0;
      final color = _facades[(hash01(id, 3) * _facades.length).floor()];
      final x = side * wall;
      final xb = side * (wall + depth);
      // End face toward the camera, then the facade, then the roof.
      paint.color = _shade(color, 0.32);
      canvas.drawPath(
        view.quad(
          view.p(x, d0, 0),
          view.p(xb, d0, 0),
          view.p(xb, d0, height),
          view.p(x, d0, height),
        ),
        paint,
      );
      paint.color = color;
      final facade = view.side(x, d0, d1, 0, height);
      canvas.drawPath(facade, paint);
      paint.color = Color.lerp(color, const Color(0xFFFFFFFF), 0.35)!;
      canvas.drawPath(
        view.quad(
          view.p(x, d0, height),
          view.p(xb, d0, height),
          view.p(xb, d1, height),
          view.p(x, d1, height),
        ),
        paint,
      );
      // Roof trim.
      paint.color = _shade(color, 0.5);
      canvas.drawPath(view.side(x, d0, d1, height - 0.12, height), paint);
      // Windows with shutters.
      final rows = ((height - 1.0) / 0.95).floor();
      final cols = (length / 1.1).floor();
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          if (hash01(id, r * 7 + c, 4) < 0.2) continue;
          final a = d0 + 0.35 + c * 1.1;
          final b = a + 0.5;
          final h0 = 1.15 + r * 0.95;
          paint.color = const Color(0xFF4A2E63);
          canvas.drawPath(view.side(x, a, b, h0, h0 + 0.55), paint);
          paint.color = _shade(color, 0.18);
          canvas.drawPath(view.side(x, a - 0.12, a, h0, h0 + 0.55), paint);
          canvas.drawPath(view.side(x, b, b + 0.12, h0, h0 + 0.55), paint);
        }
      }
      // Striped awning sticking out over the street.
      if (hash01(id, 5) < 0.65) {
        final a = d0 + length * 0.15;
        final b = d0 + length * (0.55 + hash01(id, 6) * 0.35);
        final inward = x - side * 0.4;
        final stripes = 6;
        for (var k = 0; k < stripes; k++) {
          final sa = a + (b - a) * k / stripes;
          final sb = a + (b - a) * (k + 1) / stripes;
          paint.color = k.isEven
              ? _graffiti[(hash01(id, 7) * _graffiti.length).floor()]
              : const Color(0xFFFFF6E6);
          canvas.drawPath(
            view.quad(
              view.p(x, sa, 1.05),
              view.p(x, sb, 1.05),
              view.p(inward, sb, 0.82),
              view.p(inward, sa, 0.82),
            ),
            paint,
          );
        }
      }
      // A wooden market shelf at street level.
      if (hash01(id, 8) < 0.5) {
        final a = d0 + 0.4;
        final b = a + 1.3;
        final inward = x - side * 0.35;
        paint.color = const Color(0xFF9A6A3E);
        canvas.drawPath(
          view.quad(
            view.p(x, a, 0.42),
            view.p(x, b, 0.42),
            view.p(inward, b, 0.42),
            view.p(inward, a, 0.5),
          ),
          paint,
        );
        paint.color = const Color(0xFF6E4A28);
        canvas.drawPath(
          view.front(inward - 0.03, inward + 0.03, a, 0, 0.45),
          paint,
        );
        canvas.drawPath(
          view.front(inward - 0.03, inward + 0.03, b, 0, 0.45),
          paint,
        );
        // Pots of color powder on the shelf.
        for (var k = 0; k < 3; k++) {
          paint.color = _graffiti[(id + k) % _graffiti.length];
          canvas.drawCircle(
            view.p(x - side * 0.17, a + 0.25 + k * 0.4, 0.55),
            0.1 * view.laneWidth * view.f(a),
            paint,
          );
        }
      } else if (hash01(id, 9) < 0.6 && d0 < 30) {
        // Graffiti on the lower wall.
        final a = d0 + 0.4;
        final b = d0 + length * 0.8;
        final path = view.side(x, a, b, 0.15, 0.85);
        paint.color = _graffiti[(hash01(id, 10) * _graffiti.length).floor()];
        canvas.drawPath(path, paint);
        outline.strokeWidth = 3 * view.f(a);
        canvas.drawPath(path, outline);
        paint.color = _graffiti[(hash01(id, 11) * _graffiti.length).floor()];
        canvas.drawPath(view.side(x, a + 0.3, b - 0.3, 0.35, 0.6), paint);
      }
      outline.strokeWidth = 2 * view.f(d0);
      canvas.drawPath(facade, outline);
    }
  }
}

/// Strings of festival flags and fabric ribbons hung across the street.
void _bunting(Canvas canvas, _View view, double run, double time, Paint paint) {
  const gap = 7.0;
  const wall = _View.wallX;
  final first = (run / gap).floor();
  final line = Paint()
    ..style = PaintingStyle.stroke
    ..color = const Color(0xFF3A2A40);
  for (var n = first + 7; n >= first; n--) {
    final d = n * gap - run + 1.5;
    if (d < 0.2) continue;
    final h0 = 3.0 + hash01(n, 61) * 0.8;
    final h1 = 3.0 + hash01(n, 62) * 0.8;
    const steps = 14;
    final points = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final sag = 0.7 * math.sin(t * math.pi);
      points.add(view.p(-wall + 2 * wall * t, d, h0 + (h1 - h0) * t - sag));
    }
    line.strokeWidth = 2 * view.f(d);
    canvas.drawPoints(PointMode.polygon, points, line);
    final size = view.laneWidth * view.f(d) * 0.22;
    for (var i = 0; i < steps; i++) {
      final a = points[i];
      final b = points[i + 1];
      final mid = (a + b) / 2;
      final flutter = math.sin(time * 4 + i + n) * size * 0.12;
      paint.color = _graffiti[(i + n) % _graffiti.length];
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo(mid.dx + flutter, mid.dy + size)
          ..close(),
        paint,
      );
    }
    // Some strings also carry a long fabric ribbon.
    if (hash01(n, 63) < 0.45) {
      final ribbon = Path()..moveTo(points.first.dx, points.first.dy);
      for (final p in points) {
        ribbon.lineTo(p.dx, p.dy + size * 0.2);
      }
      for (final p in points.reversed) {
        final wave = math.sin(time * 2 + p.dx * 0.05) * size * 0.3;
        ribbon.lineTo(p.dx, p.dy + size * 1.4 + wave);
      }
      ribbon.close();
      paint.color =
          (n.isEven ? const Color(0xFFD94BE0) : const Color(0xFF9B59F0))
              .withValues(alpha: 0.75);
      canvas.drawPath(ribbon, paint);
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
    (Color(0xFFF2E2C2), Color(0xFFB0413E)),
    (Color(0xFFF2A33A), Color(0xFF2F5FB0)),
    (Color(0xFFE6D3A8), Color(0xFF2F8F6A)),
    (Color(0xFFE8574A), Color(0xFFF4E8CC)),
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
    paint.color = const Color(0xFF9AA3AE);
    canvas.drawPath(
      view.quad(
        view.p(x0, d0, height),
        view.p(x1, d0, height),
        view.p(x1, d1, height),
        view.p(x0, d1, height),
      ),
      paint,
    );
    paint.color = const Color(0xFF7C8590);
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
