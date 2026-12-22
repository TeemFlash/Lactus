import 'dart:math' as math;
import 'dart:ui';

import 'art/island_sprites.dart' show rasterizePixels;
import 'art/stadium_art.dart';

/// The Wizard Stadium: the owner's picture, retouched by
/// `tool/stadium_picture.py` (the painted figures and interface taken out,
/// our own team colours, emblems and castle put in), with what moves drawn
/// live on its pixel grid: the flags on the towers, the clock on the
/// scoreboard, and the wizards, cut from the same picture.
class StadiumPicture {
  StadiumPicture(this._image, this._wizards)
    : _flags = [
        for (final flag in stadiumFlags)
          [
            for (var frame = 0; frame < 3; frame++)
              rasterizePixels(towerFlag(frame, flag.cloth, flag.stripe)),
          ],
      ];

  static Future<StadiumPicture> load(
    Future<Image> Function(String asset) decode,
  ) async {
    final images = await Future.wait([
      decode('assets/worlds/stadium.jpg'),
      decode('assets/images/wizards.png'),
    ]);
    return StadiumPicture(images[0], images[1]);
  }

  final Image _image;
  final Image _wizards;
  final List<List<Image>> _flags;

  /// The sky along the picture's top edge, which goes on above it.
  static const _sky = Color(0xFF4345F2);

  /// Where the flags are tied to the poles, in the picture, and whose.
  static const _poles = [
    (47, 60, 0),
    (196, 115, 1),
    (380, 146, 2),
    (580, 157, 3),
    (772, 157, 0),
    (971, 146, 2),
    (1154, 115, 1),
    (1305, 58, 3),
  ];

  /// The scoreboard's display.
  static const _board = Rect.fromLTWH(877, 439, 25, 19);

  static const _wizardWidth = 79.0;
  static const _wizardHeight = 69.0;
  static const _wizardFrames = 4;

  final _paint = Paint()..filterQuality = FilterQuality.none;

  /// Smooths the picture a little where a screen pixel is not a whole
  /// number of its pixels, so that they all look the same size.
  final _soft = Paint()..filterQuality = FilterQuality.low;
  final _dot = Paint()..isAntiAlias = false;

  int get width => _image.width;

  /// Fills [size] with the stadium, as wide as the screen; its bottom edge
  /// lies [bottom] below the screen's.
  void paint(
    Canvas canvas,
    Size size, {
    required double bottom,
    required double time,
    double? clock,
  }) {
    final scale = size.width / _image.width;
    final top = size.height + bottom - _image.height * scale;
    if (top > 0) {
      _dot.color = _sky;
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, top + 1), _dot);
    }
    canvas
      ..save()
      ..translate(0, top)
      ..scale(scale)
      ..drawImage(_image, Offset.zero, _soft);
    for (final (x, y, team) in _poles) {
      final flag = _flags[team][((time * 7).floor() + x) % 3];
      canvas.drawImageRect(
        flag,
        Rect.fromLTWH(0, 0, flag.width * 1.0, flag.height * 1.0),
        Rect.fromLTWH(x * 1.0, y * 1.0, flag.width * 2.2, flag.height * 2.2),
        _paint,
      );
    }
    _drawClock(canvas, time, clock);
    canvas.restore();
  }

  /// The wizard [index] facing right about the origin, one unit to a pixel
  /// of the picture; [frame] makes the scarf flutter.
  void paintWizard(Canvas canvas, int index, int frame) => canvas.drawImageRect(
    _wizards,
    Rect.fromLTWH(
      frame % _wizardFrames * _wizardWidth,
      index % 3 * _wizardHeight,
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

  /// What the scoreboard shows: the seconds left in the chase, or the time
  /// of the match when there is none.
  static String clockText(double? clock, double time) {
    final seconds = math.max(
      0,
      clock == null ? (time + 90).floor() : clock.ceil(),
    );
    final rest = (seconds % 60).toString().padLeft(2, '0');
    return '${seconds ~/ 60 % 10}:$rest';
  }

  void _drawClock(Canvas canvas, double time, double? clock) {
    // It blinks once the time is up, and is orange for the last seconds.
    if (clock != null && clock <= 0 && (time * 3).floor().isEven) return;
    _dot.color = clock != null && clock <= 10
        ? const Color(0xFFFFB05A)
        : const Color(0xFFD8F4EC);
    var x = _board.left + 1;
    final y = _board.top + 5;
    for (final char in clockText(clock, time).split('')) {
      if (char == ':') {
        canvas
          ..drawRect(Rect.fromLTWH(x, y + 2, 2, 2), _dot)
          ..drawRect(Rect.fromLTWH(x, y + 6, 2, 2), _dot);
        x += 3;
        continue;
      }
      final rows = _digits[int.parse(char)];
      for (var i = 0; i < 15; i++) {
        if (rows[i] != '#') continue;
        canvas.drawRect(
          Rect.fromLTWH(x + i % 3 * 2, y + i ~/ 3 * 2, 2, 2),
          _dot,
        );
      }
      x += 7;
    }
  }

  static const _digits = [
    '####.##.##.####',
    '.#.##..#..#.###',
    '###..#####..###',
    '###..####..####',
    '#.##.####..#..#',
    '####..###..####',
    '####..####.####',
    '###..#..#..#..#',
    '####.#####.####',
    '####.####..####',
  ];

  void dispose() {
    _image.dispose();
    _wizards.dispose();
    for (final frames in _flags) {
      for (final image in frames) {
        image.dispose();
      }
    }
  }
}
