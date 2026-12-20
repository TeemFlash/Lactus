import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

/// The drag (from a press at the origin) that flies the ball from where it
/// rests onto [target] and lets it come to rest [offset] half widths from
/// the middle, coming down steeply: it lands a little short, as a player
/// would, so that its roll ends there. With [roll] false it lands on that
/// point instead. The lowest arc that works, so it rarely meets other
/// islands. It follows the gravity, launch speed and ground of the world the
/// round is in.
Vec2 dragOnto(
  GameSession core,
  Island target, {
  double offset = 0,
  bool roll = true,
}) {
  final from = core.launchOrigin;
  final aim = target.x + offset * target.halfWidth;
  final y = target.top + GameConfig.ballRadius;
  final gravity = core.gravity;
  final top = core.launchSpeed;
  final steep = -5 * core.world.speedScale;
  for (var t = 0.25; t < 4; t += 0.005) {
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
      if ((x - target.x).abs() > target.halfWidth) continue;
    }
    final vy = (y - from.y) / t + gravity * t / 2;
    if (vy - gravity * t > steep) continue;
    final velocity = Vec2(vx, vy);
    if (velocity.length > top * 0.98) continue;
    return velocity * (-GameConfig.maxDrag / top);
  }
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
