import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/comic_theme.dart';

/// Comic-book panel: thick ink border, hard offset shadow, slight tilt.
/// With [onTap] it behaves as a button that "presses" into its shadow.
class ComicPanel extends StatefulWidget {
  const ComicPanel({
    super.key,
    required this.child,
    this.color = ComicColors.paper,
    this.rotation = 0,
    this.shadowColor = ComicColors.ink,
    this.secondShadow,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.semanticLabel,
    this.selected,
  });

  final Widget child;
  final Color color;

  /// Tilt in degrees.
  final double rotation;
  final Color shadowColor;

  /// Optional extra shadow layer drawn behind the main one.
  final Color? secondShadow;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// Reported to semantics for choice panels; null for plain buttons.
  final bool? selected;

  @override
  State<ComicPanel> createState() => _ComicPanelState();
}

class _ComicPanelState extends State<ComicPanel> {
  static const _pressShift = Offset(3, 3);
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final pressed = _pressed && widget.onTap != null;
    final shadow = pressed ? _pressShift : ComicMetrics.shadow;
    Widget panel = DecoratedBox(
      decoration: BoxDecoration(
        color: widget.color,
        border: Border.all(color: ComicColors.ink, width: ComicMetrics.border),
        boxShadow: [
          if (widget.secondShadow != null)
            BoxShadow(color: widget.secondShadow!, offset: shadow * 2),
          BoxShadow(color: widget.shadowColor, offset: shadow),
        ],
      ),
      child: Padding(
        padding: widget.padding,
        child: Transform.translate(
          offset: pressed ? _pressShift : Offset.zero,
          child: widget.child,
        ),
      ),
    );

    if (widget.onTap != null) {
      panel = ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: panel,
      );
      panel = Semantics(
        button: true,
        selected: widget.selected,
        label: widget.semanticLabel,
        excludeSemantics: widget.semanticLabel != null,
        onTap: widget.onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          onTap: widget.onTap,
          child: panel,
        ),
      );
    }

    if (widget.rotation != 0) {
      panel = Transform.rotate(
        angle: widget.rotation.clamp(-2.0, 2.0) * math.pi / 180,
        child: panel,
      );
    }
    return panel;
  }
}
