import 'dart:math' as math;

import '../config/game_config.dart';
import '../game/art/moon_objects.dart' show moonObjectOf;
import 'ball_power.dart';
import 'game_tuning.dart';
import 'island_bodies.dart';
import 'shot_score.dart';
import 'game_mode.dart';
import 'match.dart';
import 'portals.dart';
import 'terrain.dart';
import 'worlds.dart';

export 'ball_power.dart';
export 'game_tuning.dart';
export 'island_bodies.dart';
export 'game_mode.dart';
export 'match.dart';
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

  /// The realm of the world tree it floats in; null away from the tree.
  Realm? realm;
  bool visited = false;

  /// Where the graffiti ball has left its paint, from the middle of its top.
  Vec2? paint;
  double landTime = double.negativeInfinity;

  /// When it started to crumble, and how long it holds; null while whole.
  double? crumbleStart;
  double crumbleTime = GameConfig.crumbleTime;

  /// When floating began, for islands that float.
  double motionStart = 0;

  /// How far it has sunk into the sand below where it was made.
  double sunk = 0;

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
           ((island, world) => islandBodyFromArt(
             island.seed,
             island.halfWidth,
             world,
             island.realm,
           )) {
    roundSeed = seed ?? _seeds.nextInt(1 << 31);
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
  /// Round the ring it runs from [groundSeam] to there again.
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

  /// Whether the world goes all the way round: past the side of the screen
  /// there is more of it, and at last the place the ball set out from.
  bool get ringed => !_world.wide;

  /// Where [x] is on the ground, however often the ball has gone round.
  double groundX(double x) =>
      ringed ? (x - groundSeam) % GameConfig.ringWidth + groundSeam : x;

  /// Height of the ground at [x].
  double groundAt(double x) => groundHeight(ground, groundX(x));

  /// Brings the islands and portals that are nearer the other way round to
  /// that side of the ball, so that everything can be measured straight.
  void _gather() {
    if (!ringed) return;
    double turns(double x) =>
        ((ball.position.x - x) / GameConfig.ringWidth).roundToDouble() *
        GameConfig.ringWidth;
    for (final island in islands) {
      if (island == standing) continue;
      final by = turns(island.x);
      if (by == 0) continue;
      island
        ..baseX += by
        ..x += by
        ..lastX += by;
    }
    for (final portal in [..._portals, ?_strayPortal]) {
      portal.x += turns(portal.x);
    }
  }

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
      groundX(_launchOrigin.x) < pixelLandsRoof.last.x;

  /// Where a round starts, and the climb after the arena.
  Vec2 get _startSpot {
    if (_hasCave && caveStart) {
      const x = GameConfig.caveStartX;
      return Vec2(x, groundRest(pixelLandsCave, x, ballRadius));
    }
    const x = GameConfig.startX;
    return Vec2(x, groundRest(ground, x, ballRadius));
  }

  /// How wide the world is, from wall to wall: the arena is played with
  /// the phone on its side.
  double get worldWidth =>
      _world.wide ? GameConfig.arenaWidth : GameConfig.worldWidth;

  /// Whether a match is played in the arena; tests of
  /// other things there may turn it off.
  bool matchesEnabled = true;

  /// Classic rounds travel from world to world: each road ends at a portal.
  /// Challenges stay at home on an endless road.
  bool portalsEnabled = false;
  final _portals = <Portal>[];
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

  /// The rules of play now: the world's own, unless the mode changes them.
  WorldRules get rules => _rules;
  WorldRules _rules = WorldId.home.rules;

  /// Whose rules they are, where it is not [world] itself (chaos).
  WorldId get rulesOf => _rulesOf;
  WorldId _rulesOf = WorldId.home;

  /// What the ball can do; null for a ball without a power, as in the
  /// challenges.
  BallPower? power;

  /// The power that counts now: a match is played without.
  BallPower? get _power => _world.wide || !tuning.powers ? null : power;

  /// What the admin panel changes in the game.
  GameTuning get tuning => _tuning;
  GameTuning _tuning = const GameTuning();
  set tuning(GameTuning value) {
    _tuning = value;
    if (!value.plain) tuned = true;
  }

  /// Whether this round was ever played by other than the game's own numbers:
  /// it counts for no record.
  bool tuned = false;

  /// When the power has recharged, and how much of that is done, from 0 to 1.
  /// Only time in play counts.
  double _chargedAt = 0;
  double get _cooldown => (_power?.cooldown ?? 0) * tuning[TuningKnob.cooldown];
  double get powerCharge => _cooldown <= 0
      ? 1
      : (1 - (_chargedAt - _simulationTime) / _cooldown).clamp(0.0, 1.0);
  bool get _charged => powerCharge >= 1;
  void _discharge() => _chargedAt = _simulationTime + _cooldown;

  /// Throws left to the galaxy ball as if on the Moon.
  int get lunarThrows => _lunarThrows;
  int _lunarThrows = 0;

  /// The count changes only when the next throw is begun, so a ball comes to
  /// rest by the same weight it was thrown with.
  bool _lunarThrown = false;
  int get _lunarNext => _lunarThrows - (_lunarThrown ? 1 : 0);

  /// Whether the throw being aimed is one off the springs of the airless
  /// ball. It stays so for as long as the player aims.
  bool _sprung = false;

  /// Times a power has come into play, the last time of it, and where.
  int powerUses = 0;
  double powerTime = double.negativeInfinity;
  Vec2 powerAt = const Vec2.zero();

  /// While a flight is only planned, no power is used.
  bool _planning = false;

  void _usePower() {
    if (_planning) return;
    powerUses += 1;
    powerTime = _simulationTime;
    powerAt = ball.position;
  }

  /// Whether the power of the ball is there to be used, for those that are
  /// not always.
  bool get powerReady => switch (_power) {
    BallPower.lava => _lavaTop != null && _charged,
    BallPower.golden || BallPower.retro || BallPower.classic => _charged,
    BallPower.galaxy => _lunarNext > 0 || _charged,
    BallPower.airless => _springy,
    _ => false,
  };

  /// Whether a throw now would be off the springs of the airless ball.
  bool get _springy =>
      _power == BallPower.airless &&
      !airborne &&
      (_state == GameState.aiming
          ? _sprung
          : standing != null &&
                _simulationTime - landTime <= BallPower.springTime);

  /// Gravity here as a share of home's.
  double get _weight => _lunarThrows > 0 && _power == BallPower.galaxy
      ? math.min(_rules.gravityScale, WorldId.moon.rules.gravityScale)
      : _rules.gravityScale;

  /// Where the ball last set out from, for a fall that is wound back.
  ({Island? island, double offset, Vec2 at})? _undo;

  void _remember() => _undo = (
    island: standing,
    offset: _launchOrigin.x - (standing?.x ?? 0),
    at: _launchOrigin,
  );

  /// Where the ball was when its fall was wound back, and when.
  Vec2 rewindFrom = const Vec2.zero();
  double rewindSince = double.negativeInfinity;

  /// Winds a fall back to where the ball last set out from, if it has the
  /// power to. Points and streak stay as they were.
  bool _rewind() {
    final retro = _power == BallPower.retro && _charged;
    final back = _undo;
    if (!retro && !tuning.immortal || _world.wide || back == null) return false;
    if (!tuning.immortal) _discharge();
    rewindFrom = ball.position;
    rewindSince = _simulationTime;
    _dropAim();
    final island = back.island;
    standing = island;
    if (island == null) {
      _launchOrigin = back.at;
    } else {
      // It is whole again, wherever it has got to since.
      if (!islands.contains(island)) {
        islands
          ..add(island)
          ..sort((a, b) => a.id - b.id);
      }
      if (island.realm case final realm? when realm != this.realm) {
        _setRealm(realm);
      }
      debris.removeWhere((piece) => piece.island == island);
      island
        ..crumbleStart = null
        ..top += island.sunk
        ..sunk = 0;
      final hold = _bodyOf(island).uneven ? 1.0 : 0.9;
      final x =
          island.x +
          back.offset.clamp(-island.halfWidth * hold, island.halfWidth * hold);
      final rest = _rest(x);
      _launchOrigin = Vec2(x, rest.isFinite ? rest : island.top + ballRadius);
    }
    ball.position = _launchOrigin;
    ball.velocity = const Vec2.zero();
    _rollSpeed = 0;
    _airThrows = 0;
    _hopping = false;
    _restSince = _simulationTime;
    if (_lavaTop case final lava?) {
      _lavaTop = math.min(lava, _launchOrigin.y - GameConfig.lavaLag);
    }
    if (_launchOrigin.y < cameraBottom + 1.5) {
      _cameraFrom = cameraBottom;
      _cameraTo = math.max(
        0,
        _launchOrigin.y - _worldHeight * GameConfig.cameraAnchor,
      );
      _cameraStart = _simulationTime;
    }
    _state = GameState.idle;
    _startRollingIfLoose();
    _usePower();
    return true;
  }

  /// The worlds whose road, or match, the ball has come to the end of, and
  /// the last of them.
  int worldsPassed = 0;
  WorldId lastPassed = WorldId.home;

  /// How the round is played. It takes effect with the next [reset].
  GameMode mode = GameMode.journey;

  /// The dimension of [GameMode.single].
  WorldId singleWorld = WorldId.home;

  /// Where a lost round of this mode is tried again.
  WorldId get retryWorld => switch (mode) {
    GameMode.journey => _world,
    GameMode.single => singleWorld,
    _ => WorldId.home,
  };

  /// The realm it is tried again from.
  Realm? get retryRealm => retryWorld == _world ? _realm : null;

  /// Seconds left in a sprint; null in other modes. The clock waits for the
  /// first throw, and while the ball rides a portal.
  double? get timeLeft => _timeLeft;
  double? _timeLeft;
  bool _clockRuns = false;
  double get _sprintTime =>
      GameConfig.sprintTime * tuning[TuningKnob.sprintTime];

  /// The dimensions a tour has been through, the present one included.
  List<WorldId> get toured => List.unmodifiable(_toured);
  final _toured = <WorldId>[];

  /// Whether the round is over because a tour came to its end.
  bool get finished => _finished;
  bool _finished = false;

  /// How long the gliding islands have been held back while the player aimed.
  double _heldBack = 0;

  /// Seconds the flight being planned is ahead of the round.
  double _ahead0 = 0;

  /// The push of the wind now, in u/s², + to the right: it blows one way,
  /// dies down and turns.
  double get wind => _windAt(_simulationTime + _ahead0);

  double _windAt(double time) {
    if (!_rules.windy) return 0;
    final heavy = _power == BallPower.chrome ? BallPower.chromeWind : 1.0;
    final wave = math.sin(
      (time - _worldSince) / GameConfig.windTurn * 2 * math.pi + roundSeed % 7,
    );
    return GameConfig.windPush *
        heavy *
        tuning[TuningKnob.wind] *
        (wave * 1.6).clamp(-1.0, 1.0);
  }

  /// The realm the ball has come to, in a world that has them; null in the
  /// others, and in a round of chaos.
  Realm? get realm => _realm;
  Realm? _realm;

  /// When the ball came to [realm].
  double get realmSince => _realmSince;
  double _realmSince = 0;

  /// The first realm of the present climb: a lost round goes on from the
  /// realm it was lost in.
  Realm get firstRealm => _firstRealm;
  Realm _firstRealm = Realm.values.first;

  /// Islands in each realm.
  int get realmLength => switch (mode) {
    _ when tuning[TuningKnob.road] > 0 => math.max(
      1,
      tuning[TuningKnob.road] *
          GameConfig.islandsPerRealm ~/
          GameConfig.islandsPerWorld,
    ),
    GameMode.sprint || GameMode.tour => GameConfig.islandsPerRealmShort,
    _ => GameConfig.islandsPerRealm,
  };

  /// Islands from the start of this world's road to its portal.
  int get roadLength => _realm == null
      ? switch (tuning[TuningKnob.road].round()) {
          0 => mode.roadLength,
          final road => road,
        }
      : _realmsLeft.length * realmLength;

  /// The realms of the present climb.
  List<Realm> get _realmsLeft =>
      Realm.of(_firstRealm.world).skipWhile((r) => r != _firstRealm).toList();

  /// The realm of the island at [road].
  Realm? _realmAt(int road) {
    if (_realm == null) return null;
    final realms = _realmsLeft;
    final passed = math.max(0, road - 1) ~/ realmLength;
    return realms[math.min(passed, realms.length - 1)];
  }

  /// The realm the ball gets to on [island], if that is further on.
  Realm? _nextRealm(Island? island) => switch (island?.realm) {
    final realm? when realm.index > _realm!.index => realm,
    _ => null,
  };

  void _setRealm(Realm realm) {
    _settle();
    _realm = realm;
    _realmSince = _simulationTime;
    _rules = realm.rules;
    if (mode == GameMode.flood) _rules = _rules.withLava();
  }

  /// What the dice have brought, where they are thrown; null before the
  /// first island and in every other world.
  DiceRule? get diceRule => _diceRule;
  DiceRule? _diceRule;

  /// When they brought it.
  double get diceSince => _diceSince;
  double _diceSince = 0;

  /// What the dice bring for the islands from [road] on. The round's seed
  /// decides, so a saved round goes on as it was.
  DiceRule? _diceAt(int road) {
    if (!_rulesOf.rules.dice || _world.wide || road < 1) return null;
    final order = [...DiceRule.values]
      ..shuffle(math.Random(hash(roundSeed + worldVisits * 7121 + 13)));
    return order[(road - 1) ~/ GameConfig.diceIslands % order.length];
  }

  /// The rule the dice bring as the ball gets to [island], if it is new.
  DiceRule? _nextDice(Island? island) => switch (_diceAt(island?.road ?? 0)) {
    final rule? when rule != _diceRule => rule,
    _ => null,
  };

  void _setDice(DiceRule rule) {
    _settle();
    _diceRule = rule;
    _diceSince = _simulationTime;
    _rules = mode == GameMode.flood ? rule.rules.withLava() : rule.rules;
  }

  /// How far the deck of [island] heels over now, rise over run: it lies
  /// level for a while, goes over to one side, and then to the other.
  double heelOf(Island island) {
    if (!_rules.heels || island.end) return 0;
    final time = _simulationTime - _heldBack + _ahead0 - island.motionStart;
    final wave = math.sin(time * 2 * math.pi / GameConfig.heelTime);
    final side = island.road.isEven ? 1 : -1;
    return side *
        wave.sign *
        math.max(0, wave.abs() - 0.3) /
        0.7 *
        GameConfig.heelMost;
  }

  /// Seconds into the present round of the tower's beam; null where none is.
  double? get _watch => _rules.watched && _state != GameState.warping
      ? (_simulationTime - math.max(_worldSince, _realmSince)) %
            GameConfig.watchEvery
      : null;

  static const _beamFrom = GameConfig.watchEvery - GameConfig.watchTime;

  /// Where the beam of the tower is on its way across the screen, -1 at one
  /// side to 1 at the other and 0 on the ball; null while it is away.
  double? get beam => switch (_watch) {
    final since? when since >= _beamFrom =>
      ((since - _beamFrom) / GameConfig.watchTime * 2 - 1) * _beamWay,
    _ => null,
  };

  /// It comes from one side, and the next time from the other.
  int get _beamWay {
    final since = _simulationTime - math.max(_worldSince, _realmSince);
    return (since ~/ GameConfig.watchEvery).isEven ? 1 : -1;
  }

  /// How near the beam is to coming, 0 to 1.
  double get beamWarning => switch (_watch) {
    final since? when since < _beamFrom =>
      (1 - (_beamFrom - since) / GameConfig.watchWarning).clamp(0.0, 1.0),
    _ => 0,
  };

  /// Whether the beam goes on to the right as it comes.
  bool get beamToRight => _beamWay > 0;

  double? _beamWas;

  /// An island the beam finds a resting ball on begins to fall apart.
  void _lookForBall() {
    final was = _beamWas;
    final now = _beamWas = beam;
    if (was == null || now == null || was.sign == now.sign) return;
    final island = standing;
    if (island == null ||
        island.end ||
        airborne ||
        _state == GameState.gameOver ||
        island.crumbleStart != null) {
      return;
    }
    island.crumbleStart = _simulationTime;
    island.crumbleTime = GameConfig.watchCrumble * tuning[TuningKnob.crumble];
  }

  /// Islands that move stop where they are, and set out from there.
  void _settle() {
    for (final island in islands) {
      island.baseX = island.x;
      island.baseTop = island.top;
      island.motionStart = _simulationTime - _heldBack;
    }
  }

  /// The realms are there where a world that has them is played by its own
  /// rules.
  void _findTree([Realm? from]) {
    _realm = null;
    _diceRule = null;
    final realms = Realm.of(_world);
    if (realms.isEmpty || _rulesOf != _world) return;
    _setRealm(_firstRealm = realms.contains(from) ? from! : realms.first);
  }

  void _setWorld(WorldId world, [Realm? from]) {
    _world = world;
    _rulesOf = world;
    if (mode == GameMode.chaos && !world.wide) {
      // Any rules but the plain ones of home, and not the last ones again.
      final others = [
        for (final other in mode.worlds)
          if (!other.isHome && other != world && other != _lastRules) other,
      ];
      _rulesOf =
          others[hash(roundSeed + worldVisits * 5711 + 77) % others.length];
      _lastRules = _rulesOf;
    }
    _rules = _rulesOf.rules;
    if (mode == GameMode.flood && !world.wide) _rules = _rules.withLava();
    _findTree(from);
  }

  WorldId? _lastRules;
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
  /// The winged ball has one more when its wings are rested.
  int get airThrows => _airThrows + (_wingsReady ? 1 : 0);
  bool get _wingsReady => _power == BallPower.golden && _charged;
  int _airThrows = 0;

  /// The match in the Wizard Stadium; null when there is none.
  SkyMatch? get match => _match;
  SkyMatch? _match;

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

  /// The portals that stay open: at the end of a road there is one on every
  /// side, each to another world.
  List<Portal> get portals => List.unmodifiable(_portals);

  /// The one nearest to the ball.
  Portal? get portal {
    Portal? best;
    for (final portal in _portals) {
      if (best == null ||
          (portal.x - ball.position.x).abs() <
              (best.x - ball.position.x).abs()) {
        best = portal;
      }
    }
    return best;
  }

  /// The rare portal that opened beside the ball, until it closes.
  Portal? get strayPortal => _strayPortal;

  /// The world the round is in now.
  WorldId get world => _world;

  /// The world the ball left through the current (or last) portal.
  WorldId get warpFrom => _warpFrom;

  /// Gravity in the current world.
  double get gravity =>
      GameConfig.gravity * _weight * tuning[TuningKnob.gravity];

  /// Launch speed of a full drag in the current world.
  double get maxLaunchSpeed =>
      GameConfig.vMax *
      math.sqrt(
        _weight *
            (_lunarThrows > 0 && _power == BallPower.galaxy
                ? math.max(_rules.reachScale, WorldId.moon.rules.reachScale)
                : _rules.reachScale),
      ) *
      tuning[TuningKnob.throwPower];

  /// Speed of a rolling ball along the ground, + to the right; zero when
  /// it holds still.
  double get rollSpeed => _rollSpeed;
  bool get rolling => _rollSpeed != 0;

  /// Friction that slows a rolling ball, in u/s²: far less on ice, and less
  /// where gravity is weak, as the ball presses on the ground less.
  double get rollFriction =>
      (_rules.slides ? GameConfig.iceFriction : GameConfig.rollFriction) *
      (_uneven ? GameConfig.crownGrip : 1) *
      (_rules.heels && _state != GameState.aiming ? GameConfig.deckGrip : 1) *
      _weight;

  /// Whether the ball stands on something without a level top.
  bool get _uneven => switch (standing) {
    final island? => _bodyOf(island).uneven,
    null => false,
  };

  /// Share of its speed along the ground that a landing ball keeps.
  double get rollKeep =>
      _rules.slides ? GameConfig.iceKeep : GameConfig.rollKeep;

  /// Launch speed of a full drag right now: weaker while the ball rolls,
  /// and on ice once it starts to freeze.
  double get launchSpeed =>
      maxLaunchSpeed *
      (_springy
          ? BallPower.springThrow
          : rolling
          ? GameConfig.rollJumpScale
          : 1) *
      (1 - (1 - GameConfig.frostWeakest) * frost);

  /// How frozen the ball is, 0 to 1: on Ice Peak it freezes when it stands
  /// still too long, and thaws as soon as it flies.
  double get frost {
    if (!_rules.freezes ||
        _power == BallPower.ice ||
        (_state != GameState.idle && _state != GameState.aiming)) {
      return 0;
    }
    return ((_simulationTime - _restSince - GameConfig.frostDelay) /
            GameConfig.frostTime)
        .clamp(0.0, 1.0);
  }

  bool get _hasRoads => portalsEnabled && mode.portals;

  /// Islands left in this world's road before the portal; null on an
  /// endless road.
  int? get islandsLeft =>
      _hasRoads && !_world.plays ? roadLength - (standing?.road ?? 0) : null;

  /// Whether the match in the arena is being played.
  bool get matchOn => switch (_match) {
    final match? => !match.over,
    null => false,
  };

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
      (eruption == null ? 1 : GameConfig.eruptionBoost) *
      tuning[TuningKnob.lava];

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
      groundRest(
            _floorAt(_launchOrigin),
            groundX(_launchOrigin.x),
            ballRadius,
          ) -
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
  ///
  /// In a match a drag throws what the match says: see [SkyMatch.control].
  bool beginAim(Vec2 point) {
    if (matchOn) {
      if (_state != GameState.idle || !point.isFinite || !_match!.grip()) {
        return false;
      }
    }
    final midAir = _state == GameState.flying && airThrows > 0;
    if ((_state != GameState.idle && !midAir) || !point.isFinite) return false;
    if (!midAir) {
      _lunarThrows = _lunarNext;
      _lunarThrown = false;
      if (_power == BallPower.galaxy && _lunarThrows == 0 && _charged) {
        // It recharges while the throws are made, so there is always a
        // while of plain ones between.
        _lunarThrows = BallPower.lunarThrows;
        _discharge();
        _usePower();
      }
    }
    _sprung = _springy;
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
    if (matchOn) {
      final pull = _drag * (-1 / GameConfig.maxDrag);
      _dropAim();
      _state = GameState.idle;
      return _match!.fling(pull);
    }
    _hopping = false;
    if (_midAir) {
      ball.velocity = _launchVelocity;
      if (_airThrows > 0) {
        _airThrows -= 1;
      } else {
        // One beat of the wings.
        _discharge();
        _usePower();
      }
      _midAir = false;
    } else {
      ball.velocity = _launchVelocity;
      if (_springy) _usePower();
      _lunarThrown = _lunarThrows > 0;
      _remember();
      ball.position = _launchOrigin;
      _airThrows = _world.wide
          ? GameConfig.arenaAirThrows
          : _rules.swims || _rules.wishes
          ? 1
          : 0;
    }
    _aimStart = null;
    _accumulator = 0;
    wallBounces = 0;
    _rollSpeed = 0;
    _clockRuns = true;
    _state = GameState.flying;
    return true;
  }

  void cancelAim() {
    if (_state != GameState.aiming) return;
    _match?.letGo();
    _aimStart = null;
    _drag = const Vec2.zero();
    _dragLength = 0;
    _state = _midAir ? GameState.flying : GameState.idle;
    _midAir = false;
  }

  /// Where a throw starts: the ball itself in mid-air.
  Vec2 get _throwOrigin => airborne ? ball.position : _launchOrigin;

  Vec2 get _launchVelocity => throwOf(_drag);

  /// How fast, and which way, a [drag] throws the ball right now.
  Vec2 throwOf(Vec2 drag) {
    final flung = drag * (-launchSpeed / GameConfig.maxDrag);
    return _rules.mirrors ? Vec2(-flung.x, flung.y) : flung;
  }

  /// The first moments of the flight the current drag would launch.
  List<Vec2> previewTrajectory() {
    if (_state != GameState.aiming || _dragLength == 0) return const [];
    if (matchOn) {
      final pull = _drag * (-1 / GameConfig.maxDrag);
      return [
        for (var dot = 1; dot <= GameConfig.previewDots; dot++)
          _match!.preview(pull, dot * GameConfig.previewStep),
      ];
    }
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
    final ball = Ball(position: _throwOrigin, velocity: throwOf(drag));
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
    final hop = (_hopping, _airThrows);
    _planning = true;
    final rules = _rules;
    final aim = (_aimStart, _drag, _dragLength, wallBounces);
    final at = ball.position;
    final speed = ball.velocity;
    try {
      ball.position = _launchOrigin;
      ball.velocity = throwOf(drag);
      _rollSpeed = 0;
      _state = GameState.flying;
      return _ahead((advance) {
        for (var tick = 1; tick <= 2400; tick++) {
          advance(tick);
          if (_state == GameState.flying) {
            if (_flightTick(ball) case final touch?) {
              // In the next realm it comes to rest by the rules of that one.
              if (_nextRealm(touch.island) case final realm?) {
                _rules = realm.rules;
              }
              if (_nextDice(touch.island) case final rule?) {
                _rules = rule.rules;
              }
              _state = _putDown(touch) ? GameState.flying : GameState.idle;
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
      _planning = false;
      _rules = rules;
      _hopping = hop.$1;
      _airThrows = hop.$2;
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
    _accumulator += dt * tuning[TuningKnob.speed];
    // Tolerance prevents equivalent frame partitions losing a tick to rounding.
    while (_accumulator + 1e-12 >= GameConfig.fixedDt) {
      _accumulator = math.max(0, _accumulator - GameConfig.fixedDt);
      _simulationTime += GameConfig.fixedDt;
      _moveCamera();
      _moveIslands();
      _lookForBall();
      _crumble();
      if (_lavaTop != null) _riseLava();
      _runClock();
      if (_strayPortal?.closesAt case final closes?
          when closes <= _simulationTime) {
        _strayPortal = null;
      }
      if (airborne) {
        _fly();
      } else if (_state == GameState.warping) {
        _advanceWarp();
      } else if (_rollSpeed != 0 &&
          (_state == GameState.idle || _state == GameState.aiming)) {
        _roll();
      } else if (_rules.heels && _state == GameState.idle) {
        _startRollingIfLoose();
      }
      if (_match != null) _playMatch();
      _gather();
    }
  }

  /// The clock of a sprint.
  void _runClock() {
    final left = _timeLeft;
    if (left == null ||
        !_clockRuns ||
        _state == GameState.warping ||
        _state == GameState.gameOver) {
      return;
    }
    _timeLeft = math.max(0, left - GameConfig.fixedDt);
    if (_timeLeft! > 0) return;
    _dropAim();
    _rollSpeed = 0;
    _state = GameState.gameOver;
  }

  void _fly() {
    final touch = _flightTick(
      ball,
      onWall: () {
        // Scraping along a rock is one bounce.
        if (_simulationTime - wallTime < 0.15) return;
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
        ball.velocity.y < 0 &&
        !_rewind()) {
      _state = GameState.gameOver;
    }
  }

  /// One tick of flight: gravity, the side walls, a landing, and the rock
  /// of the islands. The path of the tick is checked in short pieces, so a
  /// fast ball cannot skip through a thin island. Returns where it lands,
  /// if it does; [onWall] hears of a bounce off a wall or a rock. [onStep] then checks the portal, which may end the flight.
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
      if (hit) onWall?.call();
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
      final p = target.position;
      if ((p.x - island.x).abs() > island.halfWidth * 1.7 + 1) continue;
      final body = _bodyOf(island);
      if (body.first < 0) continue;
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
      var bounce = _power == BallPower.chrome
          ? BallPower.chromeBounce
          : GameConfig.bodyRestitution;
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
    final along = groundX(target.position.x);
    final round = target.position.x - along;
    final p = Vec2(along, target.position.y);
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
    target.position = near + normal * r + Vec2(round, 0);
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
    target.velocity = target.velocity + Vec2(wind * dt, -gravity * dt);
    if (_rules.swims) {
      target.velocity = target.velocity * (1 - GameConfig.waterDrag * dt);
    }
    target.position = target.position + target.velocity * dt;
    final left = ballRadius;
    final right = worldWidth - ballRadius;
    // The arena's sky has a lid, so the ball never leaves the screen.
    final lid = _arenaTop - ballRadius;
    if (_world.wide && target.position.y > lid && target.velocity.y > 0) {
      target.position = Vec2(target.position.x, lid);
      target.velocity = Vec2(target.velocity.x, -target.velocity.y * 0.3);
    }
    if (ringed) return false;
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
      if ((target.position.x - island.x).abs() > island.halfWidth + 1.5 ||
          _bodyOf(island).uneven) {
        continue;
      }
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
    final on = groundX(target.position.x);
    final round = target.position.x - on;
    final spot = low && on > 0 ? math.max(on, pixelLandsRoof.first.x + r) : on;
    final x = spot + round;
    final rest = groundRest(_floorAt(previous), spot, r, ceiling: previous.y);
    if (previous.y >= rest &&
        target.position.y < rest &&
        (best == null || rest - r > best.top)) {
      best = (island: null, top: rest - r, x: x);
    }
    return best;
  }

  /// Puts the ball down where it [touch]es. Inertia: it keeps part of its
  /// speed along the ground and rolls on, much further on ice. Returns
  /// whether springy ground throws it up again instead.
  bool _putDown(Touchdown touch) {
    final island = touch.island;
    final incoming = ball.velocity;
    final r = ballRadius;
    standing = island;
    final snake = _power == BallPower.snake && island != null;
    var x = ringed ? touch.x : touch.x.clamp(r, worldWidth - r);
    if (snake && _pastEdge(x)) {
      x = x.clamp(island.left, island.right);
      _usePower();
    }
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
    // On ground without a level top the skin holds it where it lies.
    final speed = snake && _uneven || _rules.sticks && !_pastEdge(x)
        ? 0.0
        : along * rollKeep;
    if (_rules.springs && -incoming.y > GameConfig.springFrom) {
      _rollSpeed = 0;
      ball.velocity = Vec2(speed, -incoming.y * GameConfig.springBack);
      _hopping = true;
      _airThrows = 1;
      return true;
    }
    _hopping = false;
    _rollSpeed = speed.abs() > GameConfig.rollStopSpeed ? speed : 0;
    _startRollingIfLoose();
    return false;
  }

  /// Whether the ball is hopping on springy ground where it landed.
  bool _hopping = false;

  void _land(Touchdown touch) {
    final island = touch.island;
    final fromTop = standingTop;
    final again = _hopping && island == standing;
    if (_nextRealm(island) case final realm?) {
      _setRealm(realm);
    }
    if (_nextDice(island) case final rule?) _setDice(rule);
    final springs = _putDown(touch);
    touchdowns += 1;
    landTime = _simulationTime;
    _restSince = _simulationTime;
    island?.landTime = _simulationTime;
    if (island != null && island.cracked) {
      if (island.crumbleStart == null) {
        island.crumbleStart = _simulationTime;
        island.crumbleTime =
            GameConfig.crumbleTime *
            tuning[TuningKnob.crumble] *
            (_power == BallPower.ice ? BallPower.iceHold : 1);
      }
    } else if (island != null && _rules.burns && !island.end) {
      if (island.crumbleStart == null) {
        island.crumbleStart = _simulationTime;
        island.crumbleTime =
            GameConfig.burnTime *
            tuning[TuningKnob.crumble] *
            (_power == BallPower.lava ? BallPower.burnHold : 1);
      }
    }
    // Aimed in mid-air, it goes on being aimed from where it lies now.
    if (springs) {
      if (!_midAir) _state = GameState.flying;
    } else {
      if (!_midAir) _state = GameState.idle;
      _midAir = false;
      _airThrows = 0;
    }
    // A hop on the spot is no new try.
    if (again) return;
    // In the arena the grass is just grass: points hang in the air.
    if (_world.wide) return;
    final scored =
        island != null &&
        !island.visited &&
        (ringed || island.top > fromTop + GameConfig.collisionEpsilon);
    if (!scored) {
      misses += 1;
      if (_power == BallPower.graffiti && island?.paint != null) {
        if (scoring.perfectStreak > 0) _usePower();
      } else if (scoring.miss(forgiving: _forgiving)) {
        _discharge();
        _usePower();
      }
      return;
    }
    if (_power == BallPower.graffiti) {
      final touched = _launchOrigin - Vec2(island.x, island.top + ballRadius);
      island.paint = touched;
    }
    // Those beside and below it still count: the ball may go round.
    island.visited = true;
    landings += 1;
    final perfect =
        (ball.position.x - island.x).abs() <=
        island.halfWidth * GameConfig.perfectZone;
    lastAward = scoring.land(
      perfect: perfect,
      wallBounces: wallBounces,
      multiplier: _rules.scoreMultiplier * tuning[TuningKnob.points].round(),
      forgiving: _forgiving,
    );
    if (!perfect && scoring.perfectStreak > 0) {
      _discharge();
      _usePower();
    }
    if (_timeLeft case final left?) {
      _timeLeft = math.min(_sprintTime, left + GameConfig.sprintIsland);
    }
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
      return groundRest(
        _floorAt(ball.position),
        groundX(x),
        r,
        ceiling: ceiling,
      );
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
    final slope = _restSlope(x) + (standing == null ? 0 : heelOf(standing!));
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
    if (_power == BallPower.snake && _uneven) return;
    if (_rules.sticks && !_pastEdge(ball.position.x)) return;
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
    final pull = _pullAt(x0);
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
    if (!ringed && (x < left || x > right)) {
      final edge = x < left ? left : right;
      x = 2 * edge - x;
      speed = -speed * GameConfig.wallRestitution;
    }
    if (_power == BallPower.snake && _pastEdge(x)) {
      final island = standing!;
      x = x.clamp(island.left, island.right);
      ball.position = Vec2(x, _rest(x));
      _launchOrigin = ball.position;
      _rollSpeed = 0;
      _restSince = _simulationTime;
      _usePower();
      return;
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
    if (_jumpOffLava(lava) || _rewind()) return;
    _aimStart = null;
    _drag = const Vec2.zero();
    _dragLength = 0;
    _rollSpeed = 0;
    _state = GameState.gameOver;
  }

  static Vec2? _paintOf(List<Object?> fields) => switch (fields) {
    [_, _, _, _, _, _, _, _, _, final num x, final num y] => Vec2(
      x.toDouble(),
      y.toDouble(),
    ),
    _ => null,
  };

  bool get _forgiving => _power == BallPower.classic && _charged;

  /// The lava ball bounces off the lava when it is charged, and may be thrown on
  /// from up there.
  bool _jumpOffLava(double lava) {
    if (_power != BallPower.lava || !_charged) return false;
    _discharge();
    if (!airborne) _dropAim();
    _rollSpeed = 0;
    _hopping = false;
    ball.position = Vec2(ball.position.x, lava + ballRadius + 0.01);
    ball.velocity = Vec2(
      ball.velocity.x * 0.5,
      math.sqrt(2 * gravity * BallPower.lavaJump),
    );
    _airThrows = 1;
    wallBounces = 0;
    if (_state != GameState.aiming) _state = GameState.flying;
    _usePower();
    return true;
  }

  /// Floating islands move; a ball resting on one moves with it.
  void _moveIslands() {
    for (final island in islands) {
      island.lastX = island.x;
      island.lastTop = island.top;
    }
    if (!_rules.moves) return;
    if ((_rules.sweeps || _rules.lifts || _rules.turns || _rules.heels) &&
        _state == GameState.aiming &&
        !_midAir) {
      _heldBack += GameConfig.fixedDt * (1 - GameConfig.sweepAiming);
    }
    if (_rules.sinks) _sink();
    _poseIslands(_simulationTime - _heldBack);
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

  /// The sand gives way under a ball that rests on it, faster and faster,
  /// until the island falls apart.
  void _sink() {
    final island = standing;
    if (island == null ||
        island.end ||
        (_state != GameState.idle && _state != GameState.aiming) ||
        _midAir) {
      return;
    }
    island.sunk +=
        (GameConfig.sinkSpeed + island.sunk * GameConfig.sinkGain) *
        GameConfig.fixedDt;
    if (island.sunk > GameConfig.sinkDepth && _ahead0 == 0) {
      island.crumbleStart ??= _simulationTime;
    }
  }

  /// Puts moving islands where they are at [time]: on the Moon each one
  /// sways on its own slow loop about where it was made. The last island of
  /// a road stays put under its portal.
  /// In the City of the Sun they glide from side to side, neighbours the
  /// opposite way, and rest a moment at each end; in Svartalfheim they go
  /// up and down, and under the sky of Tengri round and round.
  void _poseIslands(double time) {
    for (final island in islands) {
      if (_rules.sinks) island.top = island.baseTop - island.sunk;
      if (island.end) continue;
      // Those of the next realm wait for the ball.
      if (island.realm != _realm) continue;
      if (!(_rules.drifts || _rules.sweeps || _rules.lifts || _rules.turns)) {
        continue;
      }
      final t = time - island.motionStart;
      final side = island.road.isEven ? 1 : -1;
      if (_rules.turns) {
        island.x = island.baseX + side * GameConfig.turnSpeed * t;
        continue;
      }
      if (_rules.sweeps) {
        final pace = 0.8 + (hash(island.seed) & 255) / 255 * 0.5;
        final swing = (math.sin(pace * t) * 1.25).clamp(-1.0, 1.0);
        island.x = island.baseX + side * GameConfig.sweepX * swing;
        continue;
      }
      if (_rules.lifts) {
        // From where it was made, so that it never jumps as the ball comes.
        final swing = math.sin(t * 2 * math.pi / GameConfig.liftTime);
        island.top = island.baseTop + side * GameConfig.liftY * swing;
        continue;
      }
      final h = hash(island.seed);
      final way = (h >> 16).isEven ? 1 : -1;
      final wx = 0.5 + (h & 255) / 255 * 0.3;
      final wy = 0.65 + (h >> 8 & 255) / 255 * 0.35;
      island.x = island.baseX + way * GameConfig.driftX * math.sin(wx * t);
      island.top = island.baseTop + GameConfig.driftY * math.sin(wy * t);
    }
  }

  /// Runs [fly] with the floating islands moved on through time as it
  /// calls [tick], so a planned flight meets them where they will be; puts
  /// them back afterwards.
  T _ahead<T>(T Function(void Function(int ticks) tick) fly) {
    if (!_rules.moves) {
      try {
        return fly((ticks) => _ahead0 = ticks * GameConfig.fixedDt);
      } finally {
        _ahead0 = 0;
      }
    }
    final saved = [
      for (final island in islands)
        (island.x, island.top, island.lastX, island.lastTop, island.sunk),
    ];
    try {
      return fly((ticks) {
        _ahead0 = ticks * GameConfig.fixedDt;
        for (final island in islands) {
          island.lastX = island.x;
          island.lastTop = island.top;
        }
        if (_rules.sinks) _sink();
        _poseIslands(_simulationTime - _heldBack + _ahead0);
      });
    } finally {
      _ahead0 = 0;
      for (var i = 0; i < islands.length; i++) {
        final pose = saved[i];
        islands[i]
          ..x = pose.$1
          ..top = pose.$2
          ..lastX = pose.$3
          ..lastTop = pose.$4
          ..sunk = pose.$5;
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
      if (island.end && !islands.any((other) => other.end)) {
        // Another end to the road, higher up.
        _roadEnds = false;
        _portals.clear();
      }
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

  // ── the match ───────────────────────────────────────────────────────────

  void _startMatch({int home = 0, int away = 0, double played = 0}) {
    _match = SkyMatch(
      seed: hash(roundSeed + worldVisits * 31 + played.floor()),
      homePoints: home,
      awayPoints: away,
      played: played,
    );
  }

  /// One tick of the match, once the ride to it is over. Its points count
  /// for the round too: a goal like one landing here, and the winged ball
  /// like as many landings as it is worth goals. When it is won the ball
  /// drops out of it and a portal onwards opens; when it is lost the round
  /// is over.
  void _playMatch() {
    final match = _match!;
    if (_state == GameState.warping) return;
    if (match.over) {
      match.tick(GameConfig.fixedDt);
      if (!match.won) ball.position = match.ball;
      if (match.gone && match.won) _match = null;
      return;
    }
    final before = match.homePoints;
    match.tick(GameConfig.fixedDt);
    ball
      ..position = match.ball
      ..velocity = match.ballVelocity;
    if (match.homePoints > before) {
      lastAward = scoring.land(
        perfect: false,
        wallBounces: 0,
        multiplier:
            (match.homePoints - before) ~/
            GameConfig.goalPoints *
            _rules.scoreMultiplier,
      );
      awardTime = _simulationTime;
      landings += 1;
    }
    if (_state == GameState.aiming && match.control == null) cancelAim();
    if (!match.over) return;
    _dropAim();
    if (match.won) {
      _state = GameState.flying;
      ball.velocity = const Vec2.zero();
      _airThrows = GameConfig.arenaAirThrows;
      if (portalsEnabled) openPortal();
    } else {
      _state = GameState.gameOver;
    }
  }

  void _dropAim() {
    _aimStart = null;
    _drag = const Vec2.zero();
    _dragLength = 0;
    _midAir = false;
  }

  // ── islands ─────────────────────────────────────────────────────────────

  void _startRound() {
    _random = math.Random(roundSeed);
    islands.clear();
    debris.clear();
    _islandCount = 0;
    _worldIslands = 0;
    _worldSince = _simulationTime;
    _restSince = _simulationTime;
    _roadEnds = false;
    standing = null;
    _launchOrigin = _startSpot;
    ball.position = _launchOrigin;
    ball.velocity = const Vec2.zero();
    _remember();
    _spawnIslands();
  }

  /// Keeps islands ready two screens above the camera, up to the end of
  /// the world's road.
  void _spawnIslands() {
    if (_worldHeight <= 0 || _world.wide) return;
    final limit = math.max(cameraBottom, _cameraTo) + _worldHeight * 2;
    while (!_roadEnds) {
      final last = _lastMade;
      final lastTop = last?.baseTop ?? groundHeight(ground, GameConfig.startX);
      if (lastTop > limit) break;
      final row = _nextRow(last);
      islands.addAll(row);
      _lastMade = row.first;
      if (row.first.end) _openEndPortals(row);
    }
    _gather();
  }

  /// The first island of the row made last, which the next one is placed
  /// from.
  Island? _lastMade;

  /// Whether the last row of this world's road is made, under its portals.
  bool _roadEnds = false;

  /// Rows of islands made in this round.
  int _rows = 0;

  /// The next row of the road: an island on every side of the ring. The
  /// first one hangs right over the last; the others have their own heights
  /// and stand a little out of line.
  List<Island> _nextRow(Island? previous) {
    _worldIslands += 1;
    // A chase has no end to its road: its portal opens when it is won.
    final end = _hasRoads && !_world.plays && _worldIslands >= roadLength;
    final hard = (_rows / GameConfig.difficultyIslands).clamp(0.0, 1.0);
    _rows += 1;
    double lerp(double a, double b) => a + (b - a) * hard;
    final widths = [
      for (var side = 0; side < GameConfig.ringSides; side++)
        math.max(
          lerp(GameConfig.islandHalfWidthMax, GameConfig.islandHalfWidthMin) *
              tuning[TuningKnob.islandSize] *
              (0.88 + _random.nextDouble() * 0.24),
          // The last island of a road is a wide, safe place to jump from.
          end ? 1.2 : 0.0,
        ),
    ];
    final gapMin = lerp(
      GameConfig.islandGapEasyMin,
      GameConfig.islandGapHardMin,
    );
    final gapMax = lerp(
      GameConfig.islandGapEasyMax,
      GameConfig.islandGapHardMax,
    );
    // The throw that has to reach this row is made from the one below, and by
    // the rules of the realm that one is in.
    final from = _realmAt(_worldIslands - 1)?.rules ?? _rules;
    final gap =
        (gapMin + _random.nextDouble() * (gapMax - gapMin)) *
        from.reachScale *
        from.gapScale *
        tuning[TuningKnob.gap];
    final fromX = previous?.baseX ?? GameConfig.startX;
    final fromTop =
        previous?.baseTop ?? groundHeight(ground, GameConfig.startX);
    // Floating islands keep room to float in.
    final drift = _rules.drifts
        ? GameConfig.driftX
        : _rules.sweeps || _rules.dice
        ? GameConfig.sweepX
        : 0.0;
    // Wherever the ball stops on an island, it must be able to rise past the
    // side of the next one, not straight into its rock: no island overlaps
    // one of the row below, neither the one it follows nor the neighbour.
    const apart = GameConfig.ringWidth / GameConfig.ringSides;
    final below = previous == null
        ? 0.0
        : islands
              .where((island) => island.road == previous.road)
              .fold(previous.halfWidth, (w, i) => math.max(w, i.halfWidth));
    // The neighbours may stand out of line themselves.
    final askew = previous == null
        ? 0.0
        : islands
              .where((island) => island.road == previous.road)
              .map((i) => (i.baseX - previous.baseX + apart / 2) % apart)
              .fold(0.0, (most, x) => math.max(most, (x - apart / 2).abs()));
    final clear = math.min(
      apart / 2,
      math.max(
        GameConfig.islandShiftMin,
        widths.reduce(math.max) + below + ballRadius + 0.3 + 2 * drift + askew,
      ),
    );
    final most = math.max(
      clear,
      math.min(apart - clear, GameConfig.islandShiftMax),
    );
    final shift = clear + _random.nextDouble() * (most - clear);
    // How far an island may stand out of line, for the same reason.
    final play =
        math.min(shift - clear, apart - clear - shift).clamp(0.0, 1.4) / 2;
    // The first island floats over the low ground right of the start, clear
    // of the tall trees on the hill.
    final way = previous == null || _random.nextBool() ? 1 : -1;
    var x = fromX + way * shift;
    var top = fromTop + gap;
    if (previous == null && _hasCave && caveStart) {
      // Out of the cave the ball stands on the low ground at the right: the
      // first island floats over the middle of the hill, low enough and far
      // enough from there that a throw comes down on it from above.
      x = 4.3 + _random.nextDouble() * 0.8;
      top = fromTop + 2.3 + _random.nextDouble() * 0.3;
    }
    final crackedShare =
        (GameConfig.crackedShareMin +
            (GameConfig.crackedShareMax - GameConfig.crackedShareMin) * hard) *
        tuning[TuningKnob.cracked];
    double either(double most) => (_random.nextDouble() * 2 - 1) * most;
    return [
      for (final (side, halfWidth) in widths.indexed)
        Island(
            id: _islandCount += 1,
            x: x + side * apart + (side == 0 ? 0 : either(play)),
            top: top + (side == 0 ? 0 : either(GameConfig.ringRise)),
            halfWidth: halfWidth,
            seed: _freshSeed(),
            cracked:
                _random.nextDouble() < crackedShare &&
                !end &&
                // Where rows turn, one waits for an island to come by.
                !(_realmAt(_worldIslands)?.rules ?? _rules).turns &&
                _worldIslands > 2,
            end: end,
          )
          ..motionStart = _simulationTime - _heldBack
          ..road = _worldIslands
          ..realm = _realmAt(_worldIslands),
    ];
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

  /// The portals on to other worlds, one above each island at the end of the
  /// road: which way the ball goes round says where it goes on.
  void _openEndPortals(List<Island> row) {
    _roadEnds = true;
    _portals.clear();
    final leads = _randomWorlds(row.length);
    for (final (side, island) in row.indexed) {
      _portalCount += 1;
      _portals.add(
        Portal(
          id: _portalCount,
          destination: leads[side],
          x: island.x,
          y: island.top + GameConfig.endPortalRise,
          spawnTime: _simulationTime,
        ),
      );
    }
  }

  /// The nearest island of the next row up.
  Island? get nextIsland {
    if (_world.wide) return null;
    final road = standing?.road ?? 0;
    final top = standingTop;
    Island? best;
    for (final island in islands) {
      if (island.top <= top + GameConfig.collisionEpsilon ||
          island.road <= road) {
        continue;
      }
      if (best == null ||
          island.road < best.road ||
          island.road == best.road &&
              (island.x - _launchOrigin.x).abs() <
                  (best.x - _launchOrigin.x).abs()) {
        best = island;
      }
    }
    return best;
  }

  // ── round control ───────────────────────────────────────────────────────

  /// A new round, from the foot of the hill in [world]: a player who lost in
  /// another world tries again there.
  /// Where there are realms it may start from [realm].
  void reset({WorldId world = WorldId.home, Realm? realm}) {
    _state = GameState.idle;
    _dropAim();
    _airThrows = 0;
    _match = null;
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
    _portals.clear();
    _strayPortal = null;
    _warpPortal = null;
    _warpSwitched = false;
    worldVisits = 0;
    roundSeed = seed ?? _seeds.nextInt(1 << 31);
    _lastRules = null;
    // A round of chaos starts with the plain rules of home.
    if (mode == GameMode.chaos && world.isHome) {
      _world = world;
      _rulesOf = world;
      _rules = world.rules;
      _realm = null;
      _diceRule = null;
    } else {
      _setWorld(world, realm);
    }
    _warpFrom = world;
    _toured
      ..clear()
      ..add(world);
    _finished = false;
    _timeLeft = mode == GameMode.sprint ? _sprintTime : null;
    _clockRuns = false;
    tuned = !tuning.plain;
    _chargedAt = _simulationTime;
    _lunarThrows = 0;
    _lunarThrown = false;
    powerTime = double.negativeInfinity;
    rewindSince = double.negativeInfinity;
    _heldBack = 0;
    _hopping = false;
    _rollSpeed = 0;
    _lavaTop = _rules.risingLava ? -GameConfig.lavaLag : null;
    _lavaSince = _simulationTime;
    _match = null;
    _lastMade = null;
    _rows = 0;
    _startRound();
    if (world.wide) {
      _enterArena();
      ball.position = _launchOrigin;
      if (world.plays && matchesEnabled) _startMatch();
    }
  }

  // ── portals ─────────────────────────────────────────────────────────────

  /// Spans of x where a portal hangs clear of the hop from the ball to the
  /// next island: beyond that island or behind the ball. Empty when the hop
  /// crosses the whole screen.
  List<(double, double)> _clearPortalSpans() {
    final nextX = nextIsland?.x ?? _launchOrigin.x;
    final (edge, end) = _portalReach;
    final fromX = _launchOrigin.x;
    final clear = GameConfig.portalRadius + ballRadius;
    return [
      (
        math.max(
          nextX + GameConfig.portalSideGap,
          math.max(fromX, nextX) + clear,
        ),
        end,
      ),
      (
        edge,
        math.min(
          nextX - GameConfig.portalSideGap,
          math.min(fromX, nextX) - clear,
        ),
      ),
    ].where((span) => span.$2 - span.$1 >= 0.5).toList();
  }

  static const _portalEdge = GameConfig.portalRadius + 0.3;

  /// From where to where a portal may open and be on the screen.
  (double, double) get _portalReach {
    const half = GameConfig.worldWidth / 2 - _portalEdge;
    return (_launchOrigin.x - half, _launchOrigin.x + half);
  }

  /// Opens a portal now, wherever the road is: in the air beside the next
  /// island, off the path of a plain hop so that it takes a deliberate jump.
  /// It leads to [destination], or to a random world. For tests and
  /// debugging, so it always finds a place.
  Portal openPortal({WorldId? destination}) {
    final target = destination ?? _randomWorld();
    _portalCount += 1;
    if (_world.wide) {
      return _onlyPortal(
        Portal(
          id: _portalCount,
          destination: target,
          x: GameConfig.arenaWidth / 2,
          y: GameConfig.arenaPortalY,
          spawnTime: _simulationTime,
        ),
      );
    }
    final random = math.Random(_portalCount * 977 + roundSeed);
    final next = nextIsland;
    final nextX = next?.x ?? _launchOrigin.x;
    final rise = (next?.top ?? standingTop + 3) - standingTop;
    var spans = _clearPortalSpans();
    if (spans.isEmpty) {
      // No room off the path: the roomier side of the next island.
      final (edge, right) = _portalReach;
      spans = [
        nextX < _launchOrigin.x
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
    return _onlyPortal(
      Portal(
        id: _portalCount,
        destination: target,
        x: minX + random.nextDouble() * (maxX - minX),
        y: y,
        spawnTime: _simulationTime,
      ),
    );
  }

  Portal _onlyPortal(Portal portal) {
    _portals
      ..clear()
      ..add(portal);
    return portal;
  }

  /// Where [count] portals lead, all to different worlds as far as there are
  /// enough; the first where [_randomWorld] says.
  List<WorldId> _randomWorlds(int count) {
    final leads = [_randomWorld()];
    for (var salt = 1; leads.length < count; salt++) {
      final world = _randomWorld(salt * 101);
      if (salt > 60 || !leads.contains(world)) leads.add(world);
    }
    return leads;
  }

  /// Where the next portal leads: any world but this one and the one the
  /// ball came from. The same for a round and its save.
  WorldId _randomWorld([int salt = 0]) {
    // A tour goes on to where it has not been, and home when it has been
    // everywhere.
    final fresh = mode == GameMode.tour
        ? mode.worlds.where((world) => !_toured.contains(world)).toList()
        : null;
    if (fresh != null && fresh.isEmpty) return WorldId.home;
    if (mode == GameMode.single) return singleWorld;
    final worlds =
        fresh ??
        [
          for (final world in mode.worlds)
            if (world != _world && world != _warpFrom) world,
        ];
    final random = math.Random(hash(roundSeed + worldVisits * 7717 + salt));
    return worlds[random.nextInt(worlds.length)];
  }

  /// After a landing on a new island, now and then opens a stray portal.
  void _maybeStrayPortal(Island island) {
    if (!_hasRoads || island.end || _strayPortal != null) return;
    final random = math.Random(hash(roundSeed + island.id * 3571));
    if (random.nextDouble() >=
        strayPortalChance * tuning[TuningKnob.strayPortals]) {
      return;
    }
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
      if (islands.any(
        (island) =>
            (at.x - island.x).abs() < island.halfWidth + radius &&
            at.y > island.top - 1.6 - radius &&
            at.y < island.top + radius,
      )) {
        continue;
      }
      if (at.y < groundAt(at.x) + radius) continue;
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
    for (final portal in [..._portals]) {
      _tryPortal(portal, previous);
    }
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
    if (portal != _strayPortal) {
      lastPassed = _world;
      worldsPassed += 1;
    }
    _warpPortal = portal;
    _warpFrom = _world;
    _warpStart = _simulationTime;
    _warpBallStart = closest;
    _warpSwitched = false;
    _portals.clear();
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
      _remember();
      if (mode == GameMode.tour &&
          _world.isHome &&
          mode.worlds.every(_toured.contains)) {
        _finished = true;
        _state = GameState.gameOver;
      }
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
        if (!rest.isFinite) {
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
    _settle();
    for (final island in islands) {
      island.sunk = 0;
    }
    worldVisits += 1;
    _setWorld(world);
    for (final island in islands) {
      island.realm = _realm;
    }
    if (!_toured.contains(world)) _toured.add(world);
    if (_timeLeft case final left?) {
      _timeLeft = math.min(_sprintTime, left + GameConfig.sprintPortal);
    }
    _worldIslands = 0;
    _worldSince = _simulationTime;
    _restSince = _simulationTime;
    _lavaTop = _rules.risingLava ? cameraBottom - GameConfig.lavaLag : null;
    _lavaSince = _simulationTime;
    _match = null;
    _roadEnds = false;
    _portals.clear();
    if (_world.wide) {
      _enterArena();
      if (_world.plays && matchesEnabled) _startMatch();
      return;
    }
    if (_warpFrom.wide) {
      // Out of the arena the climb starts again from the foot of the hill.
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
      _launchOrigin = Vec2(x, groundRest(ground, groundX(x), ballRadius));
    }
    // So do its neighbours. From the ground they are all ahead.
    islands.removeWhere(
      (island) =>
          from == null || island != from && island.baseTop > from.baseTop - 1.5,
    );
    for (final island in islands) {
      island.road = 0;
    }
    _lastMade = from;
    _spawnIslands();
  }

  /// The arena: a fixed screen with the pitch at the bottom and the ball
  /// on the centre spot.
  void _enterArena() {
    islands.clear();
    debris.clear();
    _lastMade = null;
    standing = null;
    cameraBottom = 0;
    _airThrows = 0;
    _launchOrigin = const Vec2(
      GameConfig.arenaWidth / 2,
      GameConfig.arenaGround + GameConfig.arenaBallRadius,
    );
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
      'v': 2,
      'seed': roundSeed,
      'world': _world.name,
      'mode': mode.name,
      'single': singleWorld.name,
      'rules': _rulesOf.name,
      'realm': _realm?.name,
      'firstRealm': _firstRealm.name,
      'timeLeft': _timeLeft,
      'toured': [for (final world in _toured) world.name],
      'worldVisits': worldVisits,
      'worldIslands': _worldIslands,
      'islandCount': _islandCount,
      'score': scoring.total,
      'streak': scoring.perfectStreak,
      'charge': math.max(0, _chargedAt - _simulationTime),
      'lunar': _lunarNext,
      'tuned': tuned,
      'landings': landings,
      'touchdowns': touchdowns,
      'misses': misses,
      'standing': standing?.id,
      'ballX': rest.x,
      'ballY': rest.y,
      'camera': _cameraTo,
      'lava': _lavaTop == null ? null : _lavaTop! - _cameraTo,
      'match': switch (_match) {
        final match? when !match.over => [
          match.homePoints,
          match.awayPoints,
          match.played,
        ],
        // Won already: only the portal is left.
        _ => null,
      },
      'rows': _rows,
      'portals': [
        for (final portal in _portals)
          [portal.destination.name, portal.x, portal.y],
      ],
      'last': _lastMade?.id,
      'islands': [
        for (final island in islands)
          [
            island.id,
            island.baseX,
            island.baseTop - island.sunk,
            island.halfWidth,
            island.seed,
            island.cracked ? 1 : 0,
            island.visited ? 1 : 0,
            island.end ? 1 : 0,
            island.road,
            island.paint?.x,
            island.paint?.y,
          ],
      ],
    };
  }

  /// Carries on a round saved by [snapshot]. Returns false, leaving a fresh
  /// round, if the save cannot be read.
  bool restore(Map<String, Object?> save) {
    try {
      if (save['v'] != 2) return false;
      // Rounds saved before there were modes are journeys.
      mode = GameMode.values.byName(save['mode'] as String? ?? 'journey');
      singleWorld = WorldId.values.byName(save['single'] as String? ?? 'home');
      reset();
      roundSeed = save['seed']! as int;
      _world = WorldId.values.byName(save['world']! as String);
      _rulesOf = switch (save['rules']) {
        final String of => WorldId.values.byName(of),
        _ => _world,
      };
      _lastRules = _rulesOf;
      _rules = _rulesOf.rules;
      if (mode == GameMode.flood && !_world.wide) _rules = _rules.withLava();
      // A climb saved before there were realms ends in the city as it began.
      _realm = null;
      if (save['realm'] case final String realm) {
        _firstRealm = Realm.values.byName(save['firstRealm']! as String);
        _setRealm(Realm.values.byName(realm));
      }
      if (mode == GameMode.sprint) {
        _timeLeft = (save['timeLeft']! as num).toDouble();
        _clockRuns = _timeLeft! < _sprintTime;
      }
      if (save['toured'] case final List<Object?> names) {
        _toured
          ..clear()
          ..addAll(names.map((name) => WorldId.values.byName(name! as String)));
      }
      worldVisits = save['worldVisits']! as int;
      _worldIslands = save['worldIslands']! as int;
      _islandCount = save['islandCount']! as int;
      _rows = save['rows']! as int;
      // New islands ahead are drawn from a fresh stream for this point.
      _random = math.Random(roundSeed ^ (_islandCount * 7919));
      scoring.total = save['score']! as int;
      scoring.perfectStreak = save['streak']! as int;
      // Rounds saved before balls had powers have none of these.
      _chargedAt =
          _simulationTime + ((save['charge'] as num?)?.toDouble() ?? 0);
      _lunarThrows = save['lunar'] as int? ?? 0;
      tuned = tuned || save['tuned'] == true;
      landings = save['landings']! as int;
      touchdowns = save['touchdowns']! as int;
      misses = save['misses']! as int;
      void readPortals() {
        for (final row in save['portals']! as List) {
          final [name as String, x as num, y as num] = row as List;
          _portalCount += 1;
          _portals.add(
            Portal(
              id: _portalCount,
              destination: WorldId.values.byName(name),
              x: x.toDouble(),
              y: y.toDouble(),
              spawnTime: _simulationTime,
            ),
          );
        }
      }

      if (_world.wide) {
        // The arena has no road to go back to: the ball starts from the
        // centre spot, with the match as it stood.
        _enterArena();
        ball.position = _launchOrigin;
        _worldSince = _simulationTime;
        if (_world.plays && matchesEnabled) {
          if (save['match'] case [
            final int home,
            final int away,
            final num played,
          ]) {
            _startMatch(home: home, away: away, played: played.toDouble());
          } else if (!save.containsKey('match')) {
            // Saved before there were matches.
            _startMatch();
          } else if (portalsEnabled) {
            readPortals();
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
              ..paint = _paintOf(fields)
              ..road = fields[8] as int
              ..realm = _realmAt(fields[8] as int);
        island.motionStart = _simulationTime - _heldBack;
        islands.add(island);
      }
      Island? byId(Object? id) =>
          id == null ? null : islands.where((i) => i.id == id).firstOrNull;
      standing = byId(save['standing']);
      _lastMade = byId(save['last']) ?? (islands.isEmpty ? null : islands.last);
      _roadEnds = islands.any((island) => island.end);
      readPortals();
      final x = (save['ballX']! as num).toDouble();
      final y = (save['ballY']! as num).toDouble();
      _launchOrigin = Vec2(x, standing == null ? y : standing!.top + 0.4);
      if (_nextDice(standing) case final rule?) _setDice(rule);
      if (standing == null) {
        _launchOrigin = Vec2(
          x,
          groundRest(_floorAt(Vec2(x, y)), groundX(x), ballRadius),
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
      _lavaTop = _rules.risingLava
          ? _cameraTo + (lava?.toDouble() ?? -GameConfig.lavaLag)
          : null;
      _lavaSince = _simulationTime;
      _state = GameState.idle;
      _remember();
      _startRollingIfLoose();
      _spawnIslands();
      return true;
    } catch (_) {
      reset();
      return false;
    }
  }
}
