import 'dart:math' as math;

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

  test('rows of islands keep rising and get harder', () {
    for (var seed = 1; seed <= 30; seed++) {
      final core = GameSession(seed: seed)..resize(20);
      while (core.islands.last.road < 50) {
        jumpToNext(core);
      }
      final rows = <int, List<Island>>{};
      for (final island in core.islands) {
        rows.putIfAbsent(island.road, () => []).add(island);
      }
      for (final MapEntry(key: road, value: row) in rows.entries) {
        final below = rows[road - 1];
        if (below == null) continue;
        final gap = row.first.top - below.first.top;
        expect(gap, greaterThanOrEqualTo(GameConfig.islandGapEasyMin - 1e-9));
        expect(gap, lessThanOrEqualTo(GameConfig.islandGapHardMax + 1e-9));
        for (final island in row) {
          expect(
            (island.top - row.first.top).abs(),
            lessThanOrEqualTo(GameConfig.ringRise + 1e-9),
          );
          // Never over rock: the ball can rise from every island freely.
          for (final under in below) {
            final apart = (island.x - under.x) % GameConfig.ringWidth;
            expect(
              math.min(apart, GameConfig.ringWidth - apart),
              greaterThan(island.halfWidth + under.halfWidth + 0.3),
              reason: 'seed $seed, row $road',
            );
          }
        }
        // Past the ramp islands are narrower.
        if (road <= GameConfig.difficultyIslands) continue;
        for (final island in row) {
          expect(
            island.halfWidth,
            lessThanOrEqualTo(GameConfig.islandHalfWidthMin * 1.12 + 1e-9),
          );
        }
      }
    }
  });

  test('a portal hangs clear of the next island and on the screen', () {
    for (var seed = 1; seed <= 30; seed++) {
      for (var jumps = 0; jumps < 6; jumps++) {
        final where = 'seed $seed after $jumps jumps';
        final core = GameSession(seed: seed)..resize(20);
        for (var i = 0; i < jumps; i++) {
          jumpToNext(core);
        }
        final portal = core.openPortal();
        final next = core.nextIsland!;
        expect(
          (portal.x - core.ball.position.x).abs() + portal.radius,
          lessThan(GameConfig.worldWidth / 2),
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
