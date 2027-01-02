import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/game/game_feedback.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';
import 'package:hoop_flick/ui/game_screen.dart';

import 'island_helpers.dart';

class _SilentFeedback extends GameFeedback {
  @override
  Future<void> load() async {}

  @override
  Future<void> playLanding({
    required bool scored,
    required bool perfect,
  }) async {}

  @override
  Future<void> playPortal() async {}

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
  // On the hill, where the first island is one hop away.
  game.core
    ..caveStart = false
    ..reset();
  await tester.pump();
  await _tap(tester, 'open-challenges');
  await _tap(tester, 'challenge-$id');
  expect(game.paused, isFalse);
  expect(game.core.state, GameState.idle);
  return game;
}

String _progress(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('challenge-progress'))).data!;

/// Hops through the real input and landing path, without a brittle
/// gesture: onto the next island ([offset] half widths off its middle), or
/// straight up and back onto the same island.
Future<void> _hop(
  WidgetTester tester,
  HoopFlickGame game, {
  double offset = 0,
  bool sameIsland = false,
}) async {
  final core = game.core;
  final drag = sameIsland
      ? const Vec2(0, -0.6)
      : dragOnto(core, core.nextIsland!, offset: offset, roll: false);
  expect(core.beginAim(const Vec2.zero()), isTrue);
  core.moveAim(drag);
  expect(core.releaseAim(drag), isTrue);
  for (var step = 0; step < 600; step++) {
    if (game.paused || (core.state != GameState.flying && !core.rolling)) {
      break;
    }
    game.update(GameConfig.fixedDt);
  }
  await tester.pump();
  expect(core.state, GameState.idle);
  expect(tester.takeException(), isNull);
}

void main() {
  testWidgets(
    'Curry five perfect landings show score and retry starts same task',
    (tester) async {
      final profile = PlayerProfile();
      final game = await _startChallenge(tester, 'curry', profile: profile);
      expect(_progress(tester), contains('0/5 PERFECT'));
      for (var landing = 1; landing <= 5; landing++) {
        await _hop(tester, game);
        expect(game.core.landings, landing);
        expect(game.core.lastAward!.perfect, isTrue);
        if (landing < 5) {
          expect(find.byKey(const Key('challenge-result')), findsNothing);
          expect(_progress(tester), contains('$landing/5 PERFECT'));
        }
      }
      // 2 + 3 + 4 + 5, then the capped 5.
      expect(game.core.score, 19);
      expect(find.byKey(const Key('challenge-result')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('challenge-result-score')),
          matching: find.textContaining('19'),
          matchRoot: true,
        ),
        findsOneWidget,
      );
      expect(game.paused, isTrue);
      expect(profile.highScores, [19]);
      await _tap(tester, 'challenge-retry');
      expect(find.byKey(const Key('challenge-result')), findsNothing);
      expect(game.paused, isFalse);
      expect(game.core.score, 0);
      expect(game.core.landings, 0);
      expect(game.core.standing, isNull, reason: 'back on the hill');
      expect(_progress(tester), contains('0/5 PERFECT'));
      await _hop(tester, game);
      expect(_progress(tester), contains('1/5 PERFECT'));
      expect(find.byKey(const Key('challenge-result')), findsNothing);
      expect(profile.highScores, [19]);
    },
  );

  testWidgets(
    'a hop back onto the same island gives nothing and breaks the Jordan run',
    (tester) async {
      final game = await _startChallenge(tester, 'jordan');
      await _hop(tester, game);
      expect(_progress(tester), contains('1/3 подряд'));
      final score = game.core.score;
      final island = game.core.standing;
      await _hop(tester, game, sameIsland: true);
      expect(game.core.standing, same(island));
      expect(game.core.score, score);
      expect(game.core.landings, 1);
      expect(_progress(tester), contains('0/3 подряд'));
      await _hop(tester, game);
      await _hop(tester, game);
      expect(_progress(tester), contains('2/3 подряд'));
      expect(find.byKey(const Key('challenge-result')), findsNothing);
      await _hop(tester, game);
      expect(find.byKey(const Key('challenge-result')), findsOneWidget);
      await _tap(tester, 'challenge-home');
      expect(find.byKey(const Key('menu-home')), findsOneWidget);
      expect(game.paused, isTrue);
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
    expect(find.textContaining('Время вышло'), findsWidgets);
    expect(game.paused, isTrue);
    await _tap(tester, 'challenge-retry');
    expect(game.core.score, 0);
    expect(_progress(tester), contains('90 с'));
    game.update(1.05);
    await tester.pump();
    expect(_progress(tester), contains('89 с'));
    expect(find.byKey(const Key('challenge-result')), findsNothing);
  });
}
