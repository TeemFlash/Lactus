import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../config/game_config.dart';
import '../data/admin_gate.dart';
import '../data/background_photo.dart';
import '../data/challenges.dart';
import '../data/mode_catalog.dart';
import '../data/player_profile.dart';
import '../game/art/myth_looks.dart';
import '../game/game_feedback.dart';
import '../game/hoop_flick_game.dart';
import '../game_core/game_session.dart';
import 'game_background.dart';
import 'game_menu.dart';
import 'look_around.dart';
import 'menu_theme.dart';
import 'pixel_border.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    this.debugInput = GameConfig.debugInput,
    this.profile,
    this.startupMessage,
    this.pickPhoto = chooseBackgroundPhoto,
    this.feedback,
    this.adminGate = const AdminGate(),
  });

  final bool debugInput;
  final PlayerProfile? profile;
  final String? startupMessage;
  final Future<String?> Function() pickPhoto;
  final GameFeedback? feedback;
  final AdminGate adminGate;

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
  int _seenLandings = 0;
  int _seenTouchdowns = 0;
  int _seenMisses = 0;
  int? _seenStray;
  int _seenPowers = 0;
  int _seenPassed = 0;
  ChallengeProgress? _challenge;
  bool _challengeResult = false;
  GameState _observedState = GameState.idle;
  WorldId _observedWorld = WorldId.home;

  /// The record before this round, so the game over card can say when it
  /// was beaten.
  int _bestBefore = 0;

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
    if (_profile.savedRound != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _carryOn(20));
    }
  }

  /// Opens the round the player left last time, paused where it was. The
  /// game needs its size first, so it waits a few frames for it.
  void _carryOn(int tries) {
    if (!mounted) return;
    final save = _profile.savedRound;
    if (save == null || _menu != MenuPage.home) return;
    final core = _game.core;
    if (core.worldHeight <= 0) {
      if (tries > 0) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _carryOn(tries - 1),
        );
      }
      return;
    }
    core.portalsEnabled = true;
    if (!core.restore(save)) {
      unawaited(_profile.saveRound(null));
      return;
    }
    _challenge = null;
    _applyRules();
    _challengeResult = false;
    _roundRecorded = false;
    _bestBefore = _best;
    _seenLandings = core.landings;
    _seenTouchdowns = core.touchdowns;
    _seenMisses = core.misses;
    _observedState = core.state;
    _observedWorld = core.world;
    _savedLandings = core.touchdowns;
    _game.changes.value++;
    setState(() {
      _game.trackClock = false;
      _menu = MenuPage.pause;
      _pages.clear();
    });
  }

  /// Touchdowns when the round was last saved.
  int _savedLandings = -1;

  /// Saves a classic round in progress, so it can go on after the app is
  /// closed; forgets it once the round is over.
  void _saveRound() {
    final core = _game.core;
    if (_challenge != null || !core.portalsEnabled) return;
    if (_menu == MenuPage.home) return;
    unawaited(_profile.saveRound(core.snapshot()).catchError((_) {}));
  }

  void _applyProfile() {
    _game.darkBackground = _profile.selectedBackground == 'night';
    _game.skyBackdrop = _profile.selectedBackground == 'islands';
    _game.selectedBallId = _profile.selectedBall;
    _applyRules();
    _feedback.soundEnabled = _profile.soundEnabled;
    _feedback.vibrationEnabled = _profile.vibrationEnabled;
    unawaited(_feedback.load());
  }

  /// The power of the ball and the numbers of the admin panel. A challenge is
  /// a test of skill, the same for every ball.
  void _applyRules() => _game.core
    ..power = _challenge == null ? BallPower.of(_profile.selectedBall) : null
    ..tuning = _profile.tuning;

  void _profileChanged() {
    _applyProfile();
    if (mounted) setState(() {});
  }

  void _gameChanged() {
    final core = _game.core;
    _turnScreen();
    if (core.touchdowns < _seenTouchdowns ||
        core.landings < _seenLandings ||
        (_roundRecorded && core.state == GameState.aiming)) {
      // A new round started.
      _roundRecorded = false;
      _bestBefore = _best;
      _seenLandings = 0;
      _seenTouchdowns = 0;
      _seenMisses = 0;
    }
    if (core.landings > _seenLandings) {
      _seenLandings = core.landings;
      final award = core.lastAward!;
      _challenge?.observe(
        award,
        totalScore: core.score,
        simulationTime: core.simulationTime,
      );
      unawaited(_feedback.playLanding(scored: true, perfect: award.perfect));
    } else if (core.touchdowns > _seenTouchdowns) {
      unawaited(_feedback.playLanding(scored: false, perfect: false));
    }
    _seenTouchdowns = core.touchdowns;
    // Every time the ball comes to rest the round is saved.
    if (core.touchdowns != _savedLandings && core.state == GameState.idle) {
      _savedLandings = core.touchdowns;
      _saveRound();
    }
    if (core.misses > _seenMisses) {
      _seenMisses = core.misses;
      _challenge?.resetStreak();
    }
    if (core.state == GameState.warping &&
        _observedState != GameState.warping) {
      unawaited(_feedback.playPortal());
    }
    if (core.powerUses > _seenPowers) unawaited(_feedback.playPower());
    _seenPowers = core.powerUses;
    if (core.worldsPassed > _seenPassed) {
      _seenPassed = core.worldsPassed;
      final world = core.lastPassed;
      if (!_profile.passedWorlds.contains(world)) _openBallsOf(world);
    }
    if (core.strayPortal case final stray? when stray.id != _seenStray) {
      _seenStray = stray.id;
      unawaited(_feedback.playPortal());
    }
    _observedState = core.state;
    if (core.world != _observedWorld) {
      // The HUD and the system bars follow the world's colours.
      _observedWorld = core.world;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
    _challenge?.update(core.simulationTime);
    if (core.state == GameState.gameOver) {
      _recordRound();
      _challenge?.finishRound();
      if (_profile.savedRound != null) unawaited(_profile.saveRound(null));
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

  /// The end of [world] was reached for the first time: its ball opens. The
  /// player hears of it when the menu is next open, not in mid-game.
  void _openBallsOf(WorldId world) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_profile.passWorld(world).catchError((_) {}));
      });

  /// Whether the screen was asked to lie on its side.
  bool _wide = false;

  /// The match is played with the phone on its side, everything else upright.
  void _turnScreen() {
    final wide = _game.core.wide;
    if (wide == _wide) return;
    _wide = wide;
    unawaited(
      SystemChrome.setPreferredOrientations(
        wide
            ? const [
                DeviceOrientation.landscapeLeft,
                DeviceOrientation.landscapeRight,
              ]
            : const [DeviceOrientation.portraitUp],
      ),
    );
  }

  String _t(String ru, String en) => _profile.language.text(ru, en);

  /// Which record this round is after: null for the journey's and the
  /// challenges', which share one table.
  String? get _modeKey => _challenge != null
      ? null
      : switch (_game.core.mode) {
          GameMode.journey => null,
          GameMode.single => 'single:${_game.core.singleWorld.name}',
          final mode => mode.name,
        };

  int get _best => switch (_modeKey) {
    null => _profile.bestScore,
    final key => _profile.modeBest(key),
  };

  void _recordRound() {
    if (_roundRecorded) return;
    _roundRecorded = true;
    if (_game.core.tuned) return;
    unawaited(
      switch (_modeKey) {
        null => _profile.recordScore(_game.core.score),
        final key => _profile.recordModeScore(key, _game.core.score),
      }.catchError((Object error) {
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

  /// Starts a round: a [challenge], a [mode] picked in the menu (in [world]
  /// for a single dimension), or the last mode again.
  /// [visit] and [realm] are where the admin panel starts a journey.
  void _start({
    String? challenge,
    GameMode? mode,
    WorldId? world,
    WorldId? visit,
    Realm? realm,
  }) {
    _recordRound();
    unawaited(_profile.saveRound(null).catchError((_) {}));
    _savedLandings = -1;
    _challenge = null;
    _challengeResult = false;
    final core = _game.core;
    if (challenge != null || visit != null) {
      core.mode = GameMode.journey;
    } else if (mode != null) {
      core.mode = mode;
      core.singleWorld = world ?? WorldId.home;
    }
    core.portalsEnabled = challenge == null;
    core
      ..power = challenge == null ? BallPower.of(_profile.selectedBall) : null
      ..tuning = _profile.tuning;
    // A journey starts again in the world it was in; from the main menu
    // that is Pixel Lands.
    // Up the world tree a lost round goes on from the realm it was in.
    _game.restart(
      world: challenge != null ? WorldId.home : visit ?? core.retryWorld,
      realm: challenge == null && mode == null
          ? realm ?? core.retryRealm
          : null,
    );
    _roundRecorded = false;
    _bestBefore = _best;
    _seenLandings = 0;
    _seenTouchdowns = 0;
    _seenMisses = 0;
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
    // Going to the menu ends the round; only a closed app carries it on.
    unawaited(_profile.saveRound(null).catchError((_) {}));
    _game.setMenuPaused(true);
    setState(() {
      _challenge = null;
      _challengeResult = false;
      _game.trackClock = false;
      _menu = MenuPage.home;
      _pages.clear();
    });
    _game.core
      ..mode = GameMode.journey
      ..portalsEnabled = true;
    _applyRules();
    _game.restart();
  }

  /// From the pause menu, round the world and back.
  void _look(bool on) {
    setState(() => on ? _game.startLooking() : _game.stopLooking());
  }

  void _back() {
    if (_game.looking) {
      _look(false);
    } else if (_challengeResult) {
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
        !_challengeResult &&
        _game.core.state != GameState.gameOver) {
      _saveRound();
    }
    if (state != AppLifecycleState.resumed &&
        _menu == null &&
        !_challengeResult) {
      _open(MenuPage.pause);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_wide) {
      unawaited(
        SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.portraitUp,
        ]),
      );
    }
    _profile.removeListener(_profileChanged);
    _game.changes.removeListener(_gameChanged);
    if (widget.profile == null) _profile.dispose();
    unawaited(_feedback.dispose());
    super.dispose();
  }

  Vec2 _worldPosition(PointerEvent event, Size viewport) {
    // Only the way a finger moves matters, so any origin will do.
    final unitsPerPixel = 1 / _game.unit;
    return Vec2(
      event.localPosition.dx * unitsPerPixel,
      (viewport.height - event.localPosition.dy) * unitsPerPixel +
          _game.core.cameraBottom,
    );
  }

  /// White HUD text reads on the painted sky and dark backdrops; ink on
  /// the light ones. Ice Peak and the Moon are night skies.
  bool get _lightHud =>
      !_game.core.world.isHome ||
      _profile.selectedBackground == 'night' ||
      _profile.selectedBackground == 'islands';

  /// Rim and shadow colours of each world's HUD.
  static Color _worldInk(WorldId world) => switch (world) {
    WorldId.home => const Color(0xFF12301F),
    WorldId.ice => const Color(0xFF152B57),
    WorldId.moon => const Color(0xFF2A1B4F),
    WorldId.fire => const Color(0xFF3A0E0A),
    WorldId.stadium => const Color(0xFF14285E),
    _ => Color(mythLook(world)!.ink),
  };

  /// The name of the realm the ball has just come to, or of what the dice
  /// have just brought.
  String? get _newRule => switch ((_game.newRealm, _game.newDice)) {
    (final realm?, _) => realmName(realm, _profile.language),
    (_, final rule?) => diceName(rule, _profile.language),
    _ => null,
  };

  Widget _score(double height, bool night) => SizedBox(
    height: height,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        '${_game.core.score}',
        key: const Key('game-score'),
        semanticsLabel: '${_t('Счёт', 'Score')}: ${_game.core.score}',
        style: _scoreStyle(night),
      ),
    ),
  );

  /// The points of the two teams of the match: the player's on the left, in
  /// the colours they fly in.
  Widget _matchBadge() {
    final match = _game.core.match;
    if (match == null ||
        (_game.core.state == GameState.gameOver && !_game.matchEnding)) {
      return const SizedBox.shrink();
    }
    Widget side(String key, int points, Color color, Color rim) => DecoratedBox(
      decoration: ShapeDecoration(
        color: color,
        shape: PixelBorder(
          unit: 2,
          side: BorderSide(color: rim, width: 2),
          light: const Color(0x33FFFFFF),
          shade: const Color(0x40000000),
        ),
      ),
      child: Container(
        constraints: const BoxConstraints(minWidth: 58),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Text(
          '$points',
          key: Key(key),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontFamily: 'PressStart2P',
            fontSize: 14,
            height: 1.1,
            shadows: [Shadow(color: Color(0x99000000), offset: Offset(0, 2))],
          ),
        ),
      ),
    );
    return Semantics(
      label:
          '${_t('Матч', 'Match')} '
          '${match.homePoints} : ${match.awayPoints}',
      excludeSemantics: true,
      child: Row(
        key: const Key('match-badge'),
        mainAxisSize: MainAxisSize.min,
        children: [
          side(
            'match-home',
            match.homePoints,
            const Color(0xFFC85E16),
            const Color(0xFFFFE68C),
          ),
          const SizedBox(width: 4),
          side(
            'match-away',
            match.awayPoints,
            const Color(0xFF1F62AE),
            const Color(0xFFE8F8FF),
          ),
        ],
      ),
    );
  }

  /// Small HUD text; white with a soft shadow where it sits over painted
  /// art, so it stays readable in front of busy islands.
  TextStyle _hudTextStyle(bool light) => light
      ? const TextStyle(
          color: Colors.white,
          shadows: [
            Shadow(
              color: Color(0xB3000000),
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
          ],
        )
      : const TextStyle();

  TextStyle _scoreStyle(bool light) => TextStyle(
    color: light ? const Color(0xE6FFF6C8) : const Color(0x59000000),
    fontFamily: 'PressStart2P',
    fontSize: GameConfig.scoreSize * 0.7,
    height: 1,
    shadows: light
        ? [
            Shadow(
              color: _worldInk(_game.core.world),
              offset: const Offset(6, 6),
            ),
          ]
        : null,
  );

  /// What a mode counts besides points: the seconds of a sprint, the
  /// dimensions of a tour.
  String? get _modeCount {
    final core = _game.core;
    if (_challenge != null) return null;
    if (core.timeLeft case final left?) return '${left.ceil()}';
    if (core.mode != GameMode.tour) return null;
    return '${core.toured.length}/${core.mode.worlds.length}';
  }

  String? get _challengeLabel => _challenge == null
      ? null
      : '${_challenge!.definition.playerNameFor(_profile.language)}\n${_challenge!.labelFor(_profile.language)}';

  /// Light system bar icons over the night court, the painted sky of the
  /// islands and the other worlds while playing; dark ones over the menus.
  bool get _lightSystemBars => (_menu == null || _game.looking) && _lightHud;

  Color get _navigationBarColor => !_lightSystemBars
      ? const Color(GameConfig.backgroundColor)
      : switch (_game.core.world) {
          WorldId.ice => const Color(0xFF0F2547),
          WorldId.moon => const Color(0xFF0B0B1E),
          WorldId.fire => const Color(0xFF2A0B0D),
          WorldId.stadium => const Color(0xFF2E1D12),
          WorldId.home =>
            _profile.selectedBackground == 'night'
                ? const Color(0xFF172230)
                : const Color(0xFF12301F),
          final world => Color(mythLook(world)!.bar),
        };

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value:
        (_lightSystemBars
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: _navigationBarColor,
              systemNavigationBarIconBrightness: _lightSystemBars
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
                        builder: (context, value, child) => _game.turning
                            ? const SizedBox.shrink()
                            : Column(
                                children: [
                                  // One line across the top when the phone
                                  // lies on its side.
                                  if (_game.core.wide)
                                    Row(
                                      children: [
                                        const Spacer(),
                                        _matchBadge(),
                                        Expanded(
                                          child: Align(
                                            alignment: Alignment.centerRight,
                                            child: _score(40, night),
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    SizedBox(
                                      width: double.infinity,
                                      child: _score(
                                        widget.debugInput
                                            ? GameConfig.scoreSize / 2
                                            : GameConfig.scoreSize,
                                        night,
                                      ),
                                    ),
                                  if (_newRule case final rule?)
                                    Text(
                                      rule,
                                      key: const Key('realm-name'),
                                      style: TextStyle(
                                        color: const Color(0xFFFFF6C8),
                                        fontFamily: 'PressStart2P',
                                        fontSize: 18,
                                        height: 1.6,
                                        shadows: [
                                          for (final offset in const [
                                            Offset(2, 0),
                                            Offset(-2, 0),
                                            Offset(0, 2),
                                            Offset(0, -2),
                                            Offset(2, 4),
                                          ])
                                            Shadow(
                                              color: _worldInk(
                                                _game.core.world,
                                              ),
                                              offset: offset,
                                            ),
                                        ],
                                      ),
                                    ),
                                  if (_modeCount case final count?)
                                    Text(
                                      count,
                                      key: const Key('mode-count'),
                                      style: _hudTextStyle(night).copyWith(
                                        fontFamily: 'PressStart2P',
                                        fontSize: 18,
                                        color: (_game.core.timeLeft ?? 99) < 10
                                            ? const Color(0xFFFFB347)
                                            : null,
                                      ),
                                    ),
                                  if (_challengeLabel case final label?)
                                    Text(
                                      label,
                                      key: const Key('challenge-progress'),
                                      textAlign: TextAlign.center,
                                      style: _hudTextStyle(night),
                                    ),
                                  // Diagnostics get the room that is left.
                                  Expanded(
                                    child: widget.debugInput
                                        ? Align(
                                            alignment: Alignment.topLeft,
                                            child: ClipRect(
                                              child: _debugOverlay(),
                                            ),
                                          )
                                        : _game.core.state ==
                                                  GameState.gameOver &&
                                              _challenge == null &&
                                              !_game.matchEnding
                                        ? Center(
                                            child: SingleChildScrollView(
                                              child: _gameOverCard(),
                                            ),
                                          )
                                        : const SizedBox.shrink(),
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
                        // A round, visible target that stays quiet.
                        style: IconButton.styleFrom(
                          backgroundColor: _game.core.wide
                              ? const Color(0x99142850)
                              : night
                              ? const Color(0x66FFFFFF)
                              : const Color(0x14000000),
                          minimumSize: const Size(48, 48),
                          shape: const PixelBorder(steps: 3),
                        ),
                        icon: Icon(
                          Icons.pause_rounded,
                          color: _game.core.wide
                              ? Colors.white
                              : const Color(0xFFA4A4A4),
                          size: 30,
                        ),
                      ),
                    ),
                  ),
                ],
                if (_game.looking)
                  LookAround(
                    game: _game,
                    closeLabel: _t('Назад', 'Back'),
                    onClose: () => _look(false),
                  )
                else if (_menu case final page?)
                  GameMenu(
                    page: page,
                    best: _best,
                    onMode: (mode, world) => _start(mode: mode, world: world),
                    profile: _profile,
                    score: _game.core.score,
                    onPlay: () => _start(),
                    onResume: _resume,
                    onHome: _home,
                    onBack: _back,
                    onPickPhoto: _pickPhoto,
                    onPage: _open,
                    onChallenge: (id) => _start(challenge: id),
                    onRestart: () =>
                        _start(challenge: _challenge?.definition.id),
                    onLook: _game.canLookAround ? () => _look(true) : null,
                    importingPhoto: _importingPhoto,
                    adminGate: widget.adminGate,
                    onVisit: (world, realm) =>
                        _start(visit: world, realm: realm),
                    counts: !_game.core.tuned,
                    theme: WorldMenuTheme.of(_game.core.world),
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

  /// The score of the round that just ended next to the record, as most
  /// games show it. It lets touches through: a drag starts the next round.
  Widget _gameOverCard() {
    final score = _game.core.score;
    final counts = !_game.core.tuned;
    final best = counts ? math.max(score, _best) : _best;
    final record = counts && score > 0 && score > _bestBefore;
    return DecoratedBox(
      key: const Key('game-over'),
      decoration: const ShapeDecoration(
        color: Color(0xE612301F),
        shape: PixelBorder(
          steps: 3,
          side: BorderSide(color: Color(0xFF5CD483), width: 3),
          light: Color(0x26FFFFFF),
          shade: Color(0x40000000),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 18, 28, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _game.core.finished
                  ? _game.core.mode == GameMode.match
                        ? _t('МАТЧ ВЫИГРАН!', 'MATCH WON!')
                        : _t('КРУГОСВЕТКА ПРОЙДЕНА!', 'TOUR COMPLETE!')
                  : record
                  ? _t('НОВЫЙ РЕКОРД!', 'NEW RECORD!')
                  : _t('ИГРА ОКОНЧЕНА', 'GAME OVER'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: record ? const Color(0xFFFFD84A) : Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
            if (_challenge == null && _game.core.mode != GameMode.journey)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  switch (_game.core.mode) {
                    GameMode.single => worldCard(_game.core.singleWorld),
                    final mode => modeCard(mode),
                  }.nameFor(_profile.language),
                  key: const Key('game-over-mode'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFB4E8D8),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (_game.core.match case final match?)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${_t('Счёт', 'Points')}  '
                  '${match.homePoints} : ${match.awayPoints}',
                  key: const Key('game-over-match'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFB4E8D8),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              '$score',
              key: const Key('game-over-score'),
              style: const TextStyle(
                color: Color(0xFFFFF6C8),
                fontFamily: 'PressStart2P',
                fontSize: 40,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.emoji_events_rounded,
                  color: Color(0xFFFF8C00),
                  size: 22,
                ),
                const SizedBox(width: 6),
                Text(
                  _t('РЕКОРД  $best', 'BEST  $best'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _debugOverlay() {
    final core = _game.core;
    final state = core.state == GameState.gameOver
        ? 'GAME_OVER'
        : core.state.name.toUpperCase();
    return ColoredBox(
      key: const Key('input-debug-overlay'),
      color: const Color(GameConfig.debugBackgroundColor),
      child: Padding(
        padding: const EdgeInsets.all(GameConfig.debugPadding),
        child: Text(
          '$state  L=${core.dragLength.toStringAsFixed(2)} u  '
          's=${core.strength.toStringAsFixed(2)}\n'
          'updates=${core.updateCount}  t=${core.elapsedTime.toStringAsFixed(2)} s\n'
          'score=${core.score}  island=${core.standing?.id ?? 0}\n'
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
    );
  }
}
