import 'dart:math' as math;

import '../config/game_config.dart';
import 'shot_score.dart';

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
  Ball({
    required this.position,
    this.velocity = const Vec2.zero(),
    this.angle = 0,
    this.spin = 0,
  });

  Vec2 position;
  Vec2 velocity;

  /// Radians, world y-up, counter-clockwise positive.
  double angle;

  /// Angular velocity in rad/s, counter-clockwise positive.
  double spin;
}

enum ContactKind { rim, underside, wall }

class ContactEvent {
  const ContactEvent({
    required this.time,
    required this.normal,
    required this.speed,
    required this.kind,
  });

  /// Simulation time of the step that resolved the contact.
  final double time;

  /// Unit normal pointing from the obstacle toward the ball's center.
  final Vec2 normal;

  /// Normal approach speed before the impulse (always positive).
  final double speed;
  final ContactKind kind;
}

/// Resolves a contact with unit [normal] using a restitution impulse and a
/// Coulomb-limited friction impulse for a thin-shell ball (I = 2/3 m r²).
/// Returns the normal approach speed, or null when the ball is separating.
double? applyContactImpulse(
  Ball ball,
  Vec2 normal, {
  required double restitution,
  required double friction,
}) {
  final v = ball.velocity;
  final vn = v.dot(normal);
  if (!(vn < 0)) return null;
  const r = GameConfig.ballRadius;
  final tangent = Vec2(-normal.y, normal.x);
  final jn = -(1 + restitution) * vn;
  // Tangential velocity of the contact point at center - normal * r.
  final vRel = v.dot(tangent) - ball.spin * r;
  final limit = friction * jn;
  final jt = (-0.4 * vRel).clamp(-limit, limit).toDouble();
  ball.velocity = v + normal * jn + tangent * jt;
  ball.spin -= 1.5 * jt / r;
  return -vn;
}

class Hoop {
  Hoop({required this.id, required this.position});

  final int id;
  final Vec2 position;
  double impactTime = double.negativeInfinity;
  Vec2 impactVelocity = const Vec2.zero();
}

enum GameState { idle, aiming, flying, caught, gameOver }

class GameSession {
  GameSession({this.seed = 0}) : _random = math.Random(seed);

  final int seed;
  math.Random _random;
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
    GameState.gameOver => null,
  };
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

  /// Latest resolved contact in the real simulation (never the preview).
  ContactEvent? lastContact;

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
    ball.spin = _launchSpin(ball.velocity);
    lastContact = null;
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
      if (_state == GameState.caught ||
          _state == GameState.idle ||
          _state == GameState.aiming) {
        // The ball rests in a net: spin dies out quickly.
        ball.spin *= math.exp(-GameConfig.netSpinDecay * GameConfig.fixedDt);
        ball.angle += ball.spin * GameConfig.fixedDt;
      }
      if (_state == GameState.caught) {
        _settleCatch();
      } else if (_state == GameState.flying) {
        final previous = ball.position;
        final result = _step(ball);
        wallBounces += result.wallBounces;
        if (result.contact != null) {
          final contact = result.contact!;
          lastContact = ContactEvent(
            time: _simulationTime,
            normal: contact.normal,
            speed: contact.speed,
            kind: contact.kind,
          );
        }
        if (result.rimImpact != null) {
          rimTouched = true;
          result.rimHoop!.impactTime = _simulationTime;
          result.rimHoop!.impactVelocity = result.rimImpact!;
        }
        _checkSensors(previous);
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
    final velocity = _launchVelocity;
    final preview = Ball(
      position: _launchOrigin,
      velocity: velocity,
      spin: _launchSpin(velocity),
    );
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
    ball.angle = 0;
    ball.spin = 0;
    lastContact = null;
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
    _initialHoops();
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
      }
      _enteredHoop = null;
      _caughtHoop = null;
      _state = GameState.idle;
    }
  }

  Vec2 get _launchVelocity => _drag * (-GameConfig.vMax / GameConfig.maxDrag);

  // Backspin: CCW (positive) for rightward travel in the y-up frame.
  static double _launchSpin(Vec2 velocity) =>
      velocity.x == 0 ? 0 : velocity.x.sign * GameConfig.launchBackspin;

  ({
    int wallBounces,
    Vec2? rimImpact,
    Hoop? rimHoop,
    ({Vec2 normal, double speed, ContactKind kind})? contact,
  })
  _step(Ball target) {
    const dt = GameConfig.fixedDt;
    var velocity = target.velocity - const Vec2(0, GameConfig.gravity * dt);
    velocity =
        velocity - velocity * (GameConfig.airDrag * velocity.length * dt);
    target.velocity = velocity;
    target.spin *= math.exp(-GameConfig.airSpinDecay * dt);
    target.angle += target.spin * dt;
    final previous = target.position;
    target.position = target.position + target.velocity * dt;
    final left = GameConfig.ballRadius;
    final right = GameConfig.worldWidth - GameConfig.ballRadius;
    var bounces = 0;
    ({Vec2 normal, double speed, ContactKind kind})? event;
    if (target.position.x < left || target.position.x > right) {
      final atLeft = target.position.x < left;
      final edge = atLeft ? left : right;
      target.position = Vec2(2 * edge - target.position.x, target.position.y);
      final normal = Vec2(atLeft ? 1 : -1, 0);
      final speed = applyContactImpulse(
        target,
        normal,
        restitution: GameConfig.wallRestitution,
        friction: GameConfig.wallFriction,
      );
      if (speed != null) {
        event = (normal: normal, speed: speed, kind: ContactKind.wall);
      }
      bounces = 1;
    }
    ({double time, Vec2 normal, Vec2 position})? contact;
    Hoop? rimHoop;
    var kind = ContactKind.rim;
    for (final hoop in [_activeHoop, _launchHoop]) {
      var candidate = _undersideContact(hoop, previous, target.position);
      if (candidate != null &&
          (contact == null || candidate.time < contact.time)) {
        contact = candidate;
        rimHoop = hoop;
        kind = ContactKind.underside;
      }
      for (final side in [-1, 1]) {
        final rim = hoop.position + Vec2(side * GameConfig.hoopOpening / 2, 0);
        candidate = _rimContact(previous, target.position, rim);
        if (candidate != null &&
            (contact == null || candidate.time < contact.time)) {
          contact = candidate;
          rimHoop = hoop;
          kind = ContactKind.rim;
        }
      }
    }
    Vec2? impact;
    if (contact != null) {
      final incoming = target.velocity;
      final speed = applyContactImpulse(
        target,
        contact.normal,
        restitution: GameConfig.rimRestitution,
        friction: GameConfig.rimFriction,
      );
      if (speed != null) {
        event = (normal: contact.normal, speed: speed, kind: kind);
      }
      target.position =
          contact.position +
          contact.normal * GameConfig.collisionEpsilon +
          target.velocity * ((1 - contact.time) * dt);
      impact = incoming;
    }
    return (
      wallBounces: bounces,
      rimImpact: impact,
      rimHoop: rimHoop,
      contact: event,
    );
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
