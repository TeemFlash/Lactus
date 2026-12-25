import 'island_pixels.dart';

/// Palettes, carvings and the little things that stand on the islands of
/// the eight worlds of myth. All of it is drawn here, letter by letter.

/// Cloud over white marble veined with gold.
const olympusIslands = IslandPalette(
  grassOutline: 0xFF6A86B8,
  grass: [
    0xFFFFFFFF,
    0xFFFDFBF4,
    0xFFF1F1F4,
    0xFFD9E2F0,
    0xFFB9CAE4,
    0xFF94ABD0,
  ],
  soil: [
    0xFFFFFFFF,
    0xFFF4EFE4,
    0xFFE4DCCD,
    0xFFCFC5B6,
    0xFFB4A99E,
    0xFF978C88,
    0xFF7B7278,
  ],
  soilOutline: 0xFF4A4660,
  rock: [0xFFFFF0A8, 0xFFF2C64A, 0xFFC98E22, 0xFF8E5C18],
  rockOutline: 0xFF4E3214,
  root: [0xFFFFFFFF, 0xFFDDE6F4, 0xFFA9BEDD],
  flowers: [(0xFFF2C64A, 0xFFFFFFFF), (0xFFB8D47A, 0xFFF1F1F4)],
);

/// Dark northern rock with runes of light in it, under blue-green turf.
const asgardIslands = IslandPalette(
  grassOutline: 0xFF10292E,
  grass: [
    0xFFB6F0C0,
    0xFF7FD6A4,
    0xFF4FB08C,
    0xFF348A78,
    0xFF246862,
    0xFF1B4C4E,
  ],
  soil: [
    0xFF9AA6C4,
    0xFF76829F,
    0xFF5C6684,
    0xFF4A526E,
    0xFF3B4159,
    0xFF2E3347,
    0xFF232738,
  ],
  soilOutline: 0xFF141724,
  rock: [0xFFC9D0E2, 0xFF98A2BC, 0xFF6C7590, 0xFF474E66],
  rockOutline: 0xFF1C2030,
  root: [0xFFA88862, 0xFF7E6146, 0xFF523D2E],
  flowers: [(0xFFFFE27A, 0xFFFFFFFF), (0xFF9FE8FF, 0xFFFFFFFF)],
);

/// Sand and coral over the sunken walls of a city.
const atlantisIslands = IslandPalette(
  grassOutline: 0xFF17455A,
  grass: [
    0xFFFFF3CC,
    0xFFF2DDA4,
    0xFFDBC088,
    0xFFB99E74,
    0xFF8C8068,
    0xFF66685E,
  ],
  soil: [
    0xFFA8EAD8,
    0xFF6FC9BC,
    0xFF4AA5A2,
    0xFF388689,
    0xFF2C6B74,
    0xFF23535F,
    0xFF1B3F4C,
  ],
  soilOutline: 0xFF0D2634,
  rock: [0xFFFFC2B0, 0xFFF08A7C, 0xFFC85A62, 0xFF8A3850],
  rockOutline: 0xFF3E1830,
  root: [0xFF9BE08A, 0xFF4FA868, 0xFF27705A],
  flowers: [(0xFFFF8FA8, 0xFFFFE2EA), (0xFFFFC04A, 0xFFFFF2C0)],
);

/// Ash and bone over violet rock.
const underworldIslands = IslandPalette(
  grassOutline: 0xFF1A1428,
  grass: [
    0xFFE4DCEA,
    0xFFBCB0CC,
    0xFF978AAE,
    0xFF766A90,
    0xFF584E70,
    0xFF423A58,
  ],
  soil: [
    0xFF8E74B4,
    0xFF6C5692,
    0xFF544376,
    0xFF43355F,
    0xFF352A4C,
    0xFF29203C,
    0xFF1F182E,
  ],
  soilOutline: 0xFF0D0918,
  rock: [0xFFF2ECDC, 0xFFD0C6B4, 0xFF9C9086, 0xFF6A605E],
  rockOutline: 0xFF241C2A,
  root: [0xFFC8FFF0, 0xFF56E0C8, 0xFF228C8E],
  flowers: [(0xFF56E0C8, 0xFFE8FFFA), (0xFFB07CFF, 0xFFEBD8FF)],
);

/// Desert sand over carved sandstone.
const sandsIslands = IslandPalette(
  grassOutline: 0xFF8A5424,
  grass: [
    0xFFFFF2C2,
    0xFFFBDF96,
    0xFFF0C56E,
    0xFFDCA652,
    0xFFBC8240,
    0xFF9C6632,
  ],
  soil: [
    0xFFF8D9A0,
    0xFFE4B878,
    0xFFCE9C60,
    0xFFB6824E,
    0xFF9A6A42,
    0xFF7E5438,
    0xFF62402E,
  ],
  soilOutline: 0xFF3E2418,
  rock: [0xFF8FE0E8, 0xFF3AA6C4, 0xFF22709E, 0xFF184A74],
  rockOutline: 0xFF10283E,
  root: [0xFFFFE8A8, 0xFFF0C56E, 0xFFC89048],
  flowers: [(0xFF3AA6C4, 0xFFFFE27A), (0xFFD8483A, 0xFFFFD0A0)],
);

/// Feather grass and tulips over the brown earth of the steppe.
const tengriIslands = IslandPalette(
  grassOutline: 0xFF3E4A1C,
  grass: [
    0xFFF4F0A0,
    0xFFD8DC70,
    0xFFB0C250,
    0xFF88A040,
    0xFF627C32,
    0xFF485E2A,
  ],
  soil: [
    0xFFD8A878,
    0xFFBC8A5E,
    0xFFA4724C,
    0xFF8C5E40,
    0xFF744C36,
    0xFF5E3C2E,
    0xFF482E26,
  ],
  soilOutline: 0xFF2A1A18,
  rock: [0xFFE0D8C8, 0xFFB4AC9E, 0xFF88827A, 0xFF605C5A],
  rockOutline: 0xFF302C2E,
  root: [0xFFC09868, 0xFF94704C, 0xFF644832],
  flowers: [
    (0xFFE8402E, 0xFFFFD84A),
    (0xFFFFC83A, 0xFFFFF4C0),
    (0xFFE8402E, 0xFFFF9A6A),
  ],
);

/// Moss and fallen petals over temple stone.
const spiritsIslands = IslandPalette(
  grassOutline: 0xFF1E3A34,
  grass: [
    0xFFFFC8DC,
    0xFFA8D88C,
    0xFF74B474,
    0xFF4F9064,
    0xFF386E56,
    0xFF2A5248,
  ],
  soil: [
    0xFFC0B4C8,
    0xFF968AA4,
    0xFF786C88,
    0xFF625672,
    0xFF4E445E,
    0xFF3E354C,
    0xFF30283C,
  ],
  soilOutline: 0xFF1A1426,
  rock: [0xFFFF9C7A, 0xFFE8503A, 0xFFB42E2E, 0xFF761E2A],
  rockOutline: 0xFF33101C,
  root: [0xFF9C7A6A, 0xFF6E5250, 0xFF463238],
  flowers: [(0xFFFF9CC0, 0xFFFFE4EE), (0xFFFFFFFF, 0xFFFFD0E0)],
);

/// Jungle over the carved blocks of a pyramid.
const sunIslands = IslandPalette(
  grassOutline: 0xFF143820,
  grass: [
    0xFFC8F07C,
    0xFF90D85C,
    0xFF5CB44A,
    0xFF3E9042,
    0xFF2A6C3A,
    0xFF1E4E30,
  ],
  soil: [
    0xFFE8D8B4,
    0xFFC4B08C,
    0xFFA6927A,
    0xFF8C7868,
    0xFF72605A,
    0xFF5A4A4A,
    0xFF44383C,
  ],
  soilOutline: 0xFF241C24,
  rock: [0xFFFFF0A0, 0xFFF6C23C, 0xFFC88420, 0xFF8A5018],
  rockOutline: 0xFF42240E,
  root: [0xFF90D85C, 0xFF3E9042, 0xFF1E4E30],
  flowers: [(0xFFFF5A7A, 0xFFFFE27A), (0xFFFF9A2E, 0xFFFFF2B0)],
);

/// A drawing in letters: '.' is air, every other letter a colour of
/// [colors].
class Sprite {
  const Sprite(this.rows, this.colors);

  final List<String> rows;
  final Map<String, int> colors;

  int get width => rows.first.length;
  int get height => rows.length;

  int at(int x, int y) => colors[rows[y][x]] ?? 0;
}

const _marble = {
  'o': 0xFF5A5672,
  '1': 0xFFFFFFFF,
  '2': 0xFFEDE6DA,
  '3': 0xFFCBC0B4,
  '4': 0xFFA0958F,
  'g': 0xFFF2C64A,
  'G': 0xFFB97C1E,
  'l': 0xFF8FB85A,
  'L': 0xFF5C8440,
  'r': 0xFFC8593A,
  'R': 0xFF7E3226,
  'k': 0xFF2E2430,
};

/// A small round temple with a gold ball on its roof.
const _temple = Sprite([
  '.......g.......',
  '......ooo......',
  '....oo121oo....',
  '..oo1122233oo..',
  '.o112222223334.',
  'ogggggggggggGGo',
  '.o1o.o12o.o13o.',
  '.o1o.o12o.o13o.',
  '.o1o.okko.o13o.',
  '.o1o.okko.o13o.',
  '.o1o.okko.o13o.',
  'o11222222333344',
  'o12222233333444',
], _marble);

const _column = Sprite([
  '.ogggo.',
  'o11234o',
  '.oooo..',
  '.o123o.',
  '.o1234.',
  '.o123o.',
  '.o1234.',
  '.o123o.',
  '.o1234.',
  '.o123o.',
  'o11234o',
  'ooooooo',
], _marble);

const _brokenColumn = Sprite([
  '..o....',
  '.o1o.o.',
  '.o12o3o',
  '.o1234.',
  '.o123o.',
  '.o1234.',
  'o11234o',
], _marble);

const _amphora = Sprite([
  '.RrrR.',
  'R.rr.R',
  'RrrrRR',
  'rkrkrR',
  'rrkrkR',
  '.rrrR.',
  '..rR..',
], _marble);

const _olive = Sprite([
  '..lll..',
  '.llLll.',
  'llLllLl',
  'LllLlLL',
  '.LLoLL.',
  '...o...',
  '..oo...',
], _marble);

const _north = {
  'o': 0xFF171B2A,
  '1': 0xFFC9D0E2,
  '2': 0xFF98A2BC,
  '3': 0xFF6C7590,
  '4': 0xFF474E66,
  'w': 0xFFB98452,
  'W': 0xFF7E5434,
  'x': 0xFF4E3224,
  'g': 0xFFFFD85A,
  'G': 0xFFC48A20,
  'c': 0xFF8CF4FF,
  'C': 0xFF2FB4D8,
  'r': 0xFFD2443A,
  'p': 0xFF2E8C78,
  'P': 0xFF1C5C58,
};

/// A hall with dragon heads on its gables and a gold roof.
const _hall = Sprite([
  'g...............g',
  'Gg.............gG',
  '.Gg...ggggg...gG.',
  '..ggggGgGgGgggg..',
  '..gGgGgGgGgGgGg..',
  '.gGgGgGgGgGgGgGg.',
  'gGgGgGgGgGgGgGgGg',
  '.oooooooooooooooo',
  '..owWwWxxxWwWwWo.',
  '..owcWwxgxwWcWwo.',
  '..owcWwxxxwWcWwo.',
  '..owWwWxxxWwWwWo.',
], _north);

const _runestone = Sprite([
  '..oooo..',
  '.o1122o.',
  'o11c233o',
  'o1ccc23o',
  'o12c2c3o',
  'o1cc233o',
  'o12c334o',
  'o1c2c34o',
  'o12c334o',
  'o223344o',
  'oooooooo',
], _north);

const _shield = Sprite([
  '..rrgg..',
  '.rrrggg.',
  'rrroogg.',
  'rro11ogg',
  'ggo12orr',
  'gggoorrr',
  '.gggrrr.',
  '..ggrr..',
], _north);

const _fir = Sprite([
  '...p...',
  '..ppP..',
  '..pPP..',
  '.pppPP.',
  '..pPP..',
  '.ppPPP.',
  'ppppPPP',
  '..pPP..',
  '.pppPPP',
  'pppPPPP',
  '...x...',
  '...x...',
], _north);

const _sea = {
  'o': 0xFF0E2A3A,
  '1': 0xFFD8FFF0,
  '2': 0xFF8CDCC8,
  '3': 0xFF4AA5A2,
  '4': 0xFF2C6B74,
  'r': 0xFFFF9A8A,
  'R': 0xFFE05A66,
  'q': 0xFF9C3452,
  'v': 0xFFD88CF0,
  'V': 0xFF8E4CC0,
  'y': 0xFFFFE08A,
  'Y': 0xFFE8A83C,
  's': 0xFFFFE8D8,
  'S': 0xFFE8A898,
  'w': 0xFFFFFFFF,
};

const _coral = Sprite([
  '.r....r..',
  '.r.r..R.r',
  '.R.r.rR.r',
  '.RrR.R.rR',
  '..RR.R.R.',
  'r..RrRrR.',
  'Rr.RRRR..',
  '.RRRRq...',
  '..qRq....',
  '...Rq....',
], _sea);

const _fan = Sprite([
  '...vvv...',
  '.vvVvVvv.',
  'vVvVvVvVv',
  'vVvVvVvVv',
  'vvVvVvVvv',
  '.VvVvVvV.',
  '..VvVvV..',
  '...VVV...',
  '....V....',
], _sea);

const _seaArch = Sprite([
  '...22233....',
  '.o22222333o.',
  'o2223o333344',
  'o12o....o34o',
  'o12o....o34o',
  'o12o....o3..',
  'o12o....o4..',
  'o12o....oo..',
  'o12o...o34o.',
  'o12o...o34o.',
  'o1223o.o344o',
], _sea);

const _shell = Sprite([
  '..sSs..',
  '.sSsSs.',
  'sSsSsSs',
  'sSsSsSs',
  '.sSsSs.',
  '..SwS..',
], _sea);

const _urchin = Sprite(['V.V.V', '.VVV.', 'VVvVV', '.VVV.', 'V.V.V'], _sea);

const _dead = {
  'o': 0xFF140E20,
  '1': 0xFFF8F2E4,
  '2': 0xFFD6CCBC,
  '3': 0xFFA49890,
  '4': 0xFF6A605E,
  'k': 0xFF0A0612,
  't': 0xFFE8FFFA,
  'c': 0xFF6CF0D8,
  'C': 0xFF1FA0A0,
  'v': 0xFFB07CFF,
  'V': 0xFF6A3CB8,
  'b': 0xFF5C4C7C,
  'B': 0xFF3A2E54,
};

const _skull = Sprite([
  '..ooooo..',
  '.o11122o.',
  'o1111223o',
  'o1kk1kk3o',
  'o1kc1kc3o',
  'o11111223',
  '.o1k1k2o.',
  '..o1213o.',
  '..ooooo..',
], _dead);

const _brazier = Sprite([
  '...c...',
  '..cc...',
  '..ctc..',
  '.cttcC.',
  '.cttcC.',
  'oCctCCo',
  'obbbbBo',
  '.obbBo.',
  '..obo..',
  '..obo..',
  '.obbBo.',
  'obbbBBo',
], _dead);

const _tomb = Sprite([
  '..ooooo..',
  '.obbbbBo.',
  'obbbvbbBo',
  'obbvvvbBo',
  'obbbvbbBo',
  'obbbvbBBo',
  'obbbbbBBo',
  'obbBbBBBo',
  'ooooooooo',
], _dead);

const _ribs = Sprite([
  '..11...11...',
  '.1..1.1..12.',
  '1...21...2.2',
  '1...2.1..2.2',
  '1...2.1..2.3',
  '.2..2.2..3.3',
  '122222223333',
], _dead);

const _ghostTree = Sprite([
  'B....B...B.',
  '.B.B.B..B..',
  '..BB.BB.B.B',
  'B..BBB.BBB.',
  '.BB.BBBB...',
  '...BBBb....',
  '....Bb.....',
  '....Bb.....',
  '....Bbb....',
  '...BBbbb...',
], _dead);

const _egypt = {
  'o': 0xFF4A2A1A,
  '1': 0xFFFFEAB8,
  '2': 0xFFF0C880,
  '3': 0xFFD09C58,
  '4': 0xFFA87440,
  '5': 0xFF7C5232,
  'g': 0xFFFFE05A,
  'G': 0xFFD89420,
  'b': 0xFF3AA6C4,
  'B': 0xFF1E5E92,
  'r': 0xFFD8483A,
  'p': 0xFF7CB84A,
  'P': 0xFF4A8438,
  't': 0xFF9C6A3C,
  'T': 0xFF6A4428,
  'k': 0xFF241410,
};

const _obelisk = Sprite([
  '...g...',
  '..gGG..',
  '..g2G..',
  '..133..',
  '.o134o.',
  '.o2b4o.',
  '.o134o.',
  '.or34o.',
  '.o1b4o.',
  '.o234o.',
  '.o1b4o.',
  '.o134o.',
  'o11344o',
], _egypt);

const _pyramid = Sprite([
  '........g........',
  '.......gGG.......',
  '......112444.....',
  '......112444.....',
  '.....11214545....',
  '....112214444....',
  '....1122145454...',
  '...11222144444...',
  '..1122121454544..',
  '..11222214444444.',
  '.112212221454544.',
], _egypt);

const _palm = Sprite([
  '.pp...pp...',
  'pPPp.pPPpp.',
  'P..PpP..PPp',
  '.ppPpPpp..P',
  'pPPtTtPPp..',
  'P..tT...Pp.',
  '...tT....P.',
  '....tT.....',
  '....tT.....',
  '....tT.....',
  '.....tT....',
  '.....tT....',
], _egypt);

const _jackal = Sprite([
  '.k.k......',
  '.kkk......',
  '.kgkk.....',
  'kkkkk.....',
  '..gBg.....',
  '..kkkk....',
  '..kkkkkkk.',
  '..kkkkkkkk',
  '.kkk..kkkk',
  'o3333333o.',
  'o2b3r4b4o.',
], _egypt);

const _jar = Sprite([
  '.kGk.',
  '.ggG.',
  '.oro.',
  'o234o',
  'obbBo',
  'o234o',
  '.o3o.',
], _egypt);

const _steppe = {
  'o': 0xFF33241E,
  '1': 0xFFFFFFFF,
  '2': 0xFFF0E8D8,
  '3': 0xFFD2C4B0,
  '4': 0xFFA49482,
  'r': 0xFFE04434,
  'R': 0xFFA02A2C,
  'b': 0xFF28B4CC,
  'y': 0xFFFFD84A,
  'g': 0xFF8AA844,
  'G': 0xFF567030,
  's': 0xFFB8B0A4,
  'S': 0xFF8A8480,
  'D': 0xFF5E5A5C,
  'w': 0xFF9A643C,
  'W': 0xFF643E2A,
};

/// A felt yurt with a red door and a band of ornament.
const _yurt = Sprite([
  '......oWWo......',
  '....oo1122oo....',
  '..oo11112223oo..',
  '.o1111122222333.',
  'orbyrbyrbyrbyrbo',
  'o11112orRo22333o',
  'o1y1y2orRo2y3y3o',
  'oy1y12oyRoy2y34o',
  'o11112orRo23334o',
  'orbrbrorRorbrbro',
], _steppe);

/// A stone figure of a warrior, a bowl held to its chest.
const _balbal = Sprite([
  '..sssS..',
  '.ssssSS.',
  '.sDsDSS.',
  '.ssDsSS.',
  '.sDDDSD.',
  '..sSSD..',
  '.ssssSD.',
  'ssDDDSSD',
  'sDyyyDSD',
  'ssDDDSSD',
  'sssssSSD',
  'ssssSSDD',
], _steppe);

const _tulips = Sprite([
  'r.r...r..',
  'rRr..rRr.',
  '.R.y..R..',
  '.g.yy.g.g',
  'gg..g.gg.',
  '.g.gg.g..',
], _steppe);

const _featherGrass = Sprite([
  '1....1..2',
  '.1..1..2.',
  '.2..2.2.1',
  '..g.g.g1.',
  'g..ggg.g.',
  '.g.gGg.g.',
], _steppe);

const _eagle = Sprite([
  '..ww....',
  '.y1ww...',
  '..wwWW..',
  '..wwWWW.',
  '..wWWWW.',
  '...WWWWW',
  '...y.WW.',
  '.sssSSS.',
  'sssSSSSD',
], _steppe);

const _japan = {
  'o': 0xFF241420,
  'r': 0xFFF2684A,
  'R': 0xFFC23830,
  'q': 0xFF7C2028,
  'k': 0xFF2E2434,
  '1': 0xFFD8D2DC,
  '2': 0xFFA8A0B2,
  '3': 0xFF7A7088,
  '4': 0xFF524862,
  'y': 0xFFFFE9A0,
  'Y': 0xFFFFB84A,
  'p': 0xFFFFE0EC,
  'P': 0xFFFFA8C8,
  'm': 0xFFD86C9C,
  't': 0xFF6E4A44,
  'T': 0xFF442C32,
  'w': 0xFFFFFFFF,
};

const _torii = Sprite([
  'k.............k',
  'kkkkkkkkkkkkkkk',
  '.rrRRRRRRRRRqq.',
  '...rR..k..Rq...',
  '..rrRRRkRRRqq..',
  '...rR..k..Rq...',
  '...rR.....Rq...',
  '...rR.....Rq...',
  '...rR.....Rq...',
  '...rR.....Rq...',
  '...rR.....Rq...',
  '...kk.....kk...',
  '..k11k...k22k..',
], _japan);

const _stoneLantern = Sprite([
  '...1...',
  '..123..',
  '.11233.',
  '1122334',
  '.oyYyo.',
  '.oYyYo.',
  '.12334.',
  '..123..',
  '..123..',
  '..123..',
  '.11234.',
  '1122344',
], _japan);

const _cherry = Sprite([
  '....pPpP.......',
  '..pPpPPmPpP....',
  '.pPpPpPPmPPPp..',
  'pPpPPPmPpPpPPm.',
  'PpPmPPtPPmPPPPm',
  '.PPPmttPPtTmPP.',
  '..mP.mtTtTmPm..',
  '.......tT......',
  '.......tT......',
  '......ttT......',
  '......tT.......',
  '.....ttTT......',
], _japan);

const _fox = Sprite([
  'w.w......',
  'www....w.',
  'wkw...www',
  '.www..wwP',
  '.wrw..wP.',
  '.wwww.w..',
  '.wwwwww..',
  '.ww.wPP..',
  '1122233..',
  '1223334..',
], _japan);

const _jungle = {
  'o': 0xFF2A1E22,
  '1': 0xFFF0E2C0,
  '2': 0xFFCCB894,
  '3': 0xFFA08C76,
  '4': 0xFF766460,
  '5': 0xFF52444A,
  'g': 0xFFFFE05A,
  'G': 0xFFD0881C,
  't': 0xFF4CE0C0,
  'T': 0xFF1C9484,
  'l': 0xFF8AD85A,
  'L': 0xFF48A048,
  'D': 0xFF246A38,
  'r': 0xFFF2503E,
  'R': 0xFFA82A34,
  'k': 0xFF1A1218,
};

const _stepPyramid = Sprite([
  '......12234......',
  '......1kk34......',
  '......1kk34......',
  '....112112334....',
  '....223113444....',
  '...1123112334....',
  '..22231133444....',
  '..112231123344...',
  '.2223331134444...',
  '.11223311233445..',
  '2222333113444455.',
], _jungle);

const _stela = Sprite([
  '.oGgGgGo.',
  'ogGgGgGgo',
  'o1122334o',
  'o1kk2kk4o',
  'o1tk2tk4o',
  'o1123334o',
  'o11o2344o',
  'o1kkkkk4o',
  'o1k1k1k4o',
  'o1223344o',
  'og2g3g4Go',
  'ooooooooo',
], _jungle);

const _agave = Sprite([
  'l....l....',
  'Ll..lL..l.',
  '.Ll.lL.lL.',
  '.LLllLlL.l',
  'l.LLlLL.lL',
  'LlLLLLLlL.',
  '.LLDDDLL..',
], _jungle);

const _sunDisc = Sprite([
  '...g.g...',
  '.g.gGg.g.',
  '..gGGGg..',
  'gg1kGkGgg',
  '.gGGGGGg.',
  'ggGkkkGgg',
  '..gGGGg..',
  '.g.333.g.',
  '...o3o...',
  '..o234o..',
], _jungle);

const _jungleFlower = Sprite([
  '.r.r.',
  'rrgrr',
  '.rRr.',
  '..L..',
  'lLLl.',
  '..L.l',
  '..LL.',
], _jungle);

/// The large things on the islands of a world, one to an island, and the
/// small ones around them.
class IslandProps {
  const IslandProps({
    required this.large,
    required this.small,
    this.glyphs = const [],
    this.hanging,
    this.blocks = false,
  });

  final List<Sprite> large;
  final List<Sprite> small;

  /// Carvings in the body of the island.
  final List<Sprite> glyphs;

  /// What hangs from it on a line.
  final Sprite? hanging;

  /// Whether the body is built of cut stone.
  final bool blocks;
}

const _runeInk = {'c': 0xFF8CF4FF};
const _runes = [
  Sprite(['c..', 'cc.', 'c.c', 'cc.', 'c..'], _runeInk),
  Sprite(['c.c', 'c.c', 'ccc', 'c.c', 'c.c'], _runeInk),
  Sprite(['.c.', 'ccc', 'c.c', '.c.', '.c.'], _runeInk),
  Sprite(['c..', 'c.c', 'cc.', 'c.c', 'c..'], _runeInk),
  Sprite(['ccc', '..c', '.c.', 'c..', 'ccc'], _runeInk),
];

const _egyptInk = {'b': 0xFF2A7CA8, 'k': 0xFF5E3A26, 'r': 0xFFB8402E};
const _hieroglyphs = [
  // An eye, a bird, water, the key of life.
  Sprite(['.kkk.', 'kbbkk', '.kkk.', '.k.k.'], _egyptInk),
  Sprite(['kk...', '.kkk.', '..rkk', '..k..', '.kk..'], _egyptInk),
  Sprite(['b.b.b', '.b.b.', 'b.b.b', '.b.b.'], _egyptInk),
  Sprite(['.k.', 'k.k', '.k.', 'kkk', '.k.', '.k.'], _egyptInk),
];

const _hornInk = {'y': 0xFFFFD84A};
const _horns = [
  Sprite(['yy.yy', 'y.y.y', '..y..', '.yyy.'], _hornInk),
  Sprite(['.yyy.', '..y..', 'y.y.y', 'yy.yy'], _hornInk),
];

const _sunInk = {'g': 0xFFF6C23C, 'k': 0xFF3A2C32, 't': 0xFF2CB49C};
const _sunGlyphs = [
  Sprite(['kkkkk', 'kgkgk', 'kkkkk', 'ktttk', 'kkkkk'], _sunInk),
  Sprite(['ggggg', 'g...g', 'g.g.g', 'g...g', 'ggggg'], _sunInk),
  Sprite(['kkkk.', 'k..k.', 'k.kk.', 'k....', 'kkkkk'], _sunInk),
];

const _goldInk = {'g': 0xFFF2C64A, 'G': 0xFFB97C1E};
const _meanders = [
  Sprite(['ggggg.', 'g...g.', 'g.g.g.', 'g.ggg.', 'g.....'], _goldInk),
  Sprite(['.g.g.', 'g.g.g', '.gGg.', '..G..'], _goldInk),
];

const _boneInk = {'1': 0xFFD6CCBC, '3': 0xFF8E8288, 'c': 0xFF56E0C8};
const _bones = [
  Sprite(['.111.', '1.1.1', '11311', '.1.1.'], _boneInk),
  Sprite(['1...1', '.111.', '1...1'], _boneInk),
  Sprite(['.c.', 'ccc', '.c.'], _boneInk),
];

const _lantern = Sprite([
  '.k.',
  'rRr',
  'YyY',
  'rRr',
  'YyY',
  'rRr',
  '.k.',
  '.Y.',
], _japan);

const _lamp = Sprite(['.k.', 'cCc', 'ctc', 'cCc', '.k.'], _dead);

/// The things on the islands of a style; null for the older worlds, which
/// have their own.
IslandProps? islandProps(IslandStyle style) => switch (style) {
  IslandStyle.olympus => const IslandProps(
    large: [_temple, _column, _brokenColumn],
    small: [_amphora, _olive, _brokenColumn, _column],
    glyphs: _meanders,
    blocks: true,
  ),
  IslandStyle.asgard => const IslandProps(
    large: [_hall, _runestone, _fir],
    small: [_shield, _fir, _runestone],
    glyphs: _runes,
  ),
  IslandStyle.atlantis => const IslandProps(
    large: [_seaArch, _coral, _fan],
    small: [_coral, _fan, _shell, _urchin],
    blocks: true,
  ),
  IslandStyle.underworld => const IslandProps(
    large: [_ghostTree, _brazier, _ribs],
    small: [_skull, _tomb, _brazier],
    glyphs: _bones,
    hanging: _lamp,
  ),
  IslandStyle.sands => const IslandProps(
    large: [_pyramid, _obelisk, _palm],
    small: [_jackal, _jar, _palm],
    glyphs: _hieroglyphs,
    blocks: true,
  ),
  IslandStyle.tengri => const IslandProps(
    large: [_yurt, _balbal, _eagle],
    small: [_tulips, _featherGrass, _balbal],
    glyphs: _horns,
  ),
  IslandStyle.spirits => const IslandProps(
    large: [_torii, _cherry, _stoneLantern],
    small: [_fox, _stoneLantern],
    hanging: _lantern,
  ),
  IslandStyle.sun => const IslandProps(
    large: [_stepPyramid, _stela, _sunDisc],
    small: [_agave, _jungleFlower, _stela],
    glyphs: _sunGlyphs,
    blocks: true,
  ),
  _ => null,
};
