"""Helheim under the roots of the world tree, after Snorri and the Eddas: the
hall of Hel behind its high wall, the bridge over Gjoll that is thatched with
gold and the maiden who guards it, the hound Garm before his cave, the hall on
the Shore of Corpses that is woven of serpents, and the road of the dead."""

from norse import *

s = Scene("helheim", None, (190, "1F4A3C", "07120F"), 300, (0.12, 0.30, 0.22), 0.42)
EYE = 8
dice = np.random.RandomState(54)
hill = at(72, 46)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.6 + rough(x / 14, y / 14, 3, 5) * 1.5 * smooth(far, 5, 24)
    z = z + ridged(x / 34, y / 34, 5) ** 2 * 16 * smooth(far, 58, 88)
    d = np.hypot(x - hill[0], y - hill[1])
    z = np.maximum(
        z, -EYE + 1 + 9 * smooth(d, 27, 14) + rough(x / 5, y / 5, 6) * 0.8 * smooth(d, 13, 18)
    )
    # Gjoll comes out of the dark and turns to run along the near bank.
    bed = np.minimum(np.abs(off(column, 335)) / FOCUS * far / 5.2, 9)
    down = np.exp(-(bed**4)) * smooth(far, 13, 17)
    down = np.maximum(
        down, np.exp(-(((far - 15.5) / 2.2) ** 4)) * smooth(off(column, 335), 260, 235)
    )
    # The shore of the hall of serpents.
    down = np.maximum(
        down, smooth(off(column, 625), 90, 70) * smooth(far, 17, 20) * smooth(far, 31, 27)
    )
    return z * (1 - down) + (-EYE - 4) * down


def stones(x, y, z, slope):
    column, far = around(x, y)
    dark = fade(rgb("1C2A26"), rgb("4A5E54"), smooth(rough(x / 5, y / 5, 9), -0.5, 0.6))
    moss = smooth(rough(x / 9, y / 9, 15), 0.0, 0.5) * smooth(slope, 0.25, 0.08)
    dark = fade(dark, rgb("4E7A4A"), moss * 0.7)
    way = np.exp(-(((far - 21 - 2 * np.sin(column / 30)) / 1.3) ** 4)) * smooth(
        off(column, 850), 180, 160
    )
    return fade(dark, rgb("8A9484"), way * 0.7)


rock = s.look("rock", "B0B0B0", "FFFFFF", 0.9, tinted=True, bump=1.1)
s.land("land", ground, stones, rock, 4, 130, 330, 1080)
stand = standing(ground)
gjoll = s.look("gjoll", "123C40", "3A8C80", 0.3, rough=0.06, bump=0.06, glow=0.12)
s.put("land", s.mesh(Shape().lathe([(96, 0), (96, 0.05)], 100), gjoll), (0, 0, -EYE - 1.4))
stone = s.look("stone", "2C3A38", "6A7E76", 0.7, bricks=(1.8, 0.9), bump=0.6)
smoothed = s.look("smoothed", "3E4E48", "8A9C90", 1, bump=0.5)
plank = s.look("plank", "1E1A16", "4E443A", 1.4, bump=0.8)
gold = s.look("gold", "C88A1E", "FFD860", 1.2, rough=0.3, metal=0.5, glow=0.45)
thatch = s.look("thatch", "B07818", "FFD050", 3, stretch=(1, 4, 1), rough=0.4, glow=0.35)
dark = s.look("dark", "060A09", "141E1A", 1)
light = s.look("light", "7AF08A", "E0FFC0", 0.8, glow=3)
iron = s.look("iron", "22282A", "565E60", 1.4, rough=0.5, metal=0.4)
bone = s.look("bone", "8A8A74", "D0CCB0", 2)
ghost = s.look("ghost", "7AE8C0", "D8FFE8", 1.5, glow=0.6, bump=0)

# --- Eljudnir, the hall of Hel: a wall higher than any other, the gate
# Helgrind, three roofs with dragons, and a rooster as red as soot.
turn = facing(72, 0.08)
away = rotation(turn)
top = hill + (0, 0, 9.6 - EYE)
hall = Shape()
for k, (long, wide, z) in enumerate(((30, 18, 8), (22, 13, 17), (13, 8, 25.5))):
    hall.box((long, wide, 9 if k == 0 else 4.6), (0, 6, z - (8 if k == 0 else 1.5)), 0)
    half, rise = wide / 2 + 1.6, 8.5 - k
    for side in (-1, 1):
        a = [
            (-long / 2 - 1.4, 6 + side * half, z),
            (long / 2 + 1.4, 6 + side * half, z),
            (long / 2, 6, z + rise),
            (-long / 2, 6, z + rise),
        ]
        hall.add(a, [(0, 1, 2, 3)], 1)
        for x in np.linspace(-long / 2 - 1, long / 2 + 1, 13):
            hall.tube([(x, 6 + side * half, z + 0.1), (x * 0.94, 6, z + rise + 0.1)], 0.16, 2, 5)
    hall.tube([(-long / 2, 6, z + rise), (long / 2, 6, z + rise)], 0.34, 2, 6)
    for way in (-1, 1):
        hall.add(
            [
                (way * long / 2, 6 - half + 1.4, z),
                (way * long / 2, 6 + half - 1.4, z),
                (way * long / 2, 6, z + rise - 0.6),
            ],
            [(0, 1, 2)],
            0,
        )
        x = way * long / 2
        hall.tube(
            [
                (x, 6, z + rise),
                (x + way * 1.6, 6, z + rise + 1.4),
                (x + way * 2.0, 6, z + rise + 3),
                (x + way * 3.2, 6, z + rise + 3.4),
                (x + way * 4.2, 6, z + rise + 2.7),
            ],
            (0.5, 0.45, 0.4, 0.55, 0.15),
            2,
            7,
        )
    for x in np.linspace(-long / 2 + 2, long / 2 - 2, 7 - k):
        hall.box((1.0, 0.5, 2.6), (x, 6 - wide / 2, z - 3.6), 3)
s.put("land", s.mesh(hall, (stone, plank, smoothed, light)), top, turn, 0.94)
wall = Shape()
for k in range(-6, 7):
    if k == 0:
        continue
    x, high = k * 3.7, 9 + 4 * (abs(k) in (1, 6))
    wall.box((3.8, 2, high), (x, -9 + abs(k) * 0.5, -1), 0, top=0.94)
    for t in (-1.2, 0, 1.2):
        wall.lathe([(0.5, 0), (0.02, 2.0)], 5, (x + t, -9 + abs(k) * 0.5, high - 1), 1, False)
for x in np.linspace(-1.7, 1.7, 6):
    wall.lathe([(0.17, 0), (0.17, 9), (0.01, 10.4)], 6, (x, -9, -1), 1, False)
for z in (2, 5, 8):
    wall.box((3.8, 0.4, 0.4), (0, -9, z), 1)
for x in (-5.4, 5.4):
    wall.ball((0.9, 0.8, 1.0), (x, -10.6, 7), 2).ball(0.24, (x - 0.32, -11.3, 7.1), 3, 6).ball(
        0.24, (x + 0.32, -11.3, 7.1), 3, 6
    )
s.put("land", s.mesh(wall, (stone, iron, bone, light)), top, turn)
rooster = (
    Shape()
    .ball((0.9, 0.4, 0.6), (0, 0, 0.9))
    .tube([(0.6, 0, 1.0), (0.95, 0, 1.8)], (0.36, 0.22), 0, 7)
    .ball((0.28, 0.22, 0.25), (1.0, 0, 2.0))
    .lathe([(0.1, 0), (0.01, 0.4)], 5, (1.22, 0, 2.0), 1, True, 0, 1.6)
)
for k in range(5):
    rooster.tube(
        [(-0.6, 0, 1.1), (-1.2 - k * 0.1, 0, 2.2 - k * 0.3), (-1.8, 0, 1.9 - k * 0.42)],
        (0.16, 0.16, 0.03),
        0,
        5,
    )
for k in range(3):
    rooster.ball(0.13, (0.86 + k * 0.14, 0, 2.3), 2, 6)
s.put(
    "land",
    s.mesh(
        rooster,
        (s.look("soot", "5A1410", "9A2A1C", 2, glow=0.4), gold, s.look("comb", "F03A2A", glow=1)),
    ),
    top + away @ (3, 5.6, 31.6),
    turn,
    1.7,
)
for x, y, z, power in (
    (0, -16, 6, 2600),
    (-14, -14, 3, 1300),
    (14, -14, 3, 1300),
    (0, -4, 24, 1800),
):
    s.lamp(top + away @ (x, y, z), power, (0.55, 1, 0.6), 1)

# --- Gjallarbru: the bridge roofed with gold, and Modgud at its head.
bridge = Shape()
for k in range(41):
    t = k / 40 * 2 - 1
    x, z = t * 11, 2.0 * (1 - t * t)
    bridge.box((0.62, 3.6, 0.4), (x, 0, z), 0)
    if k % 5 == 0:
        for y in (-1.7, 1.7):
            bridge.box((0.4, 0.4, 3.6), (x, y, z), 0)
            bridge.lathe(
                [(0.35, 0), (0.02, 1.1)], 6, (x, y, z + 5.8 if y > 5 else z + 3.6), 2, False
            )
    if k < 40:
        t2 = (k + 1) / 40 * 2 - 1
        x2, z2 = t2 * 11, 2.0 * (1 - t2 * t2)
        for y in (-1, 1):
            bridge.add(
                [
                    (x, y * 2.5, z + 3.3),
                    (x2, y * 2.5, z2 + 3.3),
                    (x2, 0, z2 + 5.6),
                    (x, 0, z + 5.6),
                ],
                [(0, 1, 2, 3)],
                1,
            )
            bridge.tube([(x, y * 1.75, z + 1.3), (x2, y * 1.75, z2 + 1.3)], 0.1, 0, 5)
for way in (-1, 1):
    bridge.tube(
        [(way * 11, 0, 5.6), (way * 12.2, 0, 6.9), (way * 12.6, 0, 8.2), (way * 13.7, 0, 8.3)],
        (0.34, 0.3, 0.36, 0.08),
        2,
        7,
    )
for x in (-6.4, -2.2, 2.2, 6.4):
    for y in (-1.5, 1.5):
        bridge.tube([(x, y, 1.6), (x, y, -6)], 0.3, 0, 7)
spot = at(335, 25, -EYE + 1.7)
s.put("land", s.mesh(bridge, (plank, thatch, gold)), spot, facing(335, 0.12), 0.96)
s.lamp(at(335, 18, 4), 700, (1, 0.85, 0.45), 1)
s.melt(
    s.put(
        "land",
        s.mesh(
            person(4.4, 0, 1, arm=0.5, staff=5.6),
            (s.look("robe", "3E6A66", "7AA89C", 1.5), s.look("skin", "B8C4B4", "E8F0DC"), gold),
        ),
        stand(270, 18.8, -0.1),
        facing(270),
    ),
    0.09,
    2,
)
s.lamp(stand(272, 16.5, 4), 170, (0.9, 1, 0.7), 0.5)

# --- Garm, chained before the cave Gnipahellir.
mouth = Shape()
for t in np.linspace(0, math.pi, 17):
    mouth.join(
        boulder((2.7, 3, 2.6), int(t * 50) + 3, jag=0.45),
        (math.cos(t) * 7.4, 0, math.sin(t) * 9.4 - 0.6),
    )
mouth.slab(
    [(math.cos(t) * 7, math.sin(t) * 9) for t in np.linspace(0, math.pi, 22)], 0.2, (0, 1.2, 0), 1
)
s.put(
    "land",
    s.mesh(mouth, (s.look("arch", "28342E", "62766A", 0.6, bump=1), dark)),
    stand(466, 31, -0.6),
    facing(466),
)
dog = (
    Shape()
    .ball((1.9, 0.85, 1.0), (0, 0, 2.3))
    .ball((1.1, 1.0, 1.25), (1.3, 0, 2.7))
    .ball((0.72, 0.6, 0.6), (2.6, 0, 3.9))
)
dog.tube([(1.5, 0, 3), (2.4, 0, 3.8)], (0.85, 0.55), 0, 8).ball(
    (0.62, 0.3, 0.24), (3.25, 0, 3.8)
).ball((0.55, 0.26, 0.13), (3.15, 0, 3.42))
for x in (-1.4, 1.5):
    for y in (-0.55, 0.55):
        dog.tube([(x, y, 2.0), (x + 0.2, y, 1.0), (x, y, 0.1)], (0.52, 0.3, 0.24), 0, 7).ball(
            (0.4, 0.28, 0.18), (x + 0.2, y, 0.16)
        )
for y in (-0.32, 0.32):
    dog.lathe([(0.2, 0), (0.01, 0.7)], 5, (2.35, y, 4.3))
dog.tube([(-1.8, 0, 2.5), (-2.6, 0, 2.7), (-3.1, 0, 3.6)], (0.28, 0.24, 0.08), 0, 7)
mane = Shape()
for k in range(90):
    b = dice.rand() * math.tau
    q = dice.rand()
    foot = np.array((0.6 + q * 1.6, math.cos(b) * 0.85, 2.6 + q * 0.9 + math.sin(b) * 0.95))
    mane.tube([foot, foot + (-0.7, math.cos(b) * 0.4, math.sin(b) * 0.5)], (0.17, 0.01), 0, 4)
teeth = Shape()
for y in (-0.26, 0.26):
    teeth.ball(0.12, (3.0, y, 4.12), 0, 6)
fur = s.look("fur", "4A4844", "8E8A7C", 3)
spot = stand(452, 22.5, -0.1)
s.melt(s.put("land", s.mesh(dog, fur), spot, facing(452, -0.45), 1.5), 0.1, 2)
s.put("land", s.mesh(mane, fur), spot, facing(452, -0.45), 1.5)
s.put("land", s.mesh(teeth, s.look("eyes", "FF3A1A", glow=9)), spot, facing(452, -0.45), 1.5)
chain = Shape()
for k in range(26):
    t = k / 25
    chain.ball(
        (0.24, 0.1, 0.14) if k % 2 else (0.24, 0.14, 0.09),
        (t * 7, 0, 2.7 * (1 - t) ** 2 + 0.15),
        0,
        6,
    )
s.put(
    "land",
    s.mesh(chain, iron),
    spot + rotation(facing(452, -0.45)) @ (0.6, 0.4, 0),
    facing(452, 0.5),
    1.0,
)
s.lamp(stand(448, 15.5, 6), 900, (0.6, 1, 0.75), 0.8)
s.lamp(stand(470, 29, 3), 260, (1, 0.35, 0.2), 0.6)

# --- Nastrond: a hall woven of serpents whose venom runs over the floor.
nest = Shape()
for k in range(26):
    x = -12 + k * 0.96
    for side in (-1, 1):
        t = np.linspace(0, 1, 22)
        y = side * (4.4 * (1 - np.clip(t * 1.6 - 0.6, 0, 1)) + 0.12 * np.sin(t * 20 + k * 3))
        z = np.where(t < 0.375, t / 0.375 * 4.4, 4.4 + (t - 0.375) / 0.625 * 4.6)
        nest.tube(np.stack([x + 0.26 * np.sin(t * 16 + k * 3.1), y, z], 1), 0.5, k % 2, 7)
    # The heads hang inwards through the roof, and some look out.
    y = -0.6 - (k % 3) * 0.3
    nest.tube(
        [(x, 0, 9), (x + 0.2, y, 10.0), (x + 0.1, y - 1.2, 10.3), (x, y - 2.0, 9.6)],
        (0.48, 0.42, 0.5, 0.12),
        k % 2,
        7,
    )
    for e in (-0.22, 0.22):
        nest.ball(0.13, (x + 0.1 + e, y - 1.5, 10.5), 2, 5)
nest.box((3.2, 1, 3.8), (0, -4.6, 0), 3)
for x in (-8, -4.5, 4.5, 8):
    nest.box((1.3, 1, 1.5), (x, -4.7, 1.8), 2)
scales = (
    s.look("scales", "1E4A30", "6AA050", 3, bump=0.9),
    s.look("scales2", "2E3E22", "9A9A4A", 3, bump=0.9),
)
venom = s.look("venom", "6AE83A", "D8FF7A", 1, glow=2.6, bump=0)
s.put("land", s.mesh(nest, (*scales, venom, dark)), at(625, 40, -EYE + 1.4), facing(625, 0.1), 1.0)
pools = Shape()
for k in range(22):
    pools.lathe(
        [(0.6 + dice.rand() * 1.3, 0), (0.5, 0.03)],
        12,
        (*at(625 + dice.randn() * 34, 20 + dice.rand() * 10)[:2], -EYE - 1.33),
    )
s.put("land", s.mesh(pools, venom))
for column in (590, 625, 660):
    s.lamp(at(column, 30, -EYE + 3.5), 700, (0.6, 1, 0.3), 1.4)
s.lamp(at(625, 42, 8), 1600, (0.6, 1, 0.35), 2)

# --- The road of the dead, between stones set like a ship, and the mounds.
shade = (
    Shape()
    .lathe([(0.5, 0), (0.42, 0.7), (0.34, 1.4), (0.2, 1.75)], 9, (0, 0, 0.1))
    .ball((0.24, 0.24, 0.28), (0, 0, 2.05))
    .tube([(0.32, 0, 1.6), (0.3, -0.5, 1.3)], 0.1, 0, 5)
)
helm = (
    Shape()
    .join(shade)
    .lathe([(0.32, 0), (0.24, 0.24), (0.01, 0.45)], 8, (0, 0, 2.1), 1)
    .lathe(
        [(0.55, 0), (0.5, 0.1), (0.1, 0.18)],
        12,
        (-0.42, -0.3, 1.1),
        1,
        True,
        math.pi / 2,
        -math.pi / 2,
    )
)
shade, helm = s.mesh(shade, ghost), s.mesh(helm, (ghost, s.look("shine", "B8FFD8", glow=2)))
for k in range(46):
    column = 700 + k * 6.6 + dice.randn() * 2
    s.put(
        "land",
        (shade, shade, helm)[k % 3],
        stand(column, 21 + 2 * math.sin(column / 30) + dice.randn() * 0.7, -0.05),
        facing(column, 1.4),
        1.0 + dice.rand() * 0.25,
    )
for k in range(22):
    b = k / 22 * math.tau
    q = at(830, 32) + rotation(facing(830)) @ (math.cos(b) * 9, math.sin(b) * 3.2, 0)
    high = 1.6 + 2.6 * abs(math.cos(b)) ** 3
    s.put(
        "land",
        s.mesh(boulder((0.62, 0.45, high), 200 + k, jag=0.25), smoothed),
        (*q[:2], float(ground(*q[:2]))),
        dice.rand(),
    )
for column, far, size in ((760, 36, 1.0), (905, 34, 1.2), (950, 40, 1.4)):
    mound = (
        Shape()
        .lathe([(6, 0), (5.2, 1.6), (3, 3), (0.1, 3.6)], 24)
        .box((1.7, 1.4, 2.2), (0, -5.0, 0), 1)
        .box((1.1, 1.6, 1.7), (0, -5.1, 0), 2)
    )
    s.put(
        "land",
        s.mesh(mound, (s.look("turf", "2A4430", "5E7E4A", 0.8, bump=1), smoothed, light)),
        stand(column, far, -0.4),
        facing(column, 0.2),
        size,
    )
    s.lamp(stand(column, far - 7.5 * size, 1.4), 130, (0.6, 1, 0.6), 0.4)
stones_ = s.look("rune", "5AF0A0", "C8FFD8", glow=1.2)
for k, (column, far, high) in enumerate(
    (
        (716, 16, 3.2),
        (878, 15.5, 3.8),
        (1002, 17, 3.4),
        (230, 20, 3),
        (408, 16, 2.8),
        (548, 16, 3.2),
    )
):
    s.put(
        "land",
        s.mesh(runestone(30 + k, high), (smoothed, stones_)),
        stand(column, far, -0.2),
        facing(column, dice.randn() * 0.3),
    )
    s.lamp(stand(column, far - 2, 1.6), 60, (0.45, 1, 0.65), 0.4)
# Baldr waits in a high seat with a light about him.
seat = (
    Shape()
    .box((1.9, 1.5, 1.6), (0, 0.2, 0), 0)
    .box((1.9, 0.35, 4.2), (0, 0.9, 0), 0)
    .box((2.1, 0.5, 0.4), (0, 0.9, 4.1), 1)
    .box((3.4, 3.2, 0.5), (0, -0.2, -0.45), 0)
)
s.put("land", s.mesh(seat, (smoothed, gold)), stand(1036, 19, 0.3), facing(1036, 0.15), 1.1)
s.melt(
    s.put(
        "land",
        s.mesh(
            person(3.9, 0, 0, arm=-0.9, sit=True), s.look("baldr", "FFE8A0", "FFFFF0", glow=0.5)
        ),
        stand(1036, 18.6, 0.35),
        facing(1036, 0.15),
        1.1,
    ),
    0.09,
    2,
)
s.lamp(stand(1036, 15.5, 4.5), 260, (1, 0.95, 0.65), 0.6)

# --- Bare trees, bones, small fires that burn over graves.
for k in range(3):
    tree, path = trunk(7.5, 0.42, 60 + k, 0.2, 6)
    boughs(tree, path, 3.6, 70 + k, 9, start=0.4, up=0.25, forks=4)
    tree = s.mesh(tree, plank)
    for j in range(9):
        column, far = (k * 120 + j * 120 + dice.randn() * 16) % ROUND, 24 + dice.rand() * 26
        if min(off(column, c) for c in (72, 335, 625, 466, 1036)) > 58:
            s.put("land", tree, stand(column, far, -0.3), dice.rand() * 6, 0.9 + dice.rand() * 0.7)
wisp = s.mesh(
    Shape().lathe([(0.05, 0), (0.24, 0.35), (0.17, 0.75), (0.01, 1.3)], 7),
    s.look("wisp", "4AF0B0", "E0FFE8", 2, glow=1.6, bump=0),
)
for k in range(56):
    column, far = dice.rand() * ROUND, 11 + dice.rand() ** 2 * 26
    spot = stand(column, far, 0.3 + dice.rand())
    if spot[2] > -EYE - 0.5:
        s.put("land", wisp, spot, 0, 0.5 + dice.rand() * 0.6)
skull = Shape().ball((0.32, 0.38, 0.34), (0, 0, 0.36)).box((0.34, 0.3, 0.2), (0, -0.12, 0.02))
for x in (-0.13, 0.13):
    skull.ball(0.1, (x, -0.33, 0.36), 1, 6)
skull = s.mesh(skull, (bone, dark))
for k in range(26):
    spot = stand(dice.rand() * ROUND, 7.5 + dice.rand() * 4)
    s.put("land", skull, spot, dice.rand() * 6, 0.9)

# --- Over it the roots of Yggdrasil come down through the roof.
bark = s.look("root", "2E241C", "80684E", 0.3, stretch=(1, 1, 0.3), bump=1.2)
hanging_roots(
    s, "sky", bark, ((190, 78, 7, 14, 10), (470, 84, 4.6, 34, -9), (842, 80, 6, 24, 8)), 5
)
for k in range(9):
    # Smaller roots that come down through the vault by themselves.
    column = (TRUNK + 60 + k * 104) % ROUND
    head, foot = at(column, 62, 74), at(column + 14, 48 + dice.rand() * 12, 22 + dice.rand() * 26)
    t = np.linspace(0, 1, 26)[:, None]
    line = (
        head
        + (foot - head) * t
        + np.stack([np.sin(t[:, 0] * 8 + k), np.cos(t[:, 0] * 7 + k), 0 * t[:, 0]], 1) * 2.4 * t
    )
    s.put("sky", s.mesh(Shape().tube(line, 2.4 - 2.3 * t[:, 0], 0, 10), bark))
cavern(s, "sky", rock, "24382E", "5E7E6C", 47)
for column, power, color in (
    (70, 9000, (0.5, 1, 0.6)),
    (206, 8000, (0.65, 1, 0.75)),
    (335, 12000, (0.9, 0.95, 0.6)),
    (466, 6000, (0.4, 0.9, 0.7)),
    (625, 16000, (0.55, 1, 0.3)),
    (830, 11000, (0.35, 1, 0.75)),
    (1020, 9000, (0.8, 1, 0.6)),
):
    s.lamp(at(column, 52, 26), power, color, 6)

for k in range(30):
    column = k * 36 + dice.randn() * 9
    s.put(
        "near",
        s.mesh(boulder((0.8, 0.7, 0.8 + dice.rand() * 0.5), k), smoothed),
        (*at(column, 5.6)[:2], -6.3),
    )
    if k % 5 == 0:
        s.put(
            "near",
            skull,
            (*at(column + 14, 5.2)[:2], -5.8),
            facing(column, dice.randn() * 0.4),
            0.8,
        )
    if k % 5 == 2:
        s.put("near", wisp, (*at(column + 10, 5.4)[:2], -5.9), 0, 0.45)
blades, tint = grass(
    [(*at(dice.rand() * ROUND, 5.3 + dice.rand())[:2], -6.2) for _ in range(150)],
    1.5,
    5,
    [rgb(c) for c in ("9AB8A0", "D8E8C8", "6E9C90")],
    0.035,
    4,
)
s.put(
    "near",
    s.mesh(blades, s.look("blade", "D0D0D0", "FFFFFF", 0.6, tinted=True, bump=0, glow=0.15), tint),
)


def after(name, image, mask):
    image = lift(image, 0.66, 1.1)
    if name == "sky":
        image, mask = shine(image, mask, 72, 190, 130, "9CFFC8", 0.75)
        image, mask = shine(image, mask, 625, 270, 130, "B8FF7A", 0.4)
    return image, mask


s.render(
    ("sky", "land", "near"),
    after=after,
    style=engraving("06241E", "ECFFD8", 5, 0.42),
    color=1.2,
    thin=("land", "near"),
)
