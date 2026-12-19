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
  bool _menuPaused = false;

  /// Short names painted above portals, set by the screen in the UI language.
  Map<WorldId, String> portalLabels = const {
    WorldId.home: 'HOME',
    WorldId.pixel: 'PIXEL',
    WorldId.rails: 'RAILS',
    WorldId.comic: 'COMIC',
  };
  final _labelCache = <String, TextPainter>{};

  /// Horizontal resolution of the 16-bit world before it is scaled up.
  static const pixelWorldWidth = 240;

  WorldPalette get palette => switch (core.world) {
    WorldId.home => darkBackground ? homeNightPalette : homePalette,
    final world => worldPalettes[world]!,
  };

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
  bool _lastFeedbackVisible = false;
  final _ballImages = <String, Image>{};
  final _backdrops = <WorldId, WorldPicture>{};
  final _ballSources = <String, Rect>{};
  double _ballRotation = 0;

  bool get feedbackVisible =>
      core.lastAward != null &&
      core.simulationTime - core.awardTime < GameConfig.feedbackTime;

  final _rim = Paint()
    ..color = const Color(GameConfig.rimColor)
    ..style = PaintingStyle.stroke
    ..strokeWidth = GameConfig.rimStroke
    ..strokeCap = StrokeCap.round;
  final _net = Paint()
    ..color = const Color(GameConfig.netColor)
    ..style = PaintingStyle.stroke
    ..strokeWidth = GameConfig.netStroke
    ..strokeCap = StrokeCap.round;
  final _ballPaint = Paint()..filterQuality = FilterQuality.medium;
  final _ink = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final _dot = Paint();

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

  Future<void> loadBackdrops() async {
    for (final world in WorldId.values.where((world) => !world.isHome)) {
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
          feedbackVisible != _lastFeedbackVisible ||
          (trackClock && core.simulationTime.floor() != _lastClockSecond)) {
        changes.value++;
      }
      _lastClockSecond = core.simulationTime.floor();
      _lastState = core.state;
      _lastWorld = core.world;
      _lastPortal = core.portal?.id;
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
    super.onDispose();
  }

  @override
  Color backgroundColor() => transparentBackground
      ? const Color(0x00000000)
      : const Color(GameConfig.backgroundColor);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (size.x <= 0 || size.y <= 0) return;
    final unitsToPixels = size.x / GameConfig.worldWidth;
    final pull = core.state == GameState.aiming
        ? core.drag * (GameConfig.aimStretch / GameConfig.maxDrag)
        : const Vec2.zero();

    // The world points up, while Flutter's canvas points down.
    canvas.save();
    canvas.translate(0, size.y);
    canvas.scale(unitsToPixels, -unitsToPixels);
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
        drawBall: (canvas, center, radius) =>
            _drawBall(canvas, center, radius: radius),
      );
    }
    if (core.warpPortal case final warp?
        when core.warpProgress < GameConfig.warpSwitch) {
      paintPortal(
        canvas,
        warp,
        age: GameConfig.portalAppearTime,
        time: core.simulationTime,
        drawBall: (canvas, center, radius) =>
            _drawBall(canvas, center, radius: radius),
      );
    }
    _drawHoops(canvas, pull, foreground: false);
    final position = core.ball.position + pull;
    _drawBallTrail(canvas);
    var radius = GameConfig.ballRadius;
    if (core.state == GameState.warping &&
        core.warpProgress < GameConfig.warpSwitch) {
      radius *= 1 - 0.85 * core.warpProgress / GameConfig.warpSwitch;
    }
    _drawBall(canvas, Offset(position.x, position.y), radius: radius);
    _drawHoops(canvas, pull, foreground: true);
    canvas.restore();
  }

  void _drawAimDot(Canvas canvas, Offset center, double fade) {
    final radius = GameConfig.previewDotRadius * fade;
    final alpha = GameConfig.previewOpacity * fade;
    switch (core.world) {
      case WorldId.home:
        _dot.color = palette.dot.withValues(alpha: alpha);
        canvas.drawCircle(center, radius, _dot);
      case WorldId.pixel:
        _dot.color = palette.dot.withValues(alpha: alpha + 0.2);
        canvas.drawRect(
          Rect.fromCenter(
            center: center,
            width: radius * 3,
            height: radius * 3,
          ),
          _dot,
        );
      case WorldId.rails:
        // Coins along the run.
        _dot.color = const Color(0xFFB8860B).withValues(alpha: fade);
        canvas.drawCircle(center, radius * 1.9, _dot);
        _dot.color = palette.dot.withValues(alpha: fade);
        canvas.drawCircle(center, radius * 1.5, _dot);
      case WorldId.comic:
        _dot.color = const Color(0xFFFF2E9A).withValues(alpha: alpha);
        canvas.drawCircle(
          center + const Offset(0.04, -0.03),
          radius * 1.3,
          _dot,
        );
        _dot.color = palette.dot.withValues(alpha: alpha);
        canvas.drawCircle(center, radius * 1.3, _dot);
    }
  }

  void _drawBallTrail(Canvas canvas) {
    if (core.state != GameState.flying) return;
    final v = core.ball.velocity;
    final p = core.ball.position;
    switch (core.world) {
      case WorldId.home || WorldId.pixel:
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

  @override
  void renderTree(Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return super.renderTree(canvas);
    if (core.world == WorldId.pixel ||
        (core.state == GameState.warping &&
            core.warpPortal?.destination == WorldId.pixel &&
            core.warpProgress >= GameConfig.warpSwitch)) {
      _renderPixelated(canvas);
    } else {
      _renderScene(canvas);
    }
    _renderOverlay(canvas);
  }

  void _renderScene(Canvas canvas, {bool background = true}) {
    if (background && !_paintBackdrop(canvas)) {
      paintWorldBackground(
        canvas,
        Size(size.x, size.y),
        core.world,
        camera: core.cameraBottom,
        unit: size.x / GameConfig.worldWidth,
        time: core.simulationTime,
      );
    }
    super.renderTree(canvas);
  }

  /// Draws the world's picture from `assets/worlds/` when there is one.
  bool _paintBackdrop(Canvas canvas) {
    final backdrop = _backdrops[core.world];
    if (backdrop == null) return false;
    paintWorldPicture(
      canvas,
      Size(size.x, size.y),
      backdrop,
      camera: core.cameraBottom,
      unit: size.x / GameConfig.worldWidth,
    );
    return true;
  }

  /// Draws the scene small, then scales it up without smoothing: real
  /// 16-bit pixels for the ball, hoops and backdrop alike.
  void _renderPixelated(Canvas canvas) {
    final scale = pixelWorldWidth / size.x;
    final width = pixelWorldWidth;
    final height = math.max(1, (size.y * scale).ceil());
    final recorder = PictureRecorder();
    final small = Canvas(recorder);
    small.scale(scale);
    // A painted picture keeps its own detail; only the court is pixelated.
    final painted = _paintBackdrop(canvas);
    _renderScene(small, background: !painted);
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

  Offset _toScreen(double x, double y) {
    final unit = size.x / GameConfig.worldWidth;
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
      final seat = core.launchHoop.position;
      paintWarpTransition(
        canvas,
        Size(size.x, size.y),
        warp.destination,
        t: core.warpProgress,
        portal: _toScreen(warp.x, warp.y),
        arrival: _toScreen(seat.x, seat.y - GameConfig.ballSeatDepth),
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
            WorldId.pixel => 'PressStart2P',
            WorldId.comic => 'Bangers',
            _ => null,
          },
          fontSize: world == WorldId.pixel ? 11 : 16,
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

  void _drawHoops(Canvas canvas, Vec2 pull, {required bool foreground}) {
    final caught =
        core.state == GameState.caught &&
        identical(core.ballHoop, core.activeHoop);
    final progress = core.catchProgress;
    final promote = caught ? _easeOut(progress) : 0.0;
    _drawHoop(
      canvas,
      core.launchHoop,
      activation: 1,
      opacity: 1,
      pull: pull,
      foreground: foreground,
    );
    _drawHoop(
      canvas,
      core.activeHoop,
      activation: 1,
      opacity: 1,
      foreground: foreground,
    );
    final appeared = _easeOut(
      (core.spawnElapsed / GameConfig.hoopAppearTime).clamp(0.0, 1.0),
    );
    final shift = (1 - appeared) * GameConfig.hoopAppearOffset;
    _drawHoop(
      canvas,
      core.nextHoop,
      activation: promote,
      foreground: foreground,
      opacity:
          appeared *
          (GameConfig.ghostOpacity + (1 - GameConfig.ghostOpacity) * promote),
      offset: Vec2(core.nextHoop.id.isEven ? shift : -shift, shift),
    );
  }

  double _easeOut(double t) => 1 - math.pow(1 - t, 3).toDouble();

  void _drawHoop(
    Canvas canvas,
    Hoop hoop, {
    required double activation,
    required double opacity,
    required bool foreground,
    Vec2 offset = const Vec2.zero(),
    Vec2 pull = const Vec2.zero(),
  }) {
    final isLaunch = identical(hoop, core.launchHoop);
    final age = core.simulationTime - hoop.impactTime;
    final impulse = hoop.impactTime >= 0 && age >= 0
        ? math.exp(-GameConfig.netSpringDecay * age) *
              math.sin(GameConfig.netSpringFrequency * age) *
              (isLaunch && core.state == GameState.flying ? -1 : 1)
        : 0.0;
    final strength = (hoop.impactVelocity.length / GameConfig.vMax).clamp(
      0.0,
      1.0,
    );
    final relativeBall = core.ball.position + pull - hoop.position;
    final hasBall = identical(core.ballHoop, hoop);
    final stretch = GameConfig.netStretchAmount * impulse * strength;
    final sway = hasBall
        ? relativeBall.x
        : GameConfig.netSwayAmount *
              impulse *
              (hoop.impactVelocity.x / GameConfig.vMax).clamp(-1.0, 1.0);
    final cupRadius = GameConfig.ballRadius + GameConfig.netStroke;
    // The loaded net must always wrap below the ball, even at maximum deflection.
    final depth = math.max(
      GameConfig.netDepth + stretch,
      hasBall ? -relativeBall.y + cupRadius : cupRadius,
    );
    // During free flight the visible rim must still match its fixed colliders.
    final tilt = hasBall && core.state != GameState.flying
        ? math
              .atan2(sway, depth)
              .clamp(-GameConfig.hoopSwayTiltMax, GameConfig.hoopSwayTiltMax)
        : 0.0;
    final cosine = math.cos(tilt);
    final sine = math.sin(tilt);
    final worldCupY = hasBall ? relativeBall.y : -depth + cupRadius;
    // Keep the cup around the same ball while its rim and attachments rotate.
    final cupX = sway * cosine + worldCupY * sine;
    final cupY = -sway * sine + worldCupY * cosine;
    final localDepth = math.max(depth, -cupY + cupRadius);
    final half =
        GameConfig.hoopOpening /
        2 *
        (1 + GameConfig.rimPulseAmount * impulse * strength);
    final colors = palette;
    _rim.color = Color.lerp(
      colors.ghost,
      foreground ? colors.rim : colors.rimBack,
      activation,
    )!.withValues(alpha: opacity);
    _net.color = Color.lerp(
      colors.ghost,
      colors.net,
      activation,
    )!.withValues(alpha: opacity);
    final outline = colors.outline;
    if (outline != null) {
      _ink.color = outline.withValues(alpha: opacity);
    }
    canvas.save();
    canvas.translate(hoop.position.x + offset.x, hoop.position.y + offset.y);
    canvas.rotate(tilt);
    final rimBounds = Rect.fromCenter(
      center: Offset.zero,
      width: half * 2,
      height: GameConfig.rimEllipseHeight,
    );
    // Only a ball that entered the mouth belongs behind the front weave.
    if (foreground == hasBall) {
      final cupHeight = localDepth + cupY;
      double tangentAngle(double anchorX, double side) {
        final x = (anchorX - cupX) / cupRadius;
        final y = -cupY / cupHeight;
        final distance = math.sqrt(x * x + y * y);
        return math.atan2(y, x) + side * math.acos((1 / distance).clamp(-1, 1));
      }

      final leftAngle = tangentAngle(-half, 1);
      final rightAngle = tangentAngle(half, -1);
      final sweep = (rightAngle - leftAngle) % (2 * math.pi);
      // Tangent cords and the lower cup enclose the ball even on angled entries.
      final outline = Path()
        ..moveTo(-half, 0)
        ..lineTo(
          cupX + cupRadius * math.cos(leftAngle),
          cupY + cupHeight * math.sin(leftAngle),
        )
        ..arcTo(
          Rect.fromCenter(
            center: Offset(cupX, cupY),
            width: cupRadius * 2,
            height: cupHeight * 2,
          ),
          leftAngle,
          sweep,
          false,
        )
        ..lineTo(half, 0);
      canvas.save();
      canvas.clipPath(
        Path.from(outline)
          ..arcTo(rimBounds, 0, -math.pi, false)
          ..close(),
      );
      final spacing = 2 * half / GameConfig.netStrands;
      for (
        var strand = -GameConfig.netStrands;
        strand <= GameConfig.netStrands;
        strand++
      ) {
        final topX = strand * spacing;
        canvas.drawLine(
          Offset(topX, 0),
          Offset(topX + half + cupX, -localDepth),
          _net,
        );
        canvas.drawLine(
          Offset(topX, 0),
          Offset(topX - half + cupX, -localDepth),
          _net,
        );
      }
      canvas.restore();
      if (colors.outline != null) {
        _ink.strokeWidth = GameConfig.netStroke * 2.6;
        canvas.drawPath(outline, _ink);
      }
      canvas.drawPath(outline, _net);
    }
    // Y points up: the upper/back semicircle is behind the ball.
    if (colors.outline != null) {
      _ink.strokeWidth = GameConfig.rimStroke * 1.7;
      canvas.drawArc(rimBounds, foreground ? math.pi : 0, math.pi, false, _ink);
    }
    canvas.drawArc(rimBounds, foreground ? math.pi : 0, math.pi, false, _rim);
    canvas.restore();
  }

  void _drawBall(
    Canvas canvas,
    Offset center, {
    double radius = GameConfig.ballRadius,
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
    canvas.translate(center.dx, center.dy);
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
