import 'dart:ui';

import '../../game_core/worlds.dart';
import 'myth_skies.dart';
import 'world_skies.dart';

/// The Moon all the way round (tool/scenes/moon.py), for looking about: a
/// base, a lander, visitors with a broken saucer, and the whole real sky.
/// While the ball is in play the Moon is drawn by [MoonSky], whose Earths,
/// flag and castaway stand here too.
class MoonAround extends MythSky {
  MoonAround(this.moon)
    : super(WorldId.moon, const {'far': 0.03, 'land': 0.06, 'near': 0.12});

  final MoonSky moon;

  @override
  int get ring => 1080;

  /// Where the Earth hangs in the picture of the sky.
  static const earthAt = (200, 162);

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    moon.prepare(frame.width, frame.height);
    final (x, y) = earthAt;
    moon.paintEarths(
      canvas,
      frame,
      around(x, frame, wide: 340),
      skyRow(y, frame),
    );
  }

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name != 'land') return;
    moon
      ..paintFlag(canvas, frame, around(48, frame), rowOf(name, 432, frame))
      ..paintCastaway(
        canvas,
        frame,
        around(206, frame),
        rowOf(name, 440, frame),
      );
    // The mortar of the hare, the lamps of the saucer and of the base.
    sparks(
      canvas,
      frame,
      name,
      876,
      424,
      count: 6,
      high: 20,
      spread: 7,
      colors: const [0xFFFFF6C0, 0xFFFFE07A],
    );
    gleam(canvas, frame, name, const [
      (640, 360),
      (720, 395),
      (738, 418),
      (764, 402),
      (352, 356),
      (446, 372),
      (430, 400),
    ]);
  }
}
