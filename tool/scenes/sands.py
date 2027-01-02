"""Egypt on the Nile, after the owner's picture: the pyramids of Giza and the
pylon of a temple across the river; the Sphinx with its nose gone and the stela
between its paws; the stepped pyramid of Djoser; the temple of Abu Simbel in
its cliff; the two colossi of Memnon, and an oasis among the dunes."""

from kit import *
from parts import *

s = Scene(
    "sands",
    (640, 0.7, 3.4, (1, 0.86, 0.62), 0.03),
    (2600, "F2D4A0", "9CB8C0"),
    300,
    (0.5, 0.58, 0.72),
    0.9,
)
s.fill(100, 0.5, 1.3)
dice = np.random.RandomState(8)
EYE = 16

brick = s.look("brick", "B88A50", "E0B878", 0.05, bricks=(9, 4), bump=0.3)
lime = s.look("lime", "C89E64", "ECCB92", 0.15, bump=0.15)
shade = s.look("shade", "6E4628", "8A5C36", 0.3, bump=0)
ochre = s.look("ochre", "8E5A30", "B07840", 0.1, bump=0.2)
stone = s.look("stone", "B08048", "DCB074", 0.12, bump=0.35)
red = s.look("red", "B03C28", "CC5A38", 0.5, bump=0)
blue = s.look("blue", "22628C", "3A86B0", 0.5, bump=0)
gold = s.look("gold", "E0A434", "FFDC78", 0.4, bump=0, rough=0.4)
wood = s.look("wood", "6E4A2C", "94683C", 0.8, bump=0.3)
frond = s.look("frond", "2E6430", "6C9C3C", 0.7, bump=0.1)
reed = s.look("reed", "D8D8D8", "FFFFFF", 0.4, tinted=True, bump=0)
dune = s.look("dune", "E8E8E8", "FFFFFF", 0.03, tinted=True, bump=0.06)
water = s.look("water", "2C7086", "3E8A98", 0.05, rough=0.25, bump=0, stretch=(1, 1, 1))
LOOKS = [lime, shade, red, blue, gold, stone]


def around(x, y):
    return np.arctan2(x, y) % math.tau / math.tau * ROUND, np.hypot(x, y)


def off(column, middle):
    return (column - middle + ROUND / 2) % ROUND - ROUND / 2


# --- The river passes before the pyramids and goes away on both sides.
def river(column, far):
    """1 in the water, 0 on the land."""
    away = np.abs(off(column, 125)) / 190
    low = 46 + away**2 * 34
    high = 118 + away**2 * 60
    ends = smooth(np.abs(off(column, 125)), 236, 205)
    return smooth(far, low - 3, low + 3) * smooth(far, high + 4, high - 4) * ends


def oasis(column, far):
    return smooth(np.hypot(off(column, 962) * 1.0, (far - 105) * 1.4), 40, 32)


def ground(x, y):
    column, far = around(x, y)
    # Dunes: a gentle slope to windward and a steep one to lee.
    wave = (x * 0.8 + y * 0.6) / 120 + noise(x / 170, y / 170, 5) * 0.9
    saw = wave - np.floor(wave)
    crest = np.where(saw < 0.72, saw / 0.72, (1 - saw) / 0.28)
    crest = crest * crest * (3 - 2 * crest)
    behind = smooth(np.abs(off(column, 125)), 150, 260)
    size = smooth(far, 60, 260) * (0.18 + behind * 0.9) * (0.6 + 0.4 * noise(x / 300, y / 300, 9))
    flat = np.zeros_like(far)
    for middle, away, wide in SPOTS:
        spot = at(middle, away)
        flat = np.maximum(flat, smooth(np.hypot(x - spot[0], y - spot[1]), wide * 1.5, wide * 0.95))
    z = -EYE + crest * size * 26 * (1 - flat) + rough(x / 60, y / 60, 3, 3) * 0.5
    wet = np.maximum(river(column, far), oasis(column, far))
    return z * (1 - wet) + (-EYE - 5) * wet


SPOTS = (
    (125, 240, 180),
    (408, 122, 50),
    (536, 270, 110),
    (676, 210, 120),
    (836, 118, 45),
    (962, 105, 50),
)


def sand(x, y, z, slope):
    column, far = around(x, y)
    lit = smooth(noise(x / 40, y / 40, 6), -0.6, 0.6)[..., None]
    color = rgb("D89C54") * (1 - lit) + rgb("E8B468") * lit
    wet = np.maximum(river(column, far), oasis(column, far))
    near = smooth(wet, 0, 0.12)
    # Fields and grass along the water.
    band = np.abs(off(column, 125)) / 190
    bank = np.maximum(
        smooth(far, 160 + band**2 * 70, 128 + band**2 * 60)
        * smooth(np.abs(off(column, 125)), 250, 215)
        * (far > 60),
        smooth(np.hypot(off(column, 962), (far - 105) * 1.2), 58, 44),
    )
    bank = bank * smooth(noise(x / 9, y / 9, 13), -0.7, -0.2)
    lush = smooth(noise(x / 14, y / 14, 12), -0.4, 0.4)[..., None]
    lush = rgb("5E7E30") * (1 - lush) + rgb("86A044") * lush
    share = np.maximum(bank, near)[..., None]
    return color * (1 - share) + lush * share


s.land("land", ground, sand, dune, 26, 900, 420, 1620)
s.put("land", s.mesh(Shape().lathe([(300, -0.4), (300, 0)], 160), water), (0, 0, -EYE - 1.6))


def stand(column, far, up=0.0):
    x, y, _ = at(column, far)
    return np.array((x, y, float(ground(np.array(x), np.array(y))) + up))


# --- Pyramids. Khafre keeps the last of its casing on the top.
def pyramid(layer, column, far, half, high, turn, cap=0.0):
    shape = Shape()
    steps = 34
    for k in range(steps):
        a = 1 - k / steps
        look = 1 if k / steps > 1 - cap else 0
        shape.box(
            (half * 2 * a, half * 2 * a, high / steps), (0, 0, high * k / steps), look, top=0.985
        )
    spot = at(column, far, -EYE)
    s.put(layer, s.mesh(shape, [brick, lime]), spot, facing(column, turn))


pyramid("far", 40, 640, 330, 410, 0.55)
pyramid("far", 232, 800, 320, 400, 0.5, 0.2)
pyramid("far", 322, 900, 150, 190, 0.45)
pyramid("far", 770, 1500, 330, 390, 0.5)
pyramid("far", 1000, 1300, 190, 230, 0.4)

# --- The temple by the water: a pylon with its flags, a hall, two obelisks.
C, D = 118, 172
pylon = Shape()
for x in (-1, 1):
    pylon.box((40, 13, 42), (x * 29, 0, 0), 0, top=0.86)
    pylon.box((37.5, 14, 2.4), (x * 29, 0, 42), 0)
    pylon.box((39, 15.4, 1.6), (x * 29, 0, 44.4), 0)
    for k in range(2):
        pylon.box((1.2, 1.2, 58), (x * (19 + k * 19), -8.4, 0), 5)
        pylon.box((6, 0.3, 4), (x * (19 + k * 19) + 3.2, -8.4, 53), 2 if k else 3)
    # The king before the gods, twice over, in sunk relief.
    pylon.box((4, 1, 17), (x * 24, -7.1, 14), 1, top=0.6)
    pylon.ball((2, 0.8, 2.4), (x * 24, -6.6, 33), 1, 8)
    pylon.box((3, 1, 12), (x * 33, -7.1, 14), 1, top=0.6)
    pylon.ball((1.6, 0.8, 1.9), (x * 33, -6.7, 28), 1, 8)
pylon.box((20, 11, 28), (0, 0, 0), 0)
pylon.box((22, 13, 2.4), (0, 0, 28), 0)
pylon.box((10, 12, 20), (0, -1.4, 0), 1)
pylon.box((12, 0.8, 2.6), (0, -7.2, 21.5), 4)
s.put("land", s.mesh(pylon, LOOKS), stand(C, D, -0.3), facing(C))
for x in (-13, 13):
    needle = Shape().box((5.4, 5.4, 2.4))
    needle.box((3.6, 3.6, 38), (0, 0, 2.4), 0, top=0.7)
    needle.box((2.5, 2.5, 3.4), (0, 0, 40.4), 1, top=0.03)
    s.put("land", s.mesh(needle, [stone, gold]), beside(C, D, x, 26, -EYE), facing(C))
hall = Shape()
for k in range(3):
    hall.box((56, 26, 1.4), (0, 0, k * 1.2), 0, top=0.99)
hall.box((50, 20, 15), (0, 2, 3.6), 1)
for k in range(7):
    post = [(1.7, 3.6), (1.9, 6), (1.6, 14), (2.7, 17), (2.7, 18)]
    hall.lathe(post, 10, (-21 + k * 7, -9.6, 0), 0 if k % 2 else 0)
hall.box((54, 25, 3), (0, 0, 18), 0)
hall.box((55, 26, 1.2), (0, 0, 21), 3)
s.put("land", s.mesh(hall, LOOKS), stand(222, 190, -0.3), facing(222))

# --- The town: a few plain houses with room between them.
for column, far, wide, high in ((14, 178, 16, 11), (1052, 190, 15, 15), (290, 186, 17, 13)):
    house = Shape().box((wide, 13, high), top=0.95)
    house.box((wide * 0.97, 12.6, 1.4), (0, 0, high), 5)
    house.box((3.2, 1, high * 0.5), (wide * 0.1, -6.4, 0), 1)
    for x in (-0.3, 0.32):
        house.box((1.7, 1, 1.9), (wide * x, -6.2, high * 0.6), 1)
    s.put("land", s.mesh(house, LOOKS), stand(column, far, -0.2), facing(column))


def palm(layer, column, far, high, seed, z=None):
    rand = np.random.RandomState(seed)
    t = np.linspace(0, 1, 9)
    lean = (rand.rand(2) - 0.5) * high * 0.3
    path = np.stack([lean[0] * t**2, lean[1] * t**2, high * t], 1)
    shape = Shape().tube(path, high * (0.036 - 0.012 * t), 1, 7)
    for k in range(9):
        way = k / 9 * math.tau + rand.rand() * 0.4
        q = np.linspace(0, 1, 8)
        reach = high * (0.42 + 0.1 * rand.rand())
        mid = np.stack(
            [
                path[-1][0] + np.cos(way) * q * reach,
                path[-1][1] + np.sin(way) * q * reach,
                high + reach * (0.5 * q - 0.95 * q**2),
            ],
            1,
        )
        side = np.array((-math.sin(way), math.cos(way), 0)) * high
        wide = (0.075 * np.sin(np.clip(q * 0.9 + 0.12, 0, 1) * math.pi))[:, None]
        drop = np.array((0, 0, -high * 0.05)) * (wide > 0)
        shape.sheet(np.stack([mid - side * wide + drop, mid, mid + side * wide + drop]), 0)
    for k in range(3):
        shape.ball(
            high * 0.035,
            (path[-1][0] + (k - 1) * high * 0.05, path[-1][1] - 0.2, high * 0.95),
            1,
            6,
        )
    spot = stand(column, far, -0.3) if z is None else at(column, far, z)
    s.put(layer, s.mesh(shape, [frond, wood]), spot)


for k, (column, far, high) in enumerate(
    ((38, 150, 24), (48, 156, 17), (176, 152, 23))
    + ((262, 160, 22), (271, 166, 15), (1030, 168, 21))
):
    palm("land", column, far, high, k)

def pharaoh(shape, k, place, nose=True):
    """A king's head in its striped cloth, facing -y. Looks: face, cloth,
    stripe, dark, white of the eye."""
    px, py, pz = place

    def put(r, where, look, sides=10):
        x, y, z = where
        shape.ball(tuple(k * v for v in r), (px + x * k, py + y * k, pz + z * k), look, sides)

    for j in range(15):
        z = j * 0.33
        for x, wide in ((-2.25, 1.5), (2.25, 1.5)) if z < 1.3 else ((0, 6.1 - 0.35 * z if z < 3.4 else 4.9 - (z - 3.4) ** 2 * 1.5),):
            shape.box((wide * k, 2.4 * k, 0.33 * k), (px + x * k, py + 0.5 * k, pz + z * k), 1 + j % 2)
    put((1.6, 1.7, 2.05), (0, -0.7, 2.3), 0, 20)
    for x in (-0.68, 0.68):
        put((0.46, 0.2, 0.25), (x, -2.14, 2.62), 4)
        put((0.2, 0.2, 0.24), (x, -2.24, 2.62), 3)
        put((0.62, 0.2, 0.12), (x * 1.05, -2.1, 3.1), 3)
        put((0.5, 0.18, 0.07), (x * 1.15, -2.14, 2.36), 3)
    if nose:
        put((0.24, 0.42, 0.55), (0, -2.35, 2.1), 0)
    put((0.58, 0.22, 0.13), (0, -2.12, 1.28), 3)
    return shape


# --- The Sphinx: a lion's body, the king's cloth, no nose, the stela.
C, D = 408, 122
sphinx = Shape()
sphinx.ball((17, 34, 13), (0, 18, 12), 0, 20)
sphinx.ball((14, 14, 15), (0, -10, 15), 0, 18)
sphinx.ball((13, 15, 14), (0, 44, 11), 0, 16)
for x in (-1, 1):
    sphinx.tube([(x * 10, -6, 4), (x * 10, -26, 3.4), (x * 10, -42, 3.4)], (4.6, 4, 4.4), 0, 12)
    sphinx.ball((5, 5, 4), (x * 10, -43, 3.6), 0, 12)
body = s.put("land", s.mesh(sphinx, stone), stand(C, D, -1), facing(C, 0.24), 1.4)
s.melt(body, 0.9, 6)
head = pharaoh(Shape().lathe([(7, 20), (7.4, 30), (6.4, 34)], 16, look=0), 4.6, (0, -9, 21), nose=False)
head.box((6, 1.6, 10), (0, -28, 1), 1)
head.box((4.4, 0.5, 7), (0, -29, 2.2), 2)
s.put("land", s.mesh(head, [stone, lime, ochre, shade, lime]), stand(C, D, -1), facing(C, 0.24), 1.4)

# --- Djoser's pyramid, the first of all, and its wall.
C, D = 536, 270
step = Shape()
for k in range(6):
    a = 1 - k * 0.148
    step.box((150 * a, 130 * a, 15.4), (0, 0, k * 15), 0, top=0.965)
step.box((230, 5, 13), (0, -84, 0), 1)
for k in range(12):
    step.box((5, 2, 13), (-105 + k * 19, -87, 0), 1)
step.box((8, 1, 9), (28, -88.4, 0), 2)
s.put("land", s.mesh(step, [brick, lime, shade]), at(C, D, -EYE), facing(C, 0.12))

# --- Abu Simbel: four seated kings in the face of a cliff.
C, D = 676, 225
face = Shape()
face.sheet(
    np.array(
        [
            [
                (
                    x,
                    20 * (1 - (abs(x) / 118) ** 2) * -0
                    + 34 * z**1.3
                    + 14 * (abs(x) / 118) ** 2
                    + rough(np.array(x / 18.0), np.array(z * 5), 4) * 5,
                    z * (112 - 60 * (abs(x) / 118) ** 2.4)
                    + rough(np.array(x / 20.0), np.array(3.0), 7) * 6 * z,
                )
                for x in np.linspace(-118, 118, 80)
            ]
            for z in np.linspace(0, 1, 24)
        ],
        float,
    ),
    0,
)
# The hill behind the face goes down to the sand again.
face.sheet(
    np.array(
        [
            [
                (
                    x,
                    34 + 14 * (abs(x) / 118) ** 2 + t * 90,
                    (
                        112
                        - 60 * (abs(x) / 118) ** 2.4
                        + float(rough(np.array(x / 20.0), np.array(3.0), 7)) * 6
                    )
                    * (1 - t)
                    - 4 * t,
                )
                for x in np.linspace(-118, 118, 40)
            ]
            for t in np.linspace(0, 1, 6)
        ],
        float,
    ),
    0,
)
s.put("land", s.mesh(face, stone), at(C, D, -EYE), facing(C))
front = Shape()
front.box((124, 10, 72), (0, 2, 0), 0, top=0.92)
front.box((118, 12, 4), (0, 0.5, 72), 2)
for k in range(15):
    front.box((3.2, 2, 5), (-52 + k * 7.4, -4, 76), 2, top=0.7)
front.box((11, 2, 26), (0, -3.6, 0), 1)
front.box((7, 1.4, 12), (0, -3, 34), 1)
s.put("land", s.mesh(front, [ochre, shade, lime]), beside(C, D, 0, 8, -EYE), facing(C))


def king(size, cloth=True):
    """Seated, with his hands on his knees."""
    k = Shape()
    k.box((15, 12, 17), (0, 3, 0))
    k.ball((7.4, 5, 10), (0, 2, 27), 0, 14)
    k.ball((9.6, 4.6, 3.6), (0, 2, 34), 0, 14)
    for x in (-1, 1):
        k.tube([(3.8 * x, 0, 18.4), (3.8 * x, -10, 18.4)], (3.8, 3.4), 0, 10)
        k.tube([(3.8 * x, -10.4, 18), (3.8 * x, -10.4, 0)], (3.2, 2.7), 0, 10)
        k.ball((2.8, 5, 1.8), (3.8 * x, -12, 1.4), 0, 10)
        k.tube([(9 * x, 2, 34), (9.4 * x, 0, 25), (5 * x, -8, 21.6)], (2.2, 2, 1.7), 0, 9)
    k.ball((4.2, 4.2, 5.4), (0, 0.4, 43), 0, 14)
    k.lathe([(3.6, 36), (3.4, 40)], 10, (0, 1, 0))
    if cloth:
        k.slab([(-8, 35), (8, 35), (6.8, 45), (4.4, 49), (-4.4, 49), (-6.8, 45)], 5, (0, 2.4, 0))
        k.lathe([(3.6, 48), (4.4, 54), (2.6, 60), (0.4, 62)], 12, (0, 1.6, 0))
        k.box((1.4, 1.4, 6), (0, -3.6, 34.6))
    return k


seat = s.mesh(Shape().box((16, 13, 18), (0, 4, 0)).box((9, 4, 37), (0, 7, 0)), ochre)
lord = s.mesh(king(1), lime)
for x in (-46, -21, 21, 46):
    s.put("land", seat, beside(C, D, x, 14, -EYE - 0.5), facing(C), 1.08)
    s.melt(s.put("land", lord, beside(C, D, x, 16, -EYE - 0.5), facing(C), 1.08), 0.75, 2)

# --- The colossi of Memnon, worn by three thousand years.
C, D = 836, 118
worn = s.mesh(king(1, False), lime)
for x, size in ((-22, 0.98), (22, 1.02)):
    base = Shape().box((21, 27, 7), (0, 0, 0))
    s.put("land", s.mesh(base, stone), beside(C, D, x, 0, -EYE - 1), facing(C, 0.1))
    s.put("land", seat, beside(C, D, x, -1, -EYE + 5), facing(C, 0.1), size)
    s.melt(s.put("land", worn, beside(C, D, x, 0, -EYE + 5), facing(C, 0.1), size), 1.0, 7)

# --- The oasis: palms round the water and a tent.
for k, (column, far, high) in enumerate(
    (
        (916, 116, 18),
        (925, 130, 13),
        (946, 158, 20),
        (985, 152, 17),
        (1000, 130, 21),
        (1010, 112, 14),
    )
):
    palm("land", column, far, high, 40 + k)
tent = Shape()
tent.lathe([(8, 0), (7.4, 3.6), (0.4, 9.4)], 8, look=2, smooth=False)
tent.lathe([(0.3, 8), (0.3, 11.6)], 6, look=5)
tent.slab([(-1.8, 0), (1.8, 0), (0, 5.4)], 1, (0, -7.4, 0), 1)
s.put("land", s.mesh(tent, LOOKS), stand(892, 128, -0.2), facing(892))


# --- The near bank: reeds in clumps, a jar or two, two tall palms.
def bank(x, y):
    column, far = around(x, y)
    return -11.5 + rough(x / 7, y / 7, 21, 3) * 0.5 - smooth(far, 21, 30) * 9


s.land("near", bank, lambda x, y, z, slope: sand(x, y, z, slope), dune, 6, 32, 90, 1080)
spots = []
for column, far, count, spread in (
    (22, 21, 90, 13),
    (158, 21.5, 70, 10),
    (262, 21, 110, 15),
    (470, 21, 50, 9),
    (930, 21, 110, 18),
):
    for _ in range(count):
        c, f = column + dice.randn() * spread * 0.6, far + dice.randn() * 0.7
        x, y, _ = at(c, f)
        spots.append((x, y, float(bank(np.array(x), np.array(y))) - 0.1))
blades, tint = grass(
    spots[::3], 3.4, 3, [rgb(c) for c in ("2E5C28", "4C7C30", "7A9C3E", "A4B454")], 0.16, 3
)
s.put("near", s.mesh(blades, reed, tint))
for column, far, size in ((84, 17, 1.0), (92, 17.5, 0.75), (590, 17, 1.1), (742, 18, 0.9)):
    jar = Shape().lathe([(0.35, 0), (0.95, 0.9), (0.9, 1.6), (0.4, 2.2), (0.55, 2.5)], 14, look=0)
    jar.lathe([(0.97, 1.05), (0.96, 1.3)], 14, look=1)
    x, y, _ = at(column, far)
    s.put(
        "near",
        s.mesh(jar, [red, lime]),
        (x, y, float(bank(np.array(x), np.array(y))) - 0.1),
        0,
        size,
    )



# --- What stands close by, in the shade: a ruined porch, palms, a boat drawn
# up on the sand, the head of a king.
def level(column, far, up=0.0):
    x, y, _ = at(column, far)
    return np.array((x, y, float(bank(np.array(x), np.array(y))) + up))


shady = s.look("shady", "7A4424", "B87440", 0.7, bump=0.4)
lotus = []
for high, whole in ((10.5, True), (9.6, True), (5.2, False), (2.6, False)):
    c = Shape().lathe([(1.5, 0), (1.5, 0.5), (1.0, 0.6), (1.16, 1.6), (0.98, high * 0.8)], 16, look=0)
    for z in (0.7, 0.74, 0.78):
        c.lathe([(1.06, high * z), (1.06, high * z + 0.16)], 16, look=1)
    if whole:
        c.lathe([(0.98, high * 0.8), (1.15, high * 0.86), (1.9, high)], 16, look=2)
        c.box((2.0, 2.0, 0.7), (0, 0, high), 0)
    else:
        c.join(boulder((0.9, 0.9, 0.5), 3), (0.1, 0, high * 0.8))
    lotus.append(s.mesh(c, (shady, red, s.look("bud", "3E6A54", "88A070", 0.6))))
for column, far, k in ((462, 18, 0), (497, 18.6, 1), (532, 18, 2), (566, 17, 3), (800, 17.5, 3)):
    s.put("near", lotus[k], level(column, far, -0.2), facing(column, 0.3))
s.put("near", s.mesh(Shape().box((6.6, 2.2, 1.3)), shady), level(479, 18.3, 11.0), facing(479, 0.1))
for column, far, high, seed in ((322, 19, 13, 3), (338, 20, 9, 7), (748, 18, 12, 5), (1012, 19, 14, 9), (1030, 20, 9.5, 2)):
    palm("near", column, far, high, seed, level(column, far)[2] - 0.3)
boat = Shape()
hull = []
for t in np.linspace(-1, 1, 21):
    beam, rim = 1.3 * (1 - abs(t) ** 2.4) + 0.06, 1.0 + 2.3 * abs(t) ** 3.4
    hull.append([(t * 5.6, beam * math.sin(a), rim - (rim * 0.9 - 1.6 * abs(t) ** 3) * math.cos(a)) for a in np.linspace(-1.57, 1.57, 9)])
boat.sheet(np.array(hull), 0)
for x in (-3.4, -1.7, 0, 1.7, 3.4):
    boat.box((0.28, 2.3, 0.3), (x, 0, 0.9 + 2.3 * abs(x / 5.6) ** 3.4), 1)
boat.tube([(-1, -1.3, 1.1), (4.6, -2.2, 0.1)], 0.08, 2, 6)
s.put("near", s.mesh(boat, (s.look("bundle", "9A7A34", "D8BC62", 2, stretch=(0.3, 3, 3), bump=0.6), red, wood)), level(650, 17.5, 0.1), facing(650, 0.25))
visage = pharaoh(Shape(), 1.0, (0, 0, 0))
visage.lathe([(0.3, -1.1), (0.22, 0.5)], 8, (0, -1.9, 0.2), 2)
visage.tube([(0, -0.8, 3.9), (0, -1.5, 4.2), (0, -1.3, 4.9)], 0.17, 2, 7)
s.put(
    "near",
    s.mesh(
        visage,
        (
            s.look("face", "D89A50", "F4C880", 0.7, glow=0.15),
            s.look("band", "1E5C86", "3A8CB4", 0.7, glow=0.1),
            gold,
            s.look("kohl", "2A1410"),
            s.look("eye", "FFF4DC", glow=0.3),
        ),
    ),
    level(882, 17, -0.5),
    facing(882, 0.15),
    1.15,
    0.16,
)

sky = heaven(
    [(-160, "1E5674"), (0, "3C7C94"), (130, "7CA8A8"), (230, "D8C89C"), (310, "FFDC98")],
    [(292, 236, 130, "FFE8B0", 0.6), (292, 236, 24, "FFFBE4", 0.95)],
)
white = s.look("white", "FFE8C4", "FFE8C4")
clouds(
    s,
    "sky",
    white,
    [(420, 96, 120, 0.22), (640, 60, 150, 0.24), (770, 140, 90, 0.18), (1010, 84, 130, 0.22)],
    4,
)

inked = ink("5A2A12", 12, 0.0, 34, 0.55, (0, 255))


def contours(layer, image, mask, things):
    """None where the near bank runs out into the desert."""
    if layer == "near":
        image = np.where(mask[..., None], image, np.median(image[things == 0], axis=0))
        things = np.maximum(things, 0)
    return inked(layer, image, mask, things)


s.puffy = True
s.render(
    ("sky", "far", "land", "near"),
    after=lambda name, image, mask: (
        over(image, mask, sky)
        if name == "sky"
        else haze(image, mask, "FFE2AE", 110, 306, 0.72, 0.24)
        if name == "far"
        else (image, mask)
    ),
    style=several(contours, paper(16, 1, ("sky", "land", "near"))),
    color=1.14,
)
