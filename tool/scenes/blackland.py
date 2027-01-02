"""The Black Land of the Long Road: a tower that watches with a red light, the
gate between the mountains, camps, pools with candles in them, thorns, chains."""

from tales import *

t = Tale("blackland", (60, 0.6, 2.7, (1, 0.62, 0.42), 0.05), (700, "5A2E2C", "2E2028"), (0.5, 0.32, 0.32), 0.7, seed=78, big=1.3, style=charcoal(3))
s, dice = t.s, t.dice
s.fill(330, 0.5, 0.9)
TOWER, GATE = 134, 500


def peaks(x, y):
    column, far = around(x, y)
    z = (ridged(x / 460, y / 460, 27, 6, 0.55) * 1.5 - 0.25).clip(0) * 620 * smooth(far, 480, 900)
    return z * (0.35 + 0.65 * smooth(off(column, TOWER), 40, 110)) * (0.1 + 0.9 * smooth(off(column, GATE), 30, 52)) - 20


t.far(peaks, lambda x, y, z, slope: fields(x, y, 60, 14, "1C161C", "54403E"), 480, 2600)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.7 + ridged(x / 16, y / 16, 3, 5) * 1.7 * smooth(far, 5, 22) - 0.4 + smooth(far, 40, 200) * (rough(x / 60, y / 60, 5, 4) * 9 + 7)
    marsh = smooth(off(column + rough(x / 8, y / 8, 8, 3) * 22, 800), 128, 106) * smooth(far, 19, 23) * smooth(far, 74, 60) * smooth(rough(x / 9, y / 9, 18, 3), -0.35, -0.1)
    return z * (1 - marsh) + (-EYE - 1.5) * marsh


def tint(x, y, z, slope):
    column, far = around(x, y)
    color = fields(x, y, 8, 9, "3A2C2C", "7A5E50")
    color = fade(color, fields(x, y, 6, 19, "3A4434", "6A7048"), smooth(off(column + rough(x / 5, y / 5, 8, 4) * 34, 800), 160, 90))
    crack = np.exp(-np.abs(noise(x / 7, y / 7, 22)) * 34) * smooth(off(column, TOWER), 170, 120) * smooth(far, 16, 24)
    return fade(color, rgb("FF7A2A") * 1.6, crack * 0.9)


t.land(ground, tint)
t.water("28403A", "4E6A54", 300)
coal = s.look("coal", "16121A", "443A44", 0.14, bump=0.8, fog=False)
iron = s.look("iron", "24202A", "5A525C", 0.7, bump=0.5)
ember = s.look("ember", "FF3A14", "FFB040", 0.1, glow=5, fog=False)

# --- The tower that watches: spikes about a red light.
keep = Shape()
z = 0
for r, high in ((40, 44), (30, 50), (21, 60), (14, 56)):
    keep.lathe([(r, 0), (r * 0.82, high), (r, high), (r, high + 6)], 8, (0, 0, z), 0, False)
    for k in range(8):
        a = (k + 0.5) / 8 * math.tau
        keep.lathe([(r * 0.17, 0), (0.3, r * 0.9 + 14)], 5, (math.cos(a) * r * 0.92, math.sin(a) * r * 0.92, z + high), 0, False)
    for k in range(3):
        keep.box((2.6, 1.5, 9), ((k - 1) * r * 0.36, -r * 0.87, z + high * 0.45), 1)
    z += high
for k in range(4):
    a = (k + 0.5) / 4 * math.tau
    keep.tube([(math.cos(a) * 10, math.sin(a) * 10, z), (math.cos(a) * 15, math.sin(a) * 15, z + 18), (math.cos(a) * 8, math.sin(a) * 8, z + 44)], (3.8, 2.9, 0.3), 0, 6)
keep.ball((7.6, 7.6, 9.5), (0, 0, z + 15), 1, 16)
keep.box((12, 3, 18), (0, -40, 0), 1)
s.put("land", s.mesh(keep, (coal, ember)), (*at(TOWER, 270)[:2], -8), facing(TOWER))

# --- The black gate, a tower at each side.
gate = Shape()
gate.box((64, 10, 34), (0, 0, 0), 0)
for k in range(13):
    gate.lathe([(1.9, 0), (0.1, 8)], 4, (-30 + k * 5, -2, 34), 0, False)
gate.box((22, 1.2, 26), (0, -5.3, 0), 1)
for x in (-7, 0, 7):
    gate.box((0.8, 1.6, 26), (x, -5.4, 0), 0)
for z_ in (7, 15, 23):
    gate.box((22, 1.7, 1.2), (0, -5.4, z_), 0)
for x in (-42, 42):
    gate.lathe([(13, 0), (10, 50), (13, 52), (13, 58)], 10, (x, 0, 0), 0, False)
    for k in range(6):
        a = k / 6 * math.tau
        gate.tube([(x + math.cos(a) * 12, math.sin(a) * 12, 56), (x + math.cos(a) * 15, math.sin(a) * 15, 64), (x + math.cos(a) * 10, math.sin(a) * 10, 74)], (1.8, 1.4, 0.2), 0, 5)
    gate.box((2.4, 1.4, 6), (x, -11, 38), 2)
s.put("land", s.mesh(gate, (coal, iron, ember)), (*at(GATE, 250)[:2], -4), facing(GATE), 1.1)

# --- Camps, watch fires, stakes, a war machine, a ram.
hide = s.look("hide", "4E3028", "8A5A44", 1)
for k, (column, far) in enumerate(((250, 40), (282, 46), (314, 39), (596, 42), (628, 38))):
    camp = tent(3.6, 5)
    for a in (-0.5, 0.5):
        camp.tube([(0, 0, 4.4), (a * 2.4, 0, 6.8)], 0.13, 2, 5)
    t.put(camp, (hide, t.dark if k % 2 else t.red, t.wood), column, far, 0.2, 1.15)
fire = Shape().lathe([(0.9, 0), (1.0, 0.7), (0.5, 2.0), (0.02, 3.2)], 9, look=0)
for k in range(5):
    a = k / 5 * math.tau
    fire.tube([(math.cos(a) * 1.4, math.sin(a) * 1.4, 0), (0, 0, 1.3)], 0.2, 1, 5)
fire = s.mesh(fire, (t.light, t.dark))
for column in (266, 612):
    t.put(fire, None, column, 27, 0, 1.0, 0)
    s.lamp((*at(column, 26)[:2], -3), 900, (1, 0.5, 0.2), 0.6)
stake = Shape()
for k in range(7):
    stake.tube([((k - 3) * 1.3, 0, -0.4), ((k - 3) * 1.5, -0.7, 3 + dice.rand())], (0.28, 0.04), 0, 5)
stake = s.mesh(stake, iron)
for column in (30, 212, 372, 560, 672, 1040):
    t.put(stake, None, column, 25, dice.randn() * 0.2, 1.1)
ram = Shape().tube([(-6, 0, 4), (5, 0, 4)], 0.8, 0, 9).lathe([(1.2, 0), (1.5, 1.0), (0.1, 3.2)], 8, (5, 0, 4), 1, False, 0, math.pi / 2)
for x in (-4, 0, 4):
    ram.tube([(x - 0.6, 0, 0), (x, 0, 7.4), (x + 0.6, 0, 0)], 0.22, 0, 5)
    disc(ram, 1.3, 0.4, (x, -1.6, 1.3), 2, 14)
ram.sheet(np.array([[(x, y, z_) for x in np.linspace(-6, 5, 8)] for y, z_ in ((-2.6, 5.8), (0, 7.8), (2.6, 5.8))]), 3)
t.put(ram, (t.wood, iron, t.dark, hide), 420, 30, 0.12, 1.1, 0)

# --- The marsh: candles that burn under the water, dead trees, reeds.
candle = Shape().ball((0.3, 0.3, 0.6), (0, 0, 0.5), 0, 8)
ghost = s.look("ghost", "7AF0C0", "E8FFF0", 1, glow=4)
for k in range(12):
    t.put(candle, ghost, 700 + k * 17 + dice.randn() * 4, 25 + k * 5 % 23, up=0.1, size=1.2, level=SEA)
dead = []
for k in range(3):
    body, path = trunk(7, 0.55, 80 + k, 0.16, 5)
    boughs(body, path, 3.4, 83 + k, 7, start=0.4, up=0.7)
    dead.append(s.mesh(body, iron))
for k, (column, far) in enumerate(((196, 34), (346, 40), (706, 40), (760, 48), (842, 38), (902, 44), (960, 36), (1000, 48))):
    t.put(dead[k % 3], None, column, far, k, 1.2)

# --- A bridge of rock over a pit, an arch of bones.
ribs = Shape()
for k in range(6):
    x = k * 2.6
    for side in (-1, 1):
        ribs.tube([(x, 0, 0), (x, side * 3, 2.0), (x - 0.3, side * 2.8, 5.0), (x - 0.6, side * 0.6, 7)], (0.4, 0.36, 0.28, 0.1), 0, 6)
ribs.tube([(-3, 0, 0.4), (14, 0, 0.4)], 0.5, 0, 7).ball((1.9, 1.4, 1.3), (-5, 0, 1.2), 0, 10).ball((0.4, 0.3, 0.4), (-5.6, -1.25, 1.6), 1, 7)
t.put(ribs, (s.look("bone", "B8AC98", "E8DCC4", 1), t.dark), 1010, 26, 0.25, 1.0, 0)

thorns = Shape()
for k in range(7):
    a = k * 0.9
    thorns.tube([(k * 0.16 - 0.5, 0, 0), (k * 0.2 - 0.8 + math.cos(a) * 0.4, 0, 0.7), (k * 0.26 - 1.0 + math.cos(a) * 0.8, 0, 1.2)], (0.05, 0.04, 0.01), 0, 5)
thorns = s.mesh(thorns, t.dark)
war = Shape().tube([(-0.2, 0, -0.2), (0.3, 0, 2.3)], 0.06, 0, 6).lathe([(0.15, 0), (0.01, 0.6)], 4, (0.3, 0, 2.3), 1)
war.slab([(0.15, 1.2), (1.5, 1.0), (1.2, 1.5), (1.6, 2.1), (0.3, 2.1)], 0.05, look=2)
skull = Shape().ball((0.42, 0.44, 0.4), (0, 0, 0.5), 0, 12).ball((0.24, 0.26, 0.2), (0, -0.16, 0.18), 0, 8)
for x in (-0.16, 0.16):
    skull.ball((0.11, 0.08, 0.13), (x, -0.4, 0.5), 1, 8)
chain = Shape()
for k in range(9):
    chain.tube([(k * 0.34 + math.cos(a) * 0.24, math.sin(a) * (0.13 if k % 2 else 0.03), 0.16 + 0.5 * abs(math.sin(k * 0.5)) + math.sin(a) * (0.03 if k % 2 else 0.13)) for a in np.linspace(0, math.tau, 9)], 0.05, 0, 5)
splinters = [s.mesh(shards(k, 6, 2.1), (coal, iron)) for k in range(2)]
front(t, (thorns, splinters[0], s.mesh(war, (t.wood, iron, t.red)), thorns, s.mesh(skull, (s.looks["bone"], t.dark)), splinters[1], thorns, s.mesh(chain, iron)), uneven(27, 5), 6, 1.1)
litter(t, (s.mesh(boulder((0.7, 0.5, 0.4), 4), iron), thorns, s.mesh(skull, (s.looks["bone"], t.dark)), splinters[0]), 70, 12)
y, x = grid()
sky = heaven(((-160, "140C18"), (0, "2A1620"), (150, "5A2424"), (250, "A84428"), (300, "E07A34"), (480, "E07A34")), ((TOWER, 90, 70, "FF6A2A", 0.45),))
curl = ringed(x, y, 90, 24, 8, 5)
sky = fade(sky, sky * 0.5, smooth(np.round(curl * 4) / 4, -0.1, 0.8) * smooth(y, 230, 90))
t.finish(sky, color=1.14)
