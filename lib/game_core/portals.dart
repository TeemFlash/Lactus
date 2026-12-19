import 'dart:math' as math;

import '../config/game_config.dart';

/// A swirl of light floating beside the islands. Flying the ball into it
/// lifts the ball [GameConfig.portalLift] islands higher, with a bonus.
class Portal {
  Portal({
    required this.id,
    required this.x,
    required this.y,
    required this.spawnTime,
  });

  final int id;
  final double x;
  final double y;
  final double spawnTime;
  double get radius => GameConfig.portalRadius;
}

/// Decides when portals open. The score thresholds are drawn from [random],
/// so a real round gets a new pattern every time.
class PortalDirector {
  PortalDirector(this.random) {
    reset();
  }

  final math.Random random;
  late int nextPortalScore;

  void reset() => nextPortalScore = _threshold(0);

  int _threshold(int score) =>
      score +
      GameConfig.portalScoreGapMin +
      random.nextInt(
        GameConfig.portalScoreGapMax - GameConfig.portalScoreGapMin + 1,
      );

  bool due(int score) => score >= nextPortalScore;

  /// A portal opened at [score]; the next one waits for a new threshold.
  void opened(int score) => nextPortalScore = _threshold(score);
}
