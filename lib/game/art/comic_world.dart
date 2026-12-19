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

/// Comic Verse: climbing a neon canyon at night. Two skyscraper walls with
/// windows, fire escapes, ledges and billboards are locked to the world, so
/// every island carries the player visibly higher; the street with traffic
/// drops away below and a far skyline drifts slowly. On top: hand-inked,
/// misregistered outlines, halftone, hatching, neon rim light, upward speed
/// lines, paint splatters, paper grain and glitch slices.
void paintComicWorld(
  Canvas canvas,
  Size size,
  double cameraPx,
  double unit,
  double time,
) {
  final view = _Climb(size, cameraPx, unit, time);
  final paint = Paint();
  _sky(canvas, view, paint);
  _farCity(canvas, view, paint);
  _street(canvas, view, paint);
  _speedLines(canvas, view);
  for (final side in [-1, 1]) {
    _wall(canvas, view, side, paint);
  }
  _grain(canvas, view, paint);
  _glitch(canvas, view, paint);
}

/// Screen mapping for world-locked decorations.
class _Climb {
  _Climb(this.size, this.cameraPx, this.unit, this.time)
    : frame = (time * 12).floor();

  final Size size;
  final double cameraPx;
  final double unit;
  final double time;
  final int frame; // Overlays step at 12 fps like print.

  double get w => size.width;
  double get h => size.height;
  double get camera => cameraPx / unit;

  /// Screen y of world height [wy] at parallax [k] (1 = locked to the world).
  double y(double wy, [double k = 1]) => h - (wy - camera * k) * unit;

  /// The world heights that are on screen at parallax [k].
  (double, double) visible([double k = 1]) =>
      (camera * k - 1, camera * k + h / unit + 1);
}

void _sky(Canvas canvas, _Climb v, Paint paint) {
  // The higher you climb, the deeper the night above.
  final lift = (v.camera / 120).clamp(0.0, 1.0);
  paint.shader = Gradient.linear(
    Offset.zero,
    Offset(0, v.h),
    [
      Color.lerp(const Color(0xFF3A0F5E), const Color(0xFF14082E), lift)!,
      const Color(0xFF5A1670),
      Color.lerp(const Color(0xFFB0306A), const Color(0xFF3A1460), lift)!,
    ],
    const [0, 0.55, 1],
  );
  canvas.drawRect(Offset.zero & v.size, paint);
  paint.shader = null;
  // A huge moon, printed off register, rising slowly.
  final moon = Offset(
    v.w * 0.62,
    v.h * 0.3 + (v.cameraPx * 0.04) % (v.h * 0.5),
  );
  final r = v.w * 0.17;
  for (final (offset, color) in [
    (Offset(v.w * 0.012, 0), _cyan.withValues(alpha: 0.55)),
    (Offset(-v.w * 0.012, 0), _magenta.withValues(alpha: 0.55)),
    (Offset.zero, const Color(0xFFFFE3B8)),
  ]) {
    paint.color = color;
    canvas.drawCircle(moon + offset, r, paint);
  }
  canvas.save();
  canvas.clipPath(Path()..addOval(Rect.fromCircle(center: moon, radius: r)));
  _halftone(canvas, v.size, paint, const Color(0x44FF2E9A));
  canvas.restore();
}

/// Distant towers between the walls, moving at a third of the climb.
void _farCity(Canvas canvas, _Climb v, Paint paint) {
  const k = 0.3;
  final (low, high) = v.visible(k);
  const block = 6.0;
  for (var n = (low / block).floor() - 1; n <= (high / block).ceil(); n++) {
    if (n < 0) continue;
    for (var i = 0; i < 4; i++) {
      final x = v.w * (0.22 + 0.14 * i + hash01(n, i, 1) * 0.05);
      final bw = v.w * (0.08 + hash01(n, i, 2) * 0.06);
      final top = v.y(n * block + hash01(n, i, 3) * block, k);
      final bottom = v.y(n * block - block * 0.2, k);
      paint.color = Color.lerp(
        const Color(0xFF2A1460),
        const Color(0xFF3E1B78),
        hash01(n, i, 4),
      )!;
      canvas.drawRect(Rect.fromLTRB(x, top, x + bw, bottom), paint);
      paint.color = const Color(0x55FF2E9A);
      canvas.drawRect(
        Rect.fromLTRB(x + bw - v.w * 0.006, top, x + bw, bottom),
        paint,
      );
      paint.color = const Color(0x6622E6FF);
      for (var wy = top + v.w * 0.03; wy < bottom; wy += v.w * 0.045) {
        if (hash01(n, i, wy.floor()) < 0.4) {
          canvas.drawRect(
            Rect.fromLTWH(x + bw * 0.3, wy, bw * 0.2, v.w * 0.012),
            paint,
          );
        }
      }
    }
  }
}

/// The street at the bottom of the climb: asphalt, a traffic light and
/// streaks of car lights. It drops away as soon as the camera rises.
void _street(Canvas canvas, _Climb v, Paint paint) {
  final top = v.y(1.2);
  if (top > v.h) return;
  paint.color = const Color(0xFF120A26);
  canvas.drawRect(Rect.fromLTRB(0, top, v.w, v.h + 2), paint);
  for (var i = 0; i < 8; i++) {
    final lane = top + (v.h - top) * (0.25 + 0.12 * (i % 4));
    final speed = (i.isEven ? 1 : -1) * v.w * (0.5 + hash01(i, 11) * 0.6);
    final x = (hash01(i, 12) * v.w + v.time * speed) % (v.w * 1.4) - v.w * 0.2;
    paint.color = i.isEven ? const Color(0xCCFF3B3B) : const Color(0xCCFFF3C0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, lane, v.w * 0.22, v.w * 0.008),
        Radius.circular(v.w * 0.004),
      ),
      paint,
    );
  }
  paint.color = _ink;
  canvas.drawRect(Rect.fromLTWH(0, top, v.w, v.w * 0.02), paint);
  paint.color = _magenta;
  canvas.drawRect(Rect.fromLTWH(0, top, v.w, v.w * 0.006), paint);
  final pole = Rect.fromLTWH(
    v.w * 0.62,
    top - v.unit * 2.2,
    v.w * 0.012,
    v.unit * 2.2,
  );
  paint.color = _ink;
  canvas.drawRect(pole, paint);
  final box = Rect.fromLTWH(
    pole.left - v.w * 0.02,
    pole.top,
    v.w * 0.052,
    v.w * 0.13,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(box, Radius.circular(v.w * 0.01)),
    paint,
  );
  final phase = (v.time / 2).floor() % 3;
  for (var i = 0; i < 3; i++) {
    paint.color = [
      _red,
      _yellow,
      _acid,
    ][i].withValues(alpha: i == phase ? 1 : 0.2);
    canvas.drawCircle(
      Offset(box.center.dx, box.top + box.height * (0.2 + 0.3 * i)),
      v.w * 0.013,
      paint,
    );
  }
}

/// Vertical streaks tied to the climb: they rush down whenever you rise.
void _speedLines(Canvas canvas, _Climb v) {
  final line = Paint()..strokeCap = StrokeCap.round;
  final run = v.cameraPx * 1.6;
  for (var i = 0; i < 16; i++) {
    final length = v.h * (0.15 + hash01(i, 21) * 0.25);
    final span = v.h + length;
    final y = (hash01(i, 22) * span + run) % span - length;
    final x = v.w * (0.25 + hash01(i, 23) * 0.5);
    line
      ..strokeWidth = v.w * (0.002 + hash01(i, 24) * 0.004)
      ..color = (i % 3 == 0 ? _cyan : const Color(0xFFFFFFFF)).withValues(
        alpha: 0.14,
      );
    canvas.drawLine(Offset(x, y), Offset(x, y + length), line);
  }
}

/// One skyscraper wall: a front face seen straight on and a narrow side face
/// turning towards the middle, in hatched shadow with a neon rim.
void _wall(Canvas canvas, _Climb v, int side, Paint paint) {
  final w = v.w;
  final h = v.h;
  final face = side < 0
      ? Rect.fromLTRB(0, 0, w * 0.17, h)
      : Rect.fromLTRB(w * 0.83, 0, w, h);
  final inner = side < 0 ? face.right : face.left;
  final depth = w * 0.06 * -side; // Towards the middle.
  final sideFace = Path()
    ..moveTo(inner, 0)
    ..lineTo(inner + depth, 0)
    ..lineTo(inner + depth * 0.7, h)
    ..lineTo(inner, h)
    ..close();
  final color = side < 0 ? const Color(0xFF2A1D66) : const Color(0xFF1F2A70);
  final rim = side < 0 ? _magenta : _cyan;

  paint.color = color;
  canvas.drawRect(face, paint);
  paint.color = Color.lerp(color, _ink, 0.55)!;
  canvas.drawPath(sideFace, paint);
  _hatch(canvas, sideFace, v.size);

  // World-locked windows and ledges on the front face.
  final (low, high) = v.visible();
  canvas.save();
  canvas.clipRect(face);
  for (var r = low.floor(); r <= high.ceil(); r++) {
    if (r < 2) continue;
    final top = v.y(r + 0.75);
    final bottom = v.y(r + 0.2);
    for (var c = 0; c < 3; c++) {
      final x0 = face.left + face.width * (0.12 + c * 0.3);
      final n = hash01(r, c + side * 10, 31);
      final lit = n < 0.18;
      final flicker = lit && hash01(r, c, v.frame ~/ 6) < 0.05;
      paint.color = lit && !flicker
          ? _neon[(n * 50).floor() % _neon.length].withValues(alpha: 0.85)
          : Color.lerp(color, _ink, 0.35)!;
      canvas.drawRect(
        Rect.fromLTRB(x0, top, x0 + face.width * 0.18, bottom),
        paint,
      );
    }
    if (r % 6 == 0) {
      paint.color = _ink;
      canvas.drawRect(
        Rect.fromLTRB(face.left, v.y(r + 0.12), face.right, v.y(r.toDouble())),
        paint,
      );
      paint.color = rim.withValues(alpha: 0.8);
      canvas.drawRect(
        Rect.fromLTRB(face.left, v.y(r + 0.12), face.right, v.y(r + 0.1)),
        paint,
      );
    }
  }
  _halftone(canvas, v.size, paint, const Color(0x40FF2E9A));
  canvas.restore();

  // Fixtures sticking out into the canyon, also locked to the world.
  const step = 3.0;
  final edge = inner + depth * 0.8;
  final out = -side.toDouble();
  for (var k = (low / step).floor() - 1; k <= (high / step).ceil(); k++) {
    if (k < 1) continue;
    final kind = hash01(k, side, 41);
    final base = k * step + hash01(k, side, 42);
    if (kind < 0.45) {
      _fireEscape(canvas, v, edge, out, base, paint);
    } else if (kind < 0.7) {
      _billboard(canvas, v, edge, out, base, k * 2 + side, paint);
    } else if (kind < 0.85) {
      _acUnit(canvas, v, edge, out, base, paint);
    } else {
      _splatter(canvas, v, face.center.dx, v.y(base + 1), k * 2 + side, paint);
    }
  }

  // Neon rim down the inner edge, then the inked outline in three plates.
  final rimFrom = Offset(inner + depth, 0);
  final rimTo = Offset(inner + depth * 0.7, h);
  paint
    ..style = PaintingStyle.stroke
    ..strokeWidth = w * 0.03
    ..color = rim.withValues(alpha: 0.5)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.012);
  canvas.drawLine(rimFrom, rimTo, paint);
  paint
    ..maskFilter = null
    ..strokeWidth = w * 0.008
    ..color = rim;
  canvas.drawLine(rimFrom, rimTo, paint);
  paint.style = PaintingStyle.fill;
  for (final (offset, ink, width) in [
    (Offset(w * 0.007, 0), _cyan.withValues(alpha: 0.7), w * 0.011),
    (Offset(-w * 0.007, 0), _red.withValues(alpha: 0.7), w * 0.011),
    (Offset.zero, _ink, w * 0.013),
  ]) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = ink;
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.drawPath(
      _wobbly([Offset(inner, -10), Offset(inner, h + 10)], v.frame ~/ 3, w),
      stroke,
    );
    canvas.drawPath(
      _wobbly(
        [rimFrom - const Offset(0, 10), rimTo + const Offset(0, 10)],
        v.frame ~/ 3 + 1,
        w,
      ),
      stroke,
    );
    canvas.restore();
  }
}

Paint _inkStroke(_Climb v, [double k = 0.008]) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..strokeWidth = v.w * k
  ..color = _ink;

/// A metal balcony with railing and a ladder, sticking out by [out]
/// (+1 to the right, -1 to the left) from screen x [from].
void _fireEscape(
  Canvas canvas,
  _Climb v,
  double from,
  double out,
  double base,
  Paint paint,
) {
  final reach = v.w * 0.1 * out;
  final ink = _inkStroke(v);
  final thin = _inkStroke(v, 0.004);
  final glow = Paint()
    ..strokeWidth = v.w * 0.003
    ..color = _cyan.withValues(alpha: 0.8);
  for (var level = 0; level < 2; level++) {
    final y = v.y(base + level * 1.4);
    if (y < -v.h * 0.1 || y > v.h * 1.1) continue;
    final railTop = y - v.unit * 0.45;
    paint.color = const Color(0xFF151030);
    canvas.drawRect(
      Rect.fromLTRB(
        math.min(from, from + reach),
        y - v.w * 0.008,
        math.max(from, from + reach),
        y + v.w * 0.008,
      ),
      paint,
    );
    canvas.drawLine(Offset(from, y), Offset(from + reach, y), ink);
    canvas.drawLine(Offset(from, railTop), Offset(from + reach, railTop), ink);
    for (var i = 0; i <= 4; i++) {
      final x = from + reach * i / 4;
      canvas.drawLine(Offset(x, y), Offset(x, railTop), thin);
    }
    if (level == 0) {
      final top = v.y(base + 1.4);
      canvas.drawLine(
        Offset(from + reach * 0.25, y),
        Offset(from + reach * 0.85, top),
        ink,
      );
    }
    canvas.drawLine(
      Offset(from, railTop - v.w * 0.004),
      Offset(from + reach, railTop - v.w * 0.004),
      glow,
    );
  }
}

/// A glowing billboard with abstract shapes, no lettering.
void _billboard(
  Canvas canvas,
  _Climb v,
  double from,
  double out,
  double base,
  int seed,
  Paint paint,
) {
  final width = v.w * 0.13;
  final x0 = out > 0 ? from : from - width;
  final top = v.y(base + 1.6);
  final bottom = v.y(base + 0.4);
  if (bottom < 0 || top > v.h) return;
  final rect = Rect.fromLTRB(x0, top, x0 + width, bottom);
  final color = _neon[(hash01(seed, 51) * _neon.length).floor()];
  final on = hash01(seed, v.frame ~/ 4, 52) > 0.06;
  paint
    ..color = color.withValues(alpha: on ? 0.5 : 0.15)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, v.w * 0.03);
  canvas.drawRect(rect.inflate(v.w * 0.01), paint);
  paint
    ..maskFilter = null
    ..color = Color.lerp(color, _ink, on ? 0.65 : 0.85)!;
  canvas.drawRect(rect, paint);
  final shape = color.withValues(alpha: on ? 1 : 0.4);
  paint.color = shape;
  canvas.drawCircle(
    rect.center - Offset(rect.width * 0.18, 0),
    rect.height * 0.22,
    paint,
  );
  final zig = Path()
    ..moveTo(rect.left + rect.width * 0.5, rect.bottom - rect.height * 0.3);
  for (var i = 1; i <= 4; i++) {
    zig.lineTo(
      rect.left + rect.width * (0.5 + i * 0.1),
      rect.bottom - rect.height * (i.isEven ? 0.3 : 0.65),
    );
  }
  canvas.drawPath(
    zig,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = v.w * 0.008
      ..color = shape,
  );
  canvas.drawRect(rect, _inkStroke(v, 0.01));
}

void _acUnit(
  Canvas canvas,
  _Climb v,
  double from,
  double out,
  double base,
  Paint paint,
) {
  final width = v.w * 0.06;
  final x0 = out > 0 ? from : from - width;
  final rect = Rect.fromLTWH(x0, v.y(base + 0.6), width, v.unit * 0.45);
  paint.color = const Color(0xFF6E6A9A);
  canvas.drawRect(rect, paint);
  paint.color = const Color(0xFF3A3466);
  for (var i = 1; i < 4; i++) {
    canvas.drawRect(
      Rect.fromLTWH(
        rect.left,
        rect.top + rect.height * i / 4,
        rect.width,
        v.w * 0.003,
      ),
      paint,
    );
  }
  canvas.drawRect(rect, _inkStroke(v));
  // A drip of condensed water.
  final drip = (v.time * 0.8 + base) % 1;
  paint.color = _cyan.withValues(alpha: 1 - drip);
  canvas.drawCircle(
    Offset(rect.center.dx, rect.bottom + drip * v.unit * 1.2),
    v.w * 0.005,
    paint,
  );
}

void _splatter(
  Canvas canvas,
  _Climb v,
  double x,
  double y,
  int k,
  Paint paint,
) {
  final r = v.w * (0.03 + hash01(k, 61) * 0.03);
  paint.color = _neon[(hash01(k, 62) * _neon.length).floor()].withValues(
    alpha: 0.9,
  );
  canvas.drawCircle(Offset(x, y), r, paint);
  for (var s = 0; s < 8; s++) {
    final a = hash01(k, s, 63) * math.pi * 2;
    final d = r * (0.9 + hash01(k, s, 64) * 1.2);
    canvas.drawCircle(
      Offset(x, y) + Offset(math.cos(a), math.sin(a)) * d,
      r * (0.12 + hash01(k, s, 65) * 0.3),
      paint,
    );
  }
  for (var s = 0; s < 3; s++) {
    final dx = (hash01(k, s, 66) - 0.5) * r * 1.4;
    final length = r * (1 + hash01(k, s, 67) * 2.5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + dx - r * 0.08, y, r * 0.16, length),
        Radius.circular(r * 0.08),
      ),
      paint,
    );
  }
}

/// A hand-drawn line: each segment is split and nudged a little.
Path _wobbly(List<Offset> points, int seed, double w) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (var i = 1; i < points.length; i++) {
    final a = points[i - 1];
    final b = points[i];
    for (var s = 1; s <= 10; s++) {
      final p = Offset.lerp(a, b, s / 10)!;
      final jitter = s == 10
          ? 0.0
          : (hash01(seed, i * 11 + s, 71) - 0.5) * w * 0.008;
      path.lineTo(p.dx + jitter, p.dy);
    }
  }
  return path;
}

/// Halftone dots that grow towards the bottom of the screen.
void _halftone(Canvas canvas, Size size, Paint paint, Color color) {
  final step = size.width / 34;
  var row = 0;
  paint.color = color;
  for (var y = 0.0; y < size.height; y += step, row++) {
    final weight = (y / size.height).clamp(0.0, 1.0);
    final radius = step * (0.08 + 0.3 * weight * weight);
    final shift = row.isEven ? 0.0 : step / 2;
    for (var x = shift; x < size.width; x += step) {
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }
}

/// Diagonal ink hatching inside a shadow shape.
void _hatch(Canvas canvas, Path shape, Size size) {
  canvas.save();
  canvas.clipPath(shape);
  final line = Paint()
    ..strokeWidth = size.width * 0.004
    ..color = _ink.withValues(alpha: 0.6);
  final gap = size.width * 0.02;
  for (var x = -size.height; x < size.width; x += gap) {
    canvas.drawLine(
      Offset(x, size.height),
      Offset(x + size.height * 0.6, 0),
      line,
    );
  }
  canvas.restore();
}

void _grain(Canvas canvas, _Climb v, Paint paint) {
  final dot = v.w / 180;
  for (var i = 0; i < 160; i++) {
    final x = hash01(i, v.frame ~/ 2, 101) * v.w;
    final y = hash01(i, v.frame ~/ 2, 102) * v.h;
    paint.color = i.isEven ? const Color(0x14FFFFFF) : const Color(0x22000000);
    canvas.drawRect(Rect.fromLTWH(x, y, dot, dot), paint);
  }
  paint.shader = Gradient.radial(
    Offset(v.w / 2, v.h / 2),
    v.h * 0.75,
    const [Color(0x00000000), Color(0x55000000)],
    const [0.6, 1],
  );
  canvas.drawRect(Offset.zero & v.size, paint);
  paint.shader = null;
}

/// Every couple of seconds the page glitches for a few frames.
void _glitch(Canvas canvas, _Climb v, Paint paint) {
  final phase = v.time % 2.6;
  if (phase > 0.2) return;
  final burst = (v.time / 2.6).floor();
  final step = (phase * 30).floor();
  for (var i = 0; i < 6; i++) {
    final y = hash01(burst, i, step + 110) * v.h;
    final bh = v.h * (0.01 + hash01(burst, i, 111) * 0.03);
    final shift = (hash01(burst, i, step + 112) - 0.5) * v.w * 0.15;
    paint.color = (i.isEven ? _magenta : _cyan).withValues(alpha: 0.45);
    canvas.drawRect(Rect.fromLTWH(shift, y, v.w, bh), paint);
    paint.color = _ink.withValues(alpha: 0.5);
    canvas.drawRect(Rect.fromLTWH(-shift, y + bh, v.w * 0.6, bh * 0.4), paint);
  }
}
