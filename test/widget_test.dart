import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/data/app_language.dart';
import 'package:hoop_flick/game_core/game_session.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoop_flick/main.dart' as app;

import 'input_widget_test.dart' show startClassic;
import 'island_helpers.dart';

void main() {
  testWidgets(
    'startup requests portrait and edge-to-edge before showing the game',
    (tester) async {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call);
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });
      SharedPreferences.setMockInitialValues({
        'hoopflick.profile':
            '{"version":1,"soundEnabled":false,"vibrationEnabled":false}',
      });
      await tester.runAsync(app.main);
      await tester.pump();
      expect(
        calls
            .singleWhere(
              (c) => c.method == 'SystemChrome.setPreferredOrientations',
            )
            .arguments,
        ['DeviceOrientation.portraitUp'],
      );
      expect(
        calls
            .singleWhere(
              (c) => c.method == 'SystemChrome.setEnabledSystemUIMode',
            )
            .arguments,
        'SystemUiMode.edgeToEdge',
      );
      expect(find.byType(GameWidget<HoopFlickGame>), findsOneWidget);
      expect(find.byKey(const Key('menu-home')), findsOneWidget);
      expect(find.byKey(const Key('input-debug-overlay')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('changing app language keeps the paused challenge and ball', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    final profile = PlayerProfile();
    await profile.setSoundEnabled(false);
    await profile.setVibrationEnabled(false);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      profile.dispose();
      tester.view.reset();
    });
    await tester.pumpWidget(app.HoopFlickApp(profile: profile));
    final gameFinder = find.byType(GameWidget<HoopFlickGame>);
    final game = tester
        .state<GameWidgetState<HoopFlickGame>>(gameFinder)
        .currentGame;
    await tester.runAsync(() async {
      await game.toBeLoaded();
    });
    // On the hill, where the first island is one hop away.
    game.core
      ..caveStart = false
      ..reset();
    await tester.pump();
    Future<void> tap(String key) async {
      final control = find.byKey(Key(key));
      await tester.ensureVisible(control);
      await tester.tap(control);
      await tester.pump();
    }

    await tap('open-challenges');
    await tap('challenge-kobe');
    final core = game.core;
    // A perfect hop onto the next island.
    core.beginAim(const Vec2.zero());
    core.releaseAim(dragOnto(core, core.nextIsland!, roll: false));
    for (var step = 0; step < 240 && core.state == GameState.flying; step++) {
      game.update(1 / 120);
    }
    await tester.pump();
    expect(core.score, 2);
    final gesture = await tester.startGesture(const Offset(180, 400));
    await gesture.moveBy(const Offset(0, 72));
    await gesture.up();
    await tap('pause-game');
    final position = core.ball.position;
    final velocity = core.ball.velocity;
    final time = core.simulationTime;
    await tap('open-settings');
    await tap('language-selector');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('language-en')).last);
    await tester.pumpAndSettle();
    expect(profile.language, AppLanguage.en);
    expect(
      Localizations.localeOf(tester.element(gameFinder)),
      const Locale('en'),
    );
    expect(find.text('Settings'), findsOneWidget);
    expect(
      tester.state<GameWidgetState<HoopFlickGame>>(gameFinder).currentGame,
      same(game),
    );
    await tap('menu-back');
    expect(find.text('PAUSED'), findsOneWidget);
    expect(find.text('SCORE  2'), findsOneWidget);
    expect(game.paused, isTrue);
    expect(core.state, GameState.flying);
    expect(core.ball.position, position);
    expect(core.ball.velocity, velocity);
    expect(core.simulationTime, time);
    await tap('resume-game');
    await tester.pump(const Duration(milliseconds: 32));
    expect(find.textContaining('Kobe Bryant'), findsOneWidget);
    expect(find.textContaining('2/24 points'), findsOneWidget);
    expect(game.paused, isFalse);
    expect(core.simulationTime, greaterThan(time));
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(360, 640),
    const Size(360, 840),
    const Size(768, 1024),
  ]) {
    testWidgets('full world and safe HUD at $size, including large text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final profile = PlayerProfile();
      await profile.setSoundEnabled(false);
      await profile.setVibrationEnabled(false);
      await tester.pumpWidget(app.HoopFlickApp(profile: profile));
      final game = tester
          .state<GameWidgetState<HoopFlickGame>>(
            find.byType(GameWidget<HoopFlickGame>),
          )
          .currentGame;
      await tester.runAsync(() async {
        await game.toBeLoaded();
      });
      await tester.pump();
      await startClassic(tester);
      expect(game.isLoaded, isTrue);
      expect(game.size.x, size.width);
      expect(game.size.y, size.height);
      expect(game.worldHeight, closeTo(10 * size.height / size.width, 1e-10));
      expect(
        tester.getTopLeft(find.byKey(const Key('game-score'))).dy,
        greaterThanOrEqualTo(44),
      );
      expect(
        tester.getBottomRight(find.byKey(const Key('game-hint'))).dy,
        lessThanOrEqualTo(size.height - 34),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
