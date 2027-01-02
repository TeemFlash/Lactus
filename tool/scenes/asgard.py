"""Asgard above the clouds, after the owner's picture of a golden city: the keep
of Odin over the roofs of the city and the burning bridge Bifrost that leads
there; Valhalla, roofed with shields; the watch of Heimdall at the end of
heaven; the world tree; the orchard of Idunn; and the hall of Thor."""

from kit import *
from parts import *

s = Scene(
    "asgard",
    (620, 0.75, 3.2, (1, 0.92, 0.78), 0.03),
    (2600, "D8E2EE", "9CBBDC"),
    300,
    (0.5, 0.6, 0.8),
    1.0,
)
s.fill(120, 0.5, 1.7)
dice = np.random.RandomState(6)

gold = s.look("gold", "C8892A", "FFD062", 0.2, rough=0.4, bump=0.1)
pale = s.look("pale", "B0A48E", "E8DCC0", 0.12, bump=0.15)
stone = s.look("stone", "6E7288", "9A9CAE", 0.15, bump=0.3)
pane = s.look("pane", "2C4A7C", "4A78B0", 0.4, bump=0)
timber = s.look("timber", "5E3820", "8A5A32", 0.6, bump=0.2, stretch=(1, 1, 0.2))
rock = s.look("rock", "667088", "A2A4B4", 0.05, bump=0.7, stretch=(1, 1, 0.45))
green = s.look("green", "3C6A40", "76A050", 0.4, bump=0.4)
fall = s.look("fall", "D4ECF8", "FFFFFF", 0.5, bump=0, glow=0.25, stretch=(3, 3, 0.1))
flame = s.look("flame", "FF9A28", "FFE478", 0.6, glow=2.5, bump=0)
red = s.look("red", "A82C28", "CC4A34", 0.5, bump=0.1)
bark = s.look("bark", "54402E", "8A6A4A", 0.25, bump=0.8, stretch=(1, 1, 0.2))
leaf = s.look("leaf", "D8D8D8", "FFFFFF", 0.4, tinted=True, bump=0)
snow = s.look("snow", "FFFFFF", "FFFFFF", 0.01, tinted=True, bump=0.3)
LOOKS = [gold, pale, stone, pane, timber, red, flame]


def crag(column, far, top, r, seed, down=120):
    return crag_on(s, "land", rock, green, column, far, top, r, seed, down)


def waterfall(column, far, x, y, top, wide, down):
    water = Shape()
    for k in range(15):
        a, b = k / 15, (k + 1) / 15
        corners = [(x - wide, a), (x + wide, a), (x + wide * 1.2, b), (x - wide * 1.2, b)]
        water.add(
            [(u, -y - 6 * v**0.4, top - down * v) for u, v in corners], [(3, 2, 1, 0)], 0, True
        )
    s.put("land", s.mesh(water, fall), at(column, far), facing(column))


# --- The city: the keep of Odin and about it towers, lower and lower.
C, D = 132, 272
s.put("land", s.mesh(cliff(190, 118, 4, jag=0.26, foot=1.2, top=0.92), rock), at(C, D, -215))
s.put(
    "land",
    s.mesh(Shape().lathe([(104, -6), (113, -3), (110, 0.6), (70, 1.4)], 60), green),
    at(C, D, -25),
)


def tower(shape, x, y, wide, high, look=1, point=1.6):
    """A tapering tower with pilasters, windows and a gilded point."""
    shape.box((wide, wide, high), (x, y, 0), look, top=0.86)
    shape.box((wide * 1.12, wide * 1.12, high * 0.035), (x, y, high * 0.62), 0)
    shape.box((wide * 1.08, wide * 1.08, high * 0.04), (x, y, high), 0)
    for i in (-1, 1):
        shape.box((wide * 0.13, wide * 1.06, high * 0.98), (x + i * wide * 0.4, y, 0), 0, top=0.86)
    shape.box((wide * 0.3, 0.6, high * 0.2), (x, y - wide * 0.47, high * 0.7), 3)
    shape.box((wide * 0.3, 0.6, high * 0.2), (x, y - wide * 0.5, high * 0.3), 3)
    shape.box((wide * 0.8, wide * 0.8, wide * point), (x, y, high * 1.04), 0, top=0.04)


city = Shape()
for wide, x, y, high in (
    (30, 0, 0, 168),
    (21, -21, -4, 124),
    (21, 20, -5, 138),
    (15, -36, -9, 88),
    (15, 35, -10, 98),
):
    tower(city, x, y, wide, high, 0 if x == 0 else 1, 1.9)
for x, y, wide, high in (
    (-58, -22, 15, 58),
    (-78, -10, 13, 40),
    (-94, -24, 11, 26),
    (56, -24, 14, 66),
    (74, -14, 14, 46),
    (92, -26, 11, 30),
):
    tower(city, x, y, wide, high)
# Halls with gables along the front, a street between them.
for x, y, wide, high in (
    (-76, -56, 24, 17),
    (-44, -60, 26, 22),
    (44, -60, 26, 20),
    (76, -56, 24, 16),
):
    city.box((wide, 18, high), (x, y, 0), 1)
    for k in range(3):
        city.box(
            (wide * 0.13, 0.7, high * 0.5), (x + (k - 1) * wide * 0.29, y - 9.2, high * 0.18), 3
        )
    city.slab([(-wide * 0.58, 0), (wide * 0.58, 0), (0, wide * 0.42)], 20, (x, y, high), 0)
for k in range(6):
    city.box((40 - k * 3, 6, 3), (0, -78 + k * 6, k * 3 - 1), 1)
s.put("land", s.mesh(city, LOOKS), at(C, D, -25), facing(C))
for x, y, wide in ((-92, 62, 5), (70, 84, 6), (96, 44, 4)):
    waterfall(C, D, x, y, -26, wide, 120)

# --- Bifrost: seven burning strips from the gate of the city to the ball.
colors = ("E8403A", "F08A2C", "F8D43C", "5CC04C", "3CA8D8", "4460C8", "8C4CB8")
for k, code in enumerate(colors):
    strip = Shape()
    t = np.linspace(0, 1, 40)
    x = (k - 3) * 2.5 * np.ones_like(t)
    long = 74 + t * 232
    high = -24 + np.sin(t * math.pi * 0.92) * 16 - t * 30
    strip.sheet(
        np.stack(
            [np.stack([x + side * 1.25, -long, high], 1) for side in (-1, 1)],
        ),
        0,
    )
    look = s.look(f"strip{k}", code, code, bump=0, glow=0.55)
    s.put("land", s.mesh(strip, look), at(C, D), facing(C))

# --- Two watchtowers before the city, each on a rock of its own.
for column, far, top, high, seed in ((28, 190, -34, 66, 31), (238, 165, -30, 50, 32)):
    crag(column, far, top, 17, seed)
    watch = Shape()
    watch.lathe([(9, 0), (7.4, 4), (6.4, high * 0.6), (6.8, high * 0.62)], 10, look=1, smooth=False)
    watch.lathe([(9, high * 0.62), (9.6, high * 0.7), (8, high * 0.72)], 10, look=0, smooth=False)
    watch.lathe([(5.4, high * 0.72), (5, high)], 10, look=2, smooth=False)
    watch.lathe([(7, high), (5.4, high + 3), (1.4, high + 17), (0.1, high + 34)], 10, look=0)
    for k in range(3):
        watch.box((2, 0.8, 6), (0, -7.4 + k * 0.4, 8 + k * 11), 3)
    watch.box((2.6, 1.2, 8), (0, -5.4, high * 0.8), 3)
    s.put("land", s.mesh(watch, LOOKS), at(column, far, top), facing(column))

# --- Valhalla: spears for rafters, shields for a roof, many doors.
C, D = 398, 185
crag(C, D, -6, 60, 9)
hall = Shape()
hall.box((92, 34, 3), (0, 0, 0), 2)
hall.box((84, 28, 17), (0, 0, 3), 4)
for k in range(7):
    if k != 3:
        hall.box((5.4, 0.8, 11), ((k - 3) * 12, -14.2, 3), 3)
        hall.box((7, 0.6, 1.4), ((k - 3) * 12, -14.4, 14), 0)
    hall.box((1.8, 1.6, 17), ((k - 3) * 12 - 6, -14.6, 3), 0)
for y, z in ((-17, 18), (0, 39)):
    hall.box((98, 1.6, 1.8), (0, y, z), 0)
hall.add(
    [(-47, -17, 19), (47, -17, 19), (47, 0, 40), (-47, 0, 40), (-47, 17, 19), (47, 17, 19)],
    [(0, 1, 2, 3), (3, 2, 5, 4), (0, 3, 4), (1, 5, 2)],
    5,
)
for row in range(3):
    for k in range(9 - row % 2):
        x = (k - (8 - row % 2) / 2) * 10
        t = (row + 0.6) / 3.3
        hall.ball((3.7, 2.2, 3), (x, -17.4 + 17 * t, 19.6 + 21 * t), 0, 12)
porch = [(-13, 0), (13, 0), (13, 15), (0, 31), (-13, 15)]
hall.slab(porch, 8, (0, -17, 3), 1)
hall.slab([(-15, 14), (0, 31), (15, 14), (15, 17), (0, 34.5), (-15, 17)], 10, (0, -17, 3), 0)
hall.box((9, 1, 14), (0, -21.2, 3), 3)
for x in (-48, 48):
    way = 1 if x > 0 else -1
    neck = [(x, 0, 38), (x + way * 4, 0, 45), (x + way * 3, 0, 51), (x + way * 8, 0, 53)]
    hall.tube(neck, (2, 1.8, 1.7, 0.9), 0, 8)
s.put("land", s.mesh(hall, LOOKS), beside(C, D, 0, 0, -6), facing(C, 0.14))

# --- The watch of Heimdall, where heaven ends: a beacon and the great horn.
C, D = 540, 150
crag(C, D, 4, 19, 15)
watch = Shape()
watch.lathe([(12, 0), (11, 3), (9, 4), (7.6, 26), (9.6, 28), (9.6, 31)], 12, look=1, smooth=False)
for k in range(6):
    way = k / 6 * math.tau + 0.5
    watch.lathe([(0.9, 31), (0.9, 40)], 8, (math.cos(way) * 7.4, math.sin(way) * 7.4, 0), 0)
watch.lathe([(10, 40), (9.6, 42), (7, 47), (2.4, 50.5), (0.4, 57)], 16, look=0)
watch.lathe([(1.6, 31), (2.8, 34), (0.2, 40)], 8, look=6)
watch.box((5, 1.6, 9), (0, -8.8, 0), 3)
q = np.linspace(0, 1, 9)
watch.tube(
    np.stack([-14 + q * 28, -12 - 0 * q, 21 - 9 * np.sin(q * math.pi)], 1), 0.7 + q * 2.6, 0, 12
)
s.put("land", s.mesh(watch, LOOKS), at(C, D, 4), facing(C))

# --- The world tree; no other tree stands near it.
C, D = 688, 210
crag(C, D, -22, 54, 24)
shape, path = trunk(104, 13, 5, 0.06, roots=8, spread=2.6)
ends = boughs(shape, path, 62, 8, 11, thick=0.34, up=0.35, start=0.5)
foot = at(C, D, -22)
s.put("land", s.mesh(shape, bark), foot)
colors = [rgb(c) for c in ("2C5230", "4C8038", "86AE44", "CCD468")]
crown, tint = leaves(ends, 19, 26000, 2.0, 5, colors, 0.72, (-0.2, -0.3, 0.9))
s.put("land", s.mesh(crown, leaf, tint), foot)

# --- The orchard of Idunn, whose apples keep the gods young.
C, D = 826, 165
crag(C, D, -14, 34, 38)
for x, y, size in ((-21, 6, 9), (0, 12, 10.5), (21, 5, 9)):
    tree = Shape().tube([(0, 0, 0), (size * 0.1, 0, size)], size * 0.13, 1, 7)
    for a, b, c in ((-0.55, 1.35, 0.72), (0.6, 1.4, 0.68), (0.05, 1.95, 0.8)):
        tree.ball((size * c, size * c, size * c * 0.76), (a * size, 0, b * size), 0, 14)
    for a, b in ((-0.7, 1.15), (-0.2, 1.5), (0.35, 1.2), (0.75, 1.55), (0.05, 2.1)):
        tree.ball(size * 0.12, (a * size, -size * 0.75, b * size), 2, 8)
    s.put("land", s.mesh(tree, [green, bark, gold]), beside(C, D, x, y, -14))

# --- Bilskirnir, the hall of Thor: roof over roof like a stave church.
C, D = 958, 178
crag(C, D, -4, 42, 45)
stave = Shape()
stave.box((64, 46, 4), (0, 0, 0), 2)
level = 4
for wide, deep, wall, rise in ((54, 38, 12, 9), (39, 27, 8, 8), (25, 18, 8, 9), (12, 10, 9, 15)):
    stave.box((wide, deep, wall), (0, 0, level), 4)
    count = max(2, int(wide / 9))
    for k in range(count):
        x = (k - (count - 1) / 2) * wide / count
        stave.box(
            (2.2, 0.8, wall * 0.5), (x, -deep / 2 - 0.2, level + wall * 0.25), 6 if wall < 12 else 3
        )
    level += wall
    out = wide * 0.62
    stave.slab(
        [(-out, 0), (out, 0), (wide * 0.28, rise), (-wide * 0.28, rise)],
        deep * 1.16,
        (0, 0, level),
        5,
    )
    stave.box((out * 2, deep * 1.18, 1.1), (0, 0, level - 0.6), 0)
    level += rise - 1.5
stave.box((1, 1, 9), (0, 0, level), 0)
stave.box((9, 2.6, 4.4), (0, 0, level + 8), 0)  # the hammer
stave.slab([(-8, 0), (8, 0), (8, 9), (0, 19), (-8, 9)], 6, (0, -22, 4), 4)
stave.slab([(-10, 8), (0, 19), (10, 8), (10, 10.6), (0, 22), (-10, 10.6)], 8, (0, -22, 4), 0)
stave.box((7, 1, 10), (0, -25.2, 4), 3)
s.put("land", s.mesh(stave, LOOKS), at(C, D, -4), facing(C, -0.12))


# --- Snowy mountains beyond the clouds, on one side only.
def summit(x, y):
    column, far = np.arctan2(x, y) % math.tau / math.tau * ROUND, np.hypot(x, y)
    z = np.full(x.shape, -900.0)
    for middle, away, high, wide in (
        (212, 3200, 480, 620),
        (306, 3000, 700, 620),
        (330, 3300, 520, 600),
        (460, 3200, 380, 520),
        (612, 3100, 440, 600),
        (780, 3100, 560, 560),
        (892, 3300, 420, 640),
        (1046, 3200, 600, 600),
    ):
        spot = at(middle, away)
        d = np.hypot(x - spot[0], y - spot[1])
        cone = high - d / wide * 900
        cone += (ridged(x / 420, y / 420, middle, 5) - 0.5) * np.minimum(d + 60, 420) * 1.1
        z = np.maximum(z, cone)
    return z


def stones(x, y, z, slope):
    bare = smooth(rough(x / 160, y / 160, 5) * 260 + 330 - z + slope * 420, 120, 320)[..., None]
    return rgb("FFFFFF") * (1 - bare) + rgb("6C80A6") * bare


s.land("far", summit, stones, snow, 1800, 4200, 240, 1620)

CLOUD = ("FFFFFF", "DCEBFA", "A8C4EA", "7496CE", "566CAE")
FARTHER = ("FAFAF6", "DCE8F4", "B4CCE6", "94AED4")
sky = heaven(
    [(-160, "2C5CA0"), (0, "5088C4"), (140, "90B8DC"), (240, "CFDDE4"), (330, "F6E8CC")],
    [(250, 236, 110, "FFF4D8", 0.6)],
)
white = s.look("white", "FFFFFF", "FFFFFF")
clouds(
    s,
    "sky",
    white,
    [
        (64, 66, 96, 0.5),
        (300, 40, 130, 0.62),
        (452, 150, 90, 0.35),
        (590, 70, 110, 0.55),
        (800, 116, 130, 0.5),
        (905, 30, 80, 0.4),
        (1010, 176, 90, 0.3),
    ],
    8,
)


def after(name, image, mask):
    if name == "sky":
        return over(image, mask, sky)
    if name == "far":
        return cloud_sea(image, mask, FARTHER, 304, 10, 3, 12)
    if name == "land":
        return image, mask
    if name == "mist":
        return cloud_sea(image, mask, CLOUD, 378, 19, 3, 6)
    return cloud_sea(image, mask, CLOUD, 440, 32, 2, 27, tall=1.5)


s.puffy = True
s.render(("sky", "far", "land", "mist", "near"), after=after, style=ink("7A5420", 14, 0.0, 60, 0.35, (0, 255)),
    color=1.12)
