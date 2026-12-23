import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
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

  test('the round starts with the ball on the grass of the hill', () {
    // The traced line is the top edge of the grass at the start: the flat
    // between the mound and the slope.
    expect(groundHeight(pixelLandsGround, GameConfig.startX), 6.05);
    expect(
      core.ball.position.y - GameConfig.ballRadius,
      closeTo(6.05, 1e-9),
      reason: 'no gap under the ball',
    );
    for (var i = 0; i < 240; i++) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.rolling, isFalse, reason: 'it holds still on the flat');
    expect(core.ball.position.x, GameConfig.startX);
  });

  test('a ball rests on the highest point under it, round any corner', () {
    const r = GameConfig.ballRadius;
    const step = [Vec2(0, 1), Vec2(5, 1), Vec2(5.01, 0), Vec2(10, 0)];
    expect(groundRest(step, 2, r), closeTo(1 + r, 1e-9));
    expect(groundRest(step, 8, r), closeTo(r, 1e-9));
    // Hanging over the corner it sits lower, but never in the step.
    final over = groundRest(step, 5.2, r);
    expect(over, lessThan(1 + r));
    expect(over, greaterThan(1));
  });

  test('on a slope the ball rolls down, and off the cliff', () {
    // The solid hill, as in the other worlds.
    core.ground = [...pixelLandsGround];
    // Down on the slope above the cave, at rest.
    fling(const Vec2(5.4, 7.5), const Vec2(0, -0.5));
    while (core.state == GameState.flying) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.standing, isNull);
    expect(core.rolling, isTrue, reason: 'the slope is too steep to hold');
    var ticks = 0;
    var flew = false;
    while ((core.rolling || core.state == GameState.flying) && ticks < 2400) {
      if (core.state == GameState.flying) flew = true;
      core.update(GameConfig.fixedDt);
      ticks++;
    }
    expect(flew, isTrue, reason: 'it drops over the cliff');
    expect(core.state, GameState.idle);
    expect(core.ball.position.x, greaterThan(6.6));
    expect(core.ball.position.y, lessThan(4), reason: 'on the low ground');
  });

  test('rolling into the foot of the cliff, the ball turns back', () {
    // The solid hill, as in the other worlds.
    core.ground = [...pixelLandsGround];
    fling(const Vec2(7.9, 4.2), const Vec2(-8, -8));
    while (core.state == GameState.flying) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.rolling, isTrue);
    var lowest = core.ball.position.x;
    var turned = false;
    var ticks = 0;
    while ((core.rolling || core.state == GameState.flying) && ticks < 2400) {
      core.update(GameConfig.fixedDt);
      lowest = math.min(lowest, core.ball.position.x);
      if (core.rollSpeed > 0.1) turned = true;
      ticks++;
    }
    expect(turned, isTrue, reason: 'it bounced off the cliff');
    expect(core.rolling, isFalse, reason: 'it comes to rest');
    expect(lowest, greaterThan(6.7), reason: 'never inside the cliff');
    expect(core.ball.position.y, lessThan(4));
  });

  test('a rolling ball can be thrown at once, but only weakly', () {
    final island = Island(id: 99, x: 5, top: 9, halfWidth: 1.4, seed: 1);
    core.islands
      ..clear()
      ..add(island);
    fling(const Vec2(4.2, 9.6), const Vec2(5, -2));
    while (core.state == GameState.flying) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.rolling, isTrue);
    expect(
      core.launchSpeed,
      closeTo(core.maxLaunchSpeed * GameConfig.rollJumpScale, 1e-9),
    );
    expect(core.beginAim(const Vec2.zero()), isTrue);
    core.moveAim(const Vec2(0, -GameConfig.maxDrag));
    final weak = core.previewTrajectory();
    // Wait for it to stop while still aiming: the throw grows to full.
    while (core.rolling) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.launchSpeed, core.maxLaunchSpeed);
    final full = core.previewTrajectory();
    expect(full.last.y - full.first.y, greaterThan(weak.last.y - weak.first.y));
    core.cancelAim();

    // Thrown while rolling, it leaves at the weaker speed.
    core.reset();
    core.islands
      ..clear()
      ..add(island);
    fling(const Vec2(4.2, 9.6), const Vec2(5, -2));
    while (core.state == GameState.flying) {
      core.update(GameConfig.fixedDt);
    }
    core.beginAim(const Vec2.zero());
    expect(core.releaseAim(const Vec2(0, -GameConfig.maxDrag)), isTrue);
    expect(
      core.ball.velocity.length,
      closeTo(core.maxLaunchSpeed * GameConfig.rollJumpScale, 1e-9),
    );
    expect(core.rolling, isFalse);
  });

  test('the Moon lets a ball roll further for the same speed', () {
    final home = GameSession(seed: 11)..resize(20);
    expect(home.rollFriction, GameConfig.rollFriction);
    expect(home.rollKeep, GameConfig.rollKeep);
    expect(
      WorldId.moon.gravityScale * GameConfig.rollFriction,
      lessThan(GameConfig.rollFriction),
    );
    expect(GameConfig.iceFriction, lessThan(GameConfig.rollFriction));
    expect(GameConfig.iceKeep, greaterThan(GameConfig.rollKeep));
    // Stopping distance on the flat: v² / 2a.
    final speed = 3 * GameConfig.rollKeep;
    final distance = math.pow(speed, 2) / (2 * home.rollFriction);
    expect(distance, lessThan(0.4));
  });

  test('a long sideways hop aimed at the middle can roll off the far side', () {
    final island = Island(id: 99, x: 5, top: 9, halfWidth: 0.9, seed: 1);
    core.islands
      ..clear()
      ..add(island);
    fling(const Vec2(5, 9.6), const Vec2(10, -2));
    while (core.state == GameState.flying) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.standing, same(island));
    settle(core);
    expect(core.ball.position.x, greaterThan(island.right));
  });
}
