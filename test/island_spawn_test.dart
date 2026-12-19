import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

import 'island_helpers.dart';

void main() {
  test('every island can be reached from the one below it', () {
    for (final height in [16.0, 20.0, 24.0]) {
      for (var seed = 1; seed <= 20; seed++) {
        final core = GameSession(seed: seed)..resize(height);
        for (var jump = 0; jump < 60; jump++) {
          final where = 'height $height, seed $seed, jump $jump';
          final target = core.nextIsland;
          expect(target, isNotNull, reason: where);
          jumpToNext(core);
          expect(core.state, GameState.idle, reason: where);
          expect(core.standing, same(target), reason: where);
        }
        expect(core.misses, 0);
        expect(core.landings, 60);
        expect(core.score, greaterThanOrEqualTo(60));
      }
    }
  });

  test('islands stay on screen, keep rising and get harder', () {
    for (var seed = 1; seed <= 30; seed++) {
      final core = GameSession(seed: seed)..resize(20);
      // Climb until a hundred islands have been made.
      while (core.islands.last.id < 100) {
        jumpToNext(core);
      }
      final islands = core.islands;
      for (var i = 0; i < islands.length; i++) {
        final island = islands[i];
        expect(
          island.left,
          greaterThanOrEqualTo(GameConfig.islandEdgeMargin - 1e-9),
        );
        expect(
          island.right,
          lessThanOrEqualTo(
            GameConfig.worldWidth - GameConfig.islandEdgeMargin + 1e-9,
          ),
        );
        if (i == 0) continue;
        final below = islands[i - 1];
        final gap = island.top - below.top;
        expect(gap, greaterThanOrEqualTo(GameConfig.islandGapEasyMin - 1e-9));
        expect(gap, lessThanOrEqualTo(GameConfig.islandGapHardMax + 1e-9));
        // Never straight above: the next island is always a sideways hop.
        expect(
          (island.x - below.x).abs(),
          greaterThan(GameConfig.islandShiftMin * 0.5),
        );
      }
      // Past the ramp islands are narrower and further apart.
      final late = islands.where((island) => island.id > 50).toList();
      for (final island in late) {
        expect(
          island.halfWidth,
          lessThanOrEqualTo(GameConfig.islandHalfWidthMin * 1.12 + 1e-9),
        );
      }
    }
  });

  test('a portal hangs clear of the next island and inside the screen', () {
    for (var seed = 1; seed <= 30; seed++) {
      for (var jumps = 0; jumps < 6; jumps++) {
        final where = 'seed $seed after $jumps jumps';
        final core = GameSession(seed: seed)..resize(20);
        for (var i = 0; i < jumps; i++) {
          jumpToNext(core);
        }
        final portal = core.openPortal();
        final next = core.nextIsland!;
        expect(portal.x - portal.radius, greaterThan(0), reason: where);
        expect(
          portal.x + portal.radius,
          lessThan(GameConfig.worldWidth),
          reason: where,
        );
        expect(
          portal.y - portal.radius,
          greaterThan(core.standingTop),
          reason: where,
        );
        // Off to the side of the island the ball is meant to land on.
        final gap = (portal.x - portal.x.clamp(next.left, next.right)).abs();
        expect(gap, greaterThan(portal.radius), reason: where);
      }
    }
  });
}
