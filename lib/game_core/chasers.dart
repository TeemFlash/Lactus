import 'arena_balls.dart';
import 'game_session.dart' show Vec2;

/// What a wizard of the chase in the Wizard Stadium is doing.
enum ChaserMode {
  /// Flying after the ball.
  chasing,

  /// Near the ball, winding up: a lunge at it is coming.
  aiming,

  /// Lunging, straight at the spot it picked.
  diving,

  /// Spent after a lunge, it catches its breath. Harmless.
  resting,

  /// Flying away: the chase is over.
  leaving,
}

/// A wizard on a broom who tries to catch the ball in the Wizard Stadium.
class Chaser {
  Chaser({required this.index, required this.position, required this.phase});

  /// Which of the wizards it is, for its colours.
  final int index;

  /// Which side of the ball it closes in from, in radians.
  final double phase;

  Vec2 position;
  Vec2 velocity = const Vec2.zero();
  ChaserMode mode = ChaserMode.chasing;

  /// When it started doing what it does now.
  double since = 0;

  /// The spot it picked to lunge at: where the ball was as it wound up.
  Vec2 target = const Vec2.zero();

  /// The loose ball it is after while another goes for the player's.
  LooseBall? quarry;

  /// Which way it faces: 1 to the right, -1 to the left.
  int facing = 1;

  /// Whether it is winding up to lunge, or lunging.
  bool get dangerous => mode == ChaserMode.aiming || mode == ChaserMode.diving;

  /// Whether it catches the ball when they touch. One that is winding up
  /// has its hands full, so a ball can be thrown right past it.
  bool get catches => mode == ChaserMode.chasing || mode == ChaserMode.diving;
}
