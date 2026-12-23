#!/usr/bin/env python3
"""The signs above the portals of Lactus, drawn as 32-bit pixel art.

Writes assets/images/portals/<world>_mark.png, the sign that bobs above a
portal to say where it leads: a house for home, a snowflake for Ice Peak, a
crescent for the Moon, a flame for the Ember Lands and a goal ring for the
Wizard Stadium. The portals themselves are drawn by the game
(lib/game/art/spark_portal.dart).

Everything comes from this script: no outside art. Run from the repository
root:  python3 tool/pixel_portal.py
"""

from __future__ import annotations

import os

from PIL import Image

OUT = 'assets/images/portals'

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
        mark(name, palette).save(os.path.join(OUT, f'{name}_mark.png'),
                                 optimize=True)
    print('wrote the marks of', ', '.join(PALETTES))


if __name__ == '__main__':
    main()
