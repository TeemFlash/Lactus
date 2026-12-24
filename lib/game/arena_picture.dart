import 'dart:math' as math;
import 'dart:ui';

import '../game_core/match.dart';

/// The Sky Arena and everything that flies in it: the arena itself, the
/// riders of both teams on their carpets, the storm clouds and the comet. All of it is made
/// by `tool/pixel_arena.py`.
class ArenaPicture {
  ArenaPicture(this._image, this._riders, this._things);

  static Future<ArenaPicture> load(
    Future<Image> Function(String asset) decode,
  ) async {
    final images = await Future.wait([
      decode('assets/worlds/arena.png'),
      decode('assets/images/riders.png'),
      decode('assets/images/arena_things.png'),
    ]);
    return ArenaPicture(images[0], images[1], images[2]);
  }

  final Image _image;

  /// Four frames of a waving carpet by eight rows: the roles of the home
  /// team, then those of the other.
  final Image _riders;

  /// Four frames of the storm cloud, then four of the comet.
  final Image _things;

  /// The sky along the picture's top edge, which goes on above it.
  static const _sky = Color(0xFF2254BA);

  static const _riderWidth = 96.0;
  static const _riderHeight = 88.0;
  static const _thingWidth = 60.0;
  static const _thingHeight = 48.0;
  static const _frames = 4;

  final _paint = Paint()..filterQuality = FilterQuality.none;

  /// Smooths the picture a little where a screen pixel is not a whole
  /// number of its pixels, so that they all look the same size.
  final _soft = Paint()..filterQuality = FilterQuality.low;
  final _dot = Paint()..isAntiAlias = false;

  int get width => _image.width;
  int get height => _image.height;

  /// Fills [size] with the arena at [scale] screen pixels to one of the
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
    if (left > 0.5) {
      for (final edge in [0.0, _image.width.toDouble()]) {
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
          ..scale(-1, 1)
          ..drawImage(_image, Offset.zero, _soft)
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
      ..scale(scale)
      ..drawImage(_image, Offset.zero, _soft)
      ..restore();
  }

  /// A rider facing right about the origin, one unit to a pixel of the
  /// picture; [frame] makes the carpet wave.
  void paintRider(Canvas canvas, Team team, Role role, int frame) =>
      canvas.drawImageRect(
        _riders,
        Rect.fromLTWH(
          frame % _frames * _riderWidth,
          (team.index * Role.values.length + role.index) * _riderHeight,
          _riderWidth,
          _riderHeight,
        ),
        const Rect.fromLTWH(
          -_riderWidth / 2,
          -_riderHeight / 2,
          _riderWidth,
          _riderHeight,
        ),
        _paint,
      );

  /// A storm cloud about the origin; [frame] flashes.
  void paintCloud(Canvas canvas, int frame) =>
      _paintThing(canvas, frame % _frames);

  /// The comet about the origin; [frame] turns it.
  void paintComet(Canvas canvas, int frame) =>
      _paintThing(canvas, _frames + frame % _frames);

  void _paintThing(Canvas canvas, int cell) => canvas.drawImageRect(
    _things,
    Rect.fromLTWH(cell * _thingWidth, 0, _thingWidth, _thingHeight),
    const Rect.fromLTWH(
      -_thingWidth / 2,
      -_thingHeight / 2,
      _thingWidth,
      _thingHeight,
    ),
    _paint,
  );

  void dispose() {
    _image.dispose();
    _riders.dispose();
    _things.dispose();
  }
}
