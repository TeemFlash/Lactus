"""The Riders' Plain of the Long Road: a golden hall on its hill, herds of
horses, mounds with white flowers, a wall across a gorge, fires on the peaks."""

from tales import *

t = Tale("plains", (300, 0.5, 3.9, (1, 0.88, 0.66), 0.03), (4200, "E8E0C4", "A8C4DC"), (0.44, 0.52, 0.7), seed=76, big=1.3, style=weave(4, 0.2))
s, dice = t.s, t.dice
s.fill(690, 0.7, 1.5)
HALL, GORGE = at(136, 82), 560


def peaks(x, y):
    column, far = around(x, y)
    z = (ridged(x / 1100, y / 1100, 24, 6, 0.46) * 1.5 - 0.25).clip(0) * 1050 * smooth(far, 480, 1200)
    z = z * (0.3 + 0.7 * smooth(off(column, 860), 60, 170))
    # Cliffs come down on both sides of the gorge.
    near = smooth(off(column, GORGE), 105, 60) * smooth(off(column, GORGE), 22, 30) * smooth(far, 480, 540)
    return np.maximum(z, near * (330 + 130 * ridged(x / 200, y / 200, 6, 5))) - 30


def heights(x, y, z, slope):
    rock = fields(x, y, 80, 12, "5E6470", "A09C98")
    color = fade(fields(x, y, 90, 13, "8A9450", "C4B868"), rock, smooth(slope + z / 2400, 0.26, 0.46))
    return fade(color, rgb("FAFCFF"), smooth(z + rough(x / 90, y / 90, 9) * 160 - slope * 220, 460, 610))


t.far(peaks, heights)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.7 + rough(x / 26, y / 26, 3, 4) * 1.2 * smooth(far, 5, 25) + smooth(far, 50, 240) * (rough(x / 90, y / 90, 5, 3) * 8 + 9)
    return z + 24 * smooth(np.hypot((x - HALL[0]) * 0.8, y - HALL[1]), 46, 15)


def tint(x, y, z, slope):
    column, far = around(x, y)
    color = fields(x, y, 14, 9, "9AA040", "E0C860")
    color = color * (0.9 + 0.14 * np.sin(rough(x / 12, y / 12, 14, 3) * 9))[..., None]
    path = np.exp(-(((column - 128 + 10 * np.sin(far / 9)) / (90 / far * 3.4)) ** 2)) * (far < 70)
    return fade(fade(color, rgb("D8B888"), path * 0.85), rgb("8A8474"), smooth(slope, 0.36, 0.5))


t.land(ground, tint)
roof = s.look("thatch", "D8982C", "FFE070", 1.6, bump=1, glow=0.15)

# --- The golden hall, houses below it, a ring of stakes.
hall = Shape().box((30, 13, 1.6), look=3).box((26, 9, 6), (0, 0, 1.6), 0)
n = 16
for low, high, half, long in ((6.4, 12.6, 6.6, 15.4), (11.4, 14.6, 3.2, 16.4)):
    hall.sheet(np.array([[(-long + 2 * long * k / n, y * half, low + (high - low) * q) for k in range(n + 1)] for y, q in ((-1, 0), (-0.45, 0.5), (0, 1), (0.45, 0.5), (1, 0))]), 1)
for x in np.linspace(-12.5, 12.5, 8):
    hall.lathe([(0.55, 0), (0.42, 5.2)], 8, (x, -5.6, 1.6), 2)
    hall.box((1.3, 0.3, 1.7), (x + 1.7, -4.65, 4.0), 4)
hall.box((3.4, 0.5, 4.6), (0, -4.7, 1.6), 4)
for x in (-16.4, 16.4):
    for lean in (-1, 1):
        hall.tube([(x, lean * 2.4, 12.2), (x, -lean * 1.4, 16.4)], 0.28, 2, 6)
t.put(hall, (t.wood, roof, t.gold, t.stone, t.light), 136, 74, 0.12, 1.1, 0.4)
cot = Shape().box((6, 4.6, 3), look=0).slab([(-3.8, 0), (3.8, 0), (0, 3.4)], 5.6, (0, 0, 3), 1).box((1.1, 0.3, 2.1), (0, -2.4, 0), 2).box((0.8, 0.3, 0.9), (1.9, -2.4, 1.2), 3)
cot = s.mesh(cot, (t.wood, roof, t.dark, t.light))
for column, far, turn in ((70, 50, 0.3), (96, 44, -0.2), (164, 43, 0.2), (192, 48, -0.3), (214, 56, 0.2), (48, 60, 0)):
    t.put(cot, None, column, far, turn, 1.05)
flagpole = Shape().tube([(0, 0, 0), (0, 0, 9)], 0.14, 0, 6)
u, v = np.meshgrid(np.linspace(0, 1, 8), np.linspace(0, 1, 5))
flagpole.sheet(np.dstack([u * 4, np.sin(u * 6) * 0.3, 8.8 - v * 2.4]), 1)
for column, far in ((116, 34), (146, 34)):
    t.put(flagpole, (t.wood, t.green), column, far, 0, 1.1)

# --- Horses at grass, and riders on their way.
coats = [s.look(f"coat{k}", a, b, 1.5) for k, (a, b) in enumerate((("F0ECE0", "FFFFFF"), ("7A4A28", "A8703C"), ("4A3024", "6E4A34"), ("B8926A", "DCC09A")))]
for k, (column, far) in enumerate(((286, 34), (306, 40), (326, 33), (350, 42), (372, 36), (690, 40), (708, 46))):
    t.put(horse(step=0.05), (coats[k % 4], t.red, t.gold, t.dark if k % 4 else t.cream), column, far, (k % 2) * 2.8 + 0.2, 1.35, 0)
for k, column in enumerate((770, 794, 818, 842)):
    t.put(horse(True, 0.4), (coats[(k + 1) % 4], t.green, t.gold, t.cream), column, 28 + k % 2 * 3, 0, 1.3, 0)

# --- The wall across the gorge and its round tower with a horn.
wall = Shape()
for k in range(13):
    x = (k - 6) * 9
    wall.box((9.2, 8, 24), (x, 0, 0), 0)
    for q in (-3, 0, 3):
        wall.box((1.8, 8.2, 3), (x + q, 0, 24), 0)
wall.box((9, 1, 10), (0, -4, 0), 1)
wall.lathe([(17, 0), (15, 36), (17, 37), (17, 41)], 20, (26, 16, 0), 0, False).lathe([(8, 0), (7, 28), (8.5, 29), (8.5, 32)], 16, (26, 18, 36), 0, False)
for x in (-24, 10, 26, 40):
    wall.box((2, 1, 4), (x, -4.2 if x < 20 else -0.4, 14 if x < 20 else 26), 2)
s.put("land", s.mesh(wall, (s.look("keep", "787C80", "B4B4AC", 0.14, bricks=(5, 2.6)), t.dark, t.light)), (*at(GORGE, 300)[:2], -4), facing(GORGE), 1.9)

# --- The mounds of the kings with their white flowers; a camp; a beacon.
mound = Shape().ball((5.4, 4, 3.2), (0, 0, 0), 0, 18).box((2.2, 0.6, 2.3), (0, -3.7, 0), 1).box((1.3, 0.7, 1.7), (0, -3.8, 0), 2)
turf = s.look("mound", "7E9A3C", "A8BC50", 0.8)
for column, far in ((430, 34), (462, 38), (494, 34)):
    t.put(mound, (turf, t.stone, t.dark), column, far, 0, 1.1)
bloom = s.mesh(Shape().ball(0.22, (0, 0, 0.3), 0, 6), t.white)
for k in range(46):
    t.put(bloom, None, 420 + dice.rand() * 84, 25 + dice.rand() * 6, up=0, size=1.0)
for k, column in enumerate((930, 962, 994)):
    t.put(tent(3.4, 5), (t.green if k % 2 else t.cream, t.cream if k % 2 else t.green, t.gold), column, 34 + k % 2 * 6, 0.2, 1.1)
fire = Shape().lathe([(0.9, 0), (1.0, 0.7), (0.5, 2.0), (0.02, 3.2)], 9, look=0)
for k in range(5):
    a = k / 5 * math.tau
    fire.tube([(math.cos(a) * 1.4, math.sin(a) * 1.4, 0), (0, 0, 1.3)], 0.2, 1, 5)
t.put(fire, (t.light, t.wood), 1024, 25, 0, 1.0, 0)
pyre = Shape().lathe([(3, 0), (2.4, 9), (3.2, 9), (3.2, 10)], 10, look=0, smooth=False).lathe([(1.8, 0), (2.4, 1.6), (0.1, 6.4)], 9, (0, 0, 10), 1)
t.put(pyre, (t.stone, t.light), 890, 62, 0, 1.0)
trees = [t.tree(("4E6E2A", "8AA03A", "D0CC60"), 6.5, 0.8, 4.4, 33)]
t.plant(trees, ((250, 50, 1.2), (660, 54, 1.3), (740, 44, 1.1), (1062, 46, 1.2)))

t.meadow(("9AA040", "D0B848", "7E8A38"), (), 0.5, 900)
ears = [s.mesh(wheat(k, 18, 2.1), (s.look("stalk", "B89A34", "E0C860", 1), s.look("ear", "E0A82C", "FFE07A", 1, glow=0.15))) for k in range(3)]
poppy = s.mesh(iris(4, 5, 1.3), (t.green, s.look("poppy", "D8301C", "FF6A3A", 1, glow=0.25), t.dark))
spear = Shape().tube([(0, 0, -0.2), (0.25, 0, 2.5)], 0.045, 0, 6).lathe([(0.11, 0), (0.01, 0.5)], 5, (0.25, 0, 2.5), 1)
disc(spear, 0.75, 0.14, (-0.5, -0.1, 0.65), 2, 18)
disc(spear, 0.26, 0.24, (-0.5, -0.16, 0.65), 1, 10)
front(t, (ears[0], ears[1], poppy, ears[2], s.mesh(spear, (t.wood, t.gold, t.green)), ears[0], poppy), uneven(30, 7), 8)
litter(t, (tuft(t, ("9AA040", "E0C860"), 1.0, 2), tuft(t, ("7E8A38", "C8B048"), 0.8, 3), s.mesh(boulder((0.6, 0.5, 0.35), 4), t.stone), poppy), 100, 9)
t.clouds("FFF6E4", ((30, 70, 170, 0.35), (260, 130, 150, 0.35), (420, 50, 180, 0.4), (690, 100, 170, 0.35), (880, 40, 160, 0.4), (1010, 150, 120, 0.3), (160, -70, 170, 0.4), (560, -60, 170, 0.4), (820, -80, 160, 0.4)), 37)
t.finish(heaven(((-160, "3E7CB8"), (0, "68A8D8"), (180, "BCD8E0"), (290, "F8E8C0"), (480, "F8E8C0")), ((300, 170, 110, "FFF4C8", 0.5),)))
