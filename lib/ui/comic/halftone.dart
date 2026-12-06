import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Dot-grid halftone fill. The dot pattern is recorded once per
/// (color, spacing, fraction) into a tile [ui.Picture] and reused.
class HalftoneBox extends StatelessWidget {
  const HalftoneBox({
    super.key,
    required this.color,
    this.spacing = 9,
    this.dotFraction = 0.28,
    this.shape = BoxShape.rectangle,
    this.opacity = 1,
  });

  final Color color;
  final double spacing;
  final double dotFraction;
  final BoxShape shape;
  final double opacity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _HalftonePainter(color, spacing, dotFraction, shape, opacity),
        size: Size.infinite,
      ),
    ),
  );
}

class _Tile {
  const _Tile(this.picture, this.size);
  final ui.Picture picture;
  final double size;
}

const _tileCells = 8;
final Map<String, _Tile> _tiles = {};

@visibleForTesting
int get halftoneCacheSize => _tiles.length;

_Tile _tileFor(Color color, double spacing, double fraction) {
  final key = '${color.toARGB32()}|$spacing|$fraction';
  return _tiles.putIfAbsent(key, () {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..color = color;
    final r = spacing * fraction;
    for (var y = 0; y < _tileCells; y++) {
      for (var x = 0; x < _tileCells; x++) {
        canvas.drawCircle(
          Offset((x + 0.5) * spacing, (y + 0.5) * spacing),
          r,
          paint,
        );
      }
    }
    return _Tile(recorder.endRecording(), spacing * _tileCells);
  });
}

class _HalftonePainter extends CustomPainter {
  _HalftonePainter(
    this.color,
    this.spacing,
    this.fraction,
    this.shape,
    this.opacity,
  );

  final Color color;
  final double spacing;
  final double fraction;
  final BoxShape shape;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || !size.isFinite || spacing <= 0) return;
    final tile = _tileFor(color, spacing, fraction);
    canvas.save();
    final rect = Offset.zero & size;
    canvas.clipPath(
      shape == BoxShape.circle
          ? (Path()..addOval(rect))
          : (Path()..addRect(rect)),
    );
    final a = opacity.clamp(0.0, 1.0);
    if (a < 1) {
      canvas.saveLayer(rect, Paint()..color = Color.fromRGBO(0, 0, 0, a));
    }
    for (var y = 0.0; y < size.height; y += tile.size) {
      for (var x = 0.0; x < size.width; x += tile.size) {
        canvas.save();
        canvas.translate(x, y);
        canvas.drawPicture(tile.picture);
        canvas.restore();
      }
    }
    if (a < 1) canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HalftonePainter old) =>
      old.color != color ||
      old.spacing != spacing ||
      old.fraction != fraction ||
      old.shape != shape ||
      old.opacity != opacity;
}
