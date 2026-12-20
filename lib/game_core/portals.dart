import '../config/game_config.dart';
import 'worlds.dart';

/// A swirl of light at the end of a world's road. Flying the ball into it
/// moves the round on to [destination].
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
