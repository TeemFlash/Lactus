import 'game_session.dart' show Island, Vec2;

/// What a wizard of the chase in the Wizard Stadium is doing.
enum ChaserMode {
  /// Circling the ball at a distance, waiting for a turn. Harmless.
  circling,

  /// Stopped in the air, aiming a wand at the spot where the ball is: a
  /// dive at that spot is coming. Harmless until it dives.
  aiming,

  /// Diving straight at the spot it aimed at, and on past it.
  diving,

  /// Flying away: the chase is over.
  leaving,
}

/// A wizard on a broom who tries to catch the ball in the Wizard Stadium.
/// It circles the ball, now and then stops to aim and dives straight at
/// it; only a diving wizard catches the ball, so its aim is a warning.
class Chaser {
  Chaser({required this.index, required this.position, required this.phase});

  /// Which of the wizards it is, for its colours.
  final int index;

  /// Where on its circle round the ball it flies, in radians.
  final double phase;

  Vec2 position;
  Vec2 velocity = const Vec2.zero();
  ChaserMode mode = ChaserMode.circling;

  /// When it started doing what it does now.
  double since = 0;

  /// Where its dive started, and the spot it aims at: where the ball was
  /// when it began to aim.
  Vec2 diveFrom = const Vec2.zero();
  Vec2 target = const Vec2.zero();

  /// The broom the ball stood on when the wizard began to aim, and where on
  /// it the ball was: the spot rides along with the broom, so a ball that
  /// stays on it is caught, and one that jumps off gets away. Null when
  /// the ball was in the air: the spot then stays where it was.
  Island? broom;
  Vec2 onBroom = const Vec2.zero();

  /// When its dive reached the spot, after which it flies on straight past.
  double? pastAt;

  /// Which way it faces: 1 to the right, -1 to the left.
  int facing = 1;

  /// Whether it is after the ball: aiming at it, or diving.
  bool get dangerous => mode == ChaserMode.aiming || mode == ChaserMode.diving;

  /// Whether it catches the ball when they touch: only while it dives.
  bool get catches => mode == ChaserMode.diving;
}
