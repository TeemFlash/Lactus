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


def cone(p, x, y, half, tall, tones=ROOF):
    """A pointed roof in rows of shingles, its tip at (x, y)."""
    for v in range(tall):
        wide = half * (v + 1) / tall
        for u in range(int(x - wide), int(x + wide) + 1):
            row = v // 4
            tone = 1 + (u // 5 + row * 2) % 2
            tone += 2 if v % 4 == 3 else 0 if (u + row * 3) % 5 else 2
            p.dot(u, y + v, tones[max(0, min(4, tone - (v % 4 == 0) + (u > x + wide * 0.35)))])


def banner(p, x, y, color, long=11):
    p.box(x, y, 1, 14, DARK[3])
    for v in range(7):
        for u in range(long - (abs(v - 3) < 2) * 2):
            p.dot(x + 1 + u, y + v + (u // 4) % 2, color[0] if v < 5 - u % 3 // 2 else color[1])


RED, BLUE = ((214, 70, 62), (160, 42, 50)), ((66, 128, 214), (42, 88, 168))


def manor():
    """A large house of two floors: stone below, beams and plaster above, a
    gable to the front, a round tower at its side and a lean-to for wood."""
    p = Page(124, 122, 2)
    # The tower on the right.
    p.stones(88, 42, 24, 74)
    cone(p, 100, 10, 17, 33)
    banner(p, 100, 0, RED)
    p.box(86, 42, 28, 3, STONE[1])
    p.box(86, 45, 28, 1, STONE[4])
    window(p, 97, 54, 6, 10)
    window(p, 97, 84, 6, 10)
    # The ground floor in stone, the upper floor in plaster between beams.
    p.stones(10, 82, 78, 34)
    for v in range(34):
        for u in range(82):
            n = (u * 7 + v * 13 + u * v) % 23
            p.dot(8 + u, 48 + v, CLOTH[1 if n > 4 else 0 if n < 2 else 2] if u < 64 else CLOTH[2 if n > 3 else 3])
    for x in (8, 27, 47, 67, 86):
        p.planks(x, 48, 4, 34, DARK, across=False, step=4)
    for y in (46, 62, 79):
        p.planks(6, y, 86, 4, DARK, step=4)
    for x, way in ((12, 1), (52, -1), (71, 1)):
        p.line(x if way > 0 else x + 14, 66, x + 14 if way > 0 else x, 78, DARK[1], 2)
    # The long roof, and a gable that looks forward.
    for v in range(30):
        for u in range(int(14 - v * 0.42), int(84 + v * 0.42)):
            row = v // 4
            tone = 1 + (u // 6 + row * 2) % 2
            tone = tone + 2 if v % 4 == 3 else 3 if (u + row * 3) % 6 == 0 else tone - (v % 4 == 0)
            p.dot(u, 19 + v, ROOF[max(0, min(4, tone))])
    p.box(13, 17, 72, 3, ROOF[0])
    p.box(1, 48, 96, 2, INK)
    for v in range(28):
        for u in range(-v * 3 // 4 - 2, v * 3 // 4 + 3):
            edge = abs(u) > v * 3 // 4 - 2
            p.dot(38 + u, 22 + v, ROOF[0 if u < 0 else 2] if edge else CLOTH[1 + ((u * 5 + v * 3) % 11 < 2)])
    p.planks(36, 27, 4, 23, DARK, across=False, step=4)
    window(p, 31, 37, 4, 8)
    window(p, 41, 37, 4, 8)
    # Chimneys with a cap.
    p.stones(66, 4, 10, 18)
    p.box(64, 2, 14, 3, STONE[1])
    for x in (16, 33, 54, 74):
        window(p, x, 66, 8, 9)
    # Below: an arched door, lamps, wide windows with flowers under them.
    for v in range(26):
        for u in range(18):
            if v > 6 or (u - 8.5) ** 2 + (v - 8) ** 2 < 74:
                p.dot(40 + u, 90 + v, DARK[3] if u in (0, 17) or v < 2 else WOOD[2 + (u // 3) % 2 + (u % 3 == 0)])
    p.box(53, 104, 2, 2, GOLD[0])
    for x in (34, 61):
        p.box(x, 92, 4, 1, DARK[4])
        p.box(x, 93, 4, 6, GLOW[0])
        p.box(x + 1, 99, 2, 1, DARK[4])
    for x in (17, 70):
        window(p, x, 92, 11, 10)
        p.box(x - 2, 104, 15, 3, DARK[1])
        for k in range(5):
            p.box(x - 1 + k * 3, 101 + k % 2, 2, 2, ((240, 96, 110), GOLD[1], (232, 139, 184))[k % 3])
            p.box(x - 1 + k * 3, 103, 2, 1, LEAF[1 + k % 2])
    p.box(36, 114, 26, 3, STONE[0])
    p.box(32, 117, 34, 3, STONE[1])
    p.box(32, 119, 34, 1, STONE[4])
    # Ivy climbs the tower.
    for k in range(70):
        y = 50 + p.dice.randint(0, 66)
        p.box(88 + int(p.dice.rand() ** 2 * (4 + y / 9)), y, 2, 2, LEAF[1 + p.dice.randint(3)])
    p.stones(8, 114, 106, 6)
    p.box(32, 114, 34, 6, STONE[1])
    p.box(32, 117, 34, 1, STONE[3])
    return p.outline()


def crown(p, balls):
    """Foliage in clumps of leaves, lit from above on the left."""
    tall, wide = p.art.shape[:2]
    y, x = np.mgrid[0:tall, 0:wide].astype(float)
    rim = p.dice.rand(tall // 3 + 2, wide // 3 + 2)
    frayed = rim[(y // 3).astype(int), (x // 3).astype(int)]
    for cx, cy, r in balls:
        d = np.hypot(x - cx, (y - cy) * 1.12)
        inside = d < r - frayed * 3.2
        light = ((x - cx) * 0.45 + (y - cy) * 0.9) / r
        # Each clump of four by three has its own tone and a dark foot.
        spread = p.dice.rand(tall // 3 + 2, wide // 4 + 3)
        clump = spread[(y // 3).astype(int), ((x + (y // 3) % 2 * 2) // 4).astype(int)] - 0.5
        tone = np.clip(np.round(1.7 + light * 1.7 + clump * 2.3 + ((y % 3) == 2) * 0.6), 0, 4).astype(int)
        for v, u in zip(*np.where(inside)):
            p.dot(u, v, LEAF[tone[v, u]])


def great_tree():
    """The oldest tree of the meadow, with a house in its branches."""
    p = Page(170, 206, 9)

    def timber(x, y, wide, left, right):
        """A piece of trunk, its bark in long strips."""
        for u in range(int(wide)):
            tone = 1 + (u * 5 // 3 + y // 11) % 3
            tone += (u > wide * 0.68) - (u < wide * 0.16)
            if (u * 7 + y // 5) % 11 == 0:
                tone = 4
            p.dot(x + u, y, (WOOD[1], WOOD[2], WOOD[3], DARK[1], DARK[2])[max(0, min(4, tone))])

    for y in range(74, 206):
        t = (y - 74) / 132
        flare = 15 * max(0, t - 0.8) ** 1.5 * 11
        half = 11 + 4 * t + flare
        timber(int(84 + np.sin(y / 31) * 3 - half), y, half * 2, 0, 0)
    for side, foot, reach, up in ((-1, 122, 48, 46), (1, 108, 52, 44), (-1, 92, 30, 50), (1, 142, 34, 30)):
        for k in range(60):
            t = k / 59
            x, y = 84 + side * (8 + reach * t), foot - up * t**1.4
            p.box(x - 4 * (1 - t) - 1, y, 8 * (1 - t) + 2, 3, DARK[1] if k % 7 else DARK[2])
            p.box(x - 4 * (1 - t) - 1, y, 8 * (1 - t) + 2, 1, WOOD[2])
    crown(p, ((84, 44, 42), (44, 58, 32), (126, 54, 34), (28, 80, 22), (146, 74, 22), (66, 26, 25), (106, 24, 24), (62, 76, 20), (108, 76, 20), (120, 116, 14)))
    # The house on its platform, a ladder down to the grass.
    p.planks(50, 130, 66, 5, WOOD, step=5)
    p.box(50, 135, 66, 1, DARK[4])
    for x in (56, 108):
        p.line(x, 136, 78 if x < 84 else 92, 150, DARK[1], 3)
    p.planks(64, 104, 38, 26)
    for x in (64, 99):
        p.planks(x, 104, 3, 26, DARK, across=False, step=3)
    for v in range(18):
        for u in range(int(83 - 6 - v * 1.15), int(83 + 6 + v * 1.15) + 1):
            row = v // 3
            p.dot(u, 88 + v, [(246, 214, 120), (222, 178, 84), (184, 138, 62), (140, 98, 48), (104, 70, 40)][min(4, 1 + (u * 3 + row) % 2 + (v % 3 == 2) + (u > 96))])
    window(p, 69, 112, 7, 8)
    p.box(83, 111, 11, 19, DARK[4])
    p.planks(84, 112, 9, 18, WOOD[1:] + [DARK[3]], False, 3)
    p.box(56, 120, 1, 10, DARK[2])
    p.box(110, 120, 1, 10, DARK[2])
    p.box(50, 121, 14, 1, WOOD[1])
    p.box(102, 121, 14, 1, WOOD[1])
    for x in (54, 111):
        p.box(x, 136, 1, 5, INK)
        p.box(x - 1, 141, 4, 5, GLOW[0])
        p.box(x - 1, 146, 4, 1, DARK[4])
    for y in range(136, 200):
        p.dot(72, y, CLOTH[2])
        p.dot(79, y, CLOTH[2])
        if y % 5 == 0:
            p.box(72, y, 8, 2, WOOD[1])
    return p.outline()


def castle():
    """A small castle on the rise: a gate between two towers and a keep."""
    p = Page(118, 150, 13)
    p.stones(40, 34, 38, 90)
    for x in range(38, 80, 7):
        p.stones(x, 28, 5, 8)
    p.box(38, 35, 42, 2, STONE[1])
    cone(p, 59, 12, 13, 17, [(120, 170, 220), (84, 134, 196), (60, 104, 166), (44, 78, 132), (34, 58, 100)])
    banner(p, 59, 0, BLUE)
    for x in (48, 65):
        window(p, x, 50, 5, 10)
    p.stones(22, 88, 74, 62)
    for x in range(22, 94, 8):
        p.stones(x, 81, 5, 8)
    p.box(22, 89, 74, 2, STONE[1])
    for x, top in ((4, 58), (90, 66)):
        p.stones(x, top, 24, 150 - top)
        cone(p, x + 12, top - 30, 15, 30, [(120, 170, 220), (84, 134, 196), (60, 104, 166), (44, 78, 132), (34, 58, 100)])
        p.box(x - 1, top, 26, 2, STONE[1])
        p.box(x - 1, top + 2, 26, 1, STONE[4])
        window(p, x + 9, top + 14, 5, 9)
        window(p, x + 9, top + 46, 5, 9)
    banner(p, 16, 18, RED)
    banner(p, 102, 26, RED)
    # The gate with its grating, two cloths beside it.
    for v in range(36):
        for u in range(26):
            if v > 11 or (u - 12.5) ** 2 + (v - 13) ** 2 < 168:
                rim = v <= 1 or u in (0, 1, 24, 25) or (v < 12 and (u - 12.5) ** 2 + (v - 13) ** 2 > 128)
                p.dot(46 + u, 114 + v, STONE[0 if u < 13 else 1] if rim else (126, 104, 74) if (u % 5 == 2 or v % 6 == 3) and v < 20 else (30, 26, 36))
    for x, color in ((33, RED), (76, BLUE)):
        for v in range(26):
            for u in range(9):
                if v < 21 or abs(u - 4) < 26 - v:
                    p.dot(x + u, 98 + v, GOLD[1] if u in (0, 8) or (abs(u - 4) + abs(v - 9) < 3) else color[(u + v) % 7 == 0])
    for k in range(80):
        y = 96 + int(54 * p.dice.rand() ** 0.5)
        x = (4, 90)[k % 2] + p.dice.randint(0, 9)
        p.box(x, y, 2, 2, LEAF[1 + p.dice.randint(3)])
    return p.outline()


def far_hills(wide, tall, first, last):
    """Mountains under snow, a range of green hills before them and a wood in
    three rows, all of it paler the farther off: out of the plain at [first]
    and down again at [last]."""
    page = np.zeros((tall, wide, 4), np.uint8)
    dice = np.random.RandomState(21)
    fade = np.clip(np.minimum((np.arange(wide) - first) / 110, (last - np.arange(wide)) / 110), 0, 1)
    fade = fade * fade * (3 - 2 * fade)
    # The mountains: peaks of their own height, a lit and a shaded side that
    # meet in a ragged ridge.
    peaks = ((330, 262, 66), (402, 214, 92), (474, 246, 70), (548, 190, 104), (628, 236, 80), (706, 204, 96), (790, 250, 74), (862, 218, 88), (944, 256, 70), (1010, 276, 60))
    patch = dice.rand(97, 31)
    for px, top, half in sorted(peaks, key=lambda a: -a[1]):
        rag = np.cumsum(dice.randint(-1, 2, tall))
        side = [np.cumsum(dice.randint(-1, 2, tall)) * 0.7 for _ in range(2)]
        for y in range(top, 420):
            long = (y - top) * half / 130
            a, b = int(px - long - side[0][y]), int(px + long * 1.1 + side[1][y])
            ridge = px + (rag[y] - rag[top]) * 1.3 + (y - top) * 0.12
            for x in range(a, b + 1):
                if y < 420 - 240 * fade[x % wide]:
                    continue
                lit = x < ridge
                # Gullies run down from the ridge, rougher on the shaded side.
                gully = abs(x - ridge) / (1 + (y - top) * 0.05)
                strip = int(patch[int(gully) % 97, (y // 14) % 31] > (0.72 if lit else 0.58))
                snow = y - top < 20 + 9 * np.sin(x * 0.55) + 5 * np.sin(x * 1.7 + px)
                color = ((240, 250, 255) if lit else (190, 220, 242)) if snow else (((150, 192, 224), (138, 182, 218)) if lit else ((112, 160, 204), (104, 150, 196)))[strip]
                page[y, x % wide] = (*color, 255)
    # Hills with meadows, hedges and a far village.
    def hills(base, high, waves, tones):
        t = np.arange(wide) / wide * 2 * np.pi
        up = sum(np.sin(t * k + s) / (i + 1.2) for i, (k, s) in enumerate(waves))
        line = base - high * up * fade + (1 - fade) * 120
        for x in range(first, last):
            for y in range(max(0, int(line[x])), tall):
                deep = y - line[x]
                field = int((x + deep * 1.6) // 26 + deep // 15) % 3
                tone = 0 if deep < 2 else 1 + field
                if field == 1 and int(deep) % 4 == 0:
                    tone = 3
                page[y, x] = (*tones[tone], 255)
        return line
    hills(338, 20, ((3, 1.1), (5, 0.4), (11, 2.0)), ((176, 222, 196), (136, 200, 190), (146, 208, 186), (126, 190, 186)))
    near = hills(364, 17, ((4, 2.6), (7, 1.7), (13, 0.3)), ((164, 226, 160), (108, 190, 142), (122, 202, 142), (98, 178, 138)))
    for x in (396, 410, 421, 742, 756, 772, 912, 925):
        y = int(near[x]) + 5
        for v in range(8):
            for u in range(-5, 6):
                if v >= 4 or abs(u) <= v + 1:
                    page[y + v - 8, x + u] = (*((206, 128, 116) if v < 4 else (232, 226, 206) if (u, v) not in ((0, 6), (0, 7), (3, 5)) else (120, 130, 130)), 255)
    # The wood: fir and round crowns, no two the same, darker row by row.
    for base, tones, small, large in ((388, ((118, 200, 158), (92, 176, 146), (78, 160, 138)), 5, 9), (404, ((92, 184, 128), (68, 156, 116), (56, 136, 108)), 7, 13)):
        x = first + 40
        while x < last - 40:
            r = dice.randint(small, large)
            y = base - dice.randint(0, 10) + int(40 * (1 - fade[x]))
            if dice.rand() < 0.42:
                for v in range(-r * 3, 60):
                    half = (v + r * 3) % 6 * 0.5 + (v + r * 3) * 0.3
                    for u in range(-int(min(half, r)), int(min(half, r)) + 1):
                        if 0 <= y + v < tall:
                            page[y + v, (x + u) % wide] = (*tones[0 if u < -half * 0.3 else 2 if u > half * 0.4 else 1], 255)
            else:
                for v in range(-r, 60):
                    for u in range(-r, r + 1):
                        if (u * u + v * v <= r * r or (v > 0 and abs(u) < r)) and 0 <= y + v < tall:
                            tone = 0 if v < 0 and u + v < -r * 0.5 else 2 if u > r * 0.5 or (u * 3 + v * 5) % 13 == 0 else 1
                            page[y + v, (x + u) % wide] = (*tones[tone], 255)
            x += r + dice.randint(2, 9)
    return page
