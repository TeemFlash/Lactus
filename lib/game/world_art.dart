import 'dart:math' as math;
import 'dart:ui';

import '../config/game_config.dart';
import '../game_core/worlds.dart';

/// Colors used to draw hoops, aim dots and portals in one world.
class WorldPalette {
  const WorldPalette({
    required this.rim,
    required this.rimBack,
    required this.net,
    required this.ghost,
    required this.dot,
    this.outline,
  });

  final Color rim;
  final Color rimBack;
  final Color net;
  final Color ghost;
  final Color dot;

  /// An ink line drawn under the rim and net, for the comic world.
  final Color? outline;
}

const homePalette = WorldPalette(
  rim: Color(GameConfig.rimColor),
  rimBack: Color(GameConfig.rimBackColor),
  net: Color(GameConfig.netColor),
  ghost: Color(GameConfig.ghostColor),
  dot: Color(GameConfig.textColor),
);

const homeNightPalette = WorldPalette(
  rim: Color(GameConfig.rimColor),
  rimBack: Color(GameConfig.rimBackColor),
  net: Color(GameConfig.netColor),
  ghost: Color(GameConfig.ghostColor),
  dot: Color(0xFFFFFFFF),
);

const worldPalettes = {
  WorldId.pixel: WorldPalette(
    rim: Color(0xFFE8A33A),
    rimBack: Color(0xFF9C5A22),
    net: Color(0xFFF2F2E6),
    ghost: Color(0xFF7A7FA8),
    dot: Color(0xFFFFF27A),
  ),
  WorldId.rails: WorldPalette(
    rim: Color(0xFFFF4FA0),
    rimBack: Color(0xFFC2307A),
    net: Color(0xFFFFFFFF),
    ghost: Color(0xFFB9C7D6),
    dot: Color(0xFFFFD21F),
  ),
  WorldId.comic: WorldPalette(
    rim: Color(0xFFE8322A),
    rimBack: Color(0xFFB0241E),
    net: Color(0xFFF4EBD6),
    ghost: Color(0xFF9A93A8),
    dot: Color(0xFFE8322A),
    outline: Color(0xFF111111),
  ),
};

// Comic and pixel tones shared by backgrounds, portals and transitions.
const _ink = Color(0xFF111111);
const _paper = Color(0xFFF4EBD6);
const _comicRed = Color(0xFFE8322A);
const _comicBlue = Color(0xFF1F4FD8);
const _comicYellow = Color(0xFFFFD83A);
const _magenta = Color(0xFFFF3EA5);
const _cyan = Color(0xFF22E6FF);
const _nightInk = Color(0xFF1B1F4A);

/// Deterministic noise in [0, 1) for decorations that must not flicker.
double hash01(int a, [int b = 0, int c = 0]) {
  var h = a * 374761393 + b * 668265263 + c * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFFFF) / 0x1000000;
}

/// Paints a world's backdrop in screen pixels. [camera] is the camera's
/// bottom edge in world units and [unit] the number of pixels per unit.
void paintWorldBackground(
  Canvas canvas,
  Size size,
  WorldId world, {
  required double camera,
  required double unit,
  required double time,
}) {
  switch (world) {
    case WorldId.home:
      return;
    case WorldId.pixel:
      _pixelBackground(canvas, size, camera * unit, unit, time);
    case WorldId.rails:
      _railsBackground(canvas, size, camera * unit, unit, time);
    case WorldId.comic:
      _comicBackground(canvas, size, camera * unit, unit, time);
  }
}

// ---------------------------------------------------------------------------
// Pixel Lands: a 16-bit dusk with stars, blocky hills and floating islands.

void _pixelBackground(
  Canvas canvas,
  Size size,
  double cameraPx,
  double unit,
  double time,
) {
  final w = size.width;
  final h = size.height;
  const bands = [
    Color(0xFF14163A),
    Color(0xFF1F2457),
    Color(0xFF2E3577),
    Color(0xFF47468F),
    Color(0xFF6E559E),
    Color(0xFFB0679A),
    Color(0xFFE88A6A),
  ];
  final band = h / bands.length;
  final paint = Paint();
  for (var i = 0; i < bands.length; i++) {
    paint.color = bands[i];
    canvas.drawRect(Rect.fromLTWH(0, i * band, w, band + 1), paint);
  }
  // Stars drift slowly and twinkle in steps.
  final block = unit * 0.25;
  final starShift = cameraPx * 0.08;
  for (var i = 0; i < 46; i++) {
    final x = hash01(i, 1) * w;
    final y = (hash01(i, 2) * h * 1.6 + starShift) % (h * 1.6) - h * 0.3;
    final twinkle = ((time * 2 + hash01(i, 3) * 4).floor() % 4) == 0;
    paint.color = Color(twinkle ? 0xFFFFF6C8 : 0xBBFFFFFF);
    final s = twinkle ? block : block * 0.6;
    canvas.drawRect(Rect.fromLTWH(x, y, s, s), paint);
  }
  // Moon.
  final moonY = h * 0.18 + cameraPx * 0.05;
  if (moonY < h + block * 8) {
    paint.color = const Color(0xFFF6EFC4);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.72, moonY, block * 6, block * 6),
      paint,
    );
    paint.color = const Color(0xFFD9CF98);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.72 + block, moonY + block * 2, block, block),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.72 + block * 3.5, moonY + block * 4, block, block),
      paint,
    );
  }
  // Far hills: stepped columns.
  final farBase = h + cameraPx * 0.25;
  paint.color = const Color(0xFF3A2F6B);
  final column = block * 2;
  for (var x = 0.0; x < w; x += column) {
    final i = (x / column).floor();
    final height =
        (3 + 2 * math.sin(i * 0.55) + 1.5 * math.sin(i * 1.7 + 1)).round() *
        column;
    canvas.drawRect(
      Rect.fromLTWH(x, farBase - height - h * 0.18, column, height + h),
      paint,
    );
  }
  // Ground with grass, dirt and a few trees, scrolling away as we climb.
  final groundTop = h * 0.86 + cameraPx * 0.55;
  if (groundTop < h) {
    for (var x = 0.0; x < w; x += column) {
      final i = (x / column).floor();
      final bump = (math.sin(i * 0.8) * 1.2).round() * column * 0.5;
      paint.color = const Color(0xFF6B3F22);
      canvas.drawRect(Rect.fromLTWH(x, groundTop - bump, column, h), paint);
      paint.color = const Color(0xFF4B2A16);
      for (var row = 1; row < 6; row++) {
        if (hash01(i, row) < 0.35) {
          canvas.drawRect(
            Rect.fromLTWH(
              x,
              groundTop - bump + row * column,
              column * 0.5,
              column * 0.5,
            ),
            paint,
          );
        }
      }
      paint.color = const Color(0xFF3FAF45);
      canvas.drawRect(
        Rect.fromLTWH(x, groundTop - bump, column, column * 0.6),
        paint,
      );
      if (i % 7 == 3) _pixelTree(canvas, x, groundTop - bump, column, paint);
    }
  }
  // Floating islands repeat as the camera climbs.
  const spacing = 7.0;
  final cameraUnits = cameraPx / unit;
  final first = ((cameraUnits * 0.6) / spacing).floor() - 1;
  for (var k = first; k < first + 4; k++) {
    if (k < 1) continue;
    final worldY = k * spacing;
    final y = h - (worldY - cameraUnits * 0.6) * unit;
    final left = hash01(k, 7) < 0.5;
    final blocks = 4 + (hash01(k, 8) * 4).floor();
    final x = left ? -column : w - (blocks - 1) * column;
    for (var b = 0; b < blocks; b++) {
      final depth = b == 0 || b == blocks - 1 ? 1 : 2;
      paint.color = const Color(0xFF6B3F22);
      canvas.drawRect(
        Rect.fromLTWH(x + b * column, y, column, column * depth),
        paint,
      );
      paint.color = const Color(0xFF3FAF45);
      canvas.drawRect(
        Rect.fromLTWH(x + b * column, y, column, column * 0.5),
        paint,
      );
    }
    if (hash01(k, 9) < 0.6) {
      _pixelTree(canvas, x + column * (blocks ~/ 2), y, column, paint);
    }
  }
  // Soften the backdrop so the court stays readable.
  paint.color = const Color(0x2A000000);
  canvas.drawRect(Offset.zero & size, paint);
}

void _pixelTree(Canvas canvas, double x, double ground, double s, Paint paint) {
  paint.color = const Color(0xFF5A341C);
  canvas.drawRect(
    Rect.fromLTWH(x + s * 0.25, ground - s * 2, s * 0.5, s * 2),
    paint,
  );
  paint.color = const Color(0xFF2E8A3A);
  canvas.drawRect(
    Rect.fromLTWH(x - s * 0.5, ground - s * 3.5, s * 2, s * 1.5),
    paint,
  );
  paint.color = const Color(0xFF3FAF45);
  canvas.drawRect(Rect.fromLTWH(x, ground - s * 4, s, s * 0.75), paint);
}

// ---------------------------------------------------------------------------
// Rail Rush: a sunny top-down rail yard that keeps running under the court.

void _railsBackground(
  Canvas canvas,
  Size size,
  double cameraPx,
  double unit,
  double time,
) {
  final w = size.width;
  final h = size.height;
  final paint = Paint();
  // Gravel bed between two rows of rooftops.
  paint.color = const Color(0xFFB9A58A);
  canvas.drawRect(Offset.zero & size, paint);
  final run = time * unit * 9 + cameraPx;
  // Gravel speckles scroll with the run.
  paint.color = const Color(0xFF9C8A70);
  final grain = unit * 0.16;
  for (var i = 0; i < 70; i++) {
    final x = hash01(i, 11) * w;
    final y = (hash01(i, 12) * h + run) % h;
    canvas.drawRect(Rect.fromLTWH(x, y, grain, grain), paint);
  }
  final side = w * 0.12;
  final lane = (w - side * 2) / 3;
  for (var l = 0; l < 3; l++) {
    final cx = side + lane * (l + 0.5);
    // Sleepers.
    paint.color = const Color(0xFF7A5232);
    final tieGap = unit * 0.9;
    final offset = run % tieGap;
    for (var y = -tieGap + offset; y < h + tieGap; y += tieGap) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx, y),
          width: lane * 0.78,
          height: unit * 0.22,
        ),
        paint,
      );
    }
    // Steel rails.
    paint.color = const Color(0xFF8C97A6);
    for (final dx in [-lane * 0.26, lane * 0.26]) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx + dx, h / 2),
          width: unit * 0.12,
          height: h,
        ),
        paint,
      );
    }
  }
  // Trains rush down the outer lanes from time to time.
  for (var l = 0; l < 3; l += 2) {
    final period = 5.0 + l;
    final phase = (time + l * 1.7) % period;
    final length = h * 0.9;
    final y = -length + phase / 1.4 * (h + length);
    if (y > h) continue;
    final cx = side + lane * (l + 0.5);
    final body = Rect.fromLTWH(cx - lane * 0.4, y, lane * 0.8, length);
    paint.color = l == 0 ? const Color(0xFF2F7DE1) : const Color(0xFFFF8A1F);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(unit * 0.3)),
      paint,
    );
    paint.color = const Color(0x33FFFFFF);
    canvas.drawRect(
      Rect.fromLTWH(body.left + lane * 0.1, y, lane * 0.12, length),
      paint,
    );
    paint.color = const Color(0xFF1C2A3A);
    for (var c = 1; c < 4; c++) {
      canvas.drawRect(
        Rect.fromLTWH(body.left, y + length * c / 4, body.width, unit * 0.1),
        paint,
      );
    }
    paint.color = const Color(0xFFFFF4A8);
    canvas.drawRect(
      Rect.fromLTWH(
        body.left + body.width * 0.2,
        body.bottom - unit * 0.25,
        body.width * 0.6,
        unit * 0.15,
      ),
      paint,
    );
  }
  // Colorful rooftops with graffiti stripes on both sides.
  const roofs = [
    Color(0xFFFF5D8F),
    Color(0xFF29C7AC),
    Color(0xFFFFC233),
    Color(0xFF7B61FF),
    Color(0xFF4FC3F7),
  ];
  final roofHeight = unit * 2.6;
  final roofRun = cameraPx * 0.9 + time * unit * 9;
  for (var s = 0; s < 2; s++) {
    final x = s == 0 ? 0.0 : w - side;
    final first = (-roofRun / roofHeight).floor() - 1;
    for (var k = first; k < first + (h / roofHeight).ceil() + 3; k++) {
      final y = k * roofHeight + roofRun;
      final color = roofs[(k * 3 + s * 2).abs() % roofs.length];
      paint.color = color;
      canvas.drawRect(
        Rect.fromLTWH(x, y, side, roofHeight - unit * 0.15),
        paint,
      );
      paint.color = const Color(0x40000000);
      canvas.drawRect(
        Rect.fromLTWH(x, y + roofHeight - unit * 0.5, side, unit * 0.35),
        paint,
      );
      paint.color = const Color(0xCCFFFFFF);
      if (hash01(k, s, 5) < 0.5) {
        canvas.drawRect(
          Rect.fromLTWH(
            x + side * 0.2,
            y + unit * 0.4,
            side * 0.6,
            unit * 0.18,
          ),
          paint,
        );
      }
    }
  }
  // Wind lines sell the speed.
  paint.color = const Color(0x66FFFFFF);
  for (var i = 0; i < 9; i++) {
    final x = hash01(i, 21) * w;
    final length = unit * (1.5 + hash01(i, 22) * 2.5);
    final y = (hash01(i, 23) * h * 1.4 + run * 1.8) % (h * 1.4) - length;
    canvas.drawRect(Rect.fromLTWH(x, y, unit * 0.06, length), paint);
  }
  // Sunny wash keeps hoops readable.
  paint.color = const Color(0x55FFF6E0);
  canvas.drawRect(Offset.zero & size, paint);
}

// ---------------------------------------------------------------------------
// Comic Verse: printed paper, halftone dots, a misprinted night skyline.

void _comicBackground(
  Canvas canvas,
  Size size,
  double cameraPx,
  double unit,
  double time,
) {
  final w = size.width;
  final h = size.height;
  final paint = Paint()..color = _paper;
  canvas.drawRect(Offset.zero & size, paint);
  // Halftone: dots grow towards the bottom; colors alternate per row.
  final step = unit * 0.42;
  final shift = (cameraPx * 0.3) % (step * 2);
  var row = 0;
  for (var y = -step * 2 + shift; y < h + step; y += step, row++) {
    final weight = (y / h).clamp(0.0, 1.0);
    final radius = step * 0.08 + step * 0.32 * weight * weight;
    paint.color = (row ~/ 2).isEven
        ? _comicRed.withValues(alpha: 0.5)
        : _comicBlue.withValues(alpha: 0.35);
    final offset = row.isEven ? 0.0 : step / 2;
    for (var x = offset; x < w + step; x += step) {
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }
  // Skyline printed twice, slightly off register.
  final base = h + cameraPx * 0.35;
  if (base - unit * 9 < h) {
    for (final layer in [
      (_comicRed, -unit * 0.08),
      (_comicBlue, unit * 0.08),
      (_nightInk, 0.0),
    ]) {
      paint.color = layer.$1.withValues(
        alpha: layer.$1 == _nightInk ? 0.92 : 0.6,
      );
      var x = -unit * 0.5;
      var i = 0;
      while (x < w) {
        final bw = unit * (1.1 + hash01(i, 31) * 1.3);
        final bh = unit * (3 + hash01(i, 32) * 5.5);
        canvas.drawRect(Rect.fromLTWH(x + layer.$2, base - bh, bw, bh), paint);
        x += bw + unit * 0.12;
        i++;
      }
    }
    // Lit windows.
    paint.color = _comicYellow;
    var x = -unit * 0.5;
    var i = 0;
    while (x < w) {
      final bw = unit * (1.1 + hash01(i, 31) * 1.3);
      final bh = unit * (3 + hash01(i, 32) * 5.5);
      for (var r = 0; r < (bh / (unit * 0.7)).floor() - 1; r++) {
        if (hash01(i, r, 33) < 0.3) {
          canvas.drawRect(
            Rect.fromLTWH(
              x + bw * 0.25,
              base - bh + unit * 0.5 + r * unit * 0.7,
              bw * 0.18,
              unit * 0.28,
            ),
            paint,
          );
        }
      }
      x += bw + unit * 0.12;
      i++;
    }
  }
  // Speed lines radiate from far above, stepping at 12 fps like print.
  final frame = (time * 12).floor();
  final lines = Paint()
    ..color = _ink.withValues(alpha: 0.08)
    ..strokeWidth = unit * 0.05;
  final origin = Offset(w / 2, -h * 0.4);
  for (var i = 0; i < 18; i++) {
    final angle = math.pi * (0.15 + 0.7 * hash01(i, frame ~/ 3, 41));
    final dir = Offset(math.cos(angle), math.sin(angle));
    canvas.drawLine(origin + dir * h * 0.9, origin + dir * h * 1.9, lines);
  }
}

// ---------------------------------------------------------------------------
// Portals, drawn in world units with y pointing up.

void paintPortal(
  Canvas canvas,
  Portal portal, {
  required double age,
  required double time,
  required void Function(Canvas canvas, Offset center, double radius) drawBall,
}) {
  final appear = (age / GameConfig.portalAppearTime).clamp(0.0, 1.0);
  final pop = appear < 1
      ? 1 - math.pow(1 - appear, 3) * math.cos(appear * math.pi * 2.5)
      : 1.0;
  final r = portal.radius * pop * (1 + 0.04 * math.sin(time * 5));
  if (r <= 0.01) return;
  final c = Offset(portal.x, portal.y);
  final paint = Paint();
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  // A soft glow sells it as a hole in space on every backdrop.
  paint
    ..color = _portalGlow(portal.destination).withValues(alpha: 0.35)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.35);
  canvas.drawCircle(c, r * 1.25, paint);
  paint.maskFilter = null;
  switch (portal.destination) {
    case WorldId.home:
      // The original portal shows home: the light court and your ball.
      paint.color = const Color(0xFFF2F2F2);
      canvas.drawCircle(c, r, paint);
      drawBall(canvas, c, r * 0.42);
      for (var i = 0; i < 3; i++) {
        stroke
          ..strokeWidth = 0.09
          ..color = i.isEven
              ? const Color(0xFFFF762E)
              : const Color(0xFFFFFFFF);
        final start = time * (2.4 + i) + i * 2;
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: r - i * 0.11),
          start,
          math.pi * 1.3,
          false,
          stroke,
        );
      }
    case WorldId.pixel:
      paint.color = const Color(0xFF14163A);
      canvas.drawCircle(c, r, paint);
      final block = r * 0.2;
      paint.color = const Color(0xFFFFF6C8);
      for (var i = 0; i < 5; i++) {
        final a = hash01(portal.id, i, 51) * math.pi * 2;
        final d = hash01(portal.id, i, 52) * r * 0.6;
        canvas.drawRect(
          Rect.fromCenter(
            center: c + Offset(math.cos(a), math.sin(a)) * d,
            width: block * 0.5,
            height: block * 0.5,
          ),
          paint,
        );
      }
      const colors = [Color(0xFF3FAF45), Color(0xFF8E5BD6), Color(0xFFE8A33A)];
      for (var i = 0; i < 16; i++) {
        final a = time * 1.6 + i * math.pi / 8;
        paint.color = colors[i % colors.length];
        canvas.save();
        canvas.translate(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
        canvas.rotate(a);
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: block, height: block),
          paint,
        );
        canvas.restore();
      }
    case WorldId.rails:
      paint.color = const Color(0xFF39C6FF);
      canvas.drawCircle(c, r, paint);
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
      paint.color = const Color(0xFF8C97A6);
      for (final dx in [-0.22, 0.22]) {
        canvas.drawRect(
          Rect.fromCenter(
            center: c + Offset(dx * r, 0),
            width: 0.07,
            height: r * 2,
          ),
          paint,
        );
      }
      paint.color = const Color(0xFF7A5232);
      final run = (time * 2.5) % 0.35;
      for (var y = -r - 0.35 + run; y < r; y += 0.35) {
        canvas.drawRect(
          Rect.fromCenter(
            center: c + Offset(0, -y),
            width: r * 0.8,
            height: 0.06,
          ),
          paint,
        );
      }
      canvas.restore();
      stroke
        ..strokeWidth = 0.14
        ..color = const Color(0xFFFFD21F);
      canvas.drawCircle(c, r, stroke);
      stroke
        ..strokeWidth = 0.06
        ..color = const Color(0xFFFF4FA0);
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r + 0.14),
        time * 4,
        math.pi * 0.8,
        false,
        stroke,
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r + 0.14),
        time * 4 + math.pi,
        math.pi * 0.8,
        false,
        stroke,
      );
    case WorldId.comic:
      final burst = Path();
      const spikes = 12;
      for (var i = 0; i < spikes * 2; i++) {
        final a = i * math.pi / spikes + time * 0.6;
        final rr = i.isEven ? r * 1.12 : r * 0.86;
        final p = c + Offset(math.cos(a), math.sin(a)) * rr;
        if (i == 0) {
          burst.moveTo(p.dx, p.dy);
        } else {
          burst.lineTo(p.dx, p.dy);
        }
      }
      burst.close();
      canvas.save();
      canvas.translate(0.07, -0.07);
      paint.color = _cyan;
      canvas.drawPath(burst, paint);
      canvas.translate(-0.14, 0.14);
      paint.color = _magenta;
      canvas.drawPath(burst, paint);
      canvas.restore();
      paint.color = _comicYellow;
      canvas.drawPath(burst, paint);
      stroke
        ..strokeWidth = 0.07
        ..strokeJoin = StrokeJoin.miter
        ..color = _ink;
      canvas.drawPath(burst, stroke);
      paint.color = _comicRed;
      canvas.drawCircle(c, r * 0.6, paint);
      paint.color = _ink.withValues(alpha: 0.35);
      for (var y = -2; y <= 2; y++) {
        for (var x = -2; x <= 2; x++) {
          final p = Offset(x * r * 0.22, y * r * 0.22);
          if (p.distance < r * 0.5) canvas.drawCircle(c + p, r * 0.05, paint);
        }
      }
      canvas.drawCircle(c, r * 0.6, stroke);
  }
}

Color _portalGlow(WorldId world) => switch (world) {
  WorldId.home => const Color(0xFFFF762E),
  WorldId.pixel => const Color(0xFF8E5BD6),
  WorldId.rails => const Color(0xFFFFD21F),
  WorldId.comic => _magenta,
};

// ---------------------------------------------------------------------------
// Transitions, drawn in screen pixels on top of everything. [t] runs 0..1 and
// the screen is fully covered at GameConfig.warpSwitch.

void paintWarpTransition(
  Canvas canvas,
  Size size,
  WorldId destination, {
  required double t,
  required Offset portal,
  required Offset arrival,
}) {
  final w = size.width;
  final h = size.height;
  const mid = GameConfig.warpSwitch;
  final closing = t < mid;
  final k = closing ? t / mid : (t - mid) / (1 - mid);
  final paint = Paint();
  switch (destination) {
    case WorldId.pixel:
      // Blocks pop in at random, then fall away the same way.
      const columns = 12;
      final cell = w / columns;
      final rows = (h / cell).ceil();
      const colors = [
        Color(0xFF14163A),
        Color(0xFF2E3577),
        Color(0xFF3FAF45),
        Color(0xFF6B3F22),
        Color(0xFF8E5BD6),
      ];
      for (var y = 0; y < rows; y++) {
        for (var x = 0; x < columns; x++) {
          final order = hash01(x, y, 61) * 0.75 + (y / rows) * 0.25;
          final filled = closing ? order <= k * 1.02 : order > k;
          if (!filled) continue;
          paint.color = colors[(hash01(x, y, 62) * colors.length).floor()];
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5),
            paint,
          );
        }
      }
    case WorldId.rails:
      // Stripes dash in from the right and race off to the left.
      const stripes = 9;
      final band = h / stripes;
      const colors = [
        Color(0xFFFFD21F),
        Color(0xFFFF4FA0),
        Color(0xFF39C6FF),
        Color(0xFFFF8A1F),
      ];
      for (var i = 0; i < stripes; i++) {
        final delay = hash01(i, 71) * 0.3;
        final local = ((k - delay) / (1 - 0.3)).clamp(0.0, 1.0);
        final eased = 1 - math.pow(1 - local, 3).toDouble();
        final left = closing ? w * (1 - eased) : -w * eased;
        final width = closing ? w * eased + 2 : w;
        paint.color = colors[i % colors.length];
        canvas.drawRect(Rect.fromLTWH(left, i * band, width, band + 1), paint);
        paint.color = const Color(0x88FFFFFF);
        for (var s = 0; s < 3; s++) {
          final sx = left + w * hash01(i, s, 72);
          canvas.drawRect(
            Rect.fromLTWH(
              sx,
              i * band + band * (0.2 + 0.25 * s),
              w * 0.18,
              band * 0.06,
            ),
            paint,
          );
        }
      }
    case WorldId.comic:
      if (closing) {
        // Glitch slices first, then an ink-lined burst swallows the screen.
        final slices = 10;
        for (var i = 0; i < slices; i++) {
          if (hash01(i, (k * 14).floor(), 81) > 0.45) continue;
          final y = hash01(i, 82, (k * 14).floor()) * h;
          final bh = h * 0.03 + h * 0.05 * hash01(i, 83);
          paint.color = (i.isEven ? _magenta : _cyan).withValues(alpha: 0.55);
          canvas.drawRect(
            Rect.fromLTWH((hash01(i, 84) - 0.5) * w * 0.2, y, w, bh),
            paint,
          );
        }
        final grow = math.max(0.0, (k - 0.25) / 0.75);
        _comicBurst(
          canvas,
          portal,
          math.sqrt(w * w + h * h) * 1.2 * grow * grow,
        );
      } else {
        // The page tears open diagonally from the middle.
        final open = 1 - math.pow(1 - k, 3).toDouble();
        final dx = w * 0.9 * open;
        final dy = h * 0.35 * open;
        for (final side in [-1.0, 1.0]) {
          final path = Path();
          if (side < 0) {
            path
              ..moveTo(-dx, -dy)
              ..lineTo(w - dx, -dy)
              ..lineTo(-dx, h - dy);
          } else {
            path
              ..moveTo(w + dx, h + dy)
              ..lineTo(dx, h + dy)
              ..lineTo(w + dx, dy);
          }
          path.close();
          paint.color = _comicYellow;
          canvas.drawPath(path, paint);
          final edge = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..color = _ink;
          canvas.drawPath(path, edge);
        }
      }
    case WorldId.home:
      // A warm iris closes on the portal and opens on the ball at home.
      final full = math.sqrt(w * w + h * h);
      final hole = Path()..fillType = PathFillType.evenOdd;
      hole.addRect(Offset.zero & size);
      final center = closing ? portal : arrival;
      final radius = closing ? full * (1 - k) * (1 - k) : full * k * k;
      if (radius > 0.5) {
        hole.addOval(Rect.fromCircle(center: center, radius: radius));
      }
      paint.color = const Color(0xFFFF762E);
      canvas.drawPath(hole, paint);
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..color = const Color(0xFFFFFFFF);
      if (radius > 0.5) canvas.drawCircle(center, radius, ring);
  }
}

void _comicBurst(Canvas canvas, Offset center, double radius) {
  if (radius <= 1) return;
  final path = Path();
  const spikes = 14;
  for (var i = 0; i < spikes * 2; i++) {
    final a = i * math.pi / spikes;
    final r = i.isEven ? radius : radius * 0.72;
    final p = center + Offset(math.cos(a), math.sin(a)) * r;
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  path.close();
  canvas.save();
  canvas.translate(8, 6);
  canvas.drawPath(path, Paint()..color = _ink);
  canvas.restore();
  canvas.drawPath(path, Paint()..color = _comicYellow);
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = _ink,
  );
}
