import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle;

import '../config/game_config.dart';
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
  WorldPicture(this.image, this.top, {this.tile, this.ground});

  final Image image;
  final Color top;
  final Image? tile;
  final Image? ground;

  void dispose() {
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
// and the screen is fully covered at GameConfig.warpSwitch, when the ball is
// moved up out of sight.

void paintWarpTransition(Canvas canvas, Size size, {required double t}) {
  const mid = GameConfig.warpSwitch;
  final closing = t < mid;
  final k = closing ? t / mid : (t - mid) / (1 - mid);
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
