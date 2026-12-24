import 'dart:math' as math;

import 'package:hoop_flick/config/game_config.dart';
import 'package:hoop_flick/game_core/game_session.dart';

/// Plays [match] the way a person would, [skill] from 0 to 1 being how well
/// it aims, one throw at a time and never quicker than a person can.
class MatchBot {
  MatchBot(this.match, {this.skill = 0.7, int seed = 1})
    : _random = math.Random(seed);

  final SkyMatch match;
  final double skill;
  final math.Random _random;
  double _next = 0;
  int throws = 0;

  double _off(double most) =>
      (_random.nextDouble() + _random.nextDouble() - 1) * most * (1 - skill);

  /// The pull it would throw with now, as a share of a full drag; null when
  /// it waits.
  Vec2? plan() {
    if (match.time < _next) return null;
    final control = match.control;
    return switch (control?.control) {
      null => null,
      Control.ball => _ball(control!.at),
      Control.spiked => _straight(control!.at, match.ball),
      Control.tracker => _straight(
        control!.at,
        match.winged + match.wingedVelocity * 0.12,
      ),
    };
  }

  /// Nobody throws again at once.
  void wait() {
    _next = match.time + 0.5 + _random.nextDouble() * 0.4;
    throws++;
  }

  void play() {
    final pull = plan();
    if (pull == null) return;
    match.grip();
    match.fling(pull);
    wait();
  }

  Vec2? _straight(Vec2 from, Vec2 to) {
    final way = to - from;
    if (way.length < 1e-6) return null;
    final a = math.atan2(way.y, way.x) + _off(0.9);
    return Vec2(math.cos(a), math.sin(a));
  }

  /// At a ring when near; to the freest team mate ahead otherwise.
  Vec2? _ball(Vec2 from) {
    final foes = match.flyers.where(
      (f) => f.team == Team.away && f.role != Role.tracker,
    );
    double room(Vec2 pull) {
      var least = double.infinity;
      for (var t = 0.1; t < 1.3; t += 0.1) {
        final at =
            from +
            pull * (GameConfig.throwSpeed * t) -
            Vec2(0, GameConfig.throwGravity * t * t / 2);
        for (final foe in foes) {
          least = math.min(least, (foe.position - at).length);
        }
      }
      return least;
    }

    Vec2 lob(Vec2 to, double speed) {
      final way = to - from;
      final t = math.max(0.25, way.length / speed);
      return Vec2(way.x / t, way.y / t + GameConfig.throwGravity * t / 2) *
          (1 / GameConfig.throwSpeed);
    }

    final goal = ringsOf(Team.away)[1];
    if (goal.x - from.x < 5.2 || match.phase == MatchPhase.penalty) {
      Vec2? best;
      var most = -1.0;
      for (final ring in ringsOf(Team.away)) {
        for (final speed in [8.0, 10.0, 12.0]) {
          final pull = lob(ring, speed);
          if (pull.length > 1) continue;
          final r = room(pull);
          if (r > most) {
            most = r;
            best = pull;
          }
        }
      }
      if (best != null) return best + Vec2(_off(0.1), _off(0.1));
    }
    final pressed = foes.any(
      (f) => (f.position - from).length < 1.7 || f.windUp != null,
    );
    if (!pressed) return null;
    Vec2? best;
    var most = double.negativeInfinity;
    for (final mate in match.flyers) {
      if (mate.team != Team.home ||
          mate.role != Role.striker ||
          identical(mate, match.holder)) {
        continue;
      }
      final pull = lob(mate.position + mate.velocity * 0.4, 8.5);
      if (pull.length > 1) continue;
      final worth =
          math.min(room(pull), 1.0) * 6 + (mate.position.x - from.x) * 0.4;
      if (worth > most) {
        most = worth;
        best = pull;
      }
    }
    return best == null ? null : best + Vec2(_off(0.1), _off(0.1));
  }
}
