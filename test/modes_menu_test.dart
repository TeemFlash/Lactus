import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';
import 'package:hoop_flick/main.dart' as app;

import 'island_helpers.dart';

void main() {
  Future<(HoopFlickGame, PlayerProfile)> boot(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      tester.view.reset();
    });
    final profile = PlayerProfile();
    await profile.setSoundEnabled(false);
    await profile.setVibrationEnabled(false);
    await tester.pumpWidget(
      app.HoopFlickApp(debugInput: false, profile: profile),
    );
    final game = tester
        .state<GameWidgetState<HoopFlickGame>>(
          find.byType(GameWidget<HoopFlickGame>),
        )
        .currentGame;
    await tester.runAsync(() async => game.toBeLoaded());
    game.core
      ..caveStart = false
      ..strayPortalChance = 0;
    await tester.pump();
    return (game, profile);
  }

  Future<void> pick(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(const Key('open-modes')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(Key(key)), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('every tile of the main menu is in sight on short screens', (
    tester,
  ) async {
    await boot(tester);
    for (final size in const [Size(320, 568), Size(360, 640), Size(360, 740)]) {
      tester.view.physicalSize = size;
      await tester.pump();
      expect(
        tester.getRect(find.byKey(const Key('open-challenges'))).bottom,
        lessThanOrEqualTo(size.height),
        reason: '$size',
      );
    }
  });

  testWidgets('a sprint picked in the menu runs out and keeps its own '
      'record', (tester) async {
    final (game, profile) = await boot(tester);
    await pick(tester, 'mode-sprint');
    final core = game.core;
    expect(core.mode, GameMode.sprint);
    expect(core.state, GameState.idle);
    expect(find.byKey(const Key('mode-count')), findsOneWidget);
    // The clock starts with the first throw.
    core.beginAim(const Vec2.zero());
    core.releaseAim(dragOnto(core, core.nextIsland!));
    for (var i = 0; i < 1500 && core.state != GameState.gameOver; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(core.state, GameState.gameOver);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('game-over-mode')), findsOneWidget);
    expect(core.score, greaterThan(0));
    expect(profile.modeBest('sprint'), core.score);
    expect(profile.bestScore, 0);
  });

  testWidgets('any dimension can be picked, down to the last', (tester) async {
    final (game, _) = await boot(tester);
    await pick(tester, 'world-sun');
    expect(game.core.mode, GameMode.single);
    expect(game.core.world, WorldId.sun);
    expect(tester.takeException(), isNull);
  });
}
