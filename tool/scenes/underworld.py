"""The realm of Hades, after Homer, Hesiod and Virgil: the palace of the lord
of the dead with Cerberus before its doors, the landing on the Styx where
shades wait for Charon, the white cypress by the spring of Lethe, the light of
Elysium, meadows of asphodel, Sisyphus, Tantalus and Ixion, and the bronze
gates of Tartarus with the burning Phlegethon round them."""

from kit import *
from parts import *

s = Scene("underworld", None, (170, "3A2A6E", "0E0A24"), 300, (0.24, 0.18, 0.42), 0.34)
EYE = 8
dice = np.random.RandomState(4)


def fade(a, b, share):
    return a * (1 - share[..., None]) + b * share[..., None]


def around(x, y):
    return np.arctan2(x, y) % math.tau / math.tau * ROUND, np.hypot(x, y)


def off(column, middle):
    return np.abs((column - middle + ROUND / 2) % ROUND - ROUND / 2)


crag = at(135, 38)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.5 + rough(x / 14, y / 14, 3, 5) * 1.6 * smooth(far, 5, 25)
    z = z + ridged(x / 34, y / 34, 5) ** 2 * 16 * smooth(far, 55, 88)
    d = np.hypot(x - crag[0], y - crag[1])
    z = np.maximum(
        z, -EYE + 1 + 11 * smooth(d, 22, 12) + rough(x / 5, y / 5, 6) * 0.9 * smooth(d, 11, 15)
    )
    d = np.hypot(
        *(
            np.stack([x, y]) - at(985, 34)[:2, None, None]
            if np.ndim(x) == 2
            else np.stack([x, y]) - at(985, 34)[:2]
        )
    )
    z = np.maximum(z, -EYE + 15 * np.clip(1 - d / 17, 0, 1) ** 1.1 + rough(x / 5, y / 5, 8) * 0.6)
    # The Styx winds round the middle; Phlegethon runs before Tartarus.
    bed = 14.5 + 2.6 * np.sin(column / ROUND * math.tau * 3 + 0.6)
    z = z - 4.5 * np.exp(-(((far - bed) / 3.1) ** 4)) * (1 - smooth(off(column, 860), 130, 90))
    return z - 5 * np.exp(-(((far - 27 - 2 * np.sin(column / 21)) / 3.6) ** 4)) * smooth(
        off(column, 858), 105, 85
    )


def stones(x, y, z, slope):
    column, far = around(x, y)
    dark = fade(rgb("2E2848"), rgb("6A6488"), smooth(rough(x / 5, y / 5, 9), -0.5, 0.6))
    meadow = smooth(off(column, 690), 95, 60) * smooth(slope, 0.2, 0.06)
    dark = fade(dark, rgb("3C6A58"), meadow * 0.8)
    green = smooth(off(column, 540), 60, 25) * smooth(far, 34, 60) * smooth(slope, 0.4, 0.1)
    dark = fade(dark, rgb("A8C84A"), green)
    return fade(dark, rgb("5A2A20"), smooth(off(column + rough(x / 9, y / 9, 31, 3) * 46, 860), 190, 40) * 0.62)


rock = s.look("rock", "B0B0B0", "FFFFFF", 0.9, tinted=True, bump=1.1)
s.land("land", ground, stones, rock, 4, 130, 330, 1080)
black_water = s.look("styx", "1A2A6E", "3A5CB0", 0.3, rough=0.07, bump=0.05)
s.put("land", s.mesh(Shape().lathe([(24, 0), (24, 0.05)], 90), black_water), (0, 0, -EYE - 0.75))


def stand(column, far, up=0.0):
    x, y, _ = at(column, far)
    return np.array((x, y, float(ground(np.array(x), np.array(y))) + up))


marble = s.look("marble", "6A6088", "D0C4DC", 0.9, bump=0.5)
slate = s.look("slate", "141C24", "2A3A44", 1.2, bump=0.6)
gold = s.look("gold", "C88A24", "FFD060", 1.0, rough=0.3, metal=0.5, glow=0.3)
gloom = s.look("gloom", "0A1218", "18262E", 1)
blood = s.look("blood", "7A1E22", "A83A30", 1)
hearth = s.look("hearthlight", "FF9A3A", "FFC860", 0.8, glow=3.2)
fire = s.look("fire", "FF6A1A", "FFD050", 2, glow=6, bump=0)
ghost = s.look("ghost", "6AD8DC", "C8FFFA", 1.5, glow=1.5, bump=0)
bone = s.look("bone", "7E7E6C", "B0AC96", 2)
iron = s.look("iron", "1E2226", "3E4448", 1.5, rough=0.5, metal=0.4)
bronze = s.look("bronze", "6A4A1C", "B8863A", 0.6, bricks=(2.2, 1.1), rough=0.45, metal=0.4)

# --- The palace on its crag: the great hall and two wings, torches, a stair.
top = crag + (0, 0, 11.4 - EYE)
hall = s.mesh(temple(8, 8, 7.4, door=6), (marble, slate, gold, gloom, blood, gold, hearth))
wing = s.mesh(temple(4, 6, 4.6, door=6), (marble, slate, gold, gloom, blood, gold, hearth))
turn = facing(135, 0.12)
away = rotation(turn)
s.put("land", hall, top + away @ (0, 5, 0), turn)
for x in (-16.5, 16.5):
    s.put("land", wing, top + away @ (x, 1.5, -1.6), turn)
stair = Shape()
for k in range(30):
    stair.box((5.6, 0.7, 1.2), (0, k * 0.42, k * 0.28))
    if k % 6 == 0:
        for x in (-3.2, 3.2):
            stair.box((0.7, 0.7, 2.0), (x, k * 0.42, k * 0.28)).lathe(
                [(0.2, 0), (0.6, 0.4), (0.6, 0.5)], 8, (x, k * 0.42, k * 0.28 + 2), 1
            )
            stair.lathe([(0.35, 0), (0.42, 0.4), (0.01, 1.5)], 7, (x, k * 0.42, k * 0.28 + 2.4), 2)
s.put("land", s.mesh(stair, (marble, gold, fire)), top + away @ (0, -22.5, -8.3), turn)
s.lamp(top + away @ (0, -9.5, 3), 2600, (1, 0.62, 0.3), 1)
for x in (-9, 9):
    s.lamp(top + away @ (x, -13, -1), 900, (1, 0.55, 0.25), 0.6)
s.lamp(top + (0, 0, 34), 14000, (0.7, 0.5, 1), 3)

# --- Cerberus: three heads, serpents for a mane, a snake for a tail.
dog = Shape().ball((1.5, 0.75, 0.85), (0, 0, 2.0)).ball((0.85, 0.85, 1.0), (1.0, 0, 2.2))
for x in (-1.15, 1.25):
    for y in (-0.45, 0.45):
        dog.tube([(x, y, 1.8), (x + 0.15, y, 0.9), (x, y, 0.1)], (0.42, 0.24, 0.2), 0, 7).ball(
            (0.32, 0.22, 0.16), (x + 0.15, y, 0.14)
        )
for y, lean, up in ((-0.95, -0.5, 0), (0, 0, 0.5), (0.95, 0.5, 0)):
    dog.tube([(1.2, y * 0.4, 2.6), (1.9, y, 3.1 + up)], (0.5, 0.36), 0, 8)
    dog.ball((0.5, 0.4, 0.4), (2.05, y, 3.25 + up)).ball(
        (0.42, 0.2, 0.17), (2.5, y + lean * 0.3, 3.08 + up)
    )
    for side in (-0.24, 0.24):
        dog.lathe([(0.15, 0), (0.01, 0.42)], 5, (1.9, y + side, 3.55 + up))
dog.tube(
    [(-1.4, 0, 2.2), (-2.1, 0, 2.6), (-2.5, 0, 3.3), (-2.2, 0, 3.9)], (0.24, 0.17, 0.13, 0.16), 0, 7
)
eyes = Shape()
for y, lean, up in ((-0.95, -0.5, 0), (0, 0, 0.5), (0.95, 0.5, 0)):
    for side in (-0.17, 0.17):
        eyes.ball(0.1, (2.44, y + side, 3.36 + up), 0, 6)
fur = s.look("fur", "0A0A0E", "221E22", 3)
spot = top + away @ (5.5, -14.2, -5.4)
spot[2] = float(ground(*spot[:2])) - 0.1
look_out = turn - math.pi / 2 - 0.55
s.melt(s.put("land", s.mesh(dog, fur), spot, look_out, 1.25), 0.1, 2)
s.put("land", s.mesh(eyes, s.look("eyes", "FF2A1A", glow=9)), spot, look_out, 1.25)

# --- The landing: shades wait with their coins, Charon's lamp burns.
plank = s.look("plank", "2A2018", "5A4632", 1.6)
pier = Shape()
for k in range(15):
    pier.box((0.62, 2.6, 0.16), (k * 0.7, 0, 1.0), 0, tilt=0.0)
for k in range(6):
    for y in (-1.2, 1.2):
        pier.tube([(k * 1.9, y, -2.2), (k * 1.9, y, 2.0)], 0.14, 0, 6)
pier.lathe([(0.12, 0), (0.12, 3.4)], 6, (9.9, -1.2, 0)).box((0.7, 0.7, 0.9), (9.9, -1.2, 3.2), 1)
spot = stand(318, 23, 0.0)
spot[2] = -EYE - 0.3
s.put(
    "land",
    s.mesh(pier, (plank, s.look("lamp", "7AF0E0", "D8FFF4", glow=7))),
    spot,
    facing(318, -math.pi / 2 - 0.25),
)
s.lamp(at(318, 13, -EYE + 4), 420, (0.4, 1, 0.9), 0.4)
shade = [
    Shape()
    .lathe([(0.5, 0), (0.42, 0.7), (0.34, 1.4), (0.2, 1.75)], 9, (0, 0, 0.1))
    .ball((0.24, 0.24, 0.28), (0, 0, 2.05))
    for _ in range(1)
][0]
shade.tube([(-0.32, 0, 1.6), (-0.42, -0.3, 1.0)], 0.1, 0, 5).tube(
    [(0.32, 0, 1.6), (0.3, -0.5, 1.3)], 0.1, 0, 5
)
shade = s.mesh(shade, ghost)
for k in range(24):
    s.put(
        "land",
        shade,
        stand(318 + dice.randn() * 22, 25 + dice.rand() * 5, -0.05),
        dice.rand() * 6,
        0.85 + dice.rand() * 0.25,
    )
for k in range(26):
    s.put(
        "land", shade, stand(690 + dice.randn() * 45, 22 + dice.rand() * 26), dice.rand() * 6, 0.9
    )
for k in range(9):
    s.put(
        "land", shade, stand(560 + dice.randn() * 14, 34 + dice.rand() * 14), dice.rand() * 6, 0.9
    )

# --- The white cypress and the spring that makes one forget.
for column_, far, size, white in (
    (420, 19, 1.0, 1),
    (446, 26, 1.1, 0),
    (398, 27, 0.9, 0),
    (470, 31, 1.2, 0),
    (232, 28, 1.0, 0),
    (214, 33, 1.2, 0),
    (54, 30, 1.1, 0),
    (40, 26, 0.9, 0),
    (630, 30, 1.1, 0),
    (612, 36, 1.2, 0),
):
    ends = np.stack([np.zeros(40), np.zeros(40), np.linspace(1.4, 11.5, 40)], 1)
    crown, tint = leaves(
        ends,
        1.3,
        9000,
        0.2,
        int(column_),
        [
            rgb(c)
            for c in (("8AA4AC", "D0E4E4", "FFFFFF") if white else ("081A18", "123430", "2A5C50"))
        ],
        0.8,
    )
    points = crown.points[0]
    points[:, :2] *= np.clip(1.25 - points[:, 2:] / 12.5, 0.05, 1) * 1.15
    crown.lathe([(0.3, 0), (0.2, 2)], 7)
    tint = np.concatenate([tint, np.full((14, 3), 0.12)])
    s.put(
        "land",
        s.mesh(crown, s.look("needles", "D0D0D0", "FFFFFF", 1, tinted=True, bump=0, glow=0.35)),
        stand(column_, far, -0.2),
        0,
        size,
    )
pool = Shape().lathe([(2.6, 0), (2.7, 0.6), (2.2, 0.62), (2.1, 0.3)], 20, look=0, smooth=False)
pool.lathe([(2.1, 0.45), (2.1, 0.46)], 20, look=1)
s.put("land", s.mesh(pool, (marble, ghost)), stand(420, 15.5, 0.0))
s.lamp(stand(420, 15, 2.5), 160, (0.5, 1, 0.95), 0.4)

# --- Elysium: a breach in the rock, and beyond it a golden day.
arch = Shape()
for t in np.linspace(0, math.pi, 26):
    arch.join(
        boulder((3.2, 2.6, 2.6), int(t * 90), jag=0.4),
        (math.cos(t) * 15, 0, math.sin(t) * 22 - 2),
        look=0,
    )
far_gate = at(540, 52, -EYE + 1)
s.put("land", s.mesh(arch, s.look("arch", "20303A", "4E646C", 0.6, bump=1)), far_gate, facing(540))
day = Shape()
for r, look, y in ((1.0, 0, 1.5), (0.82, 1, 1.2), (0.6, 2, 0.9)):
    day.slab(
        [
            (math.cos(t) * 15 * r, math.sin(t) * 21 * r - (r == 1) * 3)
            for t in np.linspace(0, math.pi, 30)
        ],
        0.1,
        (0, y, 0),
        look,
    )
s.put(
    "land",
    s.mesh(
        day,
        tuple(
            s.look(f"day{k}", c, glow=g, bump=0, fog=False)
            for k, (c, g) in enumerate((("C8B45A", 0.55), ("F0DC8A", 0.7), ("FFF6D0", 0.9)))
        ),
    ),
    far_gate,
    facing(540),
)
s.lamp(at(540, 60, 6), 14000, (1, 0.9, 0.55), 4)
s.lamp(at(540, 44, 3), 3000, (1, 0.9, 0.55), 2)
olive, path = trunk(6, 0.55, 3, 0.08, 6)
tips = boughs(olive, path, 3, 5, 9, start=0.5)
crown, tint = leaves(tips, 1.5, 7000, 0.2, 3, [rgb(c) for c in ("4A6A1E", "9AC03A", "F0F08A")])
olive = s.mesh(olive, plank)
crown = s.mesh(crown, s.look("olive", "D8D8D8", "FFFFFF", 1, tinted=True, bump=0, glow=0.4), tint)
for column_, far in ((496, 42), (508, 48), (574, 46), (590, 41), (540, 47)):
    spot = stand(column_, far, -0.2)
    s.put("land", olive, spot, column_)
    s.put("land", crown, spot, column_)

# --- Asphodel.
stalk = Shape().tube([(0, 0, 0), (0.03, 0, 1.2)], 0.035, 1, 4)
for k in range(9):
    stalk.ball(0.085, (math.cos(k * 2.4) * 0.12, math.sin(k * 2.4) * 0.12, 0.62 + k * 0.075), 0, 5)
stalk = s.mesh(stalk, (s.look("bloom", "D8F0EC", "FFFFFF", glow=0.3), s.look("stem", "2E5A4A")))
for k in range(420):
    middle, wide = ((690, 48), (690, 48), (420, 26), (760, 30))[k % 4]
    s.put(
        "land",
        stalk,
        stand(middle + dice.randn() * wide, 18.5 + dice.rand() ** 1.5 * 24),
        dice.rand() * 6,
        0.9 + dice.rand() * 0.6,
    )

# --- Tartarus: a wall of bronze and gates that no one breaks; the river burns.
wall = Shape()
for k in range(-7, 8):
    x = k * 5.4
    tower = k in (-7, -4, -2, 2, 4, 7)
    if abs(k) < 2:
        continue
    wall.box(
        (5.6 if not tower else 6.4, 4 if not tower else 6.4, 15 if not tower else 23),
        (x, abs(k) * 0.9, 0),
        0,
        top=0.96,
    )
    for t in (-0.36, 0, 0.36):
        wall.box(
            (1.2, 4.2 if not tower else 6.6, 1.6),
            (x + t * 5.6, abs(k) * 0.9, 14.6 if not tower else 22.4),
            1,
        )
    if tower:
        wall.lathe([(2.6, 0), (0.05, 7)], 4, (x, abs(k) * 0.9, 23.6), 1, False)
        wall.box((1.0, 6.6, 2.6), (x, abs(k) * 0.9, 16), 2)
wall.box((17, 5, 5), (0, 0.6, 18), 0)
for x in (-4, 4):
    wall.box((7.8, 1.2, 18), (x, 0.4, 0), 1)
    for z in (3, 7.5, 12, 16):
        wall.box((7.8, 1.6, 0.6), (x, 0.4, z), 3)
        for d in (-2.8, 0, 2.8):
            wall.lathe([(0.45, 0), (0.02, 0.7)], 6, (x + d, -0.4, z + 0.3), 3, False, tilt=0)
wall.lathe([(0.02, 0), (1.9, 0.1)], 24, (0, -0.4, 9), 3)
s.put("land", s.mesh(wall, (bronze, iron, fire, gold)), at(858, 50, -EYE), facing(858))
turnings = np.linspace(740, 975, 60) / ROUND * math.tau
strip = np.stack(
    [
        np.stack([np.sin(turnings) * r, np.cos(turnings) * r, np.full(60, -EYE - 0.9)], 1)
        for r in np.linspace(21, 33, 10)
    ]
)
s.put(
    "land",
    s.mesh(
        Shape().sheet(strip),
        s.look("lava", "8A1A08", "FFB030", 0.45, glow=3.4, bump=0, contrast=(0.42, 0.62)),
    ),
)
for column_ in (775, 815, 858, 900, 940):
    s.lamp(at(column_, 27, -EYE + 2.4), 1500, (1, 0.36, 0.1), 1.6)
s.lamp(at(858, 40, 16), 5000, (1, 0.4, 0.14), 3)

# --- Those who are punished.
figure = s.look("figure", "8A9A98", "C8D4CC", 2)
push = person(4.6, 0, 0, arm=0.1)
spot = stand(972, 30.5, 0)
s.melt(s.put("land", s.mesh(push, figure), spot, facing(972, 1.2), 0.75, 0.35), 0.1, 2)
s.put("land", s.mesh(boulder((1.9, 1.9, 1.9), 9, jag=0.12), marble), stand(980, 31.5, 1.6), 0)
s.lamp(stand(966, 22, 8), 500, (0.6, 0.9, 1), 1)
wheel = Shape()
ring_ = np.linspace(0, math.tau, 40)
wheel.tube(np.stack([np.cos(ring_) * 3, 0 * ring_, np.sin(ring_) * 3 + 4], 1), 0.26, 0, 7)
for k in range(8):
    a = k / 8 * math.tau
    wheel.tube([(0, 0, 4), (math.cos(a) * 3, 0, math.sin(a) * 3 + 4)], 0.13, 0, 5)
    wheel.lathe(
        [(0.32, 0), (0.4, 0.4), (0.02, 1.5)], 6, (math.cos(a) * 3.1, 0, math.sin(a) * 3.1 + 4), 1
    )
wheel.tube([(0, 0.5, 0), (0, 0.5, 4)], 0.3, 0, 6)
s.put("land", s.mesh(wheel, (iron, fire)), stand(768, 19.5, -0.3), facing(768, 0.3), 0.85)
s.lamp(stand(768, 18.5, 4), 260, (1, 0.5, 0.2), 0.7)
tree, path = trunk(5.4, 0.4, 14, 0.12, 6)
tips = boughs(tree, path, 3.2, 6, 8, start=0.55, up=0.1)
for k, tip in enumerate(tips):
    tree.ball(0.17, tip - (0, 0, 0.25), 1, 6)
s.put(
    "land",
    s.mesh(tree, (plank, s.look("apple", "C83030", "F06A4A", glow=0.6))),
    stand(1050, 17.5, -0.3),
)
s.melt(
    s.put(
        "land", s.mesh(person(3.4, 0, 0, arm=1.1), figure), stand(1040, 16.3, -0.9), facing(1040)
    ),
    0.09,
    2,
)
s.lamp(stand(1046, 14.5, 4), 120, (0.6, 1, 0.95), 0.6)

# --- Bones, small lights, stones that grew from the floor.
skull = Shape().ball((0.32, 0.38, 0.34), (0, 0, 0.36)).box((0.34, 0.3, 0.2), (0, -0.12, 0.02))
for x in (-0.13, 0.13):
    skull.ball(0.1, (x, -0.33, 0.36), 1, 6)
skull = s.mesh(skull, (bone, gloom))
rib = Shape()
for k in range(7):
    for side in (-1, 1):
        rib.tube(
            [
                (k * 0.5, 0, 0.1),
                (k * 0.5, side * 0.9, 0.9 + 0.2 * math.sin(k)),
                (k * 0.5 + 0.1, side * 0.5, 1.9),
            ],
            (0.09, 0.08, 0.03),
            0,
            5,
        )
rib.tube([(-0.3, 0, 0.12), (3.4, 0, 0.12)], 0.12, 0, 6)
rib = s.mesh(rib, bone)
for k in range(40):
    s.put("land", skull, stand(dice.rand() * ROUND, 7 + dice.rand() * 4), dice.rand() * 6, 0.9)
for column_, far in ((258, 9.5), (610, 10), (1000, 9.5)):
    s.put("land", rib, stand(column_, far, -0.1), facing(column_, 0.5), 1.1)
spikes = [s.mesh(cliff(1, 0.16, k, sides=14, rows=9, top=0.12, foot=1.4), rock) for k in range(4)]
for k in range(150):
    column_, far = dice.rand() * ROUND, 26 + dice.rand() * 52
    if min(off(column_, c) for c in (135, 540, 858)) < 52:
        continue
    size = 3 + dice.rand() * 8 * far / 60
    s.put(
        "land",
        spikes[k % 4],
        stand(column_, far, -0.5),
        dice.rand() * 6,
        (size * 1.2, size * 1.2, size * 1.6),
    )
candle = (
    Shape()
    .lathe([(0.16, 0), (0.16, 0.5)], 7, look=0)
    .lathe([(0.09, 0.5), (0.12, 0.62), (0.01, 0.95)], 6, look=1)
)
candle = s.mesh(candle, (bone, fire))
for k in range(60):
    s.put(
        "land",
        candle,
        stand((230, 380, 645, 1015)[k % 4] + dice.randn() * 15, 9 + dice.rand() * 3),
        0,
        0.7 + dice.rand() * 0.5,
    )

# --- The cavern.
h = np.linspace(0, 1, 90)[:, None]
turn_ = np.linspace(0, ROUND, 541)[None]
a = turn_ / ROUND * math.tau
# A wall, then a vault that closes over the head.
r = np.where(h < 0.5, 96, 96 * np.cos(np.clip((h - 0.5) * 2, 0, 1) * math.pi / 2 * 0.96) ** 0.7)
z = np.where(h < 0.5, -12 + h * 2 * 80, 68 + np.sin((h - 0.5) * math.pi) * 62)
crags = ridged(np.cos(a) * 3 + z / 60, np.sin(a) * 3 + 5 + z / 90, 12, 6)
r = r * (1 - 0.22 * crags)
cave = np.dstack([np.sin(a) * r, np.cos(a) * r, z * np.ones_like(a)])
tone = fade(rgb("2E4854"), rgb("6E8C94"), smooth(crags, 0.3, 0.85))
s.put("sky", s.mesh(Shape().sheet(cave), rock, tone.reshape(-1, 3)))
drip = [
    s.mesh(
        cliff(1, 0.13, 20 + k, sides=12, rows=10, top=0.06, foot=1.5),
        rock,
        np.full((130, 3), 1.0) * rgb("4A646E"),
    )
    for k in range(4)
]
for k in range(330):
    column_, far = dice.rand() * ROUND, 30 + dice.rand() * 50
    high = 118 - far * 0.42
    size = 8 + dice.rand() ** 2 * 30
    thing = s.put("sky", drip[k % 4], at(column_, far, high), dice.rand() * 6, (size, size, -size))
for column_, power, color in (
    (135, 15000, (0.7, 0.5, 1)),
    (330, 9000, (0.5, 0.5, 1)),
    (540, 26000, (1, 0.85, 0.45)),
    (690, 11000, (0.5, 0.6, 1)),
    (858, 26000, (1, 0.36, 0.12)),
    (1010, 10000, (0.6, 0.4, 1)),
):
    s.lamp(at(column_, 58, 34), power, color, 6)

# --- Rocks and reeds that pass close by.
for k in range(30):
    column_ = k * 36 + dice.randn() * 9
    s.put(
        "near",
        spikes[k % 4],
        (*at(column_, 5.6)[:2], -6.2),
        dice.rand() * 6,
        (1.5, 1.5, 1.0 + dice.rand() * 1.3),
    )
    if k % 6 == 0:
        s.put(
            "near",
            skull,
            (*at(column_ + 14, 5.2)[:2], -5.6),
            facing(column_, dice.randn() * 0.4),
            0.8,
        )


# Few rays and many lamps: every ray must be free to choose any of them.
s.scene.cycles.use_light_tree = False
s.scene.cycles.samples = 24


def after(name, image, mask):
    image = lift(image, 0.62, 1.1)
    if name == "sky":
        # The light of one hall passes into that of the next without an edge.
        grey = image.mean(-1, keepdims=True)
        hue = image / np.maximum(grey, 8)
        hue = np.concatenate([hue[:, -120:], hue, hue[:, :120]], 1)
        image = np.float32(cv2.GaussianBlur(np.float32(hue), (0, 0), 26)[:, 120:-120] * np.maximum(grey, 8))
        image, mask = shine(image, mask, 135, 215, 150, "C8A0FF", 0.85)
        image, mask = shine(image, mask, 540, 250, 120, "FFE69A", 0.5)
        image, mask = shine(image, mask, 858, 250, 130, "FF7A4A", 0.5)
    return image, mask


s.render(
    ("sky", "land", "near"),
    count=160,
    after=after,
    style=ink("0A0618", 9, 0.0, 30, 0.7, (14, 245)),
    color=1.2,
    thin=("land", "near"),
)
