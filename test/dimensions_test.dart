import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'island_helpers.dart';

GameSession roundIn(WorldId world, {int seed = 3}) => GameSession(seed: seed)
  ..resize(20)
  ..reset(world: world);

void run(GameSession core, double seconds) {
  for (var t = 0.0; t < seconds; t += GameConfig.fixedDt) {
    core.update(GameConfig.fixedDt);
  }
}

void fling(GameSession core, Vec2 drag) {
  core.beginAim(const Vec2.zero());
  core.releaseAim(drag);
}

void main() {
  final myths = WorldId.values.where((world) => world.isMyth);

  test('every dimension of myth and tale has a rule that no other has', () {
    expect(myths, hasLength(14));
    final rules = {
      for (final world in myths)
        (
          world.rules.springs,
          world.rules.windy,
          world.rules.swims,
          world.rules.dark,
          world.rules.sinks,
          world.rules.turns,
          world.rules.mirrors,
          world.rules.sweeps,
          world.rules.heels,
          world.rules.watched,
          world.rules.sticks,
          world.rules.wishes,
          world.rules.dice,
          world.rules.belts,
        ),
    };
    expect(rules, hasLength(14));
  });

  for (final world in myths) {
    test('${world.name}: the bot climbs its road from island to island', () {
      for (var seed = 1; seed <= 5; seed++) {
        final core = roundIn(world, seed: seed)..portalsEnabled = true;
        core
          ..strayPortalChance = 0
          ..reset(world: world);
        var hops = 0;
        while (core.portal == null || core.standing?.end != true) {
          jumpToNext(core);
          // The last hop may go straight through the portal.
          if (core.state == GameState.warping) break;
          expect(
            core.state,
            GameState.idle,
            reason: '$world seed $seed hop $hops',
          );
          expect(
            hops++,
            lessThan(core.roadLength + 8),
            reason: '$world seed $seed',
          );
        }
      }
    });
  }

  test('Olympus: a hard landing springs up, and the hop can be thrown', () {
    final core = roundIn(WorldId.olympus);
    fling(core, dragOnto(core, core.nextIsland!));
    while (core.landings == 0) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.state, GameState.flying);
    expect(core.ball.velocity.y, greaterThan(1));
    final misses = core.misses;
    expect(core.beginAim(const Vec2.zero()), isTrue);
    core.cancelAim();
    settle(core);
    expect(core.state, GameState.idle);
    expect(core.misses, misses, reason: 'a hop on the spot is no miss');
    expect(core.landings, 1);
  });

  test('Asgard: the wind turns, and the preview knows it', () {
    final core = roundIn(WorldId.asgard)
      ..reset(world: WorldId.asgard, realm: Realm.asgard);
    var left = 0.0;
    var right = 0.0;
    for (var i = 0; i < 100; i++) {
      run(core, 0.1);
      if (core.wind < left) left = core.wind;
      if (core.wind > right) right = core.wind;
    }
    expect(left, closeTo(-GameConfig.windPush, 0.01));
    expect(right, closeTo(GameConfig.windPush, 0.01));
    const drag = Vec2(0, -2.5);
    final foreseen = core.predictLanding(drag);
    fling(core, drag);
    while (core.state == GameState.flying) {
      core.update(GameConfig.fixedDt);
    }
    expect(foreseen!.touch.x, closeTo(core.ball.position.x, 0.02));
    expect(foreseen.touch.x, isNot(closeTo(GameConfig.startX, 0.05)));
  });

  test('Atlantis: one more stroke in the water, and no third', () {
    final core = roundIn(WorldId.atlantis);
    fling(core, const Vec2(0, -2));
    run(core, 0.3);
    fling(core, const Vec2(-0.5, -2));
    expect(core.ball.velocity.y, greaterThan(5));
    run(core, 0.2);
    expect(core.beginAim(const Vec2.zero()), isFalse);
  });

  test('the Sands of Ra: an island sinks under the ball and gives way', () {
    final core = roundIn(WorldId.sands);
    final island = jumpToNext(core);
    final top = island.top;
    run(core, 2);
    expect(island.top, lessThan(top - 0.2));
    expect(core.ball.position.y, closeTo(island.top + core.ballRadius, 1e-6));
    run(core, 8);
    expect(core.islands, isNot(contains(island)));
    expect(core.state, isNot(GameState.idle));
  });

  test('rows of the sky of Tengri go round, each the other way', () {
    final core = roundIn(WorldId.tengri);
    final before = {for (final island in core.islands) island: island.x};
    core.update(1);
    for (final island in core.islands.where((island) => !island.end)) {
      final moved = island.x - before[island]!;
      final way = island.road.isEven ? 1 : -1;
      // Give or take a whole turn: an island is kept on the ball's side.
      final round = (moved / GameConfig.ringWidth).round();
      expect(
        moved - round * GameConfig.ringWidth,
        closeTo(way * GameConfig.turnSpeed, 0.02),
      );
    }
  });

  test('the Land of Spirits swaps left and right', () {
    final plain = roundIn(WorldId.home).throwOf(const Vec2(-1, -2));
    final core = roundIn(WorldId.spirits);
    final flung = core.throwOf(const Vec2(-1, -2));
    expect(flung.x, closeTo(-plain.x, 1e-9));
    expect(flung.y, closeTo(plain.y, 1e-9));
  });

  test('the City of the Sun: islands glide, and wait for the aim', () {
    double travelled(GameSession core) {
      var way = 0.0;
      for (var i = 0; i < 240; i++) {
        final x = core.islands.last.x;
        core.update(GameConfig.fixedDt);
        way += (core.islands.last.x - x).abs();
      }
      return way;
    }

    final free = travelled(roundIn(WorldId.sun));
    final held = travelled(roundIn(WorldId.sun)..beginAim(const Vec2.zero()));
    expect(free, greaterThan(0.7));
    expect(held, lessThan(free * 0.4));
  });
}
