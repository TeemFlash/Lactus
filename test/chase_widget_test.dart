import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'input_widget_test.dart' show bootGame;

void main() {
  testWidgets('the stadium counts down the chase, warns of a dive, and shows '
      'the wizard flying off with a caught ball before the card', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    final core = game.core;
    Future<void> frames(int count) async {
      for (var i = 0; i < count; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    final portal = core.openPortal(destination: WorldId.stadium);
    core.beginAim(const Vec2.zero());
    core.releaseAim(const Vec2(0, -3));
    core.ball.position = Vec2(portal.x, portal.y - 0.3);
    core.ball.velocity = const Vec2(0, 12);
    await frames(120);
    expect(core.world, WorldId.stadium);
    expect(core.state, GameState.idle);
    // The clock of the chase, and what to do.
    final clock = find.byKey(const Key('chase-clock'));
    expect(find.byKey(const Key('chase-badge')), findsOneWidget);
    expect(tester.widget<Text>(clock).data, contains('0:'));
    expect(find.textContaining('30'), findsWidgets);
    // A wizard takes aim: the hint says to jump.
    for (var i = 0; i < 600 && !game.diveWarning; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.diveWarning, isTrue);
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.textContaining('прыгай'), findsOneWidget);
    // Left where it is, the ball is caught. The wizard flies off with it
    // first; then the card says what happened.
    for (var i = 0; i < 600 && core.state != GameState.gameOver; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(core.catcher, isNotNull);
    await frames(2);
    expect(game.carryingOff, isTrue);
    expect(find.byKey(const Key('game-over-caught')), findsNothing);
    expect(find.byKey(const Key('chase-badge')), findsNothing);
    await frames((HoopFlickGame.catchShow / 0.016).ceil() + 2);
    expect(game.carryingOff, isFalse);
    expect(find.byKey(const Key('game-over-caught')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
