"""The Iron Hall, the first place of the World of Fitness: a giant of plastic
presses a barbell over his head, and round him stand racks, a bench, bags to
punch, machines and balls, on a floor of rubber tiles under a painted wall."""

from fitness import *

t = Fit("gym", (300, 0.85, 2.3, (1, 0.95, 0.9), 0.1), (2600, "F4789C", "F8A478"), (0.95, 0.8, 0.9), 0.75, seed=101)
s = t.s
s.fill(840, 0.6, 1.3)


def tint(column, far, x, y):
    tile = (np.floor(x / 5) + np.floor(y / 5)).astype(int) % 2
    color = paint(("5A3A9C", "6C48B4"), tile)
    edge = (np.minimum(x % 5, 5 - x % 5) < 0.12) | (np.minimum(y % 5, 5 - y % 5) < 0.12)
    color = np.where(edge[..., None], rgb("48307C"), color)
    # A platform under the giant, a ring for the bags, and a runner of turf.
    spot = at(135, 58)
    d = np.hypot(x - spot[0], y - spot[1])
    color = np.where((d < 27)[..., None], rgb("F4B41C"), color)
    color = np.where((d < 24)[..., None], rgb("2CC0BC"), color)
    color = np.where((np.abs(d - 19) < 0.7)[..., None], rgb("FFFFFF"), color)
    lawn = (far > 21) & (far < 27) & (off(column, 560) < 190)
    color = np.where(lawn[..., None], rgb("7CC83C"), color)
    color = t.flecks(color, x, y, 0.1, 0.9)
    line = lawn & ((np.abs(far - 24) < 0.16) | (off(column % 38, 19) < 0.7))
    color = np.where(line[..., None], rgb("FFFFFF"), color)
    ring = at(868, 46)
    d = np.hypot(x - ring[0], y - ring[1])
    color = np.where((d < 21)[..., None], rgb("F0508C"), color)
    return np.where((np.abs(d - 17) < 0.6)[..., None], rgb("FFFFFF"), color)


t.floor(tint, reach=150)
dice = t.dice
glass = s.look("glass", "7CD0F0", "D0F4FF", 0.05, bump=0, glow=0.35, rough=0.2)
# --- A low wall with a mirror round the hall.
wall = Shape()
for k in range(36):
    a = (k + 0.5) / 36 * math.tau
    wall.box((26.5, 1, 13), (math.sin(a) * 148, math.cos(a) * 148, 0), 0, -a)
    wall.box((26.5, 1.4, 1.5), (math.sin(a) * 147.6, math.cos(a) * 147.6, 13), 1, -a)
s.put("land", s.mesh(wall, (t.navy, t.pink)), (0, 0, -EYE), 0)

# --- Behind it a gallery on posts: windows, pennants, lamps and people.
hall = Shape()
for k in range(24):
    column = k * 45 + 8
    frame = Shape().tube([(0, 0, 0), (0, 0, 34)], 1.0, 0, 9).box((3.6, 3.6, 1.6), look=1).box((3.6, 3.6, 1.6), (0, 0, 32), 1)
    stand_in(hall, frame, column, 118)
    deck = Shape().box((31.5, 9, 1.8), (0, 3, 34), 2).box((31.5, 0.5, 0.6), (0, -1.5, 39.6), 1)
    for j in range(13):
        deck.tube([(-15 + j * 2.5, -1.5, 35.8), (-15 + j * 2.5, -1.5, 39.8)], 0.18, 0, 4)
    for z, high in ((3, 25), (41, 21)):
        # Tall windows with round tops, below and above, framed and barred.
        for grow, y, look in ((1.2, 18.6, 0), (0, 18, 3)):
            r = 9.5 + grow
            arch = [(math.cos(a) * r, high - 9.5 + math.sin(a) * r) for a in np.linspace(0, math.pi, 13)]
            deck.slab([(-r, -grow), (r, -grow), *arch], 0.5, (0, y, z), look)
        deck.box((0.7, 0.5, high), (0, 17.4, z), 0).box((19, 0.5, 0.7), (0, 17.4, z + high - 9.5), 0)
    if k % 2:
        deck.slab([(-4, 0), (0, 3), (4, 0), (4, 13), (-4, 13)], 0.3, (0, -2, 20.6), 4 + k // 2 % 4)
        deck.slab([(-2, 0), (0, 3.4), (2, 0)], 0.2, (0, -2.3, 26.5), 0)
    stand_in(hall, deck, column + 22.5, 118)
t.scenery(hall, (t.white, t.yellow, t.violet, glass, t.pink, t.teal, t.orange, t.blue))
people = Shape()
spots = [(column + dice.randn() * 3, 118, 35.8) for column in range(6, 1080, 17) if dice.rand() < 0.7]
spots += [(column + dice.randn() * 5, 92 + dice.rand() * 14, 0) for column in range(226, 1060, 26) if off(column, 640) > 50]
small_people(people, spots, dice, (0, 1), (2, 3, 4, 5, 6, 7), 7.5)
t.scenery(people, (t.skin, t.brown, t.pink, t.teal, t.yellow, t.blue, t.white, t.navy))
for k, column in enumerate((28, 372, 480, 812, 928)):
    t.gear(potted(k, 9 + k % 3), ((t.orange, t.teal, t.yellow)[k % 3], t.white, t.green, t.lime), column, 60, 0, 1.7)
# A bicycle that goes nowhere, and one who rides it; a ladder on the wall.
bike = Shape().box((11, 3, 0.7), look=0)
disc(bike, 3.1, 0.9, (3.4, 0, 4.2), 1, 24)
disc(bike, 2.1, 1.1, (3.4, 0, 4.2), 2, 20)
bike.tube([(3.4, 0, 4.2), (4.6, 0, 10), (3.2, 0, 11.4)], 0.5, 0, 8).tube([(4.4, 0, 9), (-2.6, 0, 3.8), (-3.2, 0, 8.6)], 0.5, 0, 8).tube([(-2.6, 0, 3.8), (-2.6, 0, 0.5)], 0.5, 0, 8)
bike.ball((1.7, 1.1, 0.5), (-3.3, 0, 8.9), 3, 12).tube([(3.2, -1.6, 11.4), (3.2, 1.6, 11.4)], 0.3, 3, 6)
bike.box((2.2, 0.3, 1.6), (4.3, 0, 11.6), 2)
SIT = dict(hip=(-1.6, 0, 4.9), neck=(0.1, 0, 7.0), head=(0.5, 0, 7.8), lelbow=(0.9, 0.3, 5.9), lhand=(2.0, 0.6, 6.0), relbow=(0.9, -0.5, 5.8), rhand=(2.0, -0.7, 6.0), lknee=(0.2, 0.2, 4.4), lfoot=(-0.2, 0.2, 2.4), rknee=(0.4, -0.3, 3.6), rfoot=(0.0, -0.3, 1.2))
t.gear(bike, (t.white, t.pink, t.navy, t.black), 632, 42, 0, 1.35, 0, 0)
t.man(SIT, 14, t.skin, t.lime, t.pink, t.white, 632, 42, size=1.35, up=0)

# --- The giant.
t.man(LIFT, 40, t.skin, t.pink, t.yellow, t.white, 135, 58, t.black, size=1.15, up=0.8)
t.gear(barbell(50, (9.0, 9.0, 6.6), 0.9), (t.steel, t.red, t.blue, t.yellow), 135, 58, 0.16, 1.15, 45.4, y=-1)
t.put(Shape().lathe([(13, 0), (13, 1)], 40, look=0, smooth=False), t.white, 135, 58, 0, 1, -0.2)

# --- A rack of dumbbells, small to large.
rack = Shape()
for z in (1.6, 4.8, 8.0):
    rack.box((25, 2.6, 0.4), (0, z * 0.2, z), 0)
for x in (-12.2, 12.2):
    rack.tube([(x, -1.2, 0), (x, 2.2, 11)], 0.45, 0, 8)
t.gear(rack, t.white, 296, 40, 0, 1.3)
for j, z in enumerate((2.0, 5.2, 8.4)):
    for k in range(5):
        size = 1.0 - j * 0.1 + k * 0.04
        t.gear(dumbbell(size, 2.4), (t.steel, (t.teal, t.orange, t.pink)[j]), 296, 40, 0.3, 1.3, z, -9.6 + k * 4.8, -z * 0.2 + 0.2)

# --- Kettlebells, a bench with a bar on it, a tower of plates.
for column, far, size, look in ((392, 30, 2.1, t.orange), (424, 31, 2.7, t.lime), (466, 33, 3.5, t.pink)):
    t.gear(kettlebell(), (look, t.white, t.steel), column, far, 0.2, size)
bench = Shape().box((3.0, 11, 1.0), (0, 0, 3.2), 0).box((1.2, 1.2, 3.2), (0, -3.6, 0), 1).box((4, 1.2, 3.2), (0, 3.6, 0), 1)
for x in (-4.0, 4.0):
    bench.box((0.8, 0.8, 8.6), (x, 3.4, 0), 1).box((0.8, 4, 0.6), (x, 3.4, 0), 1).box((0.5, 1.4, 0.9), (x, 2.8, 8.4), 1)
t.gear(bench, (t.red, t.white), 546, 46, 0.55, 1.75)
t.gear(barbell(17, (2.9, 2.3)), (t.steel, t.blue, t.yellow), 546, 46, 0.55, 1.75, 9.4, -1.4, -2.4)

# --- Two who work out, one with dumbbells and one who jumps.
t.man(CURL, 15, t.brown, t.teal, t.white, t.orange, 698, 40, t.black, turn=0.15, size=1.5)
t.gear(dumbbell(1.0, 2.6), (t.steel, t.yellow), 698, 40, 0.15, 1.5, 11.8, -3.9, 1.2)
t.gear(dumbbell(1.0, 2.6), (t.steel, t.yellow), 698, 40, 0.15, 1.5, 5.2, 3.9, 0.8)
t.man(STAR, 15, t.skin, t.violet, t.lime, t.white, 762, 42, t.orange, size=1.45, up=1.6)

# --- Bags to punch under a frame.
frame = Shape()
for x in (-11, 11):
    frame.tube([(x, 0, 0), (x, 0, 19)], 0.6, 0, 8).tube([(x, -4, 0.3), (x, 4, 0.3)], 0.6, 0, 8)
frame.tube([(-12, 0, 19), (12, 0, 19)], 0.6, 0, 8)
for x, c in ((-6.4, 1), (0, 2), (6.4, 3)):
    frame.tube([(x, 0, 19), (x, 0, 15.6)], 0.16, 0, 5)
    frame.lathe([(1.2, 0), (2.1, 0.5), (2.1, 9.4), (1.2, 10)], 18, (x, 0, 5.4), c).lathe([(2.16, 0), (2.16, 1.2)], 18, (x, 0, 9.6), 4, False)
t.gear(frame, (t.white, t.red, t.blue, t.yellow, t.white), 868, 46, 0, 1.3)

# --- A machine with a stack of weights, balls, a bottle.
machine = Shape()
for x in (-3.2, 3.2):
    machine.box((0.9, 0.9, 19), (x, 0, 0), 0)
machine.box((8, 1.4, 1.3), (0, 0, 19), 0).box((8, 7, 0.7), (0, -1, 0), 0)
for k in range(8):
    machine.box((5, 1.8, 0.95), (0, 0, 1 + k * 1.05 + (k > 4) * 4), 1 if k % 2 else 2)
machine.tube([(0, 0, 9), (0, 0, 19)], 0.14, 3, 5).tube([(0, -3.4, 19.6), (0, -3.4, 13.5)], 0.12, 3, 5)
machine.tube([(0, 0, 19.8), (0, -3.4, 19.8)], 0.5, 0, 7).tube([(-4.4, -3.4, 12.6), (-3, -3.4, 13.5), (3, -3.4, 13.5), (4.4, -3.4, 12.6)], 0.3, 3, 7)
machine.box((3.6, 3.2, 0.9), (0, -4.4, 4.2), 1).box((1, 1, 4.2), (0, -4.4, 0), 0)
t.gear(machine, (t.white, t.orange, t.navy, t.steel), 966, 44, -0.25, 1.35)
t.gear(balloon_ball(5.4), (t.teal, t.white), 1031, 40, 0.3, 1.25)
t.gear(bottle(), (t.blue, t.white, t.yellow), 1076, 30, 0, 1.7)

y, x = grid()
sky = heaven(((-160, "F8B060"), (40, "FF8C74"), (300, "F0608C"), (480, "F0608C")))
sky = np.round(sky / 9) * 9
sky = stripes(sky, ("FFE06C", "FFFFFF", "24B8B8", "2C50B8", "7038B0"), 96, 15, 62, (1, 2, 3), 0.4)
sky = confetti(sky, (
    ("ring", 62, -86, 22, "FFFFFF", 0), ("triangle", 300, -70, 26, "24B8B8", 0.4), ("zigzag", 196, -28, 20, "FFE06C", 0.2),
    ("dots", 404, 214, 24, "FFE06C", 0.3), ("half", 470, -30, 30, "7038B0", -0.5), ("cross", 590, -104, 20, "FFFFFF", 0.4),
    ("wave", 640, 12, 20, "2C50B8", 0.1), ("disc", 756, -66, 26, "FFE06C", 0), ("bars", 905, -22, 28, "FFFFFF", 0.6),
    ("triangle", 1000, -108, 22, "F0328C", 2.6), ("zigzag", 1020, 198, 18, "FFFFFF", -0.2), ("ring", 760, 204, 14, "FFE06C", 0),
))
t.show(sky, [
    (52, 5.6, dumbbell(0.55, 1.9), (t.steel, t.pink), 0.3, 0.7),
    (418, 5.6, balloon_ball(0.7), (t.lime, t.white), 0.2, 0.8),
    (700, 5.6, kettlebell(), (t.orange, t.white, t.steel), 0.4, 0.42),
    (930, 5.6, bottle(), (t.teal, t.white, t.red), 0, 0.26),
])
