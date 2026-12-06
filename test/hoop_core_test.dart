import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

void main() {
  late GameSession game;

  setUp(() {
    game = GameSession(seed: 17)..resize(20);
  });

  void launch() {
    game.beginAim(const Vec2.zero());
    game.releaseAim(const Vec2(0, -3));
  }

  void catchActive() {
    launch();
    game.ball.position = game.activeHoop.position + const Vec2(0, 0.1);
    game.ball.velocity = const Vec2(0, -8);
    for (var i = 0; i < 30 && game.state == GameState.flying; i++) {
      game.update(GameConfig.fixedDt);
    }
    expect(game.state, GameState.caught);
  }

  test('a top entry is caught inside the net before reaching its bottom', () {
    catchActive();
    expect(game.baskets, 1);
    expect(game.ball.velocity.length, 0);
    expect(game.score, 2);
    expect(game.lastAward!.perfect, isTrue);
    expect(game.ballHoop, same(game.activeHoop));
    expect(
      game.ball.position.y,
      closeTo(game.activeHoop.position.y - GameConfig.ballSeatDepth, 1e-10),
    );
    expect(game.activeHoop.impactTime, game.simulationTime);
    expect(game.activeHoop.impactVelocity.y, lessThan(0));
    expect(game.beginAim(const Vec2.zero()), isFalse);
  });

  test('passing the lower sensor from below never captures', () {
    launch();
    game.ball.position = game.activeHoop.position - const Vec2(0, 1.1);
    game.ball.velocity = const Vec2(0, 10);
    game.update(0.15);
    expect(game.state, GameState.flying);
    expect(game.baskets, 0);
    expect(game.score, 0);
  });

  for (final speed in [GameConfig.vMax, 360.0]) {
    test(
      'an upward shot at $speed bounces below the opening and cannot score',
      () {
        launch();
        final hoop = game.activeHoop.position;
        game.ball.position = hoop - const Vec2(0, 0.6);
        game.ball.velocity = Vec2(0, speed);
        game.update(GameConfig.fixedDt);
        expect(game.ball.velocity.y, lessThan(0));
        expect(
          game.ball.position.y,
          lessThan(hoop.y - GameConfig.ballRadius - GameConfig.rimPointRadius),
        );
        expect(game.rimTouched, isTrue);
        expect(game.activeHoop.impactVelocity.y, greaterThan(0));
        game.update(2);
        expect(game.baskets, 0);
        expect(game.score, 0);
        expect(game.state, GameState.gameOver);
      },
    );
  }

  test(
    'a downward lower crossing without an upper crossing does not capture',
    () {
      launch();
      game.ball.position = game.activeHoop.position - const Vec2(0, 0.7);
      game.ball.velocity = const Vec2(0, -10);
      game.update(0.05);
      expect(game.baskets, 0);
      expect(game.state, GameState.flying);
    },
  );

  test('leaving through the top clears pending sensor progress', () {
    launch();
    final hoop = game.activeHoop.position;
    game.ball.position = hoop + const Vec2(0, 0.02);
    game.ball.velocity = const Vec2(0, -8);
    game.update(GameConfig.fixedDt);
    expect(game.ballHoop, same(game.activeHoop));
    game.ball.velocity = const Vec2(0, 12);
    game.update(GameConfig.fixedDt);
    expect(game.ball.position.y, greaterThan(hoop.y));
    expect(game.ballHoop, isNull);
    game.ball.position = hoop - const Vec2(0, 0.8);
    game.ball.velocity = const Vec2(0, -12);
    game.update(GameConfig.fixedDt);
    expect(game.baskets, 0);
  });

  test('a sideways exit clears pending sensor progress', () {
    launch();
    final hoop = game.activeHoop.position;
    game.ball.position = hoop + const Vec2(0, 0.02);
    game.ball.velocity = const Vec2(0, -8);
    game.update(GameConfig.fixedDt);
    game.ball.position = hoop + const Vec2(1.1, -0.7);
    game.ball.velocity = const Vec2(0, -1);
    game.update(GameConfig.fixedDt);
    game.ball.position = hoop - const Vec2(0, 0.8);
    game.ball.velocity = const Vec2(0, -12);
    game.update(GameConfig.fixedDt);
    expect(game.baskets, 0);
  });

  test('a diagonal catch stops at the swept point inside the net', () {
    launch();
    final hoop = game.activeHoop;
    game.ball.position = hoop.position + const Vec2(0, 0.02);
    game.ball.velocity = const Vec2(0, -8);
    game.update(GameConfig.fixedDt);
    expect(game.ballHoop, same(hoop));
    game.ball.position = hoop.position + const Vec2(0.35, -0.48);
    game.ball.velocity = const Vec2(
      7.2,
      -8.4 + GameConfig.gravity * GameConfig.fixedDt,
    );
    game.update(GameConfig.fixedDt);
    expect(game.state, GameState.caught);
    expect(game.baskets, 1);
    expect(game.ball.position.y, hoop.position.y - GameConfig.ballSeatDepth);
    expect(
      game.ball.position.x - hoop.position.x,
      inExclusiveRange(0.35, 0.41),
    );
  });

  test('a fast downward entry cannot overshoot the net before capture', () {
    launch();
    final hoop = game.activeHoop;
    game.ball.position = hoop.position + const Vec2(0, 0.1);
    game.ball.velocity = const Vec2(0, -360);
    game.update(GameConfig.fixedDt);
    expect(game.state, GameState.caught);
    expect(game.ballHoop, same(hoop));
    expect(game.ball.position.y, hoop.position.y - GameConfig.ballSeatDepth);
    expect(game.ball.velocity.length, 0);
    expect(game.baskets, 1);
  });

  test('the net briefly sinks with incoming momentum then holds the ball', () {
    catchActive();
    final seat = game.ball.position;
    game.update(GameConfig.fixedDt);
    expect(game.ball.position.y, lessThan(seat.y));
    expect(
      game.ball.position.y,
      greaterThan(game.activeHoop.position.y - GameConfig.netDepth),
    );
    expect(game.ball.velocity.length, 0);
    game.update(GameConfig.catchSettleTime);
    expect((game.ball.position - seat).length, lessThan(1e-10));
    expect(game.state, GameState.caught);
  });

  test(
    'returning to the launch hoop holds without points or advancing targets',
    () {
      catchActive();
      game.update(GameConfig.cameraTime);
      final launchBasket = game.launchHoop;
      final target = game.activeHoop;
      final ghost = game.nextHoop;
      final camera = game.cameraBottom;
      final score = game.score;
      final baskets = game.baskets;
      expect(game.scoring.perfectStreak, 1);
      launch();
      expect(game.ballHoop, isNull);
      game.update(GameConfig.fixedDt);
      expect(game.ball.position.y, greaterThan(launchBasket.position.y));
      expect(game.rimTouched, isFalse);
      for (var tick = 0; tick < 480 && game.state == GameState.flying; tick++) {
        game.update(GameConfig.fixedDt);
      }
      expect(game.state, GameState.caught);
      expect(game.ballHoop, same(launchBasket));
      expect(game.score, score);
      expect(game.baskets, baskets);
      expect(game.scoring.perfectStreak, 0);
      expect(game.lastAward, isNull);
      expect(game.catchProgress, 0);
      expect(game.beginAim(const Vec2.zero()), isFalse);
      game.update(GameConfig.catchSettleTime + GameConfig.fixedDt);
      expect(game.state, GameState.idle);
      expect(game.launchHoop, same(launchBasket));
      expect(game.activeHoop, same(target));
      expect(game.nextHoop, same(ghost));
      expect(game.cameraBottom, camera);
      expect(game.ballHoop, same(launchBasket));
      expect(
        game.ball.position.y,
        launchBasket.position.y - GameConfig.ballSeatDepth,
      );
      catchActive();
      expect(game.lastAward!.points, GameConfig.perfectBase);
      expect(game.lastAward!.streak, 1);
      expect(game.baskets, baskets + 1);
    },
  );

  test(
    'the launch hoop also rejects entry from below and an unarmed side entry',
    () {
      launch();
      final source = game.launchHoop;
      game.ball.position = source.position - const Vec2(0, 0.6);
      game.ball.velocity = const Vec2(0, GameConfig.vMax);
      game.update(GameConfig.fixedDt);
      expect(game.ball.velocity.y, lessThan(0));
      expect(game.ballHoop, isNull);
      expect(source.impactVelocity.y, greaterThan(0));
      expect(game.activeHoop.impactTime, double.negativeInfinity);
      game.ball.position = source.position - const Vec2(0, 0.45);
      game.ball.velocity = const Vec2(0, -10);
      game.update(GameConfig.fixedDt);
      expect(game.state, GameState.flying);
      expect(game.ballHoop, isNull);
      expect(game.score, 0);
    },
  );

  test('a launch rim collision and recapture match the preview without side effects', () {
    const drag = Vec2(-GameConfig.maxDrag, 0);
    game.beginAim(const Vec2.zero());
    game.moveAim(drag);
    final preview = game.previewTrajectory();
    expect(game.ballHoop, same(game.launchHoop));
    expect(game.launchHoop.impactTime, double.negativeInfinity);
    expect(game.score, 0);
    game.releaseAim(drag);
    var previousTick = 0;
    for (var index = 0; index < preview.length; index++) {
      final tick = ((index + 1) * GameConfig.previewStep / GameConfig.fixedDt)
          .floor();
      game.update((tick - previousTick) * GameConfig.fixedDt);
      expect((game.ball.position - preview[index]).length, lessThan(1e-9));
      previousTick = tick;
    }
    expect(game.launchHoop.impactVelocity.length, greaterThan(0));
    expect(game.score, 0);
    expect(game.baskets, 0);
    expect(game.activeHoop.impactTime, double.negativeInfinity);
  });

  test('the next ghost hoop has no physical rim or capture sensors', () {
    launch();
    game.ball.position = game.nextHoop.position + const Vec2(0, 0.1);
    game.ball.velocity = const Vec2(0, -8);
    game.update(0.15);
    expect(game.baskets, 0);
    expect(game.rimTouched, isFalse);
    game.ball.position =
        game.nextHoop.position + const Vec2(GameConfig.hoopOpening / 2, 0.6);
    game.ball.velocity = const Vec2(0, -GameConfig.vMax);
    game.update(0.06);
    expect(game.rimTouched, isFalse);
    expect(game.ball.velocity.y, lessThan(0));
  });

  test(
    'rim contact reflects normal speed and records an animation impulse',
    () {
      launch();
      final rim =
          game.activeHoop.position - const Vec2(GameConfig.hoopOpening / 2, 0);
      game.ball.position = rim + const Vec2(0, 0.6);
      game.ball.velocity = const Vec2(0, -GameConfig.vMax);
      game.update(GameConfig.fixedDt);
      expect(game.rimTouched, isTrue);
      // Air drag (Task 3 physics model) slows the approach before the impulse.
      const approach =
          GameConfig.vMax + GameConfig.gravity * GameConfig.fixedDt;
      expect(
        game.ball.velocity.y,
        closeTo(
          approach *
              (1 - GameConfig.airDrag * approach * GameConfig.fixedDt) *
              GameConfig.rimRestitution,
          1e-10,
        ),
      );
      expect(game.ball.velocity.x, 0);
      expect(
        (game.ball.position - rim).length,
        greaterThanOrEqualTo(GameConfig.ballRadius + GameConfig.rimPointRadius),
      );
      expect(game.activeHoop.impactTime, game.simulationTime);
      expect(game.activeHoop.impactVelocity.y, lessThan(0));
    },
  );

  test(
    'swept rim collision catches a segment whose endpoints miss the circle',
    () {
      launch();
      final rim =
          game.activeHoop.position - const Vec2(GameConfig.hoopOpening / 2, 0);
      game.ball.position = rim - const Vec2(1, 0);
      game.ball.velocity = const Vec2(360, 0);
      game.update(GameConfig.fixedDt);
      expect(game.rimTouched, isTrue);
      expect(game.ball.velocity.x, lessThan(0));
      expect(game.ball.position.x, lessThan(rim.x));
    },
  );

  test('1000 full-speed approaches cannot tunnel through the rim', () {
    final random = math.Random(42);
    for (var i = 0; i < 1000; i++) {
      game.reset();
      launch();
      final rim =
          game.activeHoop.position - const Vec2(GameConfig.hoopOpening / 2, 0);
      final angle = random.nextDouble() * math.pi * 2;
      final normal = Vec2(math.cos(angle), math.sin(angle));
      game.ball.position = rim + normal * 0.6;
      game.ball.velocity = normal * -GameConfig.vMax;
      game.update(GameConfig.fixedDt);
      expect(game.rimTouched, isTrue, reason: 'approach $i');
      expect(
        (game.ball.position - rim).length,
        greaterThanOrEqualTo(
          GameConfig.ballRadius + GameConfig.rimPointRadius - 1e-9,
        ),
        reason: 'approach $i',
      );
    }
  });

  for (final underside in [false, true]) {
    test(
      '${underside ? 'underside' : 'rim point'} ricochet preview matches flight without side effects',
      () {
        const arrivalTime = 0.45;
        final impact =
            game.activeHoop.position -
            (underside
                ? const Vec2(
                    0,
                    GameConfig.ballRadius + GameConfig.rimPointRadius,
                  )
                : const Vec2(GameConfig.hoopOpening / 2, 0));
        final delta = impact - game.launchOrigin;
        final velocity = Vec2(
          delta.x / arrivalTime,
          delta.y / arrivalTime +
              GameConfig.gravity * (arrivalTime + GameConfig.fixedDt) / 2,
        );
        final drag = velocity * (-GameConfig.maxDrag / GameConfig.vMax);
        expect(drag.length, lessThan(GameConfig.maxDrag));
        game.beginAim(const Vec2.zero());
        game.moveAim(drag);
        final points = game.previewTrajectory();
        expect(game.rimTouched, isFalse);
        expect(game.activeHoop.impactTime, double.negativeInfinity);
        expect(game.score, 0);
        game.releaseAim(drag);
        var previousTick = 0;
        for (var i = 0; i < points.length; i++) {
          final tick = ((i + 1) * GameConfig.previewStep / GameConfig.fixedDt)
              .floor();
          game.update((tick - previousTick) * GameConfig.fixedDt);
          expect((game.ball.position - points[i]).length, lessThan(0.01));
          previousTick = tick;
        }
        expect(game.rimTouched, isTrue);
        if (underside) {
          expect(game.ball.velocity.y, lessThan(0));
          game.update(2);
          expect(game.state, GameState.gameOver);
          expect(game.baskets, 0);
          expect(game.score, 0);
        }
      },
    );
  }

  test(
    'catch keeps the launch basket, moves camera and promotes the old ghost',
    () {
      final originalLaunch = game.launchHoop;
      final captured = game.activeHoop;
      final promoted = game.nextHoop;
      catchActive();
      final settleTime =
          (GameConfig.catchSettleTime / GameConfig.fixedDt).ceil() *
          GameConfig.fixedDt;
      game.update(settleTime);
      expect(game.state, GameState.caught);
      expect(game.launchHoop, same(originalLaunch));
      expect(game.activeHoop, same(captured));
      expect(game.catchProgress, greaterThan(0));
      expect(game.catchProgress, lessThan(1));
      expect(
        (game.ball.position -
                (captured.position - const Vec2(0, GameConfig.ballSeatDepth)))
            .length,
        lessThan(1e-8),
      );
      expect(game.cameraBottom, greaterThan(0));
      expect(game.cameraBottom, lessThan(captured.position.y - 5));
      game.update(GameConfig.cameraTime - settleTime);
      expect(game.state, GameState.idle);
      expect(game.launchHoop, same(captured));
      expect(game.launchHoop, isNot(same(originalLaunch)));
      expect(game.activeHoop, same(promoted));
      expect(game.nextHoop.id, promoted.id + 1);
      expect(game.activeHoop, isNot(same(captured)));
      expect(game.nextHoop, isNot(same(captured)));
      expect(game.cameraBottom, closeTo(captured.position.y - 5, 1e-8));
      expect(game.launchOrigin, same(captured.position));
      expect(game.baskets, 1);
      expect(game.score, 2);
      game.update(1);
      expect(game.baskets, 1);
      expect(game.score, 2);
      expect(game.beginAim(const Vec2.zero()), isTrue);
      expect(game.releaseAim(const Vec2(0, -3)), isTrue);
      expect(game.ball.position, same(captured.position));
      expect(game.launchHoop.impactTime, game.simulationTime);
      expect(game.launchHoop.impactVelocity, same(game.ball.velocity));
      expect(game.launchHoop.impactVelocity.y, greaterThan(0));
      game.update(GameConfig.fixedDt);
      expect(game.state, GameState.flying);
      expect(game.ball.velocity.y, greaterThan(0));
      expect(game.rimTouched, isFalse);
    },
  );

  test('initial basket follows idle resize but stays fixed during a shot', () {
    expect(game.launchHoop.id, 0);
    expect(game.launchHoop.position, same(game.launchOrigin));
    expect(game.launchHoop.impactTime, double.negativeInfinity);
    game.beginAim(const Vec2.zero());
    game.moveAim(const Vec2(0, -1));
    game.resize(24);
    expect(game.state, GameState.idle);
    expect(game.launchHoop.position, same(game.launchOrigin));
    expect(game.launchHoop.position.y, 6);
    expect(game.ball.position.y, 6 - GameConfig.ballSeatDepth);
    final launchBasket = game.launchHoop;
    final target = game.activeHoop;
    launch();
    game.resize(16);
    expect(game.state, GameState.flying);
    expect(game.launchHoop, same(launchBasket));
    expect(game.activeHoop, same(target));
    expect(game.launchOrigin, same(launchBasket.position));
    game.reset();
    expect(game.launchHoop, isNot(same(launchBasket)));
    expect(game.launchHoop.id, 0);
    expect(game.launchHoop.position.y, 4);
    expect(game.launchHoop.impactTime, double.negativeInfinity);
  });

  test('seeded rounds stay identical and both hoops fit a tablet viewport', () {
    final other = GameSession(seed: 17)..resize(40 / 3);
    game.resize(40 / 3);
    for (var i = 0; i < 100; i++) {
      expect(game.activeHoop.position.x, other.activeHoop.position.x);
      expect(game.nextHoop.position.x, other.nextHoop.position.x);
      expect(game.nextHoop.position.y, other.nextHoop.position.y);
      for (final hoop in [game.activeHoop, game.nextHoop]) {
        expect(
          hoop.position.x,
          inInclusiveRange(GameConfig.hoopXMin, GameConfig.hoopXMax),
        );
        expect(
          hoop.position.y - game.cameraBottom,
          lessThanOrEqualTo(40 / 3 - GameConfig.hoopTopMargin + 1e-8),
        );
      }
      catchActive();
      other.beginAim(const Vec2.zero());
      other.releaseAim(const Vec2(0, -3));
      other.ball.position = other.activeHoop.position + const Vec2(0, 0.1);
      other.ball.velocity = const Vec2(0, -8);
      while (other.state == GameState.flying) {
        other.update(GameConfig.fixedDt);
      }
      game.update(GameConfig.cameraTime);
      other.update(GameConfig.cameraTime);
    }
    expect(game.baskets, 100);
    expect(game.score, other.score);
  });

  test('restart clears hoops, camera, score and shot contacts', () {
    final firstLaunch = game.launchHoop.position;
    final firstTarget = game.activeHoop.position;
    final firstGhost = game.nextHoop.position;
    catchActive();
    game.update(GameConfig.cameraTime);
    game.reset();
    expect(game.state, GameState.idle);
    expect(game.baskets, 0);
    expect(game.score, 0);
    expect(game.lastAward, isNull);
    expect(game.cameraBottom, 0);
    expect(game.rimTouched, isFalse);
    expect(game.wallBounces, 0);
    expect(game.launchHoop.id, 0);
    expect(game.launchHoop.impactTime, double.negativeInfinity);
    expect((game.launchHoop.position - firstLaunch).length, 0);
    expect(game.activeHoop.id, 1);
    expect(game.nextHoop.id, 2);
    expect((game.activeHoop.position - firstTarget).length, 0);
    expect((game.nextHoop.position - firstGhost).length, 0);
    expect(game.ball.position.y, 4.5);
  });
}
