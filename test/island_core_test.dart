import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game/art/moon_objects.dart' show moonObjectOf;
import 'package:hoop_flick/game_core/game_session.dart';

import 'island_helpers.dart';

void main() {
  late GameSession core;

  setUp(() {
    core = GameSession(seed: 11)..resize(20);
  });

  /// Puts the ball in flight at [position] with [velocity].
  void fling(Vec2 position, Vec2 velocity) {
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -1));
    core.ball.position = position;
    core.ball.velocity = velocity;
  }

  test('a round starts on the hill with a ring of islands above it', () {
    final hill = groundHeight(pixelLandsGround, GameConfig.startX);
    expect(core.state, GameState.idle);
    expect(core.standing, isNull);
    expect(core.ball.position.x, GameConfig.startX);
    expect(core.ball.position.y, closeTo(hill + GameConfig.ballRadius, 1e-12));
    expect(core.islands, isNotEmpty);
    expect(core.islands.first.top, greaterThan(hill));
    // Every row has one on each side of the ring, a quarter turn apart.
    final rows = <int, List<Island>>{};
    for (final island in core.islands) {
      rows.putIfAbsent(island.road, () => []).add(island);
    }
    for (final row in rows.values) {
      expect(row, hasLength(GameConfig.ringSides));
      final spots = [for (final island in row) island.x % GameConfig.ringWidth]
        ..sort();
      for (var i = 0; i < spots.length; i++) {
        final next = i + 1 < spots.length
            ? spots[i + 1]
            : spots.first + GameConfig.ringWidth;
        expect(next - spots[i], inInclusiveRange(8.5, 11.5));
      }
    }
    // Two screens of islands wait above the camera.
    expect(core.islands.last.top, greaterThan(core.cameraBottom + 40));
  });

  test('landing on the next island scores and lifts the camera to it', () {
    final target = jumpToNext(core);
    expect(core.state, GameState.idle);
    expect(core.standing, same(target));
    expect(core.landings, 1);
    expect(core.touchdowns, 1);
    expect(core.score, greaterThan(0));
    expect(core.ball.position.y, target.top + GameConfig.ballRadius);
    expect(core.ball.velocity.length, 0);
    expect(core.launchOrigin, same(core.ball.position));
    core.update(GameConfig.cameraTime + GameConfig.fixedDt);
    expect(
      core.cameraBottom,
      closeTo(target.top - 20 * GameConfig.cameraAnchor, 1e-9),
    );
  });

  test('perfect landings build a streak whose bonus is capped', () {
    final points = <int>[];
    for (var i = 0; i < 6; i++) {
      jumpToNext(core, roll: false);
      expect(core.lastAward!.perfect, isTrue);
      points.add(core.lastAward!.points);
    }
    expect(points, [2, 3, 4, 5, 5, 5]);
    expect(core.lastAward!.streak, 6);
    expect(core.score, 24);
  });

  test('an edge landing scores one point and ends the streak', () {
    jumpToNext(core, roll: false);
    expect(core.lastAward!.streak, 1);
    final target = jumpToNext(core, offset: 0.8);
    expect(core.standing, same(target));
    expect(core.lastAward!.perfect, isFalse);
    expect(core.lastAward!.points, 1);
    expect(core.lastAward!.streak, 0);
    expect(core.score, 3);
  });

  test('a bounce off the side of another island earns the BOUNCE bonus', () {
    core.islands
      ..clear()
      ..add(Island(id: 99, x: 8.6, top: 9, halfWidth: 1.2, seed: 1))
      ..add(Island(id: 98, x: 11.3, top: 12.6, halfWidth: 1.2, seed: 1));
    final beside = core.islands.last;
    fling(Vec2(beside.left - 0.6, 12.1), const Vec2(5, 0));
    settle(core);
    expect(core.wallBounces, 1);
    expect(core.standing?.id, 99);
    expect(core.lastAward!.bounce, isTrue);
  });

  test('the ball can go all the way round the world and come back', () {
    core.islands.clear();
    // A row of stepping stones once round, and the first one again.
    for (var i = 0; i < 10; i++) {
      core.islands.add(
        Island(id: 50 + i, x: 4.0 + i * 4, top: 12, halfWidth: 1.4, seed: 1)
          ..road = 1,
      );
    }
    final start = core.islands.first;
    fling(const Vec2(4, 12.8), const Vec2(0, -1));
    settle(core);
    expect(core.standing, same(start));
    final from = core.ball.position.x;
    for (var i = 1; i <= 10; i++) {
      core.update(GameConfig.fixedDt);
      final next = core.islands.firstWhere(
        (island) => island.id == 50 + i % 10,
      );
      expect(next.x - core.ball.position.x, closeTo(4, 1.5));
      final before = core.score;
      core.beginAim(const Vec2.zero());
      core.releaseAim(dragOnto(core, next));
      settle(core);
      expect(core.standing, same(next));
      // Sideways counts too, the first time an island is reached.
      expect(core.score, i < 10 ? greaterThan(before) : before);
    }
    expect(core.standing, same(start));
    expect(
      core.ball.position.x - from,
      closeTo(GameConfig.ringWidth, 2 * start.halfWidth),
    );
  });

  test('a hop back onto the same island scores nothing', () {
    final island = jumpToNext(core);
    final score = core.score;
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -0.6));
    expect(core.state, GameState.flying);
    settle(core);
    expect(core.standing, same(island));
    expect(core.score, score);
    expect(core.misses, 1);
    expect(core.touchdowns, 2);
    expect(core.scoring.perfectStreak, 0);
  });

  test('falling back to the hill breaks the streak without points', () {
    final island = Island(id: 99, x: 2, top: 8, halfWidth: 1, seed: 1);
    core.islands
      ..clear()
      ..add(island);
    fling(const Vec2(2, 9), const Vec2(0, -1));
    settle(core);
    expect(core.standing, same(island));
    expect(core.score, 2);
    fling(const Vec2(3.3, 8.6), const Vec2(1, 1));
    settle(core);
    expect(core.standing, isNull);
    expect(core.score, 2);
    expect(core.misses, 1);
    expect(core.scoring.perfectStreak, 0);
  });

  test('a ball lands on an island from above', () {
    final island = Island(id: 99, x: 5, top: 9, halfWidth: 1.2, seed: 1);
    core.islands
      ..clear()
      ..add(island);
    fling(const Vec2(5, 11), const Vec2(0, 0));
    for (var tick = 0; tick < 240 && core.state == GameState.flying; tick++) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.standing, same(island));
    expect(core.ball.position.y, island.top + GameConfig.ballRadius);
  });

  test('islands are solid: a ball from below bounces off the rock', () {
    final island = Island(id: 99, x: 5, top: 9, halfWidth: 1.2, seed: 1);
    core.islands
      ..clear()
      ..add(island);
    final body = core.bodyOf(island, core.world);
    fling(const Vec2(5, 5), const Vec2(0, 14));
    var highest = double.negativeInfinity;
    var bounced = false;
    for (var tick = 0; tick < 240 && core.state == GameState.flying; tick++) {
      core.update(GameConfig.fixedDt);
      highest = math.max(highest, core.ball.position.y);
      if (core.ball.velocity.y < -1 && highest < island.top) bounced = true;
      if (core.ball.position.y < 0) break;
    }
    expect(bounced, isTrue);
    // It never got into the rock: it stopped below the island's underside
    // under the middle.
    final under = island.top - (body.bottom[body.origin] + 1) * IslandBody.unit;
    expect(highest, lessThanOrEqualTo(under - GameConfig.ballRadius + 1e-6));
    expect(core.standing, isNot(same(island)));
  });

  test('a ball thrown at the side of an island bounces back', () {
    final island = Island(id: 99, x: 5, top: 9, halfWidth: 1.2, seed: 1);
    core.islands
      ..clear()
      ..add(island);
    // Level with the cap, a little below the top.
    fling(const Vec2(1.5, 8.75), const Vec2(12, 3));
    var turned = false;
    for (var tick = 0; tick < 120 && core.state == GameState.flying; tick++) {
      core.update(GameConfig.fixedDt);
      if (core.ball.velocity.x < 0) turned = true;
      expect(core.ball.position.x, lessThan(island.left + 0.05));
      if (turned) break;
    }
    expect(turned, isTrue);
  });

  test('the preview bounces off the rock just like the flight', () {
    final island = Island(id: 99, x: 5.4, top: 12, halfWidth: 1.2, seed: 1);
    core.islands
      ..clear()
      ..add(island);
    fling(const Vec2(5, 8), const Vec2(0, 0));
    settle(core);
    core.islands
      ..clear()
      ..add(island);
    final drag = const Vec2(0.2, -2.6);
    core.beginAim(const Vec2.zero());
    core.moveAim(drag);
    final preview = core.previewTrajectory();
    core.releaseAim(drag);
    for (final point in preview) {
      core.update(GameConfig.previewStep);
      if (core.state != GameState.flying) break;
      expect((core.ball.position - point).length, lessThan(0.05));
    }
  });

  test('the highest top crossed in one tick wins', () {
    final low = Island(id: 1, x: 5, top: 9, halfWidth: 1, seed: 1);
    final high = Island(id: 2, x: 5, top: 9.05, halfWidth: 1, seed: 2);
    core.islands
      ..clear()
      ..addAll([low, high]);
    fling(const Vec2(5, 9.6), const Vec2(0, -30));
    core.update(GameConfig.fixedDt);
    expect(core.standing, same(high));
  });

  test('a ball on the edge stays; one hanging over it rolls off', () {
    final island = Island(id: 99, x: 5, top: 9, halfWidth: 1, seed: 1);
    const reach = GameConfig.ballRadius * GameConfig.landSlack;
    core.islands
      ..clear()
      ..add(island);
    fling(Vec2(island.right - 0.02, 9.5), const Vec2(0, -1));
    settle(core);
    expect(core.state, GameState.idle);
    expect(core.standing, same(island));
    expect(core.ball.position.x, closeTo(island.right - 0.02, 1e-9));

    // Over the edge it touches down on the corner, then tips off it.
    core.reset();
    core.islands
      ..clear()
      ..add(island);
    fling(Vec2(island.right + reach - 0.02, 9.5), const Vec2(0, -1));
    while (core.state == GameState.flying) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.touchdowns, 1);
    expect(core.standing, same(island));
    expect(core.rolling, isTrue);
    while (core.state == GameState.idle) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.state, GameState.flying);
    expect(core.ball.velocity.x, greaterThan(0));
    settle(core);
    expect(core.ball.position.x, greaterThan(island.right));
    expect(core.standing, isNull, reason: 'down on the hill');

    // Further out it misses the island altogether.
    core.reset();
    core.islands
      ..clear()
      ..add(island);
    fling(Vec2(island.right + reach + 0.02, 9.5), const Vec2(0, -1));
    settle(core);
    expect(core.standing, isNull);
  });

  test('dropping off the bottom of the screen ends the round', () {
    for (var i = 0; i < 4; i++) {
      jumpToNext(core);
    }
    core.update(GameConfig.cameraTime);
    final standing = core.standing!;
    expect(core.cameraBottom, greaterThan(standing.top - 20));
    final hill = groundHeight(pixelLandsGround, core.ball.position.x);
    expect(hill, lessThan(core.cameraBottom - GameConfig.deathMargin));
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(-1.5, -0.3));
    // Down past the islands to the side of it.
    core.islands.removeWhere((island) => island != standing);
    settle(core);
    expect(core.state, GameState.gameOver);
    expect(
      core.ball.position.y + GameConfig.ballRadius,
      lessThan(core.cameraBottom - GameConfig.deathMargin),
    );
    expect(core.beginAim(const Vec2.zero()), isFalse);
  });

  test('islands far below are dropped while new ones keep coming', () {
    for (var i = 0; i < 30; i++) {
      jumpToNext(core);
      core.update(GameConfig.cameraTime);
      expect(core.islands.first.top, greaterThan(core.cameraBottom - 7));
      expect(core.islands.last.top, greaterThan(core.cameraBottom + 39));
      expect(core.islands.length, lessThan(30 * GameConfig.ringSides));
    }
    expect(core.landings, 30);
  });

  test('a fixed seed replays its islands; without one rounds differ', () {
    List<int> layout(GameSession session) => [
      for (final island in session.islands) island.seed,
    ];
    final first = layout(core);
    expect(layout(GameSession(seed: 11)..resize(20)), first);
    jumpToNext(core);
    core.reset();
    expect(layout(core), first);

    final free = GameSession()..resize(20);
    final before = layout(free);
    free.reset();
    expect(layout(free), isNot(before));
    expect(layout(GameSession()..resize(20)), isNot(before));
  });

  test('the preview stops where a short hop touches down', () {
    core.beginAim(const Vec2.zero());
    core.moveAim(const Vec2(0.25, -0.4));
    final preview = core.previewTrajectory();
    expect(preview, hasLength(GameConfig.previewDots));
    expect(preview.last, isNot(core.launchOrigin));
    expect(preview[preview.length - 2].x, preview.last.x);
    core.releaseAim(const Vec2(0.25, -0.4));
    while (core.state == GameState.flying) {
      core.update(GameConfig.fixedDt);
    }
    // Where it touches down; it may roll on from there.
    expect(core.state, GameState.idle);
    expect(core.ball.position.x, closeTo(preview.last.x, 1e-9));
    expect(core.ball.position.y, closeTo(preview.last.y, 1e-9));
  });

  test('restart clears the round', () {
    for (var i = 0; i < 3; i++) {
      jumpToNext(core);
    }
    core.reset();
    expect(core.state, GameState.idle);
    expect(core.score, 0);
    expect(core.landings, 0);
    expect(core.touchdowns, 0);
    expect(core.misses, 0);
    expect(core.cameraBottom, 0);
    expect(core.standing, isNull);
    expect(core.lastAward, isNull);
    expect(core.ball.position.x, GameConfig.startX);
    expect(core.islands.every((island) => !island.visited), isTrue);
  });

  test('neighbours over the Moon are never the same thing', () {
    for (var seed = 1; seed <= 20; seed++) {
      final core = GameSession(seed: seed)..reset(world: WorldId.moon);
      final kinds = [for (final i in core.islands) moonObjectOf(i.seed)];
      for (var i = 1; i < kinds.length; i++) {
        expect(kinds[i], isNot(kinds[i - 1]), reason: 'seed $seed');
      }
    }
  });
}
