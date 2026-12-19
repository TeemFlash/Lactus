import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/painting.dart'
    show TextPainter, TextSpan, TextStyle, FontWeight, Shadow;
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

  /// Whether home shows its painted sky; off when the player picked another
  /// backdrop, which then shows through behind the hill and the islands.
  bool skyBackdrop = true;
  bool _menuPaused = false;

  /// Short names painted above portals, set by the screen in the UI language.
  Map<WorldId, String> portalLabels = const {
    WorldId.home: 'HOME',
    WorldId.rails: 'RAILS',
    WorldId.comic: 'COMIC',
  };
  final _labelCache = <String, TextPainter>{};

  /// Pixels across the screen in Pixel Lands: the grid of the painted
  /// picture, so the ball and portals match the islands and the hill.
  static const pixelWorldWidth = 270;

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
  WorldId _lastWorld = WorldId.home;
  int? _lastPortal;
  int _lastTouchdowns = 0;
  bool _lastFeedbackVisible = false;
  final _ballImages = <String, Image>{};
  final _backdrops = <WorldId, WorldPicture>{};
  final _ballSources = <String, Rect>{};
  final _islandSprites = <String, IslandSprite>{};
  double _ballRotation = 0;

  bool get feedbackVisible =>
      core.lastAward != null &&
      core.simulationTime - core.awardTime < GameConfig.feedbackTime;

  final _ballPaint = Paint()..filterQuality = FilterQuality.medium;
  final _ink = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final _dot = Paint();
  final _sprite = Paint()..filterQuality = FilterQuality.none;

  double get worldHeight =>
      hasLayout && size.x > 0 ? GameConfig.worldWidth * size.y / size.x : 0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // Painted backdrops load in the background; until then (or without
    // one) a world is drawn in code.
    unawaited(loadBackdrops());
    await Future.wait(
      ballStyles.map((style) async {
        final data = await rootBundle.load(style.asset);
        final codec = await instantiateImageCodec(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          targetWidth: 256,
          targetHeight: 256,
        );
        final frame = await codec.getNextFrame();
        codec.dispose();
        _ballImages[style.id] = frame.image;
        final inset = frame.image.width * GameConfig.ballSpriteInset;
        _ballSources[style.id] = Rect.fromLTRB(
          inset,
          inset,
          frame.image.width - inset,
          frame.image.height - inset,
        );
      }),
    );
  }

  /// How many generated islands are cached as GPU sprites right now.
  @visibleForTesting
  int get islandSpriteCount => _islandSprites.length;

  /// The painted picture of [world], once it has loaded.
  @visibleForTesting
  WorldPicture? backdropFor(WorldId world) => _backdrops[world];

  Future<void> loadBackdrops() async {
    for (final world in WorldId.values) {
      if (_backdrops.containsKey(world)) continue;
      try {
        final picture = await loadWorldPicture(
          'assets/worlds/${world.name}.jpg',
        );
        if (_disposed) {
          picture.dispose();
        } else {
          _backdrops[world] = picture;
        }
      } catch (_) {
        // No picture for this world.
      }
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
          core.world != _lastWorld ||
          core.portal?.id != _lastPortal ||
          core.touchdowns != _lastTouchdowns ||
          feedbackVisible != _lastFeedbackVisible ||
          (trackClock && core.simulationTime.floor() != _lastClockSecond)) {
        changes.value++;
      }
      _lastClockSecond = core.simulationTime.floor();
      _lastState = core.state;
      _lastWorld = core.world;
      _lastPortal = core.portal?.id;
      _lastTouchdowns = core.touchdowns;
      _lastFeedbackVisible = feedbackVisible;
    }
  }

  @override
  void onDispose() {
    _disposed = true;
    changes.dispose();
    for (final image in _ballImages.values) {
      image.dispose();
    }
    for (final backdrop in _backdrops.values) {
      backdrop.dispose();
    }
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

  /// Darkens the hill and the islands over the night backdrop.
  Color? get _nightTint => core.world.isHome && darkBackground && !skyBackdrop
      ? const Color(0xFF66718C)
      : null;

  @override
  void renderTree(Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return super.renderTree(canvas);
    _paintBackdrop(canvas);
    _paintIslands(canvas);
    if (core.world.isHome) {
      _renderPixelated(canvas);
    } else {
      super.renderTree(canvas);
    }
    _renderOverlay(canvas);
  }

  void _paintBackdrop(Canvas canvas) {
    final screen = Size(size.x, size.y);
    final backdrop = _backdrops[core.world];
    if (backdrop != null) {
      paintWorldPicture(
        canvas,
        screen,
        backdrop,
        camera: core.cameraBottom,
        unit: _unit,
        sky: !core.world.isHome || skyBackdrop,
        groundTint: _nightTint,
      );
      return;
    }
    paintWorldBackground(
      canvas,
      screen,
      core.world,
      camera: core.cameraBottom,
      unit: _unit,
      time: core.simulationTime,
    );
  }

  /// Islands are pixel art at the picture's own grid and stay crisp.
  void _paintIslands(Canvas canvas) {
    final unit = _unit;
    const ppu = GameConfig.islandPixelsPerUnit;
    final pixel = unit / ppu;
    final live = <String>{};
    final tint = _nightTint;
    _sprite.colorFilter = tint == null
        ? null
        : ColorFilter.mode(tint, BlendMode.modulate);
    for (final island in core.islands) {
      final width = (island.halfWidth * 2 * ppu).round();
      final key = '${core.world.name}:${island.seed}:$width';
      live.add(key);
      final sprite = _islandSprites[key] ??= rasterizeIsland(
        generateIsland(
          seed: island.seed,
          width: width,
          style: islandStyles[core.world]!,
        ),
      );
      final age = core.simulationTime - island.landTime;
      final dip = age >= 0 && age < GameConfig.islandDipTime
          ? GameConfig.islandDip *
                math.sin(age / GameConfig.islandDipTime * math.pi) *
                (1 - age / GameConfig.islandDipTime)
          : 0.0;
      final left = (island.x * unit - sprite.originX * pixel).roundToDouble();
      final top =
          (size.y -
                  (island.top - dip - core.cameraBottom) * unit -
                  sprite.surfaceY * pixel)
              .roundToDouble();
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
    // Islands left far below (or from another world) are freed.
    _islandSprites.removeWhere((key, sprite) {
      if (live.contains(key)) return false;
      sprite.dispose();
      return true;
    });
  }

  /// Draws the ball and portals small, then scales them up without
  /// smoothing: real pixels that match the painted world.
  void _renderPixelated(Canvas canvas) {
    final scale = pixelWorldWidth / size.x;
    const width = pixelWorldWidth;
    final height = math.max(1, (size.y * scale).ceil());
    final recorder = PictureRecorder();
    final small = Canvas(recorder);
    small.scale(scale);
    super.renderTree(small);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Rect.fromLTWH(0, 0, width / scale, height / scale),
      Paint()..filterQuality = FilterQuality.none,
    );
    image.dispose();
    picture.dispose();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (size.x <= 0 || size.y <= 0) return;
    final unit = _unit;
    final pull = core.state == GameState.aiming
        ? core.drag * (GameConfig.aimStretch / GameConfig.maxDrag)
        : const Vec2.zero();

    // The world points up, while Flutter's canvas points down.
    canvas.save();
    canvas.translate(0, size.y);
    canvas.scale(unit, -unit);
    canvas.translate(0, -core.cameraBottom);
    for (var i = 0; i < _preview.length; i++) {
      final fade = 1 - i / GameConfig.previewDots;
      _drawAimDot(canvas, Offset(_preview[i].x, _preview[i].y), fade);
    }
    final portal = core.portal;
    if (portal != null) {
      paintPortal(
        canvas,
        portal,
        age: core.portalAge,
        time: core.simulationTime,
      );
    }
    if (core.warpPortal case final warp?
        when core.warpProgress < GameConfig.warpSwitch) {
      paintPortal(
        canvas,
        warp,
        age: GameConfig.portalAppearTime,
        time: core.simulationTime,
      );
    }
    _drawDust(canvas);
    final position = core.ball.position + pull;
    _drawBallTrail(canvas);
    var radius = GameConfig.ballRadius;
    if (core.state == GameState.warping &&
        core.warpProgress < GameConfig.warpSwitch) {
      radius *= 1 - 0.85 * core.warpProgress / GameConfig.warpSwitch;
    }
    _drawBall(
      canvas,
      Offset(position.x, position.y),
      radius: radius,
      squash: _squash,
    );
    canvas.restore();
  }

  /// Squash right after a touchdown, as if the ball were soft.
  double get _squash {
    final age = core.simulationTime - core.landTime;
    if (core.state != GameState.idle || age < 0) return 0;
    if (age >= GameConfig.squashTime) return 0;
    final k = 1 - age / GameConfig.squashTime;
    return GameConfig.squashAmount * k * k;
  }

  /// A puff of grass and soil where the ball lands.
  void _drawDust(Canvas canvas) {
    final age = core.simulationTime - core.landTime;
    if (age < 0 || age > 0.35) return;
    final base = core.launchOrigin - const Vec2(0, GameConfig.ballRadius);
    final colors = switch (core.world) {
      WorldId.home => const [Color(0xFF5CD483), Color(0xFF946D50)],
      WorldId.rails => const [Color(0xFFFFFFFF), Color(0xFFFFD21F)],
      WorldId.comic => const [Color(0xFFFF3EA5), Color(0xFF22E6FF)],
    };
    final k = age / 0.35;
    for (var i = 0; i < 6; i++) {
      final side = i.isEven ? 1.0 : -1.0;
      final speed = 0.6 + hash01(core.touchdowns, i, 91) * 0.9;
      final rise = 0.15 + hash01(core.touchdowns, i, 92) * 0.35;
      final at = Offset(
        base.x + side * speed * k,
        base.y + rise * math.sin(k * math.pi),
      );
      _dot.color = colors[i % 2].withValues(alpha: 1 - k);
      final s = 0.09 * (1 - k * 0.5);
      canvas.drawRect(Rect.fromCenter(center: at, width: s, height: s), _dot);
    }
  }

  void _drawAimDot(Canvas canvas, Offset center, double fade) {
    final radius = GameConfig.previewDotRadius * fade;
    final alpha = GameConfig.previewOpacity * fade;
    switch (core.world) {
      case WorldId.home:
        // Square pixels, light on the sky and dark on the hill alike.
        _dot.color = const Color(0xFF12301F).withValues(alpha: alpha + 0.2);
        canvas.drawRect(
          Rect.fromCenter(
            center: center,
            width: radius * 3.6,
            height: radius * 3.6,
          ),
          _dot,
        );
        _dot.color = const Color(0xFFFFF6C8).withValues(alpha: alpha + 0.2);
        canvas.drawRect(
          Rect.fromCenter(
            center: center,
            width: radius * 2.4,
            height: radius * 2.4,
          ),
          _dot,
        );
      case WorldId.rails:
        // Coins along the run.
        _dot.color = const Color(0xFFB8860B).withValues(alpha: fade);
        canvas.drawCircle(center, radius * 1.9, _dot);
        _dot.color = const Color(0xFFFFD21F).withValues(alpha: fade);
        canvas.drawCircle(center, radius * 1.5, _dot);
      case WorldId.comic:
        _dot.color = const Color(0xFFFF2E9A).withValues(alpha: alpha);
        canvas.drawCircle(
          center + const Offset(0.04, -0.03),
          radius * 1.3,
          _dot,
        );
        _dot.color = const Color(0xFF22E6FF).withValues(alpha: alpha);
        canvas.drawCircle(center, radius * 1.3, _dot);
    }
  }

  void _drawBallTrail(Canvas canvas) {
    if (core.state != GameState.flying) return;
    final v = core.ball.velocity;
    final p = core.ball.position;
    switch (core.world) {
      case WorldId.home:
        return;
      case WorldId.rails:
        for (var i = 4; i >= 1; i--) {
          _dot.color = const Color(0xFFFFFFFF)
              .withValues(alpha: 0.12 * (5 - i));
          final at = p - v * (0.018 * i);
          canvas.drawCircle(
            Offset(at.x, at.y),
            GameConfig.ballRadius * (1 - 0.12 * i),
            _dot,
          );
        }
      case WorldId.comic:
        for (final (color, k) in [(0xFFFF3EA5, 0.035), (0xFF22E6FF, 0.018)]) {
          final at = p - v * k;
          _drawBall(
            canvas,
            Offset(at.x, at.y),
            radius: GameConfig.ballRadius,
            tint: Color(color).withValues(alpha: 0.6),
          );
        }
    }
  }

  Offset _toScreen(double x, double y) {
    final unit = _unit;
    return Offset(x * unit, size.y - (y - core.cameraBottom) * unit);
  }

  void _renderOverlay(Canvas canvas) {
    if (core.portal case final portal?) {
      final appear = (core.portalAge / GameConfig.portalAppearTime).clamp(
        0.0,
        1.0,
      );
      final label = _label(portal.destination);
      final anchor = _toScreen(portal.x, portal.y + portal.radius + 0.25);
      canvas.save();
      canvas.translate(anchor.dx, anchor.dy);
      canvas.scale(appear);
      label.paint(canvas, Offset(-label.width / 2, -label.height));
      canvas.restore();
    }
    if (core.warpPortal case final warp? when core.state == GameState.warping) {
      paintWarpTransition(
        canvas,
        Size(size.x, size.y),
        warp.destination,
        t: core.warpProgress,
        portal: _toScreen(warp.x, warp.y),
      );
    }
  }

  TextPainter _label(WorldId world) {
    final text = portalLabels[world] ?? world.name.toUpperCase();
    final key = '${world.name}:$text';
    return _labelCache[key] ??= TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: switch (world) {
            WorldId.home => 'PressStart2P',
            WorldId.comic => 'Bangers',
            _ => null,
          },
          fontSize: world.isHome ? 11 : 16,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          color: const Color(0xFFFFFFFF),
          shadows: const [
            Shadow(
              color: Color(0xCC000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  void _drawBall(
    Canvas canvas,
    Offset center, {
    double radius = GameConfig.ballRadius,
    double squash = 0,
    Color? tint,
  }) {
    final ballImage = _ballImages[selectedBallId] ?? _ballImages['classic'];
    final source = _ballSources[selectedBallId] ?? _ballSources['classic'];
    if (ballImage == null || source == null || radius <= 0) return;
    final r = radius;
    final paint = tint == null
        ? _ballPaint
        : (Paint()..colorFilter = ColorFilter.mode(tint, BlendMode.srcATop));
    canvas.save();
    // Squash about the point that touches the ground.
    canvas.translate(center.dx, center.dy - r * squash);
    canvas.scale(1 + squash * 0.6, 1 - squash);
    canvas.scale(1, -1);
    canvas.rotate(_ballRotation);
    canvas.drawImageRect(
      ballImage,
      source,
      Rect.fromCircle(center: Offset.zero, radius: r),
      paint,
    );
    canvas.restore();
    if (tint == null && core.world == WorldId.comic) {
      _ink
        ..color = const Color(0xFF111111)
        ..strokeWidth = 0.06;
      canvas.drawCircle(center, r, _ink);
    }
  }
}
