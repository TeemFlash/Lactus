import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'island_helpers.dart';

void main() {
  /// A classic round that has ridden a portal into the Wizard Stadium from
  /// the first island at home.
  GameSession inStadium({int seed = 17, bool chase = true}) {
    final core = GameSession(seed: seed)
      ..resize(20)
      ..portalsEnabled = true
      ..strayPortalChance = 0
      ..chasesEnabled = chase;
    core.reset();
    jumpToNext(core);
    core.update(GameConfig.cameraTime + 0.05);
    final portal = core.openPortal(destination: WorldId.stadium);
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -3));
    core.ball.position = Vec2(portal.x, portal.y - 1);
    core.ball.velocity = const Vec2(0, 8);
    core.update(GameConfig.warpTime + 0.2);
    core.resize(8.2); // the phone turned on its side
    expect(core.world, WorldId.stadium);
    expect(core.state, GameState.idle);
    return core;
  }

  /// Runs until a wizard winds up, and returns it.
  Chaser windUp(GameSession core) {
    while (!core.diveComing) {
      core.update(GameConfig.fixedDt);
      expect(core.state, GameState.idle, reason: 'caught without a warning');
    }
    return core.chasers.singleWhere((c) => c.dangerous);
  }

  test('a wizard catches in pursuit and in its lunge, not before or after', () {
    final chaser = Chaser(index: 0, position: const Vec2.zero(), phase: 0);
    Set<ChaserMode> where(bool Function(Chaser) test) => {
      for (final mode in ChaserMode.values)
        if (test(chaser..mode = mode)) mode,
    };
    expect(where((c) => c.dangerous), {ChaserMode.aiming, ChaserMode.diving});
    expect(where((c) => c.catches), {ChaserMode.chasing, ChaserMode.diving});
  });

  test('the portal leads into a wide arena with the ball on its centre', () {
    final core = inStadium();
    expect(core.world.wide, isTrue);
    expect(core.worldWidth, GameConfig.arenaWidth);
    expect(core.worldWidth, greaterThan(core.worldHeight * 2));
    expect(core.ball.position.x, closeTo(GameConfig.arenaWidth / 2, 1e-6));
    expect(
      core.ball.position.y,
      closeTo(GameConfig.arenaGround + GameConfig.arenaBallRadius, 1e-6),
    );
    expect(core.standing, isNull);
    expect(core.islands, isEmpty, reason: 'nothing to stand on but grass');
    // The camera holds still over the whole arena.
    final camera = core.cameraBottom;
    core.update(2);
    expect(core.cameraBottom, camera);
  });

  test('in mid-air the ball can be thrown again, so many times', () {
    final core = inStadium(chase: false);
    void fling(Vec2 drag) {
      expect(core.beginAim(const Vec2.zero()), isTrue);
      expect(core.releaseAim(drag), isTrue);
    }

    expect(core.airThrows, 0);
    fling(const Vec2(1, -2));
    for (var left = GameConfig.arenaAirThrows; left > 0; left--) {
      expect(core.airThrows, left);
      core.update(0.3);
      // It flies on while the next throw is aimed.
      expect(core.beginAim(const Vec2.zero()), isTrue);
      final before = core.ball.position;
      core.moveAim(const Vec2(-1, -2));
      expect(core.previewTrajectory(), isNotEmpty);
      core.update(0.1);
      final from = core.ball.position;
      expect((from - before).length, greaterThan(0.1));
      expect(core.releaseAim(const Vec2(-1, -2)), isTrue);
      expect(core.ball.position, from, reason: 'thrown from where it is');
      expect(core.ball.velocity.x, greaterThan(0));
      expect(core.ball.velocity.y, greaterThan(0));
    }
    expect(core.airThrows, 0);
    core.update(0.1);
    expect(core.beginAim(const Vec2.zero()), isFalse);
    settle(core);
    expect(core.state, GameState.idle);
    expect(core.ball.position.y, closeTo(GameConfig.arenaGround + 0.24, 0.3));
    fling(const Vec2(0, -2));
    expect(core.airThrows, GameConfig.arenaAirThrows, reason: 'all back');
  });

  test('an aim begun in mid-air goes on from the grass', () {
    final core = inStadium(chase: false);
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -1));
    core.update(0.1);
    expect(core.beginAim(const Vec2.zero()), isTrue);
    core.moveAim(const Vec2(0, -2));
    while (core.airborne) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.state, GameState.aiming);
    expect(core.releaseAim(const Vec2(0, -2)), isTrue);
    expect(core.airThrows, GameConfig.arenaAirThrows);
    // And one that is given up in mid-air lets it fly on.
    core.update(0.1);
    core.beginAim(const Vec2.zero());
    core.cancelAim();
    expect(core.state, GameState.flying);
  });

  LooseBall loose(GameSession core, LooseBallKind kind) =>
      core.looseBalls.firstWhere((ball) => ball.kind == kind);

  test('the ball is as big as the painted ones, and full size elsewhere', () {
    final core = inStadium(chase: false);
    expect(core.ballRadius * arenaPixels, closeTo(14, 0.01));
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -1));
    settle(core);
    expect(
      core.ball.position.y,
      closeTo(GameConfig.arenaGround + core.ballRadius, 1e-6),
    );
    core.reset();
    expect(core.ballRadius, GameConfig.ballRadius);
  });

  test('a red ball is worth points, the winged one more, and they return', () {
    final won = <int>[];
    for (final kind in [LooseBallKind.red, LooseBallKind.gold]) {
      final core = inStadium(chase: false);
      final prize = loose(core, kind);
      final score = core.score;
      core.beginAim(const Vec2.zero());
      core.releaseAim(const Vec2(0, -2));
      core.ball.position = prize.position;
      core.update(GameConfig.fixedDt);
      won.add(core.score - score);
      expect(prize.present(core.simulationTime), isFalse);
      core.update(GameConfig.fixedDt * 2);
      expect(core.score, greaterThanOrEqualTo(score + won.last));
      core.update(GameConfig.looseBallBack);
      expect(prize.present(core.simulationTime), isTrue);
    }
    expect(won.first, greaterThan(0));
    expect(won.last, greaterThan(won.first));
  });

  test('the spiked ball knocks the ball away', () {
    final core = inStadium(chase: false);
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -2));
    final iron = loose(core, LooseBallKind.iron);
    // Clear of the others, which are painted close by.
    iron.position = const Vec2(3, 7);
    core.ball.position = iron.position - const Vec2(0.2, 0);
    core.ball.velocity = const Vec2(5, 0);
    core.update(GameConfig.fixedDt);
    expect(core.knockedAt, core.simulationTime);
    expect(core.ball.velocity.x, lessThan(-5));
    expect(core.state, GameState.flying, reason: 'it is no catch');
  });

  test('the balls hang as painted, then dart about inside the arena', () {
    final core = inStadium(chase: false);
    final painted = [for (final ball in looseBallsAsPainted()) ball.position];
    for (final (i, ball) in core.looseBalls.indexed) {
      expect((ball.position - painted[i]).length, lessThan(1e-9));
    }
    core.update(GameConfig.chaseWake);
    final turns = List.filled(core.looseBalls.length, 0);
    final last = [for (final ball in core.looseBalls) ball.velocity];
    for (var i = 0; i < 300; i++) {
      core.update(0.05);
      for (final (k, ball) in core.looseBalls.indexed) {
        expect(ball.position.x, inInclusiveRange(0.5, core.worldWidth - 0.5));
        expect(
          ball.position.y,
          inInclusiveRange(GameConfig.arenaGround + 0.5, 9.5),
        );
        if (ball.velocity.x * last[k].x < 0) turns[k]++;
        last[k] = ball.velocity;
      }
    }
    expect(turns.every((n) => n > 5), isTrue, reason: 'they turn back often');
  });

  test('wizards hunt the other balls too, fly off with one and lose it', () {
    final core = inStadium();
    final held = <LooseBall>{};
    final freed = <LooseBall>{};
    var hunters = 0;
    // The ball is kept out of reach, so that the chase goes on.
    for (var i = 0; i < 400; i++) {
      core.update(0.05);
      if (core.state == GameState.gameOver) break;
      final after = core.chasers.map((c) => c.quarry).nonNulls.toList();
      expect(after.toSet(), hasLength(after.length), reason: 'one ball each');
      hunters = math.max(hunters, after.length);
      for (final ball in core.looseBalls) {
        if (ball.holder case final wizard?) {
          expect(ball.kind.prey, isTrue, reason: 'nobody wants the iron one');
          expect((ball.position - wizard.position).length, lessThan(0.5));
          held.add(ball);
        } else if (held.contains(ball)) {
          freed.add(ball);
        }
      }
      if (core.state == GameState.idle) {
        if (bestEscape(core) case final drag?) {
          core.beginAim(const Vec2.zero());
          core.releaseAim(drag);
        }
      }
    }
    expect(hunters, greaterThan(1));
    expect(held, isNotEmpty);
    expect(freed, isNotEmpty);
  });

  test('the painted wizards come alive where they are and go for the ball', () {
    final core = inStadium();
    expect(core.chasers.length, GameConfig.chasers);
    expect(core.chaseLeft, closeTo(GameConfig.chaseTime, 0.5));
    expect(core.chaseWon, isFalse);
    expect(core.islandsLeft, isNull, reason: 'no count of islands here');
    double apart(Chaser c) => (c.position - core.ball.position).length;
    for (final (i, chaser) in core.chasers.indexed) {
      expect((chaser.position - wizardSpots[i].at).length, lessThan(1e-9));
      expect(chaser.facing, wizardSpots[i].facing);
      expect(apart(chaser), greaterThan(GameConfig.chaseReach));
    }
    final before = core.chasers.map(apart).reduce(math.min);
    core.update(GameConfig.chaseWake);
    core.update(0.8);
    expect(core.chasers.map(apart).reduce(math.min), lessThan(before - 0.5));
    // The clock runs with the game and stops while it is paused.
    final left = core.chaseLeft!;
    core.update(1);
    expect(core.chaseLeft, closeTo(left - 1, 1e-6));
  });

  test('the wizards turn after a ball that has jumped away', () {
    final core = inStadium();
    windUp(core);
    // The ball is suddenly at the far end of the arena.
    core.ball.position = const Vec2(1, 8);
    core.ball.velocity = const Vec2.zero();
    double apart(Chaser c) => (c.position - core.ball.position).length;
    final chaser = core.chasers
        .where((c) => !c.dangerous)
        .reduce((a, b) => apart(a) > apart(b) ? a : b);
    final before = apart(chaser);
    for (var i = 0; i < 150; i++) {
      core.ball.position = const Vec2(1, 8);
      core.update(GameConfig.fixedDt);
    }
    expect(apart(chaser), lessThan(before - 0.5));
  });

  test('one near the ball winds up, then lunges at the spot it picked', () {
    final core = inStadium();
    final aiming = windUp(core);
    expect(aiming.mode, ChaserMode.aiming);
    expect((aiming.target - core.ball.position).length, lessThan(1e-9));
    expect(
      (aiming.position - core.ball.position).length,
      lessThan(GameConfig.chaseReach + 0.1),
    );
    final aimed = core.simulationTime;
    while (aiming.mode == ChaserMode.aiming) {
      core.update(GameConfig.fixedDt);
      expect(core.chasers.where((c) => c.dangerous), hasLength(1));
    }
    expect(core.simulationTime - aimed, closeTo(core.chaseAim, 0.02));
    expect(aiming.mode, ChaserMode.diving);
    expect(aiming.velocity.length, closeTo(GameConfig.chaseDive, 1e-6));
    // The ball stayed where it was: the lunge catches it.
    while (core.state != GameState.gameOver) {
      core.update(GameConfig.fixedDt);
      expect(aiming.mode, ChaserMode.diving);
    }
    expect(core.catcher, aiming);
  });

  test('a ball that jumps when a wizard winds up gets away from it', () {
    final core = inStadium();
    final aiming = windUp(core);
    final spot = aiming.target;
    final drag = bestEscape(core)!;
    core.beginAim(const Vec2.zero());
    core.releaseAim(drag);
    while (aiming.dangerous) {
      core.update(GameConfig.fixedDt);
      expect(aiming.target, spot, reason: 'it does not turn after the ball');
      expect(core.state, isNot(GameState.gameOver));
    }
    // It has to catch its breath, harmless, before it flies on.
    expect(aiming.mode, ChaserMode.resting);
    final spent = core.simulationTime;
    while (aiming.mode == ChaserMode.resting &&
        core.state != GameState.gameOver) {
      core.update(GameConfig.fixedDt);
    }
    if (core.state != GameState.gameOver) {
      expect(core.simulationTime - spent, closeTo(GameConfig.chaseRest, 0.02));
      expect(aiming.mode, ChaserMode.chasing);
    }
  });

  test('a ball that waits is caught within seconds, and the round is over', () {
    for (var seed = 0; seed < 5; seed++) {
      final core = inStadium(seed: seed);
      while (core.state != GameState.gameOver) {
        core.update(GameConfig.fixedDt);
        expect(core.chaseLeft, greaterThan(GameConfig.chaseTime - 8));
      }
      final catcher = core.catcher!;
      expect(
        (catcher.position - core.ball.position).length,
        lessThan(GameConfig.catchRadius),
      );
      expect(core.caughtTime, core.simulationTime);
      // It flies off with the ball under its broom; the others leave.
      final at = catcher.position;
      core.update(1);
      expect(catcher.position.y, greaterThan(at.y + 1));
      expect(
        (core.ball.position - catcher.position).length,
        lessThan(GameConfig.catchRadius),
      );
      expect(core.ball.position.y, lessThan(catcher.position.y));
      for (final chaser in core.chasers) {
        if (chaser != catcher) expect(chaser.mode, ChaserMode.leaving);
      }
      expect(core.snapshot(), isNull);
      core.reset();
      expect(core.world.wide, isFalse);
      expect(core.catcher, isNull);
      expect(core.chasers, isEmpty);
      expect(core.chaseLeft, isNull);
    }
  });

  test('a ball that keeps jumping away can hold out: the wizards leave, a '
      'portal opens, and the climb goes on in another world', () {
    // The chase is hard, not hopeless: a bot that jumps when a wizard is
    // on it holds out now and then, and always well beyond a ball that
    // waits.
    GameSession? won;
    for (var seed = 0; seed < 60 && won == null; seed++) {
      final core = inStadium(seed: seed);
      // The chase itself has no luck in it: a little later and from another
      // spot makes another one.
      core.update(seed * 0.037);
      core.ball.position += Vec2((seed % 7 - 3) * 0.3, 0);
      if (holdOut(core) case final jumps?) {
        expect(jumps, greaterThan(5));
        won = core;
      }
    }
    final core = won!;
    expect(core.chaseWon, isTrue);
    expect(core.chaseLeft, 0);
    expect(core.chaseAim, closeTo(GameConfig.chaseAimEnd, 1e-9));
    expect(core.diveComing, isFalse);
    final portal = core.portal!;
    expect(portal.destination, isNot(WorldId.stadium));
    expect(portal.x, closeTo(core.worldWidth / 2, 1e-6));
    for (final chaser in core.chasers) {
      expect(chaser.mode, ChaserMode.leaving);
    }
    // Saved now, the portal is open again when the round is restored.
    core.update(4);
    expect(core.chasers, isEmpty, reason: 'they have flown off the screen');
    expect(core.state, GameState.idle);
    final again = GameSession(seed: 17)
      ..resize(8.2)
      ..portalsEnabled = true
      ..strayPortalChance = 0;
    expect(again.restore(core.snapshot()!), isTrue);
    expect(again.chaseWon, isTrue);
    expect(again.portal!.destination, portal.destination);
    // Through the portal the screen stands up again, and the climb starts
    // from the hill with the score it had.
    final score = core.score;
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -3));
    core.ball.position = Vec2(portal.x, portal.y - 1);
    core.ball.velocity = const Vec2(0, 8);
    core.update(GameConfig.warpTime + 0.3);
    core.resize(20);
    expect(core.world, portal.destination);
    expect(core.worldWidth, GameConfig.worldWidth);
    expect(core.state, GameState.idle);
    expect(core.score, score);
    expect(core.cameraBottom, 0);
    for (var hop = 0; hop < 3; hop++) {
      jumpToNext(core);
      core.update(GameConfig.cameraTime + 0.05);
    }
    expect(core.score, greaterThan(score));
  });

  test('a round saved in the chase carries on with the time it had left', () {
    final core = inStadium();
    core.update(2);
    final left = core.chaseLeft!;
    final save = core.snapshot()!;
    expect(save['chase'], left);
    final again = GameSession(seed: 17)
      ..resize(8.2)
      ..portalsEnabled = true
      ..strayPortalChance = 0;
    expect(again.restore(save), isTrue);
    expect(again.world, WorldId.stadium);
    expect(again.worldWidth, GameConfig.arenaWidth);
    expect(again.chaseLeft, closeTo(left, 1e-9));
    expect(again.chasers.length, GameConfig.chasers);
  });

  test('the chase is only in the stadium, and can be left out', () {
    final calm = inStadium(chase: false);
    expect(calm.chasers, isEmpty);
    expect(calm.chaseLeft, isNull);
    final core = GameSession(seed: 17)
      ..resize(20)
      ..portalsEnabled = true
      ..strayPortalChance = 0;
    core.reset();
    expect(core.chaseLeft, isNull);
    expect(core.chasers, isEmpty);
    for (final world in WorldId.values) {
      expect(world.chases, world == WorldId.stadium, reason: world.name);
    }
  });
}
