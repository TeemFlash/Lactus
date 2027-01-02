import 'dart:math' as math;

import '../config/game_config.dart';

class ShotAward {
  const ShotAward({
    required this.points,
    required this.perfect,
    required this.bounce,
    required this.streak,
    this.multiplier = 1,
  });

  final int points;
  final bool perfect;
  final bool bounce;
  final int streak;

  /// Points are multiplied this many times away from home.
  final int multiplier;
}

class ShotScore {
  int total = 0;
  int perfectStreak = 0;

  /// Breaks the streak, unless the ball is [forgiving]: returns whether a
  /// streak was saved.
  bool miss({bool forgiving = false}) {
    if (forgiving && perfectStreak > 0) return true;
    perfectStreak = 0;
    return false;
  }

  /// Scores a first landing on an island: [perfect] when it hit the middle,
  /// with a bonus after touching a side wall on the way, all of it times
  /// [multiplier] in worlds away from home.
  ShotAward land({
    required bool perfect,
    required int wallBounces,
    int multiplier = 1,
    bool forgiving = false,
  }) {
    final bounce = wallBounces > 0;
    if (perfect) {
      perfectStreak += 1;
    } else {
      miss(forgiving: forgiving);
    }
    final base = perfect
        ? GameConfig.perfectBase +
              math.min<int>(perfectStreak - 1, GameConfig.perfectBonusMax)
        : 1;
    final points = (base + (bounce ? GameConfig.bounceBonus : 0)) * multiplier;
    total += points;
    return ShotAward(
      points: points,
      perfect: perfect,
      bounce: bounce,
      streak: perfectStreak,
      multiplier: multiplier,
    );
  }

  void reset() {
    total = 0;
    perfectStreak = 0;
  }
}
