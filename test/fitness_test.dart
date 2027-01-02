import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/data/app_language.dart';
import 'package:hoop_flick/data/mode_catalog.dart';
import 'package:hoop_flick/game/art/fitness_islands.dart';
import 'package:hoop_flick/game/art/island_pixels.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'island_helpers.dart';

GameSession _roundIn({Realm? realm}) => GameSession(seed: 3)
  ..strayPortalChance = 0
  ..portalsEnabled = true
  ..resize(GameConfig.worldWidth * 16 / 9)
  ..reset(world: WorldId.fitness, realm: realm);

/// A ball at rest on an island of the track.
(GameSession, Island) _onTheBelt() {
  final core = _roundIn(realm: Realm.track);
  final island = jumpToNext(core);
  for (var i = 0; i < 200 && core.state != GameState.idle; i++) {
    core.update(GameConfig.fixedDt);
  }
  expect(core.state, GameState.idle);
  return (core, island);
}

void main() {
  test('the World of Fitness leads through five places', () {
    final places = Realm.of(WorldId.fitness);
    expect(places, [
      Realm.gym,
      Realm.track,
      Realm.bounce,
      Realm.pool,
      Realm.summit,
    ]);
    expect(Realm.doom.next, isNull);
    final core = _roundIn();
    for (final place in places) {
      for (var i = 0; i < core.realmLength; i++) {
        jumpToNext(core);
        core.update(GameConfig.cameraTime + 0.05);
        expect(core.realm, place, reason: 'island $i');
        expect(core.rules, same(place.rules));
      }
    }
    expect(core.islandsLeft, 0);
    expect(core.portal, isNotNull);
  });

  test('a belt carries a ball at rest along and over the edge', () {
    final (core, island) = _onTheBelt();
    final belt = core.beltOf(island);
    expect(belt.abs(), GameConfig.beltSpeed);
    final from = core.ball.position.x;
    for (var i = 0; i < 20; i++) {
      core.update(GameConfig.fixedDt);
    }
    expect((core.ball.position.x - from) * belt, greaterThan(0));
    var left = false;
    for (var t = 0.0; t < 12 && !left; t += GameConfig.fixedDt) {
      core.update(GameConfig.fixedDt);
      left = core.ball.position.y < island.top - GameConfig.ballRadius;
    }
    expect(left, isTrue, reason: 'it falls off in the end');
  });

  test('belts run the other way on every other island', () {
    final core = _roundIn(realm: Realm.track);
    final a = core.beltOf(jumpToNext(core));
    final b = core.beltOf(jumpToNext(core));
    expect(a, -b);
    expect(a, isNot(0));
  });

  test('while the player aims, a belt all but stops', () {
    double carried({required bool aim}) {
      final (core, _) = _onTheBelt();
      if (aim) core.beginAim(const Vec2.zero());
      final from = core.ball.position.x;
      for (var i = 0; i < 20; i++) {
        core.update(GameConfig.fixedDt);
      }
      return (core.ball.position.x - from).abs();
    }

    expect(
      carried(aim: true),
      closeTo(carried(aim: false) * GameConfig.sweepAiming, 1e-6),
    );
  });

  test('a saved or lost round goes on from the same place', () {
    final core = _roundIn(realm: Realm.pool);
    jumpToNext(core);
    expect(core.retryRealm, Realm.pool);
    final copy = GameSession()
      ..portalsEnabled = true
      ..resize(GameConfig.worldWidth * 16 / 9);
    expect(copy.restore(core.snapshot()!), isTrue);
    expect(copy.realm, Realm.pool);
    expect(copy.islandsLeft, core.islandsLeft);
  });

  test('every place has its name and art', () {
    for (final realm in Realm.of(WorldId.fitness)) {
      expect(realmName(realm, AppLanguage.ru), isNotEmpty);
      expect(
        realmName(realm, AppLanguage.en),
        isNot(realmName(realm, AppLanguage.ru)),
      );
      final props = fitnessProps(IslandStyle.values.byName(realm.name));
      expect(props, isNotNull, reason: realm.name);
      for (final sprite in [...props!.small, ...props.large]) {
        for (final row in sprite.rows) {
          expect(row, hasLength(sprite.rows.first.length), reason: realm.name);
        }
      }
    }
  });
}
