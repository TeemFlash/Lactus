import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The frame of a button or panel drawn as pixel art: corners cut in
/// [steps] square steps of [unit] logical pixels, a hard outline in
/// [side], and, with [light] and [shade], a bevel: a lit band along the top
/// and left inside the outline and a shaded band along the bottom and
/// right, so the button stands out like a block.
class PixelBorder extends OutlinedBorder {
  const PixelBorder({
    super.side = BorderSide.none,
    this.unit = 3,
    this.steps = 2,
    this.light,
    this.shade,
  });

  final double unit;
  final int steps;
  final Color? light;
  final Color? shade;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.strokeInset);

  /// The outline of [rect] with stepped corners of [count] steps.
  static Path stepped(Rect rect, double unit, int count) {
    final n = math.max(
      0,
      math.min(count, (math.min(rect.width, rect.height) / (2 * unit)).floor()),
    );
    // The top right corner, from the top edge down to the right edge, as
    // offsets from the corner; the others are the same turned a quarter.
    final corner = <Offset>[
      Offset(-n * unit, 0),
      for (var i = 0; i < n; i++) ...[
        Offset(-(n - 1 - i) * unit, i * unit),
        Offset(-(n - 1 - i) * unit, (i + 1) * unit),
      ],
    ];
    Offset turn(Offset o) => Offset(-o.dy, o.dx);
    final path = Path();
    var shape = corner;
    var first = true;
    for (final at in [
      rect.topRight,
      rect.bottomRight,
      rect.bottomLeft,
      rect.topLeft,
    ]) {
      for (final o in shape) {
        final p = at + o;
        if (first) {
          path.moveTo(p.dx, p.dy);
          first = false;
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      shape = [for (final o in shape) turn(o)];
    }
    return path..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      stepped(rect, unit, steps);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      stepped(rect.deflate(side.strokeInset), unit, math.max(0, steps - 1));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final width = side.style == BorderStyle.none ? 0.0 : side.width;
    final inner = rect.deflate(width);
    if (light != null || shade != null) {
      canvas.save();
      canvas.clipPath(getInnerPath(rect));
      final paint = Paint()..isAntiAlias = false;
      if (light case final light?) {
        paint.color = light;
        canvas.drawRect(
          Rect.fromLTWH(inner.left, inner.top, inner.width, unit),
          paint,
        );
        canvas.drawRect(
          Rect.fromLTWH(inner.left, inner.top, unit, inner.height),
          paint,
        );
      }
      if (shade case final shade?) {
        paint.color = shade;
        canvas.drawRect(
          Rect.fromLTWH(inner.left, inner.bottom - unit, inner.width, unit),
          paint,
        );
        canvas.drawRect(
          Rect.fromLTWH(inner.right - unit, inner.top, unit, inner.height),
          paint,
        );
      }
      canvas.restore();
    }
    if (width > 0) {
      final ring = Path()
        ..fillType = PathFillType.evenOdd
        ..addPath(getOuterPath(rect), Offset.zero)
        ..addPath(getInnerPath(rect), Offset.zero);
      canvas.drawPath(
        ring,
        Paint()
          ..color = side.color
          ..isAntiAlias = false,
      );
    }
  }

  @override
  PixelBorder copyWith({BorderSide? side}) => PixelBorder(
    side: side ?? this.side,
    unit: unit,
    steps: steps,
    light: light,
    shade: shade,
  );

  @override
  ShapeBorder scale(double t) => PixelBorder(
    side: side.scale(t),
    unit: unit * t,
    steps: steps,
    light: light,
    shade: shade,
  );

  @override
  bool operator ==(Object other) =>
      other is PixelBorder &&
      other.side == side &&
      other.unit == unit &&
      other.steps == steps &&
      other.light == light &&
      other.shade == shade;

  @override
  int get hashCode => Object.hash(side, unit, steps, light, shade);
}

/// A panel with a [PixelBorder]: for chips and cards that are not buttons.
class PixelPanel extends StatelessWidget {
  const PixelPanel({
    super.key,
    required this.color,
    required this.child,
    this.outline,
    this.unit = 3,
    this.steps = 2,
    this.bevel = true,
  });

  final Color color;
  final Color? outline;
  final double unit;
  final int steps;
  final bool bevel;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: color,
      shape: PixelBorder(
        unit: unit,
        steps: steps,
        side: outline == null
            ? BorderSide.none
            : BorderSide(color: outline!, width: unit),
        light: bevel ? Color.lerp(color, const Color(0xFFFFFFFF), 0.18) : null,
        shade: bevel ? Color.lerp(color, const Color(0xFF000000), 0.3) : null,
      ),
    ),
    child: Padding(padding: EdgeInsets.all(unit), child: child),
  );
}
