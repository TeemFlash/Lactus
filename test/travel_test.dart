import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'island_helpers.dart';

void main() {
  /// A classic round, climbed to [world] by riding the end portals.
  GameSession roundIn(WorldId world, {int seed = 17, bool chase = true}) {
    final core = GameSession(seed: seed)
      ..resize(20)
      ..portalsEnabled = true
      ..chasesEnabled = chase;
    core.reset();
    while (core.world != world) {
      while (core.nextIsland != null) {
        jumpToNext(core);
        core.update(GameConfig.cameraTime + 0.05);
      }
      final portal = core.portal!;
      core.beginAim(const Vec2.zero());
      core.releaseAim(const Vec2(0, -3));
      core.ball.position = Vec2(portal.x, portal.y - 1);
      core.ball.velocity = const Vec2(0, 8);
      core.update(GameConfig.warpTime + 0.2);
      expect(core.state, GameState.idle);
    }
    return core;
  }

  test('cracked islands come up now and then, never at a road\'s ends', () {
    var cracked = 0;
    var total = 0;
    for (var seed = 1; seed <= 20; seed++) {
      final core = GameSession(seed: seed)
        ..resize(40)
        ..portalsEnabled = true;
      core.reset();
      for (final island in core.islands) {
        total++;
        if (island.cracked) cracked++;
        if (island.end || island.road <= 2) {
          expect(island.cracked, isFalse);
        }
      }
    }
    expect(cracked / total, inInclusiveRange(0.05, 0.3));
  });

  test('a cracked island crumbles under a ball that stays, and it falls', () {
    final core = GameSession(seed: 4)..resize(20);
    final island = Island(
      id: 99,
      x: 5,
      top: 9,
      halfWidth: 1.2,
      seed: 3,
      cracked: true,
    );
    core.islands
      ..clear()
      ..add(island);
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -1));
    core.ball.position = const Vec2(5, 9.6);
    core.ball.velocity = const Vec2(0, -1);
    settle(core);
    expect(core.standing, same(island));
    expect(island.crumbleStart, isNotNull);
    core.update(GameConfig.crumbleTime - 0.1);
    expect(core.islands, contains(island), reason: 'it holds a while');
    expect(island.crumbleProgress(core.simulationTime), greaterThan(0.9));
    core.update(0.2);
    expect(core.islands, isNot(contains(island)));
    expect(core.debris.single.island, same(island));
    expect(core.state, GameState.flying, reason: 'the ball drops');
    expect(core.standing, isNull);
    core.update(GameConfig.debrisTime + 0.1);
    expect(core.debris, isEmpty);
  });

  test('on Ice Peak a ball that stands still freezes and jumps weakly', () {
    final core = roundIn(WorldId.ice);
    jumpToNext(core);
    expect(core.frost, 0);
    final full = core.launchSpeed;
    core.update(GameConfig.frostDelay - 0.1);
    expect(core.frost, 0, reason: 'a short wait is fine');
    core.update(GameConfig.frostTime / 2 + 0.1);
    expect(core.frost, closeTo(0.5, 0.05));
    core.update(GameConfig.frostTime);
    expect(core.frost, 1);
    expect(core.launchSpeed, closeTo(full * GameConfig.frostWeakest, 1e-9));
    // A little hop, and it thaws.
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -1.5));
    while (core.state == GameState.flying) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.frost, 0);
    for (var i = 0; i < 600 && core.rolling; i++) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.launchSpeed, full);
  });

  test('frost is only on Ice Peak', () {
    final core = GameSession(seed: 5)..resize(20);
    jumpToNext(core);
    core.update(10);
    expect(core.frost, 0);
  });

  test('on the Moon the meteorites float and carry the ball along', () {
    final core = roundIn(WorldId.moon);
    jumpToNext(core);
    final island = core.standing!;
    final offset = core.ball.position - Vec2(island.x, island.top);
    final start = (island.x, island.top);
    var moved = 0.0;
    for (var i = 0; i < 240; i++) {
      core.update(GameConfig.fixedDt);
      moved = [
        moved,
        (island.x - start.$1).abs(),
        (island.top - start.$2).abs(),
      ].reduce((a, b) => a > b ? a : b);
      expect(
        (core.ball.position - Vec2(island.x, island.top) - offset).length,
        lessThan(1e-6),
      );
      expect((island.x - island.baseX).abs(), lessThanOrEqualTo(0.351));
      expect((island.top - island.baseTop).abs(), lessThanOrEqualTo(0.221));
    }
    expect(moved, greaterThan(0.1));
    // The planned throw meets the meteorite where it will be.
    for (var hop = 0; hop < 8; hop++) {
      final target = core.nextIsland!;
      jumpToNext(core);
      expect(core.standing, same(target), reason: 'hop $hop');
    }
  });

  test('in the Ember Lands islands near the lava crumble into it', () {
    final core = roundIn(WorldId.fire);
    final standing = core.standing!;
    core.beginAim(const Vec2.zero());
    var waited = 0.0;
    while (standing.crumbleStart == null) {
      core.update(0.05);
      waited += 0.05;
      expect(waited, lessThan(20));
    }
    expect(
      standing.top - core.lavaTop!,
      lessThan(GameConfig.lavaCrumbleReach + 0.1),
    );
    expect(standing.crumbleTime, GameConfig.lavaCrumbleTime);
  });

  test('in the stadium the brooms hover, fly across and carry the ball', () {
    // The wizards are left out: the ball waits on its broom a long while.
    final core = roundIn(WorldId.stadium, chase: false);
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -2.6));
    while (core.state == GameState.flying) {
      core.update(GameConfig.fixedDt);
    }
    final island = core.standing!;
    expect(island.end, isFalse);
    final offset = core.ball.position - Vec2(island.x, island.top);
    final seen = <double>{};
    var still = 0;
    var last = island.x;
    var bobbed = 0.0;
    for (var i = 0; i < 120 * 7; i++) {
      core.update(GameConfig.fixedDt);
      expect(
        (core.ball.position - Vec2(island.x, island.top) - offset).length,
        lessThan(1e-6),
      );
      expect(
        (island.x - island.baseX).abs(),
        lessThanOrEqualTo(GameConfig.flyX + 1e-9),
      );
      final bob = (island.top - island.baseTop).abs();
      expect(bob, lessThanOrEqualTo(GameConfig.flyBob + 1e-9));
      bobbed = bob > bobbed ? bob : bobbed;
      if (island.x == last) still++;
      last = island.x;
      seen.add((island.x - island.baseX).roundToDouble());
    }
    // It reaches both ends and hovers at them, bobbing.
    expect(seen.length, greaterThan(1));
    expect(still, greaterThan(120 * 2));
    expect(bobbed, greaterThan(GameConfig.flyBob * 0.8));
    // A planned throw meets each broom where it will be.
    for (var hop = 0; hop < 6; hop++) {
      Vec2? throwTo;
      Island? target;
      for (var x = -2.8; x <= 2.8 && target == null; x += 0.2) {
        for (var y = -2.8; y <= -1.2 && target == null; y += 0.2) {
          if (Vec2(x, y).length > GameConfig.maxDrag) continue;
          final touch = core.predictLanding(Vec2(x, y))?.touch;
          if (touch?.island == null || touch!.island == core.standing) continue;
          if ((touch.x - touch.island!.x).abs() > 0.6) continue;
          throwTo = Vec2(x, y);
          target = touch.island;
        }
      }
      expect(target, isNotNull, reason: 'another broom is in reach');
      core.beginAim(const Vec2.zero());
      core.releaseAim(throwTo!);
      while (core.state == GameState.flying) {
        core.update(GameConfig.fixedDt);
      }
      expect(core.standing, same(target), reason: 'hop $hop');
    }
  });

  test('a broom hovers at each end and flies between', () {
    const hold = GameConfig.flyHold;
    const move = GameConfig.flyMove;
    // h = 0 starts at the very beginning of a hover.
    expect(GameSession.flyAt(0, 0), -1);
    expect(GameSession.flyAt(hold * 0.9, 0), -1);
    expect(GameSession.flyAt(hold + move / 2, 0), closeTo(0, 1e-9));
    expect(GameSession.flyAt(hold + move + 0.1, 0), 1);
    expect(GameSession.flyAt(2 * hold + move + move / 2, 0), closeTo(0, 1e-9));
    expect(GameSession.flyAt(2 * (hold + move) + 0.1, 0), -1);
    for (var t = 0.0; t < 5; t += 0.1) {
      expect(
        GameSession.bobAt(t, 1234).abs(),
        lessThanOrEqualTo(GameConfig.flyBob),
      );
    }
  });

  test('the volcano erupts now and then, and the lava rises faster', () {
    final core = roundIn(WorldId.fire);
    expect(core.eruption, isNull, reason: 'it waits a while first');
    final seen = <double>[];
    double? before;
    double? during;
    var waited = 0.0;
    while (waited < GameConfig.eruptionEvery * 2 + 1) {
      final speed = core.lavaSpeed;
      core.update(0.05);
      waited += 0.05;
      final eruption = core.eruption;
      if (eruption != null) {
        seen.add(waited);
        expect(eruption, inInclusiveRange(0, 1));
        if (during == null) {
          before = speed;
          during = core.lavaSpeed;
        }
      }
    }
    expect(seen, isNotEmpty);
    // The first comes a while after arriving, not at once.
    final start = seen.first;
    expect(start, greaterThan(GameConfig.eruptionEvery / 2));
    // It stops between eruptions and comes back a cycle later.
    const every = GameConfig.eruptionEvery;
    const lasts = GameConfig.eruptionTime;
    expect(
      seen.where((t) => t > start + lasts + 0.1 && t < start + every - 0.1),
      isEmpty,
    );
    expect(seen.any((t) => t >= start + every), isTrue);
    expect(during! / before!, closeTo(GameConfig.eruptionBoost, 0.05));
  });

  test('only the Ember Lands erupt', () {
    final core = roundIn(WorldId.ice);
    core.update(GameConfig.eruptionEvery);
    expect(core.eruption, isNull);
  });

  test('a saved round carries on where it was left', () {
    final core = roundIn(WorldId.moon, seed: 23);
    jumpToNext(core);
    jumpToNext(core);
    core.update(0.5);
    final save = core.snapshot()!;
    final copy = GameSession()..resize(20);
    copy.portalsEnabled = true;
    expect(copy.restore(save), isTrue);
    expect(copy.world, WorldId.moon);
    expect(copy.score, core.score);
    expect(copy.scoring.perfectStreak, core.scoring.perfectStreak);
    expect(copy.worldVisits, core.worldVisits);
    expect(copy.standing!.id, core.standing!.id);
    expect(copy.islandsLeft, core.islandsLeft);
    expect(copy.ball.position.x, closeTo(core.launchOrigin.x, 1e-9));
    expect(copy.cameraBottom, closeTo(core.cameraBottom, 0.5));
    expect(
      copy.islands.map((island) => island.id),
      containsAll(core.islands.map((island) => island.id)),
    );
    // It plays on: the next island is in reach and the road still ends at
    // a portal.
    final target = copy.nextIsland!;
    jumpToNext(copy);
    expect(copy.standing, same(target));
    expect(copy.score, greaterThan(core.score));
  });

  test('a round that is over has nothing to save; a bad save is refused', () {
    final core = GameSession(seed: 3)..resize(20);
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -3));
    core.ball.position = const Vec2(5, -20);
    core.ball.velocity = const Vec2(0, -5);
    core.update(GameConfig.fixedDt);
    expect(core.state, GameState.gameOver);
    expect(core.snapshot(), isNull);
    final fresh = GameSession(seed: 3)..resize(20);
    expect(fresh.restore({'v': 1, 'seed': 'nope'}), isFalse);
    expect(fresh.state, GameState.idle);
    expect(fresh.score, 0);
  });
}
