"""Turns the owner's picture of a golden city above the clouds into the
scenery of Asgard: asgard_*.png in assets/worlds/myth/.

The picture is 736 x 1288. It is brought onto the art grid of the game, 270
pixels across, with small palettes, and carried on all the way round the
viewer, 1080 columns:
  sky   the clouds, clearing upwards;
  far   the snowy mountains and plains, and the rainbow over the city;
  land  the city with its bridge and towers. At the picture's edges the city
        goes on in a mirror image and sinks into mist; elsewhere the hall
        of the slain and the world tree stand in it, from the first Asgard
        (tool/asgard_hall.png, tool/asgard_tree.png);
  mist  a low bank of mist, which drifts;
  near  the guards with their spears.

    pip install numpy pillow opencv-python-headless
    python3 tool/pixel_asgard.py <picture.jpg>

The picture itself is not in the repository.
"""

import sys

import cv2
import numpy as np

from panorama import *

photo = cv2.imread(sys.argv[1])
assert photo.shape == (1288, 736, 3), photo.shape
MORE = 100  # rows of sky above the art grid, for tall phones
HIGH = MORE + TOP  # rows of sky above the picture
ROWS = HIGH + TALL
TREE = 675  # the column of the world tree, with the city at one's back
HERE = os.path.dirname(os.path.abspath(__file__))
Y, X = np.mgrid[0:TALL, 0:WIDE].astype(np.float32)
RY, RX = np.mgrid[-HIGH:TALL, 0:ROUND].astype(np.float32)
# How far a column lies to the right of the middle of the picture.
SIDE = (RX - 135 + ROUND / 2) % ROUND - ROUND / 2

soft = shrink(photo, sharp=0, color=1)
# A dark cloud in the corner would come back in every mirror image.
corner = (X < 16 - Y) | (X + Y * 0.5 < 5)
soft[corner] = fill(soft, corner)[corner]
art = crisp(soft, 0.8, 1.12)


def fold(x, left, right):
    """x, going back and forth between left and right."""
    wide = right - left
    return left + wide - np.abs((x - left) % (2 * wide) - wide)


def sample(image, x, y):
    x, y = np.broadcast_arrays(np.float32(x), np.float32(y))
    x, y = x.copy(), y.copy()
    return cv2.remap(image, x, y, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)


# --- What is what in the picture.
def rough(*points):
    return shape(photo, *points)


SKYLINE = (
    *((0, 418), (38, 408), (43, 380), (50, 405), (63, 395), (67, 364), (72, 390), (80, 355)),
    *((86, 385), (100, 380), (108, 352), (118, 375), (130, 372), (136, 348), (144, 370)),
    *((165, 350), (172, 318), (180, 335), (190, 330), (195, 290), (200, 276), (207, 295)),
    *((214, 340), (222, 352), (228, 330), (238, 352), (246, 348), (250, 336), (262, 360)),
    *((272, 338), (280, 355), (290, 335), (303, 300), (306, 275), (312, 268), (318, 285)),
    *((326, 300), (330, 220), (334, 215), (337, 163), (342, 165), (345, 205), (350, 160)),
    *((357, 143), (362, 160), (361, 230), (367, 230), (369, 135), (376, 120), (378, 100)),
    *((382, 122), (398, 115), (401, 85), (412, 75), (420, 45), (428, 30), (437, 45)),
    *((443, 85), (446, 190), (450, 280), (455, 285), (458, 255), (463, 285), (468, 320)),
    *((478, 330), (500, 350), (508, 345), (514, 352), (530, 345), (536, 325), (543, 345)),
    *((560, 355), (572, 352), (578, 320), (585, 240), (590, 203), (597, 240), (606, 345)),
    *((618, 340), (625, 310), (636, 280), (643, 310), (655, 300), (660, 318), (672, 345)),
    *((688, 305), (697, 345), (712, 350), (720, 325), (728, 350), (736, 330)),
)
city = down(rough(*SKYLINE, (736, 1288), (0, 1288)))
left_tower = down(
    rough(
        *((44, 430), (50, 428), (60, 470), (70, 560), (72, 640), (82, 612), (92, 650)),
        *((92, 735), (100, 742), (98, 772), (90, 790), (112, 810), (126, 785), (132, 810)),
        *((128, 890), (134, 935), (120, 965), (112, 1010), (30, 1010), (14, 940), (24, 900)),
        *((20, 780), (5, 755), (8, 735), (12, 700), (26, 690), (38, 640), (42, 520)),
    )
)
right_tower = down(
    rough(
        *((675, 515), (681, 560), (683, 640), (686, 770), (692, 780), (700, 762), (707, 785)),
        *((714, 815), (708, 840), (694, 880), (690, 960), (698, 1020), (692, 1060), (684, 1172)),
        *((640, 1180), (572, 1150), (572, 1050), (564, 1020), (578, 1000), (575, 850)),
        *((584, 838), (596, 875), (614, 850), (618, 812), (634, 800), (636, 755), (644, 745)),
        *((655, 570), (668, 560)),
    )
)
guards = [
    down(rough(*points), 0.4)
    for points in (
        (
            *((184, 1030), (188, 1016), (192, 1035), (192, 1110), (200, 1140), (209, 1150)),
            *((210, 1115), (214, 1115), (218, 1165), (216, 1288), (144, 1288), (148, 1240)),
            *((145, 1130), (162, 1120), (164, 1102), (176, 1096), (183, 1110)),
        ),
        (
            *((544, 1080), (548, 1064), (552, 1085), (552, 1125), (562, 1135), (566, 1155)),
            *((582, 1165), (578, 1200), (584, 1288), (508, 1288), (508, 1185), (515, 1143)),
            *((521, 1145), (518, 1180), (524, 1165), (542, 1155), (542, 1125)),
        ),
    )
]
# The makers' mark at the foot of the picture.
mark = down(rough((652, 1205), (710, 1205), (710, 1265), (652, 1265)), 0.1)

# --- Mist. Its colours are those of the picture: blue in the shade on the
# left, warm where the sun comes from, on the right.
rest = grow(left_tower | right_tower | guards[0] | guards[1] | mark, 1)
plain = fill(soft, rest)
cool = cv2.GaussianBlur(plain[:, 55:85].mean(1, keepdims=True), (1, 0), sigmaX=1, sigmaY=30)
warm = cv2.GaussianBlur(plain[:, 192:215].mean(1, keepdims=True), (1, 0), sigmaX=1, sigmaY=30)
# Higher up the city stands in the way; there the mist goes on, paler.
for side in (cool, warm):
    pale = np.clip((250 - np.arange(250)) / 130, 0, 0.6)[:, None, None]
    side[:250] = side[250] * (1 - pale) + np.array((206, 192, 184)) * pale
sunny = 0.5 + 0.5 * np.cos((RX[HIGH:] - 245) / ROUND * 2 * np.pi)[..., None]
sunny = np.clip(sunny * 1.15 - 0.05, 0, 1)


def billows(seed, wide=17, tall=10):
    """Light and shade on rolling mist."""
    puffs = sum(np.abs(ring_noise(wide / k, tall / k, seed + k)) / k**0.8 for k in (1, 2, 4, 7))
    puffs = cv2.GaussianBlur(np.tile(puffs, 3), (0, 0), 0.8)
    lit = np.roll(puffs, (3, -3), (0, 1)) - puffs
    lit = cv2.GaussianBlur(lit, (0, 0), 0.8)[:, ROUND : 2 * ROUND]
    body = puffs[:, ROUND : 2 * ROUND]
    return lit / lit.std(), (body - body.mean()) / body.std()


def mist(seed, bright=0.0, depth=1.0):
    """Rolling mist all the way round."""
    lit, body = billows(seed)
    lit = lit * np.clip(0.75 + ring_noise(40, 26, seed + 9) * 0.4, 0.15, 1.4)
    base = cool * (1 - sunny) + warm * sunny
    base = base + (body * 9 * depth + bright)[..., None] * np.array((1.0, 0.98, 0.96))
    glow = np.clip(lit, 0, None)[..., None] * np.array((15, 19, 24)) * (0.5 + sunny)
    shade = np.clip(lit, None, 0)[..., None] * np.array((9, 11, 13))
    return np.float32(base + (glow + shade) * depth)


def crested(image, crest, seed):
    """Mist below a crest that catches the light."""
    puffs = np.abs(ring_noise(13, 1, seed)[0]) * 7 + np.abs(ring_noise(4, 1, seed + 1)[0]) * 2.6
    under = RY[-TALL:] - (crest - puffs + 5)
    lit = np.exp(-np.clip(under, 0, None) / 6)[..., None] * (0.25 + 0.4 * sunny)
    return image * (1 - lit) + np.array((222, 232, 246), np.float32) * lit, under >= 0


# --- Mountains and sky, without the city.
bare = fill(soft, grow(city, 3))
hidden = np.arange(116, 174)
mirrored = bare[:, 173 + (173 - hidden)]
share = np.clip((hidden - 116) / 16, 0, 1)[None, :, None]
bare[:, hidden] = bare[:, hidden] * (1 - share) + mirrored * share
bend = ring_noise(46, 60, 21, ROWS) * 10, ring_noise(60, 60, 22, ROWS) * 3
ways = []
for x, left, right in (
    (np.where(RX > TREE - 60, RX - ROUND, RX), 0.0, 110.0),
    (RX, 176.0, 269.0),
):
    free = np.clip(np.maximum(-x, x - 269) / 90, 0, 1)
    inside = np.clip(x, 0, 269) if left == 0 else x
    turned = np.where((x >= 0) & (x <= 269), x, fold(x + bend[0] * free, left, right))
    ways.append(sample(bare, turned, np.abs(RY + bend[1] * free)))
share = np.clip((RX - TREE + 45) / 90, 0, 1)[..., None]
share = np.where(RX[..., None] < 135, 1, share)
open_air = ways[1] * (1 - share) + ways[0] * share

RIDGE = 68  # above the snow, in the pale air
sky = open_air.copy()
# Behind the mountains the pale air goes on, for when they sink.
air = cv2.GaussianBlur(np.tile(sky[HIGH + RIDGE - 6 : HIGH + RIDGE].mean(0), (1, 3, 1)), (0, 0), 24)
sink = np.clip((RY[HIGH + RIDGE :] - RIDGE) / 14, 0, 1)[..., None]
still = open_air[HIGH + RIDGE - 1 : HIGH - 1 : -1]
under = np.concatenate([still, np.repeat(still[-1:], TALL - RIDGE - len(still), 0)])
sky[HIGH + RIDGE :] = under * (1 - sink) + air[:, ROUND : 2 * ROUND] * sink
# Above the picture the clouds thin out into a clear cold sky.
rise = np.clip((-RY - 4 + ring_noise(30, 7, 23, ROWS) * 9) / 95, 0, 1)[..., None]
clear = np.array((158, 122, 84), np.float32) * (1 - rise) + np.array((112, 72, 40)) * rise
sky = np.float32(sky * (1 - rise**0.6) + clear * rise**0.6)

# The bridge of the gods: the rainbow that the picture has begun.
reach = np.hypot(SIDE - 34, RY - 150)
bow = np.zeros((*reach.shape, 1), np.float32)
hue = np.zeros((*reach.shape, 3), np.float32)
COLORS = (
    (190, 90, 120),
    (210, 170, 70),
    (110, 210, 110),
    (70, 225, 250),
    (60, 130, 250),
    (70, 70, 235),
)
for index, color in enumerate(COLORS):
    band = (reach >= 164 + index * 2.4) & (reach < 166.4 + index * 2.4)
    hue[band], bow[band] = color, 0.42
foot = np.clip((86 - RY) / 40, 0, 1)[..., None]
sky = sky * (1 - bow * foot) + hue * bow * foot

far = open_air[HIGH:].copy()
bow, hue, foot = bow[HIGH:], hue[HIGH:], foot[HIGH:]
far = far * (1 - bow * foot) + hue * bow * foot
haze = mist(31, bright=6, depth=0.5)
low = np.clip((RY[HIGH:] - 128 + ring_noise(20, 6, 24) * 7) / 36, 0, 1)[..., None]
far = np.float32(far * (1 - low) + haze * low)
far_mask = RY[HIGH:] >= RIDGE

# --- The city, and what stands in the mist all the way round.
RY, RX, SIDE = RY[HIGH:], RX[HIGH:], SIDE[HIGH:]
sea = mist(41)
near_city = fill(art, rest)
detail = sea[:, :WIDE] - cv2.GaussianBlur(sea[:, :WIDE], (0, 0), 9)
near_city[rest] += detail[rest]
beyond = np.maximum(np.abs(SIDE) - 134.5, 0)
turned = fold(SIDE + 135, 0, 269).astype(int).clip(0, 269)
span = np.where(SIDE > 0, 88, 62) + ring_noise(9, 9, 43) * 13
stays = np.clip((span - beyond) / 48, 0, 1)
# The rock and the falls at the right edge are not doubled.
stays *= 1 - 0.85 * np.exp(-(((RX - 270) / 30) ** 2) - ((RY - 262) / 40) ** 2)
stays[beyond == 0] = 1
rows = RY.astype(int)
line = np.interp(
    RX[0],
    (0, 270, 330, 420, 520, 600, 760, 860, 980, 1080),
    (190, 190, 172, 200, 212, 226, 226, 214, 196, 176),
)
land, ground = crested(sea, line, 44)
ground &= beyond > 0
shown = city[rows, turned] & ((stays > 0.3) | ground & (stays > 0))
stays = stays[..., None]
land = np.where(shown[..., None], near_city[rows, turned] * stays + land * (1 - stays), land)
ground |= shown


def put(colors, mask, at, lower=0, mirror=False, haze=0.0, melt=0, dim=1.0):
    """A piece with its left edge on column at; its foot melts into mist."""
    if mirror:
        colors, mask = colors[:, ::-1], mask[:, ::-1]
    high, wide = mask.shape
    rows, columns = np.where(mask)
    kept = (rows + lower < TALL) & (rows + lower >= 0)
    rows, columns = rows[kept], columns[kept]
    to = rows + lower, (columns + at) % ROUND
    fade = np.full(len(rows), haze)
    if melt:
        gone = (rows - high + melt + ring_noise(6, 5, 47)[to] * 6) / melt
        fade = np.maximum(fade, np.clip(gone, 0, 1))
    fade = fade[:, None]
    land[to] = colors[rows, columns] * dim * (1 - fade) + sea[to] * fade
    ground[to] |= fade[:, 0] < 0.97


def piece(mask):
    rows, columns = np.where(mask)
    box = np.s_[rows.min() : rows.max() + 1, columns.min() : columns.max() + 1]
    return art[box], mask[box]


def scaled(colors, mask, size):
    """A piece grown or shrunk on the grid."""
    high, wide = mask.shape
    size = round(wide * size), round(high * size)
    cover = cv2.resize(mask.astype(np.float32), size, interpolation=cv2.INTER_AREA)
    colors = cv2.resize(np.float32(colors * mask[..., None]), size, interpolation=cv2.INTER_AREA)
    return crisp(colors / np.maximum(cover, 0.01)[..., None], 0.6, 1.0), cover > 0.5


def drawn(name):
    image = cv2.imread(os.path.join(HERE, name), cv2.IMREAD_UNCHANGED)
    return image[..., :3].astype(np.float32), image[..., 3] > 0


citadel = down(
    rough(
        *(point for point in SKYLINE if 712 >= point[0] >= 560),
        *((716, 480), (700, 560), (640, 540), (600, 470), (560, 440)),
    )
)
falls = down(
    rough(
        *((440, 850), (470, 830), (478, 735), (486, 700), (494, 720), (506, 790), (528, 800)),
        *((545, 960), (546, 1170), (430, 1170), (430, 1040), (445, 900)),
    )
)
# The world tree. The old picture cut its crown; the other half stands in.
colors, mask = drawn("asgard_tree.png")
rows, columns = np.mgrid[0 : len(mask), 0 : mask.shape[1]]
pale = colors.mean(-1) > 135
mask &= ~((rows > 150) & (columns > 70) & pale)
# Both halves on a wider field, the other one turned round the trunk, a
# little lower; the leaves of the first end in tufts over it.
field = np.pad(colors, ((0, 0), (64, 0), (0, 0)))
leaves = np.pad(mask, ((0, 0), (64, 0)))
crown = np.arange(len(mask)) < 122
other = np.roll(leaves & crown[:, None], 9, 0)[:, ::-1]
turn = 2 * (64 + 66) - leaves.shape[1] + 1
other = np.roll(other, turn, 1)
twin = np.roll(np.roll(field, 9, 0)[:, ::-1], turn, 1)
tuft = 64 + 5 + 13 * np.abs(np.sin(np.arange(len(mask)) / 9.0 + 1))
leaves &= (np.arange(leaves.shape[1]) >= tuft[:, None]) | ~crown[:, None]
other &= np.arange(leaves.shape[1]) < 130
colors = np.where(leaves[..., None], field, twin * 0.88)
mask = leaves | other
light = np.array((0.98, 1.06, 1.16), np.float32)
tree = scaled(colors * light, mask, 1.24)

put(*scaled(*piece(citadel), 0.8), 470, 142, True, haze=0.42, melt=50)
put(*scaled(*piece(citadel), 0.8), 832, 150, False, haze=0.46, melt=50)
behind = ground & (RY > line - 4) & (beyond > 110)
back = crested(sea, line, 44)
behind &= back[1]
land[behind] = back[0][behind]
put(*tree, TREE - round(125 * 1.24), 8, melt=70, haze=0.1)
colors, mask = drawn("asgard_hall.png")
rock = colors[63:].mean(-1, keepdims=True)
colors[63:] = rock + (colors[63:] - rock) * 0.55
put(*scaled(colors, mask, 1.2), 392, 196, haze=0.06)
put(*piece(falls), 520, 268, True, melt=60, haze=0.12, dim=0.95)
put(*piece(falls), 902, 276, False, melt=60, haze=0.14, dim=0.92)
put(*piece(right_tower), 806, 206, True, melt=60, haze=0.1)

front_line = np.interp(
    RX[0],
    (0, 40, 258, 280, 340, 420, 540, 675, 800, 960, 1030, 1080),
    (476, 492, 492, 446, 420, 372, 398, 420, 404, 392, 424, 476),
)
front, front_mask = crested(mist(51, bright=5), front_line, 54)
land[front_mask], ground[front_mask] = front[front_mask], True
put(*piece(left_tower), np.where(left_tower.any(0))[0][0], np.where(left_tower.any(1))[0][0])
put(*piece(right_tower), np.where(right_tower.any(0))[0][0], np.where(right_tower.any(1))[0][0])

# --- The nearest: a bank of mist, and the guards.
low_line = np.interp(RX[0], (0, 200, 430, 700, 860, 1080), (462, 455, 460, 452, 464, 462))
drift, drift_mask = crested(mist(61, bright=10), low_line, 64)
near, near_mask = np.zeros((TALL, ROUND, 3), np.float32), np.zeros((TALL, ROUND), bool)
for which, at, mirror in ((0, 53, False), (1, 186, False), (0, 560, False), (1, 756, False)):
    colors, mask = piece(guards[which])
    rows, columns = np.where(mask)
    near[TALL - len(mask) + rows, at + columns] = colors[rows, columns]
    near_mask[TALL - len(mask) + rows, at + columns] = True

save("asgard_sky", paint(sky, tones(sky[:, ::3].reshape(-1, 3), 56)))
layer("asgard_far", paint(far, tones(far[RIDGE:, ::2].reshape(-1, 3), 56)), far_mask)
palette = tones(np.concatenate([land[ground][::3], land[:, :WIDE][ground[:, :WIDE]]]), 80)
layer("asgard_land", paint(land, palette), ground)
layer("asgard_mist", paint(drift, palette), drift_mask)
layer("asgard_near", paint(near, palette), near_mask)
