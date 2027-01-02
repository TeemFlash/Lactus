import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game/art/moon_objects.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'island_helpers.dart';

/// Drops the ball over [object], [share] of its half width from its middle,
/// at [across] u/s, and lets it settle.
GameSession drop(
  MoonObject object,
  double share, {
  double across = 0,
  double halfWidth = 1.2,
  void Function(GameSession core)? onTick,
}) {
  final core = GameSession(seed: 3)
    ..resize(20)
    ..reset(world: WorldId.moon);
  final island = Island(
    id: 99,
    x: 5,
    top: 9,
    halfWidth: halfWidth,
    seed: object.index,
    end: true,
  );
  core.islands
    ..clear()
    ..add(island);
  core.beginAim(const Vec2.zero());
  core.releaseAim(const Vec2(0, -2));
  core.ball
    ..position = Vec2(5 + share * halfWidth, 10.6)
    ..velocity = Vec2(across, -6);
  var ticks = 0;
  while ((core.state == GameState.flying || core.rolling) &&
      core.ball.position.y > 6) {
    core.update(GameConfig.fixedDt);
    onTick?.call(core);
    expect(++ticks, lessThan(1200), reason: '${object.name} never settles');
  }
  return core;
}

void main() {
  test('a ball can hold on to any of them, and can fall off', () {
    for (final object in MoonObject.values) {
      var held = 0;
      var tries = 0;
      for (var share = -0.9; share <= 0.91; share += 0.1) {
        for (final across in [0.0, 2.5, -2.5]) {
          final core = drop(object, share, across: across);
          tries++;
          if (core.standing != null) held++;
        }
      }
      expect(held / tries, inInclusiveRange(0.3, 0.9), reason: object.name);
    }
  });

  test('it hops before it settles, and never sinks into them', () {
    for (final object in MoonObject.values) {
      var hops = 0;
      var before = -6.0;
      final core = drop(
        object,
        0,
        onTick: (core) {
          final now = core.ball.velocity.y;
          if (before < -1 && now > 0.3) hops++;
          before = now;
        },
      );
      expect(hops, greaterThan(0), reason: object.name);
      expect(core.standing, isNotNull, reason: object.name);
      // It rests on the outline: never above the highest point by more than
      // its radius, and clear of every solid column.
      final island = core.standing!;
      final body = core.bodyOf(island, WorldId.moon);
      expect(body.uneven, isTrue);
      final at = core.ball.position - Vec2(island.x, island.top);
      expect(at.y, lessThanOrEqualTo(core.ballRadius + 1e-9));
      expect(at.y, closeTo(body.rest(at.x, core.ballRadius), 1e-9));
    }
  });

  test('a ball rolls down into the hollow of a sofa', () {
    final core = drop(MoonObject.sofa, 0.75, halfWidth: 1.4);
    final island = core.standing!;
    final at = core.ball.position - Vec2(island.x, island.top);
    expect(at.y, lessThan(core.ballRadius - 0.2));
  });

  test('a ball that comes down on the side of a dome slides off it', () {
    expect(drop(MoonObject.watch, 0.95, across: 2).standing, isNull);
    expect(drop(MoonObject.town, -0.95, across: -2).standing, isNull);
  });

  test('a planned throw rests where it was planned to', () {
    final core = GameSession(seed: 8)
      ..resize(20)
      ..reset(world: WorldId.moon);
    for (var hop = 0; hop < 6; hop++) {
      final drag = dragOnto(core, core.nextIsland!);
      final before = (core.ball.position, core.state, core.standing);
      final plan = core.predictRest(drag)!;
      expect((core.ball.position, core.state, core.standing), before);
      core.beginAim(const Vec2.zero());
      core.releaseAim(drag);
      settle(core);
      expect(core.standing, same(plan.island));
      expect((core.ball.position - plan.at).length, lessThan(0.05));
    }
  });

  test('a ride to and from the Moon leaves the ball on firm ground', () {
    for (var seed = 1; seed <= 20; seed++) {
      final core = GameSession(seed: seed)
        ..resize(20)
        ..strayPortalChance = 0;
      jumpToNext(core);
      final island = core.standing!;
      for (final world in [WorldId.moon, WorldId.ice]) {
        final portal = core.openPortal(destination: world);
        core.beginAim(const Vec2.zero());
        core.releaseAim(const Vec2(0, -2));
        core.ball
          ..position = Vec2(portal.x, portal.y)
          ..velocity = const Vec2(0, 0.1);
        core.update(GameConfig.fixedDt * 2);
        expect(core.state, GameState.warping);
        core.update(GameConfig.warpTime + 0.1);
        expect(core.world, world);
        expect(core.standing, same(island), reason: 'seed $seed $world');
        core.update(1);
        expect(core.standing, same(island), reason: 'seed $seed $world');
        expect(core.rolling, isFalse, reason: 'seed $seed $world');
      }
    }
  });
}
