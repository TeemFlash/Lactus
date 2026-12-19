import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

/// The drag (from a press at the origin) that flies the ball from where it
/// rests onto [target], [offset] half widths from the middle, coming down
/// steeply. The lowest arc that works, so it rarely meets other islands.
Vec2 dragOnto(GameSession core, Island target, {double offset = 0}) {
  final from = core.launchOrigin;
  final x = target.x + offset * target.halfWidth;
  final y = target.top + GameConfig.ballRadius;
  for (var t = 0.25; t < 2; t += 0.005) {
    final vx = (x - from.x) / t;
    final vy = (y - from.y) / t + GameConfig.gravity * t / 2;
    if (vy - GameConfig.gravity * t > -5) continue;
    final velocity = Vec2(vx, vy);
    if (velocity.length > GameConfig.vMax * 0.98) continue;
    return velocity * (-GameConfig.maxDrag / GameConfig.vMax);
  }
  throw StateError('Island ${target.id} is out of reach');
}

/// Lets the current flight finish; returns the ticks it took.
int settle(GameSession core, {int limit = 1200}) {
  var ticks = 0;
  while (core.state == GameState.flying && ticks < limit) {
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
