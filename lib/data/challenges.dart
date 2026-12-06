import 'dart:math' as math;

import '../game_core/shot_score.dart';

class ChallengeDefinition {
  const ChallengeDefinition({
    required this.id,
    required this.playerName,
    required this.title,
    required this.description,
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
  final int color;
  final String jerseyNumber;
  final String portraitAsset;
  final int targetScore;
  final double? timeLimit;
  final int perfectTarget;
  final int streakTarget;
  final int bounceTarget;
}

const nbaChallenges = [
  ChallengeDefinition(
    id: 'kobe',
    playerName: 'Kobe Bryant',
    title: 'Race for Points',
    description: 'Score 24 points in 90 seconds.',
    color: 0xFF6E43AA,
    jerseyNumber: '24',
    portraitAsset: 'assets/players/kobe.jpg',
    targetScore: 24,
    timeLimit: 90,
  ),
  ChallengeDefinition(
    id: 'curry',
    playerName: 'Stephen Curry',
    title: 'Sharp Shooter',
    description: 'Make 5 perfect baskets in one round.',
    color: 0xFF187DC1,
    jerseyNumber: '30',
    portraitAsset: 'assets/players/curry.jpg',
    perfectTarget: 5,
  ),
  ChallengeDefinition(
    id: 'jordan',
    playerName: 'Michael Jordan',
    title: 'Three in a Row',
    description: 'Make 3 perfect baskets in a row.',
    color: 0xFFCF3347,
    jerseyNumber: '23',
    portraitAsset: 'assets/players/jordan.jpg',
    streakTarget: 3,
  ),
  ChallengeDefinition(
    id: 'lebron',
    playerName: 'LeBron James',
    title: 'All-Rounder',
    description: 'Make 3 perfect and 2 bounce baskets in one round.',
    color: 0xFFE4A51E,
    jerseyNumber: '23',
    portraitAsset: 'assets/players/lebron.jpg',
    perfectTarget: 3,
    bounceTarget: 2,
  ),
  ChallengeDefinition(
    id: 'shaq',
    playerName: 'Shaquille O’Neal',
    title: 'Rim Pressure',
    description: 'Score 18 points and make 3 bounce baskets in one round.',
    color: 0xFF8556B7,
    jerseyNumber: '34',
    portraitAsset: 'assets/players/shaq.jpg',
    targetScore: 18,
    bounceTarget: 3,
  ),
  ChallengeDefinition(
    id: 'dirk',
    playerName: 'Dirk Nowitzki',
    title: 'Precision Under Pressure',
    description: 'Make 4 perfect baskets in 60 seconds.',
    color: 0xFF246AA5,
    jerseyNumber: '41',
    portraitAsset: 'assets/players/dirk.jpg',
    perfectTarget: 4,
    timeLimit: 60,
  ),
];

/// Counts only scored baskets; returns to the launch hoop never call observe.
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
    // A basket exactly on the deadline is valid; the next simulation step fails.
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

  String get progressLabel {
    if (completed) return 'Completed!';
    if (failed) {
      return _timedOut ? 'Time is up' : 'Challenge failed';
    }
    final parts = <String>[];
    if (definition.targetScore > 0) {
      parts.add(
        '${math.min(_score, definition.targetScore)}/${definition.targetScore} points',
      );
    }
    if (definition.perfectTarget > 0) {
      parts.add(
        '${math.min(_perfects, definition.perfectTarget)}/${definition.perfectTarget} PERFECT',
      );
    }
    if (definition.streakTarget > 0) {
      parts.add(
        '${math.min(_streak, definition.streakTarget)}/${definition.streakTarget} in a row',
      );
    }
    if (definition.bounceTarget > 0) {
      parts.add(
        '${math.min(_bounces, definition.bounceTarget)}/${definition.bounceTarget} BOUNCE',
      );
    }
    if (remainingTime case final remaining?) {
      parts.add('${remaining.ceil()} s');
    }
    return parts.join(' · ');
  }
}
