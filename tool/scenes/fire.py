"""The Ember Lands: a ring of volcanoes that the game sets off, a town that
the ash has buried, the bones of a dragon and the nest of a living one, a lake
of melt with a stone bridge, geysers, an arch of obsidian, salamanders by the
warm cracks and people in silver suits who measure it all."""

from norse import *

s = Scene(
    "fire",
    (670, 0.3, 0.75, (1, 0.5, 0.26), 0.1),
    (820, "7E2611", "220A0E"),
    300,
    (0.36, 0.14, 0.12),
    0.6,
)
EYE = 8
dice = np.random.RandomState(174)
VOLCANOES = ((130, 400, 262), (400, 560, 250), (670, 420, 236), (940, 520, 262))


def peaks(x, y):
    column, far = around(x, y)
    z = (ridged(x / 420, y / 420, 173, 6, 0.46) * 1.3 - 0.45).clip(0) * 170 * smooth(far, 200, 480)
    for c, away, high in VOLCANOES:
        q = at(c, away)
        d = np.hypot(x - q[0], y - q[1])
        cone = high * np.clip(1 - d / 270, 0, 1) ** 1.45 + rough(x / 36, y / 36, 6) * 7
        cone = np.where(d < 26, np.minimum(cone, high * 0.8 + d * 0.3), cone)
        z = np.maximum(z, np.where(d < 270, cone, 0))
    return z - 14


def burnt(x, y, z, slope):
    color = fade(rgb("1A1014"), rgb("6A4640"), smooth(rough(x / 26, y / 26, 12), -0.4, 0.6))
    lit = np.exp(-np.abs(noise(x / 34, y / 34, 77)) * 34) * (z < 30) * 0.7
    for k, (c, away, high) in enumerate(VOLCANOES):
        q = at(c, away)
        dx, dy = x - q[0], y - q[1]
        d = np.hypot(dx, dy)
        way = np.arctan2(dy, dx) + 0.2 * np.sin(d / 19 + k)
        lit = (
            lit
            + np.exp(-((np.abs(np.sin(way * 4.5 + noise(x / 60, y / 60, 5 + k))) * d / 8) ** 2))
            * smooth(d, 235, 190)
            + (d < 24)
        )
    return fade(color, rgb("FF7A1C") * 5, np.clip(lit, 0, 1))


s.land(
    "far",
    peaks,
    burnt,
    s.look("rock", "E0E0E0", "FFFFFF", 0.05, tinted=True, bump=0.6, glow=0.32),
    150,
    1500,
    380,
    2160,
)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.7 + rough(x / 15, y / 15, 3, 5) * 1.5 * smooth(far, 5, 22)
    z = z + smooth(far, 50, 150) * ridged(x / 55, y / 55, 5, 4) * 12
    lake = smooth(off(column, 610), 78, 60) * smooth(far, 17, 21) * smooth(far, 120, 85)
    stream = np.exp(
        -((off(column, 130 + 24 * np.sin(far / 11)) / FOCUS * far / 2.1) ** 4)
    ) * smooth(far, 11, 14)
    down = np.maximum(lake, stream)
    return z * (1 - down) + (-EYE - 2) * down


def ashen(x, y, z, slope):
    color = fade(rgb("4A3A3C"), rgb("A08A84"), smooth(rough(x / 7, y / 7, 9), -0.6, 0.6))
    color = fade(color, rgb("241A1E"), smooth(slope, 0.08, 0.24))
    seams = np.exp(-np.abs(noise(x / 9, y / 9, 79)) * 46) * smooth(
        rough(x / 30, y / 30, 80), 0.0, 0.3
    )
    return fade(color, rgb("FF6A1C") * 4, np.clip(seams, 0, 1))


ash = s.look("ash", "B0B0B0", "FFFFFF", 0.9, tinted=True, bump=1.1, glow=0.24)
s.land("land", ground, ashen, ash, 4, 420, 420, 1080)
stand = standing(ground)
melt = s.look("melt", "8A1A06", "FFB432", 0.16, glow=1.25, bump=0, contrast=(0.40, 0.62))
s.put("land", s.mesh(Shape().lathe([(125, 0), (125, 0.05)], 100), melt), (0, 0, -EYE - 0.6))
basalt = s.look("basalt", "2A2026", "74605E", 0.7, bump=1)
stone = s.look("stone", "6E5A54", "BCA698", 0.7, bump=0.9)
flame = s.look("flame", "FF5A10", "FFD84A", 1.6, glow=1.15, bump=0)
light = s.look("light", "FF7A1C", "FFD25A", 0.8, glow=1.2)
dark = s.look("dark", "120C10", "2A1E20", 1)
bone = s.look("bone", "B8A48E", "F4E8D2", 0.8, bump=0.7)
glass = s.look("glass", "120C16", "5E4A66", 0.8, rough=0.06, bump=0.1)
gold = s.look("gold", "D8901E", "FFD460", 0.8, rough=0.28, metal=0.6, glow=0.3)
for column, far in (
    (130, 15),
    (124, 26),
    (142, 42),
    (565, 24),
    (600, 30),
    (640, 24),
    (660, 40),
    (30, 30),
    (240, 30),
    (1010, 26),
    (780, 26),
):
    s.lamp(at(column, far, -EYE + 3), 900, (1, 0.42, 0.14), 2)

# --- The town under the ash.
temple_ = temple(6, 8, 7.5, 0, 1, 0, 2, (0, 0), 2, ruined=(1, 4))
s.put(
    "land",
    s.mesh(temple_, (stone, s.look("tile", "5A3028", "9A5A44", 0.8), dark)),
    stand(52, 46, -0.8),
    facing(52, 0.4),
    1.0,
    0.03,
)
post, stump = s.mesh(pillar(8, 0.72), stone), s.mesh(
    Shape().lathe([(0.72, 0), (0.7, 2.6), (0.4, 3.0)], 18, flutes=18, smooth=False), stone
)
for column, far, whole, tilt in (
    (82, 22, 1, 0.05),
    (92, 24, 0, 0),
    (101, 26, 1, -0.08),
    (212, 24, 0, 0.1),
    (222, 22, 1, 0.14),
    (198, 30, 1, 0),
    (188, 34, 1, 0.03),
    (178, 38, 0, 0),
):
    s.put("land", post if whole else stump, stand(column, far, -0.4), facing(column), 1, tilt)
fallen = Shape()
for k in range(5):
    fallen.lathe(
        [(0.72, 0), (0.7, 1.35)],
        18,
        (k * 1.6, math.sin(k * 2) * 0.25, 0.6),
        0,
        False,
        k * 0.05,
        math.pi / 2,
        flutes=18,
    )
s.put("land", s.mesh(fallen, stone), stand(66, 17, -0.1), facing(66, 0.25))
house = Shape()
for x, wide, high in ((-4, 0.7, 5), (4, 0.7, 3.4), (-1.6, 4.2, 4.2), (3.0, 1.6, 2.4)):
    house.box((wide, 0.7 if abs(x) < 4 else 7, high), (x, -3.4 if abs(x) < 4 else 0, 0), 0)
house.box((8, 0.7, 5.4), (0, 3.4, 0), 0).box((1.2, 0.3, 1.5), (-1.6, -3.72, 1.8), 1)
walls = s.mesh(house, (s.look("wall", "7A5A4C", "C49C7C", 0.6, bump=0.8), dark))
for column, far, turn in (
    (330, 34, 0.3),
    (352, 42, -0.3),
    (304, 44, 0.1),
    (372, 52, 0.4),
    (284, 56, -0.2),
    (318, 60, 0.5),
):
    s.put("land", walls, stand(column, far, -0.8), facing(column, turn), 1.15)
arch = Shape().box((2.6, 3.4, 9)).box((2.6, 3.4, 9), (8.4, 0, 0))
for t in np.linspace(0, math.pi, 13):
    arch.box(
        (1.2, 3.4, 1.9),
        (4.2 + math.cos(t) * 3.7, 0, 8.6 + math.sin(t) * 3.7 - 0.6),
        0,
        0,
        math.pi / 2 - t,
    )
arch.box((12, 3.6, 1.2), (4.2, 0, 13.2)).box((11, 3.4, 1.8), (4.2, 0, 14.4)).box(
    (4, 0.2, 1.0), (4.2, -1.75, 14.8), 1
)
s.put("land", s.mesh(arch, (stone, dark)), stand(256, 44, -0.6), facing(256, 0.15), 1.05)
jar = Shape().lathe([(0.2, 0), (0.62, 0.7), (0.66, 1.2), (0.24, 1.8), (0.22, 2.1), (0.36, 2.3)], 14)
for side in (-1, 1):
    jar.tube([(side * 0.25, 0, 2.05), (side * 0.72, 0, 1.9), (side * 0.62, 0, 1.3)], 0.07, 0, 5)
jar = s.mesh(jar, s.look("clay", "A04E2E", "E08A5A", 1))
for column, far, tilt in (
    (236, 16, 0),
    (243, 17, 0.0),
    (249, 15.5, 1.35),
    (296, 19, 0),
    (303, 20, 1.3),
):
    s.put("land", jar, stand(column, far, 0.4 if tilt else 0), facing(column, 0.5), 1, tilt)

# --- The bones of a dragon.
rib = Shape()
spine = np.array(
    [
        (x, 0, 4.2 + 1.6 * math.sin((x + 9) * 0.17) - (max(0, x - 7) * 0.32))
        for x in np.linspace(-14, 13, 40)
    ]
)
rib.tube(spine, 0.5 - 0.35 * np.clip(-(spine[:, 0] + 3) / 11, 0, 1), 0, 8)
for k, spot in enumerate(spine[4:36:2]):
    size = math.sin(np.clip((spot[0] + 9) / 17, 0, 1) * math.pi) * 3.6 + 0.4
    rib.tube([spot, spot + (0, 0, 0.9 + size * 0.12)], (0.24, 0.04), 0, 5)
    if size > 0.9:
        for side in (-1, 1):
            rib.tube(
                [
                    spot,
                    spot + (0.2, side * size * 0.8, -size * 0.2),
                    spot + (0.5, side * size * 0.85, -size * 0.8),
                    spot + (0.9, side * size * 0.3, -size * 1.25),
                ],
                (0.24, 0.23, 0.19, 0.06),
                0,
                6,
            )
rib.tube([(12.6, 0, 3.3), (14.5, 0, 2.7)], (0.8, 1.15), 0, 9).ball(
    (1.7, 1.1, 0.95), (15.4, 0, 2.6)
).tube([(16.2, 0, 2.6), (19.2, 0, 1.9)], (0.95, 0.5), 0, 9).tube(
    [(15.4, 0, 1.6), (17.2, 0, 0.7), (19, 0, 0.5)], (0.45, 0.4, 0.25), 0, 7
)
for side in (-1, 1):
    rib.tube(
        [(15.0, side * 0.7, 3.2), (13.6, side * 1.2, 4.6), (12.0, side * 1.3, 5.2)],
        (0.42, 0.3, 0.04),
        0,
        7,
    ).ball((0.45, 0.14, 0.38), (16.1, side * 1.02, 2.9), 1, 9)
    for k in range(6):
        rib.lathe(
            [(0.13, 0), (0.01, 0.75)],
            5,
            (17 + k * 0.38, side * 0.6, 2.1 - k * 0.08),
            0,
            True,
            0,
            math.pi,
        )
    rib.tube(
        [(5, side * 1, 5.6), (4, side * 5, 8.6), (2, side * 9.6, 6.6)], (0.36, 0.28, 0.2), 0, 6
    )
    for k in range(3):
        rib.tube(
            [
                (2, side * 9.6, 6.6),
                (-1.4 + k * 2.6, side * (11.5 + k), 3.4),
                (-3.4 + k * 3.2, side * (12 + k * 1.5), 0.2),
            ],
            (0.2, 0.14, 0.05),
            0,
            5,
        )
s.put("land", s.mesh(rib, (bone, dark)), stand(484, 30, -0.7), facing(484, 0.32), 1.02)
s.lamp(stand(486, 19, 5), 1600, (1, 0.62, 0.36), 2)

# --- The lake of melt and the bridge over it.
bridge = Shape()
for t in np.linspace(-1, 1, 41):
    z = 5.2 - 4.4 * t * t
    bridge.box((1.45, 4.2, 1.5), (t * 24, 0, z), 0, 0, 0.36 * t).box(
        (0.8, 0.5, 1.0), (t * 24, -1.9, z + 1.4), 0
    ).box((0.8, 0.5, 1.0), (t * 24, 1.9, z + 1.4), 0)
for x in (-13, 0, 13):
    bridge.box((3.2, 5, 7 - abs(x) * 0.16), (x, 0, -2.2), 0, 0, 0, 0.8)
    for y in (-1.9, 1.9):
        bridge.box((0.9, 0.9, 1.5), (x, y, 7.1 - (x / 24) ** 2 * 4.4), 0).lathe(
            [(0.5, 0), (0.55, 0.4), (0.02, 1.9)], 7, (x, y, 8.6 - (x / 24) ** 2 * 4.4), 1
        )
s.put("land", s.mesh(bridge, (stone, flame)), at(612, 36, -EYE), facing(612, 0.16), 0.95)
for k in range(26):
    column, far = 610 + dice.randn() * 30, 19 + dice.rand() * 50
    s.put(
        "land",
        s.mesh(boulder((2.2, 2.0, 0.4), k, jag=0.35), basalt),
        at(column, far, -EYE - 0.5),
        k,
        0.5 + dice.rand(),
    )
for column, far, wide in ((548, 60, 9), (690, 48, 9), (430, 70, 9), (860, 80, 12)):
    crowd = Shape()
    for i in range(-wide, wide + 1):
        for j in range(-3, 4):
            high = 21 - abs(i) * 1.5 - abs(j) * 1.8 + dice.randn() * 1.3
            if high > 1:
                crowd.lathe(
                    [(1.0, 0), (1.0, high)],
                    6,
                    (i * 1.75, j * 1.52 * 1.3 + (i % 2) * 1.0, 0),
                    0,
                    False,
                )
    s.put("land", s.mesh(crowd, basalt), stand(column, far, -1), facing(column))

# --- Geysers in bowls of sulphur.
s.look("sulphur", "B88A1E", "F8E07A", 0.7, bump=0.8)
for column, far, size in ((752, 22, 1.2), (778, 28, 1.5), (730, 30, 1.0), (764, 17, 0.7)):
    bowl = (
        Shape()
        .lathe([(3.6, 0), (2.8, 0.7), (1.9, 1.3), (1.5, 1.4), (1.2, 1.0)], 30, look=0)
        .lathe([(1.35, 1.12), (1.35, 1.16)], 24, look=1)
    )
    s.put(
        "land",
        s.mesh(
            bowl, (s.look("sulphur", ""), s.look("pool", "1E8A8A", "8CF0D0", 0.8, glow=0.6, bump=0))
        ),
        stand(column, far, -0.3),
        0,
        size,
    )

# --- A dragon asleep about her eggs.
hide = s.look("hide", "7A1E16", "D8562E", 0.9, bump=1.1, rough=0.45)
belly = s.look("belly", "C88A4A", "F4CC8A", 1)
nest = stand(836, 24, -0.2)
q = np.linspace(0, 1, 90)
turn = -1.1 + q * 5.0
curl = np.stack(
    [np.cos(turn) * (5.9 - 0.9 * q), np.sin(turn) * (4.8 - 0.6 * q), 1.2 + 0.35 * np.sin(q * 7)], 1
)
thick = np.interp(q, (0, 0.18, 0.42, 0.62, 0.8, 1), (0.7, 0.85, 1.75, 1.6, 0.7, 0.05))
dragon = Shape().tube(curl, thick, 0, 14)
head = curl[0] + np.array((-1.0, -1.9, 0.1))
way = np.array((-0.96, -0.28, 0))
side = np.array((0.28, -0.96, 0))
dragon.tube([curl[2], (curl[0] + head) / 2 + (0.5, 0, 0.1), head], (0.8, 0.8, 0.85), 0, 10).ball(
    (1.2, 0.95, 0.8), head, 0, 12, 0.28
).tube([head + way * 0.6, head + way * 2.6 - (0, 0, 0.25)], (0.72, 0.45), 0, 9)
for sgn in (-1, 1):
    dragon.ball(0.17, head + way * 2.5 + side * sgn * 0.28 + (0, 0, 0.2), 0, 6)
    dragon.tube(
        [
            head + side * sgn * 0.5 + (0, 0, 0.5),
            head - way * 1.3 + side * sgn * 0.8 + (0, 0, 1.2),
            head - way * 2.4 + side * sgn * 0.7 + (0, 0, 1.3),
        ],
        (0.28, 0.2, 0.03),
        1,
        6,
    )
for k in range(8, 82, 3):
    out = curl[k] * (1, 1, 0) / np.linalg.norm(curl[k][:2])
    dragon.lathe(
        [(0.32, 0), (0.02, 1.1)], 5, curl[k] + (0, 0, thick[k] * 0.85) + out * 0.1, 1, True, 0, -0.3
    )
eye = Shape().tube(
    [head + way * 0.9 + side * 0.72 + (0, 0, 0.3), head + way * 1.25 + side * 0.66 + (0, 0, 0.22)],
    0.07,
    0,
    5,
)
for sgn, base in ((1, 40), (-1, 46)):
    wing, root = Shape(), curl[base] + (0, 0, 1.2)
    elbow = root + np.array((sgn * 1.8, 0.6, 3.4))
    tips = [
        root + np.array((sgn * (4.4 - k * 0.6), 1.6 + k * 0.5, 4.6 - k * 1.35)) for k in range(5)
    ]
    wing.tube([root, elbow, tips[0]], (0.34, 0.26, 0.05), 1, 6)
    for tip in tips[1:]:
        wing.tube([elbow, tip], (0.18, 0.04), 1, 5)
    for a, b in zip(tips[:-1], tips[1:]):
        wing.add([elbow, a, (a + b) / 2 * 0.86 + elbow * 0.14, b], [(0, 1, 2, 3)], 0)
    s.put(
        "land",
        s.mesh(wing, (s.look("skin", "A83A22", "F08A4A", 0.8, glow=0.15), hide)),
        nest,
        facing(836),
        1.1,
    )
s.put("land", s.mesh(dragon, (hide, belly)), nest, facing(836), 1.1)
s.put("land", s.mesh(eye, dark), nest, facing(836), 1.1)
eggs = Shape()
for x, y, tilt in (
    (-1.5, -0.6, 0.2),
    (0.2, -1.2, -0.1),
    (1.7, -0.3, -0.25),
    (0.4, 0.8, 0.1),
    (-0.8, 1.0, 0.2),
):
    eggs.lathe(
        [(0.02, 0), (0.75, 0.45), (0.92, 1.05), (0.66, 1.8), (0.02, 2.25)],
        14,
        (x, y, 0.35),
        0,
        True,
        0,
        tilt,
    )
s.put(
    "land",
    s.mesh(eggs, s.look("egg", "FF7A24", "FFE09A", 1.8, glow=0.9, bump=0.6)),
    nest,
    facing(836),
    1.1,
)
twigs = Shape()
for k in range(90):
    b, r = dice.rand() * math.tau, 6.4 + dice.rand() * 1.2
    twigs.tube(
        [
            (math.cos(b) * r, math.sin(b) * r * 0.86, 0.2 + dice.rand() * 0.6),
            (math.cos(b + 0.5) * r, math.sin(b + 0.5) * r * 0.86, 0.2 + dice.rand() * 1.1),
        ],
        (0.16, 0.09),
        0,
        5,
    )
s.put("land", s.mesh(twigs, dark), nest, facing(836), 1.1)
s.lamp(nest + (0, 0, 7), 500, (1, 0.6, 0.3), 1)
s.lamp(stand(836, 13.5, 4), 700, (1, 0.62, 0.36), 1)

# --- An arch of obsidian, where some say a portal once stood.
black = Shape()
for t in np.linspace(0.02, math.pi - 0.02, 24):
    black.join(crystals(int(t * 30), 5), (math.cos(t) * 7.5, 0, math.sin(t) * 10.5 - 0.6), t, 1.5)
s.put("land", s.mesh(black, glass), stand(920, 27, 0), facing(920, 0.15))
s.lamp(stand(920, 29, 6), 700, (0.75, 0.35, 1), 1)

# --- The people who measure it.
tent = Shape().lathe([(3.4 * math.cos(b), 3.0 * math.sin(b)) for b in np.linspace(0, 1.5, 8)], 22)
tent.lathe([(1.15, 0), (1.15, 0.08)], 14, (0, -3.05, 0.95), 1, True, math.pi / 2, -math.pi / 2)
for k in range(4):
    b = k * math.pi / 4
    tent.tube(
        [
            (3.46 * math.cos(b) * math.cos(a), 3.46 * math.sin(b) * math.cos(a), 3.06 * math.sin(a))
            for a in np.linspace(0, math.pi, 14)
        ],
        0.09,
        2,
        5,
    )
foil = s.look("foil", "9AA0AC", "F4F8FF", 1.6, metal=0.5, rough=0.3, glow=0.12)
s.put(
    "land",
    s.mesh(tent, (s.look("canvas", "E8A01E", "FFD04A", 0.7), light, foil)),
    stand(1002, 20, -0.1),
    facing(1002, 0.2),
    1.05,
)
s.lamp(stand(1001, 14.6, 2), 80, (1, 0.7, 0.4), 0.4)
for column, far, turn in ((974, 15, -0.5), (1028, 14.5, 0.6), (180, 15.5, -0.7)):
    suit = (
        Shape()
        .ball((0.5, 0.42, 0.75), (0, 0, 1.75))
        .ball((0.4, 0.4, 0.42), (0, 0, 2.75))
        .ball((0.29, 0.2, 0.22), (0, -0.25, 2.76), 1, 10)
        .box((0.6, 0.35, 0.8), (0, 0.45, 1.5), 2)
    )
    for x in (-0.22, 0.22):
        suit.tube([(x, 0, 1.3), (x * 1.2, 0, 0.1)], (0.24, 0.2), 0, 8)
    suit.tube(
        [(0.42, 0, 2.2), (0.85, -0.5, 1.9), (1.0, -1.0, 1.95)], (0.18, 0.15, 0.12), 0, 7
    ).tube([(-0.42, 0, 2.2), (-0.75, 0, 1.6), (-0.7, -0.3, 1.2)], (0.18, 0.15, 0.12), 0, 7)
    suit.tube([(0.9, -0.9, 2.1), (1.5, -3.2, 0.4)], 0.05, 2, 5).ball(0.13, (1.5, -3.2, 0.4), 3, 6)
    s.put(
        "land",
        s.mesh(
            suit, (foil, s.look("visor", "F0901E", "FFD870", 1, glow=0.4, rough=0.1), dark, light)
        ),
        stand(column, far, -0.05),
        facing(column, turn),
        1.05,
    )
gear = Shape().box((1.4, 0.9, 1.0), (0, 0, 0), 0).box((0.9, 0.1, 0.5), (0, -0.46, 0.3), 1)
for x in (-0.6, 0, 0.6):
    gear.tube([(2.2 + x, x * 0.4, 0), (2.2, 0, 1.8)], 0.05, 2, 5)
gear.lathe([(0.7, 0), (0.5, 0.25), (0.05, 0.35)], 14, (2.2, -0.1, 1.9), 0, True, 0, -0.9).box(
    (0.12, 0.12, 5), (-1.5, 0, 0), 2
).box((1.3, 0.05, 0.7), (-0.85, 0, 4.2), 3)
s.put(
    "land",
    s.mesh(gear, (foil, s.look("screen", "3AE08A", "B8FFD0", glow=1), dark, s.look("canvas", ""))),
    stand(988, 14, 0),
    facing(988, 0.2),
)

# --- Salamanders, burnt trees, shards and small fires.
newt = (
    Shape()
    .tube(
        [(-3.4, 0.7, 0.1), (-2.2, -0.2, 0.2), (-1, 0.1, 0.45), (0.2, 0, 0.5), (1.1, 0, 0.55)],
        (0.04, 0.22, 0.42, 0.42, 0.3),
        0,
        9,
    )
    .ball((0.6, 0.48, 0.3), (1.55, 0, 0.6))
)
for x in (-0.8, 0.8):
    for side in (-1, 1):
        newt.tube(
            [(x, side * 0.3, 0.45), (x + 0.2, side * 0.85, 0.4), (x + 0.4, side * 1.0, 0.03)],
            (0.16, 0.12, 0.13),
            0,
            6,
        )
for side in (-1, 1):
    newt.ball(0.12, (1.75, side * 0.3, 0.85), 2, 6)
for k in range(8):
    newt.ball(
        (0.17, 0.15, 0.08), (-1.4 + k * 0.33, (k % 2 - 0.5) * 0.4, 0.86 - (k < 3) * 0.12), 1, 7
    )
newt = s.mesh(
    newt, (s.look("newt", "1A1418", "3A2A2E", 1), light, s.look("spark", "FFF0A0", glow=2))
)
for column, far, turn in (
    (108, 12.5, 0.4),
    (206, 14, 2.6),
    (240, 12.6, 0.2),
    (420, 14, 0.5),
    (690, 14, 2.9),
    (888, 13.5, 0.3),
    (1060, 14, 2.8),
    (350, 13, 0.4),
):
    s.put("land", newt, stand(column, far, 0.02), facing(column, turn), 0.85)
fires = Shape()
for k in range(9):
    b, r = dice.rand() * math.tau, dice.rand() * 0.5
    fires.lathe(
        [(0.15, 0), (0.24, 0.35), (0.14, 0.9), (0.01, 1.4 + dice.rand())],
        7,
        (math.cos(b) * r, math.sin(b) * r, 0),
        0,
        True,
        0,
        dice.randn() * 0.12,
    )
fires = s.mesh(fires, flame)
snags = []
for k in range(4):
    shape, path = trunk(6.5, 0.26, 40 + k, 0.12)
    ends = boughs(shape, path, 2.6, 50 + k, 7, up=0.7, thick=0.17)
    for spot in ends[::5]:
        shape.lathe([(0.08, 0), (0.16, 0.2), (0.01, 0.75)], 5, spot, 1)
    snags.append(s.mesh(shape, (dark, flame)))
clear = (
    (52, 34, 60),
    (130, 24, 60),
    (256, 24, 50),
    (330, 60, 64),
    (484, 44, 44),
    (610, 80, 130),
    (755, 46, 36),
    (836, 44, 40),
    (920, 40, 34),
    (1000, 46, 24),
)
for k in range(150):
    column, far = dice.rand() * ROUND, 25 * (5.5 ** dice.rand())
    if any(off(column, c) < wide and far < reach for c, wide, reach in clear):
        continue
    s.put("land", snags[k % 4], stand(column, far, -0.3), dice.rand() * 6, 0.8 + dice.rand() * 0.6)
shards = [s.mesh(crystals(k, 9), glass) for k in range(4)]
for k in range(80):
    column, far = dice.rand() * ROUND, 11 * (7 ** dice.rand())
    if any(off(column, c) < wide and far < reach for c, wide, reach in clear):
        continue
    s.put(
        "land",
        shards[k % 4],
        stand(column, far, -0.2),
        dice.rand() * 6,
        (0.5 + dice.rand() * 0.6) * (1 + far / 40),
    )
for k in range(26):
    column, far = dice.rand() * ROUND, 11 * (6 ** dice.rand())
    if off(column, 610) > 70:
        s.put("land", fires, stand(column, far, -0.1), k, 0.4 + far / 70)

# --- Close by.
for k in range(34):
    column = k * 32 + dice.randn() * 8
    s.put(
        "near",
        s.mesh(boulder((0.9, 0.7, 0.8 + dice.rand() * 0.5), k), basalt),
        (*at(column, 5.6)[:2], -6.3),
    )
    if k % 3 == 0:
        s.put("near", fires, (*at(column + 12, 5.4)[:2], -6.1), k, 0.3)
    elif k % 3 == 1:
        s.put("near", shards[k % 4], (*at(column + 12, 5.4)[:2], -6.1), k, 0.5)

# --- The sky: banks of smoke with fire under them.
sky = heaven(
    (
        (-160, "0E0406"),
        (0, "240A0C"),
        (130, "4A1412"),
        (230, "8A2C14"),
        (300, "B8481A"),
        (480, "B8481A"),
    ),
    tuple((c, 250, 60, "FF8A3A", 0.45) for c, _, _ in VOLCANOES),
)
y, x = np.mgrid[-OVER:TALL, 0:ROUND].astype(np.float32)
smoke = ringed(x, y, 170, 56, 181)
under = ringed(x, y + 7, 170, 56, 181)
share = (smooth(smoke, 0.0, 0.5) * smooth(y, 290, 150) * 0.8)[..., None]
sky = sky * (1 - share) + np.array((14, 10, 26)) * share
rim_ = (np.clip((smoke - under) * 3, 0, 1) * smooth(y, 290, 200) * 0.55)[..., None]
sky = sky * (1 - rim_) + np.array((36, 96, 236)) * rim_
s.put("sky", s.mesh(Shape().ball(0.01, (0, 50000, -50000)), basalt))
s.render(
    ("sky", "far", "land", "near"),
    after=lambda name, image, mask: (
        over(image, mask, np.float32(sky)) if name == "sky" else (image, mask)
    ),
    color=1.15,
)
