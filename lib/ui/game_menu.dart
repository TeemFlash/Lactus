import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/challenges.dart';
import '../data/customization_catalog.dart';
import '../data/player_profile.dart';
import 'menu/home_page.dart';
import 'menu/menu_widgets.dart';
import 'menu/pause_page.dart';
import 'menu/settings_page.dart';
import 'theme/comic_theme.dart';

enum MenuPage { home, pause, balls, backgrounds, records, settings, challenges }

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
    this.importingPhoto = false,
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
  final bool importingPhoto;

  static const _ink = Color(0xFF606060);
  static const _muted = Color(0xFFA4A4A4);
  static const _orange = Color(0xFFFF8C00);
  static const _blue = Color(0xFF12AFEC);
  static const _paper = Color(0xFFE8E8E8);

  /// Home, pause and settings are drawn on opaque comic paper.
  bool get _comicPage =>
      page == MenuPage.home ||
      page == MenuPage.pause ||
      page == MenuPage.settings;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: profile,
    builder: (menuContext, child) {
      final home = page == MenuPage.home;
      Widget menu = Material(
        key: Key('menu-${page.name}'),
        color: _comicPage ? ComicColors.paper : _paper.withValues(alpha: 0.98),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (home) const HomeBackdrop(),
            if (page == MenuPage.pause) const PauseBackdrop(),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: DefaultTextStyle(
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 16,
                          fontFamily: 'Roboto',
                          fontWeight: FontWeight.w700,
                        ),
                        child: _page(context, constraints.maxHeight - 32),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      if (home) {
        // Any tap that no button takes starts a Classic round.
        menu = Semantics(
          container: true,
          explicitChildNodes: true,
          label: 'Play',
          onTap: onPlay,
          child: GestureDetector(
            key: const Key('home-empty-space'),
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: onPlay,
            child: menu,
          ),
        );
      }
      return menu;
    },
  );

  Widget _page(BuildContext context, double minHeight) => switch (page) {
    MenuPage.home => HomePage(
      profile: profile,
      minHeight: minHeight,
      onSettings: () => onPage(MenuPage.settings),
      onRecords: () => onPage(MenuPage.records),
      onBalls: () => onPage(MenuPage.balls),
      onChallenges: () => onPage(MenuPage.challenges),
      onBackgrounds: () => onPage(MenuPage.backgrounds),
    ),
    MenuPage.pause => PausePage(
      score: score,
      minHeight: minHeight,
      onResume: onResume,
      onHome: onHome,
      onBalls: () => onPage(MenuPage.balls),
      onRecords: () => onPage(MenuPage.records),
      onSettings: () => onPage(MenuPage.settings),
    ),
    MenuPage.balls => _balls(context),
    MenuPage.backgrounds => _backgrounds(context),
    MenuPage.records => _records(),
    MenuPage.settings => SettingsPage(
      profile: profile,
      onBack: onBack,
      minHeight: minHeight,
    ),
    MenuPage.challenges => _challenges(context),
  };

  Widget _balls(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _header('MY BALL'),
      const SizedBox(height: 28),
      _adaptiveTiles([
        for (final ball in ballStyles)
          _choice(
            key: 'ball-${ball.id}',
            name: ball.name,
            selected: profile.selectedBall == ball.id,
            onTap: () => _save(context, () => profile.selectBall(ball.id)),
            preview: Padding(
              padding: const EdgeInsets.all(8),
              child: Image.asset(ball.asset, cacheWidth: 192),
            ),
          ),
      ]),
    ],
  );

  Widget _backgrounds(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _header('BACKGROUND'),
      const SizedBox(height: 28),
      _adaptiveTiles([
        for (final background in backgroundStyles)
          _choice(
            key: 'background-${background.id}',
            name: background.name,
            selected: profile.selectedBackground == background.id,
            onTap: () =>
                _save(context, () => profile.selectBackground(background.id)),
            preview: ColoredBox(
              color: Color(background.color),
              child: background.asset == null
                  ? const Center(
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
            name: 'Your photo',
            selected: profile.selectedBackground == 'photo',
            onTap: () =>
                _save(context, () => profile.selectBackground('photo')),
            preview: Image.file(
              File(path),
              cacheWidth: 256,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const Center(
                child: Icon(Icons.photo_outlined, color: _muted, size: 36),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 24),
      _pill(
        key: 'gallery-background',
        label: importingPhoto ? 'LOADING…' : 'FROM GALLERY',
        icon: Icons.add_photo_alternate_outlined,
        color: _blue,
        onTap: importingPhoto ? null : onPickPhoto,
      ),
    ],
  );

  Widget _records() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _header('HIGH SCORES'),
      const SizedBox(height: 28),
      Text(
        'ON THIS PHONE',
        textAlign: TextAlign.center,
        style: const TextStyle(color: _muted, fontSize: 13),
      ),
      const SizedBox(height: 24),
      if (profile.highScores.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Column(
            children: [
              const Icon(Icons.emoji_events_outlined, size: 64, color: _orange),
              const SizedBox(height: 20),
              Text('Your first record awaits', textAlign: TextAlign.center),
            ],
          ),
        )
      else
        for (var index = 0; index < profile.highScores.length; index++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 19),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFD3D3D3))),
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
                    'POINTS',
                    style: const TextStyle(color: _muted, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
    ],
  );

  Widget _challenges(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _header('CHALLENGES'),
      const SizedBox(height: 18),
      for (final challenge in nbaChallenges)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Semantics(
            button: true,
            child: Material(
              color: Color(challenge.color),
              borderRadius: BorderRadius.circular(5),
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
                                challenge.playerName.toUpperCase(),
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
                            challenge.title.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            challenge.description,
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
                                  'ACCEPT CHALLENGE',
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
        onPressed: () => showPhotoCredits(context),
        child: Text(
          'Photo credits',
          style: const TextStyle(color: _ink, fontSize: 13),
        ),
      ),
    ],
  );

  Widget _header(String title) => ComicHeader(title: title, onBack: onBack);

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
      color: selected ? const Color(0xFFFFE9CD) : const Color(0xFFF1F1F1),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(5),
        side: BorderSide(
          color: selected ? _orange : const Color(0xFFD5D5D5),
          width: selected ? 3 : 1,
        ),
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
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 21,
                      color: _orange,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _save(BuildContext context, Future<void> Function() change) =>
      saveProfileChange(context, change);
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.controlKey,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String controlKey;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Color.lerp(color, Colors.black, .16),
        borderRadius: BorderRadius.circular(48),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Material(
          color: onTap == null ? color.withValues(alpha: .55) : color,
          borderRadius: BorderRadius.circular(48),
          child: InkWell(
            key: Key(controlKey),
            onTap: onTap,
            borderRadius: BorderRadius.circular(48),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 55),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    Icon(icon, color: Colors.white, size: 31),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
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
  });

  final ChallengeDefinition definition;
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
                  success ? 'COMPLETED!' : failureReason ?? 'TRY AGAIN',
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
                  definition.playerName.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(definition.color),
                    fontWeight: FontWeight.w900,
                    fontSize: 23,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  definition.title,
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
                  'POINTS',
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
                  label: 'RETRY',
                  icon: Icons.replay_rounded,
                  color: const Color(0xFF12AFEC),
                  onTap: onRetry,
                ),
                const SizedBox(height: 18),
                _PillButton(
                  controlKey: 'challenge-home',
                  label: 'MAIN MENU',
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
