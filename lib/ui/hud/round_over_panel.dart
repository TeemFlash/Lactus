import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../comic/comic_panel.dart';
import '../comic/misprint_text.dart';
import '../theme/comic_theme.dart';

/// "BONK!" round-over panel. It never blocks input: the court stays live
/// and the next drag restarts. It drops in after the 200 ms miss glitch.
class RoundOverPanel extends StatefulWidget {
  const RoundOverPanel({super.key, required this.score, required this.newBest});

  final int score;
  final bool newBest;

  @override
  State<RoundOverPanel> createState() => _RoundOverPanelState();
}

class _RoundOverPanelState extends State<RoundOverPanel>
    with SingleTickerProviderStateMixin {
  // 200 ms of glitch, then a 400 ms drop with overshoot.
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..forward();

  late final _drop = Tween(begin: const Offset(0, 1.6), end: Offset.zero)
      .animate(
        CurvedAnimation(
          parent: _controller,
          curve: const Interval(1 / 3, 1, curve: Curves.easeOutBack),
        ),
      );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    key: const Key('round-over'),
    child: Align(
      alignment: const Alignment(0, 0.55),
      child: SlideTransition(
        position: _drop,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ComicPanel(
                rotation: -2,
                secondShadow: ComicColors.red,
                padding: const EdgeInsets.fromLTRB(28, 16, 28, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MisprintText(
                      'BONK!',
                      style: ComicText.display(72, color: ComicColors.ink),
                      glitchSlices: 1,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'SCORE ${widget.score}',
                      style: ComicText.display(34, color: ComicColors.ink),
                    ),
                    const SizedBox(height: 6),
                    Text('drag to retry', style: ComicText.marker(16)),
                  ],
                ),
              ),
              if (widget.newBest)
                Positioned(
                  right: -18,
                  top: -18,
                  child: Transform.rotate(
                    angle: 12 * math.pi / 180,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: ComicColors.yellow,
                        border: Border.all(
                          color: ComicColors.red,
                          width: ComicMetrics.border,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          'NEW RECORD!',
                          style: ComicText.display(20, color: ComicColors.red),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
