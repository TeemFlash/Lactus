#!/usr/bin/env python3
"""The Sky Arena, painted from scratch: the arena in the steppe under the
snowy mountains, the riders of its two teams on flying carpets, the storm
clouds, the comet and the ball of the match.

Everything is drawn on one grid of art pixels and saved with each of them two
by two, so that figures and arena match:

* assets/worlds/arena.png: 672 x 378 art pixels, the whole arena.
* assets/images/riders.png: 4 frames of a waving carpet x 8 rows: striker,
  stormer, warden and tracker of the sun team, then of the frost team. They
  face right.
* assets/images/arena_things.png: 4 frames of the storm cloud, then 4 of the
  comet.
* assets/images/pixel_balls/arena.png: the ball, 16 turns x 3 squashes.

Run from the repository root:  python3 tool/pixel_arena.py
"""

from __future__ import annotations

import math
import random

import numpy as np
from PIL import Image, ImageDraw

W, H = 672, 378
PITCH = 321  # where balls rest, GameConfig.arenaGround
# The rings of the sun team, as in `ringsOf`; the others are their mirror.
RINGS = [(121, 227), (142, 202), (161, 227)]

SUN = {'main': (238, 128, 34), 'light': (255, 190, 72), 'dark': (168, 66, 22),
       'deep': (96, 34, 20), 'trim': (255, 230, 140)}
FROST = {'main': (44, 128, 206), 'light': (128, 210, 246),
         'dark': (26, 74, 150), 'deep': (18, 38, 92), 'trim': (232, 248, 255)}
GOLD, GOLD_LIT, GOLD_DARK = (226, 168, 56), (255, 226, 128), (138, 86, 30)
TURQUOISE, TURQUOISE_DARK = (62, 204, 190), (24, 118, 128)
INK = (34, 24, 44)

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9],
                  [15, 7, 13, 5]]) / 16


def mix(a, b, t):
    return tuple(round(p + (q - p) * t) for p, q in zip(a, b))


def double(image):
    return image.resize((image.width * 2, image.height * 2), Image.NEAREST)


# ── the arena ──────────────────────────────────────────────────────────────


def sky() -> Image.Image:
    """Bands from deep blue to the warm haze over the horizon, dithered."""
    stops = [(0, (34, 84, 186)), (60, (54, 124, 214)), (120, (104, 180, 234)),
             (170, (176, 218, 236)), (215, (252, 226, 184))]
    ys = np.arange(H)
    ramp = np.stack([np.interp(ys, [s[0] for s in stops],
                               [s[1][c] for s in stops]) for c in range(3)], 1)
    step = 10
    out = np.zeros((H, W, 3))
    for y in range(H):
        out[y] = ramp[y]
    # Dithered between flat bands of the ramp.
    band = np.arange(H) / step
    low = np.clip(np.floor(band).astype(int) * step, 0, H - 1)
    high = np.clip(low + step, 0, H - 1)
    part = band - np.floor(band)
    tile = np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W]
    pick = part[:, None] > tile
    out = np.where(pick[..., None], ramp[high][:, None], ramp[low][:, None])
    return Image.fromarray(out.astype(np.uint8))


def sun(image):
    """A sun with a ring of ornament rays, in the upper left."""
    d = ImageDraw.Draw(image)
    cx, cy = 176, 66
    px = image.load()
    for y in range(cy - 60, cy + 61):
        for x in range(cx - 60, cx + 61):
            if not (0 <= x < W and 0 <= y < H):
                continue
            r = math.hypot(x - cx, y - cy)
            glow = max(0, 1 - (r - 18) / 42) * 0.6
            if glow > BAYER[y % 4, x % 4] * 0.9:
                px[x, y] = mix(px[x, y], (255, 236, 176), 0.4)
    for i in range(16):
        a = i / 16 * math.tau
        r1, r2 = 22, 30 if i % 2 else 34
        d.polygon([(cx + math.cos(a - .09) * r1, cy + math.sin(a - .09) * r1),
                   (cx + math.cos(a) * r2, cy + math.sin(a) * r2),
                   (cx + math.cos(a + .09) * r1, cy + math.sin(a + .09) * r1)],
                  fill=(255, 224, 130))
    d.ellipse((cx - 18, cy - 18, cx + 18, cy + 18), fill=(255, 214, 96))
    d.ellipse((cx - 16, cy - 17, cx + 14, cy + 13), fill=(255, 240, 176))


def cumulus(image, cx, base, wide, rng):
    """A heaped cloud, lit from the upper left, flat below."""
    puffs = []
    for i in range(int(wide / 5)):
        t = rng.uniform(-1, 1)
        r = (1 - abs(t) ** 1.6) * wide * 0.2 + rng.uniform(3, 6)
        puffs.append((cx + t * wide * 0.5, base - r * 0.7
                      - rng.random() * (1 - abs(t)) * wide * 0.2, r))
    puffs.sort(key=lambda p: p[1])
    px = image.load()
    for x0, y0, r in puffs:
        for y in range(int(y0 - r), int(min(base, y0 + r)) + 1):
            for x in range(int(x0 - r), int(x0 + r) + 1):
                if not (0 <= x < W and 0 <= y < H):
                    continue
                u, v = (x - x0) / r, (y - y0) / r
                if u * u + v * v > 1:
                    continue
                light = -(u * 0.5 + v * 0.85) + (BAYER[y % 4, x % 4] - .5) * .3
                low = (base - y) / (wide * 0.3)
                light += min(0.4, low * 0.5) - 0.2
                px[x, y] = ((255, 252, 244) if light > 0.25 else
                            (232, 238, 248) if light > -0.2 else
                            (190, 208, 236) if light > -0.6 else
                            (156, 180, 222))


def mountains(image, rng):
    """Peaks with a lit left face, a blue right one, and snow."""
    px = image.load()

    def peak(cx, top, slope, colors, snow, floor):
        lit, dim, snow_lit, snow_dim, haze = colors
        ridge = cx
        half_l = half_r = 0.0
        ribs = [(rng.uniform(-0.9, 0.9), rng.uniform(0.2, 1)) for _ in range(9)]
        for y in range(top, floor):
            depth = y - top
            ridge += rng.uniform(-0.9, 1.0)
            half_l += slope * rng.uniform(0.55, 1.5)
            half_r += slope * rng.uniform(0.55, 1.5)
            for x in range(int(cx - half_l), int(cx + half_r) + 1):
                if not 0 <= x < W:
                    continue
                side = x < ridge
                # Side ribs throw their own shadows.
                u = (x - cx) / max(1, half_l if x < cx else half_r)
                for at, start in ribs:
                    if depth > start * 26 and 0 < u - at - 0.004 * depth \
                            * math.sin(at * 9) < 0.09:
                        side = not side
                        break
                line = snow + 9 * math.sin(x * 0.55 + cx) \
                    + 6 * math.sin(x * 0.23) + rng.uniform(-3, 3)
                if depth < line:
                    c = snow_lit if side else snow_dim
                else:
                    c = lit if side else dim
                t = max(0.0, (y - (floor - 60)) / 60) * 0.7
                if t > BAYER[y % 4, x % 4]:
                    c = mix(c, haze, 0.55)
                px[x, y] = c

    far = ((146, 164, 206), (112, 132, 186), (244, 248, 255), (178, 198, 234),
           (216, 220, 226))
    for cx, top in [(40, 128), (130, 112), (210, 124), (300, 98), (382, 118),
                    (470, 90), (560, 112), (640, 122)]:
        peak(cx + rng.randint(-8, 8), top, 0.75, far, 26, 236)
    near = ((116, 128, 164), (80, 92, 138), (255, 255, 255), (152, 178, 224),
            (190, 196, 204))
    for cx, top in [(4, 146), (92, 152), (248, 138), (344, 150), (428, 134),
                    (520, 146), (610, 140), (676, 156)]:
        peak(cx, top, 0.8, near, 17, 250)


def spruces(image, rng):
    """A dark line of spruces on foothills."""
    d = ImageDraw.Draw(image)
    top = [int(218 + 7 * math.sin(x * 0.021 + 1) + 4 * math.sin(x * 0.057))
           for x in range(W)]
    for x in range(W):
        d.line((x, top[x], x, 300), fill=(86, 142, 92))
        d.line((x, top[x], x, top[x] + 2), fill=(126, 176, 104))
    for _ in range(260):
        x = rng.randrange(W)
        y = top[x] + rng.randint(2, 22)
        h = rng.randint(8, 14)
        for i in range(h):
            w = i // 3 + (i % 3) // 2
            dark = (30, 82, 76)
            d.line((x - w, y - h + i, x + w, y - h + i), fill=dark)
            d.line((x - w, y - h + i, x - w // 2, y - h + i),
                   fill=(58, 118, 88))


def emblem(d, cx, cy, team, r=5):
    """The sun of one team and the snowflake of the other."""
    light = team['trim']
    if team is SUN:
        for i in range(8):
            a = i / 8 * math.tau
            d.line((cx, cy, round(cx + math.cos(a) * r),
                    round(cy + math.sin(a) * r)), fill=light)
        k = max(1, r // 2)
        d.ellipse((cx - k, cy - k, cx + k, cy + k), fill=light)
    else:
        for i in range(3):
            a = i / 3 * math.pi + math.pi / 2
            x, y = math.cos(a) * r, math.sin(a) * r
            d.line((round(cx - x), round(cy - y), round(cx + x),
                    round(cy + y)), fill=light)
        if r >= 5:
            for i in range(6):
                a = i / 6 * math.tau + math.pi / 2
                x, y = cx + math.cos(a) * r * .65, cy + math.sin(a) * r * .65
                d.point([(round(x + math.cos(a + 1.2) * 2),
                          round(y + math.sin(a + 1.2) * 2)),
                         (round(x + math.cos(a - 1.2) * 2),
                          round(y + math.sin(a - 1.2) * 2))], fill=light)


STONE, STONE_LIT, STONE_DARK = (206, 138, 92), (240, 184, 128), (140, 80, 66)


def terrace(x):
    """How much higher the stands are towards the sides."""
    return ((x - W / 2) / (W / 2)) ** 2 * 26


def stands(image, rng):
    """Terraces cut into red rock, full of people in their team's colours."""
    d = ImageDraw.Draw(image)
    rows = 8
    pitch = 9
    first = 236
    for x in range(W):
        y0 = int(first - terrace(x))
        for y in range(y0 - 6, 306):
            band = (y + terrace(x) * 0.6 + 2 * math.sin(x * 0.05)) % 11
            d.point((x, y), fill=STONE_DARK if band < 3 else STONE)
        d.point((x, y0 - 6), fill=STONE_LIT)
    skin = [(246, 206, 164), (222, 170, 124), (178, 122, 84), (128, 82, 60)]
    neutral = [(236, 232, 220), (96, 170, 120), (170, 84, 140), (84, 70, 110)]
    for row in range(rows):
        for x in range(W):
            y = int(first - terrace(x) + row * pitch)
            d.line((x, y + 6, x, y + 8), fill=STONE_LIT)
            d.point((x, y + 8), fill=STONE_DARK)
        x = 2 + (row % 2) * 2
        while x < W - 3:
            aisle = min(abs(x - a) for a in (84, 196, 336, 476, 588)) < 5
            if aisle:
                y = int(first - terrace(x) + row * pitch)
                d.rectangle((x - 1, y, x + 1, y + 3), fill=(222, 164, 112))
                d.line((x - 1, y + 4, x + 1, y + 4), fill=(170, 106, 78))
                x += 3
                continue
            y = int(first - terrace(x) + row * pitch) + rng.randint(-1, 1)
            homely = rng.random() > (x / W - 0.5) * 2.2 + 0.5
            team = SUN if homely else FROST
            cloth = (rng.choice([team['main'], team['light'], team['dark']])
                     if rng.random() < 0.8 else rng.choice(neutral))
            d.rectangle((x - 1, y + 2, x + 2, y + 6), fill=cloth)
            d.line((x + 2, y + 3, x + 2, y + 6), fill=mix(cloth, INK, 0.35))
            face = rng.choice(skin)
            d.rectangle((x, y - 1, x + 1, y + 1), fill=face)
            hat = rng.random()
            if hat < 0.35:
                d.line((x - 1, y - 1, x + 2, y - 1), fill=team['deep'])
                d.rectangle((x, y - 3, x + 1, y - 2), fill=(250, 246, 236))
            else:
                d.line((x, y - 2, x + 1, y - 2),
                       fill=rng.choice([(60, 38, 34), (30, 26, 40),
                                        (150, 92, 48), team['main']]))
            if rng.random() < 0.13:  # arms up
                d.line((x - 2, y - 2, x - 2, y + 2), fill=face)
                d.line((x + 3, y - 2, x + 3, y + 2), fill=face)
            elif rng.random() < 0.06:  # a flag
                d.line((x + 3, y - 7, x + 3, y + 3), fill=(98, 62, 44))
                d.rectangle((x + 4, y - 7, x + 8, y - 4), fill=team['main'])
                d.line((x + 4, y - 7, x + 8, y - 7), fill=team['trim'])
            x += rng.choice([5, 5, 6])


def ornament(d, x0, x1, y, back, ink, step=16):
    """A band of ram's horn scrolls."""
    d.rectangle((x0, y, x1, y + 10), fill=back)
    d.line((x0, y, x1, y), fill=mix(back, (255, 255, 255), 0.45))
    d.line((x0, y + 10, x1, y + 10), fill=mix(back, INK, 0.5))
    horn = ["...#....#...", "..#.#..#.#..", ".#..#..#..#.", ".#.#....#.#.",
            ".#...##...#.", "..###..###..", ".....##.....", "............"]
    for x in range(x0 + 2, x1 - 12, step):
        for j, line in enumerate(horn):
            for i, c in enumerate(line):
                if c == '#':
                    d.point((x + i, y + 2 + j), fill=ink)


def yurt(d, cx, base, w, h, team):
    """A white felt tent with a patterned girdle."""
    wall = int(h * 0.5)
    felt, shade = (246, 240, 224), (204, 196, 192)
    for y in range(base - h, base + 1):
        t = (y - (base - h)) / (h - wall)
        half = w / 2 if t >= 1 else 4 + (w / 2 - 4) * math.sin(
            min(1, t) * math.pi / 2)
        for x in range(int(cx - half), int(cx + half) + 1):
            u = (x - cx) / half
            c = felt if u < 0.25 + BAYER[y % 4, x % 4] * 0.2 else shade
            if u > 0.8:
                c = (166, 158, 172)
            d.point((x, y), fill=c)
    half = w // 2
    y = base - wall
    d.rectangle((cx - half, y, cx + half, y + 5), fill=team['main'])
    for x in range(cx - half + 1, cx + half, 4):
        d.point([(x, y + 3), (x + 1, y + 2), (x + 2, y + 3)],
                fill=team['trim'])
    d.line((cx - half, y, cx + half, y), fill=team['light'])
    d.line((cx - half, y + 5, cx + half, y + 5), fill=team['dark'])
    for k in (-1, 1):  # girths up to the crown
        d.line((cx + k * half * 0.7, y, cx + k * 3, base - h + 2),
               fill=team['dark'])
    d.rectangle((cx - 4, base - h - 1, cx + 4, base - h + 1),
                fill=GOLD_DARK)
    d.line((cx - 4, base - h - 1, cx + 4, base - h - 1), fill=GOLD_LIT)
    d.rectangle((cx - 4, base - wall + 8, cx + 4, base), fill=team['deep'])
    d.rectangle((cx - 3, base - wall + 9, cx + 3, base), fill=team['dark'])
    d.line((cx, base - wall + 9, cx, base), fill=GOLD)


def tower(d, cx, base, top, team):
    """A carved mast tower with a long banner and a lantern."""
    wood, lit, dark = (134, 84, 54), (184, 124, 74), (84, 50, 44)
    d.rectangle((cx - 9, top + 16, cx + 9, base), fill=wood)
    d.rectangle((cx - 9, top + 16, cx - 7, base), fill=lit)
    d.rectangle((cx + 6, top + 16, cx + 9, base), fill=dark)
    for y in range(top + 24, base, 9):
        d.line((cx - 9, y, cx + 9, y), fill=dark)
        d.line((cx - 9, y + 1, cx + 5, y + 1), fill=lit)
    # The look-out and its curved roof.
    d.rectangle((cx - 13, top + 12, cx + 13, top + 17), fill=GOLD_DARK)
    d.line((cx - 13, top + 12, cx + 13, top + 12), fill=GOLD_LIT)
    d.rectangle((cx - 9, top + 2, cx + 9, top + 11), fill=(58, 36, 48))
    d.rectangle((cx - 3, top + 4, cx + 3, top + 11), fill=(255, 220, 120))
    d.rectangle((cx - 1, top + 5, cx + 1, top + 10), fill=(255, 248, 208))
    for k in (-9, 8):
        d.rectangle((cx + k, top + 2, cx + k + 1, top + 11), fill=lit)
    for i in range(14):
        half = round(17 * (i / 13) ** 1.7) + 1
        y = top - 11 + i
        d.line((cx - half, y, cx + half, y), fill=team['main'])
        d.line((cx - half, y, cx - half // 3, y), fill=team['light'])
        d.line((cx + half // 2 + 1, y, cx + half, y), fill=team['dark'])
    d.line((cx, top - 18, cx, top - 11), fill=GOLD)
    d.rectangle((cx - 1, top - 19, cx + 1, top - 17), fill=GOLD_LIT)
    # The banner.
    y0, y1 = top + 22, base - 14
    d.polygon([(cx - 6, y0), (cx + 6, y0), (cx + 6, y1), (cx, y1 - 5),
               (cx - 6, y1)], fill=team['main'])
    d.line((cx - 6, y0, cx - 6, y1 - 1), fill=team['light'])
    d.line((cx + 6, y0, cx + 6, y1 - 1), fill=team['dark'])
    d.rectangle((cx - 7, y0 - 1, cx + 7, y0), fill=GOLD)
    emblem(d, cx, y0 + 12, team)
    for y in range(y0 + 23, y1 - 7, 6):
        d.point([(cx - 3, y + 1), (cx - 2, y), (cx - 1, y - 1), (cx, y - 2),
                 (cx + 1, y - 1), (cx + 2, y), (cx + 3, y + 1)],
                fill=team['trim'])


def awnings(d):
    """Striped sails over the upper rows."""
    for x0, x1, team in [(16, 74, SUN), (214, 264, SUN), (408, 458, FROST),
                         (598, 656, FROST)]:
        mid = (x0 + x1) / 2
        y = int(222 - terrace(mid))
        for x in (x0 + 2, x1 - 2):
            d.line((x, y, x, y + 24), fill=(94, 58, 48))
        for x in range(x0, x1 + 1):
            sag = int(5 * (1 - ((x - mid) / (x1 - mid)) ** 2))
            c = team['main'] if (x - x0) // 6 % 2 else (250, 242, 222)
            d.line((x, y - 8 + sag, x, y + sag), fill=c)
            d.line((x, y - 8 + sag, x, y - 7 + sag),
                   fill=mix(c, (255, 255, 255), 0.5))
            drop = 3 - abs((x - x0) % 6 - 3)
            d.line((x, y + sag, x, y + sag + drop), fill=mix(c, INK, 0.25))


def crown(image):
    """The judges' wheel at the middle of the stands: the crown of a tent,
    a hoop with crossed laths, over a carved gate."""
    d = ImageDraw.Draw(image)
    cx, cy = 336, 208
    d.rectangle((cx - 26, cy + 22, cx + 26, 304), fill=(126, 76, 56))
    for x in range(cx - 26, cx + 27, 6):
        d.line((x, cy + 22, x, 304), fill=(92, 52, 48))
        d.line((x + 1, cy + 22, x + 1, 304), fill=(168, 108, 70))
    d.rectangle((cx - 30, cy + 20, cx + 30, cy + 25), fill=GOLD_DARK)
    d.line((cx - 30, cy + 20, cx + 30, cy + 20), fill=GOLD_LIT)
    # The gate.
    for y in range(256, 304):
        half = 14 if y > 270 else int(math.sqrt(max(0, 14 ** 2
                                                   - (270 - y) ** 2)))
        d.line((cx - half - 2, y, cx + half + 2, y), fill=GOLD_DARK)
        d.line((cx - half, y, cx + half, y), fill=(48, 30, 46))
    for r, c in [(25, GOLD_DARK), (24, GOLD), (22, GOLD_LIT), (20, GOLD_DARK)]:
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=c)
    d.ellipse((cx - 19, cy - 19, cx + 19, cy + 19), fill=(116, 186, 230))
    for k in (-7, 0, 7):
        for t in range(-19, 20):
            bend = k + (3 if k > 0 else -3 if k < 0 else 0) \
                * (1 - (t / 19) ** 2)
            if t * t + bend * bend > 19 ** 2:
                continue
            for w in (0, 1):
                d.point((round(cx + bend) + w, cy + t),
                        fill=(148, 72, 40) if w else (208, 122, 62))
                d.point((cx + t, round(cy + bend) + w),
                        fill=(148, 72, 40) if w else (208, 122, 62))
    for i in range(12):
        a = i / 12 * math.tau
        x, y = cx + math.cos(a) * 22, cy + math.sin(a) * 22
        d.rectangle((round(x) - 1, round(y) - 1, round(x), round(y)),
                    fill=TURQUOISE if i % 2 else (214, 60, 72))
    for side, team in ((-1, SUN), (1, FROST)):
        x = cx + side * 20
        d.polygon([(x - 5, 236), (x + 5, 236), (x + 5, 262), (x, 257),
                   (x - 5, 262)], fill=team['main'])
        d.line((x - 5, 236, x + 5, 236), fill=team['trim'])
        emblem(d, x, 245, team, 3)


def kites(d):
    """Kites on long tails over the stands."""
    for cx, cy, s, team in [(196, 118, 9, SUN), (262, 96, 6, FROST),
                            (452, 112, 8, FROST), (606, 84, 10, SUN),
                            (560, 128, 6, FROST), (30, 150, 7, SUN)]:
        d.polygon([(cx, cy - s), (cx + s * .7, cy), (cx, cy + s * 1.2),
                   (cx - s * .7, cy)], fill=team['main'])
        d.polygon([(cx, cy - s), (cx, cy), (cx - s * .7, cy)],
                  fill=team['light'])
        d.polygon([(cx, cy), (cx + s * .7, cy), (cx, cy + s * 1.2)],
                  fill=team['dark'])
        d.point((cx, cy), fill=team['trim'])
        for i in range(int(s * 3)):
            x = cx + math.sin(i * 0.4) * 2.4 + i * 0.3
            y = cy + s * 1.2 + i
            d.point((round(x), round(y)),
                    fill=team['trim'] if i % 5 else team['main'])
            if i % 5 == 0:
                d.line((round(x) - 1, round(y), round(x) + 1, round(y)),
                       fill=team['light'])


def garlands(d):
    """Little flags on ropes from tower to tower."""
    for x0, y0, x1, y1 in [(100, 178, 184, 184), (184, 184, 312, 200),
                           (360, 200, 488, 184), (488, 184, 572, 178)]:
        n = abs(x1 - x0)
        for i in range(n + 1):
            t = i / n
            x = x0 + (x1 - x0) * t
            y = y0 + (y1 - y0) * t + 13 * 4 * t * (1 - t)
            d.point((round(x), round(y)), fill=(110, 78, 70))
            if i % 7 == 3:
                c = [(255, 208, 84), (214, 60, 72), TURQUOISE,
                     (250, 246, 236)][i // 7 % 4]
                x, y = round(x), round(y)
                d.line((x - 1, y + 1, x + 2, y + 1), fill=c)
                d.line((x, y + 2, x + 1, y + 2), fill=c)
                d.point((x, y + 3), fill=mix(c, INK, 0.3))


def field(image, rng):
    """The grass: mown in bands that open towards the eye, the emblem in the
    middle, tulips at the front."""
    px = image.load()
    top = 306
    for y in range(top, H):
        depth = (y - top) / (H - top)
        for x in range(W):
            u = (x - W / 2) / (0.62 + depth * 0.75)
            light = int(math.floor(u / 38)) % 2
            c = (104, 184, 78) if light else (76, 158, 70)
            n = rng.random()
            if n < 0.07:
                c = mix(c, (206, 232, 110), 0.45)
            elif n < 0.16:
                c = mix(c, (24, 92, 62), 0.4)
            if y < top + 3:
                c = mix(c, (24, 72, 58), 0.45)
            px[x, y] = c
    d = ImageDraw.Draw(image)
    white = (240, 246, 220)
    cx, cy = W // 2, 338
    for rx, ry in ((74, 21), (70, 19)):
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), outline=white)
    for i in range(24):  # rays of the middle, seen from the side
        a = i / 24 * math.tau
        d.line((cx + math.cos(a) * 30, cy + math.sin(a) * 8.5,
                cx + math.cos(a) * (62 if i % 2 else 50),
                cy + math.sin(a) * (17 if i % 2 else 14)),
               fill=(255, 214, 96) if math.cos(a) < 0 else (150, 218, 246))
    d.ellipse((cx - 26, cy - 7, cx + 26, cy + 7), fill=(232, 160, 54))
    d.pieslice((cx - 26, cy - 7, cx + 26, cy + 7), -90, 90,
               fill=(70, 150, 216))
    d.ellipse((cx - 26, cy - 7, cx + 26, cy + 7), outline=white)
    d.line((cx, 309, cx, cy - 21), fill=white)
    d.line((cx, cy + 21, cx, H), fill=white)
    for side, team in ((-1, SUN), (1, FROST)):  # the warden's ground
        gx = cx + side * 194
        d.ellipse((gx - 70, 313, gx + 70, 347), outline=white)
        d.ellipse((gx - 42, 317, gx + 42, 341), fill=(232, 198, 132),
                  outline=(188, 142, 88))
        for _ in range(150):
            a, r = rng.random() * math.tau, math.sqrt(rng.random())
            d.point((gx + math.cos(a) * r * 39, 329 + math.sin(a) * r * 10),
                    fill=rng.choice([(250, 224, 164), (206, 164, 104)]))
    for _ in range(170):  # tulips along the front
        x = rng.randrange(W)
        y = rng.randint(356, 377)
        if abs(x - cx) < 100 and y < 368:
            continue
        c = rng.choice([(226, 48, 58), (250, 184, 60), (244, 238, 226),
                        (226, 48, 58)])
        d.line((x, y, x, y + 5), fill=(38, 110, 60))
        d.point((x + 1, y + 3), fill=(120, 196, 84))
        d.rectangle((x - 1, y - 3, x + 1, y - 1), fill=c)
        d.point([(x - 1, y - 4), (x + 1, y - 4)], fill=c)
        d.line((x + 1, y - 3, x + 1, y - 1), fill=mix(c, INK, 0.35))


def ring_tree(image, team, mirrored):
    """The three rings of a team on one carved tree of a post."""
    layer = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(layer)
    wood, lit, dark = (142, 84, 52), (206, 140, 82), (84, 46, 42)

    def limb(points, thick):
        for i in range(61):
            t = i / 60
            a, b, c = points
            x = (1 - t) ** 2 * a[0] + 2 * t * (1 - t) * b[0] + t * t * c[0]
            y = (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * b[1] + t * t * c[1]
            w = thick * (1 - 0.45 * t)
            d.rectangle((x - w, y - 1, x + w, y + 1), fill=wood)
            d.line((x - w, y, x - w + 1, y), fill=lit)
            d.line((x + w, y, x + w, y + 1), fill=dark)

    base = 141
    (lx, ly), (mx, my), (rx, ry) = RINGS
    limb([(base, 286), (lx - 3, 280), (lx, ly + 17)], 3)
    limb([(base, 286), (rx + 3, 280), (rx, ry + 17)], 3)
    limb([(base, 288), (base - 2, 250), (mx, my + 17)], 3)
    limb([(base, 326), (base + 1, 304), (base, 280)], 6)
    for y in range(290, 318, 7):  # bands on the trunk
        d.rectangle((base - 5, y, base + 5, y + 2), fill=GOLD)
        d.line((base - 5, y, base + 1, y), fill=GOLD_LIT)
        d.point([(base - 2, y + 1), (base + 2, y + 1)], fill=TURQUOISE)
    d.rectangle((base - 13, 323, base + 13, 328), fill=(178, 170, 172))
    d.line((base - 13, 323, base + 13, 323), fill=(232, 228, 222))
    d.line((base - 13, 328, base + 13, 328), fill=(104, 96, 112))
    for cx, cy in RINGS:
        for y in range(cy - 19, cy + 20):
            for x in range(cx - 13, cx + 14):
                r = math.hypot((x - cx) / 9.5, (y - cy) / 16.5)
                if 0.74 < r <= 1:
                    light = -(x - cx) / 9.5 - (y - cy) / 16.5
                    c = (GOLD_LIT if light > 0.6 else
                         GOLD if light > -0.7 else GOLD_DARK)
                    if 0.8 < r < 0.92 and (y - cy) % 5 == 0:
                        c = team['main']
                    d.point((x, y), fill=c)
        # Horns on top, ribbons below.
        for k in (-1, 1):
            d.point([(cx + k, cy - 18), (cx + k * 2, cy - 19),
                     (cx + k * 3, cy - 20), (cx + k * 4, cy - 20),
                     (cx + k * 5, cy - 19), (cx + k * 5, cy - 18),
                     (cx + k * 4, cy - 17)], fill=GOLD_LIT)
            for i in range(11):
                x = cx + k * (6 + round(math.sin(i * 0.7)))
                d.line((x, cy + 13 + i, x + 1, cy + 13 + i),
                       fill=team['main'] if i % 4 else team['trim'])
        d.rectangle((cx - 1, cy - 20, cx + 1, cy - 17), fill=TURQUOISE)
        d.point((cx - 1, cy - 20), fill=(214, 255, 246))
    if mirrored:
        layer = layer.transpose(Image.FLIP_LEFT_RIGHT)
        # 672 - x: the mirror of a pixel column.
        layer = Image.fromarray(np.roll(np.array(layer), 1, axis=1))
    a = np.array(layer)
    solid = a[..., 3] > 0
    near = np.zeros_like(solid)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        near |= np.roll(solid, (dy, dx), (0, 1))
    out = np.array(image)
    out[near & ~solid] = (54, 32, 48)
    out[solid] = a[..., :3][solid]
    image.paste(Image.fromarray(out))


def arena() -> Image.Image:
    rng = random.Random(41)
    image = sky()
    sun(image)
    for cx, base, wide in [(286, 60, 80), (430, 44, 70), (560, 92, 110),
                           (92, 128, 50), (48, 58, 62), (366, 90, 50),
                           (632, 44, 60)]:
        cumulus(image, cx, base, wide, rng)
    mountains(image, rng)
    spruces(image, rng)
    d = ImageDraw.Draw(image)
    kites(d)
    stands(image, rng)
    # The crowd stays behind the match.
    crowd = np.array(image)
    rows = np.zeros((H, W, 1), bool)
    for x in range(W):
        rows[int(230 - terrace(x)):306, x] = True
    haze = (crowd * 0.62 + np.array([150, 92, 96]) * 0.38).astype(np.uint8)
    image.paste(Image.fromarray(np.where(rows, haze, crowd)))
    awnings(d)
    garlands(d)
    crown(image)
    for x, team in ((100, SUN), (184, SUN), (488, FROST), (572, FROST)):
        tower(d, x, 304, 176 if x in (100, 572) else 184, team)
    ornament(d, 0, 319, 296, SUN['dark'], SUN['trim'])
    ornament(d, 353, W, 296, FROST['dark'], FROST['trim'])
    field(image, rng)
    for x, w, h, team in ((44, 62, 48, SUN), (628, 62, 48, FROST)):
        yurt(d, x, 326, w, h, team)
    ring_tree(image, SUN, False)
    ring_tree(image, FROST, True)
    return image


# ── the riders ─────────────────────────────────────────────────────────────

RW, RH = 48, 44


def outlined(image, ink=INK):
    a = np.array(image)
    solid = a[..., 3] > 0
    near = np.zeros_like(solid)
    pad = np.pad(solid, 1)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        near |= np.roll(pad, (dy, dx), (0, 1))[1:-1, 1:-1]
    a[near & ~solid] = (*ink, 255)
    return Image.fromarray(a)


def rider(role: str, team, frame: int) -> Image.Image:
    image = Image.new('RGBA', (RW, RH))
    d = ImageDraw.Draw(image)
    phase = frame / 4 * math.tau
    main, light, dark = team['main'], team['light'], team['dark']
    deep, trim = team['deep'], team['trim']
    felt, felt_dark = (248, 242, 226), (200, 188, 190)
    skin, skin_dark = (240, 192, 146), (196, 136, 104)
    boot = (86, 50, 44)

    def wave(x):
        lift = max(0, x - 36) ** 2 * 0.09
        return 33 + math.sin(x * 0.27 - phase) * 1.7 - lift

    # The carpet, its front curling up, with tassels at the back.
    for x in range(5, 45):
        y = round(wave(x))
        d.line((x, y, x, y + 4), fill=main)
        d.point((x, y), fill=trim)
        d.point((x, y + 1), fill=light)
        d.point((x, y + 4), fill=deep)
        k = x % 6
        d.point((x, y + 2 + (1 if k in (0, 5) else 0)),
                fill=trim if k in (0, 2, 3, 5) else dark)
        if x % 3 == 0:
            d.line((x, y + 5, x, y + 6), fill=GOLD)
    for i in range(3):
        y = round(wave(5)) + i * 2
        d.line((2, y + round(math.sin(phase + i)), 4, y), fill=GOLD_LIT)

    lean = {'striker': 1, 'stormer': 0, 'warden': 0, 'tracker': 4}[role]
    seat = round(wave(22)) - 1
    hx, hy = 23 + lean, seat - 19 + (3 if role == 'tracker' else 0)

    # A cape or a long scarf streams behind.
    long = 17 if role == 'tracker' else 13
    for i in range(long):
        y = hy + 6 + i * (0.35 if role == 'tracker' else 0.75) \
            + math.sin(i * 0.55 - phase) * 1.4
        thick = 2 if role == 'tracker' else 2 + i // 3
        x = hx - 3 - i
        d.line((x, round(y), x, round(y) + thick), fill=dark)
        d.point((x, round(y)), fill=light if i % 5 else trim)

    # Crossed legs in wide trousers.
    d.ellipse((14 + lean // 2, seat - 6, 26 + lean // 2, seat), fill=deep)
    d.ellipse((20 + lean // 2, seat - 6, 32 + lean // 2, seat), fill=dark)
    d.line((22, seat - 5, 28, seat - 5), fill=main)
    d.rectangle((29 + lean // 2, seat - 2, 33 + lean // 2, seat), fill=boot)
    d.point((34 + lean // 2, seat - 3), fill=boot)

    # The robe, with a sash and a trimmed edge.
    d.polygon([(16, seat - 4), (28, seat - 4), (hx + 4, hy + 6),
               (hx - 4, hy + 6)], fill=main)
    d.polygon([(16, seat - 4), (20, seat - 4), (hx - 1, hy + 6),
               (hx - 4, hy + 6)], fill=dark)
    d.line((hx + 2, hy + 7, 25, seat - 5), fill=trim)
    d.line((17, seat - 6, 27, seat - 6), fill=GOLD)
    d.line((17, seat - 5, 27, seat - 5), fill=GOLD_DARK)

    def arm(x, y):
        """The near arm, reaching to ([x], [y])."""
        d.line((hx, hy + 8, x, y), fill=dark, width=4)
        d.line((hx, hy + 7, x, y - 1), fill=light, width=2)
        d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=skin)

    # The head: a tall felt hat with a turned-up brim.
    d.rectangle((hx - 3, hy, hx + 3, hy + 6), fill=skin)
    d.line((hx - 3, hy + 1, hx - 3, hy + 6), fill=(70, 42, 40))
    d.line((hx - 2, hy + 6, hx + 2, hy + 6), fill=skin_dark)
    d.point((hx + 4, hy + 4), fill=skin)
    if role == 'tracker':  # goggles and a hood
        d.pieslice((hx - 6, hy - 6, hx + 5, hy + 7), 90, 330, fill=main)
        d.arc((hx - 6, hy - 6, hx + 5, hy + 7), 180, 300, fill=light)
        d.rectangle((hx - 1, hy + 1, hx + 4, hy + 3), fill=GOLD_DARK)
        d.rectangle((hx, hy + 1, hx + 1, hy + 2), fill=TURQUOISE)
        d.rectangle((hx + 3, hy + 1, hx + 4, hy + 2), fill=TURQUOISE)
        d.point([(hx, hy + 1), (hx + 3, hy + 1)], fill=(224, 255, 250))
    else:
        d.rectangle((hx + 1, hy + 2, hx + 2, hy + 3), fill=INK)
        d.point((hx + 1, hy + 2), fill=(255, 255, 255))
        if role == 'warden':  # a helmet with a crest
            d.pieslice((hx - 5, hy - 6, hx + 5, hy + 5), 180, 360, fill=GOLD)
            d.arc((hx - 5, hy - 6, hx + 5, hy + 5), 190, 280, fill=GOLD_LIT)
            d.line((hx - 5, hy, hx + 5, hy), fill=GOLD_DARK)
            for i in range(6):
                d.line((hx - i, hy - 11 + i // 2, hx - i, hy - 7),
                       fill=main if i % 2 else light)
            d.line((hx - 4, hy + 1, hx - 4, hy + 4), fill=GOLD)
        else:
            for i in range(9):
                w = 1 + round(i * 0.36)
                y = hy - 10 + i
                x = hx - (8 - i) // 4
                d.line((x - w, y, x + w, y), fill=felt)
                d.line((x + max(1, w - 1), y, x + w, y), fill=felt_dark)
            d.line((hx - 2, hy - 8, hx - 2, hy - 2), fill=main)
            d.point((hx - 2, hy - 11), fill=GOLD_LIT)
            d.rectangle((hx - 5, hy - 2, hx + 5, hy), fill=deep)
            d.line((hx - 5, hy - 2, hx + 5, hy - 2), fill=main)
            d.point([(hx - 3, hy - 1), (hx, hy - 1), (hx + 3, hy - 1)],
                    fill=trim)
        if role == 'stormer':  # a beard
            d.polygon([(hx - 2, hy + 5), (hx + 4, hy + 4), (hx + 3, hy + 9),
                       (hx, hy + 10)], fill=(116, 66, 44))

    if role == 'striker':
        arm(hx + 9, hy + 11)
        d.rectangle((hx + 8, hy + 10, hx + 11, hy + 13), fill=GOLD_DARK)
        d.line((hx + 8, hy + 10, hx + 11, hy + 10), fill=GOLD_LIT)
    elif role == 'stormer':
        # A hammer with a head of violet storm glass.
        d.line((hx + 7, hy + 13, hx + 14, hy - 4), fill=boot, width=2)
        arm(hx + 9, hy + 9)
        d.rectangle((hx + 9, hy - 9, hx + 19, hy - 3), fill=(112, 70, 190))
        d.line((hx + 9, hy - 9, hx + 19, hy - 9), fill=(206, 170, 255))
        d.line((hx + 9, hy - 3, hx + 19, hy - 3), fill=(62, 36, 120))
        for x in (hx + 10, hx + 18):
            d.line((x, hy - 9, x, hy - 3), fill=GOLD)
        bolt = [(12, -8), (13, -7), (13, -6), (15, -6), (15, -5), (16, -4)]
        d.point([(hx + x, hy + y) for x, y in bolt], fill=(255, 244, 150))
    elif role == 'warden':
        arm(hx + 8, hy + 10)
        cx, cy = hx + 11, hy + 9
        d.ellipse((cx - 6, cy - 9, cx + 6, cy + 9), fill=GOLD)
        d.arc((cx - 6, cy - 9, cx + 6, cy + 9), 130, 280, fill=GOLD_LIT)
        d.ellipse((cx - 4, cy - 7, cx + 4, cy + 7), fill=main)
        d.arc((cx - 4, cy - 7, cx + 4, cy + 7), -60, 120, fill=dark)
        emblem(d, cx, cy, team, 4)
    else:
        # A lantern on a rod, lit with the comet's colour.
        d.line((hx + 5, hy + 10, hx + 15, hy + 5), fill=boot)
        arm(hx + 7, hy + 9)
        x, y = hx + 15, hy + 6 + (frame % 2)
        d.rectangle((x - 2, y, x + 2, y + 6), fill=TURQUOISE)
        d.rectangle((x - 1, y + 1, x, y + 4), fill=(226, 255, 250))
        d.line((x - 2, y, x + 2, y), fill=GOLD_DARK)
        d.line((x - 2, y + 6, x + 2, y + 6), fill=GOLD_DARK)
    return outlined(image)


def riders() -> Image.Image:
    sheet = Image.new('RGBA', (RW * 4, RH * 8))
    row = 0
    for team in (SUN, FROST):
        for role in ('striker', 'stormer', 'warden', 'tracker'):
            for frame in range(4):
                sheet.paste(rider(role, team, frame), (frame * RW, row * RH))
            row += 1
    return sheet


# ── the storm cloud, the comet and the ball ────────────────────────────────

TW, TH = 30, 24


def storm(frame: int) -> Image.Image:
    """A small angry cloud: violet, with a flash inside and a bolt below."""
    image = Image.new('RGBA', (TW, TH))
    d = ImageDraw.Draw(image)
    sway = math.sin(frame / 4 * math.tau)
    puffs = [(8, 11, 5), (14, 8, 6), (21, 10, 5.4), (11, 13, 5), (18, 13, 5)]
    for y in range(TH):
        for x in range(TW):
            best = None
            for i, (cx, cy, r) in enumerate(puffs):
                u = (x - cx - sway * (0.5 if i % 2 else -0.5)) / r
                v = (y - cy) / r
                if u * u + v * v < 1:
                    light = -(u * 0.5 + v * 0.8)
                    best = light if best is None else max(best, light)
            if best is None or y > 16:
                continue
            best += (BAYER[y % 4, x % 4] - 0.5) * 0.2
            c = ((176, 146, 224) if best > 0.72 else
                 (120, 88, 186) if best > 0.38 else
                 (80, 54, 142) if best > 0.05 else (52, 34, 100))
            if frame == 1 and math.hypot(x - 14, y - 6) < 4.5:
                c = mix(c, (255, 244, 170), 0.6)
            d.point((x, y), fill=c)
    bolts = [[(12, 17), (11, 18), (12, 19), (11, 20), (10, 21)],
             [(18, 17), (17, 18), (16, 19), (18, 19), (17, 20), (16, 21),
              (15, 22)],
             [(20, 17), (21, 18), (20, 19), (21, 20)],
             [(14, 17), (13, 18), (15, 18), (14, 19), (13, 20), (12, 21)]]
    d.point(bolts[frame], fill=(255, 238, 120))
    # Its scowl.
    for x in (10, 18):
        d.rectangle((x, 11, x + 2, 12), fill=(255, 240, 150))
    d.point([(9, 9), (10, 9), (11, 10), (12, 10), (21, 9), (20, 9), (19, 10),
             (18, 10)], fill=(34, 20, 70))
    return outlined(image, (30, 18, 58))


def comet(frame: int) -> Image.Image:
    """A splinter of a star: a turquoise crystal of four long rays that
    turns, with a white heart."""
    image = Image.new('RGBA', (TW, TH))
    d = ImageDraw.Draw(image)
    cx, cy = 15, 12
    turn = frame / 4 * math.pi / 2
    for i in range(8):
        a = i / 8 * math.tau + turn
        r = 9.5 if i % 2 == 0 else 5.5
        left = (cx + math.cos(a - 0.7) * 2.6, cy + math.sin(a - 0.7) * 2.6)
        right = (cx + math.cos(a + 0.7) * 2.6, cy + math.sin(a + 0.7) * 2.6)
        tip = (cx + math.cos(a) * r, cy + math.sin(a) * r)
        d.polygon([left, tip, (cx, cy)],
                  fill=(150, 252, 236) if i % 2 == 0 else TURQUOISE)
        d.polygon([right, tip, (cx, cy)],
                  fill=TURQUOISE if i % 2 == 0 else TURQUOISE_DARK)
    d.ellipse((cx - 2, cy - 2, cx + 2, cy + 2), fill=(255, 255, 255))
    return outlined(image, (12, 62, 84))


def things() -> Image.Image:
    sheet = Image.new('RGBA', (TW * 8, TH))
    for frame in range(4):
        sheet.paste(storm(frame), (frame * TW, 0))
        sheet.paste(comet(frame), ((frame + 4) * TW, 0))
    return sheet


def ball_sheet() -> Image.Image:
    """The ball of the match: crimson felt with a cream zigzag round it and
    turquoise studs. Only the pattern turns, the light stays."""
    cw, ch, ss = 17, 14, 6
    sheet = Image.new('RGBA', (cw * 16, ch * 3))
    light = np.array([-0.5, -0.62, 0.6])
    light /= np.linalg.norm(light)
    reds = [(112, 20, 52), (168, 32, 62), (214, 54, 76), (244, 104, 104)]
    creams = [(168, 122, 104), (222, 184, 146), (252, 230, 188),
              (255, 248, 226)]
    blues = [(20, 92, 108), (36, 142, 148), (62, 204, 190), (170, 250, 236)]
    for row, (w, h) in enumerate([(14, 14), (15, 12), (17, 10)]):
        for turn in range(16):
            a = turn / 16 * math.tau
            for y in range(ch):
                for x in range(cw):
                    u = (x + 0.5 - cw / 2) / (w / 2)
                    v = (y + 0.5 - (ch - h / 2)) / (h / 2)
                    r2 = u * u + v * v
                    if r2 > 1:
                        continue
                    z = math.sqrt(1 - r2)
                    lit = u * light[0] + v * light[1] + z * light[2]
                    shade = (3 if lit > 0.86 else 2 if lit > 0.42 else
                             1 if lit > -0.05 else 0)
                    votes = {}
                    for j in range(ss):
                        for i in range(ss):
                            p = u + ((i + .5) / ss - .5) * 2 / w
                            q = v + ((j + .5) / ss - .5) * 2 / h
                            m = p * p + q * q
                            if m > 1:
                                continue
                            s = p * math.cos(a) + q * math.sin(a)
                            t = -p * math.sin(a) + q * math.cos(a)
                            along = math.atan2(s, math.sqrt(1 - m))
                            zig = abs((along * 1.9) % 2 - 1) * 0.42 - 0.21
                            kind = ('cream' if abs(t - zig) < 0.17 else
                                    'blue' if abs(abs(t) - 0.68) < 0.13
                                    and abs((along * 1.9) % 2 - 1) > 0.6
                                    else 'red')
                            votes[kind] = votes.get(kind, 0) + 1
                    kind = max(votes, key=votes.get) if votes else 'red'
                    c = {'red': reds, 'cream': creams, 'blue': blues}[kind][
                        shade]
                    if r2 > 0.78:
                        c = mix(c, (52, 10, 34), 0.72)
                    sheet.putpixel((turn * cw + x, row * ch + y), (*c, 255))
    return sheet


def main():
    double(arena()).save('assets/worlds/arena.png', optimize=True)
    double(riders()).save('assets/images/riders.png', optimize=True)
    double(things()).save('assets/images/arena_things.png', optimize=True)
    double(ball_sheet()).save('assets/images/pixel_balls/arena.png',
                              optimize=True)


if __name__ == '__main__':
    main()
