import 'dart:math' as math;

import 'forms.dart';
import 'noise.dart';
import 'pixel_image.dart';
import 'sky_pixels.dart' show bayer;

/// Things that several of the worlds of myth are built from. Everything is
/// measured in art pixels and painted [mythScale] times as fine.
const mythScale = 2;

FormPainter mythPainter(PixelImage image, {int seed = 0}) => FormPainter(
  image,
  left: 0,
  top: 0,
  scale: mythScale.toDouble(),
  seed: seed,
);

PixelImage mythLayer(int width, int height) =>
    PixelImage(width * mythScale, height * mythScale);

/// Heaps of round cloud along [base], the light from the upper left.
void cloudBank(
  FormPainter f, {
  required double width,
  required double base,
  required double tall,
  required int seed,
  required List<int> ramp,
  double step = 26,
}) {
  final random = math.Random(seed);
  for (var row = 2; row >= 0; row--) {
    for (var x = -step; x < width + step; x += step * 0.8) {
      final cx = x + random.nextDouble() * step;
      final r = tall * (0.26 + random.nextDouble() * 0.24);
      final cy = base - tall * (0.12 + row * 0.24 * random.nextDouble());
      f.form(
        oval(cx, cy, r * 1.35, r) |
            oval(cx - r * 0.9, cy + r * 0.35, r * 0.8, r * 0.62) |
            oval(cx + r * 0.95, cy + r * 0.3, r * 0.75, r * 0.58),
        ramp,
        round: r * 0.7,
        base: row * 0.35,
        outline: false,
      );
    }
  }
  f.form(
    box(-2, base - tall * 0.14, width + 2, base + tall),
    ramp,
    round: 1,
    base: 1.2,
    outline: false,
  );
}

/// A single cloud [w] wide.
PixelImage smallCloud(int w, int h, List<int> ramp, int seed) {
  final image = mythLayer(w, h);
  final f = mythPainter(image, seed: seed);
  final random = math.Random(seed);
  var shape = oval(w / 2, h * 0.68, w * 0.46, h * 0.26);
  for (var i = 0; i < 5; i++) {
    final x = w * (0.22 + i * 0.14);
    final r = h * (0.2 + random.nextDouble() * 0.2);
    shape = shape | oval(x, h * 0.62 - r * 0.45, r * 1.2, r);
  }
  f.form(shape, ramp, round: h * 0.3, outline: false);
  return image;
}

/// A temple front: steps, a row of fluted columns and a gable.
void templeFront(
  FormPainter f, {
  required double cx,
  required double base,
  required double w,
  required double h,
  required int columns,
  required List<int> stone,
  required List<int> gold,
  int inside = 0xFF3A3450,
  int broken = -1,
}) {
  final left = cx - w / 2;
  for (var i = 0; i < 3; i++) {
    final out = (2 - i) * 2.2;
    f.form(
      box(
        left - out - 3,
        base - 2.0 * (i + 1),
        left + w + out + 3,
        base - 2 * i,
      ),
      stone,
      round: 1.2,
    );
  }
  final foot = base - 6;
  final top = base - h * 0.7;
  if (broken < 0) {
    f.form(box(left + 1, top, left + w - 1, foot), [
      inside,
      inside,
      inside,
    ], outline: false);
  }
  final gap = w / columns;
  final thick = gap * 0.27;
  for (var i = 0; i < columns; i++) {
    final x = left + gap * (i + 0.5);
    final up = i == broken ? top + (foot - top) * 0.45 : top;
    f.form(
      box(x - thick, up, x + thick, foot),
      stone,
      round: thick,
      tone: (px, py) => ((px - x) / thick * 3).round().isEven ? 0.35 : -0.15,
    );
    f.form(box(x - thick - 1, foot - 1.6, x + thick + 1, foot), stone);
    if (i != broken) {
      f.form(box(x - thick - 1.2, top, x + thick + 1.2, top + 2), stone);
    }
  }
  if (broken >= 0) return;
  f.form(box(left - 2, top - 4, left + w + 2, top), stone, round: 1.5);
  for (var x = left; x < left + w; x += 3) {
    f.dab(x, top - 2.5, gold[1], w: 2, h: 2);
  }
  f.form(
    polygon([(left - 4, top - 4), (cx, base - h), (left + w + 4, top - 4)]),
    stone,
    round: 2,
  );
  f.form(
    polygon([
      (left + 5, top - 5.5),
      (cx, base - h + 4),
      (left + w - 5, top - 5.5),
    ]),
    stone,
    base: 1.6,
    outline: false,
  );
  final sun = math.max(1.6, h * 0.055);
  f.form(oval(cx, top - 4 - (h * 0.3 - 4) * 0.42, sun, sun), gold, round: sun);
  for (final x in [left - 3, cx, left + w + 3]) {
    final y = x == cx ? base - h : top - 4;
    f.form(oval(x, y - 1.5, 1.6, 2.2), gold, round: 1.5);
  }
}

/// Rock standing up out of the bottom edge: its outline through [ridge],
/// with ribs and ledges in it.
void crag(FormPainter f, List<Spot> ridge, double bottom, List<int> ramp) {
  f.form(
    polygon([
      ...ridge,
      (ridge.last.$1, bottom + 4),
      (ridge.first.$1, bottom + 4),
    ]),
    ramp,
    round: 9,
    outline: false,
    tone: (x, y) {
      final slant = f.noise(x + y * 0.5, y * 0.25, 5, 1) * 3;
      final ledge = f.noise(x * 0.4, y, 4, 2) * 1.6;
      return slant + ledge + f.noise(x, y, 1.4, 3) * 0.8;
    },
  );
}

/// A pyramid of stone courses, its left side in the light.
void pyramid(
  FormPainter f, {
  required double cx,
  required double base,
  required double w,
  required double h,
  required List<int> ramp,
  List<int>? cap,
  double course = 3,
}) {
  final image = f.image;
  const s = mythScale;
  for (var iy = ((base - h) * s).round(); iy < (base * s).round(); iy++) {
    final down = (iy / s - (base - h)) / h;
    final half = w / 2 * down;
    // The edge between the two faces runs a little right of the middle.
    final edge = cx + w * 0.11 * down;
    final row = (iy / s / course).floor();
    for (
      var ix = ((cx - half) * s).round();
      ix <= ((cx + half) * s).round();
      ix++
    ) {
      final x = ix / s;
      final lit = x < edge;
      final joint =
          (iy / s) % course < 0.5 ||
          (x + (row.isOdd ? course : 0)) % (course * 2) < 0.5;
      final wear = hash01(ix ~/ 5 + row * 7, row, 31);
      var tone = lit ? 0.6 + wear * 0.9 : 2.9 + wear * 0.8;
      if (joint) tone += 0.9;
      // Some stones of the casing are gone near the edges.
      if (x - (cx - half) < 1 && wear > 0.6) continue;
      final colors = cap != null && down < 0.16 ? cap : ramp;
      image.put(
        ix,
        iy,
        colors[(tone + (bayer(ix, iy) - 0.5) * 0.6).round().clamp(
          0,
          colors.length - 1,
        )],
      );
    }
  }
}

/// Dunes, hills or waves: a smooth ridge filled to the bottom, lit along
/// its left slopes.
void hills(
  FormPainter f, {
  required double width,
  required double top,
  required double bottom,
  required double swell,
  required int seed,
  required List<int> ramp,
  double length = 60,
}) {
  final image = f.image;
  const s = mythScale;
  double ridge(double x) =>
      top +
      math.sin(x / length * 2 + seed) * swell * 0.6 +
      math.sin(x / length * 4.7 + seed * 1.7) * swell * 0.3;
  for (var ix = 0; ix < width * s; ix++) {
    final x = ix / s;
    final y0 = ridge(x);
    final slope = ridge(x + 1) - y0;
    for (var iy = math.max(0, (y0 * s).round()); iy < bottom * s; iy++) {
      final deep = iy / s - y0;
      final wave = math.sin((deep * 2.2 + x * 0.35 + slope * 8)) * 0.35;
      final tone =
          (deep < 0.6 ? 0.0 : 1.1) +
          slope * 3.2 +
          deep * 0.055 +
          wave +
          f.noise(x, iy / s, 7) * 1.1;
      image.put(
        ix,
        iy,
        ramp[(tone + (bayer(ix, iy) - 0.5) * 0.8).round().clamp(
          0,
          ramp.length - 1,
        )],
      );
    }
  }
}

/// A disc of light in the sky, with a dithered glow round it.
void skyDisc(
  PixelImage sky, {
  required double cx,
  required double cy,
  required double r,
  required List<int> disc,
  required List<int> glow,
  double reach = 1.8,
}) {
  for (var y = (cy - r * reach).floor(); y <= cy + r * reach; y++) {
    for (var x = (cx - r * reach).floor(); x <= cx + r * reach; x++) {
      final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)) / r;
      if (d <= 1) {
        final tone = d * (disc.length - 1);
        sky.put(
          x,
          y,
          disc[(tone + (bayer(x, y) - 0.5) * 0.7).round().clamp(
            0,
            disc.length - 1,
          )],
        );
        continue;
      }
      final out = (d - 1) / (reach - 1) * glow.length;
      final ring = out.floor();
      if (ring >= glow.length) continue;
      if (bayer(x, y) < (1 - (out - ring)) * 0.75) sky.put(x, y, glow[ring]);
    }
  }
}

/// Turns a picture upside down, pulls it towards [water] and breaks it up
/// along the rows: what it looks like in still water.
PixelImage reflection(PixelImage image, int rows, int water, double depth) {
  final out = PixelImage(image.width, rows);
  int mix(int a, int b, double k) {
    int channel(int shift) =>
        (((a >> shift) & 255) * (1 - k) + ((b >> shift) & 255) * k).round();
    return 0xFF000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
  }

  for (var y = 0; y < rows; y++) {
    final from = image.height - 1 - (y * 1.25).floor();
    final sway = (math.sin(y * 0.9) * (1 + y * 0.035)).round();
    for (var x = 0; x < image.width; x++) {
      final seen = image.at((x + sway).clamp(0, image.width - 1), from);
      final k = (depth + y / rows * 0.35).clamp(0.0, 1.0);
      out.put(x, y, seen == 0 ? water : mix(seen, water, k));
    }
  }
  return out;
}
