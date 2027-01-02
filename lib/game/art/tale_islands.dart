import 'island_pixels.dart';
import 'myth_islands.dart';

/// Palettes and the little things that stand on the islands of the worlds of
/// tales: those along the Long Road, the Corsair Sea, the Winter behind the
/// Door, the Jungle Game and the City of the Lamp. All of it is drawn here,
/// letter by letter.

/// Soft bright turf over brown earth.
const hillsIslands = IslandPalette(
  grassOutline: 0xFF1E4416,
  grass: [
    0xFFD8F27C,
    0xFFB3DE66,
    0xFF8ECA4F,
    0xFF6CAD3E,
    0xFF4D8833,
    0xFF2E6228,
  ],
  soil: [
    0xFFC89868,
    0xFFB3855B,
    0xFF9F714D,
    0xFF8A5E40,
    0xFF6F4B35,
    0xFF55392B,
    0xFF3A2620,
  ],
  soilOutline: 0xFF241812,
  rock: [0xFFE8DCC0, 0xFFBDAF90, 0xFF938469, 0xFF6A5C4A],
  rockOutline: 0xFF342A24,
  root: [0xFFB08C64, 0xFF846549, 0xFF583E2E],
  flowers: [
    (0xFFFFE27A, 0xFFFFFFFF),
    (0xFFF06A6A, 0xFFFFE27A),
    (0xFFFFFFFF, 0xFFFFD84A),
  ],
);

/// Moss over roots and black earth.
const oldwoodIslands = IslandPalette(
  grassOutline: 0xFF12240F,
  grass: [
    0xFFA8C060,
    0xFF89A650,
    0xFF6A8D40,
    0xFF4E7333,
    0xFF36582A,
    0xFF1E3E20,
  ],
  soil: [
    0xFF8A745C,
    0xFF786451,
    0xFF665445,
    0xFF54443A,
    0xFF443730,
    0xFF342926,
    0xFF241C1C,
  ],
  soilOutline: 0xFF120E10,
  rock: [0xFFB4AC94, 0xFF8C8470, 0xFF676052, 0xFF44403A],
  rockOutline: 0xFF221E1E,
  root: [0xFF9C8060, 0xFF735C44, 0xFF4A3828],
  flowers: [(0xFFE8503A, 0xFFFFFFFF), (0xFFC8E070, 0xFFFFFFC0)],
);

/// Turf strewn with autumn leaves over pale hewn stone.
const fallsIslands = IslandPalette(
  grassOutline: 0xFF3A3416,
  grass: [
    0xFFF0D878,
    0xFFD3C265,
    0xFFB6AB52,
    0xFF969343,
    0xFF727A3A,
    0xFF4E6030,
  ],
  soil: [
    0xFFE0D8C8,
    0xFFCBC3B5,
    0xFFB5ADA3,
    0xFFA09890,
    0xFF837D7B,
    0xFF676165,
    0xFF4A4650,
  ],
  soilOutline: 0xFF2A2830,
  rock: [0xFFD8F4FF, 0xFFA3D7EA, 0xFF72B1CD, 0xFF4684A8],
  rockOutline: 0xFF243E54,
  root: [0xFFC0A070, 0xFF927552, 0xFF644A34],
  flowers: [(0xFFF08C3C, 0xFFFFE27A), (0xFFD8483A, 0xFFFFC86A)],
);

/// Fallen gold over silver-grey rock.
const goldwoodIslands = IslandPalette(
  grassOutline: 0xFF5A3A0C,
  grass: [
    0xFFFFF2A0,
    0xFFF9DB73,
    0xFFF3C446,
    0xFFDEA62A,
    0xFFB9831F,
    0xFF946014,
  ],
  soil: [
    0xFFD8D4CC,
    0xFFC2BDB7,
    0xFFACA7A3,
    0xFF96908E,
    0xFF7C7778,
    0xFF625D62,
    0xFF48444C,
  ],
  soilOutline: 0xFF262228,
  rock: [0xFFFFFFFF, 0xFFDAF0F8, 0xFFAFD3E4, 0xFF7CA8C4],
  rockOutline: 0xFF3C566C,
  root: [0xFFD0CCC4, 0xFF9C9896, 0xFF686468],
  flowers: [(0xFFFFFFFF, 0xFFFFE27A), (0xFFFFF4B0, 0xFFFFFFFF)],
);

/// Dry golden grass of the wide plains.
const plainsIslands = IslandPalette(
  grassOutline: 0xFF4A3C14,
  grass: [
    0xFFF4E48C,
    0xFFDFCC71,
    0xFFCAB456,
    0xFFAF9C42,
    0xFF8C8337,
    0xFF6A6A2C,
  ],
  soil: [
    0xFFC8A070,
    0xFFB58E63,
    0xFFA17C57,
    0xFF8E6A4A,
    0xFF74573F,
    0xFF5A4335,
    0xFF40302A,
  ],
  soilOutline: 0xFF241A18,
  rock: [0xFFD0CCC0, 0xFFA8A49C, 0xFF7F7C7A, 0xFF56545A],
  rockOutline: 0xFF2C2A30,
  root: [0xFFB89460, 0xFF8A6C48, 0xFF5C4430],
  flowers: [(0xFFFFFFFF, 0xFFFFE27A), (0xFFFFE27A, 0xFFFFFFFF)],
);

/// White paving over courses of white stone.
const whitecityIslands = IslandPalette(
  grassOutline: 0xFF4A5060,
  grass: [
    0xFFFFFFFF,
    0xFFEFF1F4,
    0xFFE0E3E9,
    0xFFC6CBD6,
    0xFFA1A8B9,
    0xFF7C869C,
  ],
  soil: [
    0xFFF4F4F0,
    0xFFDDDFE0,
    0xFFC7C9D0,
    0xFFB0B4C0,
    0xFF9197A7,
    0xFF73798D,
    0xFF545C74,
  ],
  soilOutline: 0xFF30364A,
  rock: [0xFFA8D4FF, 0xFF74A9E8, 0xFF4B7FC4, 0xFF2C5494],
  rockOutline: 0xFF1C3054,
  root: [0xFFA8C878, 0xFF79995A, 0xFF4A6A3C],
  flowers: [(0xFFFFFFFF, 0xFFFFE27A)],
);

/// Ash and slag with embers in it.
const blacklandIslands = IslandPalette(
  grassOutline: 0xFF120C0E,
  grass: [
    0xFF8C7068,
    0xFF765D57,
    0xFF5F4A46,
    0xFF4C3938,
    0xFF3B2C2D,
    0xFF2A1E22,
  ],
  soil: [
    0xFF6E5650,
    0xFF604B49,
    0xFF523F41,
    0xFF44343A,
    0xFF35292F,
    0xFF271D23,
    0xFF181218,
  ],
  soilOutline: 0xFF08060A,
  rock: [0xFFFFD070, 0xFFF59043, 0xFFCE5724, 0xFF8A2414],
  rockOutline: 0xFF3A100C,
  root: [0xFF6E5650, 0xFF4C3A39, 0xFF2A1E22],
  flowers: [(0xFFFF8A3C, 0xFFFFE27A)],
);

/// Worn deck planks over a tarred hull.
const corsairsIslands = IslandPalette(
  grassOutline: 0xFF2A1810,
  grass: [
    0xFFE8B878,
    0xFFCE9D63,
    0xFFB5824E,
    0xFF99683E,
    0xFF7A5131,
    0xFF5C3A24,
  ],
  soil: [
    0xFF8E6444,
    0xFF7D583D,
    0xFF6D4C37,
    0xFF5C4030,
    0xFF4A3329,
    0xFF382621,
    0xFF26191A,
  ],
  soilOutline: 0xFF120C0E,
  rock: [0xFFFFF0A0, 0xFFF5CB5D, 0xFFD19831, 0xFF94581C],
  rockOutline: 0xFF42240E,
  root: [0xFFB8DC98, 0xFF73A376, 0xFF2E6A54],
  flowers: [(0xFFF0604C, 0xFFFFD0A0)],
);

/// Deep snow over frozen earth.
const winterIslands = IslandPalette(
  grassOutline: 0xFF3C5478,
  grass: [
    0xFFFFFFFF,
    0xFFF1F6FC,
    0xFFE3EDF9,
    0xFFCBDAEF,
    0xFFAABFDE,
    0xFF88A4CC,
  ],
  soil: [
    0xFFA49CA8,
    0xFF918B9B,
    0xFF7F798D,
    0xFF6C6880,
    0xFF57546C,
    0xFF414058,
    0xFF2C2C44,
  ],
  soilOutline: 0xFF181A2C,
  rock: [0xFFE8FFFF, 0xFFB5E8F8, 0xFF81C3E4, 0xFF4C90C4],
  rockOutline: 0xFF20405C,
  root: [0xFFE8F4FF, 0xFFB0C6DE, 0xFF7898BC],
  flowers: [(0xFFF0506A, 0xFFFFFFFF)],
);

/// Rank jungle green over red clay.
const jungleIslands = IslandPalette(
  grassOutline: 0xFF0C3018,
  grass: [
    0xFFB8F06C,
    0xFF8DD55A,
    0xFF62BA49,
    0xFF419A3D,
    0xFF2C7536,
    0xFF165030,
  ],
  soil: [
    0xFFD08C60,
    0xFFBC7954,
    0xFFA86748,
    0xFF94543C,
    0xFF774333,
    0xFF5B3129,
    0xFF3E2020,
  ],
  soilOutline: 0xFF221012,
  rock: [0xFFE0E4C8, 0xFFB3B99D, 0xFF878F75, 0xFF5C6650],
  rockOutline: 0xFF2C3428,
  root: [0xFF8CD85C, 0xFF559A48, 0xFF1E5C34],
  flowers: [
    (0xFFFF6A9C, 0xFFFFE27A),
    (0xFFFF9A2E, 0xFFFFFFFF),
    (0xFFB87CF0, 0xFFFFE27A),
  ],
);

/// Rose sandstone paving over patterned brick.
const lampIslands = IslandPalette(
  grassOutline: 0xFF4A2438,
  grass: [
    0xFFFFE4C0,
    0xFFF7CFAA,
    0xFFF0BA93,
    0xFFDCA07E,
    0xFFBC806B,
    0xFF9C6058,
  ],
  soil: [
    0xFFF0C49C,
    0xFFDDAC8B,
    0xFFCB9479,
    0xFFB87C68,
    0xFF99645B,
    0xFF794C4D,
    0xFF5A3440,
  ],
  soilOutline: 0xFF321A2A,
  rock: [0xFF8CF4EC, 0xFF51C9C9, 0xFF2B99A3, 0xFF186478],
  rockOutline: 0xFF0E3444,
  root: [0xFFF0C878, 0xFFBD9256, 0xFF8A5C34],
  flowers: [(0xFFFF7AB0, 0xFFFFE27A)],
);

/// Mown turf over dark earth and grey stone, as round the pitch.
const stadiumIslands = IslandPalette(
  grassOutline: 0xFF143A1E,
  grass: [
    0xFFA6E06A,
    0xFF7FC850,
    0xFF5CAC44,
    0xFF438F3C,
    0xFF2E7034,
    0xFF1D4F2C,
  ],
  soil: [
    0xFFC09068,
    0xFFA67852,
    0xFF8C6244,
    0xFF765039,
    0xFF614131,
    0xFF4B3129,
    0xFF352220,
  ],
  soilOutline: 0xFF20141A,
  rock: [0xFFDAD8D0, 0xFFAEABA8, 0xFF837F84, 0xFF59555F],
  rockOutline: 0xFF2C2A34,
  root: [0xFF9A7452, 0xFF745238, 0xFF4A3226],
  flowers: [
    (0xFFFFB84A, 0xFFFFF4A8),
    (0xFF7CC4F4, 0xFFFFFFFF),
    (0xFFFFFFFF, 0xFFF6D743),
  ],
);

const _inks = {
  'o': 0xFF1E1A1E,
  'w': 0xFFB98452,
  'W': 0xFF7E5434,
  's': 0xFFC8C4B8,
  'S': 0xFF96928A,
  'd': 0xFF66625E,
  'g': 0xFF7CC04C,
  'G': 0xFF3E7A34,
  'y': 0xFFFFE27A,
  'Y': 0xFFD89A2C,
  'r': 0xFFD8483A,
  'R': 0xFF8A2A28,
  'b': 0xFF5A9CE0,
  'B': 0xFF2C5A9C,
  'h': 0xFFFFFFFF,
  'c': 0xFFEDE4CC,
  'C': 0xFFC0B498,
  'k': 0xFF14101A,
  'n': 0xFFF08C3C,
  'p': 0xFFA868D8,
  'P': 0xFF5E3A8C,
  't': 0xFF5CE0D0,
  'T': 0xFF2A8C94,
  'm': 0xFFFFA8C8,
  'i': 0xFFCFF0FF,
  'I': 0xFF8CCBEC,
  'f': 0xFFFFB84A,
  'v': 0xFFD8E070,
};

/// A home under the turf, with a round door and a round window.
const _burrow = Sprite([
  '......gGg........',
  '....gggGggg..WW..',
  '..ggGgggggGggWw..',
  '.gGgggggggggGgg..',
  '.ggggYYYYgggggGg.',
  'gGggYGGGGYggYYggg',
  'ggggYGGyGYgYhhYGg',
  'gGggYGGGGYgYhhYgg',
  'gggggYYYYgggYYggG',
], _inks);

const _pumpkin = Sprite([
  '...G...',
  '..GG...',
  '.nfnnY.',
  'nfnfnnY',
  'nfnfnnY',
  '.nnnnY.',
], _inks);

const _sunflower = Sprite([
  '.yyy.',
  'yyWyy',
  'yWWWy',
  'yyWyy',
  '.yyy.',
  '..G..',
  'gGG..',
  '..GGg',
  '..G..',
], _inks);

const _fence = Sprite([
  '.c...c...c..',
  '.cC..cC..cC.',
  'cccccccccccC',
  '.cC..cC..cC.',
  'cccccccccccC',
  '.cC..cC..cC.',
], _inks);

/// An old tree with a face in its bark.
const _gnarledTree = Sprite([
  '...GG....GGg...',
  '..GgGG.GGgGGg..',
  '.GgGGGGGGGgGGG.',
  'GGGWGGgGGWGGgG.',
  '.GG.WW.GWW.GG..',
  '.....WWWW......',
  '..W..WwWWo..W..',
  '...WWWoWoWWW...',
  '.....WwWWo.....',
  '.....WoooW.....',
  '.....WwWWo.....',
  '....WWwWWWo....',
  '...WW.W.WWWo...',
], _inks);

const _redCap = Sprite([
  '..rrrr..',
  '.rhrrhr.',
  'rrrhrrrR',
  'rhrrrhrR',
  '..cccC..',
  '...cC...',
  '...cC...',
  '..ccCC..',
], _inks);

const _stump = Sprite([
  '.wwwww.',
  'wWwwwWw',
  '.WwWWo.',
  '.WwWWo.',
  'WWwWWWo',
], _inks);

const _fern = Sprite([
  'g..g..g',
  '.g.g.g.',
  'Gg.gGg.',
  '.GgGgG.',
  '..GGG..',
  '...G...',
], _inks);

/// A slender pavilion with a pointed roof.
const _pavilion = Sprite([
  '.......y........',
  '.......T........',
  '......TtT.......',
  '.....TtTTT......',
  '...TTtTTTTTT....',
  '.TTttTTTTTTTTT..',
  'oooooooooooooooo',
  '..hs..hs..hs....',
  '..hs.hyyh.hs....',
  '..hs.hyyh.hs....',
  '..hs.hyyh.hs....',
  '..hs.hyyh.hs....',
  '.hhhhhhhhhhhhs..',
], _inks);

const _autumnTree = Sprite([
  '...nfn...',
  '..nfnnrn.',
  '.nfnnrnnr',
  'nfnnfnnrn',
  '.nnrnnnr.',
  '..rnWrr..',
  '...oW....',
  '....W....',
  '...WWo...',
], _inks);

const _harp = Sprite([
  'yy....',
  'Y.yyy.',
  'YhhhhY',
  'Yhhhy.',
  'Yhhy..',
  'Yhy...',
  'YYYYY.',
], _inks);

const _silverLamp = Sprite([
  '..ss..',
  '.s..i.',
  '.s.ihi',
  '.s.ihi',
  '.s..i.',
  '.S....',
  '.S....',
  '.S....',
  'SSS...',
], _inks);

/// A silver trunk under golden leaves, with a lit platform round it.
const _goldTree = Sprite([
  '....yYyy.....',
  '..yyyYyyyy...',
  '.yYyyyyyYyyY.',
  'yyyyYyyyyyyyY',
  'yYyyyyyYyyYyy',
  '.yyYyyyyyyyY.',
  '...YysSyY....',
  '.....sS......',
  '..hhhhhhhhh..',
  '...ShihihS...',
  '.....sS......',
  '.....sS......',
  '.....sS......',
  '....ssSS.....',
], _inks);

const _whiteBloom = Sprite([
  '.h...h.',
  'hyh.hyh',
  '.h.h.h.',
  '.G.yhG.',
  '..GhG..',
  '..GG...',
], _inks);

const _goldLeaves = Sprite(['...y...', '..yYy.y', '.y.yYyy', 'yYyyYyY'], _inks);

/// The green banner of the riders, a white horse on it.
const _banner = Sprite([
  '.y........',
  '.WGGGGGGGG',
  '.WGhGGGGGG',
  '.WGhhhhhGG',
  '.WGGhhhhhG',
  '.WGGhGGhGG',
  '.WGGhGGhG.',
  '.WGGGGGGGG',
  '.W........',
  '.W........',
  '.W........',
  '.W........',
], _inks);

const _ridersTent = Sprite([
  '.......y.......',
  '.......W.......',
  '......GcG......',
  '.....GGccG.....',
  '....GGccGGG....',
  '...GGcccGGcG...',
  '..GGGccGGccGG..',
  '.GGGcccoGcccGG.',
  '.GGGccoooGccGG.',
  'GGGcccoooGcccGG',
], _inks);

const _hay = Sprite([
  '...yy...',
  '..yYyy..',
  '.yyYyyY.',
  '.yYyyYY.',
  'yyyYyyYY',
  'yYyyYyYY',
], _inks);

const _spears = Sprite([
  's....s',
  's....s',
  'W.gg.W',
  'WgGGgW',
  'WGyyGW',
  'WGyyGW',
  'WgGGgW',
  'W.GG.W',
], _inks);

/// A tower of the white city on its three terraces.
const _whiteTower = Sprite([
  '......b......',
  '......s......',
  '.....hhs.....',
  '.....hos.....',
  '.....hhs.....',
  '....hhhss....',
  '...h.h.h.s...',
  '...hhohhss...',
  '.h.hhhhhss.s.',
  '.hhhohhohsss.',
  'hhhhhhhhhhsss',
  'hohhohhohsoss',
  'hhhhhhhhhhsss',
], _inks);

const _whiteTree = Sprite([
  '...h.hh...',
  '.hhshhshh.',
  'hhshhhhshs',
  '.hhsShshh.',
  '...hSs....',
  '....Ss....',
  '....Ss....',
  '...SSss...',
], _inks);

const _fountain = Sprite([
  '...i...',
  '.i.h.i.',
  '..iIi..',
  '.hhhhs.',
  '...hs..',
  'hIiIiIs',
  '.hhhhs.',
], _inks);

const _blueFlag = Sprite([
  'WBBBB.',
  'WBhBBB',
  'WBBhB.',
  'WBBBBB',
  'W.....',
  'W.....',
  'W.....',
], _inks);

/// A black tower with an eye of fire between its horns.
const _darkTower = Sprite([
  '..k.....k..',
  '..k.nnn.k..',
  '..knfkfnk..',
  '..kk.n.kk..',
  '...kkkkk...',
  '....kdk....',
  '....kfk....',
  '...kkdkk...',
  '...kkkdk...',
  '..kkfkdkk..',
  '..kkkkddk..',
  '.k.kkkdd.k.',
  '.kkkkkkddk.',
], _inks);

const _deadTree = Sprite([
  '.d....d..',
  '..d..d..d',
  '...d.d.d.',
  'd..ddd...',
  '.ddod....',
  '...od....',
  '...odd...',
], _inks);

const _spikes = Sprite([
  '.d...d....',
  '.do..do.d.',
  '.do.dod.d.',
  '.dodo.do..',
  'dddddddddo',
], _inks);

const _marshLight = Sprite([
  '...t...',
  '..tht..',
  '..tht..',
  '...t...',
  '.G...G.',
  '.GG.GG.',
], _inks);

/// A mast with a black flag on it and a net of ropes.
const _mast = Sprite([
  '.....W.......',
  '.....Wkkkkkk.',
  '.....WkhkhkkR',
  '.....Wkkhkkk.',
  '.....Wkhkhkk.',
  '.....W.......',
  '.WWWWWWWWW...',
  '..c..W..c....',
  '..cc.W.cc....',
  '...c.W.c.....',
  '...ccWcc.....',
  '....cWc......',
  '....WWW......',
], _inks);

const _chest = Sprite([
  '.WYWWWYW.',
  'WWYWWWYWW',
  'yhyYyyhyy',
  'YYYYyYYYY',
  'WWYWYWYWW',
  'WWYWWWYWW',
], _inks);

const _barrel = Sprite([
  '.WwwW.',
  'SSSSSd',
  'WwWwWo',
  'WwWwWo',
  'SSSSSd',
  '.WwWo.',
], _inks);

const _cannon = Sprite([
  '.........',
  '.kkkkkkkk',
  'kkddddddk',
  '.kkkkkkkk',
  '.WWWWW...',
  '.oWWoo...',
  '.oo.oo...',
], _inks);

const _shipWheel = Sprite([
  '...w...',
  '.w.w.w.',
  '..www..',
  'wwwYwww',
  '..www..',
  '.w.w.w.',
  '...w...',
  '..WWW..',
], _inks);

const _seaLantern = Sprite(['.k.', 'SSS', 'fyf', 'yhy', 'fyf', 'SSS'], _inks);

/// The lamp that burns in the middle of the wood.
const _streetLamp = Sprite([
  '...k...',
  '..kkk..',
  '.kfyfk.',
  '.kyhyk.',
  '.kfyfk.',
  '..kkk..',
  '...k...',
  '.kkkkk.',
  '...k...',
  '...k...',
  '...k...',
  '...k...',
  '..kkk..',
  '.hhhhh.',
], _inks);

const _snowFir = Sprite([
  '....h....',
  '...hhI...',
  '...GhG...',
  '..hhhGI..',
  '...GGG...',
  '.hhhGhhI.',
  '..GGGGG..',
  'hhhGhhGhI',
  '.GGGGGGG.',
  '....W....',
], _inks);

/// A door into the snow, fur coats in it.
const _wardrobe = Sprite([
  '.WWWWWWWWW.',
  'WwwwwwwwwwW',
  'WwWooooowwW',
  'WwWrBcRowwW',
  'WwWrBcRowYW',
  'WwWrBcRowwW',
  'WwWrBcRowwW',
  'WwWrBcRowwW',
  'WwWooooowwW',
  'WWWWWWWWWWW',
], _inks);

const _iceStatue = Sprite([
  '..iI..',
  '.iiiI.',
  '..iI..',
  'iiiiII',
  'i.iI.I',
  '..iI..',
  '..iII.',
  '.iiiI.',
  'IIIIII',
], _inks);

const _sledge = Sprite([
  'w......',
  'wrrrrr.',
  'wwwwwww',
  '.Y..Y..',
  'YYYYYYy',
], _inks);

/// A face of stone with green eyes, vines on its brow.
const _stoneFace = Sprite([
  '..GGgGGgGG..',
  '.gSSSSSSSdG.',
  'gSsSSSSSSSdg',
  '.Sddd.SdddSd',
  '.SdtdSSdtdSd',
  '.SdddSSdddSd',
  '.SSSSddSSSSd',
  '.SSSSddSSSSd',
  '.SkhkhkhkhSd',
  '.SkkkkkkkkSd',
  '.SSSSSSSSSdd',
], _inks);

const _dice = Sprite([
  '.ccccccC.',
  'chhhhhhcC',
  'chkhhkhcC',
  'chhhhhhcC',
  'chhkkhhcC',
  'chkhhkhcC',
  'chhhhhhcC',
  '.ccccccC.',
], _inks);

const _drum = Sprite([
  '.cccccc.',
  'rchhhhcR',
  'rYrrYrYR',
  'rrYYrYrR',
  'rYrrYrYR',
  '.rYYrrR.',
], _inks);

const _biter = Sprite([
  '.mm..mm.',
  'mrhmhhrm',
  '.rrhrrr.',
  '..rrrr..',
  '...gG...',
  '.g.gG.g.',
  '.ggGGgg.',
], _inks);

const _junglePalm = Sprite([
  '.ggg..ggg..',
  'gGGgGgGGgg.',
  'g..gGGg..Gg',
  '..gGWGGg..g',
  '.g..W..Gg..',
  'g...Ww..g..',
  '....W......',
  '...Ww......',
  '...W.......',
  '..WWw......',
], _inks);

/// A lamp of gold, blue smoke rising from its spout.
const _oilLamp = Sprite([
  '..........bi...',
  '...........ib..',
  '......Y...bi...',
  '.....yyY....i..',
  '....yyyyY...b..',
  '.Y.yyyyyyY.Yy..',
  'Y.YyhyyyyYYyY..',
  'Y..YyrytyYYY...',
  '.YYYYyyyYY.....',
  '.....YYY.......',
  '...yyyyyyY.....',
], _inks);

const _domeHouse = Sprite([
  '......y......',
  '......y......',
  '.....TTT.....',
  '....TtTTT....',
  '...TttTTTT...',
  '...TtTTTTT...',
  '....YYYYY....',
  '.cccccccccC..',
  '.ccCyyCccCC..',
  '.ccyyyycyCC..',
  '.ccyyyyccCC..',
  'cccyyyycccCC.',
], _inks);

const _clayJar = Sprite([
  '.nRR.',
  '..nR.',
  '.nnnR',
  'nfnnR',
  'nyyyR',
  'nnnnR',
  '.nnR.',
], _inks);

const _carpets = Sprite([
  '.rry.bbY.',
  'rYrrbybbY',
  'rrYrbbybY',
  '.rrrybbbY',
  '.gGgGgGgy',
  'gygGGgyGG',
  '.gGgGgGg.',
], _inks);

const _lantern = Sprite(['.Y.', 'YyY', 'mhm', 'yhy', 'mhm', '.Y.'], _inks);

const _silverDrop = Sprite(['.s.', 'sis', 'ihi', 'ihi', 'sis', '.s.'], _inks);

const _iceDrop = Sprite(['iIi', 'iI.', 'iI.', '.I.', '.I.'], _inks);

/// A tent of the orange team with a pennant on top.
const _teamTent = Sprite([
  '......Wnn....',
  '......Wnnnn..',
  '......Wnn....',
  '.....nhY.....',
  '....nnhhY....',
  '...nnhhnYY...',
  '..nnnhhnnYC..',
  '.nnnhhhnnYYC.',
  'nnnnhhhnnnYYC',
  'YcYCYcYCYcYCY',
  '.nnhhooohnY..',
  '.nnhhooohnY..',
  '.nnhooooohY..',
], _inks);

/// A ring on a pole, to train goals on.
const _goalRing = Sprite([
  '..yyyy..',
  '.yfYYfY.',
  'yf....fY',
  'yY....YY',
  'yY....YY',
  'yf....fY',
  '.yfYYfY.',
  '..yYYY..',
  '...wW...',
  '...wW...',
  '...wW...',
  '...wW...',
  '..wwWW..',
], _inks);

/// The cup they play for.
const _cup = Sprite([
  '.yyyyyyY.',
  'yyhyyyYYY',
  'y.hyyyY.Y',
  'yyhyyyYYY',
  '..yyyYY..',
  '...yYY...',
  '....Y....',
  '...yYY...',
  '..WWWWW..',
  '..wwwWW..',
], _inks);

/// Brooms that lean on a rack.
const _broomRack = Sprite([
  '.w...w...w.',
  '.w...w...w.',
  'WWWWWWWWWWW',
  '.w...w...w.',
  '.w...w...w.',
  '.r...b...r.',
  'yyY.yyY.yyY',
  'yfY.yfY.yfY',
  'yYY.yYY.yYY',
  'W.........W',
], _inks);

/// The chest the balls of a match are kept in, open.
const _ballChest = Sprite([
  '.WWWWWWWWW.',
  '.WRRRRRRRW.',
  '..rr...dd..',
  '.rrrR.dsdd.',
  'wwwwwwwwwwW',
  'wWwwwyywwWW',
  'wWwwwYYwwWW',
  'WWWWWWWWWWW',
], _inks);

/// A pennant of the blue team.
const _bluePennant = Sprite([
  'Wbb....',
  'Wbbbb..',
  'Wbyybbb',
  'WbbbbB.',
  'WbBB...',
  'W......',
  'W......',
  'W......',
  'W......',
], _inks);

/// The things on the islands of a style; null for one that is of no tale.
IslandProps? taleProps(IslandStyle style) => switch (style) {
  IslandStyle.hills => const IslandProps(
    large: [_burrow, _sunflower, _pumpkin],
    small: [_sunflower, _pumpkin, _fence],
  ),
  IslandStyle.oldwood => const IslandProps(
    large: [_gnarledTree, _redCap, _stump],
    small: [_redCap, _fern, _stump],
    masonry: Masonry.boulders,
  ),
  IslandStyle.falls => const IslandProps(
    large: [_pavilion, _autumnTree, _harp],
    small: [_autumnTree, _silverLamp, _harp],
    masonry: Masonry.brick,
  ),
  IslandStyle.goldwood => const IslandProps(
    large: [_goldTree, _goldLeaves, _silverLamp],
    small: [_whiteBloom, _silverLamp, _goldLeaves],
    hanging: _silverDrop,
  ),
  IslandStyle.plains => const IslandProps(
    large: [_ridersTent, _banner, _hay],
    small: [_spears, _hay, _banner],
  ),
  IslandStyle.whitecity => const IslandProps(
    large: [_whiteTower, _whiteTree, _fountain],
    small: [_fountain, _blueFlag, _whiteTree],
    masonry: Masonry.brick,
    slab: true,
  ),
  IslandStyle.blackland => const IslandProps(
    large: [_darkTower, _deadTree, _spikes],
    small: [_spikes, _deadTree, _marshLight],
    masonry: Masonry.boulders,
    slab: true,
  ),
  IslandStyle.corsairs => const IslandProps(
    large: [_mast, _chest, _cannon],
    small: [_barrel, _cannon, _chest, _shipWheel],
    hanging: _seaLantern,
    masonry: Masonry.brick,
    slab: true,
  ),
  IslandStyle.winter => const IslandProps(
    large: [_streetLamp, _wardrobe, _snowFir],
    small: [_snowFir, _iceStatue, _sledge],
    hanging: _iceDrop,
  ),
  IslandStyle.jungle => const IslandProps(
    large: [_stoneFace, _dice, _junglePalm],
    small: [_dice, _drum, _biter],
    masonry: Masonry.boulders,
  ),
  IslandStyle.lamp => const IslandProps(
    large: [_oilLamp, _domeHouse, _carpets],
    small: [_clayJar, _carpets, _oilLamp],
    hanging: _lantern,
    masonry: Masonry.brick,
    slab: true,
  ),
  IslandStyle.stadium => const IslandProps(
    large: [_teamTent, _goalRing, _broomRack],
    small: [_cup, _bluePennant, _ballChest, _goalRing],
  ),
  _ => null,
};
