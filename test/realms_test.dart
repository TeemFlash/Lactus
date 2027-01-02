import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game/art/island_pixels.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'island_helpers.dart';

GameSession _climb({
  int seed = 3,
  GameMode mode = GameMode.journey,
  Realm? from,
}) => GameSession(seed: seed)
  ..strayPortalChance = 0
  ..portalsEnabled = true
  ..resize(GameConfig.worldWidth * 16 / 9)
  ..mode = mode
  ..singleWorld = WorldId.asgard
  ..reset(world: WorldId.asgard, realm: from);

void _hop(GameSession core, [int times = 1]) {
  for (var i = 0; i < times; i++) {
    jumpToNext(core);
    core.update(GameConfig.cameraTime + 0.05);
  }
}

void main() {
  test('the road through Asgard climbs from realm to realm to a portal', () {
    for (var seed = 0; seed < 4; seed++) {
      final core = _climb(seed: seed);
      expect(core.realm, Realm.helheim);
      expect(core.rules.dark, isTrue);
      expect(
        core.islandsLeft,
        Realm.of(WorldId.asgard).length * core.realmLength,
      );
      for (final realm in Realm.of(WorldId.asgard)) {
        for (var i = 0; i < core.realmLength; i++) {
          _hop(core);
          expect(core.realm, realm, reason: 'seed $seed, island $i');
          expect(core.standing!.realm, realm);
          expect(core.rules, same(realm.rules));
        }
      }
      expect(core.islandsLeft, 0);
      expect(core.portal, isNotNull);
      expect(core.nextIsland, isNull);
    }
  });

  test('islands look, and are solid, like those of their realm', () {
    final core = _climb();
    _hop(core, core.realmLength - 1);
    final styles = {
      for (final island in core.islands)
        islandStyleOf(core.world, island.realm),
    };
    expect(styles, containsAll([IslandStyle.underworld, IslandStyle.ice]));
    final next = core.islands.firstWhere(
      (island) => island.realm == Realm.niflheim,
    );
    final drawn = generateIsland(
      seed: next.seed,
      width: islandPixelWidth(next.halfWidth),
      style: IslandStyle.ice,
    );
    expect(core.bodyOf(next, core.world).top, drawn.solidTop);
  });

  test('an island of Muspelheim burns away under the ball', () {
    final core = _climb(from: Realm.muspelheim);
    expect(core.islandsLeft, 7 * core.realmLength);
    final island = jumpToNext(core);
    expect(island.crumbleStart, isNotNull);
    core.update(GameConfig.burnTime - 0.6);
    expect(core.islands, contains(island));
    core.update(0.8);
    expect(core.islands, isNot(contains(island)));
    expect(core.standing, isNull, reason: 'it falls');
  });

  test('each realm has a rule of its own', () {
    final rules = [
      for (final realm in Realm.of(WorldId.asgard))
        (
          realm.rules.dark,
          realm.rules.slides,
          realm.rules.burns,
          realm.rules.lifts,
          realm.rules.reachScale,
          realm.rules.turns,
          realm.rules.springs,
          realm.rules.gravityScale,
          realm.rules.windy,
        ),
    ];
    expect(rules.toSet(), hasLength(9));
  });

  test('the islands of Svartalfheim go up and down, and wait for an aim', () {
    final core = _climb(from: Realm.svartalfheim);
    core.update(GameConfig.liftTime);
    final next = core.nextIsland!;
    final x = next.x;
    double travel(double time) {
      var way = 0.0;
      for (var t = 0.0; t < time; t += 0.1) {
        final before = next.top;
        core.update(0.1);
        way += (next.top - before).abs();
      }
      return way;
    }

    expect(travel(GameConfig.liftTime), closeTo(4 * GameConfig.liftY, 0.1));
    expect(next.x, x);
    core.beginAim(const Vec2.zero());
    expect(travel(GameConfig.liftTime / 2), lessThan(GameConfig.liftY));
    core.cancelAim();
    // The ball rides up and down with its island.
    final under = jumpToNext(core);
    core.update(1);
    expect(core.standing, under);
    expect(core.ball.position.y - under.top, closeTo(core.ballRadius, 0.05));
  });

  test('a lost round goes on from the realm it was lost in', () {
    final core = _climb();
    _hop(core, core.realmLength + 1);
    expect(core.retryRealm, Realm.niflheim);
    core.reset(world: core.retryWorld, realm: core.retryRealm);
    expect(core.realm, Realm.niflheim);
    expect(core.islands.first.realm, Realm.niflheim);
    expect(core.islandsLeft, 8 * core.realmLength);
    core.reset(world: WorldId.home);
    expect(core.realm, isNull);
    expect(core.retryRealm, isNull);
  });

  test('a saved climb goes on in the same realm', () {
    final core = _climb(from: Realm.niflheim);
    _hop(core, core.realmLength + 1);
    final copy = GameSession()
      ..portalsEnabled = true
      ..resize(GameConfig.worldWidth * 16 / 9);
    expect(copy.restore(core.snapshot()!), isTrue);
    expect(copy.realm, Realm.muspelheim);
    expect(copy.rules, same(Realm.muspelheim.rules));
    expect(copy.islandsLeft, core.islandsLeft);
    expect(
      [for (final island in copy.islands) island.realm],
      [for (final island in core.islands) island.realm],
    );
    // One from before there were realms ends in the city.
    final old = core.snapshot()!..remove('realm');
    expect(copy.restore(old), isTrue);
    expect(copy.realm, isNull);
    expect(copy.rules.windy, isTrue);
  });

  test('a single dimension stays in the city once it is there', () {
    final core = _climb(mode: GameMode.single);
    _hop(core, Realm.of(WorldId.asgard).length * core.realmLength + 3);
    expect(core.realm, Realm.asgard);
    expect(core.portal, isNull);
    expect(core.nextIsland, isNotNull);
  });

  test('chaos over Asgard has no tree to climb', () {
    final core = _climb(mode: GameMode.chaos);
    expect(core.rulesOf, isNot(WorldId.asgard));
    expect(core.realm, isNull);
  });
}
