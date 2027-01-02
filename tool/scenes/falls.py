"""The Valley of Falls of the Long Road: a house of the elves among cliffs,
with bridges over the water, a ring of chairs, a forge and a white ship."""

from tales import *

t = Tale("falls", (300, 0.5, 3.8, (1, 0.82, 0.58), 0.03), (900, "F4DCB4", "C0CCD8"), (0.48, 0.52, 0.66), 0.8, seed=73, big=1.25, style=wash(4, 0.16))
s, dice = t.s, t.dice
s.fill(690, 0.6, 1.0)
FALLS = ((60, 1.0), (226, 1.4), (352, 0.9), (640, 1.5), (930, 1.0))


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.7 + rough(x / 20, y / 20, 3, 4) * 1.1 * smooth(far, 5, 22)
    river = smooth(np.abs(far - 25 - 2.5 * np.sin(column / ROUND * math.tau * 4)), 5.5, 3.5)
    z = z * (1 - river) + (-EYE - 2) * river
    wall = smooth(far, 74, 104)
    crag = ridged(x / 60, y / 60, 6, 5) * 26 + rough(x / 160, y / 160, 9, 3) * 34
    gap = 1 - 0.75 * smooth(off(column, 500), 70, 40)
    return z + smooth(far, 34, 74) * 9 + wall * (74 + crag) * gap + smooth(far, 104, 260) * 30


def tint(x, y, z, slope):
    color = fields(x, y, 10, 9, "4E8A3A", "A8BC50")
    rock = fields(x, y, 14, 12, "6A6A74", "B0A498")
    color = fade(color, rock, smooth(slope, 0.2, 0.36))
    return fade(color, rgb("CABF98"), smooth(z, -EYE + 0.7, -EYE - 0.1))


t.land(ground, tint, 420)
t.water("3A8AA0", "8ACCD0", 200)
silver = s.look("silver", "C8CCD8", "FFFFFF", 0.4, bump=0.2)
roof = s.look("roof", "4E7A8C", "88B0B8", 0.8)
foam = s.look("foam", "FFFFFF", glow=0.5)
fall_look = s.look("fall", "A8DCEC", "F0FCFF", 1.2, stretch=(3, 3, 0.4), glow=0.35)

# --- The falls, each from the rim of the cliff to the river.
for column, wide in FALLS:
    fars = np.arange(130, 41, -2.0)
    line = np.array([float(ground(*(np.array(v) for v in at(column, far)[:2]))) for far in fars])
    first = int(np.argmax(line > line.max() - 6))
    fars, line = fars[first:], line[first:]
    fall = Shape()
    count, drop = int(15 * wide), np.linspace(0, 1, len(fars))
    for j in range(count):
        side = (j + 0.5) / count * 2 - 1
        x = side * 5.2 * wide * (0.72 + 0.36 * drop) + np.sin(drop * 9 + j * 2.1) * 0.14
        path = np.stack([x, fars - 60 - 1.5 - 1.2 * (1 - side**2), line + 1.3], 1)
        start = int(dice.rand() * 3) if abs(side) < 0.8 else int(dice.rand() * len(fars) * 0.4)
        fall.tube(path[start:], 0.34 + dice.rand() * 0.3, (0, 2, 0, 1, 2)[j % 5], 5)
    base = int(np.argmin(np.abs(fars - 72)))
    for j in range(26):
        fall.ball((1.5, 1.2, 0.9), ((dice.rand() - 0.5) * 11.5 * wide, fars[base] - 62 - dice.rand() * 3, line[base] + 1.4), 1, 7)
    s.put("land", s.mesh(fall, (fall_look, foam, s.look("stream", "6CB4D4", "A4D8E8", 1.2, stretch=(3, 3, 0.4), glow=0.2))), at(column, 60), facing(column))


def hall(posts=5, high=6, wide=11):
    """An open hall with pointed arches. Looks: silver, roof, gold, light, wood."""
    h = Shape().box((wide + 2, 8, 0.6), look=0).box((wide + 1, 7, 0.4), (0, 0, 0.6), 0)
    for y in (-3, 3):
        for k in range(posts):
            x = -wide / 2 + k * wide / (posts - 1)
            h.lathe([(0.34, 0), (0.22, high * 0.7), (0.42, high)], 9, (x, y, 1), 0)
            if k < posts - 1:
                gap = wide / (posts - 1)
                h.tube([(x, y, 1 + high * 0.68), (x + gap * 0.18, y, high * 0.92), (x + gap / 2, y, 1 + high), (x + gap * 0.82, y, high * 0.92), (x + gap, y, 1 + high * 0.68)], 0.17, 0, 6)
    h.box((wide * 0.6, 0.4, high * 0.8), (0, 2.6, 1), 3)
    h.box((wide + 1.6, 8, 0.5), (0, 0, 1 + high), 0)
    n = 12
    sheet = np.array([[(-wide / 2 - 1.4 + (wide + 2.8) * k / n, y, 1.5 + high + q * (1 + 0.5 * abs(k / n * 2 - 1) ** 3)) for k in range(n + 1)] for y, q in ((-4.8, 0), (-2.2, 1.4), (0, 4.4), (2.2, 1.4), (4.8, 0))])
    h.sheet(sheet, 1)
    for x in (-wide / 2 - 1.3, wide / 2 + 1.3):
        h.lathe([(0.2, 0), (0.02, 2.2)], 6, (x, 0, high + 7.6), 2)
    return h


looks = (silver, roof, t.gold, t.light, t.wood)
spire = Shape().lathe([(2.7, 0), (2.2, 12), (2.9, 12.4), (2.9, 13)], 14, look=0, smooth=False)
for k in range(8):
    a = k / 8 * math.tau
    spire.lathe([(0.2, 0), (0.2, 3)], 6, (math.cos(a) * 2.3, math.sin(a) * 2.3, 13), 0)
spire.lathe([(1.2, 0), (1.2, 3)], 10, (0, 0, 13), 3, False).lathe([(3.2, 0), (2.0, 1.6), (0.7, 4.2), (0.05, 8)], 14, (0, 0, 16), 1)
for z in (4, 8):
    spire.box((0.9, 0.4, 1.8), (0, -2.5, z), 3)
t.put(hall(6, 6.5, 14), looks, 128, 45, 0.0, 1.25)
t.put(spire, looks, 162, 52, 0, 1.25)
t.put(spire, looks, 92, 56, 0, 1.05)
t.put(hall(4, 5, 8), looks, 196, 42, 0.35, 1.0)
t.put(hall(5, 6, 11), looks, 590, 50, -0.2, 1.1)
t.put(spire, looks, 690, 50, 0, 1.15)
t.put(arched_bridge(1, 13, 3.2), silver, 268, 25, 0.0, 0.9, 0.2, level=-EYE)
t.put(arched_bridge(1, 13, 3.2), silver, 760, 25, 0.0, 0.9, 0.2, level=-EYE)

# --- The ring of chairs where it was decided; the statue that holds a broken sword.
ring = Shape().lathe([(7, 0), (7, 0.5)], 30, look=1, smooth=False)
for k in range(9):
    a = math.pi * (0.02 + k / 8 * 0.96)
    x, y = math.cos(a) * 5.8, math.sin(a) * 5.8
    ring.box((1.1, 1.0, 0.9), (x, y, 0.5), 0, a - math.pi / 2).box((1.1, 0.2, 2.6), (x * 1.08, y * 1.08, 0.5), 0, a - math.pi / 2)
ring.lathe([(0.8, 0), (0.5, 0.5), (0.9, 1.4)], 10, (0, 0, 0.5), 1).ball(0.2, (0, -0.3, 2.05), 2, 8)
t.put(ring, (t.wood, silver, t.gold), 430, 34, 0, 1.1, 0)
lady = person(5.2, 0, 0, 0.2)
lady.box((4.4, 0.4, 0.3), (0.2, -1.3, 2.9), 0)
t.put(Shape().box((2.6, 2.6, 1.8)), silver, 850, 32)
t.put(lady, silver, 850, 32, 0, 1.0, 1.6)
wings = Shape()
for side in (-1, 1):
    wings.slab([(side * 0.4, 0), (side * 4.4, 3.4), (side * 5.2, 6.0), (side * 3.4, 5.2), (side * 2.4, 5.6), (side * 1.6, 4.2), (side * 0.4, 3.6)], 0.2, look=0)
t.put(wings, silver, 510, 34, 0, 0.8, 1)
trees = [t.tree(c, 7.5, 0.7, 4.2, 30 + k, bark=silver) for k, c in enumerate((("B87A1E", "E8B83A", "FFE88A"), ("4E8A2E", "8CB83E", "D8E070"), ("A8481E", "E07A2C", "FFC06A")))]
t.plant(trees, ((14, 40, 1.2), (300, 42, 1.2), (330, 36, 1.0), (392, 46, 1.2), (470, 44, 1.1), (545, 38, 1.0), (650, 36, 1.0), (725, 42, 1.2), (800, 40, 1.2), (895, 44, 1.2), (975, 36, 1.0), (1040, 46, 1.2)))
deer = Shape().join(horse(), size=0.75)
for y in (-0.15, 0.15):
    deer.tube([(1.2, y, 2.5), (1.0, y * 4, 3.3), (1.4, y * 5, 4.0)], (0.09, 0.07, 0.03), 0, 5).tube([(1.05, y * 3, 3.0), (1.6, y * 4, 3.4)], 0.06, 0, 4)
for column in (1000, 352):
    t.put(deer, (t.cream, t.cream, t.cream, t.wood), column, 19.5, 0.3 if column > 500 else math.pi, 1.0, 0)
s.put("land", s.mesh(swan_boat(), t.white), (*at(660, 25)[:2], SEA), facing(660), 1.1)

t.meadow(("5E9A4A", "98BC5A", "4E8A5A"), (), 0.4, 700)
irises = [s.mesh(iris(k, 5, 1.9), (s.look("blade", "3E7A4A", "78B05E", 1), s.look(f"iris{k}", a, b, 1, glow=0.25), t.gold)) for k, (a, b) in enumerate((("6A5AD0", "A8A0FF"), ("E8E0FF", "FFFFFF"), ("D05A9A", "FFA0C8")))]
rail = s.mesh(balusters(7), silver)
front(t, (irises[0], irises[1], rail, irises[0], irises[2]), uneven(22, 3), 4)
litter(t, (tuft(t, ("4E8A3A", "A8BC50"), 0.8, 2), s.mesh(boulder((0.6, 0.5, 0.35), 4), t.stone), s.mesh(Shape().ball((0.22, 0.14, 0.04), (0, 0, 0.1), 0, 6).ball((0.2, 0.13, 0.04), (0.6, 0.2, 0.1), 0, 6, 1).ball((0.2, 0.13, 0.04), (-0.4, 0.5, 0.1), 0, 6, 2), s.look("fallen", "E07A2C", "FFC06A"))), 90, 8, 9, 19)
t.clouds("FFF0DC", ((40, 40, 130, 0.45), (300, 70, 140, 0.5), (520, 130, 150, 0.5), (760, 30, 130, 0.5), (990, 60, 120, 0.4), (180, -80, 140, 0.5), (640, -80, 140, 0.5)), 35)
t.finish(heaven(((-160, "4A78B8"), (0, "7CA8D4"), (180, "D8D4D0"), (290, "FFE0AC"), (480, "FFE0AC")), ((300, 160, 120, "FFF0C0", 0.5),)), ("sky", "land", "near"))
