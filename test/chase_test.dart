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
      closeTo(GameConfig.arenaGround + GameConfig.ballRadius, 1e-6),
    );
    expect(core.standing, isNull);
    expect(core.islands, hasLength(GameConfig.arenaBrooms.length));
    // The camera holds still over the whole arena.
    final camera = core.cameraBottom;
    core.update(2);
    expect(core.cameraBottom, camera);
    for (final island in core.islands) {
      expect(island.x, inInclusiveRange(0, core.worldWidth));
      expect(
        island.top,
        inInclusiveRange(camera, camera + core.worldHeight),
        reason: 'every broom is on the screen',
      );
    }
  });

  test('the ball flies up through a broom and lands on it from above', () {
    final core = inStadium(chase: false);
    final broom = core.islands[2];
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -2.6));
    while (core.state == GameState.flying) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.standing, broom);
    expect(core.state, GameState.idle);
  });

  test('wizards fly in from both sides and close in on the ball', () {
    final core = inStadium();
    expect(core.chasers.length, GameConfig.chasers);
    expect(core.chaseLeft, closeTo(GameConfig.chaseTime, 0.5));
    expect(core.chaseWon, isFalse);
    expect(core.islandsLeft, isNull, reason: 'no count of islands here');
    final middle = core.worldWidth / 2;
    expect(core.chasers.where((c) => c.position.x < middle), isNotEmpty);
    expect(core.chasers.where((c) => c.position.x > middle), isNotEmpty);
    double apart(Chaser c) => (c.position - core.ball.position).length;
    final before = core.chasers.map(apart).toList();
    expect(before.every((d) => d > 6), isTrue);
    core.update(1.5);
    for (final (i, chaser) in core.chasers.indexed) {
      expect(chaser.mode, ChaserMode.chasing);
      expect(apart(chaser), lessThan(before[i] - 1.5));
    }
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
    final chaser = core.chasers.firstWhere((c) => !c.dangerous);
    final before = (chaser.position - core.ball.position).length;
    for (var i = 0; i < 60; i++) {
      core.ball.position = const Vec2(1, 8);
      core.update(GameConfig.fixedDt);
    }
    expect(
      (chaser.position - core.ball.position).length,
      lessThan(before - 0.5),
    );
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
      'portal opens, and the climb goes on at home', () {
    // The chase is hard, not hopeless: a bot that jumps when a wizard is
    // on it holds out now and then, and always well beyond a ball that
    // waits.
    GameSession? won;
    for (var seed = 0; seed < 20 && won == null; seed++) {
      final core = inStadium(seed: seed);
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
    expect(portal.destination, WorldId.home);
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
      ..portalsEnabled = true;
    expect(again.restore(core.snapshot()!), isTrue);
    expect(again.chaseWon, isTrue);
    expect(again.portal, isNotNull);
    // Through the portal the screen stands up again, and the climb starts
    // from the hill with the score it had.
    final score = core.score;
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -3));
    core.ball.position = Vec2(portal.x, portal.y - 1);
    core.ball.velocity = const Vec2(0, 8);
    core.update(GameConfig.warpTime + 0.3);
    core.resize(20);
    expect(core.world, WorldId.home);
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
      ..portalsEnabled = true;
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
      ..portalsEnabled = true;
    core.reset();
    expect(core.chaseLeft, isNull);
    expect(core.chasers, isEmpty);
    for (final world in WorldId.values) {
      expect(world.chases, world == WorldId.stadium, reason: world.name);
    }
  });
}
