import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'input_widget_test.dart' show bootGame;
import 'island_helpers.dart';

void main() {
  /// A fixed layout without portals, so a hop goes where it is aimed.
  Future<GameSession> fixedRound(
    WidgetTester tester,
    HoopFlickGame game,
  ) async {
    final core = game.core
      ..seed = 5
      ..portalsEnabled = false
      ..reset();
    await tester.pump(const Duration(milliseconds: 16));
    return core;
  }

  Future<void> flyUntilLanded(WidgetTester tester, GameSession core) async {
    for (var frame = 0; frame < 120; frame++) {
      if (core.state != GameState.flying) break;
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('a real drag flings the ball onto the next island', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    final core = await fixedRound(tester, game);
    expect(core.standing, isNull, reason: 'a round starts on the hill');
    final target = core.nextIsland!;
    final drag = dragOnto(core, target, roll: false);
    // 360 px across 10 world units; the screen's y axis points down.
    const pixelsPerUnit = 36.0;
    final gesture = await tester.startGesture(const Offset(180, 400));
    await gesture.moveBy(
      Offset(drag.x * pixelsPerUnit, -drag.y * pixelsPerUnit),
    );
    await tester.pump(const Duration(milliseconds: 16));
    expect(core.state, GameState.aiming);
    expect(core.previewTrajectory(), isNotEmpty);
    await gesture.up();
    expect(core.state, GameState.flying);
    await flyUntilLanded(tester, core);
    expect(core.state, GameState.idle);
    expect(core.standing, same(target));
    expect(core.landings, 1);
    expect(core.score, greaterThanOrEqualTo(1));
    expect(
      find.descendant(
        of: find.byKey(const Key('game-score')),
        matching: find.text('${core.score}'),
        matchRoot: true,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('island sprites are made once and freed when left behind', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    final core = await fixedRound(tester, game);
    // Only those that may be seen are painted.
    expect(game.islandSpriteCount, inInclusiveRange(1, core.islands.length));
    final firstIsland = core.islands.first;
    for (var hop = 0; hop < 12; hop++) {
      jumpToNext(core);
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Let the camera glide up after the last landing.
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(core.islands, isNot(contains(firstIsland)));
    expect(
      game.islandSpriteCount,
      inInclusiveRange(1, core.islands.length + 1),
    );

    // A portal ride redraws every island in the new world's style; the
    // sprites of the old style are freed.
    final portal = core.openPortal(destination: WorldId.moon);
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -3));
    core.ball.position = Vec2(portal.x, portal.y - 0.3);
    core.ball.velocity = const Vec2(0, 12);
    for (var frame = 0; frame < 120; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(core.world, WorldId.moon);
    expect(core.state, GameState.idle);
    expect(
      game.islandSpriteCount,
      inInclusiveRange(1, core.islands.length + 1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('home paints the Gemini sky over a separate ground layer', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    await tester.runAsync(game.loadBackdrops);
    final home = game.backdrop;
    expect(home, isNotNull);
    expect(home!.ground, isNotNull, reason: 'the hill the ball starts on');
    expect(home.image.width, 1080);
    expect(home.ground!.width, home.image.width);
    expect(game.skyBackdrop, isTrue, reason: 'the islands background');
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
  });
}
