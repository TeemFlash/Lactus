import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';
import 'package:hoop_flick/game_core/shot_score.dart';

import 'input_widget_test.dart' show bootGame;
import 'island_helpers.dart';

void main() {
  late GameSession game;

  setUp(() {
    game = GameSession(seed: 17)
      ..resize(20)
      ..strayPortalChance = 0;
  });

  /// Hops onto the next island and lets the camera catch up.
  void land() {
    jumpToNext(game);
    expect(game.state, GameState.idle);
    game.update(GameConfig.cameraTime + 0.05);
  }

  /// Throws the ball sideways through the middle of the open portal.
  void flyIntoPortal() {
    final portal = game.portal!;
    final side = portal.x > GameConfig.worldWidth / 2 ? -1.0 : 1.0;
    game.beginAim(const Vec2.zero());
    game.releaseAim(const Vec2(0, -3));
    game.ball.position = Vec2(portal.x - side * 1.5, portal.y);
    game.ball.velocity = Vec2(side * 20, 0);
    for (var i = 0; i < 20 && game.state == GameState.flying; i++) {
      game.update(GameConfig.fixedDt);
    }
    expect(game.state, GameState.warping);
  }

  /// Rides a portal to [world] and waits until the ball can be thrown.
  void rideTo(WorldId world) {
    game.openPortal(destination: world);
    flyIntoPortal();
    game.update(GameConfig.warpTime + 0.1);
    expect(game.state, GameState.idle);
    expect(game.world, world);
  }

  /// Drops the ball onto the next island from just above it, moving
  /// sideways at [speed] towards the middle of the screen, starting
  /// [from] half widths off its centre on the side it comes from.
  ({Island island, double side}) dropOnNext(double speed, {double from = 0.5}) {
    final island = game.nextIsland!;
    final side = island.x < GameConfig.worldWidth / 2 ? 1.0 : -1.0;
    game.beginAim(const Vec2.zero());
    game.releaseAim(const Vec2(0, -3));
    game.ball.position = Vec2(
      island.x - side * from * island.halfWidth,
      island.top + GameConfig.ballRadius + 0.3,
    );
    game.ball.velocity = Vec2(side * speed, -2);
    for (var i = 0; i < 120 && game.state == GameState.flying; i++) {
      game.update(GameConfig.fixedDt);
    }
    expect(game.state, GameState.idle);
    expect(game.standing, same(island));
    return (island: island, side: side);
  }

  /// A drag that throws the ball through [point] while it is still rising,
  /// so it cannot come down on an island first.
  Vec2? dragThrough(GameSession core, Vec2 point) {
    final from = core.launchOrigin;
    for (var t = 0.1; t < 1.2; t += 0.005) {
      final vx = (point.x - from.x) / t;
      final vy = (point.y - from.y) / t + GameConfig.gravity * t / 2;
      if (vy - GameConfig.gravity * t < 0.5) continue;
      final velocity = Vec2(vx, vy);
      if (velocity.length > GameConfig.vMax * 0.98) continue;
      return velocity * (-GameConfig.maxDrag / GameConfig.vMax);
    }
    return null;
  }

  test('portals stay closed unless the round allows them', () {
    for (var i = 0; i < 12; i++) {
      land();
      expect(game.portal, isNull);
    }
    expect(game.world, WorldId.home);
  });

  /// Climbs to the end of the current world's road; in the Wizard Stadium,
  /// waits for the portal with the wizards held off at the far side.
  void climbToEnd(GameSession core) {
    if (core.world.chases) {
      while (!core.chaseWon) {
        for (final chaser in core.chasers) {
          chaser
            ..position = const Vec2(0.5, 9)
            ..mode = ChaserMode.resting
            ..since = core.simulationTime;
        }
        core.update(0.05);
      }
      return;
    }
    var hops = 0;
    while (core.nextIsland != null) {
      expect(hops++, lessThan(GameConfig.islandsPerWorld + 4));
      jumpToNext(core);
      expect(core.state, GameState.idle);
      core.update(GameConfig.cameraTime + 0.05);
    }
  }

  test('each world is a road that ends at a portal above its last island', () {
    game.portalsEnabled = true;
    game.reset();
    expect(game.islandsLeft, GameConfig.islandsPerWorld);
    climbToEnd(game);
    final end = game.standing!;
    expect(end.end, isTrue);
    // No more islands: the only way on is the portal.
    expect(game.islands.where((island) => island.top > end.top), isEmpty);
    expect(game.islandsLeft, 0);
    final portal = game.portal!;
    expect(portal.destination, isNot(WorldId.home));
    expect(portal.closesAt, isNull);
    expect(portal.x, end.x);
    expect(portal.y, closeTo(end.top + GameConfig.endPortalRise, 1e-9));
    expect(end.cracked, isFalse, reason: 'the end of a road never crumbles');
  });

  test('the portals lead from world to world at random', () {
    game.portalsEnabled = true;
    game.reset();
    const rides = 8;
    final order = <WorldId>[WorldId.home];
    for (var ride = 0; ride < rides; ride++) {
      climbToEnd(game);
      final portal = game.portal!;
      final drag = dragThrough(game, Vec2(portal.x, portal.y));
      expect(drag, isNotNull, reason: 'the portal is in reach');
      game.beginAim(const Vec2.zero());
      game.releaseAim(drag!);
      settle(game);
      expect(game.state, GameState.warping);
      game.update(GameConfig.warpTime + 0.1);
      expect(game.state, GameState.idle);
      order.add(game.world);
      // A new road starts above the island the ball came out on; in the
      // stadium the chase begins instead of a count of islands.
      if (game.world.chases) {
        expect(game.nextIsland, isNull);
        expect(game.islandsLeft, isNull);
        expect(game.chaseLeft, closeTo(GameConfig.chaseTime, 0.5));
      } else {
        expect(game.nextIsland, isNotNull);
        expect(game.islandsLeft, lessThan(GameConfig.islandsPerWorld + 1));
      }
    }
    // Never the world it is in, nor straight back to the last one.
    for (var i = 1; i < order.length; i++) {
      expect(order[i], isNot(order[i - 1]));
      if (i > 1) expect(order[i], isNot(order[i - 2]));
    }
    expect(game.worldVisits, rides);
    // Every world comes first in some round.
    final first = <WorldId>{};
    for (var seed = 0; seed < 60; seed++) {
      final core = GameSession(seed: seed)..resize(20);
      first.add(core.openPortal().destination);
    }
    expect(first, WorldId.values.skip(1).toSet());
  });

  test(
    'a portal ride moves the round to another world and keeps the score',
    () {
      game.portalsEnabled = true;
      land();
      final from = game.standing!;
      final origin = game.launchOrigin;
      final portal = game.openPortal(destination: WorldId.ice);
      expect(portal.destination, WorldId.ice);
      expect(portal.leadsHome, isFalse);
      final score = game.score;
      flyIntoPortal();
      expect(game.portal, isNull);
      expect(game.warpPortal, same(portal));
      expect(game.world, WorldId.home, reason: 'changes only once covered');
      game.update(GameConfig.warpTime * GameConfig.warpSwitch + 0.02);
      expect(game.state, GameState.warping);
      expect(game.world, WorldId.ice);
      expect(game.warpFrom, WorldId.home);
      expect(game.worldVisits, 1);
      expect(game.score, score);
      // The far side of the portal opens over the island the ball flew from.
      expect(game.standing, same(from));
      expect(game.ball.position, origin);
      game.update(GameConfig.warpTime);
      expect(game.state, GameState.idle);
      expect(game.warpPortal, isNull);
      expect(game.beginAim(const Vec2.zero()), isTrue);
      game.cancelAim();
    },
  );

  test('away from home every landing scores double', () {
    land();
    rideTo(WorldId.moon);
    for (var hop = 0; hop < 4; hop++) {
      final before = game.score;
      final streak = game.scoring.perfectStreak;
      land();
      final award = game.lastAward!;
      expect(award.multiplier, WorldId.moon.scoreMultiplier);
      final single = ShotScore()..perfectStreak = streak;
      final plain = single
          .land(perfect: award.perfect, wallBounces: award.bounce ? 1 : 0)
          .points;
      expect(award.points, plain * 2);
      expect(game.score, before + award.points);
    }
  });

  test('on Ice Peak a landing ball slides on until it stops', () {
    land();
    rideTo(WorldId.ice);
    final drop = dropOnNext(2.5, from: 0.6);
    expect(game.rolling, isTrue);
    expect(game.rollSpeed.sign, drop.side);
    expect(game.rollSpeed.abs(), closeTo(2.5 * GameConfig.iceKeep, 0.05));
    final landedX = game.ball.position.x;
    var ticks = 0;
    while (game.rolling) {
      game.update(GameConfig.fixedDt);
      expect(ticks++, lessThan(600));
    }
    expect(game.state, GameState.idle);
    expect(game.standing, same(drop.island));
    final travel = (game.ball.position.x - landedX) * drop.side;
    // v² / 2a, give or take a tick.
    final expected =
        math.pow(2.5 * GameConfig.iceKeep, 2) / (2 * GameConfig.iceFriction);
    expect(travel, closeTo(expected, 0.03));
    expect(game.launchOrigin, game.ball.position);
  });

  test('at home a landing ball rolls on a little, much less than on ice', () {
    land();
    final drop = dropOnNext(2.5, from: 0.6);
    expect(game.rolling, isTrue);
    expect(game.rollSpeed.sign, drop.side);
    expect(game.rollSpeed.abs(), closeTo(2.5 * GameConfig.rollKeep, 0.05));
    final landedX = game.ball.position.x;
    while (game.rolling) {
      game.update(GameConfig.fixedDt);
    }
    expect(game.state, GameState.idle);
    expect(game.standing, same(drop.island));
    final travel = (game.ball.position.x - landedX) * drop.side;
    final expected =
        math.pow(2.5 * GameConfig.rollKeep, 2) / (2 * GameConfig.rollFriction);
    expect(travel, closeTo(expected, 0.03));
    expect(travel, lessThan(0.2));
  });

  test('a ball that slides off the edge of its island falls', () {
    land();
    rideTo(WorldId.ice);
    final drop = dropOnNext(6, from: 0);
    expect(game.rolling, isTrue);
    var ticks = 0;
    while (game.state == GameState.idle) {
      game.update(GameConfig.fixedDt);
      expect(ticks++, lessThan(600));
    }
    expect(game.state, GameState.flying);
    expect(game.rolling, isFalse);
    expect(
      (game.ball.position.x - drop.island.x).abs(),
      greaterThan(drop.island.halfWidth),
    );
    expect(game.ball.velocity.x.sign, drop.side);
  });

  test('a sliding ball can be aimed and is thrown from where it got to', () {
    land();
    rideTo(WorldId.ice);
    final drop = dropOnNext(2.5, from: 0.6);
    expect(game.beginAim(const Vec2.zero()), isTrue);
    game.moveAim(const Vec2(0, -2));
    final before = game.launchOrigin;
    final preview = game.previewTrajectory();
    for (var i = 0; i < 6; i++) {
      game.update(GameConfig.fixedDt);
    }
    expect(game.state, GameState.aiming);
    expect((game.launchOrigin.x - before.x) * drop.side, greaterThan(0));
    // The dotted arc follows the ball.
    expect(game.previewTrajectory().first.x, isNot(preview.first.x));
    final origin = game.launchOrigin;
    expect(game.releaseAim(const Vec2(0, -2)), isTrue);
    expect(game.state, GameState.flying);
    expect(game.rolling, isFalse);
    expect(game.ball.position, origin);
  });

  test('on the Moon a throw flies higher and hangs in the air longer', () {
    ({double apex, double time}) throwUp(GameSession core) {
      core.islands.clear();
      core.beginAim(const Vec2.zero());
      core.releaseAim(const Vec2(0, -GameConfig.maxDrag));
      final start = core.ball.position.y;
      var apex = start;
      var ticks = 0;
      while (core.state == GameState.flying && core.ball.position.y >= start) {
        core.update(GameConfig.fixedDt);
        apex = math.max(apex, core.ball.position.y);
        ticks++;
      }
      return (apex: apex - start, time: ticks * GameConfig.fixedDt);
    }

    land();
    final earth = throwUp(
      GameSession(seed: 17)
        ..resize(20)
        ..update(0),
    );
    rideTo(WorldId.moon);
    expect(
      game.gravity,
      closeTo(GameConfig.gravity * WorldId.moon.gravityScale, 1e-9),
    );
    final moon = throwUp(game);
    expect(moon.apex / earth.apex, closeTo(WorldId.moon.reachScale, 0.03));
    expect(
      moon.time / earth.time,
      closeTo(WorldId.moon.speedScale / WorldId.moon.gravityScale, 0.03),
    );
  });

  test('islands of the Moon stay within reach of a full throw', () {
    for (var seed = 1; seed <= 20; seed++) {
      game = GameSession(seed: seed)..resize(20);
      land();
      rideTo(WorldId.moon);
      for (var hop = 0; hop < 15; hop++) {
        land();
        expect(game.world, WorldId.moon, reason: 'seed $seed');
      }
    }
  });

  test('lava rises only in the Ember Lands, from just below the screen', () {
    land();
    expect(game.lavaTop, isNull, reason: 'none at home');
    rideTo(WorldId.ice);
    expect(game.lavaTop, isNull, reason: 'none on Ice Peak');
    rideTo(WorldId.moon);
    expect(game.lavaTop, isNull, reason: 'none on the Moon');
    game.openPortal(destination: WorldId.fire);
    flyIntoPortal();
    game.update(GameConfig.warpTime * GameConfig.warpSwitch + 0.02);
    expect(game.state, GameState.warping);
    expect(game.world, WorldId.fire);
    final start = game.lavaTop!;
    expect(start, closeTo(game.cameraBottom - GameConfig.lavaLag, 1e-9));
    // It waits while the portal closes behind the ball.
    game.update(GameConfig.warpTime * 0.2);
    expect(game.state, GameState.warping);
    expect(game.lavaTop, start);
    game.update(GameConfig.warpTime);
    expect(game.state, GameState.idle);
    final before = game.lavaTop!;
    game.update(1);
    final rise = game.lavaTop! - before;
    expect(
      rise,
      inInclusiveRange(GameConfig.lavaSpeed, GameConfig.lavaSpeed + 0.05),
    );
    expect(game.lavaSpeed, lessThanOrEqualTo(GameConfig.lavaSpeedMax));
  });

  test('lava that reaches a ball standing still ends the round', () {
    land();
    rideTo(WorldId.fire);
    final bottom = game.ball.position.y - GameConfig.ballRadius;
    game.beginAim(const Vec2.zero());
    expect(game.state, GameState.aiming);
    var waited = 0.0;
    while (game.state != GameState.gameOver) {
      game.update(0.05);
      waited += 0.05;
      expect(waited, lessThan(30));
    }
    // The island crumbled into the lava first, or the lava reached the
    // ball where it stood.
    expect(game.lavaTop!, greaterThanOrEqualTo(bottom - 2.5));
    // Once the round is over the lava stops where it is.
    final lava = game.lavaTop;
    game.update(1);
    expect(game.lavaTop, lava);
  });

  test('lava keeps up with the climb and every landing scores triple', () {
    land();
    rideTo(WorldId.fire);
    for (var hop = 0; hop < 6; hop++) {
      final before = game.score;
      final streak = game.scoring.perfectStreak;
      land();
      final award = game.lastAward!;
      expect(award.multiplier, 3);
      final single = ShotScore()..perfectStreak = streak;
      final plain = single
          .land(perfect: award.perfect, wallBounces: award.bounce ? 1 : 0)
          .points;
      expect(award.points, plain * 3);
      expect(game.score, before + award.points);
      // Never further than its lag below the screen, never up to the ball.
      final lava = game.lavaTop!;
      expect(
        lava,
        greaterThanOrEqualTo(game.cameraBottom - GameConfig.lavaLag - 1e-9),
      );
      expect(lava, lessThan(game.standing!.top), reason: 'hop $hop');
    }
  });

  test('leaving the Ember Lands or starting again drains the lava', () {
    land();
    rideTo(WorldId.fire);
    expect(game.lavaTop, isNotNull);
    rideTo(WorldId.home);
    expect(game.lavaTop, isNull);
    rideTo(WorldId.fire);
    expect(game.lavaTop, isNotNull);
    game.reset();
    expect(game.lavaTop, isNull);
    expect(game.world, WorldId.home);
  });

  test('the portal at the end of a road stays open until it is used', () {
    game.portalsEnabled = true;
    game.reset();
    climbToEnd(game);
    final portal = game.portal;
    // A little hop on the spot.
    game.beginAim(const Vec2.zero());
    game.releaseAim(const Vec2(0.1, -0.6));
    settle(game);
    game.update(1);
    expect(game.portal, same(portal));
  });

  test('a new round starts at home with its own gravity', () {
    game.portalsEnabled = true;
    land();
    rideTo(WorldId.moon);
    expect(game.gravity, lessThan(GameConfig.gravity));
    game.reset();
    expect(game.world, WorldId.home);
    expect(game.worldVisits, 0);
    expect(game.gravity, GameConfig.gravity);
    expect(game.maxLaunchSpeed, GameConfig.vMax);
    expect(game.score, 0);
    expect(game.standing, isNull);
    expect(game.rolling, isFalse);
  });

  test('a fast ball cannot skip through the ring between ticks', () {
    game.portalsEnabled = true;
    land();
    final portal = game.openPortal();
    game.beginAim(const Vec2.zero());
    game.releaseAim(const Vec2(0, -3));
    game.ball.position = Vec2(portal.x, portal.y - 2.5);
    game.ball.velocity = const Vec2(0, 500);
    game.update(GameConfig.fixedDt);
    expect(game.state, GameState.warping);
  });

  test('now and then a stray portal opens beside the ball and closes', () {
    var landings = 0;
    var opened = 0;
    for (var seed = 1; seed <= 60; seed++) {
      final core = GameSession(seed: seed)
        ..resize(20)
        ..portalsEnabled = true;
      core.reset();
      expect(core.strayPortalChance, GameConfig.strayPortalChance);
      for (var hop = 0; hop < 8; hop++) {
        jumpToNext(core);
        landings++;
        final stray = core.strayPortal;
        if (stray == null) continue;
        opened++;
        expect(stray.destination, isNot(core.world));
        core.update(GameConfig.strayPortalTime + 0.1);
        expect(core.strayPortal, isNull, reason: 'it closes');
        expect(core.state, isNot(GameState.warping));
        break;
      }
    }
    expect(opened / landings, inInclusiveRange(0.02, 0.09));
  });

  test('a stray portal hangs near the ball, in reach and clear of rock', () {
    var checked = 0;
    for (final world in WorldId.values.where((world) => !world.wide)) {
      for (var seed = 1; seed <= 12; seed++) {
        final core = GameSession(seed: seed)
          ..resize(20)
          ..reset(world: world);
        jumpToNext(core);
        final stray = core.openStrayPortal();
        if (stray == null) continue;
        checked++;
        final at = Vec2(stray.x, stray.y);
        expect((at - core.ball.position).length, inInclusiveRange(2.0, 2.8));
        expect(stray.x, inInclusiveRange(1, GameConfig.worldWidth - 1));
        // Straight at it, with the drop on the way made up for.
        final off = at - core.ball.position;
        final speed = core.launchSpeed * 0.9;
        final time = off.length / speed;
        final velocity = off * (1 / time) + Vec2(0, core.gravity * time / 2);
        final drag = velocity * (-GameConfig.maxDrag / core.launchSpeed);
        core.beginAim(const Vec2.zero());
        core.releaseAim(drag);
        settle(core, limit: 240);
        expect(core.state, GameState.warping, reason: '$world $seed');
        core.update(GameConfig.warpTime + 0.1);
        expect(core.world, stray.destination);
        expect(core.strayPortal, isNull);
      }
    }
    expect(checked, greaterThan(40));
  });

  test('a stray portal leaves the hop to the next island free', () {
    var hijacked = 0;
    for (var seed = 1; seed <= 40; seed++) {
      final core = GameSession(seed: seed)
        ..resize(20)
        ..strayPortalChance = 0;
      jumpToNext(core);
      if (core.openStrayPortal() == null) continue;
      jumpToNext(core);
      if (core.state == GameState.warping) hijacked++;
    }
    expect(hijacked, lessThan(5));
  });

  test('a round lost in a world starts again in the same world', () {
    for (final world in WorldId.values) {
      game.portalsEnabled = true;
      game.reset(world: world);
      expect(game.world, world);
      expect(game.state, GameState.idle);
      expect(game.score, 0);
      expect(game.lavaTop, world.risingLava ? isNotNull : isNull);
      if (world.wide) {
        expect(game.chasers, hasLength(GameConfig.chasers));
        expect(game.looseBalls, isNotEmpty);
        expect(game.ball.position.x, GameConfig.arenaWidth / 2);
      } else {
        expect(game.chasers, isEmpty);
        for (var hop = 0; hop < 3; hop++) {
          land();
        }
        expect(game.score, greaterThanOrEqualTo(3 * world.scoreMultiplier));
      }
    }
  });

  testWidgets('after a fall a drag tries again in the same world', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    final core = game.core;
    core.reset(world: WorldId.ice);
    await tester.pump(const Duration(milliseconds: 16));
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -3));
    core.ball.position = const Vec2(5, -20);
    core.ball.velocity = const Vec2(0, -5);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(core.state, GameState.gameOver);
    final drag = await tester.startGesture(const Offset(180, 500));
    await tester.pump(const Duration(milliseconds: 16));
    expect(core.world, WorldId.ice);
    expect(core.state, GameState.aiming);
    await drag.cancel();
    await tester.pump(const Duration(milliseconds: 16));
    // Pause and restart keep it too; the main menu leads back to the start.
    await tester.tap(find.byKey(const Key('pause-game')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('restart-game')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(core.world, WorldId.ice);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a stray portal is drawn, hinted at and can be ridden', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    final core = game.core;
    core
      ..seed = 7
      ..reset();
    jumpToNext(core);
    final stray = core.openStrayPortal(destination: WorldId.moon)!;
    for (var frame = 0; frame < 70; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('Рядом открылся портал, успей прыгнуть!'), findsOneWidget);
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -3));
    core.ball.position = Vec2(stray.x, stray.y - 0.3);
    core.ball.velocity = const Vec2(0, 5);
    for (var frame = 0; frame < 90; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(core.world, WorldId.moon);
    expect(tester.takeException(), isNull);
  });

  testWidgets('portal rides draw every world with its title and badge', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    await tester.runAsync(game.loadBackdrops);
    final core = game.core;
    expect(core.portalsEnabled, isTrue, reason: 'classic rounds open portals');
    // One layout every time.
    core
      ..seed = 7
      ..reset();

    Future<void> ride(WorldId to) async {
      final portal = core.openPortal(destination: to);
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      core.beginAim(const Vec2.zero());
      core.releaseAim(const Vec2(0, -3));
      core.ball.position = Vec2(portal.x, portal.y - 0.3);
      core.ball.velocity = const Vec2(0, 12);
      for (var frame = 0; frame < 120; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(core.world, to);
      expect(core.state, GameState.idle);
      expect(find.byKey(const Key('world-banner')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await ride(WorldId.ice);
    expect(find.text('ЛЕДЯНОЙ ПИК'), findsOneWidget, reason: 'the title');
    expect(find.text('Очки ×2 · лёд скользкий'), findsOneWidget);
    expect(find.text('ЛЕДЯНОЙ ПИК  ×2'), findsOneWidget, reason: 'the badge');
    await ride(WorldId.moon);
    expect(find.text('Очки ×2 · слабая гравитация'), findsOneWidget);
    expect(find.byKey(const Key('world-badge')), findsOneWidget);
    expect(find.text('ЛУНА  ×2'), findsOneWidget);
    // A few seconds on the Moon: the Earth turns and nothing breaks.
    for (var frame = 0; frame < 90; frame++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(tester.takeException(), isNull);
    await ride(WorldId.fire);
    expect(find.text('ОГНЕННЫЕ ЗЕМЛИ'), findsOneWidget);
    expect(find.text('Очки ×3 · снизу поднимается лава'), findsOneWidget);
    expect(find.text('ОГНЕННЫЕ ЗЕМЛИ  ×3'), findsOneWidget);
    expect(core.lavaTop, isNotNull);
    // Wait until the lava shows on screen: the hint warns about it.
    for (var frame = 0; frame < 120 && !game.lavaWarning; frame++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(game.lavaWarning, isTrue);
    expect(find.text('Лава поднимается, прыгай выше!'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await ride(WorldId.home);
    expect(find.text('СНОВА ДОМА!'), findsOneWidget);
    expect(find.byKey(const Key('world-badge')), findsNothing);
    expect(core.lavaTop, isNull);
  });

  testWidgets('at the end of a road the hint points to the portal', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    final core = game.core;
    expect(find.text('Залети в портал: он ведёт на Ледяной пик'), findsNothing);
    while (core.nextIsland != null) {
      core.beginAim(const Vec2.zero());
      core.releaseAim(dragOnto(core, core.nextIsland!));
      for (
        var i = 0;
        i < 400 && (core.state == GameState.flying || core.rolling);
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(core.standing!.end, isTrue);
    core.openPortal(destination: WorldId.ice);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(
      find.text('Залети в портал: он ведёт на Ледяной пик'),
      findsOneWidget,
    );
  });
}
