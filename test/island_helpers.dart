import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

/// The drag (from a press at the origin) that flies the ball from where it
/// rests onto [target], [offset] half widths from the middle, coming down
/// steeply. The lowest arc that works, so it rarely meets other islands.
/// It follows the gravity and launch speed of the world the round is in.
Vec2 dragOnto(GameSession core, Island target, {double offset = 0}) {
  final from = core.launchOrigin;
  final x = target.x + offset * target.halfWidth;
  final y = target.top + GameConfig.ballRadius;
  final gravity = core.gravity;
  final top = core.maxLaunchSpeed;
  final steep = -5 * core.world.speedScale;
  for (var t = 0.25; t < 4; t += 0.005) {
    final vx = (x - from.x) / t;
    final vy = (y - from.y) / t + gravity * t / 2;
    if (vy - gravity * t > steep) continue;
    final velocity = Vec2(vx, vy);
    if (velocity.length > top * 0.98) continue;
    return velocity * (-GameConfig.maxDrag / top);
  }
  throw StateError('Island ${target.id} is out of reach');
}

/// Lets the current flight finish, and an ice slide after it; returns the
/// ticks it took.
int settle(GameSession core, {int limit = 2400}) {
  var ticks = 0;
  while ((core.state == GameState.flying || core.sliding) && ticks < limit) {
    core.update(GameConfig.fixedDt);
    ticks++;
  }
  return ticks;
}

/// Flings the ball onto the next island through the public input API and
/// returns the island it was aimed at.
Island jumpToNext(GameSession core, {double offset = 0}) {
  final target = core.nextIsland!;
  final drag = dragOnto(core, target, offset: offset);
  core.beginAim(const Vec2.zero());
  core.releaseAim(drag);
  settle(core);
  return target;
}
