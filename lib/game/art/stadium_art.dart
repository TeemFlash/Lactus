import 'dart:math' as math;

import 'island_pixels.dart' show PixelImage;

/// Pixel art of the Wizard Stadium: the field of a flying broom sport on a
/// summer day. The stands, the pitch and the rings are one big picture in
/// `stadium_scene.dart`; this file holds the colours of the stadium and
/// its teams, the flags on its towers and the riders on their brooms. Pure
/// Dart, in art pixels. It is an original design of a fairy-tale sport,
/// with none of any book's or film's names, emblems or colours.

/// The grass of the pitch, under the start of the climb.
const stadiumGround = [
  0xFF9AE28A,
  0xFF5CB866,
  0xFF46A052,
  0xFF388A44,
  0xFF2C7036,
  0xFF22582A,
];

/// The sky on a clear summer day, top to bottom: deep blue overhead,
/// paler towards the mountains.
const stadiumDay = [
  0xFF2850C4,
  0xFF2E5ACC,
  0xFF3564D4,
  0xFF3D70DA,
  0xFF487EE0,
  0xFF548CE6,
  0xFF639CEC,
  0xFF76AEF2,
  0xFF8EC0F6,
];

/// The air at the horizon, which the far mountains fade into.
const stadiumHaze = 0xFFA6D2F6;

int _mix(int a, int b, double t) {
  final k = t.clamp(0.0, 1.0);
  int channel(int shift) {
    final x = (a >> shift) & 255;
    final y = (b >> shift) & 255;
    return (x + (y - x) * k).round() & 255;
  }

  return 0xFF000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
}

/// The shape sewn on a team's cloth.
enum StadiumEmblem { star, sun, crescent, diamond, ring }

final _starOutline = [
  for (var i = 0; i < 10; i++)
    (
      math.sin(i * math.pi / 5) * (i.isEven ? 1.0 : 0.42),
      -math.cos(i * math.pi / 5) * (i.isEven ? 1.0 : 0.42),
    ),
];

/// Whether [emblem] covers the point ([u], [v]) of a square running from
/// -1 to 1 each way, y down: a five-pointed star, a sun with eight rays, a
/// crescent opening to the right, a tall diamond or a ring.
bool emblemCovers(StadiumEmblem emblem, double u, double v) {
  final r = math.sqrt(u * u + v * v);
  switch (emblem) {
    case StadiumEmblem.star:
      var inside = false;
      for (var i = 0, j = 9; i < 10; j = i++) {
        final (xi, yi) = _starOutline[i];
        final (xj, yj) = _starOutline[j];
        if ((yi > v) != (yj > v) && u < (xj - xi) * (v - yi) / (yj - yi) + xi) {
          inside = !inside;
        }
      }
      return inside;
    case StadiumEmblem.sun:
      if (r < 0.5) return true;
      return r > 0.64 && r < 1 && math.cos(8 * math.atan2(v, u)) > 0.45;
    case StadiumEmblem.crescent:
      final dx = u - 0.42;
      final dy = v + 0.1;
      return r < 0.95 && dx * dx + dy * dy > 0.5;
    case StadiumEmblem.diamond:
      return u.abs() * 1.3 + v.abs() < 1;
    case StadiumEmblem.ring:
      return r < 0.95 && r > 0.56;
  }
}

/// The colours of a team of the stadium: its cloth, chequered with a
/// second colour, the tiles of its roofs and its [emblem], sewn on the
/// cloth in the colour [mark].
class StadiumTeam {
  const StadiumTeam(this.cloth, this.check, this.roof, this.mark, this.emblem);

  final int cloth;
  final int check;
  final int roof;
  final int mark;
  final StadiumEmblem emblem;
}

/// The teams whose colours hang round the stadium: teal and sand with a
/// gold star (the stadium's own), orange and chocolate with a sun, violet
/// and gold with a crescent, sky blue and white with a diamond, and rose
/// and cream with a ring.
const stadiumTeams = [
  StadiumTeam(
    0xFF1F8C7A,
    0xFFE6D8B6,
    0xFF176252,
    0xFFF0C850,
    StadiumEmblem.star,
  ),
  StadiumTeam(
    0xFFE87A2A,
    0xFF5A3422,
    0xFFB04C1A,
    0xFFFFE6B8,
    StadiumEmblem.sun,
  ),
  StadiumTeam(
    0xFF6E48BE,
    0xFFF0CA54,
    0xFF4A2C88,
    0xFFF0CA54,
    StadiumEmblem.crescent,
  ),
  StadiumTeam(
    0xFF2F6CC8,
    0xFFEEF4FF,
    0xFF214E9E,
    0xFFEEF4FF,
    StadiumEmblem.diamond,
  ),
  StadiumTeam(
    0xFFCC4478,
    0xFFFCE6EE,
    0xFF8A2A50,
    0xFFFCE6EE,
    StadiumEmblem.ring,
  ),
];

const _woodLight = 0xFFD49A62;
const _wood = 0xFFAE7444;
const _woodDark = 0xFF5E3A20;
const _gold = 0xFFF0C850;
const _goldDark = 0xFFB07A22;

/// The flag on top of a tower, flapping in the wind from the left, with a
/// swallowtail at its free end: [frame] 0 to 2; [color] with a stripe of
/// [trim] along the middle.
PixelImage towerFlag(int frame, int color, int trim) {
  const w = 22;
  const h = 12;
  final image = PixelImage(w, h);
  final light = _mix(color, 0xFFFFFFFF, 0.32);
  final dark = _mix(color, 0xFF000000, 0.28);
  final edge = _mix(color, 0xFF000000, 0.55);
  for (var x = 0; x < w; x++) {
    final phase = x * 0.42 - frame * 2.1;
    final wave = (math.sin(phase) * (0.3 + x / w) * 1.8).round();
    final fold = math.cos(phase);
    // The swallowtail: a notch in the middle rows near the free end.
    final notch = x < w - 6 ? -1 : (x - (w - 6)) ~/ 2;
    for (var y = 0; y < 7; y++) {
      if (notch >= 0 && (y - 3).abs() <= notch) continue;
      var c = switch (y) {
        0 => light,
        6 => edge,
        3 => trim,
        _ => y > 3 ? dark : color,
      };
      if (x == w - 1 || (notch >= 0 && (y - 3).abs() == notch + 1)) {
        c = _mix(c, 0xFF000000, 0.3);
      }
      if (fold > 0.55) c = _mix(c, 0xFFFFFFFF, 0.12);
      if (fold < -0.55) c = _mix(c, 0xFF000000, 0.14);
      image.put(x, y + 2 + wave, c);
    }
  }
  return image;
}

/// A rider on a flying broom, leaning into the flight to the right: a
/// pointed hat with a wide brim, a scarf and a cape streaming behind, the
/// straw of the broom at the back. [frame] 0 or 1 flutters the cape and
/// the scarf.
PixelImage broomRider(
  int frame, {
  required int robe,
  required int hat,
  required int scarf,
  required int hair,
}) {
  const w = 28;
  const h = 18;
  final image = PixelImage(w, h);
  void put(int x, int y, int c) => image.put(x, y, c);
  const straw = 0xFFDCAE52;
  const strawDark = 0xFF9C6E2C;
  const skin = 0xFFF2C8A0;
  final robeDark = _mix(robe, 0xFF000000, 0.4);
  final robeLight = _mix(robe, 0xFFFFFFFF, 0.25);
  final hatLight = _mix(hat, 0xFFFFFFFF, 0.25);
  final hatDark = _mix(hat, 0xFF000000, 0.4);
  // The broom: a handle along the bottom with straw at the back.
  for (var x = 6; x < w; x++) {
    put(x, 13, _woodLight);
    put(x, 14, _woodDark);
  }
  put(w - 1, 13, _wood);
  for (var x = 0; x < 8; x++) {
    final spread = 1 + (7 - x) ~/ 2;
    for (var y = 13 - spread; y <= 14 + spread; y++) {
      put(x, y, (x + y).isEven ? straw : strawDark);
    }
  }
  put(8, 13, _gold);
  put(8, 14, _goldDark);
  // The cape, streaming out behind from the shoulders.
  for (var i = 0; i < 8; i++) {
    final y = 8 + i ~/ 3 + (frame == 0 ? (i ~/ 3) % 2 : -((i ~/ 4) % 2));
    put(11 - i, y, robeDark);
    put(11 - i, y + 1, robe);
    if (i < 5) put(11 - i, y + 2, robeDark);
  }
  // Legs along the handle and a boot.
  for (var x = 11; x < 19; x++) {
    put(x, 12, robeDark);
  }
  put(19, 12, 0xFF3A2418);
  put(19, 11, 0xFF3A2418);
  // The body, leaning forward.
  for (var y = 7; y < 12; y++) {
    final lean = (12 - y) ~/ 2;
    for (var x = 11 + lean; x < 16 + lean; x++) {
      put(x, y, x == 11 + lean ? robeDark : (y < 9 ? robeLight : robe));
    }
  }
  // Arms forward to the handle.
  for (var x = 16; x < 21; x++) {
    put(x, 9 + (x - 16) ~/ 2, robe);
  }
  put(21, 12, skin);
  // The head, with hair falling back under the hat.
  for (var y = 5; y < 7; y++) {
    for (var x = 15; x < 19; x++) {
      put(x, y, skin);
    }
  }
  put(14, 5, hair);
  put(14, 6, hair);
  put(13, 7, hair);
  put(18, 6, 0xFF3A2418);
  // A scarf at the neck, its end flying back.
  for (var x = 14; x < 19; x++) {
    put(x, 7, scarf);
  }
  for (var i = 0; i < 4; i++) {
    put(13 - i, 7 + (frame == 0 ? i % 2 : (i + 1) % 2), scarf);
  }
  // The pointed hat: a wide brim and a tall crown bent back at its tip.
  for (var x = 12; x < 22; x++) {
    put(x, 4, x == 12 || x == 21 ? hatDark : hat);
  }
  for (var x = 14; x < 19; x++) {
    put(x, 3, x < 16 ? hatLight : hat);
  }
  for (var x = 14; x < 18; x++) {
    put(x, 2, x < 15 ? hatLight : hat);
  }
  put(14, 1, hatLight);
  put(15, 1, hat);
  put(13, 0, hat);
  put(14, 0, hatDark);
  put(16, 3, _gold);
  return image;
}

/// The colours of the wizards who chase the ball in the stadium: a robe,
/// a pointed hat, a striped scarf and their hair.
const chaserRobes = [
  (robe: 0xFF5C3A9E, hat: 0xFF3E2470, scarf: 0xFFEA8030, hair: 0xFFB8642A),
  (robe: 0xFF2A3E74, hat: 0xFF1E2A54, scarf: 0xFF2A9A8A, hair: 0xFF3A2418),
  (robe: 0xFF3A3446, hat: 0xFF26222E, scarf: 0xFFD24C7E, hair: 0xFFF0D890),
];

/// A wizard of the chase on a broom, flying to the right: a pointed hat
/// with a wide brim and a gold star, a face with an eye, hair streaming
/// back, a striped scarf and a cape flying out behind, a boot on the
/// handle and the straw of the broom bound in gold at the back. [frame] 0
/// or 1 flutters the cape, the hair and the scarf; 2 points a wand ahead,
/// to aim. 56 by 36 pixels, the rider in the middle.
PixelImage chaserSprite(
  int frame, {
  required int robe,
  required int hat,
  required int scarf,
  required int hair,
}) {
  const w = 56;
  const h = 36;
  final image = PixelImage(w, h);
  void put(int x, int y, int c) => image.put(x, y, c);
  const skin = 0xFFF2C8A0;
  const skinShade = 0xFFD9A47A;
  const eye = 0xFF22160E;
  const boot = 0xFF3A2418;
  const bootLight = 0xFF664228;
  const straw = 0xFFDCAE52;
  const strawLight = 0xFFF2CE72;
  const strawDark = 0xFF9C6E2C;
  final robeLight = _mix(robe, 0xFFFFFFFF, 0.25);
  final robeDark = _mix(robe, 0xFF000000, 0.38);
  final robeDeep = _mix(robe, 0xFF000000, 0.6);
  final hatLight = _mix(hat, 0xFFFFFFFF, 0.3);
  final hatDark = _mix(hat, 0xFF000000, 0.42);
  final scarfLight = _mix(scarf, 0xFFFFFFFF, 0.55);
  final hairDark = _mix(hair, 0xFF000000, 0.3);
  final flap = frame == 1 ? 1 : 0;

  // The broom: a handle rising a little to the front, and the straw
  // fanning out behind, ragged at the tips, bound in gold.
  int handle(int x) => 27 - ((x - 16) * 2 / 39).round();
  for (var x = 16; x < w; x++) {
    put(x, handle(x), _woodLight);
    put(x, handle(x) + 1, _woodDark);
  }
  put(w - 1, handle(w - 1), _wood);
  for (var x = 0; x < 18; x++) {
    final spread = 2 + ((17 - x) * 0.42).round();
    final top = 27 - (spread * 0.6).round();
    final bottom = 27 + (spread * 0.75).round();
    for (var y = top; y <= bottom; y++) {
      if (x < 3 && (x * 7 + y * 13) % 5 == 0) continue;
      final k = (x + y * 2) % 3;
      put(x, y, k == 0 ? strawLight : (k == 1 ? straw : strawDark));
    }
  }
  for (var x = 15; x < 19; x++) {
    for (var y = handle(16) - 2; y <= handle(16) + 3; y++) {
      put(x, y, x == 15 ? 0xFFFFF0A8 : (x == 18 ? _goldDark : _gold));
    }
  }
  // The cape, streaming out behind from the shoulders.
  for (var i = 0; i < 20; i++) {
    final wave = (math.sin(i * 0.55 + flap * 2.4) * 1.2).round();
    final top = 14 + (i * 0.3).round() + wave;
    final thick = 5 - i ~/ 6;
    for (var t = 0; t < thick; t++) {
      put(
        26 - i,
        top + t,
        t == 0 ? robe : (t == thick - 1 ? robeDeep : robeDark),
      );
    }
  }
  // The leg along the handle and the boot on it, toe forward.
  for (var x = 24; x < 37; x++) {
    for (var y = 21 + (x > 33 ? 1 : 0); y < handle(x); y++) {
      put(x, y, y == 21 ? robe : robeDark);
    }
  }
  for (var y = 20; y <= 25; y++) {
    for (var x = 36; x <= 39; x++) {
      put(x, y, x == 36 || y == 20 ? bootLight : boot);
    }
  }
  for (var x = 40; x <= 41; x++) {
    put(x, 24, boot);
    put(x, 25, boot);
  }
  // The body, leaning into the flight, belted.
  for (var y = 13; y <= 23; y++) {
    final t = (y - 13) / 10;
    final left = (27 - 4 * t).round();
    final right = (34 - 2 * t).round();
    for (var x = left; x <= right; x++) {
      var c = x == left
          ? robeDark
          : (x >= right - 1 ? robeDark : (x > left + 3 ? robeLight : robe));
      if (y == 20) c = x.isEven ? 0xFF6E4428 : 0xFF4A2C18;
      put(x, y, c);
    }
  }
  put(31, 20, _gold);
  // The arm: on the handle, or pointing a wand ahead to aim.
  if (frame == 2) {
    for (var i = 0; i <= 12; i++) {
      final y = 15 - (i * 0.25).round();
      put(32 + i, y, robe);
      put(32 + i, y + 1, robeDark);
    }
    put(45, 12, skin);
    put(46, 12, skin);
    put(45, 13, skinShade);
    for (var i = 0; i < 6; i++) {
      put(47 + i, 11 - i ~/ 2, 0xFF6E4428);
    }
    put(53, 8, 0xFFFFF4C0);
    put(40, 24, skin);
    put(41, 23, skinShade);
  } else {
    for (var i = 0; i <= 10; i++) {
      final y = 15 + (i * 0.85).round();
      put(31 + i, y, robe);
      put(31 + i, y + 1, robeDark);
    }
    put(42, 23, skin);
    put(43, 23, skin);
    put(42, 24, skinShade);
    put(43, 24, skinShade);
  }
  // The head: a face in profile with an eye, a nose and a blush.
  for (var y = 7; y <= 12; y++) {
    for (var x = 31; x <= 37; x++) {
      if (x == 37 && (y == 7 || y == 12)) continue;
      put(x, y, x >= 36 && y >= 10 ? skinShade : skin);
    }
  }
  put(38, 9, skin);
  put(38, 10, skinShade);
  put(35, 9, eye);
  put(35, 10, eye);
  put(34, 11, 0xFFF0A0A0);
  for (var x = 31; x <= 37; x++) {
    put(x, 7, skinShade);
  }
  // Hair under the hat, streaming back.
  for (var y = 7; y <= 12; y++) {
    put(29, y, hairDark);
    put(30, y, hair);
  }
  put(31, 8, hair);
  for (var i = 0; i < 4; i++) {
    for (var y = 9 + i * 2; y <= 13 + i; y++) {
      put(28 - i, y + flap, i.isEven ? hair : hairDark);
    }
  }
  // A striped scarf round the neck, its end flying back.
  for (var x = 30; x <= 37; x++) {
    put(x, 13, x.isEven ? scarf : scarfLight);
    put(x, 14, scarf);
  }
  for (var i = 0; i < 12; i++) {
    final y = 14 + (i * 0.2).round() + ((i + flap * 2) % 4 < 2 ? 0 : 1);
    final c = (i ~/ 2).isEven ? scarf : scarfLight;
    put(29 - i, y, c);
    put(29 - i, y + 1, _mix(c, 0xFF000000, 0.25));
  }
  // The pointed hat: a wide brim, a band and a crown bent back at its tip,
  // with a gold star.
  for (var x = 25; x <= 42; x++) {
    put(x, 6, x <= 26 || x >= 41 ? hatDark : hat);
  }
  for (final (y, left, right) in const [
    (5, 29, 37),
    (4, 29, 36),
    (3, 28, 35),
    (2, 27, 34),
    (1, 26, 32),
    (0, 23, 29),
  ]) {
    for (var x = left; x <= right; x++) {
      put(x, y, x <= left + 1 ? hatLight : (x >= right - 1 ? hatDark : hat));
    }
  }
  for (var x = 29; x <= 37; x++) {
    put(x, 5, scarf);
  }
  for (final (x, y) in const [(33, 1), (32, 2), (33, 2), (34, 2), (33, 3)]) {
    put(x, y, _gold);
  }
  return image;
}
