import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/data/challenges.dart';
import 'package:hoop_flick/game_core/shot_score.dart';

ShotAward shot({bool perfect = true, bool bounce = false, int streak = 1}) =>
    ShotAward(points: 2, perfect: perfect, bounce: bounce, streak: streak);

ChallengeProgress challenge(String id, {double startTime = 0}) =>
    ChallengeProgress(
      nbaChallenges.singleWhere((item) => item.id == id),
      startTime: startTime,
    );

void main() {
  test('six player challenges have distinct goals and English copy', () {
    expect(nbaChallenges.map((item) => item.id).toSet().length, 6);
    for (final definition in nbaChallenges) {
      expect(definition.portraitAsset, 'assets/players/${definition.id}.jpg');
      expect(definition.playerName, isNotEmpty);
      expect(definition.title, isNotEmpty);
      expect(definition.description, isNotEmpty);
      expect(definition.description, matches(RegExp(r'^[ -~’]+$')));
    }
  });

  test('Kobe allows the exact deadline and keeps completed result', () {
    final progress = challenge('kobe', startTime: 10);
    progress.update(100);
    expect(progress.failed, isFalse);
    expect(progress.remainingTime, 0);
    progress.observe(shot(), totalScore: 24, simulationTime: 100);
    expect(progress.completed, isTrue);
    progress.update(101);
    progress.finishRound();
    expect(progress.failed, isFalse);
  });

  test('Kobe rejects a basket after the deadline and never reopens', () {
    final progress = challenge('kobe');
    progress.observe(shot(), totalScore: 23, simulationTime: 80);
    expect(progress.completed, isFalse);
    progress.observe(shot(), totalScore: 24, simulationTime: 90 + 1 / 120);
    expect(progress.failed, isTrue);
    expect(progress.completed, isFalse);
    expect(progress.progressLabel, 'Time is up');
    progress.observe(shot(), totalScore: 30, simulationTime: 89);
    expect(progress.completed, isFalse);
  });

  test('timer uses game time and never rewinds', () {
    final progress = challenge('kobe', startTime: 100);
    progress.update(110);
    progress.update(110);
    progress.update(109);
    expect(progress.remainingTime, 80);
    expect(progress.progressLabel, contains('80 s'));
  });

  test('Curry counts clean baskets even with a rim-contact basket between', () {
    final progress = challenge('curry');
    for (var i = 0; i < 4; i++) {
      progress.observe(shot(), totalScore: 2 * (i + 1), simulationTime: i * 2);
    }
    progress.observe(
      shot(perfect: false, bounce: true),
      totalScore: 10,
      simulationTime: 9,
    );
    expect(progress.completed, isFalse);
    progress.observe(shot(bounce: true), totalScore: 13, simulationTime: 12);
    expect(progress.completed, isTrue);
  });

  test('Jordan streak resets on rim contact and return without score', () {
    final progress = challenge('jordan');
    progress.observe(shot(streak: 2), totalScore: 5, simulationTime: 4);
    expect(progress.progressLabel, '2/3 in a row');
    progress.resetStreak();
    expect(progress.progressLabel, '0/3 in a row');
    progress.observe(shot(streak: 1), totalScore: 7, simulationTime: 8);
    progress.observe(
      shot(perfect: false, bounce: true, streak: 0),
      totalScore: 9,
      simulationTime: 10,
    );
    expect(progress.progressLabel, '0/3 in a row');
    expect(progress.completed, isFalse);
    progress.observe(shot(streak: 3), totalScore: 18, simulationTime: 20);
    expect(progress.completed, isTrue);
  });

  test('LeBron needs both goals and accepts clean wall-bounce baskets', () {
    final progress = challenge('lebron');
    for (var i = 0; i < 3; i++) {
      progress.observe(
        shot(),
        totalScore: 2 * i,
        simulationTime: 2 * i.toDouble(),
      );
    }
    expect(progress.completed, isFalse);
    progress.observe(
      shot(perfect: false, bounce: true),
      totalScore: 8,
      simulationTime: 8,
    );
    expect(progress.completed, isFalse);
    progress.observe(shot(bounce: true), totalScore: 11, simulationTime: 10);
    expect(progress.completed, isTrue);
  });

  test('Shaq requires both 18 points and three bounce baskets', () {
    final progress = challenge('shaq');
    for (var i = 1; i <= 2; i++) {
      progress.observe(
        shot(bounce: true),
        totalScore: i * 9,
        simulationTime: i.toDouble(),
      );
      expect(progress.completed, isFalse);
    }
    expect(progress.progressLabel, '18/18 points · 2/3 BOUNCE');
    progress.observe(shot(bounce: true), totalScore: 21, simulationTime: 3);
    expect(progress.completed, isTrue);

    final missingPoints = challenge('shaq');
    for (var i = 1; i <= 3; i++) {
      missingPoints.observe(
        shot(bounce: true),
        totalScore: i * 3,
        simulationTime: i.toDouble(),
      );
    }
    expect(missingPoints.completed, isFalse);
    missingPoints.observe(shot(), totalScore: 18, simulationTime: 4);
    expect(missingPoints.completed, isTrue);
  });

  test('Dirk requires four perfect baskets before the deadline', () {
    final progress = challenge('dirk');
    for (var i = 1; i <= 3; i++) {
      progress.observe(shot(), totalScore: i * 2, simulationTime: i * 10);
      expect(progress.completed, isFalse);
    }
    progress.observe(shot(perfect: false), totalScore: 7, simulationTime: 45);
    expect(progress.completed, isFalse);
    progress.observe(shot(), totalScore: 9, simulationTime: 60);
    expect(progress.completed, isTrue);

    final late = challenge('dirk');
    for (var i = 1; i <= 3; i++) {
      late.observe(shot(), totalScore: i * 2, simulationTime: i * 10);
    }
    late.observe(shot(), totalScore: 8, simulationTime: 60 + 1 / 120);
    expect(late.failed, isTrue);
    expect(late.completed, isFalse);
  });

  test('progress, timers and terminal results use English text', () {
    final timed = challenge('kobe');
    timed.observe(shot(), totalScore: 2, simulationTime: 10);
    expect(timed.progressLabel, '2/24 points · 80 s');
    timed.update(91);
    expect(timed.progressLabel, 'Time is up');

    final streak = challenge('jordan');
    streak.observe(shot(streak: 2), totalScore: 5, simulationTime: 1);
    expect(streak.progressLabel, '2/3 in a row');
    streak.observe(shot(streak: 3), totalScore: 9, simulationTime: 2);
    expect(streak.progressLabel, 'Completed!');

    final failed = challenge('dirk')..finishRound();
    expect(failed.progressLabel, 'Challenge failed');
    expect(challenge('lebron').progressLabel, '0/3 PERFECT · 0/2 BOUNCE');
  });

  test(
    'unfinished challenge fails when round ends without awarding progress',
    () {
      final progress = challenge('curry');
      progress.finishRound();
      progress.observe(shot(), totalScore: 100, simulationTime: 0);
      expect(progress.failed, isTrue);
      expect(progress.completed, isFalse);
      expect(progress.progressLabel, 'Challenge failed');
    },
  );
}
