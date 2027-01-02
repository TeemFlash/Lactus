"""Midgard, the middle yard, the world of people, by a fjord in summer: long
houses roofed with turf, dragon ships, rune stones, a fence of the brows of
Ymir on the hills, the foot of the rainbow bridge, and in the sea the serpent
that lies round the whole earth and bites its own tail."""

from types import SimpleNamespace

from tales import *

s = Scene(
    "midgard",
    (330, 0.7, 3.9, (1, 0.92, 0.78)),
    (4600, "D4E6EC", "86B8DC"),
    300,
    (0.36, 0.55, 0.85),
    0.75,
)
EYE = 8
dice = np.random.RandomState(34)


def peaks(x, y):
    column, far = around(x, y)
    fjord = smooth(off(column, 600), 50, 165)
    z = massif(x, y, 1500, 33) * 1080 * smooth(far, 430, 1250)
    return z * (0.1 + 0.9 * fjord) * (1 - 0.3 * smooth(off(column, TRUNK), 80, 30)) - 30


def slopes(x, y, z, slope):
    return mountain(x, y, z, slope, 760, 0.62, ("3E7038", "86A650"), seed=33)


s.land(
    "far",
    peaks,
    slopes,
    s.look("rock", "E0E0E0", "FFFFFF", 0.03, tinted=True, bump=0.5),
    430,
    4600,
    420,
    2160,
)


def ground(x, y):
    column, far = around(x, y)
    sea = smooth(off(column, 600), 235, 175) * smooth(far, 17, 23)
    z = -EYE + 1.7 + rough(x / 20, y / 20, 3, 5) * 1.2 * smooth(far, 5, 25)
    z = z + smooth(far, 45, 200) * (rough(x / 70, y / 70, 5, 4) * 14 + 13)
    return z * (1 - sea) + (-EYE - 5) * sea


def grassy(x, y, z, slope):
    column, far = around(x, y)
    color = fade(rgb("4E7E30"), rgb("8EB048"), smooth(rough(x / 9, y / 9, 9), -0.5, 0.5))
    # Fields of barley and flax behind the houses.
    field = (np.sin(column / 7) > 0) & (far > 58) & (far < 105) & (off(column, 60) < 210)
    color = np.where(
        field[..., None],
        fade(rgb("D8B84A"), rgb("6E92C8"), (np.sin(column / 14 + 1) > 0) * 0.55),
        color,
    )
    color = fade(color, rgb("7A7468"), smooth(slope, 0.2, 0.34))
    path = np.exp(
        -((((column - 100 + 14 * np.sin(far / 6) + 540) % 1080 - 540) / (60 / far * 4)) ** 2)
    )
    color = fade(color, rgb("B89A6A"), path * (far < 60) * 0.85)
    return fade(color, rgb("C8BC94"), smooth(z, -EYE + 0.9, -EYE - 0.2))


turf = s.look("turf", "B8B8B8", "FFFFFF", 0.7, tinted=True, bump=0.9)
s.land("land", ground, grassy, turf, 4, 620, 420, 1080)
stand = standing(ground)
water = s.look("sea", "1E5A78", "3E86A0", 0.1, rough=0.09, bump=0.12)
s.put("land", s.mesh(Shape().lathe([(900, 0), (900, 0.05)], 120), water), (0, 0, -EYE - 0.1))
wood = s.look("wood", "4A3222", "8A6240", 1.6, bump=0.7)
roof = s.look("roof", "4E7A2C", "96B24A", 1.1, bump=1.2)
gold = s.look("gold", "D8982C", "FFDA78", 1, rough=0.3, metal=0.5, glow=0.2)
dark = s.look("dark", "1E1612", "32261E", 1)
light = s.look("light", "FFB04A", "FFE09A", 1, glow=2.5)
stone = s.look("stone", "6E7074", "A8A8A4", 1.2, bump=0.9)
red = s.look("red", "A82E22", "D05A40", 1)
cream = s.look("cream", "E0D4B8", "FFF8E4", 1)
blue = s.look("blue", "2A5A92", "5A8CC0", 1)

house = s.mesh(longhouse(), (wood, roof, gold, dark, light))
small = s.mesh(longhouse(9, 4.6), (wood, roof, gold, dark, light))
for column, far, turn, mesh, size in (
    (58, 31, 0.35, house, 1.15),
    (150, 36, -0.4, house, 1.05),
    (16, 44, 0.7, small, 1.1),
    (110, 52, 0.1, house, 1.0),
    (1040, 36, 0.4, small, 1.1),
    (190, 27, 0.9, small, 0.9),
    (980, 48, -0.3, house, 1.0),
    (930, 40, 0.6, small, 1.0),
):
    s.put("land", mesh, stand(column, far, -0.3), facing(column, turn), size)

# --- A church of staves before there were churches: the hall of the ring oath.
stave = Shape()
z = 0
for k, (wide, high) in enumerate(((9, 3.2), (6.4, 3.0), (4.2, 2.8), (2.2, 2.4))):
    stave.box((wide, wide, high), (0, 0, z), 0)
    for x in np.linspace(-0.5, 0.5, 7):
        for side in range(4):
            c, d = math.cos(side * math.pi / 2), math.sin(side * math.pi / 2)
            stave.box(
                (0.2, 0.2, high),
                ((x * c + 0.5 * d) * wide, (x * d - 0.5 * c) * wide, z),
                2 if abs(x) > 0.49 else 0,
            )
    z += high
    slope = wide * 0.5
    for side in range(4):
        c, d = math.cos(side * math.pi / 2), math.sin(side * math.pi / 2)
        low, up = wide / 2 + 1.0, wide * 0.32
        pts = [
            (-low, -low, z - 0.5),
            (low, -low, z - 0.5),
            (up, -up, z + slope * 0.62),
            (-up, -up, z + slope * 0.62),
        ]
        stave.add([(x * c - y * d, x * d + y * c, h) for x, y, h in pts], [(0, 1, 2, 3)], 1)
        stave.tube(
            [
                (low * c + low * d, low * d - low * c, z - 0.5),
                ((low + 0.7) * c + (low + 0.7) * d, (low + 0.7) * d - (low + 0.7) * c, z + 0.7),
            ],
            (0.15, 0.05),
            2,
            5,
        )
    z += slope * 0.45
stave.lathe([(1.7, 0), (0.05, 5.4)], 4, (0, 0, z), 1, False, math.pi / 4).box(
    (1.6, 0.4, 2.4), (0, -4.6, 0), 3
)
s.put(
    "land",
    s.mesh(stave, (wood, s.look("shingle", "2E2A2A", "5E5048", 1.6, bump=0.8), gold, dark)),
    stand(236, 36, -0.2),
    facing(236, 0.3),
    1.15,
)

# --- Ships at the jetty, one under sail; nets, racks of fish.
looks = (wood, red, cream, gold)
ship, bare = s.mesh(dragon_ship(), looks), s.mesh(dragon_ship(False), looks)
for column, far, turn, mesh, size in (
    (452, 34, 0.35, ship, 1.0),
    (520, 62, 2.7, ship, 1.0),
    (404, 27, 0.5, bare, 0.85),
    (740, 88, 0.4, ship, 1.0),
    (560, 130, 0.2, ship, 1.0),
):
    s.put("land", mesh, at(column, far, -EYE - 0.1), facing(column, turn), size)
pier = Shape()
for k in range(26):
    pier.box((0.62, 2.8, 0.16), (k * 0.7, 0, 1.0))
    if k % 4 == 0:
        for y in (-1.3, 1.3):
            pier.tube([(k * 0.7, y, -4), (k * 0.7, y, 1.9)], 0.16, 0, 6)
s.put("land", s.mesh(pier, wood), at(424, 16, -EYE - 0.1), facing(424, math.pi / 2 - 0.35))
rack = Shape()
for x in (-2, 2):
    rack.tube([(x, -0.9, 0), (x, 0, 2.6)], 0.08, 0, 5).tube([(x, 0.9, 0), (x, 0, 2.6)], 0.08, 0, 5)
for z_ in (1.4, 2.4):
    rack.tube([(-2.3, 0, z_), (2.3, 0, z_)], 0.06, 0, 5)
    for x in np.linspace(-1.8, 1.8, 11):
        rack.ball((0.11, 0.06, 0.36), (x, 0, z_ - 0.4), 1, 6)
rack = s.mesh(rack, (wood, s.look("fish", "8EA4B0", "D8E4E8", 3)))
for column, far in ((364, 18), (378, 20), (350, 21)):
    s.put("land", rack, stand(column, far), facing(column, 0.3))

# --- Jormungandr: coils that rise from the sea, and the head with its tail.
scale = s.look("scale", "1E4E4A", "5EA08A", 0.9, rough=0.3, bump=1)
belly = s.look("belly", "B8B06A", "E8E0A0", 1)
worm = Shape()


def coil(column, wide, high, thick, far):
    t = np.linspace(0, 1, 26)
    line = np.array(
        [
            at(
                column + (q - 0.5) * wide,
                far + 6 * math.sin(q * math.pi),
                -EYE - 3 + high * math.sin(q * math.pi),
            )
            for q in t
        ]
    )
    worm.tube(line, thick, 0, 14)
    for a, b in zip(line[1:-1:1], line[2::1]):
        m = (a + b) / 2
        worm.lathe([(thick * 0.36, 0), (0.02, thick * 0.95)], 4, m + (0, 0, thick * 0.86), 0, False)


for column, wide, high, thick in (
    (560, 34, 15, 2.6),
    (604, 30, 12, 2.4),
    (642, 26, 9.5, 2.1),
    (675, 22, 7.5, 1.8),
    (703, 18, 6, 1.4),
):
    coil(column, wide, high, thick, 74)
neck = np.array(
    [
        at(c, f, h - EYE)
        for c, f, h in ((505, 72, -4), (506, 70, 8), (510, 67, 18), (517, 64, 24), (526, 61, 25))
    ]
)
q = np.linspace(0, 4, 24)
neck = np.stack([np.interp(q, range(5), neck[:, k]) for k in range(3)], 1)
neck = np.stack(
    [np.convolve(np.pad(neck[:, k], 2, "edge"), np.ones(5) / 5, "valid") for k in range(3)], 1
)
worm.tube(neck, np.linspace(3.0, 2.3, 24), 0, 14)
s.put("land", s.mesh(worm, scale))
head = (
    Shape()
    .ball((3.6, 2.4, 1.9), (0, 0, 0))
    .ball((3.0, 1.7, 1.1), (3.2, 0, 0.1))
    .ball((3.4, 1.6, 0.8), (2.6, 0, -1.9), 1, 12, 0, 0.3)
)
for side in (-1, 1):
    head.ball(0.6, (1.6, side * 1.55, 1.3), 2, 8).tube(
        [(-1.4, side * 1.6, 1.2), (-3.6, side * 2.6, 2.8), (-5.6, side * 2.8, 2.9)],
        (0.6, 0.4, 0.05),
        3,
        7,
    )
    for k in range(5):
        head.lathe([(0.26, 0), (0.01, -1.1)], 5, (2.0 + k * 0.85, side * 1.2, -0.5), 3, False)
s.put(
    "land",
    s.mesh(head, (scale, belly, s.look("eye", "FFC020", "FFF080", glow=4), cream)),
    neck[-1] + (0, 0, 0.5),
    facing(530, 0.35),
    0.95,
    0.12,
)
foam = Shape()
for column, far in [
    (c + o, 73)
    for c, w in ((560, 34), (604, 30), (642, 26), (675, 22), (703, 18))
    for o in (-w / 2, w / 2)
] + [(505, 71)]:
    for k in range(7):
        foam.ball(
            (1.1, 1.1, 0.35),
            at(column + dice.randn() * 1.6, far + dice.randn() * 1.6, -EYE + 0.1),
            0,
            7,
        )
s.put("land", s.mesh(foam, s.look("foam", "E8F8FC", "FFFFFF", glow=0.2)))

# --- The fence of Ymir's brows along the hills, and rune stones.
fence = Shape()
for c in np.arange(690, 1500, 0.9):
    c = c % ROUND
    if off(c, 600) < 215:
        continue
    far = 150 + 12 * math.sin(c / 30)
    x, y, _ = at(c, far)
    z_ = float(ground(np.array(x), np.array(y)))
    fence.lathe([(0.75, -1), (0.7, 8), (0.02, 10.5)], 5, (x, y, z_), 0, False)
s.put("land", s.mesh(fence, s.look("ashwood", "6E5A44", "A88E68", 0.6)))
paint = s.look("paint", "B8281C", "E0503A", 2)
for k, (column, far, high) in enumerate(
    ((820, 16, 3.4), (846, 18, 4.2), (872, 16, 3.0), (300, 17, 3.6), (128, 15, 2.6))
):
    s.put(
        "land",
        s.mesh(runestone(30 + k, high), (stone, paint)),
        stand(column, far, -0.2),
        facing(column, dice.randn() * 0.3),
        1,
        dice.randn() * 0.06,
    )
ring_ = Shape()
for k in range(24):
    b = k / 24 * math.tau
    ring_.join(
        boulder((0.6, 0.6, 1.1 + 0.5 * (k % 12 == 0)), k), (math.cos(b) * 7, math.sin(b) * 3.4, 0.4)
    )
s.put("land", s.mesh(ring_, stone), stand(778, 24, -0.1), facing(778))

# --- People, sheep, goats on the roof, a fire, a smithy wheel, washing.
skin = s.look("skin", "C89A78", "E8C0A0", 3)
hair = s.look("hair", "A87A32", "E0B860", 4)


def norse_man(robe, shield=False):
    m = (
        Shape()
        .lathe([(0.3, 0), (0.24, 0.9), (0.26, 1.35), (0.12, 1.5)], 10)
        .ball((0.15, 0.15, 0.18), (0, 0, 1.66), 1, 8)
        .ball((0.17, 0.17, 0.16), (0, 0.04, 1.72), 2, 8)
    )
    m.ball((0.12, 0.09, 0.2), (0, -0.12, 1.5), 2, 6).tube(
        [(-0.26, 0, 1.35), (-0.42, -0.2, 0.95)], 0.08, 0, 5
    ).tube([(0.26, 0, 1.35), (0.42, -0.25, 1.05)], 0.08, 0, 5)
    if shield:
        m.lathe(
            [(0.45, 0), (0.4, 0.08), (0.1, 0.16)],
            12,
            (-0.4, -0.3, 1.0),
            3,
            True,
            math.pi / 2,
            -math.pi / 2,
        ).tube([(0.45, -0.25, 0), (0.45, -0.25, 2.5)], 0.03, 2, 4)
    return s.mesh(m, (robe, skin, hair, red))


folk = [
    norse_man(robe, k == 1)
    for k, robe in enumerate((blue, red, cream, s.look("green", "3A6A3E", "6A9A5A", 1), dark))
]
for k in range(64):
    middle, wide, near_ = ((100, 40, 16), (380, 18, 17), (1000, 40, 20), (230, 24, 20))[k % 4]
    s.put(
        "land",
        folk[k % 5],
        stand(middle + dice.randn() * wide, near_ + dice.rand() * 14),
        dice.rand() * 6,
        1.3,
    )
ram = Shape().ball((0.55, 0.34, 0.36), (0, 0, 0.72)).ball((0.2, 0.12, 0.15), (0.66, 0, 0.86), 1)
for x in (-0.3, 0.3):
    for y in (-0.16, 0.16):
        ram.tube([(x, y, 0.5), (x, y, 0)], 0.05, 1, 5)
ram = s.mesh(ram, (s.look("fleece", "E0DAC8", "FFFFFF", 5), dark))
for k in range(34):
    s.put(
        "land",
        ram,
        stand((900, 960, 830)[k % 3] + dice.randn() * 14, 24 + dice.rand() * 14),
        dice.rand() * 6,
        1.25,
    )
fire = Shape()
for k in range(7):
    b = k / 7 * math.tau
    fire.tube([(math.cos(b) * 0.7, math.sin(b) * 0.7, 0), (0, 0, 0.8)], 0.09, 0, 5).lathe(
        [(0.2, 0), (0.26, 0.4), (0.01, 1.3 + (k % 3) * 0.3)],
        6,
        (math.cos(b) * 0.2, math.sin(b) * 0.2, 0.1),
        1,
    )
s.put(
    "land",
    s.mesh(fire, (wood, s.look("flame", "FF7A1C", "FFD04A", 2, glow=5, bump=0))),
    stand(92, 17),
)
line = Shape()
for x in (-3, 3):
    line.tube([(x, 0, 0), (x, 0, 2.5)], 0.08, 0, 5)
line.tube([(-3, 0, 2.4), (0, 0, 2.2), (3, 0, 2.4)], 0.03, 0, 4)
for k, x in enumerate((-2.2, -1.1, 0.1, 1.2, 2.2)):
    line.box((0.8, 0.05, 1.2), (x, 0, 1.05), 1 + k % 4)
s.put("land", s.mesh(line, (wood, red, cream, blue, gold)), stand(1066, 20), facing(1066, 0.2))
fir = [
    s.mesh(conifer(9, 80 + k), (s.look("fir", "1E4028", "44703C", 0.6, bump=0), wood))
    for k in range(3)
]
for k in range(900):
    column, far = dice.rand() * ROUND, 60 * (9 ** dice.rand())
    x, y, _ = at(column, far)
    if (
        noise(x / 70, y / 70, 40) < 0.05
        or off(column, 600) < 215
        or far < 110
        and off(column, 60) < 215
    ):
        continue
    s.put("land", fir[k % 3], stand(column, far, -0.4), dice.rand() * 6, 0.8 + dice.rand() * 0.8)
birch, path = trunk(9, 0.3, 11, 0.06, 4)
tips = boughs(birch, path, 2.6, 12, 14, start=0.3, up=0.6)
crown, tint = leaves(tips, 1.0, 8000, 0.15, 5, [rgb(c) for c in ("41701C", "7FAE32", "C9DE66")])
leaf = s.look("leaf", "D8D8D8", "FFFFFF", 0.5, tinted=True, bump=0, glow=0.2)
birch, crown = s.mesh(
    birch, s.look("birch", "E8E4DC", "4A4640", 1.6, stretch=(0.5, 0.5, 4), contrast=(0.6, 0.66))
), s.mesh(crown, leaf, tint)
for column, far, size in (
    (330, 27, 1.1),
    (312, 33, 1.3),
    (890, 32, 1.2),
    (914, 26, 1.0),
    (800, 34, 1.2),
    (276, 28, 1.0),
    (1010, 27, 1.0),
    (760, 40, 1.3),
):
    for part in (birch, crown):
        s.put("land", part, stand(column, far, -0.2), column, size)

# --- Close by: a fence of stakes with shields on it, daisies and cornflowers
# in bunches, harebells of fern, a sheaf or two.
here = SimpleNamespace(s=s)
s.sparse = False
green, dark = s.look("stem", "4E7A24", "8EB04A", 1), s.look("frond", "2E5E2A", "5E8E3A", 1)
fence = Shape()
for k in range(5):
    high = 1.25 + 0.18 * math.sin(k * 2.3)
    fence.lathe([(0.11, -0.3), (0.1, high), (0.01, high + 0.24)], 7, (k * 0.62 - 1.24, 0, 0))
for z in (0.45, 0.95):
    fence.tube([(-1.5, -0.1, z), (0, -0.14, z + 0.08), (1.5, -0.1, z - 0.03)], 0.055, 0, 6)
shields = []
for color in ("B8342C", "2E5E9A"):
    shield = Shape()
    disc(shield, 0.62, 0.12, (0.2, -0.28, 0.72), 0, 20)
    disc(shield, 0.19, 0.2, (0.2, -0.34, 0.72), 1, 10)
    shields.append(s.mesh(shield, (s.look("shield" + color, color, grain=0.5), gold)))
fence = s.mesh(fence, wood)


def posy(petal, seed):
    """Flowers on long stems with leaves at their feet."""
    own, f = np.random.RandomState(seed), Shape()
    for _ in range(7):
        x, y, high = own.randn() * 0.4, own.randn() * 0.15, 0.7 + own.rand() * 0.6
        f.tube([(x * 0.4, y, 0), (x, y, high)], 0.03, 1, 5)
        for j in range(8):
            a = j / 8 * math.tau
            f.ball((0.13, 0.05, 0.05), (x + math.cos(a) * 0.17, y - 0.05, high + math.sin(a) * 0.17), 0, 5, 0, -a)
        f.ball(0.085, (x, y - 0.1, high), 2, 7)
        blade_leaf(f, (x * 0.4, y, 0), own.rand() * 6.3, 0.9, 0.09, 1.3, 1.0, 1)
    return s.mesh(f, (s.look("posy" + petal, petal, glow=0.15), green, gold))


daisies, corn = posy("FFFFFF", 3), posy("4A6AE0", 4)
sheaf = s.mesh(wheat(6, 22, 1.5), (s.look("stalk", "B89A4A", "D8C070", 1), s.look("ear", "E0B048", "F8DC88", 1)))
ferny = s.mesh(fern(4, 9, 1.5), (green, dark))
front(
    here,
    ((fence, shields[0]), daisies, ferny, corn, sheaf, daisies, (fence, shields[1]), corn, ferny, daisies, sheaf),
    uneven(23, 12),
    9,
    0.95,
)

# --- The sky, with the foot of Bifrost and the tree behind the clouds.
puff = s.look("puff", "FFFFFF", "E4ECF6", grain=0.2, rough=1, bump=0, glow=0.2, fog=False)
clouds(
    s,
    "sky",
    puff,
    (
        (60, 120, 120, 0.5),
        (330, 80, 150, 0.6),
        (440, 190, 110, 0.4),
        (600, 130, 170, 0.6),
        (790, 60, 130, 0.5),
        (880, 180, 120, 0.4),
        (1000, 90, 130, 0.5),
        (510, -50, 150, 0.5),
        (130, -90, 140, 0.5),
        (900, -90, 150, 0.5),
        (700, 214, 80, 0.3),
        (40, 226, 70, 0.3),
    ),
    61,
)
bark = s.look("bark", "5E564E", "B0A898", 0.16, stretch=(1, 1, 0.22), bump=1.2)
whole_tree(s, "sky", bark, ("2E6A4A", "4E9A54", "9CCB6A", "E0F0A0"), 300, 82, 96)
day = heaven(
    ((-160, "2A62AE"), (0, "4A90D4"), (180, "8EC4EA"), (300, "D8ECF2"), (480, "D8ECF2")),
    ((330, 60, 90, "FFF6D8", 0.5),),
)
y, x = np.mgrid[-OVER:TALL, 0:ROUND].astype(np.float32)
dx = (x - 1000 + ROUND / 2) % ROUND - ROUND / 2
reach = np.hypot(dx, (y - 300) * 0.86)
for k, color in enumerate(("E8504A", "F09A3A", "F4E05A", "6AD07A", "4AA8E8", "8A6AE0")):
    share = (((reach > 236 - k * 5) & (reach <= 241 - k * 5)) * 0.5)[..., None]
    day = day * (1 - share) + np.array([int(color[i : i + 2], 16) for i in (4, 2, 0)]) * share
s.puffy = True
s.render(
    ("sky", "far", "land", "near"),
    after=lambda name, image, mask: (
        over(*haze(image, mask, "B4D6EC", 90, 270, 0.6, 0.12), np.float32(day))
        if name == "sky"
        else haze(image, mask, "CFE4F0", 110, 306, 0.62, 0.1)
        if name == "far"
        else (image, mask)
    ),
    style=dabs(4, 3, 14),
    color=1.12,
    thin=("land", "near"),
)
