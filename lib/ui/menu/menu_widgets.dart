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
