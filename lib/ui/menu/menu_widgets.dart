import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../comic/comic_panel.dart';
import '../theme/comic_theme.dart';

/// Square white comic panel with a single ink icon (settings, records, back).
class ComicIconButton extends StatelessWidget {
  const ComicIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.rotation = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double rotation;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    excludeFromSemantics: true,
    child: ComicPanel(
      color: const Color(0xFFFFFFFF),
      rotation: rotation,
      semanticLabel: label,
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Icon(icon, color: ComicColors.ink, size: 26),
      ),
    ),
  );
}

/// Big comic panel button: icon plus Bangers label. Lays out as a row, or as
/// a column when [vertical] is set. The label shrinks to stay on one line.
class ComicMenuButton extends StatelessWidget {
  const ComicMenuButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.foreground = const Color(0xFFFFFFFF),
    this.rotation = 0,
    this.secondShadow,
    this.fontSize = 24,
    this.height = 58,
    this.vertical = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color foreground;
  final VoidCallback onTap;
  final double rotation;
  final Color? secondShadow;
  final double fontSize;
  final double height;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final text = Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          textAlign: TextAlign.center,
          style: ComicText.display(
            fontSize,
            color: foreground,
          ).copyWith(letterSpacing: 1, height: 1.1),
        ),
      ),
    );
    final iconWidget = Icon(
      icon,
      color: foreground,
      size: vertical ? 30 : fontSize * 0.95,
    );
    return ComicPanel(
      color: color,
      rotation: rotation,
      secondShadow: secondShadow,
      semanticLabel: label,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: height - 2 * ComicMetrics.border - 12,
        ),
        child: vertical
            ? Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [iconWidget, const SizedBox(height: 4), text],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [iconWidget, const SizedBox(width: 10), text],
              ),
      ),
    );
  }
}

/// Page title with a red/blue off-register shadow, slightly tilted.
class ComicTitle extends StatelessWidget {
  const ComicTitle(this.text, {super.key, this.size = 44});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -0.035,
    child: Text(
      text,
      style: ComicText.display(size).copyWith(
        height: 1,
        letterSpacing: 2,
        shadows: const [
          Shadow(offset: Offset(-3, 0), color: ComicColors.red),
          Shadow(offset: Offset(3, 2), color: ComicColors.blue),
        ],
      ),
    ),
  );
}

/// Back panel followed by the page title.
class ComicHeader extends StatelessWidget {
  const ComicHeader({super.key, required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      ComicIconButton(
        key: const Key('menu-back'),
        icon: Icons.arrow_back_rounded,
        label: 'Back',
        onTap: onBack,
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Align(
          alignment: Alignment.centerLeft,
          child: FittedBox(fit: BoxFit.scaleDown, child: ComicTitle(title)),
        ),
      ),
    ],
  );
}

/// Tilted label box with an ink border, e.g. `ON!`, `90 SEC`, `ISSUE #24`.
/// Decorative: callers expose the meaning through their own semantics.
class ComicSticker extends StatelessWidget {
  const ComicSticker(
    this.text, {
    super.key,
    this.color = ComicColors.yellow,
    this.foreground = ComicColors.ink,
    this.size = 16,
    this.rotation = 0,
    this.border = 3,
  });

  final String text;
  final Color color;
  final Color foreground;
  final double size;

  /// Degrees.
  final double rotation;
  final double border;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: rotation * math.pi / 180,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        border: border > 0
            ? Border.all(color: ComicColors.ink, width: border)
            : null,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: size * 0.4),
        child: Text(
          text,
          maxLines: 1,
          style: ComicText.display(
            size,
            color: foreground,
          ).copyWith(letterSpacing: 1, height: 1.25),
        ),
      ),
    ),
  );
}

/// Header plus a magenta marker note under the title, as on the sub pages.
class ComicPageHeader extends StatelessWidget {
  const ComicPageHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.note,
    this.noteStyle,
  });

  final String title;
  final VoidCallback onBack;
  final String? note;
  final TextStyle? noteStyle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ComicHeader(title: title, onBack: onBack),
      if (note case final note?)
        Padding(
          padding: const EdgeInsets.only(left: 64, top: 6),
          child: Text(
            note,
            style:
                noteStyle ?? ComicText.marker(15, color: ComicColors.magenta),
          ),
        ),
    ],
  );
}

/// Marker-pen link underlined in magenta, used for "Photo credits".
class MarkerLink extends StatelessWidget {
  const MarkerLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    link: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          child: Text(
            label,
            style: ComicText.marker(17).copyWith(
              decoration: TextDecoration.underline,
              decorationColor: ComicColors.magenta,
              decorationThickness: 3,
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> showPhotoCredits(BuildContext context) async {
  try {
    final credits = await rootBundle.loadString('assets/players/LICENSES.txt');
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Photo credits'),
        content: SingleChildScrollView(child: SelectableText(credits)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open photo credits.')),
    );
  }
}

Future<void> saveProfileChange(
  BuildContext context,
  Future<void> Function() change,
) async {
  try {
    await change();
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Could not save the change.')));
  }
}
