"""The Golden Wood of the Long Road: silver trunks under leaves of gold, a town
of lamps up in the trees, stairs that wind, a basin to look into, white boats."""

from tales import *

t = Tale("goldwood", (310, 0.6, 3.6, (1, 0.86, 0.6), 0.04), (330, "F0D898", "F8E8B8"), (0.56, 0.52, 0.46), 0.85, seed=75, big=1.2, style=glass(15, "3A2208", 6))
s, dice = t.s, t.dice


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.8 + rough(x / 20, y / 20, 3, 4) * 1.1 * smooth(far, 5, 22) + smooth(far, 40, 160) * 9
    bank = np.hypot(off(column, 640) / 100, (far - 35) / 15) + rough(x / 9, y / 9, 8, 3) * 0.16
    river = smooth(bank, 1.08, 0.92)
    return z * (1 - river) + (-EYE - 2) * river


def tint(x, y, z, slope):
    color = fields(x, y, 7, 9, "8AA03A", "D8C850")
    color = fade(color, rgb("F0BC3C"), smooth(rough(x / 4, y / 4, 12), 0.1, 0.5) * 0.8)
    return fade(color, rgb("D8CCA0"), smooth(z, -EYE + 0.7, -EYE - 0.1))


t.land(ground, tint, 300)
t.water("1E7C9C", "4EB4C0", 240)
silver = s.look("silver", "A8A8AC", "ECECE8", 0.7, stretch=(2, 2, 0.5), bump=0.7)
pearl = s.look("pearl", "D8D4C8", "FFFFFF", 0.4)
lamp = s.look("lamp", "BCE8FF", "F4FFFF", 1, glow=3)
gold = (("B8741A", "F0B830", "FFEE90"), ("C88A1E", "F8CC48", "FFF4A8"))
trees = [t.tree(c, 24, 1.9, 9, 50 + k, 3.0, 9000, silver, 0.62) for k, c in enumerate(gold)]
young = [t.tree(c, 8, 0.7, 4.4, 60 + k, 1.5, 5000, silver) for k, c in enumerate(gold)]

# --- The town in the trees: floors round the trunks, lamps, winding stairs.
def flet(z, r=5.2):
    f = Shape().lathe([(r, 0), (r + 0.3, 0.5)], 24, (0, 0, z), 0, False)
    for k in range(12):
        a = k / 12 * math.tau
        f.lathe([(0.12, 0), (0.12, 1.4)], 5, (math.cos(a) * r, math.sin(a) * r, z + 0.5), 0)
    f.tube([(math.cos(a) * r, math.sin(a) * r, z + 1.9) for a in np.linspace(0, math.tau, 25)], 0.14, 1, 5)
    for k in range(8):
        a = k / 8 * math.tau
        f.lathe([(0.16, 0), (0.12, 3.6)], 6, (math.cos(a) * r * 0.62, math.sin(a) * r * 0.62, z + 0.5), 0)
    f.lathe([(r * 0.86, 0), (r * 0.5, 1.2), (0.6, 3.2)], 20, (0, 0, z + 4), 1)
    f.lathe([(r * 0.5, 0), (r * 0.5, 2.6)], 12, (0, 0, z + 0.7), 2, False)
    return f


for column, far, floors, size in ((128, 46, (9.5, 17.5), 1.25), (70, 58, (12,), 1.2), (198, 60, (11, 19), 1.2), (420, 50, (12,), 1.15), (900, 54, (10, 18), 1.2)):
    for part in trees[floors[0] > 11]:
        t.put(part, None, column, far, column, size)
    for z in floors:
        t.put(flet(z, 5.6 - (z > 15) * 1.2), (pearl, t.gold, lamp), column, far, 0, size)
    steps = Shape()
    n = int(floors[0] * 2.4)
    for k in range(n):
        a = -math.pi / 2 + k * 0.32
        steps.box((2.2, 0.9, 0.3), (math.cos(a) * 3.2, math.sin(a) * 3.2, k * floors[0] / n), 0, a)
    t.put(steps, pearl, column, far, 0, size)
for k, (column, far, size) in enumerate(((24, 80, 1.3), (262, 76, 1.3), (310, 58, 1.2), (365, 82, 1.3), (478, 78, 1.3), (530, 92, 1.4), (590, 100, 1.4), (700, 96, 1.4), (760, 78, 1.3), (815, 62, 1.2), (850, 92, 1.4), (965, 84, 1.3), (1020, 60, 1.2), (160, 100, 1.4), (420, 110, 1.4), (650, 112, 1.4), (930, 108, 1.4))):
    for part in trees[k % 2]:
        t.put(part, None, column, far, k * 1.9, size)
t.plant(young, ((286, 34, 1.0), (520, 32, 1.0), (745, 34, 1.1), (985, 32, 1.0)))

# --- The basin one looks into, and the stair that goes down to it.
basin = Shape().lathe([(1.0, 0), (0.45, 0.5), (0.4, 1.9), (0.9, 2.3), (1.9, 2.9), (1.9, 3.1)], 18, look=0).lathe([(1.7, 0), (1.7, 0.06)], 18, (0, 0, 3.1), 1)
t.put(basin, (pearl, lamp), 356, 24, 0, 1.1, 0)
lady = person(5, 0, 1)
lady.ball((0.5, 0.4, 0.9), (0, 0.25, 4.2), 2, 9)
t.put(lady, (t.white, s.look("skin", "E8C0A0", "FFE0C8", 1), t.gold), 374, 25, -0.3, 1.0, 0)
post = Shape().tube([(0, 0, 0), (0, 0, 4), (0.4, 0, 4.8), (1.1, 0, 4.7)], (0.14, 0.12, 0.1, 0.08), 0, 6).ball((0.38, 0.38, 0.5), (1.1, 0, 4.1), 1, 9)
post = s.mesh(post, (pearl, lamp))
for column in (100, 168, 330, 460, 850, 935, 1040):
    t.put(post, None, column, 27, 0, 1.2, 0)

# --- The river, a landing and two boats, one like a swan.
landing = Shape().box((12, 3, 0.4), (0, 0, 1.4), 0)
for x in (-5, 0, 5):
    landing.lathe([(0.25, 0), (0.25, 3.6)], 7, (x, -1.4, -1), 0).ball(0.35, (x, -1.4, 2.8), 1, 7)
s.put("land", s.mesh(landing, (pearl, lamp)), (*at(578, 34)[:2], SEA), facing(578, 0.1))
swan = Shape().join(swan_boat(False), size=1.6)
swan.tube([(5.8, 0, 2.4), (7.4, 0, 3.8), (7.0, 0, 6.2), (6.2, 0, 7.6), (6.9, 0, 8.6), (8.0, 0, 8.1)], (0.8, 0.65, 0.45, 0.4, 0.5, 0.2), 0, 9).ball((0.7, 0.2, 0.2), (8.6, 0, 7.9), 1, 7)
for side in (-1, 1):
    swan.slab([(3, 1.4), (-4.6, 4.8), (-5.8, 3.0), (-4.4, 1.2)], 0.3, (0, side * 1.1, 0), 0)
s.put("land", s.mesh(swan, (s.look("swan", "F0F0F8", "FFFFFF", 0.4, glow=0.45), t.gold)), (*at(648, 32)[:2], SEA), facing(648, 0.1), 1.05)
for column, far, turn in ((716, 38, 0.2),):
    s.put("land", s.mesh(swan_boat(), silver), (*at(column, far)[:2], SEA), facing(column, turn), 0.95)

drift = Shape()
for k in range(130):
    a, r = dice.rand() * math.tau, dice.rand() ** 0.6
    drift.ball((0.17, 0.11, 0.03), (math.cos(a) * r * 2.2, math.sin(a) * r * 0.5, 0.35 * (1 - r * r) + dice.rand() * 0.08), k % 3, 5, dice.rand() * 6, dice.randn() * 0.5)
drift = s.mesh(drift, (s.look("leaf1", "E8A020", "FFD040"), s.look("leaf2", "C8741A", "E89A30"), s.look("leaf3", "FFE070", "FFF4B0")))
stars_ = s.mesh(iris(3, 7, 1.0), (s.look("blade", "6A7A3A", "A0A850", 1), s.look("starflower", "FFFFFF", glow=0.5), t.gold))
front(t, (drift, stars_, drift, s.mesh(fern(4, 9, 1.8), (s.look('gilt', 'A87A1E', 'E0B040', 1), s.look('gilt2', 'C89A30', 'F4D060', 1))), drift, stars_, drift, stars_), uneven(27, 5), 6, 1.0)
litter(t, (drift, tuft(t, ("B89A30", "E8D060"), 0.7, 2), stars_), 60, 9, 9, 22, 0.8)
sky = heaven(((-160, "E8A83C"), (0, "F0C864"), (160, "F8E4A8"), (290, "FFF4D4"), (480, "FFF4D4")), ((310, 100, 150, "FFFFE8", 0.5),))
y, x = grid()
crowns = ringed(x, y, 34, 22, 5, 4) * 0.45 + (20 - y) / 90
sky = fade(sky, bgr("D08A20") * (1 + 0.16 * np.round(ringed(x, y, 14, 12, 6, 4)))[..., None], smooth(crowns, 0.75, 0.8) * 0.9)
t.finish(sky, ("sky", "land", "near"))
