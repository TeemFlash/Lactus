import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/game/game_feedback.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';
import 'package:hoop_flick/game_core/shot_score.dart';
import 'package:hoop_flick/ui/effects/glitch_overlay.dart';
import 'package:hoop_flick/ui/game_screen.dart';
import 'package:hoop_flick/ui/hud/power_meter.dart';
import 'package:hoop_flick/ui/hud/round_over_panel.dart';
import 'package:hoop_flick/ui/hud/sound_word_layer.dart';
import 'package:hoop_flick/ui/theme/comic_theme.dart';

import 'input_widget_test.dart' show startClassic;

class _SilentFeedback extends GameFeedback {
  @override
  Future<void> load() async {}

  @override
  Future<void> playBasket({required bool perfect}) async {}

  @override
  Future<void> dispose() async {}
}

Future<HoopFlickGame> _boot(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 800);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.reset();
  });
  await tester.pumpWidget(
    MaterialApp(
      home: GameScreen(
        profile: PlayerProfile(),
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
  return game;
}

Future<void> _miss(WidgetTester tester, HoopFlickGame game) async {
  final core = game.core;
  expect(core.beginAim(core.launchOrigin), isTrue);
  core.moveAim(core.launchOrigin + const Vec2(2, -2));
  expect(core.releaseAim(core.launchOrigin + const Vec2(2, -2)), isTrue);
  for (var i = 0; i < 2000 && core.state != GameState.gameOver; i++) {
    game.update(GameConfig.fixedDt);
  }
  expect(core.state, GameState.gameOver);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  testWidgets('power meter at 0.78 fills 8 segments and reads 08/10', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: PowerMeter(strength: 0.78)),
      ),
    );
    expect(find.byKey(const Key('power-meter')), findsOneWidget);
    expect(find.text('08/10'), findsOneWidget);
    expect(find.text('POWER'), findsOneWidget);
    final segments = tester
        .widgetList<ColoredBox>(
          find.descendant(
            of: find.byKey(const Key('power-meter')),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is ColoredBox &&
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith('power-seg'),
            ),
          ),
        )
        .toList();
    expect(segments, hasLength(10));
    final filled = segments
        .where((s) => s.color != const Color(0xFF3A3A3A))
        .length;
    expect(filled, 8);
    expect(segments[0].color, const Color(0xFF22E6FF));
    expect(segments[4].color, const Color(0xFFFFD83A));
    expect(segments[7].color, const Color(0xFFE8322A));
    expect(segments[8].color, const Color(0xFF3A3A3A));
  });

  test('soundWordFor maps shot outcomes to comic words', () {
    const bank = ShotAward(points: 1, perfect: false, bounce: true, streak: 0);
    const clean = ShotAward(points: 2, perfect: true, bounce: false, streak: 1);
    expect(
      soundWordFor(award: bank, missAfterRim: false, strongLaunch: true),
      'BANK!',
    );
    expect(
      soundWordFor(award: clean, missAfterRim: false, strongLaunch: true),
      'SWISH!',
    );
    expect(
      soundWordFor(award: null, missAfterRim: true, strongLaunch: true),
      'CLANK!',
    );
    expect(
      soundWordFor(award: null, missAfterRim: false, strongLaunch: true),
      'WHOOSH!',
    );
    expect(
      soundWordFor(award: null, missAfterRim: false, strongLaunch: false),
      isNull,
    );
  });

  testWidgets('round-over panel shows BONK, score and NEW RECORD', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Stack(children: [RoundOverPanel(score: 12, newBest: true)]),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('round-over')), findsOneWidget);
    expect(find.text('BONK!'), findsWidgets);
    expect(find.text('SCORE 12'), findsOneWidget);
    expect(find.text('drag to retry'), findsOneWidget);
    expect(find.text('NEW RECORD!'), findsOneWidget);
  });

  testWidgets('round-over appears after a Classic miss', (tester) async {
    final game = await _boot(tester);
    await startClassic(tester);
    expect(find.byKey(const Key('round-over')), findsNothing);
    await _miss(tester, game);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('round-over')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a challenge shows its result instead of round-over', (
    tester,
  ) async {
    final game = await _boot(tester);
    await tester.tap(find.byKey(const Key('open-challenges')));
    await tester.pump();
    final challenge = find.byKey(const Key('challenge-curry'));
    await tester.ensureVisible(challenge);
    await tester.tap(challenge);
    await tester.pump();
    await _miss(tester, game);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('challenge-result')), findsOneWidget);
    expect(find.byKey(const Key('round-over')), findsNothing);
    expect(
      tester.widget<GlitchOverlay>(find.byType(GlitchOverlay)).active,
      isTrue,
    );
  });

  testWidgets('STREAK tag shows from a perfect streak of 2', (tester) async {
    final game = await _boot(tester);
    await startClassic(tester);
    game.core.scoring.perfectStreak = 1;
    game.changes.value++;
    await tester.pump();
    expect(find.byKey(const Key('streak-tag')), findsNothing);
    game.core.scoring.perfectStreak = 2;
    game.changes.value++;
    await tester.pump();
    expect(find.byKey(const Key('streak-tag')), findsOneWidget);
    expect(find.text('STREAK ×2'), findsOneWidget);
  });

  testWidgets('power meter shows only while aiming', (tester) async {
    final game = await _boot(tester);
    await startClassic(tester);
    expect(find.byKey(const Key('power-meter')), findsNothing);
    final gesture = await tester.startGesture(const Offset(180, 400));
    await gesture.moveBy(const Offset(0, 90));
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.core.state, GameState.aiming);
    expect(find.byKey(const Key('power-meter')), findsOneWidget);
    await gesture.cancel();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byKey(const Key('power-meter')), findsNothing);
  });

  Widget glitch({required bool active, required bool calm}) => Directionality(
    textDirection: TextDirection.ltr,
    child: GlitchOverlay(
      active: active,
      calm: calm,
      loader: () =>
          Future<ui.FragmentProgram>.error(StateError('no shader in tests')),
      child: const SizedBox.expand(),
    ),
  );

  testWidgets('glitch falls back to colored bars when the shader fails', (
    tester,
  ) async {
    await tester.pumpWidget(glitch(active: false, calm: false));
    await tester.pump();
    await tester.pumpWidget(glitch(active: true, calm: false));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byKey(const Key('glitch-bar')), findsNWidgets(3));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('glitch-bar')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('calm glitch is a plain fade with no bars', (tester) async {
    await tester.pumpWidget(glitch(active: false, calm: true));
    await tester.pump();
    await tester.pumpWidget(glitch(active: true, calm: true));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byKey(const Key('glitch-bar')), findsNothing);
    expect(find.byKey(const Key('glitch-fade')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('sound words stay readable with system reduce motion', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    Widget layer(int serial) => Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SoundWordLayer(word: 'SWISH!', serial: serial, calm: true),
      ),
    );
    await tester.pumpWidget(layer(0));
    await tester.pumpWidget(layer(1));
    await tester.pump(const Duration(milliseconds: 1));
    // Calm: full size at once, no pop.
    expect(
      tester
          .widget<ScaleTransition>(find.byKey(const Key('sound-word')))
          .scale
          .value,
      1,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('sound-word')), findsOneWidget);
    await tester.pump(
      Duration(milliseconds: (GameConfig.feedbackTime * 1000).round()),
    );
    expect(find.byKey(const Key('sound-word')), findsNothing);
  });

  testWidgets('system reduce motion makes the game screen calm', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final game = await _boot(tester);
    await startClassic(tester);
    expect(game.calmEffects, isTrue);
    expect(
      tester.widget<SoundWordLayer>(find.byType(SoundWordLayer)).calm,
      isTrue,
    );
    expect(
      tester.widget<GlitchOverlay>(find.byType(GlitchOverlay)).calm,
      isTrue,
    );
  });

  testWidgets('aiming does not rebuild the big score', (tester) async {
    final game = await _boot(tester);
    await startClassic(tester);
    final before = tester.widget<Text>(find.byKey(const Key('game-score')));
    final gesture = await tester.startGesture(const Offset(180, 400));
    for (var i = 1; i <= 5; i++) {
      await gesture.moveTo(Offset(180 - i * 4.0, 400 + i * 12.0));
      await tester.pump();
    }
    expect(game.core.state, GameState.aiming);
    expect(
      tester.widget<Text>(find.byKey(const Key('game-score'))),
      same(before),
    );
    await gesture.cancel();
    await tester.pump();
  });

  testWidgets('the screen behind a shake matches the background', (
    tester,
  ) async {
    final profile = PlayerProfile();
    await profile.selectBackground('night');
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      tester.view.reset();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          profile: profile,
          feedback: _SilentFeedback(),
          pickPhoto: () async => null,
        ),
      ),
    );
    Scaffold scaffold() => tester.widget<Scaffold>(
      find
          .descendant(
            of: find.byType(GameScreen),
            matching: find.byType(Scaffold),
          )
          .first,
    );
    expect(scaffold().backgroundColor, ComicColors.night);
    await profile.selectBackground('plain');
    await tester.pump();
    expect(scaffold().backgroundColor, ComicColors.paper);
  });
}
