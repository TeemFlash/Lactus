import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';
import 'package:hoop_flick/main.dart' as app;
import 'package:shared_preferences/shared_preferences.dart';

import 'input_widget_test.dart' show startClassic;
import 'island_helpers.dart';

Future<HoopFlickGame> _open(WidgetTester tester, PlayerProfile profile) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 800);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.reset();
  });
  await tester.pumpWidget(
    app.HoopFlickApp(debugInput: false, profile: profile),
  );
  final game = tester
      .state<GameWidgetState<HoopFlickGame>>(
        find.byType(GameWidget<HoopFlickGame>),
      )
      .currentGame;
  await tester.runAsync(() async => game.toBeLoaded());
  // On the hill, where the first island is one hop away.
  game.core.caveStart = false;
  if (profile.savedRound == null) game.core.reset();
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  return game;
}

void main() {
  testWidgets('a round left by closing the app goes on next time', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final profile = PlayerProfile(preferences: preferences);
    await profile.setSoundEnabled(false);
    await profile.setVibrationEnabled(false);
    final game = await _open(tester, profile);
    await startClassic(tester);
    final core = game.core;
    for (var hop = 0; hop < 3; hop++) {
      core.beginAim(const Vec2.zero());
      core.releaseAim(dragOnto(core, core.nextIsland!));
      for (
        var i = 0;
        i < 400 && (core.state == GameState.flying || core.rolling);
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
    final score = core.score;
    final standing = core.standing!.id;
    expect(score, greaterThan(0));
    // The app goes to the background and is closed there.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(profile.savedRound, isNotNull);
    // (Frames run again only once the app is back in front.)
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(find.byType(GameWidget<HoopFlickGame>), findsNothing);

    // Next time: a new profile read from storage, and a new game.
    final reopened = PlayerProfile(preferences: preferences);
    expect(reopened.savedRound, isNotNull);
    final again = await _open(tester, reopened);
    expect(find.byKey(const Key('menu-pause')), findsOneWidget);
    expect(again.core.score, score);
    expect(again.core.standing!.id, standing);
    expect(find.text('СЧЁТ  $score'), findsOneWidget);
    await tester.tap(find.byKey(const Key('resume-game')));
    await tester.pump();
    expect(find.byKey(const Key('menu-pause')), findsNothing);
    expect(again.core.state, GameState.idle);
    // Going to the menu ends the round: nothing is carried on after that.
    await tester.tap(find.byKey(const Key('pause-game')));
    await tester.pump();
    expect(find.byKey(const Key('menu-pause')), findsOneWidget);
    await tester.tap(find.byKey(const Key('go-home')));
    await tester.pump();
    expect(find.byKey(const Key('menu-home')), findsOneWidget);
    expect(reopened.savedRound, isNull);
    expect(PlayerProfile(preferences: preferences).savedRound, isNull);
  });

  testWidgets('without a saved round the game opens on the start screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final profile = PlayerProfile(
      preferences: await SharedPreferences.getInstance(),
    );
    await profile.setSoundEnabled(false);
    await profile.setVibrationEnabled(false);
    await _open(tester, profile);
    expect(find.byKey(const Key('menu-home')), findsOneWidget);
    expect(find.text('НАЖМИ, ЧТОБЫ ИГРАТЬ'), findsOneWidget);
  });
}
