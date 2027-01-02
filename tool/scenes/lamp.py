"""The City of the Lamp, after the tale of Aladdin in the Thousand and One
Nights: a palace of domes at nightfall, a bazaar, a cave whose mouth is a beast
of sand, the lamp itself with its smoke, a minaret, dunes, an oasis, a well."""

from tales import *

t = Tale("lamp", (420, 0.6, 2.8, (0.82, 0.84, 1.0), 0.05), (2200, "C8788C", "4A3A7C"), (0.4, 0.36, 0.62), 0.85, seed=83, big=1.25, style=mosaic(5, "4A1E5A", 3, gold=0.03))
s, dice = t.s, t.dice
s.fill(690, 0.6, 1.2)
CAVE = 650


def peaks(x, y):
    far = np.hypot(x, y)
    z = np.abs(noise(x / 800 + 0.3 * noise(x / 500, y / 500, 4), y / 500, 21))
    return (1 - z) ** 2 * 190 * smooth(far, 480, 1100) - 20


t.far(peaks, lambda x, y, z, slope: fields(x, y, 200, 13, "B87C78", "E0A884"))


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.7 + (1 - np.abs(noise(x / 26 + 0.4 * noise(x / 15, y / 15, 4), y / 14, 3))) ** 2 * 1.9 * smooth(far, 5, 22) - 0.6
    z = z + smooth(far, 50, 260) * ((1 - np.abs(noise(x / 90, y / 60, 6))) ** 2 * 16 + 4)
    pool = at(930, 34)
    dip = smooth(np.hypot((x - pool[0]) * 0.75, y - pool[1]), 11, 8)
    return z * (1 - dip) + (-EYE - 1.5) * dip


def tint(x, y, z, slope):
    column, far = around(x, y)
    color = fields(x, y, 12, 9, "C88A5C", "F4C884")
    ripple = np.sin((x * 0.4 + y) * 3.2 + noise(x / 4, y / 4, 6) * 3) * smooth(far, 26, 10)
    color = color * (1 + 0.05 * ripple)[..., None]
    pool = at(930, 34)
    color = fade(color, fields(x, y, 5, 10, "3E8A54", "8CC060"), smooth(np.hypot((x - pool[0]) * 0.75, y - pool[1]), 17, 12))
    street = smooth(off(column, 250), 230, 200) * smooth(far, 18, 21) * smooth(far, 70, 60)
    return fade(color, rgb("D8AC8C"), street * 0.7)


t.land(ground, tint)
t.water("1E6A8C", "4EB0B8", 60)
wall = s.look("wall", "C89878", "F0CCA0", 0.5, bump=0.4)
pearl = s.look("pearl", "D8CCE0", "FFF8FF", 0.4, bump=0.2)
teal = s.look("teal", "1E8C94", "54CCC4", 1, rough=0.4, glow=0.12)
violet = s.look("violet", "6A3A9C", "A070D0", 1, glow=0.1)
sand = s.look("sandstone", "C08450", "ECB878", 0.25, bump=0.9)

# --- The palace, all domes and lit arches.
house = Shape().box((60, 24, 16), look=0).box((34, 20, 14), (0, 2, 16), 0)
for x in np.linspace(-26, 26, 9):
    house.slab([(-2, 0), (2, 0), (2, 6), (0, 9.4), (-2, 6)], 0.8, (x, -12.2, 2), 3)
for x in np.linspace(-13, 13, 5):
    house.slab([(-1.6, 0), (1.6, 0), (1.6, 5), (0, 8), (-1.6, 5)], 0.8, (x, -8.2, 18), 3)
for k in range(24):
    house.box((1.4, 1, 1.6), (-28.8 + k * 2.5, -11.6, 16), 0)
house.slab([(-6, 0), (6, 0), (6, 11), (0, 18), (-6, 11)], 2, (0, -13, 0), 1).slab([(-4, 0), (4, 0), (4, 9), (0, 14.6), (-4, 9)], 1, (0, -14.2, 0), 3)
house.lathe([(9.4, 0), (9.4, 4)], 24, (0, 2, 30), 0, False)
dome(house, 10, (0, 2, 34), 1, 2, 1.05)
for x, r, z in ((-13, 4.4, 30), (13, 4.4, 30), (-24, 4.8, 16), (24, 4.8, 16)):
    house.lathe([(r * 0.9, 0), (r * 0.9, 3)], 16, (x, 0, z), 0, False)
    dome(house, r, (x, 0, z + 3), 4 if z > 20 else 1, 2)
for x in (-35, 35):
    house.lathe([(3.4, 0), (2.5, 40), (4, 41), (4, 43), (2.2, 43), (2.0, 50)], 14, (x, -4, 0), 0, False)
    dome(house, 2.8, (x, -4, 50), 1, 2, 1.1)
    for z in (12, 24, 35):
        house.box((1.1, 0.6, 2.4), (x, -7.0 + z * 0.02, z), 3)
t.put(house, (pearl, teal, t.gold, t.light, violet), 134, 102, 0, 1.28, 0)

# --- Streets: flat roofs, awnings, lanterns, carpets, jars, melons.
def home(seed):
    """Looks: wall, light, wood, dome."""
    dice, h = np.random.RandomState(seed), Shape()
    w, high = 7 + dice.rand() * 3, 6 + dice.rand() * 5
    h.box((w, 6, high), look=0).box((w + 0.5, 6.5, 0.7), (0, 0, high), 0)
    h.slab([(-1, 0), (1, 0), (1, 2.4), (0, 3.6), (-1, 2.4)], 0.4, (-w * 0.22, -3.1, 0), 2)
    for x, z in ((0.22, 0.55), (-0.24, 0.62), (0.24, 0.2)):
        h.slab([(-0.6, 0), (0.6, 0), (0.6, 1.2), (0, 2), (-0.6, 1.2)], 0.4, (w * x, -3.1, high * z), 1)
    if seed % 2:
        dome(h, w * 0.3, (0, 0, high + 0.7), 3, 3)
    else:
        h.box((w * 0.45, 4, 3), (w * 0.2, 0, high + 0.7), 0)
    return h


for k, (column, far) in enumerate(((24, 60), (52, 50), (216, 52), (246, 60), (276, 48), (306, 58), (336, 48), (1060, 52))):
    t.put(home(k), (wall, t.light, t.wood, (teal, violet)[k % 4 == 1]), column, far, dice.randn() * 0.15, 1.1, 0)
for k, (column, cloth) in enumerate(((226, t.red), (262, t.blue), (300, t.green), (40, violet))):
    stall = Shape().box((5.4, 2, 1.3), look=0)
    for x in (-2.6, 2.6):
        stall.tube([(x, -1, 0), (x, -1, 4.0)], 0.12, 0, 5).tube([(x, 1, 0), (x, 1, 5)], 0.12, 0, 5)
    for j in range(8):
        a, b = -2.9 + j * 0.725, -2.9 + (j + 1) * 0.725
        stall.add([(a, -1.8, 3.7), (b, -1.8, 3.7), (b, 1.2, 5.1), (a, 1.2, 5.1)], [(0, 1, 2, 3)], 1 + j % 2)
    for j in range(13):
        stall.ball(0.36, (-2.2 + j % 7 * 0.72, -0.5 + j // 7 * 0.6, 1.6 + j // 7 * 0.2), 3 + (j + k) % 3, 7)
    t.put(stall, (t.wood, cloth, t.cream, s.look("fruit", "E8702C", "FFA83C", 1), t.green, t.red), column, 31, 0.1, 1.15, 0)
line = Shape()
for k in range(13):
    x = -12 + k * 2
    z = 9 - 2 * math.sin(k / 12 * math.pi)
    line.ball((0.4, 0.4, 0.55), (x, 0, z), 1 + k % 3, 8)
line.tube([(-12 + k * 2, 0, 9.5 - 2 * math.sin(k / 12 * math.pi)) for k in range(13)], 0.06, 0, 4)
t.put(line, (t.wood, t.light, s.look("glowteal", "4CE8E0", "C8FFF8", 1, glow=2.5), s.look("glowrose", "FF7AB0", "FFD0E4", 1, glow=2.5)), 262, 36, 0, 1.0, 0)
jar = s.mesh(Shape().lathe([(0.4, 0), (0.95, 0.9), (1.0, 1.7), (0.45, 2.5), (0.6, 2.9)], 14), s.look("clay", "A8482C", "DC7C4C", 1))
for column, far in ((92, 27), (99, 28.5), (345, 26), (354, 27.5), (362, 26)):
    t.put(jar, None, column, far, 0, 1.1, 0)

# --- The lamp on its stone, smoke of blue rising from the spout.
lamp = Shape().lathe([(1.5, 0), (1.0, 0.5), (0.9, 1.0), (2.6, 1.7), (3.2, 2.7), (2.6, 3.5), (1.1, 3.9)], 20, look=0).lathe([(1.2, 0), (0.9, 0.7), (0.25, 1.1), (0.4, 1.5), (0.02, 1.8)], 14, (0, 0, 3.9), 0)
lamp.tube([(2.4, 0, 2.4), (4.2, 0, 2.6), (5.4, 0, 3.7), (6.2, 0, 4.4)], (1.0, 0.7, 0.46, 0.55), 0, 10)
lamp.tube([(-2.6, 0, 3.3), (-4.2, 0, 4.4), (-5.0, 0, 3.2), (-4.0, 0, 1.9), (-2.7, 0, 2.0)], 0.3, 0, 8)
for k in range(9):
    a = -math.pi * k / 8
    lamp.ball(0.3, (math.cos(a) * 3.15, math.sin(a) * 3.15, 2.7), 1 + k % 2, 7)
block = Shape().box((10, 6, 1.6), top=0.92).box((8, 5, 1.2), (0, 0, 1.6), top=0.95)
t.put(block, sand, 450, 29, 0, 1.0, 0)
t.put(lamp, (t.gold, t.red, teal), 450, 29, 0, 1.0, 2.8)
smoke = Shape()
for k in range(90):
    # It swells, thins out again and curls at the end.
    q = k / 89
    if q < 0.72:
        x, z = 6.2 + math.sin(q * 9.5) * (0.6 + q * 3) - q * 2, 5.0 + q * 21
        cx, cz, turn = x, z, math.atan2(21, math.cos(6.84) * 9.5 * 2.76 + math.sin(6.84) * 3 - 2)
    else:
        bend = (q - 0.72) * 24
        curl = 2.6 * (1 - (q - 0.72) * 2.2)
        x = cx + 2.6 * math.cos(turn - math.pi / 2) * 0 + 2.6 - curl * math.cos(bend)
        z = cz + curl * math.sin(bend)
    smoke.ball(0.4 + 1.75 * math.sin(math.pi * min(1, q * 1.02)) ** 0.8, (x, 0, z), 0, 9)
t.put(smoke, s.look("smoke", "3A8CF0", "A4E0FF", 0.6, glow=0.7, sheer=0.35), 450, 30, 0, 1.0, 2.8)

# --- The cave: a beast of sand with its mouth open and gold inside.
beast = Shape().ball((21, 17, 15), (0, 4, 9), 0, 24).ball((15, 12, 8), (0, -6, 20), 0, 20).ball((9, 7, 5), (0, -15, 19), 0, 16)
beast.ball((16, 14, 4.6), (0, -8, -0.8), 0, 18)
for side in (-1, 1):
    beast.lathe([(4.6, 0), (3, 4), (0.4, 9)], 9, (side * 11, -3, 24), 0)
    beast.ball((4.4, 3, 2), (side * 6.4, -14, 25), 0, 12, 0, side * 0.35)
    beast.ball((5, 4, 7), (side * 13.4, -7, 9), 0, 12)
body = t.put(beast, sand, CAVE, 78, 0.06, 1.05, 0)
s.melt(body, 0.8, 5)
mouth = Shape().ball((11, 3, 7.4), (0, -14.6, 8.4), 0, 22).ball((6.4, 1.2, 4), (0, -17.0, 6.4), 1, 16)
for side in (-1, 1):
    mouth.ball((2.0, 1.2, 1.2), (side * 6.2, -16.4, 22.6), 1, 10)
    mouth.ball((1.1, 1, 0.8), (side * 2.4, -21.4, 19.6), 0, 8)
for k in range(8):
    x = -8.4 + k * 2.4
    long = 4.4 if k in (1, 6) else 2.4
    mouth.lathe([(0.95, 0), (0.05, -long)], 7, (x, -17.4 + abs(k - 3.5) * 0.4, 14.6 - abs(k - 3.5) * 0.7), 2)
    mouth.lathe([(0.85, 0), (0.05, long * 0.7)], 7, (x, -17.8 + abs(k - 3.5) * 0.4, 1.8 + abs(k - 3.5) * 0.3), 2)
t.put(mouth, (t.dark, t.light, t.cream), CAVE, 78, 0.06, 1.05, 0)
s.lamp((*at(CAVE, 54)[:2], -4), 5200, (1, 0.7, 0.3), 1)
coins = Shape()
for k in range(26):
    coins.lathe([(0.5, 0), (0.5, 0.18)], 9, (dice.randn() * 5, -dice.rand() * 6, 0.1), k % 7 == 0, False)
t.put(coins, (t.gold, t.red), CAVE, 40, 0, 1.0, 0)

# --- Camels at rest, an oasis with a tent, a broken arch, a carpet in the sand.
camel = Shape().ball((1.6, 0.8, 0.9), (0, 0, 2.5), 0, 12).ball((0.7, 0.55, 0.8), (-0.2, 0, 3.4), 0, 9).tube([(1.4, 0, 2.6), (2.3, 0, 2.6), (2.7, 0, 3.8), (3.4, 0, 3.8)], (0.45, 0.32, 0.28, 0.2), 0, 8)
for x in (-1.1, 1.1):
    for y in (-0.4, 0.4):
        camel.tube([(x, y, 2.4), (x + 0.2 * (y > 0), y, 0)], (0.32, 0.17), 0, 6)
camel.box((1.5, 1.7, 0.7), (-0.2, 0, 2.7), 1).tube([(-1.5, 0, 2.8), (-2, 0, 1.6)], 0.08, 0, 5)
camel = s.mesh(camel, (s.look("camel", "A87444", "D8A46C", 1), t.red))
for column, far, turn in ((770, 32, 0), (800, 36, 0), (830, 33, 0)):
    t.put(camel, None, column, far, turn, 1.4, 0)
palms = [s.mesh(palm_tree(h, k), (t.green, t.wood, t.dark)) for k, h in enumerate((10, 13, 9))]
for k, (column, far) in enumerate(((896, 38), (910, 48), (952, 48), (972, 38), (380, 40), (396, 48), (1030, 44))):
    t.put(palms[k % 3], None, column, far, k, 1.2)
t.put(tent(4.4, 6), (violet, t.cream, t.gold), 1000, 36, 0.2, 1.1, 0)
arch = Shape()
for x in (-5.4, 5.4):
    arch.lathe([(1.3, 0), (1.0, 8.4), (1.5, 9)], 14, (x, 0, 0), 0, False)
for a in np.linspace(0.05, 2.1, 12):
    arch.box((1.7, 2, 1.5), (math.cos(a) * 5.4, 0, 9 + math.sin(a) * 5), 0, tilt=math.pi / 2 - a)
t.put(arch, sand, 546, 40, 0.15, 1.1)
rug = np.dstack([np.linspace(-3.4, 3.4, 15)[None] * np.ones((7, 1)), np.linspace(-1.7, 1.7, 7)[:, None] * np.ones((1, 15)), 0.3 + 0.35 * np.sin(np.linspace(0, 6, 15))[None] * np.ones((7, 1)) + np.linspace(0, 0.9, 7)[:, None]])
carpet = Shape()
for k in range(14):
    carpet.sheet(rug[:, k : k + 2], (0, 1, 2, 2, 2, 0, 1, 1, 0, 2, 2, 2, 1, 0)[k])
t.put(carpet, (t.gold, t.blue, t.red), 508, 21, 0.2, 1.2, 0.1)

# --- The night: a thin moon, stars, the last red of the day.
vase = Shape().lathe([(0.3, 0), (0.62, 0.5), (0.66, 0.85), (0.3, 1.25), (0.26, 1.5), (0.4, 1.65)], 18, look=0).lathe([(0.645, 0.62), (0.68, 0.72), (0.675, 0.86)], 18, look=1)
chest = Shape().box((1.7, 1.0, 0.75), look=0).box((1.76, 0.2, 0.12), (0, -0.48, 0.66), 1).box((1.7, 0.18, 1.0), (0, 0.6, 0.7), 0, 0, -0.25)
for x in (-0.7, 0, 0.7):
    chest.box((0.14, 1.06, 0.8), (x, 0, 0), 1)
for k in range(30):
    chest.ball((0.13, 0.13, 0.07), ((dice.rand() - 0.5) * 1.4, (dice.rand() - 0.5) * 0.7, 0.8 + dice.rand() * 0.16), 1 + (k % 5 == 0), 6)
cacti = [s.mesh(cactus(k, 2.1), (s.look("cactus", "2E7A6A", "5EB08A", 1.5), s.look("bloom", "FF5A9A", "FFA0C8", glow=0.4))) for k in range(2)]
front(t, (cacti[0], s.mesh(vase, (t.blue, t.gold)), s.mesh(boulder((0.9, 0.6, 0.4), 3, jag=0.2), sand), s.mesh(chest, (t.wood, t.gold, t.red)), cacti[1], s.mesh(vase, (t.red, t.gold))), uneven(19, 8), 9)
litter(t, (s.mesh(boulder((0.7, 0.5, 0.3), 4, jag=0.2), sand), tuft(t, ("6A7A4A", "A8A860"), 0.8, 2), s.mesh(cactus(5, 0.9), (s.looks["cactus"], s.looks["bloom"]))), 70, 10)
sky = heaven(((-160, "120E38"), (0, "28205E"), (130, "5A3A8C"), (230, "B85A94"), (300, "FFAC7C"), (480, "FFAC7C")), ((640, 280, 130, "FFC884", 0.5),))
sky = stars(sky, dice, 520, 150)
full = moon(sky, 214, 56, 25, (196, 240, 255))
y, x = grid()
sky = np.where((np.hypot(x - 226, y - 48) < 24)[..., None], sky, full)
t.clouds("8C6AB4", ((40, 170, 130, 0.3), (330, 140, 150, 0.35), (560, 90, 140, 0.35), (760, 150, 150, 0.3), (960, 100, 140, 0.35), (460, -70, 140, 0.35), (860, -70, 150, 0.35)), 45)
t.finish(sky, color=1.14, shade=1.3)
