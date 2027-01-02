import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../game_core/worlds.dart';
import 'fitness_skies.dart';
import 'noise.dart';
import 'tale_skies.dart';
import 'world_skies.dart';

/// The pictures of the worlds of myth: one pixel of theirs is one art pixel.
/// `docs/WORLD_ART.md` says which tool makes which.
///
/// All of them together are too much for the memory of a phone, so the layers
/// of a world are loaded when it is first wanted, and only those of the last
/// few worlds are kept. What the present frame needs is never let go of, even
/// if that is more than a few: it would be loaded anew on every frame and
/// never be there to draw.
class MythArt {
  MythArt._(this._load);

  /// How many worlds are kept that are not needed just now: the one the ball
  /// has just left, and those it may come back to.
  static const kept = 5;

  /// How many frames pass before pictures that would not load are tried again.
  static const retryAfter = 60;

  /// The layers of each world, the farthest first.
  static const layers = {
    'ice': ['sky', 'far', 'land', 'near'],
    'moon': ['sky', 'far', 'land', 'near'],
    'fire': ['sky', 'far', 'land', 'near'],
    'olympus': ['sky', 'far', 'land', 'near'],
    'asgard': ['sky', 'far', 'land', 'mist', 'near'],
    'helheim': ['sky', 'land', 'near'],
    'niflheim': ['sky', 'far', 'land', 'near'],
    'muspelheim': ['sky', 'far', 'land', 'near'],
    'svartalfheim': ['sky', 'land', 'near'],
    'jotunheim': ['sky', 'far', 'land', 'near'],
    'midgard': ['sky', 'far', 'land', 'near'],
    'vanaheim': ['sky', 'far', 'land', 'near'],
    'alfheim': ['sky', 'land', 'near'],
    'atlantis': ['sky', 'land', 'near'],
    'underworld': ['sky', 'land', 'near'],
    'sands': ['sky', 'far', 'land', 'near'],
    'tengri': ['sky', 'far', 'land', 'near'],
    'spirits': ['sky', 'far', 'land', 'near'],
    'sun': ['sky', 'far', 'land', 'near'],
    'hills': ['sky', 'far', 'land', 'near'],
    'oldwood': ['sky', 'land', 'near'],
    'falls': ['sky', 'land', 'near'],
    'halls': ['sky', 'land', 'near'],
    'goldwood': ['sky', 'land', 'near'],
    'plains': ['sky', 'far', 'land', 'near'],
    'whitecity': ['sky', 'far', 'land', 'near'],
    'blackland': ['sky', 'far', 'land', 'near'],
    'doom': ['sky', 'far', 'land', 'near'],
    'corsairs': ['sky', 'land', 'near'],
    'winter': ['sky', 'far', 'land', 'near'],
    'jungle': ['sky', 'land', 'near'],
    'lamp': ['sky', 'far', 'land', 'near'],
    'gym': ['sky', 'land', 'near'],
    'track': ['sky', 'land', 'near'],
    'bounce': ['sky', 'land', 'near'],
    'pool': ['sky', 'land', 'near'],
    'summit': ['sky', 'land', 'near'],
  };

  static const _sprites = [
    'cloud',
    'whale',
    'horse',
    'eagle',
    'soul',
    'soul_green',
    'soul_violet',
    'lantern',
    'wheel',
    'ferry',
    'boat_1',
    'boat_2',
    'boat_3',
  ];

  final Future<Image> Function(String) _load;
  final _images = <String, Image>{};

  /// The worlds whose layers are here or on the way, the last wanted at the
  /// end.
  final _wanted = <String, Future<void>>{};

  /// The frame each of them was last wanted in.
  final _wantedAt = <String, int>{};

  /// The frame in which the layers of a world would not load.
  final _failedAt = <String, int>{};
  int _frame = 0;
  bool _disposed = false;

  /// How many pictures have been read and unpacked so far.
  @visibleForTesting
  int loads = 0;

  /// A new frame begins: what it wants is kept until the one after it.
  void beginFrame() => _frame++;

  /// What moves in the worlds is loaded at once; their layers are not.
  static Future<MythArt> load(Future<Image> Function(String) load) async {
    final art = MythArt._(load);
    await art._fetch(_sprites, () => true);
    return art;
  }

  Future<void> _fetch(List<String> names, bool Function() wanted) async {
    loads += names.length;
    final images = await Future.wait([
      for (final name in names) _load('assets/worlds/myth/$name.png'),
    ], cleanUp: (image) => image.dispose());
    for (final (i, name) in names.indexed) {
      if (_disposed || !wanted() || _images.containsKey(name)) {
        images[i].dispose();
      } else {
        _images[name] = images[i];
      }
    }
  }

  static List<String> _namesOf(String world) => [
    for (final layer in layers[world]!) '${world}_$layer',
  ];

  /// The layers of [world], tried again later if they will not load: a phone
  /// short of memory may have room for them then.
  Future<void> _fetchWorld(String world) async {
    try {
      await _fetch(_namesOf(world), () => _wanted.containsKey(world));
      _failedAt.remove(world);
    } catch (_) {
      _failedAt[world] = _frame;
    }
  }

  /// Sees to it that the layers of [world] are loaded, and lets go of those
  /// that have not been wanted for longest. Done when they are here, or when
  /// they would not load.
  Future<void> want(String world) {
    var loading = _wanted.remove(world);
    if (_failedAt[world] case final failed?
        when _frame - failed >= retryAfter) {
      loading = null;
    }
    if (loading == null) {
      _failedAt.remove(world);
      loading = _fetchWorld(world);
    }
    _wanted[world] = loading;
    _wantedAt[world] = _frame;
    while (_wanted.length > kept) {
      // The one wanted longest ago; if that was just now, all are needed.
      final oldest = _wanted.keys.first;
      if (_wantedAt[oldest]! >= _frame - 1) break;
      _wanted.remove(oldest);
      _wantedAt.remove(oldest);
      _failedAt.remove(oldest);
      for (final name in _namesOf(oldest)) {
        _images.remove(name)?.dispose();
      }
    }
    return loading;
  }

  /// Whether the layers of [world] can be drawn.
  bool has(String world) => _images.containsKey('${world}_near');

  Image operator [](String name) => _images[name]!;

  void dispose() {
    _disposed = true;
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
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
    WorldId.road => HillsSky(),
    WorldId.corsairs => CorsairSky(),
    WorldId.winter => WinterSky(),
    WorldId.jungle => JungleSky(),
    WorldId.lamp => LampSky(),
    WorldId.fitness => GymSky(),
    _ => null,
  };

  /// The sky of a [realm] on the road through a world.
  static MythSky ofRealm(Realm realm) => switch (realm) {
    Realm.helheim => HelheimSky(),
    Realm.niflheim => NiflheimSky(),
    Realm.muspelheim => MuspelheimSky(),
    Realm.svartalfheim => SvartalfheimSky(),
    Realm.jotunheim => JotunheimSky(),
    Realm.midgard => MidgardSky(),
    Realm.vanaheim => VanaheimSky(),
    Realm.alfheim => AlfheimSky(),
    Realm.asgard => AsgardSky(),
    Realm.hills => HillsSky(),
    Realm.oldwood => OldwoodSky(),
    Realm.falls => FallsSky(),
    Realm.halls => HallsSky(),
    Realm.goldwood => GoldwoodSky(),
    Realm.plains => PlainsSky(),
    Realm.whitecity => WhitecitySky(),
    Realm.blackland => BlacklandSky(),
    Realm.doom => DoomSky(),
    Realm.gym => GymSky(),
    Realm.track => TrackSky(),
    Realm.bounce => BounceSky(),
    Realm.pool => PoolSky(),
    Realm.summit => SummitSky(),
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
    final art = this.art;
    if (art == null) return;
    art.want(pictures);
    if (!art.has(pictures)) {
      canvas.drawColor(const Color(0xFF2A3348), BlendMode.src);
      return;
    }
    final sky = art['${pictures}_sky'];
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
      final image = art['${pictures}_$name'];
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

  /// Where row [y] of the picture is on the sky, which never sinks.
  int skyRow(int y, SkyFrame frame) => frame.height - pictureHeight + y;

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

  /// Smoke that rises [high] art pixels from ([x], [y]) on [layer] and
  /// leans over to the right.
  void smoke(
    Canvas canvas,
    SkyFrame frame,
    String layer,
    num x,
    int y, {
    double high = 44,
    double lean = 10,
    int size = 4,
    int color = 0xFFF4F0EA,
    double opacity = 0.5,
  }) {
    for (var k = 0; k < 9; k++) {
      final life = (frame.time * 5 / high + k / 9) % 1;
      block(
        canvas,
        around(x + life * lean + math.sin(life * 6 + k) * size / 2, frame),
        rowOf(layer, (y - life * high).round(), frame),
        size ~/ 2 + (life * size).floor(),
        size ~/ 2 + (life * size * 0.75).floor(),
        Color(color),
        opacity * (1 - life),
        frame.pixel,
      );
    }
  }

  /// Sparks that fly up from a fire at ([x], [y]) on [layer].
  void sparks(
    Canvas canvas,
    SkyFrame frame,
    String layer,
    num x,
    int y, {
    int count = 6,
    double high = 24,
    double spread = 9,
    List<int> colors = const [0xFFFFF2B0, 0xFFFFC040, 0xFFFF7A24],
  }) {
    final seed = x.round();
    for (var k = 0; k < count; k++) {
      final life = (frame.time * (0.5 + hash01(k, seed) * 0.4) + k * 0.37) % 1;
      final aside = (hash01(k, seed, 1) - 0.5) * 2 * spread;
      block(
        canvas,
        around(x + aside * life + math.sin(life * 9 + k), frame),
        rowOf(layer, (y - life * high).round(), frame),
        1,
        life < 0.3 ? 2 : 1,
        Color(colors[k % colors.length]),
        1 - life,
        frame.pixel,
      );
    }
  }

  /// Light on water: [count] ripples between columns [from] and [to] and
  /// rows [top] and [bottom] of [layer].
  void ripples(
    Canvas canvas,
    SkyFrame frame,
    String layer, {
    required int from,
    required int to,
    required int top,
    required int bottom,
    required int count,
    required int color,
  }) {
    for (var k = 0; k < count; k++) {
      final shine = math.sin(frame.time * (0.9 + hash01(k, from)) + k * 1.9);
      if (shine < 0) continue;
      final down = hash01(k, from, 1);
      block(
        canvas,
        around(
          from +
              hash01(k, from, 2) * (to - from) +
              math.sin(frame.time * 0.5 + k) * 3,
          frame,
        ),
        rowOf(layer, (top + down * (bottom - top)).round(), frame),
        2 + (down * 6 + hash01(k, from, 3) * 3).round(),
        1,
        Color(color),
        shine * 0.55,
        frame.pixel,
      );
    }
  }

  /// [count] birds that wheel about ([x], [y]) on [layer].
  void birds(
    Canvas canvas,
    SkyFrame frame,
    String layer,
    num x,
    int y, {
    int count = 3,
    double wide = 46,
    double high = 14,
    int light = 0xFF5A4A40,
    int dark = 0xFF2E2622,
  }) {
    for (var bird = 0; bird < count; bird++) {
      final t = frame.time * (0.26 + bird * 0.05) + bird * 2.1;
      // They beat their wings now and then and glide between.
      final beats = (frame.time + bird * 1.7) % 4 < 2.2;
      letters(
        canvas,
        _bird[beats ? (frame.time * 6 + bird).floor() % 4 : 1],
        {'a': light, 'b': dark},
        around(x + math.cos(t) * (wide + bird * 9), frame),
        rowOf(layer, y + (math.sin(t) * (high + bird * 4)).round(), frame),
        frame,
      );
    }
  }

  /// [count] butterflies over the flowers around row [y] of [layer].
  void butterflies(
    Canvas canvas,
    SkyFrame frame,
    String layer,
    int y, {
    required int count,
    required List<int> colors,
  }) {
    for (var k = 0; k < count; k++) {
      final t = frame.time * (0.5 + hash01(k, 62) * 0.4) + k * 1.3;
      final x = around(
        (k + hash01(k, 61)) * ring! / count + math.sin(t) * 16,
        frame,
      );
      final row = rowOf(
        layer,
        y + (hash01(k, 63) * 34 + math.sin(t * 2.3) * 9).round(),
        frame,
      );
      final wing = (frame.time * 9 + k).floor().isEven ? 2 : 1;
      final color = Color(colors[k % colors.length]);
      block(canvas, x - wing, row - 1, wing, 2, color, 1, frame.pixel);
      block(canvas, x + 1, row - 1, wing, 2, color, 1, frame.pixel);
      const body = Color(0xFF2A1E22);
      block(canvas, x, row - 1, 1, 3, body, 1, frame.pixel);
    }
  }

  /// Things that shine: a star of light now and then at each of [spots].
  void gleam(
    Canvas canvas,
    SkyFrame frame,
    String layer,
    List<(int, int)> spots, {
    double every = 1,
  }) {
    for (var k = 0; k < spots.length; k++) {
      final (x, y) = spots[k];
      glint(
        canvas,
        around(x, frame),
        rowOf(layer, y, frame),
        math.sin(frame.time * (0.7 + hash01(k, x)) / every + k * 2.3),
        frame,
      );
    }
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

/// The peaks of the gods above the clouds: the temple of Zeus and Zeus on his
/// throne, the round temple of Hestia with her fire, a waterfall, the hall of
/// the feasts and the gate of clouds; eagles and Pegasus.
class OlympusSky extends MythSky {
  OlympusSky()
    : super(WorldId.olympus, const {'far': 0.03, 'land': 0.05, 'near': 0.12});

  @override
  int get ring => 1080;

  /// The clouds in front go by slowly.
  @override
  double drift(String name, SkyFrame frame) =>
      name == 'near' ? frame.time * 1.5 : 0;

  /// Statues and finials of gold.
  static const _gold = [
    (125, 246),
    (65, 265),
    (178, 273),
    (80, 347),
    (155, 347),
    (352, 300),
    (545, 287),
    (580, 305),
    (962, 291),
    (918, 352),
    (1005, 352),
  ];

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    _eagles(canvas, frame);
    _pegasus(canvas, frame);
  }

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name != 'land') return;
    _hearth(canvas, frame);
    _water(canvas, frame);
    _glints(canvas, frame);
  }

  /// The fire of Hestia, which never goes out.
  void _hearth(Canvas canvas, SkyFrame frame) {
    final x = around(352, frame);
    final foot = rowOf('land', 332, frame);
    for (var k = 0; k < 9; k++) {
      final life = (frame.time * 0.9 + k / 9) % 1;
      block(
        canvas,
        (x + math.sin(frame.time * 5 + k * 2) * 1.6 * (1 - life)).round(),
        foot - (life * 11).round(),
        life < 0.5 ? 2 : 1,
        2,
        Color(life < 0.4 ? 0xFFFFF0B0 : 0xFFFFA83C),
        1 - life * 0.7,
        frame.pixel,
      );
    }
  }

  /// The waterfall off the green rock.
  void _water(Canvas canvas, SkyFrame frame) {
    final x = around(440, frame);
    for (var k = 0; k < 16; k++) {
      final fall = (hash01(k, 5) + frame.time * 0.6) % 1;
      block(
        canvas,
        x + (hash01(k, 6) * 10).floor(),
        rowOf('land', 368 + (fall * 44).round(), frame),
        1,
        3 + (hash01(k, 7) * 4).floor(),
        Color(k.isEven ? 0xFFFFFFFF : 0xFFB4D4EC),
        0.8 * math.sin(fall * math.pi),
        frame.pixel,
      );
    }
  }

  /// The eagles of Zeus wheel by the sun and on the far side of the sky.
  void _eagles(Canvas canvas, SkyFrame frame) {
    for (var bird = 0; bird < 4; bird++) {
      final t = frame.time * 0.35 + bird * 1.9;
      letters(
        canvas,
        _bird[bird.isOdd ? 1 : (frame.time * 4 + bird).floor() % 4],
        const {'a': 0xFF6A4A2C, 'b': 0xFF3A281C},
        around((bird < 2 ? 269 : 690) + math.cos(t) * (30 + bird * 9), frame),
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
  static const _tree = 688;

  /// Where the sun catches on gold: spires, watchtowers and ridges.
  static const _gold = [
    (132, 232),
    (113, 272),
    (150, 272),
    (28, 310),
    (238, 313),
    (348, 318),
    (444, 319),
    (540, 293),
    (549, 330),
    (958, 280),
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
    _bridge(canvas, frame);
    _glints(canvas, frame);
    _worldTree(canvas, frame);
    _ravens(canvas, frame);
  }

  /// Light runs down Bifrost, the bridge from the city gate.
  void _bridge(Canvas canvas, SkyFrame frame) {
    for (var k = 0; k < 14; k++) {
      final way = (hash01(k, 5) + frame.time * 0.12) % 1;
      final across = hash01(k, 6);
      block(
        canvas,
        around(121 - way * 8 + across * (19 + way * 22), frame),
        rowOf('land', 382 + (way * 44).round(), frame),
        1,
        2 + (way * 2).floor(),
        const Color(0xFFFFFFFF),
        0.75 * math.sin(way * math.pi),
        frame.pixel,
      );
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
      rowOf('land', 366 - ((up ? run : 1 - run) * 200).round(), frame),
      frame,
      flip: !up,
    );
    for (var k = 0; k < 18; k++) {
      final life = (frame.time * 0.07 + hash01(k, 61)) % 1;
      block(
        canvas,
        around(
          _tree -
              85 +
              hash01(k, 62) * 150 +
              life * 40 +
              math.sin(life * 14 + k) * 6,
          frame,
        ),
        rowOf('land', 250 + (life * 130).round(), frame),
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
        around((bird < 2 ? 132 : 688) + math.sin(t) * 62, frame),
        frame.height - 420 + bird % 2 * 26 + (math.sin(t * 2.3) * 12).round(),
        frame,
      );
    }
  }
}

// ── the realms below Asgard ───────────────────────────────────────────────

/// One of the realms on the road through a world.
abstract class RealmSky extends MythSky {
  RealmSky(this.realm, Map<String, double> parallax)
    : super(realm.world, parallax);

  final Realm realm;

  @override
  String get pictures => realm.name;

  static const deep = {'land': 0.05, 'near': 0.12};
  static const open = {'far': 0.03, 'land': 0.06, 'near': 0.12};

  @override
  int get ring => 1080;
}

/// Helheim, under the roots of the tree: the hall of Hel with the red cock on
/// its roof, the bridge over the river Gjoll and the maid who guards it, the
/// hound Garm, the hall woven of serpents, and the road the dead walk.
class HelheimSky extends RealmSky {
  HelheimSky() : super(Realm.helheim, RealmSky.deep);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name != 'land') return;
    for (var k = 0; k < 9; k++) {
      final life = (frame.time * 0.03 + k / 9) % 1;
      still(
        canvas,
        'soul_green',
        around(
          700 + hash01(k, 42) * 300 + math.sin(frame.time * 0.7 + k) * 10,
          frame,
          wide: 30,
        ),
        rowOf(name, 400 - (life * 330).round(), frame),
        frame,
        column: (frame.time * 6 + k).floor() % 4,
        columns: 4,
      );
    }
    // Will-o'-the-wisps over the ground.
    for (var k = 0; k < 44; k++) {
      final glow = math.sin(frame.time * (0.6 + hash01(k, 45)) + k * 2.1);
      if (glow < 0) continue;
      block(
        canvas,
        around(
          hash01(k, 43) * ring + math.sin(frame.time * 0.3 + k) * 12,
          frame,
        ),
        rowOf(name, 350 + (hash01(k, 44) * 130).round(), frame),
        glow > 0.8 ? 2 : 1,
        glow > 0.8 ? 2 : 1,
        const Color(0xFFC8FFB0),
        glow * 0.7,
        frame.pixel,
      );
    }
    ripples(
      canvas,
      frame,
      name,
      from: 312,
      to: 368,
      top: 400,
      bottom: 444,
      count: 12,
      color: 0xFF7CE8C8,
    );
    // Venom drips from the serpents and bubbles in the pools.
    for (var k = 0; k < 12; k++) {
      final life = (frame.time * 0.5 + hash01(k, 46)) % 1;
      block(
        canvas,
        around(572 + k * 9, frame),
        rowOf(name, (352 + life * life * 62).round(), frame),
        1,
        3,
        const Color(0xFFD8FF6A),
        0.9 * (1 - life * 0.6),
        frame.pixel,
      );
    }
    sparks(
      canvas,
      frame,
      name,
      565,
      424,
      count: 8,
      high: 10,
      spread: 16,
      colors: const [0xFFE8FF9A, 0xFFA8E83A],
    );
    // The eye of Garm, who never sleeps, blinks all the same.
    if (frame.time % 5 > 0.2) {
      gleam(canvas, frame, name, const [(484, 366)]);
    } else {
      block(
        canvas,
        around(483, frame),
        rowOf(name, 365, frame),
        3,
        3,
        const Color(0xFF3C4A40),
        1,
        frame.pixel,
      );
    }
  }
}

/// Niflheim, all ice and mist: the spring Hvergelmir that seethes in the
/// cold, Nidhogg about the root of the tree, the cow Audhumla, and snow.
class NiflheimSky extends RealmSky {
  NiflheimSky() : super(Realm.niflheim, RealmSky.open);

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
    if (name != 'land') return;
    // The spring boils and steams.
    sparks(
      canvas,
      frame,
      name,
      64,
      390,
      count: 18,
      high: 30,
      spread: 34,
      colors: const [0xFFFFFFFF, 0xFFA8F4FF, 0xFF6CDCF4],
    );
    for (var k = 0; k < 4; k++) {
      smoke(canvas, frame, name, 34 + k * 20, 392, high: 60, opacity: 0.3);
    }
    // The dragon breathes frost over the root.
    final breath = frame.time % 6 / 2.6;
    if (breath < 1) {
      for (var k = 0; k < 8; k++) {
        final far = breath * (0.5 + k * 0.09);
        block(
          canvas,
          around(210 + far * 40, frame),
          rowOf(name, 311 + (far * 12 + math.sin(k * 2) * 4).round(), frame),
          3 + (far * 8).round(),
          2 + (far * 5).round(),
          const Color(0xFFE4FAFF),
          0.55 * (1 - breath),
          frame.pixel,
        );
      }
    }
    // The light in the cave and the eyes of the giant in the rime.
    gleam(canvas, frame, name, const [
      (695, 382),
      (789, 307),
      (796, 307),
      (424, 330),
      (436, 352),
      (408, 362),
    ]);
  }
}

/// Muspelheim, all fire: Surt with his burning sword, the ship Naglfar on a
/// sea of melt, falls of lava, and the riders who will break the rainbow.
class MuspelheimSky extends RealmSky {
  MuspelheimSky() : super(Realm.muspelheim, RealmSky.open);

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
    if (name == 'far') {
      // Smoke and sparks out of the crater.
      smoke(
        canvas,
        frame,
        name,
        16,
        264,
        high: 130,
        lean: 40,
        size: 11,
        color: 0xFF2A1216,
        opacity: 0.6,
      );
      sparks(canvas, frame, name, 16, 264, count: 14, high: 60, spread: 36);
      return;
    }
    // Flames run up the sword.
    for (var k = 0; k < 14; k++) {
      final life = (frame.time * 0.9 + k / 14) % 1;
      final along = hash01(k, 55);
      block(
        canvas,
        around(172 + along * 16 + math.sin(life * 8 + k) * 3, frame),
        rowOf(name, (282 - along * 68 - life * 16).round(), frame),
        life < 0.5 ? 2 : 1,
        2,
        Color(life < 0.4 ? 0xFFFFF2B0 : 0xFFFF9A2C),
        1 - life,
        frame.pixel,
      );
    }
    for (final x in const [448, 476, 490]) {
      // Lava pours down the cliff.
      for (var k = 0; k < 6; k++) {
        final life = (frame.time * 0.45 + k / 6 + x * 0.01) % 1;
        block(
          canvas,
          around(x + (hash01(k, x) - 0.5) * 12, frame),
          rowOf(name, (312 + life * 66).round(), frame),
          2,
          5,
          const Color(0xFFFFF6C0),
          0.7,
          frame.pixel,
        );
      }
    }
    for (final x in const [40, 212, 398, 820, 870, 930, 975, 1000]) {
      sparks(canvas, frame, name, x, 366, count: 5, high: 34);
    }
    ripples(
      canvas,
      frame,
      name,
      from: 520,
      to: 690,
      top: 372,
      bottom: 418,
      count: 30,
      color: 0xFFFFF2B0,
    );
  }
}

/// Svartalfheim, the halls of the dwarves: forges that throw sparks, veins of
/// melt, hoards of gold and crystals that gleam in the dark.
class SvartalfheimSky extends RealmSky {
  SvartalfheimSky() : super(Realm.svartalfheim, RealmSky.deep);

  /// The column of each forge and the row its chimney ends at.
  static const _forges = [
    (258, 246),
    (316, 276),
    (764, 273),
    (805, 247),
    (880, 283),
    (914, 254),
  ];
  static const _bright = [
    (38, 428),
    (96, 426),
    (118, 432),
    (178, 385),
    (398, 424),
    (478, 412),
    (500, 366),
    (602, 372),
    (623, 402),
    (666, 415),
    (836, 422),
    (942, 384),
    (985, 436),
    (1004, 384),
    (1040, 426),
  ];

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    // Bats about the pillars.
    for (var k = 0; k < 9; k++) {
      final t = frame.time * (0.5 + hash01(k, 65) * 0.4) + k * 2;
      letters(
        canvas,
        _bat[(frame.time * 9 + k).floor() % 2],
        const {'b': 0xFF7A5468},
        around(k * 120 + 40 + math.sin(t) * 38, frame),
        skyRow(
          210 + (hash01(k, 66) * 90 + math.sin(t * 2.2) * 9).round(),
          frame,
        ),
        frame,
      );
    }
  }

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name != 'land') return;
    for (final (forge, top) in _forges) {
      smoke(canvas, frame, name, forge, top, color: 0xFF8A6A60, size: 6);
      sparks(canvas, frame, name, forge, 398, count: 9, spread: 16);
    }
    ripples(
      canvas,
      frame,
      name,
      from: 415,
      to: 730,
      top: 398,
      bottom: 412,
      count: 26,
      color: 0xFFFFC25A,
    );
    gleam(canvas, frame, name, _bright);
  }
}

const _bat = [
  ['b     b', 'bb b bb', ' bbbbb ', '   b   '],
  ['       ', '  b b  ', 'bbbbbbb', 'b  b  b'],
];

/// Jotunheim, where everything is too large: Utgard, the well of Mimir, and
/// the giant Skrymir, who snores beside his mitten while it snows.
class JotunheimSky extends RealmSky {
  JotunheimSky() : super(Realm.jotunheim, RealmSky.open);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 70,
        fall: 22,
        sway: 11,
        colors: const [0xFFFFFFFF, 0xFFD4E8F4],
      );
      return;
    }
    if (name != 'land') return;
    sparks(canvas, frame, name, 516, 408, count: 10, high: 40);
    smoke(canvas, frame, name, 515, 390, high: 80, lean: 26, opacity: 0.3);
    // Wisdom rises from the well.
    sparks(
      canvas,
      frame,
      name,
      222,
      418,
      count: 16,
      high: 62,
      spread: 26,
      colors: const [0xFFE8FFFF, 0xFF7CF0FF],
    );
    // The breath of the giant: out, and then a rest.
    final breath = frame.time % 5 / 3.2;
    if (breath < 1) {
      for (var k = 0; k < 6; k++) {
        final far = breath * (0.6 + k * 0.12);
        block(
          canvas,
          around(494 + far * 26, frame),
          rowOf(name, 366 - (far * 34 + math.sin(k * 2) * 3).round(), frame),
          3 + (far * 9).round(),
          2 + (far * 6).round(),
          const Color(0xFFE8F4FF),
          0.4 * (1 - breath),
          frame.pixel,
        );
      }
    }
    ripples(
      canvas,
      frame,
      name,
      from: 545,
      to: 720,
      top: 396,
      bottom: 414,
      count: 18,
      color: 0xFFBFF0FF,
    );
  }
}

/// Midgard, the world of people: smoke over the longhouses, ships in the
/// fjord, gulls, and the serpent that lies round it all.
class MidgardSky extends RealmSky {
  MidgardSky() : super(Realm.midgard, RealmSky.open);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      butterflies(
        canvas,
        frame,
        name,
        452,
        count: 16,
        colors: const [0xFFFFE27A, 0xFFFFFFFF, 0xFF7AB4FF],
      );
      return;
    }
    if (name != 'land') return;
    // Two ravens over the hall; gulls over the water.
    birds(
      canvas,
      frame,
      name,
      150,
      262,
      count: 2,
      light: 0xFF3A3A48,
      dark: 0xFF14141C,
    );
    for (final (x, y) in const [(440, 318), (620, 300), (740, 326)]) {
      birds(
        canvas,
        frame,
        name,
        x,
        y,
        wide: 34,
        light: 0xFFFFFFFF,
        dark: 0xFFC8D4E0,
      );
    }
    for (final (x, y) in const [
      (62, 352),
      (150, 354),
      (944, 360),
      (1030, 362),
    ]) {
      smoke(canvas, frame, name, x, y, high: 54);
    }
    sparks(canvas, frame, name, 92, 402, count: 9, high: 34);
    ripples(
      canvas,
      frame,
      name,
      from: 390,
      to: 790,
      top: 384,
      bottom: 422,
      count: 60,
      color: 0xFFE4F4FF,
    );
    // Spray where the serpent goes in and out of the water.
    for (final x in const [505, 545, 575, 590, 620, 635, 660, 672, 690]) {
      sparks(
        canvas,
        frame,
        name,
        x,
        380,
        count: 3,
        high: 9,
        spread: 6,
        colors: const [0xFFFFFFFF, 0xFFBFE0F4],
      );
    }
    gleam(canvas, frame, name, const [(530, 303)], every: 2);
  }
}

/// Vanaheim, a golden evening among fruit trees: falls, a harbour of ships,
/// Freyr's golden boar and the hives.
class VanaheimSky extends RealmSky {
  VanaheimSky() : super(Realm.vanaheim, RealmSky.open);

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 46,
        fall: -7,
        sway: 14,
        colors: const [0xFFFFF2B0, 0xFFFFD060, 0xFFFFFFFF],
      );
      butterflies(
        canvas,
        frame,
        name,
        450,
        count: 18,
        colors: const [0xFFFF9A3C, 0xFFF27AB4, 0xFFFFF2B0],
      );
      return;
    }
    if (name != 'land') return;
    // The falls come down in streaks and turn to mist.
    for (var k = 0; k < 34; k++) {
      final life = (frame.time * (0.7 + hash01(k, 81) * 0.3) + k * 0.31) % 1;
      final wide = 18 + life * 10;
      block(
        canvas,
        around(391 + (hash01(k, 82) - 0.5) * 2 * wide, frame),
        rowOf(name, 322 + (life * 70).round(), frame),
        1,
        5,
        const Color(0xFFFFFFFF),
        0.85,
        frame.pixel,
      );
      final mist = (frame.time * 0.4 + k * 0.29) % 1;
      block(
        canvas,
        around(362 + hash01(k, 83) * 60, frame),
        rowOf(name, 398 - (mist * 14).round(), frame),
        3 + k % 3,
        2,
        const Color(0xFFEFFFFF),
        0.45 * (1 - mist),
        frame.pixel,
      );
    }
    ripples(
      canvas,
      frame,
      name,
      from: 480,
      to: 760,
      top: 396,
      bottom: 414,
      count: 40,
      color: 0xFFFFE8B0,
    );
    birds(canvas, frame, name, 600, 320, light: 0xFFFFFFFF, dark: 0xFFB8A890);
    // Bees about the hives.
    for (var k = 0; k < 9; k++) {
      final t = frame.time * (1.6 + hash01(k, 84)) + k * 2;
      block(
        canvas,
        around(292 + math.sin(t) * 26 + math.sin(t * 2.7) * 7, frame),
        rowOf(name, 408 + (math.cos(t * 1.4) * 15).round(), frame),
        2,
        1,
        Color(k.isEven ? 0xFFFFD84A : 0xFF3A2414),
        1,
        frame.pixel,
      );
    }
    gleam(canvas, frame, name, const [
      (50, 396),
      (66, 402),
      (58, 412),
      (664, 342),
      (864, 410),
      (870, 396),
      (184, 298),
      (520, 382),
    ]);
  }
}

/// Alfheim, a wood that shines by itself: lights drift up between the trees,
/// and notes from a harp nobody plays.
class AlfheimSky extends RealmSky {
  AlfheimSky() : super(Realm.alfheim, RealmSky.deep);

  static const _notes = [
    [' aa', ' a ', ' a ', 'aa ', 'aa '],
    ['aaaa', 'a  a', 'a  a', 'a aa', 'aa  '],
  ];

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'near') {
      specks(
        canvas,
        frame,
        count: 54,
        fall: -9,
        sway: 16,
        colors: const [0xFFFFFFFF, 0xFFB4FFE8, 0xFFFFC8F0, 0xFFC4DCFF],
      );
      butterflies(
        canvas,
        frame,
        name,
        444,
        count: 18,
        colors: const [0xFF8CF0FF, 0xFFFFA8E0, 0xFFFFFFFF],
      );
      return;
    }
    if (name != 'land') return;
    for (var k = 0; k < 4; k++) {
      final life = (frame.time * 0.14 + k / 4) % 1;
      if (life > 0.92) continue;
      letters(
        canvas,
        _notes[k % 2],
        {'a': k.isEven ? 0xFFFFE27A : 0xFFFFFFFF},
        around(886 + math.sin(life * 7 + k) * 9 + life * 12, frame),
        rowOf(name, 388 - (life * 74).round(), frame),
        frame,
      );
    }
    // The elves' ring sparkles as they dance.
    for (var k = 0; k < 12; k++) {
      final a = frame.time * 0.7 + k * math.pi / 6;
      block(
        canvas,
        around(842 + math.cos(a) * 30, frame),
        rowOf(name, 420 + (math.sin(a) * 9).round() - k % 4 * 3, frame),
        k.isEven ? 2 : 1,
        k.isEven ? 2 : 1,
        Color(k % 3 == 0 ? 0xFFFFF2B0 : 0xFFFFFFFF),
        0.9,
        frame.pixel,
      );
    }
    ripples(
      canvas,
      frame,
      name,
      from: 480,
      to: 672,
      top: 404,
      bottom: 424,
      count: 22,
      color: 0xFFFFFFFF,
    );
    gleam(canvas, frame, name, const [
      (111, 200),
      (420, 274),
      (228, 400),
      (364, 402),
      (347, 356),
      (618, 316),
      (738, 408),
      (918, 366),
      (1038, 400),
      (18, 408),
    ]);
  }
}

// ── Atlantis ──────────────────────────────────────────────────────────────

/// The sunken city: the temple on its hill, the golden god with his trident,
/// a drowned lighthouse, reefs, shoals, jellyfish and a whale.
class AtlantisSky extends MythSky {
  AtlantisSky() : super(WorldId.atlantis, const {'land': 0.05, 'near': 0.12});

  @override
  int get ring => 1080;

  static const _fish = [
    ['y   yyyy  ', 'yy yywyoo ', ' yyyyyyyky', 'yy ooyyoo ', 'o   oooo  '],
    ['    yyyy  ', 'y  yywyoo ', 'yyyyyyyyky', 'y  ooyyoo ', '    oooo  '],
  ];
  static const _scales = [
    {'y': 0xFFFFC23C, 'w': 0xFFFFF4B4, 'o': 0xFFD8782A, 'k': 0xFF24182C},
    {'y': 0xFF9CDCF0, 'w': 0xFFFFFFFF, 'o': 0xFF4C9CC4, 'k': 0xFF102840},
    {'y': 0xFFF08870, 'w': 0xFFFFDCC0, 'o': 0xFFB0484C, 'k': 0xFF241428},
  ];

  static const _jelly = [
    [
      '  aaaaa  ',
      ' awwaaaa ',
      'awaaaaaab',
      'aaaaaaaab',
      ' b b b b ',
      ' b b b b ',
      '  b b b  ',
      '  b   b  ',
    ],
    [
      '         ',
      ' aaaaaaa ',
      'awwaaaaab',
      'aaaaaaaab',
      'a b b b a',
      '  b b b  ',
      '  b b b  ',
      ' b  b  b ',
      ' b     b ',
    ],
  ];

  /// Swims round and round the city, a little ahead of the ball.
  @override
  void behind(Canvas canvas, SkyFrame frame) => still(
    canvas,
    'whale',
    around(70 + frame.time * 7, frame, wide: 115),
    skyRow(172, frame) + (math.sin(frame.time * 0.5) * 6).round(),
    frame,
    column: (frame.time * 2).floor() % 4,
    row: 1,
    columns: 4,
    rows: 2,
  );

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    final near = name == 'near';
    // Shoals, each fish on its own beat.
    for (var shoal = near ? 1 : 0; shoal < 10; shoal += 2) {
      final right = shoal % 4 < 2;
      final way = frame.time * (9 + shoal % 3 * 2) * (right ? 1 : -1);
      final lead = shoal * 108 + 90 + way;
      for (var k = 0; k < 7; k++) {
        final dx = hash01(shoal, k, 6) * 52;
        final dy =
            hash01(shoal, k, 7) * 28 + math.sin(frame.time * 2 + k) * 1.5;
        letters(
          canvas,
          _fish[(frame.time * 5 + k).floor() % 2],
          _scales[shoal % 3],
          around(right ? lead - dx : lead + dx, frame),
          rowOf(name, (270 + shoal % 5 * 26 + dy).round(), frame),
          frame,
          flip: !right,
        );
      }
    }
    if (!near) {
      _jellyfish(canvas, frame);
      // The hot spring smokes and bubbles.
      smoke(canvas, frame, name, 590, 398, color: 0xFF20343C, size: 6);
      for (final (x, y) in const [(590, 398), (764, 424), (840, 372)]) {
        sparks(
          canvas,
          frame,
          name,
          x,
          y,
          count: 8,
          high: 90,
          spread: 6,
          colors: const [0xFFCFFFF6, 0xFFFFFFFF],
        );
      }
      gleam(canvas, frame, name, const [
        (244, 280),
        (253, 277),
        (262, 284),
        (228, 306),
        (762, 432),
        (770, 436),
        (127, 262),
      ]);
      return;
    }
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

  void _jellyfish(Canvas canvas, SkyFrame frame) {
    for (var k = 0; k < 8; k++) {
      final t = frame.time * 0.9 + k * 1.7;
      letters(
        canvas,
        _jelly[(t * 0.8).floor() % 2],
        k.isEven
            ? const {'a': 0xFFF4A0D8, 'w': 0xFFFFFFFF, 'b': 0xFFC46CC0}
            : const {'a': 0xFFB4C4FF, 'w': 0xFFFFFFFF, 'b': 0xFF7C8CE0},
        around(k * 135 + 24 + math.sin(t * 0.3) * 12, frame),
        rowOf(
          'land',
          150 + (hash01(k, 12) * 90 + math.sin(t * 0.5) * 16).round(),
          frame,
        ),
        frame,
      );
    }
  }
}

// ── the Underworld ────────────────────────────────────────────────────────

/// The cavern of the dead: the palace of Hades with Cerberus at its stair,
/// Charon's boat, Elysium behind its gate, Tartarus in its fires, and souls
/// that burn blue as they drift up.
class UnderworldSky extends MythSky {
  UnderworldSky()
    : super(WorldId.underworld, const {'land': 0.05, 'near': 0.1});

  @override
  int get ring => 1080;

  static const _fires = [
    (124, 322),
    (126, 342),
    (128, 358),
    (130, 374),
    (165, 322),
    (177, 342),
    (185, 356),
    (195, 372),
    (750, 362),
    (768, 354),
    (784, 362),
    (743, 380),
    (790, 380),
  ];

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name != 'land') return;
    for (var k = 0; k < 18; k++) {
      final life = (frame.time * 0.035 + k * 0.29) % 1;
      still(
        canvas,
        'soul_violet',
        around(
          (k + hash01(k, 42)) * ring / 18 + math.sin(frame.time * 0.8 + k) * 9,
          frame,
          wide: 30,
        ),
        rowOf(name, 440 - (life * 460).round(), frame),
        frame,
        column: (frame.time * 6 + k).floor() % 4,
        columns: 4,
      );
    }
    for (final (x, y) in _fires) {
      sparks(canvas, frame, name, x, y, count: 3, high: 16, spread: 4);
    }
    // Embers over Tartarus.
    for (var x = 770; x < 960; x += 14) {
      sparks(canvas, frame, name, x, 408, count: 3, high: 120, spread: 20);
    }
    for (final (from, to, top, bottom) in const [
      (0, 240, 443, 458),
      (240, 330, 446, 474),
      (480, 660, 452, 490),
    ]) {
      ripples(
        canvas,
        frame,
        name,
        from: from,
        to: to,
        top: top,
        bottom: bottom,
        count: 16,
        color: 0xFF9CC8D0,
      );
    }
    _ferry(canvas, frame);
  }

  /// Charon takes a shade down the river, past the palace.
  void _ferry(Canvas canvas, SkyFrame frame) {
    final way = (frame.time * 0.025 + 0.2) % 1;
    final boat = art!['ferry'];
    part(
      canvas,
      boat,
      0,
      0,
      boat.width,
      boat.height,
      around(way * 180 - 4, frame),
      rowOf('land', 453, frame) -
          38 +
          (math.sin(frame.time * 1.4) * 1.2).round(),
      frame,
      opacity: (math.min(way, 1 - way) * 12).clamp(0.0, 1.0),
    );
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

  /// The near bank of the river: a column and the row where the sand begins.
  static const _bank = [
    (-150, 390),
    (-80, 402),
    (0, 406),
    (110, 419),
    (220, 412),
    (300, 397),
    (345, 389),
  ];

  /// The path past the Sphinx and the temples.
  static const _road = [(380, 424), (500, 419), (620, 415), (790, 419)];

  /// The way of the caravan, behind it.
  static const _dune = [(420, 407), (600, 403), (720, 404), (850, 407)];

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
      _smoke(canvas, frame);
      _glitter(canvas, frame);
      _sail(canvas, frame, 'boat_1', from: 0, line: 392, deck: 38);
      _sail(canvas, frame, 'boat_2', from: 143, line: 396, deck: 44);
      _sail(canvas, frame, 'boat_3', from: 286, line: 399, deck: 51);
    }
    if (name == 'land') {
      _caravan(canvas, frame);
      _walkers(canvas, frame);
    }
  }

  /// Smoke from the hearths of the town.
  void _smoke(Canvas canvas, SkyFrame frame) {
    for (final (x, y) in const [(12, 358), (289, 358)]) {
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
      final x = hash01(k, 21) * 460 - 135;
      const top = 384;
      final y = top + hash01(k, 22) * (_along(_bank, x) - top - 2);
      final shine = math.sin(frame.time * (1 + hash01(k, 23)) + k * 1.9);
      if (shine < 0.1) continue;
      block(
        canvas,
        around(x + math.sin(frame.time * 0.5 + k) * 3, frame),
        rowOf('land', y.round(), frame),
        1 + ((y - top) / 14 + hash01(k, 24) * 3).round(),
        1,
        Color(k % 3 == 0 ? 0xFFF4D9A4 : 0xFFA9C6C8),
        shine * 0.55,
        frame.pixel,
      );
    }
  }

  /// A boat that sails down the river, fades away and comes round again. It
  /// starts [from] so many columns on, floats on row [line] and its picture reaches [deck] rows up.
  void _sail(
    Canvas canvas,
    SkyFrame frame,
    String name, {
    required int from,
    required int line,
    required int deck,
  }) {
    final boat = art![name];
    const first = -125, last = 304;
    // All of them go equally fast, so that none sails through another.
    const speed = 3.6;
    final way = (from + frame.time * speed) % (last - first);
    final shown = math.min(way, last - first - way) / 24;
    final opacity = shown.clamp(0.0, 1.0);
    final x = around(first + way, frame);
    final water = rowOf('land', line, frame);
    // The sand is not wet.
    final depth = _along(_bank, first + way + boat.width / 2) - line - 1;
    final bob = (math.sin(frame.time * 1.1 + from) * 0.8).round();
    // Its image in the water, broken up by the ripples.
    for (var row = 0; row < 22; row++) {
      final source = deck - 1 - row * 2;
      if (source < 0 || row > depth) break;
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

  /// People on the path past the monuments.
  void _walkers(Canvas canvas, SkyFrame frame) {
    final first = _road.first.$1, last = _road.last.$1;
    for (var k = 0; k < 4; k++) {
      final way = (frame.time * (0.007 + 0.0015 * k) + k * 0.27) % 1;
      final x = first + (last - first) * (k.isEven ? way : 1 - way);
      final foot = rowOf('land', (_along(_road, x) + k * 2).round(), frame);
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
/// Samruk's golden egg on top and a serpent round its trunk, Kazakh yurts,
/// stone warriors, a lake, a golden eagle and a winged horse.
class TengriSky extends MythSky {
  TengriSky()
    : super(WorldId.tengri, const {'far': 0.03, 'land': 0.06, 'near': 0.12});

  @override
  int get ring => 1080;

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    final t = frame.time * 0.22;
    still(
      canvas,
      'eagle',
      around(110 + frame.time * 5 + math.sin(t) * 80, frame, wide: 100),
      skyRow(178, frame) + (math.cos(t * 1.7) * 18).round(),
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
    if (name == 'far') return _horse(canvas, frame);
    if (name == 'near') {
      // Down of the feather grass on the wind.
      specks(
        canvas,
        frame,
        count: 26,
        fall: 5,
        sway: 40,
        colors: const [0xFFFFFFFF, 0xFFFFF4C8],
      );
      butterflies(
        canvas,
        frame,
        name,
        440,
        count: 14,
        colors: const [0xFFFFD84A, 0xFFFFFFFF, 0xFFFF8A4A],
      );
      return;
    }
    for (final (x, y) in const [
      (34, 384),
      (60, 368),
      (104, 386),
      (330, 368),
      (356, 364),
      (958, 378),
      (988, 367),
    ]) {
      smoke(canvas, frame, name, x, y);
    }
    sparks(canvas, frame, name, 56, 414, count: 9, high: 32);
    smoke(canvas, frame, name, 55, 406, high: 60, lean: 18, opacity: 0.35);
    ripples(
      canvas,
      frame,
      name,
      from: 430,
      to: 680,
      top: 372,
      bottom: 396,
      count: 40,
      color: 0xFFE4F4FF,
    );
    // Cranes over the lake.
    birds(
      canvas,
      frame,
      name,
      560,
      300,
      count: 4,
      light: 0xFFFFFFFF,
      dark: 0xFF9AA8B8,
    );
    gleam(canvas, frame, name, const [(196, 164), (206, 172), (200, 178)]);
  }

  void _horse(Canvas canvas, SkyFrame frame) {
    final ride = MythSky.trip(frame.time, every: 17, time: 12);
    if (ride == null) return;
    final right = ride.trip.isEven;
    final way = ride.along * 354;
    final x = ride.trip * 160 + (right ? way - 80 : 270 - way);
    final y =
        skyRow(168, frame) -
        math.sin(ride.along * math.pi) * 60 +
        math.sin(frame.time * 6) * 2;
    for (var k = 1; k < 14; k++) {
      block(
        canvas,
        around(right ? x + 8 - k * 4 : x + 72 + k * 4, frame, wide: 140),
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
      around(x, frame, wide: 140),
      y.round(),
      frame,
      column: (frame.time * 7).floor() % 4,
      row: right ? 0 : 1,
      columns: 4,
      rows: 2,
    );
  }
}

// ── the Land of Spirits ───────────────────────────────────────────────────

/// A spring night: a great moon over a snowy cone, a gate in the lake, a
/// pagoda, a stair of gates that foxes guard, cherry trees, a bridge over
/// lotuses, lanterns on the water and souls.
class SpiritsSky extends MythSky {
  SpiritsSky()
    : super(WorldId.spirits, const {'far': 0.03, 'land': 0.06, 'near': 0.12});

  @override
  int get ring => 1080;

  static const _petals = [0xFFF4B4CC, 0xFFE088AC, 0xFFFFDCE8];

  /// Lanterns of stone and paper: where their light is.
  static const _lights = [
    (339, 402),
    (394, 402),
    (483, 404),
    (544, 411),
    (654, 410),
    (699, 397),
    (759, 401),
    (819, 394),
    (880, 402),
    (984, 432),
    (930, 390),
  ];

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'land') {
      for (final (from, to, top, bottom) in const [
        (-60, 285, 366, 450),
        (550, 655, 412, 440),
        (985, 1020, 416, 442),
      ]) {
        ripples(
          canvas,
          frame,
          name,
          from: from,
          to: to,
          top: top,
          bottom: bottom,
          count: (to - from) ~/ 5,
          color: 0xFFE8B4CC,
        );
      }
      _floating(canvas, frame);
      // Moths about the lanterns.
      for (var k = 0; k < _lights.length * 2; k++) {
        final (x, y) = _lights[k ~/ 2];
        final t = frame.time * (1.8 + hash01(k, 39)) + k;
        block(
          canvas,
          around(x + math.sin(t) * 9, frame),
          rowOf(name, y + (math.cos(t * 1.6) * 7).round(), frame),
          1,
          1,
          const Color(0xFFFFF2C0),
          0.9,
          frame.pixel,
        );
      }
      return;
    }
    if (name != 'near') return;
    // Hitodama, the souls, float about as small blue flames.
    for (var k = 0; k < 9; k++) {
      final t = frame.time * 0.16 + k * 1.7;
      still(
        canvas,
        'soul',
        around(k * 120 + 40 + math.sin(t * 1.9) * 20, frame, wide: 30),
        rowOf(
          name,
          240 + (hash01(k, 40) * 130 + math.cos(t * 2.3) * 14).round(),
          frame,
        ),
        frame,
        column: (frame.time * 6 + k).floor() % 4,
        columns: 4,
      );
    }
    // Fireflies low over the grass.
    for (var k = 0; k < 60; k++) {
      final glow = math.sin(frame.time * (0.6 + hash01(k, 45)) + k * 2.1);
      if (glow < 0) continue;
      block(
        canvas,
        around(
          hash01(k, 43) * ring + math.sin(frame.time * 0.3 + k) * 12,
          frame,
        ),
        rowOf(name, 440 + (hash01(k, 44) * 70).round(), frame),
        1,
        1,
        const Color(0xFFD8FF8C),
        glow,
        frame.pixel,
      );
    }
    specks(canvas, frame, count: 34, fall: 24, sway: 22, colors: _petals);
  }

  /// Lanterns drift on the lake to light the way of the spirits.
  void _floating(Canvas canvas, SkyFrame frame) {
    for (var k = 0; k < 5; k++) {
      final way = (frame.time * 2 + k * 62) % 300;
      final shown = (math.min(way, 300 - way) / 16).clamp(0.0, 1.0);
      final x = around(way - 40, frame);
      final y =
          rowOf('land', 400 + (hash01(k, 34) * 26).round(), frame) +
          (math.sin(frame.time * 1.2 + k * 2) * 1.3).round();
      final lamp = art!['lantern'];
      part(
        canvas,
        lamp,
        0,
        0,
        lamp.width,
        lamp.height,
        x,
        y,
        frame,
        opacity: shown,
      );
      for (var ripple = 0; ripple < 4; ripple++) {
        block(
          canvas,
          x + 1 + (math.sin(frame.time * 3 + ripple + k) * 1.5).round(),
          y + 19 + ripple * 3,
          11 - ripple * 2,
          1,
          const Color(0xFFFFC46A),
          (0.6 - ripple * 0.13) * shown,
          frame.pixel,
        );
      }
    }
  }
}

// ── the City of the Sun ───────────────────────────────────────────────────

/// Tenochtitlan at dawn: the Great Temple with the Sun Stone in the sky over
/// it, whose ring of days turns, the feathered serpent winding across, the
/// gardens on the lake, a smoking mountain and the market.
class SunSky extends MythSky {
  SunSky()
    : super(WorldId.sun, const {'far': 0.03, 'land': 0.06, 'near': 0.12});

  @override
  int get ring => 1080;

  static const _braziers = [
    (66, 396),
    (98, 408),
    (172, 408),
    (232, 394),
    (307, 394),
    (996, 400),
    (103, 290),
    (131, 290),
    (143, 290),
    (170, 290),
  ];

  @override
  void behind(Canvas canvas, SkyFrame frame) {
    // The rim moves in ticks, like the hands of a clock.
    final beat = (frame.time * 1.5).floor() % 24;
    still(
      canvas,
      'wheel',
      around(135 - 86, frame, wide: 180),
      skyRow(74, frame),
      frame,
      column: beat % 6,
      row: beat ~/ 6,
      columns: 6,
      rows: 4,
    );
    _serpent(canvas, frame);
  }

  @override
  void among(Canvas canvas, SkyFrame frame, String name) {
    if (name == 'far') {
      // Popocatepetl, the mountain that smokes.
      smoke(
        canvas,
        frame,
        name,
        514,
        250,
        high: 110,
        lean: 30,
        size: 13,
        color: 0xFFA88C7C,
      );
      return;
    }
    if (name == 'near') {
      butterflies(
        canvas,
        frame,
        name,
        456,
        count: 20,
        colors: const [0xFFFF8A2C, 0xFFFFC23C, 0xFFF4F0E0],
      );
      return;
    }
    for (final (x, y) in _braziers) {
      sparks(canvas, frame, name, x, y, count: 4, high: 20, spread: 5);
    }
    ripples(
      canvas,
      frame,
      name,
      from: 490,
      to: 680,
      top: 398,
      bottom: 408,
      count: 22,
      color: 0xFFFFE8B8,
    );
    // Macaws about the ceiba.
    birds(
      canvas,
      frame,
      name,
      885,
      260,
      count: 4,
      wide: 60,
      high: 34,
      light: 0xFF2C8CF0,
      dark: 0xFFE8402E,
    );
    gleam(canvas, frame, name, const [(135, 440), (128, 446), (142, 446)]);
  }

  /// The feathered serpent: a wave of green scales with a gold belly and a
  /// crest of red and blue plumes.
  void _serpent(Canvas canvas, SkyFrame frame) {
    final ride = MythSky.trip(frame.time, every: 21, time: 16, first: 1);
    if (ride == null) return;
    const links = 66;
    final right = ride.trip.isEven;
    final way = right ? 1 : -1;
    // It crosses where the ball will have turned the view by then.
    final lead = ride.along * 460 - 20;
    final from = ride.trip * 200;
    for (var i = links; i >= 0; i--) {
      final back = lead - i * 2.4;
      final x = right ? back : 270 - back;
      final y =
          skyRow(176, frame) +
          math.sin(back * 0.045 - frame.time * 0.6) * 22 +
          math.sin(back * 0.021) * 14;
      final r = i < 3 ? 5.0 : 4.6 * (1 - i / (links * 1.15));
      final size = math.max(2, (r * 2).round());
      final px = around(from + x - r, frame, wide: 200);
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
