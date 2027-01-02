"""Vanaheim, home of the gods of growth: fields of gold in the evening, trees
heavy with fruit, flowers taller than a man, falls that come down terraces,
Noatun, the harbour of Njord with its swans and white ships, the golden boar
of Freyr and the cats that draw the cart of Freyja."""

from types import SimpleNamespace

from tales import *

s = Scene(
    "vanaheim",
    (310, 0.42, 3.8, (1, 0.8, 0.52), 0.03),
    (3000, "F4DCA0", "BCD0B0"),
    300,
    (0.46, 0.54, 0.5),
    0.78,
)
EYE = 8
dice = np.random.RandomState(44)


def peaks(x, y):
    column, far = around(x, y)
    z = (rough(x / 900, y / 900, 43, 4) * 0.5 + 0.55).clip(0) * 330 * smooth(far, 420, 1100)
    step = np.floor(z / 60) * 60 + 60 * smooth((z / 60) % 1, 0.72, 1.0)
    return (
        np.where(
            off(column, 640) < 260, step * (0.15 + 0.85 * smooth(off(column, 600), 60, 170)), step
        )
        - 20
    )


def green(x, y, z, slope):
    color = fade(rgb("5E8A2E"), rgb("B0B848"), smooth(rough(x / 90, y / 90, 12), -0.5, 0.5))
    color = fade(
        color,
        rgb("E8C050"),
        smooth(rough(x / 130, y / 130, 14), 0.15, 0.4) * smooth(slope, 0.1, 0.04),
    )
    return fade(color, rgb("C8AC7C"), smooth(slope, 0.2, 0.36))


s.land(
    "far",
    peaks,
    green,
    s.look("rock", "E0E0E0", "FFFFFF", 0.03, tinted=True, bump=0.5),
    420,
    3600,
    420,
    2160,
)


def ground(x, y):
    column, far = around(x, y)
    sea = smooth(off(column, 610), 170, 130) * smooth(far, 18, 24)
    z = -EYE + 1.7 + rough(x / 24, y / 24, 3, 4) * 1.2 * smooth(far, 5, 25)
    z = z + smooth(far, 40, 200) * (rough(x / 80, y / 80, 5, 3) * 10 + 12)
    # The terraces of the falls.
    side = smooth(off(column, 392), 44, 24) * smooth(far, 24, 30)
    z = z + side * np.floor(np.clip((far - 24) / 7, 0, 4)) * 4.6
    return z * (1 - sea) + (-EYE - 4) * sea


def field(x, y, z, slope):
    column, far = around(x, y)
    color = fade(rgb("6A9A2E"), rgb("A8C448"), smooth(rough(x / 8, y / 8, 9), -0.5, 0.5))
    corn = smooth(off(column, 30), 92, 70) * smooth(far, 15, 19)
    rows = 0.75 + 0.25 * np.sin((x * 0.8 + y * 0.35) * 5)
    color = fade(color, rgb("F0C850") * rows[..., None], corn)
    return fade(color, rgb("A89070"), smooth(slope, 0.2, 0.34))


turf = s.look("turf", "B8B8B8", "FFFFFF", 0.7, tinted=True, bump=0.9)
s.land("land", ground, field, turf, 4, 520, 420, 1080)
stand = standing(ground)
water = s.look("sea", "3E8E9A", "7ACAC0", 0.1, rough=0.08, bump=0.1)
s.put("land", s.mesh(Shape().lathe([(700, 0), (700, 0.05)], 120), water), (0, 0, -EYE - 0.1))
wood = s.look("wood", "6A4426", "A87848", 1.2, bump=0.7)
gold = s.look("gold", "F0A828", "FFE484", 1, rough=0.25, metal=0.55, glow=0.35)
white = s.look("white", "E4DCC8", "FFFFFF", 0.8)
leaf = s.look("leaf", "D8D8D8", "FFFFFF", 0.5, tinted=True, bump=0, glow=0.25)
dark = s.look("dark", "2A1E16", "46341E", 1)
light = s.look("light", "FFC050", "FFF0B0", 1, glow=3)

# --- Falls from terrace to terrace, white with foam.
fall = Shape()
for k in range(4):
    far = 31 + k * 7 - 0.6
    top = -EYE + 1.7 + (k + 1) * 4.6
    for j in range(26):
        x = (j - 13) * 0.42
        fall.tube(
            [
                (x, far + 1.5, top + 0.3),
                (x, far - 0.3, top - 0.1),
                (x + dice.randn() * 0.08, far - 1.1, top - 4.6),
            ],
            0.24 + dice.rand() * 0.1,
            j % 2,
            5,
        )
    for j in range(22):
        fall.ball(
            (0.7, 0.6, 0.45),
            ((j - 11) * 0.5 + dice.randn() * 0.2, far - 1.4 + dice.randn() * 0.4, top - 4.5),
            1,
            7,
        )
s.put(
    "land",
    s.mesh(
        fall,
        (s.look("fall", "9ADCE8", "E0FAFF", 1.5, glow=0.35), s.look("foam", "FFFFFF", glow=0.5)),
    ),
    (0, 0, 0),
    facing(392),
)
pool = Shape().lathe([(6, 0), (6, 0.05)], 40)
s.put("land", s.mesh(pool, water), stand(392, 23.5, 0.35))

# --- Trees with a gold and an amber crown, laden with fruit.
trees = []
for k, colors in enumerate(
    (("5A7A1E", "A8B838", "F0DC6A"), ("A85A1A", "E8A030", "FFE07A"), ("3E7A2A", "7EB83A", "D8EC72"))
):
    body, path = trunk(8.5, 1.1, 60 + k, 0.1, 8)
    ends = boughs(body, path, 5.2, 70 + k, 12, start=0.45, up=0.5, forks=4)
    for q, tip in enumerate(ends[::2]):
        body.ball(0.32, tip - (0, 0, 1.5), 1 + q % 2, 8)
    crown, tint = leaves(ends, 1.9, 30000, 0.2, k, [rgb(c) for c in colors], 0.75, (-0.5, 0.2, 0.8))
    trees.append(
        (
            s.mesh(body, (wood, gold, s.look("apple", "D83A2A", "FF7A50", glow=0.2))),
            s.mesh(crown, leaf, tint),
        )
    )
for k, (column, far, size) in enumerate(
    (
        (150, 26, 1.35),
        (262, 30, 1.2),
        (318, 24, 1.0),
        (460, 30, 1.1),
        (800, 28, 1.25),
        (850, 40, 1.4),
        (930, 34, 1.2),
        (1010, 42, 1.3),
        (238, 46, 1.4),
        (90, 58, 1.5),
        (890, 58, 1.5),
        (764, 42, 1.2),
    )
):
    for part in trees[k % 3]:
        s.put("land", part, stand(column, far, -0.3), k * 1.3, size)


# --- Flowers as tall as masts, with bells and cups, and leaves to spring on.
def bloom(kind, seed):
    d, f = np.random.RandomState(seed), Shape()
    high = 7 + d.rand() * 4
    t = np.linspace(0, 1, 12)
    lean = d.randn(2) * 0.9
    line = np.stack([lean[0] * t * t, lean[1] * t * t, t * high], 1)
    f.tube(line, 0.22 * (1.15 - 0.4 * t), 0, 7)
    for k in range(4):
        a, z = k * 2.2, high * (0.12 + 0.17 * k)
        u, v = np.meshgrid(np.linspace(0, 1, 9), np.linspace(-1, 1, 5))
        long, w = 2.8 - 0.3 * k, 0.62 * np.sin(u * math.pi) ** 0.7
        x, y, q = u * long, v * w, z + np.sin(u * 2.2) * 1.2 - 0.25 * np.abs(v)
        f.sheet(
            np.dstack([x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), q]), 1
        )
    n = 9
    for ring_, (long, up) in enumerate(
        ((1.7, 0.35), (1.25, 0.95)) if kind == 0 else ((1.5, 1.25), (1.4, 1.4))
    ):
        for k in range(n):
            a = (k + ring_ * 0.5) / n * math.tau
            u, v = np.meshgrid(np.linspace(0, 1, 7), np.linspace(-1, 1, 4))
            r, w = (
                np.sin(u * 1.6) * long * math.cos(up) + 0.15,
                0.42 * np.sin((u * 0.9 + 0.1) * math.pi) ** 0.6,
            )
            x, y, q = r, v * w, high + u * long * math.sin(up)
            f.sheet(
                np.dstack(
                    [
                        x * math.cos(a) - y * math.sin(a) + lean[0],
                        x * math.sin(a) + y * math.cos(a) + lean[1],
                        q,
                    ]
                ),
                2 + ring_,
            )
    return f.ball((0.45, 0.45, 0.35), (*lean, high + 0.25), 4, 10)


stem, blade = s.look("stem", "5E8A2E", "8EB848", 1), s.look(
    "blade", "4E8A34", "9AC850", 0.8, glow=0.1
)
petals = [
    (
        s.look(f"p{k}", a, b, 0.9, glow=0.2, bump=0.1),
        s.look(f"q{k}", b, "FFF8E0", 0.9, glow=0.25, bump=0.1),
    )
    for k, (a, b) in enumerate(
        (("E0508A", "FFA8C8"), ("F0902A", "FFD070"), ("7A5AD0", "C0A8F8"), ("E84A3A", "FFA080"))
    )
]
blooms = [s.mesh(bloom(k % 2, k), (stem, blade, *petals[k % 4], gold)) for k in range(8)]
for k in range(5):
    middle, wide, low, more = (
        (190, 14, 17, 14),
        (330, 16, 18, 12),
        (720, 14, 17, 14),
        (960, 40, 18, 22),
        (460, 9, 18, 8),
    )[k % 5]
    s.put(
        "land",
        blooms[k % 8],
        stand(middle + dice.randn() * wide, low + dice.rand() * more, -0.2),
        dice.rand() * 6,
        0.6 + dice.rand() * 0.55,
    )

# --- The boar with golden bristles, that lights the night; cats before a cart.
boar = (
    Shape()
    .ball((1.7, 0.8, 1.0), (0, 0, 1.6))
    .ball((0.85, 0.7, 0.85), (1.3, 0, 1.75))
    .ball((0.65, 0.42, 0.45), (2.1, 0, 1.4))
    .lathe([(0.24, 0), (0.22, 0.25)], 9, (2.6, 0, 1.35), 0, True, 0, 1.57)
)
for x in (-1.0, 1.0):
    for y in (-0.4, 0.4):
        boar.tube([(x, y, 1.2), (x + 0.1, y, 0.5), (x, y, 0)], (0.32, 0.17, 0.15), 0, 7)
for y in (-0.36, 0.36):
    boar.lathe([(0.2, 0), (0.01, 0.5)], 5, (1.5, y, 2.4), 0).tube(
        [(2.4, y * 0.9, 1.2), (2.7, y * 1.3, 1.3), (2.75, y * 1.3, 1.65)], (0.09, 0.07, 0.01), 1, 5
    )
for k in range(46):
    x = -1.5 + k / 45 * 3.0
    boar.tube(
        [
            (x, dice.randn() * 0.1, 2.35 + 0.15 * math.sin(k)),
            (x - 0.25, dice.randn() * 0.14, 3.05 + dice.rand() * 0.25),
        ],
        (0.09, 0.01),
        0,
        4,
    )
s.put("land", s.mesh(boar, (gold, white)), stand(56, 14.5), facing(56, 0.2), 1.1)
s.lamp(stand(56, 12.5, 3), 260, (1, 0.8, 0.35), 0.6)
cat = (
    Shape()
    .ball((1.0, 0.45, 0.55), (0, 0, 1.15))
    .ball((0.42, 0.4, 0.4), (1.1, 0, 1.75))
    .ball((0.2, 0.2, 0.16), (1.45, 0, 1.65))
    .tube([(0.7, 0, 1.4), (1.0, 0, 1.6)], 0.36, 0, 7)
)
for x in (-0.65, 0.65):
    for y in (-0.24, 0.24):
        cat.tube([(x, y, 1.0), (x + 0.1, y, 0)], (0.2, 0.13), 0, 6)
for y in (-0.22, 0.22):
    cat.lathe([(0.13, 0), (0.01, 0.4)], 4, (1.1, y, 2.05))
cat.tube(
    [(-0.9, 0, 1.3), (-1.5, 0, 1.4), (-1.8, 0, 2.0), (-1.6, 0, 2.6)], (0.18, 0.2, 0.2, 0.08), 0, 7
)
cat = s.mesh(cat, s.look("fur", "8E98A8", "D8DEE8", 2.5))
cart = (
    Shape()
    .box((2.6, 1.7, 0.3), (0, 0, 0.8))
    .box((0.2, 1.8, 1.4), (-1.2, 0, 0.9), 1)
    .tube([(1.2, 0, 0.9), (4.6, 0, 1.2)], 0.08, 0, 5)
)
for side in (-0.85, 0.85):
    cart.box((2.6, 0.15, 0.9), (0, side, 0.9), 1)
    a = np.linspace(0, math.tau, 30)
    cart.tube(
        np.stack([np.cos(a) * 0.85, 0 * a + side * 1.25, np.sin(a) * 0.85 + 0.85], 1), 0.1, 1, 6
    )
    for k in range(4):
        b = k / 4 * math.pi
        cart.tube(
            [
                (-math.cos(b) * 0.8, side * 1.25, 0.85 - math.sin(b) * 0.8),
                (math.cos(b) * 0.8, side * 1.25, 0.85 + math.sin(b) * 0.8),
            ],
            0.05,
            1,
            4,
        )
spot, turn = stand(864, 17), facing(864, 0.25)
s.put("land", s.mesh(cart, (wood, gold)), spot, turn, 1.15)
for y in (-0.7, 0.7):
    s.put("land", cat, spot + rotation(turn) @ (4.4, y, 0), turn, 1.05)
s.melt(
    s.put(
        "land",
        s.mesh(person(3.4, 0, 0, arm=0.4), s.look("gown", "E8E0F0", "FFFFFF", 1)),
        spot + rotation(turn) @ (0, 0, 1.2),
        turn,
        0.95,
    ),
    0.08,
    2,
)

# --- Noatun: white halls on piles, ships, swans.
hall = s.mesh(
    longhouse(14, 6),
    (white, s.look("shingle", "3E8A9A", "8AD0D0", 1.6, bump=0.8), gold, dark, light),
)
for column, far, turn, size in (
    (500, 40, 0.5, 1.1),
    (522, 58, 0.2, 1.2),
    (712, 48, -0.4, 1.1),
    (694, 66, -0.2, 1.2),
    (536, 84, 0.1, 1.2),
):
    s.put("land", hall, at(column, far, -EYE + 1.6), facing(column, turn), size)
    deck = Shape().box((22, 11, 0.5), (0, 0, 1.4), 0)
    for x in np.linspace(-10, 10, 7):
        for y in (-5, 5):
            deck.tube([(x, y, -5), (x, y, 2.6)], 0.25, 0, 6)
    s.put("land", s.mesh(deck, wood), at(column, far, -EYE), facing(column, turn), size)
looks = (
    white,
    s.look("sail", "FFF4D8", "FFFFFF", 1),
    s.look("stripe", "E8A83A", "FFD070", 1),
    gold,
)
ship = s.mesh(dragon_ship(), looks)
for column, far, turn, size in (
    (586, 38, 0.3, 1.0),
    (648, 60, 2.8, 1.05),
    (610, 105, 0.3, 1.1),
    (560, 150, 0.1, 1.1),
):
    s.put("land", ship, at(column, far, -EYE - 0.1), facing(column, turn), size)
swan = (
    Shape()
    .ball((0.85, 0.42, 0.4), (0, 0, 0.35))
    .ball((0.6, 0.18, 0.34), (-0.3, 0.32, 0.62))
    .ball((0.6, 0.18, 0.34), (-0.3, -0.32, 0.62))
    .tube(
        [(0.7, 0, 0.45), (1.0, 0, 0.9), (0.85, 0, 1.4), (1.0, 0, 1.7), (1.2, 0, 1.62)],
        (0.2, 0.14, 0.11, 0.13, 0.08),
        0,
        7,
    )
)
swan.lathe([(0.08, 0), (0.01, 0.34)], 5, (1.22, 0, 1.6), 1, True, 0, 1.8)
swan = s.mesh(swan, (white, s.look("bill", "E8762A")))
for k in range(17):
    s.put(
        "land", swan, at(600 + dice.randn() * 45, 25 + dice.rand() * 16, -EYE), dice.rand() * 6, 1.1
    )
beacon = (
    Shape()
    .lathe([(2.4, 0), (1.5, 11), (2.0, 11.4), (2.0, 12)], 16, look=0)
    .lathe([(1.0, 12), (1.0, 14)], 12, look=1)
    .lathe([(1.7, 14), (0.05, 16.5)], 12, look=2)
)
s.put("land", s.mesh(beacon, (white, light, gold)), at(664, 34, -EYE - 1), 0)

# --- Sheaves of barley, hives, a maypole with ribbons, deer.
corn, tint = grass(
    [(x, y, 0) for x in np.linspace(-3, 3, 24) for y in np.linspace(-1.5, 1.5, 10)],
    1.3,
    6,
    [rgb(c) for c in ("E0A82E", "F8D868", "C8902A")],
    0.06,
    4,
)
corn = s.mesh(corn, leaf, tint)
for k in range(220):
    column, far = 30 + (dice.rand() - 0.5) * 165, 19 + dice.rand() ** 1.3 * 44
    s.put("land", corn, stand(column, far, -0.1), facing(column, dice.randn() * 0.2), 1.0)
sheaf = Shape().lathe(
    [(0.75, 0), (0.32, 0.85), (0.4, 1.05), (0.95, 1.85), (0.3, 2.0)], 14, smooth=False
)
sheaf = s.mesh(sheaf, s.look("straw", "C8902E", "FFE080", 3, stretch=(3, 3, 0.4), bump=1))
for column, far in ((100, 16), (112, 18), (124, 15.5), (1000, 16), (1012, 18), (980, 17.5)):
    s.put("land", sheaf, stand(column, far, -0.05), column, 1.1)
hive = (
    Shape()
    .lathe([(0.7, 0), (0.75, 0.3), (0.7, 0.8), (0.45, 1.2), (0.05, 1.4)], 14, (0, 0, 0.8), 0)
    .box((1.5, 1.2, 0.8), look=1)
    .ball((0.13, 0.1, 0.13), (0, -0.7, 1.05), 2, 8)
)
hive = s.mesh(hive, (s.look("straw", ""), wood, dark))
for column, far in ((292, 15.5), (304, 16.5), (281, 17)):
    s.put("land", hive, stand(column, far), facing(column))
pole = Shape().tube([(0, 0, 0), (0, 0, 8.6)], 0.14, 0, 7)
a = np.linspace(0, math.tau, 30)
pole.tube(np.stack([np.cos(a) * 1.0, np.sin(a) * 1.0, 0 * a + 7.4], 1), 0.22, 1, 7)
for k in range(10):
    b = k / 10 * math.tau
    q = np.linspace(0, 1, 10)
    pole.tube(
        np.stack(
            [
                np.cos(b + q * 0.5) * q * 3.6,
                np.sin(b + q * 0.5) * q * 3.6,
                8.3 - q * 5.6 - np.sin(q * math.pi) * 0.7,
            ],
            1,
        ),
        0.05,
        2 + k % 4,
        4,
    )
s.put("land", s.mesh(pole, (white, blade, *(p[0] for p in petals))), stand(1048, 17), 0)
folk = []
for k in range(4):
    m = (
        Shape()
        .lathe([(0.36, 0), (0.22, 0.95), (0.26, 1.35), (0.1, 1.5)], 10)
        .ball((0.15, 0.15, 0.18), (0, 0, 1.66), 1, 8)
        .ball((0.18, 0.18, 0.17), (0, 0.04, 1.73), 2, 8)
        .tube([(-0.26, 0, 1.3), (-0.55, 0, 1.6)], 0.07, 1, 5)
        .tube([(0.26, 0, 1.3), (0.55, 0, 1.6)], 0.07, 1, 5)
    )
    folk.append(
        s.mesh(
            m,
            (
                (white, petals[1][0], petals[2][0], blade)[k],
                s.look("skin", "D8A888", "F0C8A8"),
                gold,
            ),
        )
    )
for k in range(9):
    b = k / 9 * math.tau
    s.put("land", folk[k % 4], stand(1048, 17) + (math.cos(b) * 3.8, math.sin(b) * 3.8, 0), b, 1.15)
deer = (
    Shape()
    .ball((0.95, 0.4, 0.45), (0, 0, 1.55))
    .tube([(0.75, 0, 1.7), (1.15, 0, 2.3), (1.25, 0, 2.7)], (0.32, 0.2, 0.17), 0, 7)
    .ball((0.36, 0.16, 0.17), (1.45, 0, 2.75))
)
for x in (-0.7, 0.7):
    for y in (-0.2, 0.2):
        deer.tube([(x, y, 1.4), (x + 0.05, y, 0.7), (x, y, 0)], (0.17, 0.08, 0.07), 0, 6)
for y in (-1, 1):
    deer.tube(
        [(1.2, y * 0.1, 2.9), (1.0, y * 0.5, 3.4), (1.2, y * 0.7, 4.0)], (0.06, 0.05, 0.02), 1, 5
    ).tube([(1.0, y * 0.5, 3.4), (1.35, y * 0.55, 3.8)], 0.035, 1, 4)
deer = s.mesh(deer, (s.look("hide", "A8662E", "D89A58", 2), white))
for column, far, turn in ((226, 21, 0.2), (246, 23, 2.9), (776, 21, 0.4), (906, 25, 2.8)):
    s.put("land", deer, stand(column, far), facing(column, turn), 1.2)
grove = [
    s.mesh(conifer(9, 90 + k), (s.look("fir", "4E7A2E", "8EA83A", 0.6, bump=0), wood))
    for k in range(3)
]
for k in range(170):
    column, far = dice.rand() * ROUND, 70 * (6 ** dice.rand())
    x, y, _ = at(column, far)
    if (
        noise(x / 60, y / 60, 40) < 0.12
        or off(column, 610) < 170
        or off(column, 30) < 80
        and far < 90
    ):
        continue
    for part in trees[k % 3]:
        s.put("land", part, stand(column, far, -0.4), dice.rand() * 6, 0.7 + dice.rand() * 0.6)

# --- Close by: red mushrooms, golden irises, broad leaves, a basket of apples.
here = SimpleNamespace(s=s)
s.sparse = False
mush = (
    Shape()
    .lathe([(0.12, 0), (0.09, 0.5)], 9, look=0)
    .lathe([(0.42, 0.45), (0.36, 0.62), (0.05, 0.8)], 14, look=1)
)
for k in range(9):
    mush.ball(
        0.05,
        (
            math.cos(k * 2.4) * 0.28 * (k / 9) ** 0.5,
            math.sin(k * 2.4) * 0.28 * (k / 9) ** 0.5,
            0.78 - k * 0.016,
        ),
        0,
        5,
    )
mush = s.mesh(mush, (white, s.look("cap", "D8382A", "F0604A")))
green, lime = s.look("broad", "4E7E2A", "9AB848", 1), s.look("lime", "8EA83A", "D0D070", 1)
basket = Shape().lathe([(0.45, 0), (0.62, 0.3), (0.6, 0.55)], 14, look=0)
basket.tube([(math.cos(a) * 0.6, 0, 0.5 + math.sin(a) * 0.75) for a in np.linspace(0, math.pi, 12)], 0.05, 0, 6)
for k in range(16):
    basket.ball(0.17, (math.cos(k * 2.4) * 0.42 * (k / 16) ** 0.5, math.sin(k * 2.4) * 0.42 * (k / 16) ** 0.5, 0.74 - k * 0.012), 1, 8)
basket = s.mesh(basket, (wood, gold))
leaves = s.mesh(broadleaf(3, 7, 1.5, 0.36), (green, lime))
flags = [s.mesh(iris(5 + k, 5, 1.5), (green, s.look(f"flag{c}", c, glow=0.25), gold)) for k, c in enumerate(("F0B030", "E87A9A"))]
ferny = s.mesh(fern(6, 9, 1.6), (lime, green))
front(here, (mush, flags[0], leaves, basket, flags[1], mush, ferny, flags[0], mush, leaves), uneven(24, 14), 12, 1.05)

puff = s.look("puff", "FFF0D0", "FFD8A0", grain=0.15, rough=1, bump=0, glow=0.28, fog=False)
clouds(
    s,
    "sky",
    puff,
    (
        (70, 150, 140, 0.5),
        (330, 60, 150, 0.5),
        (440, 200, 130, 0.3),
        (600, 110, 170, 0.6),
        (780, 190, 140, 0.4),
        (900, 60, 140, 0.5),
        (1010, 200, 120, 0.3),
        (520, -70, 150, 0.5),
        (120, -90, 140, 0.5),
        (820, -90, 150, 0.4),
        (690, 226, 90, 0.2),
    ),
    71,
)
bark = s.look("bark", "7A6040", "D8B880", 0.16, stretch=(1, 1, 0.22), bump=1.2)
whole_tree(s, "sky", bark, ("8A7A2E", "C8A83C", "F4D46A", "FFF2B0"), 300, 82, 98)
eve = heaven(
    (
        (-160, "3E7AA8"),
        (0, "6EAEC0"),
        (150, "B8D4B8"),
        (250, "F8E0A0"),
        (300, "FFD080"),
        (480, "FFD080"),
    ),
    ((310, 236, 100, "FFFAD8", 0.9), (310, 236, 300, "FFD890", 0.35)),
)
s.puffy = True
s.render(
    ("sky", "far", "land", "near"),
    after=lambda name, image, mask: (
        over(*haze(image, mask, "F0DCA8", 90, 270, 0.55, 0.05), eve)
        if name == "sky"
        else haze(image, mask, "FBE2A8", 200, 306, 0.55, 0.1)
        if name == "far"
        else (image, mask)
    ),
    style=dabs(6, 5, 26),
    color=1.15,
    thin=("land", "near"),
)
