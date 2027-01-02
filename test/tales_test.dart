import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/data/app_language.dart';
import 'package:hoop_flick/data/mode_catalog.dart';
import 'package:hoop_flick/game/art/tale_islands.dart';
import 'package:hoop_flick/game/art/island_pixels.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'island_helpers.dart';

GameSession _roundIn(WorldId world, {int seed = 3, Realm? realm}) =>
    GameSession(seed: seed)
      ..strayPortalChance = 0
      ..portalsEnabled = true
      ..resize(GameConfig.worldWidth * 16 / 9)
      ..reset(world: world, realm: realm);

void _run(GameSession core, double seconds) {
  for (var t = 0.0; t < seconds; t += GameConfig.fixedDt) {
    core.update(GameConfig.fixedDt);
  }
}

void main() {
  test('the Long Road leads through nine lands to the mountain of fire', () {
    final lands = Realm.of(WorldId.road);
    expect(lands, hasLength(9));
    expect(lands.first, Realm.hills);
    expect(lands.last, Realm.doom);
    expect(Realm.asgard.next, isNull, reason: 'the tree ends in the city');
    expect(Realm.doom.next, isNull);
    final core = _roundIn(WorldId.road);
    expect(core.islandsLeft, 9 * core.realmLength);
    for (final land in lands) {
      for (var i = 0; i < core.realmLength; i++) {
        jumpToNext(core);
        core.update(GameConfig.cameraTime + 0.05);
        expect(core.realm, land, reason: 'island $i');
        expect(core.rules, same(land.rules));
      }
    }
    expect(core.islandsLeft, 0);
    expect(core.portal, isNotNull);
  });

  test('a lost or saved round goes on from the same land', () {
    final core = _roundIn(WorldId.road, realm: Realm.plains);
    jumpToNext(core);
    expect(core.retryRealm, Realm.plains);
    final copy = GameSession()
      ..portalsEnabled = true
      ..resize(GameConfig.worldWidth * 16 / 9);
    expect(copy.restore(core.snapshot()!), isTrue);
    expect(copy.realm, Realm.plains);
    expect(copy.islandsLeft, core.islandsLeft);
  });

  test('the beam finds a ball at rest, and its island falls apart', () {
    final core = _roundIn(WorldId.road, realm: Realm.blackland);
    final island = jumpToNext(core);
    var warned = false;
    while (core.beam == null) {
      core.update(GameConfig.fixedDt);
      warned = warned || core.beamWarning > 0;
      expect(island.crumbleStart, isNull);
    }
    expect(warned, isTrue, reason: 'it is announced');
    final side = core.beam!.sign;
    expect(side, core.beamToRight ? -1 : 1);
    while (core.beam?.sign == side) {
      core.update(GameConfig.fixedDt);
    }
    core.update(GameConfig.fixedDt);
    expect(island.crumbleStart, isNotNull);
    _run(core, GameConfig.watchCrumble + 0.1);
    expect(core.islands, isNot(contains(island)));
  });

  test('the beam does not see a ball in the air', () {
    final core = _roundIn(WorldId.road, realm: Realm.blackland);
    final island = jumpToNext(core);
    while (core.beam == null || core.beam!.abs() > 0.15) {
      core.update(GameConfig.fixedDt);
    }
    core
      ..beginAim(const Vec2.zero())
      ..releaseAim(const Vec2(0, -GameConfig.maxDrag * 0.7));
    _run(core, 0.4);
    expect(core.state, GameState.flying);
    expect(island.crumbleStart, isNull);
  });

  test('a deck heels over and the ball rolls off, but not from an aim', () {
    final core = _roundIn(WorldId.corsairs);
    final island = jumpToNext(core);
    expect(core.standing, island);
    var most = 0.0;
    for (var t = 0.0; t < GameConfig.heelTime * 2; t += GameConfig.fixedDt) {
      core.update(GameConfig.fixedDt);
      if (core.state != GameState.idle) break;
      most = most < core.heelOf(island).abs()
          ? core.heelOf(island).abs()
          : most;
    }
    expect(most, greaterThan(GameConfig.heelMost * 0.5));
    expect(most, lessThanOrEqualTo(GameConfig.heelMost));
    expect(core.state, isNot(GameState.idle), reason: 'it went overboard');

    final held = _roundIn(WorldId.corsairs);
    final deck = jumpToNext(held);
    held.beginAim(const Vec2.zero());
    _run(held, GameConfig.heelTime);
    expect(held.standing, deck, reason: 'aiming holds the ball');
    expect(held.rolling, isFalse);
  });

  test('deep snow holds the ball where it lands, and it freezes', () {
    final core = _roundIn(WorldId.winter);
    final island = core.nextIsland!;
    core
      ..beginAim(const Vec2.zero())
      ..releaseAim(dragOnto(core, island, roll: false));
    while (core.state == GameState.flying) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.standing, isNotNull);
    expect(core.rolling, isFalse);
    final at = core.ball.position;
    _run(core, GameConfig.frostDelay + GameConfig.frostTime);
    expect(core.ball.position, at);
    expect(core.frost, closeTo(1, 0.01));
  });

  test(
    'the dice bring a new rule every few islands, the same after a save',
    () {
      final core = _roundIn(WorldId.jungle);
      expect(core.diceRule, isNull);
      final seen = <DiceRule>[];
      for (var i = 0; i < GameConfig.diceIslands * 3; i++) {
        jumpToNext(core);
        core.update(GameConfig.cameraTime + 0.05);
        if (i % GameConfig.diceIslands == 0) {
          expect(core.diceRule, isNot(seen.lastOrNull));
          seen.add(core.diceRule!);
        }
        expect(core.diceRule, seen.last);
        expect(core.rules, same(seen.last.rules));
      }
      expect(seen.toSet(), hasLength(3));
      final copy = GameSession()
        ..portalsEnabled = true
        ..resize(GameConfig.worldWidth * 16 / 9);
      expect(copy.restore(core.snapshot()!), isTrue);
      expect(copy.diceRule, core.diceRule);
      core.reset();
      expect(core.diceRule, isNull);
    },
  );

  test('the lamp grants one more throw in mid-air', () {
    final core = _roundIn(WorldId.lamp)
      ..beginAim(const Vec2.zero())
      ..releaseAim(const Vec2(0, -GameConfig.maxDrag * 0.6));
    _run(core, 0.3);
    expect(core.airThrows, 1);
    core
      ..beginAim(const Vec2.zero())
      ..releaseAim(const Vec2(0, -GameConfig.maxDrag * 0.6));
    expect(core.ball.velocity.y, greaterThan(0));
    expect(core.airThrows, 0);
    core.beginAim(const Vec2.zero());
    expect(core.state, GameState.flying);
  });

  test('every land, dice rule and island of a tale has its name and art', () {
    for (final language in AppLanguage.values) {
      expect({
        for (final realm in Realm.values) realmName(realm, language),
      }, hasLength(Realm.values.length));
      expect({
        for (final rule in DiceRule.values) diceName(rule, language),
      }, hasLength(DiceRule.values.length));
    }
    var tales = 0;
    for (final style in IslandStyle.values) {
      final props = taleProps(style);
      if (props == null) continue;
      tales += 1;
      for (final sprite in [...props.large, ...props.small]) {
        for (final row in sprite.rows) {
          expect(row.length, sprite.width, reason: '$style');
        }
      }
    }
    expect(tales, 12);
  });
}
