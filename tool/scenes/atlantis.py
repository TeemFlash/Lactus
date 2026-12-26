"""Atlantis under the sea, after Plato's Critias: the hill with the temple of
Poseidon, plated with silver, its pinnacles and statues with gold; rings of
wall faced with bronze, tin and red orichalcum, of white, black and red stone;
bridges with towers over the canals. Now fish live there."""

from kit import *
from parts import *

s = Scene(
    "atlantis",
    (150, 1.15, 3.4, (0.62, 0.95, 1.0), 0.1),
    (62, "0A4A78", "2C9CCC"),
    300,
    (0.10, 0.42, 0.72),
    0.85,
)
EYE = 8
dice = np.random.RandomState(2)


def fade(a, b, share):
    return a * (1 - share[..., None]) + b * share[..., None]


def around(x, y):
    return np.arctan2(x, y) % math.tau / math.tau * ROUND, np.hypot(x, y)


hill = at(140, 36)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.6 + rough(x / 22, y / 22, 3, 5) * 1.5 * smooth(far, 6, 30)
    z = z + ridged(x / 60, y / 60, 5) ** 2 * 26 * smooth(far, 60, 130)
    d = np.hypot(x - hill[0], y - hill[1])
    return np.maximum(
        z, -EYE + 1.6 + 12 * smooth(d, 25, 11) + rough(x / 6, y / 6, 6) * 0.5 * smooth(d, 12, 15)
    )


def seabed(x, y, z, slope):
    sand = fade(rgb("D8C894"), rgb("9FA878"), smooth(rough(x / 14, y / 14, 8), -0.3, 0.6))
    rock = fade(rgb("42586A"), rgb("6E7F78"), smooth(rough(x / 5, y / 5, 9), -0.4, 0.5))
    color = fade(sand, rock, smooth(slope + rough(x / 9, y / 9, 10) * 0.12, 0.1, 0.26))
    # The light that the waves above throw on the ground.
    net = np.minimum(
        np.abs(noise(x / 2.2 + 3, y / 2.2, 11)), np.abs(noise(x / 1.7, y / 1.7 + 5, 12))
    )
    return color * (0.75 + 1.3 * np.exp(-net * 13))[..., None]


sand = s.look("sand", "C8C8C8", "FFFFFF", 0.9, tinted=True, bump=0.8)
s.land("land", ground, seabed, sand, 4, 260, 360, 1080)


def stand(column, far, up=0.0):
    x, y, _ = at(column, far)
    return np.array((x, y, float(ground(np.array(x), np.array(y))) + up))


silver = s.look("silver", "9FB8C4", "E8F4F8", 0.8, rough=0.42, metal=0.35, bump=0.4)
slates = s.look("slates", "3E6F80", "5E98A0", 1.4, bump=0.6)
gold = s.look("gold", "FFC02C", "FFE484", 1.0, rough=0.3, metal=0.55, glow=0.35)
gloom = s.look("gloom", "14303E", "1E4656", 1)
ivory = s.look("ivory", "D8D8C4", "F4F0DC", 1)
azure = s.look("azure", "1E5AA8", "2C78C8", 1)
orichalcum = s.look("orichalcum", "C83A1C", "F0703A", 1.2, rough=0.4, metal=0.4, glow=0.25)
bronze = s.look("bronze", "8A6A2C", "C89A4A", 0.6, bricks=(1.6, 0.7), rough=0.5, metal=0.2)
tin = s.look("tin", "8CA4AC", "C4D4D8", 0.6, bricks=(1.6, 0.7), rough=0.45, metal=0.2)
red = s.look("red", "A03426", "C85A3C", 0.5, bricks=(1.6, 0.7))
black = s.look("black", "2E3A44", "46545E", 0.5, bricks=(1.6, 0.7))
weed = s.look("weed", "D0D0D0", "FFFFFF", 0.6, tinted=True, bump=0, glow=0.25)

# --- The temple of Poseidon on its hill, and a round one of Cleito.
main = s.mesh(temple(6, 9, 6.2), (silver, slates, gold, gloom, azure, ivory, orichalcum))
s.put("land", main, hill + (0, 0, 13.3 - EYE), facing(140, 0.45), 0.86)
steps = Shape()
for k in range(14):
    steps.box((4.4, 0.75, 0.6), (0, k * 0.27, k * 0.2), 0)
s.put("land", s.mesh(steps, ivory), stand(131, 17.5, -0.4), facing(131, 0.12))

round_ = Shape()
for k in range(3):
    round_.lathe([(5.2 - k * 0.4, 0), (5.2 - k * 0.4, 0.4)], 40, (0, 0, k * 0.4), 0, False)
for k in range(12):
    a = k / 12 * math.tau
    round_.join(pillar(5.2, 0.42), (math.cos(a) * 3.9, math.sin(a) * 3.9, 1.2))
round_.lathe([(4.6, 0), (4.6, 0.9)], 40, (0, 0, 6.4), 0, False)
round_.lathe(
    [(4.7 * math.cos(t), 4.1 * math.sin(t)) for t in np.linspace(0, 1.5, 9)], 40, (0, 0, 7.3), 1
)
round_.lathe([(0.3, 0), (0.7, 0.7), (0.2, 1.4), (0.01, 2.2)], 10, (0, 0, 11.3), 2)
round_.lathe([(2.6, 0), (2.6, 5.2)], 24, (0, 0, 1.2), 3)
s.put("land", s.mesh(round_, (ivory, slates, gold, gloom)), stand(330, 34, -0.3), 0)

# --- Poseidon with his trident, of gold, on a block.
god = Shape()
god.join(person(8.4, 0, 0, arm=0.55))
god.lathe([(0.62, 0), (0.86, 0.5), (0.72, 0.62)], 9, (0, 0, 8.25), 0, False)
god.ball((0.5, 0.42, 0.95), (0, -0.42, 6.75))
hand = 2.45
god.tube([(hand, -1.12, 0), (hand, -1.12, 10.2)], 0.17, 0, 8)
god.tube(
    [
        (hand - 1.0, -1.12, 11.6),
        (hand - 1.0, -1.12, 10.5),
        (hand, -1.12, 9.9),
        (hand + 1.0, -1.12, 10.5),
        (hand + 1.0, -1.12, 11.6),
    ],
    0.15,
    0,
    7,
)
god.tube([(hand, -1.12, 10), (hand, -1.12, 12.0)], 0.15, 0, 7)
for x in (-1.0, 0, 1.0):
    god.lathe([(0.3, 0), (0.01, 0.75)], 6, (hand + x, -1.12, 11.5 + (x == 0) * 0.4))
base = stand(226, 17, -0.2)
s.put(
    "land",
    s.mesh(Shape().box((4.6, 4.6, 1.8), top=0.9).box((4.9, 4.9, 0.4), (0, 0, 1.7)), ivory),
    base,
    facing(226),
)
s.put("land", s.mesh(god, gold), base + (0, 0, 2.0), facing(226, 0.25), 1.0)
# Two of his winged horses, half man, half fish below: hippocamps.
steed = Shape()
steed.tube(
    [(0, 0, 0.2), (0.2, 0, 1.3), (0.5, 0, 2.2), (1.0, 0, 2.9), (1.25, 0, 3.6)],
    (0.5, 0.72, 0.62, 0.42, 0.32),
)
steed.ball((0.62, 0.22, 0.26), (1.65, 0, 3.55), tilt=0.5).lathe(
    [(0.08, 0), (0.01, 0.35)], 5, (1.25, 0.1, 3.8)
)
steed.tube(
    [(0.1, 0, 0.6), (-0.8, 0, 0.35), (-1.9, 0, 0.5), (-2.4, 0, 1.3), (-2.0, 0, 1.9)],
    (0.6, 0.52, 0.36, 0.2, 0.1),
)
steed.slab([(-2.0, 1.7), (-2.9, 2.5), (-2.0, 2.3), (-1.3, 2.8)], 0.1)
for y in (-0.3, 0.3):
    steed.tube([(0.5, y, 1.7), (1.3, y, 1.9), (1.5, y, 1.2)], (0.22, 0.13, 0.12), 0, 6)
steed.slab([(0.0, 2.0), (-0.6, 3.6), (-1.5, 4.2), (-1.4, 3.2), (-1.6, 2.6), (-0.9, 2.2)], 0.14)
steed = s.mesh(steed, gold)
s.put("land", steed, stand(196, 15, 0.0), facing(206, 0.1), 0.85)
s.put("land", steed, stand(258, 15, 0.0), facing(256, math.pi - 0.1), 0.85)


# --- The rings of wall with their towers.
def ring(radius, high, wall, cap, gap, missing=(), near=40):
    shape = Shape()
    parts = 72
    for k in range(parts):
        a = (k + 0.5) / parts * math.tau
        spot = hill[:2] + np.array((math.cos(a), math.sin(a))) * radius
        column, far = around(*spot)
        if far < near or k in missing:
            continue
        z = float(ground(*spot)) - 1.5
        long = math.tau * radius / parts * 1.04
        tall = high * (0.55 + 0.45 * (noise(k * 0.37, radius, 4) > -0.35))
        tower = k % gap == 0
        size = (
            long * (0.95 if tower else 1),
            3.6 if tower else 1.6,
            (tall * 1.45 if tower else tall) + 1.5,
        )
        shape.box(size, (*spot, z), 0, a + math.pi / 2)
        for t in np.linspace(-0.4, 0.4, 5 if tower else 4):
            step = np.array((-math.sin(a), math.cos(a))) * t * long
            shape.box(
                (long * 0.12, size[1] * 1.04, 0.7),
                (*(spot + step), z + size[2]),
                1,
                a + math.pi / 2,
            )
        if tower:
            shape.box((long * 0.2, 3.8, 1.5), (*spot, z + size[2] - 3), 2, a + math.pi / 2)
    s.put("land", s.mesh(shape, (wall, cap, gloom)))


ring(26, 4.5, red, orichalcum, 6, near=26)
ring(72, 9, tin, ivory, 6, (30, 31, 32))
ring(100, 19, bronze, gold, 6, (50, 51, 60))

# --- Far streets: houses, columns, a stepped lighthouse, arches of a bridge.
for k in range(62):
    column = dice.rand() * ROUND
    far = 46 + dice.rand() * 70
    spot = stand(column, far, -0.6)
    if np.hypot(*(spot - hill)[:2]) < 32:
        continue
    house = Shape().box((3 + dice.rand() * 4, 3 + dice.rand() * 3, 3 + dice.rand() * 6), look=0)
    high = house.points[0][:, 2].max()
    if dice.rand() < 0.5:
        house.box((2.4, 2.4, 2 + dice.rand() * 4), (0.4, 0, high))
    for x in (-1, 0.6):
        house.box((0.7, 9, 1.1), (x, 0, high * 0.55), 1)
    s.put(
        "land",
        s.mesh(house, ((ivory, red, black, tin)[k % 4], gloom)),
        spot,
        facing(column, dice.randn() * 0.5),
    )
light = Shape()
z = 0
for wide, tall in ((10, 13), (7, 11), (4.6, 9), (2.6, 5)):
    light.box((wide, wide, tall), (0, 0, z), 0, top=0.9)
    light.box((wide * 1.02, wide * 1.02, 0.5), (0, 0, z + tall - 0.3), 1)
    for x in (-0.22, 0.22):
        light.box((0.8, wide * 0.98, 1.6), (x * wide, 0, z + tall * 0.45), 2)
    z += tall
light.lathe([(0.2, 0), (1.3, 1.2), (0.2, 3.2)], 10, (0, 0, z), 3)
s.put(
    "land",
    s.mesh(light, (ivory, gold, gloom, s.look("beacon", "FFD070", "FFF4C0", 1, glow=6))),
    stand(436, 44, -1),
    facing(436, 0.5),
)
arch = Shape()
for k in range(7):
    x = k * 6.4
    broken = k == 4
    arch.box((1.7, 2.4, 6.5 if not broken else 3.4), (x, 0, 0), 0)
    if not broken and k != 3 and k < 6:
        for t in np.linspace(0, math.pi, 12):
            arch.box(
                (1.1, 2.4, 0.9),
                (x + 3.2 - math.cos(t) * 2.7, 0, 6.0 + math.sin(t) * 2.4),
                0,
                tilt=t - math.pi / 2,
            )
        arch.box((6.5, 2.5, 1.2), (x + 3.2, 0, 8.9), 0)
        arch.box((6.5, 2.7, 0.4), (x + 3.2, 0, 10.0), 1)
spot = stand(620, 30, -0.8)
s.put("land", s.mesh(arch, (ivory, orichalcum)), spot, facing(690, 0.55))

# --- A ship of Athens that came too late lies on the bottom.
hull = []
for t in np.linspace(0, 1, 26):
    beam = (
        2.0 * math.sin(min(t * 1.25 + 0.08, 1) * math.pi * 0.5) * (1 - max(0, t - 0.8) * 4.2) + 0.06
    )
    keel = -1.6 + 3.2 * max(0, t - 0.82) ** 1.2 * 6 + 1.6 * max(0, 0.12 - t) * 8
    rim = 0.9 + 1.7 * max(0, t - 0.72) * 3 + 1.6 * max(0, 0.16 - t) * 6
    hull.append(
        [
            (
                t * 19 - 9.5,
                beam * math.sin(a) * (1 if a > 0 else 1),
                keel + (rim - keel) * (1 - math.cos(a)),
            )
            for a in np.linspace(-math.pi / 2, math.pi / 2, 15)
        ]
    )
wood = s.look("wreck", "4A3A28", "8A6E48", 1.2, stretch=(0.4, 3, 6), bump=1)
ship = Shape().sheet(np.array(hull), 0)
for t in np.linspace(0.15, 0.85, 12):
    ship.tube([(t * 19 - 9.5, y, 0.75) for y in (-1.8, 1.8)], 0.12, 0, 5)
ship.tube([(0, 0, -1), (0.9, 0.6, 7.6)], (0.24, 0.14), 0, 7).tube(
    [(0.7, -3.2, 5.8), (0.6, 3.6, 6.6)], 0.1, 0, 6
)
ship.tube(
    [(9.4, 0, 2.3), (10.3, 0, 3.3), (9.9, 0, 4.4), (9.2, 0, 4.2)], (0.34, 0.26, 0.16, 0.1), 0, 7
)
ship.ball((0.3, 1.9, 0.3), (8.4, 0, 1.2), 1)
s.put("land", s.mesh(ship, (wood, ivory)), stand(806, 23, 0.7), facing(806, 0.35), 0.95, 0.2)
rag = np.dstack(
    [
        np.linspace(0.4, 0.9, 12)[None] + np.zeros((14, 1)),
        np.linspace(-3, 3.2, 14)[:, None] + np.zeros((1, 12)),
        6.0
        - np.linspace(0, 3.6, 12)[None] * (1 - 0.6 * np.abs(np.sin(np.arange(14) * 1.9))[:, None]),
    ]
)
s.put(
    "land",
    s.mesh(Shape().sheet(rag), s.look("rag", "8A9A84", "B8C0A0", 1)),
    stand(806, 23, 0.7),
    facing(806, 0.35),
    0.95,
    0.2,
)
jar = Shape().lathe(
    [(0.1, 0), (0.42, 0.55), (0.46, 0.95), (0.18, 1.35), (0.2, 1.6), (0.27, 1.62)], 12
)
jar.tube([(0.2, 0, 1.5), (0.5, 0, 1.35), (0.42, 0, 0.95)], 0.05, 0, 5).tube(
    [(-0.2, 0, 1.5), (-0.5, 0, 1.35), (-0.42, 0, 0.95)], 0.05, 0, 5
)
jar = s.mesh(jar, s.look("clay", "A4502C", "D07E48", 2))
for k in range(22):
    s.put(
        "land",
        jar,
        stand(790 + dice.randn() * 34, 15 + dice.rand() * 6, 0.1),
        dice.rand() * 6,
        0.9,
        dice.rand() * 2,
    )

# --- Fallen columns, and a giant marble head in the sand.
broken = Shape().lathe([(0.8, 0), (0.75, 2.6)], 40, flutes=20, smooth=False)
broken = s.mesh(broken, ivory)
standing = s.mesh(pillar(7.5, 0.72), ivory)
for column_, far, whole in (
    (520, 20, 1),
    (540, 24, 0),
    (556, 19, 1),
    (575, 25, 1),
    (596, 20, 0),
    (380, 22, 0),
    (960, 26, 1),
    (978, 24, 0),
    (1000, 28, 1),
    (28, 23, 0),
    (60, 25, 1),
):
    s.put(
        "land", standing if whole else broken, stand(column_, far, -0.3), 0, 1, dice.randn() * 0.06
    )
for k in range(26):
    s.put(
        "land",
        broken,
        stand(dice.rand() * ROUND, 13 + dice.rand() * 14, 0.5),
        dice.rand() * 6,
        0.8 + dice.rand() * 0.3,
        1.57,
    )
face = (
    Shape()
    .ball((1.55, 1.75, 2.1), (0, 0, 2.0))
    .ball((0.36, 0.5, 0.62), (0, -1.75, 1.9))
    .ball((1.25, 0.4, 0.26), (0, -1.45, 2.65))
)
face.ball((0.62, 0.3, 0.2), (0, -1.6, 0.95)).ball((0.9, 0.7, 0.55), (0, -1.15, 0.45))
for k in range(34):
    a, b = dice.rand() * math.tau, dice.rand()
    if math.sin(a) < -0.45 and b < 0.62:
        continue
    face.ball(
        0.46,
        (math.cos(a) * 1.7 * (1.1 - b * 0.5), math.sin(a) * 1.85 * (1.1 - b * 0.5), 1.6 + b * 2.6),
        sides=8,
    )
s.melt(
    s.put("land", s.mesh(face, ivory), stand(900, 15, -0.7), facing(900, -0.35), 1.0, 0.32), 0.1, 2
)


# --- Weed, coral, sponges.
def kelp(high, seed):
    dice = np.random.RandomState(seed)
    points, tint = [], []
    for _ in range(3):
        t = np.linspace(0, 1, 20)
        turn, r = dice.rand() * math.tau, dice.rand() * 0.8
        tall = high * (0.6 + dice.rand() * 0.5)
        x = math.cos(turn) * r + np.sin(t * 5 + turn) * 0.5 * t
        y = math.sin(turn) * r + np.cos(t * 4 + turn) * 0.4 * t
        for k in range(19):
            root = np.array((x[k], y[k], t[k] * tall))
            out = np.array((math.cos(k * 2.4), math.sin(k * 2.4), 0.75)) * 1.15
            side = np.array((0.1, 0.1, 0.32))
            points += [root - side, root + side, root + out]
            tint += [np.array(rgb("2F6A2E" if k % 2 else "7E9A34")) * (0.8 + t[k])] * 3
    return Shape().add(points, np.arange(len(points)).reshape(-1, 3).tolist()), np.array(tint)


forest = [s.mesh(kelp(h, k)[0], weed, kelp(h, k)[1]) for k, h in enumerate((13, 9, 17))]
for k in range(21):
    middle = (690, 1040, 475)[k % 3]
    s.put(
        "land",
        forest[k % 3],
        stand(middle + dice.randn() * 34, 26 + dice.rand() * 24, -0.3),
        dice.rand() * 6,
        0.8 + dice.rand() * 0.5,
    )


def coral(seed, forks=4, flat=1.0):
    dice, shape = np.random.RandomState(seed), Shape()

    def grow(root, way, long, r, left):
        tip = root + way * long
        shape.tube(
            [root, (root + tip) / 2 + dice.randn(3) * long * 0.08, tip],
            (r, r * 0.85, r * 0.7),
            0,
            6,
        )
        if left:
            for _ in range(3):
                turn = way + dice.randn(3) * (0.7, 0.7 * flat, 0.3) + (0, 0, 0.25)
                grow(tip, turn / np.linalg.norm(turn), long * 0.74, r * 0.72, left - 1)
        else:
            shape.ball(r * 1.1, tip, 0, 6)

    for _ in range(3):
        turn = dice.randn(3) * (0.5, 0.5 * flat, 0) + (0, 0, 1)
        grow(np.zeros(3), turn / np.linalg.norm(turn), 0.5, 0.13, forks - 1)
    return shape


paints = [
    s.look(f"coral{k}", a, b, 3, glow=0.08)
    for k, (a, b) in enumerate(
        (
            ("B84A40", "E88A70"),
            ("A04A86", "D88AC0"),
            ("C88A3A", "F0C878"),
            ("5E4AA0", "9A86D8"),
            ("F4E0C8", "FFFFFF"),
            ("2C8A88", "74C8B8"),
        )
    )
]
bush = [s.mesh(coral(k, 4, 0.25 if k % 3 == 0 else 1), paints[k % 6]) for k in range(12)]
brain = [s.mesh(boulder((0.8, 0.8, 0.6), k, jag=0.15), paints[k]) for k in range(6)]
pipe = Shape()
for x, y, h in ((0, 0, 1.4), (0.35, 0.1, 1.0), (-0.3, 0.15, 1.15), (0.1, -0.3, 0.75)):
    pipe.lathe([(0.12, 0), (0.17, h * 0.8), (0.2, h), (0.13, h), (0.1, h * 0.6)], 10, (x, y, 0))
pipe = [s.mesh(pipe, paints[k]) for k in (2, 3, 1)]
# A few reefs, with bare sand between them.
reefs = [(40, 12), (190, 10), (335, 13), (470, 11), (640, 12), (880, 13), (1000, 11)]
for k in range(70):
    middle, near_ = reefs[k % len(reefs)]
    column_, far = middle + dice.randn() * 11, near_ + dice.rand() * 6
    kind = dice.rand()
    mesh = (
        bush[dice.randint(12)]
        if kind < 0.6
        else brain[dice.randint(6)] if kind < 0.78 else pipe[dice.randint(3)]
    )
    s.put("land", mesh, stand(column_, far, -0.1), dice.rand() * 6, 0.7 + dice.rand() * 0.8)

# --- Small things: a chest, a starfish or two, the hot spring that Plato tells of.
chest = (
    Shape()
    .box((1.5, 0.95, 0.75), look=0)
    .box((1.56, 1.0, 0.12), (0, 0, 0.3), 1)
    .ball((0.68, 0.42, 0.28), (0, 0, 0.72), 1)
)
chest.box((1.5, 0.12, 0.9), (0, 0.5, 0.7), 0, tilt=0)
for x in (-0.72, 0.72):
    chest.box((0.1, 1.02, 0.8), (x, 0, 0), 1)
s.put("land", s.mesh(chest, (wood, gold)), stand(764, 12.5, -0.05), facing(764, 0.4), 1.2)
star = Shape()
for k in range(5):
    a = k / 5 * math.tau
    star.tube([(0, 0, 0.1), (math.cos(a) * 0.55, math.sin(a) * 0.55, 0.04)], (0.17, 0.04), 0, 6)
star = [s.mesh(star, paints[k]) for k in (0, 2, 1)]
for k in range(10):
    s.put(
        "land",
        star[k % 3],
        stand(dice.rand() * ROUND, 8 + dice.rand() * 7, 0.02),
        dice.rand() * 6,
        0.9,
    )
vent = Shape()
for x, y, h, r in ((0, 0, 3.2, 0.7), (1.1, 0.4, 2.1, 0.5), (-0.9, 0.5, 1.6, 0.5)):
    vent.lathe(
        [(r * 1.7, 0), (r * 0.8, h * 0.5), (r * 0.62, h * 0.96), (r * 0.7, h), (r * 0.3, h * 0.9)],
        9,
        (x, y, 0),
        0,
        False,
    )
s.put(
    "land",
    s.mesh(vent, s.look("vent", "4A3A38", "B07A4A", 1.4, bump=1)),
    stand(590, 14, -0.3),
    facing(590),
)
s.lamp(stand(590, 13, 3.4), 90, (1, 0.6, 0.25), 0.3)

# --- In front, weed and coral that slip by.
for k in range(15):
    column_ = k * 72 + dice.randn() * 8
    s.put(
        "near",
        bush[k % 12],
        (*at(column_, 5.5)[:2], -5.9 + dice.rand() * 0.5),
        dice.rand() * 6,
        0.9 + dice.rand() * 0.5,
    )
blades, tint = grass(
    [(*at(dice.rand() * ROUND, 5.2 + dice.rand())[:2], -6.1) for _ in range(900)],
    1.3,
    5,
    [rgb(c) for c in ("1E6A4A", "3E9A4C", "A0C050", "1A5060")],
    0.05,
    4,
)
s.put("near", s.mesh(blades, weed, tint))

# --- The sea above: the light of day on its skin and rays from there.
sea = heaven(
    (
        (-160, "B8F6FF"),
        (-120, "6EDCF4"),
        (-30, "30ACDC"),
        (90, "1878B4"),
        (220, "0F5C94"),
        (330, "0A4A78"),
        (480, "0A3E66"),
    ),
    ((150, -150, 150, "F0FFFF", 0.7),),
)
y, x = np.mgrid[-OVER:TALL, 0:ROUND].astype(np.float32)
turn = x / ROUND * math.tau
low = 1 / np.maximum(y + OVER + 26, 1) * 900
skin = np.minimum(
    np.abs(noise(np.sin(turn) * low / 5 + 40, np.cos(turn) * low / 5, 31)),
    np.abs(noise(np.sin(turn) * low / 3 + 9, np.cos(turn) * low / 3, 32)) * 1.3,
)
skin = np.exp(-skin * 9) * smooth(y, -10, -130)
rays = np.zeros_like(x)
for k in range(9):
    start = 150 + (k - 4) * 26 + dice.randn() * 8
    middle = start + (y + OVER) * (k - 4) * 0.075
    off = (x - middle + 540) % ROUND - 540
    rays += np.exp(-((off / (4 + (y + OVER) * 0.02 * (1 + k % 3))) ** 2)) * (0.3 + 0.16 * (k % 2))
rays *= smooth(y, 330, -120)
for k in range(16):
    start = 280 + k * 52 + dice.randn() * 16
    lean = dice.randn() * 0.06
    off = (x - start - (y + OVER) * lean + 540) % ROUND - 540
    rays += np.exp(-((off / (3 + (y + OVER) * 0.02)) ** 2)) * 0.22 * smooth(y, 200, -120)
share = np.clip(skin * 0.75 + rays, 0, 0.9)[..., None]
sea = np.float32(sea * (1 - share) + np.array((255, 252, 226), np.float32) * share)


blank = s.look("blank", glow=1, fog=False)
s.put("sky", s.mesh(Shape().box((1, 1, 1)), blank), at(0, 90000))
s.render(
    ("sky", "land", "near"),
    after=lambda name, image, mask: (sea, np.ones_like(mask)) if name == "sky" else (image, mask),
    color=1.15,
    thin=("land", "near"),
)
