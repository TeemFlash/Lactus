"""Olympus above the clouds, in the light of the owner's picture of a golden
temple: every crag that stands out of the sea of cloud is a place of its own.
The temple of Zeus over its terraces, the round temple of Hestia with the
hearth, Zeus on his throne after the statue of Phidias, the hall where the gods
feast, the snowy summit far away, and the gate of clouds that the Horae keep."""

from kit import *
from parts import *

s = Scene(
    "olympus",
    (640, 0.75, 3.2, (1, 0.88, 0.68), 0.03),
    (900, "F6D6A0", "A9C3D8"),
    300,
    (0.5, 0.56, 0.72),
    1.05,
)
s.fill(120, 0.5, 1.6)
dice = np.random.RandomState(4)

marble = s.look("marble", "D9CBB4", "FFF6E4", 0.25, bump=0.15)
shade = s.look("shade", "8C6A50", "A88462", 0.3, bump=0.1)
gold = s.look("gold", "D89A2E", "FFD470", 0.4, rough=0.45, bump=0.1)
roof = s.look("roof", "B8742E", "DC9A42", 0.5, bump=0.2)
blue = s.look("blue", "2E5A94", "4678B4", 0.5, bump=0.1)
dark = s.look("dark", "4A3024", "5C3E2C", 0.5, bump=0)
rock = s.look("rock", "7E7480", "C2B2A6", 0.06, bump=0.7, stretch=(1, 1, 0.45))
green = s.look("green", "3E6A34", "7CA048", 0.5, bump=0.4)
cypress = s.look("cypress", "28503A", "4C7C44", 0.8, bump=0.4)
fall = s.look("fall", "D4ECF8", "FFFFFF", 0.5, bump=0, glow=0.25, stretch=(3, 3, 0.1))
flame = s.look("flame", "FF9A28", "FFE478", 0.6, glow=2.5, bump=0)
snow = s.look("snow", "FFFFFF", "FFFFFF", 0.01, tinted=True, bump=0.3)
temple_looks = [marble, roof, gold, shade, blue, gold, dark]


def crag(column, far, top, r, seed, down=95):
    return crag_on(s, "land", rock, green, column, far, top, r, seed, down)


def trees(column, far, top, spots):
    for x, y, high in spots:
        shape = Shape().lathe([(high * 0.03, 0), (high * 0.03, high * 0.2)], 6)
        shape.lathe(
            [(high * 0.07, high * 0.1), (high * 0.14, high * 0.32), (high * 0.1, high * 0.68)]
            + [(0.02, high)],
            10,
        )
        s.put("land", s.mesh(shape, cypress), beside(column, far, x, y, top))


def olives(column, far, top, spots):
    for x, y, size in spots:
        shape = Shape().tube([(0, 0, 0), (size * 0.15, 0, size)], size * 0.14, 1, 6)
        for a, b, c in ((-0.5, 1.3, 0.7), (0.55, 1.35, 0.65), (0.05, 1.8, 0.75)):
            shape.ball((size * c, size * c, size * c * 0.7), (a * size, 0, b * size), 0, 12)
        s.put("land", s.mesh(shape, [green, dark]), beside(column, far, x, y, top))


def figure(column, far, x, y, z, high, seed=0, **way):
    """A gilded statue on its plinth."""
    base = high * 0.34
    plinth = Shape().box((high * 0.55, high * 0.55, base * 0.8))
    plinth.box((high * 0.68, high * 0.68, base * 0.2), (0, 0, base * 0.8))
    spot = beside(column, far, x, y, z)
    s.put("land", s.mesh(plinth, marble), spot, facing(column))
    body = s.put(
        "land",
        s.mesh(person(high, 0, 0, gold=0, **way), gold),
        spot + (0, 0, base),
        facing(column, 0.25 * (-1) ** seed),
    )
    s.melt(body, high / 34, 2)


# --- The temple of Zeus on its crag, and two terraces below it.
C, D = 118, 236
crag(C, D, 26, 84, 3, 190)
s.put(
    "land",
    s.mesh(temple(6, 6, 46, steps=3), temple_looks),
    beside(C, D, 0, -4, 26),
    facing(C, 0.12),
)
terrace = Shape()
terrace.box((92, 40, 26), (0, 0, -26), 0)
terrace.box((98, 45, 3), (0, 0, -2), 0)
for k in range(9):
    terrace.box((22, 3 * (9 - k), 26 / 9), (0, -20 - 1.5 * (9 - k), -26 + 26 / 9 * k), 0)
for x in (-37, -21, 21, 37):
    terrace.box((7, 1, 16), (x, -20, -24), 1)
s.put("land", s.mesh(terrace, [marble, dark]), beside(C, D, 0, 70, -10), facing(C, 0.06))
figure(C, D, -36, 74, -8, 25, 0, arm=0.9, staff=29)
figure(C, D, 36, 74, -8, 25, 1)
trees(C, D, 26, [(-68, 14, 30), (-58, 34, 22), (69, 16, 28)])

# --- Hestia: a round temple with the hearth of the gods in it.
C, D = 352, 150
crag(C, D, 12, 30, 8)
round_house = Shape()
for k in range(3):
    round_house.lathe([(22 - k * 1.8, k * 1.4), (22 - k * 1.8, k * 1.4 + 1.4)], 40, smooth=False)
post = pillar(20, 1.5)
for k in range(12):
    way = k / 12 * math.tau + 0.13
    round_house.join(post, (math.cos(way) * 16, math.sin(way) * 16, 4.2), look=0)
round_house.lathe([(18.5, 24.2), (18.5, 26.4)], 40, look=0, smooth=False)
round_house.lathe([(18.2, 26.4), (18.2, 27.8)], 40, look=4, smooth=False)
round_house.lathe([(19.4, 27.8), (19.2, 28.6), (14, 34), (7, 37.6), (0.6, 39)], 40, look=1)
round_house.ball((1.8, 1.8, 2.4), (0, 0, 40.5), 2)
round_house.lathe([(1.5, 4.2), (2, 8), (4, 9.6), (4, 10.4)], 16, look=2)
round_house.lathe([(2.6, 10.4), (3, 13), (1.6, 17), (0.1, 21)], 10, look=7)
s.put(
    "land",
    s.mesh(round_house, temple_looks + [flame]),
    beside(C, D, 0, 0, 12),
    facing(C),
)
trees(C, D, 12, [(-26, 4, 15), (26, 6, 12)])
s.lamp(beside(C, D, 0, 3, 26), 9000, (1, 0.6, 0.25), 2)

# A stream leaps off a rock of olives.
C, D = 446, 175
crag(C, D, -6, 27, 21)
olives(C, D, -6, [(-14, 8, 7), (12, 10, 8), (2, -4, 9)])
water = Shape()
drop = np.linspace(0, 1, 16)
for x, wide in ((-3, 2.6), (1.2, 3.2)):
    for k in range(15):
        a, b = drop[k], drop[k + 1]
        corners = [(x - wide, a), (x + wide, a), (x + wide * 1.15, b), (x - wide * 1.15, b)]
        water.add([(u, -2 - 7 * v**0.4, -78 * v) for u, v in corners], [(3, 2, 1, 0)], 0, True)
s.put("land", s.mesh(water, fall), beside(C, D, 0, 24, -5), facing(C))

# --- Zeus on his throne, the staff in one hand and Nike on the other.
C, D = 560, 128
crag(C, D, 2, 32, 13)
throne = Shape()
for k in range(3):
    throne.box((34 - k * 4, 30 - k * 4, 2.6), (0, 0, k * 2.6), 0)
throne.box((17, 13, 9), (0, 2, 7.8), 1)
throne.box((17, 2.6, 33), (0, 8, 7.8), 1)
throne.box((19, 3.2, 2), (0, 8, 40.8), 2)
for x in (-8, 8):
    throne.box((2.2, 12, 5.5), (x, 2, 16.8), 2)
    throne.ball((1.7, 1.7, 1.9), (x, 8, 44.6), 2)
s.put("land", s.mesh(throne, [marble, shade, gold]), beside(C, D, 0, 0, 2), facing(C, 0.2))
zeus = Shape()
zeus.ball((7, 5, 8.5), (0, 1, 26.5), 0, 16)
zeus.ball((8.4, 4.4, 3.2), (0, 1, 32), 0, 16)
for x in (-1, 1):
    zeus.tube(
        [(3.4 * x, -1, 20), (3.8 * x, -10, 20), (3.8 * x, -10.5, 8.5)], (4.2, 3.8, 2.6), 0, 12
    )
zeus.ball((3, 3.2, 4), (0, -0.6, 39), 0, 14)
zeus.ball((2.7, 2.5, 3.6), (0, -2.6, 36), 0, 12)
zeus.tube([(-8, 1, 32), (-11, -4, 27), (-12.5, -8, 31)], (2.3, 1.9, 1.5), 0, 10)
zeus.tube([(8, 1, 32), (12, -3, 29), (13.5, -8, 31)], (2.3, 1.9, 1.5), 0, 10)
seat = beside(C, D, 0, 0, 2)
s.melt(s.put("land", s.mesh(zeus, gold), seat, facing(C, 0.2)), 0.55, 3)
staff = Shape().tube([(-12.5, -9, 7), (-12.5, -9, 47)], 0.7, 0, 8)
staff.ball((1.9, 1.9, 1.9), (-12.5, -9, 48), 0)
staff.join(person(9, 0, 0), (13.5, -8, 32.5))
for x in (-1, 1):
    staff.slab([(0, 0), (x * 4.4, 3.4), (x * 3.4, -1.6)], 0.5, (13.5, -7, 38), 0)
s.put("land", s.mesh(staff, gold), seat, facing(C, 0.2))
trees(C, D, 2, [(-27, 4, 13), (27, 0, 15)])

# --- The hall of the gods: a long colonnade over a stair.
C, D = 724, 150
crag(C, D, -2, 52, 17)
hall = Shape()
for k in range(5):
    hall.box((84 - k * 2.4, 30 - k * 2.4, 1.7), (0, 0, k * 1.7), 0)
post = pillar(17, 1.4)
for k in range(11):
    hall.join(post, (-36 + k * 7.2, -9, 8.5), look=0)
hall.box((74, 14, 17), (0, 2, 8.5), 3)
for k in range(5):
    hall.box((4.4, 0.6, 12), (-28.8 + k * 14.4, -5.2, 8.5), 6)
hall.box((78, 24, 2.2), (0, 0, 25.5), 0)
hall.box((77, 23.4, 2), (0, 0, 27.7), 4)
hall.box((80, 25.4, 1.2), (0, 0, 29.7), 0)
hall.slab([(-40, 0), (40, 0), (36, 5.5), (-36, 5.5)], 21, (0, 0, 30.9), 1)
for x in (-39, 0, 39):
    hall.lathe([(0.8, 0), (1.9, 1.7), (0.8, 3.6), (0.1, 6)], 8, (x, -10, 31), 2)
s.put("land", s.mesh(hall, temple_looks), beside(C, D, 0, 0, -2), facing(C, -0.16))
olives(C, D, -2, [(-46, 16, 7), (45, 14, 6)])

# --- The gate of clouds, with a stair that climbs out of them.
C, D = 962, 112
crag(C, D, -8, 34, 29)
gate = Shape()
for x in (-1, 1):
    gate.box((9, 9, 30), (x * 13, 0, 0), 0, top=0.94)
    gate.box((11, 11, 3), (x * 13, 0, 30), 0)
    for y in (-5.2,):
        gate.join(pillar(28, 1.5), (x * 9.4, y, 0), look=0)
        gate.join(pillar(28, 1.5), (x * 16.6, y, 0), look=0)
    # The doors stand open.
    gate.box((7.4, 0.9, 26), (x * 5.6, 4 + 3, 0), 2, turn=x * 0.95)
gate.box((40, 13, 3), (0, 0, 33), 0)
gate.box((39, 12.6, 2.4), (0, 0, 36), 4)
gate.box((42, 14, 1.4), (0, 0, 38.4), 0)
gate.slab([(-21, 0), (21, 0), (0, 8.5)], 12, (0, 0, 39.8), 1)
gate.lathe([(3.4, 0), (3.4, 0.9)], 20, (0, -6.6, 43), 2, tilt=0)
for x, z in ((-21, 40.5), (0, 48.6), (21, 40.5)):
    gate.lathe([(0.7, 0), (1.7, 1.6), (0.7, 3.4), (0.1, 5.4)], 8, (x, -5, z), 2)
s.put("land", s.mesh(gate, temple_looks), beside(C, D, 0, 0, -8), facing(C))
stair = Shape()
for k in range(16):
    stair.box((22, 3.2, 40), (0, -8 - k * 2.9, -40 - k * 2.0), 0)
s.put("land", s.mesh(stair, marble), beside(C, D, 0, 0, -8), facing(C))
figure(C, D, -26, 12, -8, 12, 0, arm=0.7, staff=14)
figure(C, D, 26, 12, -8, 12, 1)


# --- The summit of the mountain itself, white and far.
def summit(x, y):
    column, far = np.arctan2(x, y) % math.tau / math.tau * ROUND, np.hypot(x, y)
    z = np.full(x.shape, -900.0)
    for middle, away, high, wide in (
        (842, 2300, 1080, 560),
        (884, 2500, 760, 520),
        (802, 2500, 620, 500),
        (268, 2700, 560, 520),
        (240, 2900, 420, 480),
        (640, 2900, 480, 560),
    ):
        spot = at(middle, away)
        d = np.hypot(x - spot[0], y - spot[1])
        cone = high + 500 - d / wide * 900
        cone += (ridged(x / 420, y / 420, middle, 5) - 0.5) * np.minimum(d + 60, 420) * 1.1
        z = np.maximum(z, cone - 500)
    return z


def stones(x, y, z, slope):
    bare = smooth(rough(x / 160, y / 160, 5) * 260 + 330 - z + slope * 420, 120, 320)[..., None]
    return rgb("FFF8F0") * (1 - bare) + rgb("8A86A2") * bare


s.land("far", summit, stones, snow, 1500, 3600, 240, 1620)

CLOUD = ("FFFBEA", "FFE9BC", "F6C892", "DB9C86", "A8789A")
FARTHER = ("FFF4D6", "FBDDA8", "EBBE94", "CFA0A0")
sky = heaven(
    [(-160, "3E78B4"), (0, "6FA6CE"), (140, "B4CCD0"), (240, "F4DDAE"), (330, "FFE6B0")],
    [(268, 226, 120, "FFF6D0", 0.85), (268, 226, 26, "FFFFFF", 0.9)],
)
white = s.look("white", "FFF6E0", "FFF8E8")
clouds(
    s,
    "sky",
    white,
    [
        (24, 60, 110, 0.6),
        (236, 118, 86, 0.4),
        (420, 40, 150, 0.62),
        (500, 170, 90, 0.35),
        (650, 96, 120, 0.55),
        (800, 26, 90, 0.4),
        (906, 130, 130, 0.6),
        (1030, 190, 80, 0.3),
    ],
    3,
)


def after(name, image, mask):
    if name == "sky":
        return over(image, mask, sky)
    if name == "far":
        return cloud_sea(image, mask, FARTHER, 294, 10, 3, 11)
    if name == "land":
        return cloud_sea(image, mask, CLOUD, 368, 19, 3, 5)
    return cloud_sea(image, mask, CLOUD, 436, 30, 2, 23)


s.puffy = True
s.render(("sky", "far", "land", "near"), after=after, style=dabs(5, 2, 9, ("sky", "far")),
    color=1.12)
