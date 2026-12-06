import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';

const _worldHeight = 20.0;

Vec2 _scoringDrag() {
  for (var power = 20; power >= 10; power--) {
    for (var degrees = 15; degrees <= 165; degrees++) {
      final angle = degrees * math.pi / 180;
      final drag =
          Vec2(-math.cos(angle), -math.sin(angle)) *
          (GameConfig.maxDrag * power / 20);
      final trial = GameSession()..resize(_worldHeight);
      trial.beginAim(const Vec2.zero());
      trial.releaseAim(drag);
      for (var t = 0; t < 480 && trial.state == GameState.flying; t++) {
        trial.update(GameConfig.fixedDt);
      }
      if (trial.state == GameState.caught && trial.lastAward != null) {
        return drag;
      }
    }
  }
  throw TestFailure('No scoring shot found.');
}

HoopFlickGame _game() {
  final game = HoopFlickGame();
  game.core.resize(_worldHeight);
  return game;
}

void _hardRimHit(HoopFlickGame game) {
  game.core.beginAim(const Vec2.zero());
  game.core.releaseAim(const Vec2(-1, -2));
  final rim =
      game.core.activeHoop.position - const Vec2(GameConfig.hoopOpening / 2, 0);
  game.core.ball.position = rim + const Vec2(0, 0.6);
  game.core.ball.velocity = const Vec2(0, -GameConfig.vMax);
  for (var i = 0; i < 4 && game.core.lastContact == null; i++) {
    game.update(1 / 120);
  }
  expect(game.core.lastContact, isNotNull);
  expect(game.core.lastContact!.speed, greaterThan(6));
}

void main() {
  test('a scored catch freezes the simulation for the hit-stop', () {
    final game = _game();
    game.core.beginAim(const Vec2.zero());
    game.core.releaseAim(_scoringDrag());
    for (var i = 0; i < 600 && game.core.lastAward == null; i++) {
      game.update(1 / 60);
    }
    expect(game.core.lastAward, isNotNull);
    expect(game.hitStopRemaining, GameConfig.hitStopTime);

    final frozen = game.core.simulationTime;
    game.update(0.03);
    expect(game.core.simulationTime, frozen);
    expect(game.hitStopRemaining, greaterThan(0));

    game.update(0.05);
    expect(game.core.simulationTime, greaterThan(frozen));
    expect(game.hitStopRemaining, 0);
  });

  test('calm keeps the hit-stop', () {
    final game = _game()..calmEffects = true;
    game.core.beginAim(const Vec2.zero());
    game.core.releaseAim(_scoringDrag());
    for (var i = 0; i < 600 && game.core.lastAward == null; i++) {
      game.update(1 / 60);
    }
    expect(game.hitStopRemaining, GameConfig.hitStopTime);
  });

  test('a hard rim hit shakes the screen', () {
    final game = _game();
    _hardRimHit(game);
    expect(game.shakeOffset, isNot(Offset.zero));
    expect(
      game.shakeOffset.distance,
      lessThanOrEqualTo(GameConfig.shakeAmplitude * math.sqrt2),
    );
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
    }
    expect(game.shakeOffset, Offset.zero);
  });

  test('calm effects skip the shake after a hard rim hit', () {
    final game = _game()..calmEffects = true;
    _hardRimHit(game);
    expect(game.shakeOffset, Offset.zero);
  });
}
