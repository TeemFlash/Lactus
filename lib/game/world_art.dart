import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle;

import '../config/game_config.dart';
import '../game_core/worlds.dart';
import 'art/myth_looks.dart';
import 'art/noise.dart';

export 'art/noise.dart' show hash01;

/// A painted backdrop, made outside the game (for example with an image
/// generator) and bundled under `assets/worlds/<name>.jpg`.
///
/// The picture is fitted to the screen width with its bottom on the ground.
/// As the camera climbs it slides down at half speed. Above its top edge an
/// optional seamless [tile] (`<name>_tile.jpg`) repeats forever; without
/// one the sky continues in [top], the average color of the picture's top
/// row, deepening slowly with height.
///
/// An optional [ground] (`<name>_ground.webp`, transparent above the land)
/// is drawn over it and moves with the islands, so the ball can stand on it.
class WorldPicture {
  WorldPicture(
    this.image,
    this.top, {
    this.tile,
    this.ground,
    this.ringSky,
    this.ringLand,
  });

  final Image image;
  final Color top;
  final Image? tile;
  final Image? ground;

  /// The same place all the way round the ball, one pixel to an art pixel:
  /// `<name>_sky.png` and `<name>_land.png` of tool/pixel_home.py.
  final Image? ringSky;
  final Image? ringLand;

  void dispose() {
    ringSky?.dispose();
    ringLand?.dispose();
    image.dispose();
    tile?.dispose();
    ground?.dispose();
  }
}

Future<Image> _decode(String asset) async {
  final data = await rootBundle.load(asset);
  final codec = await instantiateImageCodec(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    targetWidth: 1080,
  );
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

Future<Image?> _optional(String asset) async {
  try {
    return await _decode(asset);
  } catch (_) {
    return null;
  }
}

Future<WorldPicture> loadWorldPicture(String asset) async {
  final tile = await _optional(asset.replaceFirst('.jpg', '_tile.jpg'));
  final ground = await _optional(asset.replaceFirst('.jpg', '_ground.webp'));
  final ringSky = await _optional(asset.replaceFirst('.jpg', '_sky.png'));
  final ringLand = await _optional(asset.replaceFirst('.jpg', '_land.png'));
  final image = await _decode(asset);
  final pixels = await image.toByteData(format: ImageByteFormat.rawRgba);
  var r = 0, g = 0, b = 0;
  if (pixels != null) {
    final row = Uint8List.sublistView(pixels, 0, image.width * 4);
    for (var i = 0; i < row.length; i += 4) {
      r += row[i];
      g += row[i + 1];
      b += row[i + 2];
    }
  }
  final n = math.max(1, image.width);
  return WorldPicture(
    image,
    Color.fromARGB(255, r ~/ n, g ~/ n, b ~/ n),
    tile: tile,
    ground: ground,
    ringSky: ringSky,
    ringLand: ringLand,
  );
}

/// Draws [picture] for a camera at [camera] world units. Without [sky] only
/// the ground layer is drawn, over whatever is behind the game; [groundTint]
/// darkens it for a night backdrop.
void paintWorldPicture(
  Canvas canvas,
  Size size,
  WorldPicture picture, {
  required double camera,
  required double unit,
  bool sky = true,
  Color? groundTint,
}) {
  if (sky) _paintSky(canvas, size, picture, camera: camera, unit: unit);
  final ground = picture.ground;
  if (ground == null) return;
  final height = size.width * ground.height / ground.width;
  final bottom = size.height + camera * unit;
  if (bottom - height > size.height) return;
  canvas.drawImageRect(
    ground,
    Rect.fromLTWH(0, 0, ground.width.toDouble(), ground.height.toDouble()),
    Rect.fromLTWH(0, bottom - height, size.width, height),
    Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = groundTint == null
          ? null
          : ColorFilter.mode(groundTint, BlendMode.modulate),
  );
}

/// Draws [picture] all the way round for a view turned by [turn] art pixels,
/// each [pixel] wide on the screen, that has climbed by [climb] of them. The
/// land moves with the islands and the sky half as fast; above it the first
/// row goes on. False if the picture is not painted all the way round.
bool paintWorldRing(
  Canvas canvas,
  Size size,
  WorldPicture picture, {
  required double turn,
  required double climb,
  required double pixel,
  bool sky = true,
  Color? groundTint,
}) {
  final behind = picture.ringSky, land = picture.ringLand;
  if (behind == null || land == null) return false;
  void across(Image image, double top, Paint paint) {
    if (top * pixel >= size.height) return;
    final from = turn.round() % image.width;
    for (final left in [-from, image.width - from]) {
      if (left * pixel >= size.width) continue;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(
          left * pixel,
          top * pixel,
          image.width * pixel,
          image.height * pixel,
        ),
        paint,
      );
    }
  }

  final paint = Paint()..filterQuality = FilterQuality.none;
  final foot = size.height / pixel;
  if (sky) {
    final top = foot - behind.height + (climb * 0.5).roundToDouble();
    if (top > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, top * pixel + 1),
        Paint()
          ..color = Color.lerp(
            picture.top,
            const Color(0xFF0E1440),
            (climb / 4050).clamp(0.0, 0.6),
          )!,
      );
    }
    across(behind, top, paint);
  }
  if (groundTint != null) {
    paint.colorFilter = ColorFilter.mode(groundTint, BlendMode.modulate);
  }
  across(land, foot - land.height + climb.roundToDouble(), paint);
  return true;
}

void _paintSky(
  Canvas canvas,
  Size size,
  WorldPicture picture, {
  required double camera,
  required double unit,
}) {
  final image = picture.image;
  final height = size.width * image.height / image.width;
  final bottom = size.height + camera * unit * 0.5;
  final top = bottom - height;
  final deeper = Color.lerp(
    picture.top,
    const Color(0xFF0E1440),
    (camera / 150).clamp(0.0, 0.6),
  )!;
  final tile = picture.tile;
  if (top > 0 && tile != null) {
    final tileHeight = size.width * tile.height / tile.width;
    for (var y = top - tileHeight; y > -tileHeight; y -= tileHeight) {
      canvas.drawImageRect(
        tile,
        Rect.fromLTWH(0, 0, tile.width.toDouble(), tile.height.toDouble()),
        Rect.fromLTWH(0, y, size.width, tileHeight + 1),
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
  } else if (top > 0) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, top + 2),
      Paint()
        ..shader = Gradient.linear(Offset.zero, Offset(0, top + 2), [
          deeper,
          picture.top,
        ]),
    );
  }
  if (top < size.height) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(0, top, size.width, height),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }
}

// ---------------------------------------------------------------------------
// The portal ride, drawn in screen pixels on top of everything. [t] runs 0..1
// and the screen is fully covered at GameConfig.warpSwitch, when the world
// changes out of sight. Each world has its own way in: home builds up out of
// blocks of sky, grass and soil, Ice Peak frosts over from the edges like a
// window, the Moon closes in an iris of stars rushing past, the Ember Lands
// burn up from the bottom in tongues of flame, and a spell winds in for the
// Wizard Stadium.

void paintWarpTransition(
  Canvas canvas,
  Size size, {
  required double t,
  WorldId to = WorldId.home,
  Offset? focus,
}) {
  const mid = GameConfig.warpSwitch;
  final closing = t < mid;
  final k = (closing ? t / mid : (t - mid) / (1 - mid)).clamp(0.0, 1.0);
  switch (to) {
    case WorldId.home:
      _blocks(canvas, size, closing: closing, k: k);
    case WorldId.ice:
      _frost(canvas, size, closing: closing, k: k);
    case WorldId.moon:
      _starIris(
        canvas,
        size,
        closing: closing,
        k: k,
        focus: focus ?? Offset(size.width / 2, size.height * 0.45),
      );
    case WorldId.fire:
      _flames(canvas, size, closing: closing, k: k, t: t);
    case WorldId.stadium:
      _spell(
        canvas,
        size,
        closing: closing,
        k: k,
        focus: focus ?? Offset(size.width / 2, size.height * 0.45),
      );
    default:
      _tiles(canvas, size, mythLook(to)!, closing: closing, k: k);
  }
}

/// Slanted tiles in the colours of a world of myth come in from the top or
/// the bottom, a ragged front, and go on out the other side.
void _tiles(
  Canvas canvas,
  Size size,
  MythLook look, {
  required bool closing,
  required double k,
}) {
  final paint = Paint()..isAntiAlias = false;
  const columns = 18;
  final cell = size.width / columns;
  final rows = (size.height / cell).ceil();
  for (var y = 0; y < rows; y++) {
    for (var x = 0; x < columns; x++) {
      final down = (y + (x - columns / 2).abs() * 0.7) / (rows + 7);
      final along = look.falling ? down : 1 - down;
      final order = along * 0.8 + hash01(x, y, 63) * 0.2;
      if (closing ? order > k * 1.02 : order <= k) continue;
      final shade =
          (y * 0.35 + x * 0.12 + hash01(x, y, 64) * 1.6) % look.ride.length;
      paint.color = Color(look.ride[shade.floor()]);
      final rect = Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5);
      canvas.drawRect(rect, paint);
      paint.color = const Color(0x2EFFFFFF);
      canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell / 6), paint);
    }
  }
}

void _blocks(
  Canvas canvas,
  Size size, {
  required bool closing,
  required double k,
}) {
  final paint = Paint()..isAntiAlias = false;
  // Blocks of sky, grass and soil pop in, then fall away the same way.
  const columns = 12;
  final cell = size.width / columns;
  final rows = (size.height / cell).ceil();
  const colors = [
    Color(0xFF2E6FD0),
    Color(0xFF4C9AE2),
    Color(0xFF46B866),
    Color(0xFF876348),
    Color(0xFF12301F),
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
}

/// Frost creeps in from the edges in clumps, its growing front glinting,
/// and later melts from the middle out.
void _frost(
  Canvas canvas,
  Size size, {
  required bool closing,
  required double k,
}) {
  final paint = Paint()..isAntiAlias = false;
  const columns = 27;
  final cell = size.width / columns;
  final rows = (size.height / cell).ceil();
  final reach = math.min(columns, rows) / 2;
  const colors = [
    Color(0xFFF4FBFF),
    Color(0xFFD6F0FF),
    Color(0xFFAEDDF7),
    Color(0xFF86C4EC),
  ];
  final front = closing ? k : 1 - k;
  for (var y = 0; y < rows; y++) {
    for (var x = 0; x < columns; x++) {
      final edge =
          math.min(math.min(x, columns - 1 - x), math.min(y, rows - 1 - y)) /
          reach;
      final order =
          (edge.clamp(0.0, 1.0) * 0.78 +
                  hash01(x ~/ 2, y ~/ 2, 63) * 0.14 +
                  hash01(x, y, 64) * 0.08)
              .clamp(0.0, 1.0);
      if (order > front) continue;
      final shade = (hash01(x, y, 65) * 2 + edge * 2).floor().clamp(0, 3);
      paint.color = front - order < 0.04
          ? const Color(0xFFFFFFFF)
          : colors[shade];
      canvas.drawRect(
        Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5),
        paint,
      );
    }
  }
}

/// Deep space closes in a round iris with a violet rim on [focus] while
/// stars streak out of it; the iris opens again on the far side.
void _starIris(
  Canvas canvas,
  Size size, {
  required bool closing,
  required double k,
  required Offset focus,
}) {
  final paint = Paint()..isAntiAlias = false;
  final cell = size.width / 45;
  final cx = focus.dx.clamp(0.0, size.width);
  final cy = focus.dy.clamp(0.0, size.height);
  final dx = math.max(cx, size.width - cx);
  final dy = math.max(cy, size.height - cy);
  final far = math.sqrt(dx * dx + dy * dy) + cell;
  final eased = closing ? 1 - math.pow(1 - k, 2) : math.pow(k, 2);
  final radius = far * (closing ? 1 - eased : eased);
  final rows = (size.height / cell).ceil();
  const space = Color(0xFF05060F);
  const rim = Color(0xFFC59BFF);
  for (var row = 0; row < rows; row++) {
    final top = row * cell;
    final rowDy = (top + cell / 2 - cy).abs();
    if (rowDy >= radius) {
      paint.color = space;
      canvas.drawRect(Rect.fromLTWH(0, top, size.width, cell + 0.5), paint);
      continue;
    }
    final half =
        (math.sqrt(radius * radius - rowDy * rowDy) / cell).floor() * cell;
    paint.color = space;
    canvas.drawRect(Rect.fromLTRB(0, top, cx - half, top + cell + 0.5), paint);
    canvas.drawRect(
      Rect.fromLTRB(cx + half, top, size.width, top + cell + 0.5),
      paint,
    );
    paint.color = rim;
    canvas.drawRect(
      Rect.fromLTRB(cx - half - cell, top, cx - half, top + cell + 0.5),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTRB(cx + half, top, cx + half + cell, top + cell + 0.5),
      paint,
    );
  }
  // Streaks run straight out of the middle, longer as they speed up.
  const streaks = [Color(0xFFFFFFFF), Color(0xFFBFD8FF), Color(0xFFC59BFF)];
  final travel = closing ? k : 1 + k;
  final dot = cell / 2;
  for (var i = 0; i < 56; i++) {
    final angle = hash01(i, 66) * 2 * math.pi;
    final speed = 0.6 + hash01(i, 67) * 0.8;
    final progress = (hash01(i, 68) + travel * speed) % 1;
    final distance = progress * far;
    final length = 1 + (progress * 5).floor();
    for (var j = 0; j < length; j++) {
      final r = distance - j * dot;
      if (r < radius + cell) break;
      final x = ((cx + math.cos(angle) * r) / dot).floor() * dot;
      final y = ((cy + math.sin(angle) * r) / dot).floor() * dot;
      paint.color = streaks[i % streaks.length].withValues(
        alpha: 1 - j / (length + 1),
      );
      canvas.drawRect(Rect.fromLTWH(x, y, dot + 0.3, dot + 0.3), paint);
    }
  }
}

/// Tongues of flame leap up from the bottom until they fill the screen, then
/// sink away again; their tips flicker as they go.
void _flames(
  Canvas canvas,
  Size size, {
  required bool closing,
  required double k,
  required double t,
}) {
  final paint = Paint()..isAntiAlias = false;
  const columns = 30;
  final cell = size.width / columns;
  final rows = (size.height / cell).ceil();
  const tones = [
    Color(0xFFFFF0A0),
    Color(0xFFFFC24A),
    Color(0xFFFF8A24),
    Color(0xFFE0521C),
    Color(0xFFA8301A),
    Color(0xFF3A0A08),
  ];
  final flicker = (t * 24).floor();
  final cover = closing ? k : 1 - k;
  for (var x = 0; x < columns; x++) {
    final tongue =
        hash01(x, flicker, 71) * 0.1 + 0.08 * math.sin(x * 1.3 + t * 18);
    final reach = cover * 1.25 - 0.1 + tongue;
    final top = rows - (reach * rows).round();
    for (var y = math.max(0, top); y < rows; y++) {
      final depth = y - top;
      paint.color =
          tones[switch (depth) {
            0 => 0,
            1 => 1,
            < 4 => 2,
            < 7 => 3,
            < 11 => 4,
            _ => 5,
          }];
      canvas.drawRect(
        Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5),
        paint,
      );
    }
  }
}

/// A spell winds in from the edges: a spiral of deep violet sweeps round
/// and inwards with gold and teal sparks along its front until it covers
/// the screen, then unwinds outwards from [focus] in the new world.
void _spell(
  Canvas canvas,
  Size size, {
  required bool closing,
  required double k,
  required Offset focus,
}) {
  final paint = Paint()..isAntiAlias = false;
  const columns = 27;
  final cell = size.width / columns;
  final rows = (size.height / cell).ceil();
  final eased = k * k * (3 - 2 * k);
  final cover = closing ? eased : 1 - eased;
  var far = 0.0;
  for (final corner in [
    Offset.zero,
    Offset(size.width, 0),
    Offset(0, size.height),
    Offset(size.width, size.height),
  ]) {
    far = math.max(far, (corner - focus).distance);
  }
  for (var y = 0; y < rows; y++) {
    for (var x = 0; x < columns; x++) {
      final at = Offset((x + 0.5) * cell, (y + 0.5) * cell) - focus;
      final r = at.distance / far;
      final turn = (math.atan2(at.dy, at.dx) / (2 * math.pi) + r * 1.3) % 1;
      final threshold = (1 - r) * 0.68 + turn * 0.26 + hash01(x, y, 131) * 0.06;
      final over = cover * 1.04 - threshold;
      if (over < 0) continue;
      Color color;
      if (over < 0.05) {
        color = hash01(x, y, 132) < 0.5
            ? const Color(0xFFFFE066)
            : const Color(0xFF7CFFE0);
      } else if (over < 0.1) {
        color = const Color(0xFF1B3A8A);
      } else {
        color = hash01(x, y, 133) < 0.06
            ? const Color(0xFFFFF0B0)
            : ((x + y).isEven
                  ? const Color(0xFF2A56C8)
                  : const Color(0xFF3161D0));
      }
      paint.color = color;
      canvas.drawRect(
        Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5),
        paint,
      );
    }
  }
}
