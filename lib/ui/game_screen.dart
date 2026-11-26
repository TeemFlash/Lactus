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

  String? get _instruction => switch (_game.core.state) {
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
            final night = _profile.selectedBackground == 'night';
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
                                  style: TextStyle(
                                    color: night
                                        ? const Color(0x99FFFFFF)
                                        : const Color(GameConfig.scoreColor),
                                    fontSize: GameConfig.scoreSize,
                                    fontWeight: FontWeight.w800,
                                    height: 1,
                                  ),
                                ),
                              ),
                            ),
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
