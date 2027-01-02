import 'dart:math' as math;

import '../config/game_config.dart';
import 'game_session.dart' show Island, Vec2;

/// What a wizard who hunts the ball is doing.
enum HunterMode {
  /// Circling the ball at a distance, waiting for a turn. Harmless.
  circling,

  /// Hovering with a wand on the spot where the ball rests: a dive at that
  /// spot is coming. Harmless until it dives.
  aiming,

  /// Diving straight at the spot, and on past it.
  diving,
}

/// A wizard on a broom who hunts the ball over the Wizard Stadium. Only a
/// diving one catches it, so its aim is a warning.
class Hunter {
  Hunter({required this.index, required this.phase, required this.position})
    : facing = index.isEven ? 1 : -1;

  /// Which of them it is, for its looks.
  final int index;

  /// Its place on the circle round the ball, in radians.
  final double phase;

  Vec2 position;
  Vec2 velocity = const Vec2.zero();
  HunterMode mode = HunterMode.circling;

  /// When it began what it does now.
  double since = 0;

  /// The spot it is after: where the ball rested when it began to aim.
  Vec2 target = const Vec2.zero();

  /// The island that spot is on, and where: it rides along with the island,
  /// so a ball that stays is caught and one that jumps off gets away.
  Island? island;
  Vec2 onIsland = const Vec2.zero();

  /// When its dive reached the spot; then it flies straight on.
  double? pastAt;

  /// 1 to the right, -1 to the left.
  int facing;

  bool get dangerous => mode != HunterMode.circling;
}

/// The wizards after the ball in one world: they circle it, and one after
/// another they aim at where it rests and dive there.
class Hunt {
  Hunt({required int seed, required this.start, required Vec2 ball})
    : _next = start + GameConfig.huntFirst {
    final turn = (seed & 255) / 255 * math.pi;
    for (var i = 0; i < GameConfig.hunters; i++) {
      hunters.add(
        Hunter(
          index: i,
          phase: turn + i * 2 * math.pi / GameConfig.hunters,
          position: ball + Vec2(i.isEven ? -7 : 7, 2.5 + i * 1.2),
        )..since = start,
      );
    }
  }

  final double start;
  final hunters = <Hunter>[];

  /// Who has caught the ball, once one has.
  Hunter? catcher;

  double _next;
  int _dives = 0;

  /// How long a wizard aims now: shorter and shorter.
  double get aim =>
      GameConfig.huntAimStart +
      (GameConfig.huntAimEnd - GameConfig.huntAimStart) * _haste;

  double get _haste => (_dives / GameConfig.huntDives).clamp(0.0, 1.0);

  /// Whether one is about to dive, or is diving.
  bool get diveComing => hunters.any((hunter) => hunter.dangerous);

  /// They let the ball be for a while: it has just got away by a wonder.
  void relent(double now) {
    _next = now + GameConfig.huntFirst;
    for (final hunter in hunters) {
      _rejoin(hunter, now);
    }
  }

  static void _rejoin(Hunter hunter, double now) => hunter
    ..mode = HunterMode.circling
    ..since = now
    ..island = null
    ..pastAt = null;

  /// One tick. The ball is at [ball]; [resting] on [standing], where it may
  /// be aimed at, if that is not null. [low] and [high] are the heights the
  /// wizards keep between. Returns true when one catches the ball.
  bool tick(
    double now, {
    required Vec2 ball,
    required Island? standing,
    required double low,
    required double high,
  }) {
    const dt = GameConfig.fixedDt;
    for (final hunter in hunters) {
      if (hunter.island case final island?) {
        hunter.target = Vec2(island.x, island.top) + hunter.onIsland;
      }
      switch (hunter.mode) {
        case HunterMode.circling:
          _circle(hunter, now, ball, low, high);
        case HunterMode.aiming:
          _hover(hunter, low, high);
          if (now - hunter.since >= aim) {
            hunter
              ..mode = HunterMode.diving
              ..since = now;
          }
        case HunterMode.diving:
          _dive(hunter, now);
      }
      hunter.position = hunter.position + hunter.velocity * dt;
      if (hunter.mode == HunterMode.aiming) {
        hunter.facing = hunter.target.x >= hunter.position.x ? 1 : -1;
      } else if (hunter.velocity.x.abs() > 0.3) {
        hunter.facing = hunter.velocity.x > 0 ? 1 : -1;
      }
    }
    // Circling wizards keep out of each other's way.
    for (final a in hunters) {
      for (final b in hunters) {
        if (identical(a, b) || a.dangerous) continue;
        final away = a.position - b.position;
        final d = away.length;
        if (d < 1e-6 || d > 1.6) continue;
        a.position = a.position + away * ((1.6 - d) * 2.5 * dt / d);
      }
    }
    if (now >= _next && standing != null && !diveComing) {
      final hunter = hunters[_dives % hunters.length];
      hunter
        ..mode = HunterMode.aiming
        ..since = now
        ..target = ball
        ..island = standing
        ..onIsland = ball - Vec2(standing.x, standing.top)
        ..pastAt = null;
      _dives += 1;
      _next =
          now +
          GameConfig.huntEveryStart +
          (GameConfig.huntEveryEnd - GameConfig.huntEveryStart) * _haste;
    }
    for (final hunter in hunters) {
      if (hunter.mode == HunterMode.diving &&
          (hunter.target - ball).length < GameConfig.huntEscape &&
          (hunter.position - ball).length < GameConfig.huntCatch) {
        catcher = hunter;
        return true;
      }
    }
    return false;
  }

  /// The round is over, but not by them: they all just circle.
  void circle(double now, Vec2 ball, double low) {
    for (final hunter in hunters) {
      if (hunter.dangerous) _rejoin(hunter, now);
      _circle(hunter, now, ball, low, double.infinity);
      hunter.position = hunter.position + hunter.velocity * GameConfig.fixedDt;
    }
  }

  /// The round is over: the one with the ball flies off, the others after it.
  /// Returns where the ball is then.
  Vec2 carryOff() {
    final catcher = this.catcher!;
    for (final hunter in hunters) {
      final away = Vec2(catcher.facing * 2.2, 2.6);
      hunter
        ..velocity = hunter.velocity + (away - hunter.velocity) * 0.03
        ..position = hunter.position + hunter.velocity * GameConfig.fixedDt;
    }
    return catcher.position + Vec2(catcher.facing * 0.45, -0.1);
  }

  /// Steers towards its place on the circle round the ball.
  void _circle(Hunter hunter, double now, Vec2 ball, double low, double high) {
    final angle = hunter.phase + (now - start) * GameConfig.huntOrbitRate;
    final place = Vec2(
      ball.x + math.cos(angle) * GameConfig.huntOrbit,
      (ball.y + 0.8 + math.sin(angle) * GameConfig.huntOrbit * 0.8).clamp(
        low,
        high,
      ),
    );
    final to = place - hunter.position;
    final d = to.length;
    final speed = math.min(GameConfig.huntSpeed + d * 0.5, d * 2.2);
    final want = d < 1e-6 ? const Vec2.zero() : to * (speed / d);
    var steer = want - hunter.velocity;
    const most = GameConfig.huntAccel * GameConfig.fixedDt;
    if (steer.length > most) steer = steer * (most / steer.length);
    hunter.velocity = hunter.velocity + steer;
  }

  /// Hovers, backing off first when it is too close for a run-up, and staying
  /// in sight.
  void _hover(Hunter hunter, double low, double high) {
    final away = hunter.position - hunter.target;
    final apart = away.length;
    hunter.velocity = apart < GameConfig.huntRunUp
        ? (apart < 1e-6 ? const Vec2(0, 1) : away * (1 / apart)) *
              GameConfig.huntSpeed
        : hunter.velocity * 0.9;
    hunter.position = Vec2(
      hunter.position.x.clamp(
        hunter.target.x - GameConfig.huntReach,
        hunter.target.x + GameConfig.huntReach,
      ),
      hunter.position.y.clamp(low, high),
    );
  }

  /// Straight at the spot, and on past it.
  void _dive(Hunter hunter, double now) {
    if (hunter.pastAt == null) {
      final to = hunter.target - hunter.position;
      final left = to.length;
      if (left > GameConfig.huntDive * GameConfig.fixedDt) {
        hunter.velocity = to * (GameConfig.huntDive / left);
      } else {
        hunter.pastAt = now;
      }
    }
    final past = hunter.pastAt;
    if (past != null &&
            now - past >= GameConfig.huntOvershoot / GameConfig.huntDive ||
        now - hunter.since >= GameConfig.huntDiveTime) {
      _rejoin(hunter, now);
    }
  }
}
