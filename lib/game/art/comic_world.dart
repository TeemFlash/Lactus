import 'dart:math' as math;
import 'dart:ui';

import 'noise.dart';

const _ink = Color(0xFF0A0614);
const _magenta = Color(0xFFFF2E9A);
const _cyan = Color(0xFF22E6FF);
const _acid = Color(0xFFB6FF2E);
const _red = Color(0xFFFF3B3B);
const _yellow = Color(0xFFFFE14A);
const _neon = [_magenta, _cyan, _acid, _red, _yellow];

/// Comic Verse: a night street seen from below, with skyscrapers leaning to
/// a glowing vanishing point. Hand-inked outlines with a misregistered print,
/// halftone dots and hatching in the shadows, neon rim light, radial speed
/// lines, paint splatters, glitch slices and rough paper grain.
void paintComicWorld(
  Canvas canvas,
  Size size,
  double cameraPx,
  double unit,
  double time,
) {
  final w = size.width;
  final h = size.height;
  final frame = (time * 12).floor(); // Overlays step at 12 fps like print.
  final vp = Offset(w * 0.5, -h * 0.6);
  final paint = Paint();

  // Night sky: deep purple, with a sunset glow at the far end of the canyon.
  paint.shader = Gradient.linear(
    Offset.zero,
    Offset(0, h),
    const [Color(0xFF3A0F5E), Color(0xFF5A1670), Color(0xFF2A0F5A)],
    const [0, 0.45, 1],
  );
  canvas.drawRect(Offset.zero & size, paint);
  paint.shader = Gradient.radial(
    Offset(w * 0.5, 0),
    w * 0.7,
    const [Color(0xCCFF7A3D), Color(0x88FF2E9A), Color(0x00FF2E9A)],
    const [0, 0.35, 1],
  );
  canvas.drawRect(Offset.zero & size, paint);
  paint.shader = null;

  // A huge moon low in the canyon, printed off register.
  final moon = Offset(w * 0.5, h * 0.46 + (cameraPx * 0.05) % (h * 0.4));
  for (final (offset, color) in [
    (Offset(w * 0.012, 0), _cyan.withValues(alpha: 0.6)),
    (Offset(-w * 0.012, 0), _magenta.withValues(alpha: 0.6)),
    (Offset.zero, const Color(0xFFFFE3B8)),
  ]) {
    paint.color = color;
    canvas.drawCircle(moon + offset, w * 0.15, paint);
  }
  canvas.save();
  canvas.clipPath(
    Path()..addOval(Rect.fromCircle(center: moon, radius: w * 0.15)),
  );
  _halftone(canvas, size, paint);
  canvas.restore();

  _speedLines(canvas, size, vp, frame, paint);

  // Window rows scroll down as the camera climbs.
  final scroll = cameraPx / (unit * 2.2);
  // Left and right towers, back to front.
  for (final tower in [
    _Tower(-1, 0.13, 0.30, const Color(0xFF2A1D66), _magenta, 11),
    _Tower(1, 0.13, 0.30, const Color(0xFF1F2A70), _cyan, 12),
    _Tower(-1, -0.3, 0.12, const Color(0xFF1A1348), _cyan, 21),
    _Tower(1, -0.3, 0.12, const Color(0xFF141D4E), _magenta, 22),
  ]) {
    tower.paint(canvas, size, vp, scroll, time, frame, paint);
  }

  _splatters(canvas, size, vp, scroll, paint);
  _grain(canvas, size, frame, paint);
  _glitch(canvas, size, time, paint);
}

/// One skyscraper face seen from the street, leaning towards [vp]. [inner]
/// and [outer] are the face's edges at the bottom of the screen, as a
/// fraction of the width measured from its side of the screen.
class _Tower {
  const _Tower(
    this.side,
    this.outer,
    this.inner,
    this.color,
    this.rim,
    this.seed,
  );

  final double side;
  final double outer;
  final double inner;
  final Color color;
  final Color rim;
  final int seed;
  static const reach = 0.85; // How far up towards the vanishing point.

  Offset _edge(Size size, Offset vp, double fraction, double t) {
    final w = size.width;
    final x = side < 0 ? w * fraction : w * (1 - fraction);
    final bottom = Offset(x, size.height * 1.02);
    return Offset.lerp(bottom, vp, t * reach)!;
  }

  void paint(
    Canvas canvas,
    Size size,
    Offset vp,
    double scroll,
    double time,
    int frame,
    Paint paint,
  ) {
    final w = size.width;
    final out0 = _edge(size, vp, outer, 0);
    final in0 = _edge(size, vp, inner, 0);
    final out1 = _edge(size, vp, outer, 1);
    final in1 = _edge(size, vp, inner, 1);
    // The side wall beyond the outer edge, in deep shadow.
    final far = Offset(side < 0 ? -w * 0.4 : w * 1.4, size.height * 1.02);
    final farTop = Offset.lerp(far, vp, reach)!;
    final shadow = Path()
      ..moveTo(far.dx, far.dy)
      ..lineTo(out0.dx, out0.dy)
      ..lineTo(out1.dx, out1.dy)
      ..lineTo(farTop.dx, farTop.dy)
      ..close();
    paint.color = Color.lerp(color, _ink, 0.55)!;
    canvas.drawPath(shadow, paint);
    _hatch(canvas, shadow, size, paint);

    final face = Path()
      ..moveTo(out0.dx, out0.dy)
      ..lineTo(in0.dx, in0.dy)
      ..lineTo(in1.dx, in1.dy)
      ..lineTo(out1.dx, out1.dy)
      ..close();
    paint.color = color;
    canvas.drawPath(face, paint);

    // Windows on a perspective grid: rows bunch up towards the top.
    canvas.save();
    canvas.clipPath(face);
    const columns = 4;
    final rowShift = scroll % 1;
    final rowBase = scroll.floor();
    for (var r = -1; r < 26; r++) {
      final t0 = _rowT(r + rowShift);
      final t1 = _rowT(r + rowShift + 0.55);
      if (t0 > 1) break;
      for (var c = 0; c < columns; c++) {
        final u0 = (c + 0.3) / columns;
        final u1 = (c + 0.7) / columns;
        final quad = _cell(size, vp, u0, u1, t0, t1);
        final n = hash01(seed, (r - rowBase) * 13 + c, 3);
        final lit = n < 0.14;
        final flicker =
            lit && hash01(seed, (r - rowBase) * 13 + c, frame ~/ 6) < 0.05;
        paint.color = lit && !flicker
            ? _neon[(n * 40).floor() % _neon.length].withValues(alpha: 0.85)
            : Color.lerp(color, _ink, 0.3)!;
        canvas.drawPath(quad, paint);
      }
    }
    _halftone(canvas, size, paint);
    // Neon rim light down the inner edge.
    final rimPath = Path()
      ..moveTo(in0.dx, in0.dy)
      ..lineTo(in1.dx, in1.dy);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035
      ..color = rim.withValues(alpha: 0.55)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.012);
    canvas.drawPath(rimPath, paint);
    paint
      ..maskFilter = null
      ..strokeWidth = w * 0.01
      ..color = rim;
    canvas.drawPath(rimPath, paint);
    paint.style = PaintingStyle.fill;
    canvas.restore();

    // Inked outline, printed three times slightly off register.
    for (final (offset, color, width) in [
      (Offset(w * 0.008, 0), _cyan.withValues(alpha: 0.7), w * 0.012),
      (Offset(-w * 0.008, 0), _red.withValues(alpha: 0.7), w * 0.012),
      (Offset.zero, _ink, w * 0.014),
    ]) {
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width
        ..color = color;
      canvas.save();
      canvas.translate(offset.dx, offset.dy);
      canvas.drawPath(
        _wobbly([out0, in0, in1, out1, out0], frame ~/ 3, w),
        stroke,
      );
      canvas.restore();
    }
  }

  double _rowT(double r) => 1 - 1 / (1 + r * 0.16);

  Path _cell(Size size, Offset vp, double u0, double u1, double t0, double t1) {
    Offset at(double u, double t) {
      final fraction = outer + (inner - outer) * u;
      return _edge(size, vp, fraction, t);
    }

    final a = at(u0, t0);
    final b = at(u1, t0);
    final c = at(u1, t1);
    final d = at(u0, t1);
    return Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(c.dx, c.dy)
      ..lineTo(d.dx, d.dy)
      ..close();
  }
}

/// A hand-drawn line: each segment is split and nudged a little.
Path _wobbly(List<Offset> points, int seed, double w) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (var i = 1; i < points.length; i++) {
    final a = points[i - 1];
    final b = points[i];
    for (var s = 1; s <= 6; s++) {
      final p = Offset.lerp(a, b, s / 6)!;
      final jitter = s == 6
          ? 0.0
          : (hash01(seed, i * 7 + s, 71) - 0.5) * w * 0.006;
      path.lineTo(p.dx + jitter, p.dy + jitter);
    }
  }
  return path;
}

/// Magenta halftone dots that grow towards the bottom of the screen.
void _halftone(Canvas canvas, Size size, Paint paint) {
  final step = size.width / 34;
  var row = 0;
  for (var y = 0.0; y < size.height; y += step, row++) {
    final weight = (y / size.height).clamp(0.0, 1.0);
    final radius = step * (0.08 + 0.3 * weight * weight);
    paint.color = const Color(0xFFFF2E9A).withValues(alpha: 0.28);
    final shift = row.isEven ? 0.0 : step / 2;
    for (var x = shift; x < size.width; x += step) {
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }
}

/// Diagonal ink hatching inside a shadow shape.
void _hatch(Canvas canvas, Path shape, Size size, Paint paint) {
  canvas.save();
  canvas.clipPath(shape);
  final line = Paint()
    ..strokeWidth = size.width * 0.004
    ..color = _ink.withValues(alpha: 0.6);
  final gap = size.width * 0.022;
  for (var x = -size.height; x < size.width; x += gap) {
    canvas.drawLine(
      Offset(x, size.height),
      Offset(x + size.height * 0.6, 0),
      line,
    );
  }
  canvas.restore();
}

void _speedLines(Canvas canvas, Size size, Offset vp, int frame, Paint paint) {
  final line = Paint()..strokeCap = StrokeCap.round;
  final reach = size.height * 2.2;
  for (var i = 0; i < 30; i++) {
    final a = math.pi * (0.3 + 0.4 * hash01(i, frame ~/ 2, 81));
    final dir = Offset(math.cos(a), math.sin(a));
    final start = 0.55 + hash01(i, frame ~/ 2, 82) * 0.3;
    line
      ..strokeWidth = size.width * (0.002 + hash01(i, 83) * 0.004)
      ..color = (i % 3 == 0 ? _cyan : const Color(0xFFFFFFFF)).withValues(
        alpha: 0.18,
      );
    canvas.drawLine(
      vp + dir * reach * start,
      vp + dir * reach * (start + 0.35),
      line,
    );
  }
}

/// Neon paint splashes with drips, stuck to the towers.
void _splatters(
  Canvas canvas,
  Size size,
  Offset vp,
  double scroll,
  Paint paint,
) {
  final w = size.width;
  final h = size.height;
  final first = scroll.floor() - 1;
  for (var k = first; k < first + 5; k++) {
    if (hash01(k, 91) < 0.35) continue;
    final y = h - (k - scroll) * h * 0.32;
    final left = hash01(k, 92) < 0.5;
    final x = left
        ? w * (0.04 + hash01(k, 93) * 0.22)
        : w * (0.74 + hash01(k, 93) * 0.22);
    final color = _neon[(hash01(k, 94) * _neon.length).floor()];
    final r = w * (0.035 + hash01(k, 95) * 0.04);
    paint.color = color.withValues(alpha: 0.9);
    canvas.drawCircle(Offset(x, y), r, paint);
    for (var s = 0; s < 9; s++) {
      final a = hash01(k, s, 96) * math.pi * 2;
      final d = r * (0.9 + hash01(k, s, 97) * 1.2);
      canvas.drawCircle(
        Offset(x, y) + Offset(math.cos(a), math.sin(a)) * d,
        r * (0.12 + hash01(k, s, 98) * 0.3),
        paint,
      );
    }
    for (var s = 0; s < 3; s++) {
      final dx = (hash01(k, s, 99) - 0.5) * r * 1.4;
      final length = r * (1 + hash01(k, s, 100) * 2.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + dx - r * 0.08, y, r * 0.16, length),
          Radius.circular(r * 0.08),
        ),
        paint,
      );
      canvas.drawCircle(Offset(x + dx, y + length), r * 0.12, paint);
    }
  }
}

void _grain(Canvas canvas, Size size, int frame, Paint paint) {
  final dot = size.width / 180;
  for (var i = 0; i < 160; i++) {
    final x = hash01(i, frame ~/ 2, 101) * size.width;
    final y = hash01(i, frame ~/ 2, 102) * size.height;
    paint.color = i.isEven ? const Color(0x14FFFFFF) : const Color(0x22000000);
    canvas.drawRect(Rect.fromLTWH(x, y, dot, dot), paint);
  }
  // Worn paper edges.
  paint.shader = Gradient.radial(
    Offset(size.width / 2, size.height / 2),
    size.height * 0.75,
    const [Color(0x00000000), Color(0x55000000)],
    const [0.6, 1],
  );
  canvas.drawRect(Offset.zero & size, paint);
  paint.shader = null;
}

/// Every couple of seconds the page glitches for a few frames.
void _glitch(Canvas canvas, Size size, double time, Paint paint) {
  final phase = time % 2.6;
  if (phase > 0.2) return;
  final burst = (time / 2.6).floor();
  final step = (phase * 30).floor();
  for (var i = 0; i < 6; i++) {
    final y = hash01(burst, i, step + 110) * size.height;
    final bh = size.height * (0.01 + hash01(burst, i, 111) * 0.03);
    final shift = (hash01(burst, i, step + 112) - 0.5) * size.width * 0.15;
    paint.color = (i.isEven ? _magenta : _cyan).withValues(alpha: 0.45);
    canvas.drawRect(Rect.fromLTWH(shift, y, size.width, bh), paint);
    paint.color = _ink.withValues(alpha: 0.5);
    canvas.drawRect(
      Rect.fromLTWH(-shift, y + bh, size.width * 0.6, bh * 0.4),
      paint,
    );
  }
}
