import 'dart:math' as math;

import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

/// The drag (from a press at the origin) that flies the ball from where it
/// rests onto [target] and lets it come to rest [offset] half widths from
/// the middle, coming down steeply: it lands a little short, as a player
/// would, so that its roll ends there. With [roll] false it lands on that
/// point instead. Each arc is checked by flying it with the game's own
/// physics, so it never runs into the rock of an island on the way; the
/// lowest arc that works is used. It follows the gravity, launch speed and
/// ground of the world the round is in. Over the Moon, where nothing has a
/// level top, any throw that ends up at rest on the target will do.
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
        final there = target.x;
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
        // What floats over the Moon has no level top: hop and roll it out.
        if (core.world.drifts) {
          if (core.predictRest(drag)?.island == target) return drag;
          continue;
        }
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

/// The throw that takes the ball furthest from the wizards of the Wizard
/// Stadium: of a fan of throws, each flown with the game's physics while
/// the wizards close in, the one whose closest call is the widest, landing
/// well away from them. Null when the ball cannot be thrown.
Vec2? bestEscape(GameSession core) {
  final from = core.airborne ? core.ball.position : core.launchOrigin;
  if (core.state != GameState.idle &&
      (core.state != GameState.flying || core.airThrows == 0)) {
    return null;
  }
  Vec2? best;
  var bestRoom = double.negativeInfinity;
  for (final strength in [1.2, 1.7, 2.2, 2.8]) {
    for (var degrees = 10; degrees <= 170; degrees += 10) {
      final a = degrees * math.pi / 180;
      final drag = Vec2(-math.cos(a), -math.sin(a)) * strength;
      final landing = core.predictLanding(drag);
      if (landing == null) continue;
      final end = Vec2(landing.touch.x, landing.touch.top + 0.4);
      final speed = drag * (-core.launchSpeed / GameConfig.maxDrag);
      final time = ((landing.touch.x - from.x) / speed.x).abs().clamp(0.1, 3.0);
      var room = double.infinity;
      for (final chaser in core.chasers) {
        // One in pursuit follows the ball; the others do what they began.
        var hunter = chaser.position;
        for (var t = 0.05; t < time + 0.4; t += 0.05) {
          final at = t >= time
              ? end
              : from + speed * t - Vec2(0, core.gravity * t * t / 2);
          final to = at - hunter;
          if (to.length > 1e-6) {
            hunter =
                hunter + to * math.min(1, chaseSpeed(core) * 0.05 / to.length);
          }
          final there = chaser.mode == ChaserMode.chasing
              ? hunter
              : _expected(core, chaser, t);
          room = math.min(room, (at - there).length);
        }
      }
      // Clear of them all the way is enough; after that, land far off.
      final far = core.chasers
          .map((chaser) => (end - chaser.position).length)
          .fold(double.infinity, math.min);
      room = math.min(room, 1.0) * 20 + math.min(far, 5.0);
      if (room > bestRoom) {
        bestRoom = room;
        best = drag;
      }
    }
  }
  return best;
}

/// How fast the wizards fly now.
double chaseSpeed(GameSession core) =>
    GameConfig.chaseSpeedStart +
    (GameConfig.chaseSpeedEnd - GameConfig.chaseSpeedStart) *
        core.chaseProgress;

/// Where [chaser], unless it is in pursuit, will be [t] seconds from now.
Vec2 _expected(GameSession core, Chaser chaser, double t) {
  final since = core.simulationTime - chaser.since;
  switch (chaser.mode) {
    case ChaserMode.aiming:
      final lunge = math.min(
        t - (core.chaseAim - since),
        GameConfig.chaseDiveTime,
      );
      final line = chaser.target - chaser.position;
      if (lunge <= 0 || line.length < 1e-6) return chaser.position;
      return chaser.position +
          line * (GameConfig.chaseDive * lunge / line.length);
    case ChaserMode.diving:
      final left = math.min(t, GameConfig.chaseDiveTime - since);
      return chaser.position + chaser.velocity * left;
    case ChaserMode.chasing:
    case ChaserMode.resting:
    case ChaserMode.leaving:
      return chaser.position;
  }
}

/// Holds out against the wizards of the Wizard Stadium for [seconds], or
/// until the chase is won, jumping away whenever one gets near. Returns the
/// jumps it took, or null if the ball was caught.
int? holdOut(GameSession core, {double seconds = double.infinity}) {
  final until = core.simulationTime + seconds;
  var jumps = 0;
  while (!core.chaseWon && core.simulationTime < until) {
    if (core.state == GameState.gameOver) return null;
    final near = core.chasers.any(
      (chaser) => switch (chaser.mode) {
        // Winding up: jump once it has picked its spot, a beat later.
        ChaserMode.aiming => core.simulationTime - chaser.since > 0.15,
        ChaserMode.chasing =>
          (chaser.position - core.ball.position).length < 1.8,
        _ => false,
      },
    );
    // In the air a throw is saved for when one is about to have the ball.
    final close =
        core.airborne &&
        core.chasers.any((chaser) {
          final to = core.ball.position - chaser.position;
          return chaser.catches && to.length < 1.5;
        });
    if (core.airborne ? close : near) {
      if (bestEscape(core) case final drag?) {
        core.beginAim(const Vec2.zero());
        core.releaseAim(drag);
        jumps++;
      }
    }
    core.update(0.05);
  }
  return jumps;
}
