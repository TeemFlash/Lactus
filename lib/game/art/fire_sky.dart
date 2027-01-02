import 'dart:math' as math;
import 'dart:ui';

import '../../game_core/worlds.dart';
import 'myth_skies.dart';
import 'noise.dart';
import 'smoke_art.dart';
import 'world_skies.dart';

/// The Ember Lands (tool/scenes/fire.py): a ring of volcanoes, so that one is
/// in sight wherever the player looks, over a buried town, a lake of melt and
/// a dragon asleep. Their craters pulse and smoke, ash drifts down and embers
/// rise.
class FireSky extends MythSky {
  FireSky()
    : super(WorldId.fire, const {'far': 0.03, 'land': 0.06, 'near': 0.12});

  @override
  int get ring => 1080;

  /// The craters: column and row. The first and the third are awake.
  static const craters = [
    (131, 261),
    (344, 312),
    (700, 296),
    (957, 308),
    (503, 309),
  ];

  static bool _awake(int crater) => crater == 0 || crater == 2;

  /// The loop of the smoke column over a crater, and of the thicker one
  /// while it erupts.
  late List<Image> _plumeFrames;
  late List<Image> _farPlumeFrames;
  late List<Image> _eruptionFrames;

  /// Frames of the smoke loop shown a second.
  static const plumeRate = 6.0;

  @override
  void build(int width, int height) {
    // The smoke rises from the craters most of the way up the sky.
    final rise = math.max(60, height * 5 ~/ 11);
    const plume = 120;
    _plumeFrames = [
      for (final image in smokeColumn(width: plume, height: rise, seed: 7))
        keep(image),
    ];
    _farPlumeFrames = [
      for (final image in smokeColumn(
        width: 66,
        height: rise * 11 ~/ 20,
        seed: 23,
      ))
        keep(image),
    ];
    _eruptionFrames = [
      for (final image in smokeColumn(
        width: plume * 6 ~/ 5,
        height: rise,
        seed: 11,
        strength: 1,
      ))
        keep(image),
    ];
  }

  /// Draws at each crater that is in sight. Every other volcano is awake: a
  /// great column stands over it, and it erupts. The rest only glow and give
  /// off a wisp.
  void _each(SkyFrame frame, void Function(int x, int y, bool awake) paint) {
    for (final (i, (column, row)) in craters.indexed) {
      final x = around(column, frame, wide: 160);
      if (x < frame.width + 160) paint(x, rowOf('far', row, frame), _awake(i));
    }
  }

  @override
  void behind(Canvas canvas, SkyFrame frame) => _each(frame, (x, y, awake) {
    if (awake) _smoke(canvas, frame, x, y, frame.eruption);
  });

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    final eruption = frame.eruption;
    switch (name) {
      case 'far':
        for (final (i, (column, row)) in craters.indexed) {
          if (_awake(i)) continue;
          smoke(
            canvas,
            frame,
            name,
            column,
            row,
            high: 60 + i * 12,
            lean: 24,
            size: 7,
            color: 0xFF4A2A2C,
            opacity: 0.6,
          );
        }
        _each(frame, (x, y, awake) {
          _craterGlow(canvas, frame, x, y);
          if (eruption != null && awake) _erupt(canvas, frame, x, y, eruption);
        });
      case 'land':
        ripples(
          canvas,
          frame,
          name,
          from: 546,
          to: 668,
          top: 388,
          bottom: 414,
          count: 24,
          color: 0xFFFFF2B0,
        );
        // Geysers blow by turns.
        for (final (k, (x, y)) in const [
          (722, 389),
          (751, 401),
          (767, 420),
        ].indexed) {
          final blow = (frame.time / 5 + k * 0.31) % 1;
          smoke(
            canvas,
            frame,
            name,
            x,
            y,
            high: blow < 0.4 ? 70 : 24,
            lean: 6,
            color: 0xFFE8F0E8,
            opacity: blow < 0.4 ? 0.6 : 0.25,
          );
        }
        // The breath of the dragon.
        sparks(canvas, frame, name, 802, 407, count: 5, high: 20, spread: 8);
      case 'near':
        _embers(canvas, frame);
        if (eruption != null && eruption < 0.15) {
          // The blast lights the whole sky for a moment.
          block(
            canvas,
            0,
            0,
            frame.width,
            frame.height,
            const Color(0xFFFF7A2A),
            0.22 * (1 - eruption / 0.15),
            frame.pixel,
          );
        }
    }
  }

  /// How strong an eruption is at [t]: it bursts, holds and dies down.
  static double eruptionStrength(double t) =>
      t < 0.1 ? t / 0.1 : (t > 0.7 ? (1 - t) / 0.3 : 1.0);

  /// Lava fountains out of the crater: glowing blobs fly up and fall back
  /// on the slopes, bombs trail smoke, and bright rivers run down the
  /// flanks.
  void _erupt(Canvas canvas, SkyFrame frame, int x, int y, double t) {
    final strength = eruptionStrength(t);
    final pixel = frame.pixel;
    const blobs = 64;
    const fall = 70.0;
    for (var i = 0; i < blobs; i++) {
      // Each blob is thrown once per cycle of its own length.
      final cycle = 0.9 + hash01(i, 61) * 0.8;
      final life = (t * 4 / cycle + hash01(i, 62)) % 1;
      final speed = (60 + hash01(i, 63) * 90) * strength;
      final angle = (hash01(i, 64) - 0.5) * 1.4;
      final time = life * cycle * 1.6;
      double ax(double s) => x + math.sin(angle) * speed * s;
      double ay(double s) => y - 3 - math.cos(angle) * speed * s + fall * s * s;
      final px = ax(time);
      final py = ay(time);
      if (py > y + 40) continue;
      final hot = life < 0.45;
      final size = i % 5 == 0 ? 3 : 2;
      // Every blob leaves a short trail: smoke behind bombs, sparks
      // behind the rest.
      for (var k = 1; k <= (size == 3 ? 5 : 2); k++) {
        final back = time - k * 0.035;
        if (back < 0) break;
        block(
          canvas,
          ax(back).floor(),
          ay(back).floor(),
          size == 3 ? 2 : 1,
          size == 3 ? 2 : 1,
          size == 3 ? const Color(0xFF3A2224) : const Color(0xFFFF8A24),
          0.6 * strength * (1 - k / 6),
          pixel,
        );
      }
      // A soft glow, then the blob with a bright core.
      block(
        canvas,
        px.floor() - 1,
        py.floor() - 1,
        size + 2,
        size + 2,
        const Color(0xFFFF5A1A),
        0.35 * strength,
        pixel,
      );
      block(
        canvas,
        px.floor(),
        py.floor(),
        size,
        size,
        hot ? const Color(0xFFFFB43A) : const Color(0xFFE0501A),
        (0.95 * strength).clamp(0.0, 1.0),
        pixel,
      );
      if (hot) {
        block(
          canvas,
          px.floor(),
          py.floor(),
          1,
          1,
          const Color(0xFFFFF4B0),
          strength,
          pixel,
        );
      }
    }
    // A fountain of lava over the vent, widest at its root.
    final jet = (34 * strength).round();
    for (var k = 0; k < jet; k++) {
      final share = k / math.max(1, jet);
      final wobble = (math.sin(frame.time * 18 + k * 0.4) * (1 + share * 2))
          .round();
      final w = (7 - share * 4).round();
      block(
        canvas,
        x - w ~/ 2 - 1 + wobble,
        y - 2 - k,
        w + 2,
        1,
        const Color(0xFFFF5A1A),
        0.4 * strength,
        pixel,
      );
      block(
        canvas,
        x - w ~/ 2 + wobble,
        y - 2 - k,
        w,
        1,
        share < 0.5 ? const Color(0xFFFFF0A0) : const Color(0xFFFFA02E),
        0.95 * strength,
        pixel,
      );
    }
    // Rivers of lava run down both flanks as the eruption goes on.
    for (final side in [-1, 1]) {
      final length = (t * 90).round();
      for (var k = 0; k < length; k++) {
        final rx = x + side * (2 + k * 0.9 + math.sin(k * 0.3 + side) * 2);
        final ry = y + 1 + k * 0.55;
        block(
          canvas,
          rx.floor() - 1,
          ry.floor(),
          5,
          2,
          const Color(0xFFFF5A1A),
          0.3 * strength,
          pixel,
        );
        block(
          canvas,
          rx.floor(),
          ry.floor(),
          3,
          1,
          k > length - 5 ? const Color(0xFFFFF0A0) : const Color(0xFFFF9A2A),
          0.9 * strength,
          pixel,
        );
      }
    }
  }

  /// A column of smoke boils up out of the crater, its lumps lit orange
  /// from below; while the volcano erupts a thicker, darker one rolls up
  /// faster over it.
  void _smoke(Canvas canvas, SkyFrame frame, int x, int y, double? eruption) {
    final pixel = frame.pixel;
    // The nearest volcano has the great column; the other awake one is
    // further off, and its smoke thinner.
    final frames = x == around(craters.first.$1, frame, wide: 160)
        ? _plumeFrames
        : _farPlumeFrames;
    final calm = frames[(frame.time * plumeRate).floor() % frames.length];
    blit(canvas, calm, x - calm.width ~/ 2, y + 2 - calm.height, pixel);
    if (eruption == null) return;
    final boil =
        _eruptionFrames[(frame.time * plumeRate * 2).floor() %
            _eruptionFrames.length];
    blitFaded(
      canvas,
      boil,
      x - boil.width ~/ 2,
      y + 2 - boil.height,
      pixel,
      eruptionStrength(eruption),
    );
  }

  /// The crater breathes: its glow swells and fades.
  void _craterGlow(Canvas canvas, SkyFrame frame, int x, int y) {
    final pulse = 0.5 + 0.5 * math.sin(frame.time * 1.7);
    final pixel = frame.pixel;
    for (var ring = 0; ring < 4; ring++) {
      final half = 5 + ring * 4;
      block(
        canvas,
        x - half,
        y - 1 - ring * 2,
        half * 2 + 1,
        2 + ring * 2,
        const Color(0xFFFF8A2A),
        (0.22 - ring * 0.045) * (0.6 + 0.4 * pulse),
        pixel,
      );
    }
  }

  /// Embers rise from the lava far below and fade; ash drifts down.
  void _embers(Canvas canvas, SkyFrame frame) {
    final width = frame.width;
    final height = frame.height;
    final pixel = frame.pixel;
    final count = (width * height / 3000).round();
    final span = height + 8;
    for (var i = 0; i < count; i++) {
      final ash = i % 3 == 0;
      final speed = ash ? 6 + hash01(i, 41) * 6 : 14 + hash01(i, 41) * 16;
      final drift = frame.time * speed + frame.climb * (ash ? 0.3 : 0.15);
      final y = ash
          ? (hash01(i, 42) * span + drift) % span - 4
          : span - (hash01(i, 42) * span + drift) % span - 4;
      final sway =
          math.sin(frame.time * (0.7 + hash01(i, 43)) + i) *
          (2 + hash01(i, 44) * 4);
      final x = (hash01(i, 45) * width + sway) % width;
      final life = (y / height).clamp(0.0, 1.0);
      if (ash) {
        block(
          canvas,
          x.floor(),
          y.floor(),
          1,
          1,
          const Color(0xFF8A7A78),
          0.6,
          pixel,
        );
      } else {
        block(
          canvas,
          x.floor(),
          y.floor(),
          1,
          1,
          i % 2 == 0 ? const Color(0xFFFFC24A) : const Color(0xFFFF7A24),
          0.25 + 0.75 * life,
          pixel,
        );
      }
    }
  }
}
