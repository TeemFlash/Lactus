import 'package:flutter/widgets.dart';

import '../../config/game_config.dart';
import '../../game_core/shot_score.dart';
import '../comic/burst.dart';
import '../theme/comic_theme.dart';

/// The comic word for a shot moment, or null when nothing is said.
///
/// Precedence: a bounce award says BANK!, a clean award SWISH!, a miss
/// after touching the rim CLANK!, a strong release WHOOSH!.
String? soundWordFor({
  required ShotAward? award,
  required bool missAfterRim,
  required bool strongLaunch,
}) {
  if (award != null) return award.bounce ? 'BANK!' : 'SWISH!';
  if (missAfterRim) return 'CLANK!';
  if (strongLaunch) return 'WHOOSH!';
  return null;
}

/// Shows [word] in a [StarBurst] each time [serial] changes: an elastic pop
/// (0 → 1.2 → 1 over 250 ms), then it hides after [GameConfig.feedbackTime].
///
/// With [calm] the word appears at full size without the pop. Its lifetime
/// ignores the system reduce-motion speed-up, so it stays readable.
class SoundWordLayer extends StatefulWidget {
  const SoundWordLayer({
    super.key,
    required this.word,
    required this.serial,
    this.calm = false,
  });

  final String? word;

  /// Skip the scale pop (calm effects or system reduce motion).
  final bool calm;

  /// Bump to replay; the same word may fire twice in a row.
  final int serial;

  @override
  State<SoundWordLayer> createState() => _SoundWordLayerState();
}

class _SoundWordLayerState extends State<SoundWordLayer>
    with SingleTickerProviderStateMixin {
  static const _popFraction = 0.25 / GameConfig.feedbackTime;

  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (GameConfig.feedbackTime * 1000).round()),
    // The duration is the word's on-screen life, not decoration: reduce
    // motion would otherwise cut it to 5 % (about 50 ms).
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener(_status);

  late final Animation<double> _scale =
      TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween(
            begin: 0.0,
            end: 1.2,
          ).chain(CurveTween(curve: Curves.easeOut)),
          weight: 60,
        ),
        TweenSequenceItem(
          tween: Tween(
            begin: 1.2,
            end: 1.0,
          ).chain(CurveTween(curve: Curves.easeIn)),
          weight: 40,
        ),
      ]).animate(
        CurvedAnimation(
          parent: _controller,
          curve: const Interval(0, _popFraction),
        ),
      );

  String? _shown;

  void _status(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() => _shown = null);
    }
  }

  @override
  void didUpdateWidget(SoundWordLayer old) {
    super.didUpdateWidget(old);
    if (widget.serial != old.serial && widget.word != null) {
      _shown = widget.word;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final word = _shown;
    if (word == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: ScaleTransition(
        key: const Key('sound-word'),
        scale: widget.calm ? kAlwaysCompleteAnimation : _scale,
        child: StarBurst(
          width: 190,
          height: 120,
          fill: word == 'CLANK!' ? ComicColors.paper : ComicColors.yellow,
          child: SoundWord(word, size: 38),
        ),
      ),
    );
  }
}
