import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../config/game_config.dart';
import '../game_core/game_session.dart';
import '../data/customization_catalog.dart';
import 'art/stadium_sky.dart';
import 'stadium_picture.dart';
import 'art/fire_sky.dart';
import 'art/ice_sky.dart';
import 'art/island_pixels.dart';
import 'art/island_sprites.dart';
import 'art/castaway.dart';
import 'art/moon_art.dart';
import 'art/moon_around.dart';
import 'art/myth_ground.dart';
import 'art/myth_looks.dart';
import 'art/myth_skies.dart';
import 'art/moon_ground.dart';
import 'art/sky_pixels.dart';
import 'art/spark_portal.dart';
import 'art/world_skies.dart';

import 'world_art.dart';

class HoopFlickGame extends FlameGame {
  HoopFlickGame({
    this.debugInput = GameConfig.debugInput,
    this.transparentBackground = false,
  });

  final bool transparentBackground;
  String selectedBallId = 'classic';
  bool trackClock = false;
  int _lastClockSecond = -1;
  bool darkBackground = false;

  /// Whether Pixel Lands shows its painted sky; off when the player picked
  /// another backdrop, which then shows through behind the hill and islands.
  bool skyBackdrop = true;
  bool _menuPaused = false;

  void setMenuPaused(bool value) {
    _menuPaused = value;
    if (value) {
      core.cancelAim();
      activePointer = null;
      _preview = const [];
      pauseEngine();
    } else {
      resumeEngine();
    }
  }

  /// How far the player has turned the world and looked up while looking
  /// round it, in art pixels; null while playing.
  double? _lookTurn;
  double _lookUp = 0;
  double _lookSpeed = 0;
  double _lookTime = 0;
  bool _lookHeld = false;

  /// Whether the player is looking round the world. The round stands still
  /// meanwhile, and only the scenery is shown.
  bool get looking => _lookTurn != null;

  /// Whether the ball is in a world that is painted all the way round.
  bool get canLookAround => switch (_skyNow) {
    _ when core.wide => false,
    StadiumSky(:final picture) => picture != null,
    final MythSky sky => sky.ring != null && sky.art != null,
    null => core.world.isHome && _backdrop?.ringSky != null,
    _ => false,
  };

  void startLooking() {
    if (looking || !canLookAround) return;
    _lookTurn = core.world.isHome ? (_viewLeft * _ppu).roundToDouble() : _turn;
    _lookUp = 0;
    _lookSpeed = 0;
    resumeEngine();
  }

  void stopLooking() {
    if (!looking) return;
    _lookTurn = null;
    if (_menuPaused) pauseEngine();
  }

  /// The view follows the finger: [dx] and [dy] in screen pixels.
  void dragLook(double dx, double dy) {
    final turn = _lookTurn;
    if (turn == null) return;
    _lookHeld = true;
    _lookSpeed = 0;
    _lookTurn = turn - dx / _pixel;
    _lookUp = (_lookUp + dy / _pixel * 4).clamp(0.0, 1400.0);
  }

  /// Lets go of the view; it turns on by itself and slows down. [speed] is
  /// that of the finger, in screen pixels a second.
  void releaseLook(double speed) {
    _lookHeld = false;
    _lookSpeed = (-speed / _pixel).clamp(-900.0, 900.0);
  }

  void _updateLook(double dt) {
    _lookTime += dt;
    if (_lookHeld) return;
    _lookTurn = _lookTurn! + _lookSpeed * dt;
    _lookSpeed *= math.exp(-2.2 * dt);
  }

  /// Art pixels the camera has climbed since the ball came to this world.
  double get _climb =>
      math.max(0.0, core.cameraBottom - _arrivalCamera) *
      GameConfig.islandPixelsPerUnit;

  /// The left edge of the screen in the world, which goes all the way round:
  /// the view follows the ball to either side.
  double _view = 0;

  /// Where the view was when the ball came to this world or realm: its best
  /// side is seen from there.
  double _viewFrom = 0;

  /// How far the view turns ahead of a throw while the player aims.
  double _lead = 0;

  static const _half = GameConfig.worldWidth / 2;

  /// A whole number of art pixels, so that everything moves as one.
  double get _viewLeft =>
      core.ringed ? (_view * _ppu).roundToDouble() / _ppu : 0;
  static const _ppu = GameConfig.islandPixelsPerUnit;

  /// Where the left side of the screen is in the world now.
  @visibleForTesting
  double get viewLeft => _viewLeft;

  void _followBall(double dt) {
    if (!core.ringed) return;
    final aiming = core.state == GameState.aiming;
    final flung = aiming ? core.throwOf(core.drag).x / core.maxLaunchSpeed : 0;
    _lead += (flung * 4.2 - _lead) * (1 - math.exp(-6 * dt));
    final to = core.ball.position.x + _lead - _half;
    _view += (to - _view) * (1 - math.exp(-9 * dt));
    // A fast ball never gets away.
    _view = _view.clamp(
      core.ball.position.x - _half * 1.75,
      core.ball.position.x - _half * 0.25,
    );
  }

  /// Puts the view on the ball at once.
  void _centreView() {
    _lead = 0;
    _view = core.ball.position.x - _half;
    _viewFrom = _view;
  }

  /// The scenery stands still behind the islands: it turns as far as they
  /// do, once round in [GameConfig.ringWidth] units.
  double get _turn => ((_viewLeft - _viewFrom) * _ppu).roundToDouble();

  /// Art pixels the camera has climbed since the ball came to this realm.
  double get _realmClimb =>
      math.max(0.0, core.cameraBottom - _realmCamera) *
      GameConfig.islandPixelsPerUnit;

  /// How far the view is turned now, in art pixels.
  double get viewTurn => _lookTurn ?? _turn;

  /// A new round, in [world].
  void restart({WorldId world = WorldId.home, Realm? realm}) {
    core.reset(world: world, realm: realm);
    _centreView();
    _portalSeen.clear();
    _followWorld();
    _arrivalCamera = core.cameraBottom;
    _arrivalTime = core.simulationTime;
    _shownRealm = core.realm;
    _realmLeft = null;
    _realmCamera = core.cameraBottom;
    _plantFlag();
    _ballRotation = 0;
    activePointer = null;
    _preview = const [];
    changes.value++;
  }

  final bool debugInput;
  late final core = GameSession(caveStart: true);
  final changes = ValueNotifier<int>(0);
  final pointerEvents = <String>[];
  int? activePointer;
  List<Vec2> _preview = const [];
  GameState _lastState = GameState.idle;
  int? _lastPortal;
  int? _lastStray;
  int _lastTouchdowns = 0;
  final _ballSheets = <String, Image>{};

  /// The red ball that any ball turns into in the Wizard Stadium.
  Image? _arenaBall;
  final _wingSheets = <String, Image>{};
  final _portalMarks = <WorldId, Image>{};
  WorldPicture? _backdrop;
  final _iceSky = IceSky();
  final _moonSky = MoonSky();
  late final _moonAround = MoonAround(_moonSky);
  final _fireSky = FireSky();

  /// The skies of the worlds of myth, made when first seen.
  final _mythSkies = <WorldId, MythSky>{};
  final _realmSkies = <Realm, MythSky>{};
  MythArt? _mythArt;
  StadiumPicture? _arena;
  final _stadiumSky = StadiumSky();
  final _lava = LavaLayer();
  bool _lastLavaWarning = false;
  bool _lastRolling = false;
  bool _lastFrost = false;
  bool _lastCrumble = false;
  bool _lastEruption = false;
  int? _lastPoints;
  bool _lastEnding = false;
  Realm? _lastRealm;

  /// The picture of the ground begins at this column of the world, out of
  /// sight of where a round starts, and is this much wider than the ring.
  static const _groundFrom = 540;
  static const _groundJoin = 40;
  Image? _groundImage;
  var _groundRoom = 0;

  /// The castaway of the Moon, dancing, on the hill.
  final _castaway = <Image>[];
  String? _groundKey;

  /// The world drawn last frame, and where the camera was when the ball
  /// arrived there: far layers sink away from that height.
  WorldId _shownWorld = WorldId.home;
  bool _shownWide = false;
  double _arrivalCamera = 0;
  double _arrivalTime = 0;
  final _islandSprites = <String, IslandSprite>{};

  /// Where each island's grass line was drawn this frame, in screen pixels.
  final _surfaces = <int, double>{};
  double _ballRotation = 0;

  final _dot = Paint()..isAntiAlias = false;
  final _sprite = Paint()..filterQuality = FilterQuality.none;
  final _pixelArt = Paint()..filterQuality = FilterQuality.none;

  double get worldHeight =>
      hasLayout && size.x > 0 && size.y > 0 ? size.y / unit : 0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // The painted sky loads in the background; until then the backdrop
    // behind the game shows.
    unawaited(loadBackdrops());
    await Future.wait([
      for (final style in ballStyles) ...[
        _load(style.sheet).then((image) => _ballSheets[style.id] = image),
        if (style.winged)
          _load(style.wings).then((image) => _wingSheets[style.id] = image),
      ],
      for (final world in WorldId.values) ...[
        _load('assets/images/portals/${world.name}_mark.png')
            .then((image) => _portalMarks[world] = image),
      ],
      _load('assets/images/pixel_balls/arena.png')
          .then((image) => _arenaBall = image),
      _load('assets/images/earth.png').then((image) => _moonSky.earth = image),
      _load('assets/images/other_earth.png')
          .then((image) => _moonSky.otherEarth = image),
      _load('assets/images/impact.png')
          .then((image) => _moonSky.impact = image),
      _load('assets/images/shards.png')
          .then((image) => _moonSky.shards = image),
      MythArt.load(_load).then((art) => _mythArt = art),
      StadiumPicture.load(_load).then((picture) => _arena = picture),
    ]);
  }

  static Future<Image> _load(String asset) async {
    final data = await rootBundle.load(asset);
    final codec = await instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  /// How many generated islands are cached as GPU sprites right now.
  @visibleForTesting
  int get islandSpriteCount => _islandSprites.length;

  /// The painted picture of Pixel Lands, once it has loaded.
  @visibleForTesting
  WorldPicture? get backdrop => _backdrop;

  Future<void> loadBackdrops() async {
    if (_backdrop != null) return;
    try {
      final picture = await loadWorldPicture('assets/worlds/home.jpg');
      if (_disposed) {
        picture.dispose();
      } else {
        _backdrop = picture;
      }
    } catch (_) {
      // No picture: the backdrop behind the game shows.
    }
  }

  bool _disposed = false;

  void pointerDown(int pointer, Vec2 position) {
    var accepted = false;
    if (activePointer == null && !paused && isLoaded && !turning) {
      if (core.state == GameState.gameOver) {
        final previousCamera = core.cameraBottom;
        // Lost on a journey, the ball tries again in the same world.
        restart(world: core.retryWorld, realm: core.retryRealm);
        // The Listener converted this point before resetting the camera.
        position = Vec2(position.x, position.y - previousCamera);
      }
      accepted = core.beginAim(position);
      if (accepted) activePointer = pointer;
    }
    _notePointer('down', pointer, position, accepted);
  }

  void pointerMove(int pointer, Vec2 position) {
    final accepted = pointer == activePointer && !paused;
    if (accepted) core.moveAim(position);
    _notePointer('move', pointer, position, accepted);
  }

  void pointerUp(int pointer, Vec2 position) {
    final accepted = pointer == activePointer && !paused;
    if (accepted) {
      core.releaseAim(position);
      activePointer = null;
    }
    _notePointer('up', pointer, position, accepted);
  }

  void pointerCancel(int pointer, Vec2 position) {
    final accepted = pointer == activePointer;
    if (accepted) {
      core.cancelAim();
      activePointer = null;
    }
    _notePointer('cancel', pointer, position, accepted);
  }

  void _notePointer(String kind, int pointer, Vec2 position, bool accepted) {
    if (debugInput) {
      pointerEvents.add(
        '$kind #$pointer (${position.x.toStringAsFixed(2)}, '
        '${position.y.toStringAsFixed(2)})${accepted ? '' : ' ignored'}',
      );
      if (pointerEvents.length > GameConfig.debugEventLimit) {
        pointerEvents.removeAt(0);
      }
    }
    _preview = core.state == GameState.aiming
        ? core.previewTrajectory()
        : const [];
    changes.value++;
  }

  @override
  void onGameResize(Vector2 size) {
    final previousHeight = worldHeight;
    super.onGameResize(size);
    core.resize(worldHeight);
    _plantFlag();
    if (previousHeight != worldHeight) {
      activePointer = null;
      _preview = const [];
    }
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      core.cancelAim();
      activePointer = null;
      _preview = const [];
    }
    super.lifecycleStateChange(state);
    if (_menuPaused) pauseEngine();
  }

  /// How long the round waits for the phone to turn for the match in the
  /// Wizard Stadium and after it; a screen that cannot turn plays on as it
  /// is after that.
  static const turnWait = 1.0;
  double _turnLeft = 0;

  /// The realm on the screen, the one the ball has just
  /// left, and where the camera was as it did.
  Realm? _shownRealm;
  Realm? _realmLeft;
  double _realmCamera = 0;

  /// How far the ball had climbed in the realm it has left.
  double _leftClimb = 0;

  /// How long one realm takes to give way to the next.
  static const realmChange = 1.6;

  /// How long the name of a realm is seen.
  static const realmTitle = 2.6;

  /// The realm to name on the screen, just after the ball got there.
  Realm? get newRealm =>
      core.simulationTime - core.realmSince < realmTitle ? core.realm : null;

  /// What the dice have just brought, to name on the screen.
  DiceRule? get newDice =>
      core.simulationTime - core.diceSince < realmTitle ? core.diceRule : null;

  void _followRealm() {
    if (core.realm == _shownRealm) return;
    // Out of a portal there is nothing to climb out of.
    _realmLeft = core.world == _shownWorld ? _shownRealm : null;
    _leftClimb = _realmClimb;
    _realmCamera = core.cameraBottom;
    _shownRealm = core.realm;
  }

  /// Whether the screen is turning on its side or back: the round waits,
  /// covered up.
  bool get turning => _turnLeft > 0 && core.wide != (size.x > size.y);

  /// Notices that the ball is in another world, whose size may differ.
  void _followWorld() {
    _followRealm();
    if (core.world == _shownWorld && core.wide == _shownWide) return;
    _centreView();
    if (core.wide != _shownWide) _turnLeft = turnWait;
    _shownWide = core.wide;
    _shownWorld = core.world;
    core.resize(worldHeight);
    _arrivalCamera = core.cameraBottom;
    _arrivalTime = core.simulationTime;
    _plantFlag();
  }

  /// The flag on the starting hill of the Moon, and where it stands: its
  /// column in art pixels, or null when the hill is out of sight.
  Image? _hillFlag;
  int? _hillFlagX;

  /// The hill the rounds start on is in view.
  double get _hillTop =>
      core.ground.fold(0.0, (top, point) => math.max(top, point.y));

  /// Finds the flag of the Moon a place on the starting hill, while that is
  /// in view, where no island hides it as the ball arrives. There is another
  /// among the craters: see [MoonAround].
  void _plantFlag() {
    _hillFlagX = null;
    if (core.world != WorldId.moon || !hasLayout || size.x <= 0) return;
    if (core.cameraBottom >= _hillTop - 0.5) return;
    const ppu = GameConfig.islandPixelsPerUnit;
    final height = (size.y / _pixel).ceil();
    double down(double y) => height - (y - core.cameraBottom) * ppu;
    final rocks = [
      for (final island in core.islands)
        Rect.fromLTRB(
          (island.baseX - island.halfWidth * 1.25 - GameConfig.driftX) * ppu,
          down(island.baseTop + GameConfig.driftY),
          (island.baseX + island.halfWidth * 1.25 + GameConfig.driftX) * ppu,
          down(
            island.baseTop -
                core.bodyOf(island, core.world).depth -
                GameConfig.driftY,
          ),
        ),
    ];
    _hillFlag ??= rasterizePixels(kazakhFlag());
    // Not behind the ball either.
    final ball = core.launchOrigin;
    rocks.add(
      Rect.fromCircle(
        center: Offset(ball.x * ppu, down(ball.y)),
        radius: (core.ballRadius + 0.1) * ppu,
      ),
    );
    _hillFlagX = clearFlagSpot(
      from: 3,
      to: (4.6 * ppu).round() - kazakhFlagWidth,
      near: (1.6 * ppu).round(),
      topAt: (x) =>
          (down(_hillAt(x)) - _hillFlag!.height ~/ kazakhFlagScale + 3).round(),
      rocks: rocks,
    );
  }

  /// The cloth of the Moon's flag in screen pixels, wherever it stands.
  @visibleForTesting
  Rect? get flagCloth {
    final pixel = _pixel;
    final x = _hillFlagX;
    if (core.world != WorldId.moon || x == null) return null;
    final top =
        (_screenY(_hillAt(x)) / pixel).round() -
        _hillFlag!.height ~/ kazakhFlagScale +
        3;
    return Rect.fromLTWH(
      _column(x) * pixel,
      top * pixel,
      kazakhFlagWidth * pixel,
      kazakhFlagCloth * pixel,
    );
  }

  /// Where column [x] of the ground is on the screen, in art pixels: the
  /// nearest of its places round the ring.
  double _column(int x) {
    const ring = GameConfig.ringWidth * _ppu;
    final at = x - _viewLeft * _ppu;
    return (at + ring / 4) % ring - ring / 4;
  }

  /// Height of the hill under a pole at art column [x].
  double _hillAt(int x) =>
      core.groundAt((x + 1) / GameConfig.islandPixelsPerUnit);

  @override
  void update(double dt) {
    super.update(dt);
    if (looking) {
      _updateLook(dt);
      return;
    }
    if (turning) {
      _turnLeft -= dt;
      if (!turning) changes.value++;
      return;
    }
    _turnLeft = 0;
    core.update(dt);
    if (core.airborne) {
      _ballRotation += core.ball.velocity.x * GameConfig.ballSpin * dt;
    } else if (core.state == GameState.warping &&
        core.warpProgress < GameConfig.warpSwitch) {
      _ballRotation += 14 * dt;
    } else if (core.rolling) {
      // Rolling, it turns as far as it travels.
      _ballRotation += core.rollSpeed / core.ballRadius * dt;
    }
    // The throw starts wherever a rolling ball has got to, and grows to
    // full strength once it stops.
    _preview = core.state == GameState.aiming
        ? core.previewTrajectory()
        : const [];
    _followWorld();
    _followBall(dt);
    // The sky of the world a portal leads to is drawn before the ride.
    if (hasLayout && size.x > 0) {
      for (final portal in core.portals) {
        _skyOf(portal.destination)
            ?.prepare((size.x / _pixel).ceil(), (size.y / _pixel).ceil());
      }
    }
    // Flame calls update(0) during layout; notify the HUD on a frame tick.
    if (dt > 0) {
      if (debugInput ||
          core.state != _lastState ||
          core.state == GameState.warping ||
          core.portal?.id != _lastPortal ||
          core.strayPortal?.id != _lastStray ||
          core.touchdowns != _lastTouchdowns ||
          lavaWarning != _lastLavaWarning ||
          core.rolling != _lastRolling ||
          frostWarning != _lastFrost ||
          crumbleWarning != _lastCrumble ||
          eruptionWarning != _lastEruption ||
          _matchPoints != _lastPoints ||
          matchEnding != _lastEnding ||
          newRealm != _lastRealm ||
          ((trackClock || core.timeLeft != null) &&
              core.simulationTime.floor() != _lastClockSecond)) {
        changes.value++;
      }
      _lastClockSecond = core.simulationTime.floor();
      _lastState = core.state;
      _lastPortal = core.portal?.id;
      _lastStray = core.strayPortal?.id;
      _lastTouchdowns = core.touchdowns;
      _lastLavaWarning = lavaWarning;
      _lastRolling = core.rolling;
      _lastFrost = frostWarning;
      _lastCrumble = crumbleWarning;
      _lastEruption = eruptionWarning;
      _lastPoints = _matchPoints;
      _lastEnding = matchEnding;
      _lastRealm = newRealm;
    }
  }

  @override
  void onDispose() {
    _disposed = true;
    changes.dispose();
    _arenaBall?.dispose();
    for (final image in [..._ballSheets.values, ..._wingSheets.values]) {
      image.dispose();
    }
    for (final image in _portalMarks.values) {
      image.dispose();
    }
    _dropPortalViews();
    _moonSky.earth?.dispose();
    _moonSky.earth = null;
    _moonSky.otherEarth?.dispose();
    _moonSky.otherEarth = null;
    _moonSky.impact?.dispose();
    _moonSky.impact = null;
    _moonSky.shards?.dispose();
    _moonSky.shards = null;
    for (final image in _castaway) {
      image.dispose();
    }
    _castaway.clear();
    _iceSky.dispose();
    _moonAround.dispose();
    _moonSky.dispose();
    _fireSky.dispose();
    for (final sky in _mythSkies.values) {
      sky.dispose();
    }
    _mythSkies.clear();
    _mythArt?.dispose();
    _mythArt = null;
    _shade?.dispose();
    _shade = null;
    _arena?.dispose();
    _arena = null;
    _lava.dispose();
    _groundImage?.dispose();
    _groundImage = null;
    _hillFlag?.dispose();
    _hillFlag = null;
    _backdrop?.dispose();
    for (final sprite in _islandSprites.values) {
      sprite.dispose();
    }
    _islandSprites.clear();
    super.onDispose();
  }

  @override
  Color backgroundColor() => transparentBackground
      ? const Color(0x00000000)
      : const Color(GameConfig.backgroundColor);

  // ── rendering ───────────────────────────────────────────────────────────

  /// Screen pixels per world unit. The arena is shown whole: on a phone
  /// longer than its picture the height sets the scale.
  double get unit {
    final across = size.x / core.worldWidth;
    return core.wide
        ? math.min(across, size.y / GameConfig.arenaHeight)
        : across;
  }

  double get _unit => unit;

  /// Screen pixels left of the world: the arena stands in the middle.
  double get _left => (size.x - core.worldWidth * _unit) / 2;

  /// Screen pixels per art pixel.
  double get _pixel => _unit / GameConfig.islandPixelsPerUnit;

  /// Darkens the hill and the islands over the night backdrop at home.
  Color? get _nightTint => core.world.isHome && darkBackground && !skyBackdrop
      ? const Color(0xFF66718C)
      : null;

  /// How the islands of [world] look.
  static IslandStyle styleOf(WorldId world, [Realm? realm]) =>
      islandStyleOf(world, realm);

  /// The ball is freezing on Ice Peak: the HUD tells the player to hurry.
  bool get frostWarning => core.frost > 0.15;

  /// The island under the ball is crumbling.
  bool get crumbleWarning =>
      core.standing?.crumbleStart != null &&
      (core.state == GameState.idle || core.state == GameState.aiming);

  /// The volcano is erupting and the lava rises faster.
  bool get eruptionWarning =>
      core.eruption != null && core.state != GameState.gameOver;

  /// How long the tracker who caught the winged ball is seen with it before the
  /// game over card comes up.
  static const matchEnd = 1.8;

  /// Whether the match has just been lost.
  bool get matchEnding => switch (core.match) {
    final match? =>
      core.state == GameState.gameOver &&
          match.time - match.phaseSince < matchEnd,
    null => false,
  };

  /// The points of both teams in one number, to tell when they change.
  int? get _matchPoints => switch (core.match) {
    final match? => match.homePoints * 10000 + match.awayPoints,
    null => null,
  };

  /// The lava of the Ember Lands has come up into view.
  bool get lavaWarning =>
      core.lavaTop != null &&
      core.lavaTop! > core.cameraBottom &&
      core.state != GameState.gameOver;

  double _screenX(double x) => _left + (x - _viewLeft) * _unit;
  double _screenY(double y) => size.y - (y - core.cameraBottom) * _unit;

  @override
  void renderTree(Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return super.renderTree(canvas);
    _mythArt?.beginFrame();
    final depth = canvas.getSaveCount();
    try {
      _paintBackdrop(canvas);
      if (looking) return;
      _paintIslands(canvas);
      super.renderTree(canvas);
    } on PictureRasterizationException {
      // A phone short of memory could not make one of the pictures drawn by
      // the game. It would break off every frame from now on, and the islands
      // and the ball with it, so they are all made anew.
      canvas.restoreToCount(depth);
      // Not on every frame, if there is still no room for them.
      final now = DateTime.now();
      if (now.difference(_droppedAt) >= _dropEvery) {
        _droppedAt = now;
        _dropDrawn();
      }
    }
  }

  static const _dropEvery = Duration(milliseconds: 500);
  DateTime _droppedAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// Lets go of every picture the game has drawn for itself; each is made
  /// again when it is next needed.
  void _dropDrawn() {
    for (final sprite in _islandSprites.values) {
      sprite.dispose();
    }
    _islandSprites.clear();
    _dropPortalViews();
    for (final image in _castaway) {
      image.dispose();
    }
    _castaway.clear();
    _groundImage?.dispose();
    _groundImage = null;
    _groundKey = null;
    _hillFlag?.dispose();
    _hillFlag = null;
    _plantFlag();
    _shade?.dispose();
    _shade = null;
    _lava.dispose();
    _moonSky.dispose();
  }

  /// Puts [image] in place of every island, as if that had not worked out.
  @visibleForTesting
  void spoilIslands(Image Function() image) {
    for (final MapEntry(:key, value: sprite)
        in _islandSprites.entries.toList()) {
      _islandSprites[key] = IslandSprite(
        image(),
        originX: sprite.originX,
        surfaceY: sprite.surfaceY,
        scale: sprite.scale,
      );
      sprite.dispose();
    }
  }

  /// The pictures of the worlds of myth, once they have loaded.
  @visibleForTesting
  MythArt? get mythArt => _mythArt;

  /// The sky behind the ball now.
  WorldSky? get _skyNow => switch (core.realm) {
    final realm? => _skyOfRealm(realm),
    null => _skyOf(core.world),
  };

  MythSky _skyOfRealm(Realm realm) =>
      realm == Realm.asgard
            ? _skyOf(WorldId.asgard)! as MythSky
            : (_realmSkies[realm] ??= MythSky.ofRealm(realm))
        ..art = _mythArt;

  WorldSky? _skyOf(WorldId world) => switch (world) {
    WorldId.home => null,
    WorldId.ice => _iceSky..art = _mythArt,
    WorldId.moon => _moonAround..art = _mythArt,
    WorldId.fire => _fireSky..art = _mythArt,
    WorldId.stadium => _stadiumSky..picture = _arena,
    _ => (_mythSkies[world] ??= MythSky.of(world)!)..art = _mythArt,
  };

  /// Has the pictures ready of wherever the ball may come to next.
  void _loadAhead() {
    final art = _mythArt;
    if (art == null) return;
    if (core.world == WorldId.moon) art.want(WorldId.moon.name);
    final next = core.realm?.next;
    if (next != null) art.want(next.name);
    for (final portal in [
      // Those at the end of the road hang in its last realm.
      if (next == null) ...core.portals,
      ?core.strayPortal,
      ?core.warpPortal,
    ]) {
      final to = portal.destination;
      final name = Realm.of(to).firstOrNull?.name ?? to.name;
      if (MythArt.layers.containsKey(name)) art.want(name);
    }
  }

  void _paintBackdrop(Canvas canvas) {
    _loadAhead();
    if (core.wide) {
      _arena?.paint(
        canvas,
        Size(size.x, size.y),
        scale: _unit * GameConfig.arenaWidth / (_arena?.width ?? 1),
      );
      return;
    }
    final sky = _skyNow;
    if (sky != null) {
      SkyFrame frame(double climb, double turn) => SkyFrame(
        size: Size(size.x, size.y),
        pixel: _pixel,
        climb: climb,
        turn: turn,
        time: core.simulationTime + _lookTime,
        since: core.simulationTime - _arrivalTime,
        eruption: core.eruption,
      );
      final left = _realmLeft;
      final since = core.simulationTime - core.realmSince;
      if (looking) {
        sky.paint(canvas, frame(_lookUp, viewTurn));
      } else if (left != null && since < realmChange) {
        _paintRealmChange(
          canvas,
          _skyOfRealm(left),
          frame(_leftClimb + _realmClimb, _turn),
          sky,
          frame(_realmClimb, _turn),
          since / realmChange,
        );
      } else {
        sky.paint(
          canvas,
          frame(core.realm == null ? _climb : _realmClimb, _turn),
        );
      }
      if (!looking) _paintFarGround(canvas);
      return;
    }
    final backdrop = _backdrop;
    if (backdrop == null) return;
    if (paintWorldRing(
      canvas,
      Size(size.x, size.y),
      backdrop,
      turn: looking ? viewTurn : (_viewLeft * _ppu).roundToDouble(),
      climb: looking
          ? _lookUp
          : core.cameraBottom * GameConfig.islandPixelsPerUnit,
      pixel: _pixel,
      sky: skyBackdrop || looking,
      groundTint: _nightTint,
    )) {
      return;
    }
    paintWorldPicture(
      canvas,
      Size(size.x, size.y),
      backdrop,
      camera: core.cameraBottom,
      unit: _unit,
      sky: skyBackdrop,
      groundTint: _nightTint,
    );
  }

  /// On the road: the realm the ball has left sinks away under a bank of
  /// cloud, and the next one comes down from above.
  void _paintRealmChange(
    Canvas canvas,
    WorldSky from,
    SkyFrame fromFrame,
    WorldSky to,
    SkyFrame toFrame,
    double along,
  ) {
    final pixel = _pixel;
    final eased = along * along * (3 - 2 * along);
    final seam = (eased * (size.y / pixel + 60)).round() - 30;
    final edge = seam * pixel;
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, math.max(0, edge), size.x, size.y))
      ..translate(0, math.max(0, edge));
    from.paint(canvas, fromFrame);
    canvas
      ..restore()
      ..save()
      ..clipRect(Rect.fromLTRB(0, 0, size.x, edge.clamp(0.0, size.y)))
      ..translate(0, math.min(0, edge - size.y));
    to.paint(canvas, toFrame);
    canvas.restore();
    // The cloud between them, in puffs.
    final width = (size.x / pixel).ceil();
    for (var k = 0; k < 90; k++) {
      final far = (k % 9 - 4) / 4;
      final wide = 26 + (hash01(k, 91) * 30).round();
      final high = 7 + (hash01(k, 92) * 9 * (1.3 - far.abs())).round();
      final x =
          (hash01(k, 93) * (width + 60) + core.simulationTime * 9 * far) %
              (width + 60) -
          45;
      final y = seam + far * 26 + (hash01(k, 94) - 0.5) * 9 - high / 2;
      final light = 200 + (hash01(k, 95) * 45).round();
      _dot.color = Color.fromRGBO(
        light,
        light,
        light + 8,
        0.62 - far.abs() * 0.4,
      );
      for (final (inset, part) in const [(0, 0.4), (4, 0.7), (9, 1.0)]) {
        final tall = (high * part).round();
        canvas.drawRect(
          Rect.fromLTWH(
            (x.round() + inset) * pixel,
            (y.round() + (high - tall) ~/ 2) * pixel,
            math.max(4, wide - inset * 2) * pixel,
            tall * pixel,
          ),
          _dot,
        );
      }
    }
  }

  /// The starting hill in another world: snow on Ice Peak, grey dust on the
  /// Moon. Only seen when a portal opened low down.
  void _paintFarGround(Canvas canvas) {
    const ppu = GameConfig.islandPixelsPerUnit;
    final pixel = _pixel;
    final hillTop = _hillTop;
    final top = (_screenY(hillTop) / pixel).round();
    if (_hillFlagX case final x?) {
      final flag = _hillFlag!;
      final ground = (_screenY(_hillAt(x)) / pixel).round();
      canvas.drawImageRect(
        flag,
        Rect.fromLTWH(0, 0, flag.width.toDouble(), flag.height.toDouble()),
        Rect.fromLTWH(
          _column(x) * pixel,
          (ground - flag.height ~/ kazakhFlagScale + 3) * pixel,
          flag.width * pixel / kazakhFlagScale,
          flag.height * pixel / kazakhFlagScale,
        ),
        _pixelArt,
      );
    }
    if ((top - _groundRoom) * pixel >= size.y) return;
    final width = (GameConfig.ringWidth * ppu).round();
    // Where there are realms it is that of the first one.
    final style = styleOf(
      core.world,
      core.realm == null ? null : core.firstRealm,
    );
    final painted = switch (style) {
      IslandStyle.ice => snowGround,
      IslandStyle.fire => fireGround,
      _ => null,
    };
    final key = '${style.name}:$width';
    if (_groundKey != key) {
      _groundImage?.dispose();
      final moon = core.world == WorldId.moon;
      // Room for boulders on the skyline of the Moon.
      _groundRoom = moon
          ? 12
          : painted == null
          ? mythGroundRoom
          : 0;
      final rows = (hillTop * ppu).ceil() + 2 + _groundRoom;
      final tops = [
        for (var x = 0; x < width + _groundJoin; x++)
          _groundRoom +
              ((hillTop - core.groundAt((_groundFrom + x + 0.5) / ppu)) * ppu)
                  .round(),
      ];
      const start = GameConfig.ringWidth * ppu - _groundFrom;
      final ground = moon
          ? moonGround(
              height: rows,
              tops: tops,
              seed: 3,
              trackFrom: start.round() + 54,
            )
          : painted == null
          ? mythGround(
              height: rows,
              tops: tops,
              style: style,
              clearFrom: start.round() + 80,
              clearTo: start.round() + 122,
            )
          : groundFill(height: rows, tops: tops, colors: painted, seed: 3);
      _groundImage = rasterizePixels(joinRing(ground, width));
      _groundKey = key;
    }
    final image = _groundImage!;
    final from = (_viewLeft * ppu - _groundFrom) % width;
    for (final left in [-from, width - from]) {
      if (left * pixel >= size.x) continue;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(
          left * pixel,
          (top - _groundRoom) * pixel,
          image.width * pixel,
          image.height * pixel,
        ),
        _pixelArt,
      );
    }
    if (core.world == WorldId.moon) _paintCastaway(canvas);
  }

  /// The castaway beside his wreck on the right of the hill.
  void _paintCastaway(Canvas canvas) {
    if (_castaway.isEmpty) {
      for (var i = 0; i < castawayFrames; i++) {
        _castaway.add(rasterizePixels(castaway(i)));
      }
    }
    final pixel = _pixel;
    final x = (6.7 * GameConfig.islandPixelsPerUnit).round();
    final ground = (_screenY(_hillAt(x + castawayWidth ~/ 2)) / pixel).round();
    canvas.drawImageRect(
      _castaway[MoonSky.castawayFrame(core.simulationTime)],
      Rect.fromLTWH(
        0,
        0,
        castawayWidth * castawayScale * 1.0,
        castawayHeight * castawayScale * 1.0,
      ),
      Rect.fromLTWH(
        _column(x) * pixel,
        (ground - castawayHeight + 3) * pixel,
        castawayWidth * pixel,
        castawayHeight * pixel,
      ),
      _pixelArt,
    );
  }

  double _dip(Island island) {
    final age = core.simulationTime - island.landTime;
    if (age < 0 || age >= GameConfig.islandDipTime) return 0;
    return GameConfig.islandDip *
        math.sin(age / GameConfig.islandDipTime * math.pi) *
        (1 - age / GameConfig.islandDipTime);
  }

  /// Islands are pixel art at the picture's own grid and stay crisp.
  void _paintIslands(Canvas canvas) {
    final unit = _unit;
    const ppu = GameConfig.islandPixelsPerUnit;
    final pixel = _pixel;
    final live = <String>{};
    final tint = _nightTint;
    _sprite.colorFilter = tint == null
        ? null
        : ColorFilter.mode(tint, BlendMode.modulate);
    _surfaces.clear();
    IslandSprite spriteOf(Island island) {
      final style = styleOf(core.world, island.realm);
      final width = (island.halfWidth * 2 * ppu).round();
      final key = '${island.seed}:$width:${style.name}:${island.cracked}';
      live.add(key);
      return _islandSprites[key] ??= rasterizeIsland(
        generateIsland(
          seed: island.seed,
          width: width,
          style: style,
          cracked: island.cracked,
        ),
      );
    }

    for (final piece in core.debris) {
      _paintDebris(canvas, piece, spriteOf(piece.island));
    }
    for (final island in core.islands) {
      // Those behind the player's back are drawn when it is nearly time.
      if ((island.x - _viewLeft - _half).abs() > _half * 2.4) continue;
      final sprite = spriteOf(island);
      // A crumbling island shakes harder as its time runs out.
      final crumble = island.crumbleProgress(core.simulationTime);
      final shakeFrom = 1 - GameConfig.crumbleShake / island.crumbleTime;
      var shake = 0.0;
      if (crumble > shakeFrom) {
        final k = (crumble - shakeFrom) / (1 - shakeFrom);
        final beat = (core.simulationTime * 30).floor();
        shake = (beat.isEven ? 1 : -1) * (k > 0.5 ? 2 : 1) * pixel;
      }
      final left = (_screenX(island.x) - sprite.originX * pixel + shake)
          .roundToDouble();
      final top =
          (size.y -
                  (island.top - _dip(island) - core.cameraBottom) * unit -
                  sprite.surfaceY * pixel)
              .roundToDouble();
      _surfaces[island.id] = top + sprite.surfaceY * pixel;
      final image = sprite.image;
      final rect = Rect.fromLTWH(
        left,
        top,
        image.width * pixel / sprite.scale,
        image.height * pixel / sprite.scale,
      );
      if (rect.bottom < 0 ||
          rect.top > size.y ||
          rect.right < 0 ||
          rect.left > size.x) {
        continue;
      }
      final heel = core.heelOf(island);
      if (heel == 0) {
        canvas.drawImageRect(
          image,
          Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
          rect,
          _sprite,
        );
      } else {
        _paintHeeled(canvas, sprite, rect, heel);
      }
      if (core.beltOf(island) case final belt when belt != 0) {
        _paintBelt(canvas, island, belt > 0);
      }
      if (island.paint case final paint?) {
        // It does not hang over the edge.
        canvas
          ..save()
          ..clipRect(
            Rect.fromLTRB(
              _screenX(island.left) + pixel,
              rect.top,
              _screenX(island.right) - pixel,
              rect.bottom,
            ),
          );
        _drawPaint(
          canvas,
          Offset(
            left + sprite.originX * pixel + paint.x * unit,
            _surfaces[island.id]! - (paint.y + heel * paint.x) * unit,
          ),
          island.seed,
        );
        canvas.restore();
      }
      if ((island.realm?.rules.burns ?? false) &&
          core.rules.burns &&
          crumble > 0) {
        _paintFlames(canvas, island, crumble);
      }
    }
    // Islands left far below are freed.
    _islandSprites.removeWhere((key, sprite) {
      if (live.contains(key)) return false;
      sprite.dispose();
      return true;
    });
  }

  /// A deck that heels over: its columns go up on one side and down on the
  /// other by whole art pixels.
  void _paintHeeled(
    Canvas canvas,
    IslandSprite sprite,
    Rect rect,
    double heel,
  ) {
    final pixel = _pixel;
    final image = sprite.image;
    final columns = image.width ~/ sprite.scale;
    int rise(int column) => (heel * (column - sprite.originX)).round();
    for (var from = 0; from < columns;) {
      var to = from + 1;
      while (to < columns && rise(to) == rise(from)) {
        to += 1;
      }
      canvas.drawImageRect(
        image,
        Rect.fromLTRB(
          from * sprite.scale * 1.0,
          0,
          to * sprite.scale * 1.0,
          image.height * 1.0,
        ),
        Rect.fromLTWH(
          rect.left + from * pixel,
          rect.top - rise(from) * pixel,
          (to - from) * pixel,
          rect.height,
        ),
        _sprite,
      );
      from = to;
    }
  }

  /// The belt of a treadmill: arrows that run along the top of the island
  /// and show which way it carries the ball.
  void _paintBelt(Canvas canvas, Island island, bool toRight) {
    const gap = 9;
    final pixel = _pixel;
    final half = (island.halfWidth * GameConfig.islandPixelsPerUnit).round();
    final middle = (_screenX(island.x) / pixel).round();
    final top = (_surfaces[island.id]! / pixel).round() + 2;
    final run = (core.beltRun * GameConfig.islandPixelsPerUnit).floor() % gap;
    final paint = Paint()
      ..isAntiAlias = false
      ..color = const Color(0xFFFFE04C);
    for (var at = run - gap; at < 2 * half; at += gap) {
      for (var row = 0; row < 3; row++) {
        final x = at - (row - 1).abs();
        if (x < 3 || x > 2 * half - 5) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            (toRight ? middle - half + x : middle + half - x - 2) * pixel,
            (top + row) * pixel,
            2 * pixel,
            pixel,
          ),
          paint,
        );
      }
    }
  }

  /// An island of fire burns from the ball outwards, higher and higher.
  void _paintFlames(Canvas canvas, Island island, double burnt) {
    final pixel = _pixel;
    final half = (island.halfWidth * GameConfig.islandPixelsPerUnit).round();
    final x = _screenX(island.x) / pixel;
    final y = (_surfaces[island.id]! / pixel).round();
    final spread = half * math.min(1.0, 0.25 + burnt * 1.3);
    for (var i = -half; i < half; i += 2) {
      if (i.abs() > spread) continue;
      final lick =
          math.sin(core.simulationTime * (9 + hash01(i, 97) * 6) + i * 1.7) *
              0.5 +
          0.5;
      final high =
          2 + (lick * (3 + burnt * 11) * (0.5 + hash01(i, 98))).round();
      for (final (share, color) in const [
        (1.0, Color(0xE6E8481C)),
        (0.62, Color(0xF2FFA02E)),
        (0.3, Color(0xFFFFF0A0)),
      ]) {
        final tall = (high * share).round();
        if (tall == 0) continue;
        _dot.color = color;
        canvas.drawRect(
          Rect.fromLTWH(
            (x + i).roundToDouble() * pixel,
            (y - tall) * pixel,
            2 * pixel,
            (tall + 1) * pixel,
          ),
          _dot,
        );
      }
    }
  }

  /// An island that crumbled: its pixels fall apart in small blocks that
  /// tumble down and fade.
  void _paintDebris(Canvas canvas, Debris piece, IslandSprite sprite) {
    final pixel = _pixel;
    final age = core.simulationTime - piece.time;
    if (age < 0) return;
    final fade = (1 - age / GameConfig.debrisTime).clamp(0.0, 1.0);
    final island = piece.island;
    final image = sprite.image;
    final left = _screenX(island.x) - sprite.originX * pixel;
    final top =
        size.y -
        (island.top - core.cameraBottom) * _unit -
        sprite.surfaceY * pixel;
    final block = 3 * sprite.scale;
    final fine = pixel / sprite.scale;
    final paint = Paint()
      ..filterQuality = FilterQuality.none
      ..color = Color.fromRGBO(0, 0, 0, fade);
    for (var by = 0; by < image.height; by += block) {
      for (var bx = 0; bx < image.width; bx += block) {
        final h = GameSession.hash(island.seed * 131 + bx * 977 + by);
        final vx = ((h & 255) / 255 - 0.5) * 2.2;
        final vy = ((h >> 8 & 255) / 255) * 1.6;
        final delay = ((h >> 16 & 255) / 255) * 0.25;
        final t = math.max(0.0, age - delay);
        // Units per second, falling under the world's gravity.
        final dx = vx * t;
        final dy = vy * t - core.gravity * 0.5 * t * t;
        canvas.drawImageRect(
          image,
          Rect.fromLTWH(bx * 1.0, by * 1.0, block * 1.0, block * 1.0),
          Rect.fromLTWH(
            (left + bx * fine + dx * _unit).roundToDouble(),
            (top + by * fine - dy * _unit).roundToDouble(),
            block * fine,
            block * fine,
          ),
          paint,
        );
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (looking) return;
    if (size.x <= 0 || size.y <= 0) return;
    if (core.rules.windy) _drawWind(canvas);
    if (core.rules.dark) _drawDark(canvas);
    if (core.rules.watched) _drawBeam(canvas);
    for (var i = 0; i < _preview.length; i++) {
      _drawAimDot(canvas, _preview[i], 1 - i / GameConfig.previewDots);
    }
    for (final portal in core.portals) {
      _drawPortal(canvas, portal);
    }
    if (core.strayPortal case final portal?) _drawPortal(canvas, portal);
    if (core.warpPortal case final warp?
        when core.warpProgress < GameConfig.warpSwitch) {
      _drawPortal(canvas, warp);
    }
    _drawDust(canvas);
    _drawMatch(canvas);
    _drawHunters(canvas);
    _drawBall(canvas);
    _drawPower(canvas);
    _drawControl(canvas);
    if (core.lavaTop case final lava?) {
      _lava.paint(
        canvas,
        Size(size.x, size.y),
        pixel: _pixel,
        surface: _screenY(lava),
        time: core.simulationTime,
      );
    }
    _drawWarp(canvas);
    if (turning) {
      _dot.color = const Color(0xFF14285E);
      canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), _dot);
    }
  }

  /// Streaks of wind over everything: long and quick while it blows hard,
  /// gone as it turns. They show the player which way it pushes.
  void _drawWind(Canvas canvas) {
    final wind = core.wind / GameConfig.windPush;
    if (wind.abs() < 0.12) return;
    final pixel = _pixel;
    final width = (size.x / pixel).ceil();
    final height = (size.y / pixel).ceil();
    _windRun += wind * 190 * (core.simulationTime - _windSeen).clamp(0.0, 0.1);
    _windSeen = core.simulationTime;
    for (var i = 0; i < 26; i++) {
      final long = ((10 + hash01(i, 81) * 26) * wind.abs()).round();
      final span = width + 80;
      final pace = 0.7 + hash01(i, 82) * 0.6;
      final x = (hash01(i, 83) * span + _windRun * pace) % span - 40;
      final y = hash01(i, 84) * height + math.sin(x * 0.05 + i) * 5;
      _dot.color = Color.fromRGBO(255, 255, 255, 0.16 + 0.3 * wind.abs());
      for (var k = 0; k < long; k += 6) {
        final dy = (math.sin((x + k) * 0.06 + i) * 2).round();
        canvas.drawRect(
          Rect.fromLTWH(
            (x + k).roundToDouble() * pixel,
            (y + dy).roundToDouble() * pixel,
            math.min(6, long - k) * pixel,
            pixel,
          ),
          _dot,
        );
      }
    }
  }

  /// The beam of the tower comes down from above and crosses the screen; the
  /// side it will come from glows first.
  void _drawBeam(Canvas canvas) {
    final pixel = _pixel;
    final width = (size.x / pixel).ceil();
    final height = (size.y / pixel).ceil();
    final warning = core.beamWarning;
    if (warning > 0) {
      final beat = 0.6 + 0.4 * math.sin(core.simulationTime * 14);
      for (var k = 0; k < 7; k++) {
        _dot.color = Color.fromRGBO(
          255,
          96,
          24,
          warning * beat * 0.5 * (1 - k / 7),
        );
        final x = core.beamToRight ? k * 3 : width - (k + 1) * 3;
        canvas.drawRect(Rect.fromLTWH(x * pixel, 0, 3 * pixel, size.y), _dot);
      }
    }
    final beam = core.beam;
    if (beam == null) return;
    final foot = _screenX(core.ball.position.x) / pixel + beam * width * 0.95;
    final level = _screenY(core.ball.position.y) / pixel;
    const step = 4;
    for (var y = 0; y < height; y += step) {
      final down = y / math.max(1, level);
      final middle = width / 2 + (foot - width / 2) * down;
      for (final (wide, color) in const [
        (26, Color(0x30FF7A24)),
        (17, Color(0x40FFA040)),
        (7, Color(0x58FFE8A0)),
      ]) {
        final half = (3 + wide * down).round();
        _dot.color = color;
        canvas.drawRect(
          Rect.fromLTWH(
            (middle.round() - half) * pixel,
            y * pixel,
            half * 2 * pixel,
            step * pixel,
          ),
          _dot,
        );
      }
    }
  }

  double _windRun = 0;
  double _windSeen = 0;

  /// The shade of the Underworld, with holes of light in it.
  Image? _shade;
  static const _shadeSize = 128;

  /// Everything is dark but round the ball, the portals, and faintly each
  /// island, whose crystals glow.
  void _drawDark(Canvas canvas) {
    if (core.state == GameState.warping) return;
    final light = _shade ??= rasterizePixels(_lampLight());
    final area = Rect.fromLTWH(0, 0, size.x, size.y);
    canvas.saveLayer(area, Paint());
    _dot.color = const Color(0x66060A14);
    canvas.drawRect(area, _dot);
    final paint = Paint()
      ..blendMode = BlendMode.dstOut
      ..filterQuality = FilterQuality.none;
    void lamp(double x, double y, double radius, double strength) {
      final r = radius * _unit;
      final at = Offset(_screenX(x), _screenY(y));
      if (at.dy < -r || at.dy > size.y + r) return;
      paint.color = Color.fromRGBO(0, 0, 0, strength);
      canvas.drawImageRect(
        light,
        Rect.fromLTWH(0, 0, _shadeSize * 1.0, _shadeSize * 1.0),
        Rect.fromCircle(center: at, radius: r),
        paint,
      );
    }

    final flicker = 1 + math.sin(core.simulationTime * 7) * 0.015;
    final ball = core.ball.position;
    lamp(ball.x, ball.y, 4.3 * flicker, 1);
    for (final island in core.islands) {
      final pulse = 0.72 + 0.12 * math.sin(core.simulationTime * 2 + island.id);
      lamp(island.x, island.top, island.halfWidth * 1.4, pulse);
    }
    for (final portal in [...core.portals, ?core.strayPortal]) {
      lamp(portal.x, portal.y, 2.6, 1);
    }
    canvas.restore();
  }

  /// A round light that fades outwards in dithered rings.
  static PixelImage _lampLight() {
    final image = PixelImage(_shadeSize, _shadeSize);
    const c = _shadeSize / 2 - 0.5;
    for (var y = 0; y < _shadeSize; y++) {
      for (var x = 0; x < _shadeSize; x++) {
        final d = math.sqrt((x - c) * (x - c) + (y - c) * (y - c)) / c;
        final glow = ((1 - d) * 1.9).clamp(0.0, 1.0);
        final step = (glow * 8 + (bayer(x, y) - 0.5)).round().clamp(0, 8);
        if (step > 0) image.put(x, y, (step * 255 ~/ 8) << 24);
      }
    }
    return image;
  }

  /// Which of the picture's five wizards [flyer] looks like: the three on
  /// the left play for the home team, the two on the right for the other.
  static int _lookOf(Flyer flyer) => switch ((flyer.team, flyer.role)) {
    (Team.home, Role.striker) => (flyer.number + 1) % 3,
    (Team.home, Role.stormer) => 2 - flyer.number,
    (Team.home, _) => 0,
    (Team.away, Role.striker) => flyer.number == 1 ? 3 : 4,
    (Team.away, Role.stormer) => 4 - flyer.number,
    (Team.away, _) => 3,
  };

  /// Screen pixels to a pixel of the picture of the stadium, which whoever
  /// flies there is drawn in.
  double get _fine => _unit / arenaPixels;

  void _fleck(Canvas canvas, double x, double y, double size, Color color) {
    _dot.color = color;
    canvas.drawRect(Rect.fromLTWH(x, y, size, size), _dot);
  }

  void _mark(Canvas canvas, double x, double y, double size, Color color) {
    _fleck(
      canvas,
      x - _fine,
      y - _fine,
      size + 2 * _fine,
      const Color(0xCC2A0E12),
    );
    _fleck(canvas, x, y, size, color);
  }

  /// Sparkles left behind by what flies at [velocity].
  void _trail(
    Canvas canvas,
    Vec2 from,
    Vec2 velocity, {
    required int seed,
    required int count,
    required double start,
    required double step,
    required double drop,
    required Color color,
  }) {
    final speed = velocity.length;
    if (speed < 0.8) return;
    final age = (core.simulationTime * 14).floor();
    for (var i = 1; i <= count; i++) {
      final back = (start + i * step) * _fine / speed;
      _fleck(
        canvas,
        _screenX(from.x) -
            velocity.x * back +
            (hash01(seed, i, age) * 8 - 4) * _fine,
        _screenY(from.y) +
            velocity.y * back +
            (drop + hash01(seed, i, age + 7) * 10 - 5) * _fine,
        _fine * (i.isEven ? 4 : 2),
        (i.isEven ? color : const Color(0xFFFFFFFF)).withValues(
          alpha: (1 - i / (count + 1)) * 0.9,
        ),
      );
    }
  }

  void _flying(
    Canvas canvas,
    Vec2 place,
    void Function() paint, {
    double facing = 1,
    double tilt = 0,
    double scale = 1,
  }) {
    canvas
      ..save()
      ..translate(_screenX(place.x), _screenY(place.y))
      ..scale(facing * _fine * scale, _fine * scale)
      ..rotate(tilt);
    paint();
    canvas.restore();
  }

  /// A ring of light that closes in on [target], [into] of the way.
  void _closingRing(Canvas canvas, Vec2 target, double into) {
    final ring = (62 - 34 * into) * _fine;
    for (var s = 0; s < 16; s++) {
      final a = s / 16 * math.pi * 2 + core.simulationTime * 3;
      _mark(
        canvas,
        _screenX(target.x) + math.cos(a) * ring,
        _screenY(target.y) + math.sin(a) * ring,
        3 * _fine,
        Color.lerp(const Color(0xFFFFB04A), const Color(0xFFFF3A3A), into)!,
      );
    }
  }

  /// A square light of [size] art pixels with a dark edge, seen on anything.
  void _light(Canvas canvas, Vec2 at, int size, Color color) {
    final outer = _artSquare(at, size + 2);
    _dot.color = const Color(0xE62A0E12);
    canvas.drawRect(outer, _dot);
    _dot.color = color;
    canvas.drawRect(outer.deflate(_pixel), _dot);
  }

  /// The wizards on their brooms who hunt the ball. One that is about to dive
  /// has a light at its wand and a line of sparks to where it will dive, while
  /// a ring of light closes in on the spot.
  void _drawHunters(Canvas canvas) {
    final arena = _arena;
    final hunt = core.hunt;
    if (arena == null || hunt == null) return;
    final t = core.simulationTime;
    for (final hunter in hunt.hunters) {
      final aiming = hunter.mode == HunterMode.aiming;
      final diving = hunter.mode == HunterMode.diving;
      final v = hunter.velocity;
      final bob = hunter.dangerous
          ? 0.0
          : math.sin(t * 3.4 + hunter.index * 1.7) * 3;
      final shake = aiming ? math.sin(t * 60) * 1.2 : 0.0;
      final place =
          hunter.position + Vec2(shake / arenaPixels, bob / arenaPixels);
      _trail(
        canvas,
        place,
        v,
        seed: 60 + hunter.index,
        count: diving ? 14 : 6,
        start: 34,
        step: diving ? 9 : 5,
        drop: 12,
        color: diving ? const Color(0xFFFF7A4A) : const Color(0xFFFFD84A),
      );
      if (aiming) {
        final into = ((t - hunter.since) / hunt.aim).clamp(0.0, 1.0);
        final way = hunter.target - place;
        final dots = (way.length * 3).floor();
        final color = Color.lerp(
          const Color(0xFFFFE066),
          const Color(0xFFFF3A3A),
          into,
        )!;
        for (var i = 2; i < dots - 1; i++) {
          // Sparks run down the line.
          if ((i - (t * 16).floor()) % 4 == 0) continue;
          _light(canvas, place + way * (i / dots), 2, color);
        }
        // The ring closes on the ball as the dive comes.
        final ring = 1.5 - 0.85 * into;
        for (var s = 0; s < 12; s++) {
          final a = s / 12 * math.pi * 2 + t * 3;
          _light(
            canvas,
            hunter.target + Vec2(math.cos(a), math.sin(a)) * ring,
            3,
            color,
          );
        }
      }
      _flying(
        canvas,
        place,
        scale: 1.35,
        () => arena.paintWizard(
          canvas,
          hunter.index * 2,
          (t * (diving ? 18 : 9)).floor() + hunter.index,
        ),
        facing: hunter.facing.toDouble(),
        // The broom points where it flies.
        tilt: v.length < 0.5
            ? 0.0
            : (-math.atan2(v.y, v.x.abs()) * 0.45).clamp(-0.5, 0.5),
      );
      if (aiming) {
        final wand = place + Vec2(hunter.facing * 0.55, 0.1);
        _light(
          canvas,
          wand,
          (t * 12).floor().isEven ? 5 : 3,
          const Color(0xFFFFF6C8),
        );
      }
    }
  }

  /// The match: the winged ball with its tail, the spiked balls, and the riders
  /// on their brooms. A rider that winds up has a "!" over its hat while a
  /// ring of light closes in on whom it is after; a dazed one reels under
  /// turning stars.
  void _drawMatch(Canvas canvas) {
    final arena = _arena;
    final match = core.match;
    if (arena == null || match == null) return;
    final fine = _fine;
    final t = core.simulationTime;
    for (final (i, flyer) in match.flyers.indexed) {
      final aiming = flyer.windUp != null;
      final dashing = flyer.dashing(match.time);
      final dazed = flyer.dazed(match.time);
      final v = flyer.velocity;
      final bob = aiming || dashing ? 0.0 : math.sin(t * 3.4 + i * 1.7) * 3;
      final shake = aiming ? math.sin(t * 60) * 1.5 : 0.0;
      final place =
          flyer.position + Vec2(shake / arenaPixels, bob / arenaPixels);
      final sun = flyer.team == Team.home;
      _trail(
        canvas,
        place,
        v,
        seed: i,
        count: dashing ? 14 : 6,
        start: 34,
        step: dashing ? 9 : 5,
        drop: 12,
        color: sun ? const Color(0xFFFFD84A) : const Color(0xFF9AE6FF),
      );
      _flying(
        canvas,
        place,
        () => arena.paintWizard(
          canvas,
          _lookOf(flyer),
          (t * (dashing ? 18 : 9)).floor() + i,
        ),
        facing: flyer.facing.toDouble(),
        // The broom points where it flies.
        tilt: dazed
            ? math.sin(t * 9) * 0.35
            : v.length < 0.5
            ? 0.0
            : (-math.atan2(v.y, v.x.abs()) * 0.45).clamp(-0.5, 0.5),
      );
      final x = _screenX(place.x);
      final y = _screenY(place.y);
      // Its team's colour under the broom.
      for (final (grow, color) in [
        (1.5, const Color(0xCC1A1020)),
        (0.0, sun ? const Color(0xFFFF8A24) : const Color(0xFF4FB4FF)),
      ]) {
        _dot.color = color;
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(x, y + 40 * fine),
            width: (26 + grow * 2) * fine,
            height: (4 + grow * 2) * fine,
          ),
          _dot,
        );
      }
      if (dazed) {
        for (var s = 0; s < 4; s++) {
          final a = t * 5 + s * math.pi / 2;
          _mark(
            canvas,
            x + math.cos(a) * 22 * fine,
            y - 46 * fine + math.sin(a) * 6 * fine,
            4 * fine,
            const Color(0xFFFFE066),
          );
        }
      }
      if (!aiming) continue;
      if ((t * 12).floor().isEven) {
        for (var j = 0; j < 4; j++) {
          _mark(
            canvas,
            x - 2 * fine,
            y - 74 * fine + j * 4 * fine,
            4 * fine,
            const Color(0xFFFF4A3A),
          );
        }
        _mark(
          canvas,
          x - 2 * fine,
          y - 54 * fine,
          4 * fine,
          const Color(0xFFFF4A3A),
        );
      }
      final into = ((match.time - flyer.windUp!) / GameConfig.lungeAim).clamp(
        0.0,
        1.0,
      );
      _closingRing(canvas, flyer.target, into);
    }
    for (final (i, spiked) in match.spikedBalls.indexed) {
      final sent = spiked.sent(match.time);
      _trail(
        canvas,
        spiked.position,
        spiked.velocity,
        seed: 40 + i,
        count: sent ? 14 : 5,
        start: 24,
        step: sent ? 8 : 5,
        drop: 0,
        color: const Color(0xFFB9B4C6),
      );
      _flying(
        canvas,
        spiked.position,
        () => arena.paintIronBall(canvas),
        tilt: (spiked.position.x * 1.6).remainder(2 * math.pi),
      );
    }
    if (match.wingedShows) {
      _trail(
        canvas,
        match.winged,
        match.wingedVelocity,
        seed: 50,
        count: 16,
        start: 8,
        step: 5,
        drop: 0,
        color: const Color(0xFFFFE066),
      );
      _flying(
        canvas,
        match.winged,
        () => arena.paintGoldBall(canvas, (t * 22).floor()),
      );
    }
    for (final spark in match.sparks) {
      final since = match.time - spark.time;
      final gold = spark.gold;
      final alpha = (1 - since / 0.5).clamp(0.0, 1.0);
      final count = gold ? 18 : 10;
      for (var i = 0; i < count; i++) {
        final a = i / count * math.pi * 2;
        final r = (14 + since * (gold ? 240 : 130)) * fine;
        _fleck(
          canvas,
          _screenX(spark.at.x) + math.cos(a) * r,
          _screenY(spark.at.y) + math.sin(a) * r,
          fine * (gold && i.isEven ? 6 : 4),
          (i.isEven ? const Color(0xFFFFE066) : const Color(0xFFFFFFFF))
              .withValues(alpha: alpha),
        );
      }
    }
  }

  /// What the next drag throws: an arrow over it and a ring of light round
  /// it in a match.
  void _drawControl(Canvas canvas) {
    final control = core.matchOn ? core.match!.control : null;
    if (control == null) return;
    final fine = _unit / arenaPixels;
    final t = core.simulationTime;
    final at = control.at;
    final reach = switch (control.control) {
      Control.spiked => 26.0,
      Control.tracker => 46.0,
      _ => core.ballRadius * arenaPixels,
    };
    final x = _screenX(at.x);
    final top = _screenY(at.y) - reach * fine;
    void light(double dx, double dy, double width, Color color) {
      _dot.color = color;
      canvas.drawRect(
        Rect.fromLTWH(x + dx * fine, top + dy * fine, width * fine, 2 * fine),
        _dot,
      );
    }

    const dark = Color(0xFF12301F);
    const gold = Color(0xFFFFD84A);

    final r = (reach + 5 + math.sin(t * 6) * 2) * fine;
    for (var i = 0; i < 12; i++) {
      final a = i / 12 * math.pi * 2 + t * 1.5;
      for (final (size, color) in [(5.0, dark), (3.0, gold)]) {
        _dot.color = color;
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(
              x + math.cos(a) * r,
              _screenY(at.y) + math.sin(a) * r,
            ),
            width: size * fine,
            height: size * fine,
          ),
          _dot,
        );
      }
    }
    final bob = (math.sin(t * 6) * 2).roundToDouble() - 6;
    for (var row = 0; row < 12; row++) {
      light(-17.0 + row, -30 + bob + row * 2, 34.0 - row * 2, dark);
    }
    for (var row = 0; row < 9; row++) {
      light(-13.0 + row, -28 + bob + row * 2, 26.0 - row * 2, gold);
    }
  }

  /// The ride covers everything, the ball included: it closes on the portal
  /// and opens again around the ball in the new world.
  void _drawWarp(Canvas canvas) {
    final warp = core.warpPortal;
    if (core.state != GameState.warping || warp == null) return;
    final arriving = core.warpProgress >= GameConfig.warpSwitch;
    final focus = arriving ? core.ball.position : Vec2(warp.x, warp.y);
    paintWarpTransition(
      canvas,
      Size(size.x, size.y),
      t: core.warpProgress,
      to: warp.destination,
      focus: Offset(_screenX(focus.x), _screenY(focus.y)),
    );
  }

  /// Squash right after a touchdown, as if the ball were soft.
  double get _squash {
    final age = core.simulationTime - core.landTime;
    if (core.state != GameState.idle || age < 0) return 0;
    if (age >= GameConfig.squashTime) return 0;
    final k = 1 - age / GameConfig.squashTime;
    return GameConfig.squashAmount * k * k;
  }

  /// A square of whole art pixels centred on a world point.
  Rect _artSquare(Vec2 at, int pixels) {
    final pixel = _pixel;
    final left = (_screenX(at.x) / pixel - pixels / 2).roundToDouble();
    final top = (_screenY(at.y) / pixel - pixels / 2).roundToDouble();
    return Rect.fromLTWH(
      left * pixel,
      top * pixel,
      pixels * pixel,
      pixels * pixel,
    );
  }

  /// A puff of grass and soil where the ball lands.
  void _drawDust(Canvas canvas) {
    final age = core.simulationTime - core.landTime;
    if (age < 0 || age > 0.35) return;
    final base = core.launchOrigin - Vec2(0, core.ballRadius);
    final colors = switch (core.world) {
      WorldId.asgard when core.realm == Realm.niflheim => const [
        Color(0xFFFFFFFF),
        Color(0xFF8FDDF5),
      ],
      WorldId.asgard when core.realm == Realm.muspelheim => const [
        Color(0xFFFFA02E),
        Color(0xFF6A5A58),
      ],
      _ when core.realm != null && core.realm != Realm.helheim => [
        for (final tone in const [0, 2])
          Color(
            islandPalette(islandStyleOf(core.world, core.realm)).grass[tone],
          ),
      ],
      WorldId.home => const [Color(0xFF5CD483), Color(0xFF946D50)],
      WorldId.ice => const [Color(0xFFFFFFFF), Color(0xFF8FDDF5)],
      WorldId.moon => const [Color(0xFFD3D3CE), Color(0xFF83868E)],
      WorldId.fire => const [Color(0xFFFFA02E), Color(0xFF6A5A58)],
      WorldId.stadium => const [Color(0xFF4FA848), Color(0xFF946D50)],
      final world => [
        Color(mythLook(world)!.dust.$1),
        Color(mythLook(world)!.dust.$2),
      ],
    };
    final k = age / 0.35;
    for (var i = 0; i < 6; i++) {
      final side = i.isEven ? 1.0 : -1.0;
      final speed = 0.6 + hash01(core.touchdowns, i, 91) * 0.9;
      final rise = 0.15 + hash01(core.touchdowns, i, 92) * 0.35;
      final at = Vec2(
        base.x + side * speed * k,
        base.y + rise * math.sin(k * math.pi),
      );
      _dot.color = colors[i % 2].withValues(alpha: 1 - k);
      canvas.drawRect(_artSquare(at, k < 0.6 ? 2 : 1), _dot);
    }
  }

  /// Square pixels, light on the sky and dark on the hill alike.
  void _drawAimDot(Canvas canvas, Vec2 at, double fade) {
    final size = math.max(3, (2 + (core.wide ? 3 : 5) * fade).round());
    final alpha = math.min(1.0, GameConfig.previewOpacity * fade + 0.3);
    _dot.color = const Color(0xFF12301F).withValues(alpha: alpha);
    final outer = _artSquare(at, size);
    canvas.drawRect(outer, _dot);
    // Amber while the ball rolls and the throw is weaker.
    _dot.color =
        (core.rolling && !(core.power == BallPower.airless && core.powerReady)
                ? const Color(0xFFFFB347)
                : const Color(0xFFFFF6C8))
            .withValues(alpha: alpha);
    canvas.drawRect(outer.deflate(_pixel), _dot);
  }

  final _sparkPortal = SparkPortal();

  /// The worlds beyond the portals on the screen, as small pictures.
  final _portalViews = <WorldId, Image>{};
  Size _viewsFor = Size.zero;

  /// When each open portal was first seen: the one at the end of the road
  /// opens only once the ball has climbed up to it.
  final _portalSeen = <int, double>{};

  void _drawPortal(Canvas canvas, Portal portal) {
    final pixel = _pixel;
    final center = Offset(_screenX(portal.x), _screenY(portal.y));
    const reach = SparkPortal.radius + 12;
    if (center.dy < -SparkPortal.radius * pixel ||
        center.dx < -reach * pixel ||
        center.dx > size.x + reach * pixel) {
      return;
    }
    final time = core.simulationTime;
    final riding = core.state == GameState.warping;
    if (!_portalSeen.containsKey(portal.id)) {
      _portalSeen
        ..removeWhere((id, _) => id < portal.id - 2 * GameConfig.ringSides)
        ..[portal.id] = time;
    }
    final age = time - _portalSeen[portal.id]!;
    final left = riding || portal.closesAt == null
        ? double.infinity
        : portal.closesAt! - time;
    _sparkPortal.paint(
      canvas,
      center: center,
      pixel: pixel,
      time: time,
      age: age,
      left: left,
      view: _viewOf(portal.destination),
    );
    // Its mark bobs above it: a house for the way home, a snowflake for Ice
    // Peak, a crescent for the Moon.
    final mark = _portalMarks[portal.destination];
    if (age < GameConfig.portalAppearTime ||
        left < GameConfig.portalCloseTime ||
        mark == null ||
        riding) {
      return;
    }
    final bob = (math.sin(time * 5) * 1.5).roundToDouble();
    final width = mark.width * pixel;
    final height = mark.height * pixel;
    canvas.drawImageRect(
      mark,
      Rect.fromLTWH(0, 0, mark.width.toDouble(), mark.height.toDouble()),
      Rect.fromLTWH(
        (center.dx - width / 2).roundToDouble(),
        (center.dy - (SparkPortal.radius + 5 + bob) * pixel - height)
            .roundToDouble(),
        width,
        height,
      ),
      _pixelArt,
    );
  }

  /// A small picture of [world] to see through a portal; null until its art
  /// has loaded.
  Image? _viewOf(WorldId world) {
    final screen = Size(size.x, size.y);
    if (_viewsFor != screen) {
      _dropPortalViews();
      _viewsFor = screen;
    }
    if (_portalViews[world] case final view?) return view;
    if (_skyOf(world) case final MythSky sky) {
      final art = sky.art;
      if (art == null) return null;
      art.want(sky.pictures);
      if (!art.has(sky.pictures)) return null;
    }
    final recorder = PictureRecorder();
    const side = SparkPortal.viewSize;
    final canvas = Canvas(recorder)
      ..clipRect(Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()));
    // The square of the scene that fills the view: its middle and its width.
    void frame(Offset middle, double width) => canvas
      ..scale(side / width)
      ..translate(width / 2 - middle.dx, width / 2 - middle.dy);
    switch (_skyOf(world)) {
      case final sky?:
        final tall = Size(
          math.min(screen.width, screen.height),
          math.max(screen.width, screen.height),
        );
        final (x, y, across) = switch (world) {
          WorldId.ice => (0.45, 0.72, 0.9),
          WorldId.moon => (0.66, 0.3, 0.62),
          WorldId.olympus => (0.26, 0.19, 0.62),
          WorldId.asgard => (0.52, 0.3, 0.8),
          WorldId.atlantis => (0.45, 0.78, 0.8),
          WorldId.underworld => (0.5, 0.74, 0.8),
          WorldId.sands => (0.42, 0.48, 0.8),
          WorldId.tengri => (0.66, 0.68, 0.7),
          WorldId.spirits => (0.5, 0.62, 0.95),
          WorldId.sun => (0.5, 0.72, 0.9),
          WorldId.road => (0.5, 0.5, 0.75),
          WorldId.corsairs => (0.5, 0.48, 0.85),
          WorldId.winter => (0.5, 0.54, 0.6),
          WorldId.jungle => (0.5, 0.56, 0.7),
          WorldId.lamp => (0.5, 0.48, 0.8),
          WorldId.fitness => (0.5, 0.58, 0.72),
          _ => (0.45, 0.36, 0.9),
        };
        frame(Offset(tall.width * x, tall.height * y), tall.width * across);
        sky.paint(
          canvas,
          SkyFrame(size: tall, pixel: tall.width / 270, climb: 0, time: 0),
        );

      case null:
        final backdrop = _backdrop;
        if (backdrop == null) return null;
        frame(const Offset(500, 1000), 1000);
        paintWorldPicture(
          canvas,
          const Size(1000, 1778),
          backdrop,
          camera: 0,
          unit: 100,
        );
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(side, side);
    picture.dispose();
    return _portalViews[world] = image;
  }

  void _dropPortalViews() {
    for (final view in _portalViews.values) {
      view.dispose();
    }
    _portalViews.clear();
  }

  // The ball sheets of tool/pixel_balls.py.
  static const _ballCellWidth = 26;
  static const _ballCellHeight = 22;
  static const _ballTurns = 16;
  static const _squashHeights = [22, 19, 16];
  static const _arenaCellWidth = 34;
  static const _arenaCellHeight = 28;
  static const _arenaSquashHeights = [28, 24, 20];
  static const _wingWidth = 66;
  static const _wingHeight = 34;
  static const _wingBallY = 18;
  static const _wingFlaps = 4;

  /// How far a fall has been wound back, from 0 to 1.
  double get _rewinding =>
      ((core.simulationTime - core.rewindSince) / BallPower.rewindTime).clamp(
        0.0,
        1.0,
      );

  /// Where the ball is drawn: flying back while its fall is wound back.
  Vec2 get _shownBall {
    final k = _rewinding;
    if (k == 1) return core.ball.position;
    final eased = k * k * (3 - 2 * k);
    return core.rewindFrom + (core.ball.position - core.rewindFrom) * eased;
  }

  /// The colours of the sparks of each power.
  static const _powerColors = {
    BallPower.classic: [Color(0xFFFFB054), Color(0xFFFFF6C8)],
    BallPower.graffiti: [
      Color(0xFFFF4FA3),
      Color(0xFF35D0E8),
      Color(0xFFFFE14A),
    ],
    BallPower.galaxy: [Color(0xFFB48CFF), Color(0xFFEFE6FF)],
    BallPower.lava: [Color(0xFFFF8A1E), Color(0xFFFFE27A)],
    BallPower.ice: [Color(0xFF9ADFF7), Color(0xFFFFFFFF)],
    BallPower.chrome: [Color(0xFFC8D2DC), Color(0xFFFFFFFF)],
    BallPower.snake: [Color(0xFF8CD04A), Color(0xFFE8F0A0)],
    BallPower.airless: [Color(0xFFFFA24A), Color(0xFFFFE6C0)],
    BallPower.retro: [Color(0xFF5AE0C8), Color(0xFFFF6FB0)],
    BallPower.golden: [Color(0xFFFFD84A), Color(0xFFFFFBE0)],
  };

  /// Sparks: two that circle the ball while its power is ready, and a burst
  /// where one was used. Nothing is written on the screen.
  void _drawPower(Canvas canvas) {
    final colors = _powerColors[core.power];
    if (colors == null) return;
    final pixel = _pixel;
    void spark(Offset at, int size, Color color) {
      final side = size * pixel;
      final rect = Rect.fromLTWH(
        ((at.dx - side / 2) / pixel).roundToDouble() * pixel,
        ((at.dy - side / 2) / pixel).roundToDouble() * pixel,
        side,
        side,
      );
      _dot.color = const Color(0xFF14202E).withValues(alpha: .55 * color.a);
      canvas.drawRect(rect.inflate(pixel), _dot);
      _dot.color = color;
      canvas.drawRect(rect, _dot);
    }

    final ball = _shownBall;
    final centre = Offset(_screenX(ball.x), _screenY(ball.y));
    if (_rewinding < 1) {
      // The way back is a tail of the two colours.
      for (var i = 1; i < 7; i++) {
        final k = i / 7;
        final at = core.rewindFrom + (ball - core.rewindFrom) * k;
        spark(
          Offset(_screenX(at.x), _screenY(at.y)),
          i < 4 ? 1 : 2,
          colors[i % colors.length].withValues(alpha: k),
        );
      }
    }
    final playing =
        core.state != GameState.gameOver && core.state != GameState.warping;
    if (core.powerReady && playing) {
      final reach = core.ballRadius * _unit + pixel * 4;
      for (var i = 0; i < 2; i++) {
        final a = core.simulationTime * 3 + i * math.pi;
        spark(
          centre + Offset(math.cos(a) * reach, math.sin(a) * reach),
          3,
          colors[i % colors.length],
        );
      }
    }
    // While it recharges a ring of dots fills up round the ball.
    if (core.powerCharge < 1 && playing) {
      const dots = 12;
      final lit = (core.powerCharge * dots).floor();
      final reach = core.ballRadius * _unit + pixel * 5;
      for (var i = 0; i < dots; i++) {
        final a = -math.pi / 2 + i / dots * 2 * math.pi;
        spark(
          centre + Offset(math.cos(a) * reach, math.sin(a) * reach),
          2,
          i < lit ? colors.first : const Color(0x8014202E),
        );
      }
    }
    final age = (core.simulationTime - core.powerTime) / 0.5;
    if (age < 0 || age >= 1) return;
    final from = Offset(_screenX(core.powerAt.x), _screenY(core.powerAt.y));
    for (var i = 0; i < 12; i++) {
      final a = (i + hash01(core.powerUses, i, 93) * 0.6) / 12 * 2 * math.pi;
      final far =
          core.ballRadius *
          _unit *
          (1 +
              (1.2 + hash01(core.powerUses, i, 94)) *
                  (1 - (1 - age) * (1 - age)));
      spark(
        from + Offset(math.cos(a) * far, math.sin(a) * far),
        age < .5 ? 3 : 2,
        colors[i % colors.length].withValues(alpha: 1 - age * age),
      );
    }
  }

  /// The splash of paint where the graffiti ball touched an island: a blot on
  /// the ground with drops running down from it.
  void _drawPaint(Canvas canvas, Offset at, int seed) {
    final colors = _powerColors[BallPower.graffiti]!;
    final pixel = _pixel;
    final first = seed.abs() % colors.length;
    void dab(int x, int y, int w, int h, Color color) {
      _dot.color = color;
      canvas.drawRect(
        Rect.fromLTWH(
          (at.dx / pixel).roundToDouble() * pixel + x * pixel,
          at.dy.roundToDouble() + y * pixel,
          w * pixel,
          h * pixel,
        ),
        _dot,
      );
    }

    final main = colors[first];
    final other = colors[(first + 1) % colors.length];
    dab(-10, 0, 21, 3, main);
    dab(-7, -1, 13, 1, main);
    dab(-8, 3, 15, 1, main);
    for (final (x, salt) in const [(-8, 1), (-4, 2), (1, 3), (5, 4)]) {
      final drop = 2 + (hash01(seed, salt, 95) * 6).round();
      dab(x, 4, 2, drop, main);
    }
    dab(-5, 0, 6, 2, other);
    dab(3, 1, 4, 2, other);
    dab(-14, 1, 2, 2, other);
    dab(13, 0, 3, 2, main);
    dab(-3, 0, 2, 1, const Color(0xFFFFFFFF));
  }

  void _drawBall(Canvas canvas) {
    final style = ballStyles.firstWhere(
      (style) => style.id == selectedBallId,
      orElse: () => ballStyles.first,
    );
    final arena = core.wide;
    final sheet = arena ? _arenaBall : _ballSheets[style.id];
    if (sheet == null) return;
    // In the arena it is drawn on the finer grid of the picture.
    final pixel = arena ? _unit / arenaPixels : _pixel;
    // The ball stays where it is while the player aims: the dots show the
    // throw.
    final position = _shownBall;
    var shrink = 1.0;
    if (core.state == GameState.warping &&
        core.warpProgress < GameConfig.warpSwitch) {
      shrink = 1 - 0.85 * core.warpProgress / GameConfig.warpSwitch;
    }
    final squash = _squash;
    final row = squash < 0.07
        ? 0
        : squash < 0.2
        ? 1
        : 2;
    final turn =
        ((_ballRotation / (2 * math.pi) * _ballTurns).round() % _ballTurns +
            _ballTurns) %
        _ballTurns;
    final (cellWidth, cellHeight, heights) = arena
        ? (_arenaCellWidth, _arenaCellHeight, _arenaSquashHeights)
        : (_ballCellWidth, _ballCellHeight, _squashHeights);
    final width = cellWidth * pixel * shrink;
    final height = cellHeight * pixel * shrink;
    final x = _screenX(position.x);
    // On an island, the ball sits on the grass line exactly as the island
    // was drawn, dipping with it, and drops below it as it rolls over the
    // edge.
    final grounded =
        core.state == GameState.idle || core.state == GameState.aiming;
    final island = grounded ? core.standing : null;
    final surface = _rewinding < 1 ? null : _surfaces[island?.id];
    final bottom = surface != null
        ? (surface -
                  (position.y -
                          core.ballRadius -
                          island!.top +
                          core.heelOf(island) * (position.x - island.x)) *
                      _unit)
              .roundToDouble()
        : (_screenY(position.y) + core.ballRadius * _unit * shrink)
              .roundToDouble();
    final rect = Rect.fromLTWH(
      (x - width / 2).roundToDouble(),
      bottom - height,
      width,
      height,
    );
    final centerY = bottom - heights[row] / 2 * pixel * shrink;
    if (_wingSheets[style.id] case final wings? when !arena) {
      final rate = core.state == GameState.flying ? 14 : 6;
      final flap = (core.simulationTime * rate).floor() % _wingFlaps;
      canvas.drawImageRect(
        wings,
        Rect.fromLTWH(
          flap * _wingWidth * 1.0,
          0,
          _wingWidth * 1.0,
          _wingHeight * 1.0,
        ),
        Rect.fromLTWH(
          (x - _wingWidth / 2 * pixel * shrink).roundToDouble(),
          (centerY - _wingBallY * pixel * shrink).roundToDouble(),
          _wingWidth * pixel * shrink,
          _wingHeight * pixel * shrink,
        ),
        _pixelArt,
      );
    }
    final frost = core.frost;
    canvas.drawImageRect(
      sheet,
      Rect.fromLTWH(
        turn * cellWidth * 1.0,
        row * cellHeight * 1.0,
        cellWidth * 1.0,
        cellHeight * 1.0,
      ),
      rect,
      frost == 0
          ? _pixelArt
          : (Paint()
              ..filterQuality = FilterQuality.none
              ..colorFilter = ColorFilter.mode(
                Color.fromRGBO(200, 236, 255, 0.65 * frost),
                BlendMode.srcATop,
              )),
    );
    if (frost > 0) _drawFrost(canvas, rect, frost);
  }

  /// Ice creeps over a ball that stands still on Ice Peak: frost crystals
  /// grow on its outline and a glint sparkles on top.
  void _drawFrost(Canvas canvas, Rect ball, double frost) {
    final pixel = _pixel;
    const cells = 22;
    final count = (frost * 26).round();
    for (var i = 0; i < count; i++) {
      final a = i / 26 * 2 * math.pi + 0.4;
      final h = GameSession.hash(i * 37 + 5);
      final out = 0.5 + (h & 3) / 3 * 0.12;
      final x = ball.center.dx + math.cos(a) * out * cells * pixel;
      final y = ball.center.dy + math.sin(a) * out * cells * pixel;
      _dot.color = (h >> 4).isEven
          ? const Color(0xFFFFFFFF)
          : const Color(0xFF9ADFF7);
      canvas.drawRect(
        Rect.fromLTWH(
          (x / pixel).floorToDouble() * pixel,
          (y / pixel).floorToDouble() * pixel,
          pixel,
          pixel,
        ),
        _dot,
      );
      // Spikes of the bigger crystals.
      if (frost > 0.6 && i.isEven) {
        canvas.drawRect(
          Rect.fromLTWH(
            ((x + math.cos(a) * pixel * 1.5) / pixel).floorToDouble() * pixel,
            ((y + math.sin(a) * pixel * 1.5) / pixel).floorToDouble() * pixel,
            pixel,
            pixel,
          ),
          _dot,
        );
      }
    }
    if (frost > 0.3 && (core.simulationTime * 3).floor().isEven) {
      _dot.color = const Color(0xFFFFFFFF);
      final glint = Offset(
        ball.left + ball.width * 0.32,
        ball.top + ball.height * 0.22,
      );
      for (final (dx, dy) in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]) {
        canvas.drawRect(
          Rect.fromLTWH(
            (glint.dx / pixel + dx).floorToDouble() * pixel,
            (glint.dy / pixel + dy).floorToDouble() * pixel,
            pixel,
            pixel,
          ),
          _dot,
        );
      }
    }
  }
}
