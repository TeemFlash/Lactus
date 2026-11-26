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

  ShotAward award({required bool rimTouched, required int wallBounces}) {
    final perfect = !rimTouched;
    final bounce = rimTouched || wallBounces > 0;
    perfectStreak = perfect ? perfectStreak + 1 : 0;
    final base = perfect ? GameConfig.perfectBase + perfectStreak - 1 : 1;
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
