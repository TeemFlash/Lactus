import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/game_core/game_session.dart';
import 'package:hoop_flick/main.dart' as app;

Future<void> startClassic(WidgetTester tester) async {
  final home = find.byKey(const Key('home-empty-space'));
  final settings = find.byKey(const Key('open-settings'));
  await tester.ensureVisible(settings);
  await tester.pump();
  final homeBounds = tester.getRect(home);
  final headerBottom = tester.getBottomLeft(settings).dy;
  await tester.tapAt(Offset(homeBounds.center.dx, headerBottom + 20));
  await tester.pump();
  expect(find.byKey(const Key('menu-home')), findsNothing);
}

Future<HoopFlickGame> bootGame(
  WidgetTester tester, {
  bool debugInput = true,
  double devicePixelRatio = 1,
}) async {
  tester.view.devicePixelRatio = devicePixelRatio;
  tester.view.physicalSize = const Size(360, 800) * devicePixelRatio;
  tester.view.padding = FakeViewPadding(
    top: 44 * devicePixelRatio,
    bottom: 34 * devicePixelRatio,
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.reset();
  });
  final profile = PlayerProfile();
  await profile.setSoundEnabled(false);
  await profile.setVibrationEnabled(false);
  await tester.pumpWidget(
    app.HoopFlickApp(debugInput: debugInput, profile: profile),
  );
  final game = tester
      .state<GameWidgetState<HoopFlickGame>>(
        find.byType(GameWidget<HoopFlickGame>),
      )
      .currentGame;
  await tester.runAsync(() async {
    await game.toBeLoaded();
  });
  // No stray portals in the way of a planned hop.
  game.core.strayPortalChance = 0;
  // On the hill, where the first island is one hop away.
  game.core
    ..caveStart = false
    ..reset();
  await tester.pump();
  await startClassic(tester);
  expect(game.core.state, GameState.idle);
  return game;
}

void main() {
  testWidgets('drag launches upward in world units on a high-density screen', (
    tester,
  ) async {
    final game = await bootGame(tester, devicePixelRatio: 3);
    final gesture = await tester.startGesture(const Offset(180, 400));
    expect(game.core.state, GameState.aiming);

    await gesture.moveBy(const Offset(0, 72));
    await tester.pump();
    expect(game.core.dragLength, closeTo(2, 1e-10));
    expect(game.core.strength, closeTo(2 / GameConfig.maxDrag, 1e-10));
    expect(find.textContaining('AIMING'), findsOneWidget);

    await gesture.up();
    expect(game.core.state, GameState.flying);
    expect(game.core.ball.velocity.length, greaterThan(0));
    expect(game.core.ball.velocity.x, closeTo(0, 1e-10));
    expect(
      game.core.ball.velocity.y,
      closeTo(2 * GameConfig.vMax / GameConfig.maxDrag, 1e-10),
    );
    expect(game.activePointer, isNull);
    expect(game.pointerEvents.join(' '), contains('down'));
    expect(game.pointerEvents.join(' '), contains('move'));
    expect(game.pointerEvents.join(' '), contains('up'));
    await tester.pump();
    expect(find.textContaining('FLYING'), findsOneWidget);
  });

  testWidgets('diagnostics fit a small screen with large system text', (
    tester,
  ) async {
    final game = await bootGame(tester);
    tester.view.physicalSize = const Size(360, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pump();
    final gesture = await tester.startGesture(const Offset(180, 400));
    await gesture.moveBy(const Offset(0, 36));
    await gesture.moveBy(const Offset(0, 36));
    await gesture.cancel();
    await tester.pump();

    expect(game.pointerEvents, hasLength(4));
    expect(find.byKey(const Key('input-debug-overlay')), findsOneWidget);
    expect(
      tester.getBottomRight(find.byKey(const Key('input-debug-overlay'))).dy,
      lessThanOrEqualTo(640 - 34),
    );
    expect(tester.takeException(), isNull);
  });

  for (final overlay in ['HUD', 'debug panel']) {
    testWidgets('$overlay lets aiming gestures reach the game', (tester) async {
      final game = await bootGame(tester);
      final target = overlay == 'HUD'
          ? find.byKey(const Key('game-score'))
          : find.byKey(const Key('input-debug-overlay'));
      expect(target, findsOneWidget);
      final start = tester.getTopLeft(target) + const Offset(8, 8);
      final gesture = await tester.startGesture(start);
      await gesture.moveBy(const Offset(0, 36));
      expect(game.core.state, GameState.aiming);
      await gesture.up();
      expect(game.core.state, GameState.flying);
      expect(game.core.ball.velocity.y, greaterThan(0));
    });
  }

  testWidgets('a short tap and a cancelled drag leave the ball ready', (
    tester,
  ) async {
    final game = await bootGame(tester);
    final tap = await tester.startGesture(const Offset(180, 400));
    await tap.moveBy(const Offset(0, 5));
    await tap.up();
    expect(game.core.state, GameState.idle);
    expect(game.core.ball.velocity.length, 0);
    expect(game.activePointer, isNull);

    final drag = await tester.startGesture(const Offset(180, 400));
    await drag.moveBy(const Offset(0, 72));
    await drag.cancel();
    expect(game.core.state, GameState.idle);
    expect(game.core.ball.velocity.length, 0);
    expect(game.activePointer, isNull);
    expect(game.pointerEvents.join(' '), contains('cancel'));
  });

  testWidgets('a second finger cannot steal or release an active aim', (
    tester,
  ) async {
    final game = await bootGame(tester);
    final first = await tester.startGesture(const Offset(180, 400), pointer: 1);
    await first.moveBy(const Offset(0, 72));
    final activePointer = game.activePointer;
    final second = await tester.startGesture(const Offset(50, 200), pointer: 2);
    await second.moveBy(const Offset(100, 0));
    await second.up();
    expect(game.activePointer, activePointer);
    expect(game.core.state, GameState.aiming);
    expect(game.core.dragLength, closeTo(2, 1e-10));

    await first.up();
    expect(game.core.state, GameState.flying);
    expect(game.core.ball.velocity.x, closeTo(0, 1e-10));
    expect(game.core.ball.velocity.y, greaterThan(0));
  });

  testWidgets('flying ignores new gestures while update moves the ball', (
    tester,
  ) async {
    final game = await bootGame(tester);
    final gesture = await tester.startGesture(const Offset(180, 400));
    await gesture.moveBy(const Offset(0, 72));
    await gesture.up();
    final initialVelocity = game.core.ball.velocity;
    final extra = await tester.startGesture(const Offset(100, 400));
    await extra.moveBy(const Offset(72, 0));
    await extra.up();
    expect(game.core.state, GameState.flying);
    expect(game.core.ball.velocity.x, initialVelocity.x);
    expect(game.core.ball.velocity.y, initialVelocity.y);
    expect(game.activePointer, isNull);

    final updates = game.core.updateCount;
    final time = game.core.elapsedTime;
    final initialY = game.core.ball.position.y;
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.core.updateCount, greaterThan(updates));
    expect(game.core.elapsedTime, greaterThan(time));
    expect(game.core.ball.position.y, greaterThan(initialY));
    expect(tester.takeException(), isNull);
  });

  testWidgets('backgrounding cancels an aim and requires explicit resume', (
    tester,
  ) async {
    final game = await bootGame(tester);
    addTearDown(() {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
    final interrupted = await tester.startGesture(const Offset(180, 400));
    await interrupted.moveBy(const Offset(0, 72));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(game.core.state, GameState.idle);
    expect(game.activePointer, isNull);
    await interrupted.cancel();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(game.paused, isTrue);
    await tester.tap(find.byKey(const Key('resume-game')));
    await tester.pump();
    final fresh = await tester.startGesture(const Offset(180, 400));
    await fresh.moveBy(const Offset(0, 72));
    await fresh.up();
    expect(game.core.state, GameState.flying);
    expect(game.core.ball.velocity.y, greaterThan(0));
  });

  testWidgets('debug flag hides diagnostics without disabling input', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    expect(find.byKey(const Key('input-debug-overlay')), findsNothing);
    final gesture = await tester.startGesture(const Offset(180, 400));
    await gesture.moveBy(const Offset(0, 72));
    await gesture.up();
    expect(game.core.state, GameState.flying);
    expect(game.core.ball.velocity.y, greaterThan(0));
    expect(game.pointerEvents, isEmpty);
  });
}
