import 'dart:math' as math;
import 'dart:ui';

import 'noise.dart';

/// An animated green swirl portal: a wobbling, glowing disc with spiral arms
/// turning inwards and sparks flying off its rim. Works in any units: every
/// size is relative to [radius].
void paintVortex(
  Canvas canvas,
  Offset center,
  double radius,
  double time, {
  int seed = 0,
}) {
  if (radius <= 0) return;
  final r = radius;
  final paint = Paint();
  // Outer glow.
  paint
    ..color = const Color(0x7046FF3C)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.35);
  canvas.drawCircle(center, r * 1.2, paint);
  paint.maskFilter = null;

  // The rim wobbles like liquid.
  Path wobble(double scale, double phase) {
    final path = Path();
    const steps = 48;
    for (var i = 0; i <= steps; i++) {
      final a = i / steps * math.pi * 2;
      final k =
          1 +
          0.06 * math.sin(a * 5 + time * 3.1 + phase) +
          0.035 * math.sin(a * 9 - time * 4.3 + phase * 2) +
          0.02 * math.sin(a * 14 + time * 6.0);
      final p = center + Offset(math.cos(a), math.sin(a)) * (r * scale * k);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  final body = wobble(1, 0);
  paint.shader = Gradient.radial(
    center,
    r * 1.05,
    const [
      Color(0xFFF2FFC8),
      Color(0xFFB6F55A),
      Color(0xFF5FD13A),
      Color(0xFF2C8F22),
      Color(0xFF1C6A17),
    ],
    const [0, 0.22, 0.55, 0.85, 1],
  );
  canvas.drawPath(body, paint);
  paint.shader = null;

  // Spiral arms rotating inwards.
  canvas.save();
  canvas.clipPath(body);
  final arm = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  const arms = 6;
  for (var i = 0; i < arms; i++) {
    final path = Path();
    final base = i * math.pi * 2 / arms - time * 2.6;
    for (var s = 0; s <= 28; s++) {
      final t = s / 28;
      final a = base + t * math.pi * 2.4;
      final d = r * (1.05 - t * 0.95);
      final p = center + Offset(math.cos(a), math.sin(a)) * d;
      if (s == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    arm
      ..strokeWidth = r * (i.isEven ? 0.13 : 0.08)
      ..color = i.isEven ? const Color(0x88216E1A) : const Color(0x99E8FFB0);
    canvas.drawPath(path, arm);
  }
  // Bright eye that pulses.
  paint
    ..color = const Color(0xCCFAFFE6)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.12);
  canvas.drawCircle(center, r * (0.16 + 0.03 * math.sin(time * 6)), paint);
  paint.maskFilter = null;
  canvas.restore();

  // Glowing edge.
  final edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = r * 0.07
    ..color = const Color(0xFFD8FF8A);
  canvas.drawPath(wobble(0.98, 1.3), edge);
  edge
    ..strokeWidth = r * 0.03
    ..color = const Color(0xFF2E9E1E);
  canvas.drawPath(wobble(1.04, 2.1), edge);

  // Sparks spin off the rim and fade.
  for (var i = 0; i < 10; i++) {
    final life = (time * 0.9 + hash01(seed, i, 91)) % 1;
    final a = hash01(seed, i, 92) * math.pi * 2 - time * 1.4 + life * 0.8;
    final d = r * (1.0 + life * 0.45);
    paint.color = Color.fromARGB((220 * (1 - life)).round(), 200, 255, 120);
    canvas.drawCircle(
      center + Offset(math.cos(a), math.sin(a)) * d,
      r * 0.05 * (1 - life * 0.6),
      paint,
    );
  }
}
