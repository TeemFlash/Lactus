import 'island_pixels.dart';
import 'myth_islands.dart';

/// The islands of the World of Fitness. They are gear, not land: bodies of
/// coloured plastic in flat shapes under a mat, a belt or tiles.

const _shade = [
  0xFFB48CF0,
  0xFF9468DC,
  0xFF7A50C4,
  0xFF6440A8,
  0xFF50328A,
  0xFF3E266E,
  0xFF2C1A52,
];

/// A rubber mat over a pile of weight plates.
const gymIslands = IslandPalette(
  grassOutline: 0xFF1E1236,
  grass: [
    0xFF8A7CB4,
    0xFF6C5C9C,
    0xFF54457F,
    0xFF443668,
    0xFF352A54,
    0xFF281E42,
  ],
  soil: _shade,
  soilOutline: 0xFF1E1236,
  rock: [0xFFFFFFFF, 0xFFD0DAEC, 0xFF98A4BC, 0xFF64708C],
  rockOutline: 0xFF2C3044,
  root: [0xFFE0E8F4, 0xFF98A4BC, 0xFF64708C],
  flowers: [(0xFFFFDC4C, 0xFFFFFFFF)],
);

/// A running belt over a bright frame.
const trackIslands = IslandPalette(
  grassOutline: 0xFF181428,
  grass: [
    0xFF5C5874,
    0xFF46425E,
    0xFF38344E,
    0xFF2E2A42,
    0xFF242036,
    0xFF1A172A,
  ],
  soil: [
    0xFFFFB070,
    0xFFFC8850,
    0xFFF06C40,
    0xFFD85434,
    0xFFB4402C,
    0xFF8C3028,
    0xFF642424,
  ],
  soilOutline: 0xFF38141C,
  rock: [0xFFFFFFFF, 0xFFDCE0EC, 0xFFACB4C8, 0xFF7C84A0],
  rockOutline: 0xFF34384C,
  root: [0xFFFFDC4C, 0xFFE0A81C, 0xFFA07010],
  flowers: [(0xFFFF6AA8, 0xFFFFFFFF)],
);

/// A jumping mat with soft pads in the stripes of a fair.
const bounceIslands = IslandPalette(
  grassOutline: 0xFF0C3A5C,
  grass: [
    0xFFB4FFF4,
    0xFF64ECE0,
    0xFF34CCCC,
    0xFF20A8B4,
    0xFF188498,
    0xFF12607C,
  ],
  soil: [
    0xFF9CB4FF,
    0xFF7490F8,
    0xFF5870E8,
    0xFF4858CC,
    0xFF3A44A8,
    0xFF2E3484,
    0xFF222460,
  ],
  soilOutline: 0xFF1A1448,
  rock: [0xFFFFE88C, 0xFFFFCC3C, 0xFFF09C20, 0xFFB46814],
  rockOutline: 0xFF54300C,
  root: [0xFFFF9CC8, 0xFFF0508C, 0xFFA82C64],
  flowers: [(0xFFFF6AA8, 0xFFFFDC4C)],
);

/// A wet edge of stone over small tiles.
const poolIslands = IslandPalette(
  grassOutline: 0xFF14466C,
  grass: [
    0xFFFFFFFF,
    0xFFF0FAFF,
    0xFFDCEEF8,
    0xFFBCD8EA,
    0xFF90B8D4,
    0xFF6894B8,
  ],
  soil: [
    0xFFE4FCFF,
    0xFFB8F0F8,
    0xFF84DCEC,
    0xFF54C0DC,
    0xFF349CC4,
    0xFF2478A4,
    0xFF185680,
  ],
  soilOutline: 0xFF123C60,
  rock: [0xFFFFB0A8, 0xFFF4585C, 0xFFCC2A34, 0xFF8C1C28],
  rockOutline: 0xFF480E18,
  root: [0xFFFFDC4C, 0xFFE0A81C, 0xFFA07010],
  flowers: [(0xFFFFDC4C, 0xFFF0702C)],
);

/// A ledge of the climbing wall, in facets.
const summitIslands = IslandPalette(
  grassOutline: 0xFF4C1038,
  grass: [
    0xFFFFB4D0,
    0xFFFC80AC,
    0xFFF0508C,
    0xFFD03874,
    0xFFA82C64,
    0xFF802050,
  ],
  soil: [
    0xFFFFFFFF,
    0xFFF0F0F4,
    0xFFD8DCE8,
    0xFFBCC4D8,
    0xFF98A4C0,
    0xFF7480A0,
    0xFF545E80,
  ],
  soilOutline: 0xFF343858,
  rock: [0xFFB4F8EC, 0xFF3CD4C8, 0xFF1CA8A4, 0xFF0C6C78],
  rockOutline: 0xFF083840,
  root: [0xFFFFDC4C, 0xFFE0A81C, 0xFFA07010],
  flowers: [(0xFF9C64E8, 0xFFFFDC4C)],
);

/// [color] with its light cut down to [by].
int shadeOf(int color, double by) {
  int part(int shift) => (((color >> shift) & 255) * by).round() << shift;
  return 0xFF000000 | part(16) | part(8) | part(0);
}

/// How the body of an island of a fitness [style] is painted: the colour at
/// column x and row y below the cap. Null for every other style.
int Function(int x, int y, int seed)? gearPaint(IslandStyle style) =>
    switch (style) {
      IslandStyle.gym => _plates,
      IslandStyle.track => _frame,
      IslandStyle.bounce => _pads,
      IslandStyle.pool => _tiles,
      IslandStyle.summit => _facets,
      _ => null,
    };

/// Weight plates one on another, each a colour of its own.
int _plates(int x, int y, int seed) {
  const colors = [0xFFF4485C, 0xFFFFD040, 0xFF4C8CF4, 0xFF30C4B8, 0xFFFF8C3C];
  final plate = y ~/ 5;
  final color = colors[(plate * 2 + seed) % colors.length];
  return switch (y % 5) {
    0 => shadeOf(0xFFFFFFFF, 0.96),
    4 => shadeOf(color, 0.6),
    _ => color,
  };
}

/// The frame of a treadmill: a white stripe, then slanting bars.
int _frame(int x, int y, int seed) {
  if (y == 2 || y == 3) return 0xFFFFFFFF;
  if (y < 2) return 0xFFFC8850;
  return (x + y) % 14 < 5 ? 0xFFFFD040 : 0xFFF06C40;
}

/// Upright stripes like those of an awning.
int _pads(int x, int y, int seed) {
  const colors = [0xFFF0508C, 0xFFFFFFFF, 0xFF7048D0, 0xFFFFD040];
  final color = colors[(x + seed) ~/ 7 % colors.length];
  return (x + seed) % 7 == 6 ? shadeOf(color, 0.72) : color;
}

/// White and blue tiles with a dark joint.
int _tiles(int x, int y, int seed) {
  if (x % 5 == 4 || y % 5 == 4) return 0xFF3C94BC;
  final blue = (x ~/ 5 + y ~/ 5).isEven;
  final wet = x % 5 == 0 && y % 5 == 0;
  return wet ? 0xFFFFFFFF : (blue ? 0xFF54C0DC : 0xFFE4FCFF);
}

/// Slanting facets with holds screwed into them.
int _facets(int x, int y, int seed) {
  const holds = [0xFFF0508C, 0xFFFFD040, 0xFF4C8CF4, 0xFF7CC83C, 0xFF9C64E8];
  final column = (x + 2) ~/ 9;
  final row = (y + 1) ~/ 7;
  final own = (column * 7 + row * 13 + seed) % 11;
  final dx = (x + 2) % 9 - 3 - own % 3;
  final dy = (y + 1) % 7 - 3;
  if (own < 8 && dx >= 0 && dx < 3 && dy >= 0 && dy < 2) {
    final color = holds[own % holds.length];
    return dy == 0 ? color : shadeOf(color, 0.7);
  }
  final up = (x + y + seed) ~/ 11;
  final down = (x - y + 400 + seed) ~/ 11;
  return const [
    0xFFFFFFFF,
    0xFFD4DAE8,
    0xFF3CD4C8,
    0xFFECEEF4,
  ][(up * 3 + down * 5) % 4];
}

const _inks = {
  'k': 0xFF1E1830,
  'K': 0xFF443C60,
  'h': 0xFFFFFFFF,
  's': 0xFFD0DAEC,
  'S': 0xFF8C98B4,
  'r': 0xFFF4485C,
  'R': 0xFFA82838,
  'y': 0xFFFFDC4C,
  'Y': 0xFFE0A01C,
  'o': 0xFFFF8C3C,
  'O': 0xFFC05820,
  'p': 0xFFFF6AA8,
  'P': 0xFFC02C6C,
  'v': 0xFF9C64E8,
  'V': 0xFF5E34A8,
  'b': 0xFF5C9CFC,
  'B': 0xFF2858BC,
  't': 0xFF3CD4C8,
  'T': 0xFF148C90,
  'g': 0xFFA4E04C,
  'G': 0xFF5C9C20,
};

const _barbell = Sprite([
  '..rr.........bb..',
  '.rrrR.......bbbB.',
  '.rhrR.......bhbB.',
  'srhrRsssssssbhbBs',
  'SrhrRSSSSSSSbhbBS',
  '.rhrR.......bhbB.',
  '.rrrR.......bbbB.',
  '..RR.........BB..',
], _inks);

const _kettlebell = Sprite([
  '..oooo..',
  '.oO..oO.',
  '.oO..oO.',
  '..ooooO.',
  '.ohhoooO',
  'ohooooOO',
  'ooohhooO',
  'ooohhoOO',
  '.ooooOO.',
], _inks);

const _dumbbell = Sprite([
  'tt.....tt',
  'htT...htT',
  'htTssshtT',
  'htTSSShtT',
  'ttT...ttT',
], _inks);

/// A bag to punch on its stand.
const _bag = Sprite([
  'SSSSSSS...',
  'S....k....',
  'S...rrrR..',
  'S..rhrrrR.',
  'S..rhrrrR.',
  'S..hhhhsS.',
  'S..rhrrrR.',
  'S..rrrrrR.',
  'S...RRRR..',
  'S.........',
  'SSSSSS....',
], _inks);

const _ball = Sprite([
  '..vvvv..',
  '.vhhvvv.',
  'vhhvvvvV',
  'vvvvvvvV',
  'yyyyyyyY',
  'vvvvvvVV',
  '.vvvvVV.',
  '..VVVV..',
], _inks);

const _hurdle = Sprite([
  'hhpphhpphhp',
  'hhpphhpphhp',
  'S.........S',
  'S.........S',
  'S.........S',
  'SSS.....SSS',
], _inks);

const _shoe = Sprite([
  'bbb........',
  'bbbb.......',
  'bbbbhb.....',
  'bbybbhbb...',
  'bbbybbbbbb.',
  'BBBBBBBBBBB',
  'hhhhhhhhhhh',
  '.ss.ss.ss..',
], _inks);

const _stopwatch = Sprite([
  '....rr....',
  '....SS....',
  '..yyyyyY..',
  '.yhhhhhhY.',
  'yhhhkhhhhY',
  'yhhhkhhhhY',
  'yhhhkkkhhY',
  'yhhhhhhhhY',
  '.yhhhhhhY.',
  '..YYYYYY..',
], _inks);

const _flask = Sprite([
  '..s..',
  '.pp..',
  '.ppP.',
  'ttttT',
  'thttT',
  'hhhhs',
  'thttT',
  'thttT',
  '.TTT.',
], _inks);

const _cone = Sprite([
  '...o...',
  '..ooO..',
  '..hhs..',
  '.oooOO.',
  '.hhhss.',
  'oooooOO',
], _inks);

const _smallTrampoline = Sprite([
  '..p............p.',
  '.pppyyyyyyyyyppPp',
  '.PPPkkkkkkkkkPPP.',
  '..S.S.......S.S..',
  '..S.S.......S.S..',
], _inks);

const _foam = Sprite([
  '......tttT...',
  '......tttT...',
  '.ppP..tttT...',
  '.ppP..TTTT...',
  'yyyYooooOgggG',
  'yyyYooooOgggG',
  'yyyYooooOgggG',
  'YYYYOOOOOGGGG',
], _inks);

/// A basket on its post.
const _basket = Sprite([
  'hhhhhhh...',
  'hrrrrrh...',
  'hrhhhrh...',
  'hhhhhhooo.',
  '...S..hsh.',
  '...S...h..',
  '...S......',
  '...S......',
  '...S......',
  '...S......',
  '..SSS.....',
], _inks);

const _starBall = Sprite([
  '..rrrr..',
  '.rhyrrR.',
  'rryyyrrR',
  'ryyyyyrR',
  'rryyyrrR',
  '.ryrYRR.',
  '..RRRR..',
], _inks);

const _duck = Sprite([
  '....yyy...',
  '...yyyyy..',
  '...yykyyoo',
  '...yyyyyO.',
  'y..yyyyY..',
  'yyyyyyyyY.',
  'yyYYYyyyY.',
  'yyyYYYyyY.',
  '.YYYYYYY..',
], _inks);

const _floatRing = Sprite([
  '..rrhh...',
  '.rrhhhr..',
  'rr....rR.',
  'hh....hs.',
  'hh....hs.',
  'rr....rR.',
  '.rRhhsR..',
  '..RRss...',
], _inks);

const _ladder = Sprite([
  '.sss..sss.',
  's..S.s..S.',
  '...S....S.',
  '...SssssS.',
  '...S....S.',
  '...SssssS.',
  '...S....S.',
  '...SssssS.',
], _inks);

const _goggles = Sprite([
  '.ppp..ppp.',
  'phttppthtp',
  'pttTppttTp',
  '.PPP..PPP.',
], _inks);

const _trophy = Sprite([
  '.yyyyyyyY.',
  'yyhyyyyYYY',
  'y.hyyyyY.Y',
  'yyhyyyyYYY',
  '..hyyyyY..',
  '...yyyY...',
  '....yY....',
  '....yY....',
  '..BBBBBB..',
  '..bbbbbB..',
], _inks);

const _podium = Sprite([
  '.....hhhhh.....',
  '.....hhyhs.....',
  'ttttthhyhs.....',
  'tthttthyhsooooo',
  'tthhtthhhsohoho',
  'tttttthhhsooooo',
  'TTTTTTSSSSOOOOO',
], _inks);

const _chalk = Sprite([
  '.hhhh.',
  'hhhhhs',
  'vvvvvV',
  'yyyyyY',
  'vvvvvV',
  'vvvvvV',
  '.VVVV.',
], _inks);

const _flagPole = Sprite([
  'Spp....',
  'Spppp..',
  'Spppppp',
  'SppppP.',
  'SpPP...',
  'S......',
  'S......',
  'S......',
], _inks);

const _ropeCoil = Sprite([
  '.tttttt.',
  'tyyyyyyT',
  '.tttttt.',
  'tyyyyyyT',
  '.TTTTTT.',
], _inks);

/// A ring to hang from, a bulb, a whistle and a hook.
const _gymRing = Sprite(['.yyy.', 'y...Y', 'y...Y', 'y...Y', '.YYY.'], _inks);
const _whistle = Sprite(['rrrrR', 'rkrRR', 'rrrR.', '.RR..'], _inks);
const _bulb = Sprite(['.S.', 'yyy', 'hyy', 'yyY', '.Y.'], _inks);
const _float = Sprite(['rrr', 'hhh', 'rrr', 'hhh'], _inks);
const _hook = Sprite(['.ss.', 's..S', 's..S', 's...', '.SS.'], _inks);

/// The things on the islands of a fitness style; null for every other.
IslandProps? fitnessProps(IslandStyle style) => switch (style) {
  IslandStyle.gym => const IslandProps(
    large: [_barbell, _bag, _ball],
    small: [_kettlebell, _dumbbell, _flask],
    hanging: _gymRing,
    masonry: Masonry.brick,
    slab: true,
  ),
  IslandStyle.track => const IslandProps(
    large: [_shoe, _stopwatch, _hurdle],
    small: [_cone, _flask, _shoe],
    hanging: _whistle,
    masonry: Masonry.brick,
    slab: true,
  ),
  IslandStyle.bounce => const IslandProps(
    large: [_smallTrampoline, _basket, _foam],
    small: [_starBall, _ball, _foam],
    hanging: _bulb,
    masonry: Masonry.brick,
    slab: true,
  ),
  IslandStyle.pool => const IslandProps(
    large: [_duck, _ladder, _floatRing],
    small: [_goggles, _duck, _floatRing],
    hanging: _float,
    masonry: Masonry.brick,
    slab: true,
  ),
  IslandStyle.summit => const IslandProps(
    large: [_trophy, _podium, _flagPole],
    small: [_chalk, _ropeCoil, _flagPole],
    hanging: _hook,
    masonry: Masonry.brick,
    slab: true,
  ),
  _ => null,
};
