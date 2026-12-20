import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/customization_catalog.dart';
import '../data/player_profile.dart';
import 'comic/duotone.dart';
import 'comic/halftone.dart';
import 'comic/skyline.dart';
import 'theme/comic_theme.dart';

/// Full-screen backdrop behind the game. Static: it rebuilds only when the
/// profile changes and sits in its own repaint boundary, so the game's
/// per-frame repaints never touch it.
class GameBackground extends StatelessWidget {
  const GameBackground({super.key, required this.profile});

  final PlayerProfile profile;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: BackgroundArt(
        id: profile.selectedBackground,
        photoPath: profile.photoPath,
      ),
    ),
  );
}

/// One comic universe, drawn the same in the game and on its menu card.
class BackgroundArt extends StatelessWidget {
  const BackgroundArt({
    super.key,
    required this.id,
    this.photoPath,
    this.cacheWidth = 1080,
  });

  final String id;
  final String? photoPath;
  final int cacheWidth;

  static const _paperWash = Color(0x99F4EBD6);

  @override
  Widget build(BuildContext context) => switch (id) {
    'night' => const _NightCity(),
    'court' => _court(),
    'photo' when photoPath != null => _photo(photoPath!),
    _ => const _ComicPaper(),
  };

  Widget _court() {
    final asset = backgroundStyles
        .firstWhere((style) => style.id == 'court')
        .asset!;
    return ColoredBox(
      color: ComicColors.paper,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            asset,
            key: const Key('court-background'),
            fit: BoxFit.cover,
            cacheWidth: cacheWidth,
          ),
          const ColoredBox(color: _paperWash),
          const HalftoneBox(
            color: Color(0x33E8322A),
            spacing: 8,
            dotFraction: 0.28,
          ),
        ],
      ),
    );
  }

  Widget _photo(String path) => ColoredBox(
    color: ComicColors.paper,
    child: Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          key: const Key('custom-photo-background'),
          decoration: BoxDecoration(
            image: DecorationImage(
              image: ResizeImage(FileImage(File(path)), width: cacheWidth),
              fit: BoxFit.cover,
              // Ink tint: shadows lift to a grey ink, highlights to paper,
              // so the ink hoops stay readable on any photo.
              colorFilter: duotoneFilter(
                const Color(0xFF6E685E),
                ComicColors.paper,
              ),
              onError: (error, stackTrace) {},
            ),
          ),
        ),
        const HalftoneBox(
          color: Color(0x2E111111),
          spacing: 7,
          dotFraction: 0.3,
        ),
      ],
    ),
  );
}

/// Paper with a faint ink dot screen and a red halftone circle.
class _ComicPaper extends StatelessWidget {
  const _ComicPaper();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: ComicColors.paper,
    child: Stack(
      fit: StackFit.expand,
      children: [
        HalftoneBox(color: Color(0x14111111), spacing: 9, dotFraction: 0.26),
        Align(
          alignment: Alignment(1.25, -0.72),
          child: FractionallySizedBox(
            widthFactor: 0.7,
            child: AspectRatio(
              aspectRatio: 1,
              child: HalftoneBox(
                color: Color(0x40E8322A),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Night ink with a cyan dot moon and a magenta halftone skyline.
class _NightCity extends StatelessWidget {
  const _NightCity();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: ComicColors.night,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Align(
          alignment: Alignment(-1.3, -0.8),
          child: FractionallySizedBox(
            widthFactor: 0.6,
            child: AspectRatio(
              aspectRatio: 1,
              child: HalftoneBox(
                color: Color(0x5922E6FF),
                spacing: 7,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            key: Key('night-skyline'),
            heightFactor: 0.3,
            widthFactor: 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipPath(
                  clipper: SkylineClipper(),
                  child: ColoredBox(color: Color(0x4DFF3EA5)),
                ),
                ClipPath(
                  clipper: SkylineClipper(),
                  child: HalftoneBox(
                    color: ComicColors.magenta,
                    spacing: 6,
                    dotFraction: 0.34,
                  ),
                ),
                RepaintBoundary(child: CustomPaint(painter: _WindowsPainter())),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _WindowsPainter extends CustomPainter {
  const _WindowsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = ComicColors.yellow;
    final sx = size.width / 390;
    final sy = size.height / 230;
    for (final (x, y) in skylineWindows) {
      canvas.drawRect(Rect.fromLTWH(x * sx, y * sy, 6 * sx, 6 * sy), paint);
    }
  }

  @override
  bool shouldRepaint(_WindowsPainter oldDelegate) => false;
}
