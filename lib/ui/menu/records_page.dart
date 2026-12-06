import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/player_profile.dart';
import '../comic/burst.dart';
import '../comic/comic_panel.dart';
import '../comic/halftone.dart';
import '../comic/misprint_text.dart';
import '../theme/comic_theme.dart';
import 'menu_widgets.dart';

class RecordsPage extends StatelessWidget {
  const RecordsPage({super.key, required this.profile, required this.onBack});

  final PlayerProfile profile;
  final VoidCallback onBack;

  static const _tilts = [-0.8, 0.6, -0.4, 0.8, -0.6, 0.4];

  @override
  Widget build(BuildContext context) {
    final scores = profile.highScores;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ComicPageHeader(
          title: 'HIGH SCORES',
          note: 'ON THIS PHONE',
          noteStyle: ComicText.label(12).copyWith(letterSpacing: 2),
          onBack: onBack,
        ),
        const SizedBox(height: 24),
        if (scores.isEmpty)
          const _EmptyRecords()
        else ...[
          _BestPanel(score: scores.first),
          const SizedBox(height: 28),
          for (var index = 1; index < scores.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _RecordStrip(
                place: index + 1,
                score: scores[index],
                scoreKey: Key('record-$index'),
                rotation: _tilts[(index - 1) % _tilts.length],
              ),
            ),
        ],
      ],
    );
  }
}

class _EmptyRecords extends StatelessWidget {
  const _EmptyRecords();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32),
    child: Column(
      children: [
        const StarBurst(
          key: Key('records-empty-burst'),
          width: 200,
          height: 150,
          child: Icon(
            Icons.emoji_events_outlined,
            color: ComicColors.ink,
            size: 56,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Your first record awaits',
          textAlign: TextAlign.center,
          style: ComicText.marker(20),
        ),
      ],
    ),
  );
}

/// #1 on a big yellow panel with a misprinted score.
class _BestPanel extends StatelessWidget {
  const _BestPanel({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) => ComicPanel(
    color: ComicColors.yellow,
    rotation: -1.5,
    secondShadow: ComicColors.magenta,
    child: ClipRect(
      child: Stack(
        children: [
          const Positioned(
            right: -30,
            top: -20,
            width: 170,
            height: 170,
            child: HalftoneBox(
              color: Color(0x66E8322A),
              spacing: 8,
              shape: BoxShape.circle,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '#1 · ALL-TIME BEST',
                  style: ComicText.display(22).copyWith(letterSpacing: 1),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: MisprintText(
                      '$score',
                      key: const Key('record-0'),
                      offset: const Offset(4, 3),
                      style: ComicText.display(80).copyWith(height: 1),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _RecordStrip extends StatelessWidget {
  const _RecordStrip({
    required this.place,
    required this.score,
    required this.scoreKey,
    required this.rotation,
  });

  final int place;
  final int score;
  final Key scoreKey;
  final double rotation;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: rotation * math.pi / 180,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        border: Border.all(color: ComicColors.ink, width: 3),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Row(
            children: [
              Text(
                '#$place',
                style: ComicText.display(22, color: ComicColors.red),
              ),
              const Spacer(),
              Text(
                '$score',
                key: scoreKey,
                style: ComicText.display(26).copyWith(letterSpacing: 1),
              ),
              const SizedBox(width: 8),
              Text(
                'PTS',
                style: ComicText.label(11).copyWith(letterSpacing: 1.1),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
