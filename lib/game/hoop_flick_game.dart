import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../config/game_config.dart';
import '../game_core/game_session.dart';
import '../data/customization_catalog.dart';
import '../ui/theme/comic_theme.dart';
import 'ball_motion.dart';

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
    hitStopRemaining = 0;
    _shakeRemaining = 0;
    _seenAwardTime = core.awardTime;
    _seenContact = core.lastContact;
    activePointer = null;
    _preview = const [];
    changes.value++;
  }

  final bool debugInput;
  final core = GameSession();
  final changes = ValueNotifier<int>(0);

  /// Fires once per running frame (never while paused); per-frame HUD bits
  /// such as screen shake and the power meter listen here.
  Listenable get frames => _frames;
  final _frames = _FramePulse();
  final pointerEvents = <String>[];
  int? activePointer;
  List<Vec2> _preview = const [];
  GameState _lastState = GameState.idle;
  bool _lastFeedbackVisible = false;
  final _ballImages = <String, Image>{};
  final _ballSources = <String, Rect>{};

  /// Seconds left in the catch freeze; the simulation clock is paused.
  double hitStopRemaining = 0;

  /// Set by the screen: removes screen shake (hit-stop stays).
  bool calmEffects = false;

  double _shakeRemaining = 0;
  double _seenAwardTime = double.negativeInfinity;
  ContactEvent? _seenContact;

  /// Screen-shake offset in logical pixels; the screen applies it.
  Offset get shakeOffset {
    if (calmEffects || _shakeRemaining <= 0) return Offset.zero;
    final decay = _shakeRemaining / GameConfig.shakeTime;
    final phase = _shakeRemaining * 90;
    return Offset(math.sin(phase), math.cos(phase * 1.3)) *
        (GameConfig.shakeAmplitude * decay);
  }

  bool get feedbackVisible =>
      core.lastAward != null &&
      core.simulationTime - core.awardTime < GameConfig.feedbackTime;

  final _rim = Paint()
    ..color = ComicColors.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = GameConfig.rimStroke
    ..strokeCap = StrokeCap.round;
  final _rimInner = Paint()
    ..color = const Color(GameConfig.rimColor)
    ..style = PaintingStyle.stroke
    ..strokeWidth = GameConfig.inkRimInnerStroke
    ..strokeCap = StrokeCap.round;
  final _dash = Paint()
    ..color = ComicColors.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = GameConfig.netStroke * 1.5
    ..strokeCap = StrokeCap.round;
  final _net = Paint()
    ..color = ComicColors.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = GameConfig.netStroke
    ..strokeCap = StrokeCap.round;
  final _ballPaint = Paint()..filterQuality = FilterQuality.medium;
  // Odd ghosts are magenta, even ones cyan; filters are built once.
  final _ghostPaints = [
    for (final color in const [ComicColors.magenta, ComicColors.cyan])
      Paint()
        ..filterQuality = FilterQuality.low
        ..colorFilter = ColorFilter.mode(
          color.withValues(alpha: GameConfig.ghostTrailOpacity),
          BlendMode.srcIn,
        ),
  ];
  Path? _dashPath;
  Rect? _dashBounds;
  final _dot = Paint();

  static const _grayscale = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  double get worldHeight =>
      hasLayout && size.x > 0 ? GameConfig.worldWidth * size.y / size.x : 0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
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

  void pointerDown(int pointer, Vec2 position) {
    var accepted = false;
    if (activePointer == null && !paused && isLoaded) {
      if (core.state == GameState.gameOver) {
        final previousCamera = core.cameraBottom;
        core.reset();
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
    if (_shakeRemaining > 0) {
      _shakeRemaining = math.max(0, _shakeRemaining - dt);
    }
    // Hit-stop pauses the simulation clock; the core itself is untouched.
    var step = dt;
    if (hitStopRemaining > 0) {
      if (dt >= hitStopRemaining) {
        step = dt - hitStopRemaining;
        hitStopRemaining = 0;
      } else {
        hitStopRemaining -= dt;
        step = 0;
      }
    }
    if (step > 0 || hitStopRemaining == 0) core.update(step);
    if (core.awardTime != _seenAwardTime) {
      _seenAwardTime = core.awardTime;
      if (core.lastAward != null && core.awardTime.isFinite) {
        hitStopRemaining = GameConfig.hitStopTime;
      }
    }
    final contact = core.lastContact;
    if (!identical(contact, _seenContact)) {
      _seenContact = contact;
      if (contact != null &&
          contact.speed > GameConfig.shakeMinSpeed &&
          !calmEffects) {
        _shakeRemaining = GameConfig.shakeTime;
      }
    }
    // Flame calls update(0) during layout; notify the HUD on a frame tick.
    if (dt > 0) {
      if (debugInput ||
          core.state != _lastState ||
          feedbackVisible != _lastFeedbackVisible ||
          (trackClock && core.simulationTime.floor() != _lastClockSecond)) {
        changes.value++;
      }
      _lastClockSecond = core.simulationTime.floor();
      _lastState = core.state;
      _lastFeedbackVisible = feedbackVisible;
      _frames.tick();
    }
  }

  @override
  void onDispose() {
    changes.dispose();
    _frames.dispose();
    for (final image in _ballImages.values) {
      image.dispose();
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
    _drawAimDots(canvas);
    _drawHoops(canvas, pull, foreground: false);
    final position = core.ball.position + pull;
    if (core.state == GameState.flying) _drawGhosts(canvas, position);
    _drawBall(canvas, Offset(position.x, position.y));
    _drawHoops(canvas, pull, foreground: true);
    canvas.restore();
  }

  /// Misprinted dots: red and blue plates slightly off register, ink on top.
  void _drawAimDots(Canvas canvas) {
    const plates = [
      (ComicColors.red, -GameConfig.aimDotOffset),
      (ComicColors.blue, GameConfig.aimDotOffset),
      (null, 0.0),
    ];
    final top = darkBackground ? ComicColors.paper : ComicColors.ink;
    for (final (color, shift) in plates) {
      for (var i = 0; i < _preview.length; i++) {
        final fade = 1 - i / GameConfig.previewDots;
        _dot.color = (color ?? top).withValues(
          alpha: GameConfig.previewOpacity * fade,
        );
        canvas.drawCircle(
          Offset(_preview[i].x + shift, _preview[i].y),
          GameConfig.previewDotRadius * fade,
          _dot,
        );
      }
    }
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
    // Ink vanishes on the night sky (about 1.2:1), so line art turns paper.
    final line = darkBackground ? ComicColors.paper : ComicColors.ink;
    _rim.color = line.withValues(alpha: opacity * activation);
    _rimInner.color = Color(
      foreground ? GameConfig.rimColor : GameConfig.rimBackColor,
    ).withValues(alpha: opacity * activation);
    _net.color = line.withValues(alpha: opacity);
    _dash.color = line.withValues(alpha: opacity * (1 - activation));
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
      canvas.drawPath(outline, _net);
    }
    // Y points up: the upper/back semicircle is behind the ball.
    if (activation > 0) {
      final start = foreground ? math.pi : 0.0;
      canvas.drawArc(rimBounds, start, math.pi, false, _rim);
      canvas.drawArc(rimBounds, start, math.pi, false, _rimInner);
    }
    // A hoop that is not in play yet is only pencilled in.
    if (activation < 1 && !foreground) _drawDashedEllipse(canvas, rimBounds);
    canvas.restore();
  }

  void _drawDashedEllipse(Canvas canvas, Rect bounds) {
    // The geometry only changes while the rim pulses; rebuild on change.
    if (_dashPath == null || _dashBounds != bounds) {
      const dash = GameConfig.dashLength;
      final path = Path();
      for (final metric in (Path()..addOval(bounds)).computeMetrics()) {
        for (var d = 0.0; d < metric.length; d += 2 * dash) {
          path.addPath(metric.extractPath(d, d + dash), Offset.zero);
        }
      }
      _dashPath = path;
      _dashBounds = bounds;
    }
    canvas.drawPath(_dashPath!, _dash);
  }

  /// Magenta/cyan copies trailing the flying ball, one frame apart.
  void _drawGhosts(Canvas canvas, Vec2 position) {
    final ballImage = _ballImages[selectedBallId] ?? _ballImages['classic'];
    final source = _ballSources[selectedBallId] ?? _ballSources['classic'];
    if (ballImage == null || source == null) return;
    final velocity = core.ball.velocity;
    for (var k = GameConfig.ghostCount; k >= 1; k--) {
      final ghost = position - velocity * (k / 60);
      canvas.drawImageRect(
        ballImage,
        source,
        Rect.fromCircle(
          center: Offset(ghost.x, ghost.y),
          radius: GameConfig.ballRadius,
        ),
        _ghostPaints[k.isOdd ? 0 : 1],
      );
    }
  }

  /// Area-preserving deformation: `1 - s` along [axis], `1 / (1 - s)` across.
  void _deform(Canvas canvas, double axis, double along) {
    if (along == 1) return;
    canvas.rotate(axis);
    canvas.scale(along, 1 / along);
    canvas.rotate(-axis);
  }

  void _drawBall(Canvas canvas, Offset center) {
    final ballImage = _ballImages[selectedBallId] ?? _ballImages['classic'];
    final source = _ballSources[selectedBallId] ?? _ballSources['classic'];
    if (ballImage == null || source == null) return;
    const r = GameConfig.ballRadius;
    final ball = core.ball;
    final state = core.state;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    final contact = core.lastContact;
    final squash = contact == null || state != GameState.flying
        ? 0.0
        : squashFor(
            sinceContact: core.simulationTime - contact.time,
            impactSpeed: contact.speed,
          );
    if (state == GameState.aiming && core.drag.length > 0) {
      _deform(
        canvas,
        math.atan2(core.drag.y, core.drag.x),
        1 - aimSquash(core.strength),
      );
    } else if (squash > 0) {
      _deform(
        canvas,
        math.atan2(contact!.normal.y, contact.normal.x),
        1 - squash,
      );
    } else if (state == GameState.flying) {
      final motion = stretchFor(ball.velocity);
      _deform(canvas, motion.angle, motion.stretch);
    }
    orientBallSprite(canvas, ball.angle);
    // A missed ball loses its colour while it drops out of view.
    final fading =
        (state == GameState.flying || state == GameState.gameOver) &&
        ball.position.y < core.cameraBottom + r &&
        ball.velocity.y < 0;
    _ballPaint.colorFilter = fading ? _grayscale : null;
    canvas.drawImageRect(
      ballImage,
      source,
      Rect.fromCircle(center: Offset.zero, radius: r),
      _ballPaint,
    );
    canvas.restore();
  }
}

/// Turns the y-up world canvas into an upright sprite space rotated by the
/// ball's [angle] (counter-clockwise positive in the world, like the core).
///
/// The flip makes the sprite upright, so the net map is a plain screen-space
/// (y-down) rotation, where a positive `rotate` turns clockwise; the angle is
/// negated so a counter-clockwise world spin also turns counter-clockwise on
/// screen (release backspin rolls backwards).
void orientBallSprite(Canvas canvas, double angle) {
  canvas.scale(1, -1);
  canvas.rotate(-angle);
}

class _FramePulse extends ChangeNotifier {
  void tick() => notifyListeners();
}
