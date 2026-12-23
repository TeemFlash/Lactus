import 'dart:async';
import 'dart:math' as math;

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
  int _seenLandings = 0;
  int _seenTouchdowns = 0;
  int _seenMisses = 0;
  int? _seenStray;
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
    _challengeResult = false;
    _roundRecorded = false;
    _bestBefore = _profile.bestScore;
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
    _turnScreen();
    if (core.touchdowns < _seenTouchdowns ||
        core.landings < _seenLandings ||
        (_roundRecorded && core.state == GameState.aiming)) {
      // A new round started.
      _roundRecorded = false;
      _bestBefore = _profile.bestScore;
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

  /// Whether the screen was asked to lie on its side.
  bool _wide = false;

  /// The Wizard Stadium is played with the phone on its side, everything
  /// else upright.
  void _turnScreen() {
    final wide = _game.core.world.wide;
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
    unawaited(_profile.saveRound(null).catchError((_) {}));
    _savedLandings = -1;
    _challenge = null;
    _challengeResult = false;
    // A classic round starts again in the world it was in; from the main
    // menu that is Pixel Lands.
    _game.restart(world: challenge == null ? _game.core.world : WorldId.home);
    _roundRecorded = false;
    _bestBefore = _profile.bestScore;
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

  String _worldName(WorldId world) => switch (world) {
    WorldId.home => _t('Снова дома!', 'Back home!'),
    WorldId.ice => _t('Ледяной пик', 'Ice Peak'),
    WorldId.moon => _t('Луна', 'The Moon'),
    WorldId.fire => _t('Огненные земли', 'Ember Lands'),
    WorldId.stadium => _t('Стадион чародеев', 'Wizard Stadium'),
  };

  /// What is different there, under the title on arrival.
  String? _worldRules(WorldId world) => switch (world) {
    WorldId.home => null,
    WorldId.ice => _t('Очки ×2 · лёд скользкий', 'Points ×2 · slippery ice'),
    WorldId.moon => _t(
      'Очки ×2 · слабая гравитация',
      'Points ×2 · low gravity',
    ),
    WorldId.fire => _t(
      'Очки ×3 · снизу поднимается лава',
      'Points ×3 · the lava is rising',
    ),
    WorldId.stadium => _t(
      'Очки ×3 · волшебники ловят мяч',
      'Points ×3 · dodge the wizards',
    ),
  };

  /// Rim and shadow colours of each world's HUD.
  static Color _worldInk(WorldId world) => switch (world) {
    WorldId.home => const Color(0xFF12301F),
    WorldId.ice => const Color(0xFF152B57),
    WorldId.moon => const Color(0xFF2A1B4F),
    WorldId.fire => const Color(0xFF3A0E0A),
    WorldId.stadium => const Color(0xFF14285E),
  };

  static Color _worldAccent(WorldId world) => switch (world) {
    WorldId.home => const Color(0xFF5CD483),
    WorldId.ice => const Color(0xFF8FDDF5),
    WorldId.moon => const Color(0xFFC59BFF),
    WorldId.fire => const Color(0xFFFF8A2A),
    WorldId.stadium => const Color(0xFFE8B84A),
  };

  /// Under the score away from home: where the ball is and that points
  /// count double there.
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

  Widget _worldBadge() {
    final world = _game.core.world;
    if (world.isHome) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: DecoratedBox(
        key: const Key('world-badge'),
        decoration: ShapeDecoration(
          color: _worldInk(world).withValues(alpha: 0.85),
          shape: PixelBorder(
            unit: 2,
            side: BorderSide(color: _worldAccent(world), width: 2),
            light: const Color(0x26FFFFFF),
            shade: const Color(0x40000000),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Text(
            '${_worldName(world).toUpperCase()}  ×${world.scoreMultiplier}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }

  /// The time the ball still has to hold out against the wizards of the
  /// Wizard Stadium, counting down; orange for the last ten seconds.
  Widget _chaseBadge() {
    final core = _game.core;
    final left = core.chaseLeft;
    if (left == null || core.chaseWon || core.state == GameState.gameOver) {
      return const SizedBox.shrink();
    }
    final seconds = left.ceil();
    final urgent = seconds <= 10;
    final clock =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: DecoratedBox(
        key: const Key('chase-badge'),
        decoration: ShapeDecoration(
          color: (urgent ? const Color(0xFF8A2A1A) : _worldInk(core.world))
              .withValues(alpha: 0.88),
          shape: PixelBorder(
            unit: 2,
            side: BorderSide(
              color: urgent ? const Color(0xFFFFB870) : const Color(0xFF7CFFE0),
              width: 2,
            ),
            light: const Color(0x26FFFFFF),
            shade: const Color(0x40000000),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Text(
            '${_t('ПРОДЕРЖИСЬ', 'HOLD OUT')}  $clock',
            key: const Key('chase-clock'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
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

  Widget _hint(String text, bool light) {
    final label = Text(
      text,
      key: const Key('game-hint'),
      textAlign: TextAlign.center,
      style: _hudTextStyle(light),
    );
    final world = _game.core.world;
    if (world != WorldId.fire && !world.wide) return label;
    // Over the lava or the busy stands a dark chip keeps it readable.
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: world.wide ? const Color(0xB31A2348) : const Color(0xB33A0E0A),
        shape: const PixelBorder(unit: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: label,
      ),
    );
  }

  String? get _instruction => switch (_game.core.state) {
    // The lava warnings come first: they are the ones that cannot wait.
    GameState.idle || GameState.aiming when _game.eruptionWarning => _t(
      'Извержение! Лава поднимается быстрее',
      'Eruption! The lava rises faster',
    ),
    GameState.idle || GameState.aiming when _game.lavaWarning => _t(
      'Лава поднимается, прыгай выше!',
      'The lava is rising: jump higher!',
    ),
    GameState.idle || GameState.aiming when _game.diveWarning => _t(
      'Волшебник рядом, прыгай!',
      'A wizard is close: jump!',
    ),
    GameState.idle || GameState.aiming when _game.crumbleWarning => _t(
      'Остров рассыпается, прыгай!',
      'The island is crumbling: jump!',
    ),
    GameState.idle || GameState.aiming when _game.frostWarning => _t(
      'Мяч замерзает, прыгай скорее!',
      'The ball is freezing: jump soon!',
    ),
    GameState.idle || GameState.aiming
        when _game.core.chaseWon && _game.core.portal != null =>
      _t('Ты выстоял! Прыгни в портал', 'You held out! Jump into the portal'),
    GameState.idle
        when (_game.core.chaseLeft ?? 0) > GameConfig.chaseTime - 4 =>
      _t(
        'Волшебники ловят мяч! Продержись '
            '${GameConfig.chaseTime.round()} секунд',
        'Wizards are after the ball! Hold out for '
            '${GameConfig.chaseTime.round()} seconds',
      ),
    GameState.idle ||
    GameState.aiming when _game.core.strayPortal != null => _t(
      'Рядом открылся портал, успей прыгнуть!',
      'A portal opened beside you: jump in before it closes!',
    ),
    // At the end of the road the only way on is the portal.
    GameState.idle
        when _game.core.portal != null && _game.core.nextIsland == null =>
      _portalHint(_game.core.portal!.destination),
    GameState.aiming when _game.core.rolling => _t(
      'Мяч катится: прыжок слабее',
      'The ball is rolling: a weaker jump',
    ),
    GameState.idle when _game.core.world.wide => _t(
      'Бросай мяч, а в воздухе бросай ещё',
      'Throw the ball, then again in mid-air',
    ),
    GameState.idle || GameState.aiming when _game.core.inCave => _t(
      'Потяни и отпусти: выпрыгни из пещеры направо',
      'Drag and release: jump out of the cave to the right',
    ),
    GameState.idle when _game.core.landings == 0 => _t(
      'Потяни и отпусти, чтобы прыгнуть на остров',
      'Drag and release to jump onto an island',
    ),
    GameState.gameOver when _game.core.catcher != null => _t(
      'Мяч поймали! Коснись, чтобы начать заново',
      'The ball was caught! Tap to play again',
    ),
    GameState.gameOver => _t(
      'Потяни, чтобы начать заново',
      'Drag to play again',
    ),
    _ => null,
  };

  String _portalHint(WorldId destination) => switch (destination) {
    WorldId.home => _t(
      'Портал с домиком ведёт домой',
      'The portal with the house leads home',
    ),
    WorldId.ice => _t(
      'Залети в портал: он ведёт на Ледяной пик',
      'Fly into the portal to reach Ice Peak',
    ),
    WorldId.moon => _t(
      'Залети в портал: он ведёт на Луну',
      'Fly into the portal to reach the Moon',
    ),
    WorldId.fire => _t(
      'Залети в портал: он ведёт в Огненные земли',
      'Fly into the portal to reach the Ember Lands',
    ),
    WorldId.stadium => _t(
      'Залети в портал: он ведёт на Стадион чародеев',
      'Fly into the portal to reach the Wizard Stadium',
    ),
  };

  String? get _challengeLabel => _challenge == null
      ? null
      : '${_challenge!.definition.playerNameFor(_profile.language)}\n${_challenge!.labelFor(_profile.language)}';

  /// Light system bar icons over the night court, the painted sky of the
  /// islands and the other worlds while playing; dark ones over the menus.
  bool get _lightSystemBars => _menu == null && _lightHud;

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
                                  if (_game.core.world.wide)
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Align(
                                            alignment: Alignment.centerRight,
                                            child: _worldBadge(),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                          ),
                                          child: _score(48, night),
                                        ),
                                        Expanded(
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: _chaseBadge(),
                                          ),
                                        ),
                                      ],
                                    )
                                  else ...[
                                    SizedBox(
                                      width: double.infinity,
                                      child: _score(
                                        widget.debugInput
                                            ? GameConfig.scoreSize / 2
                                            : GameConfig.scoreSize,
                                        night,
                                      ),
                                    ),
                                    _worldBadge(),
                                  ],
                                  // The ball starts at the bottom there, so
                                  // the hint goes to the top.
                                  if (_game.core.world.wide)
                                    if (_instruction case final instruction?)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: _hint(instruction, night),
                                      ),
                                  if (_challengeLabel case final label?)
                                    Text(
                                      label,
                                      key: const Key('challenge-progress'),
                                      textAlign: TextAlign.center,
                                      style: _hudTextStyle(night),
                                    ),
                                  // Diagnostics get the room that is left and
                                  // never push the hint off a small screen.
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
                                              !_game.carryingOff
                                        ? Center(
                                            child: SingleChildScrollView(
                                              child: _gameOverCard(),
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                  if (!_game.core.world.wide)
                                    if (_instruction case final instruction?)
                                      _hint(instruction, night),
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
                          backgroundColor: night
                              ? const Color(0x66FFFFFF)
                              : const Color(0x14000000),
                          minimumSize: const Size(48, 48),
                          shape: const PixelBorder(steps: 3),
                        ),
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
                  IgnorePointer(
                    child: ValueListenableBuilder<int>(
                      valueListenable: _game.changes,
                      builder: (context, value, child) =>
                          _game.core.worldVisits == 0
                          ? const SizedBox.shrink()
                          : _WorldBanner(
                              key: ValueKey(_game.core.worldVisits),
                              title: _worldName(_game.core.world),
                              rules: _worldRules(_game.core.world),
                              ink: _worldInk(_game.core.world),
                              accent: _worldAccent(_game.core.world),
                              // Clear of the clock and the hint at the top.
                              lower: _game.core.world.chases,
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
                    onRestart: () =>
                        _start(challenge: _challenge?.definition.id),
                    importingPhoto: _importingPhoto,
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
    final best = math.max(score, _profile.bestScore);
    final record = score > 0 && score > _bestBefore;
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
              record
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
            if (_game.core.catcher != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _t('Тебя поймал волшебник', 'A wizard caught you'),
                  key: const Key('game-over-caught'),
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

/// A big title that pops in when the round arrives in a new world, with
/// what is different there underneath.
class _WorldBanner extends StatelessWidget {
  const _WorldBanner({
    super.key,
    required this.title,
    required this.rules,
    required this.ink,
    required this.accent,
    this.lower = false,
  });

  final String title;
  final String? rules;
  final Color ink;
  final Color accent;

  /// Whether it sits lower down, to leave room for a second badge.
  final bool lower;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 2400),
    builder: (context, t, child) {
      final opacity = t < 0.1
          ? t / 0.1
          : t > 0.78
          ? (1 - t) / 0.22
          : 1.0;
      final pop = t < 0.18 ? Curves.easeOutBack.transform(t / 0.18) : 1.0;
      return Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Align(
          alignment: Alignment(0, lower ? 0 : -0.3),
          child: Transform.scale(scale: 0.6 + 0.4 * pop, child: child),
        ),
      );
    },
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        key: const Key('world-banner'),
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title.toUpperCase(),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFFFFF6C8),
                fontFamily: 'PressStart2P',
                fontSize: 26,
                height: 1.4,
                shadows: [Shadow(color: ink, offset: const Offset(4, 4))],
              ),
            ),
          ),
          if (rules case final rules?) ...[
            const SizedBox(height: 10),
            DecoratedBox(
              decoration: ShapeDecoration(
                color: ink.withValues(alpha: 0.85),
                shape: PixelBorder(
                  unit: 2,
                  side: BorderSide(color: accent, width: 2),
                  light: const Color(0x26FFFFFF),
                  shade: const Color(0x40000000),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Text(
                  rules,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
