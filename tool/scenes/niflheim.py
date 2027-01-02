"""Niflheim, the realm of mist and rime, after Snorri: the spring Hvergelmir
that boils in the cold and the rivers that run from it, the dragon Nidhogg who
gnaws at the root of the tree, the cow Audhumla licking the first of the gods
out of the ice, a giant of rime, falls that froze as they fell, and a ship that
never came home."""

from norse import *

s = Scene(
    "niflheim",
    (300, 0.45, 1.9, (0.90, 0.96, 1.0), 0.2),
    (900, "CFE6F6", "7FB0DC"),
    300,
    (0.58, 0.74, 0.90),
    0.75,
)
EYE = 8
dice = np.random.RandomState(64)
SPRING = at(66, 25)


def peaks(x, y):
    column, far = around(x, y)
    z = massif(x, y, 430, 63) * 330 * smooth(far, 130, 420)
    return z * (1 - smooth(off(column, TRUNK), 70, 30) * 0.5) - 16


def ice(x, y, z, slope):
    blue = ("2A4A86", "4A7CB8", "7CB4DC", "BCE4F4")
    return mountain(x, y, z, slope, 240, 0.4, stone=blue, seed=63)


s.land(
    "far",
    peaks,
    ice,
    s.look("rock", "E0E0E0", "FFFFFF", 0.06, tinted=True, bump=0.6),
    130,
    900,
    360,
    2160,
)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.7 + rough(x / 16, y / 16, 3, 5) * 1.6 * smooth(far, 5, 22)
    z = z + smooth(far, 45, 120) * (ridged(x / 50, y / 50, 5, 4) * 13)
    d = np.hypot(x - SPRING[0], y - SPRING[1])
    z = z + 1.5 * np.exp(-(((d - 8.6) / 1.5) ** 2)) - 5 * smooth(d, 8, 6.4)
    # Elivagar: the rivers that run from the spring.
    down = 0
    for middle, wave, wide in ((118, 14, 1.5), (300, 26, 2.1), (640, 40, 2.4), (980, 22, 1.8)):
        line = middle + wave * np.sin(far / 8 + middle)
        down = np.maximum(
            down, np.exp(-((off(column, line) / FOCUS * far / wide) ** 4)) * smooth(far, 10, 13)
        )
    down = np.maximum(
        down, smooth(off(column, 565), 74, 58) * smooth(far, 19, 23) * smooth(far, 80, 60)
    )
    return z * (1 - down) + (-EYE - 1.9) * down


def snowy(x, y, z, slope):
    drift = fade(rgb("8EC4EE"), rgb("F4FCFF"), smooth(rough(x / 6, y / 6, 9), -0.6, 0.5))
    bare = smooth(slope + rough(x / 7, y / 7, 10) * 0.12, 0.10, 0.24)
    return fade(drift, rgb("3E8CCC"), bare)


white = s.look("snow", "D8D8D8", "FFFFFF", 0.7, tinted=True, bump=0.7)
s.land("land", ground, snowy, white, 4, 180, 380, 1080)
stand = standing(ground)
water = s.look("water", "1E5A80", "5CB4D4", 0.25, rough=0.06, bump=0.12)
s.put("land", s.mesh(Shape().lathe([(120, 0), (120, 0.05)], 100), water), (0, 0, -EYE - 0.2))
blue = s.look("blue", "3E92C4", "C4F2FF", 0.35, rough=0.12, glow=0.14, bump=0.6)
clear = s.look("clear", "8CD0EC", "F0FCFF", 0.8, rough=0.08, glow=0.2)
cap = s.look("cap", "DCECF6", "FFFFFF", 0.5)
stone = s.look("stone", "46586A", "8C9EB0", 0.8, bump=0.8)
plank = s.look("plank", "3A3634", "7A7068", 1.0, bump=0.8)
bright = s.look("bright", "FFFFFF", glow=1.4, bump=0)

# --- Hvergelmir: it seethes under a rim of rime.
rim = Shape()
for k in range(34):
    b = k / 34 * math.tau
    rim.join(
        crystals(k % 5, 6), (math.cos(b) * 8.4, math.sin(b) * 8.4, 1.0), b, 0.75 + dice.rand() * 0.5
    )
s.put("land", s.mesh(rim, clear), (*SPRING[:2], -EYE + 1.6))
pool = Shape().lathe([(7.6, 0), (7.6, 0.05)], 50)
for k in range(150):
    b, r = dice.rand() * math.tau, dice.rand() ** 0.6 * 6.2
    size = 0.16 + dice.rand() * 0.55 * (1.2 - r / 6.2)
    pool.ball(size, (math.cos(b) * r, math.sin(b) * r, 0.1 + (1.2 - r / 6.2) * 0.35), 1, 8)
for k in range(9):
    b = k / 9 * math.tau
    pool.tube(
        [
            (math.cos(b) * 0.7, math.sin(b) * 0.7, 0),
            (math.cos(b) * 1.3, math.sin(b) * 1.3, 2.4 + (k % 3)),
            (math.cos(b) * 2.2, math.sin(b) * 2.2, 1.6),
        ],
        (0.45, 0.3, 0.05),
        1,
        6,
    )
s.put(
    "land",
    s.mesh(pool, (s.look("seethe", "1A9AC0", "8CF4FF", 0.6, glow=0.9, bump=0.2), clear)),
    (*SPRING[:2], -EYE + 1.5),
)
s.lamp((*SPRING[:2], -EYE + 5), 1500, (0.55, 0.95, 1), 2)

# --- Nidhogg: he winds about the root of the tree and bites into it.
bark = s.look("bark", "343C46", "8896A4", 0.3, stretch=(1, 1, 0.25), bump=1.2)
s.look("deep", "343C46", "8896A4", 0.16, stretch=(1, 1, 0.22), bump=1.2)
foot = at(212, 34, -EYE)
t = np.linspace(0, 1, 40)
high = at(246, 62, 0)  # Where the root goes back into the ground.
root = np.stack(
    [
        foot[0] + (high[0] - foot[0]) * t**1.6 + np.sin(t * math.pi) * 2.5,
        foot[1] + (high[1] - foot[1]) * t**1.6,
        -EYE - 1 + 25 * np.sin(math.pi * t**0.75) - 3 * t,
    ],
    1,
)
s.put("land", s.mesh(Shape().tube(root, 3.9 - 1.4 * t + 1.6 * np.exp(-t * 9), 0, 20), bark))
for k in range(6):
    b = k / 6 * math.tau
    q = np.linspace(0, 1, 12)
    s.put(
        "land",
        s.mesh(
            Shape().tube(
                np.stack(
                    [
                        foot[0] + np.cos(b + q) * (2 + q * 8),
                        foot[1] + np.sin(b + q) * (2 + q * 8),
                        -EYE + 3.4 * (1 - q) ** 2 - 0.2,
                    ],
                    1,
                ),
                1.5 * (1 - q) + 0.2,
                0,
                9,
            ),
            bark,
        ),
    )
q = np.linspace(0, 1, 150)
turns = q * math.tau * 2.3 + 3.4
wide = 6.0 + 1.0 * np.sin(q * 5)
centre = np.stack([np.interp(q * 0.2, t, root[:, i]) for i in range(2)], 1)
body = np.stack(
    [centre[:, 0] + np.cos(turns) * wide, centre[:, 1] + np.sin(turns) * wide, -EYE + 1.1 + 13 * q],
    1,
)
thick = 1.45 * np.clip(q * 5, 0.04, 1) ** 0.7
front = at(212, 1) * 1.0
neck_end = body[-1] + np.array(((foot - body[-1])[0] * 0.2, 0, 0))
aim = -at(212, 1)
side = np.array((aim[1], -aim[0], 0))
head = centre[-1].tolist() + [-EYE + 19.5]
head = np.array(head) + aim * 6.6 + side * 3.6
last = body[-1]
neck = np.array(
    [
        last
        + (head - last) * u
        + np.array((0, 0, 3.6)) * math.sin(u * math.pi)
        + aim * 1.8 * math.sin(u * math.pi)
        for u in np.linspace(0.05, 1, 12)
    ]
)
dragon = Shape().tube(
    np.concatenate([body, neck]), np.concatenate([thick, np.linspace(1.4, 1.0, 12)]), 0, 14
)
spine = Shape()
for k in range(12, 148, 3):
    out = body[k] - np.array((*centre[k], body[k][2]))
    out /= np.linalg.norm(out)
    spine.tube(
        [
            body[k] + out * thick[k] * 0.8 + (0, 0, 0.5),
            body[k] + out * (thick[k] + 1.0) + (0, 0, 1.4),
        ],
        (0.42, 0.02),
        0,
        5,
    )
toward = -side * 0.94 - np.array((0, 0, 0.25))
dragon.tube([head, head + toward * 1.5, head + toward * 3.4], (1.7, 1.4, 0.75), 0, 10).tube(
    [head + (0, 0, -0.8), head + toward * 2.6 + (0, 0, -1.5)], (0.85, 0.4), 0, 8
)
for sgn in (-1, 1):
    spine.tube(
        [
            head + aim * sgn * 0.6 + (0, 0, 0.8),
            head + aim * sgn * 1.0 - toward * 1.7 + (0, 0, 2.0),
            head + aim * sgn * 0.9 - toward * 3.2 + (0, 0, 2.3),
        ],
        (0.4, 0.28, 0.03),
        0,
        6,
    )
for k in range(5):
    spine.lathe(
        [(0.17, 0), (0.01, 0.8)],
        5,
        head + toward * (1.4 + k * 0.4) + aim * 0.45 + (0, 0, -0.6),
        1,
        True,
        0,
        math.pi,
    )
eye = Shape().ball((0.36, 0.36, 0.3), head + toward * 1.0 + aim * 1.5 + (0, 0, 0.6), 0, 8)
hide = s.look("hide", "0C3A40", "2E8A84", 0.9, bump=1.1, rough=0.4)
s.put("land", s.mesh(dragon, hide))
s.put("land", s.mesh(spine, (s.look("horn", "B8D0DC", "F0FAFF", 1), cap)))
s.put("land", s.mesh(eye, s.look("eye", "FF8A2A", glow=8)))
for sgn, column in ((-1, 176), (1, 250)):
    # Folded wings that stand up behind the coils.
    base = np.array((*centre[90], -EYE + 9.5)) + side * sgn * -5.4
    wing = Shape()
    tips = [
        base + side * -sgn * (3 + k * 2.1) + (0, 0, 11.5 - k * 3.0) - aim * 1.5 for k in range(5)
    ]
    elbow = base + side * -sgn * 2.4 + np.array((0, 0, 6.4))
    wing.tube([base, elbow, tips[0]], (0.5, 0.38, 0.06), 1, 6)
    for tip in tips[1:]:
        wing.tube([elbow, (elbow + tip) / 2 + (0, 0, 0.5), tip], (0.26, 0.2, 0.04), 1, 5)
    for a, b in zip(tips[:-1], tips[1:]):
        wing.add([elbow, a, (a + b) / 2 * 0.86 + elbow * 0.14, b], [(0, 1, 2, 3)], 0)
    s.put("land", s.mesh(wing, (s.look("skin", "2A5670", "6CA4B8", 0.6), s.look("horn", ""))))
s.lamp(foot + aim * 14 + (0, 0, 10), 1500, (0.7, 0.92, 1), 2)

# --- Audhumla licks the salty ice, and a man comes out of it.
cow = (
    Shape()
    .ball((2.3, 1.15, 1.25), (0, 0, 2.7))
    .ball((1.0, 0.95, 1.0), (1.6, 0, 3.0))
    .tube([(1.9, 0, 3.2), (2.9, 0, 3.7)], (0.8, 0.55), 0, 8)
    .ball((0.75, 0.42, 0.45), (3.4, 0, 3.65))
    .ball((0.34, 0.32, 0.3), (4.0, 0, 3.45), 1, 8)
)
for x in (-1.6, 1.5):
    for y in (-0.6, 0.6):
        cow.tube([(x, y, 2.2), (x + 0.1, y, 1.1), (x, y, 0.1)], (0.45, 0.24, 0.2), 0, 7)
cow.ball((0.6, 0.55, 0.45), (-0.9, 0, 1.5), 1).tube(
    [(-2.2, 0, 3.2), (-2.7, 0, 2.4), (-2.6, 0, 1.1)], (0.12, 0.1, 0.2), 0, 6
)
for y in (-0.45, 0.45):
    cow.tube(
        [(3.0, y, 4.0), (3.0, y * 2.2, 4.4), (3.3, y * 2.4, 5.0)], (0.17, 0.14, 0.02), 2, 6
    ).ball((0.16, 0.4, 0.2), (2.9, y * 1.5, 3.75), 0, 7)
cow.tube([(4.15, 0, 3.4), (4.7, 0, 3.3)], (0.12, 0.08), 1, 5)
s.put(
    "land",
    s.mesh(
        cow,
        (
            s.look("hidewhite", "D8D0C4", "FFFFFF", 0.7),
            s.look("pink", "D89A94", "F0BCB0"),
            s.look("horn", ""),
        ),
    ),
    stand(888, 18.5, -0.1),
    facing(888, 0.1),
    1.15,
)
block = (
    Shape()
    .join(boulder((2.3, 1.9, 2.9), 5, jag=0.3), (0, 0.5, 1.6))
    .join(boulder((1.5, 1.4, 1.7), 6, jag=0.4), (2.2, 0.4, 0.7))
)
s.put("land", s.mesh(block, blue), stand(925, 18.6, -0.2), facing(925), 1.05)
buri = person(4.2, 0, 0, arm=-0.9)
s.melt(
    s.put(
        "land",
        s.mesh(buri, s.look("buri", "E8C49A", "FFE4C0", 1, glow=0.35)),
        stand(917, 17.4, 0.7),
        facing(917, 0.7),
    ),
    0.08,
    2,
)
hair = Shape()
for k in range(26):
    hair.tube(
        [
            (dice.randn() * 0.12, 0.05, 4.05),
            (dice.randn() * 0.3, 0.2, 3.4),
            (dice.randn() * 0.36, 0.2, 2.6),
        ],
        (0.12, 0.1, 0.02),
        0,
        5,
    )
s.put(
    "land",
    s.mesh(hair, s.look("hair", "D8A040", "FFE08A", 3)),
    stand(917, 17.4, 0.7),
    facing(917, 0.7),
)
s.lamp(stand(916, 14.5, 3.5), 190, (1, 0.9, 0.7), 0.5)

# --- A giant of rime, frozen where he sat down.
frost = s.look("frost", "5A8CAC", "D8F0FA", 0.35, bump=1, rough=0.4)
s.melt(
    s.put(
        "land",
        s.mesh(person(33, 0, 0, arm=-1.0, sit=True), frost),
        stand(792, 62, -2),
        facing(792, 0.15),
    ),
    0.5,
    3,
)
beard = Shape()
for k in range(70):
    x = dice.randn() * 1.6
    beard.tube(
        [
            (x * 0.7, -2.6, 24.5),
            (x * 1.2, -4.2, 19 + dice.rand() * 2),
            (x * 1.5, -4.6, 11 + dice.rand() * 6),
        ],
        (0.7, 0.5, 0.04),
        0,
        5,
    )
for x in (-0.95, 0.95):
    beard.ball((0.42, 0.3, 0.42), (x, -2.7, 27.0), 1, 8)
s.put(
    "land",
    s.mesh(beard, (clear, s.look("stare", "7AF0FF", glow=5))),
    stand(792, 62, -2),
    facing(792, 0.15),
)
for k in range(16):
    b = k / 16 * math.tau
    q = at(792, 62) + np.array((math.cos(b) * 13, math.sin(b) * 10, 0))
    s.put(
        "land",
        s.mesh(cliff(7 + dice.rand() * 9, 2.4, 300 + k, sides=9, rows=8, top=0.12, foot=1.3), blue),
        (*q[:2], float(ground(*q[:2])) - 1),
        dice.rand() * 6,
        1,
        dice.randn() * 0.15,
    )

# --- Falls that froze as they fell.
wall = Shape()
for column in range(368, 478, 5):
    h = 23 + 6 * math.sin(column / 13) + dice.randn() * 1.6
    wall.join(
        cliff(h, 5.4, column, sides=20, rows=12, jag=0.3, foot=1.2, top=0.9),
        at(column, 60 + 5 * math.sin(column / 9), -EYE - 1),
    )
s.put("land", s.mesh(wall, stone))
curtain, snowcap = Shape(), Shape()
for k in range(230):
    column = 392 + dice.rand() * 58
    h = 23 + 6 * math.sin(column / 13)
    q = at(column, 51.5 + dice.rand() * 2.4 + 5 * math.sin(column / 9))
    low = dice.rand() ** 2 * h * 0.55
    curtain.tube(
        [
            (*q[:2], -EYE + h),
            (*(q[:2] * 0.975), -EYE + (h + low) / 2),
            (*(q[:2] * 0.965), -EYE + low - 1),
        ],
        (0.7 + dice.rand() * 0.4, 0.65, 0.05 if low > 3 else 0.9),
        dice.randint(2),
        6,
    )
for column in range(366, 480, 4):
    snowcap.ball(
        (5.2, 5.2, 1.6),
        at(column, 60 + 5 * math.sin(column / 9), -EYE + 22.6 + 6 * math.sin(column / 13)),
        0,
        12,
    )
s.put("land", s.mesh(curtain, (blue, clear)))
s.put("land", s.mesh(snowcap, cap))
s.lamp(at(420, 40, 6), 2600, (0.6, 0.9, 1), 3)

# --- A ship in the ice, its sail in rags.
ship = dragon_ship(False)
for k in range(13):
    x = -4 + k * 0.66
    ship.tube(
        [
            (0.2, x, 8.4),
            (0.5, x + 0.2, 6.6 - dice.rand()),
            (0.3, x + dice.randn() * 0.3, 5.2 - dice.rand() * 2.6),
        ],
        (0.32, 0.3, 0.04),
        1 + k % 2,
        5,
    )
for k in range(24):
    ship.lathe(
        [(0.11, 0), (0.01, 1.0 + dice.rand())], 5, (0, -4 + k * 0.35, 8.5), 4, True, 0, math.pi
    )
for k in range(18):
    ship.ball((0.7, 0.5, 0.24), (-7 + k * 0.82, dice.randn() * 0.7, 1.5), 4, 8)
ship = s.mesh(
    ship,
    (
        plank,
        s.look("sail", "8E9AA4", "D0D8DC", 1),
        s.look("faded", "8A4A4A", "B87A74", 1),
        s.look("oldgold", "9A8450", "D8C88C", 1),
        cap,
    ),
)
s.put("land", ship, at(560, 33, -EYE + 0.6), facing(560, 0.35), 1.25, 0.16)
for k in range(30):
    s.put(
        "land",
        s.mesh(boulder((1.6, 1.4, 0.8), 400 + k % 7, jag=0.45), (blue, clear)[k % 2]),
        at(560 + dice.randn() * 26, 25 + dice.rand() * 26, -EYE - 0.1),
        dice.rand() * 6,
        0.5 + dice.rand() * 0.9,
        dice.randn() * 0.3,
    )

# --- A cave of ice with a light in it.
cave = Shape()
for t in np.linspace(0, math.pi, 22):
    cave.join(
        boulder((3.0, 4.4, 2.8), int(t * 60) + 1, jag=0.4),
        (math.cos(t) * 9.4, 0, math.sin(t) * 11 - 1),
    )
s.put("land", s.mesh(cave, blue), stand(690, 40, -0.8), facing(690, 0.1))
for r, look in (
    (8.8, s.look("in1", "1A6AA0", "3A9ACC", 0.5, glow=0.7)),
    (6.4, s.look("in2", "3AA8DC", "8CE0FA", 0.5, glow=1.0)),
    (3.8, s.look("in3", "A8F0FF", "F0FFFF", 0.5, glow=1.2)),
):
    s.put(
        "land",
        s.mesh(
            Shape().slab(
                [(math.cos(t) * r, math.sin(t) * r * 1.12) for t in np.linspace(0, math.pi, 24)],
                0.1,
            ),
            look,
        ),
        stand(690, 41.6 - r * 0.08, -0.6),
        facing(690, 0.1),
    )
s.lamp(at(690, 34, -EYE + 4), 900, (0.45, 0.9, 1), 1.5)

# --- Rune stones under rime, spears of ice, firs that froze, small serpents.
runed = s.look("rune", "3ACAF0", "C8FFFF", glow=2)
for k, (column, far, high) in enumerate(
    ((146, 17, 4.2), (318, 16.5, 3.4), (1010, 19, 4.6), (480, 18, 3.6))
):
    s.put(
        "land",
        s.mesh(runestone(40 + k, high), (stone, runed)),
        stand(column, far, -0.2),
        facing(column, dice.randn() * 0.3),
    )
    s.put(
        "land",
        s.mesh(boulder((high * 0.34, high * 0.2, 0.35), k, jag=0.15), cap),
        stand(column, far, high - 0.3),
        facing(column),
    )
groups = [s.mesh(crystals(k, 11), (blue, clear)[k % 2]) for k in range(6)]
for k in range(44):
    column, far = dice.rand() * ROUND, 18 * (7 ** dice.rand())
    spot = stand(column, far, -0.2)
    if (
        spot[2] < -EYE - 0.6
        or min(off(column, 66), off(column, 212)) < 38
        and far < 40
        or off(column, 900) < 40
        and far < 24
    ):
        continue
    s.put("land", groups[k % 6], spot, dice.rand() * 6, (0.8 + dice.rand() * 1.5) * (1 + far / 45))
fir = []
for k in range(3):
    tree = conifer(8, 90 + k)
    for j in range(10):
        q_ = j / 10
        tree.lathe(
            [(8 * 0.21 * (1 - q_) + 0.12, 0), (0.05, 0.85)],
            9,
            (0, 0, 8 * (0.13 + 0.86 * q_)),
            2,
            False,
        )
    fir.append(s.mesh(tree, (s.look("fir", "3A6474", "8AB8C8", 0.6, bump=0), plank, cap)))
for k in range(260):
    column, far = dice.rand() * ROUND, 30 * (5 ** dice.rand())
    spot = stand(column, far, -0.3)
    if (
        spot[2] < -EYE - 0.5
        or min(off(column, c) for c in (212, 420, 560, 690, 792, 66)) < 40
        and far < 75
    ):
        continue
    s.put("land", fir[k % 3], spot, dice.rand() * 6, 0.6 + dice.rand() * 0.8)
for k, column in enumerate((150, 262, 285, 172)):
    q_ = np.linspace(0, 1, 40)
    line = np.stack(
        [q_ * 6 - 3, np.sin(q_ * 14 + k) * 0.6, 0.3 + 0.9 * np.clip(q_ * 6 - 5, 0, 1)], 1
    )
    snake = (
        Shape()
        .tube(line, 0.32 * np.clip(q_ * 4, 0.1, 1), 0, 8)
        .ball((0.5, 0.34, 0.26), line[-1] + (0.2, 0, 0.1))
        .ball(0.1, line[-1] + (0.4, -0.28, 0.26), 1, 5)
    )
    s.put(
        "land",
        s.mesh(snake, (hide, s.look("eye", ""))),
        stand(column, 18 + k * 1.3, 0.1),
        facing(column, (-1) ** k * 0.2),
        1.1,
    )

# --- Close by.
for k in range(36):
    column = k * 30 + dice.randn() * 8
    s.put(
        "near",
        s.mesh(boulder((1.1, 0.8, 0.6 + dice.rand() * 0.3), k, jag=0.14), cap),
        (*at(column, 5.6)[:2], -6.4),
    )
    if k % 2:
        s.put("near", groups[k % 6], (*at(column + 10, 5.5)[:2], -6.1), k, 0.62)

front_firs(
    s,
    ("12284A", "2C5484"),
    ((30, 1.0), (52, 0.7), (248, 0.8), (430, 1.15), (456, 0.75), (600, 0.6))
    + ((790, 1.1), (812, 0.7), (838, 0.9), (1046, 0.8)),
    5,
)

# --- Mist above it all, and a sun that does not warm.
pale = heaven(
    ((-160, "2C5CA8"), (0, "4C8CD0"), (160, "8CC4EC"), (260, "D2ECFA"), (480, "DCF0FA")),
    ((300, 120, 60, "FFFFFF", 0.95), (300, 120, 190, "F4FAFF", 0.5)),
)
clouds(
    s,
    "sky",
    s.look("fleece", "FFFFFF", "FFFFFF"),
    [(70, 70, 120, 0.3), (420, 40, 150, 0.35), (600, 120, 110, 0.25), (780, 60, 130, 0.3)]
    + [(930, 130, 120, 0.25)],
    7,
)
whole_tree(s, "sky", s.look("deep", "3E5C84", "7C9CC0", 0.2), ("7CB0DC", "B4DCF0", "F4FCFF"), 300, 88, 92)
s.puffy = True
s.render(
    ("sky", "far", "land", "near"),
    after=lambda name, image, mask: (
        over(*haze(image, mask, "B8D8EC", 90, 270, 0.55, 0.0), np.float32(pale))
        if name == "sky"
        else haze(image, mask, "B4DEF6", 130, 306, 0.5, 0.0)
        if name == "far"
        else (image, mask)
    ),
    style=facets(9, 3),
    color=1.15,
    thin=("land", "near"),
)
