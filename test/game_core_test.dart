import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

void main() {
  late GameSession session;

  setUp(() {
    session = GameSession(seed: 11)..resize(20);
  });

  /// Where the ball rests at the start of a round: on the hill.
  Vec2 seat() => session.launchOrigin;

  void launch([Vec2 drag = const Vec2(0, -3)]) {
    expect(session.beginAim(const Vec2(2, 8)), isTrue);
    expect(session.releaseAim(const Vec2(2, 8) + drag), isTrue);
  }

  test(
    'drag uses world units, caps strength and launches opposite to drag',
    () {
      expect(session.state, GameState.idle);
      expect(session.beginAim(const Vec2(2, 8)), isTrue);
      session.moveAim(const Vec2(2, 2));
      expect(session.dragLength, GameConfig.maxDrag);
      expect(session.strength, 1);
      expect(session.drag.y, -GameConfig.maxDrag);
      expect(session.releaseAim(const Vec2(2, 2)), isTrue);
      expect(session.state, GameState.flying);
      expect(session.ball.position.x, GameConfig.startX);
      expect(
        session.ball.position.y,
        groundHeight(pixelLandsGround, GameConfig.startX) +
            GameConfig.ballRadius,
      );
      expect(session.ball.velocity.x, 0);
      expect(session.ball.velocity.y, GameConfig.vMax);
    },
  );

  test('release uses the final pointer position even without a move event', () {
    launch(const Vec2(1, -1));
    expect(session.ball.velocity.x, lessThan(0));
    expect(session.ball.velocity.y, greaterThan(0));
    expect(session.strength, closeTo(const Vec2(1, -1).length / 3, 1e-12));
  });

  test('dead zone cancels and exact minimum drag launches', () {
    session.beginAim(const Vec2.zero());
    expect(session.releaseAim(const Vec2(0, -0.24)), isFalse);
    expect(session.state, GameState.idle);
    expect(session.ball.velocity.length, 0);
    session.beginAim(const Vec2.zero());
    expect(session.releaseAim(const Vec2(0, -GameConfig.minDrag)), isTrue);
    expect(session.ball.velocity.length, greaterThan(0));
  });

  test('cancel returns to idle and midair input cannot replace velocity', () {
    session.beginAim(const Vec2.zero());
    session.moveAim(const Vec2(0, -2));
    session.cancelAim();
    expect(session.state, GameState.idle);
    expect(session.dragLength, 0);
    launch();
    expect(session.beginAim(const Vec2.zero()), isFalse);
    session.moveAim(const Vec2(3, 0));
    expect(session.releaseAim(const Vec2(3, 0)), isFalse);
    session.cancelAim();
    expect(session.state, GameState.flying);
    expect(session.ball.velocity.y, GameConfig.vMax);
  });

  test('invalid inputs cannot poison the simulation', () {
    expect(session.beginAim(const Vec2(double.nan, 0)), isFalse);
    session.beginAim(const Vec2.zero());
    session.moveAim(const Vec2(0, -2));
    session.moveAim(const Vec2(double.infinity, 0));
    expect(session.dragLength, 2);
    expect(session.releaseAim(const Vec2(double.nan, 0)), isFalse);
    expect(session.state, GameState.idle);
    session.update(double.nan);
    session.update(double.infinity);
    session.update(-1);
    session.resize(double.nan);
    expect(session.updateCount, 0);
    expect(session.ball.position.isFinite, isTrue);
  });

  test('update diagnostics advance while idle', () {
    session.update(0.1);
    session.update(0.2);
    expect(session.updateCount, 2);
    expect(session.elapsedTime, closeTo(0.3, 1e-12));
    expect(session.state, GameState.idle);
    expect(session.ball.position, seat());
  });

  test(
    'fixed steps use semiimplicit gravity independent of frame partitions',
    () {
      final start = seat().y;
      // Nothing overhead: the islands are solid.
      session.islands.clear();
      launch();
      final partitioned = GameSession(seed: 11)..resize(20);
      partitioned.islands.clear();
      partitioned.beginAim(const Vec2.zero());
      partitioned.releaseAim(const Vec2(0, -3));
      session.update(0.5);
      for (var tick = 0; tick < 60; tick++) {
        partitioned.update(GameConfig.fixedDt);
      }
      expect(
        session.ball.position.y,
        closeTo(partitioned.ball.position.y, 1e-12),
      );
      expect(
        session.ball.velocity.y,
        closeTo(partitioned.ball.velocity.y, 1e-12),
      );
      expect(session.ball.velocity.y, closeTo(22 - 28 * 0.5, 1e-12));
      expect(
        session.ball.position.y,
        closeTo(
          start +
              22 * 0.5 -
              28 * GameConfig.fixedDt * GameConfig.fixedDt * 60 * 61 / 2,
          1e-12,
        ),
      );
    },
  );

  test('partial frame waits for a complete physics tick', () {
    final start = seat().y;
    launch();
    session.update(GameConfig.fixedDt / 2);
    expect(session.ball.position.y, start);
    session.update(GameConfig.fixedDt / 2);
    expect(session.ball.position.y, greaterThan(start));
  });

  for (final left in [true, false]) {
    test(
      '${left ? 'left' : 'right'} wall reflects overshoot and restitution',
      () {
        session.islands.clear();
        launch();
        final start = left ? 0.41 : 9.59;
        final speed = left ? -GameConfig.vMax : GameConfig.vMax;
        final edge = left ? GameConfig.ballRadius : 10 - GameConfig.ballRadius;
        session.ball.position = Vec2(start, 12);
        session.ball.velocity = Vec2(speed, 0);
        session.update(GameConfig.fixedDt);
        expect(
          session.ball.position.x,
          closeTo(2 * edge - (start + speed * GameConfig.fixedDt), 1e-12),
        );
        expect(session.ball.velocity.x, -speed * GameConfig.wallRestitution);
        expect(session.wallBounces, 1);
      },
    );
  }

  test(
    'all preview dots match actual flight at their fixed simulation ticks',
    () {
      session.islands.clear();
      session.beginAim(const Vec2.zero());
      session.moveAim(const Vec2(0.3, -3));
      final preview = session.previewTrajectory();
      expect(preview, hasLength(GameConfig.previewDots));
      session.releaseAim(const Vec2(0.3, -3));
      var previousTick = 0;
      for (var index = 0; index < preview.length; index++) {
        final tick = ((index + 1) * GameConfig.previewStep / GameConfig.fixedDt)
            .floor();
        session.update((tick - previousTick) * GameConfig.fixedDt);
        expect((session.ball.position - preview[index]).length, lessThan(0.01));
        previousTick = tick;
      }
    },
  );

  for (final left in [true, false]) {
    test(
      'preview matches flight through a ${left ? 'left' : 'right'} wall bounce',
      () {
        session.islands.clear();
        final drag = Vec2(left ? 2.4 : -2.4, -1.8);
        session.beginAim(const Vec2.zero());
        session.moveAim(drag);
        final preview = session.previewTrajectory();
        expect(preview, hasLength(GameConfig.previewDots));
        session.releaseAim(drag);

        for (final point in preview) {
          session.update(GameConfig.previewStep);
          expect(
            point.x,
            inInclusiveRange(
              GameConfig.ballRadius,
              GameConfig.worldWidth - GameConfig.ballRadius,
            ),
          );
          expect(session.ball.position.x, closeTo(point.x, 1e-10));
          expect(session.ball.position.y, closeTo(point.y, 1e-10));
        }
        expect(session.wallBounces, 1);
        expect(session.state, GameState.flying);
      },
    );
  }

  test('resize cancels aiming and preserves an existing flight', () {
    session.beginAim(const Vec2.zero());
    session.moveAim(const Vec2(0, -2));
    session.resize(20);
    expect(session.state, GameState.aiming);
    session.resize(24);
    expect(session.state, GameState.idle);
    expect(session.ball.position, seat());
    launch();
    session.update(GameConfig.fixedDt);
    final position = session.ball.position;
    final velocity = session.ball.velocity;
    session.resize(30);
    expect(session.state, GameState.flying);
    expect(session.ball.position, same(position));
    expect(session.ball.velocity, same(velocity));
    session.reset();
    expect(session.state, GameState.idle);
    expect(session.ball.position, seat());
    expect(seat().x, GameConfig.startX);
  });

  test('falling below the camera ends flight and reset restores the seat', () {
    launch(const Vec2(-2, -2));
    // Under the hill, so nothing can catch it on the way down.
    session.ball.position = const Vec2(1, 0);
    session.ball.velocity = const Vec2(0, -4);
    session.update(2);
    expect(session.state, GameState.gameOver);
    expect(session.ball.position.y, lessThan(-GameConfig.deathMargin));
    expect(session.beginAim(const Vec2.zero()), isFalse);
    session.reset();
    expect(session.state, GameState.idle);
    expect(session.ball.position, seat());
    expect(seat().x, GameConfig.startX);
    expect(session.ball.velocity.length, 0);
    expect(session.elapsedTime, 2);
    expect(session.updateCount, 1);
  });
}
