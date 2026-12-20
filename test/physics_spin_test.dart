import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

void main() {
  late GameSession game;

  setUp(() {
    game = GameSession(seed: 17)..resize(20);
  });

  void launch([Vec2 drag = const Vec2(0, -3)]) {
    expect(game.beginAim(const Vec2.zero()), isTrue);
    expect(game.releaseAim(drag), isTrue);
  }

  double energy(Ball ball) {
    const r = GameConfig.ballRadius;
    final v = ball.velocity;
    return 0.5 * v.dot(v) + 0.5 * (2 / 3) * r * r * ball.spin * ball.spin;
  }

  test('release adds backspin (CCW for a rightward launch)', () {
    launch(const Vec2(-1, -2.5));
    expect(game.ball.velocity.x, greaterThan(0));
    // y-up, CCW positive: rolling right is negative spin, so backspin is +8.
    expect(game.ball.spin, GameConfig.launchBackspin);
    expect(game.ball.spin, 8);
  });

  test('a straight-up release adds no spin and keeps the angle', () {
    game.ball.angle = 1.25;
    launch();
    expect(game.ball.spin, 0);
    expect(game.ball.angle, 1.25);
  });

  test('sliding contact transfers spin', () {
    launch();
    final rim =
        game.activeHoop.position - const Vec2(GameConfig.hoopOpening / 2, 0);
    // Slight overlap makes the contact normal exactly (0, 1).
    game.ball.position =
        rim + const Vec2(0, GameConfig.ballRadius + GameConfig.rimPointRadius);
    game.ball.velocity = const Vec2(6, -10);
    game.ball.spin = 0;
    game.update(GameConfig.fixedDt);
    expect(game.rimTouched, isTrue);
    expect(game.ball.spin, lessThan(0));
    expect(game.ball.velocity.x.abs(), lessThan(6));
    expect(game.ball.velocity.y, greaterThan(0));
  });

  test('friction never adds energy', () {
    final random = math.Random(7);
    for (var i = 0; i < 200; i++) {
      final angle = random.nextDouble() * 2 * math.pi;
      final normal = Vec2(math.cos(angle), math.sin(angle));
      final ball = Ball(
        position: const Vec2.zero(),
        velocity: Vec2(
          (random.nextDouble() * 2 - 1) * GameConfig.vMax,
          (random.nextDouble() * 2 - 1) * GameConfig.vMax,
        ),
      )..spin = (random.nextDouble() * 2 - 1) * 200;
      final before = energy(ball);
      applyContactImpulse(
        ball,
        normal,
        restitution: GameConfig.rimRestitution,
        friction: GameConfig.rimFriction,
      );
      expect(energy(ball), lessThanOrEqualTo(before + 1e-9), reason: 'case $i');
    }
  });

  for (final spin in [200.0, -200.0]) {
    test('stays finite at extremes (spin $spin)', () {
      launch();
      final rim =
          game.activeHoop.position - const Vec2(GameConfig.hoopOpening / 2, 0);
      game.ball.position = rim + const Vec2(0, 0.6);
      game.ball.velocity = const Vec2(0, -GameConfig.vMax);
      game.ball.spin = spin;
      game.update(GameConfig.fixedDt);
      expect(game.rimTouched, isTrue);
      expect(game.lastContact!.kind, ContactKind.rim);
      for (var i = 0; i < 240; i++) {
        game.update(GameConfig.fixedDt);
        expect(game.ball.position.isFinite, isTrue);
        expect(game.ball.velocity.isFinite, isTrue);
        expect(game.ball.spin.isFinite, isTrue);
        expect(game.ball.angle.isFinite, isTrue);
      }
    });
  }

  test('air drag shortens a straight-up shot', () {
    launch();
    final start = game.ball.position.y;
    var apex = start;
    while (game.ball.velocity.y > 0) {
      game.update(GameConfig.fixedDt);
      apex = math.max(apex, game.ball.position.y);
    }
    // The same semi-implicit integrator without drag.
    var y = start;
    var vy = GameConfig.vMax;
    var dragFreeApex = y;
    while (vy > 0) {
      vy -= GameConfig.gravity * GameConfig.fixedDt;
      y += vy * GameConfig.fixedDt;
      dragFreeApex = math.max(dragFreeApex, y);
    }
    const analytic =
        GameConfig.vMax * GameConfig.vMax / (2 * GameConfig.gravity);
    expect(apex - start, lessThan(analytic));
    expect(apex, lessThan(dragFreeApex - 0.05));
  });

  test('preview matches flight', () {
    const drag = Vec2(-0.8, -2.6);
    game.beginAim(const Vec2.zero());
    game.moveAim(drag);
    final preview = game.previewTrajectory();
    expect(preview, hasLength(GameConfig.previewDots));
    expect(game.lastContact, isNull);
    game.releaseAim(drag);
    var previousTick = 0;
    for (var i = 0; i < preview.length; i++) {
      final tick = ((i + 1) * GameConfig.previewStep / GameConfig.fixedDt)
          .floor();
      game.update((tick - previousTick) * GameConfig.fixedDt);
      expect((game.ball.position - preview[i]).length, lessThan(1e-9));
      previousTick = tick;
    }
  });

  test('preview does not record contacts or change spin', () {
    game.ball.spin = 3;
    game.beginAim(const Vec2.zero());
    // A hard leftward shot reaches the left wall inside the preview window.
    game.moveAim(const Vec2(1.8, -2.2));
    final points = game.previewTrajectory();
    expect(points.any((p) => p.x < 1), isTrue);
    expect(game.lastContact, isNull);
    expect(game.ball.spin, 3);
    expect(game.wallBounces, 0);
  });

  test('spin decays in the net', () {
    launch();
    game.ball.position = game.activeHoop.position + const Vec2(0, 0.1);
    game.ball.velocity = const Vec2(0, -8);
    game.ball.spin = GameConfig.launchBackspin;
    for (var i = 0; i < 30 && game.state == GameState.flying; i++) {
      game.update(GameConfig.fixedDt);
    }
    expect(game.state, GameState.caught);
    final angle = game.ball.angle;
    game.update(1);
    expect(game.ball.spin.abs(), lessThan(0.01));
    expect(game.ball.angle, greaterThan(angle));
  });

  test('lastContact records a wall bounce', () {
    launch();
    game.ball.position = const Vec2(0.41, 5);
    game.ball.velocity = const Vec2(-GameConfig.vMax, 0);
    game.update(GameConfig.fixedDt);
    final contact = game.lastContact!;
    expect(contact.kind, ContactKind.wall);
    expect(contact.normal.x, 1);
    expect(contact.normal.y, 0);
    expect(contact.speed, greaterThan(0));
    expect(contact.time, game.simulationTime);
    expect(game.wallBounces, 1);
  });

  test('lastContact records an underside hit and clears on release', () {
    launch();
    final hoop = game.activeHoop.position;
    game.ball.position = hoop - const Vec2(0, 0.6);
    game.ball.velocity = const Vec2(0, GameConfig.vMax);
    game.update(GameConfig.fixedDt);
    expect(game.lastContact!.kind, ContactKind.underside);
    expect(game.lastContact!.normal.y, -1);
    game.reset();
    expect(game.lastContact, isNull);
    expect(game.ball.spin, 0);
    expect(game.ball.angle, 0);
  });

  test('release clears the previous contact', () {
    launch();
    game.ball.position = const Vec2(0.41, 5);
    game.ball.velocity = const Vec2(-GameConfig.vMax, 0);
    game.update(GameConfig.fixedDt);
    expect(game.lastContact, isNotNull);
    game.ball.position = game.activeHoop.position + const Vec2(0, 0.1);
    game.ball.velocity = const Vec2(0, -8);
    for (var i = 0; i < 30 && game.state == GameState.flying; i++) {
      game.update(GameConfig.fixedDt);
    }
    game.update(1);
    expect(game.state, GameState.idle);
    expect(game.lastContact, isNotNull);
    launch();
    expect(game.lastContact, isNull);
  });
}
