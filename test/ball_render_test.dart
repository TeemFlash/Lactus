import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';

/// Renders a marker drawn in sprite space at [marker] (y down, like an
/// image) for a ball at world (50, 50) turned by [angle], through the same
/// y-up world transform the game uses, and returns the marker's screen
/// centroid.
Future<ui.Offset> _markerOnScreen(double angle, ui.Offset marker) async {
  const size = 100;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  // Same outer transform as HoopFlickGame.render: the world points up.
  canvas.translate(0, size.toDouble());
  canvas.scale(1, -1);
  canvas.translate(50, 50);
  orientBallSprite(canvas, angle);
  canvas.drawRect(
    ui.Rect.fromCenter(center: marker, width: 8, height: 8),
    ui.Paint()..color = const ui.Color(0xFFFF0000),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  var sumX = 0.0, sumY = 0.0, count = 0;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final i = (y * size + x) * 4;
      if (pixels.getUint8(i) > 200 && pixels.getUint8(i + 3) > 200) {
        sumX += x;
        sumY += y;
        count++;
      }
    }
  }
  image.dispose();
  picture.dispose();
  expect(count, greaterThan(0));
  return ui.Offset(sumX / count, sumY / count);
}

void main() {
  test('the ball sprite is drawn upright at angle 0', () async {
    // The top of the image stays at the top of the screen.
    final top = await _markerOnScreen(0, const ui.Offset(0, -25));
    expect(top.dx, closeTo(50, 2));
    expect(top.dy, closeTo(25, 2));
  });

  test('a counter-clockwise world angle turns the sprite counter-clockwise '
      'on screen', () async {
    // The sprite's right edge moves to the top after a CCW quarter turn.
    final right = await _markerOnScreen(math.pi / 2, const ui.Offset(25, 0));
    expect(right.dx, closeTo(50, 2));
    expect(right.dy, closeTo(25, 2), reason: 'marker must rise, not drop');
  });

  test('a rightward release spins the drawn ball backwards', () async {
    final session = GameSession()..resize(20);
    session.beginAim(const Vec2.zero());
    session.releaseAim(Vec2(-GameConfig.maxDrag * 0.4, -GameConfig.maxDrag));
    expect(session.ball.velocity.x, greaterThan(0));
    for (var i = 0; i < 6; i++) {
      session.update(GameConfig.fixedDt);
    }
    final angle = session.ball.angle;
    expect(angle, greaterThan(0));
    // Backspin on a ball moving right: its top turns back to the left.
    final top = await _markerOnScreen(angle, const ui.Offset(0, -25));
    expect(top.dx, lessThan(50));
  });
}
