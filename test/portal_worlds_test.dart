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
    game = GameSession(seed: 17, portalRandom: math.Random(5))..resize(20);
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

  test('a portal opens once the score reaches a random threshold', () {
    game.portalsEnabled = true;
    final threshold = game.portals.nextPortalScore;
    expect(
      threshold,
      inInclusiveRange(
        GameConfig.portalScoreGapMin,
        GameConfig.portalScoreGapMax,
      ),
    );
    var hops = 0;
    while (game.portal == null) {
      expect(hops++, lessThan(40));
      land();
      if (game.score < threshold) expect(game.portal, isNull);
    }
    expect(game.score, greaterThanOrEqualTo(threshold));
    final portal = game.portal!;
    final next = game.nextIsland!;
    final from = game.launchOrigin;
    // From home it leads away, to Ice Peak or the Moon.
    expect(portal.destination, isNot(WorldId.home));
    // On screen, inside the walls and above the island the ball stands on.
    expect(portal.x - portal.radius, greaterThan(0));
    expect(portal.x + portal.radius, lessThan(GameConfig.worldWidth));
    expect(portal.y - portal.radius, greaterThan(game.standingTop));
    expect(portal.y, lessThan(game.cameraBottom + game.worldHeight));
    // Off to the side of the next island, out of the way of a plain hop.
    expect(
      (portal.x - next.x).abs(),
      greaterThanOrEqualTo(GameConfig.portalSideGap - 1e-9),
    );
    final low = math.min(from.x, next.x);
    final high = math.max(from.x, next.x);
    expect(portal.x < low || portal.x > high, isTrue);
  });

  test('a portal that opens by itself takes a deliberate jump', () {
    for (var seed = 1; seed <= 60; seed++) {
      // Plain hops onto the next island (left, middle, right), then a throw
      // at the portal itself.
      for (final hop in <double?>[-0.7, 0, 0.7, null]) {
        final core = GameSession(seed: seed, portalRandom: math.Random(seed))
          ..resize(20)
          ..portalsEnabled = true;
        core.portals.nextPortalScore = 0;
        var hops = 0;
        while (core.portal == null) {
          expect(hops++, lessThan(20), reason: 'seed $seed');
          jumpToNext(core);
        }
        final portal = core.portal!;
        final where = 'seed $seed, ${hop ?? 'portal'}';
        if (hop != null) {
          final target = core.nextIsland!;
          core.beginAim(const Vec2.zero());
          core.releaseAim(dragOnto(core, target, offset: hop));
          settle(core);
          expect(core.state, GameState.idle, reason: where);
          expect(core.standing, same(target), reason: where);
          continue;
        }
        final drag = dragThrough(core, Vec2(portal.x, portal.y));
        expect(drag, isNotNull, reason: '$where: out of reach');
        core.beginAim(const Vec2.zero());
        core.releaseAim(drag!);
        settle(core);
        expect(core.state, GameState.warping, reason: where);
      }
    }
  });

  test('random thresholds differ between generators', () {
    final thresholds = {
      for (var seed = 0; seed < 20; seed++)
        PortalDirector(math.Random(seed)).nextPortalScore,
    };
    expect(thresholds.length, greaterThan(3));
  });

  test('a portal never leads to the world the ball is already in', () {
    final director = PortalDirector(math.Random(9));
    for (final world in WorldId.values) {
      final seen = <WorldId>{};
      for (var i = 0; i < 300; i++) {
        final destination = director.pickDestination(world);
        expect(destination, isNot(world));
        seen.add(destination);
      }
      expect(seen, WorldId.values.where((other) => other != world).toSet());
    }
  });

  test('away from home the way back turns up more often as portals open', () {
    final director = PortalDirector(math.Random(3));
    double homeShare(int opened) {
      var home = 0;
      for (var i = 0; i < 4000; i++) {
        director.arrived(0);
        for (var j = 0; j < opened; j++) {
          director.opened(0);
        }
        if (director.pickDestination(WorldId.moon).isHome) home++;
      }
      return home / 4000;
    }

    expect(homeShare(0), closeTo(GameConfig.homePortalChance, 0.03));
    expect(
      homeShare(2),
      closeTo(
        GameConfig.homePortalChance + 2 * GameConfig.homePortalChanceStep,
        0.03,
      ),
    );
    expect(homeShare(10), closeTo(GameConfig.homePortalChanceMax, 0.03));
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
      expect(game.portals.nextPortalScore, greaterThan(score));
      expect(game.beginAim(const Vec2.zero()), isTrue);
      game.cancelAim();
    },
  );

  test('only the home portal leads back home', () {
    land();
    rideTo(WorldId.moon);
    rideTo(WorldId.ice);
    expect(game.worldVisits, 2);
    final way = game.openPortal(destination: WorldId.home);
    expect(way.leadsHome, isTrue);
    flyIntoPortal();
    game.update(GameConfig.warpTime + 0.1);
    expect(game.world, WorldId.home);
    expect(game.warpFrom, WorldId.ice);
    expect(game.worldVisits, 3);
  });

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

  test('on ice a due portal waits until the slide stops', () {
    game.portalsEnabled = true;
    land();
    rideTo(WorldId.ice);
    game.portals.nextPortalScore = 0;
    dropOnNext(2.5, from: 0.6);
    expect(game.rolling, isTrue);
    expect(game.portal, isNull);
    while (game.rolling) {
      game.update(GameConfig.fixedDt);
    }
    expect(game.portal, isNotNull);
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
      game = GameSession(seed: seed, portalRandom: math.Random(seed))
        ..resize(20);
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
    expect(game.lavaTop!, greaterThanOrEqualTo(bottom));
    expect(game.lavaTop!, lessThan(bottom + 0.05));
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

  test('an unused portal closes after the next landing', () {
    game.portalsEnabled = true;
    land();
    game.openPortal();
    game.portals.nextPortalScore = 1 << 20;
    land();
    expect(game.portal, isNull);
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
    expect(game.portal, isNull);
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

  testWidgets('portal rides draw every world with its title and badge', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    await tester.runAsync(game.loadBackdrops);
    final core = game.core;
    expect(core.portalsEnabled, isTrue, reason: 'classic rounds open portals');

    Future<void> ride(WorldId to, String hint) async {
      final portal = core.openPortal(destination: to);
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.text(hint), findsOneWidget);
      core.beginAim(const Vec2.zero());
      core.releaseAim(const Vec2(0, -3));
      core.ball.position = Vec2(portal.x, portal.y - 1);
      core.ball.velocity = const Vec2(0, 12);
      for (var frame = 0; frame < 120; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(core.world, to);
      expect(core.state, GameState.idle);
      expect(find.byKey(const Key('world-banner')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await ride(WorldId.ice, 'Залети в портал: он ведёт на Ледяной пик');
    expect(find.text('ЛЕДЯНОЙ ПИК'), findsOneWidget, reason: 'the title');
    expect(find.text('Очки ×2 · лёд скользкий'), findsOneWidget);
    expect(find.text('ЛЕДЯНОЙ ПИК  ×2'), findsOneWidget, reason: 'the badge');
    await ride(WorldId.moon, 'Залети в портал: он ведёт на Луну');
    expect(find.text('Очки ×2 · слабая гравитация'), findsOneWidget);
    expect(find.byKey(const Key('world-badge')), findsOneWidget);
    expect(find.text('ЛУНА  ×2'), findsOneWidget);
    // A few seconds on the Moon: the Earth turns and nothing breaks.
    for (var frame = 0; frame < 90; frame++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(tester.takeException(), isNull);
    await ride(WorldId.fire, 'Залети в портал: он ведёт в Огненные земли');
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
    await ride(WorldId.home, 'Портал с домиком ведёт домой');
    expect(find.text('СНОВА ДОМА!'), findsOneWidget);
    expect(find.byKey(const Key('world-badge')), findsNothing);
    expect(core.lavaTop, isNull);
  });
}
