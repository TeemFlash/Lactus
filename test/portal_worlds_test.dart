import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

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

  test('flying through a portal warps to its world and keeps the score', () {
    game.portalsEnabled = true;
    land();
    final launchOrigin = game.launchOrigin;
    final portal = game.openPortal(destination: WorldId.rails);
    final score = game.score;
    flyIntoPortal();
    expect(game.portal, isNull);
    expect(game.warpPortal, same(portal));
    expect(game.world, WorldId.home, reason: 'switches when covered');
    game.update(GameConfig.warpTime * GameConfig.warpSwitch + 0.02);
    expect(game.world, WorldId.rails);
    expect(game.state, GameState.warping);
    game.update(GameConfig.warpTime);
    expect(game.state, GameState.idle);
    expect(game.world, WorldId.rails);
    expect(game.score, score);
    expect(game.worldVisits, 1);
    // Back on the island it jumped from, ready for the next hop.
    expect(game.ball.position, launchOrigin);
    expect(game.ball.position.y, game.standingTop + GameConfig.ballRadius);
    expect(game.beginAim(const Vec2.zero()), isTrue);
  });

  test('only the original portal leads back home', () {
    game.portalsEnabled = true;
    land();
    game.openPortal(destination: WorldId.comic);
    flyIntoPortal();
    game.update(GameConfig.warpTime + 0.1);
    expect(game.world, WorldId.comic);
    game.openPortal(destination: WorldId.rails);
    flyIntoPortal();
    game.update(GameConfig.warpTime + 0.1);
    expect(game.world, WorldId.rails);
    game.openPortal(destination: WorldId.home);
    expect(game.portal!.leadsHome, isTrue);
    flyIntoPortal();
    game.update(GameConfig.warpTime + 0.1);
    expect(game.world, WorldId.home);
  });

  test('destinations never repeat the current world; home only from away', () {
    final director = PortalDirector(math.Random(3));
    for (var i = 0; i < 200; i++) {
      expect(director.pickDestination(WorldId.home), isNot(WorldId.home));
      final away = director.pickDestination(WorldId.comic);
      expect(away, isNot(WorldId.comic));
      director.opened(i);
    }
    // Searching longer makes the way home show up.
    final picks = <WorldId>{};
    final searching = PortalDirector(math.Random(9));
    for (var i = 0; i < 40; i++) {
      picks.add(searching.pickDestination(WorldId.rails));
      searching.opened(i);
    }
    expect(picks, contains(WorldId.home));
  });

  test('an unused portal closes after the next landing', () {
    game.portalsEnabled = true;
    land();
    game.openPortal();
    game.portals.nextPortalScore = 1 << 20;
    land();
    expect(game.portal, isNull);
  });

  test('a new round starts at home with no portal', () {
    game.portalsEnabled = true;
    land();
    game.openPortal(destination: WorldId.rails);
    flyIntoPortal();
    game.update(GameConfig.warpTime + 0.1);
    expect(game.world, WorldId.rails);
    game.reset();
    expect(game.world, WorldId.home);
    expect(game.portal, isNull);
    expect(game.worldVisits, 0);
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

  testWidgets(
    'every world and transition renders, with a badge away from home',
    (tester) async {
      final game = await bootGame(tester, debugInput: false);
      final core = game.core;
      expect(
        core.portalsEnabled,
        isTrue,
        reason: 'classic rounds open portals',
      );
      expect(find.byKey(const Key('world-badge')), findsNothing);
      for (final world in [
        WorldId.rails,
        WorldId.comic,
        WorldId.home,
        WorldId.comic,
      ]) {
        core.openPortal(destination: world);
        await tester.pump(const Duration(milliseconds: 16));
        final portal = core.portal!;
        core.beginAim(const Vec2.zero());
        core.releaseAim(const Vec2(0, -3));
        core.ball.position = Vec2(portal.x, portal.y - 1);
        core.ball.velocity = const Vec2(0, 12);
        for (var frame = 0; frame < 120; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(core.world, world);
        expect(core.state, GameState.idle);
        expect(
          find.byKey(const Key('world-badge')),
          world.isHome ? findsNothing : findsOneWidget,
        );
        expect(find.byKey(const Key('world-banner')), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
