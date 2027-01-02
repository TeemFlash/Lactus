"""What stands in the realms of the world tree."""

from kit import *
from parts import *

TRUNK = 206  # the column of the tree


def fade(a, b, share):
    share = np.asarray(share)
    return a * (1 - share[..., None]) + b * share[..., None]


def around(x, y):
    return np.arctan2(x, y) % math.tau / math.tau * ROUND, np.hypot(x, y)


def off(column, middle):
    return np.abs((column - middle + ROUND / 2) % ROUND - ROUND / 2)


def ringed(x, y, wide, high, seed, octaves=6):
    """Noise for a sky that meets itself after once round."""
    share = smooth(x, ROUND - 240, ROUND)
    here, there = (rough(at_ / wide + 40, y / high + 9, seed, octaves) for at_ in (x, x - ROUND))
    return (here * (1 - share) + there * share) / np.hypot(share, 1 - share)


def standing(ground):
    """Where something stands on this ground."""

    def stand(column, far, up=0.0):
        x, y, _ = at(column, far)
        return np.array((x, y, float(ground(np.array(x), np.array(y))) + up))

    return stand


def world_tree(s, layer, look, far=120, r=30, foot=-20, high=340, roots=7, seed=3, limbs=()):
    """The trunk, so high that no one sees its crown, with ribs and roots."""
    dice = np.random.RandomState(seed)
    way = np.linspace(0, math.tau, 161)[None]
    t = np.linspace(0, 1, 120)[:, None]
    z = foot + t * (high - foot)
    x, y = np.cos(way), np.sin(way)
    rib = np.abs(noise(way / math.tau * 0 + x * 3.4 + 20 + z / 90, y * 3.4 + 20, seed)) * 0.2
    fine = np.abs(noise(x * 9 + 30 + z / 60, y * 9 + 30 + z / 200, seed + 1)) * 0.08
    flare = 1 + 1.1 * np.exp(-t * 13) * (0.6 + 0.4 * np.cos(way * roots + 1))
    out = r * (1.05 - 0.12 * t - rib - fine) * flare
    middle = at(TRUNK, far)
    shape = Shape().sheet(
        np.dstack([x * out + middle[0], y * out + middle[1], z * np.ones_like(way)])
    )
    for column, long, up in limbs:
        # A bough or a root that leaves the trunk towards a column.
        aim = at(column, far * 0.8, up) - (*middle[:2], up)
        aim[2] = 0
        aim /= np.linalg.norm(aim)
        q = np.linspace(0, 1, 26)
        line = np.array((*middle[:2], up)) + aim * (q * long)[:, None]
        line[:, 2] += np.sin(q * 5 + dice.rand() * 6) * long * 0.05 * q + (q**2) * long * (
            0.25 if up > 40 else -0.3
        )
        shape.tube(line, r * 0.42 * (1 - 0.8 * q) + 0.6, 0, 14)
    return s.put(layer, s.mesh(shape, look))


def whole_tree(s, layer, bark, colors, far=300, head=20, wide=116, r=15, seed=5, count=26000, leaf=None):
    """Yggdrasil far off, all of it: the trunk behind the mountains and the
    crown above them, its head at this row of the picture and this many
    columns to either side."""
    unit = far / FOCUS
    high = (s.horizon - head) * unit
    body, path = trunk(high * 0.74, r * unit, seed, 0.035, 7)
    ends = boughs(body, path, wide * unit * 0.66, seed + 3, 15, thick=0.15, start=0.52, up=0.55, forks=5)
    place = (*at(TRUNK, far)[:2], -8)
    s.put(layer, s.mesh(body, bark), place).pass_index = 0
    if colors:
        ends = ends[ends[:, 2] < high * 0.93]
        crown, tint = leaves(
            ends, wide * unit * 0.24, count, 2.1 * unit, seed + 4, [rgb(c) for c in colors],
            light=(-0.35, 0, 0.9),
        )
        leaf = leaf or s.look("foliage", "D0D0D0", "FFFFFF", 0.5, tinted=True, bump=0, glow=0.18)
        s.put(layer, s.mesh(crown, leaf, tint), place).pass_index = 0


def front_firs(s, colors, spots, seed=1, white=None):
    """Firs close by, dark against what lies behind: (column, size)."""
    dice = np.random.RandomState(seed)
    needles = s.look("front needles", *colors, 2.0, bump=0.4)
    bark = s.look("front bark", colors[0])
    firs = [s.mesh(conifer(5.2, seed + k), (needles, bark)) for k in range(3)]
    for k, (column, size) in enumerate(spots):
        far = 7.4 + dice.rand() * 1.4
        s.put("near", firs[k % 3], (*at(column, far)[:2], -8.4), dice.rand() * 6, size).pass_index = 0


def cavern(s, layer, look, low, high, seed=12, radius=96, drips=330, drip_tint=None):
    """Walls of rock that close over the head, hung with stone."""
    h = np.linspace(0, 1, 90)[:, None]
    a = np.linspace(0, math.tau, 541)[None]
    r = np.where(
        h < 0.5, radius, radius * np.cos(np.clip((h - 0.5) * 2, 0, 1) * math.pi / 2 * 0.96) ** 0.7
    )
    z = np.where(h < 0.5, -12 + h * 2 * 80, 68 + np.sin((h - 0.5) * math.pi) * 62)
    crags = ridged(np.cos(a) * 3 + z / 60, np.sin(a) * 3 + 5 + z / 90, seed, 6)
    r = r * (1 - 0.22 * crags)
    cave = np.dstack([np.sin(a) * r, np.cos(a) * r, z * np.ones_like(a)])
    tone = fade(rgb(low), rgb(high), smooth(crags, 0.3, 0.85))
    s.put(layer, s.mesh(Shape().sheet(cave), look, tone.reshape(-1, 3)))
    dice = np.random.RandomState(seed)
    drop = []
    for k in range(4):
        shape = cliff(1, 0.13, 20 + k, sides=12, rows=10, top=0.06, foot=1.5)
        drop.append(s.mesh(shape, look, np.full((shape.count, 3), 1.0) * rgb(drip_tint or high)))
    for k in range(drips):
        column, far = dice.rand() * ROUND, 30 + dice.rand() * 50
        size = 8 + dice.rand() ** 2 * 30
        s.put(
            layer,
            drop[k % 4],
            at(column, far, 118 - far * 0.42),
            dice.rand() * 6,
            (size, size, -size),
        )


RUNES = (
    ((0, 0, 0, 1), (0, 0.9, 0.4, 0.6), (0, 0.6, 0.4, 0.3)),
    ((0, 0, 0, 1), (0, 1, 0.4, 0.75), (0.4, 0.75, 0, 0.5)),
    ((0.2, 0, 0.2, 1), (0, 0.7, 0.2, 1), (0.4, 0.7, 0.2, 1)),
    ((0, 0, 0, 1), (0.4, 0, 0.4, 1), (0, 0.65, 0.4, 0.35)),
    ((0, 0, 0.4, 1), (0.4, 0, 0, 1)),
    ((0, 0, 0, 1), (0, 1, 0.4, 0.8), (0.4, 0.8, 0, 0.6), (0, 0.6, 0.4, 0)),
)


def runes(shape, place, size, count, look, seed=0, thick=0.05, down=True):
    """Carved letters, in a column or a row, on the side towards -Y."""
    dice = np.random.RandomState(seed)
    for k in range(count):
        dx, dz = (0, -k * size * 1.35) if down else (k * size * 0.75, 0)
        for a, b, c, d in RUNES[dice.randint(6)]:
            shape.tube(
                [
                    (place[0] + dx + a * size, place[1], place[2] + dz + b * size),
                    (place[0] + dx + c * size, place[1], place[2] + dz + d * size),
                ],
                thick * size,
                look,
                5,
            )
    return shape


def runestone(seed, high=2.6):
    """Looks: stone, the paint in the letters."""
    dice, shape = np.random.RandomState(seed), Shape()
    w = high * (0.26 + dice.rand() * 0.06)
    shape.slab(
        [
            (-w, 0),
            (w, 0),
            (w * 1.08, high * 0.55),
            (w * 0.7, high * 0.92),
            (0, high),
            (-w * 0.8, high * 0.88),
            (-w * 1.05, high * 0.5),
        ],
        high * 0.2,
    )
    a = np.linspace(-1.2, math.pi + 1.2, 26)
    shape.tube(
        np.stack(
            [np.cos(a) * w * 0.72, 0 * a - high * 0.11, high * 0.55 + np.sin(a) * high * 0.33], 1
        ),
        high * 0.02,
        1,
        5,
    )
    return runes(shape, (-w * 0.3, -high * 0.115, high * 0.62), high * 0.17, 3, 1, seed, 0.13)


def longhouse(long=16, wide=6.4):
    """Looks: timber, turf roof, gold, dark, light."""
    h = Shape()
    n = 14
    rows = []
    for k in range(n + 1):
        t = k / n * 2 - 1
        half, ridge = wide / 2 * (1 - 0.26 * t * t), 5.2 + 0.55 * t * t
        rows.append((t * long / 2, half, ridge))
    for (x0, w0, r0), (x1, w1, r1) in zip(rows[:-1], rows[1:]):
        for side in (-1, 1):
            h.add(
                [
                    (x0, side * w0, 0),
                    (x1, side * w1, 0),
                    (x1, side * w1, 2.2),
                    (x0, side * w0, 2.2),
                ],
                [(0, 1, 2, 3)],
                0,
            )
            h.add(
                [
                    (x0, side * (w0 + 0.7), 1.75),
                    (x1, side * (w1 + 0.7), 1.75),
                    (x1, 0, r1),
                    (x0, 0, r0),
                ],
                [(0, 1, 2, 3)],
                1,
            )
        h.tube([(x0, 0, r0 + 0.08), (x1, 0, r1 + 0.08)], 0.16, 0, 6)
        h.box((0.2, 0.2, 2.3), (x0, -w0 - 0.08, 0), 0)
    for x, w, r in (rows[0], rows[-1]):
        h.add([(x, -w, 0), (x, w, 0), (x, w, 2.2), (x, 0, r), (x, -w, 2.2)], [(0, 1, 2, 3, 4)], 0)
        way = 1 if x > 0 else -1
        for side in (-1, 1):
            # Crossed boards end in dragons.
            h.tube(
                [
                    (x + way * 0.15, side * (w + 0.7), 1.7),
                    (x + way * 0.15, 0, r + 0.1),
                    (x + way * 0.3, -side * 0.7, r + 1.2),
                    (x + way * 0.7, -side * 0.85, r + 1.7),
                    (x + way * 1.05, -side * 0.8, r + 1.55),
                ],
                (0.17, 0.17, 0.16, 0.18, 0.05),
                2,
                6,
            )
    h.box((1.5, 0.3, 2.0), (0, -wide / 2 - 0.05, 0), 3).box(
        (1.9, 0.26, 0.25), (0, -wide / 2 - 0.1, 2.0), 2
    )
    for x in (-long * 0.27, long * 0.27):
        h.box((0.9, 0.3, 0.7), (x, -wide / 2 * 0.95 - 0.02, 1.0), 4)
        h.lathe(
            [(0.55, 0), (0.5, 0.1), (0.12, 0.2)],
            14,
            (x * 0.6, -wide / 2 - 0.16, 1.3),
            2,
            True,
            math.pi / 2,
            -math.pi / 2,
        )
    return h.box((1.4, 1.0, 0.7), (0, 0, 5.1), 0)


def dragon_ship(sail=True):
    """Looks: wood, sail, stripe, gold."""
    s_ = Shape()
    hull = []
    for t in np.linspace(-1, 1, 31):
        beam = 1.75 * (1 - abs(t) ** 2.6) + 0.05
        rim = 1.0 + 2.2 * abs(t) ** 5
        hull.append(
            [
                (t * 8.4, beam * math.sin(a), rim - (rim + 0.7 * (1 - t**6)) * math.cos(a))
                for a in np.linspace(-math.pi / 2, math.pi / 2, 13)
            ]
        )
    s_.sheet(np.array(hull), 0)
    s_.tube(
        [(8.2, 0, 2.4), (8.9, 0, 3.4), (8.9, 0, 4.5), (9.3, 0, 5.1), (10.1, 0, 5.0)],
        (0.26, 0.26, 0.24, 0.34, 0.12),
        3,
        8,
    )
    s_.lathe([(0.12, 0), (0.01, 0.5)], 5, (9.1, 0, 5.2), 3)
    s_.tube(
        [(-8.2, 0, 2.4), (-8.9, 0, 3.6), (-8.8, 0, 4.7), (-8.2, 0, 4.9), (-8.0, 0, 4.4)],
        (0.26, 0.24, 0.2, 0.15, 0.06),
        3,
        8,
    )
    for k in range(11):
        x = -5 + k
        for side in (-1, 1):
            s_.lathe(
                [(0.48, 0), (0.44, 0.08), (0.1, 0.16)],
                12,
                (x, side * (1.75 * (1 - abs(x / 8.4) ** 2.6) + 0.12), 1.15),
                1 + k % 2,
                True,
                side * math.pi / 2,
                math.pi / 2,
            )
    s_.tube([(0, 0, 0), (0, 0, 9.4)], 0.17, 0, 7).tube([(0, -4.2, 8.6), (0, 4.2, 8.6)], 0.12, 0, 6)
    if sail:
        u, v = np.meshgrid(np.linspace(-1, 1, 25), np.linspace(0, 1, 12))
        cloth = np.dstack(
            [0.25 + 1.5 * np.sin(v * math.pi * 0.9) * (1 - 0.4 * u * u), u * 4.1, 8.5 - v * 6]
        )
        for k in range(8):
            s_.sheet(cloth[:, k * 3 : k * 3 + 4], 1 + k % 2)
    return s_


def dwarf(tool=True):
    """Looks: cloth, skin, beard, iron."""
    d = Shape().ball((0.5, 0.42, 0.55), (0, 0, 0.85)).lathe([(0.42, 0), (0.5, 0.5)], 10)
    d.ball((0.27, 0.27, 0.28), (0, -0.05, 1.55), 1).lathe(
        [(0.34, 0), (0.22, 0.32), (0.01, 0.75)], 9, (0, 0.03, 1.6), 0
    )
    d.ball((0.27, 0.18, 0.5), (0, -0.28, 1.15), 2).ball(0.09, (0, -0.33, 1.55), 1, 6)
    for x in (-0.22, 0.22):
        d.ball((0.17, 0.25, 0.13), (x, -0.1, 0.1), 3, 8)
    d.tube([(-0.45, 0, 1.2), (-0.62, -0.35, 0.95)], 0.13, 0, 6)
    d.tube([(0.45, 0, 1.2), (0.75, -0.3, 1.5)], 0.13, 0, 6).ball(0.13, (0.77, -0.32, 1.55), 1, 6)
    if tool:
        d.tube([(0.78, -0.3, 1.2), (0.85, -0.4, 2.2)], 0.05, 2, 5).box(
            (0.5, 0.26, 0.26), (0.85, -0.4, 2.1), 3
        )
    return d


def crystals(seed, count=9):
    dice, c = np.random.RandomState(seed), Shape()
    for _ in range(count):
        a, lean, high = dice.rand() * math.tau, dice.rand() * 0.6, 0.6 + dice.rand() * 1.8
        r = 0.12 + high * 0.09
        c.lathe(
            [(r, 0), (r * 1.1, high * 0.72), (0.01, high)],
            6,
            (math.cos(a) * lean * 0.6, math.sin(a) * lean * 0.6, -0.1),
            0,
            False,
            a,
            lean,
        )
    return c


def hanging_roots(s, layer, look, spots, seed=1, ceiling=150):
    """The roots of Yggdrasil come down through the roof of the cave: thick
    where they enter it, forked and thin where they end. Spots are (column,
    distance, thickness, how deep they reach, how far they lean)."""
    dice = np.random.RandomState(seed)
    for column, far, thick, foot, lean in spots:
        shape = Shape()

        def grow(start, drop, side, r, left):
            t = np.linspace(0, 1, 26)
            twist = dice.rand(3) * 6
            line = np.stack(
                [
                    start[0] + side[0] * t + np.sin(t * 7 + twist[0]) * r * 1.3 * t,
                    start[1] + side[1] * t + np.sin(t * 5 + twist[1]) * r * 0.8 * t,
                    start[2] - drop * (t**0.9),
                ],
                1,
            )
            shape.tube(line, r * (1 - 0.86 * t) + 0.12, 0, 12)
            if left:
                for k in range(3):
                    i = 6 + int(dice.rand() * 4) + k * 5
                    way = (-1 if k % 2 else 1) * (0.5 + dice.rand() * 0.6)
                    grow(
                        line[i],
                        drop * (0.36 + 0.25 * dice.rand()),
                        (drop * 0.42 * way, drop * 0.1 * dice.randn()),
                        r * (1 - 0.86 * t[i]) * 0.66,
                        left - 1,
                    )

        grow((0, 0, ceiling), ceiling - foot, (lean, 0), thick, 2)
        x, y, _ = at(column, far)
        s.put(layer, s.mesh(shape, look), (x, y, 0), facing(column))
