import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game/hoop_flick_game.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'input_widget_test.dart' show bootGame;
import 'island_helpers.dart';

void main() {
  /// Share of the flag's cloth that meteorites and the ball cover.
  double covered(HoopFlickGame game) {
    final core = game.core;
    final cloth = game.flagCloth!;
    final unit = game.unit;
    double down(double y) => game.size.y - (y - core.cameraBottom) * unit;
    var hidden = 0;
    const steps = 20;
    for (var i = 0; i < steps; i++) {
      for (var j = 0; j < steps; j++) {
        final x = (cloth.left + cloth.width * (i + 0.5) / steps) / unit;
        final y = cloth.top + cloth.height * (j + 0.5) / steps;
        final behind =
            y > game.size.y ||
            (Vec2(x, core.cameraBottom + (game.size.y - y) / unit) -
                        core.ball.position)
                    .length <
                core.ballRadius ||
            core.islands.any((island) {
              final body = core.bodyOf(island, core.world);
              final column =
                  body.origin +
                  ((x - island.x) * GameConfig.islandPixelsPerUnit).floor();
              if (column < 0 || column >= body.top.length) return false;
              if (body.top[column] < 0) return false;
              return y > down(island.top) &&
                  y <
                      down(
                        island.top -
                            (body.bottom[column] + 1) /
                                GameConfig.islandPixelsPerUnit,
                      );
            });
        if (behind) hidden++;
      }
    }
    return hidden / (steps * steps);
  }

  testWidgets('a round on the Moon starts beside the flag on the hill', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    for (var seed = 1; seed <= 25; seed++) {
      game.core.seed = seed;
      game.restart(world: WorldId.moon);
      await tester.pump(const Duration(milliseconds: 16));
      final cloth = game.flagCloth!;
      expect(covered(game), 0, reason: 'seed $seed');
      // It stands on the hill, within a few units of the ball.
      expect(cloth.center.dx / game.unit, inInclusiveRange(0.7, 4.6));
      expect(cloth.bottom, lessThan(game.size.y * 0.75));
    }
    game.restart();
    expect(game.flagCloth, isNull, reason: 'only on the Moon');
    expect(tester.takeException(), isNull);
  });

  testWidgets('meteorites leave the flag in view on the way to the Moon', (
    tester,
  ) async {
    final game = await bootGame(tester, debugInput: false);
    final core = game.core;
    final shares = <double>[];
    for (var seed = 1; seed <= 25; seed++) {
      core.seed = seed;
      game.restart();
      for (var hop = 0; hop < 2 + seed % 6; hop++) {
        jumpToNext(core);
      }
      core.update(1);
      final portal = core.openPortal(destination: WorldId.moon);
      core.beginAim(const Vec2.zero());
      core.releaseAim(const Vec2(0, -3));
      core.ball.position = Vec2(portal.x, portal.y - 0.3);
      core.ball.velocity = const Vec2(0, 12);
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(core.world, WorldId.moon);
      shares.add(covered(game));
    }
    final clear = shares.where((share) => share < 0.05).length;
    expect(clear, greaterThanOrEqualTo(23), reason: '$shares');
    expect(tester.takeException(), isNull);
  });
}
