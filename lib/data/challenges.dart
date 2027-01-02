import 'dart:math' as math;

import '../game_core/shot_score.dart';
import 'app_language.dart';

class ChallengeDefinition {
  const ChallengeDefinition({
    required this.id,
    required this.playerName,
    required this.title,
    required this.description,
    required this.playerNameEn,
    required this.titleEn,
    required this.descriptionEn,
    required this.color,
    required this.jerseyNumber,
    required this.portraitAsset,
    this.targetScore = 0,
    this.timeLimit,
    this.perfectTarget = 0,
    this.streakTarget = 0,
    this.bounceTarget = 0,
  });

  final String id;
  final String playerName;
  final String title;
  final String description;
  final String playerNameEn;
  final String titleEn;
  final String descriptionEn;
  final int color;
  final String jerseyNumber;
  final String portraitAsset;
  final int targetScore;
  final double? timeLimit;
  final int perfectTarget;
  final int streakTarget;
  final int bounceTarget;

  String playerNameFor(AppLanguage language) =>
      language.text(playerName, playerNameEn);
  String titleFor(AppLanguage language) => language.text(title, titleEn);
  String descriptionFor(AppLanguage language) =>
      language.text(description, descriptionEn);
}

const nbaChallenges = [
  ChallengeDefinition(
    id: 'kobe',
    playerName: 'Коби Брайант',
    title: 'Гонка за очками',
    description: 'Набери 24 очка за 90 секунд.',
    playerNameEn: 'Kobe Bryant',
    titleEn: 'Race for Points',
    descriptionEn: 'Score 24 points in 90 seconds.',
    color: 0xFF6E43AA,
    jerseyNumber: '24',
    portraitAsset: 'assets/players/kobe.jpg',
    targetScore: 24,
    timeLimit: 90,
  ),
  ChallengeDefinition(
    id: 'curry',
    playerName: 'Стефен Карри',
    title: 'Точная рука',
    description: 'Сделай 5 точных приземлений за один раунд.',
    playerNameEn: 'Stephen Curry',
    titleEn: 'Sharp Shooter',
    descriptionEn: 'Make 5 perfect landings in one round.',
    color: 0xFF187DC1,
    jerseyNumber: '30',
    portraitAsset: 'assets/players/curry.jpg',
    perfectTarget: 5,
  ),
  ChallengeDefinition(
    id: 'jordan',
    playerName: 'Майкл Джордан',
    title: 'Три подряд',
    description: 'Приземлись точно в центр 3 раза подряд.',
    playerNameEn: 'Michael Jordan',
    titleEn: 'Three in a Row',
    descriptionEn: 'Make 3 perfect landings in a row.',
    color: 0xFFCF3347,
    jerseyNumber: '23',
    portraitAsset: 'assets/players/jordan.jpg',
    streakTarget: 3,
  ),
  ChallengeDefinition(
    id: 'lebron',
    playerName: 'Леброн Джеймс',
    title: 'Универсал',
    description: '3 точных приземления и 2 отскока от боков островов за раунд.',
    playerNameEn: 'LeBron James',
    titleEn: 'All-Rounder',
    descriptionEn:
        'Make 3 perfect landings and 2 bounces off an island in one round.',
    color: 0xFFE4A51E,
    jerseyNumber: '23',
    portraitAsset: 'assets/players/lebron.jpg',
    perfectTarget: 3,
    bounceTarget: 2,
  ),
  ChallengeDefinition(
    id: 'shaq',
    playerName: 'Шакил О’Нил',
    title: 'Сила прыжка',
    description: 'Набери 18 очков и 3 раза отскочи от бока острова за раунд.',
    playerNameEn: 'Shaquille O’Neal',
    titleEn: 'Jump Power',
    descriptionEn: 'Score 18 points and bounce off the side of an island 3 times in one round.',
    color: 0xFF8556B7,
    jerseyNumber: '34',
    portraitAsset: 'assets/players/shaq.jpg',
    targetScore: 18,
    bounceTarget: 3,
  ),
  ChallengeDefinition(
    id: 'dirk',
    playerName: 'Дирк Новицки',
    title: 'Точность под давлением',
    description: 'Сделай 4 точных приземления за 60 секунд.',
    playerNameEn: 'Dirk Nowitzki',
    titleEn: 'Precision Under Pressure',
    descriptionEn: 'Make 4 perfect landings in 60 seconds.',
    color: 0xFF246AA5,
    jerseyNumber: '41',
    portraitAsset: 'assets/players/dirk.jpg',
    perfectTarget: 4,
    timeLimit: 60,
  ),
];

/// Counts only landings on new islands; hops that land back on the same
/// island or on the hill never call observe, they only break the streak.
class ChallengeProgress {
  ChallengeProgress(this.definition, {this.startTime = 0});

  final ChallengeDefinition definition;
  final double startTime;
  double _elapsed = 0;
  int _score = 0;
  int _perfects = 0;
  int _streak = 0;
  int _bounces = 0;
  bool completed = false;
  bool failed = false;
  bool _timedOut = false;

  double? get remainingTime => definition.timeLimit == null
      ? null
      : math.max(0.0, definition.timeLimit! - _elapsed);

  void observe(
    ShotAward award, {
    required int totalScore,
    required double simulationTime,
  }) {
    if (completed || failed) return;
    update(simulationTime);
    if (failed) return;
    _score = totalScore;
    if (award.perfect) _perfects++;
    if (award.bounce) _bounces++;
    _streak = award.perfect ? award.streak : 0;
    completed =
        _score >= definition.targetScore &&
        _perfects >= definition.perfectTarget &&
        _streak >= definition.streakTarget &&
        _bounces >= definition.bounceTarget;
  }

  void update(double simulationTime) {
    if (completed || failed) return;
    _elapsed = math.max(_elapsed, simulationTime - startTime);
    // A landing exactly on the deadline is valid; the next step fails.
    if (definition.timeLimit case final limit? when _elapsed > limit) {
      failed = true;
      _timedOut = true;
    }
  }

  void resetStreak() {
    if (!completed && !failed) _streak = 0;
  }

  void finishRound() {
    if (!completed) failed = true;
  }

  String get progressLabel => labelFor(AppLanguage.ru);

  String labelFor(AppLanguage language) {
    if (completed) return language.text('Выполнено!', 'Completed!');
    if (failed) {
      return _timedOut
          ? language.text('Время вышло', 'Time is up')
          : language.text('Испытание не пройдено', 'Challenge failed');
    }
    final parts = <String>[];
    if (definition.targetScore > 0) {
      parts.add(
        '${math.min(_score, definition.targetScore)}/${definition.targetScore} ${language.text('очков', 'points')}',
      );
    }
    if (definition.perfectTarget > 0) {
      parts.add(
        '${math.min(_perfects, definition.perfectTarget)}/${definition.perfectTarget} PERFECT',
      );
    }
    if (definition.streakTarget > 0) {
      parts.add(
        '${math.min(_streak, definition.streakTarget)}/${definition.streakTarget} ${language.text('подряд', 'in a row')}',
      );
    }
    if (definition.bounceTarget > 0) {
      parts.add(
        '${math.min(_bounces, definition.bounceTarget)}/${definition.bounceTarget} BOUNCE',
      );
    }
    if (remainingTime case final remaining?) {
      parts.add('${remaining.ceil()} ${language.text('с', 's')}');
    }
    return parts.join(' · ');
  }
}
