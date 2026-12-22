import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

/// The drag (from a press at the origin) that flies the ball from where it
/// rests onto [target] and lets it come to rest [offset] half widths from
/// the middle, coming down steeply: it lands a little short, as a player
/// would, so that its roll ends there. With [roll] false it lands on that
/// point instead. Each arc is checked by flying it with the game's own
/// physics, so it never runs into the rock of an island on the way; the
/// lowest arc that works is used. It follows the gravity, launch speed and
/// ground of the world the round is in.
/// Where [island] will be [ahead] seconds from now: a flying broom of the
/// Wizard Stadium moves on its schedule; other islands are taken to stay
/// where they are.
double islandXAhead(GameSession core, Island island, double ahead) {
  if (!core.world.flies || island.end) return island.x;
  final h = GameSession.hash(island.seed);
  final side = (h >> 16).isEven ? 1 : -1;
  final t = core.simulationTime + ahead - island.motionStart;
  return island.baseX + side * GameConfig.flyX * GameSession.flyAt(t, h);
}

Vec2 dragOnto(
  GameSession core,
  Island target, {
  double offset = 0,
  bool roll = true,
}) {
  final from = core.launchOrigin;
  final top = core.launchSpeed;
  final gravity = core.gravity;
  Vec2? fallback;
  for (final shift in [0.0, 0.25, -0.25, 0.5, -0.5]) {
    final y = target.top + GameConfig.ballRadius;
    for (final steepness in [-5.0, -2.5, -8.0]) {
      final steep = steepness * core.world.speedScale;
      for (var t = 0.25; t < 4.5; t += 0.01) {
        final there = islandXAhead(core, target, t);
        final aim =
            there + (offset + shift).clamp(-0.85, 0.85) * target.halfWidth;
        var x = aim;
        var vx = (x - from.x) / t;
        if (roll) {
          // Land short of the mark by the length of the roll that follows.
          for (var i = 0; i < 4; i++) {
            final speed = vx * core.rollKeep;
            final rolled = speed.abs() <= GameConfig.rollStopSpeed
                ? 0.0
                : speed * speed.abs() / (2 * core.rollFriction);
            x = aim - rolled;
            vx = (x - from.x) / t;
          }
          if ((x - there).abs() > target.halfWidth) continue;
        }
        final vy = (y - from.y) / t + gravity * t / 2;
        if (vy - gravity * t > steep) continue;
        final velocity = Vec2(vx, vy);
        if (velocity.length > top * 0.98) continue;
        final drag = velocity * (-GameConfig.maxDrag / top);
        final landing = core.predictLanding(drag);
        if (landing == null || landing.touch.island != target) continue;
        // Where the roll after it ends, roughly.
        final along = landing.velocity.x * core.rollKeep;
        final rolled = along.abs() <= GameConfig.rollStopSpeed
            ? 0.0
            : along * along.abs() / (2 * core.rollFriction);
        final rest = landing.touch.x + (roll ? rolled : 0);
        if ((rest - there).abs() > target.halfWidth - 0.05) continue;
        // Close to the mark; otherwise kept in case nothing better turns up.
        if ((rest - aim).abs() > 0.12 * target.halfWidth) {
          fallback ??= drag;
          continue;
        }
        return drag;
      }
    }
  }
  if (fallback != null) return fallback;
  throw StateError('Island ${target.id} is out of reach');
}

/// Lets the current flight finish, and a roll after it; returns the
/// ticks it took.
int settle(GameSession core, {int limit = 2400}) {
  var ticks = 0;
  while ((core.state == GameState.flying || core.rolling) && ticks < limit) {
    core.update(GameConfig.fixedDt);
    ticks++;
  }
  return ticks;
}

/// Flings the ball onto the next island through the public input API and
/// returns the island it was aimed at. With [roll] false it lands on the
/// aimed point rather than coming to rest there.
Island jumpToNext(GameSession core, {double offset = 0, bool roll = true}) {
  final target = core.nextIsland!;
  final drag = dragOnto(core, target, offset: offset, roll: roll);
  core.beginAim(const Vec2.zero());
  core.releaseAim(drag);
  settle(core);
  return target;
}

/// Holds out against the wizards of the Wizard Stadium for [seconds], or
/// until the chase is won: waits on its broom and jumps on to the next one
/// whenever a wizard takes aim at it or its broom starts to crumble.
/// Returns the jumps it took.
int holdOut(GameSession core, {double seconds = double.infinity}) {
  final until = core.simulationTime + seconds;
  var jumps = 0;
  while (!core.chaseWon && core.simulationTime < until) {
    if (core.state == GameState.gameOver) {
      throw StateError('The ball was caught after $jumps jumps');
    }
    final aimed = core.chasers.any(
      (chaser) =>
          chaser.mode == ChaserMode.aiming &&
          (chaser.target - core.ball.position).length < 2,
    );
    if (aimed || core.standing?.crumbleStart != null) {
      jumpToNext(core);
      jumps++;
    } else {
      core.update(0.05);
    }
  }
  return jumps;
}
