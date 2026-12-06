import 'package:flutter/widgets.dart';

import '../theme/comic_theme.dart';

/// Text with off-register colored copies, like a misprinted comic cover.
/// Only the main copy is exposed to semantics.
class MisprintText extends StatelessWidget {
  const MisprintText(
    this.text, {
    super.key,
    required this.style,
    this.left = ComicColors.red,
    this.right = ComicColors.blue,
    this.offset = const Offset(5, 3),
    this.glitchSlices = 0,
  });

  final String text;
  final TextStyle style;
  final Color left;
  final Color right;
  final Offset offset;

  /// 0 to 2 horizontally shifted, clipped slices of the main text.
  final int glitchSlices;

  Widget _copy(Color? color, Offset shift) => ExcludeSemantics(
    child: Transform.translate(
      offset: shift,
      child: Text(text, style: style.copyWith(color: color)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final slices = glitchSlices.clamp(0, 2);
    // (top fraction, bottom fraction, horizontal shift)
    const specs = [(0.18, 0.40, 7.0), (0.62, 0.80, -6.0)];
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: 0,
            minHeight: 0,
            maxWidth: double.infinity,
            maxHeight: double.infinity,
            child: _copy(left, Offset(-offset.dx, -offset.dy)),
          ),
        ),
        Positioned.fill(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: 0,
            minHeight: 0,
            maxWidth: double.infinity,
            maxHeight: double.infinity,
            child: _copy(right, offset),
          ),
        ),
        Text(text, style: style),
        for (var i = 0; i < slices; i++)
          Positioned.fill(
            child: ExcludeSemantics(
              child: ClipRect(
                clipper: _SliceClipper(specs[i].$1, specs[i].$2),
                child: Transform.translate(
                  offset: Offset(specs[i].$3, 0),
                  child: Text(text, style: style),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SliceClipper extends CustomClipper<Rect> {
  const _SliceClipper(this.top, this.bottom);
  final double top;
  final double bottom;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
    -64,
    size.height * top,
    size.width + 64,
    size.height * bottom,
  );

  @override
  bool shouldReclip(_SliceClipper old) =>
      old.top != top || old.bottom != bottom;
}
