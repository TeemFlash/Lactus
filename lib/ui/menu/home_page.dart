import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/customization_catalog.dart';
import '../../data/player_profile.dart';
import '../comic/burst.dart';
import '../comic/comic_panel.dart';
import '../comic/halftone.dart';
import '../comic/misprint_text.dart';
import '../comic/torn_paper.dart';
import '../theme/comic_theme.dart';
import 'menu_widgets.dart';

/// Full-screen home decor: red halftone circle and the night skyline.
/// Static, so nothing repaints per frame.
class HomeBackdrop extends StatelessWidget {
  const HomeBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final skyline = math.min(230.0, constraints.maxHeight * 0.27);
          return Stack(
            children: [
              Positioned(
                right: -70,
                top: top + 90,
                width: 300,
                height: 300,
                child: const HalftoneBox(
                  color: Color(0x4DE8322A),
                  shape: BoxShape.circle,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: skyline,
                child: const Stack(
                  fit: StackFit.expand,
                  children: [
                    // Ink dot screen behind the silhouette, as in print.
                    HalftoneBox(
                      color: Color(0x591B1F4A),
                      spacing: 6,
                      dotFraction: 0.34,
                    ),
                    RepaintBoundary(
                      child: CustomPaint(painter: _SkylinePainter()),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.profile,
    required this.minHeight,
    required this.onSettings,
    required this.onRecords,
    required this.onBalls,
    required this.onChallenges,
    required this.onBackgrounds,
  });

  final PlayerProfile profile;
  final double minHeight;
  final VoidCallback onSettings;
  final VoidCallback onRecords;
  final VoidCallback onBalls;
  final VoidCallback onChallenges;
  final VoidCallback onBackgrounds;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 23;
    final tiles = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ComicMenuButton(
                key: const Key('open-balls'),
                label: 'BALL',
                icon: Icons.sports_basketball_outlined,
                color: ComicColors.blue,
                rotation: -2,
                vertical: true,
                height: 92,
                fontSize: 22,
                onTap: onBalls,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ComicMenuButton(
                key: const Key('open-challenges'),
                label: 'CHALLENGES',
                icon: Icons.star_border_rounded,
                color: ComicColors.red,
                rotation: 2,
                vertical: true,
                height: 92,
                fontSize: 20,
                onTap: onChallenges,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ComicMenuButton(
          key: const Key('open-backgrounds'),
          label: 'BACKGROUND',
          icon: Icons.wallpaper_rounded,
          color: ComicColors.yellow,
          foreground: ComicColors.ink,
          secondShadow: ComicColors.cyan,
          rotation: -1,
          fontSize: 26,
          onTap: onBackgrounds,
        ),
      ],
    );
    final note = _TapNote(pointDown: largeText);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ComicIconButton(
                    key: const Key('open-settings'),
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    onTap: onSettings,
                  ),
                  const SizedBox(width: 14),
                  ComicIconButton(
                    key: const Key('open-records'),
                    icon: Icons.bar_chart_rounded,
                    label: 'High scores',
                    onTap: onRecords,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _BestSticker(best: profile.bestScore),
                    ),
                  ),
                ],
              ),
              SizedBox(height: (minHeight * .06).clamp(20, 58)),
              const _Logo(),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: SizedBox(
              height: (minHeight * .3).clamp(110, 230),
              child: _Hero(profile: profile),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12, right: 6),
            child: largeText
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [note, const SizedBox(height: 8), tiles],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(flex: 4, child: note),
                      const SizedBox(width: 8),
                      Expanded(flex: 6, child: tiles),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _BestSticker extends StatelessWidget {
  const _BestSticker({required this.best});
  final int best;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Best $best',
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.only(top: 8, left: 10),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ComicPanel(
            color: ComicColors.yellow,
            rotation: 2,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'BEST',
                    style: ComicText.label(11).copyWith(letterSpacing: 1.1),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$best',
                    style: ComicText.display(28).copyWith(height: 1.1),
                  ),
                ],
              ),
            ),
          ),
          // Strip of tape holding the sticker.
          Positioned(
            left: -10,
            top: -8,
            child: Transform.rotate(
              angle: -24 * math.pi / 180,
              child: Container(
                width: 44,
                height: 16,
                color: const Color(0xBFFFFFFF),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        // Torn magenta strip behind the universe tag and logo.
        Positioned(
          left: -80,
          right: -80,
          top: -4,
          bottom: -10,
          child: Transform.rotate(
            angle: -7 * math.pi / 180,
            child: const ClipPath(
              clipper: TornPaperClipper(seed: 3, amplitude: 10, step: 22),
              child: ColoredBox(color: ComicColors.magenta),
            ),
          ),
        ),
        Column(
          children: [
            ComicPanel(
              color: ComicColors.ink,
              shadowColor: ComicColors.cyan,
              rotation: -2,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Text(
                'HOOP-VERSE 07',
                style: ComicText.label(
                  12,
                  color: ComicColors.yellow,
                ).copyWith(letterSpacing: 2.4),
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              header: true,
              child: Transform.rotate(
                angle: -4 * math.pi / 180,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: MisprintText(
                      'LACTUS',
                      glitchSlices: 2,
                      style: ComicText.display(96)
                          .copyWith(height: 1, letterSpacing: 2),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Transform.translate(
                    offset: const Offset(-30, 0),
                    child: Container(
                      width: 120,
                      height: 6,
                      color: ComicColors.magenta,
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(10, 5),
                    child: Container(
                      width: 70,
                      height: 6,
                      color: ComicColors.cyan,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Hoop with a SWISH! burst and the selected ball flying in with a
/// magenta/cyan ghost trail. Drawn on a 300×170 board scaled to fit.
class _Hero extends StatelessWidget {
  const _Hero({required this.profile});
  final PlayerProfile profile;

  @override
  Widget build(BuildContext context) {
    final asset = ballStyles
        .firstWhere(
          (style) => style.id == profile.selectedBall,
          orElse: () => ballStyles.first,
        )
        .asset;
    Widget ghost(Color tint, double size) => Image.asset(
      asset,
      width: size,
      height: size,
      cacheWidth: 192,
      color: tint,
      colorBlendMode: BlendMode.srcIn,
    );
    return ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 300,
            height: 170,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned(
                  left: 0,
                  top: 64,
                  width: 64,
                  height: 60,
                  child: CustomPaint(painter: _SpeedLinesPainter()),
                ),
                Positioned(
                  left: 44,
                  top: 74,
                  child: ghost(const Color(0x59FF3EA5), 62),
                ),
                Positioned(
                  left: 70,
                  top: 56,
                  child: ghost(const Color(0x6622E6FF), 66),
                ),
                Positioned(
                  left: 98,
                  top: 34,
                  child: Container(
                    width: 72,
                    height: 72,
                    foregroundDecoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ComicColors.ink,
                        width: ComicMetrics.border,
                      ),
                    ),
                    child: Image.asset(
                      asset,
                      width: 72,
                      height: 72,
                      cacheWidth: 192,
                    ),
                  ),
                ),
                const Positioned(
                  right: 4,
                  top: 70,
                  width: 120,
                  height: 100,
                  child: CustomPaint(painter: _HoopPainter()),
                ),
                Positioned(
                  right: -6,
                  top: 0,
                  child: Transform.rotate(
                    angle: 12 * math.pi / 180,
                    child: const StarBurst(
                      width: 120,
                      height: 80,
                      child: SoundWord('SWISH!', size: 26, rotation: 0),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Marker note "tap anywhere to play" with an arrow curving toward the
/// buttons: to the right beside them, or down when they sit below.
class _TapNote extends StatelessWidget {
  const _TapNote({required this.pointDown});
  final bool pointDown;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -6 * math.pi / 180,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          child: Text(
            'tap anywhere to play',
            style: ComicText.marker(22, color: ComicColors.magenta).copyWith(
              height: 1.05,
              shadows: const [
                Shadow(offset: Offset(2, 2), color: ComicColors.ink),
              ],
            ),
          ),
        ),
        Transform.rotate(
          angle: pointDown ? math.pi / 2 : 0,
          child: const SizedBox(
            width: 60,
            height: 34,
            child: CustomPaint(painter: _ArrowPainter()),
          ),
        ),
      ],
    ),
  );
}

Paint _inkStroke(double width) => Paint()
  ..color = ComicColors.ink
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 60, size.height / 34);
    final path = Path()
      ..moveTo(4, 4)
      ..cubicTo(14, 30, 34, 30, 52, 14)
      ..moveTo(44, 10)
      ..lineTo(53, 13)
      ..lineTo(50, 22);
    canvas.drawPath(path, _inkStroke(3));
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) => false;
}

class _SpeedLinesPainter extends CustomPainter {
  const _SpeedLinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = _inkStroke(3);
    canvas.drawLine(const Offset(4, 18), Offset(size.width, 6), paint);
    canvas.drawLine(const Offset(14, 36), Offset(size.width, 26), paint);
    canvas.drawLine(const Offset(24, 54), Offset(size.width, 46), paint);
  }

  @override
  bool shouldRepaint(_SpeedLinesPainter oldDelegate) => false;
}

class _HoopPainter extends CustomPainter {
  const _HoopPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120, size.height / 100);
    final net = Path()
      ..moveTo(10, 20)
      ..lineTo(30, 80)
      ..lineTo(90, 80)
      ..lineTo(110, 20)
      ..moveTo(30, 20)
      ..lineTo(45, 80)
      ..moveTo(60, 20)
      ..lineTo(60, 80)
      ..moveTo(90, 20)
      ..lineTo(75, 80)
      ..moveTo(18, 44)
      ..lineTo(102, 44)
      ..moveTo(24, 64)
      ..lineTo(96, 64);
    canvas.drawPath(net, _inkStroke(3));
    final rim = Rect.fromLTWH(2.5, 2.5, 115, 21);
    canvas.drawOval(
      rim.deflate(4.5),
      Paint()
        ..color = ComicColors.red
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawOval(rim, _inkStroke(5));
  }

  @override
  bool shouldRepaint(_HoopPainter oldDelegate) => false;
}

class _SkylinePainter extends CustomPainter {
  const _SkylinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // Mockup drawn on a 390×230 board; stretch to fit.
    canvas.scale(size.width / 390, size.height / 230);
    final city = Path()
      ..moveTo(0, 230)
      ..lineTo(0, 140)
      ..lineTo(34, 140)
      ..lineTo(34, 96)
      ..lineTo(64, 96)
      ..lineTo(64, 166)
      ..lineTo(98, 166)
      ..lineTo(98, 60)
      ..lineTo(142, 60)
      ..lineTo(142, 160)
      ..lineTo(168, 160)
      ..lineTo(168, 104)
      ..lineTo(208, 104)
      ..lineTo(208, 230)
      ..lineTo(236, 230)
      ..lineTo(236, 80)
      ..lineTo(288, 80)
      ..lineTo(288, 150)
      ..lineTo(322, 150)
      ..lineTo(322, 106)
      ..lineTo(370, 106)
      ..lineTo(370, 230)
      ..close();
    canvas.drawPath(city, Paint()..color = const Color(0xE61B1F4A));
    final windows = Paint()..color = ComicColors.yellow;
    for (final (x, y) in const [
      (44.0, 120.0),
      (112.0, 88.0),
      (112.0, 108.0),
      (258.0, 104.0),
      (290.0, 130.0),
      (338.0, 150.0),
    ]) {
      canvas.drawRect(Rect.fromLTWH(x, y, 6, 6), windows);
    }
  }

  @override
  bool shouldRepaint(_SkylinePainter oldDelegate) => false;
}
