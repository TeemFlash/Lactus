import 'dart:math' as math;

import '../config/game_config.dart';
import '../game/art/island_pixels.dart';
import 'worlds.dart';

/// The solid outline of an island, pixel for pixel as it is drawn: for each
/// column of its art, the rows of rock from [top] down to [bottom] below
/// the walkable line, or -1 where the column is air. Column [origin] starts
/// at the island's middle.
///
/// Most islands have a flat top to stand on. One that is [uneven] has none:
/// the ball stands and rolls on the outline itself.
class IslandBody {
  IslandBody({
    required this.top,
    required this.bottom,
    required this.origin,
    this.uneven = false,
  });

  final bool uneven;

  final List<int> top;
  final List<int> bottom;
  final int origin;

  static const unit = 1 / GameConfig.islandPixelsPerUnit;

  /// Left edge of column [i], relative to the island's middle.
  double left(int i) => (i - origin) * unit;

  /// The lowest point of the rock, below the walkable line.
  late final double depth =
      (bottom.fold(0, (a, b) => a > b ? a : b) + 1) * unit;

  /// Leftmost and rightmost solid column.
  late final int first = top.indexWhere((t) => t >= 0);
  late final int last = top.lastIndexWhere((t) => t >= 0);

  /// Height of the outline over each column's middle, against the highest
  /// point of the island, smoothed over the steps between pixels.
  late final List<double> _crown = [
    for (var i = 0; i < top.length; i++) _smooth(i),
  ];

  double _smooth(int i) {
    if (top[i] < 0) return double.negativeInfinity;
    var sum = 0.0;
    var weight = 0;
    for (var k = -3; k <= 3; k++) {
      final j = i + k;
      // The same reach on both sides, so that ends do not droop.
      if (j < first || j > last || i - k < first || i - k > last) continue;
      if (top[j] < 0) continue;
      final w = 4 - k.abs();
      sum -= top[j] * w;
      weight += w;
    }
    return sum / weight * unit;
  }

  /// Height of the centre of a ball of radius [r] that rests on the outline
  /// [x] from the island's middle, against the island's highest point; minus
  /// infinity where nothing is under it. Points that would hold it above
  /// [ceiling] are left out: they are a wall beside it.
  double rest(double x, double r, {double ceiling = double.infinity}) {
    var best = double.negativeInfinity;
    final from = math.max(first, origin + ((x - r) / unit).floor() - 1);
    final to = math.min(last, origin + ((x + r) / unit).ceil());
    for (var i = from; i <= to; i++) {
      final dx = left(i) + unit / 2 - x;
      if (dx.abs() >= r) continue;
      final height = _crown[i] + math.sqrt(r * r - dx * dx);
      if (height <= ceiling && height > best) best = height;
    }
    return best;
  }
}

/// How the islands of [world] look, and so how they are shaped. Where there
/// are realms they are those of the [realm] they float in.
IslandStyle islandStyleOf(WorldId world, [Realm? realm]) => switch (world) {
  WorldId.asgard ||
  WorldId.road ||
  WorldId.fitness when realm != null => switch (realm) {
    Realm.helheim => IslandStyle.underworld,
    Realm.niflheim => IslandStyle.ice,
    Realm.muspelheim => IslandStyle.fire,
    Realm.svartalfheim => IslandStyle.svartalfheim,
    Realm.jotunheim => IslandStyle.jotunheim,
    Realm.midgard => IslandStyle.midgard,
    Realm.vanaheim => IslandStyle.vanaheim,
    Realm.alfheim => IslandStyle.alfheim,
    Realm.asgard => IslandStyle.asgard,
    Realm.hills => IslandStyle.hills,
    Realm.oldwood => IslandStyle.oldwood,
    Realm.falls => IslandStyle.falls,
    Realm.halls => IslandStyle.svartalfheim,
    Realm.goldwood => IslandStyle.goldwood,
    Realm.plains => IslandStyle.plains,
    Realm.whitecity => IslandStyle.whitecity,
    Realm.blackland => IslandStyle.blackland,
    Realm.doom => IslandStyle.fire,
    Realm.gym => IslandStyle.gym,
    Realm.track => IslandStyle.track,
    Realm.bounce => IslandStyle.bounce,
    Realm.pool => IslandStyle.pool,
    Realm.summit => IslandStyle.summit,
  },
  WorldId.home => IslandStyle.pixelLands,
  WorldId.stadium => IslandStyle.stadium,
  WorldId.ice => IslandStyle.ice,
  WorldId.moon => IslandStyle.moon,
  WorldId.fire => IslandStyle.fire,
  WorldId.olympus => IslandStyle.olympus,
  WorldId.asgard => IslandStyle.asgard,
  WorldId.atlantis => IslandStyle.atlantis,
  WorldId.underworld => IslandStyle.underworld,
  WorldId.sands => IslandStyle.sands,
  WorldId.tengri => IslandStyle.tengri,
  WorldId.spirits => IslandStyle.spirits,
  WorldId.sun => IslandStyle.sun,
  WorldId.road => IslandStyle.hills,
  WorldId.corsairs => IslandStyle.corsairs,
  WorldId.winter => IslandStyle.winter,
  WorldId.jungle => IslandStyle.jungle,
  WorldId.lamp => IslandStyle.lamp,
  WorldId.fitness => IslandStyle.gym,
};

/// Art pixels across an island [halfWidth] u wide on each side.
int islandPixelWidth(double halfWidth) =>
    (halfWidth * 2 * GameConfig.islandPixelsPerUnit).round();

/// The outline of the island the game draws for [seed] in [world].
IslandBody islandBodyFromArt(
  int seed,
  double halfWidth,
  WorldId world, [
  Realm? realm,
]) {
  final art = generateIsland(
    seed: seed,
    width: islandPixelWidth(halfWidth),
    style: islandStyleOf(world, realm),
  );
  return IslandBody(
    top: art.solidTop,
    bottom: art.solidBottom,
    origin: art.originX,
    uneven: world == WorldId.moon,
  );
}
