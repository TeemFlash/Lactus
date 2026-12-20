import 'package:material_ui/material_ui.dart';

import '../comic/comic_panel.dart';
import '../comic/halftone.dart';
import '../comic/misprint_text.dart';
import '../comic/torn_paper.dart';
import '../theme/comic_theme.dart';
import 'menu_widgets.dart';

/// Paper with a faint ink dot screen and a torn cyan strip behind PAUSED.
class PauseBackdrop extends StatelessWidget {
  const PauseBackdrop({super.key});

  @override
  Widget build(BuildContext context) => const Stack(
    fit: StackFit.expand,
    children: [
      HalftoneBox(color: Color(0x29111111), spacing: 7, dotFraction: 0.31),
    ],
  );
}

class PausePage extends StatelessWidget {
  const PausePage({
    super.key,
    required this.score,
    required this.minHeight,
    required this.onResume,
    required this.onHome,
    required this.onBalls,
    required this.onRecords,
    required this.onSettings,
  });

  final int score;
  final double minHeight;
  final VoidCallback onResume;
  final VoidCallback onHome;
  final VoidCallback onBalls;
  final VoidCallback onRecords;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 23;
    final ball = ComicMenuButton(
      key: const Key('open-balls'),
      label: 'MY BALL',
      icon: Icons.sports_basketball_outlined,
      color: ComicColors.blue,
      rotation: 1.5,
      height: 64,
      fontSize: 22,
      onTap: onBalls,
    );
    final scores = ComicMenuButton(
      key: const Key('open-records'),
      label: 'SCORES',
      icon: Icons.bar_chart_rounded,
      color: ComicColors.yellow,
      foreground: ComicColors.ink,
      rotation: -1,
      height: 64,
      fontSize: 22,
      onTap: onRecords,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ComicIconButton(
                key: const Key('open-settings'),
                icon: Icons.settings_outlined,
                label: 'Settings',
                onTap: onSettings,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ComicPanel(
                    color: const Color(0xFFFFFFFF),
                    rotation: 2,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    child: Text.rich(
                      key: const Key('pause-score'),
                      TextSpan(
                        text: 'SCORE ',
                        children: [
                          TextSpan(
                            text: '$score',
                            style: const TextStyle(color: ComicColors.red),
                          ),
                        ],
                      ),
                      style: ComicText.display(24).copyWith(letterSpacing: 1),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 36),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: -60,
                  right: -60,
                  top: 0,
                  bottom: 30,
                  child: Transform.rotate(
                    angle: 0.087,
                    child: const ClipPath(
                      clipper: TornPaperClipper(seed: 11, amplitude: 9),
                      child: ColoredBox(color: ComicColors.cyan),
                    ),
                  ),
                ),
                Column(
                  children: [
                    Semantics(
                      header: true,
                      child: Transform.rotate(
                        angle: -0.07,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _PausedWord(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Transform.rotate(
                      angle: -0.035,
                      child: Text(
                        'the multiverse can wait…',
                        textAlign: TextAlign.center,
                        style: ComicText.marker(20),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ComicMenuButton(
                  key: const Key('resume-game'),
                  label: 'RESUME',
                  icon: Icons.play_arrow_rounded,
                  color: ComicColors.red,
                  rotation: -1.5,
                  secondShadow: ComicColors.cyan,
                  height: 80,
                  fontSize: 38,
                  onTap: onResume,
                ),
                const SizedBox(height: 22),
                if (largeText) ...[
                  ball,
                  const SizedBox(height: 18),
                  scores,
                ] else
                  Row(
                    children: [
                      Expanded(child: ball),
                      const SizedBox(width: 16),
                      Expanded(child: scores),
                    ],
                  ),
                const SizedBox(height: 18),
                ComicMenuButton(
                  key: const Key('go-home'),
                  label: 'MAIN MENU',
                  icon: Icons.home_outlined,
                  color: const Color(0xFFFFFFFF),
                  foreground: ComicColors.ink,
                  rotation: 1,
                  onTap: onHome,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PausedWord extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = ComicText.display(
      110,
      color: ComicColors.yellow,
    ).copyWith(height: 1, letterSpacing: 3);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Stack(
        children: [
          MisprintText(
            'PAUSED',
            style: style,
            left: ComicColors.magenta,
            right: ComicColors.blue,
            offset: const Offset(6, 4),
          ),
          ExcludeSemantics(
            child: Text(
              'PAUSED',
              style: TextStyle(
                fontFamily: style.fontFamily,
                fontSize: style.fontSize,
                height: style.height,
                letterSpacing: style.letterSpacing,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 4
                  ..strokeJoin = StrokeJoin.round
                  ..color = ComicColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
