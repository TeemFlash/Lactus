import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

void main() {
  for (final height in [40 / 3, 65 / 3]) {
    for (final seed in [0, 17, 42]) {
      test('100 spaced hoops are playable at height $height, seed $seed', () {
        final game = GameSession(seed: seed)..resize(height);
        for (var round = 0; round < 100; round++) {
          final reason = 'round $round';
          final delta = game.activeHoop.position - game.launchOrigin;
          final nextDelta = game.nextHoop.position - game.activeHoop.position;
          for (final gap in [delta, nextDelta]) {
            expect(
              gap.x.abs(),
              greaterThanOrEqualTo(GameConfig.hoopHorizontalGapMin - 1e-8),
              reason: reason,
            );
            expect(
              gap.y,
              inInclusiveRange(GameConfig.hoopGapMin, GameConfig.hoopGapMax),
              reason: reason,
            );
          }
          for (final hoop in [game.activeHoop, game.nextHoop]) {
            expect(
              hoop.position.x,
              inInclusiveRange(GameConfig.hoopXMin, GameConfig.hoopXMax),
              reason: reason,
            );
            expect(
              hoop.position.x <=
                      GameConfig.hoopXMin + GameConfig.hoopSideZoneWidth ||
                  hoop.position.x >=
                      GameConfig.hoopXMax - GameConfig.hoopSideZoneWidth,
              isTrue,
              reason:
                  'a preview hoop must stay clear of the central score: $reason',
            );
            expect(
              hoop.position.y - game.cameraBottom,
              lessThanOrEqualTo(height - GameConfig.hoopTopMargin + 1e-8),
              reason: reason,
            );
          }

          // A high arc must clear the underside before entering from above.
          const speedSquared = GameConfig.vMax * GameConfig.vMax;
          const gravity = GameConfig.gravity;
          final discriminant =
              speedSquared * speedSquared -
              gravity *
                  (gravity * delta.x * delta.x + 2 * delta.y * speedSquared);
          expect(discriminant, greaterThan(0), reason: reason);
          final angle = math.atan2(
            speedSquared + math.sqrt(discriminant),
            gravity * delta.x.abs(),
          );
          final drag =
              Vec2(-math.cos(angle) * delta.x.sign, -math.sin(angle)) *
              GameConfig.maxDrag;
          expect(game.beginAim(const Vec2.zero()), isTrue, reason: reason);
          expect(game.releaseAim(drag), isTrue, reason: reason);
          for (
            var tick = 0;
            tick < 480 && game.state == GameState.flying;
            tick++
          ) {
            game.update(GameConfig.fixedDt);
          }
          expect(game.state, GameState.caught, reason: reason);
          expect(game.baskets, round + 1, reason: reason);
          expect(game.lastAward!.perfect, isTrue, reason: reason);
          expect(game.lastAward!.bounce, isFalse, reason: reason);
          game.update(GameConfig.cameraTime);
          expect(game.state, GameState.idle, reason: reason);
        }
      });
    }
  }
}
