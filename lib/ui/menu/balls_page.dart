import 'package:material_ui/material_ui.dart';

import '../../data/customization_catalog.dart';
import '../../data/player_profile.dart';
import '../comic/burst.dart';
import '../comic/comic_panel.dart';
import '../comic/halftone.dart';
import '../theme/comic_theme.dart';
import 'menu_widgets.dart';

class BallsPage extends StatelessWidget {
  const BallsPage({super.key, required this.profile, required this.onBack});

  final PlayerProfile profile;
  final VoidCallback onBack;

  static const _tilts = [-2.0, 1.5, -1.0, 2.0, -1.5, 1.0, -2.0, 1.5, -1.0];

  @override
  Widget build(BuildContext context) {
    final selected = ballStyles.firstWhere(
      (ball) => ball.id == profile.selectedBall,
      orElse: () => ballStyles.first,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ComicPageHeader(title: 'MY BALL', onBack: onBack),
        const SizedBox(height: 22),
        _BallHero(key: const Key('ball-hero'), ball: selected),
        const SizedBox(height: 30),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 14.0;
            final width = (constraints.maxWidth - 2 * gap) / 3;
            return Wrap(
              spacing: gap,
              runSpacing: 20,
              children: [
                for (final (index, ball) in ballStyles.indexed)
                  SizedBox(
                    width: width,
                    height: 120,
                    child: _BallTile(
                      key: Key('ball-${ball.id}'),
                      ball: ball,
                      rotation: _tilts[index % _tilts.length],
                      selected: ball.id == selected.id,
                      onTap: () => saveProfileChange(
                        context,
                        () => profile.selectBall(ball.id),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Night panel with a yellow burst, speed lines and the misprinted ball.
class _BallHero extends StatelessWidget {
  const _BallHero({super.key, required this.ball});

  final BallStyle ball;

  @override
  Widget build(BuildContext context) => ComicPanel(
    color: ComicColors.night,
    rotation: -1,
    child: SizedBox(
      height: 182,
      child: ClipRect(
        child: Stack(
          children: [
            const Positioned.fill(
              child: OverflowBox(
                minWidth: 210,
                maxWidth: 210,
                minHeight: 210,
                maxHeight: 210,
                child: StarBurst(width: 210, height: 210),
              ),
            ),
            const Center(
              child: SizedBox.square(
                dimension: 190,
                child: HalftoneBox(
                  color: Color(0x59E8322A),
                  spacing: 9,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 110,
              child: RepaintBoundary(
                child: CustomPaint(painter: _SpeedLinesPainter()),
              ),
            ),
            Center(child: _MisprintBall(asset: ball.asset, size: 112)),
            Positioned(
              left: 10,
              right: 10,
              top: 8,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'same physics, new style',
                    style: ComicText.marker(14, color: const Color(0xFFFFFFFF)),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              left: 120,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ComicSticker(
                    ball.name.toUpperCase(),
                    color: const Color(0xFFFFFFFF),
                    size: 24,
                    rotation: 3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Ball image with magenta and cyan copies shifted sideways.
class _MisprintBall extends StatelessWidget {
  const _MisprintBall({required this.asset, required this.size});

  final String asset;
  final double size;

  Widget _image(Color? tint) => Image.asset(
    asset,
    width: size,
    height: size,
    cacheWidth: 256,
    color: tint,
    colorBlendMode: BlendMode.srcIn,
  );

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: const Offset(-5, 0),
            child: _image(const Color(0xB3FF3EA5)),
          ),
          Transform.translate(
            offset: const Offset(5, 0),
            child: _image(const Color(0xB322E6FF)),
          ),
          _image(null),
        ],
      ),
    ),
  );
}

class _BallTile extends StatelessWidget {
  const _BallTile({
    super.key,
    required this.ball,
    required this.rotation,
    required this.selected,
    required this.onTap,
  });

  final BallStyle ball;
  final double rotation;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(
        child: ComicPanel(
          color: selected ? ComicColors.yellow : const Color(0xFFFFFFFF),
          rotation: rotation,
          semanticLabel: ball.name,
          selected: selected,
          onTap: onTap,
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Image.asset(
                  ball.asset,
                  width: 66,
                  height: 66,
                  cacheWidth: 192,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  ball.name.toUpperCase(),
                  maxLines: 1,
                  style: ComicText.display(17).copyWith(letterSpacing: 1),
                ),
              ),
            ],
          ),
        ),
      ),
      if (selected)
        const Positioned(
          top: -12,
          right: -8,
          child: IgnorePointer(
            child: ComicSticker(
              'ON!',
              color: ComicColors.red,
              foreground: Color(0xFFFFFFFF),
              size: 14,
              rotation: 8,
            ),
          ),
        ),
    ],
  );
}

class _SpeedLinesPainter extends CustomPainter {
  const _SpeedLinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ComicColors.cyan
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final h = size.height;
    for (final (x0, y, x1) in const [
      (10.0, 0.26, 80.0),
      (0.0, 0.42, 90.0),
      (20.0, 0.58, 86.0),
      (6.0, 0.74, 66.0),
    ]) {
      canvas.drawLine(Offset(x0, y * h), Offset(x1, y * h), paint);
    }
  }

  @override
  bool shouldRepaint(_SpeedLinesPainter oldDelegate) => false;
}
