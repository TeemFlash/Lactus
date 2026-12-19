import 'dart:math' as math;

import '../config/game_config.dart';

/// The universes a round can travel through. [home] is Pixel Lands, where
/// every round starts; every other world is reached only through a portal.
enum WorldId {
  home,
  rails,
  comic;

  bool get isHome => this == WorldId.home;
}

/// A ring floating between the islands. Bouncing the ball into it moves the
/// round to [destination]. A portal whose destination is [WorldId.home] is the
/// "original" portal, the only way back.
class Portal {
  Portal({
    required this.id,
    required this.destination,
    required this.x,
    required this.y,
    required this.spawnTime,
  });

  final int id;
  final WorldId destination;
  final double x;
  final double y;
  final double spawnTime;
  double get radius => GameConfig.portalRadius;
  bool get leadsHome => destination.isHome;
}

/// Decides when portals open and where they lead. The score thresholds are
/// drawn from [random], so a real round gets a new pattern every time.
class PortalDirector {
  PortalDirector(this.random) {
    reset();
  }

  final math.Random random;
  late int nextPortalScore;
  int _portalsInWorld = 0;

  void reset() {
    nextPortalScore = _threshold(0);
    _portalsInWorld = 0;
  }

  int _threshold(int score) =>
      score +
      GameConfig.portalScoreGapMin +
      random.nextInt(
        GameConfig.portalScoreGapMax - GameConfig.portalScoreGapMin + 1,
      );

  bool due(int score) => score >= nextPortalScore;

  /// Picks where the next portal leads from [current]. Away from home, the
  /// way back appears more often the longer the player has been searching.
  WorldId pickDestination(WorldId current) {
    if (!current.isHome) {
      final homeChance = math.min(
        GameConfig.homePortalChanceMax,
        GameConfig.homePortalChance +
            _portalsInWorld * GameConfig.homePortalChanceStep,
      );
      if (random.nextDouble() < homeChance) return WorldId.home;
    }
    final options = WorldId.values
        .where((world) => !world.isHome && world != current)
        .toList();
    return options[random.nextInt(options.length)];
  }

  void opened(int score) {
    _portalsInWorld += 1;
    nextPortalScore = _threshold(score);
  }

  void arrived(int score) {
    _portalsInWorld = 0;
    nextPortalScore = _threshold(score);
  }
}
