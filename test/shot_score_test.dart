import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/shot_score.dart';

void main() {
  test('perfect landings build a series and an edge landing resets it', () {
    final score = ShotScore();
    final awards = [
      score.land(perfect: true, wallBounces: 0),
      score.land(perfect: true, wallBounces: 0),
      score.land(perfect: false, wallBounces: 0),
      score.land(perfect: true, wallBounces: 0),
    ];
    expect(awards.map((award) => award.points), [2, 3, 1, 2]);
    expect(awards.map((award) => award.streak), [1, 2, 0, 1]);
    expect(awards.map((award) => award.perfect), [true, true, false, true]);
    expect(awards.map((award) => award.bounce), [false, false, false, false]);
    expect(score.total, 8);
    expect(score.perfectStreak, 1);
  });

  test('a wall bounce earns a bonus and keeps the perfect series', () {
    final score = ShotScore();
    final first = score.land(perfect: true, wallBounces: 1);
    final next = score.land(perfect: true, wallBounces: 0);
    expect(first.points, GameConfig.perfectBase + GameConfig.bounceBonus);
    expect(first.perfect, isTrue);
    expect(first.bounce, isTrue);
    expect(first.streak, 1);
    expect(next.points, GameConfig.perfectBase + 1);
    expect(next.streak, 2);
    expect(score.total, 6);
  });

  test('several wall bounces award only one bonus', () {
    final award = ShotScore().land(perfect: true, wallBounces: 4);
    expect(award.points, GameConfig.perfectBase + GameConfig.bounceBonus);
    expect(award.bounce, isTrue);
  });

  test('an edge landing after a wall bounce still gets the bonus', () {
    final award = ShotScore().land(perfect: false, wallBounces: 3);
    expect(award.points, 1 + GameConfig.bounceBonus);
    expect(award.perfect, isFalse);
    expect(award.bounce, isTrue);
    expect(award.streak, 0);
  });

  test('the series bonus is capped', () {
    final score = ShotScore();
    late ShotAward award;
    for (var landing = 0; landing < 10; landing++) {
      award = score.land(perfect: true, wallBounces: 0);
    }
    const cap = GameConfig.perfectBase + GameConfig.perfectBonusMax;
    expect(award.points, cap);
    expect(award.streak, 10);
    // 2 + 3 + 4 + 5, then the cap for the other six.
    expect(score.total, 2 + 3 + 4 + 5 + 6 * cap);
  });

  test('reset clears both total score and the perfect series', () {
    final score = ShotScore();
    score.land(perfect: true, wallBounces: 0);
    score.land(perfect: true, wallBounces: 1);
    score.reset();
    expect(score.total, 0);
    expect(score.perfectStreak, 0);
    final next = score.land(perfect: true, wallBounces: 0);
    expect(next.points, GameConfig.perfectBase);
    expect(next.streak, 1);
    expect(score.total, GameConfig.perfectBase);
  });

  test('away from home a landing is worth double', () {
    final score = ShotScore();
    final award = score.land(perfect: true, wallBounces: 1, multiplier: 2);
    expect(award.points, (GameConfig.perfectBase + GameConfig.bounceBonus) * 2);
    expect(award.multiplier, 2);
    expect(award.streak, 1);
    expect(score.total, award.points);
  });
}
