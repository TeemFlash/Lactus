#!/usr/bin/env python3
"""The portals of Lactus, drawn as 32-bit pixel art.

Every world the ball can travel to has its own colours. For each of them
this writes assets/images/portals/<world>.png, a sheet of CELL x CELL frames:

* row 0: LOOP frames of the open portal. Three spiral arms of light turn
  into a dark core inside a bright rim, sparks twinkle around it and motes
  fall inwards. The loop is seamless. The Moon portal has stars inside.
* row 1: OPEN frames of the portal growing from a point, with a little
  overshoot, played once when it appears.

and assets/images/portals/<world>_mark.png, the sign that bobs above the
portal to say where it leads: a house for home, a snowflake for Ice Peak, a
crescent for the Moon and a flame for the Ember Lands.

Everything comes from this script: no outside art. Run from the repository
root:  python3 tool/pixel_portal.py
"""

from __future__ import annotations

import math
import os

import numpy as np
from PIL import Image

OUT = 'assets/images/portals'
CELL = 56
LOOP = 12
OPEN = 6
RADIUS = 22  # the ring's outer edge: 0.8 world units at 27 pixels per unit
ARMS = 3

# Nine tones per portal: the void, the outline, then darkest to brightest.
PALETTES = {
    # Deep space violet, with stars in the swirl.
    'moon': [
        (10, 4, 24),
        (27, 10, 61),
        (47, 18, 112),
        (75, 31, 168),
        (115, 52, 214),
        (165, 75, 235),
        (216, 108, 242),
        (247, 168, 255),
        (255, 255, 255),
    ],
    # Glacier blues.
    'ice': [
        (6, 20, 44),
        (12, 38, 78),
        (22, 66, 124),
        (34, 104, 172),
        (58, 148, 214),
        (98, 192, 238),
        (150, 226, 250),
        (212, 246, 255),
        (255, 255, 255),
    ],
    # Embers and flame: the way to the Ember Lands.
    'fire': [
        (26, 6, 4),
        (60, 12, 8),
        (110, 22, 10),
        (166, 40, 14),
        (214, 72, 20),
        (240, 118, 34),
        (255, 168, 52),
        (255, 222, 120),
        (255, 255, 230),
    ],
    # Deep navy turning to the teal and gold of the stadium: the way to the
    # Wizard Stadium.
    'stadium': [
        (8, 10, 22),
        (20, 22, 48),
        (34, 40, 84),
        (40, 78, 112),
        (44, 124, 128),
        (70, 176, 150),
        (232, 184, 74),
        (255, 230, 160),
        (255, 255, 240),
    ],
    # The grass of Pixel Lands with a golden rim: the way home.
    'home': [
        (10, 26, 14),
        (18, 48, 31),
        (30, 85, 52),
        (51, 128, 70),
        (70, 184, 102),
        (92, 212, 131),
        (246, 215, 67),
        (255, 240, 160),
        (255, 255, 255),
    ],
}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16


def frame(t: float, scale: float = 1.0, stars: bool = False) -> np.ndarray:
    """Palette indices of one frame (-1 is transparent). [t] runs 0..1 over
    the loop; [scale] shrinks the portal while it opens; [stars] scatters
    stars through the swirl."""
    radius = RADIUS * scale
    out = np.full((CELL, CELL), -1)
    if radius < 1.5:
        out[CELL // 2 - 1:CELL // 2 + 1, CELL // 2 - 1:CELL // 2 + 1] = 8
        return out
    ys, xs = np.mgrid[0:CELL, 0:CELL].astype(np.float64)
    dx = xs + 0.5 - CELL / 2
    dy = ys + 0.5 - CELL / 2
    rho = np.hypot(dx, dy)
    phi = np.arctan2(dy, dx)
    turn = t * 2 * math.pi
    rim = max(2.0, 3.2 * scale)

    # The vortex: spiral arms that brighten towards the rim.
    inner = rho < radius - rim
    depth = np.clip(rho / max(radius - rim, 1), 0, 1)
    spiral = np.sin(ARMS * phi + 5.5 * np.log(np.maximum(rho, 0.5) / radius) + ARMS * turn)
    value = depth ** 1.3 * (0.62 + 0.38 * spiral) * 6.2 + 0.4
    level = np.floor(value + BAYER[ys.astype(int) % 4, xs.astype(int) % 4] - 0.5)
    vortex = np.clip(level, 0, 6).astype(int)
    out = np.where(inner, vortex, out)

    # The rim: bright, with a highlight running round it.
    band = (rho >= radius - rim) & (rho < radius - 0.6)
    glint = np.cos(phi - turn) * 0.5 + 0.5
    glint2 = np.cos(phi - turn + math.pi) * 0.5 + 0.5
    shine = np.maximum(glint ** 8, glint2 ** 8 * 0.7)
    edge = np.clip((rho - (radius - rim)) / rim, 0, 1)
    rim_value = 6 + np.where(shine > 0.55, 2, np.where(shine > 0.18, 1, 0))
    rim_value = np.where(edge < 0.3, np.minimum(rim_value, 7) - 1, rim_value)
    out = np.where(band, np.clip(rim_value, 0, 8), out)

    # Stars turn slowly with the swirl, deep inside it.
    if stars and scale >= 0.5:
        for i in range(9):
            a = i * 2.39996 + turn / ARMS
            r = (radius - rim - 2) * math.sqrt((i + 0.5) / 9)
            x = int(CELL / 2 + math.cos(a) * r)
            y = int(CELL / 2 + math.sin(a) * r)
            if 0 <= x < CELL and 0 <= y < CELL and inner[y, x]:
                out[y, x] = 8 if i % 3 else 7

    # A dark outline, one pixel thick, holds it together on any background.
    disc = rho < radius + 0.4
    out = np.where(disc & (out < 0), 6, out)
    pad = np.pad(disc, 1)
    ring = disc & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    out = np.where(ring, 1, out)

    # Motes fall in along the arms; sparks twinkle outside.
    for i in range(6):
        a = i * math.pi / 3 + 0.4
        k = (t * 2 + i / 6) % 1
        r = (radius - rim - 1) * (1 - k)
        x = int(CELL / 2 + math.cos(a - k * 2.2) * r)
        y = int(CELL / 2 + math.sin(a - k * 2.2) * r)
        if 0 <= x < CELL and 0 <= y < CELL and out[y, x] >= 0 and r > 2:
            out[y, x] = 8 if k < 0.6 else 7
    if scale >= 1:
        for i in range(7):
            a = i * 2 * math.pi / 7 + 0.9
            phase = (t * 3 + i * 0.37) % 1
            d = radius + 2.5 + (i % 3)
            x = int(CELL / 2 + math.cos(a) * d)
            y = int(CELL / 2 + math.sin(a) * d)
            if phase < 0.18:
                spark = [(0, 0)]
            elif phase < 0.36:
                spark = [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]
            elif phase < 0.5:
                spark = [(0, 0)]
            else:
                spark = []
            for sx, sy in spark:
                px, py = x + sx, y + sy
                if 0 <= px < CELL and 0 <= py < CELL and out[py, px] < 0:
                    out[py, px] = 8 if (sx, sy) == (0, 0) else 7
    return out


def to_image(index: np.ndarray, palette: list) -> Image.Image:
    rgba = np.zeros(index.shape + (4,), dtype=np.uint8)
    for i, color in enumerate(palette):
        rgba[index == i] = color + (255,)
    return Image.fromarray(rgba, 'RGBA')


# The signs above the portals. 'w' is the brightest tone, 'p' the next and
# 'a' an accent; every shape gets a one-pixel outline in the portal's own
# outline colour, so it reads on a day sky and in space alike.
MARKS = {
    'home': [
        '....w....',
        '...waw...',
        '..waaaw..',
        '.waaaaaw.',
        'wwwwwwwww',
        '.wwwwwww.',
        '.wwppwww.',
        '.wwppwww.',
        '.wwppwww.',
    ],
    'ice': [
        '....w....',
        '.w..w..w.',
        '..w.w.w..',
        '...pwp...',
        'wwwwawwww',
        '...pwp...',
        '..w.w.w..',
        '.w..w..w.',
        '....w....',
    ],
    'fire': [
        '....w....',
        '...ww....',
        '...wpw...',
        '..wppw.w.',
        '.wwpapwww',
        '.wpaaapw.',
        '.wpaaapw.',
        '..wpapw..',
        '...www...',
    ],
    'stadium': [
        '..wwwww..',
        '.ww...ww.',
        '.w.....w.',
        '.w.....w.',
        '.ww...ww.',
        '..wwwww..',
        '....p....',
        '....p....',
        '...ppp...',
    ],
    'moon': [
        '...www...',
        '..wwp....',
        '.wwp.....',
        '.wwp...a.',
        '.wwp..aaa',
        '.wwp...a.',
        '.wwp.....',
        '..wwp....',
        '...www...',
    ],
}


def mark(name: str, palette: list) -> Image.Image:
    rows = MARKS[name]
    if name == 'home':
        # A gold roof over white walls and a green door.
        tones = {'w': (255, 255, 255), 'a': palette[6], 'p': palette[3]}
    else:
        tones = {'w': palette[8], 'p': palette[6], 'a': palette[7]}
    if name == 'stadium':
        # A gold goal ring on a pale gold pole, as on the pitch.
        tones = {'w': palette[6], 'p': palette[7], 'a': palette[7]}
    if name == 'fire':
        # A flame: pale gold outside, a hot white heart.
        tones = {'w': palette[6], 'p': palette[7], 'a': palette[8]}
    h, w = len(rows), len(rows[0])
    image = Image.new('RGBA', (w + 2, h + 2))
    filled = {(x + 1, y + 1) for y, row in enumerate(rows)
              for x, c in enumerate(row) if c != '.'}
    for x, y in [(x, y) for x in range(w + 2) for y in range(h + 2)]:
        if (x, y) in filled:
            continue
        if any((x + dx, y + dy) in filled
               for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            image.putpixel((x, y), palette[1] + (255,))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != '.':
                image.putpixel((x + 1, y + 1), tones[c] + (255,))
    return image


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    for name, palette in PALETTES.items():
        stars = name == 'moon'
        sheet = Image.new('RGBA', (CELL * LOOP, CELL * 2))
        for i in range(LOOP):
            sheet.paste(to_image(frame(i / LOOP, stars=stars), palette),
                        (i * CELL, 0))
        for i, scale in enumerate([0.12, 0.32, 0.55, 0.8, 1.08, 1.0]):
            sheet.paste(to_image(frame(0, scale, stars=stars), palette),
                        (i * CELL, CELL))
        sheet.save(os.path.join(OUT, f'{name}.png'), optimize=True)
        mark(name, palette).save(os.path.join(OUT, f'{name}_mark.png'),
                                 optimize=True)
    print('wrote', ', '.join(f'{n}.png' for n in PALETTES), 'and their marks')


if __name__ == '__main__':
    main()
