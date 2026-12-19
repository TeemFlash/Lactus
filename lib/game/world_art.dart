import 'dart:math' as math;
import 'dart:ui';

import '../config/game_config.dart';
import '../game_core/worlds.dart';
import 'art/noise.dart';
import 'art/pixel_world.dart';
import 'art/rails_world.dart';
import 'art/vortex.dart';

export 'art/noise.dart' show hash01;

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
      paintPixelWorld(canvas, size, camera * unit, unit, time);
    case WorldId.rails:
      paintRailsWorld(canvas, size, time);
    case WorldId.comic:
      _comicBackground(canvas, size, camera * unit, unit, time);
  }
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
      // An animated green swirl, the way into the comic world.
      paintVortex(canvas, c, r, time, seed: portal.id);
  }
}

Color _portalGlow(WorldId world) => switch (world) {
  WorldId.home => const Color(0xFFFF762E),
  WorldId.pixel => const Color(0xFF8E5BD6),
  WorldId.rails => const Color(0xFFFFD21F),
  WorldId.comic => const Color(0xFF46FF3C),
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
