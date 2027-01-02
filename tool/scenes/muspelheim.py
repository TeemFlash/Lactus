"""Muspelheim, the first of the worlds, after Snorri: Surt at its border with
the sword that will burn everything, the sons of Muspell on their horses, the
ship Naglfar on a sea of melt, a mountain that burns, falls of fire, pillars of
basalt and trees that burn without burning down."""

from norse import *

s = Scene(
    "muspelheim",
    (640, 0.25, 0.8, (1, 0.45, 0.2), 0.1),
    (900, "8A1634", "2A0618"),
    300,
    (0.46, 0.10, 0.20),
    0.6,
)
EYE = 8
dice = np.random.RandomState(74)


def peaks(x, y):
    column, far = around(x, y)
    z = (ridged(x / 520, y / 520, 73, 6, 0.46) * 1.5 - 0.42).clip(0) * 330 * smooth(far, 170, 480)
    z = z * (1 - 0.7 * smooth(off(column, 610), 130, 70))
    # The mountain that burns, with a bowl in its head.
    q = at(46, 420)
    d = np.hypot(x - q[0], y - q[1])
    cone = 235 * np.clip(1 - d / 250, 0, 1) ** 1.5 + rough(x / 40, y / 40, 6) * 7
    cone = np.where(d < 30, np.minimum(cone, 178 + d * 0.35), cone)
    return np.maximum(z, np.where(d < 250, cone, 0)) - 14


def burnt(x, y, z, slope):
    color = fade(rgb("2A0A1C"), rgb("7A2A44"), smooth(rough(x / 26, y / 26, 12), -0.4, 0.6))
    q = at(46, 420)
    dx, dy = x - q[0], y - q[1]
    d = np.hypot(dx, dy)
    way = np.arctan2(dy, dx) + 0.22 * np.sin(d / 19)
    streams = np.exp(
        -((np.abs(np.sin(way * 4.5 + noise(x / 60, y / 60, 5))) * d / 9) ** 2)
    ) * smooth(d, 215, 175)
    seams = np.exp(-np.abs(noise(x / 34, y / 34, 77)) * 34) * (z < 60) * 0.8
    lit = np.clip(streams + seams + (d < 25), 0, 1)
    return fade(color, rgb("FF7A1C") * 5, lit)


s.land(
    "far",
    peaks,
    burnt,
    s.look("rock", "E0E0E0", "FFFFFF", 0.05, tinted=True, bump=0.6, glow=0.32),
    170,
    1500,
    380,
    2160,
)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.7 + rough(x / 14, y / 14, 3, 5) * 1.5 * smooth(far, 5, 22)
    z = z + smooth(far, 60, 170) * ridged(x / 40, y / 40, 5, 4) * 12
    sea = smooth(off(column, 610), 118, 88) * smooth(far, 17, 21)
    line = 24 + 3 * np.sin(column / 34)
    river = np.exp(-(((far - line) / 2.6) ** 4)) * (1 - 0.0 * far)
    down = np.maximum(sea, river * (1 - smooth(off(column, 128), 34, 24)))
    return z * (1 - down) + (-EYE - 2.4) * down


def cinder(x, y, z, slope):
    color = fade(rgb("240A18"), rgb("742C44"), smooth(rough(x / 5, y / 5, 9), -0.5, 0.6))
    crack = np.exp(-np.abs(noise(x / 6 + 4, y / 6, 21)) * 30) * (noise(x / 16, y / 16, 22) > 0.0)
    return fade(color, rgb("FF6A14") * 3.4, crack * 0.9)


ash = s.look("ash", "B0B0B0", "FFFFFF", 0.9, tinted=True, bump=1.1, glow=0.3)
s.land("land", ground, cinder, ash, 4, 220, 380, 1080)
stand = standing(ground)
melt = s.look("melt", "8A1A06", "FFB432", 0.16, glow=1.25, bump=0, contrast=(0.40, 0.62))
s.put("land", s.mesh(Shape().lathe([(200, 0), (200, 0.05)], 120), melt), (0, 0, -EYE - 0.7))
basalt = s.look("basalt", "200814", "6E2A42", 0.7, bump=0.7)
hewn = s.look("hewn", "3A1224", "94405A", 0.5, bricks=(2.6, 1.3), bump=0.7)
dark = s.look("dark", "0C0608", "1C1012", 1)
iron = s.look("iron", "241C20", "6A5A58", 1.0, rough=0.4, metal=0.5)
light = s.look("light", "FF7A1C", "FFD25A", 0.8, glow=1.2)
flame = s.look("flame", "FF5A10", "FFD84A", 1.6, glow=1.15, bump=0)
gold = s.look("gold", "D8901E", "FFD460", 0.8, rough=0.28, metal=0.6, glow=0.3)
for column in range(12, ROUND, 54):
    s.lamp(at(column, 25, -EYE + 2.5), 900, (1, 0.38, 0.1), 2)


def tongues(count, wide, high, seed, look=0):
    """Tongues of fire that lean together."""
    dice_, shape = np.random.RandomState(seed), Shape()
    for _ in range(count):
        b, r = dice_.rand() * math.tau, dice_.rand() ** 0.6 * wide
        h = high * (0.45 + 0.75 * dice_.rand()) * (1.25 - r / wide)
        t = np.linspace(0, 1, 8)
        line = np.stack(
            [
                math.cos(b) * r * (1 - 0.5 * t) + np.sin(t * 7 + b) * wide * 0.13,
                math.sin(b) * r * (1 - 0.5 * t),
                h * t,
            ],
            1,
        )
        shape.tube(
            line,
            wide * 0.24 * np.sin(np.clip(t * 0.86 + 0.14, 0, 1) * math.pi) ** 0.8 + 0.01,
            look,
            7,
        )
    return shape


# --- Surt, as tall as a tower, with horns of fire and the burning sword.
surt = Shape()
for x in (-1.5, 1.5):
    surt.tube([(x * 1.5, 0, 0), (x * 1.35, -0.2, 4.6), (x, 0, 9.2)], (1.25, 1.2, 1.6), 0, 12).ball(
        (1.3, 2.1, 0.9), (x * 1.55, -0.8, 0.6)
    )
surt.ball((2.9, 1.9, 3.4), (0, 0, 12.4)).ball((4.0, 2.2, 2.6), (0, 0, 15.4)).ball(
    (1.35, 1.35, 1.6), (0, -0.6, 19.0)
).tube([(0, 0, 16.6), (0, -0.4, 18.4)], 1.2, 0, 9)
surt.tube([(3.3, 0, 16.2), (6.2, -0.8, 14.6), (7.3, -2.6, 17.2)], (1.5, 1.15, 0.95), 0, 10).ball(
    1.15, (7.4, -2.8, 17.6)
)
surt.tube([(-3.3, 0, 16.2), (-5.8, -0.4, 13.0), (-5.2, -2.4, 10.4)], (1.5, 1.15, 0.95), 0, 10).ball(
    1.1, (-5.2, -2.6, 10.0)
)
skin = s.look("skin", "1E1214", "5E3A34", 0.5, bump=1.2)
place, turn = stand(128, 36, -0.4), facing(128, 0.12)
s.melt(s.put("land", s.mesh(surt, skin), place, turn, 1.12), 0.22, 3)
armour = Shape()
for z, w in ((10.2, 3.0), (11.2, 3.1)):
    armour.lathe([(w, 0), (w * 1.04, 0.5)], 18, (0, 0, z), 0, True, squash=0.7)
for x in (-1, 1):
    armour.ball((1.9, 1.7, 1.1), (x * 3.7, 0, 17.2), 1).lathe(
        [(0.5, 0), (0.02, 2.4)], 6, (x * 4.2, 0, 17.9), 1, True, 0, x * 0.5
    )
    armour.tube(
        [
            (x * 0.9, -0.5, 20.2),
            (x * 2.4, -0.6, 21.0),
            (x * 2.9, -0.8, 22.9),
            (x * 2.2, -1.0, 24.4),
        ],
        (0.55, 0.45, 0.3, 0.03),
        1,
        8,
    )
    armour.ball((0.34, 0.24, 0.22), (x * 0.55, -1.86, 19.3), 2, 8)
    armour.tube([(x * 2.3, -0.2, 4.4), (x * 2.2, -1.2, 4.6)], 0.5, 1, 6)
for k in range(9):
    a = np.linspace(0, 1, 6)
    x = (k - 4) * 0.62
    armour.tube(
        np.stack(
            [
                x + np.sin(a * 5 + k) * 0.5,
                -1.95 - 0.15 * np.cos(a * 3),
                16.6 - a * (4.5 - abs(k - 4) * 0.4),
            ],
            1,
        ),
        0.09,
        2,
        5,
    )
for k in range(8):
    armour.slab(
        [(-0.5, 0), (0.5, 0), (0.32, -4.4), (-0.32, -4.0)],
        0.16,
        (math.cos(k / 8 * math.tau) * 2.5, math.sin(k / 8 * math.tau) * 1.8 - 0.1, 10.3),
        1,
    )
s.put("land", s.mesh(armour, (gold, iron, light)), place, turn, 1.12)
beard = tongues(26, 1.0, 3.2, 5)
s.put(
    "land",
    s.mesh(beard, flame),
    place + rotation(turn) @ np.array((0, -1.3, 18.8)) * 1.12,
    turn,
    (1.05, 0.8, -1.05),
)
s.put(
    "land",
    s.mesh(tongues(20, 1.2, 3.4, 6), flame),
    place + rotation(turn) @ np.array((0, 0, 20.0)) * 1.12,
    turn,
    1.1,
)
sword = (
    Shape()
    .tube([(0, 0, -2.2), (0, 0, 1.6)], 0.34, 1, 8)
    .ball(0.6, (0, 0, -2.4), 1)
    .box((4.4, 0.7, 0.7), (0, 0, 1.4), 1)
)
sword.slab([(-0.75, 2), (0.75, 2), (0.6, 15), (0, 17.5), (-0.6, 15)], 0.4, look=0)
for k in range(46):
    z = 2.4 + dice.rand() * 14.4
    way = 1 if k % 2 else -1
    long = 1.0 + dice.rand() * 1.9
    sword.tube(
        [
            (way * 0.5, 0, z),
            (way * (0.7 + long * 0.45), 0, z + long * 0.7),
            (way * (0.5 + long * 0.35), 0, z + long * 1.7),
        ],
        (0.4, 0.32, 0.02),
        2,
        6,
    )
s.put(
    "land",
    s.mesh(sword, (s.look("blade", "FFC84A", "FFF8D0", 0.6, glow=1.7, bump=0), iron, flame)),
    place + rotation(turn) @ np.array((7.5, -3.0, 17.6)) * 1.12,
    turn,
    1.12,
    0.16,
)
s.lamp(place + rotation(turn) @ np.array((9, -8, 30)), 9000, (1, 0.6, 0.2), 3)
s.lamp(place + rotation(turn) @ np.array((-5, -15, 8)), 3200, (1, 0.45, 0.16), 3)

# --- The gate of Muspell: a fortress with teeth, fire in its throat.
keep = Shape()
for k, (x, wide, high) in enumerate(
    ((-24, 9, 21), (24, 9, 21), (-12, 7, 30), (12, 7, 30), (0, 17, 20))
):
    keep.lathe(
        [
            (wide * 0.78, 0),
            (wide * 0.6, high * 0.5),
            (wide * 0.6, high),
            (wide * 0.78, high + 1.6),
            (wide * 0.7, high + 1.7),
        ],
        8,
        (x, 3, 0),
        0,
        False,
        0.39,
    )
    for b in np.arange(8) / 8 * math.tau + 0.39:
        keep.lathe(
            [(wide * 0.13, 0), (0.02, wide * 0.55)],
            5,
            (x + math.cos(b) * wide * 0.66, 3 + math.sin(b) * wide * 0.66, high + 1.4),
            1,
            False,
        )
    if x:
        for z in (0.42, 0.7, 0.88):
            keep.box((wide * 0.13, 1.4, high * 0.12), (x, 3 - wide * 0.56, high * z), 2)
for x in (-18.4, 18.4):
    keep.box((8, 5, 15), (x, 4, 0), 0)
    for t in (-2.6, 0, 2.6):
        keep.lathe([(0.8, 0), (0.02, 2.6)], 5, (x + t, 4, 15), 1, False)
keep.slab(
    [(math.cos(t) * 5.4, math.sin(t) * 11) for t in np.linspace(0, math.pi, 20)], 1, (0, -7.6, 0), 3
)
keep.slab(
    [(math.cos(t) * 4.5, math.sin(t) * 9.8) for t in np.linspace(0, math.pi, 20)],
    1,
    (0, -7.9, 0),
    2,
)
for x in np.linspace(-3.6, 3.6, 6):
    keep.lathe(
        [(0.45, 0), (0.02, 3.2 - abs(x) * 0.3)],
        5,
        (x, -8.4, 9.9 - abs(x) * 0.55),
        1,
        False,
        0,
        math.pi,
    )
for x in (-3, 3):
    keep.ball((1.3, 0.8, 0.9), (x, -7.2, 14.8), 2, 10)
s.put("land", s.mesh(keep, (hewn, iron, light, dark)), stand(330, 62, -1), facing(330, 0.05), 1.05)
s.lamp(at(330, 46, 2), 7000, (1, 0.5, 0.18), 3)
steps = Shape()
for k in range(30):
    steps.box((7 + (29 - k) * 0.12, 0.95, 0.6), (0, k * 0.9, k * 0.05))
s.put("land", s.mesh(steps, basalt), at(330, 27, -EYE + 1.2), facing(330))

# --- Falls of fire over a cliff.
wall, falls = Shape(), Shape()
for column in range(424, 508, 5):
    h = 25 + 6 * math.sin(column / 12) + dice.randn() * 1.4
    wall.join(
        cliff(h, 5.8, column, sides=18, rows=12, jag=0.32, foot=1.2, top=0.9),
        at(column, 66 + 5 * math.sin(column / 9), -EYE - 1),
    )
s.put("land", s.mesh(wall, basalt))
for k in range(110):
    column = (445, 470, 476, 492)[k % 4] + dice.randn() * (2.6, 4, 3, 1.6)[k % 4]
    h = 25 + 6 * math.sin(column / 12)
    q = at(column, 57 + dice.rand() * 1.4 + 5 * math.sin(column / 9))
    falls.tube(
        [
            (*(q[:2] * 1.06), -EYE + h),
            (*q[:2], -EYE + h - 1.6),
            (*(q[:2] * 0.985), -EYE + h * 0.4),
            (*(q[:2] * 0.98), -EYE - 1),
        ],
        (0.55, 0.5, 0.5, 0.7),
        0,
        6,
    )
s.put(
    "land",
    s.mesh(
        falls, s.look("falls", "FF5A10", "FFE070", 0.7, stretch=(1.4, 1.4, 0.14), glow=1.15, bump=0)
    ),
)
s.lamp(at(468, 44, 4), 6000, (1, 0.45, 0.14), 3)

# --- Naglfar on the sea of melt, with fire for a cargo.
ship = dragon_ship()
for k in range(20):
    ship.ball((0.5, 0.4, 0.45), (-6 + k * 0.62, dice.randn() * 0.5, 1.5), 3, 7)
ship = s.mesh(
    ship,
    (
        s.look("nails", "3A3230", "A89A8A", 5),
        s.look("black", "160A0C", "3A1C1C", 1),
        s.look("red", "8A1E14", "D8401E", 1, glow=0.3),
        gold,
    ),
)
s.put("land", ship, at(596, 46, -EYE + 0.3), facing(596, 0.25), 1.6)
s.put("land", ship, at(668, 92, -EYE + 0.3), facing(668, -0.4), 1.5)
s.lamp(at(596, 34, 3), 2200, (1, 0.5, 0.18), 2)
for k in range(34):
    s.put(
        "land",
        s.mesh(boulder((2.2, 2.0, 0.8), 500 + k % 6, jag=0.4), basalt),
        at(610 + dice.randn() * 48, 26 + dice.rand() ** 1.6 * 90, -EYE - 0.8),
        dice.rand() * 6,
        0.5 + dice.rand(),
    )

# --- Basalt: pillars that stand close like the pipes of an organ.
pipes = Shape()
for i in range(-9, 10):
    for j in range(5):
        x, y = i * 1.5 + (j % 2) * 0.75, j * 1.3
        h = 13 * math.exp(-((i / 6.5) ** 2)) + 3 + j * 1.6 + dice.rand() * 1.6
        pipes.lathe([(0.84, 0), (0.84, h), (0.7, h + 0.12)], 6, (x, y, 0), 0, False, 0.52)
s.put("land", s.mesh(pipes, basalt), stand(750, 42, -1), facing(750, 0.1), 1.2)
s.put("land", s.mesh(pipes, basalt), stand(250, 58, -1), facing(250, -0.2), 0.95)
s.put("land", s.mesh(pipes, basalt), stand(1052, 52, -1), facing(1052, 0.2), 1.0)
s.lamp(at(750, 30, 5), 2600, (1, 0.5, 0.2), 2)

# --- The sons of Muspell ride out, each with a spear that burns.
horse = (
    Shape()
    .ball((1.5, 0.62, 0.72), (0, 0, 2.1))
    .ball((0.6, 0.55, 0.75), (1.1, 0, 2.35))
    .tube([(1.2, 0, 2.6), (1.9, 0, 3.7)], (0.55, 0.34), 0, 8)
    .ball((0.62, 0.24, 0.28), (2.25, 0, 3.7))
)
for x, lean in ((-1.1, -0.5), (-0.9, 0.35), (1.0, 0.7), (1.25, -0.2)):
    horse.tube(
        [
            (x, (lean > 0) * 0.5 - 0.25, 1.9),
            (x + lean * 0.7, (lean > 0) * 0.5 - 0.25, 1.05),
            (x + lean * 0.7 - 0.2, (lean > 0) * 0.5 - 0.25, 0.1),
        ],
        (0.32, 0.16, 0.13),
        0,
        6,
    )
horse.ball((0.42, 0.36, 0.7), (0, 0, 3.4), 1).ball(0.3, (0, 0, 4.4), 1).lathe(
    [(0.36, 0), (0.3, 0.3), (0.01, 0.65)], 8, (0, 0, 4.4), 2
).tube([(0.2, 0.4, 3.7), (0.7, 0.6, 3.6)], 0.14, 1, 6)
for y in (-0.3, 0.3):
    horse.tube([(0, y, 3.0), (0.4, y * 2.4, 2.2), (0.3, y * 2.4, 1.4)], (0.24, 0.2, 0.14), 1, 6)
horse.tube([(0.7, 0.62, 1.6), (0.9, 0.62, 6.2)], 0.07, 2, 5)
fire = Shape()
for k in range(11):
    q = np.array((1.2 + 0.7 * k / 10, 0, 2.7 + 1.15 * k / 10))
    fire.tube(
        [q, q + (-0.5, 0, 0.45), q + (-1.0, 0, 0.6 + 0.3 * dice.rand())], (0.2, 0.16, 0.01), 0, 5
    )
for k in range(7):
    fire.tube(
        [
            (-1.4, 0, 2.4),
            (-2.2, (k - 3) * 0.1, 2.5 + k * 0.08),
            (-2.9 - dice.rand() * 0.6, (k - 3) * 0.16, 2.0 + k * 0.17),
        ],
        (0.2, 0.18, 0.01),
        0,
        5,
    )
fire.join(tongues(6, 0.3, 1.1, 8), (0.9, 0.62, 6.0)).ball(0.09, (2.45, -0.22, 3.8), 0, 5).ball(
    0.09, (2.45, 0.22, 3.8), 0, 5
)
horse, fire = s.mesh(
    horse,
    (
        s.look("coal", "140C0E", "3A2424", 1.4),
        s.look("mail", "3A2C2C", "8A6A5A", 2, metal=0.4),
        iron,
    ),
), s.mesh(fire, flame)
for k, (column, far) in enumerate(
    (
        (800, 21),
        (822, 23),
        (842, 20.5),
        (862, 24),
        (884, 21.5),
        (850, 30),
        (828, 32),
        (872, 33),
        (900, 29),
    )
):
    spot = stand(column, far, 0)
    spot[2] = max(spot[2], -EYE + 0.4)
    for part in (horse, fire):
        s.put("land", part, spot, facing(column, math.pi + 0.1 + dice.randn() * 0.12), 1.2)
    s.lamp(spot * (0.84, 0.84, 1) + (0, 0, 5), 160, (1, 0.55, 0.2), 0.5)

# --- Trees that burn, a skull of something old, rune stones, jets of fire.
for k in range(3):
    tree, path = trunk(8, 0.45, 160 + k, 0.16, 6)
    tips = boughs(tree, path, 3.4, 170 + k, 9, start=0.4, up=0.5)
    crown = Shape()
    for j, tip in enumerate(tips):
        if j % 2 == 0:
            crown.join(tongues(4, 0.55, 2.3, j), tip - (0, 0, 0.3))
    tree, crown = s.mesh(tree, s.look("char", "120A0A", "4A2A20", 1.2, bump=1)), s.mesh(
        crown, flame
    )
    for column, far, size in (
        ((950, 27, 1.0), (1016, 36, 1.2), (206, 40, 1.1)),
        ((975, 33, 1.2), (400, 29, 1.0), (18, 34, 0.9)),
        ((994, 24, 0.8), (540, 40, 1.0), (930, 42, 1.3)),
    )[k]:
        spot = stand(column, far, -0.3)
        s.put("land", tree, spot, column, size)
        s.put("land", crown, spot, column, size)
        s.lamp(spot * (0.86, 0.86, 1) + (0, 0, 7), 420, (1, 0.5, 0.16), 1)
skull = (
    Shape()
    .ball((2.2, 1.5, 1.35), (0, 0, 2.0))
    .tube([(1.4, 0, 1.9), (3.6, 0, 1.5), (5.4, 0, 1.3)], (1.2, 0.9, 0.55), 0, 10)
    .tube([(0.4, 0, 0.7), (3, 0, 0.35), (5.0, 0, 0.35)], (0.7, 0.5, 0.3), 0, 8)
)
for y in (-0.85, 0.85):
    skull.tube(
        [(-1.2, y, 2.8), (-2.8, y * 1.9, 3.8), (-3.4, y * 2.1, 5.4)], (0.5, 0.36, 0.03), 0, 7
    ).ball((0.52, 0.34, 0.46), (0.9, y * 1.35, 2.5), 1, 8).ball(0.2, (0.95, y * 1.7, 2.5), 2, 6)
for k in range(8):
    for y in (-0.42, 0.42):
        skull.lathe([(0.15, 0), (0.01, 0.62)], 5, (2.4 + k * 0.4, y, 1.25), 0, True, 0, math.pi)
s.put(
    "land",
    s.mesh(skull, (s.look("bone", "9A8468", "E0CCA4", 1), dark, light)),
    stand(1000, 14.5, -0.3),
    facing(1000, 0.3),
    1.05,
)
s.lamp(stand(996, 12, 4), 200, (1, 0.6, 0.3), 0.5)
burning = s.look("rune", "FF7A1C", "FFE07A", glow=1.2)
for k, (column, far, high) in enumerate(
    ((72, 17, 4.2), (194, 16, 3.6), (390, 17.5, 4.4), (520, 16, 3.4), (712, 17, 4))
):
    s.put(
        "land",
        s.mesh(runestone(50 + k, high), (basalt, burning)),
        stand(column, far, -0.2),
        facing(column, dice.randn() * 0.3),
    )
jet = [s.mesh(tongues(9, 0.7, 4.2, 20 + k), flame) for k in range(4)]
for k in range(44):
    column, far = dice.rand() * ROUND, 11 * (7 ** dice.rand())
    if (
        min(off(column, c) for c in (128, 330)) < 26
        and far < 60
        or off(column, 850) < 60
        and far < 26
    ):
        continue
    s.put("land", jet[k % 4], stand(column, far, -0.2), dice.rand() * 6, 0.35 + far / 60)
shards = [
    s.mesh(crystals(k, 9), s.look("glass", "120C12", "5A3A44", 0.8, rough=0.08, bump=0.1))
    for k in range(4)
]
for k in range(22):
    column, far = dice.rand() * ROUND, 10 * (8 ** dice.rand())
    spot = stand(column, far, -0.2)
    if spot[2] > -EYE - 0.4:
        s.put(
            "land", shards[k % 4], spot, dice.rand() * 6, (0.6 + dice.rand() * 0.6) * (1 + far / 45)
        )

# --- Close by.
for k in range(34):
    column = k * 32 + dice.randn() * 8
    s.put(
        "near",
        s.mesh(boulder((0.9, 0.7, 0.8 + dice.rand() * 0.5), k), basalt),
        (*at(column, 5.6)[:2], -6.3),
    )
    if k % 3 == 0:
        s.put("near", jet[k % 4], (*at(column + 12, 5.4)[:2], -6.1), k, 0.3)
    elif k % 3 == 1:
        s.put("near", shards[k % 4], (*at(column + 12, 5.4)[:2], -6.1), k, 0.65)

# --- The sky: smoke lit from below, and the tree that the fire cannot eat.
sky = heaven(
    (
        (-160, "14040E"),
        (0, "3A0822"),
        (150, "7E1030"),
        (250, "C42A3A"),
        (300, "F0704A"),
        (480, "F0704A"),
    ),
    ((46, 150, 90, "FFB040", 0.6), (610, 300, 130, "FFD060", 0.6)),
)
smoke = s.look("smoke", "4A0C24", "6A1430")
clouds(
    s,
    "sky",
    smoke,
    [
        (70, 60, 150, 0.4),
        (262, 130, 110, 0.3),
        (400, 30, 170, 0.45),
        (560, 110, 140, 0.35),
        (700, 50, 120, 0.4),
        (846, 140, 130, 0.28),
        (960, 40, 160, 0.42),
    ],
    9,
)
bark = s.look("bark", "1A0410", "5A1830", 0.2, stretch=(1, 1, 0.22), bump=1.2)
whole_tree(s, "sky", bark, ("5A1030", "B02038", "FF6A3A"), 300, 84, 94, count=9000)
s.puffy = True
s.render(
    ("sky", "far", "land", "near"),
    after=lambda name, image, mask: (
        over(image, mask, np.float32(sky)) if name == "sky" else (image, mask)
    ),
    style=ink("14020C", 6, 0.45, 26, 0.9),
    color=1.15,
    thin=("land", "near"),
)
