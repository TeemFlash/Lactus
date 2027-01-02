import 'dart:math' as math;
import 'dart:ui';

import '../stadium_picture.dart';
import 'world_skies.dart';

/// The Wizard Stadium all the way round: the owner's picture joined into a
/// ring (`tool/stadium_ring.py`), with its wizards in flight over the pitch.
class StadiumSky extends WorldSky {
  /// Null until the pictures have loaded.
  StadiumPicture? picture;

  /// Art pixels once round the player, the same as in every world.
  static const ring = 1080;

  /// The column at the left of the first view: it looks at the middle of the
  /// pitch.
  static const _front = 405;

  /// How fast the stands sink as the ball climbs.
  static const _parallax = 0.1;

  /// Who flies: the look, where on the ring they start, how fast they go
  /// round in art pixels a second, their height over the bottom of the
  /// picture and how far they rise and dip.
  static const _riders = [
    (0, 190.0, 21.0, 352.0, 16.0),
    (2, 430.0, -17.0, 300.0, 22.0),
    (4, 690.0, 26.0, 392.0, 12.0),
    (3, 900.0, -23.0, 330.0, 18.0),
  ];

  /// Art pixels to a pixel of theirs: they are far off over the stands, and
  /// much smaller than the ones who hunt the ball.
  static const _far = 0.34;

  @override
  void build(int width, int height) {}

  @override
  void draw(Canvas canvas, SkyFrame frame) {
    final picture = this.picture;
    if (picture == null) {
      canvas.drawColor(const Color(0xFF4345F2), BlendMode.src);
      return;
    }
    final turn = frame.turn + _front;
    // Like the other rings it never sinks out of sight.
    final climb = 900 * (1 - math.exp(-frame.climb / 900)) * _parallax;
    final bottom = frame.height + climb.floorToDouble();
    picture.paintRing(
      canvas,
      frame.size,
      scale: frame.pixel * ring / picture.ringWidth,
      left: -(turn.round() % ring) * frame.pixel,
      bottom: bottom * frame.pixel,
    );

    final t = frame.time;
    void fly(double x, double up, double facing, void Function() paint) {
      final at = (x - turn + 60) % ring - 60;
      if (at > frame.width + 60) return;
      canvas
        ..save()
        ..translate(
          at.roundToDouble() * frame.pixel,
          (bottom - up).roundToDouble() * frame.pixel,
        )
        ..scale(facing * _far * frame.pixel, _far * frame.pixel);
      paint();
      canvas.restore();
    }

    for (final (i, (look, start, speed, height, wave)) in _riders.indexed) {
      final up = height + wave * math.sin(t * (0.5 + i * 0.13) + i * 2);
      fly(
        start + speed * t,
        up,
        speed.sign,
        () => picture.paintWizard(canvas, look, (t * 9).floor() + i),
      );
    }
    // The winged ball flits about ahead of the last of them.
    final gold = 330 + 14 * t + 70 * math.sin(t * 0.7);
    fly(
      gold,
      430 + 26 * math.sin(t * 1.3),
      1,
      () => picture.paintGoldBall(canvas, (t * 14).floor()),
    );
  }
}
