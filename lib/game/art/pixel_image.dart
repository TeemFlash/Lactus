import 'dart:typed_data';

/// A small ARGB raster measured in art pixels, not screen pixels. Pure Dart,
/// so islands can be generated (and tested) without a Flutter engine.
class PixelImage {
  PixelImage(this.width, this.height) : pixels = Uint32List(width * height);

  final int width;
  final int height;
  final Uint32List pixels;

  bool contains(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;

  int at(int x, int y) => contains(x, y) ? pixels[y * width + x] : 0;

  void put(int x, int y, int color) {
    if (contains(x, y)) pixels[y * width + x] = color;
  }

  /// Paints only where nothing has been painted yet.
  void under(int x, int y, int color) {
    if (contains(x, y) && pixels[y * width + x] == 0) {
      pixels[y * width + x] = color;
    }
  }
}
