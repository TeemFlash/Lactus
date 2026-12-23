import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'input_widget_test.dart' show bootGame;
import 'island_helpers.dart';

void main() {
  const r = GameConfig.ballRadius;

  GameSession inCave({int seed = 3}) =>
      GameSession(seed: seed, caveStart: true)..resize(20);

  Vec2 dragAt(int degrees, double strength) {
    final a = degrees * math.pi / 180;
    return Vec2(-math.cos(a), -math.sin(a)) * strength;
  }

  /// The gentlest throw that lands on the flat of the low ground.
  Vec2 wayOut(GameSession core) {
    core.beginAim(const Vec2.zero());
    for (var strength = 1.0; strength < 3; strength += 0.05) {
      for (var degrees = 25; degrees < 60; degrees += 3) {
        final drag = dragAt(degrees, strength);
        final landing = core.predictLanding(drag);
        if (landing != null &&
            landing.touch.island == null &&
            landing.touch.x > 7.8 &&
            landing.touch.x < 9.2) {
          core.cancelAim();
          return drag;
        }
      }
    }
    throw StateError('No way out of the cave');
  }

  void leave(GameSession core) {
    final drag = wayOut(core);
    core.beginAim(const Vec2.zero());
    core.releaseAim(drag);
    settle(core);
  }

  test('the round starts on the floor of the cave and holds still', () {
    final core = inCave();
    expect(core.inCave, isTrue);
    expect(core.ball.position.x, GameConfig.caveStartX);
    expect(core.ball.position.y - r, closeTo(2.335, 1e-9));
    expect(core.standingTop, closeTo(2.335, 1e-9));
    core.update(2);
    expect(core.rolling, isFalse);
    expect(core.ball.position.x, GameConfig.caveStartX);
    core.reset();
    expect(core.inCave, isTrue, reason: 'every round at home');
  });

  test('no throw from the cave gets into the rock or loses the ball', () {
    var bumped = 0;
    for (var degrees = 0; degrees <= 180; degrees += 6) {
      for (final strength in [0.8, 1.8, 3.0]) {
        final core = inCave();
        core.beginAim(const Vec2.zero());
        core.releaseAim(dragAt(degrees, strength));
        for (
          var i = 0;
          i < 2400 && (core.state == GameState.flying || core.rolling);
          i++
        ) {
          final before = core.ball.velocity.y;
          core.update(GameConfig.fixedDt);
          final at = core.ball.position;
          if (before > 2 && core.ball.velocity.y < 0 && at.y < 5) bumped++;
          if (at.y < pixelLandsLedge) {
            expect(
              (at - nearestOnLine(pixelLandsRoof, at)).length,
              greaterThan(r - 0.03),
              reason: '$degrees° $strength at ${at.x}, ${at.y}',
            );
            expect(at.y, greaterThan(groundHeight(pixelLandsCave, at.x)));
          }
        }
        expect(core.state, GameState.idle, reason: '$degrees° $strength');
      }
    }
    expect(bumped, greaterThan(5), reason: 'the roof turns the ball back');
  });

  test('two throws take the ball out of the cave and onto an island', () {
    for (var seed = 0; seed < 60; seed++) {
      final core = inCave(seed: seed);
      leave(core);
      expect(core.inCave, isFalse, reason: 'seed $seed');
      expect(core.standing, isNull);
      expect(core.score, 0);
      jumpToNext(core);
      expect(core.score, greaterThan(0), reason: 'seed $seed');
    }
  });

  test('a round saved in the cave goes on there', () {
    final core = inCave();
    final again = GameSession(caveStart: true)..resize(20);
    expect(again.restore(core.snapshot()!), isTrue);
    expect(again.inCave, isTrue);
    expect((again.ball.position - core.ball.position).length, lessThan(1e-9));
  });

  test('in the other worlds the hill is solid', () {
    for (final world in WorldId.values.where((w) => !w.isHome && !w.wide)) {
      final core = inCave()..reset(world: world);
      expect(core.inCave, isFalse);
      expect(core.ball.position.x, GameConfig.startX);
      expect(core.ball.position.y, greaterThan(6));
      // Through a portal from inside the cave, the ball is on top of it.
      final rider = inCave();
      final portal = rider.openPortal(destination: world);
      rider.beginAim(const Vec2.zero());
      rider.releaseAim(const Vec2(0, -1));
      rider.ball.position = Vec2(portal.x, portal.y);
      rider.ball.velocity = const Vec2(0, 1);
      rider.update(GameConfig.warpTime + 0.1);
      expect(rider.world, world);
      expect(rider.launchOrigin.y, greaterThan(5.5));
    }
  });

  test('in the other worlds the hill rolls gently, without a cliff', () {
    for (final world in WorldId.values.where((w) => !w.isHome && !w.wide)) {
      final core = GameSession()..reset(world: world);
      for (var x = 0.0; x < 10; x += 0.1) {
        final step =
            groundHeight(core.ground, x + 0.1) - groundHeight(core.ground, x);
        expect(step.abs(), lessThan(0.05), reason: '$world at $x');
      }
      // The ball lies still where the round starts.
      final start = core.ball.position;
      for (var i = 0; i < 240; i++) {
        core.update(1 / 120);
      }
      expect((core.ball.position - start).length, lessThan(1e-6));
    }
  });

  testWidgets('the app starts in the cave, without a word on the screen', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    game.core.caveStart = true;
    game.restart();
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.core.inCave, isTrue);
    expect(find.textContaining('Потяни'), findsNothing);
    leave(game.core);
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.core.inCave, isFalse);
    expect(tester.takeException(), isNull);
  });
}
