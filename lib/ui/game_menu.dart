import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/admin_gate.dart';
import '../data/app_language.dart';
import '../data/challenges.dart';
import '../data/customization_catalog.dart';
import '../data/mode_catalog.dart';
import '../data/player_profile.dart';
import '../game_core/game_mode.dart';
import '../game_core/worlds.dart';
import 'admin_panel.dart';
import 'menu_theme.dart';
import 'pixel_border.dart';

enum MenuPage {
  home,
  pause,
  balls,
  backgrounds,
  records,
  settings,
  challenges,
  modes,
  admin,
}

class GameMenu extends StatelessWidget {
  const GameMenu({
    super.key,
    required this.page,
    required this.profile,
    required this.score,
    required this.onPlay,
    required this.onResume,
    required this.onHome,
    required this.onBack,
    required this.onPickPhoto,
    required this.onPage,
    required this.onChallenge,
    this.onMode,
    this.best,
    this.onRestart,
    this.onLook,
    this.importingPhoto = false,
    this.adminGate = const AdminGate(),
    this.onVisit,
    this.counts = true,
    this.theme = WorldMenuTheme.classic,
  });

  final MenuPage page;
  final PlayerProfile profile;
  final int score;
  final VoidCallback onPlay;
  final VoidCallback onResume;
  final VoidCallback onHome;
  final VoidCallback onBack;
  final VoidCallback onPickPhoto;
  final ValueChanged<MenuPage> onPage;
  final ValueChanged<String> onChallenge;

  /// Starts a round in a mode, in the given dimension for a single one.
  final void Function(GameMode mode, WorldId? world)? onMode;

  /// The record of the mode being played; the journey's when null.
  final int? best;

  /// Starts the round over from the pause menu.
  final VoidCallback? onRestart;

  /// Looks round the world from the pause menu, where it goes all the way
  /// round.
  final VoidCallback? onLook;
  final bool importingPhoto;

  /// The password of the admin panel, and its way into any world.
  final AdminGate adminGate;
  final void Function(WorldId world, Realm? realm)? onVisit;

  /// Whether the round can set a record; one of a changed game cannot.
  final bool counts;

  /// The look of every page but the start screen, which stays [WorldMenuTheme.classic].
  final WorldMenuTheme theme;

  WorldMenuTheme get _look =>
      page == MenuPage.home ? WorldMenuTheme.classic : theme;
  Color get _ink => _look.ink;
  Color get _muted => _look.muted;
  Color get _orange => _look.accent;
  Color get _blue => _look.primary;

  TextStyle _titleStyle(double size) => TextStyle(
    color: _look.title,
    fontFamily: _look.titleFont,
    fontSize: _look.titleFont == null ? size : size * 0.72,
    fontWeight: FontWeight.w900,
    height: _look.titleFont == null ? null : 1.4,
  );

  String _t(String ru, String en) => profile.language.text(ru, en);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: profile,
    builder: (menuContext, child) => GestureDetector(
      key: page == MenuPage.home ? const Key('home-empty-space') : null,
      behavior: HitTestBehavior.opaque,
      onTap: page == MenuPage.home ? onPlay : null,
      child: Material(
        key: Key('menu-${page.name}'),
        color: page == MenuPage.home
            ? Colors.transparent
            : (page == MenuPage.settings && _look == WorldMenuTheme.classic
                      ? const Color(0xFFF3F1EE)
                      : _look.background)
                  .withValues(alpha: page == MenuPage.pause ? 0.90 : 0.98),
        child: _withScenery(
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: DefaultTextStyle(
                      style: TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontFamily: 'Roboto',
                        fontWeight: FontWeight.w700,
                      ),
                      child: switch (page) {
                        MenuPage.home => _fill(
                          constraints.maxHeight - 32,
                          _home(context, constraints.biggest),
                        ),
                        MenuPage.pause => _fill(
                          constraints.maxHeight - 32,
                          _pause(context),
                        ),
                        MenuPage.balls => _balls(context),
                        MenuPage.backgrounds => _backgrounds(context),
                        MenuPage.records => _records(),
                        MenuPage.settings => _settings(context),
                        MenuPage.challenges => _challenges(context),
                        MenuPage.modes => _modes(context),
                        MenuPage.admin => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _header(_t('АДМИН-ПАНЕЛЬ', 'ADMIN PANEL')),
                            const SizedBox(height: 20),
                            AdminPanel(
                              profile: profile,
                              gate: adminGate,
                              look: _look,
                              cardShape: _cardShape,
                              onVisit: onVisit,
                            ),
                          ],
                        ),
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// The world's scenery under the page, when the page has one.
  Widget _withScenery(Widget child) {
    final world = page == MenuPage.home ? null : _look.scenery;
    if (world == null) return child;
    return CustomPaint(painter: MenuScenery(world), child: child);
  }

  /// At least a screen tall, so [child] can push its actions down to the
  /// thumb; it still scrolls when the text is very large.
  Widget _fill(double height, Widget child) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: math.max(0, height)),
    child: IntrinsicHeight(child: child),
  );

  // The menus follow four rules of thumb:
  // * Hick: few choices at a time, and the main one stands out.
  // * Fitts: the actions used most are big and low, under the thumb.
  // * Jakob: what players know from other games (tap to play, a pause menu
  //   that resumes first, a back arrow, a game over card).
  // * Proximity: things that belong together sit together.
  Widget _home(BuildContext context, Size safeViewport) {
    final height = safeViewport.height - 32;
    // On a short screen the gaps give way, so that every tile is in sight.
    final short = height < 680;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 23;
    final ball = ballStyles.firstWhere(
      (style) => style.id == profile.selectedBall,
      orElse: () => ballStyles.first,
    );
    final tiles = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The two looks of the game side by side, the mode under them.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _tile(
                  key: 'open-balls',
                  label: _t('МЯЧ', 'BALL'),
                  icon: Icons.sports_basketball_rounded,
                  picture: Image.asset(
                    ball.asset,
                    height: 46,
                    filterQuality: FilterQuality.none,
                    excludeFromSemantics: true,
                  ),
                  onTap: () => onPage(MenuPage.balls),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _tile(
                  key: 'open-backgrounds',
                  label: _t('ФОН', 'BACKGROUND'),
                  icon: Icons.wallpaper_rounded,
                  onTap: () => onPage(MenuPage.backgrounds),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _tile(
          key: 'open-modes',
          label: _t('РЕЖИМЫ', 'MODES'),
          icon: Icons.auto_awesome_rounded,
          horizontal: true,
          onTap: () => onPage(MenuPage.modes),
        ),
        const SizedBox(height: 12),
        _tile(
          key: 'open-challenges',
          label: _t('ИСПЫТАНИЯ', 'CHALLENGES'),
          icon: Icons.workspace_premium_rounded,
          horizontal: true,
          onTap: () => onPage(MenuPage.challenges),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _iconButton(
              key: 'open-settings',
              icon: Icons.settings_rounded,
              label: _t('Настройки', 'Settings'),
              onTap: () => onPage(MenuPage.settings),
            ),
            const Spacer(),
            // The best score opens the table of records.
            _bestScore(),
          ],
        ),
        SizedBox(height: short ? 4 : (height * .07).clamp(20, 64)),
        const _Wordmark(),
        const Spacer(),
        SizedBox(height: short ? 8 : (height * .12).clamp(24, 120)),
        _TapToPlay(label: _t('Нажми, чтобы играть', 'Tap to play')),
        const SizedBox(height: 14),
        if (largeText)
          tiles
        else
          // The left of the screen stays free: tapping it starts a round.
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(flex: 3, child: SizedBox.shrink()),
              const SizedBox(width: 7),
              Expanded(flex: 7, child: tiles),
            ],
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _bestScore() => Semantics(
    button: true,
    label: _t(
      'Рекорды, лучший счёт ${profile.bestScore}',
      'High scores, best ${profile.bestScore}',
    ),
    child: ExcludeSemantics(
      child: Material(
        color: Colors.white.withValues(alpha: .72),
        shape: const PixelBorder(
          steps: 3,
          light: Color(0x66FFFFFF),
          shade: Color(0x22000000),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('open-records'),
          onTap: () => onPage(MenuPage.records),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${profile.bestScore}',
                    style: TextStyle(color: _ink, fontSize: 24),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.emoji_events_rounded, color: _orange, size: 28),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _pause(BuildContext context) {
    // A phone on its side has little height: closer together, all fits.
    final low = MediaQuery.sizeOf(context).height < 480;
    final standing = best ?? profile.bestScore;
    final record = counts ? math.max(score, standing) : standing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _iconButton(
              key: 'open-settings',
              icon: Icons.settings_rounded,
              label: _t('Настройки', 'Settings'),
              onTap: () => onPage(MenuPage.settings),
            ),
            // This round's score and the best one, together.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _t('СЧЁТ  $score', 'SCORE  $score'),
                    key: const Key('pause-score'),
                    textAlign: TextAlign.right,
                    style: TextStyle(color: _ink, fontSize: 22),
                  ),
                  Text(
                    _t('РЕКОРД  $record', 'BEST  $record'),
                    key: const Key('pause-best'),
                    textAlign: TextAlign.right,
                    style: TextStyle(color: _muted, fontSize: 15),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Spacer(),
        Text(
          _t('ПАУЗА', 'PAUSED'),
          textAlign: TextAlign.center,
          style: _look.titleFont == null
              ? TextStyle(
                  color: _muted,
                  fontSize: low ? 32 : 46,
                  fontWeight: FontWeight.w900,
                )
              : _titleStyle(low ? 32 : 46).copyWith(
                  shadows: [
                    Shadow(color: _look.background, offset: const Offset(3, 3)),
                  ],
                ),
        ),
        const Spacer(),
        SizedBox(height: low ? 6 : 28),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // One clear way back into the game, the biggest and lowest
              // button but one; then the two ways out; then the extras.
              _PillButton(
                controlKey: 'resume-game',
                label: _t('ПРОДОЛЖИТЬ', 'RESUME'),
                icon: Icons.play_arrow_rounded,
                color: _blue,
                onTap: onResume,
                large: true,
              ),
              SizedBox(height: low ? 8 : 16),
              _pairOrColumn(context, [
                if (onRestart != null)
                  _pill(
                    key: 'restart-game',
                    label: _t('ЗАНОВО', 'RESTART'),
                    icon: Icons.replay_rounded,
                    color: _look.secondary,
                    onTap: onRestart,
                  ),
                _pill(
                  key: 'go-home',
                  label: _t('В МЕНЮ', 'MENU'),
                  icon: Icons.home_rounded,
                  color: _look.secondary,
                  onTap: onHome,
                ),
              ]),
              SizedBox(height: low ? 4 : 18),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (onLook case final look?)
                    _textAction(
                      key: 'look-around',
                      label: _t('ОСМОТРЕТЬСЯ', 'LOOK AROUND'),
                      icon: Icons.threesixty_rounded,
                      onTap: look,
                    ),
                  _textAction(
                    key: 'open-balls',
                    label: _t('МОЙ МЯЧ', 'MY BALL'),
                    icon: Icons.sports_basketball_rounded,
                    onTap: () => onPage(MenuPage.balls),
                  ),
                  _textAction(
                    key: 'open-records',
                    label: _t('РЕКОРДЫ', 'HIGH SCORES'),
                    icon: Icons.leaderboard_rounded,
                    onTap: () => onPage(MenuPage.records),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Two buttons side by side, or stacked when large text needs the room.
  Widget _pairOrColumn(BuildContext context, List<Widget> buttons) {
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 23;
    if (buttons.length < 2 || largeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < buttons.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            buttons[i],
          ],
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: buttons[0]),
        const SizedBox(width: 12),
        Expanded(child: buttons[1]),
      ],
    );
  }

  Widget _textAction({
    required String key,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) => TextButton.icon(
    key: Key(key),
    onPressed: onTap,
    icon: Icon(icon, size: 24),
    label: Text(label),
    style: TextButton.styleFrom(
      foregroundColor: _ink,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      textStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _balls(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _header(_t('МОЙ МЯЧ', 'MY BALL')),
      const SizedBox(height: 20),
      for (final ball in ballStyles)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _ballRow(context, ball),
        ),
    ],
  );

  /// A ball, what it can do, and for a closed one the world that opens it.
  Widget _ballRow(BuildContext context, BallStyle ball) {
    final open = profile.isOpen(ball);
    final selected = profile.selectedBall == ball.id;
    final lock = ball.world == null
        ? ''
        : _t(
            'Пройди мир «${worldCard(ball.world!).nameRu}»',
            'Pass ${worldCard(ball.world!).nameEn}',
          );
    return Semantics(
      button: true,
      enabled: open,
      selected: selected,
      child: Material(
        color: selected ? _look.choiceSelected : _look.choice,
        clipBehavior: Clip.antiAlias,
        shape: PixelBorder(
          side: BorderSide(
            color: selected ? _orange : _look.choiceBorder,
            width: 3,
          ),
          light: const Color(0x1FFFFFFF),
          shade: const Color(0x29000000),
        ),
        child: InkWell(
          key: Key('ball-${ball.id}'),
          onTap: open
              ? () => _save(context, () => profile.selectBall(ball.id))
              : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
            child: Row(
              children: [
                Opacity(
                  opacity: open ? 1 : .4,
                  child: Image.asset(
                    ball.asset,
                    width: 68,
                    height: 68,
                    filterQuality: FilterQuality.none,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ball.nameFor(profile.language).toUpperCase(),
                        style: TextStyle(
                          color: _ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        ball.powerFor(profile.language),
                        style: TextStyle(
                          color: _ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (ball.cooldown > 0) ...[
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(
                              Icons.hourglass_bottom_rounded,
                              size: 16,
                              color: _ink,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                _t(
                                  'Перезарядка ${ball.cooldown} с',
                                  'Recharges in ${ball.cooldown} s',
                                ),
                                style: TextStyle(
                                  color: _ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (!open) ...[
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(Icons.lock_rounded, size: 16, color: _ink),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                lock,
                                key: Key('ball-lock-${ball.id}'),
                                style: TextStyle(
                                  color: _ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.check_circle_rounded, size: 24, color: _orange),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _backgrounds(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _header(_t('ФОН ИГРЫ', 'BACKGROUND')),
      const SizedBox(height: 28),
      _adaptiveTiles([
        for (final background in backgroundStyles)
          _choice(
            key: 'background-${background.id}',
            name: background.nameFor(profile.language),
            selected: profile.selectedBackground == background.id,
            onTap: () =>
                _save(context, () => profile.selectBackground(background.id)),
            preview: ColoredBox(
              color: Color(background.color),
              child: background.asset == null
                  ? Center(
                      child: Icon(
                        Icons.wallpaper_rounded,
                        color: _muted,
                        size: 42,
                      ),
                    )
                  : Image.asset(
                      background.asset!,
                      cacheWidth: 256,
                      fit: BoxFit.cover,
                      color: background.id == 'night'
                          ? const Color(0xFF66718C)
                          : null,
                      colorBlendMode: BlendMode.modulate,
                    ),
            ),
          ),
        if (profile.photoPath case final path?)
          _choice(
            key: 'background-photo',
            name: _t('Ваше фото', 'Your photo'),
            selected: profile.selectedBackground == 'photo',
            onTap: () =>
                _save(context, () => profile.selectBackground('photo')),
            preview: Image.file(
              File(path),
              cacheWidth: 256,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Center(
                child: Icon(Icons.photo_outlined, color: _muted, size: 36),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 24),
      _pill(
        key: 'gallery-background',
        label: importingPhoto
            ? _t('ЗАГРУЗКА…', 'LOADING…')
            : _t('ИЗ ГАЛЕРЕИ', 'FROM GALLERY'),
        icon: Icons.add_photo_alternate_outlined,
        color: _blue,
        onTap: importingPhoto ? null : onPickPhoto,
      ),
    ],
  );

  Widget _records() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _header(_t('РЕКОРДЫ', 'HIGH SCORES')),
      const SizedBox(height: 28),
      Text(
        _t('НА ЭТОМ ТЕЛЕФОНЕ', 'ON THIS PHONE'),
        textAlign: TextAlign.center,
        style: TextStyle(color: _muted, fontSize: 13),
      ),
      const SizedBox(height: 24),
      if (profile.highScores.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Column(
            children: [
              Icon(Icons.emoji_events_outlined, size: 64, color: _orange),
              const SizedBox(height: 20),
              Text(
                _t('Первый рекорд впереди', 'Your first record awaits'),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        )
      else
        for (var index = 0; index < profile.highScores.length; index++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 19),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: _muted.withValues(alpha: .35)),
              ),
            ),
            child: Row(
              children: [
                Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: index == 0 ? _orange : _muted,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Text(
                    '${profile.highScores[index]}',
                    key: Key('record-$index'),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    _t('ОЧКОВ', 'POINTS'),
                    style: TextStyle(color: _muted, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
    ],
  );

  Widget _settings(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          _iconButton(
            key: 'menu-back',
            icon: Icons.arrow_back_rounded,
            label: _t('Назад', 'Back'),
            onTap: onBack,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(_t('Настройки', 'Settings'), style: _titleStyle(28)),
          ),
        ],
      ),
      const SizedBox(height: 34),
      // What the game sounds and feels like, in one card; language apart.
      Material(
        color: _look.card,
        shape: _cardShape,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            _toggle(
              key: 'sound-switch',
              label: _t('Звуки', 'Sound'),
              icon: Icons.volume_up_rounded,
              value: profile.soundEnabled,
              onChanged: (value) =>
                  _save(context, () => profile.setSoundEnabled(value)),
            ),
            Divider(
              height: 1,
              indent: 18,
              endIndent: 18,
              color: _muted.withValues(alpha: .3),
            ),
            _toggle(
              key: 'vibration-switch',
              label: _t('Вибрация', 'Vibration'),
              icon: Icons.vibration_rounded,
              value: profile.vibrationEnabled,
              onChanged: (value) =>
                  _save(context, () => profile.setVibrationEnabled(value)),
            ),
          ],
        ),
      ),
      const SizedBox(height: 28),
      Material(
        color: _look.card,
        shape: _cardShape,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.language_rounded, color: _label),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _t('Язык', 'Language'),
                      style: TextStyle(
                        color: _label,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    DropdownButton<AppLanguage>(
                      key: const Key('language-selector'),
                      value: profile.language,
                      isExpanded: true,
                      underline: const SizedBox.shrink(),
                      borderRadius: BorderRadius.circular(18),
                      dropdownColor: _look.card,
                      iconEnabledColor: _muted,
                      style: TextStyle(
                        color: _ink,
                        fontFamily: 'Roboto',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: AppLanguage.ru,
                          child: Text('Русский', key: Key('language-ru')),
                        ),
                        DropdownMenuItem(
                          value: AppLanguage.en,
                          child: Text('English', key: Key('language-en')),
                        ),
                      ],
                      onChanged: (language) {
                        if (language != null) {
                          _save(context, () => profile.setLanguage(language));
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 28),
      Material(
        color: _look.card,
        shape: _cardShape,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          key: const Key('open-admin'),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 8,
          ),
          leading: Icon(
            profile.adminOpen ? Icons.lock_open_rounded : Icons.lock_rounded,
            color: _label,
          ),
          title: Text(
            _t('Админ-панель', 'Admin panel'),
            style: TextStyle(
              color: _label,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          trailing: Icon(Icons.chevron_right_rounded, color: _label),
          onTap: () => onPage(MenuPage.admin),
        ),
      ),
    ],
  );

  static const _modeLooks = {
    GameMode.journey: (Icons.explore_rounded, Color(0xFF2E8C4A)),
    GameMode.match: (Icons.stadium_rounded, Color(0xFF1F7C8C)),
    GameMode.sprint: (Icons.timer_rounded, Color(0xFF2468B4)),
    GameMode.flood: (Icons.local_fire_department_rounded, Color(0xFFB8401E)),
    GameMode.chaos: (Icons.shuffle_rounded, Color(0xFF7C3CB0)),
    GameMode.tour: (Icons.public_rounded, Color(0xFF9A6414)),
  };

  /// The modes first, then a dimension to stay in.
  Widget _modes(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _header(_t('РЕЖИМЫ', 'MODES')),
      const SizedBox(height: 18),
      for (final MapEntry(key: mode, value: (icon, color))
          in _modeLooks.entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _ruleCard(
            key: 'mode-${mode.name}',
            card: modeCard(mode),
            color: color,
            best: mode == GameMode.journey
                ? profile.bestScore
                : profile.modeBest(mode.name),
            picture: Icon(icon, color: Colors.white, size: 40),
            onTap: () => onMode?.call(mode, null),
          ),
        ),
      const SizedBox(height: 16),
      Text(
        modeCard(GameMode.single).nameFor(profile.language).toUpperCase(),
        textAlign: TextAlign.center,
        style: _titleStyle(20),
      ),
      const SizedBox(height: 6),
      Text(
        modeCard(GameMode.single).lineFor(profile.language),
        textAlign: TextAlign.center,
        style: TextStyle(color: _ink, fontSize: 14),
      ),
      const SizedBox(height: 14),
      for (final world in WorldId.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _ruleCard(
            key: 'world-${world.name}',
            card: worldCard(world),
            color: WorldMenuTheme.of(world).background,
            best: profile.modeBest('single:${world.name}'),
            picture: Image.asset(
              'assets/images/portals/${world.name}_mark.png',
              width: 40,
              height: 40,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.none,
              excludeFromSemantics: true,
            ),
            onTap: () => onMode?.call(GameMode.single, world),
          ),
        ),
    ],
  );

  /// A button with a picture, a name, what is different, and the record.
  Widget _ruleCard({
    required String key,
    required RuleCard card,
    required Color color,
    required int best,
    required Widget picture,
    required VoidCallback onTap,
  }) => Semantics(
    button: true,
    child: Material(
      color: color,
      shape: const PixelBorder(
        side: BorderSide(color: Color(0x66000000), width: 3),
        light: Color(0x33FFFFFF),
        shade: Color(0x33000000),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key(key),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              SizedBox(width: 44, child: Center(child: picture)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.nameFor(profile.language).toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      card.lineFor(profile.language),
                      style: const TextStyle(
                        color: Color(0xE6FFFFFF),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (best > 0) ...[
                const SizedBox(width: 10),
                const Icon(
                  Icons.emoji_events_rounded,
                  color: Color(0xFFFFD84A),
                  size: 18,
                ),
                const SizedBox(width: 3),
                Text(
                  '$best',
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  Widget _challenges(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _header(_t('ИСПЫТАНИЯ', 'CHALLENGES')),
      const SizedBox(height: 18),
      for (final challenge in nbaChallenges)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Semantics(
            button: true,
            child: Material(
              color: Color(challenge.color),
              shape: const PixelBorder(
                side: BorderSide(color: Color(0x66000000), width: 3),
                light: Color(0x33FFFFFF),
                shade: Color(0x33000000),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: Key('challenge-${challenge.id}'),
                onTap: () => onChallenge(challenge.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height:
                          146 * MediaQuery.textScalerOf(context).scale(16) / 16,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: SizedBox(
                              width: 180,
                              child: ShaderMask(
                                blendMode: BlendMode.dstIn,
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        Colors.white,
                                      ],
                                      stops: [0, .65],
                                    ).createShader(bounds),
                                child: ShaderMask(
                                  blendMode: BlendMode.dstIn,
                                  shaderCallback: (bounds) =>
                                      const LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.white,
                                          Colors.white,
                                          Colors.transparent,
                                        ],
                                        stops: [0, .6, 1],
                                      ).createShader(bounds),
                                  child: Image.asset(
                                    challenge.portraitAsset,
                                    cacheWidth: 360,
                                    fit: BoxFit.cover,
                                    alignment: Alignment.topCenter,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 12,
                            left: 17,
                            child: Text(
                              challenge.jerseyNumber,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .18),
                                fontSize: 96,
                                height: 1,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.bottomLeft,
                            child: Padding(
                              padding: const EdgeInsets.all(17),
                              child: Text(
                                challenge
                                    .playerNameFor(profile.language)
                                    .toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 25,
                                  height: 1.1,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(17, 8, 17, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            challenge.titleFor(profile.language).toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            challenge.descriptionFor(profile.language),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              const Icon(
                                Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 25,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  _t('ПРИНЯТЬ ВЫЗОВ', 'ACCEPT CHALLENGE'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      TextButton(
        key: const Key('photo-credits'),
        onPressed: () => _showPhotoCredits(context),
        child: Text(
          _t('Авторы фото', 'Photo credits'),
          style: TextStyle(color: _ink, fontSize: 13),
        ),
      ),
    ],
  );

  /// Labels inside the settings cards.
  Color get _label =>
      _look == WorldMenuTheme.classic ? const Color(0xFF85818B) : _look.ink;

  /// Settings cards are pixel panels: stepped corners, a hard rim in the
  /// world's colour and a faint bevel.
  ShapeBorder get _cardShape => PixelBorder(
    unit: 3,
    steps: _look.titleFont == null ? 4 : 2,
    side: _look.titleFont == null
        ? BorderSide.none
        : BorderSide(color: _look.cardBorder, width: 3),
    light: const Color(0x1FFFFFFF),
    shade: const Color(0x29000000),
  );

  Widget _header(String title) => Row(
    children: [
      _iconButton(
        key: 'menu-back',
        icon: Icons.arrow_back_rounded,
        label: _t('Назад', 'Back'),
        onTap: onBack,
      ),
      Expanded(
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: _look.titleFont == null
              ? const TextStyle(
                  color: Color(0xFF929292),
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                )
              : _titleStyle(22),
        ),
      ),
      const SizedBox(width: 48),
    ],
  );

  Widget _iconButton({
    required String key,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) => IconButton(
    key: Key(key),
    tooltip: label,
    onPressed: onTap,
    icon: Icon(icon, color: _muted, size: 32),
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
  );

  Widget _tile({
    required String key,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    Widget? picture,
    bool horizontal = false,
  }) => Semantics(
    button: true,
    child: PhysicalShape(
      clipper: const _TileClipper(),
      clipBehavior: Clip.antiAlias,
      color: _blue,
      elevation: 3,
      shadowColor: const Color(0x55375664),
      child: Material(
        color: _blue,
        child: InkWell(
          key: Key(key),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: horizontal ? 14 : 16,
            ),
            child: horizontal
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: Colors.white, size: 34),
                      const SizedBox(width: 10),
                      Flexible(child: _tileLabel(label, 23)),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: 46,
                        child: Center(
                          child:
                              picture ??
                              Icon(icon, color: Colors.white, size: 44),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _tileLabel(label, 17),
                    ],
                  ),
          ),
        ),
      ),
    ),
  );

  /// One line, shrunk to fit rather than wrapped.
  Widget _tileLabel(String label, double size) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      label,
      maxLines: 1,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Colors.white,
        fontSize: size,
        fontWeight: FontWeight.w900,
      ),
    ),
  );

  Widget _pill({
    required String key,
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
  }) => _PillButton(
    controlKey: key,
    label: label,
    icon: icon,
    color: color,
    onTap: onTap,
  );

  Widget _adaptiveTiles(List<Widget> children) => LayoutBuilder(
    builder: (context, constraints) {
      final singleColumn = MediaQuery.textScalerOf(context).scale(16) > 23;
      final width = singleColumn
          ? constraints.maxWidth
          : (constraints.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );

  Widget _choice({
    required String key,
    required String name,
    required bool selected,
    required VoidCallback onTap,
    required Widget preview,
  }) => Semantics(
    button: true,
    selected: selected,
    label: name,
    child: Material(
      color: selected ? _look.choiceSelected : _look.choice,
      clipBehavior: Clip.antiAlias,
      shape: PixelBorder(
        side: BorderSide(
          color: selected ? _orange : _look.choiceBorder,
          width: 3,
        ),
        light: const Color(0x1FFFFFFF),
        shade: const Color(0x29000000),
      ),
      child: InkWell(
        key: Key(key),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 126, child: preview),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      name.toUpperCase(),
                      style: TextStyle(
                        color: _look == WorldMenuTheme.classic ? null : _ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.check_circle_rounded, size: 21, color: _orange),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _toggle({
    required String key,
    required String label,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => Material(
    color: Colors.transparent,
    child: SwitchListTile(
      key: Key(key),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      secondary: Icon(icon, color: _label),
      title: Text(
        label,
        style: TextStyle(
          color: _label,
          fontSize: 19,
          fontWeight: FontWeight.w800,
        ),
      ),
      activeThumbColor: _look.switchThumb,
      activeTrackColor: _look.switchTrack,
      inactiveThumbColor: Colors.white,
      inactiveTrackColor: _look.switchOff,
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      value: value,
      onChanged: onChanged,
    ),
  );

  Future<void> _showPhotoCredits(BuildContext context) async {
    try {
      final credits = await rootBundle.loadString(
        'assets/players/LICENSES.txt',
      );
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(_t('Авторы фото', 'Photo credits')),
          content: SingleChildScrollView(child: SelectableText(credits)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_t('Закрыть', 'Close')),
            ),
          ],
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t(
              'Не удалось открыть сведения о фото.',
              'Could not open photo credits.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _save(
    BuildContext context,
    Future<void> Function() change,
  ) async {
    try {
      await change();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t('Не удалось сохранить изменение.', 'Could not save the change.'),
          ),
        ),
      );
    }
  }
}

class _TileClipper extends CustomClipper<Path> {
  const _TileClipper();

  /// A slanted tile with its slanted sides and corners drawn in square
  /// pixel steps.
  @override
  Path getClip(Size size) {
    const unit = 4.0;
    const slant = 12.0;
    final w = size.width;
    final h = size.height;
    final rows = (h / unit).ceil();
    final path = Path()..moveTo(slant + unit, 0);
    path.lineTo(w - unit * 2, 0);
    path.lineTo(w - unit * 2, unit);
    path.lineTo(w - unit, unit);
    // Down the right side, stepping left as it goes.
    for (var row = 1; row < rows; row++) {
      final x = w - unit - (slant * row / rows / unit).round() * unit;
      path.lineTo(x, row * unit);
      path.lineTo(x, (row + 1) * unit);
    }
    path.lineTo(w - slant - unit * 2, h);
    path.lineTo(unit * 2, h);
    path.lineTo(unit * 2, h - unit);
    path.lineTo(unit, h - unit);
    // Up the left side, stepping right.
    for (var row = rows - 1; row > 0; row--) {
      final x = unit + (slant * (rows - row) / rows / unit).round() * unit;
      path.lineTo(x, row * unit);
      path.lineTo(x, (row - 1) * unit);
    }
    path.lineTo(slant + unit, unit);
    return path..close();
  }

  @override
  bool shouldReclip(_TileClipper oldClipper) => false;
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Lactus',
    image: true,
    child: ExcludeSemantics(
      child: SizedBox(
        height: 190,
        child: FittedBox(
          fit: BoxFit.contain,
          child: Column(
            children: [
              Image.asset(
                'assets/branding/lactus-logo.png',
                width: 114,
                height: 114,
                cacheWidth: 384,
              ),
              const SizedBox(height: 6),
              Transform.rotate(
                angle: -math.pi / 48,
                child: Stack(
                  children: [
                    Text(
                      'LACTUS',
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: 64,
                        height: 1,
                        letterSpacing: -2,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w900,
                        foreground: Paint()
                          ..style = PaintingStyle.stroke
                          ..strokeWidth = 10
                          ..strokeJoin = StrokeJoin.round
                          ..color = Colors.white,
                      ),
                    ),
                    const Text(
                      'LACTUS',
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: 64,
                        height: 1,
                        letterSpacing: -2,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFF8C00),
                        shadows: [
                          Shadow(
                            offset: Offset(0, 3),
                            blurRadius: 8,
                            color: Color(0x22745435),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The cue that the whole screen starts a round, as in most arcade games.
/// It breathes gently unless the system asks for less motion.
class _TapToPlay extends StatefulWidget {
  const _TapToPlay({required this.label});

  final String label;

  @override
  State<_TapToPlay> createState() => _TapToPlayState();
}

class _TapToPlayState extends State<_TapToPlay>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  // A gentle swell rather than a fade, so the words stay readable over
  // any background, a bright gallery photo included.
  Widget build(BuildContext context) => ScaleTransition(
    key: const Key('tap-to-play'),
    scale: Tween<double>(
      begin: 1,
      end: 1.06,
    ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
    child: Text(
      widget.label.toUpperCase(),
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 17,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.2,
        shadows: [
          Shadow(color: Color(0xE612301F), offset: Offset(0, 2)),
          Shadow(color: Color(0xAA12301F), blurRadius: 8),
        ],
      ),
    ),
  );
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.controlKey,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.large = false,
  });
  final String controlKey;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  /// The main action of a page: taller, with bigger type.
  final bool large;

  PixelBorder get _shape => PixelBorder(
    steps: 3,
    side: BorderSide(color: Color.lerp(color, Colors.black, .55)!, width: 3),
    light: Color.lerp(color, Colors.white, .32),
    shade: Color.lerp(color, Colors.black, .22),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    // A pixel-art block: stepped corners, a dark rim, a lit top edge and
    // a shaded bottom one, standing on its own darker base.
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: Color.lerp(color, Colors.black, .45),
        shape: const PixelBorder(steps: 3),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Material(
          color: onTap == null ? color.withValues(alpha: .55) : color,
          shape: _shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key(controlKey),
            onTap: onTap,
            customBorder: _shape,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: large ? 68 : 55),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: large ? 16 : 13,
                ),
                child: Row(
                  children: [
                    Icon(icon, color: Colors.white, size: large ? 36 : 31),
                    const SizedBox(width: 9),
                    // One line: a word too long for a half-width button
                    // shrinks a little instead of breaking in two.
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontFamily: 'PressStart2P',
                            fontSize: large ? 16 : 13,
                            height: 1.3,
                            shadows: [
                              Shadow(
                                color: Color.lerp(color, Colors.black, .6)!,
                                offset: const Offset(2, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class ChallengeResultPanel extends StatelessWidget {
  const ChallengeResultPanel({
    super.key,
    required this.definition,
    required this.success,
    required this.score,
    required this.onRetry,
    required this.onHome,
    this.failureReason,
    this.language = AppLanguage.ru,
  });

  final ChallengeDefinition definition;
  final AppLanguage language;
  final bool success;
  final String? failureReason;
  final int score;
  final VoidCallback onRetry;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) => Material(
    key: const Key('challenge-result'),
    color: const Color(0xFFE8E8E8).withValues(alpha: .96),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(30, 36, 30, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  success
                      ? language.text('ПРОЙДЕНО!', 'COMPLETED!')
                      : failureReason ??
                            language.text('ЕЩЁ ПОПЫТКА', 'TRY AGAIN'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFA4A4A4),
                    fontWeight: FontWeight.w900,
                    fontSize: 36,
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: ClipOval(
                    child: Image.asset(
                      definition.portraitAsset,
                      cacheWidth: 300,
                      width: 150,
                      height: 150,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  definition.playerNameFor(language).toUpperCase(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(definition.color),
                    fontWeight: FontWeight.w900,
                    fontSize: 23,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  definition.titleFor(language),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF606060),
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 26),
                Text(
                  '$score',
                  key: const Key('challenge-result-score'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFA4A4A4),
                    fontWeight: FontWeight.w900,
                    fontSize: 64,
                    height: 1,
                  ),
                ),
                Text(
                  language.text('ОЧКОВ', 'POINTS'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFA4A4A4),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 30),
                _PillButton(
                  controlKey: 'challenge-retry',
                  label: language.text('ПОВТОРИТЬ', 'RETRY'),
                  icon: Icons.replay_rounded,
                  color: const Color(0xFF12AFEC),
                  onTap: onRetry,
                ),
                const SizedBox(height: 18),
                _PillButton(
                  controlKey: 'challenge-home',
                  label: language.text('ГЛАВНОЕ МЕНЮ', 'MAIN MENU'),
                  icon: Icons.home_rounded,
                  color: const Color(0xFFFF8C00),
                  onTap: onHome,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
