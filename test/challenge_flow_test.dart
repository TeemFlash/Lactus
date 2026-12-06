import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/game/game_feedback.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';
import 'package:hoop_flick/ui/game_screen.dart';

class _SilentFeedback extends GameFeedback {
  @override
  Future<void> load() async {}

  @override
  Future<void> playBasket({required bool perfect}) async {}

  @override
  Future<void> dispose() async {}
}

Future<void> _tap(WidgetTester tester, String key) async {
  final control = find.byKey(Key(key));
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pump();
}

Future<HoopFlickGame> _startChallenge(
  WidgetTester tester,
  String id, {
  PlayerProfile? profile,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 800);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.reset();
  });
  await tester.pumpWidget(
    MaterialApp(
      home: GameScreen(
        profile: profile ?? PlayerProfile(),
        feedback: _SilentFeedback(),
        pickPhoto: () async => null,
      ),
    ),
  );
  final game = tester
      .state<GameWidgetState<HoopFlickGame>>(
        find.byType(GameWidget<HoopFlickGame>),
      )
      .currentGame;
  await tester.runAsync(() async => game.toBeLoaded());
  await tester.pump();
  await _tap(tester, 'open-challenges');
  await _tap(tester, 'challenge-$id');
  expect(game.paused, isFalse);
  expect(game.core.state, GameState.idle);
  return game;
}

String _progress(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('challenge-progress'))).data!;

Future<void> _basket(
  WidgetTester tester,
  HoopFlickGame game, {
  bool returnToLaunch = false,
}) async {
  final core = game.core;
  expect(core.beginAim(const Vec2.zero()), isTrue);
  core.moveAim(const Vec2(0, -2));
  expect(core.releaseAim(const Vec2(0, -2)), isTrue);
  final hoop = returnToLaunch ? core.launchHoop : core.activeHoop;
  // Exercise the actual collision/sensor/capture path, without a brittle gesture.
  core.ball.position = hoop.position + const Vec2(0, 0.5);
  core.ball.velocity = const Vec2(0, -4);
  for (var step = 0; step < 240; step++) {
    if (game.paused || core.state == GameState.idle) break;
    game.update(GameConfig.fixedDt);
  }
  await tester.pump();
  expect(core.state, anyOf(GameState.caught, GameState.idle));
  expect(tester.takeException(), isNull);
}

void main() {
  testWidgets(
    'Curry five real captures show score and retry starts same task',
    (tester) async {
      final profile = PlayerProfile();
      final game = await _startChallenge(tester, 'curry', profile: profile);
      expect(_progress(tester), contains('0/5 PERFECT'));
      for (var basket = 1; basket <= 5; basket++) {
        await _basket(tester, game);
        expect(game.core.baskets, basket);
        if (basket < 5) {
          expect(find.byKey(const Key('challenge-result')), findsNothing);
          expect(_progress(tester), contains('$basket/5 PERFECT'));
        }
      }
      expect(game.core.score, 20);
      expect(find.byKey(const Key('challenge-result')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('challenge-result-score')),
          matching: find.textContaining('20'),
          matchRoot: true,
        ),
        findsOneWidget,
      );
      expect(game.paused, isTrue);
      expect(profile.highScores, [20]);
      await _tap(tester, 'challenge-retry');
      expect(find.byKey(const Key('challenge-result')), findsNothing);
      expect(game.paused, isFalse);
      expect(game.core.score, 0);
      expect(game.core.baskets, 0);
      expect(_progress(tester), contains('0/5 PERFECT'));
      await _basket(tester, game);
      expect(_progress(tester), contains('1/5 PERFECT'));
      expect(find.byKey(const Key('challenge-result')), findsNothing);
      expect(profile.highScores, [20]);
    },
  );

  testWidgets(
    'return to launch hoop gives no progress and breaks Jordan series',
    (tester) async {
      final game = await _startChallenge(tester, 'jordan');
      await _basket(tester, game);
      expect(_progress(tester), contains('1/3 in a row'));
      final score = game.core.score;
      await _basket(tester, game, returnToLaunch: true);
      expect(game.core.score, score);
      expect(game.core.baskets, 1);
      expect(_progress(tester), contains('0/3 in a row'));
      await _basket(tester, game);
      await _basket(tester, game);
      expect(_progress(tester), contains('2/3 in a row'));
      expect(find.byKey(const Key('challenge-result')), findsNothing);
      await _basket(tester, game);
      expect(find.byKey(const Key('challenge-result')), findsOneWidget);
      expect(find.bySemanticsLabel('COMPLETED!'), findsOneWidget);
      await _tap(tester, 'challenge-home');
      expect(find.byKey(const Key('menu-home')), findsOneWidget);
      expect(game.paused, isTrue);
      // The stamp lives for this session only; nothing new is saved.
      await _tap(tester, 'open-challenges');
      expect(
        find.descendant(
          of: find.byKey(const Key('challenge-card-jordan')),
          matching: find.text('COMPLETED!'),
        ),
        findsOneWidget,
      );
      expect(find.text('COMPLETED!'), findsOneWidget);
    },
  );

  testWidgets('pause freezes the Kobe timer and resume preserves progress', (
    tester,
  ) async {
    final game = await _startChallenge(tester, 'kobe');
    game.update(2);
    await tester.pump();
    final progress = _progress(tester);
    await _tap(tester, 'pause-game');
    final time = game.core.simulationTime;
    await tester.pump(const Duration(seconds: 20));
    expect(game.core.simulationTime, time);
    expect(find.byKey(const Key('menu-pause')), findsOneWidget);
    await _tap(tester, 'resume-game');
    expect(game.paused, isFalse);
    expect(game.core.simulationTime, time);
    expect(_progress(tester), progress);
    expect(find.byKey(const Key('challenge-result')), findsNothing);
  });

  testWidgets('Kobe timeout shows failure and retry resets the clock', (
    tester,
  ) async {
    final game = await _startChallenge(tester, 'kobe');
    game.update(90 + GameConfig.fixedDt * 2);
    await tester.pump();
    await tester.pump(); // Build the result scheduled after the previous frame.
    expect(find.byKey(const Key('challenge-result')), findsOneWidget);
    expect(find.textContaining('Time is up'), findsWidgets);
    expect(find.bySemanticsLabel('TRY AGAIN'), findsOneWidget);
    expect(game.paused, isTrue);
    await _tap(tester, 'challenge-retry');
    expect(game.core.score, 0);
    expect(_progress(tester), contains('90 s'));
    game.update(1.05);
    await tester.pump();
    expect(_progress(tester), contains('89 s'));
    expect(find.byKey(const Key('challenge-result')), findsNothing);
  });
}
