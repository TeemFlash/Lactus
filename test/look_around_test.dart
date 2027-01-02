import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/data/player_profile.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'input_widget_test.dart' show startClassic;
import 'menu_flow_test.dart' show boot, hop;

void main() {
  testWidgets('the pause menu lets the player look all round Egypt', (
    tester,
  ) async {
    final game = await boot(tester, PlayerProfile());
    await tester.runAsync(game.loadBackdrops);
    await startClassic(tester);
    game.restart(world: WorldId.sands);
    await tester.pump();
    expect(game.viewTurn, 0);

    // The world turns with the ball as it goes round.
    await hop(tester, game);
    await hop(tester, game);
    for (var i = 0; i < 120; i++) {
      game.update(1 / 60);
    }
    final turned = game.viewTurn;
    expect(turned.abs(), greaterThan(5));

    await tester.tap(find.byKey(const Key('pause-game')));
    await tester.pump();
    final time = game.core.simulationTime;
    await tester.tap(find.byKey(const Key('look-around')));
    await tester.pump();
    expect(game.looking, isTrue);
    expect(find.byKey(const Key('menu-pause')), findsNothing);

    // The view follows the finger, then glides on and comes to rest.
    await tester.timedDrag(
      find.byKey(const Key('look-view')),
      const Offset(-200, 0),
      const Duration(milliseconds: 200),
    );
    final dragged = game.viewTurn;
    expect(dragged, greaterThan(turned + 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.viewTurn, greaterThan(dragged));

    // Meanwhile the round stood still, and it goes on where it was.
    expect(game.core.simulationTime, time);
    await tester.tap(find.byKey(const Key('look-close')));
    await tester.pump();
    expect(game.looking, isFalse);
    expect(game.paused, isTrue);
    expect(game.viewTurn, turned);
    await tester.tap(find.byKey(const Key('resume-game')));
    await tester.pump();
    expect(game.paused, isFalse);
  });

  testWidgets('a match has nothing to look round', (tester) async {
    final game = await boot(tester, PlayerProfile());
    await tester.runAsync(game.loadBackdrops);
    await startClassic(tester);
    game.core.mode = GameMode.match;
    game.restart(world: WorldId.stadium);
    await tester.pump();
    await tester.tap(find.byKey(const Key('pause-game')));
    await tester.pump();
    expect(find.byKey(const Key('look-around')), findsNothing);
  });
}
