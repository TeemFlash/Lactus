"""What the places of the Long Road and the other tales share. All of them are
scenes of our own, drawn after what the books say and not after any film."""

from norse import *

EYE = 8
SEA = -EYE - 0.1


def bgr(code):
    return np.array([int(code[i : i + 2], 16) for i in (4, 2, 0)], np.float32)


def fields(x, y, wide, seed, a, b):
    """Two colours in soft patches."""
    return fade(rgb(a), rgb(b), smooth(rough(x / wide, y / wide, seed), -0.5, 0.5))


class Tale:
    """A scene with the materials that turn up everywhere."""

    def __init__(self, name, sun, fog, light, power=0.75, seed=1, big=1.0, style=None):
        self.s = Scene(name, sun, fog, 300, light, power)
        self.s.puffy, self.s.sparse = True, False
        self.big, self.style = big, style
        self.dice = np.random.RandomState(seed)
        look = self.s.look
        self.wood = look("wood", "5E3E26", "9A6E44", 1.6, bump=0.7)
        self.stone = look("stone", "7E7C74", "B8B4A6", 1.0, bump=0.9)
        self.white = look("white", "D8D4C8", "FFFFFF", 0.3, bump=0.3)
        self.gold = look("gold", "D89C2C", "FFDC78", 1, rough=0.3, metal=0.5, glow=0.3)
        self.dark = look("dark", "1A1614", "2C2420", 1)
        self.light = look("light", "FFC050", "FFEEA8", 1, glow=2.4)
        self.leaf = look("leaf", "D8D8D8", "FFFFFF", 0.5, tinted=True, bump=0, glow=0.2)
        self.red = look("red", "A8301F", "D85A40", 1)
        self.blue = look("blue", "2A5A9A", "5A90CC", 1)
        self.green = look("green", "2E7A34", "58A84C", 1)
        self.cream = look("cream", "D8CCAC", "FFF6DC", 1)

    def far(self, peaks, tint, near=480, reach=3600):
        self.s.land("far", peaks, tint, self.s.look("rock", "E0E0E0", "FFFFFF", 0.03, tinted=True, bump=0.5), near, reach, 360, 2160)

    def land(self, ground, tint, reach=620, bump=0.8):
        self.s.land("land", ground, tint, self.s.look("turf", "BCBCBC", "FFFFFF", 0.7, tinted=True, bump=bump), 4, reach, 420, 1080)
        self.stand = standing(ground)

    def water(self, a="2E7C9A", b="66B4C4", reach=700):
        look = self.s.look("sea", a, b, 0.1, rough=0.09, bump=0.12)
        self.s.put("land", self.s.mesh(Shape().lathe([(reach, 0), (reach, 0.05)], 120), look), (0, 0, SEA))

    def put(self, shape, looks, column, far, turn=0.0, size=1.0, up=-0.2, tilt=0.0, level=None):
        """A Shape or a mesh on the ground, its front to the camera."""
        mesh = self.s.mesh(shape, looks) if isinstance(shape, Shape) else shape
        place = self.stand(column, far, up) if level is None else (*at(column, far)[:2], level + up)
        return self.s.put("land", mesh, place, facing(column, turn), size * self.big, tilt)

    def tree(self, colors, high=6.5, r=0.9, reach=4.6, seed=1, clump=1.5, count=6000, bark=None, start=0.5):
        body, path = trunk(high, r, seed, 0.08, 7)
        ends = boughs(body, path, reach, seed + 9, 12, start=start, up=0.5, forks=4)
        crown, tint = leaves(ends, clump, count, 0.05 * reach + 0.03, seed + 20, [rgb(c) for c in colors])
        return self.s.mesh(body, bark or self.wood), self.s.mesh(crown, self.leaf, tint)

    def plant(self, trees, spots, up=-0.3):
        for k, (column, far, size) in enumerate(spots):
            for part in trees[k % len(trees)]:
                self.put(part, None, column, far, column, size, up)

    def meadow(self, colors, petals=(), high=0.8, count=1500, tufts=None):
        """Grass close by, with flowers in it; in tufts of so many or all round."""
        dice = self.dice
        spots = [
            (*at(dice.rand() * ROUND if not tufts else k % tufts * ROUND / tufts + dice.randn() * 9, 5.3 + dice.rand())[:2], -6.2)
            for k in range(count)
        ]
        blades, tint = grass(spots, high, 5, [rgb(c) for c in colors], 0.04, 4)
        self.s.put("near", self.s.mesh(blades, self.leaf, tint))
        bloom = Shape().tube([(0, 0, 0), (0.02, 0, 0.7)], 0.022, 1, 4).ball(0.07, (0, 0, 0.74), 2, 6)
        for k in range(6):
            b = k / 6 * math.tau
            bloom.ball((0.11, 0.05, 0.035), (math.cos(b) * 0.13, math.sin(b) * 0.13, 0.74), 0, 5, b)
        for j, color in enumerate(petals):
            mesh = self.s.mesh(bloom, (self.s.look(f"petal{j}", color, glow=0.25), self.green, self.gold))
            for k in range(j, 11, len(petals)):
                for _ in range(5):
                    spot = at(k * 98 + dice.randn() * 12, 5.2 + dice.rand())
                    self.s.put("near", mesh, (*spot[:2], -6.1), dice.rand() * 6, 0.9 + dice.rand() * 0.5)

    def clouds(self, color, spots, seed=1):
        look = self.s.look("puff", color, color, grain=0.2, rough=1, bump=0, glow=0.2, fog=False)
        clouds(self.s, "sky", look, spots, seed)

    def finish(self, sky, layers=("sky", "far", "land", "near"), color=1.12, shade=1.0):
        sky = np.float32(sky)
        self.s.render(
            layers,
            after=lambda name, image, mask: over(image, mask, sky)
            if name == "sky"
            else (lift(image, shade) if name == "land" else image, mask),
            color=color,
            style=self.style,
            thin=("land", "near"),
        )


def grid():
    """Rows and columns of the picture."""
    return np.mgrid[-OVER:TALL, 0:ROUND].astype(np.float32)


def stars(sky, dice, count=420, below=130):
    for _ in range(count):
        column, row = dice.randint(ROUND), dice.randint(below + OVER)
        sky[row, column] = sky[row, column] * 0.3 + np.array((240, 245, 235)) * (0.3 + 0.4 * dice.rand())
    return sky


def moon(sky, column, row, r, light=(206, 246, 240)):
    y, x = grid()
    pits = np.zeros_like(x)
    for a, b, q in ((-0.32, -0.26, 0.26), (0.36, 0.1, 0.2), (-0.13, 0.42, 0.16), (0.26, -0.48, 0.13), (-0.55, 0.16, 0.13)):
        pits = np.maximum(pits, np.hypot(x - column - a * r, y - row - b * r) < q * r)
    face = np.array(light, float) - pits[..., None] * 34 - smooth(x - column + y - row, r * 0.2, r * 1.4)[..., None] * 34
    return np.where((np.hypot(x - column, y - row) < r)[..., None], face, sky)


# --- Things of the tales.
def fir_trees(t, colors, highs=(19, 24, 16)):
    return [t.s.mesh(conifer(h, k), (t.s.look(f"fir{k}", a, b, 1.2, glow=0.08), t.wood)) for k, (h, (a, b)) in enumerate(zip(highs, colors))]


def burrow(windows=(-4.4, 4.4)):
    """A round door in a hill. Looks: stone, door, gold, wood, light."""
    b = Shape()
    disc(b, 2.3, 6, (0, 0, 1.75), 0, 24)
    disc(b, 1.85, 0.4, (0, -0.15, 1.75), 3, 24)
    disc(b, 1.62, 0.4, (0, -0.3, 1.75), 1, 24)
    b.ball(0.28, (0, -0.4, 1.75), 2, 8)
    for x in windows:
        disc(b, 1.35, 6, (x, 0, 2.0), 0, 18)
        disc(b, 1.0, 0.4, (x, -0.15, 2.0), 4, 18)
        b.box((0.2, 0.2, 2.0), (x, -0.25, 1.0), 3).box((2.0, 0.2, 0.2), (x, -0.25, 1.9), 3)
    for k in range(3):
        b.box((2.6 + k * 0.5, 0.9, 0.3), (0, -0.7 - k * 0.8, -0.35 - k * 0.3), 0)
    return b


def horse(rider=False, step=0.15):
    """Looks: coat, cloth, gold, mane."""
    h = Shape()
    for x in (-0.85, 0.85):
        for y in (-0.25, 0.25):
            h.tube([(x, y, 1.6), (x + (step if y > 0 else -step), y, 0.8), (x + 2 * step * (y > 0), y, 0)], (0.24, 0.14, 0.12), 0, 6)
    h.ball((1.3, 0.5, 0.62), (0, 0, 1.95), 0).tube([(0.95, 0, 2.1), (1.55, 0, 3.0), (1.75, 0, 3.15), (2.35, 0, 2.75)], (0.45, 0.28, 0.27, 0.15), 0, 7)
    h.tube([(0.85, 0, 2.6), (1.3, 0, 3.2), (1.6, 0, 3.4)], (0.1, 0.2, 0.1), 3, 6)
    h.tube([(-1.2, 0, 2.2), (-1.75, 0, 1.7), (-1.8, 0, 0.8)], (0.14, 0.22, 0.06), 3, 6)
    if rider:
        h.ball((0.36, 0.34, 0.75), (0, 0, 3.1), 1).ball(0.3, (0, 0, 4.05), 2, 8)
        h.tube([(0.35, -0.5, 1.6), (0.35, -0.5, 6.4)], 0.07, 3, 5)
        u, v = np.meshgrid(np.linspace(0, 1, 6), np.linspace(0, 1, 4))
        h.sheet(np.dstack([0.35 - u * 2.0, -0.5 + np.sin(u * 5) * 0.15, 6.3 - v * 1.2]), 1)
    return h


def treeman(t, seed=6, size=1.0, colors=("2E5A22", "6A9A34", "C0D05C"), up=0.0):
    """A tree with a face, arms and a beard of moss, as its parts."""
    old, path = trunk(15, 1.75, seed, 0.03, 9)
    ends = boughs(old, path, 6.0, seed + 1, 10, start=0.8, up=0.7, thick=0.2)
    for side, hand in ((-1, (-6.2, -2.5, 5.6)), (1, (6.4, -2.0, 11.5))):
        old.tube([(side * 1.4, 0, 9.6), (side * 4.4, -1.0, 8.4), hand], (0.75, 0.55, 0.4), 0, 9)
        for k in range(4):
            a = -0.6 + k * 0.4
            old.tube([hand, np.array(hand) + (side * 1.3 * math.cos(a), -0.2, 1.6 * math.sin(a) + side * 0.6)], (0.24, 0.08), 0, 5)
    old.ball((0.5, 0.8, 1.0), (0, -1.5, 9.6), 0, 8).ball((0.9, 0.3, 0.25), (0, -1.6, 8.4), 2, 8)
    for x in (-0.85, 0.85):
        old.ball((0.34, 0.35, 0.4), (x, -1.5, 10.7), 1, 8).ball((0.8, 0.6, 0.24), (x, -1.6, 11.45), 0, 8)
    bark = t.s.look("bark", "5A4630", "94785A", 1.3, stretch=(2.5, 2.5, 0.5), bump=1.4)
    crown, tint = leaves(ends, 1.7, 5200, 0.3, seed + 2, [rgb(c) for c in colors])
    beard, moss = leaves(np.array([(0, -1.6, 7.6), (0.3, -1.7, 6.8), (-0.3, -1.7, 7.0), (0, -1.7, 6.0)]), 0.7, 500, 0.2, seed + 3, [rgb(c) for c in ("6A7A44", "A0B06A", "D0D8A0")])
    return t.s.mesh(old, (bark, t.gold, t.dark)), t.s.mesh(crown, t.leaf, tint), t.s.mesh(beard, t.leaf, moss)


def swan_boat(swan=True):
    boat, hull = Shape(), []
    for t in np.linspace(-1, 1, 21):
        beam, rim = 0.8 * (1 - abs(t) ** 2.4) + 0.03, 0.6 + 1.5 * abs(t) ** 4
        hull.append([(t * 4.2, beam * math.sin(a), rim - (rim + 0.3) * math.cos(a)) for a in np.linspace(-1.57, 1.57, 9)])
    boat.sheet(np.array(hull), 0)
    if swan:
        boat.tube([(4.1, 0, 1.9), (4.8, 0, 3.0), (5.4, 0, 3.3), (5.9, 0, 2.8)], (0.2, 0.2, 0.28, 0.08), 0, 7)
    return boat


def arched_bridge(spans=6, gap=6.2, rise=2.2):
    """Looks: stone. Its roadway is about 4 above its foot."""
    bridge, half = Shape(), spans * gap / 2

    def up(x):
        return rise * (1 - (x / (half + 3)) ** 2)

    for k in range(spans + 1):
        x = k * gap - half
        bridge.box((1.8, 3.2, 5.0 + up(x)), (x, 0, -3), 0)
        if k < spans:
            middle = x + gap / 2
            for a in np.linspace(0, math.pi, 13):
                bridge.box((1.2, 3.2, 1.0), (middle - math.cos(a) * gap * 0.42, 0, 1.2 + up(middle) + math.sin(a) * 2.0), 0, tilt=a - math.pi / 2)
    road = np.linspace(-half - 5, half + 5, 27)
    wide = road[1] - road[0]
    for middle in (road[1:] + road[:-1]) / 2:
        bridge.box((wide * 1.06, 3.6, 0.9), (middle, 0, 3.4 + up(middle)), 0).box((wide * 0.45, 3.8, 0.9), (middle, 0, 4.2 + up(middle)), 0)
    return bridge


def tent(r=3.2, high=4.4):
    """Looks: cloth, stripe, gold."""
    shape = Shape()
    sides = 12
    for k in range(sides):
        a, b = k / sides * math.tau, (k + 1) / sides * math.tau
        p = [(math.cos(c) * r * q, math.sin(c) * r * q, z) for q, z in ((1, 0), (1.05, high * 0.5)) for c in (a, b)]
        shape.add(p, [(0, 1, 3, 2)], k % 2)
        shape.add([p[2], p[3], (0, 0, high)], [(0, 1, 2)], k % 2)
    return shape.lathe([(0.1, 0), (0.1, 1.2)], 6, (0, 0, high), 2).slab([(0, 0), (1.5, 0.4), (0, 0.8)], 0.08, (0, 0, high + 0.5), 1)


def dome(shape, r, place, look, tip=2, onion=1.0):
    """An onion dome with a point."""
    profile = [(0.86, 0), (1.02, 0.25), (1.06, 0.5), (0.95, 0.85), (0.7, 1.15), (0.38, 1.4), (0.14, 1.65), (0.05, 1.95)]
    shape.lathe([(a * r, z * r * onion) for a, z in profile], 20, place, look)
    top = place[2] + 1.9 * r * onion
    shape.ball(r * 0.13, (place[0], place[1], top), tip, 8).lathe([(r * 0.05, 0), (0.01, r * 0.5)], 6, (place[0], place[1], top), tip)
    return shape


# --- What grows or lies close by. Every place has its own.
def blade_leaf(shape, root, way, long, wide, rise=0.9, droop=1.2, look=0, tooth=0.0, n=14):
    """A leaf that rises from its root and hangs over at its tip."""
    q = np.linspace(0, 1, n)
    out = np.array((math.cos(way), math.sin(way), 0))
    side = np.array((-math.sin(way), math.cos(way), 0.0))
    mid = np.array(root) + out * (q * long * 0.8)[:, None]
    mid[:, 2] += long * (rise * q - droop * 0.6 * q**2)
    half = wide * np.sin(np.clip(q * 0.94 + 0.05, 0, 1) * math.pi) ** 0.8
    if tooth:
        half = half * np.where(np.arange(n) % 2, 1, 1 - tooth)
    edge = side * half[:, None]
    low = np.array((0, 0, wide * 0.3)) * (half > 0.01)[:, None]
    return shape.sheet(np.stack([mid - edge + low, mid, mid + edge + low]), look)


def fern(seed=1, fronds=9, long=1.9):
    dice, f = np.random.RandomState(seed), Shape()
    for k in range(fronds):
        blade_leaf(f, (0, 0, 0), k / fronds * math.tau + dice.rand() * 0.4, long * (0.7 + 0.5 * dice.rand()), 0.3, 1.1, 1.3, k % 2, 0.72, 26)
    return f


def broadleaf(seed=1, count=6, long=2.3, wide=0.5):
    dice, f = np.random.RandomState(seed), Shape()
    for k in range(count):
        blade_leaf(f, (0, 0, 0), k / count * math.tau + dice.rand() * 0.6, long * (0.7 + 0.5 * dice.rand()), wide, 1.25, 1.1, k % 2, 0.28 * (k % 2), 16)
    return f


def sunflower(seed=1, count=3, high=2.0):
    """Looks: stem, petal, heart."""
    dice, f = np.random.RandomState(seed), Shape()
    for k in range(count):
        x, h = (k - (count - 1) / 2) * 0.7, high * (0.65 + 0.45 * dice.rand())
        f.tube([(x, 0, 0), (x + 0.08, 0, h * 0.6), (x, -0.06, h)], 0.06, 0, 6)
        for z, way in ((0.35, 0.3), (0.55, 2.8)):
            blade_leaf(f, (x, 0, h * z), way, 0.6, 0.16, 0.5, 0.9, 0)
        for j in range(14):
            a = j / 14 * math.tau
            f.ball((0.2, 0.05, 0.075), (x + math.cos(a) * 0.34, -0.1, h + math.sin(a) * 0.34), 1, 6, 0, -a)
        f.ball((0.25, 0.1, 0.25), (x, -0.14, h), 2, 10)
    return f


def iris(seed=1, count=5, high=1.6):
    """Looks: leaf, petal, heart."""
    dice, f = np.random.RandomState(seed), Shape()
    for k in range(count + 4):
        blade_leaf(f, (dice.randn() * 0.25, dice.randn() * 0.15, 0), dice.rand() * 6.3, high * (0.7 + 0.3 * dice.rand()), 0.07, 1.5, 0.9, 0)
    for k in range(count):
        x, h = (k - (count - 1) / 2) * 0.32, high * (0.75 + 0.4 * dice.rand())
        f.tube([(x * 0.4, 0, 0), (x, 0, h)], 0.035, 0, 5)
        for a in (0.4, 2.7, 4.7):
            f.ball((0.17, 0.07, 0.1), (x + math.cos(a) * 0.13, -0.05, h + math.sin(a) * 0.1), 1, 7, 0, -a)
        f.ball(0.06, (x, -0.13, h), 2, 6)
    return f


def wheat(seed=1, count=16, high=1.9):
    """Looks: stalk, ear."""
    dice, f = np.random.RandomState(seed), Shape()
    for k in range(count):
        x, lean, h = (dice.rand() - 0.5) * 1.5, 0.15 + dice.rand() * 0.3, high * (0.7 + 0.4 * dice.rand())
        y = dice.randn() * 0.2
        f.tube([(x, y, 0), (x + lean * 0.3, y, h * 0.6), (x + lean, y, h)], 0.022, 0, 4)
        for j in range(5):
            for side in (-1, 1):
                f.ball((0.045, 0.045, 0.085), (x + lean + side * 0.045 + j * 0.025, y, h + j * 0.09), 1, 5)
    return f


def shards(seed=1, count=6, high=1.7, lean=0.5):
    """Splinters of something hard that stand out of the ground."""
    dice, f = np.random.RandomState(seed), Shape()
    for k in range(count):
        x = (k - (count - 1) / 2) * 0.34
        h = high * (1 - 0.5 * abs(k - count / 2) / count) * (0.6 + 0.5 * dice.rand())
        tip = (x * (1 + lean), dice.randn() * 0.1, h)
        f.tube([(x, 0, -0.2), (np.array((x, 0, 0)) * 0.4 + np.array(tip) * 0.6), tip], (0.2, 0.17, 0.01), k % 2, 5, False)
    return f


def rose_bush(t, seed=1, green=("2E5E3A", "5E9A4E", "A0C878"), size=1.0):
    dice = np.random.RandomState(seed)
    ends = np.array([(dice.randn() * 0.55, dice.randn() * 0.2, 0.3 + dice.rand() * 0.7) for _ in range(14)]) * size
    crown, tint = leaves(ends, 0.4 * size, 900, 0.1, seed, [rgb(c) for c in green])
    bloom = Shape()
    for x, y, z in ends[:8]:
        bloom.ball(0.13, (x, y - 0.42, z + 0.1), 0, 8)
    return t.s.mesh(crown, t.leaf, tint), bloom


def balusters(count=7):
    """A low rail of turned stone."""
    f = Shape().box((count * 0.42 + 0.3, 0.42, 0.18)).box((count * 0.42 + 0.3, 0.42, 0.2), (0, 0, 1.16))
    for k in range(count):
        f.lathe([(0.13, 0), (0.08, 0.14), (0.16, 0.42), (0.07, 0.76), (0.13, 0.98)], 10, ((k - (count - 1) / 2) * 0.42, 0, 0.18))
    for x in (-1, 1):
        f.box((0.44, 0.5, 1.5), (x * (count * 0.21 + 0.3), 0, 0)).ball(0.24, (x * (count * 0.21 + 0.3), 0, 1.7), 0, 10)
    return f


def cactus(seed=1, high=2.0):
    """Looks: green, flower."""
    dice, f = np.random.RandomState(seed), Shape()
    f.tube([(0, 0, -0.2), (0, 0, high * 0.6), (0, 0, high)], (0.26, 0.28, 0.14), 0, 12).ball(0.1, (0, -0.05, high + 0.06), 1, 7)
    for side, z in ((-1, 0.4), (1, 0.58)):
        x, h = side * 0.55, high * (z + 0.24 + 0.12 * dice.rand())
        f.tube([(0, 0, high * z), (x * 0.8, 0, high * z + 0.02), (x, 0, high * z + 0.2), (x, 0, h)], (0.15, 0.16, 0.16, 0.09), 0, 10).ball(0.08, (x, -0.04, h + 0.04), 1, 6)
    return f


def front(t, kinds, spots, seed=1, size=1.0, near=5.6, level=-6.15, turn=0.28):
    """Things close by at these columns; what stands at each is taken in turn.
    kinds: meshes, or lists of meshes that belong together."""
    dice = np.random.RandomState(seed)
    for k, column in enumerate(spots):
        x, y, _ = at(column, near + dice.rand() * 0.5)
        kind, way, own = kinds[k % len(kinds)], dice.randn() * turn, size * (0.8 + dice.rand() * 0.45)
        for mesh in kind if isinstance(kind, (list, tuple)) else (kind,):
            t.s.put("near", mesh, (x, y, level), facing(column, way), own)


def uneven(count, seed=1, wild=0.55):
    """Columns all the way round, no two gaps alike."""
    dice = np.random.RandomState(seed)
    steps = 1 + (dice.rand(count) * 2 - 1) * wild
    return np.cumsum(steps) / steps.sum() * ROUND


def litter(t, kinds, count=70, seed=1, near=9, beyond=24, size=1.0):
    """Small things on the open ground between the eye and the landmarks."""
    dice = np.random.RandomState(seed)
    for k, column in enumerate(uneven(count, seed, 0.9)):
        far = near * (beyond / near) ** dice.rand()
        mesh = kinds[dice.randint(len(kinds))]
        t.put(mesh, None, column, far, dice.rand() * 6, size * (0.6 + dice.rand() * 0.8) / t.big, -0.08)


def tuft(t, colors, high=0.7, seed=1, blades=16):
    """A tuft of grass as a mesh of its own."""
    dice = np.random.RandomState(seed)
    f = Shape()
    for k in range(blades):
        blade_leaf(f, (dice.randn() * 0.16, dice.randn() * 0.12, 0), dice.rand() * 6.3, high * (0.6 + 0.6 * dice.rand()), 0.035, 1.5, 0.8, k % len(colors), 0, 7)
    return t.s.mesh(f, [t.s.look(f"tuft{seed}{c}", c, c, 1, glow=0.1) for c in colors])
