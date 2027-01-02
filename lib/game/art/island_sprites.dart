import 'dart:ui';

import 'island_pixels.dart';

/// A generated island turned into a GPU image, plus where its walkable top
/// and centre sit inside the image.
class IslandSprite {
  IslandSprite(
    this.image, {
    required this.originX,
    required this.surfaceY,
    this.scale = 1,
  });

  final Image image;
  final int originX;
  final int surfaceY;

  /// Pixels of [image] to an art pixel.
  final int scale;

  void dispose() => image.dispose();
}

/// Rasterises [island] once, merging runs of equal pixels into rectangles.
IslandSprite rasterizeIsland(IslandPixels island) => IslandSprite(
  rasterizePixels(island.image),
  originX: island.originX,
  surfaceY: island.surfaceY,
  scale: island.scale,
);

/// Turns [pixels] into a GPU image of the same size, one rectangle for each
/// run of equal pixels in a row.
Image rasterizePixels(PixelImage pixels) {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = Paint()..isAntiAlias = false;
  for (var y = 0; y < pixels.height; y++) {
    var x = 0;
    while (x < pixels.width) {
      final color = pixels.at(x, y);
      if (color == 0) {
        x++;
        continue;
      }
      var end = x + 1;
      while (end < pixels.width && pixels.at(end, y) == color) {
        end++;
      }
      paint.color = Color(color);
      canvas.drawRect(
        Rect.fromLTWH(x.toDouble(), y.toDouble(), (end - x).toDouble(), 1),
        paint,
      );
      x = end;
    }
  }
  final picture = recorder.endRecording();
  final image = picture.toImageSync(pixels.width, pixels.height);
  picture.dispose();
  return image;
}
