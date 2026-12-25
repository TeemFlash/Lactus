"""Turns the owner's picture of a golden temple above the clouds into the
scenery of Olympus: olympus_*.png in assets/worlds/myth/.

The picture is 736 x 1309. It is brought onto the art grid of the game, 270
pixels across, with small palettes, and carried on all the way round the
viewer, 1080 columns:
  sky   the clouds with the low sun, a second temple far off and a far bank.
        Behind the mountain and all the way round the picture's own clouds go
        on in mirror images, bent so that they do not look alike;
  land  the mountain with its temple and terraces, a slope added where the
        picture ends, terraces elsewhere in the clouds, the clouds before them;
  near  the low bank of cloud in front, which drifts.

    pip install numpy pillow opencv-python-headless
    python3 tool/pixel_olympus.py <picture.jpg>

The picture itself is not in the repository.
"""

import sys

import cv2
import numpy as np

from panorama import *

photo = cv2.imread(sys.argv[1])
assert photo.shape == (1309, 736, 3), photo.shape
MORE = 100  # rows of sky above the art grid, for tall phones
HIGH = MORE + TOP  # rows of sky above the picture
ROWS = HIGH + TALL
SUN = 270  # the column of the sun; the picture ends in the middle of it
Y, X = np.mgrid[0:TALL, 0:WIDE].astype(np.float32)


def noise(wide, tall, seed):
    return ring_noise(wide, tall, seed)[:, :WIDE]


soft = shrink(photo, sharp=0, color=1)  # for weaving; sharpened at the end
art = crisp(soft)


# --- The mountain.
def rough(*points):
    return shape(photo, *points)


mountain = rough(
    *((0, 62), (35, 46), (52, 31), (75, 60), (176, 42), (180, 3), (212, 8), (214, 40)),
    *((330, 140), (318, 162), (303, 165), (303, 215), (290, 228), (287, 380), (292, 460)),
    *((328, 492), (326, 515), (300, 517), (330, 545), (368, 560), (396, 628), (410, 616)),
    *((440, 638), (458, 700), (458, 728), (500, 738), (488, 700), (494, 690), (508, 706)),
    *((516, 700), (524, 676), (533, 678), (530, 755), (546, 775), (540, 802), (562, 850)),
    *((575, 822), (592, 868), (636, 886), (637, 816), (648, 814), (646, 850), (656, 820)),
    *((670, 820), (674, 885), (682, 900), (650, 930), (610, 955), (570, 1000), (540, 1010)),
    *((470, 1010), (430, 1040), (425, 1065), (465, 1074), (484, 1064), (485, 1110)),
    *((480, 1130), (500, 1178), (532, 1158), (552, 1190), (602, 1210), (602, 1245)),
    *((520, 1262), (430, 1242), (380, 1212), (330, 1252), (270, 1212), (200, 1178)),
    *((130, 1170), (85, 1110), (75, 990), (0, 950)),
)
solid = down(mountain)
light = art.mean(-1)
# The sky does not show between the arms of the statues.
for left, top, right, bottom in ((176, 242, 197, 268), (230, 296, 249, 322)):
    statue = np.zeros_like(solid)
    statue[top:bottom, left:right] = True
    solid &= ~(statue & (light > 150))

# --- Clouds all the way round.
RY, RX = np.mgrid[-HIGH:TALL, 0:ROUND].astype(np.float32)
ANTI = (SUN + ROUND // 2) % ROUND  # the column with the sun at one's back


def sample(x, y):
    """The clouds of the picture at places between its pixels."""
    x, y = np.float32(x), np.float32(y)
    return cv2.remap(open_sky, x, y, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)


def fold(x, left, right):
    """x, going back and forth between left and right."""
    wide = right - left
    return left + wide - np.abs((x - left) % (2 * wide) - wide)


# Where the mountain stands, the clouds beside it go on in a mirror image.
LEFT, RIGHT = 127, 269
open_sky = soft.copy()
covered = grow(solid, 5)
open_sky[covered] = fill(soft, covered)[covered]
slope = np.interp(
    np.arange(TALL),
    (0, 170, 250, 300, 312, 350, 366, 374, 406, 414, 480),
    (127, 122, 176, 214, 232, 236, 216, 170, 178, 218, 224),
)
filled = open_sky.copy()
for row, edge in enumerate(slope):
    columns = np.arange(int(edge) + 1)
    filled[row, columns] = open_sky[row, fold(columns, edge, 269.0).astype(int)]
# Lower down there is too little beside it; the clouds below the ledge serve.
lower = np.roll(np.pad(open_sky, ((0, 140), (0, 60), (0, 0)), mode="reflect"), (-128, -56), (0, 1))
lower = lower[:TALL, :WIDE]
deep = np.clip((Y - 236 + noise(9, 5, 24) * 5) / 12, 0, 1) * np.clip(
    (slope[:, None] - X) / 9 + 0.5, 0, 1
)
open_sky = np.float32(filled * (1 - deep[..., None]) + lower * deep[..., None])

# From the sun the clouds go back over the same columns to both sides, but
# bent and shifted more and more, until the two ways meet with the sun at
# one's back.
bend = ring_noise(44, 50, 21, ROWS) * 11, ring_noise(60, 56, 22, ROWS) * 13
ways = []
for x in (np.where(RX > ANTI - 60, RX - ROUND, RX), RX):
    free = np.clip(np.maximum(LEFT + 10 - x, x - SUN - 40) / 90, 0, 1)
    bent = np.abs(RY + bend[1] * free).clip(0, TALL - 1)
    ways.append(sample(fold(x + bend[0] * free, LEFT, RIGHT), bent))
share = np.clip((RX - ANTI + 45) / 90, 0, 1)[..., None]
share = np.where(RX[..., None] < SUN, 1, share)
sky = ways[1] * (1 - share) + ways[0] * share

# Above the picture the sky clears to a deep blue.
rim = cv2.GaussianBlur(np.tile(sky[HIGH : HIGH + 6].mean(0), (1, 3, 1)), (0, 0), sigmaX=26)
rim = rim[:, ROUND : 2 * ROUND]
rise = np.clip(-RY / 70, 0, 1)[..., None]
clear = rim * (1 - rise) + np.array((116, 84, 48), np.float32) * rise
blend = np.clip((RY + 2) / 12, 0, 1)[..., None]
sky = np.where(RY[..., None] < -2, clear, sky * blend + clear * (1 - blend))


def evening(image):
    """The light is golden towards the sun and cooler away from it."""
    away = np.abs((RX[:1] - SUN + ROUND / 2) % ROUND - ROUND / 2)
    cool = np.clip((away - 150) / 390, 0, 1)[..., None]
    return image * (1 - cool * np.array((0.1, 0.24, 0.34), np.float32))


# --- Banks of cloud that hide the foot of the mountains.
RY, RX = RY[HIGH:], RX[HIGH:]


def bank(crest, columns, rows, seed, shift=0):
    """Cloud below a crest, from the given columns and rows of the picture."""
    puffs = np.abs(ring_noise(13, 1, seed)[0]) * 7 + np.abs(ring_noise(4, 1, seed + 1)[0]) * 2.6
    crest = crest - puffs + 5
    under = RY - crest
    wave = ring_noise(44, 40, seed + 2) * 9, ring_noise(44, 40, seed + 3) * 6
    y = fold(rows[0] + (RY - 300) * 0.9 + wave[1], *rows)
    image = sample(fold(RX + shift + wave[0], *columns), y)
    # Rocks show through the clouds of the picture; mirrored, they look back.
    image = np.maximum(image, cv2.GaussianBlur(image, (0, 0), 13) * 0.93)
    # The sun catches the crests.
    lit = np.exp(-np.clip(under, 0, None) / 5)[..., None]
    image = image * (1 - lit * 0.55) + np.array((160, 226, 255), np.float32) * lit * 0.55
    deep = np.clip(under / 90, 0, 1)[..., None]
    return image * (1 - deep * (0.18, 0.26, 0.32)), under >= 0


# --- The mountains.
def blank():
    return np.zeros((TALL, ROUND, 3), np.float32), np.zeros((TALL, ROUND), bool)


land, ground = blank()


def put(colors, mask, at, lower=0, mirror=False, haze=0.0, dim=1.0):
    """A piece of the mountain with its left edge on column at."""
    if mirror:
        colors, mask = colors[:, ::-1], mask[:, ::-1]
    rows, columns = np.where(mask)
    kept = (rows + lower < TALL) & (rows + lower >= 0)
    rows, columns = rows[kept], columns[kept]
    found = colors[rows, columns] * dim
    found = found * (1 - haze) + np.array((150, 178, 206), np.float32) * haze
    land[rows + lower, (columns + at) % ROUND] = found
    ground[rows + lower, (columns + at) % ROUND] = True


def cut(*points):
    """A piece of the mountain inside a polygon in the picture."""
    mask = down(rough(*points)) & solid
    rows, columns = np.where(mask)
    box = np.s_[rows.min() : rows.max() + 1, columns.min() : columns.max() + 1]
    return art[box], mask[box]


# Far off, a second mountain: this one at half its size.
small = cv2.resize(soft * solid[..., None], (122, 216), interpolation=cv2.INTER_AREA)
cover = cv2.resize(solid.astype(np.float32), (122, 216), interpolation=cv2.INTER_AREA)
small = crisp(small / np.maximum(cover, 0.01)[..., None])
slim = np.clip(np.interp(np.arange(216), (0, 86, 110, 216), (13, 13, 18, 60)), 0, 122).astype(int)
other = cover > 0.5
for row, wide in enumerate(slim):
    if other[row, 0]:
        columns = np.arange(wide)[other[row, :wide]]
        hazy = small[row, columns] * 0.62 + np.array((57, 68, 78))
        land[row + 96, 519 - columns], ground[row + 96, 519 - columns] = hazy, True
put(small, other, 520, 96, haze=0.38)


far_off, far_mask = land, ground
crest = np.interp(
    RX[0],
    (0, 284, 300, 340, 390, 440, 520, 620, 760, 900, 1080),
    (372, 446, 396, 352, 312, 274, 262, 300, 316, 340, 372),
)
haze, haze_mask = bank(crest, (166.0, 269.0), (374, 470), 61)
haze_mask &= RX > SUN + 14

terrace = cut(
    *((205, 1150), (215, 1100), (255, 1040), (258, 1035), (258, 955), (274, 940), (280, 920)),
    *((290, 935), (299, 965), (295, 1030), (318, 1070), (340, 1078), (340, 1010)),
    *(
        (352, 990),
        (370, 992),
        (378, 1020),
        (376, 1076),
        (425, 1078),
        (490, 1060),
        (486, 1110),
        (500, 1178),
    ),
    *((532, 1156), (604, 1208), (604, 1248), (520, 1264), (430, 1244), (330, 1254), (270, 1214)),
)
court = cut(
    *((272, 800), (300, 742), (398, 735), (484, 734), (484, 668), (535, 668), (548, 775)),
    *((562, 850), (592, 866), (634, 886), (634, 808), (676, 812), (684, 900), (610, 957)),
    *((570, 1002), (430, 1012), (425, 1062), (372, 1062), (340, 1000), (300, 940), (330, 850)),
)
shrine = cut(
    *((72, 880), (128, 880), (131, 830), (137, 806), (150, 808), (161, 840), (163, 880)),
    *(
        (178, 882),
        (180, 835),
        (184, 818),
        (196, 820),
        (203, 850),
        (204, 882),
        (224, 890),
        (212, 960),
    ),
    *((240, 985), (200, 1100), (150, 1168), (112, 1040), (79, 965)),
)

# --- What stands in the clouds elsewhere.
land, ground = blank()
for piece, at, top, mirror, dim in (
    (court, 700, 246, True, 0.84),
    (terrace, 838, 300, False, 0.9),
    (shrine, 620, 322, True, 0.8),
    (shrine, 400, 326, False, 0.96),
):
    put(*piece, at, top, mirror, dim=dim)

crest = np.interp(
    RX[0],
    (0, 300, 352, 400, 480, 600, 680, 720, 830, 870, 985, 1010, 1080),
    (480, 480, 440, 398, 404, 398, 392, 372, 372, 400, 404, 420, 480),
)
middle, middle_mask = bank(crest, (166.0, 269.0), (374, 470), 81)
middle_mask &= (RX > 330) & (RX < 1040)
middle = crisp(evening(middle))
land[middle_mask], ground[middle_mask] = middle[middle_mask], True

# The slope that the picture leaves out: the long side of the temple, then
# rock that falls away into the clouds.
reach = np.interp(
    np.arange(TALL),
    (0, 60, 62, 168, 170, 184, 190, 212, 240, 300, 350, 480),
    (27, 27, 32, 32, 40, 42, 66, 80, 46, 62, 78, 96),
)
reach += ring_noise(1, 2.5, 25)[:, 0] * np.interp(np.arange(TALL), (184, 192), (0, 2))
rest = solid & (X < reach[:, None])
put(art, rest, -WIDE, mirror=True, dim=0.93)
put(art, solid, 0)

# --- Put together.
front_crest = np.interp(RX[0], (0, 270, 420, 640, 820, 1080), (438, 446, 436, 430, 438, 438))
front, front_mask = bank(front_crest, (166.0, 269.0), (384, 474), 71)
# In front of the mountain lie the clouds of the picture; they pass into the
# bank on both sides.
line = np.array([np.where(c)[0].max() + 1 if c.any() else 400 for c in solid.T])
line[150:] = np.maximum(line[150:], 436)
x = (RX + ROUND / 2 - 135) % ROUND - ROUND / 2 + 135
mirrored = fold(x, 0, 269).astype(int)
aside = np.maximum(-x, x - SUN)
own = soft[RY.astype(int), mirrored]
near_by = np.clip((62 - aside) / 44, 0, 1)
front_mask = np.where(near_by > 0.5, RY >= line[mirrored] - 1, front_mask)
front = front * (1 - near_by[..., None]) + own * near_by[..., None]
sky = crisp(evening(sky))
for image, mask in ((far_off, far_mask), (crisp(evening(haze)), haze_mask)):
    sky[HIGH:][mask] = image[mask]
front = crisp(evening(front))
land[front_mask], ground[front_mask] = front[front_mask], True
# Nearest of all, a low bank that the game lets drift past.
low = np.interp(RX[0], (0, 200, 430, 700, 860, 1080), (462, 452, 462, 454, 464, 462))
front, front_mask = bank(low, (166.0, 269.0), (384, 474), 91)
front = crisp(evening(front))
save("olympus_sky", paint(sky, tones(sky[:, ::3].reshape(-1, 3), 72)))
palette = tones(np.concatenate([land[ground][::2], front[front_mask][::2]]), 64)
layer("olympus_land", paint(land, palette), ground)
layer("olympus_near", paint(front, palette), front_mask)
