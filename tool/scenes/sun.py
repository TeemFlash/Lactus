"""The city of the Sun: Tenochtitlan of the Mexica on its lake at dawn, after
the chronicles and what is left of it. The Great Temple with the blue shrine of
Tlaloc and the red one of Huitzilopochtli, the round temple of the Wind, the
ball court with its stone rings, the causeway, the floating gardens, the market,
the eagle on its cactus, and the two volcanoes, one of which smokes."""

from kit import *
from parts import *

s = Scene(
    "sun",
    (232, 0.36, 3.6, (1, 0.74, 0.46), 0.03),
    (4200, "F2C890", "9CB4A8"),
    300,
    (0.36, 0.48, 0.58),
    0.72,
)
EYE = 9
dice = np.random.RandomState(9)


def fade(a, b, share):
    return a * (1 - share[..., None]) + b * share[..., None]


def around(x, y):
    return np.arctan2(x, y) % math.tau / math.tau * ROUND, np.hypot(x, y)


def off(column, middle):
    return np.abs((column - middle + ROUND / 2) % ROUND - ROUND / 2)


popo, izta = at(520, 2600), at(660, 2700)


def peaks(x, y):
    column, far = around(x, y)
    z = (ridged(x / 1100, y / 1100, 3, 6, 0.46) * 1.3 - 0.35).clip(0) * 480 * smooth(far, 900, 1700)
    d = np.hypot(x - popo[0], y - popo[1])
    cone = (
        2050 * np.exp(-d / 780)
        - 0.05 * d
        + noise(np.arctan2(y - popo[1], x - popo[0]) * 8 + 20, d / 800, 4)
        * np.minimum(d, 500)
        * 0.12
    )
    z = np.maximum(z, np.minimum(cone, 1560 - (130 - d).clip(0)))
    # The sleeping woman: her head, breast and feet.
    turn = math.atan2(izta[0], izta[1])
    u = (x - izta[0]) * math.cos(turn) - (y - izta[1]) * math.sin(turn)
    v = (x - izta[0]) * math.sin(turn) + (y - izta[1]) * math.cos(turn)
    line = sum(
        h * np.exp(-(((u - m) / w) ** 2))
        for m, w, h in ((-620, 170, 780), (-130, 260, 1120), (420, 330, 760), (900, 160, 640))
    )
    return (
        np.maximum(
            z, line * np.exp(-((v / 520) ** 2)) * (0.86 + 0.3 * ridged(x / 500, y / 500, 6, 5))
        )
        - 50
    )


def stones(x, y, z, slope):
    rock = fade(rgb("4E5A62"), rgb("8A7468"), smooth(rough(x / 130, y / 130, 7), -0.4, 0.5))
    rock = fade(rgb("3E5A40"), rock, smooth(z, 200, 640))
    return fade(
        rock, rgb("FFF6EE"), smooth(z + rough(x / 150, y / 150, 8) * 220 - slope * 350, 820, 960)
    )


s.land(
    "far",
    peaks,
    stones,
    s.look("rock", "E0E0E0", "FFFFFF", 0.02, tinted=True, bump=0.5),
    900,
    5200,
    420,
    2160,
)


# --- The island, the lake, and the shore beyond it.
def ground(x, y):
    column, far = around(x, y)
    lake = smooth(off(column, 575), 150, 112) * smooth(far, 24, 28)
    lake = np.maximum(lake, smooth(far, 88, 100))
    z = -EYE + 1.4 + rough(x / 12, y / 12, 3, 4) * 0.3
    z = z * (1 - lake) + (-EYE - 3) * lake
    return z + smooth(far, 420, 700) * (30 + rough(x / 120, y / 120, 5) * 26)


def floor(x, y, z, slope):
    column, far = around(x, y)
    slabs = 0.8 + 0.2 * (np.sin(x * 2.6) * np.sin(y * 2.6) > -0.7)
    color = (
        fade(rgb("C8AE84"), rgb("E2CC9E"), smooth(rough(x / 5, y / 5, 9), -0.4, 0.5))
        * slabs[..., None]
    )
    grass_ = smooth(rough(x / 9, y / 9, 11) + smooth(off(column, 880), 120, 60) * 1.2, 0.35, 0.7)
    color = fade(
        color,
        fade(rgb("5E7A34"), rgb("8E9E48"), smooth(rough(x / 3, y / 3, 12), -0.5, 0.5)),
        grass_,
    )
    return fade(color, rgb("4E6A3A"), smooth(far, 300, 460))


paving = s.look("paving", "B8B8B8", "FFFFFF", 1.4, tinted=True, bump=0.5)
s.land("land", ground, floor, paving, 4, 900, 420, 1080)
water = s.look("water", "3E7A84", "6AA09A", 0.1, rough=0.07, bump=0.05)
s.put("land", s.mesh(Shape().lathe([(640, 0), (640, 0.05)], 120), water), (0, 0, -EYE - 0.1))


def stand(column, far, up=0.0):
    x, y, _ = at(column, far)
    return np.array((x, y, float(ground(np.array(x), np.array(y))) + up))


lime = s.look("lime", "D8C8A8", "FFF6DC", 0.7, bump=0.4)
stone = s.look("stone", "8A7458", "BCA27A", 0.8, bricks=(1.3, 0.55), bump=0.5)
red = s.look("red", "A8301E", "D0502E", 0.8)
blue = s.look("blue", "1E6AA0", "3E9AC4", 0.8)
gold = s.look("gold", "E0A02C", "FFD870", 1, rough=0.3, metal=0.5, glow=0.3)
dark = s.look("dark", "2A1C18", "3E2A20", 1)
fire = s.look("fire", "FF6A1A", "FFD050", 2, glow=6, bump=0)
thatch = s.look("thatch", "A08040", "DCC078", 1.2, stretch=(4, 4, 0.6), bump=1)
jade = s.look("jade", "1E8A5E", "4EC08A", 1.5, rough=0.4)
plank = s.look("plank", "5A3E28", "8E6A46", 2, bump=0.7)


def pyramid(wide, tiers, high, twin=False, ratio=0.5):
    """Tiers with a band under each rim and stairs up the front."""
    p = Shape()
    step = high / tiers
    for k in range(tiers):
        w = wide * (1 - (1 - ratio) * k / tiers)
        p.box((w, w * 0.92, step * 0.82), (0, 0, k * step), 0, top=0.965)
        p.box((w * 0.985, w * 0.905, step * 0.18), (0, 0, k * step + step * 0.82), 1)
        for x in np.linspace(-0.45, 0.45, 12):
            p.box((w * 0.02, 0.1, step * 0.16), (x * w, -w * 0.456, k * step + step * 0.3), 1)
    run = wide * 0.92 / 2
    end = wide * ratio * 1.05 * 0.92 / 2
    count = int(high / 0.34)
    lanes = (-wide * 0.115, wide * 0.115) if twin else (0,)
    lane = wide * 0.17 if twin else wide * 0.26
    for x in lanes:
        for k in range(count):
            t = k / count
            p.box(
                (lane, 0.9, high / count * 0.8),
                (x, -run * 1.22 + (run * 1.22 - end) * t, t * high - 0.05),
                2,
            )
        for side in (-1, 1):
            edge = x + side * (lane / 2 + wide * 0.018)
            look = (3 if x < 0 else 4) if twin else 4
            points = [
                (edge + dx, -run * 1.22 + (run * 1.22 - end) * t - 0.3 + dy, t * high + dz)
                for t in (0, 1)
                for dx in (-wide * 0.016, wide * 0.016)
                for dy, dz in ((0, 0.5), (1.4, 0.2))
            ]
            p.add(
                points, [(0, 2, 6, 4), (2, 3, 7, 6), (1, 0, 4, 5), (4, 6, 7, 5), (0, 1, 3, 2)], look
            )
    return p


# --- The Great Temple.
WIDE, HIGH = 27, 17
temple_ = pyramid(WIDE, 4, HIGH, True, 0.56)
for x, look, crown in ((-3.7, 3, 0), (3.7, 4, 1)):
    temple_.box((6.0, 5.4, 4.6), (x, 1.0, HIGH), 5).box((2.0, 0.3, 3.1), (x, -1.75, HIGH), 6)
    for side in (-1.35, 1.35):
        temple_.box((0.5, 0.4, 3.5), (x + side, -1.8, HIGH), look)
    temple_.box((6.4, 5.8, 0.7), (x, 1.0, HIGH + 4.0), look)
    temple_.box((6.3, 5.6, 4.0), (x, 1.0, HIGH + 4.7), look, top=0.74)
    for k in range(5):
        px = x - 2 + k
        if crown:
            for j in range(3):
                temple_.ball(0.22, (px, -1.65 + j * 0.16, HIGH + 5.5 + j * 1.0), 5, 6)
        else:
            temple_.box((0.42, 0.2, 3.4), (px * 0.9 + x * 0.1, -1.55, HIGH + 5.0), 5)
        temple_.box((0.5, 0.6, 0.95), (px * 0.9 + x * 0.1, -0.9, HIGH + 8.6), 5)
for x in (-6.3, -1.0, 1.0, 6.3):
    temple_.lathe([(0.5, 0), (0.75, 0.8), (0.55, 1.0)], 10, (x, -4.9, HIGH), 0).lathe(
        [(0.45, 0), (0.55, 0.5), (0.01, 1.9)], 8, (x, -4.9, HIGH + 1), 7
    )
main = (stone, lime, lime, blue, red, lime, dark, fire)
heart = at(135, 36, -EYE + 1.2)
turn = facing(135, 0.1)
s.put("land", s.mesh(temple_, main), heart, turn)


# Heads of the feathered serpent at its foot.
def serpent():
    h = Shape().ball((0.9, 1.4, 0.7), (0, -0.6, 1.2)).box((1.3, 1.7, 0.4), (0, -1.0, 0.35), 0)
    h.ball((0.75, 0.6, 0.45), (0, -1.75, 1.35))
    for x in (-0.45, 0.45):
        h.ball(0.24, (x, -1.1, 1.8), 1, 8).lathe([(0.14, 0), (0.01, -0.7)], 5, (x, -2.0, 1.05), 1)
    for k in range(9):
        a = k / 8 * math.pi
        h.slab(
            [(-0.24, 0), (0.24, 0), (0.3, 1.0), (0, 1.5)],
            0.16,
            (math.cos(a) * 0.95, 0.45, 1.1 + math.sin(a) * 0.75),
            2 + k % 2,
        )
    return h


# The slabs of the ruff stand up; what matters is that they are gay.
snake = s.mesh(serpent(), (jade, lime, red, gold))
for x in (-7.2, -0.0, 7.2):
    s.put("land", snake, heart + rotation(turn) @ (x, -16.6, -0.1), turn, 1.25)

# --- The temple of the Wind: round, with a cap of thatch and a serpent's mouth.
wind = Shape()
for k in range(4):
    r = 8.4 - k * 1.2
    wind.lathe([(r, 0), (r * 0.97, 2.0)], 40, (0, 0, k * 2.3), 0, False).lathe(
        [(r * 0.99, 0), (r * 0.99, 0.3)], 40, (0, 0, k * 2.3 + 2.0), 1, False
    )
for k in range(27):
    wind.box((3.4, 0.8, 0.36), (0, -11.2 + k * 0.28, k * 0.34), 1)
wind.lathe([(3.4, 0), (3.4, 3.6)], 30, (0, 0, 9.2), 1).lathe(
    [(4.3, 0), (3.6, 1.0), (0.4, 6.2), (0.01, 6.6)], 30, (0, 0, 12.4), 2
)
wind.box((2.3, 0.6, 2.8), (0, -3.2, 9.2), 3)
for x in (-1.0, -0.35, 0.35, 1.0):
    wind.lathe([(0.24, 0), (0.01, -0.9)], 5, (x, -3.55, 12.0), 1)
for x in (-1.5, 1.5):
    wind.ball(0.42, (x, -3.3, 12.6), 4, 8)
s.put(
    "land", s.mesh(wind, (stone, lime, thatch, dark, jade)), stand(262, 41, -0.2), facing(262, 0.1)
)

# --- The ball court, and the rubber ball in play.
court = Shape()
for side in (-1, 1):
    court.box((5.5, 27, 3.2), (side * 7.6, 0, 0), 0, top=0.86).box(
        (2.4, 27, 2.0), (side * 8.8, 0, 3.0), 1
    )
    for y in (-11, -4, 4, 11):
        court.box((0.7, 0.7, 1.2), (side * 8.6, y, 5.0), 2)
    court.box((0.9, 0.7, 0.6), (side * 4.9, 0, 3.3), 1)
    a = np.linspace(0, math.tau, 18)
    court.tube(
        np.stack([side * 4.2 + np.cos(a) * 0.85, 0 * a, 3.9 + np.sin(a) * 0.85], 1), 0.26, 1, 7
    )
for y in (-12.8, 12.8):
    court.box((24, 1.6, 1.6), (0, y, 0), 0) if y > 0 else None
spot = stand(345, 40, 0)
s.put("land", s.mesh(court, (stone, lime, red)), spot, facing(345, 0.5))
skin = s.look("skin", "8A4E2E", "B4704A", 3)


def mexica(robe, plume, lift=-1.2, high=1.75):
    m = Shape()
    h = high / 7.5
    for x in (-0.45, 0.45):
        m.tube([(x * h, 0, 3.8 * h), (x * h * 1.5, -0.1 * h, 0)], (h * 0.42, h * 0.28), 1, 6)
    m.ball((h, h * 0.65, h * 1.5), (0, 0, 5.0 * h), 0, 8).lathe(
        [(h * 1.15, 3.0 * h), (h * 0.9, 4.6 * h)], 10, look=0
    )
    m.ball((h * 0.55, h * 0.55, h * 0.65), (0, 0, 7.1 * h), 1, 8)
    for x, up in ((1, lift), (-1, -1.2)):
        m.tube(
            [
                (x * h, 0, 6 * h),
                (x * h * (1 + 1.6 * math.cos(up)), -0.3 * h, 6 * h + 2.4 * h * math.sin(up)),
            ],
            h * 0.27,
            1,
            5,
        )
    for k in range(7):
        a = math.pi * (0.1 + 0.8 * k / 6)
        m.ball(
            (h * 0.16, h * 0.12, h * 0.8),
            (math.cos(a) * h * 1.1, 0.2 * h, 7.4 * h + math.sin(a) * h * 1.2),
            2,
            5,
            tilt=math.pi / 2 - a,
        )
    return s.mesh(m, (robe, skin, plume))


folk = [
    mexica(a, b, c)
    for a, b, c in (
        (lime, jade, -1.2),
        (red, gold, 0.7),
        (blue, lime, -1.2),
        (thatch, red, 0.3),
        (lime, blue, -0.2),
    )
]
for x, y, k in ((-1.6, -6, 1), (1.4, -2, 3), (-0.8, 3, 1), (2, 7, 3)):
    s.put("land", folk[k], spot + rotation(facing(345, 0.5)) @ (x, y, 0), dice.rand() * 6, 1.35)
s.put(
    "land",
    s.mesh(Shape().ball(0.4), s.look("rubber", "1A1412", "3A2A22", 3)),
    spot + rotation(facing(345, 0.5)) @ (0.4, -3.4, 2.4),
)

# --- The rack of skulls, a stone of the sun on the ground, braziers.
rack = Shape().box((9, 2, 1.2))
for x in np.linspace(-4.2, 4.2, 8):
    rack.box((0.25, 0.25, 5.2), (x, 0, 1.0), 1)
for z in (2.0, 3.0, 4.0, 5.0):
    rack.box((8.8, 0.12, 0.12), (0, 0, z), 1)
    for x in np.linspace(-3.9, 3.9, 15):
        rack.ball((0.24, 0.26, 0.28), (x, -0.05, z), 2, 7)
s.put("land", s.mesh(rack, (stone, plank, lime)), stand(205, 25, -0.1), facing(205, 0.3))
for column_, far in ((66, 18), (98, 15), (172, 15), (232, 19), (308, 19), (996, 18)):
    bowl = (
        Shape()
        .lathe([(0.7, 0), (0.5, 0.4), (0.45, 1.2), (0.95, 1.9), (0.95, 2.1)], 12)
        .lathe([(0.7, 1.9), (0.8, 2.5), (0.3, 3.2), (0.01, 3.9)], 8, look=1)
    )
    spot = stand(column_, far)
    s.put("land", s.mesh(bowl, (stone, fire)), spot)
    s.lamp(spot + (0, 0, 3), 150, (1, 0.5, 0.2), 0.4)

# --- The causeway over the lake, its bridges, canoes and gardens.
road = Shape()
for k in range(60):
    if k % 15 == 9:
        for y in (-2.5, 2.5):
            road.box((6.4, 0.3, 0.3), (k * 6 + 3, y, 1.0), 1)
        road.box((6.4, 5.4, 0.2), (k * 6 + 3, 0, 0.9), 1)
        continue
    road.box((6.05, 7, 3), (k * 6 + 3, 0, -2.0), 0)
    for y in (-3.4, 3.4):
        road.box((6.05, 0.5, 0.5), (k * 6 + 3, y, 1.0), 2)
s.put(
    "land",
    s.mesh(road, (stone, plank, lime)),
    at(462, 22, -EYE + 0.4),
    facing(462, -math.pi / 2) + math.pi + 0.0,
)
for k in range(22):
    far = 30 + dice.rand() * 90
    s.put(
        "land",
        folk[k % 5],
        at(462 + dice.randn() * 60 / far * 3, far, -EYE + 1.4),
        dice.rand() * 6,
        1.3,
    )
corn, tint = grass(
    [(x, y, 0) for x in np.linspace(-8, 8, 26) for y in (-1.1, 0, 1.1)],
    1.7,
    6,
    [rgb(c) for c in ("4E8A2E", "86B03E", "D8C04A")],
    0.09,
    4,
)
green = s.look("green", "D0D0D0", "FFFFFF", 0.6, tinted=True, bump=0, glow=0.2)
corn = s.mesh(corn, green, tint)
bed = Shape().box((18, 3.6, 1.0), look=0)
for x in np.linspace(-8.8, 8.8, 16):
    for y in (-1.8, 1.8):
        bed.box((0.2, 0.2, 1.4), (x, y, 0), 1)
bed = s.mesh(bed, (s.look("mud", "4A3A24", "6E5A34", 1), plank))
willow = []
for k in range(3):
    ends = np.stack([dice.randn(40) * 0.35, dice.randn(40) * 0.35, np.linspace(1.6, 9, 40)], 1)
    crown, tint = leaves(
        ends, 0.75, 3200, 0.2, k, [rgb(c) for c in ("2A5A2E", "5E9A3A", "B0CC5A")], 0.9
    )
    crown.lathe([(0.2, 0), (0.12, 3)], 6)
    willow.append(s.mesh(crown, green, np.concatenate([tint, np.full((12, 3), 0.15)])))
for i in range(11):
    for j in range(5):
        column_, far = 525 + i * 14 + dice.randn() * 2, 36 + j * 15 + i % 2 * 5
        spot, tilt = at(column_, far, -EYE - 0.4), facing(575, 0.35)
        s.put("land", bed, spot, tilt, 0.8)
        s.put("land", corn, spot + (0, 0, 0.75), tilt, 0.8)
        for x in (-6.4, 0, 6.4):
            if dice.rand() < 0.75:
                s.put(
                    "land",
                    willow[(i + j) % 3],
                    spot + rotation(tilt) @ (x, 1.6, 0.4),
                    x,
                    0.55 + dice.rand() * 0.35,
                )
boat = Shape()
hull = np.array(
    [
        [
            (
                t * 3.4,
                0.5 * (1 - abs(t) ** 3) * math.sin(a) + 0,
                0.42 - 0.5 * math.cos(a) * (1 - abs(t) ** 4) + 0.35 * abs(t) ** 4,
            )
            for a in np.linspace(-math.pi / 2, math.pi / 2, 9)
        ]
        for t in np.linspace(-1, 1, 15)
    ]
)
boat.sheet(hull, 0)
for k, x in enumerate((-1.4, -0.6, 0.2)):
    boat.ball((0.32, 0.3, 0.26), (x, 0, 0.45), 1 + k % 3, 7)
boat = s.mesh(boat, (plank, red, gold, jade))
for k in range(17):
    column_, far = 500 + dice.rand() * 165, 29 + dice.rand() * 36
    spot, way = at(column_, far, -EYE - 0.1), dice.rand() * 6
    s.put("land", boat, spot, way, 1.15)
    s.put("land", folk[k % 5], spot + rotation(way) @ (1.9, 0, 0.3), way, 1.05)

# --- The eagle on its cactus with a snake: here the city was to stand.
isle = stand(700, 19, -0.3)
s.put("land", s.mesh(boulder((3.0, 2.6, 1.7), 5), stone), isle)
nopal = Shape()
pads = [((0, 0, 1.4), 1.0, 0)]
for (x, y, z), r, lean in (
    ((0, 0, 2.0), 0.95, 0),
    ((-0.95, 0.1, 3.0), 0.85, -0.5),
    ((0.95, -0.1, 3.1), 0.85, 0.5),
    ((0, 0, 3.7), 0.9, 0),
    ((-1.7, 0, 4.1), 0.7, -0.6),
    ((1.75, 0, 4.2), 0.7, 0.6),
    ((-0.6, 0, 4.8), 0.6, -0.3),
):
    nopal.ball((r * 0.72, 0.2, r), (x, y, z), 0, 14, 0, lean)
    for k in range(4):
        a = (k - 1.5) * 0.55 + lean
        nopal.ball(
            (0.13, 0.13, 0.2), (x + math.sin(a) * r * 0.95, y, z + math.cos(a) * r * 1.02), 1, 6
        )
s.put(
    "land",
    s.mesh(nopal, (s.look("nopal", "2E7A4A", "6EB05A", 2), red)),
    isle,
    facing(700, 0.1),
    1.15,
)
eagle = (
    Shape()
    .ball((0.42, 0.45, 0.8), (0, 0, 0.9))
    .ball((0.27, 0.32, 0.3), (0.05, -0.15, 1.85))
    .lathe([(0.13, 0), (0.01, 0.42)], 6, (0.05, -0.4, 1.78), 1, True, 0, 1.57)
)
for side in (-1, 1):
    for k in range(7):
        a = 0.15 + k * 0.2
        tip = (side * (0.5 + 2.4 * math.cos(a)), 0.1, 1.2 + 2.4 * math.sin(a))
        eagle.tube(
            [(side * 0.3, 0.1, 1.25), ((side * 0.3 + tip[0]) / 2, 0.1, (1.5 + tip[2]) / 2), tip],
            (0.24, 0.2, 0.07),
            0,
            6,
        )
eagle.tube([(0, 0.3, 0.4), (0, 0.6, -0.3)], (0.3, 0.42), 0, 7)
for x in (-0.18, 0.18):
    eagle.tube([(x, -0.05, 0.4), (x, -0.1, -0.1)], 0.1, 1, 5)
w = np.linspace(0, 1, 26)
eagle.tube(
    np.stack(
        [0.2 + w * 1.5 - 0.2, -0.55 - 0.2 * np.sin(w * 9), 1.75 - w * 1.6 + 0.25 * np.sin(w * 13)],
        1,
    ),
    0.09,
    2,
    6,
)
s.put(
    "land",
    s.mesh(eagle, (s.look("feather", "3A2416", "7A5230", 3), gold, jade)),
    isle + (0, 0, 5.9),
    facing(700, 0.15),
    0.95,
)

# --- Houses, awnings of the market and lesser temples.
small = [
    s.mesh(
        pyramid(12, 3, 7, False, 0.5)
        .box((4, 3.4, 3), (0, 0.6, 7), 5)
        .box((1.4, 0.3, 2), (0, -1.2, 7), 6)
        .box((4.2, 3.6, 1.8), (0, 0.6, 10), 3 + k, top=0.8),
        main,
    )
    for k in range(2)
]
for k, (column_, far) in enumerate(
    ((36, 58), (312, 70), (760, 52), (935, 60), (990, 44), (1048, 52), (20, 78), (820, 74))
):
    s.put(
        "land",
        small[k % 2],
        stand(column_, far, -0.2),
        facing(column_, dice.randn() * 0.2),
        1.0 + (k % 3) * 0.12,
    )
homes = []
for k in range(5):
    house = (
        Shape()
        .box((5 + dice.rand() * 3, 4.4, 2.8), look=0)
        .box((1.0, 4.5, 1.9), (dice.randn() * 0.8, 0, 0), 2)
    )
    if k % 2:
        house.box((3, 3, 2.2), (1, 0.4, 2.8), 0)
    house.box((5.3, 4.6, 0.25), (0, 0, 2.5), 1)
    homes.append(s.mesh(house, (lime, (red, blue, thatch, gold, jade)[k], dark)))
for k in range(210):
    column_, far = dice.rand() * ROUND, 48 + dice.rand() * 40
    if (
        off(column_, 575) < 140
        or off(column_, 135) < 48
        or off(column_, 262) < 20
        and far < 60
        or off(column_, 372) < 34
        and far < 60
    ):
        continue
    s.put(
        "land",
        homes[k % 5],
        stand(column_, far, -0.1),
        facing(column_, dice.randint(4) * math.pi / 2 + 0.2),
        0.9,
    )
stalls = []
for color in ("C83A2A", "E0A030", "2E8AA0", "F0E4C8", "7A3E8A"):
    stall = Shape()
    for x in (-1.6, 1.6):
        for y in (-1.2, 1.2):
            stall.tube([(x, y, 0), (x, y, 2.3 + (y > 0) * 0.5)], 0.07, 1, 5)
    stall.add(
        [(-1.9, -1.6, 2.2), (1.9, -1.6, 2.2), (1.9, 1.6, 2.9), (-1.9, 1.6, 2.9)], [(0, 1, 2, 3)], 0
    )
    stall.box((3.2, 1.6, 0.6), (0, -0.2, 0), 1)
    for j in range(12):
        stall.ball(0.2, (dice.rand() * 2.8 - 1.4, dice.rand() * 1.2 - 0.8, 0.72), 2 + j % 3, 6)
    stalls.append(s.mesh(stall, (s.look("awning" + color, color, None, 1), plank, red, gold, jade)))
for k in range(34):
    column_, far = 795 + dice.randn() * 24, 21 + dice.rand() * 18
    s.put("land", stalls[k % 5], stand(column_, far), facing(column_, dice.randn() * 0.3), 1.05)
for k in range(110):
    middle, wide, near_ = ((795, 26, 18), (150, 60, 17), (950, 50, 18), (260, 40, 20))[k % 4]
    s.put(
        "land",
        folk[k % 5],
        stand(middle + dice.randn() * wide, near_ + dice.rand() * 16),
        dice.rand() * 6,
        1.25,
    )

# --- Eagle and jaguar of stone, an old ceiba, agaves, marigolds.
drum = Shape().lathe([(1.9, 0), (1.9, 0.9)], 30, look=0, smooth=False)
for k in range(16):
    a = k / 16 * math.tau
    drum.box((0.35, 0.2, 0.5), (math.cos(a) * 1.9, math.sin(a) * 1.9, 0.2), 1, a + math.pi / 2)
for k in range(8):
    a = k / 8 * math.tau
    drum.lathe(
        [(0.32, 0), (0.02, 1.1)],
        3,
        (math.cos(a) * 0.7, math.sin(a) * 0.7, 0.92),
        2,
        False,
        a,
        math.pi / 2,
    )
drum.lathe([(0.6, 0.9), (0.55, 1.1)], 16, look=2)
s.put("land", s.mesh(drum, (stone, red, gold)), stand(135, 13.2), facing(135))
cat = (
    Shape()
    .box((3.4, 1.5, 0.9))
    .ball((1.35, 0.6, 0.62), (0, 0, 1.6))
    .ball((0.55, 0.5, 0.5), (1.4, 0, 1.95))
)
for x in (-0.9, 1.0):
    for y in (-0.4, 0.4):
        cat.tube([(x, y, 1.4), (x + 0.35, y, 0.95)], 0.24, 0, 6)
for y in (-0.3, 0.3):
    cat.ball(0.16, (1.35, y, 2.42), 0, 6).ball(0.1, (1.82, y * 0.6, 2.08), 1, 6)
cat.tube([(-1.2, 0, 1.7), (-2.0, 0.2, 1.4), (-2.3, 0.3, 2.1)], 0.15, 0, 6)
cat = s.mesh(cat, (s.look("jaguar", "A8622A", "E0A04A", 2.6, contrast=(0.47, 0.5)), jade))
for column_, turn_ in ((46, -0.4), (216, math.pi + 0.4), (1010, 0.1)):
    s.put("land", cat, stand(column_, 13.5, -0.05), facing(column_, turn_), 0.95)
wood, path = trunk(17, 1.7, 21, 0.03, 9)
ends = boughs(wood, path, 9, 22, 10, start=0.72, up=0.35, forks=4)
crown, tint = leaves(
    ends,
    2.4,
    42000,
    0.24,
    4,
    [rgb(c) for c in ("1E4A1E", "4A8A2E", "A0C048", "F0E88A")],
    0.6,
    (0.4, 0, 0.8),
)
spot = stand(885, 27, -0.3)
s.put(
    "land",
    s.mesh(wood, s.look("ceiba", "6E6250", "AC9C7C", 1.2, stretch=(2, 2, 0.5), bump=0.7)),
    spot,
)
s.put("land", s.mesh(crown, green, tint), spot)
agave = Shape()
for k in range(22):
    a, up = k * 2.4, 0.25 + 0.05 * k
    way = np.array((math.cos(a) * math.cos(up), math.sin(a) * math.cos(up), math.sin(up)))
    agave.tube([(0, 0, 0), way * 0.75, way * 1.6 + (0, 0, 0.1)], (0.17, 0.2, 0.01), 0, 5)
agave = s.mesh(agave, s.look("agave", "4E8A7A", "96C4A0", 1.5))
for k in range(22):
    column_, far = ((880, 60), (1010, 40), (690, 16), (330, 20))[k % 4]
    s.put(
        "land",
        agave,
        stand(column_ + dice.randn() * far, 12 + dice.rand() * 12),
        dice.rand() * 6,
        0.7 + dice.rand() * 0.7,
    )
palm, path = trunk(8, 0.3, 33, 0.12, 5)
for k in range(15):
    a, up = k * 2.4, 0.7 - 0.07 * k
    t = np.linspace(0, 1, 9)
    x, z = t * 3.6, np.sin(up) * t * 3.4 - t**2 * 2.4
    line = np.stack([np.cos(a) * x, np.sin(a) * x, z], 1) + path[-1]
    side = np.array((-math.sin(a), math.cos(a), 0))
    for u, v in zip(line[:-1], line[1:]):
        for q in (-1, 1):
            palm.add([u, v, (u + v) / 2 + side * q * 0.75 - (0, 0, 0.35)], [(0, 1, 2)], 1)
palm = s.mesh(palm, (plank, s.look("frond", "3E7A2E", "8EB448", 1, glow=0.15)))
for column_, far, size in (
    (720, 28, 1.0),
    (735, 34, 1.2),
    (850, 22, 0.9),
    (930, 30, 1.2),
    (950, 24, 0.9),
    (1070, 30, 1.0),
    (330, 27, 0.9),
    (8, 26, 1.0),
    (676, 27, 0.9),
    (905, 40, 1.3),
    (865, 44, 1.2),
):
    s.put("land", palm, stand(column_, far, -0.1), column_, size)

# --- Close by: marigolds for the dead, agaves, reeds.
flower = Shape().tube([(0, 0, 0), (0.02, 0, 0.7)], 0.03, 1, 4)
for k in range(12):
    flower.ball(
        0.075,
        (
            math.cos(k * 2.4) * 0.12 * (k / 12) ** 0.5,
            math.sin(k * 2.4) * 0.12 * (k / 12) ** 0.5,
            0.78 - k * 0.006,
        ),
        0,
        5,
    )
flowers = [
    s.mesh(flower, (s.look(f"petal{k}", a, b, 6, glow=0.1), s.look("stem", "4E7A2E")))
    for k, (a, b) in enumerate((("E07A14", "FFB030"), ("E8A81E", "FFE070")))
]
for k in range(170):
    s.put(
        "near",
        flowers[k % 2],
        (*at((k % 9) * 120 + 20 + dice.randn() * 22, 5.2 + dice.rand() * 1.2)[:2], -6.1),
        dice.rand() * 6,
        0.9 + dice.rand() * 0.6,
    )
blades, tint = grass(
    [(*at(dice.rand() * ROUND, 5.3 + dice.rand())[:2], -6.2) for _ in range(1000)],
    0.8,
    5,
    [rgb(c) for c in ("5E7A2E", "8E9E3E", "C8B85A")],
    0.04,
    4,
)
s.put("near", s.mesh(blades, green, tint))
for k in range(14):
    s.put(
        "near", agave, (*at(k * 77 + 60 + dice.randn() * 10, 5.6)[:2], -6.1), dice.rand() * 6, 0.62
    )

# --- Dawn, with a column of smoke from the mountain that smokes.
cloud = s.look("cloud", "E8B48A", "FFE0B8", grain=0.1, rough=1, bump=0, glow=0.22, fog=False)
clouds(
    s,
    "sky",
    cloud,
    (
        (40, 236, 130, 0.16),
        (330, 190, 150, 0.2),
        (420, 244, 120, 0.1),
        (610, 60, 140, 0.25),
        (780, 226, 170, 0.18),
        (930, 130, 150, 0.25),
        (1030, 246, 110, 0.1),
        (250, -60, 150, 0.3),
        (720, -100, 150, 0.3),
        (850, 20, 100, 0.2),
    ),
    31,
    46,
)
smoke = s.look("smoke", "8A7A78", "D8BCA0", grain=0.08, rough=1, bump=0, glow=0.15, fog=False)
clouds(
    s,
    "sky",
    smoke,
    ((524, 170, 26, 0.8), (534, 146, 38, 0.8), (550, 118, 54, 0.7), (574, 90, 72, 0.6)),
    51,
    40,
)
dawn = heaven(
    (
        (-160, "2E5E74"),
        (0, "4E8A90"),
        (130, "8EB49A"),
        (230, "E0C890"),
        (300, "FBD28C"),
        (480, "FBD28C"),
    ),
    ((232, 262, 120, "FFF0B8", 0.75), (232, 262, 300, "FFC880", 0.3)),
)
s.render(
    ("sky", "far", "land", "near"),
    after=lambda name, image, mask: over(image, mask, dawn) if name == "sky" else (image, mask),
    color=1.15,
    thin=("land", "near"),
)
