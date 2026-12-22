import 'dart:math' as math;

import '../config/game_config.dart';
import 'game_session.dart' show Vec2;

/// A red ball in the air of the Wizard Stadium: worth points to whoever
/// flies through it. Taken, it turns up again a little later at the next of
/// its [spots].
class RedBall {
  RedBall({required this.index, required this.since});

  final int index;

  /// How often it has been taken.
  int taken = 0;

  /// When it turned up, or will.
  double since;

  /// Where the red balls hang, in turn: the first two are their places in
  /// the picture.
  static const spots = [
    Vec2(6.85, 6.16),
    Vec2(9.27, 5.19),
    Vec2(3.2, 5.6),
    Vec2(13.6, 6.0),
    Vec2(11.4, 7.1),
    Vec2(4.9, 4.4),
    Vec2(14.6, 4.3),
    Vec2(8.2, 7.3),
  ];

  bool visible(double time) => time >= since;

  /// Where it hangs at [time], bobbing.
  Vec2 at(double time) =>
      spots[(index + taken * 2) % spots.length] +
      Vec2(0, 0.12 * math.sin(time * 2.4 + index * 2));
}

/// Where the spiked iron ball is at [time]: it wanders round the arena on
/// its own path, from its place in the picture.
Vec2 spikedBallAt(double time) => Vec2(
  9.47 + 5.6 * math.sin(time * 0.33),
  5.87 + 1.5 * math.sin(time * 0.71),
);

/// The ball touches a red or a spiked ball within this distance.
const arenaBallReach = GameConfig.ballRadius + 0.2;
