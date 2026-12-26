"""Jotunheim, the land of the giants, under the northern lights: the hall of
Utgard whose gate no one can see over, Skrymir asleep with his mitten beside
him, the well of Mimir with the eye that Odin left there, an eagle that is a
giant, a mammoth, and firs that look like grass beside it all."""

from norse import *

s = Scene(
    "jotunheim",
    (330, 0.5, 1.7, (0.66, 0.84, 1.0), 0.06),
    (3600, "7FB0B8", "2E5A78"),
    300,
    (0.36, 0.56, 0.70),
    0.85,
)
EYE = 8
dice = np.random.RandomState(24)


def peaks(x, y):
    column, far = around(x, y)
    z = (
        (ridged(x / 1500, y / 1500, 23, 7, 0.46) * 1.45 - 0.28).clip(0)
        * 2300
        * smooth(far, 600, 1500)
    )
    gap = smooth(off(column, TRUNK), 90, 45) * 0.45 + smooth(off(column, 640), 120, 60) * 0.55

    return z * (1 - gap) - 40


def ice(x, y, z, slope):
    rock = fade(rgb("26384E"), rgb("56687A"), smooth(rough(x / 90, y / 90, 12), -0.4, 0.6))
    snow = smooth(z + rough(x / 160, y / 160, 9) * 300 - slope * 1000, -260, 60)
    return fade(rock, rgb("EAF6FF"), snow)


s.land(
    "far",
    peaks,
    ice,
    s.look("rock", "E0E0E0", "FFFFFF", 0.02, tinted=True, bump=0.5),
    620,
    5200,
    420,
    2160,
)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.6 + rough(x / 20, y / 20, 3, 5) * 1.4 * smooth(far, 5, 22)
    lake = smooth(off(column, 640), 120, 90) * smooth(far, 19, 24) * smooth(far, 300, 200)
    z = z + smooth(far, 60, 260) * (rough(x / 80, y / 80, 5, 4) * 16 + 14) * (1 - lake)
    return z * (1 - lake) + (-EYE - 2) * lake


def snowy(x, y, z, slope):
    drift = fade(rgb("B8D0E4"), rgb("F6FCFF"), smooth(rough(x / 6, y / 6, 9), -0.6, 0.5))
    bare = smooth(slope + rough(x / 7, y / 7, 10) * 0.1, 0.12, 0.24)
    return fade(drift, rgb("4A5868"), bare)


white = s.look("snow", "D8D8D8", "FFFFFF", 0.7, tinted=True, bump=0.7)
s.land("land", ground, snowy, white, 4, 640, 420, 1080)
stand = standing(ground)
frozen = s.look("ice", "5E9AB8", "A8DCE8", 0.12, rough=0.08, bump=0.12)
s.put("land", s.mesh(Shape().lathe([(330, 0), (330, 0.05)], 100), frozen), (0, 0, -EYE - 0.2))
stone = s.look("stone", "3E4C5E", "7A8A9C", 0.16, bricks=(6.5, 3.4), bump=0.8)
cut = s.look("cut", "4E5C70", "8E9EB0", 0.4, bump=0.7)
cap = s.look("cap", "D8E8F4", "FFFFFF", 0.5)
light = s.look("light", "FF9A3A", "FFD078", 0.5, glow=3.6)
dark = s.look("dark", "0E141E", "1E2836", 1)
plank = s.look("plank", "3A2E2A", "6E5846", 0.9, bump=0.8)
iron = s.look("iron", "262A32", "5A626E", 0.8, metal=0.4, rough=0.5)

# --- Utgard: walls like cliffs, a gate with bars wide enough for a small god
# to creep through.
keep = Shape()
for k, (x, wide, high) in enumerate(
    ((-52, 20, 40), (-34, 22, 30), (34, 22, 30), (52, 20, 42), (-16, 14, 52), (16, 14, 52))
):
    keep.box((wide, 18, high), (x, 6 + abs(x) * 0.12, 0), 0, top=0.9)
    keep.box((wide * 0.94, 17, 1.6), (x, 6 + abs(x) * 0.12, high), 2)
    for t in np.linspace(-0.4, 0.4, 4):
        keep.box((wide * 0.13, 17, 3.4), (x + t * wide * 0.94, 6 + abs(x) * 0.12, high), 1)
        keep.box((wide * 0.14, 17.2, 0.6), (x + t * wide * 0.94, 6 + abs(x) * 0.12, high + 3.4), 2)
    if high > 35:
        for z in (0.45, 0.72):
            keep.box((2.4, 0.6, 5.4), (x, 6 + abs(x) * 0.12 - 9 * (1 - 0.1 * z), high * z), 3)
keep.box((19, 12, 8), (0, 8, 31), 0).box((19.4, 12.4, 1.2), (0, 8, 39), 2)
for x in np.linspace(-8, 8, 9):
    keep.box((0.7, 0.7, 31), (x, 1.5, 0), 5)
for z in (7, 15, 23, 30):
    keep.box((19, 0.8, 0.9), (0, 1.4, z), 5)
hallroof = [(-26, 0), (26, 0), (0, 26)]
keep.box((48, 40, 26), (0, 44, 0), 0).slab(hallroof, 44, (0, 44, 26), 4).slab(
    [(-27, 1.2), (0, 28.4), (27, 1.2), (0, 26.4)], 43, (0, 44, 26), 2
)
keep.box((5, 1, 9), (0, 21.5, 34), 3)
for side in (-1, 1):
    keep.tube(
        [(side * 25, 21.6, 26), (0, 21.6, 53), (-side * 7, 21.6, 60), (-side * 11, 21.6, 58)],
        (1.3, 1.3, 1.1, 0.4),
        4,
        7,
    )
runes(keep, (-7.5, 1.8, 33), 3.6, 6, 3, 4, 0.09, False)
s.put(
    "land",
    s.mesh(keep, (stone, cut, cap, light, plank, iron)),
    at(96, 105, -EYE + 2),
    facing(96, 0.08),
    0.95,
)
s.lamp(at(96, 98, 10), 30000, (1, 0.62, 0.3), 5)
road = Shape()
for k in range(24):
    road.join(
        boulder((2.2, 2.0, 0.35), k, jag=0.2),
        at(96 + 4 * math.sin(k * 0.5), 13 + k * 3.8, 0)
        + (0, 0, float(ground(*at(96 + 4 * math.sin(k * 0.5), 13 + k * 3.8)[:2]))),
    )
s.put("land", s.mesh(road, cut))

# --- Skrymir, asleep on his back, a hill among hills; thunder does not wake him.
cloth, skin, hair = (
    s.look("cloth", "6A7A5A", "A8B088", 0.35, bump=1),
    s.look("skin", "A89A92", "DCCCC0", 0.4, bump=0.6),
    s.look("hair", "9A5A2E", "E0A058", 0.6, stretch=(1, 1, 4), bump=1),
)
body = Shape().ball((10, 5.4, 5.2), (0, 0, 2.6)).ball((6, 5.2, 4.6), (9, 0, 2.4))
for y in (-2.2, 2.2):
    body.tube([(-7, y, 2.4), (-13, y * 1.3, 5.2), (-18, y * 1.4, 1.6)], (2.6, 2.0, 1.4), 0, 10)
    body.ball((1.3, 1.5, 2.6), (-19.2, y * 1.4, 2.4))
s.melt(s.put("land", s.mesh(body, cloth), stand(428, 38, -0.6), facing(428, 0.12), 1.35), 0.5, 3)
face = (
    Shape()
    .ball((3.6, 3.3, 3.3), (0, 0, 0))
    .ball((0.75, 0.8, 1.3), (0.1, 0, 3.5))
    .ball((1.3, 2.4, 0.7), (1.0, 0, 2.7))
    .ball((0.9, 0.5, 1.2), (0, 3.2, 0))
    .ball((0.9, 0.5, 1.2), (0, -3.2, 0))
    .ball((0.55, 1.5, 0.5), (-1.3, 0, 3.0))
)
sleeper = stand(428, 38, -0.6) + rotation(facing(428, 0.12)) @ (23, 0, 5.2)
s.melt(s.put("land", s.mesh(face, skin), sleeper, facing(428, 0.12), 1.35), 0.25, 3)
beard = Shape()
for k in range(130):
    y, q = dice.randn() * 1.3, dice.rand()
    beard.tube(
        [
            (-1.6 - q * 0.8, y, 2.0 - abs(y) * 0.3),
            (-4.0 - q * 2.5, y * 1.5, 1.9),
            (-5.4 - q * 3.4, y * 1.8, 1.0 - q),
        ],
        (0.45, 0.36, 0.08),
        0,
        5,
    )
for k in range(80):
    b = dice.rand() * math.tau
    beard.tube(
        [
            (2.4, math.cos(b) * 2.4, math.sin(b) * 2.4),
            (4.6, math.cos(b) * 3.2, math.sin(b) * 2.4 - 0.8),
            (5.6 + dice.rand() * 1.6, math.cos(b) * 3.8, -2.6),
        ],
        (0.5, 0.4, 0.1),
        0,
        5,
    )
s.put("land", s.mesh(beard, hair), sleeper, facing(428, 0.12), 1.35)
arm = (
    Shape()
    .tube([(6, -4.6, 4.6), (1, -6.4, 3.2), (-4, -5.4, 5.6)], (2.1, 1.7, 1.3), 0, 10)
    .ball((1.7, 1.3, 1.1), (-5.2, -5.1, 6.2), 1)
)
s.put("land", s.mesh(arm, (cloth, skin)), stand(428, 38, -0.6), facing(428, 0.12), 1.35)
# The mitten in which the gods once spent a night, taking it for a hall.
mitten = (
    Shape()
    .ball((3.6, 5.2, 2.5), (0, 0, 2.2))
    .ball((1.5, 2.7, 1.5), (3.8, -0.8, 1.7), 0, 12, 0.6)
    .lathe([(3.1, 0), (3.3, 1.3)], 20, (0, 4.6, 2.2), 1, True, math.pi / 2, math.pi / 2)
)
s.put(
    "land",
    s.mesh(mitten, (s.look("mitten", "8E3A30", "C86A50", 0.6, bump=1), cap)),
    stand(500, 28, -0.4),
    facing(500, 0.5 + math.pi),
    0.95,
)
fire = Shape()
for k in range(7):
    b = k / 7 * math.tau
    fire.tube([(math.cos(b) * 0.7, math.sin(b) * 0.7, 0), (0, 0, 0.8)], 0.09, 0, 5).lathe(
        [(0.2, 0), (0.26, 0.4), (0.01, 1.3 + (k % 3) * 0.3)],
        6,
        (math.cos(b) * 0.2, math.sin(b) * 0.2, 0.1),
        1,
    )
s.put(
    "land",
    s.mesh(fire, (plank, s.look("flame", "FF7A1C", "FFD04A", 2, glow=5, bump=0))),
    stand(516, 20),
    0,
)
s.lamp(stand(516, 19.5, 1.4), 240, (1, 0.55, 0.22), 0.4)

# --- The well of Mimir under a root of the tree.
well = Shape()
for k in range(20):
    b = k / 20 * math.tau
    well.join(
        boulder((0.75, 0.6, 0.7), k, jag=0.2),
        (math.cos(b) * 3.1, math.sin(b) * 3.1, 0.2 + 0.2 * (k % 2)),
    )
well.lathe([(2.9, 0.2), (2.9, 0.21)], 30, look=1).ball((0.62, 0.62, 0.5), (0, 0, 0.55), 2).ball(
    (0.32, 0.22, 0.32), (0, -0.42, 0.72), 3
).ball((0.15, 0.1, 0.15), (0, -0.6, 0.78), 4)
s.put(
    "land",
    s.mesh(
        well,
        (
            cut,
            s.look("wise", "2AD0D8", "B8FFF4", 0.8, glow=2.2, bump=0),
            s.look("eyeball", "F4FCFF", glow=0.8),
            s.look("iris", "2A6AF0", glow=1.5),
            dark,
        ),
    ),
    stand(222, 15.5, 0),
    facing(222),
)
s.lamp(stand(222, 15, 2.2), 420, (0.35, 1, 0.95), 0.8)
giant = s.look("elder", "566A74", "9AB0B0", 1, bump=0.8)
s.melt(
    s.put(
        "land",
        s.mesh(person(6.6, 0, 0, arm=-0.9, sit=True), giant),
        stand(248, 18, -0.2),
        facing(248, -0.7),
        0.95,
    ),
    0.12,
    2,
)
white_beard = Shape()
for k in range(40):
    white_beard.tube(
        [
            (dice.randn() * 0.18, -0.4, 5.2),
            (dice.randn() * 0.35, -0.9, 3.9),
            (dice.randn() * 0.5, -1.0, 2.4 + dice.rand()),
        ],
        (0.14, 0.12, 0.02),
        0,
        5,
    )
s.put("land", s.mesh(white_beard, cap), stand(248, 18, -0.2), facing(248, -0.7), 0.95)

# --- A mammoth and her calf; an eagle on a crag; a bridge of ice; stone men.
wool = s.look("wool", "3A2A20", "74543C", 1.2, stretch=(1, 1, 0.4), bump=1.2)
beast = (
    Shape()
    .ball((2.6, 1.7, 1.9), (0, 0, 3.7))
    .ball((1.7, 1.5, 1.8), (1.9, 0, 4.7))
    .ball((1.15, 1.05, 1.4), (3.4, 0, 5.2))
)
for x in (-1.7, 1.7):
    for y in (-0.9, 0.9):
        beast.tube([(x, y, 3), (x, y, 0)], (0.85, 0.62), 0, 9)
beast.tube(
    [(4.2, 0, 4.9), (4.9, 0, 3.3), (4.9, 0, 1.8), (5.5, 0, 1.2)], (0.5, 0.4, 0.3, 0.22), 0, 8
).tube([(-2.5, 0, 4.2), (-2.9, 0, 2.6)], 0.14, 0, 5)
for y in (-0.6, 0.6):
    beast.tube(
        [(4.0, y, 4.3), (5.0, y * 1.8, 3.0), (6.3, y * 1.9, 3.1), (6.8, y * 1.2, 4.3)],
        (0.25, 0.23, 0.17, 0.03),
        1,
        7,
    ).ball((0.2, 0.7, 0.8), (3.0, y * 1.9, 5.0), 0, 8)
beast = s.mesh(beast, (wool, s.look("tusk", "E8E0C8", "FFFFFF", 1)))
s.put("land", beast, stand(748, 27, -0.1), facing(748, 0.25), 1.15)
s.put("land", beast, stand(778, 25, -0.1), facing(778, 0.1), 0.55)
crag = s.look("crag", "3A4858", "72849A", 0.3, bump=1)
for column, far, high, r in (
    (880, 30, 17, 6),
    (330, 120, 62, 24),
    (1010, 110, 70, 26),
    (560, 150, 60, 24),
):
    s.put(
        "land",
        s.mesh(cliff(high, r, int(column), top=0.42, foot=1.7, jag=0.42), crag),
        stand(column, far, -2),
    )
    s.put(
        "land",
        s.mesh(cliff(1.2, r * 0.5, int(column) + 1, foot=1.05), cap),
        stand(column, far, high - 2.4),
    )
bird = (
    Shape()
    .ball((1.0, 1.1, 1.9), (0, 0, 2.1))
    .ball((0.65, 0.75, 0.7), (0, -0.3, 4.3), 1)
    .lathe([(0.32, 0), (0.02, 1.0)], 6, (0, -0.9, 4.2), 2, True, 0, 0)
)
for side in (-1, 1):
    for k in range(8):
        b = 0.2 + k * 0.17
        tip = np.array((side * (1.0 + 5.6 * math.cos(b)), 0.3, 3 + 4.6 * math.sin(b)))
        bird.tube(
            [
                (side * 0.7, 0.2, 3.2),
                (np.array((side * 0.7, 0.2, 3.2)) + tip) / 2 + (0, 0, 0.7),
                tip,
            ],
            (0.85, 0.8, 0.25),
            0,
            6,
        )
s.put(
    "land",
    s.mesh(bird, (s.look("plume", "2A2A30", "6A6258", 0.8), cap, s.look("beak", "D8A030"))),
    stand(880, 30, 14.6),
    facing(880, 0.2),
    0.9,
)
troll = (
    Shape()
    .box((2.6, 1.8, 3.4), top=0.8)
    .box((1.6, 1.4, 1.5), (0, -0.1, 3.4), top=0.85)
    .box((0.5, 0.5, 0.7), (0, -0.9, 3.8))
    .box((0.8, 0.9, 2.8), (-1.6, 0, 0.6))
    .box((0.8, 0.9, 2.8), (1.6, 0, 0.6))
)
troll = s.mesh(troll, crag)
for column, far, size in (
    (920, 22, 1.2),
    (946, 25, 1.5),
    (968, 21, 1.0),
    (985, 26, 1.3),
    (330, 24, 1.1),
):
    s.put(
        "land",
        troll,
        stand(column, far, -0.3),
        facing(column, dice.randn() * 0.4),
        size,
        dice.randn() * 0.1,
    )
arch = Shape()
for t in np.linspace(0, math.pi, 30):
    arch.join(
        boulder((3.0, 3.4, 2.6), int(t * 40), jag=0.35), (math.cos(t) * 26, 0, math.sin(t) * 19 - 2)
    )
s.put(
    "land",
    s.mesh(arch, s.look("blue", "4A9AC8", "C8F4FF", 0.2, rough=0.2, glow=0.12)),
    at(640, 78, -EYE),
    facing(640, 0.2),
)
berg = [s.mesh(boulder((3, 2.6, 3.4), 60 + k, jag=0.5), s.look("blue", "")) for k in range(3)]
for k in range(16):
    s.put(
        "land",
        berg[k % 3],
        at(640 + dice.randn() * 45, 32 + dice.rand() * 90, -EYE - 0.4),
        dice.rand() * 6,
        0.4 + dice.rand() * 0.9,
    )
s.put(
    "land",
    s.mesh(runestone(5, 6.5), (cut, s.look("rune", "3AE0F0", "B0FFFF", glow=2))),
    stand(140, 16.5, -0.2),
    facing(140, 0.25),
)
s.put(
    "land",
    s.mesh(runestone(8, 5), (cut, s.look("rune", ""))),
    stand(600, 17, -0.2),
    facing(600, -0.2),
)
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
    fir.append(s.mesh(tree, (s.look("fir", "14302E", "2E5648", 0.6, bump=0), plank, cap)))
for k in range(900):
    column, far = dice.rand() * ROUND, 20 * (22 ** dice.rand())
    x, y, _ = at(column, far)
    if (
        noise(x / 50, y / 50, 40) < 0.02
        or off(column, 640) < 115
        or off(column, 96) < 22
        or off(column, 428) < 62
        and far < 70
        or off(column, 500) < 20
        and far < 40
        or far < 34
        and off(column, 235) < 30
    ):
        continue
    s.put("land", fir[k % 3], stand(column, far, -0.3), dice.rand() * 6, 0.35 + dice.rand() * 0.55)

# --- Close by: drifts, dry grass, footprints of someone large.
berry = s.mesh(crystals(3, 7), s.look("icicle", "8AC8E8", "E8FAFF", 1, rough=0.1, glow=0.25))
for k in range(30):
    column = k * 36 + dice.randn() * 9
    s.put(
        "near",
        s.mesh(boulder((1.1, 0.8, 0.55 + dice.rand() * 0.3), k, jag=0.12), cap),
        (*at(column, 5.6)[:2], -6.4),
    )
    if k % 3 == 1:
        s.put("near", berry, (*at(column + 10, 5.5)[:2], -6.1), k, 0.55)
blades, tint = grass(
    [(*at(dice.rand() * ROUND, 5.3 + dice.rand())[:2], -6.2) for _ in range(420)],
    0.9,
    5,
    [rgb(c) for c in ("8E8A6A", "C8C09A", "5E6A6A")],
    0.04,
    4,
)
s.put(
    "near",
    s.mesh(blades, s.look("blade", "D0D0D0", "FFFFFF", 0.6, tinted=True, bump=0, glow=0.2), tint),
)

# --- The sky: northern lights over the snow.
night = heaven(
    (
        (-160, "0C1C3E"),
        (-20, "14386A"),
        (120, "2A6A92"),
        (220, "5EA4B4"),
        (300, "B8DCD8"),
        (480, "B8DCD8"),
    ),
    ((640, 300, 160, "FFE4C0", 0.55),),
)
y, x = np.mgrid[-OVER:TALL, 0:ROUND].astype(np.float32)
turn = x / ROUND * math.tau
for k, (color, base, wave) in enumerate(
    (("7AF0B0", 70, 34), ("5AD8E0", 10, 46), ("B07AF0", 120, 30))
):
    crest = base + wave * np.sin(turn * (2 + k) + k * 2) + 18 * np.sin(turn * 7 + k)
    rays = 0.55 + 0.45 * noise(np.sin(turn) * 26 + 60 + k * 9, np.cos(turn) * 26 + 60, 90 + k)
    up = crest - y
    glow_ = (
        np.where(up > 0, np.exp(-up / 74), np.exp(up / 7))
        * rays
        * (0.5 + 0.5 * np.sin(turn * 1.0 + k * 2.1))
    )
    share = np.clip(glow_ * 0.72, 0, 1)[..., None]
    night = night * (1 - share) + np.array([int(color[i : i + 2], 16) for i in (4, 2, 0)]) * share
stars = np.random.RandomState(7)
for k in range(420):
    row, column = int(stars.rand() ** 1.5 * 280), stars.randint(ROUND)
    night[row, column] += (255 - night[row, column]) * (0.3 + stars.rand() * 0.6) * (1 - row / 320)
bark = s.look("bark", "2A3240", "7A8CA0", 0.22, stretch=(1, 1, 0.22), bump=1.2)
world_tree(
    s,
    "sky",
    bark,
    210,
    44,
    -30,
    640,
    7,
    9,
    ((150, 260, 330), (290, 240, 400), (120, 120, 30), (262, 130, 26)),
)
s.render(
    ("sky", "far", "land", "near"),
    after=lambda name, image, mask: (
        over(image, mask, np.float32(night)) if name == "sky" else (image, mask)
    ),
    color=1.12,
)
