import 'dart:math' as math;
import 'dart:ui';

/// The Wizard Stadium: the owner's picture, just as it is, with its five
/// wizards and its balls come alive. They are cut from the picture, and what they covered
/// is laid over their painted selves.
class StadiumPicture {
  StadiumPicture(
    this._image,
    this._gaps,
    this._edges,
    this._wizards,
    this._balls,
    this._ring,
  );

  static Future<StadiumPicture> load(
    Future<Image> Function(String asset) decode,
  ) async {
    final images = await Future.wait([
      decode('assets/worlds/stadium.jpg'),
      decode('assets/images/stadium_gaps.png'),
      decode('assets/images/stadium_edges.png'),
      decode('assets/images/wizards.png'),
      decode('assets/images/stadium_balls.png'),
      decode('assets/worlds/stadium_ring.webp'),
    ]);
    return StadiumPicture(
      images[0],
      images[1],
      images[2],
      images[3],
      images[4],
      images[5],
    );
  }

  final Image _image;

  /// What is behind the painted wizards and balls, to lay over them where they were.
  final Image _gaps;

  /// The sky behind the painted interface, left half and right half: the
  /// mirrored stands past the sides must not repeat its text and bars.
  final Image _edges;
  final Image _wizards;

  /// Four frames of the winged ball, then the spiked one.
  final Image _balls;

  /// The picture without what flies in it, joined to itself all the way
  /// round, with more sky above.
  final Image _ring;
  int get ringWidth => _ring.width;

  /// The sky along the picture's top edge, which goes on above it.
  static const _sky = Color(0xFF4345F2);

  /// The top left corner of [_gaps] in the picture.
  static const _gapsAt = Offset(424, 208);

  static const _wizardWidth = 85.0;
  static const _wizardHeight = 69.0;
  static const _wizardFrames = 4;
  static const _wizardCount = 5;
  static const _ballWidth = 56.0;
  static const _ballHeight = 40.0;
  static const _wingFrames = 4;

  final _paint = Paint()..filterQuality = FilterQuality.none;

  /// Smooths the picture a little where a screen pixel is not a whole
  /// number of its pixels, so that they all look the same size.
  final _soft = Paint()..filterQuality = FilterQuality.low;
  final _dot = Paint()..isAntiAlias = false;

  int get width => _image.width;
  int get height => _image.height;

  /// Fills [size] with the stadium at [scale] screen pixels to one of the
  /// picture's, on the bottom edge and in the middle. On a longer screen the
  /// stands go on past both sides, mirrored and in shadow; on a taller one
  /// the sky goes on above.
  void paint(Canvas canvas, Size size, {required double scale}) {
    final top = size.height - _image.height * scale;
    final left = (size.width - _image.width * scale) / 2;
    if (top > 0) {
      _dot.color = _sky;
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, top + 1), _dot);
    }
    void stands() => canvas
      ..drawImage(_image, Offset.zero, _soft)
      ..drawImage(_gaps, _gapsAt, _soft);

    if (left > 0.5) {
      final width = _image.width.toDouble();
      for (final edge in [0.0, width]) {
        canvas
          ..save()
          ..clipRect(
            edge == 0
                ? Rect.fromLTWH(0, 0, left + 1, size.height)
                : Rect.fromLTRB(
                    size.width - left - 1,
                    0,
                    size.width,
                    size.height,
                  ),
          )
          ..translate(left, top)
          ..scale(scale)
          ..translate(edge * 2, 0)
          ..scale(-1, 1);
        stands();
        final half = _edges.width / 2;
        final height = _edges.height.toDouble();
        canvas
          ..drawImageRect(
            _edges,
            Rect.fromLTWH(edge == 0 ? 0 : half, 0, half, height),
            Rect.fromLTWH(edge == 0 ? 0 : width - half, 0, half, height),
            _soft,
          )
          ..restore();
      }
      // The shadow deepens towards the ends of the screen.
      const shadow = [Color(0xB0101830), Color(0x00101830)];
      for (final (from, to) in [(0.0, left), (size.width, size.width - left)]) {
        final strip = Rect.fromLTRB(
          math.min(from, to),
          0,
          math.max(from, to),
          size.height,
        );
        canvas.drawRect(
          strip,
          Paint()
            ..shader = Gradient.linear(Offset(from, 0), Offset(to, 0), shadow),
        );
      }
    }
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(left, 0, size.width - left, size.height))
      ..translate(left, top)
      ..scale(scale);
    stands();
    canvas.restore();
  }

  /// Fills [size] with the ring at [scale] screen pixels to one of its own,
  /// its first column at [left] and its last row at [bottom].
  void paintRing(
    Canvas canvas,
    Size size, {
    required double scale,
    required double left,
    required double bottom,
  }) {
    final wide = _ring.width * scale;
    final top = bottom - _ring.height * scale;
    if (top > 0) {
      _dot.color = const Color(0xFF2628B0);
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, top + 1), _dot);
    }
    for (var x = left; x < size.width; x += wide) {
      canvas.drawImageRect(
        _ring,
        Rect.fromLTWH(0, 0, _ring.width.toDouble(), _ring.height.toDouble()),
        Rect.fromLTWH(x, top, wide, _ring.height * scale),
        _soft,
      );
    }
  }

  /// The wizard [index] facing right about the origin, one unit to a pixel
  /// of the picture; [frame] makes the scarf flutter.
  void paintWizard(Canvas canvas, int index, int frame) => canvas.drawImageRect(
    _wizards,
    Rect.fromLTWH(
      frame % _wizardFrames * _wizardWidth,
      index % _wizardCount * _wizardHeight,
      _wizardWidth,
      _wizardHeight,
    ),
    const Rect.fromLTWH(
      -_wizardWidth / 2,
      -_wizardHeight / 2,
      _wizardWidth,
      _wizardHeight,
    ),
    _paint,
  );

  /// The winged ball about the origin; [frame] beats its wings.
  void paintGoldBall(Canvas canvas, int frame) =>
      _paintBall(canvas, frame % _wingFrames, 24);

  /// The spiked iron ball about the origin.
  void paintIronBall(Canvas canvas) => _paintBall(canvas, _wingFrames, 20);

  void _paintBall(Canvas canvas, int cell, double middle) =>
      canvas.drawImageRect(
        _balls,
        Rect.fromLTWH(cell * _ballWidth, 0, _ballWidth, _ballHeight),
        Rect.fromLTWH(-_ballWidth / 2, -middle, _ballWidth, _ballHeight),
        _paint,
      );

  void dispose() {
    _image.dispose();
    _wizards.dispose();
    _balls.dispose();
    _ring.dispose();
    _gaps.dispose();
    _edges.dispose();
  }
}
