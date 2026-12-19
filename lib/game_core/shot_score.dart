import 'dart:math' as math;

import '../config/game_config.dart';

class ShotAward {
  const ShotAward({
    required this.points,
    required this.perfect,
    required this.bounce,
    required this.streak,
  });

  final int points;
  final bool perfect;
  final bool bounce;
  final int streak;
}

class ShotScore {
  int total = 0;
  int perfectStreak = 0;

  /// Scores a first landing on an island: [perfect] when it hit the middle,
  /// with a bonus after touching a side wall on the way.
  ShotAward land({required bool perfect, required int wallBounces}) {
    final bounce = wallBounces > 0;
    perfectStreak = perfect ? perfectStreak + 1 : 0;
    final base = perfect
        ? GameConfig.perfectBase +
              math.min<int>(perfectStreak - 1, GameConfig.perfectBonusMax)
        : 1;
    final points = base + (bounce ? GameConfig.bounceBonus : 0);
    total += points;
    return ShotAward(
      points: points,
      perfect: perfect,
      bounce: bounce,
      streak: perfectStreak,
    );
  }

  void reset() {
    total = 0;
    perfectStreak = 0;
  }
}
