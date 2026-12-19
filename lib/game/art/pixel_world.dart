import 'dart:math' as math;
import 'dart:ui';

import 'noise.dart';

/// Pixel Lands: detailed 32-bit sandbox pixel art in daylight. A light blue
/// dithered sky with a big rayed sun and puffy clouds, floating islands with
/// roots, round-crowned trees, and a grassy hill whose overhang shelters a
/// lantern-lit cave that opens to the sky. The scene is drawn in 240 fine
/// pixels across; the game scales it up without smoothing.
void paintPixelWorld(
  Canvas canvas,
  Size size,
  double cameraPx,
  double unit,
  double time,
) {
  final px = size.width / 240;
  canvas.save();
  canvas.scale(px);
  final art = _Art(
    canvas,
    240,
    size.height / px,
    cameraPx / px,
    unit / px,
    time,
  );
  art.sky();
  art.sun();
  art.clouds();
  art.islands();
  art.ground();
  canvas.restore();
}

// Palette.
const _outline = Color(0xFF2B1A10);
const _grass = Color(0xFF45B84A);
const _grassLight = Color(0xFF7DDB5E);
const _grassDark = Color(0xFF2A8A3A);
const _dirt = Color(0xFF8B5A36);
const _dirtDark = Color(0xFF6A4128);
const _dirtLight = Color(0xFFA8714A);
const _caveWall = Color(0xFF4A2F1E);
const _caveDeep = Color(0xFF35200F);
const _stone = Color(0xFF7E7F8A);
const _stoneDark = Color(0xFF55566A);
const _stoneLight = Color(0xFF9FA0AC);
const _bark = Color(0xFF9B6B43);
const _barkDark = Color(0xFF6B4528);
const _barkLight = Color(0xFFB98559);
const _leafOutline = Color(0xFF1B5A27);
const _leaf = Color(0xFF2F8F3E);
const _leafMid = Color(0xFF3FA84A);
const _leafLight = Color(0xFF6CCB5A);

class _Art {
  _Art(this.c, this.w, this.h, this.camera, this.unit, this.time);

  final Canvas c;
  final double w; // 240 fine pixels.
  final double h;
  final double camera; // Camera bottom in fine pixels.
  final double unit; // One world unit in fine pixels.
  final double time;
  final Paint p = Paint();

  void rect(Color color, double x, double y, double rw, double rh) {
    p.color = color;
    c.drawRect(Rect.fromLTWH(x.floorToDouble(), y.floorToDouble(), rw, rh), p);
  }

  void disc(Color color, double cx, double cy, double r) {
    p.color = color;
    final ri = r.floor();
    for (var y = -ri; y <= ri; y++) {
      final half = math.sqrt(r * r - y * y).floor();
      c.drawRect(
        Rect.fromLTWH(
          (cx - half).floorToDouble(),
          (cy + y).floorToDouble(),
          half * 2 + 1,
          1,
        ),
        p,
      );
    }
  }

  // --- Sky -----------------------------------------------------------------

  void sky() {
    const top = Color(0xFF3F8FDE);
    const bottom = Color(0xFF8ED2F0);
    final lift = (camera / (h * 8)).clamp(0.0, 0.5);
    const bands = 18;
    final band = h / bands;
    for (var i = 0; i < bands; i++) {
      final t = i / (bands - 1);
      final color = Color.lerp(
        Color.lerp(top, bottom, t)!,
        const Color(0xFF2456B8),
        lift * (1 - t),
      )!;
      rect(color, 0, i * band, w, band + 1);
      // Light dot dither along each band, like the printed sky.
      if (i.isEven) {
        p.color = Color.lerp(color, const Color(0xFFFFFFFF), 0.12)!;
        for (var x = (i % 4).toDouble(); x < w; x += 4) {
          c.drawRect(
            Rect.fromLTWH(x, (i * band + band * 0.5).floorToDouble(), 1, 1),
            p,
          );
        }
      }
    }
  }

  void sun() {
    const cx = 168.0;
    final cy = 58 + camera * 0.03;
    if (cy > h + 60) return;
    // Long thin rays, slowly turning.
    final ray = Paint()..strokeWidth = 1.2;
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8 + time * 0.05;
      final length = i.isEven ? 50.0 : 34.0;
      ray.color = const Color(0x55FFF8D0);
      c.drawLine(
        Offset(cx + math.cos(a) * 18, cy + math.sin(a) * 18),
        Offset(cx + math.cos(a) * length, cy + math.sin(a) * length),
        ray,
      );
    }
    disc(const Color(0x30FFFFE6), cx, cy, 28);
    disc(const Color(0x55FFFBD8), cx, cy, 21);
    disc(const Color(0xFFFFF5C0), cx, cy, 16);
    disc(const Color(0xFFFFFBE6), cx, cy, 13);
  }

  void cloud(double x, double y, double scale, int seed) {
    final puffs = <(double, double, double)>[];
    final count = 5 + (hash01(seed, 1) * 4).floor();
    for (var i = 0; i < count; i++) {
      final t = i / (count - 1);
      final r =
          (7 + 9 * math.sin(t * math.pi) + hash01(seed, i, 2) * 4) * scale;
      puffs.add((x + t * 70 * scale, y - r * 0.55, r));
    }
    // Shadow pass, body, then highlights.
    for (final (px, py, r) in puffs) {
      disc(const Color(0xFFB4CFEA), px + 2, py + 3, r);
    }
    for (final (px, py, r) in puffs) {
      disc(const Color(0xFFE8F2FB), px, py, r);
    }
    for (final (px, py, r) in puffs) {
      disc(const Color(0xFFFFFFFF), px - r * 0.2, py - r * 0.25, r * 0.7);
    }
    rect(const Color(0xFFD2E3F4), x - 6 * scale, y, 82 * scale, 3 * scale);
  }

  void clouds() {
    for (var i = 0; i < 5; i++) {
      final scale = 0.6 + hash01(i, 5) * 0.6;
      final span = w + 140;
      final x = (hash01(i, 6) * span + time * (1.5 + i * 0.6)) % span - 100;
      final y = h * (0.12 + 0.13 * i) + (camera * 0.12) % (h * 0.5);
      if (y > h * 0.7) continue;
      cloud(x, y, scale, i);
    }
  }

  // --- Plants --------------------------------------------------------------

  /// A round, bushy crown with an outline, texture and a lit side.
  void crown(double cx, double cy, double r, int seed) {
    disc(_leafOutline, cx, cy, r + 1);
    disc(_leaf, cx, cy, r);
    disc(_leafMid, cx - r * 0.15, cy - r * 0.15, r * 0.78);
    for (var i = 0; i < (r * 2.2).floor(); i++) {
      final a = hash01(seed, i, 1) * math.pi * 2;
      final d = hash01(seed, i, 2) * r * 0.9;
      rect(
        hash01(seed, i, 3) < 0.5 ? _leaf : _leafLight,
        cx + math.cos(a) * d,
        cy + math.sin(a) * d,
        2,
        1,
      );
    }
    disc(_leafLight, cx - r * 0.35, cy - r * 0.4, r * 0.28);
    // Bumpy edge.
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5 + seed;
      disc(
        _leafMid,
        cx + math.cos(a) * r * 0.92,
        cy + math.sin(a) * r * 0.92,
        r * 0.22,
      );
    }
  }

  void tree(double x, double ground, int seed) {
    final height = 70 + hash01(seed, 1) * 40;
    final top = ground - height;
    const trunk = 7.0;
    // Root flare.
    rect(_barkDark, x - 3, ground - 3, trunk + 6, 3);
    rect(_bark, x - 2, ground - 5, trunk + 4, 2);
    // Trunk with outline and a lit stripe.
    rect(_outline, x - 1, top, trunk + 2, height);
    rect(_bark, x, top, trunk, height);
    rect(_barkLight, x + 1, top, 2, height);
    rect(_barkDark, x + trunk - 2, top, 2, height);
    for (
      var y = top + 8;
      y < ground - 6;
      y += 9 + hash01(seed, y.floor()) * 6
    ) {
      rect(_barkDark, x + 2, y, 3, 1);
    }
    // Branch stubs with small leaf clumps.
    for (var b = 0; b < 2; b++) {
      final by = top + height * (0.3 + 0.25 * b + hash01(seed, b, 4) * 0.1);
      final left = (b + seed).isEven;
      final bx = left ? x - 9 : x + trunk;
      rect(_outline, bx, by - 1, 9, 4);
      rect(_bark, bx, by, 9, 2);
      crown(left ? bx - 3 : bx + 12, by - 2, 6, seed * 3 + b);
    }
    crown(x + trunk / 2, top - 6, 17 + hash01(seed, 5) * 4, seed);
  }

  void bush(double x, double ground, int seed) {
    final r = 7 + hash01(seed, 1) * 5;
    disc(_leafOutline, x, ground - r * 0.6, r + 1);
    disc(const Color(0xFF2A7A36), x, ground - r * 0.6, r);
    disc(_leaf, x - r * 0.25, ground - r * 0.8, r * 0.6);
    rect(_grassDark, x - r, ground - 1, r * 2, 2);
  }

  void mushroom(double x, double ground, bool red) {
    rect(const Color(0xFFEDE3CF), x, ground - 4, 2, 4);
    rect(
      red ? const Color(0xFFD64535) : const Color(0xFFB98A62),
      x - 2,
      ground - 6,
      6,
      2,
    );
    rect(
      red ? const Color(0xFFE8705E) : const Color(0xFFD1A57E),
      x - 1,
      ground - 7,
      4,
      1,
    );
    if (red) rect(const Color(0xFFFFFFFF), x, ground - 6, 1, 1);
  }

  void tufts(double x0, double x1, double Function(double) surface, int seed) {
    for (var x = x0; x < x1; x += 1) {
      final n = hash01(seed, x.floor(), 9);
      final y = surface(x);
      if (n < 0.12) {
        final tall = 2 + (n * 40).floor();
        rect(_grassLight, x, y - tall, 1, tall.toDouble());
      } else if (n < 0.14) {
        rect(_grassDark, x, y - 6, 1, 6);
        rect(
          hash01(seed, x.floor(), 8) < 0.5
              ? const Color(0xFFFFD34A)
              : const Color(0xFFFF9A3C),
          x - 1,
          y - 8,
          3,
          2,
        );
      } else if (n < 0.145) {
        mushroom(x, y, hash01(seed, x.floor(), 7) < 0.4);
      }
    }
  }

  void vine(double x, double y, int length, int seed) {
    for (var i = 0; i < length; i++) {
      final sway = (math.sin(time * 1.4 + seed + i * 0.22) * (i / length) * 1.5)
          .round();
      rect(i.isEven ? _grassDark : _grass, x + sway, y + i, 1, 1);
      if (i % 4 == 1) {
        rect(_grassLight, x + sway + (i % 8 == 1 ? 1 : -1), y + i, 1, 1);
      }
    }
  }

  void root(double x, double y, int length, int seed) {
    var cx = x;
    for (var i = 0; i < length; i++) {
      if (hash01(seed, i, 3) < 0.3) cx += hash01(seed, i, 4) < 0.5 ? -1 : 1;
      rect(i.isEven ? _barkDark : _dirtDark, cx, y + i, 1, 1);
    }
  }

  void lantern(double x, double y, int seed) {
    final flicker =
        math.sin(time * 9 + seed * 3) * 0.6 + math.sin(time * 17 + seed);
    disc(const Color(0x1EFFC060), x + 1, y + 3, 15 + flicker * 0.7);
    disc(const Color(0x30FFD080), x + 1, y + 3, 9 + flicker * 0.4);
    for (var i = 0; i < 9; i += 2) {
      rect(const Color(0xFF3A3A44), x + 1, y - 10 + i, 1, 1);
    }
    rect(const Color(0xFF2A2A30), x - 1, y - 1, 5, 2);
    rect(const Color(0xFF2A2A30), x - 1, y, 1, 6);
    rect(const Color(0xFF2A2A30), x + 3, y, 1, 6);
    rect(const Color(0xFFFFE08A), x, y + 1, 3, 4);
    rect(const Color(0xFFFFFFE0), x + 1, y + 2, 1, 2);
    rect(const Color(0xFF2A2A30), x - 1, y + 6, 5, 1);
  }

  void dirtTexture(double x0, double y0, double x1, double y1, int seed) {
    for (var y = y0; y < y1; y += 3) {
      for (var x = x0; x < x1; x += 3) {
        final n = hash01(seed + x.floor(), y.floor(), 13);
        if (n < 0.12) {
          rect(_dirtDark, x, y, 2, 1);
        } else if (n < 0.2) {
          rect(_dirtLight, x, y, 1, 1);
        } else if (n < 0.225) {
          rect(_stoneDark, x, y + 1, 4, 1);
          rect(_stone, x, y - 1, 4, 2);
          rect(_stoneLight, x, y - 1, 2, 1);
        }
      }
    }
  }

  void bricks(double x0, double y0, int cols, int rows) {
    for (var r = 0; r < rows; r++) {
      for (var col = 0; col < cols; col++) {
        final x = x0 + col * 8 + (r.isOdd ? 4 : 0);
        final y = y0 + r * 4;
        rect(_stoneDark, x, y, 8, 4);
        rect(_stone, x, y, 7, 3);
        rect(_stoneLight, x, y, 7, 1);
      }
    }
  }

  // --- Floating islands ---------------------------------------------------

  void islands() {
    const spacing = 7.0;
    final cam = camera / unit * 0.6;
    final first = (cam / spacing).floor() - 1;
    for (var k = first; k < first + 4; k++) {
      if (k < 1) continue;
      final y = h - (k * spacing - cam) * unit + math.sin(time * 0.8 + k) * 1.5;
      final width = 34 + hash01(k, 8) * 34;
      final x = hash01(k, 7) < 0.5
          ? 8 + hash01(k, 6) * 30
          : w - width - 8 - hash01(k, 6) * 30;
      island(x, y, width, k);
      if (hash01(k, 10) < 0.6) {
        final small = 16 + hash01(k, 11) * 10;
        island(
          x < w / 2 ? x + width + 14 : x - small - 14,
          y - 22,
          small,
          k + 100,
        );
      }
    }
  }

  void island(double x, double y, double width, int seed) {
    double depthAt(double t) =>
        (math.sin(t * math.pi) * (width * 0.32) +
                hash01(seed, (t * 20).floor(), 2) * 3)
            .floorToDouble() +
        3;
    for (var cx = 0.0; cx < width; cx += 1) {
      final d = depthAt(cx / width);
      rect(_outline, x + cx, y, 1, d + 1);
      rect(_dirt, x + cx, y, 1, d);
      if (hash01(seed, cx.floor(), 3) < 0.25) {
        rect(_dirtDark, x + cx, y + d * 0.6, 1, 2);
      }
    }
    dirtTexture(x + 2, y + 4, x + width - 2, y + width * 0.25, seed);
    rect(_grassDark, x - 1, y, width + 2, 4);
    rect(_grass, x - 1, y, width + 2, 3);
    rect(_grassLight, x, y, width, 1);
    tufts(x, x + width, (_) => y, seed);
    for (var r = 0; r < (width / 9).floor(); r++) {
      final t = 0.15 + r * 0.7 / (width / 9).floor();
      root(
        x + width * t,
        y + depthAt(t),
        4 + (hash01(seed, r, 5) * 12).floor(),
        seed * 7 + r,
      );
    }
    vine(x + width - 2, y + 2, 8 + (hash01(seed, 6) * 14).floor(), seed);
    if (hash01(seed, 9) < 0.6) {
      final rx = x + width * (0.3 + hash01(seed, 12) * 0.4);
      final ry = y + depthAt((rx - x) / width) - 2;
      disc(_stoneDark, rx, ry + 1, 4);
      disc(_stone, rx, ry, 3.5);
      rect(_stoneLight, rx - 2, ry - 2, 2, 1);
    }
  }

  // --- The hill, cave and ground -------------------------------------------

  void ground() {
    final lift = camera * 0.6;
    final base = h * 0.7 + lift; // Hill top.
    if (base > h + 20) return;
    final floor = base + h * 0.17; // Cave and meadow floor.
    final ceiling = base + h * 0.065;
    final lip = 162.0;

    double hillTop(double x) =>
        base -
        (2 * math.sin(x * 0.08) + 1.5 * math.sin(x * 0.21)).roundToDouble() +
        (x > 120 ? (x - 120) * 0.45 : 0);
    double rightTop(double x) =>
        floor -
        4 -
        (x - 150) * 0.07 +
        (math.sin(x * 0.1) * 1.5).roundToDouble();
    double overhangBottom(double x) =>
        ceiling +
        (math.sin(x * 0.3) * 1.5).roundToDouble() +
        (x > 120 ? (x - 120) * 0.25 : 0);

    // Meadow and right-hand ground.
    for (var x = 0.0; x < w; x += 1) {
      final top = x < 150 ? floor : rightTop(x);
      rect(_dirt, x, top, 1, h - top + 1);
    }
    dirtTexture(0, floor + 3, w, h, 21);
    // Cave interior.
    for (var x = 12.0; x < 104; x += 1) {
      final y0 = overhangBottom(x);
      final mouth = x > 92 ? (x - 92) * 0.9 : 0.0;
      rect(_caveWall, x, y0, 1, floor - y0);
      if (x < 30 || mouth > 0) rect(_caveDeep, x, y0, 1, 3);
      if (hash01(x.floor(), 31) < 0.12) {
        rect(_caveDeep, x, y0 + (floor - y0) * hash01(x.floor(), 32), 1, 3);
      }
    }
    bricks(4, floor + 4, 7, 3);
    rect(_stoneDark, 0, ceiling + 6, 12, floor - ceiling - 6);
    bricks(0, ceiling + 10, 1, ((floor - ceiling - 10) / 4).floor());
    // Hill mass with its overhang.
    for (var x = 0.0; x < lip; x += 1) {
      final top = hillTop(x);
      final bottom = x < 12 ? floor : overhangBottom(x);
      if (bottom <= top) continue;
      rect(_dirt, x, top, 1, bottom - top);
      rect(_outline, x, bottom, 1, 1);
    }
    dirtTexture(0, base + 4, lip - 6, ceiling - 1, 5);
    // Grass over everything.
    for (var x = 0.0; x < w; x += 1) {
      final top = x < lip ? hillTop(x) : rightTop(x);
      rect(_grassDark, x, top, 1, 4.0 + (hash01(x.floor(), 41) * 2).floor());
      rect(_grass, x, top, 1, 3);
      rect(_grassLight, x, top, 1, 1);
      if (x < 150 && x > 98) {
        rect(_grass, x, floor, 1, 3);
        rect(_grassLight, x, floor, 1, 1);
      }
    }
    // Overhang lip edge with drooping grass.
    for (var x = 100.0; x < lip; x += 1) {
      rect(_grass, x, overhangBottom(x) - 1, 1, 2);
    }
    // Cave furniture and floor.
    rect(_grass, 12, floor, 88, 2);
    final f = floor;
    rect(const Color(0xFF7A5232), 34, f - 9, 20, 2);
    rect(const Color(0xFF5E3E24), 36, f - 7, 2, 7);
    rect(const Color(0xFF5E3E24), 50, f - 7, 2, 7);
    rect(const Color(0xFF7A5232), 27, f - 7, 4, 1);
    rect(const Color(0xFF5E3E24), 27, f - 6, 1, 6);
    rect(const Color(0xFF5E3E24), 30, f - 12, 1, 12);
    rect(const Color(0xFF7A5232), 57, f - 5, 5, 1);
    rect(const Color(0xFF5E3E24), 57, f - 4, 1, 4);
    rect(const Color(0xFF5E3E24), 61, f - 4, 1, 4);
    // Chest.
    rect(_outline, 72, f - 9, 13, 9);
    rect(const Color(0xFF8C5A2B), 73, f - 8, 11, 8);
    rect(const Color(0xFF6E4420), 73, f - 5, 11, 1);
    rect(const Color(0xFFE8C04A), 77, f - 6, 3, 3);
    mushroom(18, f, true);
    mushroom(22, f, false);
    // Lanterns on chains, vines and roots from the ceiling.
    for (final (lx, seed) in [(36.0, 1), (60.0, 2), (128.0, 3)]) {
      lantern(lx, overhangBottom(lx) + 12, seed);
    }
    for (var v = 0; v < 12; v++) {
      final vx = 16 + hash01(v, 25) * 145;
      vine(vx, overhangBottom(vx) + 1, 6 + (hash01(v, 26) * 22).floor(), v);
    }
    for (var r = 0; r < 5; r++) {
      final rx = 135 + r * 6.0;
      root(
        rx,
        overhangBottom(rx) + 1,
        6 + (hash01(r, 27) * 10).floor(),
        r + 60,
      );
    }
    // Plants on top.
    tufts(0, lip, hillTop, 3);
    tufts(150, w, rightTop, 4);
    tufts(100, 150, (_) => floor, 5);
    bush(70, hillTop(70), 1);
    bush(132, floor, 2);
    bush(234, rightTop(234), 3);
    tree(10, hillTop(10), 1);
    tree(42, hillTop(42), 2);
    tree(182, rightTop(182), 3);
    tree(212, rightTop(212), 4);
    // The deep ground fades to dark.
    final fade = Paint()
      ..shader = Gradient.linear(
        Offset(0, floor + 20),
        Offset(0, floor + h * 0.16),
        const [Color(0x00000000), Color(0xEE0A0604)],
      );
    c.drawRect(Rect.fromLTWH(0, floor + 20, w, h), fade);
  }
}
