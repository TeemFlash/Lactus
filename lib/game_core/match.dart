import 'dart:math' as math;

import '../config/game_config.dart';
import 'game_session.dart' show Vec2;

/// Pixels of the arena's picture to a world unit.
const arenaPixels = 1344 / GameConfig.arenaWidth;

/// The point of the arena under pixel ([x], [y]) of the arena's picture.
Vec2 arenaPoint(double x, double y) =>
    Vec2(x / arenaPixels, GameConfig.arenaHeight - y / arenaPixels);

/// The two teams of a match. The player's is [home]: it guards the rings on
/// the left and throws at those on the right.
enum Team {
  home(1),
  away(-1);

  const Team(this.forward);

  /// Which way it attacks.
  final int forward;

  Team get other => this == home ? away : home;
}

/// The roles, in the order of their rows in the sheet of the riders.
enum Role { striker, stormer, warden, tracker }

/// A rider of a team, on a broom. Seven to a side: three strikers, two stormers, a warden
/// and a tracker.
class Flyer {
  Flyer(this.team, this.role, this.number, this.position)
    : facing = team.forward;

  final Team team;
  final Role role;

  /// Its place among those of its role.
  final int number;

  Vec2 position;
  Vec2 velocity = const Vec2.zero();
  int facing;

  /// Knocked about by an spiked ball until then: it drops what it has.
  double dazedUntil = 0;

  /// When it may lunge, hit or dash again.
  double readyAt = 0;

  /// While it winds up: since when, for what spot.
  double? windUp;
  Vec2 target = const Vec2.zero();

  /// While it lunges or dashes, in a straight line.
  double dashUntil = 0;

  bool dazed(double time) => time < dazedUntil;
  bool dashing(double time) => time < dashUntil;
}

/// One of the two spiked balls, which go for the players of both teams.
class SpikedBall {
  SpikedBall(this.position);

  Vec2 position;
  Vec2 velocity = const Vec2.zero();
  Vec2 _heading = const Vec2.zero();
  double _headingUntil = 0;

  /// Who hit it with a hammer, and until when it flies where it was sent.
  Team? sentBy;
  double sentUntil = 0;
  double struckAt = double.negativeInfinity;

  bool sent(double time) => sentBy != null && time < sentUntil;
}

enum MatchPhase {
  /// The teams hang still for a moment.
  waking,
  play,

  /// A goal was scored: the ball goes to the warden it was scored on.
  goal,

  /// A free throw: one striker against the warden.
  penalty,

  /// The winged ball is caught.
  over,
}

/// What the next drag throws.
enum Control { ball, spiked, tracker }

/// Something to see: sparks at [at], from [time].
typedef MatchSpark = ({Vec2 at, double time, bool gold});

/// The rings [team] guards, at the places the picture has them.
List<Vec2> ringsOf(Team team) => switch (team) {
  Team.home => _homeRings,
  Team.away => _awayRings,
};
final _homeRings = [
  arenaPoint(242, 455),
  arenaPoint(284, 404),
  arenaPoint(322, 453),
];
final _awayRings = [
  arenaPoint(1022, 453),
  arenaPoint(1060, 404),
  arenaPoint(1102, 455),
];

/// A match in the Wizard Stadium. A goal is worth [GameConfig.goalPoints].
/// The match has no clock: it ends when a tracker catches the winged ball,
/// for [GameConfig.wingedPoints], and the team with more points wins.
///
/// The player plays with single throws. When the home team has the red ball
/// a drag throws it, to a team mate or at a ring. When it has not, a drag
/// sends an spiked ball from a stormer's hammer. When the home tracker is close to
/// the winged ball, a drag throws the tracker after it.
class SkyMatch {
  SkyMatch({
    required int seed,
    this.homePoints = 0,
    this.awayPoints = 0,
    this.played = 0,
  }) : _random = math.Random(seed) {
    // The five of the picture come alive where they are painted; the others
    // face each other across the middle.
    for (final team in Team.values) {
      void add(Role role, int number, double x, double y) => flyers.add(
        Flyer(
          team,
          role,
          number,
          Vec2(team == Team.home ? x : GameConfig.arenaWidth - x, y),
        ),
      );
      add(Role.striker, 0, 6.9, 6.4);
      add(Role.striker, 1, 6.9, 3.6);
      add(Role.striker, 2, 4.6, 5.4);
      add(Role.stormer, 0, 5.2, 7.2);
      add(Role.stormer, 1, 5.0, 2.9);
      add(Role.tracker, 0, 6.6, 7.6);
      add(Role.warden, 0, 3.2, 4.6);
    }
    void paint(Team team, Role role, int number, double x, double y) =>
        flyers
            .firstWhere(
              (f) => f.team == team && f.role == role && f.number == number,
            )
            .position = arenaPoint(
          x,
          y,
        );
    paint(Team.home, Role.tracker, 0, 635.5, 241.5);
    paint(Team.home, Role.striker, 0, 554.5, 334.5);
    paint(Team.home, Role.striker, 1, 492.5, 435.5);
    paint(Team.away, Role.tracker, 0, 810.5, 287.5);
    paint(Team.away, Role.striker, 0, 787.5, 377.5);
    spikedBalls
      ..add(SpikedBall(arenaPoint(716, 312)))
      ..add(SpikedBall(const Vec2(GameConfig.arenaWidth / 2 + 0.5, 2.6)));
  }

  final math.Random _random;
  final flyers = <Flyer>[];
  final spikedBalls = <SpikedBall>[];
  final sparks = <MatchSpark>[];

  int homePoints;
  int awayPoints;

  /// Seconds of play so far, for the winged ball to tire by.
  double played;

  /// The match's own clock.
  double time = 0;
  MatchPhase phase = MatchPhase.waking;
  double phaseSince = 0;

  /// The red ball, and who has it.
  Vec2 ball = const Vec2(
    GameConfig.arenaWidth / 2,
    GameConfig.arenaGround + GameConfig.arenaBallRadius,
  );
  Vec2 ballVelocity = const Vec2.zero();
  Flyer? holder;
  double heldSince = 0;
  Flyer? thrower;
  double thrownAt = double.negativeInfinity;

  /// Whether it was thrown at a ring: team mates let it pass.
  bool shot = false;

  /// The winged ball. It hides now and then.
  Vec2 winged = arenaPoint(688.5, 231);
  Vec2 wingedVelocity = const Vec2.zero();
  Vec2 _wingedHeading = const Vec2.zero();
  double _wingedHeadingUntil = 0;

  /// Who caught it.
  Flyer? catcher;

  /// Who scored last, and on whom a goal was scored.
  Team? lastGoal;
  double _aimSince = double.negativeInfinity;
  double _lungedAt = 0;
  double _shootAt = 0;
  Flyer? _penaltyTaker;

  /// What a drag that has begun will throw.
  Control? _grip;
  Flyer? _gripFlyer;
  SpikedBall? _gripSpiked;

  bool get over => phase == MatchPhase.over;
  bool get won => over && homePoints >= awayPoints;

  int pointsOf(Team team) => team == Team.home ? homePoints : awayPoints;

  Flyer _one(Team team, Role role) =>
      flyers.firstWhere((f) => f.team == team && f.role == role);
  Iterable<Flyer> _all(Team team, Role role) =>
      flyers.where((f) => f.team == team && f.role == role);

  /// Whether the winged ball can be seen: some seconds at a time.
  bool get wingedShows {
    if (phase == MatchPhase.waking || over) return true;
    final t = played - GameConfig.wingedFirst;
    if (t < 0) return false;
    return t % (GameConfig.wingedShown + GameConfig.wingedHidden) <
        GameConfig.wingedShown;
  }

  /// 0 to 1: how tired the winged ball is.
  double get wingedTired =>
      ((played - GameConfig.wingedTiresFrom) / GameConfig.wingedTiresFor).clamp(
        0.0,
        1.0,
      );

  // ── what the player throws ──────────────────────────────────────────────

  /// What a drag throws now, by whom, and from where; null when there is
  /// nothing to throw.
  ({Control control, Flyer flyer, Vec2 at})? get control {
    final held = _grip;
    if (held != null) {
      final flyer = _gripFlyer!;
      return (
        control: held,
        flyer: flyer,
        at: switch (held) {
          Control.ball => ball,
          Control.spiked => _gripSpiked!.position,
          Control.tracker => flyer.position,
        },
      );
    }
    if (phase != MatchPhase.play && phase != MatchPhase.penalty) return null;
    if (phase == MatchPhase.play && wingedShows) {
      final tracker = _one(Team.home, Role.tracker);
      if (_able(tracker) &&
          time >= tracker.readyAt &&
          (tracker.position - winged).length < GameConfig.trackerReach) {
        return (control: Control.tracker, flyer: tracker, at: tracker.position);
      }
    }
    if (holder case final flyer? when flyer.team == Team.home) {
      return (control: Control.ball, flyer: flyer, at: ball);
    }
    if (phase == MatchPhase.penalty) return null;
    ({Control control, Flyer flyer, Vec2 at})? best;
    var least = double.infinity;
    for (final stormer in _all(Team.home, Role.stormer)) {
      if (!_able(stormer) || time < stormer.readyAt) continue;
      final spiked = spikedBalls[stormer.number];
      if (spiked.sent(time) ||
          (spiked.position - stormer.position).length >
              GameConfig.hammerReach) {
        continue;
      }
      final far = (spiked.position - ball).length;
      if (far >= least) continue;
      least = far;
      best = (control: Control.spiked, flyer: stormer, at: spiked.position);
    }
    return best;
  }

  /// Takes hold of what a drag throws. An spiked ball waits by the hammer.
  bool grip() {
    final now = control;
    if (now == null) return false;
    _grip = now.control;
    _gripFlyer = now.flyer;
    _gripSpiked = now.control == Control.spiked
        ? spikedBalls[now.flyer.number]
        : null;
    _aimSince = time;
    return true;
  }

  void letGo() {
    _grip = null;
    _gripFlyer = null;
    _gripSpiked = null;
  }

  /// Throws what was gripped, [pull] being the direction and share of the
  /// full strength.
  bool fling(Vec2 pull) {
    final grip = _grip;
    final flyer = _gripFlyer;
    final spiked = _gripSpiked;
    letGo();
    if (grip == null || flyer == null || pull.length < 1e-6) return false;
    switch (grip) {
      case Control.ball:
        if (!identical(holder, flyer)) return false;
        _throw(flyer, pull * GameConfig.throwSpeed);
      case Control.spiked:
        _strike(flyer, spiked!, pull * (1 / pull.length));
      case Control.tracker:
        _dash(flyer, pull * (1 / pull.length), GameConfig.trackerDashTime);
        flyer.readyAt = time + GameConfig.trackerRest;
    }
    return true;
  }

  /// The way of what a drag of [pull] would throw, [t] seconds on.
  Vec2 preview(Vec2 pull, double t) {
    final from = control?.at ?? ball;
    final length = pull.length;
    if (length < 1e-6) return from;
    return switch (_grip) {
      Control.spiked => from + pull * (GameConfig.hammerSpeed * t / length),
      Control.tracker =>
        from +
            pull *
                (GameConfig.dashSpeed *
                    math.min(t, GameConfig.trackerDashTime) /
                    length),
      _ => _path(from, pull * GameConfig.throwSpeed, t),
    };
  }

  static Vec2 _path(Vec2 from, Vec2 velocity, double t) =>
      from + velocity * t - Vec2(0, GameConfig.throwGravity * t * t / 2);

  // ── one tick ────────────────────────────────────────────────────────────

  void tick(double dt) {
    time += dt;
    sparks.removeWhere((spark) => time - spark.time > 0.5);
    switch (phase) {
      case MatchPhase.waking:
        if (time < GameConfig.matchWake) return;
        // The balls are let go in the middle and the red one thrown up.
        _enter(MatchPhase.play);
        ballVelocity = const Vec2(0, 9.4);
        thrownAt = time;
      case MatchPhase.goal:
        if (time - phaseSince >= GameConfig.goalRest) {
          _enter(MatchPhase.play);
          _give(_one(lastGoal!.other, Role.warden));
        }
      case MatchPhase.over:
        _leave(dt);
        return;
      case MatchPhase.play:
        played += dt;
      case MatchPhase.penalty:
        break;
    }
    if (_grip != null && !_gripHolds()) letGo();
    _moveFlyers(dt);
    if (phase == MatchPhase.play) {
      _moveSpikedBalls(dt);
      _moveWinged(dt);
      if (over) return;
    }
    _moveBall(dt);
  }

  void _enter(MatchPhase next) {
    phase = next;
    phaseSince = time;
  }

  bool _gripHolds() {
    final flyer = _gripFlyer!;
    if (flyer.dazed(time)) return false;
    return switch (_grip!) {
      Control.ball => identical(holder, flyer),
      Control.spiked => time - _aimSince < GameConfig.gripTime,
      Control.tracker => time - _aimSince < GameConfig.gripTime,
    };
  }

  bool _able(Flyer flyer) => !flyer.dazed(time) && !flyer.dashing(time);

  // ── the riders ──────────────────────────────────────────────────────────

  void _moveFlyers(double dt) {
    for (final flyer in flyers) {
      if (flyer.dazed(time)) {
        flyer.velocity = flyer.velocity * 0.97;
      } else if (!flyer.dashing(time)) {
        if (flyer.windUp case final since?) {
          _windUp(flyer, since);
        } else {
          final (place, speed) = _wish(flyer);
          _steer(flyer, place, speed, dt);
        }
      }
      flyer.position = flyer.position + flyer.velocity * dt;
      if (flyer.dashing(time)) _touch(flyer);
      if (flyer.windUp == null && flyer.velocity.x.abs() > 0.5) {
        flyer.facing = flyer.velocity.x > 0 ? 1 : -1;
      }
    }
    // They keep out of each other's way.
    for (final a in flyers) {
      if (a.role == Role.warden || a.dashing(time)) continue;
      for (final b in flyers) {
        if (identical(a, b)) continue;
        final away = a.position - b.position;
        final d = away.length;
        if (d < 1e-6 || d > GameConfig.flyerRoom) continue;
        a.position =
            a.position + away * ((GameConfig.flyerRoom - d) * 5 * dt / d);
      }
    }
    for (final flyer in flyers) {
      flyer.position = Vec2(
        flyer.position.x.clamp(0.6, GameConfig.arenaWidth - 0.6),
        flyer.position.y.clamp(
          GameConfig.arenaGround + 0.6,
          GameConfig.arenaCeiling,
        ),
      );
    }
  }

  void _steer(Flyer flyer, Vec2 place, double speed, double dt) {
    final to = place - flyer.position;
    final d = to.length;
    final want = d < 1e-6
        ? const Vec2.zero()
        : to * (math.min(speed, d * 4) / d);
    var steer = want - flyer.velocity;
    final most = GameConfig.flyerAccel * dt;
    if (steer.length > most) steer = steer * (most / steer.length);
    flyer.velocity = flyer.velocity + steer;
  }

  /// Where [flyer] wants to be, and how fast it goes there.
  (Vec2, double) _wish(Flyer flyer) {
    final team = flyer.team;
    final own = team == Team.home;
    double x(double forward) => own ? forward : GameConfig.arenaWidth - forward;
    switch (flyer.role) {
      case Role.warden:
        return _keep(flyer);
      case Role.tracker:
        final high = Vec2(
          x(6.5 + math.sin(time * 0.5) * 2.5),
          7.0 + math.sin(time * 0.8) * 0.6,
        );
        if (phase != MatchPhase.play || !wingedShows) return (high, 1.8);
        if (!own) _rivalTracker(flyer);
        return (
          winged + wingedVelocity * 0.2,
          own ? GameConfig.trackerSpeed : GameConfig.rivalTrackerSpeed,
        );
      case Role.stormer:
        if (phase != MatchPhase.play) {
          return (Vec2(x(6.0), flyer.number == 0 ? 7 : 3), 2);
        }
        final spiked = spikedBalls[flyer.number];
        if (!own) _rivalStormer(flyer, spiked);
        return (
          spiked.position - Vec2(team.forward * 0.95, 0),
          GameConfig.stormerSpeed,
        );
      case Role.striker:
        return _striker(flyer, x);
    }
  }

  (Vec2, double) _striker(Flyer flyer, double Function(double) x) {
    final team = flyer.team;
    final own = team == Team.home;
    final side = [1.6, -1.4, 0.4][flyer.number];
    if (phase == MatchPhase.goal) {
      return (Vec2(x(6.4 - flyer.number), 5 + side * 1.2), 2.4);
    }
    if (phase == MatchPhase.penalty) {
      if (!identical(flyer, _penaltyTaker)) {
        return (Vec2(x(5.6 - flyer.number), 5 + side * 1.4), 2.4);
      }
      return (Vec2(x(11.2), 5.2), 1.6);
    }
    final bob = math.sin(time * 1.3 + flyer.number * 2.1 + (own ? 0 : 1)) * 0.7;
    if (identical(flyer, holder)) {
      if (!own) return _rivalHolder(flyer);
      // It flies on by itself, slower while the throw is aimed.
      return (
        Vec2(x(11.4), 5 + side * 0.7 + bob),
        _grip == Control.ball ? 0.8 : 1.7,
      );
    }
    if (holder == null) {
      final since = time - thrownAt;
      final slow = thrower != null && thrower!.team != team;
      if (!(slow && since < GameConfig.strikerWits) &&
          !(shot && !slow) &&
          identical(flyer, _nearestToFlight(team))) {
        return (_meet(flyer, GameConfig.strikerSpeed), GameConfig.strikerSpeed);
      }
    }
    final attack = holder != null
        ? holder!.team == team
        : thrower?.team == team;
    if (attack) {
      // Open for a pass: one ahead, one across. Only one of a team at a time
      // may be in the scoring area.
      final lead = own ? ball.x : GameConfig.arenaWidth - ball.x;
      final mates = [
        for (final f in _all(team, Role.striker))
          if (!identical(f, holder)) f,
      ];
      final ahead = identical(flyer, mates.first);
      final want = (lead + (ahead ? 3.4 : 1.0)).clamp(3.5, ahead ? 12.4 : 11.0);
      final high = ball.y > 5 ? -1 : 1;
      return (
        Vec2(
          x(want),
          (ball.y + high * (ahead ? 1.5 : 2.7) + bob).clamp(2.6, 8.6),
        ),
        2.5,
      );
    }
    // Without the ball: the nearest goes for the one who has it, the others
    // stand in the way of a pass.
    final foe = holder;
    if (foe != null && identical(flyer, _nearest(team, ball))) {
      if (foe.role != Role.warden) {
        if (own) {
          _tackle(flyer, foe);
        } else {
          _rivalLunge(flyer, foe);
        }
        return (foe.position + foe.velocity * 0.3, own ? 2.1 : 2.3);
      }
    }
    final foes = _all(team.other, Role.striker).toList();
    final mark = foes[flyer.number % foes.length];
    final goal = ringsOf(team)[1];
    final to = goal - mark.position;
    return (mark.position + to * 0.3 + Vec2(0, bob * 0.6), 2.0);
  }

  /// The striker of [team] that can go for a point soonest.
  Flyer? _nearest(Team team, Vec2 to) {
    Flyer? best;
    var least = double.infinity;
    for (final flyer in _all(team, Role.striker)) {
      if (!_able(flyer) || flyer.windUp != null) continue;
      final d = (flyer.position - to).length;
      if (d < least) {
        least = d;
        best = flyer;
      }
    }
    return best;
  }

  Flyer? _nearestToFlight(Team team) {
    Flyer? best;
    var least = double.infinity;
    for (final flyer in _all(team, Role.striker)) {
      if (!_able(flyer)) continue;
      if (identical(flyer, thrower) && time - thrownAt < 0.8) continue;
      final at = _meet(flyer, GameConfig.strikerSpeed);
      final d = (flyer.position - at).length;
      if (d < least) {
        least = d;
        best = flyer;
      }
    }
    return best;
  }

  /// Where [flyer] can meet the flying ball.
  Vec2 _meet(Flyer flyer, double speed) {
    const low = GameConfig.arenaGround + 0.5;
    var at = ball;
    for (var t = 0.0; t <= 1.8; t += 0.1) {
      final p = _path(ball, ballVelocity, t);
      at = Vec2(
        p.x.clamp(0.5, GameConfig.arenaWidth - 0.5),
        math.max(low, p.y),
      );
      if ((at - flyer.position).length <= speed * t + 0.3) return at;
      if (p.y < low) return at;
    }
    return at;
  }

  /// A warden hovers before its rings, and goes to meet a throw at them once
  /// it has seen where it is going.
  (Vec2, double) _keep(Flyer warden) {
    final front = ringsOf(warden.team)[warden.team == Team.home ? 2 : 0];
    final x = front.x + warden.team.forward * 0.6;
    final foe = warden.team.other;
    var y = 4.4 + math.sin(time * 1.2 + (foe == Team.home ? 0 : 2)) * 0.8;
    final flying =
        holder == null &&
        thrower?.team == foe &&
        time - thrownAt > GameConfig.wardenWits;
    if (flying && ballVelocity.x * foe.forward > 0) {
      final t = (x - ball.x) / ballVelocity.x;
      if (t > 0) {
        final at = _path(ball, ballVelocity, t).y;
        if (at > 2.4 && at < 6.4) y = at;
      }
    }
    if (identical(holder, warden)) y = 4.6;
    return (Vec2(x, y), (flying ? GameConfig.wardenSpeed : 1.6));
  }

  /// A home striker close to the one who has the ball gets it off them now
  /// and then.
  void _tackle(Flyer flyer, Flyer foe) {
    if (time < flyer.readyAt) return;
    if ((flyer.position - foe.position).length > 1.5) return;
    flyer.readyAt = time + 1.4;
    if (_random.nextDouble() < GameConfig.tackleLuck) {
      _spark(foe.position);
      _give(flyer);
    }
  }

  // ── the other team's mind ───────────────────────────────────────────────

  /// Winds up to lunge at the one who has the ball: whoever throws it in
  /// time gets away.
  void _rivalLunge(Flyer flyer, Flyer foe) {
    if (time < flyer.readyAt || time - _lungedAt < GameConfig.lungeGap) return;
    if ((flyer.position - foe.position).length > GameConfig.lungeReach) return;
    if (flyers.any((f) => f.windUp != null)) return;
    flyer
      ..windUp = time
      ..target = foe.position
      ..facing = foe.position.x > flyer.position.x ? 1 : -1;
  }

  void _windUp(Flyer flyer, double since) {
    flyer.velocity = flyer.velocity * 0.93;
    if (time - since < GameConfig.lungeAim) return;
    flyer.windUp = null;
    if (flyer.role == Role.stormer) {
      final spiked = spikedBalls[flyer.number];
      if ((spiked.position - flyer.position).length <
          GameConfig.hammerReach * 1.6) {
        final to = flyer.target - spiked.position;
        if (to.length > 1e-6) _strike(flyer, spiked, to * (1 / to.length));
      }
      flyer.readyAt = time + 6 + _random.nextDouble() * 4;
      return;
    }
    final to = flyer.target - flyer.position;
    _dash(
      flyer,
      to.length < 1e-6
          ? Vec2(flyer.facing.toDouble(), 0)
          : to * (1 / to.length),
      GameConfig.lungeTime,
    );
    flyer.readyAt = time + GameConfig.lungeRest;
    _lungedAt = time;
  }

  void _dash(Flyer flyer, Vec2 way, double lasts) {
    flyer
      ..velocity = way * GameConfig.dashSpeed
      ..dashUntil = time + lasts;
    if (way.x.abs() > 0.05) flyer.facing = way.x > 0 ? 1 : -1;
  }

  /// What a striker of the other team runs into while it lunges: the ball's
  /// holder loses it; one who has thrown it already is fouled, and now and
  /// then that is seen.
  void _touch(Flyer flyer) {
    if (flyer.role != Role.striker || phase != MatchPhase.play) return;
    for (final foe in flyers) {
      if (foe.team == flyer.team || foe.role != Role.striker) continue;
      if ((foe.position - flyer.position).length > GameConfig.lungeTouch) {
        continue;
      }
      if (identical(foe, holder)) {
        _spark(foe.position);
        flyer.dashUntil = time;
        _give(flyer);
      } else if (identical(foe, thrower) &&
          holder?.team != flyer.team &&
          !shot) {
        flyer.dashUntil = time;
        if (_random.nextDouble() < GameConfig.foulSeen) _penalty(foe);
      }
      return;
    }
  }

  /// A free throw for [taker]: from the middle, with only the warden in the
  /// way.
  void _penalty(Flyer taker) {
    _penaltyTaker = taker;
    for (final flyer in flyers) {
      flyer
        ..windUp = null
        ..dashUntil = 0;
    }
    taker.velocity = const Vec2.zero();
    _spark(taker.position);
    _give(taker);
    _enter(MatchPhase.penalty);
  }

  /// The one who has the ball flies at the rings, passes when pressed, and
  /// throws once it is near.
  (Vec2, double) _rivalHolder(Flyer flyer) {
    final goal = ringsOf(Team.home)[1];
    final far = flyer.position.x - goal.x;
    final held = time - heldSince;
    if (far < GameConfig.rivalShootFrom && time >= _shootAt && held > 0.6) {
      final ring = ringsOf(Team.home)[_random.nextInt(3)];
      final miss = (_random.nextDouble() + _random.nextDouble() - 1) * 0.8;
      _lob(flyer, ring + Vec2(0, miss), 8.5);
    } else if (held > 1.0) {
      final press = _nearest(Team.home, flyer.position);
      if (press != null &&
          (press.position - flyer.position).length < 1.3 &&
          _random.nextDouble() < 0.012) {
        _pass(flyer);
      }
    }
    final weave = math.sin(time * 1.1 + flyer.number) * 1.4;
    return (Vec2(goal.x + 1.8, 5.2 + weave), GameConfig.rivalHolderSpeed);
  }

  void _pass(Flyer from) {
    final mates = [
      for (final f in _all(from.team, Role.striker))
        if (!identical(f, from) && _able(f)) f,
    ];
    if (mates.isEmpty) return;
    double open(Flyer f) => flyers
        .where((o) => o.team != from.team && o.role == Role.striker)
        .map((o) => (o.position - f.position).length)
        .reduce(math.min);
    mates.sort((a, b) => open(b).compareTo(open(a)));
    _lob(from, mates.first.position + mates.first.velocity * 0.5, 8);
    shot = false;
  }

  /// Throws the ball so that it comes to [to].
  void _lob(Flyer from, Vec2 to, double speed) {
    final way = to - ball;
    final t = math.max(0.25, way.length / speed);
    _throw(from, Vec2(way.x / t, way.y / t + GameConfig.throwGravity * t / 2));
  }

  void _rivalStormer(Flyer flyer, SpikedBall spiked) {
    if (time < flyer.readyAt || played < 8 || flyer.windUp != null) return;
    if (spiked.sent(time) || identical(spiked, _gripSpiked)) return;
    if ((spiked.position - flyer.position).length > GameConfig.hammerReach) {
      return;
    }
    final foe = holder;
    if (foe == null || foe.team != Team.home || foe.role != Role.striker) {
      return;
    }
    final far = (foe.position - spiked.position).length;
    if (far > 6 || far < 1.2) return;
    if (flyers.any((f) => f.windUp != null)) return;
    flyer
      ..windUp = time
      ..target = foe.position
      ..facing = foe.position.x > flyer.position.x ? 1 : -1;
  }

  void _rivalTracker(Flyer flyer) {
    if (played < GameConfig.rivalCatchFrom || time < flyer.readyAt) return;
    final to = winged + wingedVelocity * 0.12 - flyer.position;
    if (to.length > 1.7 || to.length < 1e-6) return;
    final off = (_random.nextDouble() - 0.5) * GameConfig.rivalTrackerError;
    final a = math.atan2(to.y, to.x) + off;
    _dash(
      flyer,
      Vec2(math.cos(a), math.sin(a)),
      GameConfig.trackerDashTime * 0.6,
    );
    flyer.readyAt = time + GameConfig.rivalTrackerRest;
  }

  // ── the red ball ────────────────────────────────────────────────────────

  void _give(Flyer flyer) {
    holder = flyer;
    heldSince = time;
    thrower = null;
    shot = false;
    ballVelocity = const Vec2.zero();
    _shootAt = time + 0.4 + _random.nextDouble() * 1.0;
    ball = _inHand(flyer);
  }

  Vec2 _inHand(Flyer flyer) => flyer.position + Vec2(flyer.facing * 0.3, -0.12);

  void _throw(Flyer from, Vec2 velocity) {
    holder = null;
    thrower = from;
    thrownAt = time;
    ballVelocity = velocity;
    shot = _goalAhead(from.team.other);
  }

  /// Whether the ball, left alone, goes through a ring of [team], or nearly.
  bool _goalAhead(Team team) {
    var from = ball;
    for (var t = 0.03; t < 2.2; t += 0.03) {
      final to = _path(ball, ballVelocity, t);
      if (to.y < GameConfig.arenaGround) return false;
      if (_through(from, to, team, 1.0)) return true;
      from = to;
    }
    return false;
  }

  /// Whether the way from [from] to [to] leads through a ring of [team].
  static bool _through(Vec2 from, Vec2 to, Team team, double room) {
    for (final ring in ringsOf(team)) {
      if ((from.x - ring.x) * (to.x - ring.x) > 0 || from.x == to.x) continue;
      final y = from.y + (to.y - from.y) * (ring.x - from.x) / (to.x - from.x);
      if ((y - ring.y).abs() < room) return true;
    }
    return false;
  }

  void _moveBall(double dt) {
    if (phase == MatchPhase.goal) {
      _fall(dt);
      return;
    }
    if (holder case final flyer?) {
      if (flyer.dazed(time)) {
        holder = null;
        thrower = flyer;
        thrownAt = time;
        ballVelocity = flyer.velocity * 0.3;
        return;
      }
      ball = _inHand(flyer);
      if (flyer.role == Role.warden) {
        final wait = flyer.team == Team.home ? 5.0 : 1.1;
        if (time - heldSince > wait && _gripFlyer != flyer) _pass(flyer);
      }
      return;
    }
    final before = ball;
    _fall(dt);
    for (final team in Team.values) {
      if (!_through(before, ball, team, GameConfig.ringReach)) continue;
      _goal(team.other);
      return;
    }
    if (phase == MatchPhase.penalty) {
      final warden = _one(_penaltyTaker!.team.other, Role.warden);
      final saved = (warden.position - ball).length < GameConfig.wardenReach;
      if (saved || time - thrownAt > 2.2 || ball.y < 1.8) {
        _penaltyTaker = null;
        _enter(MatchPhase.play);
        _give(warden);
      }
      return;
    }
    for (final flyer in flyers) {
      if (flyer.dazed(time) || flyer.windUp != null) continue;
      if (identical(flyer, thrower) && time - thrownAt < 0.5) continue;
      final far = (flyer.position - ball).length;
      final reach = switch (flyer.role) {
        Role.warden => GameConfig.wardenReach,
        // Team mates let a throw at the rings pass.
        Role.striker when shot && flyer.team == thrower?.team => 0.0,
        Role.striker when shot => GameConfig.catchReach * 0.7,
        Role.striker => GameConfig.catchReach,
        // Nobody else may have it.
        _ => 0.0,
      };
      if (far >= reach) continue;
      _give(flyer);
      return;
    }
  }

  void _fall(double dt) {
    ballVelocity = ballVelocity - Vec2(0, GameConfig.throwGravity * dt);
    ball = ball + ballVelocity * dt;
    const r = GameConfig.arenaBallRadius;
    const low = GameConfig.arenaGround + r;
    if (ball.y < low) {
      ball = Vec2(ball.x, low);
      ballVelocity = Vec2(ballVelocity.x * 0.8, ballVelocity.y.abs() * 0.5);
      shot = false;
    }
    if (ball.y > GameConfig.arenaHeight - r) {
      ball = Vec2(ball.x, GameConfig.arenaHeight - r);
      ballVelocity = Vec2(ballVelocity.x, -ballVelocity.y.abs() * 0.4);
    }
    if (ball.x < r || ball.x > GameConfig.arenaWidth - r) {
      final inwards = ball.x < r ? 1 : -1;
      ball = Vec2(ball.x.clamp(r, GameConfig.arenaWidth - r), ball.y);
      ballVelocity = Vec2(ballVelocity.x.abs() * inwards * 0.6, ballVelocity.y);
      shot = false;
    }
  }

  void _goal(Team team) {
    if (team == Team.home) {
      homePoints += GameConfig.goalPoints;
    } else {
      awayPoints += GameConfig.goalPoints;
    }
    lastGoal = team;
    _penaltyTaker = null;
    holder = null;
    letGo();
    _spark(ball, gold: true);
    for (final flyer in flyers) {
      flyer.windUp = null;
    }
    _enter(MatchPhase.goal);
  }

  void _spark(Vec2 at, {bool gold = false}) =>
      sparks.add((at: at, time: time, gold: gold));

  // ── the spiked balls ──────────────────────────────────────────────────────

  void _strike(Flyer stormer, SpikedBall spiked, Vec2 way) {
    spiked
      ..sentBy = stormer.team
      ..sentUntil = time + GameConfig.hammerFlight
      ..velocity = way * GameConfig.hammerSpeed;
    stormer
      ..readyAt = time + GameConfig.hammerRest
      ..facing = way.x >= 0 ? 1 : -1;
    _spark(spiked.position);
  }

  void _moveSpikedBalls(double dt) {
    for (final spiked in spikedBalls) {
      if (identical(spiked, _gripSpiked)) {
        // Waiting by the hammer for the player to aim.
        spiked.velocity = _gripFlyer!.velocity;
        spiked.position = spiked.position + spiked.velocity * dt;
        continue;
      }
      final sent = spiked.sent(time);
      if (!sent) {
        spiked.sentBy = null;
        if (time >= spiked._headingUntil) {
          // After somebody, or anywhere.
          final prey = flyers[_random.nextInt(flyers.length)];
          final to = prey.position - spiked.position;
          final a = _random.nextDouble() * 2 * math.pi;
          spiked
            .._heading =
                prey.role == Role.striker &&
                    to.length > 1e-6 &&
                    _random.nextDouble() < GameConfig.spikedTemper
                ? to * (GameConfig.spikedSpeed / to.length)
                : Vec2(math.cos(a), math.sin(a)) * GameConfig.spikedSpeed * 0.8
            .._headingUntil = time + 0.6 + _random.nextDouble() * 0.9;
        }
        var steer = spiked._heading - spiked.velocity;
        final most = 12 * dt;
        if (steer.length > most) steer = steer * (most / steer.length);
        spiked.velocity = spiked.velocity + steer;
      }
      spiked.position = spiked.position + spiked.velocity * dt;
      final (at, velocity, turned) = _bounded(spiked.position, spiked.velocity);
      spiked
        ..position = at
        ..velocity = velocity;
      if (turned) {
        spiked
          .._headingUntil = time
          ..sentUntil = sent ? math.min(spiked.sentUntil, time + 0.3) : 0;
      }
      if (time - spiked.struckAt < 0.8) continue;
      for (final flyer in flyers) {
        // Stormers have hammers, and one sent by a team flies past its own.
        if (flyer.role == Role.stormer || flyer.dazed(time)) continue;
        if (sent && flyer.team == spiked.sentBy) continue;
        if (sent == false && flyer.role != Role.striker) continue;
        final reach = sent ? GameConfig.hammerHit : GameConfig.spikedHit;
        final to = flyer.position - spiked.position;
        if (to.length >= reach) continue;
        flyer
          ..dazedUntil =
              time + (sent ? GameConfig.hammerDaze : GameConfig.spikedDaze)
          ..windUp = null
          ..dashUntil = 0
          ..velocity = spiked.velocity * 0.4;
        spiked
          ..struckAt = time
          ..sentBy = null
          ..velocity = spiked.velocity * -0.4
          .._headingUntil = time + 0.4;
        _spark(flyer.position);
        break;
      }
    }
  }

  static (Vec2, Vec2, bool) _bounded(Vec2 at, Vec2 velocity) {
    const left = 0.6;
    const right = GameConfig.arenaWidth - 0.6;
    const low = GameConfig.arenaGround + 0.7;
    const high = GameConfig.arenaCeiling;
    if (at.x >= left && at.x <= right && at.y >= low && at.y <= high) {
      return (at, velocity, false);
    }
    return (
      Vec2(at.x.clamp(left, right), at.y.clamp(low, high)),
      Vec2(
        at.x < left
            ? velocity.x.abs()
            : at.x > right
            ? -velocity.x.abs()
            : velocity.x,
        at.y < low
            ? velocity.y.abs()
            : at.y > high
            ? -velocity.y.abs()
            : velocity.y,
      ),
      true,
    );
  }

  // ── the winged ball ─────────────────────────────────────────────────────

  void _moveWinged(double dt) {
    final speed = GameConfig.wingedSpeed * (1 - 0.45 * wingedTired);
    if (time >= _wingedHeadingUntil) {
      final a = _random.nextDouble() * 2 * math.pi;
      _wingedHeading =
          Vec2(math.cos(a), math.sin(a)) *
          (speed * (0.7 + _random.nextDouble() * 0.5));
      _wingedHeadingUntil = time + 0.35 + _random.nextDouble() * 0.8;
    }
    var want = _wingedHeading;
    var nimble = 13.0;
    for (final tracker in flyers) {
      if (tracker.role != Role.tracker) continue;
      final away = winged - tracker.position;
      final d = away.length;
      if (d < 1e-6 || d > 1.3) continue;
      want = want + away * ((1.3 - d) * 2 * (1 - 0.6 * wingedTired) / d);
      // It darts aside from a dash, unless it is tired.
      if (tracker.dashing(time)) {
        final v = tracker.velocity;
        final side = v.x * away.y - v.y * away.x >= 0 ? 1.0 : -1.0;
        want =
            want +
            Vec2(-v.y, v.x) *
                (side * GameConfig.wingedDodge * (1 - wingedTired));
        nimble += 60 * (1 - wingedTired);
      }
    }
    var steer = want - wingedVelocity;
    final most = nimble * dt;
    if (steer.length > most) steer = steer * (most / steer.length);
    wingedVelocity = wingedVelocity + steer;
    final (at, velocity, turned) = _bounded(
      winged + wingedVelocity * dt,
      wingedVelocity,
    );
    winged = at;
    wingedVelocity = velocity;
    if (turned) _wingedHeadingUntil = time;
    // Only a tracker, and only in a dash, gets hold of it.
    for (final tracker in flyers) {
      if (tracker.role != Role.tracker || !tracker.dashing(time)) continue;
      final reach = tracker.team == Team.home
          ? GameConfig.wingedReach
          : GameConfig.rivalWingedReach;
      if ((tracker.position - winged).length >= reach) continue;
      _catch(tracker);
      return;
    }
  }

  void _catch(Flyer tracker) {
    catcher = tracker;
    if (tracker.team == Team.home) {
      homePoints += GameConfig.wingedPoints;
    } else {
      awayPoints += GameConfig.wingedPoints;
    }
    letGo();
    holder = null;
    for (final flyer in flyers) {
      flyer.windUp = null;
    }
    _spark(winged, gold: true);
    _enter(MatchPhase.over);
  }

  /// The tracker who caught it shows it round; the others leave.
  void _leave(double dt) {
    _fall(dt);
    for (final flyer in flyers) {
      final out = flyer.team == Team.home ? -1 : 1;
      if (identical(flyer, catcher) && time - phaseSince < 1.6) {
        final a = (time - phaseSince) * 5;
        flyer.velocity = Vec2(math.cos(a) * 3, 1.2 + math.sin(a) * 2);
      } else {
        flyer.velocity = Vec2(out * GameConfig.leaveSpeed, 2);
      }
      flyer
        ..facing = flyer.velocity.x >= 0 ? 1 : -1
        ..position = flyer.position + flyer.velocity * dt;
    }
    winged = catcher!.position + const Vec2(0, 0.75);
    flyers.removeWhere(
      (f) =>
          !identical(f, catcher) &&
          (f.position.x < -2 || f.position.x > GameConfig.arenaWidth + 2),
    );
  }

  /// Whether everybody has flown off.
  bool get gone => over && time - phaseSince > 4;
}
