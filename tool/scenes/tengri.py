"""The sky of Tengri: the steppe under Khan Tengri, the tree Baiterek with the
golden egg of the bird Samruk, a lake, yurts and the stone men of the steppe."""

from kit import *
from parts import *
from tales import blade_leaf, uneven

s = Scene(
    "tengri",
    (330, 0.8, 4.2, (1, 0.93, 0.8)),
    (9000, "CFE2F0", "8FBDE4"),
    300,
    (0.36, 0.55, 0.9),
    0.75,
)
SUN = 66, 92  # the column and the row of the sun in the sky
EYE = 8  # the eye is this high above the lake
white, slate = rgb("F4F8FF"), rgb("5E6478")
steppe = np.array([rgb(c) for c in ("5F7A2C", "86993C", "A9AE52", "4E6B2A")])


def fade(a, b, share):
    return a * (1 - share[..., None]) + b * share[..., None]


# --- Khan Tengri and its range. The pyramid of marble stands over all else.
def around(x, y):
    return np.arctan2(x, y) % math.tau / math.tau * ROUND, np.hypot(x, y)


def peaks(x, y):
    column, far = around(x, y)
    base = massif(x, y, 2600, 3) * 2300 * smooth(far, 1500, 3000)
    base *= 0.72 + 0.28 * np.cos((column - 150) / ROUND * math.tau)
    spot = at(110, 3300)
    d = np.hypot(x - spot[0], y - spot[1])
    way = np.arctan2(y - spot[1], x - spot[0])
    sides = np.abs(np.cos(way * 2 + 0.5)) * 0.25 + 0.85
    top = (
        3500
        - d * sides * 2.0
        + (ridged(x / 700, y / 700, 5, 6, 0.42) - 0.5) * np.minimum(d, 700) * 0.9
    )
    return np.maximum(base, top) - 60


def rock(x, y, z, slope):
    return mountain(x, y, z, slope, 1900, 0.5, ("56763A", "93A250"), stone=("5E4A7C", "9A6A94", "D0908E", "F0C4A0"), seed=3)


s.land(
    "far",
    peaks,
    rock,
    s.look("rock", "E0E0E0", "FFFFFF", 0.02, tinted=True, bump=0.5),
    1300,
    6500,
    420,
    2160,
)


# --- The steppe with a lake, and hills behind it.
def ground(x, y):
    column, far = around(x, y)
    hills = (
        rough(x / 260, y / 260, 21, 4) * 26 * smooth(far, 120, 900) + smooth(far, 300, 1500) * 60
    )
    knolls = rough(x / 40, y / 40, 22, 4) * 1.6 * smooth(far, 5, 40)
    lake = smooth(np.abs((column - 590 + 540) % ROUND - 540), 190, 90) * smooth(far, 30, 50)
    lake = lake * smooth(far, 420, 260) * (1 + rough(x / 60, y / 60, 23, 3) * 0.6)
    near = 1.4 + 0.8 * smooth(far, 15, 6)
    return -EYE + near + knolls + hills * (1 - lake) - lake * 9


def green(x, y, z, slope):
    mix = smooth(rough(x / 30, y / 30, 31), -0.6, 0.6)
    color = fade(steppe[0], steppe[1], mix)
    color = fade(color, steppe[2], smooth(rough(x / 90, y / 90, 32), 0, 0.7))
    color = fade(color, rgb("8C7C5A"), smooth(slope, 0.09, 0.2))
    return fade(color, rgb("C8B98A"), smooth(z, -EYE + 1.2, -EYE - 0.4))


turf = s.look("turf", "B0B0B0", "FFFFFF", 0.6, tinted=True, bump=0.9)
s.land("land", ground, green, turf, 5, 1500, 420, 1080)
water = s.look("water", "2C6E9C", "3C86B0", 0.05, rough=0.04, bump=0.0)
turn, away = np.meshgrid(np.linspace(380, 800, 90) / ROUND * math.tau, np.geomspace(24, 430, 40))
flat = np.dstack([np.sin(turn) * away, np.cos(turn) * away, np.full(turn.shape, -EYE - 0.6)])
s.put("land", s.mesh(Shape().sheet(flat), water))


def stand(column, far, up=0.0):
    x, y, _ = at(column, far)
    return np.array((x, y, float(ground(np.array(x), np.array(y))) + up))


# --- Baiterek, with the nest and the egg, and Aidahar the serpent about it.
bark = s.look("bark", "4A3826", "8E7656", 1.1, stretch=(3, 3, 0.35), bump=1.0)
leaf = s.look("leaf", "D8D8D8", "FFFFFF", 0.5, tinted=True, bump=0, glow=0.22)
gold = s.look("gold", "FFC838", "FFE27A", 0.4, rough=0.22, metal=0.75, glow=0.25)
wood, path = trunk(20, 2.3, 5, 0.01, 9)
ends = boughs(wood, path, 9, 8, 16, thick=0.3, start=0.45, forks=5, up=0.7)
crown, tint = leaves(
    ends,
    2.5,
    90000,
    0.2,
    4,
    [rgb(c) for c in ("1E4418", "3C7A24", "78B038", "C6DC64")],
    light=(-0.5, 0.3, 0.8),
)
tree = stand(200, 30)
s.put("land", s.mesh(wood, bark), tree)
s.put("land", s.mesh(crown, leaf, tint), tree)
nest = Shape()
dice = np.random.RandomState(6)
for _ in range(150):
    a, b = dice.rand() * math.tau, dice.rand() * 1.2 + 0.5
    r = 3.0 + dice.randn() * 0.25
    z = dice.rand() * 1.5
    nest.tube(
        [
            (math.cos(a) * r, math.sin(a) * r, z),
            (math.cos(a + b) * r, math.sin(a + b) * r, z + dice.randn() * 0.4),
        ],
        0.12,
        0,
        5,
    )
top = tree + np.array((path[-1][0], path[-1][1], ends[:, 2].max() + 2.4))
s.put("land", s.mesh(nest, bark), top)
s.put(
    "land",
    s.mesh(
        Shape().lathe(
            [
                (math.sin(t) * (2.9 - 0.5 * t / math.pi), 4 - 4 * math.cos(t))
                for t in np.linspace(0.02, math.pi - 0.02, 20)
            ],
            32,
        ),
        gold,
    ),
    top,
)
t = np.linspace(0, 1, 90)
coil = Shape()
way = -t * math.tau * 2.6 + 0.6
r = 3.2 + 5.5 * np.clip(0.16 - t, 0, 1) / 0.16
coil.tube(
    np.stack([np.cos(way) * r, np.sin(way) * r, 0.5 + np.clip(t - 0.12, 0, 1) * 14], 1),
    0.75 * np.sin(np.clip(t * 5, 0.08, 1) * math.pi / 2) * (1 - 0.35 * (t > 0.96)),
    0,
    12,
)
scales = s.look("scales", "1E4A3A", "4FA070", 2.4, rough=0.35, bump=1)
s.put("land", s.mesh(coil, scales), tree)
head = tree + (math.cos(way[-1]) * 3.4, math.sin(way[-1]) * 3.4, 12.9)
s.put(
    "land",
    s.mesh(
        Shape()
        .ball((1.0, 1.9, 0.8), look=0)
        .ball(0.22, (-0.6, -1.0, 0.55), 1)
        .ball(0.22, (0.6, -1.0, 0.55), 1),
        (scales, gold),
    ),
    head,
    facing(200, 0.5),
)


# --- Yurts with patterned bands.
felt = s.look("felt", "E8E0CE", "FFFFFF", 1.2, bump=0.3)
band = s.look("band", "B4342A", "D8923A", 1.6, contrast=(0.48, 0.52))
door = s.look("door", "8A3B1E", "B8622C", 2)
yurt = Shape()
yurt.lathe([(3.1, 0), (3.15, 1.9), (2.6, 2.55), (1.6, 3.2), (0.75, 3.55), (0.7, 3.7)], 28, look=0)
yurt.lathe([(3.17, 1.72), (3.2, 2.04)], 28, look=1).lathe([(3.13, 0), (3.15, 0.22)], 28, look=1)
yurt.lathe([(0.72, 3.5), (0.72, 3.78)], 16, look=2)
yurt.box((1.15, 0.3, 1.75), (0, -3.05, 0), 2)
for k in range(10):
    a = k / 10 * math.tau
    yurt.tube(
        [
            (math.cos(a) * q, math.sin(a) * q, z)
            for q, z in ((3.18, 1.95), (2.64, 2.6), (1.63, 3.25), (0.78, 3.6))
        ],
        0.05,
        1,
        4,
    )
yurt = s.mesh(yurt, (felt, band, door))
for column, far, size in (
    (34, 25, 1.0),
    (76, 34, 1.05),
    (104, 27, 0.9),
    (128, 48, 1.0),
    (4, 46, 1.1),
    (60, 58, 1.1),
    (330, 60, 1.1),
    (356, 74, 1.0),
    (930, 52, 1.1),
    (958, 44, 1.0),
    (988, 66, 1.1),
):
    s.put("land", yurt, stand(column, far, -0.15), facing(column, 0.3), size * 1.55)


# --- Horses at grass.
def horse(coat, grazing):
    b = Shape()
    b.ball((0.95, 0.36, 0.42), (0, 0, 1.25)).ball((0.4, 0.33, 0.42), (0.7, 0, 1.32)).ball(
        (0.42, 0.34, 0.42), (-0.7, 0, 1.3)
    )
    for x, bend in ((0.75, 0.06), (0.6, -0.08), (-0.7, 0.1), (-0.85, -0.05)):
        for y in ((-0.18,) if bend > 0 else (0.18,)):
            b.tube(
                [(x, y, 1.1), (x + bend, y, 0.55), (x + bend * 0.5, y, 0)],
                (0.16, 0.09, 0.08),
                sides=6,
            )
    tip = (1.55, 0, 0.5) if grazing else (1.35, 0, 2.05)
    b.tube(
        [(0.85, 0, 1.45), ((0.85 + tip[0]) / 2 + 0.1, 0, (1.55 + tip[2]) / 2 + 0.05), tip],
        (0.3, 0.2, 0.15),
    )
    b.ball((0.34, 0.12, 0.14), (tip[0] + 0.15, 0, tip[2] - 0.12), tilt=0.9 if grazing else 0.5)
    b.tube([(-1.05, 0, 1.45), (-1.3, 0, 1.1), (-1.35, 0, 0.5)], (0.1, 0.12, 0.04), 1)
    b.tube(
        [
            (0.75, 0, 1.72),
            ((0.85 + tip[0]) / 2, 0, (1.55 + tip[2]) / 2 + 0.24),
            (tip[0], 0, tip[2] + 0.13),
        ],
        0.08,
        1,
    )
    return s.mesh(b, (coat, s.look("mane", "1E1612", "3A2A1E", 3)))


herd = [
    horse(s.look(f"coat{i}", a, b, 1.5), i != 1)
    for i, (a, b) in enumerate((("6A3A1C", "8E5426"), ("E4DCCC", "FFFFFF"), ("3A2418", "5A3A24")))
]
for i, (column, far, turn) in enumerate(
    (
        (268, 32, 0.3),
        (283, 40, 2.9),
        (298, 30, 0.1),
        (312, 44, 3.4),
        (276, 52, 0.6),
        (690, 34, 0.2),
        (716, 40, 3.0),
        (739, 31, 0.5),
        (760, 48, 2.8),
        (150, 66, 0.4),
        (440, 42, 0.4),
        (462, 36, 3.0),
        (880, 40, 2.8),
        (904, 36, 0.3),
    )
):
    s.put("land", herd[i % 3], stand(column, far, -0.05), facing(column, turn), 2.1)

# --- Life on the steppe: sheep, camels, a swing, a fire, a rock with drawings.
ram = Shape().ball((0.55, 0.34, 0.36), (0, 0, 0.72)).ball((0.2, 0.12, 0.15), (0.66, 0, 0.86), 1)
for x in (-0.3, 0.3):
    for y in (-0.16, 0.16):
        ram.tube([(x, y, 0.5), (x, y, 0)], 0.05, 1, 5)
fleece = [
    s.look("fleece", "D8D0BE", "FFFFFF", 5, bump=1),
    s.look("fleece2", "4A3A2E", "6E5A48", 5, bump=1),
]
ram = [s.mesh(ram, (wool, s.look("snout", "2A211C", "3E3028"))) for wool in fleece]
for k in range(46):
    column, far = (960 if k < 30 else 240) + dice.randn() * 13, 30 + dice.randn() * 4 + (
        k >= 30
    ) * 22
    s.put("land", ram[k % 7 == 0], stand(column, far), dice.rand() * 6, 1.7)
camel = Shape().ball((1.05, 0.45, 0.5), (0, 0, 1.75))
for x in (-0.42, 0.42):
    camel.lathe([(0.34, 0), (0.24, 0.4), (0.05, 0.72)], 10, (x, 0, 2.05), 1)
camel.tube(
    [(0.9, 0, 1.75), (1.35, 0, 1.6), (1.6, 0, 2.2), (1.7, 0, 2.75)], (0.28, 0.2, 0.15, 0.14), 0
)
camel.ball((0.34, 0.13, 0.15), (1.9, 0, 2.8)).tube([(1.3, 0, 1.45), (1.55, 0, 1.75)], 0.13, 1)
for x in (-0.75, -0.6, 0.6, 0.75):
    camel.tube(
        [(x, 0.2 * (1 if abs(x) > 0.7 else -1), 1.5), (x, 0, 0.8), (x, 0, 0)],
        (0.17, 0.1, 0.09),
        0,
        6,
    )
camel = s.mesh(
    camel, (s.look("camel", "8E6236", "B4854E", 2), s.look("hump", "5E3C1E", "7A5230", 3))
)
for column, far, turn in ((342, 30, 0.2), (358, 33, 0.3), (640, 24, 3.0), (912, 36, 0.4)):
    s.put("land", camel, stand(column, far), facing(column, turn), 1.9)
plank = s.look("plank", "5A3E24", "8A6238", 2)
swing = Shape()
for x in (-1.9, 1.9):
    for y in (-1.0, 0, 1.0):
        swing.tube([(x * 1.25, y * 1.5, 0), (x, -y * 0.15, 4.2)], 0.11, 0, 6)
swing.tube([(-2.2, 0, 4.0), (2.2, 0, 4.0)], 0.14, 0, 6)
for x in (-0.9, 0.9):
    swing.tube([(x, 0, 4.0), (x, 0.7, 1.0)], 0.05, 1, 4)
swing.box((2.1, 0.4, 0.14), (0, 0.7, 0.95), 1)
s.put("land", s.mesh(swing, (plank, band)), stand(312, 20), facing(312), 1.5)
fire = Shape()
for k in range(7):
    a = k / 7 * math.tau
    fire.tube([(math.cos(a) * 0.6, math.sin(a) * 0.6, 0), (0, 0, 0.7)], 0.08, 0, 5)
    fire.ball(0.2, (math.cos(a) * 0.95, math.sin(a) * 0.95, 0.05), 2, 6)
for k in range(9):
    fire.lathe(
        [(0.2, 0), (0.24, 0.3), (0.01, 0.8 + dice.rand() * 0.8)],
        6,
        (dice.randn() * 0.2, dice.randn() * 0.2, 0.1),
        1,
    )
hearth = stand(56, 17)
s.put(
    "land",
    s.mesh(
        fire,
        (
            plank,
            s.look("flame", "FF7A1C", "FFD04A", 2, glow=5, bump=0),
            s.look("hearth", "5A5650", "8A8478", 3),
        ),
    ),
    hearth,
)
s.lamp(hearth + (0, 0, 1), 260, (1, 0.5, 0.2))
s.put(
    "land",
    s.mesh(boulder((2.6, 0.9, 2.2), 15), s.look("outcrop", "5A3C2E", "80583E", 0.8, bump=1)),
    stand(536, 17),
    facing(536),
)
signs = Shape()
for x, z, k in ((-1.2, 1.2, 1), (0.25, 1.35, 1), (-0.3, 0.45, 0.9)):
    signs.tube([(x, 0, z), (x + 0.55 * k, 0, z)], 0.07, 0, 5)
    for leg in (0, 0.55 * k):
        signs.tube([(x + leg, 0, z), (x + leg - 0.05, 0, z - 0.36)], 0.05, 0, 5)
    signs.tube([(x + 0.55 * k, 0, z), (x + 0.72 * k, 0, z + 0.24)], 0.05, 0, 5)
    signs.tube(
        [(x + 0.72 * k, 0, z + 0.22), (x + 0.5 * k, 0, z + 0.56), (x + 0.2 * k, 0, z + 0.52)],
        0.045,
        0,
        5,
    )
for k in range(8):
    a = k / 8 * math.tau
    signs.tube(
        [(1.15 + math.cos(a) * q, 0, 0.55 + math.sin(a) * q) for q in (0.18, 0.4)], 0.05, 0, 4
    )
s.put(
    "land", s.mesh(signs, s.look("chalk", "F6E8C8", glow=0.4)), stand(536, 15.9, 0.2), facing(536)
)

# --- Kurgans with stone men before them.
stone = s.look("balbal", "8A8478", "C0B8A4", 2.2, bump=1.0)
man = Shape()
man.box((1.0, 0.6, 2.2), top=0.86).ball((0.44, 0.38, 0.52), (0, 0, 2.6))
man.box((0.14, 0.14, 0.4), (0, -0.4, 2.4)).box((0.6, 0.16, 0.12), (0, -0.36, 2.76))
man.box((0.16, 0.2, 0.6), (-0.3, -0.36, 1.1), tilt=0.9).box(
    (0.16, 0.2, 0.6), (0.28, -0.36, 1.2), tilt=-0.9
)
man.lathe([(0.14, 0), (0.2, 0.28)], 10, (0, -0.46, 1.25)).box((0.86, 0.66, 0.12), (0, 0, 0.85))
man = s.mesh(man, stone)
for i, (column, far) in enumerate(
    (
        (796, 15),
        (817, 18),
        (838, 15.5),
        (860, 19),
        (880, 16),
        (772, 22),
        (374, 18),
        (394, 15),
        (412, 20),
    )
):
    s.put(
        "land",
        man,
        stand(column, far, -0.2),
        facing(column, dice.randn() * 0.25),
        1.75 + dice.rand() * 0.4,
        dice.randn() * 0.06,
    )
for column, far, r in ((824, 62, 20), (770, 100, 26), (890, 110, 24), (396, 70, 15)):
    a = np.linspace(0, math.tau, 60)[None]
    q = np.linspace(0, 1, 16)[:, None]
    dome = np.dstack(
        [np.cos(a) * q * r, np.sin(a) * q * r, (np.cos(q * math.pi) + 1) * r * 0.19 + 0 * a]
    )
    s.put(
        "land",
        s.mesh(Shape().sheet(dome), turf, np.full((960, 3), 1.0) * steppe[1]),
        stand(column, far, -1),
    )

# --- Firs on the foothills, and a grove by the lake.
fir = [
    s.mesh(conifer(9, k), (s.look("fir", "1E3A2A", "3C6238", 0.6, bump=0), bark)) for k in range(3)
]
for k in range(1300):
    column, far = dice.rand() * ROUND, 130 * (8 ** dice.rand())
    x, y, _ = at(column, far)
    if (
        noise(x / 130, y / 130, 40) < 0.12
        or abs((column - 590 + 540) % 1080 - 540) < 130
        and far < 430
    ):
        continue
    s.put("land", fir[k % 3], stand(column, far, -0.5), dice.rand() * 6, 1 + dice.rand() * 0.9)
for k in range(46):
    column, far = 470 + dice.randn() * 16, 70 + dice.randn() * 9
    s.put("land", fir[k % 3], stand(column, far, -0.5), dice.rand() * 6, 0.8 + dice.rand() * 0.7)
birch, path = trunk(9, 0.3, 11, 0.05, 4)
tips = boughs(birch, path, 2.4, 12, 14, start=0.3, up=0.9)
crown, tint = leaves(
    tips, 1.0, 7000, 0.14, 5, [rgb(c) for c in ("41651C", "7FA032", "C9D466", "F0EE9A")]
)
birch = s.mesh(
    birch, s.look("birch", "E8E4DC", "4A4640", 1.6, stretch=(0.5, 0.5, 4), contrast=(0.6, 0.66))
)
crown = s.mesh(crown, leaf, tint)
for k in range(26):
    column, far = (706 if k % 2 else 484) + dice.randn() * 16, 46 + dice.randn() * 7
    spot, turn, size = stand(column, far, -0.2), dice.rand() * 6, 0.8 + dice.rand() * 0.5
    s.put("land", birch, spot, turn, size)
    s.put("land", crown, spot, turn, size)

# --- Feather grass and tulips close by.
spots = []
for _ in range(420):
    spots.append(stand(dice.rand() * ROUND, 6 + dice.rand() ** 1.5 * 24, -0.1))
tufts, tint = grass(
    spots, 0.9, 7, [rgb(c) for c in ("6E8A2E", "A8B04E", "D8CE8A", "4E7024")], 0.09, 4
)
s.put("near", s.mesh(tufts, leaf, tint))


def tulips(petal, seed, count=6):
    """A bunch of the tulips that come from this very steppe."""
    own, f = np.random.RandomState(seed), Shape()
    for _ in range(count):
        x, y, high = own.randn() * 0.42, own.randn() * 0.16, 0.8 + own.rand() * 0.6
        f.tube([(x * 0.5, y, 0), (x, y, high)], 0.035, 1, 5)
        f.lathe([(0.05, 0), (0.2, 0.1), (0.23, 0.28), (0.15, 0.5)], 10, (x, y, high), 0)
        for k in range(5):
            a = k / 5 * math.tau
            f.lathe([(0.09, 0), (0.01, 0.2)], 5, (x + math.cos(a) * 0.13, y + math.sin(a) * 0.13, high + 0.42), 0)
        blade_leaf(f, (x * 0.5, y, 0), own.rand() * 6.3, 1.0, 0.12, 1.3, 0.8, 1)
    look = s.look(f"petal{petal}", petal, glow=0.15)
    return s.mesh(f, (look, s.look("stem", "4E7A24", "8EA848", 1)))


def plumes(seed):
    """Feather grass, silver and bent by the wind."""
    own, f = np.random.RandomState(seed), Shape()
    for k in range(15):
        x, high = own.randn() * 0.36, 1.0 + own.rand() * 0.8
        f.tube([(x, 0, 0), (x + 0.1, 0, high * 0.6), (x + 0.25, 0, high)], 0.025, 0, 4)
        for j in range(7):
            f.ball((0.07, 0.05, 0.12), (x + 0.26 + 0.016 * j * j, 0, high + j * 0.13 - 0.012 * j * j), 1, 5)
    return s.mesh(f, (s.look("straw", "9A9A4E", "C8C07A", 1), s.look("plume", "E8E4D0", "FFFFFF", glow=0.2)))


# A chest with quilts on it and a dombra that leans against them.
chest = Shape().box((2.3, 0.9, 1.0), (0, 0, 0), 0).box((2.4, 0.96, 0.12), (0, 0, 1.0), 1)
for x in (-0.75, 0, 0.75):
    chest.lathe([(0.24, 0), (0.24, 0.05)], 4, (x, -0.47, 0.5), 1).box((0.1, 1.0, 1.02), (x + 0.37, 0, 0), 1)
for k in range(5):
    chest.box((2.1 - 0.06 * k, 0.9, 0.2), (0.04 * (k % 2), 0, 1.12 + k * 0.21), 2 + k % 3)
chest = s.mesh(
    chest,
    (
        s.look("sandyk", "8A2A1E", "B8482C", 1),
        s.look("brass", "D89C2C", "FFDC78", 1, glow=0.2),
        s.look("quilt1", "2A7A9A", "4AA8C4", 1),
        s.look("quilt2", "E8B03A", "F8D470", 1),
        s.look("quilt3", "B82E3A", "E0564A", 1),
    ),
)
dombra = Shape().ball((0.46, 0.2, 0.62), (0, 0, 0.66), 0, 18).ball((0.1, 0.05, 0.1), (0, -0.2, 0.78), 1, 8)
dombra.tube([(0, 0, 1.1), (0, 0, 2.7)], 0.075, 1, 7).box((0.2, 0.12, 0.42), (0, 0, 2.68), 1)
for z in (1.5, 1.8, 2.1, 2.4):
    dombra.box((0.19, 0.19, 0.03), (0, 0, z), 2)
dombra = s.mesh(dombra, (s.look("pine", "C88A44", "ECB870", 1, glow=0.1), plank, s.look("gut", "FFF0C8", glow=0.3)))
kinds = (
    tulips("E03A24", 1),
    plumes(2),
    tulips("F4C22C", 3),
    plumes(4),
    tulips("E03A24", 5),
    plumes(6),
    tulips("F06A30", 7),
    plumes(8),
)
s.sparse = False
for k, column in enumerate(uneven(29, 21)):
    if abs(column - 540) < 26:
        continue
    size = 0.85 + dice.rand() * 0.35
    s.put("near", kinds[k % 8], stand(column, 6.4), facing(column, 0.15), size)
s.put("near", chest, stand(540, 6.4), facing(540, 0.15), 0.85)
s.put("near", dombra, stand(556, 5.9), facing(556, 0.1), 0.85, -0.22)
for k, column in enumerate(uneven(60, 22, 0.9)):
    mesh = kinds[dice.randint(8)]
    s.put("near", mesh, stand(column, 9 * 2.6 ** dice.rand(), -0.05), facing(column, 0.3), 0.7 + dice.rand() * 0.4)

# --- The sky: the sun and heaps of white cloud.
puff = s.look("puff", "E4ECF6", grain=3, rough=1, bump=0, glow=0.2, fog=False)
dice = np.random.RandomState(3)
clouds(
    s,
    "sky",
    puff,
    (
        (20, 96, 120, 0.6),
        (250, 150, 90, 0.4),
        (330, 40, 170, 0.6),
        (470, 170, 110, 0.4),
        (560, 90, 200, 0.7),
        (700, 160, 90, 0.4),
        (790, 20, 150, 0.5),
        (850, 130, 180, 0.6),
        (990, 176, 110, 0.4),
        (150, -70, 150, 0.5),
        (640, -60, 170, 0.5),
        (420, -110, 120, 0.5),
        (930, -100, 160, 0.5),
        (400, 205, 70, 0.3),
        (620, 212, 60, 0.3),
        (1050, 214, 70, 0.3),
        (180, 206, 60, 0.3),
    ),
    11,
)
blue = heaven(
    ((-160, "2258A8"), (0, "3B82D0"), (180, "7DB8E8"), (300, "CDE4F2"), (480, "D8EAF4")),
    ((SUN[0], SUN[1], 44, "FFF6CC", 0.95), (SUN[0], SUN[1], 150, "FFF0C0", 0.35)),
)


def after(name, image, mask):
    if name == "far":
        return haze(image, mask, "F2DCD8", 130, 306, 0.5, 0.04)
    return over(image, mask, blue) if name == "sky" else (image, mask)


s.puffy = True
s.render(
    ("sky", "far", "land", "near"),
    after=after,
    style=paper(9, 3),
    thin=("land",),
)
