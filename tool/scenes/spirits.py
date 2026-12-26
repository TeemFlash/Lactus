"""A land of spirits, after the old tales of Japan: the holy cone over a lake
at dusk, a red gate in the water, a pagoda, the steps of a thousand gates with
foxes at their foot, an arched bridge, a grove of bamboo with a cut stalk that
shines, cherry trees, and lanterns set on the water for the dead."""

from kit import *
from parts import *

s = Scene(
    "spirits",
    (330, 0.5, 1.5, (0.72, 0.74, 1.0), 0.05),
    (5200, "8A5E94", "3E3472"),
    300,
    (0.36, 0.28, 0.62),
    0.62,
)
EYE = 8
dice = np.random.RandomState(8)


def fade(a, b, share):
    return a * (1 - share[..., None]) + b * share[..., None]


def around(x, y):
    return np.arctan2(x, y) % math.tau / math.tau * ROUND, np.hypot(x, y)


def off(column, middle):
    return np.abs((column - middle + ROUND / 2) % ROUND - ROUND / 2)


# --- The mountain and the ranges behind the lake.
cone = at(92, 1750)


def peaks(x, y):
    column, far = around(x, y)
    z = (ridged(x / 900, y / 900, 3, 6) * 1.3 - 0.35).clip(0) * 620 * smooth(far, 700, 1300)
    d = np.hypot(x - cone[0], y - cone[1])
    way = np.arctan2(y - cone[1], x - cone[0])
    ribs = noise(way * 9 + 20, d / 900, 4) * np.minimum(d, 700) * 0.09
    high = 2150 * np.exp(-d / 760) - 0.06 * d + ribs
    rim = 1610 + noise(way * 3 + 9, 0 * d, 8) * 50 - (150 - d).clip(0) * 0.8
    return np.maximum(z, np.minimum(high, rim)) - 40


def snow(x, y, z, slope):
    d = np.hypot(x - cone[0], y - cone[1])
    way = np.arctan2(y - cone[1], x - cone[0])
    line = 830 + noise(way * 11 + 30, 0 * d, 5) * 260 + noise(way * 27 + 30, d / 300, 6) * 130
    stone = fade(rgb("4A4470"), rgb("6E5C8A"), smooth(rough(x / 120, y / 120, 7), -0.4, 0.5))
    stone = fade(rgb("34405A"), stone, smooth(z, 60, 420))
    return fade(stone, rgb("FFF4FF"), smooth(z, line - 60, line + 60) * (d < 1900))


s.land(
    "far",
    peaks,
    snow,
    s.look("rock", "E0E0E0", "FFFFFF", 0.02, tinted=True, bump=0.5),
    600,
    5200,
    420,
    2160,
)


# --- Shores round the lake.
def ground(x, y):
    column, far = around(x, y)
    water = smooth(off(column, 90), 215, 150) * smooth(far, 11, 16)
    water = np.maximum(
        water, smooth(off(column, 600), 60, 38) * smooth(far, 12, 15) * smooth(far, 62, 50)
    )
    z = -EYE + 1.8 + rough(x / 18, y / 18, 3, 5) * 1.0 * smooth(far, 5, 22)
    z = z + smooth(far, 30, 130) * (rough(x / 70, y / 70, 5, 4) * 12 + 14) * (1 - water)
    z = z + 21 * smooth(off(column, 440), 62, 20) * smooth(far, 17, 62)
    z = z * (1 - water) + (-EYE - 5 + 30 * smooth(far, 330, 520)) * water
    return z


def moss(x, y, z, slope):
    column, far = around(x, y)
    color = fade(rgb("3C6A3E"), rgb("6E9A4A"), smooth(rough(x / 9, y / 9, 9), -0.4, 0.5))
    color = fade(
        color,
        rgb("D89AB8"),
        smooth(rough(x / 7, y / 7, 10), 0.05, 0.6) * smooth(off(column, 800), 170, 90) * 0.75,
    )
    color = fade(color, rgb("6A5A62"), smooth(slope, 0.22, 0.4))
    return fade(color, rgb("8A7A78"), smooth(z, -EYE + 1.0, -EYE - 0.2))


turf = s.look("turf", "B8B8B8", "FFFFFF", 0.8, tinted=True, bump=0.9)
s.land("land", ground, moss, turf, 4, 620, 420, 1080)
lake = s.look("lake", "4A3E80", "6E5496", 0.12, rough=0.09, bump=0.06, metal=0.15)
s.put("land", s.mesh(Shape().lathe([(560, 0), (560, 0.05)], 120), lake), (0, 0, -EYE - 0.1))


def stand(column, far, up=0.0):
    x, y, _ = at(column, far)
    return np.array((x, y, float(ground(np.array(x), np.array(y))) + up))


red = s.look("red", "A8261C", "E04A30", 0.7, bump=0.2)
black = s.look("black", "1A161E", "342C38", 1)
white = s.look("white", "D8D0D0", "FFFFFF", 1)
tile = s.look("tile", "2A2C44", "4A5070", 1.2, stretch=(3, 3, 0.6), bump=0.7)
gold = s.look("gold", "D89A2C", "FFD870", 1, rough=0.3, metal=0.5, glow=0.3)
stone = s.look("stone", "6A6872", "A09EA6", 1.6, bump=0.9)
glow = s.look("paper", "FFB04A", "FFE09A", 1, glow=4.2, bump=0)
rope = s.look("rope", "C8A868", "F0DCA0", 6)
plank = s.look("plank", "4A3226", "7E5A42", 2, bump=0.7)


# --- Gates.
def torii(high):
    w = high * 0.44
    g = Shape()
    for x in (-w, w):
        g.tube([(x * 1.1, 0, 0), (x, 0, high * 0.86)], (high * 0.06, high * 0.05), 0, 12)
        g.lathe([(high * 0.085, 0), (high * 0.075, high * 0.1)], 12, (x * 1.1, 0, 0), 1)
        for y in (-high * 0.16, high * 0.16):
            g.tube([(x * 1.09, y, 0), (x * 1.09, y, high * 0.34)], high * 0.028, 0, 8)
        g.box((high * 0.05, high * 0.42, high * 0.035), (x * 1.09, 0, high * 0.26), 0)
    g.box((w * 2.35, high * 0.05, high * 0.06), (0, 0, high * 0.68), 0)
    g.box((high * 0.09, high * 0.05, high * 0.14), (0, 0, high * 0.72), 2)
    for part, look in ((0, 0), (1, 1)):
        for k in range(14):
            t = (k + 0.5) / 14 * 2 - 1
            wide = w * (1.42 + part * 0.08)
            g.box(
                (wide / 6.6, high * (0.075 + part * 0.03), high * (0.075 - part * 0.03)),
                (t * wide, 0, high * (0.86 + part * 0.07) + abs(t) ** 2.4 * high * 0.06),
                look,
                tilt=-t * abs(t) * 0.12,
            )
    return g


gate = torii(12.5)
t = np.linspace(-1, 1, 24)
gate.tube(
    np.stack([t * 4.9, 0 * t - 0.5, 7.6 + 1.5 * t**2 - 1.6 * (1 - t**2) * 0 - 0.6], 1),
    0.3 * (1.15 - 0.7 * np.abs(t)),
    3,
    8,
)
for x in (-3, -1, 1, 3):
    for k in range(3):
        gate.box(
            (0.5, 0.08, 0.55), (x + (k % 2) * 0.28, -0.6, 6.4 + 0.16 * x * x * 0.4 - k * 0.5), 2
        )
s.put("land", s.mesh(gate, (red, black, white, rope)), at(130, 21, -EYE - 1.6), facing(130, 0.12))


# --- The five-storeyed pagoda.
def eaves(wide, z, lift, rise, steps=7):
    """A roof whose corners turn up."""
    rows = []
    for t in np.linspace(0, 1, steps):
        half = wide / 2 * (1 - 0.72 * t)
        up = z + rise * t**1.5
        line = []
        for side in range(4):
            for u in np.linspace(-1, 1, 9)[:-1]:
                x, y = u * half, -half
                corner = abs(u) ** 3 * lift * (1 - t) ** 2
                c, d = math.cos(side * math.pi / 2), math.sin(side * math.pi / 2)
                line.append((x * c - y * d, x * d + y * c, up + corner))
        line.append(line[0])
        rows.append(line)
    return np.array(rows)


pagoda = Shape().box((9.4, 9.4, 1.0), look=3)
z = 1.0
for k in range(5):
    wide = 6.6 - k * 0.62
    pagoda.box((wide, wide, 2.5), (0, 0, z), 0)
    for side in range(4):
        for x in (-0.33, 0, 0.33):
            c, d = math.cos(side * math.pi / 2), math.sin(side * math.pi / 2)
            px, py = x * wide, -wide / 2 - 0.03
            pagoda.box(
                (wide * 0.2, 0.1, 1.5),
                (px * c - py * d, px * d + py * c, z + 0.5),
                4 if x == 0 or k % 2 == 0 else 2,
                side * math.pi / 2,
            )
    pagoda.box((wide + 1.6, wide + 1.6, 0.22), (0, 0, z + 0.1), 0)
    for d in np.linspace(-0.5, 0.5, 9):
        for side in range(4):
            c, e = math.cos(side * math.pi / 2), math.sin(side * math.pi / 2)
            px, py = d * (wide + 1.5), -(wide + 1.5) / 2
            pagoda.box((0.1, 0.1, 0.7), (px * c - py * e, px * e + py * c, z + 0.3), 0)
    pagoda.sheet(eaves(wide + 4.6 - k * 0.2, z + 2.5, 0.75, 1.35), 1, False)
    pagoda.sheet(eaves(wide + 4.4 - k * 0.2, z + 2.38, 0.75, 0.7), 0, False)
    for x in (-1, 1):
        for y in (-1, 1):
            half = (wide + 4.4 - k * 0.2) / 2
            pagoda.lathe([(0.14, 0), (0.2, 0.3), (0.05, 0.45)], 6, (x * half, y * half, z + 2.6), 5)
    z += 3.55
pagoda.lathe([(0.5, 0), (0.14, 0.5), (0.1, 6.0), (0.01, 6.6)], 8, (0, 0, z + 0.2), 5)
for k in range(8):
    pagoda.lathe([(0.1, 0), (0.62 - k * 0.05, 0.1), (0.1, 0.22)], 12, (0, 0, z + 1.2 + k * 0.5), 5)
spot = stand(228, 31, -0.4)
spot[2] = -EYE - 0.4
s.put("land", s.mesh(pagoda, (red, tile, white, stone, glow, gold)), spot, facing(226, 0.5), 1.0)
s.put(
    "land",
    s.mesh(boulder((12, 12, 2.6), 3, jag=0.2), turf, np.full((351, 3), 1.0) * rgb("4A7A42")),
    (spot[0], spot[1], -EYE - 1.6),
)

# --- A thousand gates climb the hill; foxes keep the first.
small_gate = s.mesh(torii(5.2), (red, black, white))
for k in range(24):
    t = k / 23
    column_, far = 440 + math.sin(t * 5.2) * 13 * (1 - t * 0.3), 17 + t * 44
    s.put("land", small_gate, stand(column_, far, -0.35), facing(column_, 0.14 * math.cos(t * 5.2)))
steps = Shape()
for k in range(70):
    t = k / 69
    column_, far = 440 + math.sin(t * 5.2) * 13 * (1 - t * 0.3), 14 + t * 48
    steps.box((3.4, 0.8, 0.5), stand(column_, far, -0.32), 0, facing(column_))
s.put("land", s.mesh(steps, stone))
fox = Shape().ball((0.42, 0.55, 0.62), (0, 0.15, 0.72)).ball((0.34, 0.36, 0.62), (0, -0.12, 1.05))
fox.ball((0.3, 0.32, 0.28), (0, -0.25, 1.72)).lathe(
    [(0.14, 0), (0.03, 0.42)], 7, (0, -0.5, 1.62), 0, True, 0, 0
)
for x in (-0.17, 0.17):
    fox.lathe([(0.12, 0), (0.01, 0.42)], 5, (x, -0.18, 1.88)).tube(
        [(x, -0.34, 1.0), (x, -0.45, 0.05)], 0.1, 0, 6
    )
fox.tube(
    [(0, 0.6, 0.3), (0.3, 1.0, 0.8), (0.35, 1.0, 1.6), (0.2, 0.8, 2.1)],
    (0.14, 0.26, 0.24, 0.03),
    0,
    8,
)
fox.lathe([(0.35, 0), (0.33, 0.14)], 10, (0, -0.1, 1.38), 1)
fox = s.mesh(fox, (white, red))
plinth = s.mesh(Shape().box((1.5, 1.7, 1.2), top=0.9).box((1.6, 1.8, 0.2), (0, 0, 1.15)), stone)
for column_ in (412, 468):
    s.put("land", plinth, stand(column_, 14.5, -0.2), facing(440))
    s.put(
        "land", fox, stand(column_, 14.5, 1.1), facing(440, 0.35 if column_ < 440 else -0.35), 1.15
    )
for column_, far, turn in ((372, 13, 0.7), (520, 14, -0.6), (742, 13, 0.4), (980, 12, -0.5)):
    s.put("land", fox, stand(column_, far, -0.05), facing(column_, turn), 0.8)

# --- Lanterns of stone, lit.
lamp = Shape().lathe(
    [(0.55, 0), (0.5, 0.25), (0.2, 0.35), (0.18, 1.5), (0.5, 1.7), (0.5, 1.85)], 8, smooth=False
)
lamp.box((0.62, 0.62, 0.6), (0, 0, 1.85), 1)
for x in (-0.33, 0.33):
    for y in (-0.33, 0.33):
        lamp.box((0.12, 0.12, 0.62), (x, y, 1.85))
lamp.lathe(
    [(0.85, 0), (0.8, 0.12), (0.25, 0.5), (0.16, 0.6), (0.2, 0.75), (0.01, 0.95)],
    8,
    (0, 0, 2.45),
    smooth=False,
)
lamp = s.mesh(lamp, (stone, glow))
for k, (column_, far) in enumerate(
    (
        (395, 17),
        (484, 17),
        (420, 26),
        (462, 25),
        (545, 17),
        (655, 17),
        (700, 20),
        (760, 18),
        (820, 21),
        (880, 17),
        (934, 21),
        (985, 18),
        (340, 16),
    )
):
    spot = stand(column_, far, -0.1)
    s.put("land", lamp, spot, facing(column_), 1.05)
    s.lamp(spot + at(column_ + 540, 0.9, 2.3), 70, (1, 0.62, 0.28), 0.3)

# --- An arched bridge over a pond with lotus and carp.
bridge = Shape()
t = np.linspace(-1, 1, 25)
for a, b in zip(t[:-1], t[1:]):
    m = (a + b) / 2
    bridge.box(
        (9.5 / 24 * 1.25, 2.9, 0.3),
        (m * 4.9, 0, 3.1 * (1 - m * m) + 0.2),
        0,
        tilt=math.atan(6.2 * m / 4.9),
    )
for y in (-1.45, 1.45):
    bridge.tube(np.stack([t * 5, 0 * t + y, 3.1 * (1 - t * t) + 1.5], 1), 0.12, 0, 6)
    bridge.tube(np.stack([t * 5, 0 * t + y, 3.1 * (1 - t * t) + 0.95], 1), 0.07, 0, 5)
    for k in range(9):
        q = k / 4 - 1
        bridge.box((0.22, 0.22, 1.5), (q * 5, y, 3.1 * (1 - q * q) + 0.2), 0)
        bridge.lathe(
            [(0.12, 0), (0.17, 0.12), (0.01, 0.4)], 7, (q * 5, y, 3.1 * (1 - q * q) + 1.7), 1
        )
for x in (-2.4, 2.4):
    for y in (-1.1, 1.1):
        bridge.tube([(x, y, -3), (x, y, 2.2)], 0.16, 0, 6)
s.put("land", s.mesh(bridge, (red, gold)), at(600, 19.5, -EYE + 0.6), facing(600, 0.25), 1.15)
pad = Shape().lathe([(0.55, 0), (0.6, 0.06)], 12)
pad = s.mesh(pad, s.look("pad", "3E7A4A", "6EA85A", 2))
lotus = Shape()
for ring_, (n, r, up) in enumerate(((8, 0.4, 0.22), (6, 0.24, 0.36))):
    for k in range(n):
        a = k / n * math.tau + ring_
        lotus.ball((0.17, 0.09, 0.3), (math.cos(a) * r, math.sin(a) * r, up), 0, 6, a + math.pi / 2)
lotus = s.mesh(lotus, s.look("lotus", "E88AB4", "FFE4F0", 3, glow=0.35))
for k in range(70):
    column_, far = 600 + dice.randn() * 22, 14.5 + dice.rand() * 14
    s.put("land", pad, at(column_, far, -EYE), dice.rand() * 6, 0.8 + dice.rand() * 0.5)
    if k % 4 == 0:
        s.put("land", lotus, at(column_ + 2, far, -EYE + 0.05), dice.rand() * 6, 1.2)

# --- Bamboo; in one stalk a child of the Moon was found.
stalks = []
for k in range(5):
    cane = Shape()
    high = 12 + dice.rand() * 6
    lean = dice.randn(2) * 0.8
    for j in range(16):
        q0, q1 = j / 16, (j + 0.93) / 16
        cane.tube(
            [(lean[0] * q * q, lean[1] * q * q, q * high) for q in (q0, q1)],
            0.2 * (1 - q0 * 0.6),
            0,
            7,
        )
        cane.lathe(
            [(0.23 * (1 - q0 * 0.6), 0), (0.23 * (1 - q0 * 0.6), 0.07)],
            7,
            (lean[0] * q0**2, lean[1] * q0**2, q0 * high),
            1,
        )
    ends = np.array(
        [
            (lean[0] * q * q + dice.randn() * 0.8, lean[1] * q * q + dice.randn() * 0.8, q * high)
            for q in np.linspace(0.45, 1.02, 26)
        ]
    )
    crown, tint = leaves(
        ends, 0.9, 1500, 0.3, k, [rgb(c) for c in ("1E4A2E", "4A8A3E", "9AC860")], 0.7
    )
    stalks.append(
        (
            s.mesh(cane, (s.look("cane", "4E8A3E", "8ABA54", 0.8), s.look("node", "C8D88A"))),
            s.mesh(
                crown, s.look("leaf", "D0D0D0", "FFFFFF", 0.6, tinted=True, bump=0, glow=0.2), tint
            ),
        )
    )
for k in range(130):
    column_, far = 705 + dice.randn() * 24, 21 + dice.rand() * 26
    spot, turn = stand(column_, far, -0.2), dice.rand() * 6
    for part in stalks[k % 5]:
        s.put("land", part, spot, turn, 0.85 + dice.rand() * 0.3)
spot = stand(694, 16.5, -0.1)
s.put(
    "land",
    s.mesh(
        Shape()
        .lathe([(0.42, 0), (0.4, 1.7)], 10, look=0)
        .lathe([(0.36, 1.6), (0.34, 1.78)], 10, look=1),
        (s.look("cane2", "5E9A48", "9ACA60", 0.8), s.look("moonlight", "F8FFD0", "FFFFFF", glow=9)),
    ),
    spot,
)
s.lamp(spot + (0, 0, 2.6), 260, (0.95, 1, 0.65), 0.4)

# --- Cherry trees in flower.
trees = []
for k in range(3):
    wood, path = trunk(6.2, 0.75, 30 + k, 0.2, 7)
    ends = boughs(wood, path, 5.2, 40 + k, 9, start=0.42, up=0.35, forks=4)
    crown, tint = leaves(
        ends,
        1.65,
        26000,
        0.17,
        k,
        [rgb(c) for c in ("8A3E6E", "E07AA8", "FFB8D4", "FFF0F6")],
        0.62,
        (-0.4, 0.3, 0.8),
    )
    trees.append(
        (
            s.mesh(wood, s.look("bark", "2E2028", "5E444C", 1.4, stretch=(2, 2, 0.6), bump=1)),
            s.mesh(
                crown,
                s.look("blossom", "E0E0E0", "FFFFFF", 0.7, tinted=True, bump=0, glow=0.3),
                tint,
            ),
        )
    )
for k, (column_, far, size) in enumerate(
    (
        (800, 24, 1.2),
        (858, 30, 1.2),
        (915, 22, 1.0),
        (770, 38, 1.2),
        (960, 34, 1.3),
        (1010, 27, 1.0),
        (838, 48, 1.3),
        (506, 25, 1.0),
        (366, 23, 0.95),
        (545, 34, 1.1),
        (892, 52, 1.4),
        (650, 32, 1.0),
        (990, 56, 1.4),
        (345, 38, 1.1),
    )
):
    spot = stand(column_, far, -0.3)
    for part in trees[k % 3]:
        s.put("land", part, spot, k * 1.7, size)

# --- A tea house, a drum on a stand, kites of paper, stones in raked sand.
house = Shape().box((8.4, 5.4, 0.6), look=3).box((7.2, 4.4, 2.6), (0, 0, 0.6), 2)
for x in (-2.7, -0.9, 0.9, 2.7):
    house.box((1.55, 0.1, 2.0), (x, -2.25, 0.75), 4 if abs(x) < 1 else 2)
for x in (-3.6, -1.8, 0, 1.8, 3.6):
    house.box((0.18, 0.18, 2.6), (x, -2.3, 0.6), 0)
roof = eaves(1, 0, 0.12, 0.3)
roof = roof * (11, 8, 8) + (0, 0, 3.1)
house.sheet(roof, 1, False).tube([(-1.7, 0, 5.55), (1.7, 0, 5.55)], 0.24, 1, 6)
s.put(
    "land",
    s.mesh(house, (plank, tile, white, stone, glow)),
    stand(940, 27, -0.2),
    facing(940, -0.3),
)
s.lamp(stand(940, 22, 2), 200, (1, 0.65, 0.3), 1)
drum = (
    Shape()
    .lathe([(0.85, -0.8), (1.05, 0), (0.85, 0.8)], 20, (0, 0, 2.2), 0, tilt=1.57)
    .lathe([(0.8, 0.8), (0.8, 0.86)], 20, (0, 0, 2.2), 1, tilt=1.57)
)
drum.box((0.2, 2.0, 0.2), (-0.6, 0, 1.1), 2).box((0.2, 2.0, 0.2), (0.6, 0, 1.1), 2)
for x in (-0.6, 0.6):
    for y in (-0.9, 0.9):
        drum.box((0.2, 0.2, 1.3), (x, y, 0), 2)
s.put("land", s.mesh(drum, (red, white, plank)), stand(866, 16, -0.1), facing(866, -1.1))
rake = np.dstack(np.meshgrid(np.linspace(-6, 6, 90), np.linspace(-3.4, 3.4, 60)))
d = np.minimum(
    np.hypot(rake[..., 0] + 2.4, rake[..., 1]), np.hypot(rake[..., 0] - 2.6, rake[..., 1] - 0.5)
)
wave = np.where(d < 2.2, np.sin(d * 11), np.sin(rake[..., 1] * 11)) * 0.06
spot = stand(1030, 12.5, 0.35)
s.put(
    "land",
    s.mesh(Shape().sheet(np.dstack([rake, wave])), s.look("gravel", "B8A8B8", "E8DCE0", 4)),
    spot,
    facing(1030, 0.2),
    0.8,
)
for x, y, r in ((-2.4, 0, 0.9), (2.6, 0.5, 0.7), (3.4, 0.2, 0.4)):
    s.put(
        "land",
        s.mesh(boulder((r, r, r * 0.9), int(r * 10)), stone),
        spot + rotation(facing(1030, 0.2)) @ (x * 0.8, y * 0.8, 0.1),
    )
pine = [
    s.mesh(conifer(8, 50 + k), (s.look("pine", "16302E", "2E5A48", 0.6, bump=0), plank))
    for k in range(3)
]
for k in range(620):
    column_, far = dice.rand() * ROUND, 52 * (8 ** dice.rand())
    if off(column_, 90) < 190 or off(column_, 440) < 20 and far < 75:
        continue
    s.put("land", pine[k % 3], stand(column_, far, -0.4), dice.rand() * 6, 0.9 + dice.rand() * 0.9)

# --- Close by: grass, spider lilies and small stone Jizo.
blades, tint = grass(
    [(*at(dice.rand() * ROUND, 5.3 + dice.rand() * 1.2)[:2], -6.2) for _ in range(1500)],
    1.0,
    5,
    [rgb(c) for c in ("2E5A3E", "4A7A44", "7A9A50", "243E48")],
    0.04,
    4,
)
s.put(
    "near",
    s.mesh(blades, s.look("blade", "D0D0D0", "FFFFFF", 0.6, tinted=True, bump=0, glow=0.2), tint),
)
lily = Shape().tube([(0, 0, 0), (0.03, 0, 1.0)], 0.025, 1, 4)
for k in range(9):
    a = k / 9 * math.tau
    lily.tube(
        [
            (0, 0, 1.0),
            (math.cos(a) * 0.22, math.sin(a) * 0.22, 1.12),
            (math.cos(a) * 0.34, math.sin(a) * 0.34, 1.0),
        ],
        0.03,
        0,
        4,
    )
    lily.tube([(0, 0, 1.0), (math.cos(a) * 0.3, math.sin(a) * 0.3, 1.4)], 0.015, 0, 3)
lily = s.mesh(lily, (s.look("lily", "A81E2A", "D84A3A", glow=0.0), s.look("stem", "4E7A44")))
for k in range(36):
    s.put(
        "near",
        lily,
        (*at((k // 6) * 120 + 30 + dice.randn() * 13, 5.3 + dice.rand())[:2], -6.2),
        dice.rand() * 6,
        0.9 + dice.rand() * 0.3,
    )
saint = (
    Shape()
    .lathe([(0.34, 0), (0.3, 0.6), (0.2, 0.85)], 12)
    .ball((0.24, 0.23, 0.26), (0, 0, 1.05))
    .lathe([(0.33, 0.66), (0.3, 0.86)], 12, look=1)
)
saint = s.mesh(saint, (stone, red))
for column_ in (286, 300, 314, 752, 766):
    s.put("near", saint, (*at(column_, 5.6)[:2], -6.0), facing(column_), 0.85)

# --- The sky at dusk.
dusk = heaven(
    (
        (-160, "100E38"),
        (-20, "1C1858"),
        (110, "3E2C80"),
        (210, "7A4A98"),
        (270, "C8709C"),
        (300, "F0A088"),
        (480, "F0A088"),
    ),
    ((20, 300, 130, "FFB878", 0.45),),
)
stars = np.random.RandomState(5)
for k in range(520):
    column_, row = stars.randint(ROUND), int(stars.rand() ** 1.6 * 300)
    light = (0.35 + stars.rand() * 0.65) * (1 - row / 330)
    dusk[row, column_] += (np.array((255, 236, 240)) - dusk[row, column_]) * light
    if k % 24 == 0:
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            dusk[(row + dy) % 640, (column_ + dx) % ROUND] += (
                (np.array((255, 220, 230)) - dusk[(row + dy) % 640, (column_ + dx) % ROUND])
                * light
                * 0.5
            )
moon = cv2.imread(os.path.join(HERE, "moon.png"), cv2.IMREAD_UNCHANGED).astype(np.float32)
y, x = np.mgrid[-OVER:TALL, 0:ROUND]
for reach, light in ((90, 0.1), (78, 0.14), (69, 0.18)):
    ring_ = np.hypot(x - 187, y - 108) < reach
    dusk[ring_] += (np.array((214, 170, 200)) - dusk[ring_]) * light
disc = moon[..., 3] > 0
dusk[108 + OVER - 63 : 108 + OVER + 63, 187 - 63 : 187 + 63][disc] = moon[..., :3][disc]
haze = s.look("cloud", "9A78B8", "D8A0C0", grain=0.1, rough=1, bump=0, glow=0.25, fog=False)
clouds(
    s,
    "sky",
    haze,
    (
        (60, 246, 170, 0.1),
        (230, 262, 130, 0.08),
        (420, 240, 190, 0.1),
        (610, 258, 150, 0.08),
        (760, 236, 170, 0.1),
        (930, 256, 160, 0.08),
        (330, 170, 120, 0.12),
        (700, 130, 140, 0.12),
        (1010, 160, 110, 0.12),
    ),
    21,
    40,
)
s.render(
    ("sky", "far", "land", "near"),
    after=lambda name, image, mask: (
        over(image, mask, np.float32(dusk)) if name == "sky" else (image, mask)
    ),
    color=1.15,
    thin=("land", "near"),
)
