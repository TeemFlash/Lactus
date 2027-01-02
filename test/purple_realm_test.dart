import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Image;
import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'island_helpers.dart';

/// Alfheim, the purple realm below the city of Asgard: the city and the four
/// portals at the end of the road are already there above it.
void main() {
  Future<HoopFlickGame> boot(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final game = HoopFlickGame();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: GameWidget(game: game),
      ),
    );
    await tester.runAsync(() async => game.toBeLoaded());
    await tester.pump();
    game.core
      ..portalsEnabled = true
      ..strayPortalChance = 0;
    return game;
  }

  void frame(HoopFlickGame game) {
    game.update(1 / 60);
    final recorder = PictureRecorder();
    game.renderTree(Canvas(recorder));
    recorder.endRecording().dispose();
  }

  Future<void> wait(WidgetTester tester) => tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );

  testWidgets('the backdrop of Alfheim and Asgard stays, whatever the portals '
      'above lead to', (tester) async {
    final game = await boot(tester);
    final core = game.core;
    var crowded = 0;
    // In three of these every portal leads to a world of many pictures.
    for (final round in const [5, 9, 10, 17, 18]) {
      game.restart(world: WorldId.asgard, realm: Realm.alfheim);
      // Where the portals lead hangs on this: the same on every run.
      core.roundSeed = round;
      for (final realm in [Realm.alfheim, Realm.asgard]) {
        while (core.portals.isEmpty || core.realm != realm) {
          jumpToNext(core);
        }
        if (core.portals.every((portal) => portal.destination.isMyth)) {
          crowded++;
        }
        // Until all is there and nothing more is read, however slow the
        // machine is.
        var loads = -1;
        for (var i = 0, still = 0; i < 300 && still < 15; i++) {
          frame(game);
          await wait(tester);
          still = game.mythArt!.has(realm.name) && game.mythArt!.loads == loads
              ? still + 1
              : 0;
          loads = game.mythArt!.loads;
        }
        for (var i = 0; i < 20; i++) {
          frame(game);
          expect(game.mythArt!.has(realm.name), isTrue);
          await wait(tester);
        }
        expect(game.mythArt!.loads, loads, reason: 'nothing is read again');
      }
    }
    expect(
      crowded,
      greaterThan(0),
      reason: 'with new worlds other rounds may have to be picked above',
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('islands that could not be made come back on the next frame', (
    tester,
  ) async {
    final game = await boot(tester);
    game.restart(world: WorldId.asgard, realm: Realm.alfheim);
    frame(game);
    expect(game.islandSpriteCount, greaterThan(0));
    // Far too large for any phone.
    game.spoilIslands(() {
      final recorder = PictureRecorder();
      Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 9, 9), Paint());
      return recorder.endRecording().toImageSync(1000000, 1000000);
    });
    await wait(tester);
    frame(game);
    expect(game.islandSpriteCount, 0, reason: 'the broken ones are gone');
    frame(game);
    expect(game.islandSpriteCount, greaterThan(0));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
