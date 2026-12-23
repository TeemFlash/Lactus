import '../config/game_config.dart';
import '../game/art/island_pixels.dart';
import 'game_session.dart' show Vec2;
import 'worlds.dart';

/// The solid outline of an island, pixel for pixel as it is drawn: for each
/// column of its art, the rows of rock from [top] down to [bottom] below
/// the walkable line, or -1 where the column is air. Column [origin] starts
/// at the island's middle.
class IslandBody {
  IslandBody({
    required this.top,
    required this.bottom,
    required this.origin,
    this.crest,
  });

  final List<int> top;
  final List<int> bottom;
  final int origin;

  /// The uneven top of a meteorite, as corners from left to right relative
  /// to the island's middle and its walkable line, which is its highest
  /// point. Null where the top is flat.
  final List<Vec2>? crest;

  static const unit = 1 / GameConfig.islandPixelsPerUnit;

  /// Left edge of column [i], relative to the island's middle.
  double left(int i) => (i - origin) * unit;

  /// The lowest point of the rock, below the walkable line.
  late final double depth =
      (bottom.fold(0, (a, b) => a > b ? a : b) + 1) * unit;

  /// Leftmost and rightmost solid column.
  late final int first = top.indexWhere((t) => t >= 0);
  late final int last = top.lastIndexWhere((t) => t >= 0);
}

/// How the islands of [world] look, and so how they are shaped.
IslandStyle islandStyleOf(WorldId world) => switch (world) {
  // The stadium has no islands.
  WorldId.home || WorldId.stadium => IslandStyle.pixelLands,
  WorldId.ice => IslandStyle.ice,
  WorldId.moon => IslandStyle.moon,
  WorldId.fire => IslandStyle.fire,
};

/// Art pixels across an island [halfWidth] u wide on each side.
int islandPixelWidth(double halfWidth) =>
    (halfWidth * 2 * GameConfig.islandPixelsPerUnit).round();

/// The outline of the island the game draws for [seed] in [world].
IslandBody islandBodyFromArt(int seed, double halfWidth, WorldId world) {
  final art = generateIsland(
    seed: seed,
    width: islandPixelWidth(halfWidth),
    style: islandStyleOf(world),
  );
  return IslandBody(
    top: art.solidTop,
    bottom: art.solidBottom,
    origin: art.originX,
    crest: switch (art.crest) {
      null => null,
      final crest => [
        for (final (x, y) in crest)
          Vec2(x * IslandBody.unit, -y * IslandBody.unit),
      ],
    },
  );
}
