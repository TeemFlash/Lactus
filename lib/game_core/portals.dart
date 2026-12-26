import '../config/game_config.dart';
import 'worlds.dart';

/// A ring of sparks at the end of a world's road, or a stray one that opens
/// beside the ball for a while. Flying the ball into it moves the round on to
/// [destination].
class Portal {
  Portal({
    required this.id,
    required this.destination,
    required this.x,
    required this.y,
    required this.spawnTime,
    this.closesAt,
  });

  final int id;
  final WorldId destination;

  /// It follows the ball round the ring: see `GameSession.portals`.
  double x;
  final double y;
  final double spawnTime;

  /// When a stray portal is gone again; null for one that stays open.
  final double? closesAt;
  double get radius => GameConfig.portalRadius;
  bool get leadsHome => destination.isHome;
}
