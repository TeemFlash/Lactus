import 'dart:math' as math;
import 'dart:ui';

import 'noise.dart';

/// Pixel Lands in a 32-bit style: a smooth dusk sky with dithered seams,
/// shaded mountains, textured blocks, layered trees and fireflies. The game
/// draws it into a small canvas and scales it up without smoothing.
void paintPixelWorld(
  Canvas canvas,
  Size size,
  double cameraPx,
  double unit,
  double time,
) {
  final w = size.width;
  final h = size.height;
  final paint = Paint();
  // Fine pixel used for dithering and detail, about one low-res pixel.
  final px = w / 240;

  _sky(canvas, size, px, cameraPx, paint);
  _stars(canvas, size, px, cameraPx, time, paint);
  _moon(canvas, w, h, px, cameraPx, paint);
  _clouds(canvas, w, h, px, cameraPx, time, paint);
  _mountains(
    canvas,
    w,
    h,
    px,
    base: h * 0.80 + cameraPx * 0.12,
    scale: 34,
    seed: 3,
    body: const Color(0xFF2B2660),
    light: const Color(0xFF433B86),
    snow: const Color(0xFF9C95D6),
    paint: paint,
  );
  _mountains(
    canvas,
    w,
    h,
    px,
    base: h * 0.88 + cameraPx * 0.22,
    scale: 22,
    seed: 11,
    body: const Color(0xFF1D3B4F),
    light: const Color(0xFF2C5A6E),
    snow: null,
    paint: paint,
  );
  _ground(canvas, w, h, px, cameraPx, time, paint);
  _islands(canvas, w, h, px, cameraPx, unit, time, paint);
  _fireflies(canvas, w, h, px, time, paint);
  // A light veil keeps the court readable.
  paint.color = const Color(0x22000010);
  canvas.drawRect(Offset.zero & size, paint);
}

const _sky = _SkyPainter.paint;

abstract final class _SkyPainter {
  static const colors = [
    Color(0xFF0E1030),
    Color(0xFF141842),
    Color(0xFF1B2152),
    Color(0xFF242A63),
    Color(0xFF2F3573),
    Color(0xFF3D3F82),
    Color(0xFF4E4890),
    Color(0xFF63509A),
    Color(0xFF7B58A0),
    Color(0xFF9660A1),
    Color(0xFFB2689C),
    Color(0xFFCB7393),
    Color(0xFFE08488),
    Color(0xFFEF9A80),
    Color(0xFFF7B37C),
  ];

  static void paint(
    Canvas canvas,
    Size size,
    double px,
    double cameraPx,
    Paint paint,
  ) {
    final w = size.width;
    final h = size.height;
    // Climbing darkens the sky towards night.
    final lift = (cameraPx / (h * 6)).clamp(0.0, 0.5);
    final band = h / (colors.length * (1 - lift));
    final start = -lift * h;
    for (var i = 0; i < colors.length; i++) {
      final top = start + i * band;
      paint.color = colors[i];
      canvas.drawRect(Rect.fromLTWH(0, top, w, band + 1), paint);
      // Checkerboard dither on the seam, like hand-made pixel art.
      if (i + 1 < colors.length) {
        paint.color = colors[i + 1];
        final y = top + band - px * 2;
        for (var x = 0.0; x < w; x += px * 2) {
          final odd = ((x / (px * 2)).floor()).isOdd;
          canvas.drawRect(Rect.fromLTWH(x + (odd ? px : 0), y, px, px), paint);
          canvas.drawRect(
            Rect.fromLTWH(x + (odd ? 0 : px), y + px, px, px),
            paint,
          );
        }
      }
    }
    if (start + colors.length * band < h) {
      paint.color = colors.last;
      canvas.drawRect(
        Rect.fromLTRB(0, start + colors.length * band, w, h),
        paint,
      );
    }
  }
}

void _stars(
  Canvas canvas,
  Size size,
  double px,
  double cameraPx,
  double time,
  Paint paint,
) {
  final w = size.width;
  final h = size.height;
  final shift = cameraPx * 0.06;
  for (var i = 0; i < 70; i++) {
    final x = hash01(i, 1) * w;
    final y = (hash01(i, 2) * h * 1.5 + shift) % (h * 1.5) - h * 0.25;
    if (y > h * 0.7) continue;
    final phase = ((time * 1.5 + hash01(i, 3) * 6).floor()) % 6;
    final big = hash01(i, 4) < 0.15;
    paint.color = big ? const Color(0xFFFFF4C2) : const Color(0xCCE6E6FF);
    canvas.drawRect(Rect.fromLTWH(x, y, px, px), paint);
    if (big && phase < 2) {
      // Four-point sparkle.
      paint.color = const Color(0x99FFF4C2);
      canvas.drawRect(Rect.fromLTWH(x - px, y, px, px), paint);
      canvas.drawRect(Rect.fromLTWH(x + px, y, px, px), paint);
      canvas.drawRect(Rect.fromLTWH(x, y - px, px, px), paint);
      canvas.drawRect(Rect.fromLTWH(x, y + px, px, px), paint);
    }
  }
}

void _moon(
  Canvas canvas,
  double w,
  double h,
  double px,
  double cameraPx,
  Paint paint,
) {
  final cx = w * 0.76;
  final cy = h * 0.16 + cameraPx * 0.04;
  if (cy > h + px * 30) return;
  const r = 9;
  // Halo rings in two steps.
  for (final (ring, color) in [(r + 6, 0x183A3A80), (r + 3, 0x30FFF0C0)]) {
    paint.color = Color(color);
    _pixelDisc(canvas, cx, cy, ring, px, paint);
  }
  paint.color = const Color(0xFFF6EDC4);
  _pixelDisc(canvas, cx, cy, r, px, paint);
  // Shaded crescent and craters.
  paint.color = const Color(0xFFD8CC97);
  for (var y = -r; y <= r; y++) {
    for (var x = -r; x <= r; x++) {
      if (x * x + y * y > r * r) continue;
      if (x + y > r * 0.6) {
        canvas.drawRect(Rect.fromLTWH(cx + x * px, cy + y * px, px, px), paint);
      }
    }
  }
  paint.color = const Color(0xFFC2B47E);
  for (final (x, y, s) in [(-3, -2, 2), (2, 3, 2), (-1, 4, 1), (4, -3, 1)]) {
    canvas.drawRect(
      Rect.fromLTWH(cx + x * px, cy + y * px, s * px, s * px),
      paint,
    );
  }
}

void _pixelDisc(Canvas c, double cx, double cy, int r, double px, Paint p) {
  for (var y = -r; y <= r; y++) {
    final half = math.sqrt(r * r - y * y).floor();
    c.drawRect(
      Rect.fromLTWH(cx - half * px, cy + y * px, (half * 2 + 1) * px, px),
      p,
    );
  }
}

void _clouds(
  Canvas canvas,
  double w,
  double h,
  double px,
  double cameraPx,
  double time,
  Paint paint,
) {
  for (var i = 0; i < 4; i++) {
    final width = (26 + hash01(i, 5) * 30).floor();
    final x =
        ((hash01(i, 6) * w + time * px * (3 + i)) % (w + width * px)) -
        width * px;
    final y = h * (0.12 + 0.12 * i) + cameraPx * 0.1;
    if (y > h) continue;
    for (var row = 0; row < 5; row++) {
      final inset = (row - 2).abs() * 3 + (hash01(i, row, 7) * 3).floor();
      paint.color = row < 2
          ? const Color(0x66F0D8E8)
          : row < 4
          ? const Color(0x55C79BC4)
          : const Color(0x449A78A8);
      canvas.drawRect(
        Rect.fromLTWH(
          x + inset * px,
          y + row * px * 2,
          (width - inset * 2) * px,
          px * 2,
        ),
        paint,
      );
    }
  }
}

void _mountains(
  Canvas canvas,
  double w,
  double h,
  double px, {
  required double base,
  required double scale,
  required int seed,
  required Color body,
  required Color light,
  required Color? snow,
  required Paint paint,
}) {
  if (base - scale * px * 3 > h) return;
  final column = px * 2;
  double heightAt(int i) =>
      scale *
      (1.2 +
          math.sin(i * 0.11 + seed) * 0.9 +
          math.sin(i * 0.27 + seed * 2) * 0.45 +
          hash01(i ~/ 3, seed) * 0.15) *
      px;
  for (var x = 0.0; x < w; x += column) {
    final i = (x / column).floor();
    final top = base - heightAt(i);
    final slopeLeft = heightAt(i) > heightAt(i + 1);
    paint.color = body;
    canvas.drawRect(Rect.fromLTWH(x, top, column, h - top + 1), paint);
    // Lit faces on the left-facing slopes.
    if (slopeLeft) {
      paint.color = light;
      canvas.drawRect(Rect.fromLTWH(x, top, column, px * 6), paint);
    }
    if (snow != null && heightAt(i) > scale * 2.0 * px) {
      paint.color = snow;
      canvas.drawRect(Rect.fromLTWH(x, top, column, px * 2), paint);
    }
  }
}

const _grass = Color(0xFF4CC24A);
const _grassLight = Color(0xFF8BE36A);
const _grassDark = Color(0xFF2E8B3A);
const _dirt = Color(0xFF8A5530);
const _dirtDark = Color(0xFF6A3E22);
const _dirtLight = Color(0xFFA86B3E);
const _stone = Color(0xFF7D7F8C);
const _stoneDark = Color(0xFF5C5E6B);

/// One 16×16 terrain block, drawn with real texture in fine pixels.
void _block(
  Canvas canvas,
  double x,
  double y,
  double px,
  Paint paint, {
  required bool grass,
  required int seed,
}) {
  final s = px * 16;
  paint.color = _dirt;
  canvas.drawRect(Rect.fromLTWH(x, y, s, s), paint);
  for (var i = 0; i < 14; i++) {
    final gx = (hash01(seed, i, 1) * 15).floor();
    final gy = (hash01(seed, i, 2) * 15).floor();
    paint.color = hash01(seed, i, 3) < 0.5 ? _dirtDark : _dirtLight;
    canvas.drawRect(Rect.fromLTWH(x + gx * px, y + gy * px, px * 2, px), paint);
  }
  if (hash01(seed, 9) < 0.3) {
    final sx = 3 + (hash01(seed, 10) * 9).floor();
    final sy = 6 + (hash01(seed, 11) * 6).floor();
    paint.color = _stone;
    canvas.drawRect(
      Rect.fromLTWH(x + sx * px, y + sy * px, px * 3, px * 2),
      paint,
    );
    paint.color = _stoneDark;
    canvas.drawRect(
      Rect.fromLTWH(x + sx * px, y + (sy + 2) * px, px * 3, px),
      paint,
    );
  }
  if (grass) {
    paint.color = _grass;
    canvas.drawRect(Rect.fromLTWH(x, y, s, px * 4), paint);
    paint.color = _grassLight;
    canvas.drawRect(Rect.fromLTWH(x, y, s, px), paint);
    paint.color = _grassDark;
    for (var i = 0; i < 16; i++) {
      final drip = (hash01(seed, i, 4) * 4).floor();
      if (drip > 0) {
        canvas.drawRect(
          Rect.fromLTWH(x + i * px, y + px * 4, px, px * drip),
          paint,
        );
      }
    }
    // Grass tufts and the odd flower on top.
    for (var i = 0; i < 3; i++) {
      final tx = (hash01(seed, i, 5) * 14).floor();
      paint.color = _grassLight;
      canvas.drawRect(
        Rect.fromLTWH(x + tx * px, y - px * 2, px, px * 2),
        paint,
      );
      if (hash01(seed, i, 6) < 0.25) {
        paint.color = hash01(seed, i, 7) < 0.5
            ? const Color(0xFFFF6FA8)
            : const Color(0xFFFFE066);
        canvas.drawRect(Rect.fromLTWH(x + tx * px, y - px * 3, px, px), paint);
      }
    }
  }
  // Block edges.
  paint.color = const Color(0x30000000);
  canvas.drawRect(Rect.fromLTWH(x + s - px, y, px, s), paint);
  canvas.drawRect(Rect.fromLTWH(x, y + s - px, s, px), paint);
}

void _tree(
  Canvas canvas,
  double x,
  double ground,
  double px,
  int seed,
  Paint paint,
) {
  final trunk = 14 + (hash01(seed, 1) * 10).floor();
  paint.color = const Color(0xFF5B3A22);
  canvas.drawRect(
    Rect.fromLTWH(x, ground - trunk * px, px * 4, trunk * px),
    paint,
  );
  paint.color = const Color(0xFF7A5232);
  canvas.drawRect(Rect.fromLTWH(x, ground - trunk * px, px, trunk * px), paint);
  paint.color = const Color(0xFF3F2716);
  canvas.drawRect(
    Rect.fromLTWH(x + px * 3, ground - trunk * px, px, trunk * px),
    paint,
  );
  final top = ground - trunk * px;
  // Three leaf layers, dark to light.
  for (final (dy, half, color) in [
    (0, 11, const Color(0xFF1F6B2E)),
    (-6, 9, const Color(0xFF2E8B3A)),
    (-11, 6, const Color(0xFF4CB04A)),
  ]) {
    for (var row = 0; row < 7; row++) {
      final inset = (row - 3).abs();
      paint.color = color;
      canvas.drawRect(
        Rect.fromLTWH(
          x + px * 2 - (half - inset) * px,
          top + (dy - 3 + row) * px,
          (half - inset) * 2 * px,
          px,
        ),
        paint,
      );
    }
  }
  paint.color = const Color(0xFF8BE36A);
  canvas.drawRect(Rect.fromLTWH(x - px * 2, top - px * 13, px * 3, px), paint);
  if (hash01(seed, 2) < 0.5) {
    paint.color = const Color(0xFFE8443A);
    canvas.drawRect(
      Rect.fromLTWH(x + px * 5, top - px * 4, px * 2, px * 2),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(x - px * 4, top - px * 1, px * 2, px * 2),
      paint,
    );
  }
}

void _ground(
  Canvas canvas,
  double w,
  double h,
  double px,
  double cameraPx,
  double time,
  Paint paint,
) {
  final s = px * 16;
  final top = h * 0.84 + cameraPx * 0.5;
  if (top > h) return;
  final count = (w / s).ceil() + 1;
  for (var i = 0; i < count; i++) {
    final step = (math.sin(i * 0.9) * 1.3).round();
    final y = top - step * px * 4;
    _block(canvas, i * s, y, px, paint, grass: true, seed: i);
    for (var row = 1; row * s + y < h + s; row++) {
      _block(
        canvas,
        i * s,
        y + row * s,
        px,
        paint,
        grass: false,
        seed: i * 31 + row,
      );
    }
    if (i % 5 == 2) _tree(canvas, i * s + px * 6, y - px * 2, px, i, paint);
  }
}

void _islands(
  Canvas canvas,
  double w,
  double h,
  double px,
  double cameraPx,
  double unit,
  double time,
  Paint paint,
) {
  const spacing = 7.0;
  final s = px * 16;
  final cameraUnits = cameraPx / unit;
  final first = ((cameraUnits * 0.6) / spacing).floor() - 1;
  for (var k = first; k < first + 4; k++) {
    if (k < 1) continue;
    final bob = math.sin(time * 1.2 + k) * px;
    final y = h - (k * spacing - cameraUnits * 0.6) * unit + bob;
    final left = hash01(k, 7) < 0.5;
    final blocks = 3 + (hash01(k, 8) * 3).floor();
    final x = left ? -s * 0.5 : w - blocks * s + s * 0.5;
    for (var b = 0; b < blocks; b++) {
      _block(canvas, x + b * s, y, px, paint, grass: true, seed: k * 7 + b);
      final depth = b == 0 || b == blocks - 1 ? 0 : 1;
      for (var d = 1; d <= depth; d++) {
        _block(
          canvas,
          x + b * s,
          y + d * s,
          px,
          paint,
          grass: false,
          seed: k + b + d,
        );
      }
      // Hanging roots under the island.
      paint.color = const Color(0xFF4A2E1A);
      final roots = (hash01(k, b, 9) * 6).floor() + 2;
      canvas.drawRect(
        Rect.fromLTWH(x + b * s + px * 7, y + (depth + 1) * s, px, roots * px),
        paint,
      );
    }
    if (hash01(k, 10) < 0.7) {
      _tree(
        canvas,
        x + s * (blocks / 2).floor() + px * 6,
        y - px * 2,
        px,
        k,
        paint,
      );
    }
  }
}

void _fireflies(
  Canvas canvas,
  double w,
  double h,
  double px,
  double time,
  Paint paint,
) {
  for (var i = 0; i < 12; i++) {
    final x = (hash01(i, 41) * w + math.sin(time * 0.7 + i) * px * 12) % w;
    final y =
        h * (0.35 + hash01(i, 42) * 0.6) +
        math.cos(time * 0.9 + i * 2) * px * 8;
    final on = math.sin(time * 3 + i * 1.7) > 0.2;
    if (!on) continue;
    paint.color = const Color(0x55FFF27A);
    canvas.drawRect(Rect.fromLTWH(x - px, y - px, px * 3, px * 3), paint);
    paint.color = const Color(0xFFFFF27A);
    canvas.drawRect(Rect.fromLTWH(x, y, px, px), paint);
  }
}
