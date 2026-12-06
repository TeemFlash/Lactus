import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/customization_catalog.dart';
import '../../data/player_profile.dart';
import '../comic/comic_panel.dart';
import '../game_background.dart';
import '../theme/comic_theme.dart';
import 'menu_widgets.dart';

class BackgroundsPage extends StatelessWidget {
  const BackgroundsPage({
    super.key,
    required this.profile,
    required this.onBack,
    required this.onPickPhoto,
    this.importingPhoto = false,
  });

  final PlayerProfile profile;
  final VoidCallback onBack;
  final VoidCallback onPickPhoto;
  final bool importingPhoto;

  static const _tilts = [-1.5, 1.5, 1.0, -1.0];

  @override
  Widget build(BuildContext context) {
    final photo = profile.photoPath;
    final selected = profile.selectedBackground;
    void select(String id) =>
        saveProfileChange(context, () => profile.selectBackground(id));
    final cards = <Widget>[
      for (final (index, style) in backgroundStyles.indexed)
        _BackgroundCard(
          key: Key('background-${style.id}'),
          name: style.name,
          rotation: _tilts[index % _tilts.length],
          selected: selected == style.id,
          onTap: () => select(style.id),
          preview: BackgroundArt(id: style.id, cacheWidth: 256),
          extra: style.id == 'plain' ? const _Pow() : null,
        ),
      if (photo != null)
        _BackgroundCard(
          key: const Key('background-photo'),
          name: 'Your photo',
          rotation: _tilts.last,
          selected: selected == 'photo',
          onTap: () => select('photo'),
          preview: BackgroundArt(
            id: 'photo',
            photoPath: photo,
            cacheWidth: 256,
          ),
        )
      else
        _GalleryCard(
          key: const Key('gallery-background'),
          loading: importingPhoto,
          rotation: _tilts.last,
          onTap: importingPhoto ? null : onPickPhoto,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ComicPageHeader(
          title: 'BACKGROUND',
          note: 'choose your universe',
          onBack: onBack,
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 16.0;
            final width = (constraints.maxWidth - gap) / 2;
            return Wrap(
              spacing: gap,
              runSpacing: 22,
              children: [
                for (final card in cards) SizedBox(width: width, child: card),
              ],
            );
          },
        ),
        if (photo != null)
          Align(
            alignment: Alignment.centerLeft,
            child: importingPhoto
                ? ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: 1,
                      child: Text('LOADING…', style: ComicText.marker(17)),
                    ),
                  )
                : MarkerLink(
                    key: const Key('gallery-background'),
                    label: 'new photo from gallery',
                    onTap: onPickPhoto,
                  ),
          ),
        const SizedBox(height: 18),
        Text(
          'Your photo gets the comic treatment: halftone dots and an ink '
          'tint, so the court stays readable.',
          style: ComicText.label(
            13,
            color: const Color(0xFF3A3A3A),
            weight: FontWeight.w600,
          ).copyWith(height: 1.4),
        ),
      ],
    );
  }
}

const _previewHeight = 150.0;

TextStyle get _cardLabel =>
    ComicText.display(22).copyWith(letterSpacing: 1, height: 1.2);

/// Whole card (preview + name) is one button.
class _BackgroundCard extends StatelessWidget {
  const _BackgroundCard({
    super.key,
    required this.name,
    required this.rotation,
    required this.selected,
    required this.onTap,
    required this.preview,
    this.extra,
  });

  final String name;
  final double rotation;
  final bool selected;
  final VoidCallback onTap;
  final Widget preview;
  final Widget? extra;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: name,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Transform.rotate(
        angle: rotation * math.pi / 180,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                ComicPanel(
                  secondShadow: selected ? ComicColors.yellow : null,
                  child: SizedBox(
                    height: _previewHeight,
                    child: ClipRect(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [preview, ?extra],
                      ),
                    ),
                  ),
                ),
                if (selected)
                  const Positioned(
                    top: -10,
                    right: -6,
                    child: ComicSticker(
                      'ON!',
                      color: ComicColors.red,
                      foreground: Color(0xFFFFFFFF),
                      size: 14,
                      rotation: 6,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(name.toUpperCase(), maxLines: 1, style: _cardLabel),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Dashed empty card that opens the gallery.
class _GalleryCard extends StatelessWidget {
  const _GalleryCard({
    super.key,
    required this.loading,
    required this.rotation,
    required this.onTap,
  });

  final bool loading;
  final double rotation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: loading ? 'Your photo, loading' : 'Your photo, from gallery',
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Transform.rotate(
        angle: rotation * math.pi / 180,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: _previewHeight + 2 * ComicMetrics.border,
              child: CustomPaint(
                painter: const _DashedBorderPainter(),
                child: ColoredBox(
                  color: const Color(0xCCFFFFFF),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.add_photo_alternate_outlined,
                          color: ComicColors.ink,
                          size: 44,
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            loading ? 'LOADING…' : 'from gallery',
                            maxLines: 1,
                            style: ComicText.marker(15),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('YOUR PHOTO', maxLines: 1, style: _cardLabel),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// "POW!" printed on the comic paper sample.
class _Pow extends StatelessWidget {
  const _Pow();

  @override
  Widget build(BuildContext context) => Positioned(
    left: 14,
    top: 24,
    child: Text(
      'POW!',
      style: ComicText.display(30).copyWith(
        shadows: const [
          Shadow(offset: Offset(-2, 0), color: ComicColors.red),
          Shadow(offset: Offset(2, 1), color: ComicColors.blue),
        ],
      ),
    ),
  );
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const w = ComicMetrics.border;
    const dash = 10.0;
    const gap = 6.0;
    final paint = Paint()
      ..color = ComicColors.ink
      ..strokeWidth = w;
    final rect = (Offset.zero & size).deflate(w / 2);
    void line(Offset a, Offset b) {
      final length = (b - a).distance;
      final dir = (b - a) / length;
      for (var t = 0.0; t < length; t += dash + gap) {
        canvas.drawLine(
          a + dir * t,
          a + dir * math.min(t + dash, length),
          paint,
        );
      }
    }

    line(rect.topLeft, rect.topRight);
    line(rect.topRight, rect.bottomRight);
    line(rect.bottomRight, rect.bottomLeft);
    line(rect.bottomLeft, rect.topLeft);
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) => false;
}
