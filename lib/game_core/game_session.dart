import 'dart:math' as math;

import '../config/game_config.dart';
import '../game/art/moon_objects.dart' show moonObjectOf;
import 'arena_balls.dart';
import 'chasers.dart';
import 'island_bodies.dart';
import 'shot_score.dart';
import 'portals.dart';
import 'terrain.dart';
import 'worlds.dart';

export 'arena_balls.dart';
export 'chasers.dart';
export 'island_bodies.dart';
export 'portals.dart';
export 'terrain.dart';
export 'worlds.dart';

class Vec2 {
  const Vec2(this.x, this.y);
  const Vec2.zero() : x = 0, y = 0;

  final double x;
  final double y;

  double get length => math.sqrt(x * x + y * y);
  bool get isFinite => x.isFinite && y.isFinite;

  Vec2 operator +(Vec2 other) => Vec2(x + other.x, y + other.y);
  Vec2 operator -(Vec2 other) => Vec2(x - other.x, y - other.y);
  Vec2 operator *(double scale) => Vec2(x * scale, y * scale);
  double dot(Vec2 other) => x * other.x + y * other.y;
}

class Ball {
  Ball({required this.position, this.velocity = const Vec2.zero()});

  Vec2 position;
  Vec2 velocity;
}

/// A floating island. The ball lands on its flat top at [top]; the rest of
/// it is solid rock in the shape it is drawn, which the ball bounces off.
/// Over the Moon nothing has a flat top: [top] is the highest point there.
class Island {
  Island({
    required this.id,
    required double x,
    required double top,
    required this.halfWidth,
    required this.seed,
    this.cracked = false,
    this.end = false,
  }) : baseX = x,
       baseTop = top,
       x = x,
       top = top,
       lastX = x,
       lastTop = top;

  final int id;

  /// Where the island was made; on the Moon it floats about this point.
  double baseX;
  double baseTop;

  /// Where it is now, and where it was a tick ago.
  double x;
  double top;
  double lastX;
  double lastTop;
  final double halfWidth;

  /// Drives the island's art, so every island looks different.
  final int seed;

  /// A cracked island crumbles soon after the ball lands on it.
  final bool cracked;

  /// The last island of a world's road, with the portal above it.
  final bool end;

  /// Its place on its world's road, from 1; 0 for the island a road starts
  /// from.
  int road = 0;
  bool visited = false;
  double landTime = double.negativeInfinity;

  /// When it started to crumble, and how long it holds; null while whole.
  double? crumbleStart;
  double crumbleTime = GameConfig.crumbleTime;

  /// When floating began, for islands that float.
  double motionStart = 0;

  IslandBody? _body;
  WorldId? _bodyWorld;

  double get left => x - halfWidth;
  double get right => x + halfWidth;

  /// How far it has got through crumbling, 0 to 1.
  double crumbleProgress(double time) => crumbleStart == null
      ? 0
      : ((time - crumbleStart!) / crumbleTime).clamp(0.0, 1.0);
}

/// An island that crumbled, and when: drawn falling apart for a moment.
typedef Debris = ({Island island, double time});

enum GameState { idle, aiming, flying, warping, gameOver }

/// Where a flight touches down: an [island], or the hill when null.
typedef Touchdown = ({Island? island, double top, double x});

/// One round: drag back and release to fling the ball from island to island.
/// A new, higher island scores; a ball that drops off the bottom of the
/// screen ends the round.
class GameSession {
  /// A fixed [seed] gives the same islands every round (tests); without one
  /// every round is generated anew.
  GameSession({
    this.seed,
    this.caveStart = false,
    IslandBody Function(Island, WorldId)? bodyOf,
  }) : bodyOf =
           bodyOf ??
           ((island, world) =>
               islandBodyFromArt(island.seed, island.halfWidth, world)) {
    _startRound();
  }

  /// The solid outline of an island as it looks in a world.
  final IslandBody Function(Island, WorldId) bodyOf;

  /// Whether rounds at home start in the cave under the hill, as they do in
  /// the app, instead of on top of it.
  bool caveStart;

  /// Tests may pin this before [reset] to replay one layout.
  int? seed;
  final _seeds = math.Random();
  late math.Random _random;
  late int roundSeed;

  /// The walkable line of the starting hill of this world. Tests may lay
  /// another one.
  List<Vec2> get ground =>
      _ground ?? (_world.isHome ? pixelLandsGround : farGround);
  set ground(List<Vec2> line) => _ground = line;
  List<Vec2>? _ground;

  /// The pitch of the Wizard Stadium, level from wall to wall.
  static const _pitch = [
    Vec2(-1, GameConfig.arenaGround),
    Vec2(GameConfig.arenaWidth + 1, GameConfig.arenaGround),
  ];

  /// The hill of Pixel Lands is hollow; elsewhere it is solid.
  bool get _hasCave => _world.isHome && identical(ground, pixelLandsGround);

  /// The ground under a ball at [at]: the pitch, the hill, or the floor of
  /// the cave in it.
  List<Vec2> _floorAt(Vec2 at) {
    if (_world.wide) return _pitch;
    return _hasCave && at.y < pixelLandsLedge ? pixelLandsCave : ground;
  }

  /// Whether the ball rests in the cave under the hill, and has to come out
  /// before it can reach an island.
  bool get inCave =>
      _hasCave &&
      standing == null &&
      _launchOrigin.y < pixelLandsLedge &&
      _launchOrigin.x < pixelLandsRoof.last.x;

  /// Where a round starts, and the climb after the stadium.
  Vec2 get _startSpot {
    if (_hasCave && caveStart) {
      const x = GameConfig.caveStartX;
      return Vec2(x, groundRest(pixelLandsCave, x, ballRadius));
    }
    const x = GameConfig.startX;
    return Vec2(x, groundRest(ground, x, ballRadius));
  }

  /// How wide the world is, from wall to wall: the stadium is played with
  /// the phone on its side.
  double get worldWidth =>
      _world.wide ? GameConfig.arenaWidth : GameConfig.worldWidth;

  /// Whether wizards chase the ball in a world that has a chase; tests of
  /// other things there may turn it off.
  bool chasesEnabled = true;

  /// Classic rounds travel from world to world: each road ends at a portal.
  /// Challenges stay at home on an endless road.
  bool portalsEnabled = false;
  Portal? _portal;
  Portal? _strayPortal;

  /// Share of the landings on new islands that open a stray portal beside
  /// the ball. Tests that climb a road undisturbed set it to 0.
  double strayPortalChance = GameConfig.strayPortalChance;
  int _portalCount = 0;
  Portal? _warpPortal;
  double _warpStart = 0;
  Vec2 _warpBallStart = const Vec2.zero();
  bool _warpSwitched = false;

  WorldId _world = WorldId.home;
  WorldId _warpFrom = WorldId.home;

  /// World changes this round, the way home included.
  int worldVisits = 0;

  /// Islands made in the current world; its road ends at [GameConfig.
  /// islandsPerWorld].
  int _worldIslands = 0;
  double _worldSince = 0;

  /// When the ball came to rest; on ice it freezes if it stays.
  double _restSince = 0;

  /// Islands that crumbled lately, still falling apart on screen.
  final debris = <Debris>[];

  /// Speed along the ground of a rolling ball, + to the right; zero when it
  /// holds still.
  double _rollSpeed = 0;

  /// The lava surface in the Ember Lands, and when the ball got there.
  double? _lavaTop;
  double _lavaSince = 0;

  /// The ball's radius: smaller in the Wizard Stadium.
  double get ballRadius =>
      _world.wide ? GameConfig.arenaBallRadius : GameConfig.ballRadius;

  /// Whether the ball is in the air: flying, or thrown again in mid-air.
  bool get airborne =>
      _state == GameState.flying || (_state == GameState.aiming && _midAir);
  bool _midAir = false;

  /// Throws the ball has left in mid-air before it has to touch the grass:
  /// only the Wizard Stadium, which has nothing to stand on, gives any.
  int get airThrows => _airThrows;
  int _airThrows = 0;

  /// The red balls of the Wizard Stadium.
  final looseBalls = <LooseBall>[];

  /// When they start to fly about, and their own luck: the islands' must
  /// not depend on it.
  double _ballsLoose = 0;
  math.Random _ballRandom = math.Random(0);

  /// When the spiked ball last knocked the ball away.
  double knockedAt = double.negativeInfinity;

  /// The wizards chasing the ball in the Wizard Stadium.
  final chasers = <Chaser>[];

  /// When the chase began and how long it lasts; null when there is none.
  double? _chaseStart;
  double _chaseLength = GameConfig.chaseTime;
  bool _chaseWon = false;

  /// When the last lunge ended.
  double _lungedAt = double.negativeInfinity;

  /// The wizard who caught the ball and ended the round, and when; null
  /// otherwise.
  Chaser? catcher;
  double caughtTime = double.negativeInfinity;

  final Ball ball = Ball(position: const Vec2.zero());
  final scoring = ShotScore();
  final islands = <Island>[];
  int _islandCount = 0;
  GameState _state = GameState.idle;
  double _accumulator = 0;
  double _worldHeight = 0;
  double _simulationTime = 0;

  /// The island the ball rests on (or flew from); null on the hill.
  Island? standing;
  Vec2 _launchOrigin = const Vec2.zero();
  Vec2? _aimStart;
  Vec2 _drag = const Vec2.zero();
  double _dragLength = 0;
  double _cameraFrom = 0;
  double _cameraTo = 0;
  double _cameraStart = double.negativeInfinity;

  int updateCount = 0;
  double elapsedTime = 0;

  /// Every touchdown, short hops and falls back included.
  int touchdowns = 0;

  /// New, higher islands reached this round.
  int landings = 0;

  /// Touchdowns that scored nothing; each one breaks a perfect streak.
  int misses = 0;
  int wallBounces = 0;
  double cameraBottom = 0;
  double landTime = double.negativeInfinity;
  double wallTime = double.negativeInfinity;
  ShotAward? lastAward;
  double awardTime = double.negativeInfinity;

  GameState get state => _state;
  Portal? get portal => _portal;

  /// The rare portal that opened beside the ball, until it closes.
  Portal? get strayPortal => _strayPortal;

  /// The world the round is in now.
  WorldId get world => _world;

  /// The world the ball left through the current (or last) portal.
  WorldId get warpFrom => _warpFrom;

  /// Gravity in the current world.
  double get gravity => GameConfig.gravity * _world.gravityScale;

  /// Launch speed of a full drag in the current world.
  double get maxLaunchSpeed => GameConfig.vMax * _world.speedScale;

  /// Speed of a rolling ball along the ground, + to the right; zero when
  /// it holds still.
  double get rollSpeed => _rollSpeed;
  bool get rolling => _rollSpeed != 0;

  /// Friction that slows a rolling ball, in u/s²: far less on ice, and less
  /// where gravity is weak, as the ball presses on the ground less.
  double get rollFriction =>
      (_world.slides ? GameConfig.iceFriction : GameConfig.rollFriction) *
      (_uneven ? GameConfig.crownGrip : 1) *
      _world.gravityScale;

  /// Whether the ball stands on something without a level top.
  bool get _uneven => switch (standing) {
    final island? => _bodyOf(island).uneven,
    null => false,
  };

  /// Share of its speed along the ground that a landing ball keeps.
  double get rollKeep =>
      _world.slides ? GameConfig.iceKeep : GameConfig.rollKeep;

  /// Launch speed of a full drag right now: weaker while the ball rolls,
  /// and on ice once it starts to freeze.
  double get launchSpeed =>
      maxLaunchSpeed *
      (rolling ? GameConfig.rollJumpScale : 1) *
      (1 - (1 - GameConfig.frostWeakest) * frost);

  /// How frozen the ball is, 0 to 1: on Ice Peak it freezes when it stands
  /// still too long, and thaws as soon as it flies.
  double get frost {
    if (!_world.freezes ||
        (_state != GameState.idle && _state != GameState.aiming)) {
      return 0;
    }
    return ((_simulationTime - _restSince - GameConfig.frostDelay) /
            GameConfig.frostTime)
        .clamp(0.0, 1.0);
  }

  /// Islands left in this world's road before the portal; null on an
  /// endless road.
  int? get islandsLeft => portalsEnabled && !_world.chases
      ? GameConfig.islandsPerWorld - (standing?.road ?? 0)
      : null;

  /// Seconds the ball still has to hold out in the chase of the Wizard
  /// Stadium: 0 once it is won, null when there is no chase.
  double? get chaseLeft {
    final start = _chaseStart;
    if (start == null) return null;
    if (_chaseWon) return 0;
    return (start + _chaseLength - _simulationTime).clamp(0.0, _chaseLength);
  }

  /// Whether the ball held out until the chase was over.
  bool get chaseWon => _chaseWon;

  /// Whether a wizard is winding up to lunge at the ball or lunging now.
  bool get diveComing => chasers.any((chaser) => chaser.dangerous);

  /// How long a wizard winds up before it lunges, now: shorter towards the end
  /// of the chase.
  double get chaseAim =>
      GameConfig.chaseAimStart +
      (GameConfig.chaseAimEnd - GameConfig.chaseAimStart) * chaseProgress;

  /// How far through the chase it is, 0 to 1: the wizards get faster and
  /// wind up quicker towards the end.
  double get chaseProgress {
    final left = chaseLeft;
    if (left == null) return 0;
    return (1 - left / GameConfig.chaseTime).clamp(0.0, 1.0);
  }

  /// Height of the rising lava in the Ember Lands; null in other worlds.
  double? get lavaTop => _lavaTop;

  /// How fast the lava rises now: a little faster every second there, and
  /// faster still while the volcano erupts.
  double get lavaSpeed =>
      math.min(
        GameConfig.lavaSpeedMax,
        GameConfig.lavaSpeed +
            GameConfig.lavaAccel * (_simulationTime - _lavaSince),
      ) *
      (eruption == null ? 1 : GameConfig.eruptionBoost);

  /// How far the volcano's eruption has got, 0 to 1, in the Ember Lands;
  /// null between eruptions. The first comes a while after arriving.
  double? get eruption {
    if (_lavaTop == null) return null;
    final since = _simulationTime - _lavaSince;
    final into =
        since % GameConfig.eruptionEvery -
        (GameConfig.eruptionEvery - GameConfig.eruptionTime);
    if (since < GameConfig.eruptionEvery - GameConfig.eruptionTime ||
        into < 0) {
      return null;
    }
    return into / GameConfig.eruptionTime;
  }

  /// The portal the ball is travelling through, while [state] is warping.
  Portal? get warpPortal => _warpPortal;
  double get warpProgress => _state == GameState.warping
      ? ((_simulationTime - _warpStart) / GameConfig.warpTime).clamp(0, 1)
      : 0;
  Vec2 get launchOrigin => _launchOrigin;
  Vec2 get drag => _drag;
  double get dragLength => _dragLength;
  double get strength => _dragLength / GameConfig.maxDrag;
  double get simulationTime => _simulationTime;
  double get worldHeight => _worldHeight;
  int get score => scoring.total;

  /// Height of the surface the ball rests on.
  double get standingTop =>
      standing?.top ??
      groundRest(_floorAt(_launchOrigin), _launchOrigin.x, ballRadius) -
          ballRadius;

  void resize(double worldHeight) {
    if (!worldHeight.isFinite ||
        worldHeight <= 0 ||
        worldHeight == _worldHeight) {
      return;
    }
    _worldHeight = worldHeight;
    cancelAim();
    if (_world.wide) {
      cameraBottom = 0;
      return;
    }
    _spawnIslands();
  }

  // ── aiming ──────────────────────────────────────────────────────────────

  /// Starts an aim. The ball may still be rolling: the throw then starts
  /// from wherever it has got to, and is weaker unless it has stopped.
  ///
  /// In the Wizard Stadium it may be in the air, as long as it has a throw
  /// left there: it flies on until it is let go.
  bool beginAim(Vec2 point) {
    final midAir = _state == GameState.flying && _airThrows > 0;
    if ((_state != GameState.idle && !midAir) || !point.isFinite) return false;
    _midAir = midAir;
    _aimStart = point;
    _drag = const Vec2.zero();
    _dragLength = 0;
    _state = GameState.aiming;
    return true;
  }

  void moveAim(Vec2 point) {
    if (_state != GameState.aiming || !point.isFinite) return;
    final delta = point - _aimStart!;
    final length = delta.length;
    if (!length.isFinite) return;
    _dragLength = math.min(length, GameConfig.maxDrag);
    _drag = length > GameConfig.maxDrag
        ? delta * (GameConfig.maxDrag / length)
        : delta;
  }

  bool releaseAim(Vec2 point) {
    if (_state != GameState.aiming) return false;
    if (!point.isFinite || !(point - _aimStart!).length.isFinite) {
      cancelAim();
      return false;
    }
    moveAim(point);
    if (_dragLength < GameConfig.minDrag) {
      cancelAim();
      return false;
    }
    if (_midAir) {
      _airThrows -= 1;
      _midAir = false;
    } else {
      ball.position = _launchOrigin;
      _airThrows = _world.wide ? GameConfig.arenaAirThrows : 0;
    }
    ball.velocity = _launchVelocity;
    _aimStart = null;
    _accumulator = 0;
    wallBounces = 0;
    _rollSpeed = 0;
    _state = GameState.flying;
    return true;
  }

  void cancelAim() {
    if (_state != GameState.aiming) return;
    _aimStart = null;
    _drag = const Vec2.zero();
    _dragLength = 0;
    _state = _midAir ? GameState.flying : GameState.idle;
    _midAir = false;
  }

  /// Where a throw starts: the ball itself in mid-air.
  Vec2 get _throwOrigin => airborne ? ball.position : _launchOrigin;

  Vec2 get _launchVelocity => _drag * (-launchSpeed / GameConfig.maxDrag);

  /// The first moments of the flight the current drag would launch.
  List<Vec2> previewTrajectory() {
    if (_state != GameState.aiming || _dragLength == 0) return const [];
    final preview = Ball(position: _throwOrigin, velocity: _launchVelocity);
    return _ahead((advance) {
      final points = <Vec2>[];
      var tick = 0;
      var landed = false;
      for (var dot = 1; dot <= GameConfig.previewDots; dot++) {
        final targetTick = (dot * GameConfig.previewStep / GameConfig.fixedDt)
            .floor();
        while (tick < targetTick && !landed) {
          tick += 1;
          advance(tick);
          if (_flightTick(preview) case final touch?) {
            preview.position = Vec2(touch.x, touch.top + ballRadius);
            landed = true;
          }
        }
        points.add(preview.position);
      }
      return points;
    });
  }

  /// Where a throw with [drag] would come down, flown with the real
  /// physics against the islands as they are now; null if it falls off the
  /// screen first. Tests and the bot use it to plan throws.
  ({Touchdown touch, Vec2 velocity})? predictLanding(Vec2 drag) {
    final ball = Ball(
      position: _throwOrigin,
      velocity: drag * (-launchSpeed / GameConfig.maxDrag),
    );
    return _ahead((advance) {
      for (var tick = 1; tick <= 1200; tick++) {
        advance(tick);
        if (_flightTick(ball) case final touch?) {
          return (touch: touch, velocity: ball.velocity);
        }
        if (ball.position.y < cameraBottom - 2 && ball.velocity.y < 0) break;
      }
      return null;
    });
  }

  /// Where a throw with [drag] would come to rest, hops, rolls and all: what
  /// it ends up standing on (null for the hill) and the ball's centre there;
  /// null if it falls off the screen. Tests and the bot use it.
  ({Island? island, Vec2 at})? predictRest(Vec2 drag) {
    if (_state != GameState.idle && _state != GameState.aiming) return null;
    final saved = (standing, _state, _rollSpeed, _launchOrigin, _restSince);
    final aim = (_aimStart, _drag, _dragLength, wallBounces);
    final at = ball.position;
    final speed = ball.velocity;
    try {
      ball.position = _launchOrigin;
      ball.velocity = drag * (-launchSpeed / GameConfig.maxDrag);
      _rollSpeed = 0;
      _state = GameState.flying;
      return _ahead((advance) {
        for (var tick = 1; tick <= 2400; tick++) {
          advance(tick);
          if (_state == GameState.flying) {
            if (_flightTick(ball) case final touch?) {
              _state = GameState.idle;
              _putDown(touch);
            }
            if (ball.position.y < cameraBottom - 2 && ball.velocity.y < 0) {
              return null;
            }
          } else {
            _ride();
            _roll();
          }
          if (_state == GameState.idle && _rollSpeed == 0) {
            return (island: standing, at: ball.position);
          }
        }
        return null;
      });
    } finally {
      standing = saved.$1;
      _state = saved.$2;
      _rollSpeed = saved.$3;
      _launchOrigin = saved.$4;
      _restSince = saved.$5;
      _aimStart = aim.$1;
      _drag = aim.$2;
      _dragLength = aim.$3;
      wallBounces = aim.$4;
      ball
        ..position = at
        ..velocity = speed;
    }
  }

  // ── simulation ──────────────────────────────────────────────────────────

  void update(double dt) {
    if (!dt.isFinite || dt < 0) return;
    updateCount += 1;
    elapsedTime += dt;
    _accumulator += dt;
    // Tolerance prevents equivalent frame partitions losing a tick to rounding.
    while (_accumulator + 1e-12 >= GameConfig.fixedDt) {
      _accumulator = math.max(0, _accumulator - GameConfig.fixedDt);
      _simulationTime += GameConfig.fixedDt;
      _moveCamera();
      _moveIslands();
      _crumble();
      if (_lavaTop != null) _riseLava();
      if (_strayPortal?.closesAt case final closes?
          when closes <= _simulationTime) {
        _strayPortal = null;
      }
      if (airborne) {
        _fly();
        if (_world.wide && airborne) _touchArenaBalls();
      } else if (_state == GameState.warping) {
        _advanceWarp();
      } else if (_rollSpeed != 0 &&
          (_state == GameState.idle || _state == GameState.aiming)) {
        _roll();
      }
      if (looseBalls.isNotEmpty) _flyLooseBalls();
      if (_chaseStart != null) _chase();
    }
  }

  void _fly() {
    final touch = _flightTick(
      ball,
      onWall: () {
        wallBounces += 1;
        wallTime = _simulationTime;
      },
      onStep: _checkPortal,
    );
    if (touch != null) {
      _land(touch);
      return;
    }
    if (_state == GameState.flying &&
        ball.position.y + ballRadius < cameraBottom - GameConfig.deathMargin &&
        ball.velocity.y < 0) {
      _state = GameState.gameOver;
    }
  }

  /// One tick of flight: gravity, the side walls, a landing, and the rock
  /// of the islands. The path of the tick is checked in short pieces, so a
  /// fast ball cannot skip through a thin island. Returns where it lands,
  /// if it does. [onStep] then checks the portal, which may end the flight.
  Touchdown? _flightTick(
    Ball target, {
    void Function()? onWall,
    void Function(Vec2 previous)? onStep,
  }) {
    final previous = target.position;
    if (_advance(target, GameConfig.fixedDt)) onWall?.call();
    if (_touchdown(previous, target) case final touch?) return touch;
    final end = target.position;
    final travel = end - previous;
    final pieces = math.max(1, (travel.length / 0.06).ceil());
    for (var i = 1; i <= pieces; i++) {
      target.position = previous + travel * (i / pieces);
      final (hit, touch) = _hitIslands(target);
      if (touch != null) return touch;
      if (hit || _hitHill(target)) break;
    }
    onStep?.call(previous);
    return null;
  }

  /// Bounces the ball off the rock of any island it has run into: off the
  /// underside, the sides and the corners, pixel for pixel as they are
  /// drawn. The flat top is where it lands instead; on an uneven one it lands
  /// here, once it comes down softly enough where it is not too steep, and
  /// hops until then.
  (bool, Touchdown?) _hitIslands(Ball target) {
    final r = ballRadius;
    const unit = IslandBody.unit;
    var hit = false;
    for (final island in islands) {
      final body = _bodyOf(island);
      if (body.first < 0) continue;
      final p = target.position;
      if (p.x + r < island.x + body.left(body.first) ||
          p.x - r > island.x + body.left(body.last) + unit ||
          p.y - r > island.top ||
          p.y + r < island.top - body.depth) {
        continue;
      }
      var best = double.infinity;
      var closest = p;
      var inside = -1;
      final from = math.max(
        body.first,
        body.origin + ((p.x - r - island.x) / unit).floor(),
      );
      final to = math.min(
        body.last,
        body.origin + ((p.x + r - island.x) / unit).floor(),
      );
      for (var i = from; i <= to; i++) {
        if (body.top[i] < 0) continue;
        final left = island.x + body.left(i);
        final right = left + unit;
        final high = island.top - body.top[i] * unit;
        final low = island.top - (body.bottom[i] + 1) * unit;
        final cx = p.x.clamp(left, right);
        final cy = p.y.clamp(low, high);
        final dx = p.x - cx;
        final dy = p.y - cy;
        final d2 = dx * dx + dy * dy;
        if (d2 < best) {
          best = d2;
          closest = Vec2(cx, cy);
          inside = d2 == 0 ? i : -1;
        }
      }
      if (best >= r * r - 1e-9) continue;
      Vec2 normal;
      if (inside >= 0) {
        // Deep in the rock: out the way it came, up or down.
        final up = target.velocity.y <= 0;
        final edge = up
            ? island.top - body.top[inside] * unit
            : island.top - (body.bottom[inside] + 1) * unit;
        normal = Vec2(0, up ? 1 : -1);
        target.position = Vec2(p.x, edge + normal.y * r);
      } else {
        final d = math.sqrt(best);
        normal = (p - closest) * (1 / d);
        target.position = closest + normal * r;
      }
      var friction = GameConfig.bodyFriction;
      var bounce = GameConfig.bodyRestitution;
      var steep = double.infinity;
      if (body.uneven && normal.y > 0.3) {
        // The slope under the ball, not the corner of a pixel.
        final x = target.position.x;
        final slope = _slopeOn(island, x, target.position.y + 0.05);
        if (slope != null) {
          steep = slope.abs();
          normal = Vec2(-slope, 1) * (1 / math.sqrt(1 + slope * slope));
          friction = GameConfig.crownFriction;
          bounce = GameConfig.crownBounce;
        }
      }
      final into = target.velocity.dot(normal);
      if (steep < GameConfig.crownSteep &&
          target.velocity.y <= 0 &&
          into <= 0 &&
          into > -GameConfig.crownSettle) {
        final x = target.position.x;
        final top = target.position.y - r;
        return (true, (island: island, top: top, x: x));
      }
      if (into < 0) {
        final along = target.velocity - normal * into;
        target.velocity = along * friction - normal * (into * bounce);
      }
      hit = true;
    }
    return (hit, null);
  }

  /// Height of the ball's centre on the outline of an uneven [island].
  double _restOn(Island island, double x, {double ceiling = double.infinity}) =>
      island.top +
      _bodyOf(island)
          .rest(x - island.x, ballRadius, ceiling: ceiling - island.top);

  /// Rise over run of [_restOn] at [x], or null past the ends.
  double? _slopeOn(Island island, double x, double ceiling) {
    const step = 0.03;
    final left = _restOn(island, x - step, ceiling: ceiling);
    final right = _restOn(island, x + step, ceiling: ceiling);
    if (!left.isFinite || !right.isFinite) return null;
    return (right - left) / (2 * step);
  }

  /// Bounces the ball off the rock of the hill where it does not come down
  /// on it: the cliff, a slope it flies into, and the walls and the roof of
  /// the cave.
  bool _hitHill(Ball target) {
    if (_world.wide || ground.length < 2) return false;
    final p = target.position;
    final r = ballRadius;
    if (p.y > _hillTop + r) return false;
    var near = nearestOnLine(_floorAt(p), p);
    if (_hasCave) {
      final roof = nearestOnLine(pixelLandsRoof, p);
      if ((p - roof).length < (p - near).length) near = roof;
    }
    final away = p - near;
    final distance = away.length;
    if (distance >= r - 1e-6 || distance < 1e-9) return false;
    final normal = away * (1 / distance);
    target.position = near + normal * r;
    final into = target.velocity.dot(normal);
    if (into < 0) {
      final along = target.velocity - normal * into;
      target.velocity =
          along * GameConfig.bodyFriction -
          normal * (into * GameConfig.bodyRestitution);
    }
    return true;
  }

  double get _hillTop =>
      ground.fold(double.negativeInfinity, (top, p) => math.max(top, p.y));

  IslandBody _bodyOf(Island island) {
    if (island._bodyWorld != _world || island._body == null) {
      island._body = bodyOf(island, _world);
      island._bodyWorld = _world;
    }
    return island._body!;
  }

  /// A step of free flight; returns whether a side wall bounced the ball.
  bool _advance(Ball target, double dt) {
    target.velocity = target.velocity - Vec2(0, gravity * dt);
    target.position = target.position + target.velocity * dt;
    final left = ballRadius;
    final right = worldWidth - ballRadius;
    // The stadium's sky has a lid, so the ball never leaves the screen.
    final lid = _arenaTop - ballRadius;
    if (_world.wide && target.position.y > lid && target.velocity.y > 0) {
      target.position = Vec2(target.position.x, lid);
      target.velocity = Vec2(target.velocity.x, -target.velocity.y * 0.3);
    }
    if (target.position.x >= left && target.position.x <= right) return false;
    final edge = target.position.x < left ? left : right;
    target.position = Vec2(2 * edge - target.position.x, target.position.y);
    target.velocity = Vec2(
      -target.velocity.x * GameConfig.wallRestitution,
      target.velocity.y,
    );
    return true;
  }

  /// The highest surface the ball's bottom crossed on the way down.
  Touchdown? _touchdown(Vec2 previous, Ball target) {
    if (target.velocity.y >= 0) return null;
    final r = ballRadius;
    final from = previous.y - r;
    final to = target.position.y - r;
    double crossX(double height) {
      final t = (from - height) / (from - to);
      return previous.x + (target.position.x - previous.x) * t;
    }

    Touchdown? best;
    for (final island in islands) {
      // It lands on the outline of these instead: see [_hitIslands].
      if (_bodyOf(island).uneven) continue;
      final top = island.top;
      // A floating island may have risen to meet the ball this tick.
      final was = math.min(island.lastTop, top);
      if (from < was || to >= top) continue;
      if (best != null && top <= best.top) continue;
      final x = from == to
          ? target.position.x
          : crossX(top).clamp(
              math.min(previous.x, target.position.x),
              math.max(previous.x, target.position.x),
            );
      if ((x - island.x).abs() > island.halfWidth + r * GameConfig.landSlack) {
        continue;
      }
      best = (island: island, top: top, x: x.toDouble());
    }
    // The hill: the ball's centre comes down onto where it would rest.
    final low = _hasCave && previous.y < pixelLandsLedge;
    // Never down inside the back wall of the cave.
    final x = low
        ? math.max(target.position.x, pixelLandsRoof.first.x + r)
        : target.position.x;
    final rest = groundRest(_floorAt(previous), x, r, ceiling: previous.y);
    if (previous.y >= rest &&
        target.position.y < rest &&
        (best == null || rest - r > best.top)) {
      best = (island: null, top: rest - r, x: x);
    }
    return best;
  }

  /// Puts the ball down where it [touch]es. Inertia: it keeps part of its
  /// speed along the ground and rolls on, much further on ice.
  void _putDown(Touchdown touch) {
    final island = touch.island;
    final incoming = ball.velocity;
    final r = ballRadius;
    final x = touch.x.clamp(r, worldWidth - r);
    standing = island;
    // On the hill the touchdown already knows the height it came down on.
    final rest = island == null
        ? touch.top + r
        : _rest(x, ceiling: touch.top + r + 0.1);
    ball.position = Vec2(x, rest.isFinite ? rest : touch.top + r);
    ball.velocity = const Vec2.zero();
    _launchOrigin = ball.position;
    final slope = _restSlope(x);
    final along =
        (incoming.x + incoming.y * slope) / math.sqrt(1 + slope * slope);
    final speed = along * rollKeep;
    _rollSpeed = speed.abs() > GameConfig.rollStopSpeed ? speed : 0;
    _startRollingIfLoose();
  }

  void _land(Touchdown touch) {
    final island = touch.island;
    final fromTop = standingTop;
    _putDown(touch);
    touchdowns += 1;
    landTime = _simulationTime;
    _restSince = _simulationTime;
    island?.landTime = _simulationTime;
    if (island != null && island.cracked) {
      island.crumbleStart ??= _simulationTime;
    }
    // Aimed in mid-air, it goes on being aimed from where it lies now.
    if (!_midAir) _state = GameState.idle;
    _midAir = false;
    _airThrows = 0;
    // In the stadium the grass is just grass: points hang in the air.
    if (_world.wide) return;
    final scored =
        island != null &&
        !island.visited &&
        island.top > fromTop + GameConfig.collisionEpsilon;
    if (!scored) {
      misses += 1;
      scoring.perfectStreak = 0;
      return;
    }
    // Islands it flew past no longer count either.
    for (final other in islands) {
      if (other.top <= island.top) other.visited = true;
    }
    landings += 1;
    final perfect =
        (ball.position.x - island.x).abs() <=
        island.halfWidth * GameConfig.perfectZone;
    lastAward = scoring.land(
      perfect: perfect,
      wallBounces: wallBounces,
      multiplier: _world.scoreMultiplier,
    );
    _maybeStrayPortal(island);
    awardTime = _simulationTime;
    _cameraFrom = cameraBottom;
    _cameraTo = math.max(
      _cameraTo,
      island.top - _worldHeight * GameConfig.cameraAnchor,
    );
    _cameraStart = _simulationTime;
    _spawnIslands();
  }

  /// Height of the ball's centre resting at [x] on what it stands on: an
  /// island's flat top, its corners rounded by the ball, the outline of an
  /// uneven one, or the hill. Minus infinity past an island's corner, where
  /// nothing holds it up. On an outline and the hill, ground higher than [ceiling] is left out: it is a wall
  /// beside the ball, not ground under it.
  double _rest(double x, {double ceiling = double.infinity}) {
    final r = ballRadius;
    final island = standing;
    if (island == null) {
      return groundRest(_floorAt(ball.position), x, r, ceiling: ceiling);
    }
    if (_bodyOf(island).uneven) return _restOn(island, x, ceiling: ceiling);
    final out = (x - island.x).abs() - island.halfWidth;
    if (out <= 0) return island.top + r;
    if (out >= r) return double.negativeInfinity;
    return island.top + math.sqrt(r * r - out * out);
  }

  /// Rise over run of [_rest] at [x], for the ball where it is now.
  double _restSlope(double x) {
    const step = 0.01;
    final ceiling = ball.position.y + 0.05;
    final island = standing;
    if (island != null && _bodyOf(island).uneven) {
      return _slopeOn(island, x, ceiling) ?? (x > island.x ? -10 : 10);
    }
    final left = _rest(x - step, ceiling: ceiling);
    final right = _rest(x + step, ceiling: ceiling);
    if (!left.isFinite || !right.isFinite) {
      // At the very lip of an island: the ground falls away outwards.
      return x > standing!.x ? -10 : 10;
    }
    return (right - left) / (2 * step);
  }

  /// Whether the ball's centre is past the edge of its island, where it
  /// rests on the corner alone and nothing can hold it there.
  bool _pastEdge(double x) {
    final island = standing;
    return island != null &&
        !_bodyOf(island).uneven &&
        (x - island.x).abs() > island.halfWidth;
  }

  /// The pull of gravity along the ground at [x], + towards +x.
  double _pullAt(double x) {
    final slope = _restSlope(x);
    return -gravity *
        GameConfig.rollInertia *
        slope /
        math.sqrt(1 + slope * slope);
  }

  /// Whether a slow ball stays at [x]: the ground is gentle enough there, or
  /// it is cradled in a notch that pulls it back from both sides.
  bool _holds(double x) =>
      _pullAt(x).abs() <= rollFriction ||
      _uneven && _pullAt(x - 0.05) > 0 && _pullAt(x + 0.05) < 0;

  /// A ball put down where the ground cannot hold it starts to roll: past an
  /// island's edge, or on a slope steeper than friction allows.
  void _startRollingIfLoose() {
    if (_rollSpeed != 0) return;
    final x = ball.position.x;
    final pull = _pullAt(x);
    if (_pastEdge(x)) {
      _rollSpeed = (x > standing!.x ? 1 : -1) * 1e-6;
    } else if (!_holds(x)) {
      _rollSpeed = pull.sign * 1e-6;
    }
  }

  /// One tick of a rolling ball. Slopes pull it down and friction slows it;
  /// it stops where the ground is gentle enough to hold it, bounces off the
  /// side walls and off steps too steep to roll up, and flies off wherever
  /// the ground falls away faster than it can follow: over an island's edge
  /// or the cliff.
  void _roll() {
    const dt = GameConfig.fixedDt;
    final r = ballRadius;
    final x0 = ball.position.x;
    final y0 = ball.position.y;
    final slope = _restSlope(x0);
    final norm = math.sqrt(1 + slope * slope);
    final pull = -gravity * GameConfig.rollInertia * slope / norm;
    // On an island's corner nothing holds the ball: friction lets go.
    final friction = _pastEdge(x0) ? 0.0 : rollFriction;
    final before = _rollSpeed;
    var speed = before + (pull - friction * before.sign) * dt;
    if (speed.sign != before.sign) {
      // Friction stops the ball; the slope may set it off the other way.
      speed = pull.abs() > friction ? pull.sign * 1e-6 : 0.0;
    }
    final vx = speed / norm;
    final vy = speed * slope / norm;
    var x = x0 + vx * dt;
    final left = r;
    final right = worldWidth - r;
    if (x < left || x > right) {
      final edge = x < left ? left : right;
      x = 2 * edge - x;
      speed = -speed * GameConfig.wallRestitution;
    }
    // Ground it can roll onto, and anything taller ahead: a wall.
    final y = _rest(
      x,
      ceiling: y0 + 0.002 + (x - x0).abs() * GameConfig.rollWallSlope,
    );
    final wall = _rest(x);
    if (wall > y + 0.01 && wall > _rest(x0)) {
      // Too slow to bounce back: it comes to rest against the wall.
      final back = -speed * GameConfig.wallRestitution;
      _rollSpeed = back.abs() < GameConfig.rollStopSpeed ? 0 : back;
      return;
    }
    // The ground falls away faster than a free fall: the ball flies off,
    // and any aim in progress is lost.
    final fall = y0 + vy * dt - gravity * dt * dt / 2;
    if (!y.isFinite || y < fall) {
      _rollSpeed = 0;
      _aimStart = null;
      _drag = const Vec2.zero();
      _dragLength = 0;
      ball.position = Vec2(x, fall);
      ball.velocity = Vec2(vx, vy - gravity * dt);
      wallBounces = 0;
      _state = GameState.flying;
      return;
    }
    ball.position = Vec2(x, y);
    _launchOrigin = ball.position;
    // Slow on ground gentle enough to hold it: the ball stops.
    if (speed.abs() < GameConfig.rollStopSpeed && !_pastEdge(x) && _holds(x)) {
      speed = 0;
    }
    _rollSpeed = speed;
    // Frost sets in once the ball holds still.
    if (speed != 0) _restSince = _simulationTime;
  }

  /// One tick of the Ember Lands' lava: it creeps up, never lags far below
  /// the screen, and ends the round when it reaches the ball. It waits while
  /// the ball rides a portal.
  void _riseLava() {
    if (_state == GameState.warping || _state == GameState.gameOver) return;
    final lava = math.max(
      _lavaTop! + lavaSpeed * GameConfig.fixedDt,
      cameraBottom - GameConfig.lavaLag,
    );
    _lavaTop = lava;
    // Islands the lava comes near crumble into it.
    for (final island in islands) {
      if (island.crumbleStart == null &&
          island.top - lava < GameConfig.lavaCrumbleReach) {
        island.crumbleStart = _simulationTime;
        island.crumbleTime = GameConfig.lavaCrumbleTime;
      }
    }
    if (ball.position.y - ballRadius > lava) return;
    _aimStart = null;
    _drag = const Vec2.zero();
    _dragLength = 0;
    _rollSpeed = 0;
    _state = GameState.gameOver;
  }

  /// Floating islands move; a ball resting on one moves with it.
  void _moveIslands() {
    for (final island in islands) {
      island.lastX = island.x;
      island.lastTop = island.top;
    }
    if (!_world.drifts) return;
    _poseIslands(_simulationTime);
    if (_state == GameState.idle || _state == GameState.aiming) _ride();
  }

  /// A ball on a floating island moves with it.
  void _ride() {
    if (standing case final under?) {
      final shift = Vec2(under.x - under.lastX, under.top - under.lastTop);
      ball.position = ball.position + shift;
      _launchOrigin = _launchOrigin + shift;
    }
  }

  /// Puts moving islands where they are at [time]: on the Moon each one
  /// sways on its own slow loop about where it was made. The last island of
  /// a road stays put under its portal.
  void _poseIslands(double time) {
    for (final island in islands) {
      if (island.end) continue;
      final t = time - island.motionStart;
      final h = hash(island.seed);
      final side = (h >> 16).isEven ? 1 : -1;
      final wx = 0.5 + (h & 255) / 255 * 0.3;
      final wy = 0.65 + (h >> 8 & 255) / 255 * 0.35;
      island.x = island.baseX + side * GameConfig.driftX * math.sin(wx * t);
      island.top = island.baseTop + GameConfig.driftY * math.sin(wy * t);
    }
  }

  /// Runs [fly] with the floating islands moved on through time as it
  /// calls [tick], so a planned flight meets them where they will be; puts
  /// them back afterwards.
  T _ahead<T>(T Function(void Function(int ticks) tick) fly) {
    if (!_world.drifts) return fly((_) {});
    final saved = [
      for (final island in islands)
        (island.x, island.top, island.lastX, island.lastTop),
    ];
    try {
      return fly((ticks) {
        for (final island in islands) {
          island.lastX = island.x;
          island.lastTop = island.top;
        }
        _poseIslands(_simulationTime + ticks * GameConfig.fixedDt);
      });
    } finally {
      for (var i = 0; i < islands.length; i++) {
        final pose = saved[i];
        islands[i]
          ..x = pose.$1
          ..top = pose.$2
          ..lastX = pose.$3
          ..lastTop = pose.$4;
      }
    }
  }

  /// Cracked islands break apart once their time is up; a ball on one falls.
  void _crumble() {
    debris.removeWhere(
      (piece) => _simulationTime - piece.time > GameConfig.debrisTime,
    );
    final broken = islands
        .where((island) => island.crumbleProgress(_simulationTime) >= 1)
        .toList();
    for (final island in broken) {
      islands.remove(island);
      debris.add((island: island, time: _simulationTime));
      if (island == _portalIsland) _portalIsland = null;
      if (standing != island) continue;
      standing = null;
      if (_state == GameState.idle || _state == GameState.aiming) {
        _aimStart = null;
        _drag = const Vec2.zero();
        _dragLength = 0;
        _rollSpeed = 0;
        ball.velocity = const Vec2.zero();
        wallBounces = 0;
        _state = GameState.flying;
      }
    }
  }

  /// A stable hash of an island's seed, for its own little motions.
  static int hash(int seed) {
    var h = seed * 0x9E3779B1 & 0x7FFFFFFF;
    h ^= h >> 15;
    h = h * 0x2C1B3C6D & 0x7FFFFFFF;
    return h ^ (h >> 12);
  }

  void _moveCamera() {
    if (_world.wide) return;
    final t = ((_simulationTime - _cameraStart) / GameConfig.cameraTime).clamp(
      0.0,
      1.0,
    );
    final eased = 1 - math.pow(1 - t, 3).toDouble();
    cameraBottom = _cameraFrom + (_cameraTo - _cameraFrom) * eased;
    // Islands well below the screen are gone for good.
    islands.removeWhere(
      (island) => island.top < cameraBottom - 6 && island != standing,
    );
  }

  // ── the chase ───────────────────────────────────────────────────────────

  /// The wizards of the picture come alive where they are painted and
  /// chase the ball for [length] seconds, from the moment the ride through the portal is over.
  void _startChase(double length) {
    _stopChase();
    final start = _arenaWakes;
    _chaseStart = start;
    _lungedAt = double.negativeInfinity;
    _chaseLength = length;
    for (var i = 0; i < GameConfig.chasers; i++) {
      final spot = wizardSpots[i % wizardSpots.length];
      chasers.add(
        Chaser(
            index: i,
            phase: i * 2 * math.pi / GameConfig.chasers,
            position: spot.at,
          )
          ..facing = spot.facing
          ..since = start,
      );
    }
  }

  /// When the wizards and the balls come alive: a moment after the ride.
  double get _arenaWakes =>
      GameConfig.chaseWake +
      (_state == GameState.warping
          ? _warpStart + GameConfig.warpTime
          : _simulationTime);

  void _stopChase() {
    chasers.clear();
    _chaseStart = null;
    _chaseWon = false;
    catcher = null;
  }

  /// The ball held out: the wizards fly away and a portal onwards opens.
  void _winChase() {
    _chaseWon = true;
    for (final chaser in chasers) {
      chaser
        ..mode = ChaserMode.leaving
        ..since = _simulationTime;
    }
    if (portalsEnabled) openPortal();
  }

  /// One tick of the chase. The wizards fly after the ball wherever it
  /// goes, each from its own side; one that gets near winds up and lunges
  /// at it, then has to catch its breath. Any that touches the ball before
  /// it is spent catches it. Once the time is up they leave.
  void _chase() {
    if (_state == GameState.warping) return;
    if (_state == GameState.gameOver) {
      _carryOff();
      return;
    }
    final now = _simulationTime;
    final start = _chaseStart!;
    if (now < start) return;
    if (!_chaseWon && now >= start + _chaseLength) _winChase();
    const dt = GameConfig.fixedDt;
    final leader = _chaseLeader();
    for (final chaser in chasers) {
      final apart = (ball.position - chaser.position).length;
      switch (chaser.mode) {
        case ChaserMode.chasing:
          final leads = identical(chaser, leader);
          final quarry = leads ? null : _quarryOf(chaser, now);
          chaser.quarry = quarry;
          _pursue(chaser, now, leads: leads, quarry: quarry);
          if (quarry != null &&
              (quarry.position - chaser.position).length <
                  GameConfig.looseBallCatch) {
            quarry
              ..holder = chaser
              ..heldSince = now;
            chaser.quarry = null;
          }
          // Only at a ball it can take aim at: one in the air is chased,
          // and caught by touching it.
          if (leads &&
              apart < GameConfig.chaseReach &&
              now - _lungedAt >= GameConfig.chaseGap &&
              !airborne) {
            chaser
              ..mode = ChaserMode.aiming
              ..target = ball.position
              ..since = now;
          }
        case ChaserMode.aiming:
          // It has picked its spot: a ball that has gone gets away.
          final line = chaser.target - chaser.position;
          final reach = line.length;
          chaser
            ..velocity = chaser.velocity * 0.93
            ..facing = line.x >= 0 ? 1 : -1;
          if (now - chaser.since >= chaseAim) {
            chaser
              ..mode = ChaserMode.diving
              ..since = now
              ..velocity = reach < 1e-6
                  ? Vec2(chaser.facing * GameConfig.chaseDive, 0)
                  : line * (GameConfig.chaseDive / reach);
          }
        case ChaserMode.diving:
          if (now - chaser.since >= GameConfig.chaseDiveTime) {
            chaser
              ..mode = ChaserMode.resting
              ..since = now;
            _lungedAt = now;
          }
        case ChaserMode.resting:
          chaser.velocity = chaser.velocity * 0.96;
          if (now - chaser.since >= GameConfig.chaseRest) {
            chaser
              ..mode = ChaserMode.chasing
              ..since = now;
          }
        case ChaserMode.leaving:
          final out = chaser.position.x < worldWidth / 2 ? -1 : 1;
          chaser.velocity = Vec2(
            out * GameConfig.chaseLeave,
            GameConfig.chaseLeave * 0.4,
          );
      }
      chaser.position = chaser.position + chaser.velocity * dt;
      if (chaser.dangerous || chaser.mode == ChaserMode.resting) {
        // A lunge ends at the stands and at the grass.
        chaser.position = Vec2(
          chaser.position.x.clamp(0.5, worldWidth - 0.5),
          chaser.position.y.clamp(
            GameConfig.arenaGround + 0.5,
            math.max(GameConfig.arenaGround + 0.5, _arenaTop - 0.5),
          ),
        );
      }
      if (chaser.mode != ChaserMode.aiming && chaser.velocity.x.abs() > 0.4) {
        chaser.facing = chaser.velocity.x > 0 ? 1 : -1;
      }
    }
    // They keep out of each other's way.
    for (final a in chasers) {
      for (final b in chasers) {
        if (identical(a, b) || a.mode != ChaserMode.chasing) continue;
        final away = a.position - b.position;
        final d = away.length;
        if (d < 1e-6 || d > 1.5) continue;
        a.position = a.position + away * ((1.5 - d) * 2.5 * dt / d);
      }
    }
    chasers.removeWhere(
      (chaser) =>
          chaser.mode == ChaserMode.leaving &&
          (chaser.position.x < -2 || chaser.position.x > worldWidth + 2),
    );
    if (_chaseWon) return;
    for (final chaser in chasers) {
      if (!chaser.catches) continue;
      if ((chaser.position - ball.position).length < GameConfig.catchRadius) {
        _caughtBy(chaser);
        return;
      }
    }
  }

  /// The wizard whose turn it is to go for the ball: the nearest that can,
  /// or none while another is winding up or lunging.
  Chaser? _chaseLeader() {
    Chaser? leader;
    var nearest = double.infinity;
    for (final chaser in chasers) {
      if (chaser.dangerous) return null;
      if (chaser.mode != ChaserMode.chasing) continue;
      final apart = (chaser.position - ball.position).length;
      if (apart < nearest) {
        nearest = apart;
        leader = chaser;
      }
    }
    return leader;
  }

  /// The loose ball a wizard hunts while another goes for the player's: the
  /// one it is after already, or the nearest that nobody else is after. Null
  /// when there is none, or while it has one in its hands.
  LooseBall? _quarryOf(Chaser chaser, double now) {
    if (looseBalls.any((loose) => identical(loose.holder, chaser))) return null;
    final old = chaser.quarry;
    if (old != null && old.hunted(now)) return old;
    LooseBall? best;
    var nearest = double.infinity;
    for (final loose in looseBalls) {
      if (!loose.hunted(now)) continue;
      if (chasers.any((other) => identical(other.quarry, loose))) continue;
      final apart = (loose.position - chaser.position).length;
      if (apart >= nearest) continue;
      nearest = apart;
      best = loose;
    }
    return best;
  }

  /// Steers a wizard after the ball, a little ahead of it while it flies.
  /// The one that [leads] goes straight for it; the others go after their
  /// [quarry], or close in round the ball, each on its own side, and wait
  /// there for their turn.
  void _pursue(
    Chaser chaser,
    double now, {
    required bool leads,
    LooseBall? quarry,
  }) {
    final apart = (ball.position - chaser.position).length;
    final lead = airborne ? math.min(0.35, apart * 0.05) : 0;
    final angle = chaser.phase + now * GameConfig.chaseTurn;
    final spread = leads ? math.min(1.0, apart * 0.3) : GameConfig.chaseRing;
    final place = quarry != null
        ? quarry.position + quarry.velocity * 0.15
        : Vec2(
            (ball.position.x +
                    ball.velocity.x * lead +
                    math.cos(angle) * spread)
                .clamp(0.5, worldWidth - 0.5),
            (ball.position.y + math.sin(angle) * spread + 0.3).clamp(
              GameConfig.arenaGround + 0.6,
              math.max(GameConfig.arenaGround + 0.6, _arenaTop - 0.6),
            ),
          );
    final to = place - chaser.position;
    final d = to.length;
    final top =
        GameConfig.chaseSpeedStart +
        (GameConfig.chaseSpeedEnd - GameConfig.chaseSpeedStart) * chaseProgress;
    final want = d < 1e-6 ? const Vec2.zero() : to * (math.min(top, d * 4) / d);
    var steer = want - chaser.velocity;
    const most = GameConfig.chaseAccel * GameConfig.fixedDt;
    if (steer.length > most) steer = steer * (most / steer.length);
    chaser.velocity = chaser.velocity + steer;
  }

  /// After a catch the wizard flies off with the ball under its broom,
  /// and the others leave.
  void _carryOff() {
    final catcher = this.catcher;
    if (catcher == null) return;
    const dt = GameConfig.fixedDt;
    for (final chaser in chasers) {
      if (identical(chaser, catcher)) {
        chaser.velocity = Vec2(
          chaser.facing * GameConfig.chaseCarry,
          GameConfig.chaseCarry * 0.7,
        );
      } else {
        final out = chaser.position.x < worldWidth / 2 ? -1 : 1;
        chaser
          ..mode = ChaserMode.leaving
          ..facing = out
          ..velocity = Vec2(
            out * GameConfig.chaseLeave,
            GameConfig.chaseLeave * 0.4,
          );
      }
      chaser.position = chaser.position + chaser.velocity * dt;
    }
    ball.position = catcher.position + Vec2(0, -ballRadius);
  }

  void _dropAim() {
    _aimStart = null;
    _drag = const Vec2.zero();
    _dragLength = 0;
    _midAir = false;
  }

  void _caughtBy(Chaser chaser) {
    catcher = chaser;
    caughtTime = _simulationTime;
    chaser.velocity = const Vec2.zero();
    _dropAim();
    _rollSpeed = 0;
    ball.velocity = const Vec2.zero();
    _state = GameState.gameOver;
  }

  // ── islands ─────────────────────────────────────────────────────────────

  void _startRound() {
    roundSeed = seed ?? _seeds.nextInt(1 << 31);
    _random = math.Random(roundSeed);
    islands.clear();
    debris.clear();
    _islandCount = 0;
    _worldIslands = 0;
    _worldSince = _simulationTime;
    _restSince = _simulationTime;
    _portalIsland = null;
    standing = null;
    _launchOrigin = _startSpot;
    ball.position = _launchOrigin;
    ball.velocity = const Vec2.zero();
    _spawnIslands();
  }

  /// Keeps islands ready two screens above the camera, up to the end of
  /// the world's road.
  void _spawnIslands() {
    if (_worldHeight <= 0 || _world.wide) return;
    final limit = math.max(cameraBottom, _cameraTo) + _worldHeight * 2;
    while (_portalIsland == null) {
      final last = _lastMade;
      final lastTop = last?.baseTop ?? groundHeight(ground, GameConfig.startX);
      if (lastTop > limit) break;
      final island = _nextIsland(last);
      islands.add(island);
      _lastMade = island;
      if (island.end) _openEndPortal(island);
    }
  }

  /// The island made last, which the next one is placed from.
  Island? _lastMade;

  /// The last island of this world's road, under its portal.
  Island? _portalIsland;

  Island _nextIsland(Island? previous) {
    _worldIslands += 1;
    // A chase has no end to its road: its portal opens when it is won.
    final end =
        portalsEnabled &&
        !_world.chases &&
        _worldIslands >= GameConfig.islandsPerWorld;
    final hard = (_islandCount / GameConfig.difficultyIslands).clamp(0.0, 1.0);
    double lerp(double a, double b) => a + (b - a) * hard;
    final halfWidth =
        lerp(GameConfig.islandHalfWidthMax, GameConfig.islandHalfWidthMin) *
        (0.88 + _random.nextDouble() * 0.24);
    final gapMin = lerp(
      GameConfig.islandGapEasyMin,
      GameConfig.islandGapHardMin,
    );
    final gapMax = lerp(
      GameConfig.islandGapEasyMax,
      GameConfig.islandGapHardMax,
    );
    final gap =
        (gapMin + _random.nextDouble() * (gapMax - gapMin)) * _world.reachScale;
    final fromX = previous?.baseX ?? GameConfig.startX;
    final fromTop =
        previous?.baseTop ?? groundHeight(ground, GameConfig.startX);
    // Floating islands keep room to float in.
    final drift = _world.drifts ? GameConfig.driftX : 0.0;
    final minX = halfWidth + GameConfig.islandEdgeMargin + drift;
    final maxX = GameConfig.worldWidth - minX;
    // Wherever the ball stops on this island, it must be able to rise past
    // the side of the next one, not straight into its rock: the two never
    // overlap.
    final shiftMin = math.max(
      GameConfig.islandShiftMin,
      halfWidth + (previous?.halfWidth ?? 0) + ballRadius + 0.3 + 2 * drift,
    );
    final shift =
        shiftMin +
        _random.nextDouble() *
            math.max(0.0, GameConfig.islandShiftMax - shiftMin);
    var side = _random.nextBool() ? 1 : -1;
    // The first island floats over the low ground right of the start, clear
    // of the tall trees on the hill.
    if (previous == null) side = 1;
    var x = (fromX + side * shift).clamp(minX, maxX);
    if ((x - fromX).abs() < shiftMin) {
      side = -side;
      x = (fromX + side * shift).clamp(minX, maxX);
    }
    if ((x - fromX).abs() < shiftMin) {
      // No room on either side at this distance: as far as it goes.
      x = fromX < GameConfig.worldWidth / 2 ? maxX : minX;
    }
    var top = fromTop + gap;
    if (previous == null && _hasCave && caveStart) {
      // Out of the cave the ball stands on the low ground at the right: the
      // first island floats over the middle of the hill, low enough and far
      // enough from there that a throw comes down on it from above.
      x = 4.3 + _random.nextDouble() * 0.8;
      top = fromTop + 2.3 + _random.nextDouble() * 0.3;
    }
    _islandCount += 1;
    final crackedShare =
        GameConfig.crackedShareMin +
        (GameConfig.crackedShareMax - GameConfig.crackedShareMin) * hard;
    final crackRoll = _random.nextDouble();
    final island = Island(
      id: _islandCount,
      x: x,
      top: top,
      // The last island of a road is a wide, safe place to jump from.
      halfWidth: end ? math.max(halfWidth, 1.2) : halfWidth,
      seed: _freshSeed(),
      cracked: !end && _worldIslands > 2 && crackRoll < crackedShare,
      end: end,
    );
    island.motionStart = _simulationTime;
    island.road = _worldIslands;
    return island;
  }

  /// A seed whose object over the Moon none of the last few islands is.
  int _freshSeed() {
    var seed = _random.nextInt(1 << 30);
    final near = {
      for (final island in islands.skip(math.max(0, islands.length - 5)))
        moonObjectOf(island.seed),
    };
    while (near.contains(moonObjectOf(seed))) {
      seed++;
    }
    return seed;
  }

  /// The portal on to the next world, above the end of the road.
  void _openEndPortal(Island island) {
    _portalIsland = island;
    _portalCount += 1;
    _portal = Portal(
      id: _portalCount,
      destination: _randomWorld(),
      x: island.x,
      y: island.top + GameConfig.endPortalRise,
      spawnTime: _simulationTime,
    );
  }

  /// The lowest island above the surface the ball rests on.
  Island? get nextIsland {
    if (_world.wide) return null;
    final top = standingTop;
    for (final island in islands) {
      if (island.top > top + GameConfig.collisionEpsilon) return island;
    }
    return null;
  }

  // ── round control ───────────────────────────────────────────────────────

  /// A new round, from the foot of the hill in [world]: a player who lost in
  /// another world tries again there.
  void reset({WorldId world = WorldId.home}) {
    _state = GameState.idle;
    _dropAim();
    _airThrows = 0;
    looseBalls.clear();
    knockedAt = double.negativeInfinity;
    _accumulator = 0;
    wallBounces = 0;
    touchdowns = 0;
    landings = 0;
    misses = 0;
    cameraBottom = 0;
    _cameraFrom = 0;
    _cameraTo = 0;
    _cameraStart = double.negativeInfinity;
    landTime = double.negativeInfinity;
    wallTime = double.negativeInfinity;
    scoring.reset();
    lastAward = null;
    awardTime = double.negativeInfinity;
    _portal = null;
    _strayPortal = null;
    _warpPortal = null;
    _warpSwitched = false;
    _world = world;
    _warpFrom = world;
    worldVisits = 0;
    _rollSpeed = 0;
    _lavaTop = world.risingLava ? -GameConfig.lavaLag : null;
    _lavaSince = _simulationTime;
    _stopChase();
    _lastMade = null;
    _startRound();
    if (world.wide) {
      _enterArena();
      ball.position = _launchOrigin;
      if (world.chases && chasesEnabled) _startChase(GameConfig.chaseTime);
    }
  }

  // ── portals ─────────────────────────────────────────────────────────────

  /// Spans of x where a portal hangs clear of the hop from the ball to the
  /// next island: beyond that island or behind the ball. Empty when the hop
  /// crosses the whole screen.
  List<(double, double)> _clearPortalSpans() {
    final nextX = nextIsland?.x ?? GameConfig.worldWidth / 2;
    final fromX = _launchOrigin.x;
    final clear = GameConfig.portalRadius + ballRadius;
    return [
      (
        math.max(
          nextX + GameConfig.portalSideGap,
          math.max(fromX, nextX) + clear,
        ),
        GameConfig.worldWidth - _portalEdge,
      ),
      (
        _portalEdge,
        math.min(
          nextX - GameConfig.portalSideGap,
          math.min(fromX, nextX) - clear,
        ),
      ),
    ].where((span) => span.$2 - span.$1 >= 0.5).toList();
  }

  static const _portalEdge = GameConfig.portalRadius + 0.3;

  /// Opens a portal now, wherever the road is: in the air beside the next
  /// island, off the path of a plain hop so that it takes a deliberate jump.
  /// It leads to [destination], or to a random world. For tests and
  /// debugging, so it always finds a place.
  Portal openPortal({WorldId? destination}) {
    final target = destination ?? _randomWorld();
    _portalCount += 1;
    if (_world.wide) {
      return _portal = Portal(
        id: _portalCount,
        destination: target,
        x: GameConfig.arenaWidth / 2,
        y: GameConfig.arenaPortalY,
        spawnTime: _simulationTime,
      );
    }
    final random = math.Random(_portalCount * 977 + roundSeed);
    final next = nextIsland;
    final nextX = next?.x ?? GameConfig.worldWidth / 2;
    final rise = (next?.top ?? standingTop + 3) - standingTop;
    var spans = _clearPortalSpans();
    if (spans.isEmpty) {
      // No room off the path: the roomier side of the next island.
      const edge = _portalEdge;
      const right = GameConfig.worldWidth - edge;
      spans = [
        nextX < GameConfig.worldWidth / 2
            ? (math.min(nextX + GameConfig.portalSideGap, right - 0.5), right)
            : (edge, math.max(nextX - GameConfig.portalSideGap, edge + 0.5)),
      ];
    }
    final (minX, maxX) = spans[random.nextInt(spans.length)];
    final y =
        standingTop +
        ballRadius +
        rise * (0.6 + random.nextDouble() * 0.45) +
        0.6;
    return _portal = Portal(
      id: _portalCount,
      destination: target,
      x: minX + random.nextDouble() * (maxX - minX),
      y: y,
      spawnTime: _simulationTime,
    );
  }

  /// Where the next portal leads: any world but this one and the one the
  /// ball came from. The same for a round and its save.
  WorldId _randomWorld([int salt = 0]) {
    final worlds = [
      for (final world in WorldId.values)
        if (world != _world && world != _warpFrom) world,
    ];
    final random = math.Random(hash(roundSeed + worldVisits * 7717 + salt));
    return worlds[random.nextInt(worlds.length)];
  }

  /// After a landing on a new island, now and then opens a stray portal.
  void _maybeStrayPortal(Island island) {
    if (!portalsEnabled || island.end || _strayPortal != null) return;
    final random = math.Random(hash(roundSeed + island.id * 3571));
    if (random.nextDouble() >= strayPortalChance) return;
    openStrayPortal();
  }

  /// Opens a portal right beside the resting ball that soon closes again:
  /// clear of the islands and, where there is room, of the hop to the next
  /// one. Null when there is no room for it.
  Portal? openStrayPortal({WorldId? destination}) {
    if (_world.wide) return null;
    final random = math.Random(hash(roundSeed + _portalCount * 977 + 5));
    final from = ball.position;
    const radius = GameConfig.portalRadius;
    final hop = _hopToNext();
    final clear = <Vec2>[];
    Vec2? best;
    var bestRoom = 0.0;
    for (var degrees = 10; degrees <= 170; degrees += 10) {
      final a = degrees * math.pi / 180;
      final far =
          GameConfig.strayPortalNear +
          random.nextDouble() *
              (GameConfig.strayPortalFar - GameConfig.strayPortalNear);
      final at = from + Vec2(math.cos(a), math.sin(a)) * far;
      if (at.x < _portalEdge || at.x > worldWidth - _portalEdge) continue;
      if (islands.any(
        (island) =>
            (at.x - island.x).abs() < island.halfWidth + radius &&
            at.y > island.top - 1.6 - radius &&
            at.y < island.top + radius,
      )) {
        continue;
      }
      if (at.y < groundHeight(ground, at.x) + radius) continue;
      if (_behindRim(from, at)) continue;
      final room = hop.fold(
        double.infinity,
        (least, point) => math.min(least, (point - at).length),
      );
      if (room > radius + ballRadius + 0.15) clear.add(at);
      if (room > bestRoom) {
        bestRoom = room;
        best = at;
      }
    }
    final at = clear.isEmpty ? best : clear[random.nextInt(clear.length)];
    if (at == null) return null;
    _portalCount += 1;
    return _strayPortal = Portal(
      id: _portalCount,
      destination: destination ?? _randomWorld(_portalCount),
      x: at.x,
      y: at.y,
      spawnTime: _simulationTime,
      closesAt: _simulationTime + GameConfig.strayPortalTime,
    );
  }

  /// Whether what the ball stands on, without a level top, rises between the
  /// ball at [from] and [at].
  bool _behindRim(Vec2 from, Vec2 at) {
    final island = standing;
    if (island == null || !_uneven) return false;
    for (var i = 1; i <= 12; i++) {
      final p = from + (at - from) * (i / 12);
      if (_restOn(island, p.x) > p.y) return true;
    }
    return false;
  }

  /// Points along a plain hop from the ball to the next island.
  List<Vec2> _hopToNext() {
    final next = nextIsland;
    if (next == null) return const [];
    final from = ball.position;
    final to = Vec2(next.x, next.top + ballRadius);
    final rise = math.max(0.5, to.y - from.y) + 1.0;
    final up = math.sqrt(2 * rise / gravity);
    final down = math.sqrt(2 * (from.y + rise - to.y) / gravity);
    final time = up + down;
    final vy = gravity * up;
    return [
      for (var i = 0; i <= 24; i++)
        Vec2(
          from.x + (to.x - from.x) * i / 24,
          from.y +
              vy * time * i / 24 -
              gravity * time * time * i * i / (2 * 24 * 24),
        ),
    ];
  }

  void _checkPortal(Vec2 previous) {
    if (_portal case final portal?) _tryPortal(portal, previous);
    if (_strayPortal case final portal?) _tryPortal(portal, previous);
  }

  void _tryPortal(Portal portal, Vec2 previous) {
    if (!airborne) return;
    // Swept test: a fast ball must not skip through the ring between ticks.
    final center = Vec2(portal.x, portal.y);
    final travel = ball.position - previous;
    final lengthSquared = travel.dot(travel);
    final t = lengthSquared < GameConfig.collisionEpsilon
        ? 0.0
        : ((center - previous).dot(travel) / lengthSquared).clamp(0.0, 1.0);
    final closest = previous + travel * t;
    if ((closest - center).length > portal.radius) return;
    _warpPortal = portal;
    _warpFrom = _world;
    _warpStart = _simulationTime;
    _warpBallStart = closest;
    _warpSwitched = false;
    _portal = null;
    _strayPortal = null;
    ball.position = closest;
    ball.velocity = const Vec2.zero();
    _dropAim();
    _state = GameState.warping;
  }

  void _advanceWarp() {
    final portal = _warpPortal!;
    final t = warpProgress;
    if (t < GameConfig.warpSwitch) {
      // The ball is sucked into the middle of the ring.
      final pull = 1 - math.pow(1 - t / GameConfig.warpSwitch, 3);
      final center = Vec2(portal.x, portal.y);
      ball.position =
          _warpBallStart + (center - _warpBallStart) * pull.toDouble();
      return;
    }
    if (!_warpSwitched) {
      // Out of sight under the transition, the far side of the portal opens
      // over the island the ball flew from, now in the new world.
      _warpSwitched = true;
      _enterWorld(portal.destination);
      _steady();
      ball.position = _launchOrigin;
      ball.velocity = const Vec2.zero();
      _rollSpeed = 0;
      _startRollingIfLoose();
    }
    if (t >= 1) {
      _warpPortal = null;
      _warpSwitched = false;
      _state = GameState.idle;
    }
  }

  /// What the ball stands on has changed its shape with the world: it is put
  /// on the nearest spot there that holds it.
  void _steady() {
    final island = standing;
    if (island == null) return;
    final from = _launchOrigin.x;
    if ((_rest(from) - _launchOrigin.y).abs() < 1e-6 && _holds(from)) return;
    for (var step = 0; step < 200; step++) {
      for (final side in const [1, -1]) {
        final x = from + side * step * 0.02;
        final rest = _rest(x);
        if (!rest.isFinite || x < ballRadius || x > worldWidth - ballRadius) {
          continue;
        }
        ball.position = Vec2(x, rest);
        if (_pastEdge(x) || _pullAt(x).abs() > rollFriction * 0.9) continue;
        _launchOrigin = ball.position;
        return;
      }
    }
    _launchOrigin = Vec2(island.x, _rest(island.x));
  }

  /// The round moves on to [world]: floating islands settle where they are,
  /// and a new road starts above the island the ball stands on.
  void _enterWorld(WorldId world) {
    for (final island in islands) {
      island.baseX = island.x;
      island.baseTop = island.top;
      island.motionStart = _simulationTime;
    }
    _world = world;
    worldVisits += 1;
    _worldIslands = 0;
    _worldSince = _simulationTime;
    _restSince = _simulationTime;
    _lavaTop = _world.risingLava ? cameraBottom - GameConfig.lavaLag : null;
    _lavaSince = _simulationTime;
    _stopChase();
    _portalIsland = null;
    _portal = null;
    if (_world.wide) {
      _enterArena();
      if (_world.chases && chasesEnabled) _startChase(GameConfig.chaseTime);
      return;
    }
    if (_warpFrom.wide) {
      // Out of the stadium the climb starts again from the foot of the hill.
      looseBalls.clear();
      _cameraFrom = 0;
      _cameraTo = 0;
      cameraBottom = 0;
      islands.clear();
      debris.clear();
      standing = null;
      _lastMade = null;
      _launchOrigin = _startSpot;
      _spawnIslands();
      return;
    }
    // The islands left ahead of the ball belong to the old road.
    final from = standing;
    if (from == null && !_hasCave) {
      // No cave here: a ball that was in it comes out on top of the hill.
      final x = _launchOrigin.x;
      _launchOrigin = Vec2(x, groundRest(ground, x, ballRadius));
    }
    from?.road = 0;
    islands.removeWhere(
      (island) => from != null && island.baseTop > from.baseTop,
    );
    _lastMade = from ?? (islands.isEmpty ? null : islands.last);
    _spawnIslands();
  }

  /// The stadium: a fixed screen with the pitch at the bottom and the ball
  /// on the centre spot; the balls painted in the air are live.
  void _enterArena() {
    islands.clear();
    debris.clear();
    _lastMade = null;
    standing = null;
    cameraBottom = 0;
    _airThrows = 0;
    looseBalls
      ..clear()
      ..addAll(looseBallsAsPainted());
    _ballsLoose = _arenaWakes;
    _ballRandom = math.Random(hash(roundSeed + worldVisits));
    _launchOrigin = const Vec2(
      GameConfig.arenaWidth / 2,
      GameConfig.arenaGround + GameConfig.arenaBallRadius,
    );
  }

  /// The balls of the arena fly about once it comes alive.
  void _flyLooseBalls() {
    final now = _simulationTime;
    if (now < _ballsLoose) return;
    for (final loose in looseBalls) {
      loose.fly(now, GameConfig.fixedDt, _ballRandom, chasers);
    }
  }

  /// A red or the winged ball the player's flies into is worth points; the
  /// spiked one knocks it away.
  void _touchArenaBalls() {
    final now = _simulationTime;
    for (final loose in looseBalls) {
      if (!loose.free(now)) continue;
      final away = ball.position - loose.position;
      final apart = away.length;
      if (apart >= GameConfig.looseBallReach) continue;
      if (loose.kind.prey) {
        loose
          ..takenAt = now
          ..takenFrom = loose.position;
        landings += 1;
        lastAward = scoring.land(
          perfect: false,
          wallBounces: 0,
          multiplier:
              _world.scoreMultiplier *
              (loose.kind == LooseBallKind.gold ? GameConfig.goldBallWorth : 1),
        );
        awardTime = now;
        continue;
      }
      // Harmless once the way out is open.
      if (_chaseWon || now - knockedAt < GameConfig.spikedRest) continue;
      knockedAt = now;
      ball.velocity = apart < 1e-6
          ? const Vec2(0, GameConfig.spikedKnock)
          : away * (GameConfig.spikedKnock / apart);
    }
  }

  /// The lid on the arena's sky: the top of the picture.
  static const _arenaTop = GameConfig.arenaHeight;

  /// When the ball arrived in the current world.
  double get worldSince => _worldSince;

  // ── saving ──────────────────────────────────────────────────────────────

  /// The round as it stands, to carry on with later: where the ball rests,
  /// the islands around it, the world and the score. Null when there is
  /// nothing to carry on (game over). A ball in the air is saved where it
  /// last stood.
  Map<String, Object?>? snapshot() {
    if (_state == GameState.gameOver) return null;
    final rest = _launchOrigin;
    return {
      'v': 1,
      'seed': roundSeed,
      'world': _world.name,
      'worldVisits': worldVisits,
      'worldIslands': _worldIslands,
      'islandCount': _islandCount,
      'score': scoring.total,
      'streak': scoring.perfectStreak,
      'landings': landings,
      'touchdowns': touchdowns,
      'misses': misses,
      'standing': standing?.id,
      'ballX': rest.x,
      'ballY': rest.y,
      'camera': _cameraTo,
      'lava': _lavaTop == null ? null : _lavaTop! - _cameraTo,
      'chase': chaseLeft,
      'portalEnd': _portalIsland?.id,
      'portalTo': _portal?.destination.name,
      'last': _lastMade?.id,
      'islands': [
        for (final island in islands)
          [
            island.id,
            island.baseX,
            island.baseTop,
            island.halfWidth,
            island.seed,
            island.cracked ? 1 : 0,
            island.visited ? 1 : 0,
            island.end ? 1 : 0,
            island.road,
          ],
      ],
    };
  }

  /// Carries on a round saved by [snapshot]. Returns false, leaving a fresh
  /// round, if the save cannot be read.
  bool restore(Map<String, Object?> save) {
    try {
      if (save['v'] != 1) return false;
      reset();
      roundSeed = save['seed']! as int;
      _world = WorldId.values.byName(save['world']! as String);
      worldVisits = save['worldVisits']! as int;
      _worldIslands = save['worldIslands']! as int;
      _islandCount = save['islandCount']! as int;
      // New islands ahead are drawn from a fresh stream for this point.
      _random = math.Random(roundSeed ^ (_islandCount * 7919));
      scoring.total = save['score']! as int;
      scoring.perfectStreak = save['streak']! as int;
      landings = save['landings']! as int;
      touchdowns = save['touchdowns']! as int;
      misses = save['misses']! as int;
      if (_world.wide) {
        // The stadium has no road to go back to: the ball starts from the
        // centre spot, with what was left of the chase.
        _enterArena();
        ball.position = _launchOrigin;
        _worldSince = _simulationTime;
        if (_world.chases && chasesEnabled) {
          final left =
              (save['chase'] as num?)?.toDouble() ?? GameConfig.chaseTime;
          _startChase(left.clamp(0.0, GameConfig.chaseTime));
          if (left <= 0) {
            _winChase();
            if (save['portalTo'] case final String to when portalsEnabled) {
              openPortal(destination: WorldId.values.byName(to));
            }
          }
        }
        return true;
      }
      islands.clear();
      for (final row in save['islands']! as List) {
        final fields = row as List;
        final island =
            Island(
                id: fields[0] as int,
                x: (fields[1] as num).toDouble(),
                top: (fields[2] as num).toDouble(),
                halfWidth: (fields[3] as num).toDouble(),
                seed: fields[4] as int,
                cracked: fields[5] == 1,
                end: fields[7] == 1,
              )
              ..visited = fields[6] == 1
              ..road = fields[8] as int;
        island.motionStart = _simulationTime;
        islands.add(island);
      }
      Island? byId(Object? id) =>
          id == null ? null : islands.where((i) => i.id == id).firstOrNull;
      standing = byId(save['standing']);
      _lastMade = byId(save['last']) ?? (islands.isEmpty ? null : islands.last);
      _portalIsland = byId(save['portalEnd']);
      if (_portalIsland case final end?) {
        _openEndPortal(end);
        if (save['portalTo'] case final String to) {
          _portal = Portal(
            id: _portal!.id,
            destination: WorldId.values.byName(to),
            x: _portal!.x,
            y: _portal!.y,
            spawnTime: _simulationTime,
          );
        }
      }
      final x = (save['ballX']! as num).toDouble();
      final y = (save['ballY']! as num).toDouble();
      _launchOrigin = Vec2(x, standing == null ? y : standing!.top + 0.4);
      if (standing == null) {
        _launchOrigin = Vec2(
          x,
          groundRest(_floorAt(Vec2(x, y)), x, ballRadius),
        );
      } else {
        final rest = _rest(x);
        _launchOrigin = Vec2(
          x,
          rest.isFinite ? rest : standing!.top + ballRadius,
        );
      }
      ball.position = _launchOrigin;
      ball.velocity = const Vec2.zero();
      _cameraTo = (save['camera']! as num).toDouble();
      _cameraFrom = _cameraTo;
      cameraBottom = _cameraTo;
      _worldSince = _simulationTime;
      _restSince = _simulationTime;
      final lava = save['lava'] as num?;
      _lavaTop = _world.risingLava
          ? _cameraTo + (lava?.toDouble() ?? -GameConfig.lavaLag)
          : null;
      _lavaSince = _simulationTime;
      _state = GameState.idle;
      _startRollingIfLoose();
      _spawnIslands();
      return true;
    } catch (_) {
      reset();
      return false;
    }
  }
}
