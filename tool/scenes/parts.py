"""Things that stand in more than one scene of tool/scenes."""

import math

import numpy as np

from kit import Shape, at, beside, noise, rough


def pillar(high, r, fluted=20, base=True):
    """A Doric column with its capital."""
    shape = Shape()
    if base:
        shape.box((r * 2.5, r * 2.5, r * 0.4))
    profile = [
        (r * (1 - 0.2 * t + 0.03 * math.sin(t * math.pi)), high * (0.02 + 0.9 * t))
        for t in np.linspace(0, 1, 5)
    ]
    shape.lathe(profile, fluted * 2, flutes=fluted, smooth=False)
    shape.lathe([(r * 0.8, high * 0.92), (r * 1.2, high * 0.965)], 20)
    return shape.box((r * 2.6, r * 2.6, high * 0.04), (0, 0, high * 0.96))


def temple(
    front=6,
    side=10,
    high=8.0,
    stone=0,
    roof=1,
    gold=2,
    dark=3,
    bands=(4, 5),
    door=6,
    steps=3,
    ruined=(),
):
    """A Greek temple; its front looks along -Y. Columns stand high units tall.
    ruined names columns of the front that are broken."""
    shape = Shape()
    r = high * 0.095
    gap = high * 0.43
    wide, deep = gap * (front - 1), gap * (side - 1)
    lift = 0
    for step in range(steps):
        more = r * 2.6 + (steps - step) * high * 0.07
        shape.box((wide + more * 2, deep + more * 2, high * 0.07), (0, 0, lift), stone)
        lift += high * 0.07
    post = pillar(high, r)
    for i in range(front):
        for j in range(side):
            if 0 < i < front - 1 and 0 < j < side - 1:
                continue
            place = (i * gap - wide / 2, j * gap - deep / 2, lift)
            if j == 0 and i in ruined:
                shape.lathe([(r, 0), (r * 0.95, high * 0.3)], 40, place, stone, False, flutes=20)
            else:
                shape.join(post, place, look=stone)
    # The hall within, with its door.
    shape.box((wide - gap * 1.2, deep - gap * 1.6, high), (0, gap * 0.25, lift), dark)
    face = -deep / 2 + gap * 1.05 - 0.02 * high
    shape.box((gap * 0.95, 0.06 * high, high * 0.72), (0, face, lift), door)
    top = lift + high
    out = r * 1.5
    shape.box((wide + out * 2, deep + out * 2, high * 0.1), (0, 0, top), stone)
    shape.box((wide + out * 1.9, deep + out * 1.9, high * 0.1), (0, 0, top + high * 0.1), bands[0])
    blocks = (front - 1) * 2 + 1
    for i in range(blocks):
        for y in (-deep / 2 - out, deep / 2 + out):
            shape.box(
                (gap * 0.2, high * 0.04, high * 0.1),
                (i * gap / 2 - wide / 2, y, top + high * 0.1),
                bands[1],
            )
    for j in range((side - 1) * 2 + 1):
        for x in (-wide / 2 - out, wide / 2 + out):
            shape.box(
                (high * 0.04, gap * 0.2, high * 0.1),
                (x, j * gap / 2 - deep / 2, top + high * 0.1),
                bands[1],
            )
    top += high * 0.2
    half, rise = wide / 2 + out * 1.7, (wide / 2 + out) * 0.34
    shape.box((half * 2, deep + out * 3.4, high * 0.05), (0, 0, top), stone)
    top += high * 0.05
    end = deep / 2 + out * 1.7
    shape.slab(
        [(-half * 0.94, 0), (half * 0.94, 0), (0, rise * 0.94)], deep + out * 2, (0, 0, top), dark
    )
    slope = high * 0.07
    for way in (-1, 1):
        points = [(way * half, y, top + z) for y in (-end, end) for z in (0, slope)]
        points += [(0, y, top + rise + z) for y in (-end, end) for z in (0, slope)]
        faces = [(0, 1, 5, 4), (2, 6, 7, 3), (1, 3, 7, 5), (0, 4, 6, 2), (0, 2, 3, 1)]
        shape.add(points, faces, roof)
    # Figures in the gable, and ornaments on its corners.
    for i in range(-4, 5):
        tall = rise * 0.8 * (1 - abs(i) / 5) + high * 0.02
        shape.ball(
            (gap * 0.13, high * 0.05, tall * 0.5),
            (i * half * 0.18, -deep / 2 - out * 1.05, top + tall * 0.5),
            gold,
            8,
        )
    for x, z in ((-half, slope), (0, rise + slope), (half, slope)):
        for y in (-end, end):
            shape.lathe(
                [(r * 0.2, 0), (r * 0.8, r * 0.9), (r * 0.3, r * 1.7), (0.01, r * 2.7)],
                8,
                (x, y, top + z),
                gold,
            )
    return shape


def trunk(high, r, seed, lean=0.1, roots=7, look=0, spread=2.4):
    """A trunk that flares into roots and bends a little."""
    shape = Shape()
    dice = np.random.RandomState(seed)
    t = np.linspace(0, 1, 14)
    bend = dice.rand(2) * 6
    path = np.stack(
        [
            np.sin(t * 3 + bend[0]) * high * lean * t,
            np.cos(t * 2.4 + bend[1]) * high * lean * t,
            t * high,
        ],
        1,
    )
    path -= path[0]
    shape.tube(path, r * (1 - 0.45 * t + 0.5 * np.exp(-t * 14)), look, 14)
    for k in range(roots):
        way = (k + dice.rand() * 0.6) / roots * math.tau
        s = np.linspace(0, 1, 8)
        out = r * (0.5 + s * spread * (0.8 + dice.rand() * 0.5))
        z = r * 1.9 * (1 - s) ** 2.2 - r * 0.12
        turn = way + np.sin(s * 3) * 0.2
        shape.tube(
            np.stack([np.cos(turn) * out, np.sin(turn) * out, z], 1), r * (0.42 - 0.34 * s), look, 8
        )
    return shape, path


def boughs(shape, path, reach, seed, count=9, look=0, thick=0.3, up=0.5, start=0.45, forks=3):
    """Boughs from the upper part of a trunk; returns their ends."""
    dice, ends = np.random.RandomState(seed), []

    def grow(root, way, long, r, left):
        t = np.linspace(0, 1, 7)[:, None]
        sag = np.array((0, 0, long * up * 0.5)) * t**1.6
        swing = np.cross(way, (0, 0, 1)) * np.sin(t * 3 + dice.rand() * 6) * long * 0.07
        line = root + way * long * t + sag + swing * t
        shape.tube(line, r * (1 - 0.62 * t[:, 0]), look, 7)
        if left:
            for _ in range(forks):
                turn = way + dice.randn(3) * (0.55, 0.55, 0.35)
                grow(
                    line[-1 - dice.randint(2)],
                    turn / np.linalg.norm(turn),
                    long * (0.5 + dice.rand() * 0.25),
                    r * 0.42,
                    left - 1,
                )
        else:
            ends.append(line[-1])

    r = np.linalg.norm(path[-1] - path[0]) * 0.1 * thick / 0.3
    for k in range(count):
        t = start + (1 - start) * (k + 0.5) / count
        root = np.array([np.interp(t, np.linspace(0, 1, len(path)), path[:, i]) for i in range(3)])
        turn = k * 2.4 + dice.rand()
        way = np.array((math.cos(turn), math.sin(turn), 0.15 + 0.9 * (t - start) / (1 - start)))
        grow(
            root,
            way / np.linalg.norm(way),
            reach * (1.15 - 0.45 * t) * (0.8 + dice.rand() * 0.4),
            r,
            1,
        )
    return np.array(ends)


def leaves(ends, clump, count, size, seed, colors, flat=0.7, light=(0, 0, 1)):
    """Leaf cards in clumps about the ends: a shape and its tints. colors run
    from the shade to the light."""
    dice = np.random.RandomState(seed)
    which = dice.randint(len(ends), size=count)
    way = dice.randn(count, 3)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    out = (
        way
        * (dice.rand(count, 1) ** 0.4)
        * (1, 1, flat)
        * clump
        * (0.7 + 0.6 * dice.rand(len(ends))[which])[:, None]
    )
    middle = ends[which] + out
    side = dice.randn(count, 3)
    side -= way * (side * way).sum(1, keepdims=True) * 0.7
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    other = np.cross(way + dice.randn(count, 3) * 0.5, side)
    other /= np.linalg.norm(other, axis=1, keepdims=True)
    wide = size * (0.6 + dice.rand(count, 1) * 0.8)
    corners = np.stack(
        [
            middle + side * wide,
            middle + other * wide * 0.6,
            middle - side * wide,
            middle - other * wide * 0.6,
        ],
        1,
    )
    shape = Shape().add(corners.reshape(-1, 3), np.arange(count * 4).reshape(-1, 4).tolist())
    lit = 0.5 + 0.4 * (out @ np.asarray(light, float)) / clump + dice.randn(count) * 0.16
    colors = np.asarray(colors)
    tint = np.stack(
        [
            np.interp(np.clip(lit, 0, 1), np.linspace(0, 1, len(colors)), colors[:, k])
            for k in range(3)
        ],
        1,
    )
    return shape, np.repeat(tint, 4, 0)


def conifer(high, seed, look=0, wood=1, tiers=9):
    """A fir."""
    dice, shape = np.random.RandomState(seed), Shape()
    shape.lathe([(high * 0.025, 0), (high * 0.006, high)], 6, look=wood)
    for k in range(tiers):
        t = k / tiers
        z, r = high * (0.12 + 0.86 * t), high * 0.24 * (1 - t) ** 0.85 + high * 0.015
        n = 11
        for i in range(n):
            way = (i + dice.rand() * 0.7) / n * math.tau
            long = r * (0.8 + 0.4 * dice.rand())
            tip = (math.cos(way) * long, math.sin(way) * long, z - long * 0.35)
            for s in (-0.22, 0.22):
                spot = (
                    math.cos(way + s) * long * 0.62,
                    math.sin(way + s) * long * 0.62,
                    z - long * 0.1,
                )
                shape.add([(0, 0, z + high * 0.05), spot, tip], [(0, 1, 2)], look)
    return shape


def boulder(size, seed, look=0, detail=26, jag=0.35):
    """A rock."""
    way = np.linspace(0, math.tau, detail + 1)[None]
    lift = np.linspace(0.001, math.pi, detail // 2)[:, None]
    x, y, z = (
        np.cos(way) * np.sin(lift),
        np.sin(way) * np.sin(lift),
        np.cos(lift) * np.ones_like(way),
    )
    bulge = 1 + rough(x * 1.6 + z * 1.1 + 5, y * 1.6 - z * 1.3 + 9, seed, 4) * jag
    bulge = np.round(bulge * 9) / 9 * 0.5 + bulge * 0.5
    return Shape().sheet(
        np.dstack([x * bulge, y * bulge, z * bulge]) * np.asarray(size), look, False
    )


def cliff(height, r, seed, look=0, sides=60, rows=26, jag=0.22, foot=1.5, top=0.7):
    """A crag with ledges: a column of rock with a flat head."""
    way = np.linspace(0, math.tau, sides + 1)[None]
    t = np.linspace(0, 1, rows)[:, None]
    wide = foot + (top - foot) * t**0.7
    crag = rough(np.cos(way) * 1.8 + 3, np.sin(way) * 1.8 + t * 1.3 + 3, seed, 5) * jag
    ledge = (np.round(t * 7) / 7 - t) * 0.5
    out = r * (wide + crag * (1.25 - t) + ledge)
    out[-1] = 0
    z = height * np.minimum(t * (1 + 1 / (rows - 2)), 1) * np.ones_like(way)
    return Shape().sheet(np.dstack([np.cos(way) * out, np.sin(way) * out, z]), look, False)


def person(high, robe=0, skin=1, arm=None, staff=None, gold=2, sit=False):
    """A standing figure in a long robe, to be melted into one. arm lifts the
    right arm by so many radians; staff is its length."""
    s, h = Shape(), high / 7.5
    if sit:
        s.ball((h * 1.1, h * 1.3, h * 0.9), (0, -h * 0.5, h * 2.6), robe)
        s.lathe([(h * 1.0, 0), (h * 0.85, h * 2.6)], 12, (0, -h * 1.3, 0), robe)
        low = h * 2.6
    else:
        s.lathe(
            [(h * 1.05, 0), (h * 0.8, h * 1.8), (h * 0.72, h * 3.6), (h * 0.75, h * 4.2)],
            14,
            look=robe,
        )
        low = h * 4.0
    s.ball((h * 0.95, h * 0.62, h * 1.25), (0, 0, low + h * 1.1), robe)
    s.ball((h * 0.3, h * 0.3, h * 0.5), (0, 0, low + h * 2.4), skin)
    s.ball((h * 0.42, h * 0.48, h * 0.58), (0, -h * 0.05, low + h * 3.05), skin)
    shoulder = low + h * 1.85
    lift = arm if arm is not None else -1.2
    for side, up in ((1, lift), (-1, -1.25)):
        elbow = np.array(
            (side * h * (0.9 + 0.9 * math.cos(up)), -h * 0.2, shoulder + h * 1.4 * math.sin(up))
        )
        hand = elbow + np.array((side * h * 0.35, -h * 0.8, h * (0.9 if up > -0.3 else 0.2)))
        s.tube([(side * h * 0.85, 0, shoulder), elbow, hand], (h * 0.3, h * 0.25, h * 0.2), skin)
        if side == 1 and staff:
            s.tube([(hand[0], hand[1], 0), (hand[0], hand[1], staff)], h * 0.12, gold, 6)
    return s


def grass(places, high, seed, colors, wide=0.05, blades=5):
    """Tufts of grass or reeds: a shape and its tints."""
    dice = np.random.RandomState(seed)
    places = np.repeat(np.asarray(places, float), blades, 0)
    n = len(places)
    turn = dice.rand(n) * math.tau
    side = np.stack([np.cos(turn), np.sin(turn), np.zeros(n)], 1) * wide
    tall = high * (0.5 + dice.rand(n) * 0.8)
    root = places + np.stack([dice.randn(n), dice.randn(n), np.zeros(n)], 1) * high * 0.2
    tip = root + np.stack([dice.randn(n) * 0.3, dice.randn(n) * 0.3, np.ones(n)], 1) * tall[:, None]
    points = np.stack([root - side, root + side, tip], 1).reshape(-1, 3)
    colors = np.asarray(colors)
    tint = (
        np.repeat(colors[dice.randint(len(colors), size=n)], 3, 0)
        * np.tile((0.55, 0.55, 1.1), n)[:, None]
    )
    return Shape().add(points, np.arange(n * 3).reshape(-1, 3).tolist()), tint


def crag_on(s, layer, rock, green, column, far, top, r, seed, down=95):
    """A crag with a flat green head this high above the eye, and lower
    shoulders of rock about it; returns its place."""
    dice = np.random.RandomState(seed)

    def column_of_rock(x, y, top, r, seed, wide=1.5):
        shape = cliff(top + down, r, seed, jag=0.3, foot=wide, top=0.84)
        s.put(layer, s.mesh(shape, rock), beside(column, far, x, y, -down))
        cap = Shape().lathe(
            [(r * 0.86, -3.4), (r * 0.96, -1.6), (r * 0.92, 0.3), (r * 0.6, 0.8)], 40
        )
        s.put(layer, s.mesh(cap, green), beside(column, far, x, y, top - 0.6))

    column_of_rock(0, 0, top, r, seed)
    side = 1 if seed % 2 else -1
    for k, (out, low, size) in enumerate(
        ((0.95, 0.42, 0.5), (1.45, 0.95, 0.34), (-0.98, 0.75, 0.42))
    ):
        column_of_rock(
            side * out * r * (0.9 + dice.rand() * 0.2),
            r * (0.25 + 0.35 * dice.rand()),
            top - r * low * (0.8 + dice.rand() * 0.5) - 6,
            r * size,
            seed + k + 40,
            1.9,
        )
    return at(column, far, top)


def disc(shape, r, thick, place, look, sides=20):
    """A round slab that stands upright, its face at this place towards -Y."""
    return shape.lathe([(r, 0), (r, thick)], sides, place, look, False, math.pi / 2, math.pi / 2)


def galleon(seed=1, torn=0.0, sails=True, brace=0.95):
    """A three-master, 40 long, its bow towards +X and its waterline at 0.
    Looks: planks, trim, sail, dark, light, flag. torn is the share of the
    sails that is gone; the yards are braced round so that they show."""
    dice, s = np.random.RandomState(seed), Shape()

    def beam(t):
        bow = min(max((t - 0.25) / 0.75, 0), 1)
        return 4.7 * math.sqrt(max(1 - bow**2.2, 0)) * (0.8 + 0.2 * min((t + 1) / 0.5, 1)) + 0.08

    def rim(t):
        high = 4.6 + 1.5 * t * t
        return high + (3.6 if t < -0.52 else 0) + (1.7 if t < -0.8 else 0) + (1.5 if t > 0.6 else 0)

    hull, rails = [], ([], [])
    for t in np.linspace(-1, 1, 61):
        b, r = beam(t), rim(t)
        x = t * 20 + max(0, t - 0.8) * 8
        hull.append(
            [(x, b * math.sin(a), r - (r + 1.5) * math.cos(a) ** 0.8) for a in np.linspace(-1.57, 1.57, 17)]
        )
        for k, side in enumerate((-1, 1)):
            rails[k].append((x, side * b, r))
    s.sheet(np.array(hull), 0, False)
    for rail in rails:
        s.tube(rail, 0.24, 1, 6)
        s.tube([(x, y * 1.03, 3.7 + 1.2 * (x / 20) ** 2) for x, y, _ in rail], 0.17, 1, 5)
    # The stern with its lit cabin, and lit windows along the side of it.
    b = beam(-1)
    s.box((0.5, b * 2, 7.6), (-20, 0, 3.4), 0)
    for z in (5.4, 8.3):
        for y in np.linspace(-0.62, 0.62, 4):
            s.box((0.3, b * 0.3, 1.5), (-20.3, y * b, z), 4)
    for side in (-1, 1):
        for x in (-18.4, -16.2, -14.0):
            s.box((1.2, 0.3, 1.3), (x, side * (beam(x / 20) + 0.02), 6.3), 4)
        for k in range(8):
            x = -11.5 + k * 3.1
            s.box((1.3, 0.35, 1.2), (x, side * (beam(x / 20) * 0.985), 2.0 + 0.6 * (x / 20) ** 2), 3)
    s.lathe([(0.2, 0), (0.7, 0.5), (0.7, 1.4), (0.1, 2.0)], 8, (-20.4, 0, 12.0), 4)
    s.tube([(18, 0, 6.6), (30, 0, 11.8)], (0.45, 0.2), 1, 7)
    for x, high, wide in ((-11.5, 25, 5.6), (0.5, 32, 7.4), (12, 27, 6.4)):
        s.tube([(x, 0, 2), (x, 0, high * 0.6), (x, 0, high)], (0.5, 0.4, 0.18), 1, 8)
        s.lathe([(0.7, 0), (1.2, 0.9)], 10, (x, 0, high * 0.66), 1, False)
        way = np.array((math.cos(math.pi / 2 - brace), -math.sin(math.pi / 2 - brace), 0))
        ahead = np.array((-way[1], way[0], 0))
        levels = (0.36, 0.64, 0.91)
        for k, level in enumerate(levels):
            half, z = wide * (1 - 0.22 * k), high * level
            root = np.array((x, 0, z))
            s.tube([root - way * half, root + way * half], 0.2, 1, 6)
            if not sails or k == 0:
                continue
            low = high * levels[k - 1] + 0.5
            u, v = np.meshgrid(np.linspace(-1, 1, 19), np.linspace(0, 1, 15))
            wider = half * (0.93 + 0.2 * v)
            belly = 0.35 + 2.0 * np.sin(v * math.pi * 0.85) * (1 - 0.55 * u * u)
            grid = root + way * (u * wider)[..., None] + ahead * belly[..., None]
            grid[..., 2] = z - v * (z - low)
            # Rags hang down from what is left, longer here and shorter there.
            left = 1.02 - torn * (0.2 + 1.1 * dice.rand(18) ** 1.5)
            for j in range(14):
                for i in range(18):
                    hole = torn and dice.rand() < torn * 0.13 and j > 2
                    if v[j, 0] > left[i] or hole:
                        continue
                    s.add([grid[j, i], grid[j, i + 1], grid[j + 1, i + 1], grid[j + 1, i]], [(0, 1, 2, 3)], 2)
        for side in (-1, 1):
            for dx in (-2.2, 2.2):
                s.tube([(x + dx, side * 4.2, 5), (x, 0, high * 0.68)], 0.07, 1, 4)
    for a, b_ in (((29, 0, 11.4), (12, 0, 25)), ((12, 0, 26), (0.5, 0, 30)), ((0.5, 0, 22), (-11.5, 0, 24))):
        s.tube([a, b_], 0.07, 1, 4)
    if sails:
        for a, low, top in ((27, (15, 9), (13, 22)), (23, (13, 8), (12.4, 17))):
            s.add([(a, 0.1, 10.6), (low[0], -0.8, low[1]), (top[0], 0, top[1])], [(0, 1, 2)], 2)
    u, v = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 4))
    s.sheet(np.dstack([0.5 - u * 4.6, np.sin(u * 6) * 0.35, 32 - v * 2.8 - u * 0.4]), 5)
    return s


def palm_tree(high, seed):
    """Looks: frond, trunk, nut."""
    rand = np.random.RandomState(seed)
    t = np.linspace(0, 1, 9)
    lean = (rand.rand(2) - 0.5) * high * 0.7
    path = np.stack([lean[0] * t**2, lean[1] * t**2, high * t], 1)
    shape = Shape().tube(path, high * (0.036 - 0.012 * t), 1, 7)
    for k in range(9):
        way = k / 9 * math.tau + rand.rand() * 0.4
        q = np.linspace(0, 1, 8)
        reach = high * (0.42 + 0.1 * rand.rand())
        mid = path[-1] + np.stack(
            [np.cos(way) * q * reach, np.sin(way) * q * reach, reach * (0.5 * q - 0.95 * q**2)], 1
        )
        side = np.array((-math.sin(way), math.cos(way), 0)) * high
        wide = (0.075 * np.sin(np.clip(q * 0.9 + 0.12, 0, 1) * math.pi))[:, None]
        drop = np.array((0, 0, -high * 0.05)) * (wide > 0)
        shape.sheet(np.stack([mid - side * wide + drop, mid, mid + side * wide + drop]), 0)
    for k in range(3):
        shape.ball(high * 0.035, path[-1] + ((k - 1) * high * 0.05, -0.2, -high * 0.05), 2, 7)
    return shape
