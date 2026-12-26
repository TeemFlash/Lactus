import 'dart:async';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/game/game_feedback.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';
import 'package:hoop_flick/ui/game_screen.dart';

import 'input_widget_test.dart' show startClassic;
import 'island_helpers.dart';

class LandingFeedback extends GameFeedback {
  /// Whether each landing scored, in order.
  final landings = <bool>[];
  @override
  Future<void> load() async {}
  @override
  Future<void> playLanding({
    required bool scored,
    required bool perfect,
  }) async => landings.add(scored);
}

/// A real hop onto the middle of the next island, stepped by the game.
Future<void> hop(WidgetTester tester, HoopFlickGame game) async {
  final core = game.core;
  final drag = dragOnto(core, core.nextIsland!, roll: false);
  core.beginAim(const Vec2.zero());
  core.releaseAim(drag);
  for (
    var i = 0;
    i < 600 && (core.state == GameState.flying || core.rolling);
    i++
  ) {
    game.update(1 / 120);
  }
  await tester.pump();
  expect(core.state, GameState.idle);
}

Future<HoopFlickGame> boot(
  WidgetTester tester,
  PlayerProfile profile, {
  Future<String?> Function()? pickPhoto,
  GameFeedback? feedback,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 800);
  await tester.pumpWidget(
    MaterialApp(
      home: GameScreen(
        profile: profile,
        pickPhoto: pickPhoto ?? () async => null,
        feedback: feedback ?? LandingFeedback(),
      ),
    ),
  );
  final game = tester
      .state<GameWidgetState<HoopFlickGame>>(
        find.byType(GameWidget<HoopFlickGame>),
      )
      .currentGame;
  await tester.runAsync(() async {
    await game.toBeLoaded();
  });
  // On the hill, where the first island is one hop away.
  game.core
    ..caveStart = false
    ..reset();
  await tester.pump();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.reset();
  });
  return game;
}

Future<void> tap(WidgetTester tester, String key) async {
  final control = find.byKey(Key(key));
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pump();
}

void main() {
  testWidgets('home buttons stay in menus and empty tap starts classic', (
    tester,
  ) async {
    final game = await boot(tester, PlayerProfile());
    final time = game.core.simulationTime;
    for (final entry in {
      'open-settings': 'settings',
      'open-records': 'records',
      'open-balls': 'balls',
      'open-challenges': 'challenges',
      'open-backgrounds': 'backgrounds',
    }.entries) {
      await tap(tester, entry.key);
      expect(find.byKey(Key('menu-${entry.value}')), findsOneWidget);
      expect(game.paused, isTrue);
      expect(game.core.state, GameState.idle);
      expect(game.core.simulationTime, time);
      await tap(tester, 'menu-back');
    }

    // Empty space below the home controls must accept a tap as well.
    await tester.tapAt(const Offset(24, 750));
    await tester.pump(const Duration(milliseconds: 32));
    expect(find.byKey(const Key('menu-home')), findsNothing);
    expect(game.paused, isFalse);
    expect(game.trackClock, isFalse);
    expect(game.core.state, GameState.idle);
    expect(game.core.ball.velocity.length, 0);

    final gesture = await tester.startGesture(const Offset(180, 400));
    await gesture.moveBy(const Offset(0, 72));
    await gesture.up();
    expect(game.core.state, GameState.flying);
    expect(game.core.ball.velocity.length, greaterThan(0));
  });

  for (final background in ['islands', 'plain', 'night']) {
    testWidgets('pause stays gray and inset from safe edges on $background', (
      tester,
    ) async {
      final profile = PlayerProfile();
      await profile.selectBackground(background);
      tester.view.padding = const FakeViewPadding(
        top: 44,
        left: 12,
        bottom: 34,
      );
      await boot(tester, profile);
      await startClassic(tester);
      final pause = find.byKey(const Key('pause-game'));
      final icon = tester.widget<Icon>(
        find.descendant(of: pause, matching: find.byIcon(Icons.pause_rounded)),
      );
      expect(icon.color, const Color(0xFFA4A4A4));
      expect(tester.getTopLeft(pause), const Offset(32, 60));
      expect(tester.getSize(pause).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(pause).height, greaterThanOrEqualTo(48));
      await tap(tester, 'pause-game');
      expect(find.byKey(const Key('menu-pause')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('home blocks game input and exposes real customization', (
    tester,
  ) async {
    final profile = PlayerProfile();
    final game = await boot(tester, profile);
    final time = game.core.simulationTime;
    expect(
      tester
          .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .value
          .systemNavigationBarIconBrightness,
      Brightness.dark,
    );
    await tester.dragFrom(const Offset(300, 260), const Offset(0, 80));
    await tester.pump(const Duration(seconds: 1));
    expect(game.paused, isTrue);
    expect(game.core.state, GameState.idle);
    expect(game.core.simulationTime, time);
    await profile.passWorld(WorldId.ice);
    await tap(tester, 'open-balls');
    await tap(tester, 'ball-ice');
    expect(game.core.power, BallPower.ice);
    expect(profile.selectedBall, 'ice');
    expect(game.selectedBallId, 'ice');
    await tap(tester, 'menu-back');
    await tap(tester, 'open-backgrounds');
    await tap(tester, 'background-night');
    expect(profile.selectedBackground, 'night');
    expect(game.darkBackground, isTrue);
    await tap(tester, 'menu-back');
    await startClassic(tester);
    expect(game.paused, isFalse);
    expect(
      tester
          .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .value
          .systemNavigationBarIconBrightness,
      Brightness.light,
    );
    final gesture = await tester.startGesture(const Offset(180, 400));
    await gesture.moveBy(const Offset(0, 72));
    await gesture.up();
    expect(game.core.state, GameState.flying);
    expect(game.core.ball.velocity.length, greaterThan(0));
  });

  testWidgets('the islands sky turns the system bars light while playing', (
    tester,
  ) async {
    final profile = PlayerProfile();
    expect(profile.selectedBackground, 'islands');
    final game = await boot(tester, profile);
    SystemUiOverlayStyle bars() => tester
        .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        )
        .value;
    expect(bars().systemNavigationBarIconBrightness, Brightness.dark);
    expect(game.skyBackdrop, isTrue);
    await startClassic(tester);
    expect(bars().systemNavigationBarIconBrightness, Brightness.light);
    expect(bars().statusBarIconBrightness, Brightness.light);
    await tap(tester, 'pause-game');
    expect(bars().systemNavigationBarIconBrightness, Brightness.dark);
  });

  testWidgets('pause and submenus preserve a flying ball until resume', (
    tester,
  ) async {
    final game = await boot(tester, PlayerProfile());
    await startClassic(tester);
    final gesture = await tester.startGesture(const Offset(180, 400));
    await gesture.moveBy(const Offset(0, 72));
    await gesture.up();
    await tap(tester, 'pause-game');
    final position = game.core.ball.position;
    final velocity = game.core.ball.velocity;
    final time = game.core.simulationTime;
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(const Key('pause-score')), findsOneWidget);
    await tap(tester, 'open-settings');
    await tap(tester, 'sound-switch');
    await tap(tester, 'menu-back');
    expect(find.byKey(const Key('menu-pause')), findsOneWidget);
    expect(game.paused, isTrue);
    expect(game.core.simulationTime, time);
    expect(game.core.ball.position, position);
    expect(game.core.ball.velocity, velocity);
    await tap(tester, 'resume-game');
    await tester.pump(const Duration(milliseconds: 32));
    expect(game.paused, isFalse);
    expect(game.core.simulationTime, greaterThan(time));
  });

  testWidgets('landing feedback and round record are not duplicated by menus', (
    tester,
  ) async {
    final profile = PlayerProfile();
    final feedback = LandingFeedback();
    final game = await boot(tester, profile, feedback: feedback);
    await startClassic(tester);
    final core = game.core;
    await hop(tester, game);
    expect(core.score, 2);
    expect(feedback.landings, [true]);
    await tap(tester, 'pause-game');
    await tap(tester, 'open-records');
    await tap(tester, 'menu-back');
    await tap(tester, 'resume-game');
    expect(feedback.landings, [true]);
    await tap(tester, 'pause-game');
    await tap(tester, 'go-home');
    expect(profile.highScores, [2]);
    await tap(tester, 'open-records');
    expect(find.text('2'), findsWidgets);
    await tap(tester, 'menu-back');
    await startClassic(tester);
    expect(profile.highScores, [2]);
    expect(core.score, 0);
  });

  testWidgets('pause restarts the round and a fall shows the result card', (
    tester,
  ) async {
    final profile = PlayerProfile();
    final game = await boot(tester, profile);
    await startClassic(tester);
    final core = game.core;
    await hop(tester, game);
    expect(core.score, 2);

    // Restart sits next to resume, so a bad start costs one tap.
    await tap(tester, 'pause-game');
    expect(find.byKey(const Key('pause-best')), findsOneWidget);
    await tap(tester, 'restart-game');
    expect(find.byKey(const Key('menu-pause')), findsNothing);
    expect(game.paused, isFalse);
    expect(core.score, 0);
    expect(core.state, GameState.idle);
    expect(profile.highScores, [2]);

    // Climb a little, then let the ball drop out of the bottom of the view.
    core.portalsEnabled = false;
    for (var i = 0; i < 2; i++) {
      await hop(tester, game);
    }
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, 1));
    expect(core.state, GameState.flying);
    core.ball
      ..position = Vec2(core.ball.position.x, -20)
      ..velocity = const Vec2(0, -4);
    game.update(1 / 120);
    await tester.pump();
    expect(core.state, GameState.gameOver);
    expect(find.byKey(const Key('game-over')), findsOneWidget);
    expect(find.text('НОВЫЙ РЕКОРД!'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('game-over-score'))).data,
      '${core.score}',
    );
    expect(profile.highScores.first, core.score);

    // The card lets the next drag through and that drag starts a new round.
    final gesture = await tester.startGesture(const Offset(180, 400));
    await gesture.moveBy(const Offset(0, 72));
    await tester.pump();
    expect(find.byKey(const Key('game-over')), findsNothing);
    expect(core.state, GameState.aiming);
    await gesture.up();
    expect(core.state, GameState.flying);
  });

  testWidgets('gallery cancel, failure and success keep menu usable', (
    tester,
  ) async {
    final profile = PlayerProfile();
    var selection = Completer<String?>();
    await boot(tester, profile, pickPhoto: () => selection.future);
    await tap(tester, 'open-backgrounds');
    await tap(tester, 'gallery-background');
    selection.complete(null);
    await tester.pump();
    expect(profile.selectedBackground, 'islands');
    selection = Completer<String?>();
    await tap(tester, 'gallery-background');
    selection.completeError(StateError('Permission denied'));
    await tester.pump();
    expect(find.textContaining('Не удалось открыть фото'), findsOneWidget);
    expect(profile.selectedBackground, 'islands');
    selection = Completer<String?>();
    await tap(tester, 'gallery-background');
    selection.complete('/tmp/absent-test-photo.jpg');
    await tester.pump();
    expect(profile.selectedBackground, 'photo');
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
  });

  testWidgets('challenge starts a fresh round and tracks a real landing', (
    tester,
  ) async {
    final game = await boot(tester, PlayerProfile());
    await tap(tester, 'open-challenges');
    await tap(tester, 'challenge-kobe');
    expect(find.textContaining('0/24 очков'), findsOneWidget);
    await hop(tester, game);
    expect(find.textContaining('2/24 очков'), findsOneWidget);
  });
}
