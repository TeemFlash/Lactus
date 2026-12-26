"""Alfheim, the realm of the light elves, whom the Edda calls fairer than the
sun to look upon: spires of pearl, trees that glow, stairs that wind to
nothing, rings of mushrooms, still water, lamps that hang in the air, and the
white stag that eats of the world tree."""

from norse import *

s = Scene(
    "alfheim",
    (180, 0.7, 2.6, (1, 0.94, 0.98), 0.05),
    (420, "F0E0F8", "B8C8F0"),
    300,
    (0.62, 0.6, 0.86),
    0.85,
)
EYE = 8
dice = np.random.RandomState(54)


def ground(x, y):
    column, far = around(x, y)
    pool = smooth(off(column, 560), 125, 95) * smooth(far, 15, 20) * smooth(far, 150, 110)
    z = -EYE + 1.7 + rough(x / 16, y / 16, 3, 4) * 1.1 * smooth(far, 5, 25)
    z = z + smooth(far, 45, 240) * (rough(x / 70, y / 70, 5, 4) * 26 + 24)
    return z * (1 - pool) + (-EYE - 3) * pool


def glade(x, y, z, slope):
    color = fade(rgb("5EA08E"), rgb("A8D8A8"), smooth(rough(x / 8, y / 8, 9), -0.5, 0.5))
    color = fade(color, rgb("C8A8E8"), smooth(rough(x / 11, y / 11, 14), 0.1, 0.6) * 0.8)
    return fade(color, rgb("D8CCE8"), smooth(slope, 0.2, 0.34))


turf = s.look("turf", "B8B8B8", "FFFFFF", 0.7, tinted=True, bump=0.8)
s.land("land", ground, glade, turf, 4, 700, 420, 1080)
stand = standing(ground)
mirror = s.look("mirror", "8AB0E0", "C0D8F8", 0.1, rough=0.03, bump=0.02, metal=0.35)
s.put("land", s.mesh(Shape().lathe([(170, 0), (170, 0.05)], 100), mirror), (0, 0, -EYE - 0.1))
pearl = s.look("pearl", "D8C8EC", "FFFFFF", 0.5, rough=0.35, bump=0.15)
gold = s.look("gold", "F0BC58", "FFF0B0", 1, rough=0.25, metal=0.5, glow=0.3)
light = s.look("light", "FFE8A0", "FFFFE8", 1, glow=3)
sky_glass = s.look("glass", "7AC0F0", "E0F8FF", 0.6, rough=0.1, glow=0.35)
rose = s.look("rose", "E890C0", "FFD0E8", 0.6, rough=0.4, glow=0.12)
leaf = s.look("leaf", "D8D8D8", "FFFFFF", 0.5, tinted=True, bump=0, glow=0.5)


def spire(high, r, seed):
    """A tower that narrows, with balconies and a roof like a bud."""
    d, t = np.random.RandomState(seed), Shape()
    t.lathe(
        [
            (r * 1.5, 0),
            (r, high * 0.1),
            (r * 0.78, high * 0.5),
            (r * 0.7, high * 0.72),
            (r * 1.0, high * 0.76),
            (r * 1.0, high * 0.78),
            (r * 0.66, high * 0.79),
        ],
        20,
        look=0,
    )
    t.lathe(
        [
            (r * 0.68, high * 0.78),
            (r * 0.98, high * 0.82),
            (r * 0.86, high * 0.87),
            (r * 0.34, high * 0.94),
            (r * 0.09, high),
            (0.02, high * 1.12),
        ],
        20,
        look=1 + seed % 2,
    )
    for level in (0.26, 0.5):
        t.lathe(
            [
                (r * 1.02, high * level),
                (r * 1.3, high * (level + 0.012)),
                (r * 1.3, high * (level + 0.02)),
            ],
            20,
            look=3,
        )
    for level in (0.16, 0.34, 0.42, 0.58, 0.66):
        for k in range(5):
            a = k / 5 * math.tau + level * 9
            q = r * (1.0 - 0.3 * level) * 0.97
            t.box(
                (r * 0.2, r * 0.2, high * 0.045),
                (math.cos(a) * q, math.sin(a) * q, high * level),
                4,
                a,
            )
    for k in range(6):
        a = k / 6 * math.tau
        line = [
            (math.cos(a) * r * q, math.sin(a) * r * q, high * z)
            for q, z in ((1.5, 0), (1.25, 0.08), (1.02, 0.2))
        ]
        t.tube(line, (r * 0.16, r * 0.12, r * 0.03), 0, 6)
    return t


looks = (pearl, sky_glass, rose, gold, light)
towers = [s.mesh(spire(1.0, 0.1, k), looks) for k in range(4)]
for k, (column, far, high) in enumerate(
    (
        (112, 46, 44),
        (92, 52, 32),
        (130, 54, 34),
        (72, 60, 24),
        (150, 62, 25),
        (104, 66, 52),
        (640, 90, 52),
        (662, 96, 38),
        (618, 100, 42),
        (860, 70, 40),
        (880, 76, 30),
        (842, 80, 28),
        (330, 110, 48),
        (350, 118, 34),
        (996, 100, 44),
    )
):
    s.put("land", towers[k % 4], stand(column, far, -0.6), facing(column), high)
bridge = Shape()
t = np.linspace(-1, 1, 41)
for a, b in zip(t[:-1], t[1:]):
    m = (a + b) / 2
    bridge.box((0.62, 2.2, 0.3), (m * 11, 0, 4.0 * (1 - m * m)), 0, tilt=math.atan(8.0 * m / 11))
for y in (-1.05, 1.05):
    bridge.tube(np.stack([t * 11, 0 * t + y, 4.0 * (1 - t * t) + 1.2], 1), 0.09, 1, 6)
    for k in range(17):
        q = k / 8 - 1
        bridge.tube(
            [(q * 11, y, 4.0 * (1 - q * q)), (q * 11, y, 4.0 * (1 - q * q) + 1.2)], 0.06, 0, 5
        )
s.put("land", s.mesh(bridge, (pearl, gold)), at(560, 26, -EYE + 0.4), facing(560, 0.15))
# A stair that winds round nothing.
stair = Shape()
for k in range(66):
    a, z = k * 0.24, k * 0.3
    stair.box((2.0, 0.75, 0.22), (math.cos(a) * 2.2, math.sin(a) * 2.2, z), 0, a)
    stair.tube(
        [
            (math.cos(a) * 3.1, math.sin(a) * 3.1, z),
            (math.cos(a) * 3.1, math.sin(a) * 3.1, z + 1.0),
        ],
        0.05,
        1,
        4,
    )
stair.tube(
    [(math.cos(k * 0.24) * 3.1, math.sin(k * 0.24) * 3.1, k * 0.3 + 1.0) for k in range(66)],
    0.08,
    1,
    6,
)
stair.lathe([(2.4, 0), (2.6, 0.3), (1.2, 1.2)], 20, (0, 0, 19.4), 0).ball(0.9, (0, 0, 21.4), 2)
s.put("land", s.mesh(stair, (pearl, gold, light)), stand(420, 30, -0.1), 0)

# --- Trees of silver bark; the leaves are light.
trees = []
for k, colors in enumerate(
    (
        ("8A6AC8", "D0A8F0", "FFF0FF"),
        ("4AA8A0", "98E8C8", "F4FFE0"),
        ("D87AB0", "FFB8D8", "FFF4F8"),
        ("6A9AE0", "B0DCFF", "FFFFFF"),
    )
):
    body, path = trunk(11, 0.85, 80 + k, 0.12, 9, spread=3)
    ends = boughs(body, path, 5.4, 90 + k, 12, start=0.45, up=0.75, forks=4)
    crown, tint = leaves(ends, 1.75, 26000, 0.18, k, [rgb(c) for c in colors], 0.8, (0.2, 0.3, 0.9))
    for q, tip in enumerate(ends[::3]):
        body.tube([tip, tip - (0, 0, 2.6)], 0.025, 1, 4).ball(
            (0.2, 0.2, 0.28), tip - (0, 0, 2.8), 2, 8
        )
    trees.append(
        (
            s.mesh(
                body,
                (
                    s.look("silver", "A8A0C0", "F0ECFA", 1.0, stretch=(2, 2, 0.5), bump=0.6),
                    gold,
                    light,
                ),
            ),
            s.mesh(crown, leaf, tint),
        )
    )
for k, (column, far, size) in enumerate(
    (
        (200, 27, 1.25),
        (258, 34, 1.3),
        (300, 24, 1.0),
        (30, 30, 1.2),
        (478, 32, 1.1),
        (700, 27, 1.2),
        (750, 36, 1.35),
        (800, 26, 1.0),
        (915, 34, 1.3),
        (960, 25, 1.05),
        (1010, 40, 1.4),
        (1060, 27, 1.1),
        (380, 46, 1.4),
        (170, 44, 1.3),
        (230, 60, 1.5),
        (780, 58, 1.5),
        (930, 62, 1.6),
    )
):
    for part in trees[k % 4]:
        s.put("land", part, stand(column, far, -0.3), k * 1.3, size)
for k in range(330):
    column, far = dice.rand() * ROUND, 66 * (5 ** dice.rand())
    x, y, _ = at(column, far)
    if (
        noise(x / 60, y / 60, 40) < 0.0
        or off(column, 560) < 125
        and far < 170
        or off(column, 110) < 48
        and far < 80
    ):
        continue
    for part in trees[k % 4]:
        s.put("land", part, stand(column, far, -0.4), dice.rand() * 6, 0.8 + dice.rand() * 0.8)

# --- Mushrooms with lights beneath, in rings.
mush = []
for k, (a, b) in enumerate((("6A8AF0", "C0D8FF"), ("E070B8", "FFC8E8"), ("48C8B0", "C0FFE8"))):
    m = (
        Shape()
        .lathe([(0.32, 0), (0.2, 0.8), (0.18, 2.0), (0.3, 2.3)], 12, look=0)
        .lathe([(1.35, 2.05), (1.4, 2.2), (1.05, 2.75), (0.45, 3.1), (0.04, 3.2)], 22, look=1)
        .lathe([(1.25, 2.0), (0.3, 2.2)], 22, look=2)
    )
    for q in range(12):
        r = 1.05 * (q / 12) ** 0.5
        m.ball(
            (0.13, 0.13, 0.07),
            (math.cos(q * 2.4) * r, math.sin(q * 2.4) * r, 3.2 - r * r * 0.52),
            2,
            7,
        )
    mush.append(s.mesh(m, (pearl, s.look(f"cap{k}", a, b, 0.8, glow=0.5), light)))
for middle, far, size, n in (
    (264, 19, 1.0, 1),
    (276, 17.5, 0.7, 1),
    (250, 18, 0.55, 1),
    (690, 17, 1.05, 1),
    (708, 18, 0.65, 1),
    (672, 19, 0.75, 1),
    (1000, 17, 0.9, 1),
    (1016, 18.5, 1.2, 1),
    (985, 19, 0.6, 1),
    (450, 17, 0.8, 1),
    (462, 18.5, 0.55, 1),
):
    s.put("land", mush[(middle // 3) % 3], stand(middle, far, -0.1), middle, size)
    s.lamp(stand(middle, far - 0.9, 1.4 * size), 60 * size, (0.85, 0.85, 1), 0.3)
for k in range(15):
    b = k / 15 * math.tau
    s.put(
        "land",
        mush[k % 3],
        stand(842, 16.5, -0.05) + (math.cos(b) * 3.4, math.sin(b) * 2.2, 0),
        b,
        0.3,
    )

# --- The white stag, elves at a dance, a harp, lamps in the air.
stag = (
    Shape()
    .ball((1.1, 0.46, 0.52), (0, 0, 1.8))
    .tube([(0.85, 0, 2.0), (1.35, 0, 2.7), (1.45, 0, 3.2)], (0.38, 0.25, 0.2), 0, 8)
    .ball((0.42, 0.18, 0.2), (1.7, 0, 3.25))
)
for x in (-0.8, 0.8):
    for y in (-0.22, 0.22):
        stag.tube([(x, y, 1.6), (x + 0.08, y, 0.8), (x, y, 0)], (0.2, 0.09, 0.08), 0, 6)
for y in (-1, 1):
    stag.tube(
        [(1.4, y * 0.12, 3.4), (1.0, y * 0.7, 4.0), (1.1, y * 1.0, 4.8), (1.5, y * 1.0, 5.4)],
        (0.08, 0.07, 0.05, 0.01),
        1,
        5,
    )
    for x, z in ((1.02, 4.05), (1.1, 4.7)):
        stag.tube([(x, y * 0.8, z), (x + 0.55, y * 0.8, z + 0.55)], (0.055, 0.01), 1, 4)
stag = s.mesh(stag, (s.look("whitehide", "F0E8F8", "FFFFFF", 1, glow=0.3), gold))
s.put("land", stag, stand(330, 17), facing(330, 0.25), 1.25)
s.put("land", stag, stand(930, 20), facing(930, 2.8), 1.0)
folk = []
for k, cloth in enumerate((sky_glass, rose, pearl)):
    m = (
        Shape()
        .lathe([(0.46, 0), (0.2, 1.1), (0.23, 1.5), (0.08, 1.7)], 12)
        .ball((0.14, 0.14, 0.18), (0, 0, 1.88), 1, 8)
        .ball((0.17, 0.17, 0.3), (0, 0.08, 1.82), 2, 8)
    )
    m.tube([(-0.22, 0, 1.5), (-0.6, -0.1, 1.9)], 0.06, 1, 5).tube(
        [(0.22, 0, 1.5), (0.6, -0.1, 1.9)], 0.06, 1, 5
    )
    folk.append(s.mesh(m, (cloth, s.look("skin", "F0D0C0", "FFE8DC"), gold)))
for k in range(9):
    b = k / 9 * math.tau
    s.put("land", folk[k % 3], stand(842, 16.5) + (math.cos(b) * 2.4, math.sin(b) * 1.5, 0), b, 1.1)
for k in range(12):
    s.put(
        "land",
        folk[k % 3],
        stand(112 + dice.randn() * 22, 22 + dice.rand() * 12),
        dice.rand() * 6,
        1.3,
    )
harp = (
    Shape()
    .tube([(0, 0, 0), (0.2, 0, 1.6), (0, 0, 3.2)], 0.12, 0, 7)
    .tube([(0, 0, 3.2), (0.8, 0, 2.9), (1.7, 0, 3.3), (2.0, 0, 2.7)], 0.12, 0, 7)
    .tube([(0, 0, 0), (0.8, 0, 0.5), (2.0, 0, 2.7)], 0.17, 0, 7)
)
for k in range(9):
    q = (k + 0.5) / 9
    harp.tube([(q * 1.95, 0, q**1.3 * 2.6), (q * 1.9, 0, 3.0)], 0.02, 1, 3)
s.put("land", s.mesh(harp, (gold, light)), stand(886, 15.5), facing(886, 0.2), 1.1)
globe = s.mesh(
    Shape().ball(0.3, (0, 0, 0), 0, 10).lathe([(0.18, 0.24), (0.18, 0.36), (0.02, 0.5)], 8, look=1),
    (light, gold),
)
for k in range(70):
    column, far = dice.rand() * ROUND, 14 + dice.rand() * 34
    s.put("land", globe, at(column, far, -EYE + 5 + dice.rand() * 9), 0, 0.7 + dice.rand() * 0.6)
glows = [
    s.look(f"crystal{k}", a, b, 0.8, rough=0.12, glow=0.6, bump=0)
    for k, (a, b) in enumerate((("7AB0F8", "E0F4FF"), ("D088F0", "FFE0FF")))
]
for k, (column, far, size) in enumerate(
    (
        (228, 18, 1.4),
        (500, 18, 1.2),
        (616, 18, 1.5),
        (740, 18, 1.1),
        (366, 20, 1.6),
        (1040, 19, 1.3),
        (20, 18, 1.0),
    )
):
    s.put("land", s.mesh(crystals(20 + k, 8), glows[k % 2]), stand(column, far, -0.2), k, size)
lily = Shape().lathe([(0.7, 0), (0.75, 0.07)], 14)
for ring_, (n, r, up) in enumerate(((8, 0.36, 0.22), (6, 0.2, 0.36))):
    for k in range(n):
        a = k / n * math.tau + ring_
        lily.ball((0.17, 0.09, 0.28), (math.cos(a) * r, math.sin(a) * r, up), 1, 6, a + math.pi / 2)
lily = s.mesh(lily, (s.look("pad", "5EB090", "A0E0B8", 1), s.look("lily", "FFF0FF", glow=0.6)))
for k in range(46):
    s.put(
        "land",
        lily,
        at(560 + dice.randn() * 42, 17.5 + dice.rand() * 20, -EYE),
        k,
        0.9 + dice.rand() * 0.5,
    )

# --- Close by.
blades, tint = grass(
    [(*at(dice.rand() * ROUND, 5.3 + dice.rand())[:2], -6.2) for _ in range(1400)],
    0.85,
    5,
    [rgb(c) for c in ("5EA88E", "A8E0B0", "C8B0F0", "4E8A98")],
    0.04,
    4,
)
s.put("near", s.mesh(blades, leaf, tint))
bell = Shape().tube([(0, 0, 0), (0.05, 0, 0.7), (0.22, 0, 0.95)], 0.02, 1, 4)
for x, z in ((0.22, 0.93), (0.13, 0.86), (0.06, 0.72)):
    bell.lathe([(0.1, -0.16), (0.07, -0.05), (0.02, 0)], 8, (x + 0.03, 0, z), 0)
bells = [
    s.mesh(bell, (s.look(f"bell{k}", c, "FFFFFF", 2, glow=0.7), s.look("stem", "5E9A80")))
    for k, c in enumerate(("8AA8FF", "F0A0D8", "FFFFFF"))
]
for k in range(120):
    s.put(
        "near",
        bells[k % 3],
        (*at((k % 12) * 90 + dice.randn() * 15, 5.2 + dice.rand())[:2], -6.1),
        dice.rand() * 6,
        0.9 + dice.rand() * 0.6,
    )
for k in range(8):
    s.put("near", mush[k % 3], (*at(k * 135 + 60, 5.6)[:2], -6.2), k, 0.24 + 0.05 * (k % 3))

# --- A sky of pearl with rays, and stars by day.
puff = s.look("puff", "FFF0FA", "E0D0F4", grain=0.15, rough=1, bump=0, glow=0.3, fog=False)
clouds(
    s,
    "sky",
    puff,
    (
        (60, 110, 140, 0.4),
        (320, 130, 160, 0.5),
        (470, 40, 130, 0.4),
        (600, 170, 170, 0.4),
        (780, 80, 150, 0.5),
        (900, 180, 120, 0.3),
        (1000, 40, 130, 0.4),
        (540, -90, 150, 0.4),
        (130, -100, 140, 0.4),
        (860, -80, 150, 0.4),
    ),
    81,
)
bark = s.look("bark", "8A84A8", "E8E0F4", 0.16, stretch=(1, 1, 0.22), bump=1.0)
world_tree(
    s, "sky", bark, 260, 40, -30, 760, 7, 17, ((150, 300, 330), (290, 280, 400), (120, 220, 520))
)
dawn = heaven(
    (
        (-160, "6A78D0"),
        (0, "98A0E8"),
        (150, "D0B8F0"),
        (250, "FFD8E8"),
        (300, "FFF0E8"),
        (480, "FFF0E8"),
    ),
    ((180, 0, 120, "FFFFFF", 0.4),),
)
y, x = np.mgrid[-OVER:TALL, 0:ROUND].astype(np.float32)
for k in range(26):
    start, lean, wide = dice.rand() * ROUND, 0.16 + dice.rand() * 0.1, 3 + dice.rand() * 10
    dx = (x - start - (y + OVER) * lean + 540) % ROUND - 540
    share = (np.exp(-((dx / wide) ** 2)) * 0.32 * smooth(y, 300, -60))[..., None]
    dawn = dawn * (1 - share) + 255 * share
for k in range(240):
    row, column = int(dice.rand() ** 1.4 * 300), dice.randint(ROUND)
    dawn[row, column] = 255
    if k % 5 == 0:
        for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            dawn[row + a - (row == 0), (column + b) % ROUND] = (
                dawn[row + a - (row == 0), (column + b) % ROUND] * 0.4 + 255 * 0.6
            )
s.render(
    ("sky", "land", "near"),
    after=lambda name, image, mask: (
        over(image, mask, np.float32(dawn)) if name == "sky" else (image, mask)
    ),
    color=1.12,
)
