import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';
import 'package:hoop_flick/ui/theme/comic_theme.dart';

import 'input_widget_test.dart' show bootGame;

Vec2 _cleanInitialDrag(double worldHeight) {
  for (var power = 20; power >= 14; power--) {
    for (var degrees = 15; degrees <= 165; degrees++) {
      final angle = degrees * math.pi / 180;
      final drag =
          Vec2(-math.cos(angle), -math.sin(angle)) *
          (GameConfig.maxDrag * power / 20);
      final trial = GameSession()..resize(worldHeight);
      trial.beginAim(const Vec2.zero());
      trial.releaseAim(drag);
      for (
        var tick = 0;
        tick < 480 && trial.state == GameState.flying;
        tick++
      ) {
        trial.update(GameConfig.fixedDt);
      }
      if (trial.state == GameState.caught &&
          trial.baskets == 1 &&
          trial.lastAward!.perfect &&
          !trial.lastAward!.bounce) {
        return drag;
      }
    }
  }
  throw TestFailure('No clean initial shot found through the public core API.');
}

Future<void> _pumpUntil(
  WidgetTester tester,
  HoopFlickGame game,
  GameState state,
) async {
  for (var frame = 0; frame < 240 && game.core.state != state; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(game.core.state, state);
}

Future<void> _captureFirstHoop(
  WidgetTester tester,
  HoopFlickGame game,
  Offset start,
) async {
  final drag = _cleanInitialDrag(game.worldHeight);
  final pixelsPerUnit = game.size.x / GameConfig.worldWidth;
  final gesture = await tester.startGesture(start);
  await gesture.moveBy(Offset(drag.x, -drag.y) * pixelsPerUnit);
  expect(game.core.state, GameState.aiming);
  await gesture.up();
  expect(game.core.state, GameState.flying);
  await _pumpUntil(tester, game, GameState.caught);
}

/// Net strands are drawn in comic ink.
bool _isInk(ByteData pixels, int index) =>
    pixels.getUint8(index + 3) > 245 &&
    pixels.getUint8(index) < 40 &&
    pixels.getUint8(index + 1) < 40 &&
    pixels.getUint8(index + 2) < 40;

Future<int> _netBottom(WidgetTester tester, HoopFlickGame game) async {
  final bottom = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    game.render(ui.Canvas(recorder));
    final picture = recorder.endRecording();
    final width = game.size.x.round();
    final image = await picture.toImage(width, game.size.y.round());
    final pixels = (await image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    ))!;
    final scale = game.size.x / GameConfig.worldWidth;
    final hoop = game.core.launchHoop.position;
    final centerX = hoop.x * scale;
    final rimY = game.size.y - (hoop.y - game.core.cameraBottom) * scale;
    var lowest = -1;
    for (
      var y = math.max(0, rimY.floor());
      y < math.min(image.height, (rimY + 3 * scale).ceil());
      y++
    ) {
      for (
        var x = math.max(0, (centerX - 2 * scale).floor());
        x < math.min(width, (centerX + 2 * scale).ceil());
        x++
      ) {
        final index = (y * width + x) * 4;
        if (_isInk(pixels, index)) {
          lowest = y;
        }
      }
    }
    image.dispose();
    picture.dispose();
    return lowest;
  });
  return bottom!;
}

Future<int> _colorAt(
  WidgetTester tester,
  HoopFlickGame game,
  Vec2 point,
) async {
  return (await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    game.render(ui.Canvas(recorder));
    final picture = recorder.endRecording();
    final width = game.size.x.round();
    final image = await picture.toImage(width, game.size.y.round());
    final pixels = (await image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    ))!;
    final scale = game.size.x / GameConfig.worldWidth;
    final x = (point.x * scale).floor();
    final y = (game.size.y - (point.y - game.core.cameraBottom) * scale)
        .floor();
    final index = (y * width + x) * 4;
    final color =
        (pixels.getUint8(index + 3) << 24) |
        (pixels.getUint8(index) << 16) |
        (pixels.getUint8(index + 1) << 8) |
        pixels.getUint8(index + 2);
    image.dispose();
    picture.dispose();
    return color;
  }))!;
}

Future<double> _rimSlope(WidgetTester tester, HoopFlickGame game) async {
  return (await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    game.render(ui.Canvas(recorder));
    final picture = recorder.endRecording();
    final width = game.size.x.round();
    final image = await picture.toImage(width, game.size.y.round());
    final pixels = (await image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    ))!;
    final scale = game.size.x / GameConfig.worldWidth;
    final hoop = game.core.launchHoop.position;
    final centerX = hoop.x * scale;
    final centerY = game.size.y - (hoop.y - game.core.cameraBottom) * scale;
    final sums = [0.0, 0.0];
    final counts = [0, 0];
    for (var y = (centerY - scale).floor(); y < centerY + scale; y++) {
      for (
        var x = (centerX - 1.2 * scale).floor();
        x < centerX + 1.2 * scale;
        x++
      ) {
        final dx = (x - centerX) / scale;
        if (dx.abs() < .55) continue;
        final index = (y * width + x) * 4;
        final color =
            0xFF000000 |
            (pixels.getUint8(index) << 16) |
            (pixels.getUint8(index + 1) << 8) |
            pixels.getUint8(index + 2);
        if (color == GameConfig.rimColor || color == GameConfig.rimBackColor) {
          final side = dx < 0 ? 0 : 1;
          sums[side] += y;
          counts[side]++;
        }
      }
    }
    image.dispose();
    picture.dispose();
    expect(counts[0], greaterThan(0));
    expect(counts[1], greaterThan(0));
    return sums[1] / counts[1] - sums[0] / counts[0];
  }))!;
}

/// Counts pixels that read clearly against the night sky (all channels
/// well above night #1B1F4A) inside [world] (world units), with the game
/// drawn over a night-colored canvas.
Future<int> _lightPixelsOnNight(
  WidgetTester tester,
  HoopFlickGame game,
  Rect world,
) async {
  return (await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)
      ..drawColor(ComicColors.night, BlendMode.src);
    game.render(canvas);
    final picture = recorder.endRecording();
    final width = game.size.x.round();
    final height = game.size.y.round();
    final image = await picture.toImage(width, height);
    final pixels = (await image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    ))!;
    final scale = game.size.x / GameConfig.worldWidth;
    double screenY(double y) =>
        game.size.y - (y - game.core.cameraBottom) * scale;
    var light = 0;
    for (
      var y = math.max(0, screenY(world.bottom).floor());
      y < math.min(height, screenY(world.top).ceil());
      y++
    ) {
      for (
        var x = math.max(0, (world.left * scale).floor());
        x < math.min(width, (world.right * scale).ceil());
        x++
      ) {
        final i = (y * width + x) * 4;
        if (pixels.getUint8(i) > 90 &&
            pixels.getUint8(i + 1) > 90 &&
            pixels.getUint8(i + 2) > 90) {
          light++;
        }
      }
    }
    image.dispose();
    picture.dispose();
    return light;
  }))!;
}

void main() {
  testWidgets('on Night city the net and the next hoop are drawn light', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    game.darkBackground = true;
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    const half = GameConfig.hoopOpening / 2;
    // The active hoop's net hangs below its rim; the ball is elsewhere.
    final active = game.core.activeHoop.position;
    expect(
      await _lightPixelsOnNight(
        tester,
        game,
        Rect.fromLTRB(
          active.x - half,
          active.y - GameConfig.netDepth,
          active.x + half,
          active.y - 0.15,
        ),
      ),
      greaterThan(20),
      reason: 'active net must stand out from the night sky',
    );
    // The next hoop is pencilled in: dashed rim plus a faint net.
    final next = game.core.nextHoop.position;
    expect(
      await _lightPixelsOnNight(
        tester,
        game,
        Rect.fromLTRB(
          next.x - half - 0.4,
          next.y - 1.2,
          next.x + half + 0.4,
          next.y + 0.6,
        ),
      ),
      greaterThan(20),
      reason: 'next hoop must stand out from the night sky',
    );
    expect(tester.takeException(), isNull);
  });

  for (final direction in [-1.0, 1.0]) {
    testWidgets(
      'rim follows a sideways pull ($direction) and levels for flight',
      (tester) async {
        final game = await bootGame(tester, debugInput: false);
        expect(await _rimSlope(tester, game), closeTo(0, 1));
        final gesture = await tester.startGesture(const Offset(180, 400));
        await gesture.moveBy(Offset(direction * 90, 54));
        await tester.pump();
        expect(game.core.state, GameState.aiming);
        expect((await _rimSlope(tester, game)) * direction, lessThan(-6));
        await gesture.cancel();
        await tester.pump();
        expect(await _rimSlope(tester, game), closeTo(0, 1));
        final launch = await tester.startGesture(const Offset(180, 400));
        await launch.moveBy(Offset(direction * 90, 54));
        await launch.up();
        expect(game.core.state, GameState.flying);
        expect(await _rimSlope(tester, game), closeTo(0, 1));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('the net encloses the ball on an off-center diagonal catch', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    final core = game.core;
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -3));
    final hoop = core.activeHoop.position;
    core.ball.position = hoop + const Vec2(.18, .02);
    core.ball.velocity = const Vec2(10, -10);
    for (var i = 0; i < 20 && core.state == GameState.flying; i++) {
      core.update(GameConfig.fixedDt);
    }
    expect(core.state, GameState.caught);
    expect(core.rimTouched, isFalse);
    expect(core.ball.position.x - hoop.x, greaterThan(.65));
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      game.render(ui.Canvas(recorder));
      final picture = recorder.endRecording();
      final width = game.size.x.round();
      final image = await picture.toImage(width, game.size.y.round());
      final pixels = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      final scale = game.size.x / GameConfig.worldWidth;
      final y =
          (game.size.y - (core.ball.position.y - core.cameraBottom) * scale)
              .floor();
      // Only opaque ink past the ball's own edge pixel can belong to the net
      // (the sprite's outline is at or inside that edge).
      final ballEdge = ((core.ball.position.x + GameConfig.ballRadius) * scale)
          .ceil();
      var netPixels = 0;
      for (
        var x = ballEdge;
        x < math.min(width, ((hoop.x + 2) * scale).ceil());
        x++
      ) {
        if (_isInk(pixels, (y * width + x) * 4)) netPixels++;
      }
      expect(netPixels, greaterThan(0));
      image.dispose();
      picture.dispose();
    });
  });

  testWidgets('a return to the launch basket holds the ball without points', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    final launch = game.core.launchHoop;
    final target = game.core.activeHoop;
    final preview = game.core.nextHoop;
    final gesture = await tester.startGesture(const Offset(180, 400));
    await gesture.moveBy(const Offset(0, 72));
    await gesture.up();
    await _pumpUntil(tester, game, GameState.caught);
    expect(game.core.ballHoop, same(launch));
    expect(game.core.score, 0);
    expect(find.byKey(const Key('shot-feedback')), findsNothing);
    await _pumpUntil(tester, game, GameState.idle);
    expect(game.core.launchHoop, same(launch));
    expect(game.core.activeHoop, same(target));
    expect(game.core.nextHoop, same(preview));
    expect(game.core.cameraBottom, 0);
    expect(game.core.ball.velocity.length, 0);
    final retry = await tester.startGesture(const Offset(180, 400));
    await retry.moveBy(const Offset(-36, 72));
    await retry.up();
    expect(game.core.state, GameState.flying);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the ball enters between the rear and front halves of the rim', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    final rim = game.core.launchHoop.position;
    const rimTop = Vec2(0, GameConfig.rimEllipseHeight / 2);
    expect(await _colorAt(tester, game, rim + rimTop), GameConfig.rimBackColor);
    game.core.ball.position = rim;
    expect(
      await _colorAt(tester, game, rim + rimTop),
      isNot(GameConfig.rimBackColor),
    );
    expect(await _colorAt(tester, game, rim - rimTop), GameConfig.rimColor);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the visible net stretches with the drag and survives a basket', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    final restingBottom = await _netBottom(tester, game);
    expect(restingBottom, greaterThan(0));
    final gesture = await tester.startGesture(const Offset(180, 400));
    await gesture.moveBy(const Offset(-30, 90));
    await tester.pump();
    expect(await _netBottom(tester, game), greaterThan(restingBottom + 8));
    await gesture.cancel();
    await tester.pump();
    expect(await _netBottom(tester, game), closeTo(restingBottom, 1));

    final destination = game.core.activeHoop;
    await _captureFirstHoop(tester, game, const Offset(180, 400));
    await _pumpUntil(tester, game, GameState.idle);
    expect(game.core.launchHoop, same(destination));
    final scale = game.size.x / GameConfig.worldWidth;
    final rimY =
        game.size.y - (destination.position.y - game.core.cameraBottom) * scale;
    expect(await _netBottom(tester, game), greaterThan(rimY + 20));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a scored gesture keeps its basket for the next net launch', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    final initialTarget = game.core.activeHoop;
    final nextTarget = game.core.nextHoop;
    final score = find.byKey(const Key('game-score'));
    expect(tester.widget<Text>(score).data, '0');

    await _captureFirstHoop(tester, game, tester.getCenter(score));
    expect(game.core.baskets, 1);
    expect(game.core.score, 2);
    expect(game.core.lastAward!.perfect, isTrue);
    expect(tester.widget<Text>(score).data, '2');
    final feedback = find.byKey(const Key('shot-feedback'));
    expect(feedback, findsOneWidget);
    expect(find.textContaining('PERFECT ×1'), findsOneWidget);
    expect(find.textContaining('+2'), findsOneWidget);
    expect(find.text('SWISH!'), findsWidgets);

    final settlingTap = await tester.startGesture(tester.getCenter(feedback));
    await settlingTap.moveBy(const Offset(0, 36));
    await settlingTap.up();
    expect(game.core.state, GameState.caught);
    expect(game.activePointer, isNull);

    await _pumpUntil(tester, game, GameState.idle);
    expect(game.core.launchHoop, same(initialTarget));
    expect(game.core.activeHoop.id, nextTarget.id);
    expect(game.core.activeHoop.position.x, nextTarget.position.x);
    expect(game.core.activeHoop.position.y, nextTarget.position.y);
    expect(game.core.nextHoop.id, greaterThan(nextTarget.id));
    expect(game.core.activeHoop.id, isNot(initialTarget.id));
    expect(game.core.cameraBottom, greaterThan(0));
    expect(game.core.score, 2);

    final fresh = await tester.startGesture(tester.getCenter(feedback));
    await fresh.moveBy(const Offset(0, 36));
    expect(game.core.state, GameState.aiming);
    await fresh.up();
    expect(game.core.state, GameState.flying);
    expect(game.core.ball.velocity.y, greaterThan(0));
    expect(game.core.launchHoop, same(initialTarget));
    expect(game.core.launchHoop.impactTime, game.core.simulationTime);
    expect(game.core.launchHoop.impactVelocity.y, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('restart after camera movement preserves the drag dead zone', (
    tester,
  ) async {
    final game = await bootGame(tester);
    const start = Offset(180, 400);
    for (final dragLength in [0.0, GameConfig.minDrag / 2]) {
      await _captureFirstHoop(tester, game, start);
      await _pumpUntil(tester, game, GameState.idle);
      expect(game.core.cameraBottom, greaterThan(GameConfig.maxDrag));

      final miss = await tester.startGesture(start);
      await miss.moveBy(const Offset(72, 72));
      await miss.up();
      expect(game.core.state, GameState.flying);
      expect(game.core.ball.velocity.y, greaterThan(0));
      await _pumpUntil(tester, game, GameState.gameOver);

      final restart = await tester.startGesture(start);
      expect(game.core.cameraBottom, 0);
      if (dragLength > 0) {
        final pixelsPerUnit = game.size.x / GameConfig.worldWidth;
        await restart.moveBy(Offset(0, dragLength * pixelsPerUnit));
        expect(game.core.dragLength, closeTo(dragLength, 1e-10));
      }
      await restart.up();
      expect(game.core.state, GameState.idle);
      expect(game.core.ball.velocity.length, 0);
      expect(game.core.score, 0);
      expect(game.core.baskets, 0);
      expect(game.activePointer, isNull);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('camera movement keeps pointer units and the new launch origin', (
    tester,
  ) async {
    final game = await bootGame(tester, devicePixelRatio: 2);
    final initialBallY = game.core.ball.position.y;
    await _captureFirstHoop(tester, game, const Offset(180, 400));
    await _pumpUntil(tester, game, GameState.idle);
    final seatedY = game.core.ball.position.y;
    expect(seatedY, greaterThan(initialBallY));
    expect(game.core.cameraBottom, greaterThan(0));
    expect(find.textContaining('score=2'), findsOneWidget);

    final start = tester.getCenter(find.byKey(const Key('shot-feedback')));
    final unitsPerPixel = GameConfig.worldWidth / game.size.x;
    final expectedX = start.dx * unitsPerPixel;
    final expectedY =
        game.core.cameraBottom + (game.size.y - start.dy) * unitsPerPixel;
    final gesture = await tester.startGesture(start);
    expect(
      game.pointerEvents.last,
      contains(
        '(${expectedX.toStringAsFixed(2)}, ${expectedY.toStringAsFixed(2)})',
      ),
    );
    await gesture.moveBy(const Offset(0, 36));
    expect(game.core.state, GameState.aiming);
    expect(game.core.dragLength, closeTo(1, 1e-10));
    expect(game.core.drag.x, closeTo(0, 1e-10));
    expect(game.core.drag.y, closeTo(-1, 1e-10));
    expect(game.core.strength, closeTo(1 / GameConfig.maxDrag, 1e-10));
    await gesture.up();
    expect(game.core.state, GameState.flying);
    expect(game.core.ball.velocity.x, closeTo(0, 1e-10));
    expect(
      game.core.ball.velocity.y,
      closeTo(GameConfig.vMax / GameConfig.maxDrag, 1e-10),
    );
    expect(
      game.core.ball.position.y,
      closeTo(seatedY + GameConfig.ballSeatDepth, 1e-10),
    );
    expect(game.core.ball.position.y, greaterThan(initialBallY));
    expect(tester.takeException(), isNull);
  });
}
