import 'package:flutter/widgets.dart';

import '../theme/comic_theme.dart';

/// 8-bit power meter: 10 pixel segments filled by `(strength * 10).round()`.
class PowerMeter extends StatelessWidget {
  const PowerMeter({
    super.key = const Key('power-meter'),
    required this.strength,
  });

  final double strength;

  static const segments = 10;
  static const empty = Color(0xFF3A3A3A);

  static Color segmentColor(int index) => switch (index) {
    < 3 => ComicColors.cyan,
    < 6 => ComicColors.yellow,
    _ => ComicColors.red,
  };

  // A pixel border: the ink frame is grown by hard shadows on each side
  // only, so the corners stay notched like a sprite.
  static const _pixel = 3.0;
  static const _frame = [
    BoxShadow(color: ComicColors.ink, offset: Offset(0, -_pixel)),
    BoxShadow(color: ComicColors.ink, offset: Offset(0, _pixel)),
    BoxShadow(color: ComicColors.ink, offset: Offset(-_pixel, 0)),
    BoxShadow(color: ComicColors.ink, offset: Offset(_pixel, 0)),
    BoxShadow(color: Color(0x66000000), offset: Offset(_pixel * 2, _pixel * 2)),
  ];

  @override
  Widget build(BuildContext context) {
    final filled = (strength.clamp(0.0, 1.0) * segments).round();
    final label = ComicText.pixel(9, color: ComicColors.paper);
    return Semantics(
      label: 'Power $filled of $segments',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: ComicColors.ink,
          boxShadow: _frame,
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('POWER', style: label),
              const SizedBox(width: 6),
              for (var i = 0; i < segments; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: SizedBox(
                    width: 8,
                    height: 12,
                    child: ColoredBox(
                      key: ValueKey('power-seg-$i'),
                      color: i < filled ? segmentColor(i) : empty,
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              Text('${filled.toString().padLeft(2, '0')}/10', style: label),
            ],
          ),
        ),
      ),
    );
  }
}
