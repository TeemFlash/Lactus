import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/game_core/shot_score.dart';

void main() {
  test('perfect series grows and a rim contact resets it', () {
    final score = ShotScore();
    final awards = [
      score.award(rimTouched: false, wallBounces: 0),
      score.award(rimTouched: false, wallBounces: 0),
      score.award(rimTouched: true, wallBounces: 0),
      score.award(rimTouched: false, wallBounces: 0),
    ];
    expect(awards.map((award) => award.points), [2, 3, 2, 2]);
    expect(awards.map((award) => award.streak), [1, 2, 0, 1]);
    expect(awards.map((award) => award.perfect), [true, true, false, true]);
    expect(awards.map((award) => award.bounce), [false, false, true, false]);
    expect(score.total, 9);
    expect(score.perfectStreak, 1);
  });

  test('clean wall bounce earns a bonus and preserves the perfect series', () {
    final score = ShotScore();
    final first = score.award(rimTouched: false, wallBounces: 1);
    final next = score.award(rimTouched: false, wallBounces: 0);
    expect(first.points, 3);
    expect(first.perfect, isTrue);
    expect(first.bounce, isTrue);
    expect(first.streak, 1);
    expect(next.points, 3);
    expect(next.streak, 2);
    expect(score.total, 6);
  });

  test('multiple wall bounces award only one bonus', () {
    final award = ShotScore().award(rimTouched: false, wallBounces: 4);
    expect(award.points, 3);
    expect(award.bounce, isTrue);
  });

  test('rim and wall contact award only one bonus', () {
    final award = ShotScore().award(rimTouched: true, wallBounces: 3);
    expect(award.points, 2);
    expect(award.perfect, isFalse);
    expect(award.bounce, isTrue);
    expect(award.streak, 0);
  });

  test('the tenth clean shot awards eleven points', () {
    final score = ShotScore();
    late ShotAward award;
    for (var shot = 0; shot < 10; shot++) {
      award = score.award(rimTouched: false, wallBounces: 0);
    }
    expect(award.points, 11);
    expect(award.streak, 10);
    expect(score.total, 65);
  });

  test('reset clears both total score and the perfect series', () {
    final score = ShotScore();
    score.award(rimTouched: false, wallBounces: 0);
    score.award(rimTouched: false, wallBounces: 1);
    score.reset();
    expect(score.total, 0);
    expect(score.perfectStreak, 0);
    final next = score.award(rimTouched: false, wallBounces: 0);
    expect(next.points, 2);
    expect(next.streak, 1);
    expect(score.total, 2);
  });
}
