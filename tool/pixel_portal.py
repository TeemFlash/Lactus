#!/usr/bin/env python3
"""The signs above the portals of Lactus, drawn as 32-bit pixel art.

Writes assets/images/portals/<world>_mark.png, the sign that bobs above a
portal to say where it leads: a house for home, a snowflake for Ice Peak, a
crescent for the Moon, a flame for the Ember Lands, a goal ring for the
Wizard Stadium, and for the worlds of myth a bolt, a rune, a trident, a
skull, the key of life, a sun, a red gate and a stepped
pyramid; for the worlds of tales a ring, a skull over crossed bones, a street
lamp, a die and an oil lamp; for the World of Fitness a dumbbell. The portals themselves are drawn by the game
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
    # Deep navy turning to the teal and gold of the arena: the way to the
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
    # Sky, marble and gold.
    'olympus': [
        (18, 30, 70),
        (36, 64, 126),
        (60, 100, 170),
        (90, 140, 205),
        (130, 175, 225),
        (190, 205, 225),
        (242, 198, 74),
        (255, 236, 150),
        (255, 255, 255),
    ],
    # Dusk and runes of light.
    'asgard': [
        (16, 14, 40),
        (30, 28, 82),
        (50, 48, 120),
        (70, 80, 150),
        (60, 130, 170),
        (80, 180, 200),
        (255, 216, 90),
        (150, 244, 255),
        (255, 255, 255),
    ],
    # Deep water.
    'atlantis': [
        (6, 24, 44),
        (14, 50, 86),
        (20, 80, 124),
        (30, 120, 160),
        (50, 160, 190),
        (90, 200, 210),
        (240, 220, 130),
        (200, 255, 250),
        (255, 255, 255),
    ],
    # Violet dark and cold fire.
    'underworld': [
        (8, 4, 20),
        (26, 20, 40),
        (50, 38, 80),
        (80, 60, 120),
        (60, 120, 130),
        (60, 180, 170),
        (86, 224, 200),
        (176, 124, 255),
        (242, 236, 220),
    ],
    # Sand and lapis.
    'sands': [
        (30, 16, 14),
        (74, 42, 26),
        (120, 70, 40),
        (170, 110, 60),
        (210, 150, 80),
        (240, 190, 110),
        (58, 166, 196),
        (255, 224, 90),
        (255, 244, 200),
    ],
    # The great blue sky and its sun.
    'tengri': [
        (4, 40, 70),
        (8, 70, 120),
        (0, 110, 160),
        (0, 150, 190),
        (0, 175, 202),
        (110, 210, 225),
        (255, 216, 74),
        (255, 236, 140),
        (255, 255, 230),
    ],
    # A red gate in a spring night.
    'spirits': [
        (20, 10, 40),
        (50, 20, 60),
        (90, 30, 80),
        (140, 40, 80),
        (190, 50, 60),
        (226, 76, 60),
        (242, 104, 74),
        (255, 190, 210),
        (255, 240, 246),
    ],
    # Stone, jungle and gold.
    'sun': [
        (14, 36, 30),
        (26, 60, 46),
        (40, 100, 60),
        (70, 140, 80),
        (120, 120, 90),
        (180, 150, 100),
        (246, 194, 60),
        (76, 224, 192),
        (255, 244, 190),
    ],
    # Leather and gold.
    'road': [
        (20, 12, 8),
        (52, 32, 16),
        (92, 58, 24),
        (136, 90, 34),
        (178, 124, 44),
        (214, 160, 60),
        (244, 196, 72),
        (255, 224, 130),
        (255, 252, 220),
    ],
    # Night sea and old gold.
    'corsairs': [
        (4, 16, 28),
        (10, 36, 56),
        (16, 60, 84),
        (24, 92, 112),
        (38, 128, 138),
        (70, 170, 164),
        (240, 192, 72),
        (255, 224, 150),
        (244, 255, 250),
    ],
    # Snow and lamplight.
    'winter': [
        (16, 26, 60),
        (34, 54, 108),
        (56, 84, 156),
        (84, 122, 196),
        (124, 164, 224),
        (168, 202, 242),
        (255, 206, 110),
        (255, 232, 170),
        (255, 255, 255),
    ],
    # Jungle and ivory.
    'jungle': [
        (6, 24, 14),
        (14, 52, 28),
        (24, 86, 42),
        (36, 122, 56),
        (56, 160, 72),
        (92, 200, 92),
        (232, 220, 184),
        (130, 255, 170),
        (255, 255, 240),
    ],
    # Dusk and lamp gold.
    'lamp': [
        (22, 10, 46),
        (52, 26, 92),
        (86, 42, 132),
        (130, 58, 156),
        (176, 76, 160),
        (224, 112, 150),
        (255, 200, 70),
        (255, 226, 130),
        (255, 250, 224),
    ],
    # Hot pink, violet and yellow.
    'fitness': [
        (30, 12, 60),
        (58, 30, 104),
        (106, 52, 184),
        (192, 44, 108),
        (255, 106, 168),
        (60, 212, 200),
        (255, 220, 76),
        (255, 236, 150),
        (255, 255, 255),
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
    'olympus': [
        '.....ww..',
        '....ww...',
        '...ww....',
        '..ww.....',
        '.wwwwww..',
        '....ww...',
        '...ww....',
        '..ww.....',
        '..w......',
    ],
    'asgard': [
        '..wwwww..',
        '.w..p..w.',
        'w.p.p.p.w',
        'w..ppp..w',
        'w.p.p.p.w',
        'w...p...w',
        '.w..p..w.',
        '..wwwww..',
        '....p....',
    ],
    'atlantis': [
        'w...w...w',
        'ww..w..ww',
        'w...w...w',
        'w...w...w',
        'ww..w..ww',
        '.wwwwwww.',
        '....p....',
        '....p....',
        '....p....',
    ],
    'underworld': [
        '..wwwww..',
        '.wwwwwww.',
        'wwwwwwwww',
        'w.a.w.a.w',
        'w...w...w',
        'wwww.wwww',
        '.wwwwwww.',
        '..w.w.w..',
        '..w.w.w..',
    ],
    'sands': [
        '...www...',
        '..w...w..',
        '..w...w..',
        '...w.w...',
        'wwwwwwwww',
        'wwwwwwwww',
        '...pwp...',
        '...www...',
        '...www...',
    ],
    'tengri': [
        'w...w...w',
        '.w..w..w.',
        '...www...',
        '..wpppw..',
        'wwwpapwww',
        '..wpppw..',
        '...www...',
        '.w..w..w.',
        'w...w...w',
    ],
    'spirits': [
        'wwwwwwwww',
        '.ppppppp.',
        '...p.p...',
        '.ppppppp.',
        '..p...p..',
        '..p...p..',
        '..p...p..',
        '..p...p..',
        '..w...w..',
    ],
    'road': [
        '...www...',
        '..w...w..',
        '.w.....w.',
        'w..ppp..w',
        'w.pp.pp.w',
        'w..ppp..w',
        '.w.....w.',
        '..w...w..',
        '...www...',
    ],
    'corsairs': [
        '..wwwww..',
        '.wwwwwww.',
        '.w..w..w.',
        '.wwwwwww.',
        '..w.w.w..',
        'p.......p',
        '.pp...pp.',
        '...ppp...',
        '.pp...pp.',
    ],
    'winter': [
        '....w....',
        '..wwwww..',
        '..wpppw..',
        '..wpppw..',
        '..wpppw..',
        '...www...',
        '....w....',
        '....w....',
        '..wwwww..',
    ],
    'jungle': [
        '.wwwwwww.',
        'wwwwwwwww',
        'ww.www.ww',
        'wwwwwwwww',
        'wwww.wwww',
        'wwwwwwwww',
        'ww.www.ww',
        'wwwwwwwww',
        '.wwwwwww.',
    ],
    'lamp': [
        '....p....',
        '...ppp...',
        '.w.www..w',
        'w.wwwwwww',
        'w.wwwwww.',
        '.wwwwww..',
        '...ww....',
        '..wwww...',
        '.wwwwww..',
    ],
    'fitness': [
        '.ww...ww.',
        'www...www',
        'www...www',
        'wwwpppwww',
        'wwwpppwww',
        'www...www',
        'www...www',
        '.ww...ww.',
    ],
    'sun': [
        '....w....',
        '...wpw...',
        '...wpw...',
        '..wwpww..',
        '..wwpww..',
        '.wwwpwww.',
        '.wwwpwww.',
        'wwwwpwwww',
        'wwwwpwwww',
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
    if name in ('olympus', 'tengri'):
        tones = {'w': palette[6], 'p': palette[7], 'a': palette[8]}
    if name == 'spirits':
        tones = {'w': palette[8], 'p': palette[6], 'a': palette[7]}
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
