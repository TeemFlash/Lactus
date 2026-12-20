import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../theme/comic_theme.dart';

typedef FragmentProgramLoader = Future<ui.FragmentProgram> Function();

/// A 200 ms glitch played each time [active] turns on: slice tear and RGB
/// split through `shaders/glitch.frag`. Without the shader (load failure or
/// a backend without shader filters) three shifted colored bars stand in;
/// with [calm] it is only a short fade.
class GlitchOverlay extends StatefulWidget {
  const GlitchOverlay({
    super.key,
    required this.active,
    required this.calm,
    required this.child,
    this.loader,
  });

  final bool active;
  final bool calm;
  final Widget child;

  /// Overrides the shader loader (tests force a failure with it).
  final FragmentProgramLoader? loader;

  static const duration = Duration(milliseconds: 200);
  static const asset = 'shaders/glitch.frag';

  static Future<ui.FragmentProgram>? _shared;
  static Future<ui.FragmentProgram> _defaultLoader() =>
      _shared ??= ui.FragmentProgram.fromAsset(asset);

  @override
  State<GlitchOverlay> createState() => _GlitchOverlayState();
}

class _GlitchOverlayState extends State<GlitchOverlay>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: GlitchOverlay.duration,
  );
  ui.FragmentShader? _shader;
  static final _noFilter = ui.ImageFilter.blur();

  // Bars: (top fraction, height fraction, color).
  static const _bars = [
    (0.22, 0.05, ComicColors.magenta),
    (0.48, 0.03, ComicColors.cyan),
    (0.71, 0.06, ComicColors.yellow),
  ];

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    if (widget.active) _controller.forward(from: 0);
  }

  Future<void> _load() async {
    try {
      final program = await (widget.loader ?? GlitchOverlay._defaultLoader)();
      if (!mounted) return;
      _shader = program.fragmentShader();
    } catch (_) {
      // Keep the widget fallback.
    }
  }

  @override
  void didUpdateWidget(GlitchOverlay old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final running = _controller.isAnimating;
      final t = _controller.value;
      final shader = _shader;
      final useShader =
          running &&
          !widget.calm &&
          shader != null &&
          ui.ImageFilter.isShaderFilterSupported;
      ui.ImageFilter filter = _noFilter;
      if (useShader) {
        shader
          ..setFloat(2, t * GlitchOverlay.duration.inMilliseconds / 1000)
          ..setFloat(3, math.sin(t * math.pi));
        filter = ui.ImageFilter.shader(shader);
      }
      // Widget fallback steps at 12 fps, like the other comic overlays.
      final step = (t * GlitchOverlay.duration.inMilliseconds / 83).floor();
      return Stack(
        fit: StackFit.expand,
        children: [
          ImageFiltered(enabled: useShader, imageFilter: filter, child: child),
          if (running && widget.calm)
            IgnorePointer(
              child: ColoredBox(
                key: const Key('glitch-fade'),
                color: ComicColors.paper.withValues(alpha: 0.45 * (1 - t)),
              ),
            ),
          if (running && !widget.calm && !useShader)
            IgnorePointer(
              child: LayoutBuilder(
                builder: (context, box) => Stack(
                  children: [
                    for (var i = 0; i < _bars.length; i++)
                      Positioned(
                        top: box.maxHeight * _bars[i].$1,
                        height: box.maxHeight * _bars[i].$2,
                        left: math.sin(step * 2.1 + i * 1.7) * 24,
                        width: box.maxWidth,
                        child: ColoredBox(
                          key: const Key('glitch-bar'),
                          color: _bars[i].$3.withValues(alpha: 0.7),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}
