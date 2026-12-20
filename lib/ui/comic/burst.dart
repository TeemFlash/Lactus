import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/comic_theme.dart';

/// 16-point comic burst with an ink outline; [child] is centered on both axes.
class StarBurst extends StatelessWidget {
  const StarBurst({
    super.key,
    this.width,
    this.height,
    this.fill = ComicColors.yellow,
    this.child,
  });

  final double? width;
  final double? height;
  final Color fill;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width ?? 100,
    height: height ?? 68,
    child: CustomPaint(
      painter: _BurstPainter(fill),
      child: Center(child: child),
    ),
  );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.fill);
  final Color fill;

  static const _points = 16;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final c = size.center(Offset.zero);
    final inset = ComicMetrics.border;
    final rx = size.width / 2 - inset;
    final ry = size.height / 2 - inset;
    final path = Path();
    for (var i = 0; i < _points * 2; i++) {
      final k = i.isEven ? 1.0 : 0.74;
      final a = -math.pi / 2 + i * math.pi / _points;
      final p = Offset(
        c.dx + math.cos(a) * rx * k,
        c.dy + math.sin(a) * ry * k,
      );
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ComicMetrics.border
        ..strokeJoin = StrokeJoin.miter
        ..color = ComicColors.ink,
    );
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.fill != fill;
}

/// Onomatopoeia in Bangers with an ink stroke.
class SoundWord extends StatelessWidget {
  const SoundWord(
    this.word, {
    super.key,
    this.size = 40,
    this.color = ComicColors.red,
    this.rotation = -8,
  });

  final String word;
  final double size;
  final Color color;

  /// Degrees.
  final double rotation;

  @override
  Widget build(BuildContext context) {
    final base = ComicText.display(size);
    return Transform.rotate(
      angle: rotation * math.pi / 180,
      child: Stack(
        children: [
          ExcludeSemantics(
            child: Text(
              word,
              style: base.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = size * 0.16
                  ..strokeJoin = StrokeJoin.round
                  ..color = ComicColors.ink,
              ),
            ),
          ),
          Text(word, style: base.copyWith(color: color)),
        ],
      ),
    );
  }
}
