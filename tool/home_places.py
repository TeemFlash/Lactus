"""The places round the meadow of Pixel Lands: a cottage, a windmill, a well, a
camp, a ruined tower, what lies buried under the turf, and what is far off.
Everything is drawn here, an art pixel at a time, in the colours of the
owner's picture; pixel_home.py sets it out."""

import numpy as np

INK = (32, 24, 30)
WOOD = [(206, 158, 104), (176, 126, 80), (146, 100, 64), (112, 74, 50), (80, 52, 40)]
DARK = [(128, 86, 58), (104, 68, 48), (82, 54, 42), (62, 42, 36), (46, 32, 32)]
ROOF = [(226, 116, 84), (196, 84, 64), (160, 62, 54), (124, 46, 48), (90, 34, 42)]
STONE = [(186, 190, 196), (150, 154, 162), (118, 122, 132), (90, 92, 104), (64, 66, 80)]
CLOTH = [(250, 240, 214), (226, 208, 172), (192, 170, 138), (150, 128, 108)]
LEAF = [(123, 227, 154), (70, 184, 102), (51, 160, 85), (31, 122, 60), (30, 85, 52)]
GOLD = [(255, 244, 168), (250, 206, 84), (214, 150, 48), (150, 94, 36)]
GLOW = [(255, 246, 190), (255, 214, 110), (244, 166, 70)]


class Page:
    """A picture to draw on; (0, 0) is its upper left corner."""

    def __init__(self, wide, tall, seed=0):
        self.art = np.zeros((tall, wide, 4), np.uint8)
        self.dice = np.random.RandomState(seed)

    def dot(self, x, y, color):
        x, y = int(x), int(y)
        if 0 <= y < self.art.shape[0] and 0 <= x < self.art.shape[1]:
            self.art[y, x] = (*color, 255)

    def box(self, x, y, wide, tall, color):
        for row in range(int(y), int(y + tall)):
            for column in range(int(x), int(x + wide)):
                self.dot(column, row, color)

    def line(self, x0, y0, x1, y1, color, thick=1):
        steps = int(max(abs(x1 - x0), abs(y1 - y0), 1))
        for k in range(steps + 1):
            x, y = round(x0 + (x1 - x0) * k / steps), round(y0 + (y1 - y0) * k / steps)
            self.box(x, y, thick, thick, color)

    def planks(self, x, y, wide, tall, tones=WOOD, across=True, step=4):
        """Boards, each of its own tone, lit at the upper edge."""
        for v in range(tall):
            for u in range(wide):
                a, b = (v, u) if across else (u, v)
                board = a // step
                tone = 1 + (board * 7 + 3) % 3 // 2
                if a % step == 0:
                    tone -= 1
                elif a % step == step - 1:
                    tone += 2
                elif (b * 5 + board * 11) % 17 < 2:
                    tone += 1
                if (b + board * 9) % 19 == 0:
                    tone += 1
                self.dot(x + u, y + v, tones[min(tone, 4)])

    def stones(self, x, y, wide, tall, tones=STONE, mask=None):
        """Rough blocks in courses out of line with each other."""
        for v in range(tall):
            for u in range(wide):
                if mask and not mask(u, v):
                    continue
                course = v // 5
                at = u + (course * 5) % 9 + (course % 2) * 2
                tone = 1 + (at // 8 * 3 + course * 5) % 3 // 2
                if v % 5 == 0 or at % 8 == 0:
                    tone = 3 if v % 5 == 0 and at % 8 == 0 else 0 if v % 5 == 0 else tone
                if v % 5 == 4 or at % 8 == 7:
                    tone = 4
                # Round off towards the shaded side.
                if u > wide * 0.72:
                    tone += 1
                self.dot(x + u, y + v, tones[min(tone, 4)])

    def outline(self, color=INK):
        """A dark line round everything, inside the page."""
        solid = self.art[..., 3] > 0
        near = np.zeros_like(solid)
        near[1:] |= solid[:-1]
        near[:-1] |= solid[1:]
        near[:, 1:] |= solid[:, :-1]
        near[:, :-1] |= solid[:, 1:]
        self.art[near & ~solid] = (*color, 255)
        return self.art


def window(page, x, y, wide=7, tall=8):
    page.box(x - 1, y - 1, wide + 2, tall + 2, DARK[3])
    for v in range(tall):
        for u in range(wide):
            page.dot(x + u, y + v, GLOW[min(2, (u + v) * 3 // (wide + tall))])
    page.box(x + wide // 2, y, 1, tall, DARK[2])
    page.box(x, y + tall // 2, wide, 1, DARK[2])
    page.box(x - 2, y + tall + 1, wide + 4, 1, WOOD[0])


def cottage():
    """A home of boards on a stone footing, under a shingled roof."""
    p = Page(66, 64, 1)
    p.planks(9, 32, 48, 24)
    for x in (9, 31, 54):
        p.planks(x, 32, 3, 24, DARK, across=False, step=3)
    p.stones(8, 56, 50, 8)
    # The chimney, and the roof in rows of shingles.
    p.stones(44, 4, 8, 20)
    p.box(43, 3, 10, 2, STONE[1])
    for v in range(24):
        half = 7 + v * 1.05
        for u in range(int(33 - half), int(33 + half) + 1):
            row = v // 4
            edge = v % 4 == 3
            seam = (u + row * 3) % 6 == 0
            tone = 1 + (u // 6 + row * 2) % 2
            tone = tone + 2 if edge else 3 if seam else tone - (v % 4 == 0)
            p.dot(u, 9 + v, ROOF[max(0, min(4, tone + (u > 46)))])
    p.box(25, 7, 17, 2, ROOF[0])
    p.box(7, 33, 52, 1, INK)
    p.box(9, 34, 48, 2, WOOD[4])
    # A round window under the ridge.
    for y in range(-4, 5):
        for x in range(-4, 5):
            d = x * x + y * y
            if d <= 18:
                p.dot(33 + x, 23 + y, DARK[2] if d > 9 or x == 0 or y == 0 else GLOW[1])
    window(p, 16, 40, 9, 8)
    window(p, 46, 40, 6, 8)
    # Flowers in the box under the window, ivy up the corner.
    p.box(14, 50, 13, 2, DARK[1])
    for x, c in ((15, (240, 96, 110)), (18, GOLD[1]), (21, (232, 139, 184)), (24, (240, 96, 110))):
        p.dot(x, 48, c)
        p.dot(x + 1, 48, c)
        p.dot(x, 49, LEAF[1])
        p.dot(x + 1, 49, LEAF[3])
    for k in range(26):
        x, y = 55 + p.dice.randint(-1, 4), 34 + p.dice.randint(0, 24)
        p.box(x, y, 2, 2, LEAF[1 + p.dice.randint(3)])
    # The door with its lantern, and a step.
    p.box(33, 40, 11, 17, DARK[4])
    p.planks(34, 41, 9, 16, [(122, 176, 168), (84, 142, 140), (62, 112, 116), (46, 84, 92), (34, 60, 70)], False, 3)
    p.dot(41, 49, GOLD[0])
    p.box(31, 57, 15, 3, STONE[0])
    p.box(31, 59, 15, 1, STONE[3])
    p.box(28, 39, 3, 1, DARK[4])
    p.box(28, 40, 3, 4, GLOW[0])
    return p.outline()


def windmill():
    """A tapering tower of planks and stone with four sails of cloth."""
    p = Page(74, 96, 2)
    cx, hub = 37, 32
    for v in range(66):
        half = 9 + v * 0.11
        for u in range(int(cx - half), int(cx + half) + 1):
            board = (u - cx + 40) // 4
            tone = 1 + board % 2
            if (u - cx + 40) % 4 == 3:
                tone += 1
            if v % 13 == 12:
                tone = 4
            tone += (u - cx) > half * 0.45
            p.dot(u, 30 + v, WOOD[min(4, tone)])
    p.stones(cx - 17, 80, 35, 16)
    for v in range(14):
        half = 2 + v * 0.8
        for u in range(int(cx - half), int(cx + half) + 1):
            p.dot(u, 17 + v, ROOF[min(4, 1 + (v % 4 == 3) * 2 + (u > cx + half * 0.4))])
    window(p, cx - 3, 50, 5, 6)
    p.box(cx - 5, 68, 11, 28, DARK[4])
    p.planks(cx - 4, 69, 9, 27, DARK, False, 3)
    p.dot(cx + 2, 82, GOLD[0])
    p.outline()
    # The sails stand aslant; each is a lattice with its cloth.
    for turn in range(4):
        a = np.radians(28 + turn * 90)
        dx, dy = np.cos(a), np.sin(a)
        for r in np.arange(0, 35, 0.4):
            for w in np.arange(-1, 8, 0.4):
                if w >= 1 and r < 7:
                    continue
                x, y = cx + dx * r - dy * w, hub + dy * r + dx * w
                rim = w < 0.6 or w > 7 or r > 34 or (w >= 1 and r < 7.8)
                rib = int(r) % 7 == 0
                color = DARK[2] if rim else DARK[1] if rib else CLOTH[int(w > 4.5) + int(turn in (1, 2))]
                p.dot(round(x), round(y), color)
    p.box(cx - 2, hub - 2, 5, 5, DARK[4])
    p.box(cx - 1, hub - 1, 3, 3, GOLD[1])
    return p.art


def well():
    p = Page(26, 34, 3)
    for v in range(8):
        half = 3 + v * 1.25
        for u in range(int(13 - half), int(13 + half) + 1):
            p.dot(u, 2 + v, ROOF[min(4, 1 + (v % 3 == 2) * 2 + (u > 17))])
    p.box(5, 10, 2, 13, WOOD[2])
    p.box(19, 10, 2, 13, WOOD[3])
    p.box(6, 12, 14, 2, DARK[1])
    p.box(12, 14, 1, 5, CLOTH[2])
    p.planks(10, 19, 6, 5, WOOD, False, 2)
    p.box(10, 19, 6, 1, STONE[3])
    p.stones(3, 23, 20, 11)
    p.box(2, 22, 22, 2, STONE[0])
    return p.outline()


def camp():
    """A tent of cloth, a fire with a pot over it, and a log to sit on."""
    p = Page(58, 30, 4)
    for v in range(24):
        half = 1 + v * 0.72
        for u in range(int(17 - half), int(17 + half) + 1):
            open_ = v > 8 and abs(u - 17) < (v - 8) * 0.36
            stripe = (u + 40) // 4 % 2
            tone = ((196, 70, 62), (226, 104, 80))[stripe] if u < 17 else ((160, 54, 56), (192, 82, 68))[stripe]
            p.dot(u, 6 + v, (60, 36, 40) if open_ else tone)
    p.line(15, 3, 19, 8, WOOD[3])
    p.line(19, 3, 15, 8, WOOD[2])
    p.line(38, 30, 42, 13, DARK[1])
    p.line(48, 30, 44, 13, DARK[2])
    p.line(38, 14, 48, 14, DARK[0])
    p.box(43, 15, 1, 3, STONE[3])
    p.box(40, 18, 7, 5, STONE[4])
    p.box(39, 18, 9, 1, STONE[2])
    p.outline()
    for x, y, c in ((41, 27, 2), (42, 25, 1), (43, 24, 1), (44, 25, 1), (45, 27, 2), (42, 27, 0), (43, 26, 0), (44, 27, 0)):
        p.box(x, y, 1, 30 - y, ((255, 240, 170), (255, 186, 70), (236, 104, 50))[c])
    p.box(40, 29, 7, 1, DARK[3])
    p.planks(51, 26, 7, 4, DARK, True, 4)
    return p.art


def tower():
    """What is left of a watch tower, with moss and a banner."""
    p = Page(40, 74, 5)

    def left(u, v):
        ragged = (14, 11, 12, 6, 3, 2, 4, 0, 1, 5, 9, 8, 13, 17, 16, 21)[min(15, u // 2)]
        return v >= ragged

    p.stones(5, 4, 30, 70, mask=left)
    p.box(13, 30, 5, 10, (36, 30, 44))
    p.box(14, 29, 3, 1, (36, 30, 44))
    p.box(12, 40, 7, 1, STONE[0])
    for v in range(20):
        half = 6 if v > 5 else 1 + v
        p.box(20 - half, 54 + v, half * 2, 1, (36, 30, 44))
    for x in (13, 26):
        p.box(x, 58, 1, 16, STONE[0])
    for k in range(70):
        u, v = p.dice.randint(5, 35), 73 - int(p.dice.rand() ** 2 * 50)
        if p.art[v, u, 3] and tuple(p.art[v, u, :3]) != (36, 30, 44):
            p.box(u, v, 2, 1, LEAF[2 + p.dice.randint(3)])
    for u in range(5, 35):
        above = np.where(p.art[:, u, 3])[0][0]
        p.dot(u, above, LEAF[1])
        if u % 3:
            p.dot(u, above + 1, LEAF[3])
    for v in range(20):
        wave = (v // 4) % 2
        p.box(25 + wave, 26 + v, 7 if v < 16 else 7 - (v - 16) * 2, 1, ((70, 118, 196), (52, 92, 164))[wave])
    p.box(28, 32, 2, 6, GOLD[1])
    p.box(26, 34, 6, 2, GOLD[1])
    p.box(24, 25, 10, 1, DARK[2])
    return p.outline()


def burrow(wide, tall, seed, rim, back):
    """A hollow under the turf: a ragged oval with a flat floor."""
    p = Page(wide, tall, seed)
    bumps = p.dice.rand(9) * 0.34
    floor = tall - 4
    for v in range(tall):
        for u in range(wide):
            x, y = (u - wide / 2 + 0.5) / (wide / 2), (v - floor * 0.62) / (floor * 0.62)
            angle = (np.arctan2(y, x) / (2 * np.pi) % 1) * 9
            k = int(angle)
            edge = 1 - np.interp(angle - k, [0, 1], [bumps[k], bumps[(k + 1) % 9]])
            d = np.hypot(x, y) if v < floor else 9
            if d < edge - 0.16:
                grain = (u * 7 + v * 13) % 11 < 2
                p.dot(u, v, back[1 if grain else 0])
            elif d < edge:
                p.dot(u, v, rim[int(v > tall * 0.4) + int((u + v) % 5 == 0)])
    for u in range(wide):
        column = np.where(p.art[:, u, 3])[0]
        if len(column) and column[-1] >= floor - 3:
            p.box(u, column[-1] + 1, 1, floor - column[-1], rim[0])
            p.dot(u, floor, rim[0])
            p.dot(u, floor + 1, rim[2])
    return p, floor


SOIL = [(148, 109, 80), (119, 87, 63), (76, 57, 43)]


def mushroom_cave():
    """Mushrooms that shine blue in the dark."""
    p, floor = burrow(84, 40, 6, [(72, 92, 178), (54, 66, 140), (38, 44, 98)], [(20, 20, 46), (30, 32, 70)])
    for x, tall, cap in ((20, 9, 5), (33, 15, 8), (47, 7, 4), (58, 12, 6), (68, 6, 3)):
        p.box(x, floor - tall, 2, tall, (176, 204, 240))
        p.box(x + 1, floor - tall, 1, tall, (118, 146, 208))
        for v in range(cap // 2 + 1):
            half = cap - (cap // 2 - v) * 2 + 1
            for u in range(-half, half + 1):
                c = (150, 236, 255) if v == 0 or u < -half // 2 else (70, 166, 246) if v < cap // 2 else (44, 104, 206)
                p.dot(x + u, floor - tall - cap // 2 + v, c)
        p.dot(x - cap // 2, floor - tall - 1, (255, 255, 255))
    for _ in range(18):
        x, y = p.dice.randint(14, 72), p.dice.randint(8, floor)
        if tuple(p.art[y, x, :3]) in ((20, 20, 46), (30, 32, 70)):
            p.dot(x, y, (120, 220, 255))
    return p.art


def treasure():
    """A chest of gold by lantern light."""
    p, floor = burrow(62, 36, 9, SOIL, [(44, 32, 32), (56, 42, 38)])
    p.box(20, 5, 1, 7, STONE[3])
    for r, c in ((7, (78, 56, 40)), (5, (110, 78, 48))):
        for v in range(-r, r + 1):
            for u in range(-r, r + 1):
                if u * u + v * v <= r * r and p.art[min(floor, max(0, 14 + v)), 20 + u, 3]:
                    p.dot(20 + u, 14 + v, c)
    p.box(18, 11, 5, 1, STONE[4])
    p.box(19, 12, 3, 5, GLOW[0])
    p.box(18, 17, 5, 1, STONE[4])
    p.planks(32, floor - 7, 15, 7, WOOD, True, 4)
    p.planks(32, floor - 15, 15, 4, DARK, True, 4)
    for x in (32, 38, 46):
        p.box(x, floor - 7, 1, 7, GOLD[2])
    for k in range(15):
        high = 2 + int(2.2 * np.sin(k / 14 * np.pi))
        p.box(32 + k, floor - 7 - high, 1, high, GOLD[(k * 5) % 3])
    p.dot(36, floor - 11, (255, 255, 255))
    p.box(41, floor - 11, 2, 2, (224, 70, 84))
    for x in (27, 29, 49, 51, 24):
        p.box(x, floor - 1, 2, 1, GOLD[x % 3])
    return p.art


def fossil():
    """The bones of a great lizard in the soil."""
    p = Page(74, 30, 8)
    bone, mid, shade = (236, 224, 190), (200, 184, 150), (146, 128, 104)
    for k in range(52):  # the spine, from the neck to the tip of the tail
        x, y = 16 + k, 9 + 3.4 * np.sin(k / 9.0 + 0.6)
        p.dot(x, y, bone if k % 3 else mid)
        if k < 44 and k % 3:
            p.dot(x, y + 1, shade)
        if 6 < k < 30 and k % 4 == 0:
            long = 11 - abs(k - 17) * 0.45
            for v in range(int(long)):
                p.dot(x - v * 0.25 + (v / 5) ** 2, y + 2 + v, bone if v < long * 0.6 else mid)
    for v, row in enumerate(("..bbbbb...", ".bbbbbbbb.", "bb..bbbbbb", "bb..bbbbbb", "bbbbbbbbb.", "b.b.b.bbb.", "..........", "bbbbbbbb..", ".b.b.bbb..")):
        for u, c in enumerate(row):
            if c == "b":
                p.dot(6 + u, 8 + v, bone if v < 4 else mid)
    for x, y in ((26, 14), (46, 12)):
        p.line(x, y, x - 3, y + 7, mid, 2)
        p.line(x - 3, y + 7, x, y + 13, bone)
        p.box(x - 1, y + 13, 5, 1, mid)
    return p.art


def ore(seed, tones, wide=20, tall=14):
    """A vein: lumps close together, each with a light edge."""
    p = Page(wide, tall, seed)
    for _ in range(9):
        x = wide / 2 + p.dice.randn() * wide / 6
        y = tall / 2 + p.dice.randn() * tall / 6
        p.box(x - 1, y - 1, 4, 3, tones[2])
        p.box(x - 1, y - 1, 3, 2, tones[1])
        p.dot(x - 1, y - 1, tones[0])
    return p.art


def balloon():
    """A balloon of cloth on a journey of its own."""
    p = Page(40, 62, 7)
    bands = [(238, 96, 80), (252, 226, 168), (70, 136, 206), (252, 226, 168)]
    for v in range(40):
        t = v / 39
        half = 18 * np.sin(np.pi * min(1, 0.16 + t * 0.62)) if t < 0.55 else 18 - (t - 0.55) * 30
        for u in range(int(-half), int(half) + 1):
            band = bands[int((u / (half + 0.5) * 0.98 + 1) * 3.5) % 4]
            light = 1.08 if u < -half * 0.3 else 0.78 if u > half * 0.5 else 0.94
            light -= 0.16 * (v > 32)
            p.dot(20 + u, 1 + v, tuple(int(min(255, c * light)) for c in band))
    p.line(16, 41, 16, 51, DARK[2])
    p.line(24, 41, 24, 51, DARK[2])
    p.box(19, 42, 3, 2, GLOW[1])
    p.planks(15, 51, 11, 8, WOOD, True, 3)
    p.box(14, 50, 13, 2, WOOD[0])
    return p.outline((46, 40, 66))


def far_hills(wide, tall, first, last):
    """Two ranges of hills and a wood far off, which rise out of the plain at
    [first] and go down again at [last]."""
    page = np.zeros((tall, wide, 4), np.uint8)
    dice = np.random.RandomState(21)
    ranges = (
        (330, 34, ((140, 200, 232), (126, 188, 226)), ((3, 1.1), (5, 0.4), (9, 2.0))),
        (356, 24, ((118, 196, 196), (102, 182, 186)), ((4, 2.6), (7, 1.7), (13, 0.3))),
    )
    for base, high, (light, dark), waves in ranges:
        for x in range(first, last):
            fade = min(1, (x - first) / 90, (last - x) / 90)
            t = x / wide * 2 * np.pi
            up = sum(np.sin(t * k + s) / (i + 1.3) for i, (k, s) in enumerate(waves))
            top = int(base - high * up * 0.7 + (1 - fade) * 110)
            slope = sum(np.cos(t * k + s) * k / (i + 1.3) for i, (k, s) in enumerate(waves))
            for y in range(max(0, top), tall):
                shade = slope > 1.5 - (y - top) * 0.05 and ((x + y) % 2 or slope > 3)
                page[y, x] = (*(dark if shade else light), 255)
    # The wood in front: round crowns, no two the same.
    x = first + 50
    while x < last - 50:
        r = dice.randint(4, 9)
        y = 388 - dice.randint(0, 9)
        for v in range(-r, 60):
            for u in range(-r, r + 1):
                if u * u + v * v <= r * r or (v > 0 and abs(u) < r):
                    if y + v < tall:
                        lit = v < 0 and u + v < -r * 0.5
                        page[y + v, (x + u) % wide] = (*((104, 196, 152) if lit else (84, 176, 142)), 255)
        x += r + dice.randint(1, 6)
    return page
