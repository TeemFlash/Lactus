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
      final steep = steepness * core.rules.speedScale;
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
        final pull = velocity * (-GameConfig.maxDrag / top);
        // In the Land of Spirits left is right.
        final drag = core.rules.mirrors ? Vec2(-pull.x, pull.y) : pull;
        final landing = core.predictLanding(drag);
        if (landing == null || landing.touch.island != target) continue;
        // Where there is no level top, or the island springs, moves or the
        // wind blows, the hops and the roll are played out.
        final rules = core.rules;
        if (rules.heels) {
          // It is held as soon as it is down: see [settle].
          if ((landing.touch.x - there).abs() < target.halfWidth * 0.75) {
            return drag;
          }
          continue;
        }
        if (rules.moves ||
            rules.springs ||
            target.realm != core.realm ||
            rules.windy ||
            rules.swims ||
            rules.wishes ||
            rules.dice ||
            core.world == WorldId.moon) {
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
  if (_searchDrag(core, target) case final drag?) return drag;
  throw StateError('Island ${target.id} is out of reach');
}

/// Wind and water bend the arcs: tries drags one after another instead.
Vec2? _searchDrag(GameSession core, Island target) {
  for (var pull = GameConfig.maxDrag; pull > 1.4; pull -= 0.15) {
    for (var lean = 0.0; lean < 1.2; lean += 0.04) {
      for (final side in [-1, 1]) {
        final drag = Vec2(side * pull * math.sin(lean), -pull * math.cos(lean));
        if (core.predictLanding(drag)?.touch.island != target) continue;
        if (core.predictRest(drag)?.island == target) return drag;
      }
    }
  }
  return null;
}

/// Lets the current flight finish, and a roll after it; returns the
/// ticks it took.
int settle(GameSession core, {int limit = 2400}) {
  var ticks = 0;
  void hold() {
    // On a deck a player takes hold of the ball as soon as it is down.
    if (!core.rules.heels || core.state != GameState.idle || !core.rolling) {
      return;
    }
    core.beginAim(const Vec2.zero());
    while (core.rolling && core.state == GameState.aiming) {
      core.update(GameConfig.fixedDt);
    }
    core.cancelAim();
  }

  while ((core.state == GameState.flying || core.rolling) && ticks < limit) {
    core.update(GameConfig.fixedDt);
    ticks++;
    hold();
  }
  return ticks;
}

/// Flings the ball onto the next island through the public input API and
/// returns the island it was aimed at. With [roll] false it lands on the
/// aimed point rather than coming to rest there.
Island jumpToNext(GameSession core, {double offset = 0, bool roll = true}) {
  var target = core.nextIsland!;
  var drag = const Vec2.zero();
  if (core.rules.heels) {
    // On a deck a player holds on first: the ball stops as they aim.
    core.beginAim(const Vec2.zero());
    core.update(0.4);
  }
  // Where the wind turns or the islands glide, a player waits for the moment.
  for (var wait = 0; ; wait++) {
    try {
      drag = dragOnto(core, target, offset: offset, roll: roll);
      break;
    } on StateError {
      if (wait == 40 || !(core.rules.windy || core.rules.moves)) rethrow;
      core.update(0.25);
      // In a row that turns, another island may have come nearer.
      target = core.nextIsland!;
    }
  }
  if (core.state != GameState.aiming) core.beginAim(const Vec2.zero());
  core.releaseAim(drag);
  settle(core);
  return target;
}

/// Ends the match of the Wizard Stadium at once: the tracker of [team] is put on
/// the winged ball.
void winMatch(GameSession core, {Team team = Team.home}) {
  while (core.matchOn) {
    final match = core.match!;
    match.flyers.firstWhere((f) => f.team == team && f.role == Role.tracker)
      ..position = match.winged
      ..dashUntil = match.time + 1;
    core.update(GameConfig.fixedDt);
  }
}
