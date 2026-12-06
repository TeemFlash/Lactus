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
import 'comic/comic_panel.dart';
import 'comic/misprint_text.dart';
import 'effects/glitch_overlay.dart';
import 'game_background.dart';
import 'game_menu.dart';
import 'hud/power_meter.dart';
import 'hud/round_over_panel.dart';
import 'hud/sound_word_layer.dart';
import 'theme/comic_theme.dart';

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

  /// Challenge ids beaten since launch. Runtime only; never saved.
  final _completedChallenges = <String>{};
  GameState _observedState = GameState.idle;

  // Per-frame HUD values; they notify only when the value changes.
  final _shake = ValueNotifier<Offset>(Offset.zero);
  final _powerSegments = ValueNotifier<int>(-1);
  final _soundWord = ValueNotifier<(String?, int)>((null, 0));
  final _roundOver = ValueNotifier<bool>(false);
  final _glitch = ValueNotifier<bool>(false);
  final _score = ValueNotifier<int>(0);
  bool _newBest = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _applyProfile();
    _profile.addListener(_profileChanged);
    _game.setMenuPaused(true);
    _game.changes.addListener(_gameChanged);
    _game.frames.addListener(_frame);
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

  void _frame() {
    final core = _game.core;
    _shake.value = _game.shakeOffset;
    _powerSegments.value = core.state == GameState.aiming
        ? (core.strength.clamp(0.0, 1.0) * PowerMeter.segments).round()
        : -1;
  }

  void _say(String? word) {
    if (word == null) return;
    _soundWord.value = (word, _soundWord.value.$2 + 1);
  }

  void _gameChanged() {
    final core = _game.core;
    _score.value = core.score;
    if (core.state != _observedState) {
      if (core.state == GameState.flying) {
        _say(
          soundWordFor(
            award: null,
            missAfterRim: false,
            strongLaunch: core.strength >= GameConfig.strongLaunch,
          ),
        );
      } else if (core.state == GameState.gameOver) {
        _say(
          soundWordFor(
            award: null,
            missAfterRim: core.rimTouched,
            strongLaunch: false,
          ),
        );
        if (_challenge == null) {
          _newBest = core.score > 0 && core.score > _profile.bestScore;
        }
      }
    }
    // Every miss glitches; only Classic gets the BONK! panel.
    _glitch.value = core.state == GameState.gameOver;
    _roundOver.value = _glitch.value && _challenge == null;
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
      _say(
        soundWordFor(award: award, missAfterRim: false, strongLaunch: false),
      );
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
      if (_challenge!.completed) {
        _completedChallenges.add(_challenge!.definition.id);
      }
      _game.setMenuPaused(true);
      _recordRound();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  void _recordRound() {
    if (_roundRecorded) return;
    _roundRecorded = true;
    unawaited(
      _profile.recordScore(_game.core.score).catchError((Object error) {
        if (mounted) {
          _message('Could not save your best score on this device.');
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
        _message('Could not open this photo. Choose another image.');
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
    _game.frames.removeListener(_frame);
    _shake.dispose();
    _powerSegments.dispose();
    _soundWord.dispose();
    _roundOver.dispose();
    _glitch.dispose();
    _score.dispose();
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
    GameState.idle when _game.core.baskets == 0 => 'Drag and release',
    GameState.gameOver when _challenge != null => 'Drag to play again',
    _ => null,
  };

  String? get _challengeLabel => _challenge == null
      ? null
      : '${_challenge!.definition.playerName}\n${_challenge!.progressLabel}';

  bool get _night => _profile.selectedBackground == 'night';

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value:
        (_menu == null && _night
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: _menu == null && _night
                  ? ComicColors.night
                  : ComicColors.paper,
              systemNavigationBarIconBrightness: _menu == null && _night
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
        // Matches the court so a screen shake never uncovers another color.
        backgroundColor: _night ? ComicColors.night : ComicColors.paper,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final viewport = constraints.biggest;
            final night = _night;
            final calm = comicCalm(context, _profile);
            _game.calmEffects = calm;
            return Stack(
              fit: StackFit.expand,
              children: [
                ValueListenableBuilder<bool>(
                  valueListenable: _glitch,
                  builder: (context, over, child) =>
                      GlitchOverlay(active: over, calm: calm, child: child!),
                  child: ValueListenableBuilder<Offset>(
                    valueListenable: _shake,
                    builder: (context, shake, child) =>
                        Transform.translate(offset: shake, child: child),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        GameBackground(profile: _profile),
                        GameWidget<HoopFlickGame>(game: _game),
                      ],
                    ),
                  ),
                ),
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
                  ),
                ),
                if (_menu == null && !_challengeResult) ...[
                  SafeArea(
                    minimum: const EdgeInsets.all(GameConfig.hudPadding),
                    child: IgnorePointer(
                      child: ValueListenableBuilder<int>(
                        valueListenable: _game.changes,
                        // The big score is built once here and only rebuilds
                        // when the score itself changes, not on every move.
                        child: RepaintBoundary(
                          child: ValueListenableBuilder<int>(
                            valueListenable: _score,
                            builder: (context, score, child) =>
                                _ComicScore(score),
                          ),
                        ),
                        builder: (context, value, score) => Column(
                          children: [
                            SizedBox(
                              height: widget.debugInput
                                  ? GameConfig.scoreSize / 2
                                  : GameConfig.scoreSize,
                              width: double.infinity,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: score,
                              ),
                            ),
                            if (_game.core.scoring.perfectStreak >= 2)
                              _StreakTag(_game.core.scoring.perfectStreak),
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
                      child: ComicPanel(
                        key: const Key('pause-game'),
                        semanticLabel: 'Pause',
                        onTap: () => _open(MenuPage.pause),
                        child: const SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(
                            Icons.pause_rounded,
                            color: ComicColors.ink,
                            size: 30,
                          ),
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
                            if (award.perfect) 'PERFECT ×${award.streak}',
                            if (award.bounce) 'BANK!',
                          ];
                          return Center(
                            child: ComicPanel(
                              key: const Key('shot-feedback'),
                              color: award.perfect
                                  ? ComicColors.yellow
                                  : ComicColors.cyan,
                              rotation: -2,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              child: Text(
                                '${labels.join('  ')} +${award.points}',
                                textAlign: TextAlign.center,
                                style: ComicText.display(
                                  GameConfig.feedbackSize + 6,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: viewport.height * 0.26,
                    child: Center(
                      child: ValueListenableBuilder<(String?, int)>(
                        valueListenable: _soundWord,
                        builder: (context, said, child) => SoundWordLayer(
                          word: said.$1,
                          serial: said.$2,
                          calm: calm,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: viewport.height * 0.12,
                    child: IgnorePointer(
                      child: Center(
                        child: ValueListenableBuilder<int>(
                          valueListenable: _powerSegments,
                          builder: (context, filled, child) => filled < 0
                              ? const SizedBox.shrink()
                              : PowerMeter(
                                  strength: filled / PowerMeter.segments,
                                ),
                        ),
                      ),
                    ),
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: _roundOver,
                    builder: (context, over, child) => over
                        ? Positioned.fill(
                            child: RoundOverPanel(
                              score: _game.core.score,
                              newBest: _newBest,
                            ),
                          )
                        : const SizedBox.shrink(),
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
                    completedChallenges: _completedChallenges,
                  ),
                if (_challengeResult && _challenge != null)
                  ChallengeResultPanel(
                    definition: _challenge!.definition,
                    success: _challenge!.completed,
                    failureReason: _challenge!.progressLabel,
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

/// Score in Bangers: white fill, ink stroke, misprinted color copies behind.
class _ComicScore extends StatelessWidget {
  const _ComicScore(this.score);

  final int score;

  static const _size = 120.0;
  static final _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 10
    ..strokeJoin = StrokeJoin.round
    ..color = ComicColors.ink;

  @override
  Widget build(BuildContext context) {
    final text = '$score';
    final base = ComicText.display(_size).copyWith(height: 1);
    return Stack(
      children: [
        ExcludeSemantics(child: MisprintText(text, style: base)),
        ExcludeSemantics(
          child: Text(
            text,
            style: base.copyWith(color: null, foreground: _stroke),
          ),
        ),
        Text(
          text,
          key: const Key('game-score'),
          semanticsLabel: 'Score: $score',
          style: base.copyWith(color: Colors.white),
        ),
      ],
    );
  }
}

class _StreakTag extends StatelessWidget {
  const _StreakTag(this.streak);

  final int streak;

  @override
  Widget build(BuildContext context) => ComicPanel(
    key: const Key('streak-tag'),
    color: ComicColors.magenta,
    rotation: 2,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    child: Text(
      'STREAK ×$streak',
      style: ComicText.display(20, color: Colors.white),
    ),
  );
}
