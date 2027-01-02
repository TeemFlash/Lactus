import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'island_helpers.dart';

void main() {
  const dt = GameConfig.fixedDt;

  /// A round in the Wizard Stadium with the ball on its first island.
  GameSession round({int seed = 5, BallPower? power}) {
    final core = GameSession(seed: seed)
      ..power = power
      ..resize(20)
      ..portalsEnabled = true
      ..strayPortalChance = 0
      ..reset(world: WorldId.stadium);
    jumpToNext(core);
    return core;
  }

  /// Plays on until [done], and returns how long that took.
  double until(GameSession core, bool Function() done, {double limit = 20}) {
    final from = core.simulationTime;
    while (!done()) {
      core.update(dt);
      expect(core.simulationTime - from, lessThan(limit));
    }
    return core.simulationTime - from;
  }

  bool aiming(GameSession core) =>
      core.hunt!.hunters.any((h) => h.mode == HunterMode.aiming);

  test('three wizards circle the ball and keep near it', () {
    final core = round();
    expect(core.hunt!.hunters, hasLength(3));
    for (var hop = 0; hop < 6; hop++) {
      jumpToNext(core);
      core.update(1);
      expect(core.state, GameState.idle);
      for (final hunter in core.hunt!.hunters) {
        final away = (hunter.position - core.ball.position).length;
        expect(away, lessThan(9));
      }
    }
  });

  test('a ball that stays is caught, but only after a long warning', () {
    for (var seed = 1; seed < 20; seed++) {
      final core = round(seed: seed);
      until(core, () => aiming(core));
      final warned = until(core, () => core.state == GameState.gameOver);
      expect(warned, greaterThan(GameConfig.huntAimStart - 0.1));
      expect(core.hunt!.catcher, isNotNull);
      final from = core.ball.position;
      core.update(1);
      expect(core.ball.position.y, greaterThan(from.y), reason: 'carried off');
      expect(core.state, GameState.gameOver);
    }
  });

  test('a ball that jumps on in time gets away', () {
    var away = 0;
    for (var seed = 1; seed < 20; seed++) {
      final core = round(seed: seed);
      until(core, () => aiming(core));
      core.update(0.5);
      jumpToNext(core);
      if (core.state != GameState.gameOver) away++;
    }
    expect(away, greaterThan(17));
  });

  test('a player who takes two seconds for a throw, and is quicker only when '
      'warned, gets to the end of the road', () {
    var through = 0;
    for (var seed = 1; seed <= 20; seed++) {
      final core = round(seed: seed);
      while (core.nextIsland != null && core.state == GameState.idle) {
        // Nor does anyone wait on an island that gives way.
        final wait = core.standing!.cracked ? 0.5 : 2.0;
        for (var t = 0.0; t < wait && !aiming(core); t += dt) {
          core.update(dt);
        }
        if (aiming(core)) core.update(0.7);
        if (core.state == GameState.idle) jumpToNext(core);
      }
      if (core.standing?.end ?? false) through++;
    }
    expect(through, greaterThan(17));
  });

  test('the ball is let be on the grass and at the end of the road', () {
    final core = GameSession(seed: 5)
      ..resize(20)
      ..portalsEnabled = true
      ..strayPortalChance = 0
      ..reset(world: WorldId.stadium);
    core.update(20);
    expect(core.state, GameState.idle);
    while (core.nextIsland != null) {
      jumpToNext(core);
    }
    expect(core.standing!.end, isTrue);
    core.update(20);
    expect(core.state, GameState.idle);
  });

  test('the retro ball winds a catch back, and they leave it in peace for a '
      'while', () {
    final core = round(power: BallPower.retro);
    until(core, () => core.rewindSince > 0);
    expect(core.state, GameState.idle);
    expect(core.hunt!.catcher, isNull);
    expect(core.hunt!.diveComing, isFalse);
    core.update(GameConfig.huntFirst - 0.2);
    expect(core.hunt!.diveComing, isFalse);
  });

  test('they stay behind in the stadium', () {
    final core = round();
    final portal = core.openPortal(destination: WorldId.ice);
    core
      ..beginAim(const Vec2.zero())
      ..releaseAim(const Vec2(0, -1));
    core.ball
      ..position = Vec2(portal.x, portal.y - 0.4)
      ..velocity = const Vec2(0, 5);
    core.update(GameConfig.warpTime + 0.3);
    expect(core.world, WorldId.ice);
    expect(core.hunt, isNull);
  });
}
