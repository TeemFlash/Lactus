#!/usr/bin/env python3
"""The Pixel Lands portal, drawn as 32-bit pixel art.

Writes assets/images/portal.png, a sheet of CELL x CELL frames:

* row 0: LOOP frames of the open portal. Three spiral arms of violet light
  turn into a dark core inside a bright rim, sparks twinkle around it and
  motes fall inwards. The loop is seamless.
* row 1: OPEN frames of the portal growing from a point, with a little
  overshoot, played once when it appears.

and assets/images/portal_arrow.png, the double chevron that bobs above the
portal to say it lifts the ball upwards.

Everything comes from this script: no outside art. Run from the repository
root:  python3 tool/pixel_portal.py
"""

from __future__ import annotations

import math
import os

import numpy as np
from PIL import Image

OUT = 'assets/images'
CELL = 56
LOOP = 12
OPEN = 6
RADIUS = 22  # the ring's outer edge: 0.8 world units at 27 pixels per unit
ARMS = 3

PALETTE = [
    (10, 4, 24),  # 0 the void
    (27, 10, 61),  # 1 outline
    (47, 18, 112),  # 2
    (75, 31, 168),  # 3
    (115, 52, 214),  # 4
    (165, 75, 235),  # 5
    (216, 108, 242),  # 6
    (247, 168, 255),  # 7
    (255, 255, 255),  # 8
]
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16


def frame(t: float, scale: float = 1.0) -> np.ndarray:
    """Palette indices of one frame (-1 is transparent). [t] runs 0..1 over
    the loop; [scale] shrinks the portal while it opens."""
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


def to_image(index: np.ndarray) -> Image.Image:
    rgba = np.zeros(index.shape + (4,), dtype=np.uint8)
    for i, color in enumerate(PALETTE):
        rgba[index == i] = color + (255,)
    return Image.fromarray(rgba, 'RGBA')


ARROW = [
    '....oo....',
    '...owwo...',
    '..owppwo..',
    '.owpooawo.',
    'owpo..oawo',
    'ooo.oo.ooo',
    '...owwo...',
    '..owppwo..',
    '.owpooawo.',
    'owpo..oawo',
    'ooo....ooo',
]
ARROW_TONES = {'o': PALETTE[1], 'w': PALETTE[8], 'p': PALETTE[7], 'a': PALETTE[6]}


def arrow() -> Image.Image:
    image = Image.new('RGBA', (len(ARROW[0]), len(ARROW)))
    for y, row in enumerate(ARROW):
        for x, c in enumerate(row):
            if c != '.':
                image.putpixel((x, y), ARROW_TONES[c] + (255,))
    return image


def main() -> None:
    sheet = Image.new('RGBA', (CELL * LOOP, CELL * 2))
    for i in range(LOOP):
        sheet.paste(to_image(frame(i / LOOP)), (i * CELL, 0))
    for i, scale in enumerate([0.12, 0.32, 0.55, 0.8, 1.08, 1.0]):
        sheet.paste(to_image(frame(0, scale)), (i * CELL, CELL))
    sheet.save(os.path.join(OUT, 'portal.png'), optimize=True)
    arrow().save(os.path.join(OUT, 'portal_arrow.png'), optimize=True)
    print('wrote portal.png and portal_arrow.png')


if __name__ == '__main__':
    main()
