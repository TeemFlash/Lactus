import 'dart:math' as math;
import 'dart:ui';

import '../../game_core/worlds.dart';
import 'myth_skies.dart';
import 'noise.dart';
import 'world_skies.dart';

// What moves in the World of Fitness. Columns are those of the pictures that
// `tool/scenes/` makes of its places, rows those less 100.

const _candy = [0xFFFFDC4C, 0xFFFF6AA8, 0xFF3CD4C8, 0xFFFFFFFF, 0xFF9C64E8];

/// The Iron Hall: light on steel, chalk in the air under the giant, and balls
/// that hop about the floor.
class GymSky extends RealmSky {
  GymSky() : super(Realm.gym, RealmSky.deep);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name != 'land') return;
    gleam(canvas, frame, name, const [
      (74, 208),
      (190, 226),
      (393, 383),
      (425, 378),
      (463, 374),
      (503, 320),
      (567, 326),
      (1018, 350),
    ]);
    for (var k = 0; k < 12; k++) {
      final life = (frame.time * 0.12 + k / 12) % 1;
      final side = k.isEven ? 100 : 172;
      block(
        canvas,
        around(side + math.sin(life * 7 + k) * 7, frame),
        rowOf(name, 242 + (life * 90).round(), frame),
        life < 0.5 ? 2 : 1,
        life < 0.5 ? 2 : 1,
        const Color(0xFFFFFFFF),
        0.8 * (1 - life),
        frame.pixel,
      );
    }
    _hop(canvas, frame, this, 350, 478, 22, 0xFFFFDC4C, 0xFFE0A01C);
    _hop(canvas, frame, this, 800, 486, 28, 0xFF3CD4C8, 0xFF148C90);
  }
}

/// A ball that hops on the spot, flat as it touches the floor.
void _hop(
  Canvas canvas,
  SkyFrame frame,
  MythSky sky,
  int x,
  int floor,
  int high,
  int light,
  int dark,
) {
  final t = (frame.time * 0.9 + x * 0.37) % 1;
  final up = (4 * t * (1 - t) * high).round();
  final flat = up < 2;
  final wide = flat ? 9 : 7;
  final tall = flat ? 5 : 7;
  final left = sky.around(x - wide ~/ 2, frame);
  final foot = sky.rowOf('land', floor, frame);
  void part(int dx, int dy, int w, int h, int color, [double opacity = 1]) =>
      sky.block(
        canvas,
        left + dx,
        foot - up - tall + dy,
        w,
        h,
        Color(color),
        opacity,
        frame.pixel,
      );
  sky.block(
    canvas,
    left,
    foot - 1,
    wide,
    2,
    const Color(0xFF1E1236),
    0.4 - up / high * 0.25,
    frame.pixel,
  );
  part(1, 0, wide - 2, tall, light);
  part(0, 1, wide, tall - 2, light);
  part(1, tall - 1, wide - 2, 1, dark);
  part(wide - 1, 1, 1, tall - 2, dark);
  part(2, 1, 2, 1, 0xFFFFFFFF);
}

/// The Running Track: runners on their lanes, flying streamers.
class TrackSky extends RealmSky {
  TrackSky() : super(Realm.track, RealmSky.deep);

  static const _runner = [
    ['..bb..', '..ss..', '.aaas.', 's.aa..', '..cc..', '.c..c.', 's....s'],
    ['..bb..', '..ss..', '..aa..', '.saas.', '..cc..', '..cc..', '..ss..'],
  ];

  static const _suits = [0xFF9C64E8, 0xFF2858BC, 0xFFFFDC4C, 0xFF148C90];

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(canvas, frame, count: 16, fall: 9, sway: 20, colors: _candy);
      return;
    }
    for (var k = 0; k < 4; k++) {
      // Each keeps to a lane, the nearest of them fastest.
      final lane = const [401, 407, 415, 425][k];
      letters(
        canvas,
        _runner[(frame.time * 7 + k).floor() % 2],
        {
          'b': 0xFFFFFFFF,
          's': k.isEven ? 0xFF8C5034 : 0xFFE8A070,
          'a': _suits[k],
          'c': 0xFF28243C,
        },
        around(k * 270 + 190 + frame.time * (9 + k * 3), frame),
        rowOf(name, lane - 7, frame),
        frame,
      );
    }
  }
}

/// The Trampoline Park: lights that go on and off, balls that hop, glitter.
class BounceSky extends RealmSky {
  BounceSky() : super(Realm.bounce, RealmSky.deep);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(canvas, frame, count: 26, fall: 7, sway: 12, colors: _candy);
      return;
    }
    _hop(canvas, frame, this, 214, 452, 46, 0xFFFF6AA8, 0xFFC02C6C);
    _hop(canvas, frame, this, 492, 462, 36, 0xFFFFDC4C, 0xFFE0A01C);
    _hop(canvas, frame, this, 690, 456, 54, 0xFFA4E04C, 0xFF5C9C20);
    _hop(canvas, frame, this, 895, 470, 32, 0xFFFF8C3C, 0xFFC05820);
  }
}

/// The Great Pool: bubbles that rise, light on the tiles.
class PoolSky extends RealmSky {
  PoolSky() : super(Realm.pool, RealmSky.deep);

  /// Where air comes up: swimmers and the foot of the slide.
  static const _breath = [
    (283, 292),
    (446, 352),
    (490, 294),
    (680, 366),
    (880, 280),
  ];

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 26,
        fall: -16,
        sway: 6,
        colors: const [0xFFFFFFFF, 0xFFC8FAFF],
      );
      return;
    }
    for (final (x, y) in _breath) {
      for (var k = 0; k < 6; k++) {
        final life = (frame.time * 0.22 + k / 6 + x * 0.13) % 1;
        final size = 2 + (life * 3).floor();
        final left = around(x + math.sin(life * 12 + k) * 5, frame);
        final top = rowOf(name, (y - life * 150).round(), frame);
        block(
          canvas,
          left,
          top,
          size,
          size,
          const Color(0xFFE8FFFF),
          0.75 * (1 - life),
          frame.pixel,
        );
      }
    }
    ripples(
      canvas,
      frame,
      name,
      from: 0,
      to: 1080,
      top: 425,
      bottom: 500,
      count: 60,
      color: 0xFFFFFFFF,
    );
  }
}

/// The Champions' Wall: confetti without end, and light on the cup.
class SummitSky extends RealmSky {
  SummitSky() : super(Realm.summit, RealmSky.deep);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 54,
        fall: 20,
        sway: 14,
        colors: const [
          0xFFF0407C,
          0xFF1CA8A4,
          0xFFFFFFFF,
          0xFF6A40C0,
          0xFF4C8CF4,
        ],
      );
      return;
    }
    gleam(canvas, frame, name, const [
      (112, 218),
      (160, 212),
      (135, 292),
      (84, 262),
      (186, 262),
      (862, 306),
    ]);
    // Streamers shoot up beside the cup.
    final shot = MythSky.trip(frame.time, every: 5, time: 2.2, first: 0.6);
    if (shot == null) return;
    for (var k = 0; k < 44; k++) {
      final side = k.isEven ? 1 : -1;
      final push = 0.5 + hash01(k, shot.trip, 5);
      final t = shot.along;
      block(
        canvas,
        around(135 + side * (52 - t * 60 * push), frame),
        rowOf(name, (414 - (t * 2 - t * t * 1.3) * 190 * push).round(), frame),
        k % 3 == 0 ? 3 : 2,
        2,
        Color(_candy[k % _candy.length]),
        1 - t * t,
        frame.pixel,
      );
    }
  }
}
