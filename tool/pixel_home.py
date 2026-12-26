"""Carries Pixel Lands on all the way round the ball: home_sky.png and
home_land.png in assets/worlds/, 1080 art pixels across.

The first 270 columns are the owner's picture (home.jpg and home_ground.webp,
four pixels to an art pixel), untouched. Beyond it the same sky, soil and grass
go on over the meadow that lib/game_core/terrain.dart describes, with the
picture's own trees, flowers and clouds set out anew, each in a place of its
own: nothing is mirrored.

    pip install numpy pillow opencv-python-headless
    python3 tool/pixel_home.py
"""

import os
import re

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
WORLDS = os.path.join(HERE, "..", "assets", "worlds", "")
WIDE, ROUND, TALL, UNIT = 270, 1080, 480, 27

photo = np.array(Image.open(WORLDS + "home.jpg").convert("RGB"))
sky = photo[2::4, 2::4].astype(int)
ground = np.array(Image.open(WORLDS + "home_ground.webp").convert("RGBA"))
ABOVE = TALL * 4 - ground.shape[0]  # the ground picture stands at the foot of the sky
land = np.zeros((TALL, WIDE, 4), np.uint8)
for row in range(TALL):
    y = row * 4 + 2 - ABOVE
    if y >= 0:
        land[row] = ground[y, 2::4]
land[land[..., 3] < 128] = 0
land[land[..., 3] > 0, 3] = 255
dice = np.random.RandomState(5)

# --- The sky without its clouds: dithered bands that repeat every few columns.
STEP = 12
bare = np.zeros((TALL, STEP, 3), int)
for row in range(TALL):
    for k in range(STEP):
        some = sky[row, k::STEP]
        # Clouds and the sun are lighter than the sky behind them.
        dark = some[np.argsort(some.sum(1))][: max(3, len(some) // 3)]
        bare[row, k] = np.median(dark, 0)
# A stray ray of the sun is not part of the pattern.
bare = np.median([np.roll(bare, k, 0) for k in (-4, -2, 0, 2, 4)], 0).astype(int)
bare[:4], bare[-4:] = bare[4], bare[-5]
sky_ring = np.tile(bare, (1, ROUND // STEP, 1))
sky_ring[:, :WIDE] = sky

light = np.abs(sky - np.tile(bare, (1, WIDE // STEP + 1, 1))[:, :WIDE]).sum(-1) > 26
light = cv2.morphologyEx(np.uint8(light), cv2.MORPH_OPEN, np.ones((2, 2), np.uint8))
_, parts = cv2.connectedComponents(light, connectivity=8)


def cloud(top, left, low, right):
    """A cloud of the picture, cut out."""
    box = parts[top:low, left:right]
    seen = np.bincount(box[box > 0])
    outline = np.uint8(box == seen.argmax())
    edges, _ = cv2.findContours(outline, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    mask = cv2.drawContours(outline.copy(), edges, -1, 1, cv2.FILLED) > 0
    return sky[top:low, left:right], mask


def lay(piece, row, column):
    colors, mask = piece
    for y, x in zip(*np.where(mask)):
        to = (column + x) % ROUND
        if 0 <= row + y < TALL and to >= WIDE:
            sky_ring[row + y, to] = colors[y, x]


big = cloud(38, 0, 102, 147)  # its left end is beyond the picture
small = cloud(124, 44, 146, 114)
right = cloud(86, 166, 137, 270)  # and the right end of this one
low = cloud(143, 0, 179, 70)


right[1][47:, :60] = False  # a trail that touches its foot


def join(row, column, piece):
    """Two clouds that the picture cuts through make one: piece is laid so
    that it ends in this column, with its foot level with that of the other."""
    left, other = piece
    foot = np.where(left[1][:, -1])[0][-1] - np.where(other[1][:, 0])[0][-1]
    lay(left, row - foot, column - left[1].shape[1])
    lay(other, row, column)


# What the picture's edges cut through goes on beyond them.
half = right[0][:, :62], right[1][:, :62]
join(38, ROUND, (right, big))
join(143, ROUND, (half, low))
foot = np.where(right[1][:, -1])[0][-1] - np.where(big[1][:, 0])[0][-1]
lay(big, 86 + foot, WIDE)
join(16, 664, (right, big))
lay(small, 176, 330)
lay(small, 60, 452)
lay(small, 150, 520)
lay(small, 128, 740)
lay(small, 84, 842)
lay(small, 178, 890)

# --- The ground.
TERRAIN = open(os.path.join(HERE, "..", "lib", "game_core", "terrain.dart")).read()


def text_line(name):
    """A line of the terrain, as places of (x, y) in world units."""
    text = TERRAIN.split(name)[1].split("];")[0]
    return [(float(x), float(y)) for x, y in re.findall(r"Vec2\(([\d.]+), ([\d.]+)\)", text)]


line = [(10.0, 3.2), *text_line("const _pixelLandsMeadow")]
line.append((40.0, line[-1][1]))
xs, ys = zip(*line)
columns = np.arange(WIDE, ROUND)
top = np.round(TALL - np.interp((columns + 0.5) / UNIT, xs, ys) * UNIT).astype(int)
# The picture's own grass edge, found from above in its flat parts.
solid = land[..., 3] > 0


def surface(column, guess):
    return next(row for row in range(guess, TALL) if solid[row, column])


flats = [(203, 228, 393), (238, 246, 393)]  # columns of flat turf, and its row
ring = np.zeros((TALL, ROUND, 4), np.uint8)
ring[:, :WIDE] = land

# Soil: the picture's soil from the right bank, dark with depth, in patches of
# uneven width so that it never repeats.
bank_top = 393
at = 0
while at < len(columns):
    first, last, _ = flats[0] if dice.rand() < 0.75 else flats[1]
    wide = min(dice.randint(5, last - first + 1), len(columns) - at)
    start = dice.randint(first, last - wide + 1) if last - first > wide else first
    for k in range(wide):
        column = columns[at + k]
        source = land[bank_top - 1 :, start + min(k, last - first - 1)]
        room = TALL - top[at + k]
        take = min(room + 1, len(source))
        ring[top[at + k] - 1 : top[at + k] - 1 + take, column] = source[:take]
        if room + 1 > take:
            ring[top[at + k] - 1 + take :, column] = (0, 0, 0, 255)
    at += wide
# --- What stands on it: cut out of the picture and set out anew.
hill = text_line("const pixelLandsGround")
hill = np.round(TALL - np.interp((np.arange(WIDE) + 0.5) / UNIT, *zip(*hill)) * UNIT)
standing = np.uint8(solid & (np.arange(TALL)[:, None] < hill - 1))
standing[376:, 256:] = 0  # half a bush at the picture's edge
_, things, boxes, _ = cv2.connectedComponentsWithStats(standing, connectivity=8)
behind = np.zeros_like(ring)


def cut(first, last, *numbers, rows=(0, TALL)):
    """The things with these numbers between two columns, down to the turf."""
    mask = np.isin(things, numbers)[rows[0] : rows[1], first:last]
    count, parts, sizes, _ = cv2.connectedComponentsWithStats(np.uint8(mask), connectivity=8)
    if numbers == (3,):  # two trees whose branches meet: not a twig of the other
        mask = parts == 1 + sizes[1:, 4].argmax()
    foot = int(np.median(hill[first:last])) - rows[0]
    colors = land[rows[0] : rows[1], first:last]
    return colors, mask, foot


def stand(piece, column):
    """Sets a piece on the meadow; what would hang over a slope is let down."""
    colors, mask, foot = piece
    middle = column + mask.shape[1] // 2
    drop = top[middle % ROUND - WIDE] - foot
    for y, x in zip(*np.where(mask)):
        behind[y + drop, (column + x) % ROUND] = colors[y, x]
        if y >= foot - 3:
            for more in range(1, 7):
                if behind[y + drop + more, (column + x) % ROUND, 3] == 0:
                    behind[y + drop + more, (column + x) % ROUND] = colors[y, x]


chest = land[404:417, 96:111]
oak, tall = cut(0, 37, 2), cut(35, 71, 1)
young, twin = cut(198, 233, 3), cut(233, 270, 3)
bush, tuft = cut(71, 111, 5), cut(152, 158, 13)
fungus, reeds = cut(110, 121, 10), cut(134, 144, 12)
stand((bush[0][:, 13:], bush[1][:, 13:], bush[2]), WIDE)
for piece, column in (
    *((tall, 318), (reeds, 356), (fungus, 372), (young, 402), (tuft, 446), (bush, 470)),
    *((reeds, 524), (oak, 548), (tuft, 600), (fungus, 616), (twin, 652), (reeds, 700)),
    *((bush, 716), (tuft, 770), (tall, 800), (oak, 846), (fungus, 890), (reeds, 914)),
    *((tuft, 940), (young, 962), (bush, 1006), (reeds, 1056)),
):
    stand(piece, column)
box = np.zeros((13, 15), bool)
box[1:, 1:] = True
stand((chest, box, 13), 586)
free = (ring[..., 3] == 0) & (behind[..., 3] > 0)
free[:, :WIDE] = False
ring[free] = behind[free]

first = np.where(ring[..., 3].any(1))[0][0]
Image.fromarray(ring[first:]).save(WORLDS + "home_land.png", optimize=True)
Image.fromarray(sky_ring.astype(np.uint8)).save(WORLDS + "home_sky.png", optimize=True)
if os.environ.get("SHOW"):
    whole = sky_ring.astype(np.uint8)
    whole[ring[..., 3] > 0] = ring[ring[..., 3] > 0][:, :3]
    Image.fromarray(whole).resize((2160, 960), 0).save(os.environ["SHOW"])
