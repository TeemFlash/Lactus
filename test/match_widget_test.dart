import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'input_widget_test.dart' show bootGame;
import 'island_helpers.dart';

void main() {
  testWidgets('the arena turns the phone, shows the points of the match, and '
      'after a lost one who caught the winged ball before the card', (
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

    await tester.tap(find.byKey(const Key('pause-game')));
    await frames(20);
    await tester.tap(find.byKey(const Key('go-home')));
    await frames(20);
    await tester.tap(find.byKey(const Key('open-modes')));
    await frames(20);
    final card = find.byKey(const Key('mode-match'));
    await tester.ensureVisible(card);
    await tester.tap(card);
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
    // The points of both teams.
    String points(String key) =>
        tester.widget<Text>(find.byKey(Key(key))).data!;
    expect(find.byKey(const Key('match-badge')), findsOneWidget);
    expect((points('match-home'), points('match-away')), ('0', '0'));
    // A goal shows at once, and is heard and scored like a landing.
    await frames((GameConfig.matchWake / 0.016).ceil());
    final match = core.match!;
    final score = core.score;
    match
      ..holder = null
      ..ball = ringsOf(Team.away)[1] - const Vec2(0.1, 0)
      ..ballVelocity = const Vec2(12, 0);
    await frames(3);
    expect(points('match-home'), '10');
    expect(core.score, greaterThan(score));
    // A drag anywhere on the screen throws the ball.
    while (match.phase != MatchPhase.play) {
      await frames(1);
    }
    match.holder = match.flyers.firstWhere(
      (f) => f.team == Team.home && f.role == Role.striker,
    );
    final drag = await tester.startGesture(
      tester.getCenter(find.byType(Overlay).first),
    );
    await drag.moveBy(const Offset(-80, 40));
    await frames(1);
    expect(core.state, GameState.aiming);
    expect(match.holder, isNotNull);
    await drag.up();
    expect(match.holder, isNull);
    expect(match.ballVelocity.x, greaterThan(0));
    // The others catch the winged ball: they are seen with it, then the card says
    // how it ended.
    winMatch(core, team: Team.away);
    await frames(2);
    expect(core.state, GameState.gameOver);
    expect(game.matchEnding, isTrue);
    expect(find.byKey(const Key('game-over-match')), findsNothing);
    expect(points('match-away'), '150');
    await frames((HoopFlickGame.matchEnd / 0.016).ceil() + 2);
    expect(game.matchEnding, isFalse);
    expect(find.byKey(const Key('match-badge')), findsNothing);
    expect(find.textContaining('10 : 150'), findsOneWidget);
    // A touch starts a new round in the same place, still on its side; the
    // main menu stands the screen up again.
    final touch = await tester.startGesture(
      tester.getCenter(find.byType(Overlay).first) + const Offset(0, 60),
    );
    await touch.up();
    await frames(3);
    expect(core.world, WorldId.stadium);
    expect(core.state, GameState.idle);
    expect(core.match!.homePoints, 0);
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
