import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../game/hoop_flick_game.dart';
import 'pixel_border.dart';

/// The whole screen as a window on a world that goes all the way round: a
/// finger, a mouse or the arrow keys turn it.
class LookAround extends StatelessWidget {
  const LookAround({
    super.key,
    required this.game,
    required this.onClose,
    required this.closeLabel,
  });

  final HoopFlickGame game;
  final VoidCallback onClose;
  final String closeLabel;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
          game.releaseLook(520),
      const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
          game.releaseLook(-520),
      const SingleActivator(LogicalKeyboardKey.escape): onClose,
    },
    child: Focus(
      autofocus: true,
      child: Stack(
        fit: StackFit.expand,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: GestureDetector(
              key: const Key('look-view'),
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (drag) =>
                  game.dragLook(drag.delta.dx, drag.delta.dy),
              onPanEnd: (drag) =>
                  game.releaseLook(drag.velocity.pixelsPerSecond.dx),
              onPanCancel: () => game.releaseLook(0),
            ),
          ),
          // Where the pause button was.
          Positioned(
            top: 16,
            left: 20,
            child: SafeArea(
              child: IconButton(
                key: const Key('look-close'),
                tooltip: closeLabel,
                onPressed: onClose,
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0x99142850),
                  minimumSize: const Size(48, 48),
                  shape: const PixelBorder(steps: 3),
                ),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
