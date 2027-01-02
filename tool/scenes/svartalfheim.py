"""Svartalfheim under the mountains, the realm of the dwarves: the golden hall
of Sindri's kin, forges and anvils with the hammer and the ring they made for
the gods, wheels, lifts on chains, carts of ore, and veins of crystal."""

from norse import *

s = Scene("svartalfheim", None, (190, "33202A", "0C0912"), 300, (0.30, 0.22, 0.28), 0.5)
EYE = 8
dice = np.random.RandomState(14)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.6 + rough(x / 12, y / 12, 3, 5) * 1.0 * smooth(far, 5, 22)
    z = z + ridged(x / 34, y / 34, 5) ** 2 * 14 * smooth(far, 58, 88)
    # The hall stands on hewn terraces.
    d = np.hypot(*(np.stack([x, y]) - at(70, 42)[:2].reshape((2,) + (1,) * np.ndim(x))))
    z = np.maximum(z, -EYE + 1.5 + 2.6 * (np.floor(np.clip((25 - d) / 3.4, 0, 3.99)) + 0) * 1.0)
    # A chasm with a river of melt.
    line = 26 + 3 * np.sin(column / 26)
    return z - 9 * np.exp(-(((far - line) / 4.4) ** 6)) * smooth(off(column, 560), 175, 160)


def stones(x, y, z, slope):
    color = fade(rgb("2A2430"), rgb("5E5058"), smooth(rough(x / 5, y / 5, 9), -0.5, 0.6))
    vein = np.exp(-np.abs(noise(x / 7 + 4, y / 7, 21)) * 26) * (noise(x / 20, y / 20, 22) > 0.05)
    return fade(color, rgb("E8B040"), vein * 0.8)


rock = s.look("rock", "B0B0B0", "FFFFFF", 0.9, tinted=True, bump=1.1)
s.land("land", ground, stones, rock, 4, 130, 330, 1080)
stand = standing(ground)
stone = s.look("stone", "4E4650", "8A7C80", 0.7, bricks=(1.8, 0.9), bump=0.6)
smoothed = s.look("smoothed", "5E545C", "968890", 1, bump=0.4)
gold = s.look("gold", "D8901E", "FFD460", 0.8, rough=0.28, metal=0.6, glow=0.28)
plates = s.look(
    "plates", "B87818", "F0B83C", 0.6, bricks=(1.4, 0.8), rough=0.3, metal=0.55, glow=0.16
)
dark = s.look("dark", "120E14", "241C24", 1)
light = s.look("light", "FF9A38", "FFD27A", 0.8, glow=4)
melt = s.look("melt", "A02408", "FFC040", 0.5, glow=3.6, bump=0, contrast=(0.4, 0.62))
iron = s.look("iron", "2E3036", "6A6E78", 1.4, rough=0.42, metal=0.5)
plank = s.look("plank", "3A2618", "74502E", 2, bump=0.7)

a = np.linspace(380, 740, 90) / ROUND * math.tau
s.put(
    "land",
    s.mesh(
        Shape().sheet(
            np.stack(
                [
                    np.stack([np.sin(a) * r, np.cos(a) * r, np.full(90, -EYE - 2.6)], 1)
                    for r in np.linspace(18, 35, 8)
                ]
            )
        ),
        melt,
    ),
)
for column in range(410, 720, 50):
    s.lamp(at(column, 26, -EYE + 0.5), 1700, (1, 0.4, 0.12), 2)

# --- The hall of gold: pillars in the rock, gables, a door between lamps.
hall = Shape()
for k, (wide, high) in enumerate(((30, 11), (22, 8), (13, 7))):
    z = (0, 11, 19)[k]
    hall.box((wide, 14 - k * 3, high), (0, k * 1.5, z), 1 if k else 0)
    hall.box((wide + 1, 15 - k * 3, 0.9), (0, k * 1.5, z + high - 0.6), 2)
    n = (9, 7, 5)[k]
    for x in np.linspace(-wide / 2 + 1.2, wide / 2 - 1.2, n):
        hall.box((1.4, 1.4, high), (x, -7 + k * 3, z), 3, top=0.8).box(
            (1.9, 1.9, 0.6), (x, -7 + k * 3, z), 2
        ).box((1.9, 1.9, 0.6), (x, -7 + k * 3, z + high - 1.1), 2)
    for x in np.linspace(-wide / 2 + 1.2, wide / 2 - 1.2, n)[:-1] + (wide - 2.4) / (n - 1) / 2:
        if k or abs(x) > 2:
            hall.box((1.0, 0.4, high * 0.45), (x, -7.1 + k * 3, z + high * 0.28), 5)
hall.slab([(-7.4, 0), (7.4, 0), (0, 6.4)], 8, (0, 3, 26), 2)
hall.box((3.4, 0.6, 7.2), (0, -7.3, 0), 4)
runes(hall, (-6.2, -7.75, 9.5), 1.0, 17, 5, 5, 0.09, False)
for x in (-2.4, 2.4):
    hall.box((1.1, 1.1, 8.4), (x, -7.6, 0), 2)
spot = at(70, 42, -EYE + 1.5 + 7.8)
s.put(
    "land", s.mesh(hall, (stone, plates, gold, smoothed, dark, light)), spot, facing(70, 0.1), 0.92
)
s.lamp(at(70, 26, 6), 5200, (1, 0.68, 0.32), 2)
s.lamp(at(20, 30, 12), 2400, (1, 0.66, 0.32), 2)
steps = Shape()
for k in range(26):
    steps.box((4.6, 0.8, 0.6), (0, k * 0.5, k * 0.31))
s.put("land", s.mesh(steps, smoothed), at(70, 19.5, -EYE + 1.3), facing(70, 0.1))
statue = Shape().box((3, 3, 1.6), look=1).join(dwarf(True), (0, 0, 1.6), size=3.2, look=0)
for column, far in ((36, 23), (106, 24)):
    s.put("land", s.mesh(statue, (smoothed, stone)), stand(column, far, -0.2), facing(column, 0.1))

# --- Pillars as thick as towers, hewn with bands, hold the roof.
def post(r, high, sides, rings, head, letters=True, broken=0):
    """Hewn from the rock: no two are alike."""
    p = Shape().lathe(
        [(r * 1.5, 0), (r * 1.5, 2), (r * 1.13, 3.2), (r, 30), (r, high), (r * head, high + 18)],
        sides, look=0, smooth=False,
    )
    for z in rings:
        p.lathe([(r * 1.26, z), (r * 1.26, z + 1.4)], sides, look=1, smooth=False)
    if letters:
        runes(p, (-0.18 * r, -r * 1.1, 18), 0.7 * r, 6, 2, 8, 0.1)
    if broken:
        for k in range(5):
            p.join(boulder((r * 0.8, r * 0.7, r * 0.6), k), (r * 2 + k * 1.1, -r + k % 2, 0.3 * k % 2), k)
    return s.mesh(p, (smoothed, gold, light))


# In groups with wide halls between them: thin ones, a giant, a stump.
for column, far, shape in (
    (148, 54, post(2.1, 92, 8, (5, 22, 40), 2.0)),
    (352, 60, post(4.9, 88, 10, (4, 9, 34, 60), 1.5)),
    (388, 40, post(1.3, 92, 6, (12,), 2.6, False)),
    (404, 43, post(1.3, 92, 6, (17,), 2.6, False)),
    (652, 66, post(6.4, 86, 12, (6, 12, 18, 52), 1.3)),
    (706, 44, post(1.9, 11, 7, (4,), 0.9, False, 1)),
    (948, 62, post(3.6, 90, 4, (5, 30, 36), 1.8)),
    (1046, 47, post(1.5, 92, 6, (8, 25), 2.3, False)),
):
    s.put("land", shape, stand(column, far, -1), facing(column, 0.39))

# --- Forges in a row: hearth, bellows, anvil; two of the treasures lie there.
forge = (
    Shape()
    .box((3.6, 2.6, 1.3), look=0)
    .box((3.0, 2.0, 0.3), (0, 0, 1.2), 1)
    .box((3.8, 2.8, 1.2), (0, 0, 3.6), 0, top=0.4)
    .box((1.4, 1.0, 14), (0, 0, 4.7), 0, top=0.8)
)
for x in (-1.6, 1.6):
    for y in (-1.1, 1.1):
        forge.box((0.4, 0.4, 2.6), (x, y, 1.2), 0)
forge.lathe([(0.7, 0), (0.55, 0.5), (0.7, 1.0), (0.2, 1.7)], 10, (3.4, 0, 0.9), 2, True, 0, -1.57)
anvil = (
    Shape()
    .box((0.9, 0.7, 0.8), look=2, top=0.7)
    .box((0.6, 0.45, 0.3), (0, 0, 0.8), 3)
    .box((1.5, 0.6, 0.35), (0, 0, 1.1), 3)
    .lathe([(0.24, 0), (0.02, 0.7)], 8, (0.72, 0, 1.3), 3, True, 0, 1.57)
)
hammer = (
    Shape()
    .box((1.5, 0.75, 0.75), (0, 0, 0), 3)
    .box((0.2, 0.8, 0.8), (-0.62, 0, -0.02), 4)
    .box((0.2, 0.8, 0.8), (0.62, 0, -0.02), 4)
    .tube([(0, 0, 0.7), (0, 0, 1.75)], 0.12, 2, 7)
    .lathe([(0.16, 1.72), (0.16, 1.9)], 8, look=4)
)
looks = (stone, melt, plank, iron, gold)
forge, anvil, hammer = (s.mesh(part, looks) for part in (forge, anvil, hammer))
smith = s.mesh(
    dwarf(),
    (
        s.look("cloth", "7A2E22", "A8482E", 2),
        s.look("skin", "B07A54", "D8A078", 2),
        s.look("beard", "A8481E", "E07A30", 4),
        iron,
    ),
)
smith2 = s.mesh(
    dwarf(False),
    (
        s.look("cloth2", "2E4A6E", "4A6E98", 2),
        s.look("skin", ""),
        s.look("beard2", "8A8A88", "D8D4CC", 4),
        iron,
    ),
)
for k, (column, far) in enumerate(((258, 19.5), (316, 25), (764, 24), (806, 19), (880, 27), (914, 20.5))):
    spot = stand(column, far, -0.1)
    s.put("land", forge, spot, facing(column))
    s.lamp(at(column, far - 1.9, spot[2] + 2.3), 420, (1, 0.5, 0.18), 0.7)
    for t, thing in ((-9, anvil), (9, smith)):
        s.put(
            "land",
            thing,
            stand(column + t, far - (4 if thing is anvil else 3.6), 0),
            facing(column, 0.9 if thing is smith else 0.2),
            1.15,
        )
    if k in (0, 3):
        s.put("land", hammer, stand(column - 9, far - 4, 1.75), facing(column, 0.2), 0.95)

# --- The ring that drips rings, on a stand; chests and heaps of gold.
a = np.linspace(0, math.tau, 40)
ring_ = (
    Shape()
    .tube(np.stack([np.cos(a) * 1.05, 0 * a, np.sin(a) * 1.05 + 2.7], 1), 0.24, 0, 10)
    .lathe([(0.9, 0), (0.5, 0.4), (0.35, 1.3), (0.7, 1.6)], 10, look=1)
)
for k in range(8):
    b = dice.rand() * math.tau
    ring_.tube(
        np.stack(
            [
                np.cos(a) * 0.22 + math.cos(b) * 1.3,
                np.sin(a) * 0.22 + math.sin(b) * 1.3,
                0 * a + 0.08,
            ],
            1,
        ),
        0.05,
        0,
        5,
    )
s.put("land", s.mesh(ring_, (gold, smoothed)), stand(178, 14.5), facing(178, 0.2))
s.lamp(stand(178, 12.5, 4), 110, (1, 0.8, 0.4), 0.4)
heap = Shape()
for k in range(260):
    b, r = dice.rand() * math.tau, dice.rand() ** 0.7 * 2.2
    heap.lathe(
        [(0.17, 0), (0.17, 0.05)],
        8,
        (math.cos(b) * r, math.sin(b) * r, max(0, 1.3 - r * 0.6) * (0.9 + dice.rand() * 0.2)),
        0,
        False,
        dice.rand() * 6,
        dice.randn() * 0.5,
    )
heap.lathe([(2.0, 0), (0.7, 0.85), (0.05, 1.25)], 16, look=0)
for k in range(9):
    b, r = dice.rand() * math.tau, dice.rand() * 1.4
    heap.ball(0.13, (math.cos(b) * r, math.sin(b) * r, 1.4 - r * 0.6), 1 + k % 3, 6)
heap = s.mesh(
    heap,
    (
        gold,
        s.look("ruby", "D81E3A", "FF5A6A", glow=1),
        s.look("sapphire", "2A5AE0", "6AA0FF", glow=1),
        s.look("emerald", "1EB06A", "6AF0A0", glow=1),
    ),
)
for column, far in ((40, 14), (100, 14.5), (120, 13), (742, 13), (1040, 15), (985, 13)):
    s.put("land", heap, stand(column, far, -0.1), column, 0.85)

# --- A rail with carts, a water wheel, lifts on chains, a bridge.
rail = Shape()
for side in (-0.55, 0.55):
    rail.tube(
        [
            at(c, 17 + side + 1.5 * math.sin(c / 40), 0)
            + (0, 0, float(ground(*at(c, 17 + side)[:2])) + 0.25)
            for c in range(950, 1100, 5)
        ],
        0.07,
        1,
        5,
    )
for c in range(950, 1098, 4):
    q = at(c, 17 + 1.5 * math.sin(c / 40))
    rail.box((0.24, 1.7, 0.14), (*q[:2], float(ground(*q[:2])) + 0.08), 0, facing(c))
s.put("land", s.mesh(rail, (plank, iron)))
cart = Shape().box((1.9, 1.2, 0.95), (0, 0, 0.45), 0, top=1.2)
for x in (-0.6, 0.6):
    for y in (-0.55, 0.55):
        cart.lathe(
            [(0.32, -0.06), (0.32, 0.06)], 12, (x, y, 0.32), 1, False, math.pi / 2, math.pi / 2
        )
for k in range(16):
    cart.ball(
        0.26,
        (dice.rand() * 1.6 - 0.8, dice.rand() - 0.5, 1.4 + dice.rand() * 0.2),
        2 + (k % 4 == 0),
        6,
    )
cart = s.mesh(cart, (plank, iron, gold, s.look("ore", "4A7AF0", "A0D0FF", glow=1.4)))
for column in (968, 992, 1020):
    far = 17 + 1.5 * math.sin(column / 40)
    s.put("land", cart, stand(column, far, 0.3), facing(column, 0.1))
s.put("land", smith2, stand(1036, 16.6), facing(1036, -1.2), 1.15)
wheel = Shape()
wheel.tube(np.stack([np.cos(a) * 4.2, 0 * a - 0.7, np.sin(a) * 4.2], 1), 0.2, 0, 6).tube(
    np.stack([np.cos(a) * 4.2, 0 * a + 0.7, np.sin(a) * 4.2], 1), 0.2, 0, 6
)
for k in range(14):
    b = k / 14 * math.tau
    for y in (-0.7, 0.7):
        wheel.tube([(0, y, 0), (math.cos(b) * 4.2, y, math.sin(b) * 4.2)], 0.12, 0, 5)
    wheel.box((0.16, 1.6, 1.3), (math.cos(b) * 3.7, 0, math.sin(b) * 3.7), 0, 0, math.pi / 2 - b)
wheel.tube([(0, -1.5, 0), (0, 1.5, 0)], 0.4, 1, 8)
s.put("land", s.mesh(wheel, (plank, iron)), stand(388, 20, 4.2), facing(388, 0.35))
hoist = Shape().box((3.4, 3.4, 0.35), look=0).box((3.4, 0.2, 1.0), (0, -1.6, 0.3), 0)
for x in (-1.6, 1.6):
    for y in (-1.6, 1.6):
        hoist.tube([(x, y, 0), (0, 0, 4.2)], 0.07, 1, 5)
for k in range(130):
    hoist.ball((0.18, 0.09, 0.28) if k % 2 else (0.09, 0.18, 0.28), (0, 0, 4.4 + k * 0.42), 1, 6)
hoist = s.mesh(hoist, (plank, iron))
for column, far, up in (
    (330, 24, 3),
    (440, 23, 9),
    (640, 24, 5),
    (700, 21, 12),
    (890, 27, 8),
    (140, 26, 6),
):
    s.put("land", hoist, at(column, far, up), facing(column, 0.4))
    s.put("land", smith2, at(column, far, up + 0.35), facing(column, 0.2), 1.1)
span = Shape()
for k in range(40):
    t = k / 39
    span.box((1.0, 3.2, 0.5), (t * 26 - 13, 0, 2.2 * math.sin(t * math.pi)), 0)
    if k % 3 == 0:
        for y in (-1.5, 1.5):
            span.box((0.35, 0.35, 1.5), (t * 26 - 13, y, 2.2 * math.sin(t * math.pi) + 0.4), 1)
s.put(
    "land", s.mesh(span, (smoothed, gold)), at(560, 26, -EYE + 1.5), facing(560, math.pi / 2 - 0.5)
)

# --- Crystal in the cracks.
glows = [
    s.look(f"crystal{k}", a_, b_, 0.8, rough=0.15, glow=1.3, bump=0)
    for k, (a_, b_) in enumerate((("3A6AF0", "A8E0FF"), ("8A3AE0", "E0A8FF"), ("1EB0A0", "A0FFE8")))
]
groups = [s.mesh(crystals(k), glows[k % 3]) for k in range(6)]
for k, (column, far, size) in enumerate(
    (
        (228, 15, 1.4),
        (400, 13, 1.2),
        (480, 14, 1.8),
        (520, 12, 1.0),
        (620, 13.5, 1.7),
        (668, 14, 1.2),
        (842, 13, 1.0),
        (940, 21, 2.4),
        (150, 24, 2.2),
        (350, 28, 2.6),
        (1000, 26, 2.2),
        (600, 40, 4),
        (500, 42, 4.4),
        (780, 34, 3),
        (280, 32, 3),
    )
):
    s.put("land", groups[k % 6], stand(column, far, -0.2), column, size)
    s.lamp(
        stand(column, far - 1.5, 1.6 * size),
        45 * size**2,
        ((0.4, 0.6, 1), (0.75, 0.4, 1), (0.3, 1, 0.85))[k % 3],
        0.5,
    )
cavern(s, "sky", rock, "3A3040", "76646C", 41)
root = s.look("root", "2A1C16", "6E5240", 0.35, stretch=(1, 1, 0.3), bump=1.2)
hanging_roots(s, "sky", root, ((90, 74, 6, 26, -10), (540, 80, 4.6, 38, 9), (800, 76, 6.5, 24, 8)), 8)
for column, power, color in (
    (70, 16000, (1, 0.68, 0.34)),
    (230, 9000, (1, 0.6, 0.36)),
    (400, 9000, (0.6, 0.55, 1)),
    (560, 20000, (1, 0.45, 0.16)),
    (740, 9000, (0.7, 0.45, 1)),
    (890, 15000, (1, 0.58, 0.26)),
):
    s.lamp(at(column, 54, 30), power, color, 6)

for k in range(27):
    column = k * 40 + dice.randn() * 9
    if k % 3 == 0:
        s.put("near", groups[k % 6], (*at(column, 5.6)[:2], -6.2), dice.rand() * 6, 0.62)
    else:
        s.put(
            "near",
            s.mesh(boulder((0.7, 0.6, 0.9 + dice.rand() * 0.4), k), smoothed),
            (*at(column, 5.6)[:2], -6.2),
            0,
            1,
        )
s.render(
    ("sky", "land", "near"),
    style=neon(5, 0.75, 180, "F0A048"),
    after=lambda name, image, mask: (lift(image, 0.82, 1.06), mask),
    color=1.2,
    thin=("land", "near"),
)
