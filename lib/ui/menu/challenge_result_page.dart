import 'package:material_ui/material_ui.dart';

import '../../data/challenges.dart';
import '../comic/comic_panel.dart';
import '../comic/misprint_text.dart';
import '../theme/comic_theme.dart';
import 'challenges_page.dart';
import 'menu_widgets.dart';
import 'pause_page.dart';

/// Comic page shown when a challenge is won or lost.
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
    color: ComicColors.paper,
    child: Stack(
      fit: StackFit.expand,
      children: [
        const PauseBackdrop(),
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Transform.rotate(
                            angle: -0.035,
                            child: MisprintText(
                              success ? 'COMPLETED!' : 'TRY AGAIN',
                              glitchSlices: success ? 0 : 2,
                              style: ComicText.display(60)
                                  .copyWith(height: 1, letterSpacing: 2),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (!success && failureReason != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        failureReason!,
                        textAlign: TextAlign.center,
                        style: ComicText.marker(18, color: ComicColors.magenta),
                      ),
                    ],
                    const SizedBox(height: 22),
                    ChallengeCover(
                      definition: definition,
                      rotation: success ? -1 : 1,
                      showGoal: true,
                    ),
                    const SizedBox(height: 26),
                    Center(
                      child: ComicPanel(
                        color: success
                            ? ComicColors.yellow
                            : const Color(0xFFFFFFFF),
                        secondShadow: ComicColors.magenta,
                        rotation: -2,
                        padding: const EdgeInsets.fromLTRB(28, 6, 28, 10),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$score',
                              key: const Key('challenge-result-score'),
                              textAlign: TextAlign.center,
                              style: ComicText.display(64)
                                  .copyWith(height: 1.05),
                            ),
                            Text(
                              'POINTS',
                              textAlign: TextAlign.center,
                              style: ComicText.label(14)
                                  .copyWith(letterSpacing: 1.4),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    ComicMenuButton(
                      key: const Key('challenge-retry'),
                      label: 'RETRY',
                      icon: Icons.replay_rounded,
                      color: ComicColors.blue,
                      rotation: -1,
                      height: 64,
                      onTap: onRetry,
                    ),
                    const SizedBox(height: 18),
                    ComicMenuButton(
                      key: const Key('challenge-home'),
                      label: 'MAIN MENU',
                      icon: Icons.home_rounded,
                      color: ComicColors.red,
                      rotation: 1,
                      height: 64,
                      onTap: onHome,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
