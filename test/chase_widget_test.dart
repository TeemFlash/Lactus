import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'input_widget_test.dart' show bootGame;

void main() {
  testWidgets('the stadium counts down the chase, warns of a dive, and shows '
      'the wizard flying off with a caught ball before the card', (
    tester,
  ) async {
    // What the screen asks the phone for.
    final turns = <List<Object?>>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setPreferredOrientations') {
        turns.add(call.arguments as List<Object?>);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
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
    // The game waits, covered, until the phone has turned.
    for (var i = 0; i < 200 && !game.turning; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(core.world, WorldId.stadium);
    expect(game.turning, isTrue);
    await frames(1);
    expect(turns.last, [
      'DeviceOrientation.landscapeLeft',
      'DeviceOrientation.landscapeRight',
    ]);
    final waited = core.simulationTime;
    await frames(5);
    expect(core.simulationTime, waited);
    final upright = tester.view.physicalSize;
    tester.view.physicalSize = Size(upright.height, upright.width);
    addTearDown(tester.view.resetPhysicalSize);
    await frames(2);
    expect(game.turning, isFalse);
    await frames(60);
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
    // A touch starts a new round in the same place, still on its side; the
    // main menu stands the screen up again.
    final touch = await tester.startGesture(
      tester.getCenter(find.byType(Overlay).first) + const Offset(0, 60),
    );
    await touch.up();
    await frames(3);
    expect(core.world, WorldId.stadium);
    expect(core.state, GameState.idle);
    expect(core.catcher, isNull);
    expect(core.chasers, hasLength(GameConfig.chasers));
    expect(turns.last, isNot(['DeviceOrientation.portraitUp']));
    await tester.tap(find.byKey(const Key('pause-game')));
    await frames(20);
    final home = find.byKey(const Key('go-home'));
    await tester.ensureVisible(home);
    await tester.tap(home);
    await frames(3);
    expect(core.world, WorldId.home);
    expect(turns.last, ['DeviceOrientation.portraitUp']);
    expect(tester.takeException(), isNull);
  });
}
