import 'dart:math' as math;

import '../config/game_config.dart';
import 'shot_score.dart';
import 'worlds.dart';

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

class Hoop {
  Hoop({required this.id, required this.position});

  final int id;
  final Vec2 position;
  double impactTime = double.negativeInfinity;
  Vec2 impactVelocity = const Vec2.zero();
}

enum GameState { idle, aiming, flying, caught, warping, gameOver }

class GameSession {
  GameSession({this.seed = 0, math.Random? portalRandom})
    : _random = math.Random(seed),
      portals = PortalDirector(portalRandom ?? math.Random());

  final int seed;
  math.Random _random;

  /// Portals only open in classic rounds; challenges keep their own rules.
  bool portalsEnabled = false;
  final PortalDirector portals;
  WorldId _world = WorldId.home;
  Portal? _portal;
  int _portalCount = 0;
  Portal? _warpPortal;
  WorldId _warpFrom = WorldId.home;
  double _warpStart = 0;
  Vec2 _warpBallStart = const Vec2.zero();
  bool _warpSwitched = false;
  int worldVisits = 0;
  final Ball ball = Ball(position: const Vec2.zero());
  final scoring = ShotScore();
  GameState _state = GameState.idle;
  late Hoop _launchHoop;
  late Hoop _activeHoop;
  late Hoop _nextHoop;
  Vec2 _launchOrigin = const Vec2.zero();
  Vec2 _seat = const Vec2.zero();
  Vec2? _aimStart;
  Vec2 _drag = const Vec2.zero();
  double _dragLength = 0;
  double _accumulator = 0;
  double _worldHeight = 0;
  double _simulationTime = 0;
  Hoop? _enteredHoop;
  Hoop? _caughtHoop;
  double _catchTime = 0;
  Vec2 _catchStart = const Vec2.zero();
  Vec2 _catchVelocity = const Vec2.zero();
  double _cameraStart = 0;
  double _cameraTarget = 0;
  double _spawnTime = 0;

  GameState get state => _state;
  Hoop get launchHoop => _launchHoop;
  Hoop get activeHoop => _activeHoop;
  Hoop get nextHoop => _nextHoop;
  Hoop? get ballHoop => switch (_state) {
    GameState.idle || GameState.aiming => _launchHoop,
    GameState.caught => _caughtHoop,
    GameState.flying => _enteredHoop,
    GameState.warping => _warpSwitched ? _launchHoop : null,
    GameState.gameOver => null,
  };
  WorldId get world => _world;
  Portal? get portal => _portal;

  /// The portal the ball is travelling through, while [state] is warping.
  Portal? get warpPortal => _warpPortal;
  WorldId get warpFrom => _warpFrom;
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
  double get spawnElapsed => _simulationTime - _spawnTime;
  double get catchProgress =>
      _state == GameState.caught && _caughtHoop == _activeHoop
      ? ((_simulationTime - _catchTime) / GameConfig.cameraTime).clamp(0, 1)
      : 0;
  int get score => scoring.total;
  int updateCount = 0;
  double elapsedTime = 0;
  int wallBounces = 0;
  bool rimTouched = false;
  int baskets = 0;
  double cameraBottom = 0;
  ShotAward? lastAward;
  double awardTime = double.negativeInfinity;

  void resize(double worldHeight) {
    if (!worldHeight.isFinite ||
        worldHeight <= 0 ||
        worldHeight == _worldHeight) {
      return;
    }
    final initialLayout = _worldHeight == 0;
    _worldHeight = worldHeight;
    cancelAim();
    if (baskets == 0 && (initialLayout || _state == GameState.idle)) {
      _launchOrigin = Vec2(
        GameConfig.initialLaunchX,
        worldHeight * GameConfig.cameraAnchor,
      );
      _seat = _launchOrigin - const Vec2(0, GameConfig.ballSeatDepth);
      _initialHoops();
    }
    if (_state == GameState.idle) ball.position = _seat;
  }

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
    _launchHoop.impactTime = _simulationTime;
    _launchHoop.impactVelocity = ball.velocity;
    _aimStart = null;
    _accumulator = 0;
    wallBounces = 0;
    rimTouched = false;
    _enteredHoop = null;
    _caughtHoop = null;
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

  void update(double dt) {
    if (!dt.isFinite || dt < 0) return;
    updateCount += 1;
    elapsedTime += dt;
    _accumulator += dt;
    // Tolerance prevents equivalent frame partitions losing a tick to rounding.
    while (_accumulator + 1e-12 >= GameConfig.fixedDt) {
      _accumulator = math.max(0, _accumulator - GameConfig.fixedDt);
      _simulationTime += GameConfig.fixedDt;
      if (_state == GameState.caught) {
        _settleCatch();
      } else if (_state == GameState.warping) {
        _advanceWarp();
      } else if (_state == GameState.flying) {
        final previous = ball.position;
        final result = _step(ball);
        wallBounces += result.wallBounces;
        if (result.rimImpact != null) {
          rimTouched = true;
          result.rimHoop!.impactTime = _simulationTime;
          result.rimHoop!.impactVelocity = result.rimImpact!;
        }
        _checkSensors(previous);
        _checkPortal(previous);
        if (_state == GameState.flying &&
            ball.position.y < cameraBottom - GameConfig.deathMargin &&
            ball.velocity.y < 0) {
          _state = GameState.gameOver;
        }
      }
    }
  }

  List<Vec2> previewTrajectory() {
    if (_state != GameState.aiming || _dragLength == 0) return const [];
    final preview = Ball(position: _launchOrigin, velocity: _launchVelocity);
    final points = <Vec2>[];
    var tick = 0;
    Hoop? enteredHoop;
    Hoop? caughtHoop;
    var catchStart = const Vec2.zero();
    var catchVelocity = const Vec2.zero();
    var catchTick = 0;
    for (var dot = 1; dot <= GameConfig.previewDots; dot++) {
      final targetTick = (dot * GameConfig.previewStep / GameConfig.fixedDt)
          .floor();
      while (tick < targetTick) {
        tick += 1;
        if (caughtHoop != null) {
          preview.position = _settledPosition(
            catchStart,
            catchVelocity,
            caughtHoop.position - const Vec2(0, GameConfig.ballSeatDepth),
            (tick - catchTick) * GameConfig.fixedDt,
          );
          continue;
        }
        final previous = preview.position;
        _step(preview);
        final sensor = _sensorStep(previous, preview, enteredHoop);
        enteredHoop = sensor.entered;
        if (sensor.caught != null) {
          caughtHoop = sensor.caught;
          catchStart = sensor.point!;
          catchVelocity = preview.velocity;
          catchTick = tick;
          preview.position = catchStart;
        }
      }
      points.add(preview.position);
    }
    return points;
  }

  void reset() {
    _state = GameState.idle;
    _random = math.Random(seed);
    _launchOrigin = Vec2(
      GameConfig.initialLaunchX,
      _worldHeight * GameConfig.cameraAnchor,
    );
    _seat = _launchOrigin - const Vec2(0, GameConfig.ballSeatDepth);
    ball.position = _seat;
    ball.velocity = const Vec2.zero();
    _aimStart = null;
    _drag = const Vec2.zero();
    _dragLength = 0;
    _accumulator = 0;
    wallBounces = 0;
    rimTouched = false;
    _enteredHoop = null;
    _caughtHoop = null;
    baskets = 0;
    cameraBottom = 0;
    scoring.reset();
    lastAward = null;
    awardTime = double.negativeInfinity;
    _world = WorldId.home;
    _portal = null;
    _warpPortal = null;
    _warpSwitched = false;
    worldVisits = 0;
    portals.reset();
    _initialHoops();
  }

  /// Opens a portal now, whatever the score. Used by tests and debugging.
  Portal openPortal({WorldId? destination}) {
    final target = destination ?? portals.pickDestination(_world);
    portals.opened(score);
    _portalCount += 1;
    final hoop = _activeHoop.position;
    final launch = _launchOrigin;
    final rightSide = hoop.x < GameConfig.worldWidth / 2;
    const edge = GameConfig.portalRadius + 0.3;
    final minX = rightSide
        ? math.min(
            hoop.x + GameConfig.portalSideGap,
            GameConfig.worldWidth - edge,
          )
        : edge;
    final maxX = rightSide
        ? GameConfig.worldWidth - edge
        : math.max(hoop.x - GameConfig.portalSideGap, edge);
    final rise = hoop.y - launch.y;
    final y = launch.y + rise * (0.6 + portals.random.nextDouble() * 0.45);
    return _portal = Portal(
      id: _portalCount,
      destination: target,
      x: minX + portals.random.nextDouble() * (maxX - minX),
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
    _enteredHoop = null;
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
      _warpSwitched = true;
      _world = portal.destination;
      worldVisits += 1;
      portals.arrived(score);
      ball.position = _seat;
    }
    if (t >= 1) {
      _warpPortal = null;
      _warpSwitched = false;
      _state = GameState.idle;
    }
  }

  void _initialHoops() {
    _random = math.Random(seed);
    _launchHoop = Hoop(id: 0, position: _launchOrigin);
    final gap = math.min(
      (GameConfig.hoopGapMin + GameConfig.hoopGapMax) / 2,
      _gapLimit,
    );
    _activeHoop = Hoop(
      id: 1,
      position: Vec2(GameConfig.initialTargetX, _launchOrigin.y + gap),
    );
    _nextHoop = _spawnAbove(_activeHoop);
    _spawnTime = _simulationTime;
  }

  double get _gapLimit => math.min(
    GameConfig.hoopGapMax,
    math.max(
      GameConfig.netDepth + GameConfig.ballRadius,
      (_worldHeight * (1 - GameConfig.cameraAnchor) -
              GameConfig.hoopTopMargin) /
          2,
    ),
  );

  Hoop _spawnAbove(Hoop previous) {
    final gapMin = math.min(GameConfig.hoopGapMin, _gapLimit);
    final gap = gapMin + _random.nextDouble() * (_gapLimit - gapMin);
    final toLeft = previous.position.x >= GameConfig.worldWidth / 2;
    final minX = toLeft
        ? GameConfig.hoopXMin
        : math.max(
            GameConfig.hoopXMax - GameConfig.hoopSideZoneWidth,
            previous.position.x + GameConfig.hoopHorizontalGapMin,
          );
    final maxX = toLeft
        ? math.min(
            GameConfig.hoopXMin + GameConfig.hoopSideZoneWidth,
            previous.position.x - GameConfig.hoopHorizontalGapMin,
          )
        : GameConfig.hoopXMax;
    final x = minX + _random.nextDouble() * (maxX - minX);
    return Hoop(
      id: previous.id + 1,
      position: Vec2(x, previous.position.y + gap),
    );
  }

  void _checkSensors(Vec2 previous) {
    final result = _sensorStep(previous, ball, _enteredHoop);
    if (result.entered != null && result.entered != _enteredHoop) {
      result.entered!.impactTime = _simulationTime;
      result.entered!.impactVelocity = ball.velocity;
    }
    _enteredHoop = result.entered;
    if (result.caught != null) _capture(result.caught!, result.point!);
  }

  ({Hoop? entered, Hoop? caught, Vec2? point}) _sensorStep(
    Vec2 previous,
    Ball target,
    Hoop? entered,
  ) {
    final current = target.position;
    for (final hoop in [_activeHoop, _launchHoop]) {
      final center = hoop.position;
      if (target.velocity.y < 0) {
        if (_crossesDown(hoop, previous, current, center.y) != null) {
          entered = hoop;
        }
        // The ball's bottom reaches the net before its center can leave it.
        final point = entered == hoop
            ? _crossesDown(
                hoop,
                previous,
                current,
                center.y - GameConfig.ballSeatDepth,
              )
            : null;
        if (point != null) return (entered: hoop, caught: hoop, point: point);
      }
      if (entered == hoop &&
          ((current.x - center.x).abs() > GameConfig.hoopOpening / 2 ||
              current.y > center.y)) {
        entered = null;
      }
    }
    return (entered: entered, caught: null, point: null);
  }

  Vec2? _crossesDown(Hoop hoop, Vec2 from, Vec2 to, double height) {
    if (from.y < height || to.y >= height) return null;
    final t = (from.y - height) / (from.y - to.y);
    final x = from.x + (to.x - from.x) * t;
    return (x - hoop.position.x).abs() <= GameConfig.hoopOpening / 2
        ? Vec2(x, height)
        : null;
  }

  void _capture(Hoop hoop, Vec2 point) {
    _state = GameState.caught;
    _caughtHoop = hoop;
    final scored = hoop == _activeHoop;
    if (scored) {
      baskets += 1;
      lastAward = scoring.award(
        rimTouched: rimTouched,
        wallBounces: wallBounces,
      );
      awardTime = _simulationTime;
    } else {
      scoring.perfectStreak = 0;
      lastAward = null;
      awardTime = double.negativeInfinity;
    }
    _catchTime = _simulationTime;
    _catchStart = point;
    _catchVelocity = ball.velocity;
    hoop.impactTime = _simulationTime;
    hoop.impactVelocity = ball.velocity;
    ball.position = point;
    ball.velocity = const Vec2.zero();
    _seat = hoop.position - const Vec2(0, GameConfig.ballSeatDepth);
    _cameraStart = cameraBottom;
    _cameraTarget = scored
        ? math.max(
            cameraBottom,
            hoop.position.y - _worldHeight * GameConfig.cameraAnchor,
          )
        : cameraBottom;
  }

  Vec2 _settledPosition(Vec2 start, Vec2 incoming, Vec2 seat, double age) {
    if (age + GameConfig.collisionEpsilon >= GameConfig.catchSettleTime) {
      return seat;
    }
    final offset = start - seat;
    final rate = GameConfig.catchSpringRate;
    return seat +
        (offset + (incoming + offset * rate) * age) * math.exp(-rate * age);
  }

  void _settleCatch() {
    final age = _simulationTime - _catchTime;
    final t = catchProgress;
    final eased = 1 - math.pow(1 - t, 3);
    cameraBottom = _cameraStart + (_cameraTarget - _cameraStart) * eased;
    ball.position = _settledPosition(_catchStart, _catchVelocity, _seat, age);
    final scored = _caughtHoop == _activeHoop;
    final duration = scored
        ? GameConfig.cameraTime
        : GameConfig.catchSettleTime;
    if (age + GameConfig.collisionEpsilon >= duration) {
      if (scored) {
        _launchHoop = _activeHoop;
        _launchOrigin = _launchHoop.position;
        _activeHoop = _nextHoop;
        _nextHoop = _spawnAbove(_activeHoop);
        _spawnTime = _simulationTime;
        // A portal stays open for one shot; then the next one may open.
        _portal = null;
        if (portalsEnabled && portals.due(score)) openPortal();
      }
      _enteredHoop = null;
      _caughtHoop = null;
      _state = GameState.idle;
    }
  }

  Vec2 get _launchVelocity => _drag * (-GameConfig.vMax / GameConfig.maxDrag);

  ({int wallBounces, Vec2? rimImpact, Hoop? rimHoop}) _step(Ball target) {
    target.velocity =
        target.velocity -
        const Vec2(0, GameConfig.gravity * GameConfig.fixedDt);
    final previous = target.position;
    target.position = target.position + target.velocity * GameConfig.fixedDt;
    final left = GameConfig.ballRadius;
    final right = GameConfig.worldWidth - GameConfig.ballRadius;
    var bounces = 0;
    if (target.position.x < left || target.position.x > right) {
      final edge = target.position.x < left ? left : right;
      target.position = Vec2(2 * edge - target.position.x, target.position.y);
      target.velocity = Vec2(
        -target.velocity.x * GameConfig.wallRestitution,
        target.velocity.y,
      );
      bounces = 1;
    }
    ({double time, Vec2 normal, Vec2 position})? contact;
    Hoop? rimHoop;
    for (final hoop in [_activeHoop, _launchHoop]) {
      var candidate = _undersideContact(hoop, previous, target.position);
      if (candidate != null &&
          (contact == null || candidate.time < contact.time)) {
        contact = candidate;
        rimHoop = hoop;
      }
      for (final side in [-1, 1]) {
        final rim = hoop.position + Vec2(side * GameConfig.hoopOpening / 2, 0);
        candidate = _rimContact(previous, target.position, rim);
        if (candidate != null &&
            (contact == null || candidate.time < contact.time)) {
          contact = candidate;
          rimHoop = hoop;
        }
      }
    }
    Vec2? impact;
    if (contact != null) {
      final incoming = target.velocity;
      final vn = incoming.dot(contact.normal);
      final tangent = incoming - contact.normal * vn;
      if (vn < 0) {
        target.velocity =
            tangent * GameConfig.rimTangentialDamping -
            contact.normal * (vn * GameConfig.rimRestitution);
      }
      target.position =
          contact.position +
          contact.normal * GameConfig.collisionEpsilon +
          target.velocity * ((1 - contact.time) * GameConfig.fixedDt);
      impact = incoming;
    }
    return (wallBounces: bounces, rimImpact: impact, rimHoop: rimHoop);
  }

  ({double time, Vec2 normal, Vec2 position})? _undersideContact(
    Hoop basket,
    Vec2 from,
    Vec2 to,
  ) {
    final hoop = basket.position;
    final height = hoop.y - GameConfig.ballRadius - GameConfig.rimPointRadius;
    // Only the upward approach is solid; a downward basket stays open.
    if (from.y > height || to.y <= height) return null;
    final t = (height - from.y) / (to.y - from.y);
    final x = from.x + (to.x - from.x) * t;
    if ((x - hoop.x).abs() > GameConfig.hoopOpening / 2) return null;
    return (time: t, normal: const Vec2(0, -1), position: Vec2(x, height));
  }

  ({double time, Vec2 normal, Vec2 position})? _rimContact(
    Vec2 from,
    Vec2 to,
    Vec2 rim,
  ) {
    final offset = from - rim;
    final travel = to - from;
    final radius = GameConfig.ballRadius + GameConfig.rimPointRadius;
    final c = offset.dot(offset) - radius * radius;
    var t = 0.0;
    if (c > 0) {
      final a = travel.dot(travel);
      if (a < GameConfig.collisionEpsilon) return null;
      final b = 2 * offset.dot(travel);
      final discriminant = b * b - 4 * a * c;
      if (discriminant < 0) return null;
      t = (-b - math.sqrt(discriminant)) / (2 * a);
      if (t < 0 || t > 1) return null;
    }
    final normal = offset + travel * t;
    final distance = normal.length;
    final unitNormal = distance > GameConfig.collisionEpsilon
        ? normal * (1 / distance)
        : const Vec2(0, 1);
    return (time: t, normal: unitNormal, position: rim + unitNormal * radius);
  }
}
