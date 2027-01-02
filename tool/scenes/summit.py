"""The Champions' Wall, the last place of the World of Fitness: towers to climb
with holds in every colour, climbers on ropes, and the cup on its steps, with
confetti in a yellow sky."""

from fitness import *

t = Fit("summit", (330, 0.7, 2.5, (1, 0.97, 0.88), 0.08), (2600, "FFD88C", "FFC858"), (1.0, 0.92, 0.8), 0.85, seed=105)
s, dice = t.s, t.dice
s.fill(880, 0.6, 1.2)


def tint(column, far, x, y):
    # Crash mats in rings, each turned a little against the next.
    row = np.searchsorted((7, 11, 16, 24, 36, 54, 82, 120), far)
    part = (column + row * 17) / ROUND * 24
    color = paint(("1CA8A4", "30C4B8", "1890A0"), (np.floor(part).astype(int) + row) % 3)
    seam = np.minimum(part % 1, 1 - part % 1) * far * math.tau / 24 < 0.12
    for r in (7, 11, 16, 24, 36, 54, 82, 120):
        seam = seam | (np.abs(far - r) < 0.008 * r + 0.03)
    color = np.where(seam[..., None], rgb("0C6478"), color)
    color = t.flecks(color, x, y, 0.14, 0.9)
    spot = at(135, 54)
    d = np.hypot(x - spot[0], y - spot[1])
    color = np.where((d < 27)[..., None], rgb("F0407C"), color)
    return np.where((np.abs(d - 24.5) < 0.7)[..., None], rgb("FFFFFF"), color)


t.floor(tint, reach=170)


# --- Peaks of flat facets behind, firs, tents and the crowd.
rock = [s.look(f"peak{k}", a, b, 0.06, bump=0.3) for k, (a, b) in enumerate((("B070D8", "D098EC"), ("8C50BC", "A868D4"), ("F0A0C8", "FFC4DC"), ("FFF4FF", "FFFFFF")))]


def peak(wide, high, seed):
    """A mountain folded out of paper."""
    rng, p = np.random.RandomState(seed), Shape()
    n, rings = 11, 5
    grid_ = []
    for j in range(rings + 1):
        q = j / rings
        r = wide / 2 * (1 - q) ** 0.85
        grid_.append([(math.cos(i / n * math.tau + j * 0.28) * r * (0.78 + rng.rand() * 0.4), math.sin(i / n * math.tau + j * 0.28) * r * 0.6, high * q * (1 + (0 < j < rings) * rng.randn() * 0.05)) for i in range(n)])
    for j in range(rings):
        for i in range(n):
            k = (i + 1) % n
            a, b, c, d = grid_[j][i], grid_[j][k], grid_[j + 1][k], grid_[j + 1][i]
            snow = j >= rings - 2 and (i + j) % 5 != 0
            p.add([a, b, d], [(0, 1, 2)], 3 if snow and j == rings - 1 else (i + j) % 3).add([b, c, d], [(0, 1, 2)], 3 if snow else (i * 2 + j) % 3)
    return p


range_ = Shape()
for k, (column, wide, high) in enumerate(((20, 170, 74), (118, 150, 52), (226, 190, 108), (330, 150, 66), (412, 190, 96), (540, 210, 124), (640, 150, 64), (736, 200, 112), (842, 180, 82), (930, 160, 60), (1016, 190, 100))):
    stand_in(range_, peak(wide, high, 40 + k), column, 300 + k % 3 * 20, 0)
t.scenery(range_, rock)
firs = Shape()
for k in range(58):
    column, far = k * 18.6 + dice.randn() * 5, 118 + dice.rand() * 30
    high = 15 + dice.rand() * 13
    tree = Shape().lathe([(0.8, 0), (0.8, 3)], 6, look=0)
    for j in range(4):
        r = high * 0.27 * (1 - j * 0.2)
        tree.lathe([(r, 0), (r * 0.25, high * 0.34)], 7, (0, 0, 2.5 + j * high * 0.2), 1 + (j + k) % 2, False, j * 0.5)
    stand_in(firs, tree, column, far)
t.scenery(firs, (t.brown, s.look("fir a", "148C78", "2CB48C", 0.5, bump=0.3), s.look("fir b", "0E7468", "1E9C80", 0.5, bump=0.3)))
people = Shape()
spots = [(c + dice.randn() * 4, 84 + dice.rand() * 16, 0) for c in range(0, 1080, 11) if dice.rand() < 0.85]
spots += [(c + dice.randn() * 3, 70 + dice.rand() * 5, 0) for c in (*range(30, 90, 9), *range(190, 262, 9), *range(700, 800, 10))]
small_people(people, spots, dice, (0, 1), (2, 3, 4, 5, 6, 7), 6.5)
t.scenery(people, (t.skin, t.brown, t.pink, t.violet, t.yellow, t.blue, t.white, t.orange))
for column, far, a, b in ((236, 76, t.orange, t.white), (404, 80, t.blue, t.yellow), (560, 82, t.violet, t.white), (716, 78, t.pink, t.white), (806, 84, t.lime, t.white), (1046, 80, t.yellow, t.pink)):
    t.gear(tent(6.4, 9.4), (a, b, t.gold), column, far, 0.2, 1.35)
pennants = Shape()
for k in range(14):
    a, b = at(k * 77 + 10, 78, 26), at(k * 77 + 87, 78, 26)
    pennants.tube([at(k * 77 + 10, 78, -EYE), a], 0.45, 0, 6)
    for j in range(12):
        q = (j + 0.5) / 12
        p = a + (b - a) * q - (0, 0, 5 * 4 * q * (1 - q) * 0.5)
        pennants.slab([(-1.3, 0), (0, -3.2), (1.3, 0)], 0.15, p, 1 + (j + k) % 5, facing(k * 77 + 48))
t.scenery(pennants, (t.white, t.pink, t.teal, t.violet, t.white, t.blue))


def crag(wide, high, seed, lean=0.0, ropes=1):
    """A wall of flat facets with holds on it. Looks: two tones of panel, rim,
    rope, then six colours of holds."""
    rng, c = np.random.RandomState(seed), Shape()
    n, m = max(3, int(wide / 7)), max(4, int(high / 8))
    u, v = np.meshgrid(np.linspace(-0.5, 0.5, n + 1), np.linspace(0, 1, m + 1))
    out = rng.rand(m + 1, n + 1) * 4.2 + lean * v * high
    out[:, [0, -1]] *= 0.5
    front = np.dstack([u * wide * (1 - 0.14 * v) + rng.randn(m + 1, n + 1) * 0.5 * (np.abs(u) < 0.49), -out, v * high])
    for j in range(m):
        for i in range(n):
            a, b, d, e = front[j, i], front[j, i + 1], front[j + 1, i + 1], front[j + 1, i]
            if (i + j) % 2:
                c.add([a, b, d], [(0, 1, 2)], (i + j // 2) % 3 == 0).add([a, d, e], [(0, 1, 2)], 0)
            else:
                c.add([a, b, e], [(0, 1, 2)], 0).add([b, d, e], [(0, 1, 2)], (i + j // 2) % 3 == 0)
    c.slab([(-wide / 2, 0), (wide / 2, 0), (wide * 0.43, high), (-wide * 0.43, high)], 7, (0, 3.6, 0), 2)
    c.box((wide * 0.9, 9, 1.5), (0, 2, high), 2)

    def spot(a, b):
        i, j = np.clip((a + 0.5) * n, 0, n - 0.01), np.clip(b * m, 0, m - 0.01)
        k, l = int(i), int(j)
        f, g = i - k, j - l
        return (front[l, k] * (1 - f) + front[l, k + 1] * f) * (1 - g) + (front[l + 1, k] * (1 - f) + front[l + 1, k + 1] * f) * g

    for j in range(int(high / 5)):
        for i in range(max(2, int(wide / 8))):
            p = spot((i + 0.25 + rng.rand() * 0.5) / max(2, int(wide / 8)) - 0.5, (j + 0.3 + rng.rand() * 0.4) / int(high / 5))
            r = 0.75 + rng.rand() * 0.55
            c.ball((r * 1.2, r, r * 0.85), p, 4 + (i * 2 + j) % 6, 8, 0, rng.rand() * 2)
    for k in range(ropes):
        x = ((k + 0.5) / ropes - 0.5) * 0.7
        c.tube([spot(x, q) * (0.96, 1, 1) + (0, -1.3 - 3 * math.sin(q * 3.1), 0) for q in np.linspace(0.02, 1, 12)], 0.2, 3, 5)
    return c, spot


HOLDS = (t.pink, t.yellow, t.blue, t.lime, t.orange, t.violet)
for column, far, wide, high, seed, a, b, rim, who in (
    (330, 62, 34, 62, 3, t.white, t.teal, t.pink, ((-0.2, 0.3, t.skin, t.pink), (0.22, 0.62, t.brown, t.blue))),
    (470, 74, 40, 44, 5, t.yellow, t.orange, t.navy, ((0.05, 0.45, t.skin, t.violet),)),
    (640, 64, 30, 74, 8, t.white, t.pink, t.violet, ((-0.15, 0.2, t.brown, t.orange), (0.16, 0.74, t.skin, t.teal))),
    (968, 66, 38, 54, 11, t.white, t.blue, t.orange, ((-0.22, 0.58, t.skin, t.red), (0.2, 0.26, t.brown, t.lime))),
):
    wall, spot = crag(wide, high, seed, ropes=len(who))
    t.gear(wall, (a, b, rim, t.navy, *HOLDS), column, far)
    for x, z, skin, suit in who:
        p = spot(x, z)
        t.man(CLIMB, 11, skin, suit, t.yellow, t.navy, column, far, t.black, size=1.15, up=p[2] / 1.15 - 4, x=p[0] / 1.15, y=(-p[1] + 2.0) / 1.15)

# --- The cup, with the three who won.
steps = Shape().box((13, 11, 9), (0, 0, 0), 0).box((12, 10, 6), (-12.4, 0, 0), 1).box((12, 10, 4), (12.3, 0, 0), 2)
for x, z, k in ((0, 2, 1), (-12.4, 1, 2), (12.3, 0.4, 3)):
    for j in range(k):
        disc(steps, 0.8, 0.3, (x + (j - (k - 1) / 2) * 2.2, -5.1 - (x == 0) * 0.5, z + 2), 3, 12)
t.gear(steps, (t.white, t.teal, t.orange, t.navy), 135, 54, 0, 1.15)
t.gear(cup(), (s.look("cup", "F4B020", "FFD848", 0.25, rough=0.25, bump=0, glow=0.3), t.navy, t.red), 135, 54, 0, 3.1, 3.3)
t.man(STAR, 12, t.skin, t.violet, t.yellow, t.white, 135, 54, size=1.15, up=5.6, x=-14.5)
t.man(STAR, 12, t.brown, t.pink, t.white, t.navy, 135, 54, t.black, size=1.15, up=3.6, x=14.5)

# --- A hook as tall as a door, a coil of rope, chalk, a bell to ring.
hook = Shape().tube([(math.cos(a) * 3.4 + 0.5 * math.sin(a), 0, 7 + math.sin(a) * 6.4) for a in np.linspace(1.1, math.tau + 0.1, 30)], 0.85, 0, 10)
hook.tube([(3.4, 0, 7.6), (2.2, 0, 12.6)], 0.66, 1, 8)
t.gear(hook, (t.red, t.steel), 566, 40, 0.25, 1.35)
coil = Shape()
for k in range(6):
    coil.tube([(math.cos(a) * (3.6 - k % 2 * 0.3), math.sin(a) * (3.6 - k % 2 * 0.3), 0.5 + k * 0.85) for a in np.linspace(0, math.tau, 30)], 0.52, k % 2, 7)
t.gear(coil, (t.violet, t.yellow), 742, 36, 0, 1.3)
chalk = Shape().lathe([(2.0, 0), (2.6, 0.6), (2.5, 5.2), (2.8, 5.6)], 20).lathe([(2.7, 0), (2.7, 0.9)], 20, (0, 0, 4.4), 1, False).ball((2.2, 2.2, 1.0), (0, 0, 5.6), 2, 14)
t.gear(chalk, (t.orange, t.navy, t.white), 800, 38, 0, 1.5)
bell = Shape()
for x in (-5, 5):
    bell.tube([(x, 0, 0), (x * 0.9, 0, 21)], 0.7, 0, 8)
bell.tube([(-5.2, 0, 21), (5.2, 0, 21)], 0.7, 0, 8)
bell.lathe([(3.5, 0), (3.1, 0.6), (2.2, 2.6), (1.9, 4.6), (1.0, 5.8), (0.2, 6.2)], 20, (0, 0, 14), 1).ball(0.8, (0, 0, 13.8), 2, 10).tube([(0, 0, 13.5), (0, 0, 9)], 0.2, 2, 5)
t.gear(bell, (t.white, t.gold, t.red), 862, 48, 0.1, 1.45)

sky = heaven(((-160, "FF9C3C"), (80, "FFC848"), (300, "FFF0A8"), (480, "FFF0A8")))
sky = np.round(sky / 9) * 9
# Rays from behind the cup.
y, x = grid()
way = np.arctan2(y - 250, (x - 135 + ROUND / 2) % ROUND - ROUND / 2)
rays = (np.floor(way / math.tau * 26) % 2 == 0) & (np.hypot(off(x, 135), y - 250) < 330)
sky = np.where(rays[..., None], sky * 0.55 + bgr("FFFBE0") * 0.45, sky)
sky = confetti(sky, (
    ("triangle", 30, 90, 22, "F0407C", 0.3), ("zigzag", 236, -60, 26, "1CA8A4", 0.3), ("ring", 420, 10, 30, "F0407C", 0),
    ("dots", 520, 80, 28, "FFFFFF", 0.3), ("half", 560, -80, 32, "6A40C0", 0.4), ("wave", 760, -40, 28, "1CA8A4", 0.1),
    ("cross", 780, 110, 26, "F0407C", 0.3), ("disc", 870, 30, 26, "FFFFFF", 0), ("triangle", 1010, -60, 28, "6A40C0", 2.2),
    ("bars", 700, -120, 24, "FFFFFF", 0.8),
))
t.show(sky, [
    (60, 5.6, chalk, (t.pink, t.navy, t.white), 0, 0.2), (380, 5.6, hook, (t.yellow, t.steel), 0.4, 0.12),
    (700, 5.6, Shape().ball((1.0, 0.7, 0.8), (0, 0, 0.5), 0, 10), t.violet, 0, 0.9), (900, 5.6, coil, (t.orange, t.white), 0, 0.2),
])
