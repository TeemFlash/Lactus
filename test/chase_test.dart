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
    expect(core.world, WorldId.stadium);
    expect(core.state, GameState.idle);
    return core;
  }

  test('a wizard is after the ball while it aims; only its dive catches', () {
    final chaser = Chaser(index: 0, position: const Vec2.zero(), phase: 0);
    Map<ChaserMode, bool> each(bool Function(Chaser) test) => {
      for (final mode in ChaserMode.values) mode: test(chaser..mode = mode),
    };
    expect(each((c) => c.dangerous), {
      ChaserMode.circling: false,
      ChaserMode.aiming: true,
      ChaserMode.diving: true,
      ChaserMode.leaving: false,
    });
    expect(each((c) => c.catches), {
      ChaserMode.circling: false,
      ChaserMode.aiming: false,
      ChaserMode.diving: true,
      ChaserMode.leaving: false,
    });
  });

  test('a wizard that starts to aim right beside the ball only warns', () {
    final core = inStadium();
    // Every wizard sits on the ball when the first one begins to aim.
    while (!core.diveComing) {
      for (final chaser in core.chasers) {
        chaser
          ..position = core.ball.position
          ..velocity = const Vec2.zero();
      }
      core.update(GameConfig.fixedDt);
      expect(core.state, GameState.idle);
    }
    final aiming = core.chasers.singleWhere((c) => c.dangerous);
    // The whole aim is a warning: nobody catches the ball until the dive.
    while (aiming.mode == ChaserMode.aiming) {
      expect(core.state, GameState.idle, reason: 'caught while aiming');
      core.update(GameConfig.fixedDt);
    }
    // A ball that stays where it was is caught by the dive.
    while (core.state != GameState.gameOver) {
      core.update(GameConfig.fixedDt);
      expect(aiming.mode, ChaserMode.diving);
    }
    expect(core.catcher, aiming);
  });

  test('wizards fly in from both sides and the clock starts on arrival', () {
    final core = inStadium();
    expect(core.chasers.length, GameConfig.chasers);
    expect(core.chaseLeft, closeTo(GameConfig.chaseTime, 0.5));
    expect(core.chaseWon, isFalse);
    expect(core.islandsLeft, isNull, reason: 'no count of islands here');
    for (final chaser in core.chasers) {
      expect(
        chaser.position.x < 0 || chaser.position.x > GameConfig.worldWidth,
        isTrue,
        reason: 'it comes in from off the screen',
      );
      expect(chaser.mode, ChaserMode.circling);
    }
    // Nobody dives at once; then they circle on the screen round the ball.
    core.update(GameConfig.chaseFirst - 0.3);
    expect(core.diveComing, isFalse);
    expect(core.state, GameState.idle);
    for (final chaser in core.chasers) {
      expect(chaser.position.x, inInclusiveRange(0, GameConfig.worldWidth));
      expect((chaser.position - core.ball.position).length, lessThan(5));
    }
    // The clock runs with the game and stops while it is paused.
    final left = core.chaseLeft!;
    core.update(1);
    expect(core.chaseLeft, closeTo(left - 1, 1e-6));
  });

  test('a wizard aims at the ball on its broom, backs off and dives', () {
    final core = inStadium();
    while (!core.diveComing) {
      core.update(GameConfig.fixedDt);
    }
    final aiming = core.chasers.singleWhere((c) => c.dangerous);
    expect(aiming.mode, ChaserMode.aiming);
    expect((aiming.target - core.ball.position).length, lessThan(1e-9));
    // The spot rides along with the broom the ball stands on.
    final broom = core.standing!;
    expect(aiming.broom, broom);
    Vec2 onBroom() => aiming.target - Vec2(broom.x, broom.top);
    final mark = onBroom();
    final aimed = core.simulationTime;
    while (aiming.mode == ChaserMode.aiming) {
      core.update(GameConfig.fixedDt);
      expect((onBroom() - mark).length, lessThan(1e-9));
    }
    expect(core.simulationTime - aimed, closeTo(core.chaseAim, 0.02));
    // It dives from a run-up, straight at the spot at full speed.
    expect(aiming.mode, ChaserMode.diving);
    expect(
      (aiming.position - aiming.target).length,
      greaterThan(GameConfig.chaseRunUp - 0.1),
    );
    final from = aiming.position;
    core.update(GameConfig.fixedDt);
    final travelled = aiming.position - from;
    final way = aiming.target - from;
    expect(
      travelled.dot(way) / (travelled.length * way.length),
      closeTo(1, 0.01),
    );
    expect(
      travelled.length,
      closeTo(GameConfig.chaseDive * GameConfig.fixedDt, 1e-6),
    );
    // The ball stayed on its broom: the dive catches it.
    while (core.state != GameState.gameOver) {
      core.update(GameConfig.fixedDt);
      expect(aiming.mode, ChaserMode.diving);
    }
    expect(core.catcher, aiming);
  });

  test('a ball that jumps off the broom when the wizard aims gets away', () {
    final core = inStadium();
    while (!core.diveComing) {
      core.update(GameConfig.fixedDt);
    }
    final aiming = core.chasers.singleWhere((c) => c.dangerous);
    final broom = core.standing!;
    jumpToNext(core);
    expect(core.standing, isNot(broom));
    // The dive goes for the empty broom and on past it.
    while (aiming.mode != ChaserMode.circling) {
      core.update(GameConfig.fixedDt);
      expect(core.state, isNot(GameState.gameOver));
    }
    expect(aiming.broom, isNull);
  });

  test('a ball that waits around is caught, and the round is over', () {
    final core = inStadium();
    while (core.state != GameState.gameOver) {
      core.update(GameConfig.fixedDt);
      expect(core.simulationTime, lessThan(60));
    }
    final catcher = core.catcher!;
    expect(catcher.mode, ChaserMode.diving);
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
    expect(core.state, GameState.gameOver);
    expect(core.snapshot(), isNull);
    core.reset();
    expect(core.catcher, isNull);
    expect(core.chasers, isEmpty);
    expect(core.chaseLeft, isNull);
  });

  test('a ball that holds out wins: the wizards leave, a portal opens', () {
    final core = inStadium();
    final aim = core.chaseAim;
    expect(aim, closeTo(GameConfig.chaseAimStart, 0.05));
    final jumps = holdOut(core);
    expect(jumps, greaterThan(4));
    expect(core.chaseWon, isTrue);
    expect(core.chaseLeft, 0);
    expect(core.chaseAim, closeTo(GameConfig.chaseAimEnd, 1e-9));
    expect(core.diveComing, isFalse);
    final portal = core.portal!;
    expect(portal.destination, WorldId.home);
    for (final chaser in core.chasers) {
      expect(chaser.mode, ChaserMode.leaving);
    }
    core.update(3);
    expect(core.chasers, isEmpty, reason: 'they have flown off the screen');
    expect(core.state, GameState.idle);
    // The road never ended: the climb goes on, and the portal keeps up.
    expect(core.islands.where((island) => island.end), isEmpty);
    for (var hop = 0; hop < 8; hop++) {
      jumpToNext(core);
      core.update(GameConfig.cameraTime + 0.05);
    }
    expect(
      core.portal!.y,
      greaterThan(core.cameraBottom - GameConfig.portalRadius),
    );
  });

  test('a round saved in the chase carries on with the time it had left', () {
    final core = inStadium();
    holdOut(core, seconds: 8);
    core.update(0.1);
    final left = core.chaseLeft!;
    final save = core.snapshot()!;
    expect(save['chase'], left);
    final again = GameSession(seed: 17)
      ..resize(20)
      ..portalsEnabled = true;
    expect(again.restore(save), isTrue);
    expect(again.world, WorldId.stadium);
    expect(again.chaseLeft, closeTo(left, 1e-9));
    expect(again.chasers.length, GameConfig.chasers);
    // Saved once it was won, the portal opens again at once.
    holdOut(core);
    core.update(0.5);
    final won = GameSession(seed: 17)
      ..resize(20)
      ..portalsEnabled = true;
    expect(won.restore(core.snapshot()!), isTrue);
    expect(won.chaseWon, isTrue);
    expect(won.portal, isNotNull);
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
