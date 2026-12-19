import 'dart:math' as math;
import 'dart:ui';

import 'noise.dart';

/// Pixel Lands in a detailed 32-bit sandbox style: a bright day sky, tall
/// thin trees, a grassy hill with a lit cave under its overhang, hanging
/// vines and floating islands. The game draws it into a small canvas and
/// scales it up without smoothing, so every unit below is one real pixel.
void paintPixelWorld(
  Canvas canvas,
  Size size,
  double cameraPx,
  double unit,
  double time,
) {
  final w = size.width;
  final h = size.height;
  final px = w / 240;
  final paint = Paint();
  _sky(canvas, w, h, px, cameraPx, paint);
  _sun(canvas, w, h, px, cameraPx, paint);
  _clouds(canvas, w, h, px, cameraPx, time, paint);
  _farHills(canvas, w, h, px, cameraPx, paint);
  _islands(canvas, w, h, px, cameraPx, unit, time, paint);
  _hill(canvas, w, h, px, cameraPx, time, paint);
}

// Palette.
const _grass = Color(0xFF3FBF3F);
const _grassLight = Color(0xFF7FE05A);
const _grassDark = Color(0xFF23852E);
const _dirt = Color(0xFF8E5A34);
const _dirtDark = Color(0xFF6B4026);
const _dirtLight = Color(0xFFAC7446);
const _caveWall = Color(0xFF3C2418);
const _caveWallLight = Color(0xFF4E3020);
const _stone = Color(0xFF80818E);
const _stoneDark = Color(0xFF5D5E6B);
const _bark = Color(0xFF7A4E2C);
const _barkDark = Color(0xFF55331B);
const _barkLight = Color(0xFF9A683D);
const _leaf = Color(0xFF2E9E3A);
const _leafLight = Color(0xFF5CC94A);
const _leafDark = Color(0xFF1C6E2A);

void _rect(
  Canvas c,
  Paint p,
  Color color,
  double x,
  double y,
  double w,
  double h,
) {
  p.color = color;
  c.drawRect(Rect.fromLTWH(x, y, w, h), p);
}

void _sky(
  Canvas canvas,
  double w,
  double h,
  double px,
  double cameraPx,
  Paint paint,
) {
  const colors = [
    Color(0xFF2F4FD0),
    Color(0xFF3758D6),
    Color(0xFF3F63DC),
    Color(0xFF4A70E2),
    Color(0xFF567DE7),
    Color(0xFF638BEC),
    Color(0xFF7199F0),
    Color(0xFF80A8F3),
    Color(0xFF90B6F6),
    Color(0xFFA2C4F8),
  ];
  // Going up makes the sky a deeper blue.
  final lift = (cameraPx / (h * 8)).clamp(0.0, 0.6);
  Color tone(int i) => Color.lerp(
    colors[i],
    const Color(0xFF1B2A8C),
    lift * (1 - i / colors.length),
  )!;
  final band = h / colors.length;
  for (var i = 0; i < colors.length; i++) {
    final top = i * band;
    _rect(canvas, paint, tone(i), 0, top, w, band + 1);
    if (i + 1 == colors.length) continue;
    // Checker dither on each seam.
    paint.color = tone(i + 1);
    for (var x = 0.0; x < w; x += px * 2) {
      final odd = (x / (px * 2)).floor().isOdd;
      canvas.drawRect(
        Rect.fromLTWH(x + (odd ? px : 0), top + band - px * 2, px, px),
        paint,
      );
      canvas.drawRect(
        Rect.fromLTWH(x + (odd ? 0 : px), top + band - px, px, px),
        paint,
      );
    }
  }
}

void _disc(
  Canvas c,
  Paint p,
  Color color,
  double cx,
  double cy,
  int r,
  double px,
) {
  p.color = color;
  for (var y = -r; y <= r; y++) {
    final half = math.sqrt(r * r - y * y).floor();
    c.drawRect(
      Rect.fromLTWH(cx - half * px, cy + y * px, (half * 2 + 1) * px, px),
      p,
    );
  }
}

void _sun(
  Canvas canvas,
  double w,
  double h,
  double px,
  double cameraPx,
  Paint paint,
) {
  final cx = w * 0.62;
  final cy = h * 0.1 + cameraPx * 0.03;
  if (cy > h) return;
  _disc(canvas, paint, const Color(0x226FFFFF), cx, cy, 22, px);
  _disc(canvas, paint, const Color(0x40FFFFE0), cx, cy, 16, px);
  _disc(canvas, paint, const Color(0xFFFFF7C2), cx, cy, 11, px);
  _disc(canvas, paint, const Color(0xFFFFFFFF), cx, cy, 8, px);
}

void _cloud(
  Canvas canvas,
  Paint paint,
  double x,
  double y,
  double px,
  int seed,
) {
  final puffs = 3 + (hash01(seed, 1) * 3).floor();
  for (var i = 0; i < puffs; i++) {
    final r = 5 + (hash01(seed, i, 2) * 5).floor();
    final cx = x + i * px * 9;
    final cy = y - (hash01(seed, i, 3) * 4).floor() * px;
    _disc(canvas, paint, const Color(0xFFB9CCEB), cx, cy + px * 2, r, px);
    _disc(canvas, paint, const Color(0xFFFFFFFF), cx, cy, r, px);
  }
  _rect(
    canvas,
    paint,
    const Color(0xFF9DB4DE),
    x - px * 4,
    y + px * 5,
    puffs * px * 9 + px,
    px * 2,
  );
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
  for (var i = 0; i < 5; i++) {
    final span = w + px * 70;
    final x =
        (hash01(i, 5) * span + time * px * (2 + i * 0.7)) % span - px * 40;
    final y = h * (0.06 + 0.11 * i) + (cameraPx * 0.12) % (h * 0.6);
    if (y > h * 0.75) continue;
    _cloud(canvas, paint, x, y, px, i);
  }
}

void _farHills(
  Canvas canvas,
  double w,
  double h,
  double px,
  double cameraPx,
  Paint paint,
) {
  final base = h * 0.78 + cameraPx * 0.2;
  if (base - px * 60 > h) return;
  for (var x = 0.0; x < w; x += px * 2) {
    final i = x / (px * 2);
    final hill =
        (24 + 14 * math.sin(i * 0.05) + 6 * math.sin(i * 0.13 + 2)).floor() *
        px;
    _rect(
      canvas,
      paint,
      const Color(0xFF8FB1EC),
      x,
      base - hill - px * 10,
      px * 2,
      h,
    );
    final forest =
        (12 + 5 * math.sin(i * 0.4) + 3 * hash01(i.floor() ~/ 2, 9)).floor() *
        px;
    _rect(canvas, paint, const Color(0xFF5E9C8E), x, base - forest, px * 2, h);
  }
}

/// A tall sandbox-style tree: a thin trunk with side twigs and a bushy top.
void _tree(
  Canvas canvas,
  Paint paint,
  double x,
  double ground,
  double px,
  int seed,
) {
  final height = 40 + (hash01(seed, 1) * 40).floor();
  final top = ground - height * px;
  _rect(canvas, paint, _bark, x, top, px * 4, height * px);
  _rect(canvas, paint, _barkLight, x, top, px, height * px);
  _rect(canvas, paint, _barkDark, x + px * 3, top, px, height * px);
  for (var y = 6; y < height - 10; y += 7) {
    _rect(canvas, paint, _barkDark, x + px, top + y * px, px * 2, px);
  }
  // Twigs with leaf tufts.
  for (var b = 0; b < 3; b++) {
    final by = top + (14 + hash01(seed, b, 2) * (height - 26)) * px;
    final left = hash01(seed, b, 3) < 0.5;
    final bx = left ? x - px * 4 : x + px * 4;
    _rect(canvas, paint, _bark, bx, by, px * 4, px);
    _rect(
      canvas,
      paint,
      _leaf,
      left ? bx - px * 3 : bx + px * 3,
      by - px * 3,
      px * 5,
      px * 4,
    );
    _rect(
      canvas,
      paint,
      _leafLight,
      left ? bx - px * 2 : bx + px * 4,
      by - px * 3,
      px * 2,
      px,
    );
  }
  // Canopy: spiky clumps.
  for (final (dx, dy, half, color) in [
    (0, 2, 10, _leafDark),
    (0, -2, 9, _leaf),
    (-5, -5, 5, _leaf),
    (5, -6, 5, _leaf),
    (0, -8, 5, _leafLight),
  ]) {
    for (var row = -4; row <= 4; row++) {
      final width = half - row.abs() + (hash01(seed, row, dx + 9) * 2).floor();
      if (width <= 0) continue;
      _rect(
        canvas,
        paint,
        color,
        x + px * 2 + (dx - width) * px,
        top + (dy + row) * px,
        width * 2 * px,
        px,
      );
    }
  }
  // Fronds hanging down from the top.
  for (var f = 0; f < 4; f++) {
    final fx = x + px * 2 + (-9 + f * 6) * px;
    _rect(canvas, paint, _leafDark, fx, top + px * 5, px, px * (3 + f % 2 * 2));
  }
}

void _vine(
  Canvas canvas,
  Paint paint,
  double x,
  double y,
  int length,
  double px,
  double time,
  int seed,
) {
  for (var i = 0; i < length; i++) {
    final sway = (math.sin(time * 1.5 + seed + i * 0.25) * (i / length) * 1.6)
        .round();
    final vx = x + sway * px;
    _rect(canvas, paint, i.isEven ? _leafDark : _leaf, vx, y + i * px, px, px);
    if (i % 4 == 2) {
      _rect(
        canvas,
        paint,
        _leafLight,
        vx + (i % 8 == 2 ? px : -px),
        y + i * px,
        px,
        px,
      );
    }
  }
}

void _lantern(
  Canvas canvas,
  Paint paint,
  double x,
  double y,
  double px,
  double time,
  int seed,
) {
  final flicker =
      math.sin(time * 9 + seed * 3) * 0.5 + math.sin(time * 17 + seed) * 0.3;
  final r = 12 + flicker.round();
  _disc(canvas, paint, const Color(0x22FFB347), x, y, r + 6, px);
  _disc(canvas, paint, const Color(0x33FFC870), x, y, r, px);
  _rect(canvas, paint, const Color(0xFF2A1A10), x, y - px * 8, px, px * 5);
  _rect(
    canvas,
    paint,
    const Color(0xFF6B4A2A),
    x - px * 2,
    y - px * 3,
    px * 5,
    px,
  );
  _rect(
    canvas,
    paint,
    const Color(0xFFFFB02E),
    x - px,
    y - px * 2,
    px * 3,
    px * 4,
  );
  _rect(canvas, paint, const Color(0xFFFFF3A0), x, y - px, px, px * 2);
  _rect(
    canvas,
    paint,
    const Color(0xFF6B4A2A),
    x - px * 2,
    y + px * 2,
    px * 5,
    px,
  );
}

void _dirtTexture(
  Canvas canvas,
  Paint paint,
  double x,
  double y,
  double w,
  double h,
  double px,
) {
  final cols = (w / (px * 4)).ceil();
  final rows = (h / (px * 4)).ceil();
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      final n = hash01(c, r, 13);
      final cx = x + c * px * 4;
      final cy = y + r * px * 4;
      if (n < 0.18) {
        _rect(canvas, paint, _dirtDark, cx, cy, px * 2, px);
      } else if (n < 0.28) {
        _rect(canvas, paint, _dirtLight, cx + px, cy + px * 2, px * 2, px);
      } else if (n < 0.31) {
        _rect(canvas, paint, _stone, cx, cy, px * 3, px * 2);
        _rect(canvas, paint, _stoneDark, cx, cy + px * 2, px * 3, px);
      }
    }
  }
}

/// The ground: a grassy hill whose overhang shelters a lantern-lit cave.
void _hill(
  Canvas canvas,
  double w,
  double h,
  double px,
  double cameraPx,
  double time,
  Paint paint,
) {
  final top = h * 0.74 + cameraPx * 0.5;
  if (top > h + px * 10) return;
  final column = px * 2;
  double surface(double x) {
    final i = (x / column).floor();
    return top -
        (6 * math.sin(i * 0.06) + 3 * math.sin(i * 0.19 + 1)).round() * px;
  }

  for (var x = 0.0; x < w; x += column) {
    final i = (x / column).floor();
    final y = surface(x);
    _rect(canvas, paint, _dirt, x, y, column, h - y + px);
    _rect(canvas, paint, _grass, x, y, column, px * 3);
    _rect(canvas, paint, _grassLight, x, y, column, px);
    final drip = (hash01(i, 17) * 4).floor();
    _rect(canvas, paint, _grassDark, x, y + px * 3, column, px * drip);
    if (hash01(i, 18) < 0.25) {
      _rect(canvas, paint, _grassLight, x, y - px * 2, px, px * 2);
    }
    if (hash01(i, 19) < 0.05) {
      _rect(
        canvas,
        paint,
        hash01(i, 20) < 0.5 ? const Color(0xFFFF6FA8) : const Color(0xFFFFE066),
        x,
        y - px * 3,
        px,
        px,
      );
    }
  }
  _dirtTexture(canvas, paint, 0, top + px * 6, w, h - top, px);
  // The cave under the overhang.
  final caveTop = top + px * 22;
  final caveBottom = h - px * 10;
  if (caveBottom - caveTop > px * 12) {
    final left = w * 0.3;
    final right = w * 0.97;
    for (var x = left; x < right; x += column) {
      final i = (x / column).floor();
      final edge = (math.sin(i * 0.35) * 2 + hash01(i, 21) * 2).floor() * px;
      final ramp = math.min((x - left) / px, 14.0) * px;
      final y0 = caveTop + edge + math.max(0.0, px * 14 - ramp);
      final y1 = caveBottom - (hash01(i, 22) * 2).floor() * px;
      if (y1 <= y0) continue;
      _rect(canvas, paint, _caveWall, x, y0, column, y1 - y0);
      if (hash01(i, 23) < 0.3) {
        _rect(
          canvas,
          paint,
          _caveWallLight,
          x,
          y0 + (y1 - y0) * hash01(i, 24),
          column,
          px * 2,
        );
      }
    }
    // Wooden back wall in the middle of the cave.
    for (var y = caveTop + px * 16; y < caveBottom - px * 2; y += px * 4) {
      _rect(
        canvas,
        paint,
        const Color(0xFF5A3A22),
        w * 0.48,
        y,
        w * 0.36,
        px * 3,
      );
      _rect(
        canvas,
        paint,
        const Color(0xFF47301C),
        w * 0.48,
        y + px * 3,
        w * 0.36,
        px,
      );
    }
    // A table and a chest.
    final floor = caveBottom - px * 2;
    _rect(
      canvas,
      paint,
      const Color(0xFF9A6A3A),
      w * 0.52,
      floor - px * 7,
      px * 14,
      px * 2,
    );
    _rect(
      canvas,
      paint,
      const Color(0xFF6E4A28),
      w * 0.53,
      floor - px * 5,
      px * 2,
      px * 5,
    );
    _rect(
      canvas,
      paint,
      const Color(0xFF6E4A28),
      w * 0.52 + px * 11,
      floor - px * 5,
      px * 2,
      px * 5,
    );
    _rect(
      canvas,
      paint,
      const Color(0xFF8C5A2B),
      w * 0.72,
      floor - px * 7,
      px * 10,
      px * 7,
    );
    _rect(
      canvas,
      paint,
      const Color(0xFF5C3A1C),
      w * 0.72,
      floor - px * 5,
      px * 10,
      px,
    );
    _rect(
      canvas,
      paint,
      const Color(0xFFE8C04A),
      w * 0.72 + px * 4,
      floor - px * 5,
      px * 2,
      px * 2,
    );
    // Cave floor with grass.
    _rect(
      canvas,
      paint,
      _dirt,
      left,
      caveBottom,
      right - left,
      h - caveBottom + px,
    );
    _rect(canvas, paint, _grass, left, caveBottom, right - left, px * 2);
    for (var t = 0; t < 4; t++) {
      _lantern(
        canvas,
        paint,
        w * (0.42 + t * 0.15),
        caveTop + px * (24 + (t % 2) * 6),
        px,
        time,
        t,
      );
    }
    for (var v = 0; v < 14; v++) {
      _vine(
        canvas,
        paint,
        left + (right - left) * hash01(v, 25),
        caveTop + px * 2,
        10 + (hash01(v, 26) * 22).floor(),
        px,
        time,
        v,
      );
    }
  }
  // Vines over the hill's left edge and tall trees on top.
  for (var v = 0; v < 6; v++) {
    final x = w * (0.04 + v * 0.04);
    _vine(canvas, paint, x, surface(x) + px * 3, 8 + v * 3, px, time, v + 40);
  }
  for (final (t, seed) in [(0.14, 1), (0.55, 2), (0.88, 3)]) {
    _tree(canvas, paint, w * t, surface(w * t), px, seed);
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
  final cameraUnits = cameraPx / unit;
  final first = ((cameraUnits * 0.6) / spacing).floor() - 1;
  for (var k = first; k < first + 4; k++) {
    if (k < 1) continue;
    final y =
        h - (k * spacing - cameraUnits * 0.6) * unit + math.sin(time + k) * px;
    final left = hash01(k, 7) < 0.5;
    final width = (40 + hash01(k, 8) * 30).floor() * px;
    final x = left ? -px * 4 : w - width + px * 4;
    double depthAt(double t) =>
        (math.sin(t * math.pi) * 18).floor() * px + px * 4;
    for (var c = 0.0; c < width; c += px * 2) {
      final depth = depthAt(c / width);
      _rect(canvas, paint, _dirt, x + c, y, px * 2, depth);
      if (hash01(k, c ~/ px, 27) < 0.3) {
        _rect(canvas, paint, _dirtDark, x + c, y + depth * 0.5, px * 2, px);
      }
      _rect(canvas, paint, _grass, x + c, y, px * 2, px * 3);
      _rect(canvas, paint, _grassLight, x + c, y, px * 2, px);
    }
    for (var v = 0; v < 4; v++) {
      final t = 0.2 + v * 0.2;
      _vine(
        canvas,
        paint,
        x + width * t,
        y + depthAt(t) - px,
        6 + (hash01(k, v, 28) * 12).floor(),
        px,
        time,
        k * 5 + v,
      );
    }
    if (hash01(k, 9) < 0.75) {
      _tree(canvas, paint, x + width * 0.5, y, px, k + 10);
    }
  }
}
