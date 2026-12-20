import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/challenges.dart';
import '../comic/comic_panel.dart';
import '../comic/duotone.dart';
import '../comic/halftone.dart';
import '../theme/comic_theme.dart';
import 'menu_widgets.dart';

const _coverColors = [Color(0xFF6A2FB3), ComicColors.blue, ComicColors.red];

/// Cover color by catalog position: purple, blue, red, then cycle.
Color challengeCoverColor(ChallengeDefinition definition) {
  final index = nbaChallenges.indexOf(definition);
  return _coverColors[math.max(0, index) % _coverColors.length];
}

class ChallengesPage extends StatelessWidget {
  const ChallengesPage({
    super.key,
    required this.onBack,
    required this.onChallenge,
    this.completed = const {},
  });

  final VoidCallback onBack;
  final ValueChanged<String> onChallenge;

  /// Ids beaten during this app session (runtime only, not saved).
  final Set<String> completed;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ComicPageHeader(
        title: 'CHALLENGES',
        note: 'pick a legend, beat their record',
        onBack: onBack,
      ),
      const SizedBox(height: 22),
      for (final (index, challenge) in nbaChallenges.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: ChallengeCover(
            key: Key('challenge-card-${challenge.id}'),
            definition: challenge,
            rotation: index.isEven ? -1 : 1,
            completed: completed.contains(challenge.id),
            action: _AcceptButton(
              key: Key('challenge-${challenge.id}'),
              definition: challenge,
              onTap: () => onChallenge(challenge.id),
            ),
          ),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: MarkerLink(
          key: const Key('photo-credits'),
          label: 'Photo credits',
          onTap: () => showPhotoCredits(context),
        ),
      ),
    ],
  );
}

/// Comic cover for one challenge: issue tag, name, title and goal on the
/// left; duotone halftone portrait on the right 48 %.
class ChallengeCover extends StatelessWidget {
  const ChallengeCover({
    super.key,
    required this.definition,
    this.rotation = 0,
    this.completed = false,
    this.showGoal = true,
    this.action,
  });

  final ChallengeDefinition definition;
  final double rotation;
  final bool completed;
  final bool showGoal;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final color = challengeCoverColor(definition);
    final seconds = definition.timeLimit?.round();
    return ComicPanel(
      color: color,
      rotation: rotation,
      child: ClipRect(
        child: Stack(
          children: [
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerRight,
                widthFactor: 0.48,
                child: Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.none,
                  children: [
                    ChallengePortrait(definition: definition, color: color),
                    // Slanted cut between text and portrait.
                    Positioned(
                      left: -14,
                      top: -8,
                      bottom: -8,
                      width: 22,
                      child: Transform(
                        transform: Matrix4.skewX(-0.14),
                        alignment: Alignment.center,
                        child: ColoredBox(color: color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 192),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 54,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 4, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ComicSticker(
                            'ISSUE #${definition.jerseyNumber}',
                            border: 0,
                            rotation: -3,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            definition.playerName.toUpperCase(),
                            style: ComicText.display(
                              30,
                              color: const Color(0xFFFFFFFF),
                            ).copyWith(height: 1, letterSpacing: 1),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            definition.title.toUpperCase(),
                            style: ComicText.label(
                              13,
                              color: const Color(0xFFFFFFFF),
                            ).copyWith(letterSpacing: 0.8),
                          ),
                          if (showGoal) ...[
                            const SizedBox(height: 2),
                            Text(
                              definition.description,
                              style: ComicText.label(
                                13,
                                color: const Color(0xFFFFFFFF),
                                weight: FontWeight.w600,
                              ).copyWith(height: 1.3),
                            ),
                          ],
                          if (action case final action?) ...[
                            const SizedBox(height: 12),
                            action,
                          ],
                        ],
                      ),
                    ),
                  ),
                  const Spacer(flex: 46),
                ],
              ),
            ),
            if (seconds != null)
              Positioned(
                right: 8,
                bottom: 8,
                child: ComicSticker(
                  '$seconds SEC',
                  color: const Color(0xFFFFFFFF),
                  rotation: 4,
                ),
              ),
            if (completed)
              Positioned(
                right: 8,
                top: 46,
                child: ComicSticker(
                  'COMPLETED!',
                  size: 24,
                  border: 4,
                  rotation: -12,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Player photo printed as a duotone (ink to [color]) with white dots on top.
class ChallengePortrait extends StatelessWidget {
  const ChallengePortrait({
    super.key,
    required this.definition,
    required this.color,
  });

  final ChallengeDefinition definition;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            image: DecorationImage(
              image: ResizeImage(
                AssetImage(definition.portraitAsset),
                width: 360,
              ),
              fit: BoxFit.cover,
              alignment: const Alignment(0.2, -0.6),
              colorFilter: duotoneFilter(
                ComicColors.ink,
                color,
                contrast: 1.35,
              ),
            ),
          ),
        ),
        const HalftoneBox(
          color: Color(0x59FFFFFF),
          spacing: 6,
          dotFraction: 0.27,
        ),
      ],
    ),
  );
}

class _AcceptButton extends StatelessWidget {
  const _AcceptButton({
    super.key,
    required this.definition,
    required this.onTap,
  });

  final ChallengeDefinition definition;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ComicPanel(
    color: ComicColors.yellow,
    semanticLabel:
        'Accept: ${definition.playerName}, ${definition.title}. '
        '${definition.description}',
    onTap: onTap,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.play_arrow_rounded, color: ComicColors.ink, size: 20),
        const SizedBox(width: 4),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'ACCEPT',
              maxLines: 1,
              style: ComicText.display(18).copyWith(letterSpacing: 1),
            ),
          ),
        ),
      ],
    ),
  );
}
