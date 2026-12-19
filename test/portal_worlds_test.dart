import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'input_widget_test.dart' show bootGame;

void main() {
  late GameSession game;

  setUp(() {
    game = GameSession(seed: 17, portalRandom: math.Random(5))..resize(20);
  });

  void launch() {
    game.beginAim(const Vec2.zero());
    game.releaseAim(const Vec2(0, -3));
  }

  void scoreBasket() {
    launch();
    game.ball.position = game.activeHoop.position + const Vec2(0, 0.1);
    game.ball.velocity = const Vec2(0, -8);
    for (var i = 0; i < 30 && game.state == GameState.flying; i++) {
      game.update(GameConfig.fixedDt);
    }
    expect(game.state, GameState.caught);
    game.update(GameConfig.cameraTime + 0.05);
    expect(game.state, GameState.idle);
  }

  void flyIntoPortal() {
    final portal = game.portal!;
    launch();
    game.ball.position = Vec2(portal.x - 1.5, portal.y);
    game.ball.velocity = const Vec2(20, 0);
    for (var i = 0; i < 20 && game.state == GameState.flying; i++) {
      game.update(GameConfig.fixedDt);
    }
    expect(game.state, GameState.warping);
  }

  test('portals stay closed unless the round allows them', () {
    for (var i = 0; i < 12; i++) {
      scoreBasket();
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
    while (game.score < threshold) {
      expect(game.portal, isNull);
      scoreBasket();
    }
    final portal = game.portal!;
    expect(portal.destination, isNot(WorldId.home));
    // On screen, inside the walls and clear of the target hoop.
    expect(portal.x - portal.radius, greaterThan(0));
    expect(portal.x + portal.radius, lessThan(GameConfig.worldWidth));
    expect(portal.y, greaterThan(game.launchHoop.position.y + 1));
    expect(portal.y, lessThan(game.cameraBottom + 20));
    expect(
      (portal.x - game.activeHoop.position.x).abs(),
      greaterThanOrEqualTo(GameConfig.portalSideGap - 1e-9),
    );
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
    scoreBasket();
    final portal = game.openPortal(destination: WorldId.pixel);
    final score = game.score;
    flyIntoPortal();
    expect(game.portal, isNull);
    expect(game.warpPortal, same(portal));
    expect(game.world, WorldId.home, reason: 'switches when covered');
    game.update(GameConfig.warpTime * GameConfig.warpSwitch + 0.02);
    expect(game.world, WorldId.pixel);
    expect(game.state, GameState.warping);
    game.update(GameConfig.warpTime);
    expect(game.state, GameState.idle);
    expect(game.world, WorldId.pixel);
    expect(game.score, score);
    expect(game.worldVisits, 1);
    expect(
      game.ball.position.y,
      closeTo(game.launchHoop.position.y - GameConfig.ballSeatDepth, 1e-9),
    );
    expect(game.beginAim(const Vec2.zero()), isTrue);
  });

  test('only the original portal leads back home', () {
    game.portalsEnabled = true;
    scoreBasket();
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
      final away = director.pickDestination(WorldId.pixel);
      expect(away, isNot(WorldId.pixel));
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

  test('an unused portal closes after the next basket', () {
    game.portalsEnabled = true;
    scoreBasket();
    game.openPortal();
    game.portals.nextPortalScore = 1 << 20;
    scoreBasket();
    expect(game.portal, isNull);
  });

  test('a new round starts at home with no portal', () {
    game.portalsEnabled = true;
    scoreBasket();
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
    scoreBasket();
    final portal = game.openPortal();
    launch();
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
        WorldId.pixel,
        WorldId.rails,
        WorldId.comic,
        WorldId.home,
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
