import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'island_helpers.dart';

GameSession roundOf(GameMode mode, {int seed = 4, WorldId? single}) {
  final core = GameSession(seed: seed)
    ..portalsEnabled = true
    ..strayPortalChance = 0
    ..mode = mode
    ..singleWorld = single ?? WorldId.home
    ..resize(20);
  return core..reset(world: core.retryWorld);
}

/// Rides a portal to wherever the mode leads.
void ride(GameSession core) {
  final portal = core.openPortal();
  // Straight in, from right under it.
  core.beginAim(const Vec2.zero());
  core.releaseAim(const Vec2(0, -1));
  core.ball
    ..position = Vec2(portal.x, portal.y - 0.5)
    ..velocity = const Vec2(0, 5);
  core.update(GameConfig.fixedDt * 2);
  expect(core.state, GameState.warping);
  core.update(GameConfig.warpTime + 0.1);
}

void main() {
  test('a sprint waits for the first throw, then runs out', () {
    final core = roundOf(GameMode.sprint);
    core.update(3);
    expect(core.timeLeft, GameConfig.sprintTime);
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -1));
    settle(core);
    core.update(10);
    final left = core.timeLeft!;
    expect(left, lessThan(GameConfig.sprintTime - 10));
    jumpToNext(core);
    expect(core.timeLeft, greaterThan(left - 2.5), reason: 'time back');
    core.update(GameConfig.sprintTime);
    expect(core.state, GameState.gameOver);
    expect(core.timeLeft, 0);
    core.reset();
    expect(core.timeLeft, GameConfig.sprintTime);
  });

  test('a flood brings lava to every dimension', () {
    final core = roundOf(GameMode.flood);
    expect(core.lavaTop, isNotNull);
    for (var i = 0; i < 6; i++) {
      ride(core);
      expect(core.lavaTop, isNotNull, reason: core.world.name);
    }
  });

  test('chaos deals the rules of another dimension at each portal', () {
    final mixes = <(WorldId, WorldId)>{};
    for (var seed = 0; seed < 12; seed++) {
      final core = roundOf(GameMode.chaos, seed: seed);
      expect(core.rulesOf, WorldId.home);
      WorldId? last;
      for (var i = 0; i < 5; i++) {
        ride(core);
        expect(core.rulesOf, isNot(core.world));
        expect(core.rulesOf, isNot(last));
        expect(core.rulesOf.isHome, isFalse);
        expect(core.rules.gravityScale, core.rulesOf.gravityScale);
        last = core.rulesOf;
        mixes.add((core.world, core.rulesOf));
      }
    }
    expect(mixes.length, greaterThan(35));
  });

  test('chaos can be climbed whatever it deals', () {
    for (var seed = 0; seed < 14; seed++) {
      final core = roundOf(GameMode.chaos, seed: seed);
      ride(core);
      for (var hop = 0; hop < 3; hop++) {
        jumpToNext(core);
        expect(
          core.state,
          GameState.idle,
          reason: '${core.world} with ${core.rulesOf}, seed $seed',
        );
      }
    }
  });

  test('a tour goes through every dimension once and ends at home', () {
    for (var seed = 0; seed < 4; seed++) {
      final core = roundOf(GameMode.tour, seed: seed);
      final seen = {WorldId.home};
      for (var i = 1; i < core.mode.worlds.length; i++) {
        ride(core);
        expect(seen.add(core.world), isTrue, reason: 'new each time');
        expect(core.finished, isFalse);
        expect(core.islandsLeft, core.roadLength);
      }
      expect(seen, core.mode.worlds.toSet());
      ride(core);
      expect(core.world, WorldId.home);
      expect(core.finished, isTrue);
      expect(core.state, GameState.gameOver);
      core.reset(world: core.retryWorld);
      expect(core.finished, isFalse);
      expect(core.toured, [WorldId.home]);
    }
  });

  test('a single dimension has no portals and starts again there', () {
    final core = roundOf(GameMode.single, single: WorldId.asgard);
    expect(core.world, WorldId.asgard);
    expect(core.islandsLeft, isNull);
    for (var hop = 0; hop < 14; hop++) {
      jumpToNext(core);
    }
    expect(core.portal, isNull);
    expect(core.world, WorldId.asgard);
    expect(core.retryWorld, WorldId.asgard);
  });

  test('a round of any mode carries on after the app is closed', () {
    for (final mode in GameMode.values) {
      if (mode == GameMode.match) continue; // see match_test.dart
      final core = roundOf(mode, single: WorldId.sands);
      jumpToNext(core);
      if (mode.portals) ride(core);
      core.update(0.5);
      final save =
          jsonDecode(jsonEncode(core.snapshot())) as Map<String, Object?>;
      final copy = GameSession()
        ..portalsEnabled = true
        ..resize(20);
      expect(copy.restore(save), isTrue, reason: mode.name);
      expect(copy.mode, mode);
      expect(copy.world, core.world);
      expect(copy.rulesOf, core.rulesOf);
      expect(copy.toured, core.toured);
      expect(copy.retryWorld, core.retryWorld);
      expect(copy.lavaTop == null, core.lavaTop == null);
      if (core.timeLeft case final left?) {
        expect(copy.timeLeft, closeTo(left, 1e-9));
      }
    }
  });

  test('a round saved before there were modes is a journey', () {
    final save = roundOf(GameMode.journey).snapshot()!
      ..remove('mode')
      ..remove('rules')
      ..remove('single')
      ..remove('toured')
      ..remove('timeLeft');
    final core = GameSession()
      ..portalsEnabled = true
      ..resize(20);
    expect(core.restore(save), isTrue);
    expect(core.mode, GameMode.journey);
  });
}
