"""Ice Peak on a winter night: a village under the snow with its fir lit up,
reindeer that wait for the sleigh, a stave church, a lake with skaters and a
fisherman at his hole, a white bear and her cub, monkeys in a hot spring, an
observatory, a cable car, a wolf on a crag, a family of snowmen and an igloo.
The northern lights and the sleigh itself are drawn by the game."""

from norse import *

s = Scene(
    "ice",
    (250, 0.62, 1.9, (0.68, 0.82, 1.0), 0.05),
    (3400, "2C4E8C", "14264E"),
    300,
    (0.22, 0.34, 0.62),
    0.75,
)
EYE = 8
dice = np.random.RandomState(91)


def peaks(x, y):
    column, far = around(x, y)
    z = (
        (ridged(x / 1500, y / 1500, 92, 7, 0.47) * 1.5 - 0.3).clip(0)
        * 1350
        * smooth(far, 600, 1500)
    )
    return z * (1 - smooth(off(column, 440), 150, 60) * 0.5) - 40


def alpine(x, y, z, slope):
    rock = fade(rgb("3A4E74"), rgb("7488AC"), smooth(rough(x / 90, y / 90, 12), -0.4, 0.6))
    snow = smooth(z + rough(x / 160, y / 160, 9) * 260 - slope * 560, -330, -40)
    return fade(rock, rgb("EEF6FF"), snow)


s.land(
    "far",
    peaks,
    alpine,
    s.look("rock", "E0E0E0", "FFFFFF", 0.02, tinted=True, bump=0.5),
    620,
    5200,
    420,
    2160,
)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.6 + rough(x / 20, y / 20, 3, 5) * 1.3 * smooth(far, 5, 22)
    lake = smooth(off(column, 440), 112, 90) * smooth(far, 16, 21) * smooth(far, 130, 95)
    z = z + smooth(far, 55, 260) * (rough(x / 80, y / 80, 5, 4) * 18 + 24) * (1 - lake)
    q = at(790, 62)
    z = z + 11 * np.exp(-((np.hypot(x - q[0], y - q[1]) / 17) ** 2))
    q = at(690, 20)
    spring = smooth(np.hypot(x - q[0], y - q[1]), 5.6, 4.4)
    z = z * (1 - spring) + (-EYE - 0.4) * spring
    return z * (1 - lake) + (-EYE - 1.6) * lake


def snowy(x, y, z, slope):
    drift = fade(rgb("9CBCE4"), rgb("F2F8FF"), smooth(rough(x / 6, y / 6, 9), -0.6, 0.5))
    bare = smooth(slope + rough(x / 7, y / 7, 10) * 0.1, 0.14, 0.26)
    return fade(drift, rgb("44587C"), bare)


white = s.look("snow", "D8D8D8", "FFFFFF", 0.7, tinted=True, bump=0.7)
s.land("land", ground, snowy, white, 4, 640, 420, 1080)
stand = standing(ground)
frozen = s.look("frozen", "2E66A0", "8CC4EC", 0.14, rough=0.06, bump=0.1)
s.put("land", s.mesh(Shape().lathe([(150, 0), (150, 0.05)], 100), frozen), (0, 0, -EYE - 0.5))
cap = s.look("cap", "D4E4F6", "FFFFFF", 0.5)
wood = s.look("wood", "4A3024", "8E6244", 0.9, stretch=(1, 1, 4), bump=0.8)
dark = s.look("dark", "1C1418", "3A2A28", 1)
stone = s.look("stone", "46546E", "8494AE", 0.8, bump=0.8)
light = s.look("light", "FFA63C", "FFD67A", 0.6, glow=1.4)
red = s.look("red", "A8242A", "E04A44", 1)
green = s.look("green", "12342E", "2C5E4C", 0.8, bump=0)
bright = s.look("bright", "FFF2C0", glow=2)

# --- The village: chalets with snow on their roofs and light in the windows.


def chalet(wide=8.0, deep=7.0, high=3.4, floors=2):
    """Looks: wood, snow, light, dark, stone."""
    h = Shape().box((wide + 0.5, deep + 0.5, 0.9), look=4)
    h.box((wide, deep, high * floors), (0, 0, 0.8), 0)
    top = 0.8 + high * floors
    h.slab([(-wide / 2, 0), (wide / 2, 0), (0, wide * 0.42)], deep, (0, 0, top), 0)
    over, rise = wide / 2 + 1.3, (wide / 2 + 1.3) * 0.84
    h.slab(
        [
            (-over, -0.9),
            (0, rise - 0.9),
            (over, -0.9),
            (over, -0.5),
            (0, rise - 0.5),
            (-over, -0.5),
        ],
        deep + 2.4,
        (0, 0, top),
        3,
    )
    h.slab(
        [
            (-over - 0.2, -0.55),
            (0, rise - 0.55),
            (over + 0.2, -0.55),
            (over, 0.15),
            (0, rise + 0.5),
            (-over, 0.15),
        ],
        deep + 2.7,
        (0, 0, top),
        1,
    )
    for floor in range(floors):
        z = 0.8 + floor * high + 1.1
        for x in (-wide * 0.3, 0, wide * 0.3):
            if floor == 0 and x == 0:
                h.box((1.3, 0.3, 2.3), (0, -deep / 2 - 0.05, 0.8), 3).box(
                    (0.8, 0.3, 0.7), (0, -deep / 2 - 0.1, 2.1), 2
                )
                continue
            h.box((1.15, 0.3, 1.3), (x, -deep / 2 - 0.05, z), 2).box(
                (1.35, 0.4, 0.2), (x, -deep / 2 - 0.1, z - 0.2), 1
            )
            for side in (-1, 1):
                h.box((0.4, 0.25, 1.4), (x + side * 0.82, -deep / 2 - 0.1, z - 0.05), 3)
        for y in (-deep * 0.22, deep * 0.22):
            for side in (-1, 1):
                h.box((0.3, 1.1, 1.3), (side * (wide / 2 + 0.05), y, z), 2)
    h.box((0.9, 0.3, 0.9), (0, -deep / 2 - 0.05, top + 0.7), 2)
    if floors > 1:
        h.box((wide + 0.8, 1.1, 0.2), (0, -deep / 2 - 0.55, 0.8 + high), 3)
        for x in np.linspace(-wide / 2 - 0.3, wide / 2 + 0.3, 12):
            h.box((0.12, 0.12, 0.85), (x, -deep / 2 - 1.05, 0.9 + high), 0)
        h.box((wide + 0.8, 0.16, 0.14), (0, -deep / 2 - 1.05, 1.7 + high), 0).box(
            (wide + 0.7, 0.3, 0.16), (0, -deep / 2 - 1.05, 1.84 + high), 1
        )
    h.box((1.0, 1.0, 3.4), (wide * 0.24, deep * 0.2, top + 1.0), 4)
    return h.box((1.2, 1.2, 0.35), (wide * 0.24, deep * 0.2, top + 4.4), 1)


skins = (wood, cap, light, dark, stone)
big, small = s.mesh(chalet(), skins), s.mesh(chalet(6.4, 6, 3.0, 1), skins)
HOUSES = (
    (24, 40, big, 0.2),
    (58, 46, big, -0.35),
    (92, 40, small, 0.3),
    (1062, 50, small, 0.5),
    (152, 58, big, 0.25),
    (190, 48, small, -0.3),
    (4, 74, big, 0.1),
    (78, 78, big, 0.4),
    (124, 86, big, -0.2),
    (1036, 72, big, 0.3),
)
for column, far, house, turn in HOUSES:
    s.put("land", house, stand(column, far, -0.4), facing(column, turn), 1.12)
    s.lamp(stand(column, far - 7.5, 2.6), 420, (1, 0.62, 0.28), 0.6)
tree = conifer(15, 5, tiers=13)
baubles = Shape()
for k in range(150):
    t = (k + 0.5) / 150
    b, r = k * 0.42, 15 * 0.235 * (1 - t) ** 0.85 + 0.2
    baubles.ball(
        0.2 if k % 3 else 0.27, (math.cos(b) * r, math.sin(b) * r, 15 * (0.09 + 0.86 * t)), k % 4, 6
    )
baubles.lathe([(0.02, 0), (0.75, 0.75), (0.02, 1.5)], 5, (0, 0, 14.8), 0, False)
for k in range(5):
    baubles.tube(
        [
            (0, 0, 15.6),
            (math.cos(k * 1.257 + 1.571) * 1.3, 0, 15.6 + math.sin(k * 1.257 + 1.571) * 1.3),
        ],
        (0.36, 0.03),
        0,
        5,
    )
s.put("land", s.mesh(tree, (green, dark)), stand(118, 27, -0.2), 0)
s.put(
    "land",
    s.mesh(
        baubles,
        (
            bright,
            s.look("ruby", "FF4A3A", glow=1.5),
            s.look("azure", "5AC8FF", glow=1.5),
            s.look("amber", "FFC03A", glow=1.6),
        ),
    ),
    stand(118, 27, -0.2),
    0,
)
s.lamp(stand(118, 21, 4), 700, (1, 0.72, 0.4), 1.5)
gifts = Shape()
for k in range(9):
    b = k * 0.7 + 3.4
    size = 0.7 + (k % 3) * 0.3
    spot = (math.cos(b) * 3.6, -abs(math.sin(b)) * 3.6, 0)
    gifts.box((size, size, size), spot, k % 2, b).box(
        (size * 1.04, size * 0.2, size * 1.04), spot, 2, b
    ).box((size * 0.2, size * 1.04, size * 1.04), spot, 2, b)
s.put(
    "land",
    s.mesh(
        gifts, (red, s.look("teal", "1E7A8A", "4AB4C0", 1), s.look("ribbon", "F0C04A", "FFE28A"))
    ),
    stand(118, 27, 0.1),
    facing(118),
)


def deer(antlers=True):
    """Looks: hide, pale, horn, red."""
    d = (
        Shape()
        .ball((1.15, 0.5, 0.55), (0, 0, 1.75))
        .ball((0.45, 0.4, 0.5), (0.85, 0, 1.95))
        .tube([(1.0, 0, 2.0), (1.45, 0, 2.8)], (0.34, 0.2), 0, 8)
        .ball((0.42, 0.19, 0.21), (1.72, 0, 2.9))
    )
    for x in (-0.8, 0.85):
        for y in (-0.24, 0.24):
            d.tube([(x, y, 1.6), (x - 0.08, y, 0.85), (x, y, 0)], (0.2, 0.1, 0.09), 0, 6)
    d.ball((0.2, 0.14, 0.2), (-1.15, 0, 1.95), 1, 6).ball(
        (0.3, 0.33, 0.35), (1.15, 0, 2.15), 1, 8
    ).lathe([(0.37, 0), (0.37, 0.14)], 10, (1.22, 0, 2.3), 3)
    if antlers:
        for y in (-1, 1):
            d.tube(
                [
                    (1.5, y * 0.1, 3.05),
                    (1.2, y * 0.5, 3.6),
                    (1.35, y * 0.75, 4.2),
                    (1.7, y * 0.7, 4.5),
                ],
                (0.07, 0.06, 0.05, 0.02),
                2,
                5,
            )
            d.tube([(1.22, y * 0.5, 3.6), (0.85, y * 0.7, 4.0)], (0.05, 0.02), 2, 5).tube(
                [(1.5, y * 0.14, 3.1), (1.9, y * 0.3, 3.5)], (0.05, 0.02), 2, 5
            )
    return d


herd = s.mesh(
    deer(), (s.look("hide", "5A3E30", "9A7254", 1), cap, s.look("horn", "C8AE8A", "EEDCBC"), red)
)
for column, far, turn in ((192, 16, 2.8), (212, 19, 3.3), (231, 16.5, 0.35), (255, 18.5, 0.1)):
    s.put("land", herd, stand(column, far, -0.05), facing(column, turn), 1.05)
s.lamp(stand(222, 12, 5), 420, (1, 0.8, 0.6), 1)
rail = Shape()
for k in range(13):
    x = (k - 6) * 1.7
    rail.box((0.22, 0.22, 1.5), (x, 0, 0), 0).box((0.32, 0.32, 0.14), (x, 0, 1.5), 1)
rail.box((21, 0.14, 0.2), (0, 0, 1.0), 0).box((21, 0.14, 0.2), (0, 0, 0.5), 0)
s.put("land", s.mesh(rail, (wood, cap)), stand(228, 24, -0.1), facing(228))

# --- A stave church, roof above roof.
church = Shape().box((12, 9, 3.4), look=0)
level, wide, deep = 3.4, 13.5, 10.5
for k in range(4):
    rise = 2.7 - k * 0.2
    church.slab(
        [(-wide / 2, 0), (wide / 2, 0), (wide * 0.22, rise), (-wide * 0.22, rise)],
        deep,
        (0, 0, level),
        1,
    )
    church.slab(
        [
            (-wide / 2 - 0.2, -0.05),
            (-wide / 2, 0.5),
            (-wide * 0.2, rise + 0.3),
            (-wide * 0.22, rise - 0.1),
        ],
        deep + 0.5,
        (0, 0, level),
        2,
    )
    church.slab(
        [
            (wide / 2 + 0.2, -0.05),
            (wide / 2, 0.5),
            (wide * 0.2, rise + 0.3),
            (wide * 0.22, rise - 0.1),
        ],
        deep + 0.5,
        (0, 0, level),
        2,
    )
    level += rise
    wide, deep = wide * 0.66, deep * 0.7
    church.box((wide * 0.72, deep * 0.8, 1.7), (0, 0, level - 0.2), 0)
    for x in (-wide * 0.2, wide * 0.2):
        church.box((0.5, 0.2, 0.9), (x, -deep * 0.4 - 0.05, level + 0.2), 3)
    level += 1.5
church.lathe([(1.9, 0), (0.05, 6.5)], 4, (0, 0, level), 1, False, math.pi / 4).lathe(
    [(1.0, 3.2), (0.04, 6.7)], 4, (0, 0, level), 2, False, math.pi / 4
)
church.box((0.16, 0.16, 2), (0, 0, level + 6.3), 4).box((1.1, 0.16, 0.16), (0, 0, level + 7.4), 4)
church.box((1.6, 0.3, 2.6), (0, -4.55, 0), 3)
for x in (-4, -2.4, 2.4, 4):
    church.box((0.7, 0.3, 1.4), (x, -4.55, 1.2), 3)
s.put(
    "land",
    s.mesh(
        church, (wood, dark, cap, light, s.look("gold", "D8A040", "FFE08A", metal=0.5, rough=0.3))
    ),
    stand(292, 47, -0.5),
    facing(292, 0.35),
    1.1,
)
s.lamp(stand(291, 38, 3), 900, (1, 0.66, 0.3), 1)

# --- The lake: skaters, a fisherman at his hole, and his hut.
coats = [
    s.look(f"coat{k}", a, b, 1)
    for k, (a, b) in enumerate(
        (
            ("B8302E", "E8584A"),
            ("2A6AB0", "5AA0E0"),
            ("D89A2A", "FFD06A"),
            ("3E8A5A", "78C48E"),
            ("8A4AA0", "C084D0"),
        )
    )
]
skin = s.look("skin", "D89A7A", "F4C4A4", 1)


def skater(lean):
    """Looks: coat, skin, dark, snow."""
    p = (
        Shape()
        .ball((0.42, 0.34, 0.62), (0, 0, 1.75))
        .ball((0.26, 0.26, 0.29), (lean * 0.3, -0.03, 2.62), 1, 10)
        .ball((0.3, 0.3, 0.2), (lean * 0.3, 0.02, 2.8), 0, 10)
        .ball(0.11, (lean * 0.3, 0.02, 3.05), 3, 6)
    )
    p.tube([(0.1, 0, 1.4), (0.25, 0, 0.75), (0.05, 0, 0.1)], (0.2, 0.15, 0.1), 2, 7).tube(
        [(-0.1, 0, 1.4), (-0.65, 0.1, 0.95), (-1.25, 0.15, 0.75)], (0.2, 0.14, 0.1), 2, 7
    )
    p.box((0.7, 0.05, 0.1), (0.1, 0, -0.02), 3)
    p.tube([(0.35, 0, 2.1), (0.85, -0.2, 1.95), (1.25, -0.2, 2.15)], (0.14, 0.12, 0.09), 0, 6).tube(
        [(-0.35, 0, 2.1), (-0.8, 0.2, 1.9), (-1.2, 0.2, 2.1)], (0.14, 0.12, 0.09), 0, 6
    )
    return p.tube([(0, 0.05, 2.32), (-0.5, 0.2, 2.35), (-1.0, 0.3, 2.2)], (0.17, 0.12, 0.08), 3, 6)


for k, (column, far) in enumerate(
    (
        (374, 27),
        (392, 34),
        (412, 24),
        (430, 40),
        (452, 29),
        (470, 45),
        (486, 26),
        (505, 36),
        (520, 30),
        (402, 52),
        (446, 60),
    )
):
    x, y, _ = at(column, far)
    s.put(
        "land",
        s.mesh(skater(0.6), (coats[k % 5], skin, dark, cap)),
        (x, y, -EYE - 0.4),
        facing(column, (k % 2) * math.pi + dice.randn() * 0.4),
        1.05,
    )
hut = (
    Shape()
    .box((4.4, 3.6, 3.0), (0, 0, 0.3))
    .slab([(-2.8, 0), (2.8, 0), (0, 1.8)], 4.4, (0, 0, 3.3), 1)
    .box((0.9, 0.2, 1.0), (1.1, -1.82, 1.5), 2)
    .box((1.1, 0.2, 2.2), (-0.9, -1.82, 0.3), 3)
    .tube([(1.2, 0.5, 4.0), (1.2, 0.5, 5.8)], 0.2, 3, 7)
)
s.put(
    "land",
    s.mesh(hut, (coats[0], cap, light, dark)),
    (*at(350, 31)[:2], -EYE - 0.4),
    facing(350, 0.3),
)
s.lamp((*at(351, 27)[:2], -EYE + 1.6), 90, (1, 0.6, 0.28), 0.3)
fisher = (
    person(3.0, 0, 1, sit=True)
    .lathe([(0.5, 0), (0.5, 0.9)], 10, (0, -0.2, 0), 2)
    .tube([(0.5, -0.8, 1.8), (0.7, -2.6, 2.7)], (0.06, 0.03), 2, 5)
    .tube([(0.7, -2.6, 2.7), (0.7, -2.6, 0)], 0.02, 3, 4)
    .lathe([(1.0, 0), (1.0, 0.06)], 18, (0.7, -2.6, 0), 2)
    .lathe([(1.25, 0), (1.15, 0.05)], 18, (0.7, -2.6, -0.02), 3)
)
s.put(
    "land",
    s.mesh(fisher, (coats[1], skin, dark, cap)),
    (*at(380, 20)[:2], -EYE - 0.4),
    facing(380, -0.5),
    1.1,
)

# --- A white bear with her cub.
bear = (
    Shape()
    .ball((1.75, 0.95, 1.0), (0, 0, 1.75))
    .ball((0.95, 0.85, 0.85), (-1.1, 0, 1.75))
    .tube([(1.2, 0, 2.0), (2.2, 0, 2.3)], (0.75, 0.48), 0, 10)
    .ball((0.58, 0.46, 0.44), (2.45, 0, 2.4))
    .tube([(2.7, 0, 2.32), (3.2, 0, 2.2)], (0.28, 0.2), 0, 8)
)
for x in (-1.2, 1.1):
    for y in (-0.5, 0.5):
        bear.tube([(x, y, 1.5), (x + 0.1, y, 0.7), (x + 0.2, y, 0.12)], (0.5, 0.36, 0.33), 0, 8)
marks = Shape().ball(0.13, (3.32, 0, 2.28), 0, 6)
for y in (-0.36, 0.36):
    bear.ball((0.12, 0.17, 0.18), (2.25, y, 2.82), 0, 6)
    marks.ball(0.075, (2.78, y * 0.75, 2.58), 0, 6)
fur = s.look("fur", "D8D0BC", "FFFCF0", 0.8, bump=0.6)
for column, far, size, turn in ((600, 16.5, 1.15, 0.2), (622, 15.5, 0.55, 0.5)):
    s.melt(
        s.put("land", s.mesh(bear, fur), stand(column, far, -0.1), facing(column, turn), size),
        0.13,
        2,
    )
    s.put("land", s.mesh(marks, dark), stand(column, far, -0.1), facing(column, turn), size)

s.lamp(stand(604, 11, 5), 420, (0.85, 0.92, 1), 1)

# --- A hot spring where monkeys sit up to the neck.
s.put(
    "land",
    s.mesh(
        Shape().lathe([(5.3, 0), (5.3, 0.05)], 40),
        s.look("warm", "2A9AA8", "9CF0E8", 0.5, rough=0.1, glow=0.35, bump=0.2),
    ),
    (*at(690, 20)[:2], -EYE + 0.55),
)
for k in range(26):
    b = k / 26 * math.tau
    x, y, _ = at(690, 20)
    s.put(
        "land",
        s.mesh(boulder((0.9, 0.8, 0.7 + dice.rand() * 0.5), k, jag=0.3), stone if k % 3 else cap),
        (x + math.cos(b) * 5.6, y + math.sin(b) * 5.6, -EYE + 0.6),
        b,
    )
monkey = (
    Shape()
    .ball((0.62, 0.55, 0.6), (0, 0, 0))
    .ball((0.52, 0.5, 0.52), (0, -0.05, 0.75))
    .ball((0.36, 0.2, 0.36), (0, -0.42, 0.74), 1, 10)
    .ball((0.4, 0.4, 0.16), (0, 0, 1.2), 3, 8)
)
for x in (-0.15, 0.15):
    monkey.ball(0.065, (x, -0.61, 0.84), 2, 6)
monkey = s.mesh(
    monkey,
    (s.look("monkey", "7A6A5E", "C0AE9C", 1.4), s.look("blush", "D8705E", "F09A84"), dark, cap),
)
x, y, _ = at(690, 20)
for dx, dy, size in (
    (-2.8, -1.5, 1.2),
    (-0.6, 1.5, 1.1),
    (1.4, -2.2, 1.25),
    (3.0, 0.8, 1.0),
    (0.3, -0.6, 0.8),
    (-2.2, 2.4, 0.9),
):
    q = rotation(facing(690)) @ np.array((dx, dy, 0))
    s.put("land", monkey, (x + q[0], y + q[1], -EYE + 0.75), facing(690, dice.randn() * 0.5), size)
s.lamp((x * 0.9, y * 0.9, -EYE + 3), 180, (0.6, 1, 0.95), 1)

# --- An observatory on its hill, looking at the stars.
dome = Shape().lathe([(5.2, 0), (5.0, 4.4), (5.3, 4.5), (5.3, 4.9)], 30, look=0)
dome.lathe(
    [(5.0 * math.cos(b), 4.9 + 5.0 * math.sin(b)) for b in np.linspace(0, 1.52, 10)], 30, look=1
)
for k in range(9):
    b = 0.12 + k * 0.16
    dome.box((1.3, 0.3, 0.95), (0, -5.06 * math.cos(b), 4.9 + 5.06 * math.sin(b)), 2)
dome.tube([(0, -3.0, 7.6), (0.3, -7.2, 11.4)], (0.75, 0.62), 3, 12).lathe(
    [(0.85, 0), (0.85, 0.3)], 12, (0.3, -7.25, 11.3), 1
)
for x in (-3, 3):
    dome.box((0.8, 0.4, 1.4), (x, -4.2, 1.6), 4)
dome.box((1.3, 0.4, 2.4), (0, -5.05, 0), 5).box((12, 12, 0.7), (0, 0, -0.5), 0)
s.put(
    "land",
    s.mesh(
        dome,
        (
            s.look("plaster", "9AA8C0", "D4DEEC", 0.6),
            cap,
            s.look("inside", "FF9A4A", glow=0.8),
            s.look("steel", "5A6A84", "B4C4DA", metal=0.4),
            light,
            dark,
        ),
    ),
    stand(790, 62, 0),
    facing(790, 0.5),
    1.15,
)
s.lamp(stand(788, 50, 5), 1000, (1, 0.66, 0.34), 1)

# --- A cable car up to the ridge.
mast = Shape()
for side in (-1, 1):
    mast.tube([(side * 2, 0, 0), (side * 0.6, 0, 19)], (0.3, 0.2), 0, 6)
for k in range(7):
    t = k / 7
    a, b = 2 - 1.4 * t, 2 - 1.4 * (t + 1 / 7)
    mast.tube([(-a, 0, 19 * t), (b, 0, 19 * (t + 1 / 7))], 0.1, 0, 5).tube(
        [(a, 0, 19 * t), (-b, 0, 19 * (t + 1 / 7))], 0.1, 0, 5
    )
mast.box((6, 0.5, 0.5), (0, 0, 19), 0).box((6.2, 0.7, 0.25), (0, 0, 19.5), 1)
steel = s.look("steel", "")
spots = [stand(845, 40, 19), stand(880, 74, 19), stand(905, 130, 19), stand(920, 230, 26)]
for spot in spots:
    s.put("land", s.mesh(mast, (steel, cap)), spot - (0, 0, 19), facing(860, 0.6))
rope = Shape()
path = [np.array(at(822, 22, -EYE + 13.0))] + spots
for side in (-2.4, 2.4):
    for a, b in zip(path[:-1], path[1:]):
        t = np.linspace(0, 1, 12)[:, None]
        line = (
            a
            + (b - a) * t
            - np.array((0, 0, 1)) * np.sin(t * math.pi) * np.linalg.norm(b - a) * 0.035
        )
        rope.tube(line + (side * 0.8, side * 0.5, 0), 0.055, 0, 4)
s.put("land", s.mesh(rope, dark))
cabin = (
    Shape()
    .box((3.4, 2.6, 2.7), (0, 0, -4.6), 0)
    .box((3.5, 2.7, 1.1), (0, 0, -3.5), 2)
    .box((3.6, 2.8, 0.35), (0, 0, -1.95), 1)
    .tube([(0, 0, -1.8), (0, 0, 0)], 0.12, 3, 5)
)
for k, (which, t, look) in enumerate(
    ((0, 0.55, coats[0]), (1, 0.45, coats[2]), (2, 0.5, coats[0]))
):
    a, b = path[which], path[which + 1]
    side = 2.4 if k % 2 else -2.4
    s.put(
        "land",
        s.mesh(cabin, (look, cap, light, dark)),
        a
        + (b - a) * t
        + (side * 0.8, side * 0.5, -math.sin(t * math.pi) * np.linalg.norm(b - a) * 0.035),
        facing(850, 0.6),
    )

# --- A wolf on a crag howls at the moon.
crag = s.look("crag", "34445E", "7084A4", 0.3, bump=1)
for column, far, high, r in ((930, 26, 12, 4.5), (560, 90, 40, 16), (735, 120, 46, 20)):
    s.put(
        "land",
        s.mesh(cliff(high, r, int(column), top=0.5, foot=1.6, jag=0.4), crag),
        stand(column, far, -2),
    )
    s.put(
        "land",
        s.mesh(cliff(0.9, r * 0.56, int(column) + 1, foot=1.05), cap),
        stand(column, far, high - 2.4),
    )
wolf = (
    Shape()
    .ball((1.0, 0.42, 0.5), (0, 0, 1.55))
    .ball((0.5, 0.42, 0.55), (0.7, 0, 1.75))
    .tube([(0.85, 0, 1.9), (1.25, 0, 2.7)], (0.42, 0.28), 0, 8)
    .ball((0.3, 0.26, 0.34), (1.32, 0, 2.95))
    .tube([(1.4, 0, 3.05), (1.72, 0, 3.6)], (0.18, 0.08), 0, 7)
    .tube([(1.4, 0, 2.95), (1.72, 0, 3.3)], (0.1, 0.05), 0, 6)
)
for x in (-0.7, 0.75):
    for y in (-0.2, 0.2):
        wolf.tube([(x, y, 1.4), (x - 0.12, y, 0.7), (x, y, 0)], (0.22, 0.1, 0.09), 0, 6)
wolf.tube([(-0.95, 0, 1.6), (-1.5, 0, 1.1), (-1.8, 0, 0.7)], (0.16, 0.22, 0.05), 0, 7)
for y in (-0.16, 0.16):
    wolf.lathe([(0.12, 0), (0.01, 0.42)], 5, (1.12, y, 3.1), 0, True, 0, -0.7)
s.put(
    "land",
    s.mesh(wolf, s.look("pelt", "4A5068", "A4AEC4", 1.2)),
    stand(930, 26, 10.3),
    facing(930, 0.1),
    1.25,
)
s.lamp(stand(930, 21, 15), 500, (0.8, 0.9, 1), 1)

# --- Snowmen, an igloo and a fox.
for column, far, size, coat in ((968, 15, 1.1, 0), (985, 14, 0.8, 2), (997, 13.4, 0.55, 1)):
    man = (
        Shape()
        .ball((1.05, 1.0, 0.95), (0, 0, 0.8), 0)
        .ball((0.78, 0.75, 0.72), (0, 0, 2.1), 0)
        .ball(0.55, (0, 0, 3.15), 0)
    )
    man.lathe([(0.12, 0), (0.01, 0.75)], 6, (0, -0.5, 3.12), 1, True, math.pi / 2, -math.pi / 2)
    for x in (-0.2, 0.2):
        man.ball(0.08, (x, -0.5, 3.35), 2, 6)
    for z in (1.9, 2.25, 2.55):
        man.ball(0.08, (0, -0.76, z), 2, 6)
    man.lathe([(0.62, 0), (0.62, 0.1)], 14, (0, 0, 3.55), 2).lathe(
        [(0.42, 0.05), (0.42, 0.75)], 14, (0, 0, 3.55), 2
    )
    man.lathe([(0.56, 0), (0.6, 0.24)], 14, (0, 0, 2.58), 3).tube(
        [(0.35, -0.5, 2.7), (0.5, -0.8, 1.9)], (0.16, 0.13), 3, 6
    )
    for side in (-1, 1):
        man.tube([(side * 0.65, 0, 2.3), (side * 1.5, -0.1, 2.9)], (0.06, 0.03), 4, 5).tube(
            [(side * 1.2, 0, 2.7), (side * 1.3, 0, 3.1)], 0.03, 4, 4
        )
    s.put(
        "land",
        s.mesh(man, (cap, s.look("carrot", "FF7A1C", glow=0.3), dark, coats[coat], wood)),
        stand(column, far, -0.1),
        facing(column, 0.1),
        size,
    )
igloo = Shape()
for k in range(8):
    b = k * 0.19
    n = max(5, int(20 * math.cos(b)))
    for i in range(n):
        w = (i + 0.5 * (k % 2)) / n * math.tau
        igloo.box(
            (3.4 * math.cos(b) * math.tau / n * 0.94, 0.7, 0.66),
            (math.cos(w) * 3.4 * math.cos(b), math.sin(w) * 3.4 * math.cos(b), 3.4 * math.sin(b)),
            0,
            w + math.pi / 2,
        )
igloo.ball((0.8, 0.8, 0.3), (0, 0, 3.3), 0).lathe(
    [(1.35, 0), (1.35, 1.8)], 14, (0, -3.0, 0.4), 0, True, math.pi / 2, math.pi / 2
).lathe([(0.95, 1.8), (0.95, 1.86)], 14, (0, -3.0, 0.4), 1, True, -math.pi / 2, math.pi / 2)
s.put("land", s.mesh(igloo, (cap, light)), stand(1022, 21, -0.3), facing(1022, 0.35))
s.lamp(stand(1021, 15.5, 1.2), 60, (1, 0.62, 0.3), 0.4)

# --- Firs, all white on top.
fir = []
for k in range(3):
    tree = conifer(8, 70 + k)
    for j in range(9):
        t = j / 9
        tree.lathe(
            [(8 * 0.17 * (1 - t) + 0.1, 0), (0.05, 0.75)],
            9,
            (0, 0, 8 * (0.16 + 0.84 * t)),
            2,
            False,
        )
    fir.append(s.mesh(tree, (green, dark, cap)))
for k in range(1500):
    column, far = dice.rand() * ROUND, 19 * (24 ** dice.rand())
    x, y, _ = at(column, far)
    if (
        noise(x / 50, y / 50, 40) < -0.06
        or off(column, 440) < 118
        and far < 135
        or off(column, 60) < 70
        and far < 62
        or off(column, 160) < 40
        and far < 60
        or off(column, 292) < 24
        and far < 54
    ):
        continue
    if (
        off(column, 790) < 26
        and far < 90
        or off(column, 690) < 50
        and far < 30
        or off(column, 860) < 40
        and far < 60
        or off(column, 610) < 30
        and far < 26
        or off(column, 1000) < 60
        and far < 30
        or off(column, 930) < 16
        and far < 32
        or off(column, 225) < 32
        and far < 30
    ):
        continue
    s.put("land", fir[k % 3], stand(column, far, -0.3), dice.rand() * 6, 0.6 + dice.rand() * 0.75)

# --- Close by.
berry = Shape()
for k in range(7):
    b = dice.rand() * math.tau
    tip = np.array((math.cos(b) * 0.7, math.sin(b) * 0.7, 0.7 + dice.rand() * 0.6))
    berry.tube([(0, 0, 0), tip * 0.6 + (0, 0, 0.2), tip], (0.05, 0.04, 0.02), 0, 4)
    for _ in range(2):
        berry.ball(0.08, tip * (0.6 + dice.rand() * 0.45) + (0, 0, 0.05), 1, 5)
berry = s.mesh(berry, (wood, s.look("berry", "E0302E", "FF6A54", glow=0.4)))
icicle = s.mesh(crystals(3, 7), s.look("icicle", "5AA4E0", "D8F2FF", 1, rough=0.1, glow=0.2))
for k in range(30):
    column = k * 36 + dice.randn() * 9
    s.put(
        "near",
        s.mesh(boulder((1.1, 0.8, 0.55 + dice.rand() * 0.3), k, jag=0.12), cap),
        (*at(column, 5.6)[:2], -6.4),
    )
    s.put(
        "near",
        berry if k % 3 == 1 else icicle,
        (*at(column + 13, 5.4)[:2], -6.15),
        k,
        0.7 if k % 3 == 1 else 0.5,
    )

# --- The night sky with a full moon.
night = heaven(
    ((-160, "050C22"), (0, "0B1A42"), (140, "173166"), (260, "2C5698"), (480, "3A68A8")),
    ((330, 60, 55, "7CA4E8", 0.6),),
)
stars = np.random.RandomState(7)
for k in range(900):
    row, column = int(stars.rand() ** 1.3 * (OVER + 260)), stars.randint(ROUND)
    shine = (0.25 + stars.rand() ** 2 * 0.75) * (1 - row / 460)
    night[row, column] += (255 - night[row, column]) * shine
    if shine > 0.75:
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
            night[(row + dy) % 640, (column + dx) % ROUND] += 60
y, x = np.mgrid[-OVER:TALL, 0:ROUND].astype(np.float32)
d = np.hypot(x - 330, y - 60)
seas = smooth(rough(x / 9, y / 9, 8, 4), -0.1, 0.5) * 0.24
moon = np.array((232, 244, 255)) * (1 - seas[..., None])
night = np.where((d < 17)[..., None], moon, night)
night = np.clip(night, 0, 255)
s.put("sky", s.mesh(Shape().ball(0.01, (0, 50000, -50000)), cap))
s.render(
    ("sky", "far", "land", "near"),
    after=lambda name, image, mask: (
        over(image, mask, np.float32(night)) if name == "sky" else (image, mask)
    ),
    color=1.15,
)
