"""Winter behind the Door, in the spirit of tales where a wardrobe leads into
the snow: a lamp among firs, the door with its coats, a palace of ice with a
court of statues, a dam with smoke over it, a sledge, a broken table of stone,
a lion on his rock where the thaw begins, and a castle by the sea in spring."""

from tales import *

t = Tale("winter", (420, 0.4, 3.0, (1, 0.88, 0.78), 0.03), (900, "C8DCEC", "8EB4DC"), (0.6, 0.7, 0.92), 1.05, seed=81, big=1.25, style=knit(0.17))
s, dice = t.s, t.dice
s.fill(690, 0.7, 1.4)
SPRING, PALACE = 830, 420


def thaw(x, y):
    column, far = around(x, y)
    return smooth(off(column + rough(x / 6, y / 6, 7, 4) * 30, SPRING), 175, 105)


def peaks(x, y):
    column, far = around(x, y)
    z = (ridged(x / 1000, y / 1000, 51, 6, 0.46) * 1.5 - 0.2).clip(0) * 780 * smooth(far, 480, 1100)
    return z * (0.12 + 0.88 * smooth(off(column, 850), 90, 230)) - 40


def heights(x, y, z, slope):
    rock = fields(x, y, 70, 12, "5A6C88", "9CB0C8")
    return fade(rock, rgb("F6FAFF"), smooth(z / 900 - slope * 0.9 + rough(x / 80, y / 80, 9) * 0.2, -0.28, 0.05))


t.far(peaks, heights)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.8 + rough(x / 20, y / 20, 3, 3) * 1.1 * smooth(far, 5, 25) + smooth(far, 45, 220) * (rough(x / 80, y / 80, 5, 3) * 8 + 10)
    lake = np.hypot((x - at(618, 40)[0]) * 0.8, y - at(618, 40)[1])
    z = z * smooth(lake, 13, 19) + (-EYE - 1.5) * (1 - smooth(lake, 13, 19))
    sea = smooth(off(column + rough(x / 9, y / 9, 8, 3) * 12, 905), 62, 44) * smooth(far, 46, 54)
    return z * (1 - sea) + (-EYE - 4) * sea


def tint(x, y, z, slope):
    snow = fields(x, y, 12, 9, "CCDCF0", "FFFFFF")
    green = fields(x, y, 9, 10, "5C9A3C", "B4D05C")
    color = fade(snow, green, thaw(x, y))
    column, far = around(x, y)
    trail = np.abs(far - 18 - 2 * np.sin(column / ROUND * math.tau * 3))
    color = fade(color, rgb("A4BCDC"), smooth(np.abs(trail - 0.7), 0.35, 0.15) * (1 - thaw(x, y)) * (off(column, 330) < 200) * 0.8)
    return fade(color, rgb("CABF98"), smooth(z, -EYE + 0.6, -EYE - 0.1) * thaw(x, y))


t.land(ground, tint)
t.water("3A7CA8", "7CB8D4")
ice = s.look("ice", "8CC8E8", "E8FAFF", 0.4, rough=0.15, glow=0.25)
iron = s.look("iron", "26343C", "4A5E68", 1, bump=0.2)
firs = [s.mesh(conifer(h, k), (s.look(f"fir{k}", a, b, 1.2), t.wood)) for k, (h, a, b) in enumerate(((13, "2A5A50", "5A8E7C"), (17, "24504A", "4E8272"), (10, "33685A", "6A9E88")))]


def snowy(k, h):
    """Snow that lies on the tiers of a fir."""
    shape, dice = Shape(), np.random.RandomState(k)
    for j in range(9):
        q = j / 9
        z, r = h * (0.12 + 0.86 * q), h * 0.24 * (1 - q) ** 0.85 + h * 0.015
        for i in range(8):
            a = (i + dice.rand()) / 8 * math.tau
            shape.ball((r * 0.3, r * 0.3, h * 0.016), (math.cos(a) * r * 0.62, math.sin(a) * r * 0.62, z - r * 0.12), 0, 7)
    return s.mesh(shape, t.white)


caps = [snowy(k, h) for k, h in enumerate((13, 17, 10))]


def fir(k, column, far, size=1.0, snow=True):
    t.put(firs[k % 3], None, column, far, k, size, -0.3)
    if snow:
        t.put(caps[k % 3], None, column, far, k, size, -0.3)


# --- The lamp in the wood.
post = Shape().lathe([(0.75, 0), (0.7, 0.5), (0.34, 1.0), (0.22, 1.6), (0.2, 7.2), (0.42, 7.5), (0.2, 7.8)], 12, look=0)
post.tube([(-1.1, 0, 6.7), (1.1, 0, 6.7)], 0.1, 0, 6)
post.lathe([(0.5, 0), (0.85, 1.7)], 6, (0, 0, 7.8), 1, False).lathe([(1.1, 0), (0.5, 0.7), (0.15, 0.9), (0.05, 1.5)], 6, (0, 0, 9.5), 0, False)
for k in range(6):
    a = k / 6 * math.tau
    post.tube([(math.cos(a) * 0.52, math.sin(a) * 0.52, 7.8), (math.cos(a) * 0.88, math.sin(a) * 0.88, 9.5)], 0.07, 0, 4)
post.ball((1.0, 1.0, 0.22), (0, 0, 10.1), 2, 10)
t.put(post, (iron, t.light, t.white), 134, 25, 0, 1.05, 0)
s.lamp((*at(134, 23.6)[:2], 1.5), 2600, (1, 0.75, 0.4), 0.5)
for k, (column, far) in enumerate(((22, 36), (48, 30), (76, 42), (104, 52), (172, 50), (196, 36), (222, 30), (250, 42), (6, 50), (150, 66), (1050, 34), (1024, 46))):
    fir(k, column, far)

# --- The wardrobe that stands open, coats in it.
box = Shape().box((5.4, 2.6, 7.4), look=0).box((4.4, 0.3, 6.4), (0, -1.25, 0.5), 1).box((6.0, 3.0, 0.5), (0, 0, 7.4), 0)
box.lathe([(1.0, 0), (0.1, 1.0)], 12, (0, 0, 7.9), 0)
for side in (-1, 1):
    box.box((2.3, 0.25, 6.6), (side * 3.6, -2.2, 0.5), 0, side * -0.9)
    box.ball(0.16, (side * 4.2, -3.1, 3.6), 5, 6)
for k in range(5):
    box.lathe([(0.55, 0), (0.42, 3.4), (0.12, 3.9)], 9, (-1.7 + k * 0.85, -1.5, 1.9), 2 + k % 3)
t.put(box, (t.wood, t.dark, t.red, s.look("fur", "8A6A4C", "C0A07C", 1.5), t.blue, t.gold), 288, 25, 0.1, 1.05, 0)

# --- The palace of ice, statues in its court.
keep = Shape().box((26, 14, 12), look=0)
for x, y, r, h in ((-15, -4, 3.4, 22), (15, -4, 3.4, 22), (-7, 2, 3.8, 32), (8, 2, 3.4, 29), (0, 4, 4.6, 42), (-21, 3, 2.4, 15), (21, 3, 2.4, 15)):
    keep.lathe([(r, 0), (r * 0.8, h * 0.6), (r * 1.05, h * 0.62), (r * 0.9, h * 0.68), (0.05, h)], 7, (x, y, 0), 0, False)
    for z in (0.26, 0.45):
        keep.box((0.9, 0.3, 2.2), (x, y - r * 0.92, h * z), 1)
keep.slab([(-2.6, 0), (2.6, 0), (2.6, 5), (0, 8.4), (-2.6, 5)], 1, (0, -7.2, 0), 1)
t.put(keep, (ice, s.look("deep", "2A6CA8", "5AA0D4", 1, glow=0.5)), PALACE, 78, 0, 1.25, 0)
faun = person(3.6, 0, 0)
for side in (-1, 1):
    faun.lathe([(0.12, 0), (0.02, 0.5)], 6, (side * 0.2, 0, 3.5), 0)
for column, thing, size in ((372, faun, 1.2), (392, horse(), 1.0), (448, person(3.8, 0, 0, 0.7), 1.2), (468, Shape().ball((1.0, 0.8, 1.2), (0, 0, 1.2), 0).ball((0.6, 0.6, 0.6), (0, -0.4, 2.6), 0).slab([(0.3, 1.4), (2.4, 3.6), (1.6, 1.4)], 0.2).slab([(-0.3, 1.4), (-2.4, 3.6), (-1.6, 1.4)], 0.2), 1.2)):
    t.put(thing, t.white, column, 31, 0.2, size, 0)
sledge = Shape().box((3.6, 1.7, 1.0), (0, 0, 0.8), 0).box((0.4, 1.7, 2.6), (-1.6, 0, 0.8), 0).box((1.6, 1.5, 0.4), (-0.7, 0, 1.8), 1)
for y in (-0.8, 0.8):
    sledge.tube([(-2.2, y, 0.1), (2.2, y, 0.1), (3.0, y, 0.7), (2.8, y, 1.4)], 0.13, 2, 6)
t.put(sledge, (t.white, t.red, t.gold), 332, 20.5, 0, 1.2, 0)
deer = Shape().join(horse(step=0.3), size=0.8)
for y in (-0.15, 0.15):
    deer.tube([(1.3, y, 2.7), (1.1, y * 4, 3.6), (1.5, y * 5, 4.3)], (0.1, 0.08, 0.03), 1, 5).tube([(1.15, y * 3, 3.2), (1.8, y * 4, 3.7)], 0.07, 1, 4)
deer = s.mesh(deer, (t.white, t.gold, t.gold, t.white))
for column in (356, 370):
    t.put(deer, None, column, 20.5, 0, 1.1, 0)

# --- The dam and the round lodge on the frozen pond.
t.put(Shape().lathe([(17, 0), (17, 0.1)], 40), ice, 618, 40, level=SEA)
lodge = Shape().ball((4.4, 3.8, 4.0), (0, 0, 0), 0, 16)
for k in range(60):
    a, b = dice.rand() * math.tau, dice.rand() * 1.4
    spot = np.array((math.cos(a) * math.cos(b) * 4.3, math.sin(a) * math.cos(b) * 3.7, math.sin(b) * 3.9))
    way = np.array((dice.randn(), dice.randn() * 0.4, dice.randn() * 0.5)) * 1.2
    lodge.tube([spot - way, spot + way], 0.17, 0, 5)
lodge.ball((3.2, 2.8, 1.0), (0, 0.3, 3.4), 2, 12)
disc(lodge, 1.0, 0.6, (0, -4.0, 1.1), 1, 14)
lodge.lathe([(0.5, 0), (0.42, 1.8)], 8, (1.2, 0.4, 3.6), 3)
t.put(lodge, (t.wood, t.light, t.white, t.stone), 618, 36, 0, 1.2, level=SEA)
dam = Shape()
for k in range(46):
    x = -11 + k * 0.5
    dam.tube([(x - 1.4, dice.randn() * 0.5, dice.rand() * 2), (x + 1.4, dice.randn() * 0.5, dice.rand() * 2.6)], 0.24, 0, 5)
t.put(dam, t.wood, 584, 31, 0.1, 0.8, level=SEA)
for k, (column, far) in enumerate(((512, 40), (532, 34), (552, 46), (668, 36), (690, 48), (500, 56), (650, 60), (330, 56), (306, 48))):
    fir(k + 1, column, far)

# --- The thaw: the table of stone, broken; the lion on his rock; blossom.
table = Shape()
for side in (-1, 1):
    table.box((5.2, 4.2, 0.9), (side * 2.7, 0, 1.9), 0, 0, side * 0.26).box((1.2, 2.6, 2.8), (side * 4.2, 0, 0), 0)
runes(table, (-5.0, -2.2, 2.0), 0.9, 5, 1, 3, 0.07, False)
t.put(table, (t.stone, t.dark), 732, 30, 0.05, 1.0, 0)
crag = boulder((5.2, 3.6, 4.6), 12, jag=0.25)
t.put(crag, t.stone, 806, 34, 0, 1.0, 0)
lion = Shape().ball((2.1, 0.95, 1.1), (0, 0, 2.0), 0, 14).ball((0.8, 0.75, 0.85), (2.3, -0.1, 3.2), 0, 12).ball((0.5, 0.45, 0.4), (2.95, -0.15, 3.0), 0, 9)
for x in (-1.5, 1.4):
    for y in (-0.5, 0.5):
        lion.tube([(x, y, 1.8), (x + 0.1, y, 0.9), (x + 0.1, y, 0), (x + 0.5, y, 0)], (0.45, 0.3, 0.27, 0.24), 0, 7)
for k in range(22):
    a = k / 22 * math.tau
    lion.ball((0.5, 0.5, 0.75), (1.75 + math.cos(k * 1.9) * 0.3, math.cos(a) * 0.75, 3.0 + math.sin(a) * 0.95), 1, 7)
lion.tube([(-2.0, 0, 2.4), (-3.0, 0, 2.9), (-3.4, 0, 2.0), (-3.9, 0, 2.2)], (0.2, 0.15, 0.13, 0.13), 0, 6).ball(0.36, (-4.0, 0, 2.3), 1, 7)
t.put(lion, (s.look("lion", "D89030", "F8C458", 1, glow=0.15), s.look("mane", "9A4E1C", "D07C2C", 1.5, glow=0.1)), 806, 33, 0.1, 1.25, 3.8)
trees = [t.tree(c, 6.5, 0.75, 4.2, 30 + k) for k, c in enumerate((("C8608C", "F4A4C4", "FFE4F0"), ("4E8A2E", "90C03E", "DCE870")))]
t.plant(trees, ((760, 42, 1.1), (846, 44, 1.2), (704, 50, 1.1), (970, 40, 1.2), (944, 34, 1.0)))
castle = Shape().box((30, 16, 13), look=0)
for x, y, r, h in ((-16, -8, 3.6, 21), (16, -8, 3.6, 21), (-6, 3, 4, 31), (7, 4, 3.4, 27)):
    castle.lathe([(r, 0), (r * 0.94, h), (r * 1.15, h), (r * 1.15, h + 2)], 14, (x, y, 0), 0, False).lathe([(r * 1.2, 0), (0.1, r * 2.4)], 14, (x, y, h + 2), 1, False)
    castle.box((0.9, 0.4, 2), (x, y - r, h * 0.7), 2)
castle.slab([(-2.4, 0), (2.4, 0), (2.4, 4.4), (0, 6.6), (-2.4, 4.4)], 1, (0, -8.2, 0), 2)
s.put("land", s.mesh(cliff(26, 26, 5, jag=0.25, foot=1.2, top=0.85), t.stone), (*at(905, 150)[:2], SEA - 6))
s.put("land", s.mesh(castle, (t.white, t.red, t.light)), (*at(905, 148)[:2], SEA + 19.5), facing(905), 1.0)
for column, far, size in ((1000, 21, 1.0), (560, 21, 0.9)):
    t.put(Shape().ball(1.3, (0, 0, 1.0), 0, 12).ball(0.95, (0, 0, 2.8), 0, 12).ball(0.65, (0, 0, 4.1), 0, 12).tube([(0.6, -0.1, 4.1), (1.5, -0.9, 4.0)], (0.15, 0.03), 1, 6).box((1.3, 1.2, 0.35), (0, 0, 3.4), 2), (t.white, s.look("carrot", "E8702C"), t.red), column, far, -1.2, size, 0) if column == 560 else None

# --- Close by: drifts of snow, and flowers where it is spring.
for k in range(26):
    column = (k * 41 + dice.randn() * 8) % ROUND
    if off(column, SPRING) > 150:
        s.put("near", s.mesh(Shape().ball((1.3, 0.7, 0.5), (0, 0, 0), 0, 12), t.white), (*at(column, 5.6)[:2], -6.3), facing(column), 1.0 + dice.rand() * 0.6)
blades, tint_ = grass([(*at(SPRING + dice.randn() * 60, 5.3 + dice.rand())[:2], -6.2) for _ in range(600)], 0.8, 5, [rgb(c) for c in ("4E8A2E", "86B03E", "C8DC68")], 0.04, 4)
s.put("near", s.mesh(blades, t.leaf, tint_))

twig = Shape()
for k in range(5):
    a = (k - 2) * 0.32
    twig.tube([(0, 0, 0), (math.sin(a) * 0.9, 0, 1.0 + 0.3 * math.cos(a)), (math.sin(a) * 1.5, 0, 1.9 - abs(a) * 0.5)], (0.05, 0.04, 0.015), 0, 5)
    for j in range(5):
        twig.ball(0.1, (math.sin(a) * (0.7 + j * 0.18), -0.06, 0.9 + j * 0.2), 1, 7)
twig = s.mesh(twig, (t.wood, t.red))
little = [s.mesh(conifer(2.6, 4 + k), (s.look("small fir", "1E5A4A", "3E8A6A", 1), t.wood)) for k in range(2)]
lantern_ = Shape().box((0.6, 0.6, 0.12)).box((0.46, 0.46, 0.7), (0, 0, 0.12), 1).box((0.7, 0.7, 0.14), (0, 0, 0.82)).lathe([(0.34, 0), (0.05, 0.3)], 4, (0, 0, 0.96), 0, False)
drop_ = s.mesh(iris(6, 4, 0.9), (t.green, t.white, t.gold))
columns = uneven(26, 6)
front(t, (twig, little[0], twig, s.mesh(lantern_, (t.dark, t.light)), little[1]), [c for c in columns if off(c, SPRING) > 150], 7)
front(t, (drop_, s.mesh(iris(7, 5, 1.2), (t.green, s.look("crocus", "9A5AD0", "D0A0FF", 1, glow=0.2), t.gold))), [c for c in uneven(44, 7) if off(c, SPRING) < 120], 8)
litter(t, (s.mesh(Shape().ball((0.9, 0.6, 0.3), (0, 0, 0), 0, 12), t.white), twig, s.mesh(boulder((0.5, 0.4, 0.35), 4), t.stone)), 60, 9, 9, 20, 0.8)
y, x = grid()
sky = heaven(((-160, "2C4E92"), (0, "5A86C4"), (170, "A8C8E8"), (290, "F4DCD4"), (480, "F4DCD4")), ((SPRING, 220, 150, "FFF0B0", 0.6),))
t.clouds("F4F6FF", ((50, 120, 150, 0.4), (250, 60, 160, 0.45), (400, 130, 120, 0.35), (560, 70, 160, 0.45), (720, 150, 130, 0.4), (950, 80, 140, 0.4), (120, -80, 160, 0.45), (640, -80, 160, 0.45), (900, -70, 130, 0.4)), 41)
t.finish(sky)
