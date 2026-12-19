import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../config/game_config.dart';
import '../game_core/game_session.dart';
import '../data/customization_catalog.dart';
import 'art/island_pixels.dart';
import 'art/island_sprites.dart';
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

  void restart() {
    core.reset();
    _ballRotation = 0;
    activePointer = null;
    _preview = const [];
    changes.value++;
  }

  final bool debugInput;
  final core = GameSession();
  final changes = ValueNotifier<int>(0);
  final pointerEvents = <String>[];
  int? activePointer;
  List<Vec2> _preview = const [];
  GameState _lastState = GameState.idle;
  int? _lastPortal;
  int _lastTouchdowns = 0;
  bool _lastFeedbackVisible = false;
  final _ballSheets = <String, Image>{};
  final _wingSheets = <String, Image>{};
  Image? _portalSheet;
  Image? _portalArrow;
  WorldPicture? _backdrop;
  final _islandSprites = <String, IslandSprite>{};

  /// Where each island's grass line was drawn this frame, in screen pixels.
  final _surfaces = <int, double>{};
  double _ballRotation = 0;

  bool get feedbackVisible =>
      core.lastAward != null &&
      core.simulationTime - core.awardTime < GameConfig.feedbackTime;

  final _dot = Paint()..isAntiAlias = false;
  final _sprite = Paint()..filterQuality = FilterQuality.none;
  final _pixelArt = Paint()..filterQuality = FilterQuality.none;

  double get worldHeight =>
      hasLayout && size.x > 0 ? GameConfig.worldWidth * size.y / size.x : 0;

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
      _load('assets/images/portal.png').then((image) => _portalSheet = image),
      _load('assets/images/portal_arrow.png')
          .then((image) => _portalArrow = image),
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
    if (activePointer == null && !paused && isLoaded) {
      if (core.state == GameState.gameOver) {
        final previousCamera = core.cameraBottom;
        core.reset();
        _ballRotation = 0;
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

  @override
  void update(double dt) {
    super.update(dt);
    core.update(dt);
    if (core.state == GameState.flying) {
      _ballRotation += core.ball.velocity.x * GameConfig.ballSpin * dt;
    } else if (core.state == GameState.warping &&
        core.warpProgress < GameConfig.warpSwitch) {
      _ballRotation += 14 * dt;
    }
    // Flame calls update(0) during layout; notify the HUD on a frame tick.
    if (dt > 0) {
      if (debugInput ||
          core.state != _lastState ||
          core.state == GameState.warping ||
          core.portal?.id != _lastPortal ||
          core.touchdowns != _lastTouchdowns ||
          feedbackVisible != _lastFeedbackVisible ||
          (trackClock && core.simulationTime.floor() != _lastClockSecond)) {
        changes.value++;
      }
      _lastClockSecond = core.simulationTime.floor();
      _lastState = core.state;
      _lastPortal = core.portal?.id;
      _lastTouchdowns = core.touchdowns;
      _lastFeedbackVisible = feedbackVisible;
    }
  }

  @override
  void onDispose() {
    _disposed = true;
    changes.dispose();
    for (final image in [..._ballSheets.values, ..._wingSheets.values]) {
      image.dispose();
    }
    _portalSheet?.dispose();
    _portalArrow?.dispose();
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

  double get _unit => size.x / GameConfig.worldWidth;

  /// Screen pixels per art pixel.
  double get _pixel => _unit / GameConfig.islandPixelsPerUnit;

  /// Darkens the hill and the islands over the night backdrop.
  Color? get _nightTint =>
      darkBackground && !skyBackdrop ? const Color(0xFF66718C) : null;

  double _screenX(double x) => x * _unit;
  double _screenY(double y) => size.y - (y - core.cameraBottom) * _unit;

  @override
  void renderTree(Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return super.renderTree(canvas);
    _paintBackdrop(canvas);
    _paintIslands(canvas);
    super.renderTree(canvas);
    if (core.state == GameState.warping) {
      paintWarpTransition(canvas, Size(size.x, size.y), t: core.warpProgress);
    }
  }

  void _paintBackdrop(Canvas canvas) {
    final backdrop = _backdrop;
    if (backdrop == null) return;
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
    for (final island in core.islands) {
      final width = (island.halfWidth * 2 * ppu).round();
      final key = '${island.seed}:$width';
      live.add(key);
      final sprite = _islandSprites[key] ??= rasterizeIsland(
        generateIsland(seed: island.seed, width: width),
      );
      final left = (island.x * unit - sprite.originX * pixel).roundToDouble();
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
        image.width * pixel,
        image.height * pixel,
      );
      if (rect.bottom < 0 || rect.top > size.y) continue;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        rect,
        _sprite,
      );
    }
    // Islands left far below are freed.
    _islandSprites.removeWhere((key, sprite) {
      if (live.contains(key)) return false;
      sprite.dispose();
      return true;
    });
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (size.x <= 0 || size.y <= 0) return;
    for (var i = 0; i < _preview.length; i++) {
      _drawAimDot(canvas, _preview[i], 1 - i / GameConfig.previewDots);
    }
    if (core.portal case final portal?) {
      _drawPortal(canvas, portal, age: core.portalAge);
    }
    if (core.warpPortal case final warp?
        when core.warpProgress < GameConfig.warpSwitch) {
      _drawPortal(canvas, warp, age: GameConfig.portalAppearTime);
    }
    _drawDust(canvas);
    _drawBall(canvas);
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
    final base = core.launchOrigin - const Vec2(0, GameConfig.ballRadius);
    const colors = [Color(0xFF5CD483), Color(0xFF946D50)];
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
    final size = math.max(3, (2 + 5 * fade).round());
    final alpha = math.min(1.0, GameConfig.previewOpacity * fade + 0.3);
    _dot.color = const Color(0xFF12301F).withValues(alpha: alpha);
    final outer = _artSquare(at, size);
    canvas.drawRect(outer, _dot);
    _dot.color = const Color(0xFFFFF6C8).withValues(alpha: alpha);
    canvas.drawRect(outer.deflate(_pixel), _dot);
  }

  static const _portalCell = 56;
  static const _portalLoop = 12;
  static const _portalOpening = 6;

  void _drawPortal(Canvas canvas, Portal portal, {required double age}) {
    final sheet = _portalSheet;
    if (sheet == null) return;
    final pixel = _pixel;
    final opening = age < GameConfig.portalAppearTime;
    final index = opening
        ? (age / GameConfig.portalAppearTime * _portalOpening).floor().clamp(
            0,
            _portalOpening - 1,
          )
        : (core.simulationTime * 12).floor() % _portalLoop;
    const cell = _portalCell * 1.0;
    final side = cell * pixel;
    final center = Offset(_screenX(portal.x), _screenY(portal.y));
    final rect = Rect.fromLTWH(
      (center.dx - side / 2).roundToDouble(),
      (center.dy - side / 2).roundToDouble(),
      side,
      side,
    );
    canvas.drawImageRect(
      sheet,
      Rect.fromLTWH(index * cell, opening ? cell : 0, cell, cell),
      rect,
      _pixelArt,
    );
    // A double chevron bobs above it: this portal takes the ball up.
    final arrow = _portalArrow;
    if (opening || arrow == null || core.state == GameState.warping) return;
    final bob = (math.sin(core.simulationTime * 5) * 1.5).roundToDouble();
    final width = arrow.width * pixel;
    final height = arrow.height * pixel;
    canvas.drawImageRect(
      arrow,
      Rect.fromLTWH(0, 0, arrow.width.toDouble(), arrow.height.toDouble()),
      Rect.fromLTWH(
        (center.dx - width / 2).roundToDouble(),
        (rect.top + (2 - bob) * pixel - height).roundToDouble(),
        width,
        height,
      ),
      _pixelArt,
    );
  }

  // The ball sheets of tool/pixel_balls.py.
  static const _ballCellWidth = 26;
  static const _ballCellHeight = 22;
  static const _ballTurns = 16;
  static const _squashHeights = [22, 19, 16];
  static const _wingWidth = 66;
  static const _wingHeight = 34;
  static const _wingBallY = 18;
  static const _wingFlaps = 4;

  void _drawBall(Canvas canvas) {
    final style = ballStyles.firstWhere(
      (style) => style.id == selectedBallId,
      orElse: () => ballStyles.first,
    );
    final sheet = _ballSheets[style.id];
    if (sheet == null) return;
    final pixel = _pixel;
    final aiming = core.state == GameState.aiming;
    final pull = aiming
        ? core.drag * (GameConfig.aimStretch / GameConfig.maxDrag)
        : const Vec2.zero();
    final position = core.ball.position + pull;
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
    final width = _ballCellWidth * pixel * shrink;
    final height = _ballCellHeight * pixel * shrink;
    final x = _screenX(position.x);
    // Resting on an island, the ball sits on the grass line exactly as the
    // island was drawn, dipping with it.
    final surface = core.state == GameState.idle
        ? _surfaces[core.standing?.id]
        : null;
    final bottom =
        surface ??
        (_screenY(position.y) + GameConfig.ballRadius * _unit * shrink)
            .roundToDouble();
    final rect = Rect.fromLTWH(
      (x - width / 2).roundToDouble(),
      bottom - height,
      width,
      height,
    );
    final centerY = bottom - _squashHeights[row] / 2 * pixel * shrink;
    if (_wingSheets[style.id] case final wings?) {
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
    canvas.drawImageRect(
      sheet,
      Rect.fromLTWH(
        turn * _ballCellWidth * 1.0,
        row * _ballCellHeight * 1.0,
        _ballCellWidth * 1.0,
        _ballCellHeight * 1.0,
      ),
      rect,
      _pixelArt,
    );
  }
}
