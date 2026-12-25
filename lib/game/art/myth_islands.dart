import 'island_pixels.dart';

/// Palettes, carvings and the little things that stand on the islands of
/// the eight worlds of myth. All of it is drawn here, letter by letter.

/// Weathered marble slabs, overgrown with moss.
const olympusIslands = IslandPalette(
  grassOutline: 0xFF4A463C,
  grass: [
    0xFFFFFAEC,
    0xFFEDE5D2,
    0xFFD6CCB6,
    0xFFB8AD98,
    0xFF948A78,
    0xFF706859,
  ],
  soil: [
    0xFFE9E1D0,
    0xFFCFC6B4,
    0xFFB2A998,
    0xFF958D7F,
    0xFF787167,
    0xFF5B5650,
    0xFF3E3B3A,
  ],
  soilOutline: 0xFF2A2724,
  rock: [0xFFFFF0A8, 0xFFF2C64A, 0xFFC98E22, 0xFF8E5C18],
  rockOutline: 0xFF4E3214,
  root: [0xFFA8BC58, 0xFF72903A, 0xFF465E28],
  flowers: [(0xFFF2C64A, 0xFFFFFFFF), (0xFFB8D47A, 0xFFF1F1F4)],
);

/// Dark northern rock with runes of light in it, under pine-green turf.
const asgardIslands = IslandPalette(
  grassOutline: 0xFF16240F,
  grass: [
    0xFFB4D468,
    0xFF86B044,
    0xFF5F8C36,
    0xFF45702C,
    0xFF325424,
    0xFF243E1E,
  ],
  soil: [
    0xFF8E8690,
    0xFF6E6670,
    0xFF565058,
    0xFF443F47,
    0xFF35313A,
    0xFF28252D,
    0xFF1C1A22,
  ],
  soilOutline: 0xFF100F16,
  rock: [0xFFC9D0E2, 0xFF98A2BC, 0xFF6C7590, 0xFF474E66],
  rockOutline: 0xFF1C2030,
  root: [0xFFA88862, 0xFF7E6146, 0xFF523D2E],
  flowers: [(0xFFFFE27A, 0xFFFFFFFF), (0xFF9FE8FF, 0xFFFFFFFF)],
);

/// Slabs of a sunken city, green with age, on sea rock.
const atlantisIslands = IslandPalette(
  grassOutline: 0xFF123038,
  grass: [
    0xFFD8F0D0,
    0xFFA8D4BC,
    0xFF7CB4A4,
    0xFF5A9088,
    0xFF42706E,
    0xFF2F5456,
  ],
  soil: [
    0xFF9CD4C8,
    0xFF6CAAA4,
    0xFF4C8886,
    0xFF3A6E70,
    0xFF2E585E,
    0xFF24454C,
    0xFF1A343C,
  ],
  soilOutline: 0xFF0C2028,
  rock: [0xFFFFC2B0, 0xFFF08A7C, 0xFFC85A62, 0xFF8A3850],
  rockOutline: 0xFF3E1830,
  root: [0xFF9BE08A, 0xFF4FA868, 0xFF27705A],
  flowers: [(0xFFFF8FA8, 0xFFFFE2EA), (0xFFFFC04A, 0xFFFFF2C0)],
);

/// Slate over black rock.
const underworldIslands = IslandPalette(
  grassOutline: 0xFF0A1216,
  grass: [
    0xFF9CB4B4,
    0xFF748C90,
    0xFF566C72,
    0xFF425660,
    0xFF33444E,
    0xFF26343E,
  ],
  soil: [
    0xFF7C9498,
    0xFF5A7078,
    0xFF465A64,
    0xFF364852,
    0xFF2A3A44,
    0xFF1F2C36,
    0xFF161F28,
  ],
  soilOutline: 0xFF080D12,
  rock: [0xFFF2ECDC, 0xFFD0C6B4, 0xFF9C9086, 0xFF6A605E],
  rockOutline: 0xFF241C2A,
  root: [0xFFC8FFF0, 0xFF56E0C8, 0xFF228C8E],
  flowers: [(0xFF56E0C8, 0xFFE8FFFA), (0xFFFFB04A, 0xFFFFF0C0)],
);

/// Sandstone slabs over courses of sandstone brick.
const sandsIslands = IslandPalette(
  grassOutline: 0xFF4A2A16,
  grass: [
    0xFFFFE8B0,
    0xFFF4CC88,
    0xFFDEAC66,
    0xFFC08C4E,
    0xFF9C6C3C,
    0xFF7A502E,
  ],
  soil: [
    0xFFF2CC90,
    0xFFD8A868,
    0xFFBC8850,
    0xFFA0703F,
    0xFF845834,
    0xFF68442A,
    0xFF4C3020,
  ],
  soilOutline: 0xFF2C1A12,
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

/// Moss over grey boulders.
const spiritsIslands = IslandPalette(
  grassOutline: 0xFF16240F,
  grass: [
    0xFFB4D468,
    0xFF86B044,
    0xFF5F8C36,
    0xFF45702C,
    0xFF325424,
    0xFF243E1E,
  ],
  soil: [
    0xFFA8A4B4,
    0xFF827E92,
    0xFF68647A,
    0xFF545064,
    0xFF423F52,
    0xFF323040,
    0xFF232230,
  ],
  soilOutline: 0xFF12101A,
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
  'o': 0xFF0C1218,
  '1': 0xFFF8F2E4,
  '2': 0xFFD6CCBC,
  '3': 0xFFA49890,
  '4': 0xFF6A605E,
  'k': 0xFF0A0612,
  't': 0xFFFFF6D0,
  'y': 0xFFFFB83C,
  'Y': 0xFFE8641E,
  'c': 0xFF6CF0D8,
  'C': 0xFF1FA0A0,
  'v': 0xFFB07CFF,
  'V': 0xFF6A3CB8,
  'b': 0xFF5A6A74,
  'B': 0xFF35424C,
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

const _torch = Sprite([
  '...y...',
  '..yy...',
  '..yty..',
  '.ytty..',
  '.yttyY.',
  '..tyY..',
  '.obbBo.',
  '..obo..',
  '..obo..',
  '..obo..',
  '..obo..',
  '.obbBo.',
], _dead);

/// A Greek grave stone: a slab with a small gable and a figure on it.
const _tomb = Sprite([
  '....o....',
  '..oobbo..',
  '.obbbbBo.',
  'oooooooo.',
  '.obb1bBo.',
  '.ob11bBo.',
  '.obb1bBo.',
  '.ob11bBo.',
  '.ob11BBo.',
  '.obbbBBo.',
  'obbbbbBBo',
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

const _sphinx = Sprite([
  '...gBg...........',
  '..gBgBg..........',
  '..b1k2b..........',
  '..g123B..........',
  '..b223g..........',
  '..g13BB..........',
  '...1223...111....',
  '..112233111223...',
  '..1223322223344..',
  '..1233.223334444.',
  '1112333333344444p',
  '1222334444455555.',
], _egypt);

/// Papyrus from the river.
const _papyrus = Sprite([
  '..p.p.....',
  '.pPpPp.p.p',
  '..pPp.pPpP',
  'p.pP...pPp',
  'PpP.P..Pp.',
  '.P..P..P..',
  '.P..P.P...',
  '..P.P.P...',
  '..P.PP....',
  '..PPPP....',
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

const _sandTorch = Sprite([
  '...g...',
  '..gg...',
  '..g1g..',
  '.g11g..',
  '.g11gG.',
  '..1gG..',
  '.oTTTo.',
  '..tTo..',
  '..tTo..',
  '..tTo..',
  '.o34o..',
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

/// A temple of two shrines and two stairs.
const _stepPyramid = Sprite([
  '...tTt.....rRr...',
  '...TTT.....RRR...',
  '...1k2.....1k3...',
  '...1k2.....1k3...',
  '..1111111112223..',
  '..3t11t3r12r344..',
  '.111t11trr12r222.',
  '.33t11t33r12r444.',
  '1111t11trr12r2222',
  '333t11t333r12r444',
  '333t11t333r12r445',
], _jungle);

/// A chacmool: a figure that leans back with a bowl on its belly.
const _chacmool = Sprite([
  '.tgt........',
  '.122........',
  'k2k2..ggg...',
  '.123..GkG.1.',
  '..23.2222.12',
  '.12322233323',
  '.1222233.234',
  'o1223334.o34',
  'oo2333344oo4',
  '122222333344',
  '233333444455',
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

/// What a hill or an island is made of under its turf.
enum Masonry { earth, boulders, brick }

/// The large things on the islands of a world, one to an island, and the
/// small ones around them.
class IslandProps {
  const IslandProps({
    required this.large,
    required this.small,
    this.glyphs = const [],
    this.hanging,
    this.masonry = Masonry.earth,
    this.slab = false,
  });

  final List<Sprite> large;
  final List<Sprite> small;

  /// Carvings in the body of the island.
  final List<Sprite> glyphs;

  /// What hangs from it on a line.
  final Sprite? hanging;

  /// What the body is made of.
  final Masonry masonry;

  /// Whether a stone slab covers it instead of turf.
  final bool slab;
}

const _runeInk = {'c': 0xFF8CF4FF};
const _runes = [
  // Fehu, Tiwaz, Hagalaz, Algiz, Thurisaz, Othala.
  Sprite(['c.c', 'cc.', 'c.c', 'cc.', 'c..'], _runeInk),
  Sprite(['..c..', '.ccc.', 'c.c.c', '..c..', '..c..'], _runeInk),
  Sprite(['c.c', 'c.c', 'ccc', 'c.c', 'c.c'], _runeInk),
  Sprite(['c.c.c', 'c.c.c', '.ccc.', '..c..', '..c..'], _runeInk),
  Sprite(['c..', 'cc.', 'c.c', 'cc.', 'c..'], _runeInk),
  Sprite(['..c..', '.c.c.', '..c..', '.c.c.', 'c...c'], _runeInk),
];

const _hornInk = {'y': 0xFFFFD84A};
const _horns = [
  Sprite(['yy.yy', 'y.y.y', '..y..', '.yyy.'], _hornInk),
  Sprite(['.yyy.', '..y..', 'y.y.y', 'yy.yy'], _hornInk),
];

const _sunInk = {'g': 0xFFE8B84A, 'G': 0xFFA87426, 'k': 0xFF2E2428};
const _sunGlyphs = [
  // Small windows with a light behind them.
  Sprite(['kkkkk', 'kgkgk', 'kGkGk', 'kkkkk'], _sunInk),
  Sprite(['kkkk', 'kggk', 'kGGk', 'kkkk'], _sunInk),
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

/// The things on the islands of a style; null for the older worlds, which
/// have their own.
IslandProps? islandProps(IslandStyle style) => switch (style) {
  IslandStyle.olympus => const IslandProps(
    large: [_temple, _column, _brokenColumn],
    small: [_amphora, _olive, _brokenColumn, _column],
    masonry: Masonry.boulders,
    slab: true,
  ),
  IslandStyle.asgard => const IslandProps(
    large: [_hall, _runestone, _fir],
    small: [_shield, _fir, _runestone],
    glyphs: _runes,
  ),
  IslandStyle.atlantis => const IslandProps(
    large: [_seaArch, _coral, _fan],
    small: [_coral, _fan, _shell, _urchin],
    masonry: Masonry.boulders,
    slab: true,
  ),
  IslandStyle.underworld => const IslandProps(
    large: [_brazier, _torch, _ribs],
    small: [_skull, _tomb, _brazier, _torch],
    masonry: Masonry.boulders,
    slab: true,
  ),
  IslandStyle.sands => const IslandProps(
    large: [_sphinx, _obelisk, _palm],
    small: [_jackal, _jar, _papyrus, _palm, _sandTorch],
    masonry: Masonry.brick,
    slab: true,
  ),
  IslandStyle.tengri => const IslandProps(
    large: [_yurt, _balbal, _eagle],
    small: [_tulips, _featherGrass, _balbal],
    glyphs: _horns,
  ),
  IslandStyle.spirits => const IslandProps(
    large: [_torii, _cherry, _stoneLantern],
    small: [_fox, _stoneLantern],
    masonry: Masonry.boulders,
    hanging: _lantern,
  ),
  IslandStyle.sun => const IslandProps(
    large: [_stepPyramid, _chacmool, _sunDisc],
    small: [_agave, _jungleFlower, _chacmool],
    glyphs: _sunGlyphs,
    masonry: Masonry.boulders,
  ),
  _ => null,
};
