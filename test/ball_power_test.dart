import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/data/customization_catalog.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'dimensions_test.dart' show fling, run;
import 'island_helpers.dart';

GameSession roundOf(
  BallPower? power, {
  WorldId world = WorldId.home,
  int seed = 3,
}) => GameSession(seed: seed)
  ..strayPortalChance = 0
  ..power = power
  ..resize(20)
  ..reset(world: world);

/// Throws the ball flat off its island, to fall past everything.
void fall(GameSession core) {
  core
    ..beginAim(const Vec2.zero())
    ..releaseAim(const Vec2(0, -3));
  core.ball
    ..position = Vec2(core.ball.position.x, core.cameraBottom - 1)
    ..velocity = const Vec2(0, -5);
  core.update(GameConfig.fixedDt);
}

void main() {
  test('every ball has a power and says what it is in both languages', () {
    for (final ball in ballStyles) {
      expect(BallPower.of(ball.id), isNotNull, reason: ball.id);
      expect(ball.power, isNotEmpty);
      expect(ball.powerEn, isNotEmpty);
    }
    expect(BallPower.values, hasLength(ballStyles.length));
  });

  test('what is planned is what happens, with every ball in every world', () {
    for (final power in BallPower.values) {
      for (final world in WorldId.values) {
        final core = roundOf(power, world: world);
        for (var hop = 0; hop < 2; hop++) {
          if (core.standing?.end ?? false) break;
          final uses = core.powerUses;
          final next = core.nextIsland!;
          // A springy or lunar throw is planned as the aim stands. In some
          // worlds the next island has to come round first.
          Vec2? drag;
          var began = 0;
          for (var wait = 0; drag == null; wait++) {
            core.beginAim(const Vec2.zero());
            began = core.powerUses;
            try {
              drag = dragOnto(core, next);
            } on StateError {
              expect(wait, lessThan(40), reason: '$power in $world: reach');
              core.cancelAim();
              run(core, 0.25);
            }
          }
          final plan = core.predictRest(drag);
          expect(core.powerUses, began, reason: '$power planned with');
          // On a deck the player takes hold of the ball as soon as it is
          // down, which the plan of a throw does not know.
          final planned = core.rules.heels
              ? core.predictLanding(drag)?.touch.island
              : plan?.island;
          expect(planned, next, reason: '$power in $world');
          core.releaseAim(drag);
          settle(core);
          if (core.state == GameState.warping) break;
          expect(core.standing, next, reason: '$power in $world, hop $hop');
          expect(core.powerUses, greaterThanOrEqualTo(uses));
        }
      }
    }
  });

  test('classic: a slip is forgiven, the next not before it recharges', () {
    final core = roundOf(BallPower.classic);
    jumpToNext(core, roll: false);
    core.scoring.perfectStreak = 3;
    final edge = core.nextIsland!.halfWidth * 0.8;
    jumpToNext(core, offset: edge, roll: false);
    expect(core.scoring.perfectStreak, 3);
    expect(core.powerReady, isFalse);
    jumpToNext(core, offset: core.nextIsland!.halfWidth * 0.8, roll: false);
    expect(core.scoring.perfectStreak, 0);
    run(core, BallPower.classic.cooldown);
    expect(core.powerReady, isTrue);
  });

  test('graffiti: coming down on its own paint breaks no streak', () {
    for (final (power, kept) in [(BallPower.graffiti, 2), (null, 0)]) {
      final core = roundOf(power);
      final island = jumpToNext(core, roll: false);
      expect(island.paint, power == null ? isNull : isNotNull);
      core.scoring.perfectStreak = 2;
      fling(core, const Vec2(0, -1.2));
      settle(core);
      expect(core.standing, island);
      expect(core.misses, 1);
      expect(core.scoring.perfectStreak, kept);
    }
  });

  test('galaxy: three light throws, then plain ones while it recharges', () {
    final core = roundOf(BallPower.galaxy);
    final home = GameConfig.gravity;
    final weights = <double>[];
    for (var i = 0; i < 5; i++) {
      jumpToNext(core, roll: false);
      weights.add(core.gravity / home);
    }
    expect(weights, [0.4, 0.4, 0.4, 1, 1]);
    run(core, BallPower.galaxy.cooldown);
    core.beginAim(const Vec2.zero());
    expect(core.gravity / home, 0.4);
  });

  test('lava: it bounces up, and burns if it comes back too soon', () {
    final core = roundOf(BallPower.lava, world: WorldId.fire);
    jumpToNext(core, roll: false);
    void sink() {
      core.beginAim(const Vec2.zero());
      core.releaseAim(const Vec2(0, -1));
      core.ball
        ..position = Vec2(core.ball.position.x + 40, core.lavaTop! + 0.1)
        ..velocity = const Vec2(0, -4);
      core.update(GameConfig.fixedDt);
    }

    sink();
    expect(core.state, GameState.flying);
    expect(core.ball.velocity.y, greaterThan(0));
    expect(core.airThrows, 1);
    expect(core.powerReady, isFalse);
    core.ball
      ..position = Vec2(core.ball.position.x, core.lavaTop!)
      ..velocity = const Vec2(0, -4);
    core.update(GameConfig.fixedDt);
    expect(core.state, GameState.gameOver);
  });

  test('ice: never freezes, and cracked islands hold twice as long', () {
    final core = roundOf(BallPower.ice, world: WorldId.ice);
    final other = roundOf(null, world: WorldId.ice);
    for (final round in [core, other]) {
      jumpToNext(round, roll: false);
      run(round, 30);
    }
    if (core.state == GameState.idle) expect(core.frost, 0);

    double hold(BallPower? power) {
      for (var seed = 1; seed < 60; seed++) {
        final core = roundOf(power, seed: seed);
        for (var i = 0; i < 12; i++) {
          if (core.standing?.end ?? false) break;
          if (jumpToNext(core, roll: false).cracked) {
            return core.standing!.crumbleTime;
          }
        }
      }
      fail('no cracked island');
    }

    expect(hold(BallPower.ice), 2 * hold(null));
  });

  test('chrome: the wind hardly moves it', () {
    final core = roundOf(BallPower.chrome, world: WorldId.asgard)
      ..reset(world: WorldId.asgard, realm: Realm.asgard);
    run(core, 1);
    final heavy = core.wind;
    core.power = null;
    expect(core.wind, isNot(0));
    expect(heavy, closeTo(core.wind * BallPower.chromeWind, 1e-9));
  });

  test('snake: stays on the edge an ordinary ball rolls off', () {
    for (final (power, stays) in [(BallPower.snake, true), (null, false)]) {
      final core = roundOf(power, world: WorldId.ice);
      final island = core.nextIsland!;
      // Land at the edge with the ice sliding it on.
      core
        ..beginAim(const Vec2.zero())
        ..releaseAim(const Vec2(0, -3));
      core.ball
        ..position = Vec2(island.right - 0.1, island.top + core.ballRadius + .1)
        ..velocity = const Vec2(6, -2);
      run(core, 1);
      expect(core.standing == island, stays, reason: '$power');
    }
  });

  test('airless: a throw right after a landing is stronger', () {
    final core = roundOf(BallPower.airless);
    jumpToNext(core, roll: false);
    core.beginAim(const Vec2.zero());
    final sprung = core.launchSpeed;
    // As long as the aim is held, the throw stays what the dots show.
    run(core, 3);
    expect(core.launchSpeed, sprung);
    core.cancelAim();
    core.beginAim(const Vec2.zero());
    expect(sprung / core.launchSpeed, closeTo(BallPower.springThrow, 1e-9));
  });

  test('retro: a fall is wound back, a second one too soon is not', () {
    final core = roundOf(BallPower.retro);
    final island = jumpToNext(core, roll: false);
    final at = core.ball.position;
    final score = core.score;
    fall(core);
    expect(core.state, GameState.idle);
    expect(core.standing, island);
    expect(core.ball.position.x, closeTo(at.x, 0.2));
    expect(core.score, score);
    fall(core);
    expect(core.state, GameState.gameOver);

    final later = roundOf(BallPower.retro);
    jumpToNext(later, roll: false);
    fall(later);
    run(later, BallPower.retro.cooldown);
    if (later.state == GameState.idle) {
      fall(later);
      expect(later.state, GameState.idle);
    }
  });

  test('retro: an island that has crumbled is there again', () {
    for (var seed = 1; seed < 60; seed++) {
      final core = roundOf(BallPower.retro, seed: seed);
      for (var i = 0; i < 12; i++) {
        if (core.standing?.end ?? false) break;
        final island = jumpToNext(core, roll: false);
        if (!island.cracked) continue;
        fling(core, const Vec2(0, -3));
        // It hangs in the air until the island is gone.
        final above = core.ball.position + const Vec2(0, 1);
        for (var t = 0; t < 400; t++) {
          core.ball
            ..position = above
            ..velocity = const Vec2.zero();
          core.update(GameConfig.fixedDt);
        }
        expect(core.islands, isNot(contains(island)));
        core.ball
          ..position = Vec2(above.x, core.cameraBottom - 3)
          ..velocity = const Vec2(0, -5);
        core.update(GameConfig.fixedDt);
        expect(core.state, GameState.idle);
        expect(core.standing, island);
        expect(core.islands, contains(island));
        expect(island.crumbleStart, isNull);
        return;
      }
    }
    fail('no cracked island');
  });

  test('winged: one more throw in the air, then the wings rest', () {
    final core = roundOf(BallPower.golden);
    jumpToNext(core, roll: false);
    fling(core, const Vec2(0, -3));
    run(core, 0.3);
    expect(core.airThrows, 1);
    expect(core.beginAim(const Vec2.zero()), isTrue);
    expect(core.releaseAim(const Vec2(0, -3)), isTrue);
    expect(core.airThrows, 0);
    expect(core.powerCharge, lessThan(0.05));
    expect(core.beginAim(const Vec2.zero()), isFalse);
  });

  test('a saved round keeps the charge and the paint', () {
    final core = roundOf(BallPower.graffiti);
    final island = jumpToNext(core, roll: false);
    final copy = GameSession(seed: 1)
      ..power = BallPower.graffiti
      ..resize(20);
    expect(copy.restore(core.snapshot()!), isTrue);
    expect(copy.standing!.paint!.x, closeTo(island.paint!.x, 1e-9));

    final retro = roundOf(BallPower.retro);
    jumpToNext(retro, roll: false);
    fall(retro);
    run(retro, 12);
    final again = GameSession(seed: 1)
      ..power = BallPower.retro
      ..resize(20);
    expect(again.restore(retro.snapshot()!), isTrue);
    expect(again.powerCharge, closeTo(retro.powerCharge, 1e-6));
  });

  test('no power counts in the match or gives points of its own', () {
    final arena = GameSession(seed: 1)
      ..mode = GameMode.match
      ..power = BallPower.golden
      ..reset(world: WorldId.stadium);
    expect(arena.powerReady, isFalse);
    for (final power in BallPower.values) {
      final core = roundOf(power);
      final plain = roundOf(null);
      for (var i = 0; i < 3; i++) {
        jumpToNext(core, roll: false);
        jumpToNext(plain, roll: false);
      }
      expect(core.score, lessThanOrEqualTo(plain.score + 9), reason: '$power');
    }
  });
}
