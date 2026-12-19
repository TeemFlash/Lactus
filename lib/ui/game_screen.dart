import 'dart:async';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../config/game_config.dart';
import '../data/background_photo.dart';
import '../data/challenges.dart';
import '../data/player_profile.dart';
import '../game/game_feedback.dart';
import '../game/hoop_flick_game.dart';
import '../game_core/game_session.dart';
import 'game_background.dart';
import 'game_menu.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    this.debugInput = GameConfig.debugInput,
    this.profile,
    this.startupMessage,
    this.pickPhoto = chooseBackgroundPhoto,
    this.feedback,
  });

  final bool debugInput;
  final PlayerProfile? profile;
  final String? startupMessage;
  final Future<String?> Function() pickPhoto;
  final GameFeedback? feedback;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final _game = HoopFlickGame(
    debugInput: widget.debugInput,
    transparentBackground: true,
  );
  late final _profile = widget.profile ?? PlayerProfile();
  late final _feedback = widget.feedback ?? GameFeedback();
  MenuPage? _menu = MenuPage.home;
  final _pages = <MenuPage>[];
  bool _importingPhoto = false;
  bool _roundRecorded = false;
  int _seenBaskets = 0;
  ChallengeProgress? _challenge;
  bool _challengeResult = false;
  GameState _observedState = GameState.idle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _applyProfile();
    _profile.addListener(_profileChanged);
    _game.setMenuPaused(true);
    _game.changes.addListener(_gameChanged);
    if (widget.startupMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _message(widget.startupMessage!);
      });
    }
  }

  void _applyProfile() {
    _game.darkBackground = _profile.selectedBackground == 'night';
    _game.selectedBallId = _profile.selectedBall;
    _game.portalLabels = {
      WorldId.home: _t('ДОМОЙ', 'HOME'),
      WorldId.pixel: _t('ПИКСЕЛИ', 'PIXEL'),
      WorldId.rails: _t('РЕЛЬСЫ', 'RAILS'),
      WorldId.comic: 'COMIC',
    };
    _feedback.soundEnabled = _profile.soundEnabled;
    _feedback.vibrationEnabled = _profile.vibrationEnabled;
    unawaited(_feedback.load());
  }

  void _profileChanged() {
    _applyProfile();
    if (mounted) setState(() {});
  }

  void _gameChanged() {
    final core = _game.core;
    if (core.baskets < _seenBaskets ||
        (_roundRecorded && core.state == GameState.aiming)) {
      _roundRecorded = false;
      _seenBaskets = 0;
    }
    if (core.baskets > _seenBaskets) {
      _seenBaskets = core.baskets;
      final award = core.lastAward!;
      _challenge?.observe(
        award,
        totalScore: core.score,
        simulationTime: core.simulationTime,
      );
      unawaited(_feedback.playBasket(perfect: award.perfect));
    } else if (core.state == GameState.caught &&
        _observedState != GameState.caught) {
      _challenge?.resetStreak();
    }
    if (core.state == GameState.warping &&
        _observedState != GameState.warping) {
      unawaited(_feedback.playPortal());
    }
    _observedState = core.state;
    _challenge?.update(core.simulationTime);
    if (core.state == GameState.gameOver) {
      _recordRound();
      _challenge?.finishRound();
    }
    if (!_challengeResult &&
        (_challenge?.completed == true || _challenge?.failed == true)) {
      _challengeResult = true;
      _game.setMenuPaused(true);
      _recordRound();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  String _t(String ru, String en) => _profile.language.text(ru, en);

  void _recordRound() {
    if (_roundRecorded) return;
    _roundRecorded = true;
    unawaited(
      _profile.recordScore(_game.core.score).catchError((Object error) {
        if (mounted) {
          _message(
            _t(
              'Не удалось сохранить рекорд на телефоне.',
              'Could not save your best score on this device.',
            ),
          );
        }
      }),
    );
  }

  void _start({String? challenge}) {
    _recordRound();
    _challenge = null;
    _challengeResult = false;
    _game.restart();
    _roundRecorded = false;
    _seenBaskets = 0;
    _observedState = GameState.idle;
    setState(() {
      if (challenge != null) {
        _challenge = ChallengeProgress(
          nbaChallenges.firstWhere((item) => item.id == challenge),
          startTime: _game.core.simulationTime,
        );
      }
      _game.trackClock = _challenge?.definition.timeLimit != null;
      _game.core.portalsEnabled = _challenge == null;
      _menu = null;
      _pages.clear();
    });
    _game.setMenuPaused(false);
  }

  void _open(MenuPage page) {
    _game.setMenuPaused(true);
    setState(() {
      if (_menu != null) _pages.add(_menu!);
      _menu = page;
    });
  }

  void _resume() {
    setState(() {
      _menu = null;
      _pages.clear();
    });
    _game.setMenuPaused(false);
  }

  void _home() {
    _recordRound();
    _game.setMenuPaused(true);
    setState(() {
      _challenge = null;
      _challengeResult = false;
      _game.trackClock = false;
      _menu = MenuPage.home;
      _pages.clear();
    });
    _game.restart();
  }

  void _back() {
    if (_challengeResult) {
      _home();
    } else if (_pages.isNotEmpty) {
      setState(() => _menu = _pages.removeLast());
    } else if (_menu == MenuPage.pause) {
      _resume();
    } else if (_menu == null) {
      _open(MenuPage.pause);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pickPhoto() async {
    if (_importingPhoto) return;
    setState(() => _importingPhoto = true);
    try {
      final path = await widget.pickPhoto();
      if (path != null && mounted) await _profile.setPhoto(path);
    } catch (_) {
      if (mounted) {
        _message(
          _t(
            'Не удалось открыть фото. Выберите другое изображение.',
            'Could not open this photo. Choose another image.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _importingPhoto = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed &&
        _menu == null &&
        !_challengeResult) {
      _open(MenuPage.pause);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _profile.removeListener(_profileChanged);
    _game.changes.removeListener(_gameChanged);
    if (widget.profile == null) _profile.dispose();
    unawaited(_feedback.dispose());
    super.dispose();
  }

  Vec2 _worldPosition(PointerEvent event, Size viewport) {
    final unitsPerPixel = GameConfig.worldWidth / viewport.width;
    return Vec2(
      event.localPosition.dx * unitsPerPixel,
      (viewport.height - event.localPosition.dy) * unitsPerPixel +
          _game.core.cameraBottom,
    );
  }

  String _worldName(WorldId world) => switch (world) {
    WorldId.home => _t('Снова дома!', 'Back home!'),
    WorldId.pixel => _t('Пиксельные земли', 'Pixel Lands'),
    WorldId.rails => _t('Рельсовый забег', 'Rail Rush'),
    WorldId.comic => _t('Комикс-вселенная', 'Comic Verse'),
  };

  /// White HUD text reads on dark or busy backdrops; ink on paper.
  bool get _lightHud => switch (_game.core.world) {
    WorldId.home => _profile.selectedBackground == 'night',
    WorldId.pixel || WorldId.rails || WorldId.comic => true,
  };

  TextStyle _scoreStyle(bool night) => switch (_game.core.world) {
    WorldId.home => TextStyle(
      color: night
          ? const Color(0x99FFFFFF)
          : const Color(GameConfig.scoreColor),
      fontSize: GameConfig.scoreSize,
      fontWeight: FontWeight.w800,
      height: 1,
    ),
    WorldId.pixel => const TextStyle(
      color: Color(0xCCFFF6C8),
      fontFamily: 'PressStart2P',
      fontSize: GameConfig.scoreSize * 0.7,
      height: 1,
      shadows: [Shadow(color: Color(0xFF14163A), offset: Offset(6, 6))],
    ),
    WorldId.rails => const TextStyle(
      color: Color(0xEEFFFFFF),
      fontSize: GameConfig.scoreSize,
      fontWeight: FontWeight.w900,
      fontStyle: FontStyle.italic,
      height: 1,
      shadows: [Shadow(color: Color(0xFFFF4FA0), offset: Offset(5, 5))],
    ),
    // Graffiti numbers: neon layers printed off register over an ink drop.
    WorldId.comic => const TextStyle(
      color: Color(0xFFFFFFFF),
      fontFamily: 'Bangers',
      fontSize: GameConfig.scoreSize,
      height: 1,
      shadows: [
        Shadow(color: Color(0xFF0A0614), offset: Offset(7, 7)),
        Shadow(color: Color(0xFFFF2E9A), offset: Offset(-5, 1)),
        Shadow(color: Color(0xFF22E6FF), offset: Offset(5, -2)),
        Shadow(color: Color(0xAAFF2E9A), blurRadius: 18),
      ],
    ),
  };

  Widget _worldBadge() {
    final world = _game.core.world;
    if (world.isHome) return const SizedBox.shrink();
    final (background, foreground) = switch (world) {
      WorldId.pixel => (const Color(0xE614163A), const Color(0xFFFFF6C8)),
      WorldId.rails => (const Color(0xE6FF4FA0), const Color(0xFFFFFFFF)),
      _ => (const Color(0xFFFFD83A), const Color(0xFF111111)),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Transform.rotate(
        angle: world == WorldId.comic ? -0.035 : 0,
        child: DecoratedBox(
          key: const Key('world-badge'),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(
              world == WorldId.pixel ? 0 : 14,
            ),
            border: world == WorldId.comic
                ? Border.all(color: const Color(0xFF111111), width: 3)
                : null,
            boxShadow: world == WorldId.comic
                ? const [
                    BoxShadow(color: Color(0xFFFF2E9A), offset: Offset(5, 5)),
                  ]
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              '${_worldName(world)} · ${_t('ищи портал домой', 'find the portal home')}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: foreground,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? get _instruction => switch (_game.core.state) {
    GameState.idle when _game.core.portal != null => _t(
      'Попади мячом в портал, чтобы сменить мир',
      'Throw the ball into the portal to change worlds',
    ),
    GameState.idle when _game.core.baskets == 0 => _t(
      'Потяните и отпустите',
      'Drag and release',
    ),
    GameState.gameOver => _t(
      'Потяните для нового броска',
      'Drag to play again',
    ),
    _ => null,
  };

  String? get _challengeLabel => _challenge == null
      ? null
      : '${_challenge!.definition.playerNameFor(_profile.language)}\n${_challenge!.labelFor(_profile.language)}';

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value:
        (_menu == null && _profile.selectedBackground == 'night'
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor:
                  _menu == null && _profile.selectedBackground == 'night'
                  ? const Color(0xFF172230)
                  : const Color(GameConfig.backgroundColor),
              systemNavigationBarIconBrightness:
                  _menu == null && _profile.selectedBackground == 'night'
                  ? Brightness.light
                  : Brightness.dark,
              systemNavigationBarContrastEnforced: false,
            ),
    child: PopScope(
      canPop: _menu == MenuPage.home,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final viewport = constraints.biggest;
            final night = _lightHud;
            return Stack(
              fit: StackFit.expand,
              children: [
                GameBackground(profile: _profile),
                IgnorePointer(
                  ignoring: _menu != null || _challengeResult,
                  child: Listener(
                    key: const Key('game-input'),
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (event) => _game.pointerDown(
                      event.pointer,
                      _worldPosition(event, viewport),
                    ),
                    onPointerMove: (event) => _game.pointerMove(
                      event.pointer,
                      _worldPosition(event, viewport),
                    ),
                    onPointerUp: (event) => _game.pointerUp(
                      event.pointer,
                      _worldPosition(event, viewport),
                    ),
                    onPointerCancel: (event) => _game.pointerCancel(
                      event.pointer,
                      _worldPosition(event, viewport),
                    ),
                    child: GameWidget<HoopFlickGame>(game: _game),
                  ),
                ),
                if (_menu == null && !_challengeResult) ...[
                  SafeArea(
                    minimum: const EdgeInsets.all(GameConfig.hudPadding),
                    child: IgnorePointer(
                      child: ValueListenableBuilder<int>(
                        valueListenable: _game.changes,
                        builder: (context, value, child) => Column(
                          children: [
                            SizedBox(
                              height: widget.debugInput
                                  ? GameConfig.scoreSize / 2
                                  : GameConfig.scoreSize,
                              width: double.infinity,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '${_game.core.score}',
                                  key: const Key('game-score'),
                                  semanticsLabel:
                                      '${_t('Счёт', 'Score')}: ${_game.core.score}',
                                  style: _scoreStyle(night),
                                ),
                              ),
                            ),
                            _worldBadge(),
                            if (_challengeLabel case final label?)
                              Text(
                                label,
                                key: const Key('challenge-progress'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: night ? Colors.white : null,
                                ),
                              ),
                            if (widget.debugInput) _debugOverlay(),
                            const Spacer(),
                            if (_instruction case final instruction?)
                              Text(
                                instruction,
                                key: const Key('game-hint'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: night ? Colors.white : null,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 16,
                    left: 20,
                    child: SafeArea(
                      child: IconButton(
                        key: const Key('pause-game'),
                        tooltip: _t('Пауза', 'Pause'),
                        onPressed: () => _open(MenuPage.pause),
                        icon: const Icon(
                          Icons.pause_rounded,
                          color: Color(0xFFA4A4A4),
                          size: 30,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: GameConfig.hudPadding,
                    right: GameConfig.hudPadding,
                    top: viewport.height / 2,
                    child: IgnorePointer(
                      child: ValueListenableBuilder<int>(
                        valueListenable: _game.changes,
                        builder: (context, value, child) {
                          if (!_game.feedbackVisible) {
                            return const SizedBox.shrink();
                          }
                          final award = _game.core.lastAward!;
                          final labels = [
                            if (award.perfect) 'PERFECT! ×${award.streak}',
                            if (award.bounce) 'BOUNCE!',
                          ];
                          return Text(
                            '${labels.join('  ')}  +${award.points}',
                            key: const Key('shot-feedback'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: GameConfig.feedbackSize,
                              fontWeight: FontWeight.w700,
                              color: night ? Colors.white : null,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
                if (_menu == null && !_challengeResult)
                  IgnorePointer(
                    child: ValueListenableBuilder<int>(
                      valueListenable: _game.changes,
                      builder: (context, value, child) =>
                          _game.core.worldVisits == 0
                          ? const SizedBox.shrink()
                          : _WorldBanner(
                              key: ValueKey(_game.core.worldVisits),
                              world: _game.core.world,
                              title: _worldName(_game.core.world),
                            ),
                    ),
                  ),
                if (_menu case final page?)
                  GameMenu(
                    page: page,
                    profile: _profile,
                    score: _game.core.score,
                    onPlay: () => _start(),
                    onResume: _resume,
                    onHome: _home,
                    onBack: _back,
                    onPickPhoto: _pickPhoto,
                    onPage: _open,
                    onChallenge: (id) => _start(challenge: id),
                    importingPhoto: _importingPhoto,
                  ),
                if (_challengeResult && _challenge != null)
                  ChallengeResultPanel(
                    definition: _challenge!.definition,
                    success: _challenge!.completed,
                    failureReason: _challenge!.labelFor(_profile.language),
                    language: _profile.language,
                    score: _game.core.score,
                    onRetry: () => _start(challenge: _challenge!.definition.id),
                    onHome: _home,
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _debugOverlay() {
    final core = _game.core;
    final state = core.state == GameState.gameOver
        ? 'GAME_OVER'
        : core.state.name.toUpperCase();
    return Align(
      alignment: Alignment.centerLeft,
      child: ColoredBox(
        key: const Key('input-debug-overlay'),
        color: const Color(GameConfig.debugBackgroundColor),
        child: Padding(
          padding: const EdgeInsets.all(GameConfig.debugPadding),
          child: Text(
            '$state  L=${core.dragLength.toStringAsFixed(2)} u  '
            's=${core.strength.toStringAsFixed(2)}\n'
            'updates=${core.updateCount}  t=${core.elapsedTime.toStringAsFixed(2)} s\n'
            'score=${core.score}  hoop=${_game.hasLayout ? core.activeHoop.id : 0}\n'
            'v=(${core.ball.velocity.x.toStringAsFixed(2)}, '
            '${core.ball.velocity.y.toStringAsFixed(2)}) u/s\n'
            '${_game.pointerEvents.isEmpty ? 'pointer: none' : _game.pointerEvents.join('\n')}',
            style: const TextStyle(
              fontFamily: 'monospace',
              height: 1.1,
              fontSize: GameConfig.debugFontSize,
            ),
          ),
        ),
      ),
    );
  }
}

/// A big title that drops in when the round arrives in a new world.
class _WorldBanner extends StatelessWidget {
  const _WorldBanner({super.key, required this.world, required this.title});

  final WorldId world;
  final String title;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 2200),
    builder: (context, t, child) {
      final opacity = t < 0.12
          ? t / 0.12
          : t > 0.75
          ? (1 - t) / 0.25
          : 1.0;
      final pop = t < 0.18 ? Curves.elasticOut.transform(t / 0.18) : 1.0;
      return Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Align(
          alignment: const Alignment(0, -0.25),
          child: Transform.rotate(
            angle: world == WorldId.comic ? -0.08 : 0,
            child: Transform.scale(scale: 0.6 + 0.4 * pop, child: child),
          ),
        ),
      );
    },
    child: Text(
      title,
      key: const Key('world-banner'),
      textAlign: TextAlign.center,
      style: switch (world) {
        WorldId.pixel => const TextStyle(
          color: Color(0xFFFFF6C8),
          fontFamily: 'PressStart2P',
          fontSize: 26,
          height: 1.4,
          shadows: [Shadow(color: Color(0xFF14163A), offset: Offset(4, 4))],
        ),
        WorldId.rails => const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 40,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          shadows: [Shadow(color: Color(0xFFFF4FA0), offset: Offset(4, 4))],
        ),
        // Bangers has no Cyrillic letters; Russian titles use the system font.
        WorldId.comic => TextStyle(
          color: const Color(0xFFFFFFFF),
          fontFamily: RegExp('[А-Яа-яЁё]').hasMatch(title) ? null : 'Bangers',
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          fontSize: 46,
          letterSpacing: 2,
          shadows: const [
            Shadow(color: Color(0xFF0A0614), offset: Offset(6, 6)),
            Shadow(color: Color(0xFFFF2E9A), offset: Offset(-4, 1)),
            Shadow(color: Color(0xFF22E6FF), offset: Offset(4, -2)),
            Shadow(color: Color(0xCCB6FF2E), blurRadius: 16),
          ],
        ),
        WorldId.home => const TextStyle(
          color: Color(0xFFFF762E),
          fontSize: 40,
          fontWeight: FontWeight.w900,
          shadows: [Shadow(color: Color(0x66000000), blurRadius: 8)],
        ),
      },
    ),
  );
}
