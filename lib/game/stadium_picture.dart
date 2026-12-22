import 'dart:math' as math;
import 'dart:ui';

/// The Wizard Stadium: the owner's picture, retouched (the painted figures
/// and interface taken out, our own team colours, emblems and castle put
/// in), with what moves drawn live on its pixel grid: the flags on the
/// towers, the clock on the scoreboard, the wizards and the balls, all cut
/// from the same picture.
class StadiumPicture {
  StadiumPicture(this._image, this._wizards, this._flags, this._balls);

  static Future<StadiumPicture> load(
    Future<Image> Function(String asset) decode,
  ) async {
    final images = await Future.wait([
      decode('assets/worlds/stadium.jpg'),
      decode('assets/images/wizards.png'),
      decode('assets/images/stadium_flags.png'),
      decode('assets/images/stadium_balls.png'),
    ]);
    return StadiumPicture(images[0], images[1], images[2], images[3]);
  }

  final Image _image;
  final Image _wizards;
  final Image _flags;
  final Image _balls;

  /// The sky along the picture's top edge, which goes on above it.
  static const _sky = Color(0xFF4345F2);

  /// The top left corner of each tower's flag in the picture, and its row
  /// in the sheet.
  static const _poles = [
    (47, 56, 0),
    (196, 109, 1),
    (380, 140, 2),
    (580, 151, 3),
    (772, 152, 0),
    (971, 142, 3),
    (1154, 109, 1),
    (1305, 55, 3),
  ];

  /// The scoreboard's display.
  static const _board = Rect.fromLTWH(877, 439, 25, 19);

  static const _wizardWidth = 85.0;
  static const _wizardHeight = 69.0;
  static const _wizardFrames = 4;
  static const _wizardCount = 5;
  static const _flagWidth = 62.0;
  static const _flagHeight = 44.0;
  static const _ballSize = 40.0;

  final _paint = Paint()..filterQuality = FilterQuality.none;

  /// Smooths the picture a little where a screen pixel is not a whole
  /// number of its pixels, so that they all look the same size.
  final _soft = Paint()..filterQuality = FilterQuality.low;
  final _dot = Paint()..isAntiAlias = false;

  int get width => _image.width;

  /// Fills [size] with the stadium at [scale] screen pixels to one of the
  /// picture's, on the bottom edge and in the middle. On a longer screen the
  /// stands go on past both sides, mirrored and in shadow; on a taller one
  /// the sky goes on above.
  void paint(
    Canvas canvas,
    Size size, {
    required double scale,
    required double time,
    double? clock,
  }) {
    final top = size.height - _image.height * scale;
    final left = (size.width - _image.width * scale) / 2;
    if (top > 0) {
      _dot.color = _sky;
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, top + 1), _dot);
    }
    void stands() {
      canvas.drawImage(_image, Offset.zero, _soft);
      for (final (x, y, row) in _poles) {
        final frame = ((time * 7).floor() + x) % 4;
        canvas.drawImageRect(
          _flags,
          Rect.fromLTWH(
            frame * _flagWidth,
            row * _flagHeight,
            _flagWidth,
            _flagHeight,
          ),
          Rect.fromLTWH(x * 1.0, y * 1.0, _flagWidth, _flagHeight),
          _paint,
        );
      }
    }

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
        canvas.restore();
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
    _drawClock(canvas, time, clock);
    canvas.restore();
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

  /// A red ball about the origin, or the spiked iron one.
  void paintBall(Canvas canvas, {required bool spiked}) => canvas.drawImageRect(
    _balls,
    Rect.fromLTWH(spiked ? _ballSize : 0, 0, _ballSize, _ballSize),
    const Rect.fromLTWH(-_ballSize / 2, -_ballSize / 2, _ballSize, _ballSize),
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
    _flags.dispose();
    _balls.dispose();
  }
}
