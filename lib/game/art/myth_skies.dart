import 'dart:math' as math;
import 'dart:ui';

import '../../game_core/worlds.dart';
import 'noise.dart';
import 'world_skies.dart';

/// The pictures of the worlds of myth, made by `tool/pixel_myths.py` from the
/// owner's picture: one pixel of theirs is one art pixel.
class MythArt {
  MythArt._(this._images);

  final Map<String, Image> _images;

  static final _names = [for (final world in _layersOf) ...world, ..._sprites];

  static const _layersOf = [
    ['olympus_sky', 'olympus_land', 'olympus_near'],
    ['asgard_sky', 'asgard_far', 'asgard_land', 'asgard_mist', 'asgard_near'],
    ['helheim_sky', 'helheim_land', 'helheim_near'],
    ['niflheim_sky', 'niflheim_land', 'niflheim_near'],
    ['muspelheim_sky', 'muspelheim_land', 'muspelheim_near'],
    ['atlantis_sky', 'atlantis_far', 'atlantis_near'],
    ['underworld_sky', 'underworld_land', 'underworld_near'],
    ['sands_sky', 'sands_far', 'sands_land', 'sands_near'],
    ['tengri_sky', 'tengri_far', 'tengri_near'],
    ['spirits_sky', 'spirits_far', 'spirits_land', 'spirits_near'],
    ['sun_sky', 'sun_far', 'sun_near'],
  ];

  static const _sprites = [
    'cloud',
    'whale',
    'horse',
    'eagle',
    'soul',
    'lantern',
    'bough_left',
    'bough_right',
    'wheel',
    'ferry',
    'boat_1',
    'boat_2',
    'boat_3',
  ];

  static Future<MythArt> load(Future<Image> Function(String) load) async {
    final images = await Future.wait([
      for (final name in _names) load('assets/worlds/myth/$name.png'),
    ]);
    return MythArt._(Map.fromIterables(_names, images));
  }

  Image operator [](String name) => _images[name]!;

  void dispose() {
    for (final image in _images.values) {
      image.dispose();
    }
  }
}

/// The backdrop of one of the worlds of myth: a sky, a few layers that sink
/// away as the ball climbs, and what moves among them.
abstract class MythSky extends WorldSky {
  MythSky(this.world, this.parallax);

  /// The sky of [world]; null for a world that is none of myth.
  static MythSky? of(WorldId world) => switch (world) {
    WorldId.olympus => OlympusSky(),
    WorldId.asgard => AsgardSky(),
    WorldId.atlantis => AtlantisSky(),
    WorldId.underworld => UnderworldSky(),
    WorldId.sands => SandsSky(),
    WorldId.tengri => TengriSky(),
    WorldId.spirits => SpiritsSky(),
    WorldId.sun => SunSky(),
    _ => null,
  };

  /// The sky of a [realm] on the way up the world tree.
  static MythSky ofRealm(Realm realm) => switch (realm) {
    Realm.helheim => HelheimSky(),
    Realm.niflheim => NiflheimSky(),
    Realm.muspelheim => MuspelheimSky(),
    Realm.asgard => AsgardSky(),
  };

  final WorldId world;

  /// What the names of its pictures begin with.
  String get pictures => world.name;

  /// The layers, the farthest first, and how fast each sinks away.
  final Map<String, double> parallax;

  /// The size the pictures are painted for.
  static const pictureWidth = 270;
  static const pictureHeight = 540;

  /// Art pixels once round the world, when its layers go all the way round
  /// the player; null when there is only the view ahead.
  int? get ring => null;

  /// Null until the pictures have loaded.
  MythArt? art;

  final _paint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  @override
  void build(int width, int height) {}

  @override
  void draw(Canvas canvas, SkyFrame frame) {
    if (art == null) return;
    final sky = art!['${pictures}_sky'];
    final wide = math.max(frame.width, pictureWidth);
    // Below the picture its last row goes on; the land covers it.
    if (ring == null) {
      _stretch(canvas, sky, pictureHeight - 1, wide, frame);
      _across(canvas, sky, 0, frame);
    } else {
      // The sun stands on the horizon, so this sky is laid on the land; on
      // a tall screen its first row goes on above.
      final top = frame.height - sky.height;
      for (var y = 0; y < top; y++) {
        _across(canvas, sky, y, frame, rows: 1);
      }
      _across(canvas, sky, top, frame);
    }
    behind(canvas, frame);
    for (final name in parallax.keys) {
      final image = art!['${pictures}_$name'];
      final y = rowOf(name, pictureHeight - image.height, frame);
      if (y < frame.height) {
        _across(canvas, image, y, frame, drift: drift(name, frame));
      }
      among(canvas, frame, name);
    }
  }

  /// Draws a layer from row [y] down; one that goes all the way round is
  /// turned, and joined to its own beginning.
  void _across(
    Canvas canvas,
    Image image,
    int y,
    SkyFrame frame, {
    int? rows,
    double drift = 0,
  }) {
    var x = ring == null ? 0 : -((frame.turn + drift).round() % image.width);
    do {
      part(canvas, image, 0, 0, image.width, rows ?? image.height, x, y, frame);
      x += image.width;
    } while (ring != null && x < frame.width);
  }

  /// Where column [x] of the ring is on the screen now; something up to
  /// [wide] across that starts there is seen coming in on the left.
  int around(num x, SkyFrame frame, {int wide = 80}) =>
      ((x - frame.turn.round() + wide) % ring!).round() - wide;

  void _stretch(Canvas canvas, Image image, int row, int wide, SkyFrame frame) {
    if (frame.height <= pictureHeight) return;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, row.toDouble(), image.width.toDouble(), 1),
      Rect.fromLTRB(
        0,
        row * frame.pixel,
        wide * frame.pixel,
        frame.height * frame.pixel,
      ),
      _paint,
    );
  }

  /// Draws the part of [image] at ([sx], [sy]), [w] by [h], at art pixel
  /// ([x], [y]).
  void part(
    Canvas canvas,
    Image image,
    int sx,
    int sy,
    int w,
    int h,
    int x,
    int y,
    SkyFrame frame, {
    double opacity = 1,
  }) => canvas.drawImageRect(
    image,
    Rect.fromLTWH(sx.toDouble(), sy.toDouble(), w.toDouble(), h.toDouble()),
    Rect.fromLTWH(
      x * frame.pixel,
      y * frame.pixel,
      w * frame.pixel,
      h * frame.pixel,
    ),
    _paint..color = Color.fromRGBO(0, 0, 0, opacity),
  );

  /// Frame [column] of a sheet of [columns] by [rows].
  void still(
    Canvas canvas,
    String name,
    int x,
    int y,
    SkyFrame frame, {
    int column = 0,
    int row = 0,
    int columns = 1,
    int rows = 1,
  }) {
    final image = art![name];
    final w = image.width ~/ columns;
    final h = image.height ~/ rows;
    if (x >= frame.width || x + w <= 0 || y >= frame.height || y + h <= 0) {
      return;
    }
    part(canvas, image, column * w, row * h, w, h, x, y, frame);
  }

  /// How far layer [name] has moved to the left by itself, on a ring.
  double drift(String name, SkyFrame frame) => 0;

  /// Where row [y] of the picture is now on layer [name]. A world that goes
  /// all the way round never sinks out of sight, however high the ball is.
  int rowOf(String name, int y, SkyFrame frame) {
    final climb = ring == null
        ? frame.climb
        : 900 * (1 - math.exp(-frame.climb / 900));
    return frame.height - pictureHeight + y + (climb * parallax[name]!).floor();
  }

  /// What moves in the sky, behind every layer.
  void behind(Canvas canvas, SkyFrame frame) {}

  /// What moves just in front of layer [name].
  void among(Canvas canvas, SkyFrame frame, String name) {}

  /// A small star of light at art pixel ([x], [y]), seen while [shine] is
  /// near 1.
  void glint(Canvas canvas, int x, int y, double shine, SkyFrame frame) {
    if (shine < 0.55) return;
    const light = Color(0xFFFFF6D0);
    final arm = shine > 0.85 ? 2 : 1;
    final long = arm * 2 + 1;
    final opacity = shine * 0.8;
    block(canvas, x - arm, y, long, 1, light, opacity, frame.pixel);
    block(canvas, x, y - arm, 1, long, light, opacity, frame.pixel);
  }

  /// Draws [rows] of letters as pixels of [colors]; a space is left out.
  void letters(
    Canvas canvas,
    List<String> rows,
    Map<String, int> colors,
    int x,
    int y,
    SkyFrame frame, {
    bool flip = false,
  }) {
    for (var j = 0; j < rows.length; j++) {
      final row = rows[j];
      for (var i = 0; i < row.length; i++) {
        final color = colors[row[flip ? row.length - 1 - i : i]];
        if (color == null) continue;
        block(canvas, x + i, y + j, 1, 1, Color(color), 1, frame.pixel);
      }
    }
  }

  /// A trip across the screen every [every] seconds that takes [time]: how
  /// far along it is, 0 to 1, and which one it is; null between trips.
  static ({double along, int trip})? trip(
    double now, {
    required double every,
    required double time,
    double first = 0,
  }) {
    final t = now - first;
    if (t < 0) return null;
    final trip = (t / every).floor();
    final into = t - trip * every;
    return into > time ? null : (along: into / time, trip: trip);
  }
}

/// A bird far off, four beats of its wings.
const _bird = [
  ['a       a', 'ba     ab', ' bb   bb ', '  bbbbb  ', '    b    '],
  ['         ', 'aa     aa', 'bbbb bbbb', '  bbbbb  ', '    b    '],
  ['         ', '         ', ' abb bba ', 'bbbbbbbbb', 'a   b   a'],
  ['         ', 'aa     aa', 'bbbb bbbb', '  bbbbb  ', '    b    '],
];

// ── Olympus ───────────────────────────────────────────────────────────────

/// The mountain of the gods above the clouds: golden temples all the way
/// round, the evening sun, a storm in the dark clouds and Pegasus.
class OlympusSky extends MythSky {
  OlympusSky() : super(WorldId.olympus, const {'land': 0.05, 'near': 0.12});

  @override
  int get ring => 1080;

  /// The clouds in front go by slowly.
  @override
  double drift(String name, SkyFrame frame) =>
      name == 'near' ? frame.time * 1.5 : 0;

  /// The dark clouds: their column and row in the picture.
  static const _storms = [(205, 190), (966, 185), (648, 200), (864, 185)];

  /// The fires and golden statues of the mountain and of the terraces.
  static const _gold = [
    (36, 266),
    (52, 262),
    (107, 390),
    (110, 400),
    (163, 391),
    (188, 448),
    (218, 390),
    (241, 442),
    (761, 390),
    (866, 446),
    (894, 470),
  ];

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    _lightning(canvas, frame);
    _eagles(canvas, frame);
    _pegasus(canvas, frame);
  }

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'land') _glints(canvas, frame);
  }

  /// The eagles of Zeus wheel by the sun and on the far side of the sky.
  void _eagles(Canvas canvas, SkyFrame frame) {
    for (var bird = 0; bird < 4; bird++) {
      final t = frame.time * 0.35 + bird * 1.9;
      letters(
        canvas,
        _bird[bird.isOdd ? 1 : (frame.time * 4 + bird).floor() % 4],
        const {'a': 0xFF6A4A2C, 'b': 0xFF3A281C},
        around((bird < 2 ? 205 : 690) + math.cos(t) * (30 + bird * 9), frame),
        frame.height - 440 + (math.sin(t) * (10 + bird * 4)).round(),
        frame,
      );
    }
  }

  /// Pegasus and another like him fly all the way round the mountain.
  void _pegasus(Canvas canvas, SkyFrame frame) {
    for (var horse = 0; horse < 2; horse++) {
      final beat = (frame.time * 9).floor() % 8;
      still(
        canvas,
        'horse',
        around(frame.time * 26 + horse * ring / 2 - 120, frame, wide: 90),
        frame.height -
            (horse == 0 ? 330 : 385) +
            (math.sin(frame.time * 1.6 + horse) * 7).round(),
        frame,
        columns: 4,
        rows: 2,
        column: beat % 4,
        row: beat ~/ 4,
      );
    }
  }

  /// A bolt out of one of the dark clouds; it flashes twice.
  void _lightning(Canvas canvas, SkyFrame frame) {
    final bolt = MythSky.trip(frame.time, every: 5, time: 0.6, first: 2);
    if (bolt == null) return;
    final flash = bolt.along < 0.35 || bolt.along > 0.55 ? 1 - bolt.along : 0.0;
    if (flash == 0) return;
    // The storm that is in sight strikes, if there is one.
    var (column, row) = _storms[bolt.trip % _storms.length];
    for (final storm in _storms) {
      final x = around(storm.$1, frame);
      if (x > 20 && x < frame.width - 20) (column, row) = storm;
    }
    var x = around(column, frame).toDouble();
    final top = frame.height - MythSky.pictureHeight + row;
    for (var ring = 3; ring > 0; ring--) {
      block(
        canvas,
        x.round() - ring * 13,
        top - ring * 5,
        ring * 26,
        ring * 10,
        const Color(0xFFFFF0C8),
        0.09 * flash,
        frame.pixel,
      );
    }
    for (var down = 0; down < 96; down += 3) {
      void spark(double at, int y, int wide, int color, double opacity) =>
          block(
            canvas,
            at.round(),
            y,
            wide,
            3,
            Color(color),
            opacity * flash,
            frame.pixel,
          );
      spark(x - 1, top + down, 4, 0xFFFFC860, 0.5);
      spark(x, top + down, 2, 0xFFFFFCEC, 1);
      final fork = down - 24 - hash01(bolt.trip, 9) * 24;
      if (fork > 0 && fork < 30) {
        spark(x - fork * 0.9, top + down, 2, 0xFFFFE8B0, 0.8);
      }
      x += (hash01(bolt.trip, down, 73) - 0.5) * 8;
    }
  }

  /// The low sun catches on gold.
  void _glints(Canvas canvas, SkyFrame frame) {
    for (final (i, (column, row)) in _gold.indexed) {
      glint(
        canvas,
        around(column, frame),
        rowOf('land', row, frame),
        math.sin(frame.time * (0.9 + hash01(i, 31)) + i * 2.3),
        frame,
      );
    }
  }
}

// ── Asgard ────────────────────────────────────────────────────────────────

/// The golden city of the gods above the mist, under the rainbow bridge;
/// all the way round, the hall of the slain and the world tree.
class AsgardSky extends MythSky {
  AsgardSky()
    : super(WorldId.asgard, const {
        'far': 0.03,
        'land': 0.06,
        'mist': 0.09,
        'near': 0.12,
      });

  @override
  int get ring => 1080;

  /// The mist goes by slowly.
  @override
  double drift(String name, SkyFrame frame) =>
      name == 'mist' ? frame.time * 2 : 0;

  /// The column of the world tree.
  static const _tree = 675;

  /// Waterfalls: a column, the first row and the last, and how wide.
  static const _falls = [
    (178, 394, 484, 4),
    (189, 362, 412, 3),
    (252, 424, 490, 2),
    (248, 201, 230, 2),
    (42, 298, 324, 2),
    (922, 409, 480, 4),
    (933, 378, 428, 3),
    (538, 401, 470, 4),
    (528, 370, 420, 3),
  ];

  /// Where the low sun catches on gold: spires, domes and the hall's roof.
  static const _gold = [
    (157, 74),
    (163, 142),
    (216, 137),
    (18, 224),
    (248, 256),
    (111, 294),
    (158, 380),
    (170, 398),
    (92, 199),
    (114, 280),
    (420, 280),
    (455, 292),
    (860, 268),
  ];

  static const _squirrel = [
    [
      '..rr...',
      '.krrr..',
      '.crr.rr',
      '..rcrRr',
      '..rcr.R',
      '.rrr.RR',
      '..r.RR.',
    ],
    [
      '..rr...',
      '.krrr..',
      '.crr...',
      '.rrcrrr',
      '..rcr.R',
      '..rr.RR',
      '.rr.RR.',
    ],
  ];
  static const _leaves = [0xFF7C9A3C, 0xFF4E7234, 0xFFB4B858, 0xFF35542C];

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name != 'land') return;
    _water(canvas, frame);
    _glints(canvas, frame);
    _worldTree(canvas, frame);
    _ravens(canvas, frame);
  }

  void _water(Canvas canvas, SkyFrame frame) {
    for (final (i, (column, top, bottom, wide)) in _falls.indexed) {
      final x = around(column, frame);
      if (x + wide < 0 || x >= frame.width) continue;
      for (var k = 0; k < (bottom - top) ~/ 6; k++) {
        final fall = (hash01(i, k, 5) + frame.time * 0.55) % 1;
        block(
          canvas,
          x + (hash01(i, k, 6) * wide).floor(),
          rowOf('land', top + (fall * (bottom - top - 6)).round(), frame),
          1,
          3 + (hash01(i, k, 7) * 4).floor(),
          Color(k.isEven ? 0xFFFFFFFF : 0xFFD4E4F0),
          0.7 * math.sin(fall * math.pi),
          frame.pixel,
        );
      }
      // Spray where it goes into the mist.
      for (var k = 0; k < 5; k++) {
        final life = (frame.time * 0.4 + k / 5) % 1;
        block(
          canvas,
          x + ((hash01(i, k, 8) - 0.3) * wide * 2 + life * 3).round(),
          rowOf('land', bottom - (life * 9).round(), frame),
          2,
          2,
          const Color(0xFFF2F4F6),
          0.4 * (1 - life),
          frame.pixel,
        );
      }
    }
  }

  void _glints(Canvas canvas, SkyFrame frame) {
    for (final (i, (column, row)) in _gold.indexed) {
      glint(
        canvas,
        around(column, frame),
        rowOf('land', row, frame),
        math.sin(frame.time * (0.8 + hash01(i, 31)) + i * 2.3),
        frame,
      );
    }
  }

  /// Ratatoskr runs up and down the trunk with gossip, and leaves come off.
  void _worldTree(Canvas canvas, SkyFrame frame) {
    final run = (frame.time * 0.05) % 1;
    final up = run < 0.5;
    letters(
      canvas,
      _squirrel[(frame.time * 8).floor() % 2],
      const {
        'r': 0xFFD0642C,
        'R': 0xFF8E3A1C,
        'c': 0xFFFFE0B8,
        'k': 0xFF1C100C,
      },
      around(_tree + 3 + (math.sin(run * 40) * 3).round(), frame),
      rowOf('land', 460 - ((up ? run : 1 - run) * 300).round(), frame),
      frame,
      flip: !up,
    );
    for (var k = 0; k < 18; k++) {
      final life = (frame.time * 0.07 + hash01(k, 61)) % 1;
      block(
        canvas,
        around(
          _tree -
              110 +
              hash01(k, 62) * 200 +
              life * 60 +
              math.sin(life * 14 + k) * 6,
          frame,
        ),
        rowOf('land', 210 + (life * 240).round(), frame),
        k.isEven ? 2 : 1,
        1,
        Color(_leaves[k % 4]),
        life < 0.9 ? 1 : 0,
        frame.pixel,
      );
    }
  }

  /// Huginn and Muninn: a pair over the city, seen again by the tree.
  void _ravens(Canvas canvas, SkyFrame frame) {
    for (var bird = 0; bird < 4; bird++) {
      final t = frame.time * 0.34 + bird * 2.6;
      letters(
        canvas,
        _bird[(frame.time * 6 + bird * 2).floor() % 4],
        const {'a': 0xFF3E4258, 'b': 0xFF14141E},
        around((bird < 2 ? 190 : 560) + math.sin(t) * 62, frame),
        frame.height - 420 + bird % 2 * 26 + (math.sin(t * 2.3) * 12).round(),
        frame,
      );
    }
  }
}

// ── the realms below Asgard ───────────────────────────────────────────────

/// One of the realms on the way up the world tree, whose trunk stands in all
/// of them. The pictures are made by `tool/pixel_realms.py`.
abstract class RealmSky extends MythSky {
  RealmSky(this.realm)
    : super(WorldId.asgard, const {'land': 0.05, 'near': 0.1});

  final Realm realm;

  @override
  String get pictures => realm.name;

  /// Smaller than Asgard: once round is half as far.
  @override
  int get ring => 540;

  @override
  double drift(String name, SkyFrame frame) =>
      name == 'near' ? frame.time * 2 : 0;

  /// Specks that drift over the whole screen: [count] of them, [fall] art
  /// pixels a second downwards.
  void specks(
    Canvas canvas,
    SkyFrame frame, {
    required int count,
    required double fall,
    required double sway,
    required List<int> colors,
  }) {
    for (var k = 0; k < count; k++) {
      final near = hash01(k, 71);
      final high = frame.height + 12;
      final y = hash01(k, 72) * high + frame.time * fall * (0.5 + near);
      final x =
          hash01(k, 73) * frame.width +
          math.sin(frame.time * (0.5 + near) + k) * sway -
          frame.turn * near;
      block(
        canvas,
        (x % frame.width).floor(),
        (y % high).floor() - 6,
        near > 0.7 ? 2 : 1,
        near > 0.7 ? 2 : 1,
        Color(colors[k % colors.length]),
        0.45 + near * 0.5,
        frame.pixel,
      );
    }
  }
}

/// Helheim, under the roots of the tree: a green gloom, the hall of Hel, the
/// bridge over the river Gjoll, and the dead who drift by.
class HelheimSky extends RealmSky {
  HelheimSky() : super(Realm.helheim);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name != 'land') return;
    for (var k = 0; k < 9; k++) {
      final life = (frame.time * 0.03 + k / 9) % 1;
      still(
        canvas,
        'soul',
        around(
          hash01(k, 42) * ring + math.sin(frame.time * 0.7 + k) * 10,
          frame,
          wide: 30,
        ),
        rowOf('land', 470 - (life * 420).round(), frame),
        frame,
        column: (frame.time * 6 + k).floor() % 4,
        columns: 4,
      );
    }
    // Will-o'-the-wisps over the mist.
    for (var k = 0; k < 26; k++) {
      final glow = math.sin(frame.time * (0.6 + hash01(k, 45)) + k * 2.1);
      if (glow < 0) continue;
      block(
        canvas,
        around(
          hash01(k, 43) * ring + math.sin(frame.time * 0.3 + k) * 12,
          frame,
        ),
        rowOf('land', 330 + (hash01(k, 44) * 170).round(), frame),
        glow > 0.8 ? 2 : 1,
        glow > 0.8 ? 2 : 1,
        const Color(0xFFC8FFB0),
        glow * 0.8,
        frame.pixel,
      );
    }
  }
}

/// Niflheim, all ice and mist. Snow falls, and in the mist by the root the
/// eyes of the dragon Nidhogg open now and then.
class NiflheimSky extends RealmSky {
  NiflheimSky() : super(Realm.niflheim);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 90,
        fall: 26,
        sway: 9,
        colors: const [0xFFFFFFFF, 0xFFDDF2FF],
      );
      return;
    }
    final look = MythSky.trip(frame.time, every: 9, time: 3.4, first: 1.5);
    if (look == null) return;
    // They open, look about, blink and close.
    final open = math.min(1.0, math.sin(look.along * math.pi) * 3);
    final lid = look.along > 0.5 && look.along < 0.54 ? 0.0 : open;
    final high = (lid * 5).round();
    if (high == 0) return;
    final x = around(150, frame);
    final y = rowOf('land', 372, frame);
    final glance = (math.sin(look.along * 9) * 2).round();
    for (final side in const [0, 19]) {
      block(
        canvas,
        x + side - 1,
        y - high ~/ 2 - 1,
        9,
        high + 2,
        const Color(0xFF0E2C50),
        0.55,
        frame.pixel,
      );
      block(
        canvas,
        x + side,
        y - high ~/ 2,
        7,
        high,
        const Color(0xFFFF7A3C),
        1,
        frame.pixel,
      );
      block(
        canvas,
        x + side + 3 + glance,
        y - high ~/ 2,
        1,
        high,
        const Color(0xFF2A0A10),
        1,
        frame.pixel,
      );
    }
  }
}

/// Muspelheim, all fire: a volcano, a sea of melt, and Surt with his burning
/// sword.
class MuspelheimSky extends RealmSky {
  MuspelheimSky() : super(Realm.muspelheim);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 60,
        fall: -34,
        sway: 7,
        colors: const [0xFFFFC040, 0xFFFF7A24, 0xFFFFEFA0],
      );
      return;
    }
    // Smoke and sparks out of the crater.
    for (var k = 0; k < 16; k++) {
      final life = (frame.time * 0.11 + k / 16) % 1;
      final size = 5 + (life * 16).floor();
      block(
        canvas,
        around(84 + life * 46 + math.sin(life * 7 + k) * 7 - size / 2, frame),
        rowOf('land', 170 - (life * 130).round(), frame),
        size,
        size * 2 ~/ 3,
        Color(life < 0.14 ? 0xFFFF9A3C : 0xFF2A1216),
        (life < 0.14 ? 0.7 : 0.4) * (1 - life),
        frame.pixel,
      );
    }
    for (var k = 0; k < 14; k++) {
      final life = (frame.time * 0.5 + hash01(k, 55)) % 1;
      final aside = (hash01(k, 56) - 0.5) * 80;
      block(
        canvas,
        around(84 + aside * life, frame),
        rowOf('land', (172 - 90 * life + 130 * life * life).round(), frame),
        2,
        2,
        const Color(0xFFFFD060),
        1 - life,
        frame.pixel,
      );
    }
    // Bubbles burst in the melt.
    for (var k = 0; k < 12; k++) {
      final life = (frame.time * 0.35 + hash01(k, 57)) % 1;
      if (life > 0.5) continue;
      final size = 2 + (life * 8).floor();
      block(
        canvas,
        around(hash01(k, 58) * ring, frame),
        rowOf('land', 350 + (hash01(k, 59) * 90).round() - size, frame),
        size,
        size,
        Color(life > 0.4 ? 0xFFFFF2B0 : 0xFFFF8A2C),
        0.8,
        frame.pixel,
      );
    }
  }
}

// ── Atlantis ──────────────────────────────────────────────────────────────

/// The sunken city: shafts of light, the silver temple of Poseidon inside
/// three rings of wall, the god with his trident, shoals and a whale.
class AtlantisSky extends MythSky {
  AtlantisSky() : super(WorldId.atlantis, const {'far': 0.05, 'near': 0.12});

  static const _fish = [
    ['y   yyyy  ', 'yy yywyoo ', ' yyyyyyyky', 'yy ooyyoo ', 'o   oooo  '],
    ['    yyyy  ', 'y  yywyoo ', 'yyyyyyyyky', 'y  ooyyoo ', '    oooo  '],
  ];
  static const _scales = [
    {'y': 0xFFFFC23C, 'w': 0xFFFFF4B4, 'o': 0xFFD8782A, 'k': 0xFF24182C},
    {'y': 0xFF9CDCF0, 'w': 0xFFFFFFFF, 'o': 0xFF4C9CC4, 'k': 0xFF102840},
    {'y': 0xFFF08870, 'w': 0xFFFFDCC0, 'o': 0xFFB0484C, 'k': 0xFF241428},
  ];

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    // Shafts of light sway down from the surface.
    for (var i = 0; i < 4; i++) {
      final lean = (i - 1.5) * 0.16 + math.sin(frame.time * 0.22 + i) * 0.06;
      final glow = 0.07 + 0.04 * math.sin(frame.time * 0.7 + i * 2.1);
      for (var y = 0; y < frame.height * 0.62; y += 6) {
        block(
          canvas,
          (frame.width * (0.42 + i * 0.07) + y * lean).round(),
          y,
          8 + i % 2 * 5 + y ~/ 24,
          6,
          const Color(0xFFD8FFF4),
          glow * (1 - y / (frame.height * 0.62)),
          frame.pixel,
        );
      }
    }
    final swim = MythSky.trip(frame.time, every: 40, time: 34);
    if (swim == null) return;
    final right = swim.trip.isOdd;
    // The first one is on the screen already as the ball arrives.
    final along = swim.trip == 0 ? 0.34 + swim.along * 0.66 : swim.along;
    final x = along * (frame.width + 115);
    still(
      canvas,
      'whale',
      (right ? x - 112 : frame.width - x).round(),
      (frame.height * 0.34 + math.sin(frame.time * 0.5) * 6).round(),
      frame,
      column: (frame.time * 2).floor() % 4,
      row: right ? 1 : 0,
      columns: 4,
      rows: 2,
    );
  }

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    final near = name == 'near';
    // Shoals, each fish on its own beat.
    for (var shoal = near ? 1 : 0; shoal < 4; shoal += 2) {
      final right = shoal.isEven;
      final span = frame.width + 80;
      final lead =
          (frame.time * (9 + shoal * 2) + hash01(shoal, 5) * span) % span;
      for (var k = 0; k < 7; k++) {
        final dx = hash01(shoal, k, 6) * 52;
        final dy =
            hash01(shoal, k, 7) * 28 + math.sin(frame.time * 2 + k) * 1.5;
        final x = right ? lead - dx - 14 : frame.width - lead + dx;
        letters(
          canvas,
          _fish[(frame.time * 5 + k).floor() % 2],
          _scales[shoal % 3],
          x.round(),
          (frame.height * (0.46 + shoal * 0.1) + dy).round(),
          frame,
          flip: !right,
        );
      }
    }
    if (!near) return;
    for (var k = 0; k < 26; k++) {
      final rise =
          (frame.time * (0.05 + hash01(k, 9) * 0.05) + hash01(k, 8)) % 1;
      final size = 1 + (hash01(k, 10) * 3).floor();
      final x = (hash01(k, 11) * frame.width + math.sin(rise * 20 + k) * 3)
          .round();
      final y = (frame.height * (1 - rise)).round();
      const pale = Color(0xFFCFFFF6);
      block(canvas, x, y, size, size, pale, 0.45, frame.pixel);
      block(canvas, x, y, 1, 1, const Color(0xFFFFFFFF), 0.9, frame.pixel);
    }
  }
}

// ── the Underworld ────────────────────────────────────────────────────────

/// The cavern of the dead: the palace of Hades over a black river, Cerberus
/// at its gate, Charon's boat, and souls that burn blue as they drift up.
class UnderworldSky extends MythSky {
  UnderworldSky()
    : super(WorldId.underworld, const {'land': 0.05, 'near': 0.1});

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'land') {
      for (var k = 0; k < 6; k++) {
        final life = (frame.time * 0.035 + k / 6) % 1;
        still(
          canvas,
          'soul',
          (frame.width * (0.08 + hash01(k, 42) * 0.8) +
                      math.sin(frame.time * 0.8 + k) * 9)
                  .round() -
              13,
          (frame.height * (0.9 - life * 0.98)).round(),
          frame,
          column: (frame.time * 6 + k).floor() % 4,
          columns: 4,
        );
      }
      return;
    }
    // Charon takes a shade across the river.
    final top = rowOf(name, 494, frame);
    final way = (frame.time * 0.022 + 0.2) % 1;
    still(
      canvas,
      'ferry',
      (way * (frame.width + 80)).round() - 75,
      top - 34 + (math.sin(frame.time * 1.4) * 1.2).round(),
      frame,
    );
    // Ripples run over the river.
    for (var k = 0; k < 22; k++) {
      final x =
          (hash01(k, 51) * frame.width + frame.time * (4 + k % 4)) %
          (frame.width + 14);
      block(
        canvas,
        x.round() - 14,
        top + 3 + (hash01(k, 52) * 42).floor(),
        5 + k % 8,
        1,
        const Color(0xFF9CC8D0),
        0.2 + 0.2 * math.sin(frame.time * 2 + k),
        frame.pixel,
      );
    }
  }
}

// ── the Sands of Ra ───────────────────────────────────────────────────────

/// Egypt on the Nile, from the owner's picture: pyramids behind a temple and
/// its town, sails on the river, and a market under the palms. It goes all
/// the way round: the sun sets to the right, and behind lie the desert and
/// the Sphinx.
class SandsSky extends MythSky {
  SandsSky()
    : super(WorldId.sands, const {'far': 0.03, 'land': 0.07, 'near': 0.12});

  @override
  int get ring => 1080;

  /// The far bank of the river: a column and the row where water begins.
  static const _bank = [
    (0, 384),
    (50, 372),
    (107, 368),
    (143, 354),
    (178, 343),
    (228, 327),
    (270, 316),
  ];

  /// The road past the market stalls.
  static const _road = [(184, 523), (217, 506), (240, 482), (263, 455)];

  /// The crest of the dune the caravan follows.
  static const _dune = [(420, 319), (600, 315), (720, 331), (850, 326)];

  static const _camel = [
    [
      '   w       ',
      '  www      ',
      '  wrw    k ',
      ' crrrc  ccc',
      'cccccccccc ',
      'ccccccccc  ',
      'ccdddcc    ',
      'c d  dc    ',
      'd c  c d   ',
      'd c  c d   ',
    ],
    [
      '   w       ',
      '  www      ',
      '  wrw    k ',
      ' crrrc  ccc',
      'cccccccccc ',
      'ccccccccc  ',
      'ccdddcc    ',
      ' cd  cd    ',
      ' cd  cd    ',
      ' dc  dc    ',
    ],
  ];

  static const _walker = [
    [' k ', ' k ', 'www', 'wwv', 'wwv', 'wwv', 'wwv', 'k  '],
    [' k ', ' k ', 'www', 'wwv', 'wwv', 'wwv', 'wwv', '  k'],
  ];
  static const _robes = [
    {'k': 0xFF3A2014, 'w': 0xFFF6ECD8, 'v': 0xFFC4AE90},
    {'k': 0xFF3A2014, 'w': 0xFFC4583A, 'v': 0xFF8A3426},
    {'k': 0xFF3A2014, 'w': 0xFFE8D6B4, 'v': 0xFFA88C68},
  ];

  static double _along(List<(int, int)> line, double x) {
    for (var i = 1; i < line.length; i++) {
      final (x0, y0) = line[i - 1];
      final (x1, y1) = line[i];
      if (x <= x1) return y0 + (y1 - y0) * (x - x0) / (x1 - x0);
    }
    return line.last.$2.toDouble();
  }

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    // Vultures wheel high over the desert.
    for (var bird = 0; bird < 3; bird++) {
      final t = frame.time * 0.3 + bird * 2.1;
      letters(
        canvas,
        _bird[bird == 1 ? 1 : (frame.time * 4 + bird).floor() % 4],
        const {'a': 0xFF5A4A40, 'b': 0xFF2E2622},
        around((bird == 1 ? 640 : 167) + math.cos(t) * (40 + bird * 14), frame),
        (frame.height * 0.3 + math.sin(t) * (12 + bird * 5)).round(),
        frame,
      );
    }
  }

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'land') {
      _flags(canvas, frame);
      _smoke(canvas, frame);
      _glitter(canvas, frame);
      _sail(canvas, frame, 'boat_1', from: 22, line: 393, deck: 38, speed: 3.4);
      _sail(
        canvas,
        frame,
        'boat_2',
        from: 132,
        line: 424,
        deck: 44,
        speed: 4.4,
      );
      _sail(canvas, frame, 'boat_3', from: 2, line: 430, deck: 51, speed: 4.4);
    }
    if (name == 'land') _caravan(canvas, frame);
    if (name == 'near') _walkers(canvas, frame);
  }

  /// Red pennants on the masts before the temple gate.
  void _flags(Canvas canvas, SkyFrame frame) {
    final foot = rowOf('land', 270, frame);
    for (final mast in const [53, 63, 86, 94]) {
      final x = around(mast, frame);
      block(canvas, x, foot - 9, 1, 9, const Color(0xFF4A2C1A), 1, frame.pixel);
      for (var i = 0; i < 5; i++) {
        block(
          canvas,
          x + 1 + i,
          foot -
              9 +
              (math.sin(frame.time * 5 - i * 0.6 + mast) * i * 0.16).round(),
          1,
          i < 4 ? 3 : 2,
          Color(i < 3 ? 0xFFE04A30 : 0xFFB8322A),
          1,
          frame.pixel,
        );
      }
    }
  }

  /// Smoke from the hearths of the town.
  void _smoke(Canvas canvas, SkyFrame frame) {
    for (final (x, y) in const [(161, 276), (201, 272)]) {
      for (var k = 0; k < 9; k++) {
        final life = (frame.time * 0.09 + k / 9) % 1;
        block(
          canvas,
          around(x + life * 13 + math.sin(life * 6 + k) * 2, frame),
          (rowOf('land', y, frame) - life * 40).round(),
          2 + (life * 4).floor(),
          2 + (life * 3).floor(),
          const Color(0xFF8E7C6C),
          0.45 * (1 - life),
          frame.pixel,
        );
      }
    }
  }

  /// The evening light on the ripples.
  void _glitter(Canvas canvas, SkyFrame frame) {
    for (var k = 0; k < 104; k++) {
      final x = hash01(k, 21) * 590 - 190;
      // The river goes on in a mirror image on both sides.
      final top = _along(_bank, x > 270 ? 540 - x : x.abs()) + 5;
      final y = top + hash01(k, 22) * (486 - top);
      final shine = math.sin(frame.time * (1 + hash01(k, 23)) + k * 1.9);
      if (shine < 0.1) continue;
      block(
        canvas,
        around(x + math.sin(frame.time * 0.5 + k) * 3, frame),
        rowOf('land', y.round(), frame),
        2 + ((y - 300) / 40 + hash01(k, 24) * 3).round(),
        1,
        Color(k % 3 == 0 ? 0xFFF4D9A4 : 0xFFA9C6C8),
        shine * 0.55,
        frame.pixel,
      );
    }
  }

  /// A boat that sails down the river and, once out of sight behind the reeds,
  /// comes round again. It starts at column
  /// [from], floats on row [line] and its picture reaches [deck] rows up.
  void _sail(
    Canvas canvas,
    SkyFrame frame,
    String name, {
    required int from,
    required int line,
    required int deck,
    required double speed,
  }) {
    final boat = art![name];
    const first = -200, last = 262;
    final way = (from - first + frame.time * speed) % (last - first);
    final shown = math.min(way, last - first - way) / 24;
    final opacity = shown.clamp(0.0, 1.0);
    final x = around(first + way, frame);
    final water = rowOf('land', line, frame);
    final bob = (math.sin(frame.time * 1.1 + from) * 0.8).round();
    // Its image in the water, broken up by the ripples.
    for (var row = 0; row < 22; row++) {
      final source = deck - 1 - row * 2;
      if (source < 0) break;
      part(
        canvas,
        boat,
        0,
        source,
        boat.width,
        1,
        x +
            (math.sin(frame.time * 2.4 + row * 1.1) * (0.6 + row * 0.07))
                .round(),
        water + row,
        frame,
        opacity: 0.42 * (1 - row / 22) * opacity,
      );
    }
    part(
      canvas,
      boat,
      0,
      0,
      boat.width,
      boat.height,
      x,
      water - deck + bob,
      frame,
      opacity: opacity,
    );
    // The wake behind it.
    for (var k = 0; k < 7; k++) {
      final back = k * 4 + (frame.time * 6) % 4;
      block(
        canvas,
        (x + 6 - back).round(),
        water + 1 + k ~/ 3 + (k.isEven ? 0 : 2),
        4,
        1,
        const Color(0xFFBCD0CC),
        0.5 * (1 - k / 7) * opacity,
        frame.pixel,
      );
    }
  }

  /// A caravan on the way home over the dunes.
  void _caravan(Canvas canvas, SkyFrame frame) {
    for (var k = 0; k < 4; k++) {
      final x = 820 - (frame.time * 2.2 + 150 - k * 17) % 380;
      final step = (frame.time * 2.4 + k * 0.7).floor() % 2;
      letters(
        canvas,
        _camel[step],
        {
          'c': 0xFF9A6638,
          'd': 0xFF5E3A20,
          'k': 0xFF3A2014,
          'r': k.isEven ? 0xFFB8382C : 0xFF2C6E88,
          'w': 0xFFF2E6CC,
        },
        around(x, frame),
        rowOf('land', _along(_dune, x + 5).round() - 9, frame),
        frame,
        flip: true,
      );
    }
  }

  /// People on the road along the market.
  void _walkers(Canvas canvas, SkyFrame frame) {
    final first = _road.first.$1, last = _road.last.$1;
    for (var k = 0; k < 4; k++) {
      final way = (frame.time * (0.03 + 0.006 * k) + k * 0.27) % 1;
      final x = first + (last - first) * (k.isEven ? way : 1 - way);
      final foot = rowOf('near', (_along(_road, x) + k * 2).round(), frame);
      for (var i = 1; i < 6; i++) {
        block(
          canvas,
          around(x, frame) - i,
          foot - 1 + i ~/ 3,
          1,
          1,
          const Color(0xFF4A2A14),
          0.5,
          frame.pixel,
        );
      }
      letters(
        canvas,
        _walker[(frame.time * 3 + k).floor() % 2],
        _robes[k % 3],
        around(x, frame),
        foot - 8,
        frame,
        flip: k.isOdd,
      );
    }
  }
}

// ── the sky of Tengri ─────────────────────────────────────────────────────

/// The great blue sky over the steppe: snow peaks, the tree of life with
/// Samruk's golden egg on top and a serpent at its foot, Kazakh yurts, a
/// golden eagle and a winged horse.
class TengriSky extends MythSky {
  TengriSky() : super(WorldId.tengri, const {'far': 0.03, 'near': 0.1});

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    final t = frame.time * 0.22;
    still(
      canvas,
      'eagle',
      (frame.width * 0.5 + math.sin(t) * frame.width * 0.34).round() - 46,
      (frame.height * 0.45 + math.cos(t * 1.7) * 18).round() - 36,
      frame,
      // It beats its wings now and then and glides between.
      column: (frame.time % 5) < 2 ? (frame.time * 8).floor() % 6 : 0,
      row: math.cos(t) > 0 ? 1 : 0,
      columns: 6,
      rows: 2,
    );
  }

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'far') {
      final ride = MythSky.trip(frame.time, every: 17, time: 12);
      if (ride == null) return;
      final right = ride.trip.isEven;
      final span = frame.width + 84.0;
      final x = right
          ? ride.along * span - 80
          : frame.width - ride.along * span;
      final y =
          frame.height * (0.33 - math.sin(ride.along * math.pi) * 0.12) +
          math.sin(frame.time * 6) * 2;
      for (var k = 1; k < 14; k++) {
        block(
          canvas,
          (right ? x + 8 - k * 4 : x + 72 + k * 4).round(),
          (y + 42 + math.sin(k * 0.9 + frame.time * 5) * 5).round(),
          k.isEven ? 2 : 1,
          k.isEven ? 2 : 1,
          k % 3 == 0 ? const Color(0xFFFFFFFF) : const Color(0xFFFFE27A),
          (1 - k / 14) * 0.9,
          frame.pixel,
        );
      }
      still(
        canvas,
        'horse',
        x.round(),
        y.round(),
        frame,
        column: (frame.time * 7).floor() % 4,
        row: right ? 0 : 1,
        columns: 4,
        rows: 2,
      );
      return;
    }
    // Smoke from the yurts.
    for (final (x, y) in const [(44, 491), (103, 492)]) {
      for (var k = 0; k < 8; k++) {
        final life = (frame.time * 0.12 + k / 8) % 1;
        block(
          canvas,
          (x + math.sin(life * 5 + k) * 3 + life * 9).round(),
          (rowOf(name, y, frame) - life * 46).round(),
          2 + (life * 4).floor(),
          2 + (life * 3).floor(),
          const Color(0xFFF4F0EA),
          0.5 * (1 - life),
          frame.pixel,
        );
      }
    }
  }
}

// ── the Land of Spirits ───────────────────────────────────────────────────

/// A spring night by a still lake: a great moon, a snowy cone, a pagoda, a
/// red gate in the water, cherry boughs, lanterns on the water and souls.
class SpiritsSky extends MythSky {
  SpiritsSky()
    : super(WorldId.spirits, const {'far': 0.03, 'land': 0.07, 'near': 0.12});

  static const _petals = [0xFFF4B4CC, 0xFFE088AC, 0xFFFFDCE8];

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'land') {
      final top = rowOf(name, 468, frame);
      for (var k = 0; k < 22; k++) {
        block(
          canvas,
          (hash01(k, 31) * frame.width + math.sin(frame.time * 0.5 + k) * 6)
              .round(),
          top + (hash01(k, 32) * 68).floor(),
          6 + k % 14,
          1,
          const Color(0xFFE8B4CC),
          0.18 + 0.2 * math.sin(frame.time * 1.3 + k * 1.9),
          frame.pixel,
        );
      }
      return;
    }
    if (name != 'near') return;
    // Lanterns drift on the water to light the way of the spirits.
    for (var k = 0; k < 6; k++) {
      final span = frame.width + 30;
      final x =
          (hash01(k, 35) * span + frame.time * (2 + hash01(k, 33) * 2)) % span -
          15;
      final y =
          rowOf(name, 478 + (hash01(k, 34) * 46).round(), frame) +
          (math.sin(frame.time * 1.2 + k * 2) * 1.3).round();
      still(canvas, 'lantern', x.round(), y, frame);
      for (var ripple = 0; ripple < 4; ripple++) {
        block(
          canvas,
          x.round() + 1 + (math.sin(frame.time * 3 + ripple + k) * 1.5).round(),
          y + 19 + ripple * 3,
          11 - ripple * 2,
          1,
          const Color(0xFFFFC46A),
          0.6 - ripple * 0.13,
          frame.pixel,
        );
      }
    }
    // Hitodama, the souls, float about as small blue flames.
    for (var k = 0; k < 4; k++) {
      final t = frame.time * 0.16 + k * 1.7;
      still(
        canvas,
        'soul',
        (frame.width * (0.14 + 0.22 * k) + math.sin(t * 1.9) * 20).round() - 13,
        (frame.height * (0.32 + 0.09 * (k % 3)) + math.cos(t * 2.3) * 14)
            .round(),
        frame,
        column: (frame.time * 6 + k).floor() % 4,
        columns: 4,
      );
    }
    final down = (frame.climb * 0.05).floor();
    still(canvas, 'bough_left', 0, down, frame);
    still(canvas, 'bough_right', frame.width - 89, down, frame);
    for (var k = 0; k < 30; k++) {
      final life =
          (frame.time * (0.05 + hash01(k, 36) * 0.04) + hash01(k, 37)) % 1;
      final x =
          (hash01(k, 38) * frame.width +
              life * 60 +
              math.sin(life * 16 + k) * 8) %
          frame.width;
      block(
        canvas,
        x.round(),
        (life * frame.height).round(),
        (frame.time * 3 + k).floor().isEven ? 2 : 1,
        1,
        Color(_petals[k % 3]),
        0.9,
        frame.pixel,
      );
    }
  }
}

// ── the City of the Sun ───────────────────────────────────────────────────

/// The Great Temple of the Mexica at dawn, the Sun Stone in the sky behind it
/// whose ring of days turns, and the feathered serpent winding across.
class SunSky extends MythSky {
  SunSky() : super(WorldId.sun, const {'far': 0.03, 'near': 0.09});

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    // The rim moves in ticks, like the hands of a clock.
    final beat = (frame.time * 1.5).floor() % 24;
    still(
      canvas,
      'wheel',
      (frame.width - 172) ~/ 2,
      (frame.height * 0.17).round() + (frame.climb * 0.02).floor(),
      frame,
      column: beat % 6,
      row: beat ~/ 6,
      columns: 6,
      rows: 4,
    );
    _serpent(canvas, frame);
  }

  /// The feathered serpent: a wave of green scales with a gold belly and a
  /// crest of red and blue plumes.
  void _serpent(Canvas canvas, SkyFrame frame) {
    final ride = MythSky.trip(frame.time, every: 21, time: 16, first: 1);
    if (ride == null) return;
    const links = 66;
    final right = ride.trip.isEven;
    final way = right ? 1 : -1;
    final lead = ride.along * (frame.width + 190) - 20;
    for (var i = links; i >= 0; i--) {
      final back = lead - i * 2.4;
      final x = right ? back : frame.width - back;
      final y =
          frame.height * 0.33 +
          math.sin(back * 0.045 - frame.time * 0.6) * 22 +
          math.sin(back * 0.021) * 14;
      final r = i < 3 ? 5.0 : 4.6 * (1 - i / (links * 1.15));
      final size = math.max(2, (r * 2).round());
      final px = (x - r).round();
      final py = (y - r).round();
      void dab(int dx, int dy, int w, int h, int color) =>
          block(canvas, px + dx, py + dy, w, h, Color(color), 1, frame.pixel);
      if (i % 3 == 0 && i > 2) {
        final up = 3 + (math.sin(frame.time * 6 - i) * 1.4).round();
        dab(size ~/ 2, -up, 2, up, i % 2 == 0 ? 0xFFF2503E : 0xFF3C8CF0);
        dab(size ~/ 2, -up, 1, 1, 0xFFFFF0A8);
      }
      dab(-1, 1, size + 2, size - 2, 0xFF123C44);
      dab(0, 0, size, size, i % 4 < 2 ? 0xFF34C08C : 0xFF1E9C84);
      dab(0, 0, size, 1, 0xFF9CF4B0);
      dab(0, size - 2, size, 2, i.isEven ? 0xFFF6C23C : 0xFFFFE488);
      if (i != 0) continue;
      // The head, in a ruff of plumes.
      final front = right ? size - 1 : -7;
      for (var k = 0; k < 7; k++) {
        final a = math.pi * (0.55 + k * 0.15);
        final fx = (way * math.cos(a) * 11).round() + size ~/ 2;
        final fy = (-math.sin(a) * 11).round() + size ~/ 2;
        dab(fx - 1, fy - 1, 3, 3, k.isEven ? 0xFFF2503E : 0xFF3C8CF0);
        dab(fx ~/ 2 + 2, fy ~/ 2 + 2, 3, 3, 0xFF4CE0A0);
      }
      dab(front, 1, 8, 4, 0xFF34C08C);
      dab(front, 1, 8, 1, 0xFF9CF4B0);
      dab(front, 6, 6, 2, 0xFFF6C23C);
      dab(right ? size + 1 : -3, 5, 1, 2, 0xFFFFFFFF);
      dab(right ? size + 4 : -6, 5, 1, 2, 0xFFFFFFFF);
      dab(right ? size - 3 : 1, 2, 2, 2, 0xFFFFF4A0);
      dab(right ? size - 2 : 1, 2, 1, 2, 0xFF241420);
      if ((frame.time * 3).floor().isEven) {
        dab(right ? size + 7 : -11, 5, 4, 1, 0xFFF2503E);
      }
    }
  }
}
