import 'dart:math' as math;

import 'noise.dart';
import 'pixel_image.dart';
import 'sky_pixels.dart' show bayer;

typedef Spot = (double, double);

/// A region of the plane, inside the box [left], [top], [right], [bottom].
class Shape {
  const Shape(this.has, this.left, this.top, this.right, this.bottom);

  final bool Function(double x, double y) has;
  final double left;
  final double top;
  final double right;
  final double bottom;

  Shape operator |(Shape other) => Shape(
    (x, y) => has(x, y) || other.has(x, y),
    math.min(left, other.left),
    math.min(top, other.top),
    math.max(right, other.right),
    math.max(bottom, other.bottom),
  );

  Shape operator &(Shape other) => Shape(
    (x, y) => has(x, y) && other.has(x, y),
    math.max(left, other.left),
    math.max(top, other.top),
    math.min(right, other.right),
    math.min(bottom, other.bottom),
  );

  Shape operator -(Shape other) =>
      Shape((x, y) => has(x, y) && !other.has(x, y), left, top, right, bottom);
}

/// An ellipse about ([cx], [cy]), turned by [turn].
Shape oval(double cx, double cy, double rx, double ry, [double turn = 0]) {
  final cos = math.cos(turn);
  final sin = math.sin(turn);
  final reach = turn == 0 ? null : math.max(rx, ry);
  return Shape(
    (x, y) {
      final u = ((x - cx) * cos + (y - cy) * sin) / rx;
      final v = ((y - cy) * cos - (x - cx) * sin) / ry;
      return u * u + v * v <= 1;
    },
    cx - (reach ?? rx),
    cy - (reach ?? ry),
    cx + (reach ?? rx),
    cy + (reach ?? ry),
  );
}

Shape box(double left, double top, double right, double bottom) => Shape(
  (x, y) => x >= left && x <= right && y >= top && y <= bottom,
  left,
  top,
  right,
  bottom,
);

/// The polygon through [corners].
Shape polygon(List<Spot> corners) {
  final xs = corners.map((c) => c.$1);
  final ys = corners.map((c) => c.$2);
  // Pixels come row by row, so the crossings of a row are kept.
  var row = double.nan;
  var crossings = <double>[];
  return Shape(
    (x, y) {
      if (y != row) {
        row = y;
        crossings = [];
        for (var i = 0; i < corners.length; i++) {
          final (x0, y0) = corners[i];
          final (x1, y1) = corners[(i + 1) % corners.length];
          if ((y0 > y) == (y1 > y)) continue;
          crossings.add(x0 + (x1 - x0) * (y - y0) / (y1 - y0));
        }
      }
      var inside = false;
      for (final at in crossings) {
        if (at > x) inside = !inside;
      }
      return inside;
    },
    xs.reduce(math.min),
    ys.reduce(math.min),
    xs.reduce(math.max),
    ys.reduce(math.max),
  );
}

/// A smooth closed outline through [points].
Shape blob(List<Spot> points) => polygon(curve(points, closed: true));

/// A smooth line through [points], eight steps between each pair.
List<Spot> curve(List<Spot> points, {bool closed = false}) {
  final n = points.length;
  Spot at(int i) =>
      closed ? points[(i + n) % n] : points[i.clamp(0, n - 1).toInt()];
  double mix(double a, double b, double c, double d, double t) =>
      0.5 *
      (2 * b +
          (c - a) * t +
          (2 * a - 5 * b + 4 * c - d) * t * t +
          (3 * b - a - 3 * c + d) * t * t * t);
  return [
    for (var i = 0; i < (closed ? n : n - 1); i++)
      for (var k = 0; k < 8; k++)
        (
          mix(at(i - 1).$1, at(i).$1, at(i + 1).$1, at(i + 2).$1, k / 8),
          mix(at(i - 1).$2, at(i).$2, at(i + 1).$2, at(i + 2).$2, k / 8),
        ),
    if (!closed) points.last,
  ];
}

/// A tube along the smooth line through [points], [r] thick at its start and
/// [end] at its end.
Shape tube(List<Spot> points, double r, [double? end]) {
  final line = curve(points);
  final last = end ?? r;
  final most = math.max(r, last);
  final xs = line.map((c) => c.$1);
  final ys = line.map((c) => c.$2);
  return Shape(
    (x, y) {
      for (var i = 1; i < line.length; i++) {
        final (x0, y0) = line[i - 1];
        final dx = line[i].$1 - x0;
        final dy = line[i].$2 - y0;
        final length = dx * dx + dy * dy;
        final t = length == 0
            ? 0.0
            : (((x - x0) * dx + (y - y0) * dy) / length).clamp(0.0, 1.0);
        final ox = x - x0 - dx * t;
        final oy = y - y0 - dy * t;
        final thick = r + (last - r) * (i - 1 + t) / (line.length - 1);
        if (ox * ox + oy * oy <= thick * thick) return true;
      }
      return false;
    },
    xs.reduce(math.min) - most,
    ys.reduce(math.min) - most,
    xs.reduce(math.max) + most,
    ys.reduce(math.max) + most,
  );
}

/// Paints rounded, lit shapes in pixel art. Everything is measured in units
/// of [scale] pixels from pixel ([left], [top]).
///
/// Colours come in ramps, lightest first; the last one is the outline.
class FormPainter {
  FormPainter(
    this.image, {
    required this.left,
    required this.top,
    required this.scale,
    this.solid,
    this.seed = 0,
  });

  final PixelImage image;
  final int left;
  final int top;
  final double scale;

  /// Which pixels the ball bounces off, where that matters.
  final List<bool>? solid;
  final int seed;

  double noise(double x, double y, double cell, [int salt = 0]) =>
      smoothNoise(
        x / cell + 64,
        y / cell + 64,
        period: 9973,
        seed: seed + salt,
      ) -
      0.5;

  int px(double x) => left + (x * scale).floor();
  int py(double y) => top + (y * scale).floor();

  /// Paints [shape] as if it bulged out of the picture, rounded off over
  /// [round] units from its edge and lit from the upper left. [base] and
  /// [tone] darken it by steps of the ramp; [color] may repaint a pixel.
  void form(
    Shape shape,
    List<int> ramp, {
    double round = 8,
    double base = 0,
    double Function(double x, double y)? tone,
    int? Function(double x, double y, double tone)? color,
    bool outline = true,
    bool firm = false,
  }) {
    final x0 = math.max(0, px(shape.left) - 1);
    final y0 = math.max(0, py(shape.top) - 1);
    final x1 = math.min(image.width - 1, px(shape.right) + 1);
    final y1 = math.min(image.height - 1, py(shape.bottom) + 1);
    final w = x1 - x0 + 3;
    final h = y1 - y0 + 3;
    if (w < 4 || h < 4) return;
    // How far each pixel is from the edge, in thirds of a pixel.
    final deep = List.filled(w * h, 0);
    for (var j = 1; j < h - 1; j++) {
      final y = (y0 + j - 1 + 0.5 - top) / scale;
      for (var i = 1; i < w - 1; i++) {
        final x = (x0 + i - 1 + 0.5 - left) / scale;
        if (!shape.has(x, y)) continue;
        final at = j * w + i;
        deep[at] =
            1 +
            math.min(
              math.min(deep[at - 1] + 2, deep[at - w] + 2),
              math.min(deep[at - w - 1] + 3, deep[at - w + 1] + 3),
            );
      }
    }
    for (var j = h - 2; j > 0; j--) {
      for (var i = w - 2; i > 0; i--) {
        final at = j * w + i;
        if (deep[at] == 0) continue;
        deep[at] = math.min(
          deep[at],
          1 +
              math.min(
                math.min(deep[at + 1] + 2, deep[at + w] + 2),
                math.min(deep[at + w + 1] + 3, deep[at + w - 1] + 3),
              ),
        );
      }
    }
    final reach = math.max(1.0, round * scale);
    double height(int at) {
      final d = math.min(1.0, deep[at] / 3 / reach);
      return math.sqrt(1 - (1 - d) * (1 - d)) * reach;
    }

    final tones = ramp.length - 1;
    for (var j = 1; j < h - 1; j++) {
      for (var i = 1; i < w - 1; i++) {
        final at = j * w + i;
        if (deep[at] == 0) continue;
        final ix = x0 + i - 1;
        final iy = y0 + j - 1;
        if (firm) solid?[iy * image.width + ix] = true;
        if (outline && deep[at] <= 3) {
          image.put(ix, iy, ramp.last);
          continue;
        }
        final gx =
            (height(at + 1) -
                height(at - 1) +
                (height(at + 1 - w) - height(at - 1 - w)) / 2 +
                (height(at + 1 + w) - height(at - 1 + w)) / 2) /
            4;
        final gy =
            (height(at + w) -
                height(at - w) +
                (height(at + w - 1) - height(at - w - 1)) / 2 +
                (height(at + w + 1) - height(at - w + 1)) / 2) /
            4;
        final n = math.sqrt(gx * gx + gy * gy + 1);
        final lit = (gx * 0.55 + gy * 0.7 + 0.46) / n;
        final x = (ix + 0.5 - left) / scale;
        final y = (iy + 0.5 - top) / scale;
        var shade = (0.98 - lit) * (tones - 1) * 0.62 + base;
        // A little light bounces back into the darkest edge.
        if (lit < -0.45) shade -= 0.9;
        shade += tone?.call(x, y) ?? 0;
        image.put(
          ix,
          iy,
          color?.call(x, y, shade) ?? pick(ramp, shade, ix, iy),
        );
      }
    }
  }

  int pick(List<int> ramp, double tone, int x, int y) =>
      ramp[(tone + (bayer(x, y) - 0.5) * 0.7).round().clamp(
        0,
        ramp.length - 2,
      )];

  /// A line [thick] pixels wide along the smooth line through [points].
  void wire(List<Spot> points, int color, {int thick = 1}) {
    final line = curve(points);
    for (var i = 1; i < line.length; i++) {
      final (ax, ay) = line[i - 1];
      final (bx, by) = line[i];
      final steps = (math.max((bx - ax).abs(), (by - ay).abs()) * scale * 1.5)
          .ceil();
      for (var s = 0; s <= steps; s++) {
        final t = steps == 0 ? 0.0 : s / steps;
        final x = px(ax + (bx - ax) * t);
        final y = py(ay + (by - ay) * t);
        for (var j = 0; j < thick; j++) {
          for (var i = 0; i < thick; i++) {
            image.put(x + i, y + j, color);
          }
        }
      }
    }
  }

  /// A block of [w] by [h] pixels at ([x], [y]).
  void dab(double x, double y, int color, {int w = 1, int h = 1}) {
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        image.put(px(x) + i, py(y) + j, color);
      }
    }
  }

  /// Dithered light about ([cx], [cy]), only where nothing is painted.
  void glow(double cx, double cy, double rx, double ry, int color) {
    for (var y = py(cy - ry); y <= py(cy + ry); y++) {
      for (var x = px(cx - rx); x <= px(cx + rx); x++) {
        final u = ((x + 0.5 - left) / scale - cx) / rx;
        final v = ((y + 0.5 - top) / scale - cy) / ry;
        final d = math.sqrt(u * u + v * v);
        if ((1 - d) * 0.8 > bayer(x, y)) image.under(x, y, color);
      }
    }
  }

  /// A lit bulb with a shine.
  void bulb(double x, double y, double r, List<int> ramp) {
    form(oval(x, y, r, r), ramp, round: r);
    dab(x - r * 0.45, y - r * 0.5, 0xFFFFFFFF);
  }
}
