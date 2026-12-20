import 'dart:math' as math;

import '../config/game_config.dart';
import 'shot_score.dart';
import 'portals.dart';
import 'terrain.dart';
import 'worlds.dart';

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

/// A floating island. Its flat grass top at [top] is solid from above only,
/// so a ball rises through it and lands on the way down.
class Island {
  Island({
    required this.id,
    required this.x,
    required this.top,
    required this.halfWidth,
    required this.seed,
  });

  final int id;
  final double x;
  final double top;
  final double halfWidth;

  /// Drives the island's art, so every island looks different.
  final int seed;
  bool visited = false;
  double landTime = double.negativeInfinity;

  double get left => x - halfWidth;
  double get right => x + halfWidth;
}

enum GameState { idle, aiming, flying, warping, gameOver }

/// Where a flight touches down: an [island], or the hill when null.
typedef Touchdown = ({Island? island, double top, double x});

/// One round: drag back and release to fling the ball from island to island.
/// A new, higher island scores; a ball that drops off the bottom of the
/// screen ends the round.
class GameSession {
  /// A fixed [seed] gives the same islands every round (tests); without one
  /// every round is generated anew.
  GameSession({this.seed, math.Random? portalRandom})
    : portals = PortalDirector(portalRandom ?? math.Random()) {
    _startRound();
  }

  /// Tests may pin this before [reset] to replay one layout.
  int? seed;
  final _seeds = math.Random();
  late math.Random _random;
  late int roundSeed;

  /// The walkable line of the starting hill.
  List<Vec2> ground = pixelLandsGround;

  /// Portals only open in classic rounds; challenges keep their own rules.
  bool portalsEnabled = false;
  final PortalDirector portals;
  Portal? _portal;
  int _portalCount = 0;
  Portal? _warpPortal;
  double _warpStart = 0;
  Vec2 _warpBallStart = const Vec2.zero();
  bool _warpSwitched = false;

  WorldId _world = WorldId.home;
  WorldId _warpFrom = WorldId.home;

  /// World changes this round, the way home included.
  int worldVisits = 0;

  /// Speed along the ground of a rolling ball, + to the right; zero when it
  /// holds still.
  double _rollSpeed = 0;

  /// A portal check waits for a roll to end.
  bool _portalCheckPending = false;

  /// The lava surface in the Ember Lands, and when the ball got there.
  double? _lavaTop;
  double _lavaSince = 0;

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
      _world.gravityScale;

  /// Share of its speed along the ground that a landing ball keeps.
  double get rollKeep =>
      _world.slides ? GameConfig.iceKeep : GameConfig.rollKeep;

  /// Launch speed of a full drag right now: weaker while the ball rolls.
  double get launchSpeed =>
      maxLaunchSpeed * (rolling ? GameConfig.rollJumpScale : 1);

  /// Height of the rising lava in the Ember Lands; null in other worlds.
  double? get lavaTop => _lavaTop;

  /// How fast the lava rises now: a little faster every second there.
  double get lavaSpeed => math.min(
    GameConfig.lavaSpeedMax,
    GameConfig.lavaSpeed +
        GameConfig.lavaAccel * (_simulationTime - _lavaSince),
  );

  /// The portal the ball is travelling through, while [state] is warping.
  Portal? get warpPortal => _warpPortal;
  double get warpProgress => _state == GameState.warping
      ? ((_simulationTime - _warpStart) / GameConfig.warpTime).clamp(0, 1)
      : 0;
  double get portalAge =>
      _portal == null ? 0 : _simulationTime - _portal!.spawnTime;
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
      groundRest(ground, _launchOrigin.x, GameConfig.ballRadius) -
          GameConfig.ballRadius;

  void resize(double worldHeight) {
    if (!worldHeight.isFinite ||
        worldHeight <= 0 ||
        worldHeight == _worldHeight) {
      return;
    }
    _worldHeight = worldHeight;
    cancelAim();
    _spawnIslands();
  }

  // ── aiming ──────────────────────────────────────────────────────────────

  /// Starts an aim. The ball may still be rolling: the throw then starts
  /// from wherever it has got to, and is weaker unless it has stopped.
  bool beginAim(Vec2 point) {
    if (_state != GameState.idle || !point.isFinite) return false;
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
    ball.position = _launchOrigin;
    ball.velocity = _launchVelocity;
    _aimStart = null;
    _accumulator = 0;
    wallBounces = 0;
    _rollSpeed = 0;
    _portalCheckPending = false;
    _state = GameState.flying;
    return true;
  }

  void cancelAim() {
    if (_state != GameState.aiming) return;
    _aimStart = null;
    _drag = const Vec2.zero();
    _dragLength = 0;
    _state = GameState.idle;
  }

  Vec2 get _launchVelocity => _drag * (-launchSpeed / GameConfig.maxDrag);

  /// The first moments of the flight the current drag would launch.
  List<Vec2> previewTrajectory() {
    if (_state != GameState.aiming || _dragLength == 0) return const [];
    final preview = Ball(position: _launchOrigin, velocity: _launchVelocity);
    final points = <Vec2>[];
    var tick = 0;
    var landed = false;
    for (var dot = 1; dot <= GameConfig.previewDots; dot++) {
      final targetTick = (dot * GameConfig.previewStep / GameConfig.fixedDt)
          .floor();
      while (tick < targetTick && !landed) {
        tick += 1;
        final previous = preview.position;
        _advance(preview);
        if (_touchdown(previous, preview) case final touch?) {
          preview.position = Vec2(touch.x, touch.top + GameConfig.ballRadius);
          landed = true;
        }
      }
      points.add(preview.position);
    }
    return points;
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
      if (_lavaTop != null) _riseLava();
      if (_state == GameState.flying) {
        _fly();
      } else if (_state == GameState.warping) {
        _advanceWarp();
      } else if (_rollSpeed != 0 &&
          (_state == GameState.idle || _state == GameState.aiming)) {
        _roll();
      }
    }
  }

  void _fly() {
    final previous = ball.position;
    if (_advance(ball)) {
      wallBounces += 1;
      wallTime = _simulationTime;
    }
    if (_touchdown(previous, ball) case final touch?) {
      _land(touch);
      return;
    }
    _checkPortal(previous);
    if (_state == GameState.flying &&
        ball.position.y + GameConfig.ballRadius <
            cameraBottom - GameConfig.deathMargin &&
        ball.velocity.y < 0) {
      _state = GameState.gameOver;
    }
  }

  /// One tick of free flight; returns whether a side wall bounced the ball.
  bool _advance(Ball target) {
    target.velocity = target.velocity - Vec2(0, gravity * GameConfig.fixedDt);
    target.position = target.position + target.velocity * GameConfig.fixedDt;
    const left = GameConfig.ballRadius;
    const right = GameConfig.worldWidth - GameConfig.ballRadius;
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
    const r = GameConfig.ballRadius;
    final from = previous.y - r;
    final to = target.position.y - r;
    double crossX(double height) {
      final t = (from - height) / (from - to);
      return previous.x + (target.position.x - previous.x) * t;
    }

    Touchdown? best;
    for (final island in islands) {
      final top = island.top;
      if (from < top || to >= top) continue;
      if (best != null && top <= best.top) continue;
      final x = crossX(top);
      if ((x - island.x).abs() > island.halfWidth + r * GameConfig.landSlack) {
        continue;
      }
      best = (island: island, top: top, x: x);
    }
    // The hill: the ball's centre comes down onto where it would rest.
    final rest = groundRest(ground, target.position.x, r, ceiling: previous.y);
    if (previous.y >= rest &&
        target.position.y < rest &&
        (best == null || rest - r > best.top)) {
      best = (island: null, top: rest - r, x: target.position.x);
    }
    return best;
  }

  void _land(Touchdown touch) {
    final island = touch.island;
    final incoming = ball.velocity;
    const r = GameConfig.ballRadius;
    final x = touch.x.clamp(r, GameConfig.worldWidth - r);
    final fromTop = standingTop;
    standing = island;
    // On the hill the touchdown already knows the height it came down on.
    final rest = island == null ? touch.top + r : _rest(x);
    ball.position = Vec2(x, rest.isFinite ? rest : touch.top + r);
    ball.velocity = const Vec2.zero();
    _launchOrigin = ball.position;
    touchdowns += 1;
    landTime = _simulationTime;
    island?.landTime = _simulationTime;
    _state = GameState.idle;
    _portalCheckPending = false;
    // Inertia: the ball keeps part of its speed along the ground and rolls
    // on, much further on ice.
    final slope = _restSlope(x);
    final along =
        (incoming.x + incoming.y * slope) / math.sqrt(1 + slope * slope);
    final speed = along * rollKeep;
    _rollSpeed = speed.abs() > GameConfig.rollStopSpeed ? speed : 0;
    _startRollingIfLoose();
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
        (x - island.x).abs() <= island.halfWidth * GameConfig.perfectZone;
    lastAward = scoring.land(
      perfect: perfect,
      wallBounces: wallBounces,
      multiplier: _world.scoreMultiplier,
    );
    awardTime = _simulationTime;
    _cameraFrom = cameraBottom;
    _cameraTo = math.max(
      _cameraTo,
      island.top - _worldHeight * GameConfig.cameraAnchor,
    );
    _cameraStart = _simulationTime;
    _spawnIslands();
    // A portal stays open for one landing; then the next one may open.
    _portal = null;
    // A rolling ball decides where the hop starts once it stops.
    if (_rollSpeed != 0) {
      _portalCheckPending = true;
    } else {
      _openDuePortal();
    }
  }

  /// When the next hop crosses the whole screen the portal waits a landing,
  /// rather than hang where a plain hop would fly into it.
  void _openDuePortal() {
    if (portalsEnabled &&
        portals.due(score) &&
        _clearPortalSpans().isNotEmpty) {
      openPortal();
    }
  }

  /// Height of the ball's centre resting at [x] on what it stands on: an
  /// island's flat top, its corners rounded by the ball, or the hill. Minus
  /// infinity past an island's corner, where nothing holds it up.
  /// On the hill, ground higher than [ceiling] is left out: it is a wall
  /// beside the ball, not ground under it.
  double _rest(double x, {double ceiling = double.infinity}) {
    const r = GameConfig.ballRadius;
    final island = standing;
    if (island == null) return groundRest(ground, x, r, ceiling: ceiling);
    final out = (x - island.x).abs() - island.halfWidth;
    if (out <= 0) return island.top + r;
    if (out >= r) return double.negativeInfinity;
    return island.top + math.sqrt(r * r - out * out);
  }

  /// Rise over run of [_rest] at [x], for the ball where it is now.
  double _restSlope(double x) {
    const step = 0.01;
    final ceiling = ball.position.y + 0.05;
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
    return island != null && (x - island.x).abs() > island.halfWidth;
  }

  /// The pull of gravity along the ground at [x], + towards +x.
  double _pullAt(double x) {
    final slope = _restSlope(x);
    return -gravity *
        GameConfig.rollInertia *
        slope /
        math.sqrt(1 + slope * slope);
  }

  /// A ball put down where the ground cannot hold it starts to roll: past an
  /// island's edge, or on a slope steeper than friction allows.
  void _startRollingIfLoose() {
    if (_rollSpeed != 0) return;
    final x = ball.position.x;
    final pull = _pullAt(x);
    if (_pastEdge(x)) {
      _rollSpeed = (x > standing!.x ? 1 : -1) * 1e-6;
    } else if (pull.abs() > rollFriction) {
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
    const r = GameConfig.ballRadius;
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
    const left = r;
    const right = GameConfig.worldWidth - r;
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
      if (_rollSpeed == 0 && _portalCheckPending) {
        _portalCheckPending = false;
        _openDuePortal();
      }
      return;
    }
    // The ground falls away faster than a free fall: the ball flies off,
    // and any aim in progress is lost.
    final fall = y0 + vy * dt - gravity * dt * dt / 2;
    if (!y.isFinite || y < fall) {
      _rollSpeed = 0;
      _portalCheckPending = false;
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
    if (speed.abs() < GameConfig.rollStopSpeed &&
        !_pastEdge(x) &&
        _pullAt(x).abs() <= rollFriction) {
      speed = 0;
    }
    _rollSpeed = speed;
    if (speed == 0 && _portalCheckPending) {
      _portalCheckPending = false;
      _openDuePortal();
    }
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
    if (ball.position.y - GameConfig.ballRadius > lava) return;
    _aimStart = null;
    _drag = const Vec2.zero();
    _dragLength = 0;
    _rollSpeed = 0;
    _portalCheckPending = false;
    _state = GameState.gameOver;
  }

  void _moveCamera() {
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

  // ── islands ─────────────────────────────────────────────────────────────

  void _startRound() {
    roundSeed = seed ?? _seeds.nextInt(1 << 31);
    _random = math.Random(roundSeed);
    islands.clear();
    _islandCount = 0;
    standing = null;
    _launchOrigin = Vec2(
      GameConfig.startX,
      groundRest(ground, GameConfig.startX, GameConfig.ballRadius),
    );
    ball.position = _launchOrigin;
    ball.velocity = const Vec2.zero();
    _spawnIslands();
  }

  /// Keeps islands ready two screens above the camera.
  void _spawnIslands() {
    if (_worldHeight <= 0) return;
    final limit = math.max(cameraBottom, _cameraTo) + _worldHeight * 2;
    while (true) {
      final last = islands.isEmpty ? null : islands.last;
      final lastTop = last?.top ?? groundHeight(ground, GameConfig.startX);
      if (lastTop > limit) break;
      islands.add(_nextIsland(last));
    }
  }

  Island _nextIsland(Island? previous) {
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
    final gap = gapMin + _random.nextDouble() * (gapMax - gapMin);
    final fromX = previous?.x ?? GameConfig.startX;
    final fromTop = previous?.top ?? groundHeight(ground, GameConfig.startX);
    final minX = halfWidth + GameConfig.islandEdgeMargin;
    final maxX = GameConfig.worldWidth - minX;
    final shift =
        GameConfig.islandShiftMin +
        _random.nextDouble() *
            (GameConfig.islandShiftMax - GameConfig.islandShiftMin);
    var side = _random.nextBool() ? 1 : -1;
    // The first island floats over the low ground right of the start, clear
    // of the tall trees on the hill.
    if (previous == null) side = 1;
    var x = (fromX + side * shift).clamp(minX, maxX);
    if ((x - fromX).abs() < GameConfig.islandShiftMin * 0.8) {
      side = -side;
      x = (fromX + side * shift).clamp(minX, maxX);
    }
    _islandCount += 1;
    return Island(
      id: _islandCount,
      x: x,
      top: fromTop + gap,
      halfWidth: halfWidth,
      seed: _random.nextInt(1 << 30),
    );
  }

  /// The lowest island above the surface the ball rests on.
  Island? get nextIsland {
    final top = standingTop;
    for (final island in islands) {
      if (island.top > top + GameConfig.collisionEpsilon) return island;
    }
    return null;
  }

  // ── round control ───────────────────────────────────────────────────────

  void reset() {
    _state = GameState.idle;
    _aimStart = null;
    _drag = const Vec2.zero();
    _dragLength = 0;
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
    _warpPortal = null;
    _warpSwitched = false;
    _world = WorldId.home;
    _warpFrom = WorldId.home;
    worldVisits = 0;
    _rollSpeed = 0;
    _portalCheckPending = false;
    _lavaTop = null;
    portals.reset();
    _startRound();
  }

  // ── portals ─────────────────────────────────────────────────────────────

  /// Spans of x where a portal hangs clear of the hop from the ball to the
  /// next island: beyond that island or behind the ball. Empty when the hop
  /// crosses the whole screen.
  List<(double, double)> _clearPortalSpans() {
    final nextX = nextIsland?.x ?? GameConfig.worldWidth / 2;
    final fromX = _launchOrigin.x;
    const clear = GameConfig.portalRadius + GameConfig.ballRadius;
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

  /// Opens a portal now, whatever the score: in the air beside the next
  /// island, off the path of a plain hop so that it takes a deliberate jump.
  /// It leads to [destination], or to a world the director picks. Used by
  /// tests and debugging too, so it always finds a place.
  Portal openPortal({WorldId? destination}) {
    final target = destination ?? portals.pickDestination(_world);
    portals.opened(score);
    _portalCount += 1;
    final random = portals.random;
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
        GameConfig.ballRadius +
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

  void _checkPortal(Vec2 previous) {
    final portal = _portal;
    if (portal == null || _state != GameState.flying) return;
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
    ball.position = closest;
    ball.velocity = const Vec2.zero();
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
      _world = portal.destination;
      worldVisits += 1;
      _lavaTop = _world.risingLava ? cameraBottom - GameConfig.lavaLag : null;
      _lavaSince = _simulationTime;
      portals.arrived(score);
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
}
