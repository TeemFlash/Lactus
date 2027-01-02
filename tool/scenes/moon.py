"""The Moon, all the way round, for looking about there: hills and craters in
hard light under the whole real sky. A lander and the tracks that lead away
from it, a rover with eight wheels, a base with a garden under glass, a great
dish in a crater, visitors who have broken down with their saucer, a hare of
stone who pounds his mortar as the old tales have it, and a telescope. The
Earths, the flag and the castaway are drawn by the game.

    SKY=FOLDER bl/bin/python tool/scenes/moon.py

FOLDER holds the d3-celestial files that tool/moon_stars.py names."""

import stars
from norse import *

s = Scene("moon", (120, 0.42, 3.6, (1, 0.98, 0.95), 0.008), None, 300, (0.42, 0.52, 0.85), 0.11)
EYE = 8
dice = np.random.RandomState(211)
HOLES = [
    (640, 62, 27, 7.5),
    (300, 34, 7, 1.7),
    (52, 30, 6, 1.5),
    (118, 58, 13, 3),
    (420, 26, 5, 1.2),
    (545, 26, 4.5, 1.1),
    (890, 48, 10, 2.4),
    (985, 70, 16, 3.4),
    (212, 40, 8, 2),
    (742, 34, 5, 1.2),
    (1040, 27, 5, 1.3),
    (170, 19, 3.4, 0.9),
    (20, 15, 2.6, 0.7),
    (570, 14.5, 2.2, 0.6),
    (700, 16, 2.6, 0.7),
    (262, 12, 3.6, 1.3),
    (398, 13.5, 4.4, 1.6),
    (520, 11, 3.0, 1.1),
    (792, 12.5, 4.6, 1.7),
    (1052, 11.5, 3.4, 1.2),
]
for _ in range(330):
    HOLES.append((dice.rand() * ROUND, 9 * (60 ** dice.rand()), 0, 0))
HOLES = [(c, d, r or (0.5 + dice.rand() ** 3 * 2.4) * (d / 16) ** 0.75, h) for c, d, r, h in HOLES]
HOLES = [(c, d, r, h or r * 0.24) for c, d, r, h in HOLES]


def dents(x, y):
    z = np.zeros_like(x)
    for c, away, r, deep in HOLES:
        q = at(c, away)
        d = np.hypot(x - q[0], y - q[1]) / r
        near = d < 2.4
        t = d[near]
        z[near] += np.where(
            t < 1, deep * (t**2.6 * 1.28 - 1), deep * 0.28 * np.exp(-(((t - 1) / 0.42) ** 2))
        )
    return z


def ground(x, y):
    x, y = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float))
    shape = x.shape
    x, y = np.atleast_1d(x), np.atleast_1d(y)
    column, far = around(x, y)
    z = -EYE + 1.6 + rough(x / 24, y / 24, 3, 6, 0.42) * 1.2 * smooth(far, 4, 22)
    z = z + smooth(far, 60, 260) * (rough(x / 90, y / 90, 5, 4) * 12 + 10)
    return (z + dents(x, y)).reshape(shape)


def regolith(x, y, z, slope):
    color = fade(rgb("6E6E74"), rgb("B4B2AE"), smooth(rough(x / 9, y / 9, 9), -0.6, 0.6))
    return fade(
        color,
        rgb("D8D6D0"),
        smooth(noise(x / 2.2, y / 2.2, 14) + rough(x / 30, y / 30, 15) * 0.5, 0.5, 0.9) * 0.5,
    )


def hills(x, y):
    column, far = around(x, y)
    return (rough(x / 900, y / 900, 212, 6, 0.42) * 260 + 130) * smooth(far, 420, 1500) - 30


dust = s.look("dust", "C8C8C8", "FFFFFF", 1.4, tinted=True, bump=0.45, rough=1)
s.land(
    "far",
    hills,
    regolith,
    s.look("rock", "B8B8BC", "E8E8E8", 0.02, tinted=True, bump=0.6, rough=1),
    380,
    3600,
    300,
    1620,
)
s.land("land", ground, regolith, dust, 3.6, 460, 640, 2160)
stand = standing(ground)
grey = s.look("grey", "8A8A8C", "C8C6C2", 0.9, bump=0.9, rough=1)
white = s.look("white", "C8CCD4", "FFFFFF", 0.8, rough=0.4)
foil = s.look("foil", "B87A1E", "FFD46A", 2.2, metal=0.5, rough=0.35, bump=0.9, glow=0.05)
steel = s.look("steel", "7A828E", "D4DCE6", 1, metal=0.5, rough=0.35)
dark = s.look("dark", "1A1C22", "34363E", 1)
light = s.look("light", "FFD27A", "FFF0C0", 0.6, glow=1.5)
panel = s.look("panel", "142A5E", "2E54A0", 1, rough=0.2, bricks=(0.9, 0.7))


def tracks(points, wide, gap, layer="land"):
    """Prints of a wheel or a boot: dark little dents along a way of
    (column, far)."""
    line = np.array([at(c, d)[:2] for c, d in points])
    long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    shape = Shape()
    for k, q in enumerate(np.arange(0, long[-1], gap)):
        spot = np.array([np.interp(q, long, line[:, i]) for i in (0, 1)])
        ahead = np.array([np.interp(q + 0.5, long, line[:, i]) for i in (0, 1)]) - np.array(
            [np.interp(q - 0.5, long, line[:, i]) for i in (0, 1)]
        )
        ahead /= max(np.linalg.norm(ahead), 1e-6)
        side = np.array((-ahead[1], ahead[0]))
        for sgn in ((-1, 1) if wide > 0.5 else ((-1,) if k % 2 else (1,))):
            x, y = spot + side * sgn * wide
            shape.box(
                (0.34, 0.2, 0.05),
                (x, y, float(ground(x, y)) + 0.01),
                0,
                math.atan2(side[1], side[0]),
            )
    s.put(layer, s.mesh(shape, s.look("print", "4A4A50", "5E5E64")))


# --- The lander.
lander = Shape()
for k in range(8):
    b = k / 8 * math.tau + math.pi / 8
    lander.box((1.72, 0.3, 1.7), (math.cos(b) * 1.95, math.sin(b) * 1.95, 1.5), 0, b + math.pi / 2)
lander.lathe([(2.1, 0), (2.1, 1.7)], 8, (0, 0, 1.5), 0, False, math.pi / 8).lathe(
    [(0.5, 0.8), (0.75, 0.1)], 14, (0, 0, 0.8), 2
)
for k in range(4):
    b = k * math.pi / 2 + math.pi / 4
    way = np.array((math.cos(b), math.sin(b), 0))
    lander.tube([way * 1.9 + (0, 0, 3.0), way * 3.7 + (0, 0, 0.3)], 0.13, 0, 7).tube(
        [way * 1.9 + (0, 0, 1.6), way * 3.2 + (0, 0, 1.05)], 0.09, 0, 6
    ).lathe([(0.55, 0), (0.45, 0.16)], 14, way * 3.8 + (0, 0, 0.12), 0)
lander.ball((1.75, 1.5, 1.35), (0, 0, 4.4), 1, 8).box((1.7, 1.5, 1.5), (0, -0.9, 3.6), 1).box(
    (1.0, 0.1, 1.0), (0, -1.68, 3.7), 2
)
for x in (-0.62, 0.62):
    lander.slab([(-0.34, 0), (0.34, 0.1), (0.1, 0.6)], 0.1, (x, -1.68, 4.75), 3)
lander.box((1.1, 0.9, 1.4), (1.7, 0.3, 3.7), 0).box((1.1, 0.9, 1.4), (-1.7, 0.3, 3.7), 0)
lander.lathe([(0.75, 0.3), (0.5, 0.06), (0.05, 0)], 16, (0.9, 0, 5.9), 1, True, 0.6, 0.7).tube(
    [(0.9, 0, 5.5), (0.9, 0, 5.95)], 0.05, 2, 5
).tube([(-0.7, 0, 5.5), (-0.7, 0, 7.4)], 0.03, 2, 4)
for k in range(8):
    lander.box((0.55, 0.06, 0.06), (0, -2.35 - k * 0.09, 3.1 - k * 0.36), 1)
s.put(
    "land",
    s.mesh(lander, (foil, steel, dark, light)),
    stand(338, 19, -0.05),
    facing(338, 0.35),
    1.12,
)
tracks([(337, 16), (346, 14), (362, 14.5), (384, 16)], 0.18, 0.55)
tracks([(337, 16), (322, 13.2), (300, 13), (282, 15), (270, 18)], 0.18, 0.55)
box = (
    Shape()
    .box((1.2, 0.8, 0.8), look=0)
    .box((1.9, 1.0, 0.06), (0, 0, 1.1), 1, 0, 0.5)
    .tube([(0.9, 0, 0.6), (1.6, 0, 1.6)], 0.04, 2, 4)
)
s.put("land", s.mesh(box, (foil, panel, steel)), stand(300, 14, 0), facing(300, 0.4))

# --- A rover on eight wheels, its lid open to the sun.
rover = Shape().lathe([(1.0, 0), (1.35, 0.5), (1.45, 1.2), (1.3, 1.35)], 26, (0, 0, 1.0), 0)
rover.lathe([(1.45, 0), (1.45, 0.1)], 26, (-1.45, 0, 2.5), 1, True, 0, -0.95).lathe(
    [(1.3, 0.1), (1.3, 0.13)], 26, (-1.45, 0, 2.5), 2, True, 0, -0.95
)
for x in (-1.65, -0.55, 0.55, 1.65):
    for y in (-1.25, 1.25):
        rover.lathe(
            [(0.55, -0.16), (0.55, 0.16)], 18, (x, y, 0.55), 3, False, math.pi / 2, math.pi / 2
        ).lathe([(0.2, -0.2), (0.2, 0.2)], 8, (x, y, 0.55), 1, False, math.pi / 2, math.pi / 2)
        rover.tube([(x, y * 0.8, 0.55), (x * 0.6, y * 0.6, 1.2)], 0.07, 1, 5)
for y in (-0.4, 0.4):
    rover.lathe([(0.2, 0), (0.2, 0.3)], 12, (1.3, y, 1.75), 3, True, 0, math.pi / 2).ball(
        0.13, (1.62, y, 1.75), 4, 8
    )
rover.tube([(0.6, 0.5, 2.3), (0.6, 0.5, 3.5)], 0.05, 1, 5).lathe(
    [(0.05, 0), (0.32, 0.55)], 10, (0.6, 0.5, 3.5), 1
)
s.put(
    "land",
    s.mesh(
        rover,
        (s.look("hull", "8E9AA2", "DCE6EA", 1, metal=0.3, rough=0.4), steel, panel, dark, light),
    ),
    stand(394, 15.5, 0),
    facing(394, 0.5),
    1.1,
)
tracks([(396, 17), (392, 21), (402, 30), (436, 38), (470, 40)], 1.25, 0.5)

# --- The base: domes, one with a garden, tubes between them, panels, a rocket.
glass = s.look("glass", "9ADCE8", "D8F8FF", 0.6, rough=0.05, sheer=0.72, bump=0)
base = Shape()
for x, y, r in ((-8.6, 2, 3.4), (8.2, 3, 3.0)):
    base.lathe(
        [(r * math.cos(b), r * math.sin(b)) for b in np.linspace(0, 1.54, 9)], 26, (x, y, 0), 0
    )
    base.lathe([(r * 1.03, 0), (r * 1.03, 0.5)], 26, (x, y, 0), 1)
    for k in range(7):
        b = -math.pi / 2 + (k - 3) * 0.42
        base.box(
            (0.62, 0.2, 0.62),
            (x + math.cos(b) * r * 0.93, y + math.sin(b) * r * 0.93, r * 0.3),
            2,
            b + math.pi / 2,
        )
    base.box((1.3, 0.9, 1.9), (x, y - r - 0.1, 0), 1).box(
        (0.8, 0.1, 1.4), (x, y - r - 0.58, 0.1), 2
    )
for a, b in (((-5.4, 1.6), (-4.3, 1.2)), ((4.3, 1.2), (5.4, 1.8))):
    base.tube([(*a, 0.9), (*b, 0.9)], 0.85, 1, 14)
base.lathe([(4.5, 0), (4.5, 0.6)], 34, (0, 0, 0), 1).lathe([(4.2, 0.6), (4.2, 0.7)], 34, look=3)
for k in range(6):
    b = k * math.pi / 6
    base.tube(
        [
            (
                4.42 * math.cos(b) * math.cos(a),
                4.42 * math.sin(b) * math.cos(a),
                0.6 + 4.3 * math.sin(a),
            )
            for a in np.linspace(0, math.pi, 18)
        ],
        0.06,
        1,
        5,
    )
base.lathe([(3.75, 2.75), (3.85, 2.75)], 34, look=1)
place = stand(486, 27, 0.1)
s.put(
    "land",
    s.mesh(base, (white, steel, light, s.look("soil", "3A2A20", "6A4A34"))),
    place,
    facing(486, 0.12),
    1.05,
)
s.put(
    "land",
    s.mesh(
        Shape().lathe(
            [(4.4 * math.cos(b), 0.6 + 4.3 * math.sin(b)) for b in np.linspace(0, 1.54, 10)], 34
        ),
        glass,
    ),
    place,
    facing(486),
    1.05,
)
garden = Shape()
for k in range(5):
    b = k * 1.26
    garden.tube(
        [(math.cos(b) * 2.0, math.sin(b) * 2.0, 0.6), (math.cos(b) * 2.0, math.sin(b) * 2.0, 1.9)],
        (0.13, 0.09),
        1,
        6,
    ).ball((0.95, 0.95, 0.8), (math.cos(b) * 2.0, math.sin(b) * 2.0, 2.4), 0, 9)
    for j in range(7):
        w = j * 0.9
        garden.ball(
            0.13,
            (
                math.cos(b) * 2.0 + math.cos(w) * 0.9,
                math.sin(b) * 2.0 + math.sin(w) * 0.9,
                2.3 + 0.5 * math.sin(j * 2.1),
            ),
            2,
            6,
        )
garden.tube([(0, 0, 0.6), (0, 0, 2.8)], (0.2, 0.13), 1, 7).ball(
    (1.25, 1.25, 0.95), (0, 0, 3.4), 0, 10
)
s.put(
    "land",
    s.mesh(
        garden,
        (
            s.look("leaf", "1E6A2E", "7ACC4A", 2, glow=0.3),
            s.look("wood", "4A3020", "7A5438"),
            s.look("apple", "E8402E", "FF8A5A", glow=0.6),
        ),
    ),
    place,
    facing(486),
    1.05,
)
s.lamp(place + (0, 0, 4.4), 260, (1, 0.93, 0.75), 0.5)
array = (
    Shape()
    .box((5.4, 0.12, 2.5), (0, 0, 1.0), 0, 0, 0)
    .box((5.6, 0.08, 0.12), (0, 0.05, 2.2), 1)
    .tube([(0, 0.2, 0), (0, 0.2, 2.2)], 0.1, 1, 6)
)
for column, far in ((396, 33), (409, 36), (422, 40), (400, 45)):
    s.put("land", s.mesh(array, (panel, steel)), stand(column, far, 0), facing(column, 0.45), 1, 0)
rocket = (
    Shape()
    .lathe([(1.2, 1.6), (1.75, 4), (1.85, 7), (1.45, 10.5), (0.6, 13.4), (0.03, 15.2)], 26)
    .lathe([(1.86, 6.6), (1.87, 7.4)], 26, look=1)
    .lathe([(1.42, 10.6), (0.6, 13.45), (0.03, 15.3)], 26, look=1)
)
for k in range(3):
    b = k * math.tau / 3 + 0.5
    way = np.array((math.cos(b), math.sin(b), 0))
    rocket.tube(
        [way * 1.5 + (0, 0, 5), way * 3.0 + (0, 0, 2.6), way * 3.3 + (0, 0, 0)],
        (0.24, 0.3, 0.16),
        1,
        7,
    )
for z in (5.4, 8.6):
    rocket.lathe(
        [(0.55, 0), (0.55, 0.12)], 16, (0, -1.72, z), 2, True, math.pi / 2, -math.pi / 2
    ).lathe([(0.4, 0.1), (0.4, 0.16)], 16, (0, -1.72, z), 3, True, math.pi / 2, -math.pi / 2)
s.put(
    "land",
    s.mesh(rocket, (white, s.look("red", "C82E2A", "F0604A", 1, rough=0.35), steel, light)),
    stand(548, 38, 0),
    facing(548),
    2.5,
)

# --- The dish in the crater listens.
dish = Shape()
bowl = [(r, 0.021 * r * r) for r in np.linspace(0.2, 21, 12)]
dish.lathe(bowl, 60, look=0)
for k in range(20):
    b = k * math.tau / 20
    dish.tube([(math.cos(b) * r, math.sin(b) * r, z + 0.12) for r, z in bowl], 0.09, 1, 4)
for r, z in bowl[2::3]:
    dish.tube(
        [(math.cos(b) * r, math.sin(b) * r, z + 0.12) for b in np.linspace(0, math.tau, 61)],
        0.08,
        1,
        4,
    )
for k in range(3):
    b = k * math.tau / 3 + 0.4
    mast = np.array((math.cos(b) * 23, math.sin(b) * 23, 7))
    dish.tube([mast, mast + (0, 0, 13)], (0.5, 0.3), 1, 6).tube(
        [mast + (0, 0, 13), (0, 0, 15.5)], 0.09, 1, 4
    )
dish.box((3.4, 3.4, 1.3), (0, 0, 14.6), 1).lathe(
    [(0.2, -3.2), (1.0, -1.2), (0.6, 0)], 12, (0, 0, 14.6), 2
).ball(0.45, (0, 0, 16.4), 3)
s.put(
    "land",
    s.mesh(dish, (white, steel, foil, s.look("beacon", "FF5A3A", glow=2))),
    at(640, 62, -EYE - 4.6),
    facing(640),
)
s.lamp((*at(640, 52)[:2], 8), 2500, (0.8, 0.9, 1), 3)

# --- A saucer has come down hard; its crew wait on their luggage.
saucer = Shape().lathe(
    [(0.3, 0), (2.2, 0.2), (4.6, 1.15), (4.75, 1.4), (4.4, 1.65), (2.2, 2.3), (1.9, 2.35)],
    40,
    look=0,
)
for k in range(14):
    b = k * math.tau / 14
    saucer.ball((0.3, 0.3, 0.2), (math.cos(b) * 4.0, math.sin(b) * 4.0, 1.78), 1 + k % 2, 8)
spot = stand(742, 23, -0.5)
s.put(
    "land",
    s.mesh(
        saucer,
        (steel, s.look("lime", "8CFF5A", glow=1.6), s.look("pink", "FF5AC8", glow=1.4), glass),
    ),
    spot,
    facing(742),
    1.15,
    0.34,
)
s.put(
    "land",
    s.mesh(
        Shape().lathe(
            [(1.95 * math.cos(b), 2.3 + 1.7 * math.sin(b)) for b in np.linspace(0, 1.54, 9)], 26
        ),
        s.look("bubble", "7AFFC8", "C8FFE8", glow=0.35, sheer=0.5, bump=0),
    ),
    spot,
    facing(742),
    1.15,
    0.34,
)
s.lamp(spot + (0, 0, 3.8), 160, (0.5, 1, 0.6), 0.6)
furrow = Shape()
for k in range(26):
    c, d = 750 + k * 1.7, 25 + k * 1.3
    for sgn in (-1, 1):
        furrow.join(boulder((0.9, 0.8, 0.6), k, jag=0.5), stand(c + sgn * 6 * 20 / d, d, -0.1), k)
s.put("land", s.mesh(furrow, grey))
visitor = (
    Shape()
    .lathe([(0.34, 0), (0.42, 0.6), (0.3, 1.25)], 12, look=0)
    .ball((0.42, 0.36, 0.5), (0, 0, 1.75), 1)
    .ball((0.16, 0.1, 0.22), (-0.17, -0.31, 1.78), 2, 8)
    .ball((0.16, 0.1, 0.22), (0.17, -0.31, 1.78), 2, 8)
)
visitor.tube([(0.3, 0, 1.1), (0.62, -0.2, 0.7), (0.6, -0.4, 0.45)], 0.08, 1, 5).tube(
    [(-0.3, 0, 1.1), (-0.65, -0.1, 1.5), (-0.6, -0.1, 2.1)], 0.08, 1, 5
)
for sgn in (-1, 1):
    visitor.tube([(sgn * 0.15, 0, 2.15), (sgn * 0.3, 0, 2.6)], 0.03, 1, 4).ball(
        0.09, (sgn * 0.3, 0, 2.65), 3, 6
    )
crew = (s.look("skin", "4AA83A", "9AE86A", 1, glow=0.15), dark, s.look("lime", ""))
for k, (column, far, coat, size) in enumerate(
    ((716, 15, "D8A030", 1.15), (724, 14.5, "C04A8A", 0.9), (771, 15.5, "3A7AC8", 1.05))
):
    s.put(
        "land",
        s.mesh(visitor, (s.look(f"shirt{k}", coat), *crew)),
        stand(column, far, -0.02),
        facing(column, dice.randn() * 0.4),
        size,
    )
bags = (
    Shape()
    .box((1.5, 0.6, 1.0), (0, 0, 0), 0)
    .box((1.1, 0.6, 0.75), (0.15, 0, 1.02), 1)
    .box((0.8, 0.5, 0.5), (-0.05, 0, 1.8), 2)
    .box((0.35, 0.1, 0.12), (0.15, 0, 1.76), 3)
)
for x in (-0.45, 0.45):
    bags.box((0.12, 0.64, 1.02), (x, 0, 0), 3)
s.put(
    "land",
    s.mesh(
        bags,
        (
            s.look("leather", "8A4A24", "C07A44"),
            s.look("teal", "1E7A7A", "4AB4AC"),
            s.look("shirt1", ""),
            foil,
        ),
    ),
    stand(732, 14.6, 0),
    facing(732, 0.25),
    1.1,
)
spare = (
    Shape()
    .tube([(0, 0, 0), (0, 0, 2.6)], 0.06, 1, 5)
    .box((1.8, 0.08, 0.9), (0, -0.06, 2.4), 0)
    .tube(
        [(-0.6, -0.12, 2.7), (-0.2, -0.12, 3.0), (0.1, -0.12, 2.7), (0.6, -0.12, 3.0)], 0.06, 2, 4
    )
)
s.put(
    "land",
    s.mesh(spare, (white, steel, s.look("red", ""))),
    stand(782, 16, 0),
    facing(782, -0.2),
    1.1,
)

# --- The hare of the Moon with his mortar, cut from the rock.
hare = (
    Shape()
    .ball((1.5, 1.25, 1.7), (0, 0, 1.7))
    .ball((1.0, 0.95, 0.95), (0.25, 0, 3.8))
    .ball((0.5, 0.42, 0.38), (1.05, 0, 3.6))
)
for y in (-0.4, 0.4):
    hare.tube(
        [(0.0, y, 4.5), (-0.4, y * 1.2, 5.9), (-0.9, y * 1.5, 7.0)], (0.33, 0.4, 0.12), 0, 9
    ).ball((1.05, 0.5, 0.42), (0.7, y * 1.9, 0.4))
    hare.tube(
        [(0.6, y * 2, 2.7), (1.6, y * 1.6, 3.0), (2.4, y * 0.5, 3.4)], (0.42, 0.33, 0.28), 0, 8
    )
hare.ball(0.5, (-1.5, 0, 0.9))
s.melt(s.put("land", s.mesh(hare, grey), stand(846, 21, -0.2), facing(846, 0.2), 1.35), 0.12, 2)
mortar = (
    Shape()
    .lathe([(0.7, 0), (0.55, 0.5), (1.0, 1.7), (1.05, 1.8), (0.8, 1.75), (0.6, 1.0)], 20, look=0)
    .tube([(0, 0, 1.0), (0, 0, 4.9)], (0.32, 0.26), 0, 9)
    .ball((0.7, 0.7, 0.2), (0, 0, 1.55), 1)
)
turn = facing(846, 0.2)
s.put(
    "land",
    s.mesh(mortar, (grey, s.look("elixir", "FFE07A", "FFFAD0", glow=1.6))),
    stand(846, 21, -0.2) + rotation(turn) @ np.array((3.3, 0, 0)),
    turn,
    1.35,
)
s.lamp(stand(846, 16.5, 3.4) + rotation(turn) @ np.array((3.3, 0, 0)), 60, (1, 0.9, 0.55), 0.3)

# --- A telescope that looks where no lamp shines, and stones.
house = (
    Shape()
    .lathe([(3.4, 0), (3.4, 2.4)], 30, look=0)
    .lathe(
        [(3.5 * math.cos(b), 2.4 + 3.5 * math.sin(b)) for b in np.linspace(0, 1.5, 10)], 30, look=0
    )
    .lathe([(3.6, 2.2), (3.6, 2.6)], 30, look=1)
)
for k in range(8):
    b = 0.15 + k * 0.17
    house.box((1.2, 0.3, 0.72), (0, -3.54 * math.cos(b), 2.4 + 3.54 * math.sin(b)), 2)
house.tube([(0, -1.5, 4.2), (0, -5.0, 7.4)], (0.7, 0.6), 1, 14).box(
    (1.0, 0.3, 1.6), (1.6, -3.1, 0), 2, 0.5
).box((0.5, 0.3, 0.4), (-1.6, -3.15, 1.2), 3, -0.5)
s.put(
    "land", s.mesh(house, (white, steel, dark, light)), stand(938, 30, 0), facing(938, -0.4), 1.15
)
sign = Shape().tube([(0, 0, 0), (0, 0, 3.4)], 0.08, 0, 5)
for k, tint in enumerate((1, 2, 3)):
    sign.slab(
        [(-0.9, 0), (0.7, 0), (1.05, 0.22), (0.7, 0.44), (-0.9, 0.44)],
        0.08,
        (0.1 * (-1) ** k, -0.08, 2.8 - k * 0.58),
        tint,
        0.3 * (-1) ** k + math.pi * (k % 2),
    )
s.put(
    "land",
    s.mesh(sign, (steel, s.look("red", ""), s.look("shirt2", ""), s.look("shirt0", ""))),
    stand(1000, 14, 0),
    facing(1000),
    1.05,
)
rocks = [s.mesh(boulder((1, 0.9, 0.75), 300 + k, jag=0.5), grey) for k in range(6)]
for k in range(420):
    column, far = dice.rand() * ROUND, 7 * (30 ** dice.rand())
    if off(column, 640) < 100 and far < 95 and far > 24:
        continue
    s.put(
        "land",
        rocks[k % 6],
        stand(column, far, -0.1),
        dice.rand() * 6,
        (0.08 + dice.rand() ** 4 * 0.9) * (far / 14) ** 0.5,
    )
for k in range(30):
    column = k * 36 + dice.randn() * 12
    s.put(
        "near",
        s.mesh(boulder((1.2, 0.9, 0.5 + dice.rand() * 0.5), 400 + k, jag=0.2), grey),
        (*at(column, 5.4)[:2], -6.4),
    )

night = stars.paint(
    heaven(((-160, "03040A"), (100, "0A0B1F"), (300, "131336"), (480, "131336"))), os.environ["SKY"]
) if os.environ.get("SKY") else heaven(((0, "131336"), (1, "131336")))
s.put("sky", s.mesh(Shape().ball(0.01, (0, 50000, -50000)), dark))
s.render(
    ("sky", "far", "land", "near"),
    after=lambda name, image, mask: over(image, mask, night) if name == "sky" else (image, mask),
    color=1.05,
    thin=("land", "near"),
)
