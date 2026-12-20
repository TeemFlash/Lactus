import 'package:material_ui/material_ui.dart';

import '../data/player_profile.dart';
import 'menu/backgrounds_page.dart';
import 'menu/balls_page.dart';
import 'menu/challenges_page.dart';
import 'menu/home_page.dart';
import 'menu/pause_page.dart';
import 'menu/records_page.dart';
import 'menu/settings_page.dart';
import 'theme/comic_theme.dart';

export 'menu/challenge_result_page.dart' show ChallengeResultPanel;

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
    this.completedChallenges = const {},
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

  /// Challenges beaten in this app session; shown as a COMPLETED! stamp.
  final Set<String> completedChallenges;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: profile,
    builder: (menuContext, child) {
      final home = page == MenuPage.home;
      Widget menu = Material(
        key: Key('menu-${page.name}'),
        color: ComicColors.paper,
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
                        style: ComicText.label(16),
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
    MenuPage.balls => BallsPage(profile: profile, onBack: onBack),
    MenuPage.backgrounds => BackgroundsPage(
      profile: profile,
      onBack: onBack,
      onPickPhoto: onPickPhoto,
      importingPhoto: importingPhoto,
    ),
    MenuPage.records => RecordsPage(profile: profile, onBack: onBack),
    MenuPage.settings => SettingsPage(
      profile: profile,
      onBack: onBack,
      minHeight: minHeight,
    ),
    MenuPage.challenges => ChallengesPage(
      onBack: onBack,
      onChallenge: onChallenge,
      completed: completedChallenges,
    ),
  };
}
