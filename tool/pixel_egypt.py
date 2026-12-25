"""Turns the owner's picture of Egypt on the Nile into the scenery of the
Sands of Ra: sands_*.png and boat_*.png in assets/worlds/myth/.

The picture is 756 x 1344. It is brought onto the art grid of the game, 270
pixels across, sharpened, given one small palette, and cut into layers:
  sky   its own colours in even bands, with the setting sun;
  far   the desert and the pyramids, which go on behind the town;
  land  the temples and the town with the Nile, the boats taken off it;
  near  the bank in front with its palms, reeds and market.
The layers are carried on all the way round the viewer, 1080 columns: the
mirrored town and river on both sides and the desert with the Sphinx behind.
The boats become sprites, with their reflections, so that they can sail.

    pip install numpy pillow opencv-python-headless
    python3 tool/pixel_egypt.py <picture.jpg>

The picture itself is not in the repository.
"""

import os
import sys

import cv2
import numpy as np
from PIL import Image

from myth_monuments import Layer, sphinx

WIDE, TALL, TOP = 270, 480, 60  # the picture on the grid, and the sky above
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
OUT = os.path.join(OUT, "worlds", "myth", "")

photo = cv2.imread(sys.argv[1])
assert photo.shape == (1344, 756, 3), photo.shape
smooth = cv2.bilateralFilter(photo, 7, 40, 5)
PY, PX = np.mgrid[0:1344, 0:756]
Y, X = np.mgrid[0:TALL, 0:WIDE].astype(np.float32)


def poly(*points):
    mask = np.zeros(photo.shape[:2], np.uint8)
    cv2.fillPoly(mask, [np.array(points, np.int32)], 1)
    return mask > 0


def down(mask, share=0.5):
    """A mask of the picture on the art grid."""
    small = cv2.resize(mask.astype(np.float32), (WIDE, TALL), interpolation=cv2.INTER_AREA)
    return small > share


def grow(mask, by):
    size = 2 * by + 1
    return cv2.dilate(mask.astype(np.uint8), np.ones((size, size), np.uint8)) > 0


def fill(image, hole):
    """Smooth colours from around go into the hole."""
    levels = [(image * ~hole[..., None], (~hole).astype(np.float32))]
    while min(levels[-1][1].shape) > 2:
        color, weight = levels[-1]
        half = (color.shape[1] // 2, color.shape[0] // 2)
        weight2 = cv2.resize(weight, half, interpolation=cv2.INTER_AREA)
        color2 = cv2.resize(color, half, interpolation=cv2.INTER_AREA)
        color2 = color2 / np.maximum(weight2, 1e-6)[..., None]
        color2[weight2 == 0] = 0
        weight2 = (weight2 > 0).astype(np.float32)
        levels.append((color2, weight2))
    out = levels[-1][0]
    for color, weight in reversed(levels[:-1]):
        big = cv2.resize(out, color.shape[1::-1], interpolation=cv2.INTER_LINEAR)
        out = color * weight[..., None] + big * (1 - weight[..., None])
    return out


# --- The picture on the grid.
art = cv2.resize(smooth, (WIDE, TALL), interpolation=cv2.INTER_AREA).astype(np.float32)
art += (art - cv2.GaussianBlur(art, (0, 0), 1.2)) * 0.75
grey = art.mean(-1, keepdims=True)
art = np.clip(grey + (art - grey) * 1.18, 0, 255).astype(np.float32)

# --- What belongs where.
sky = ~poly(
    *((0, 553), (34, 551), (46, 562), (88, 517), (139, 566), (270, 411), (392, 549)),
    *((402, 543), (435, 511), (499, 569), (560, 574), (590, 568), (660, 570), (700, 562)),
    *((756, 564), (756, 1344), (0, 1344)),
)
town = poly(
    *((0, 640), (28, 632), (101, 632), (102, 589), (194, 589), (195, 616), (217, 616)),
    *((217, 590), (293, 590), (301, 586), (308, 600), (309, 617), (349, 617), (351, 598)),
    *((357, 587), (364, 598), (366, 616), (440, 610), (503, 612), (505, 602), (597, 602)),
    *((604, 590), (680, 592), (756, 588), (756, 1344), (0, 1344)),
)
front = poly(
    *((0, 1050), (60, 1056), (130, 1130), (205, 1150), (214, 1090), (300, 1050), (338, 1000)),
    *((410, 1000), (440, 1056), (500, 1058), (560, 1040), (585, 1008), (520, 992), (518, 940)),
    *((560, 915), (640, 900), (680, 885), (655, 850), (655, 808), (706, 810), (716, 770)),
    *((756, 768), (756, 1344), (0, 1344)),
)
blue, green, red = cv2.split(smooth.astype(np.float32))
water = (blue > red + 2) & (blue > green - 12)
water = cv2.morphologyEx(water.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)) > 0
# Shadows and white robes on dry land are blue as well.
land = poly(
    (420, 1064), (560, 1040), (590, 1008), (756, 880), (756, 1344), (210, 1344), (300, 1200)
)
lit = smooth.mean(-1)
palms = poly((655, 760), (756, 760), (756, 868), (716, 868), (690, 905), (655, 900))
water = np.where(palms, lit > 92, water)
near = down(front & (~water | land))
count, label, stats, _ = cv2.connectedComponentsWithStats(near.astype(np.uint8), connectivity=8)
for part in range(1, count):
    if stats[part, 4] < 60:
        near[label == part] = False


# --- The boats: their outlines in the picture and the row they float on.
BOATS = {
    "boat_1": (
        932,
        [
            (
                (60, 923),
                (72, 924),
                (73, 910),
                (76, 908),
                (80, 912),
                (79, 922),
                (91, 923),
                (92, 914),
            ),
            ((96, 912), (101, 919), (126, 916), (126, 919), (141, 911), (146, 902), (149, 906)),
            ((145, 917), (132, 926), (110, 932), (80, 934), (68, 931)),
        ],
        [((86, 827), (90, 828), (119, 867), (143, 907), (138, 906), (113, 874), (98, 849))],
        [((116, 866), (119, 866), (119, 920), (116, 920))],
    ),
    "boat_2": (
        1018,
        [
            ((172, 969), (176, 973), (177, 986), (173, 988), (170, 984), (167, 988), (166, 995)),
            ((171, 1001), (182, 1003), (182, 988), (187, 980), (190, 982), (187, 990), (191, 1001)),
            ((201, 1003), (200, 977), (222, 970), (232, 969), (247, 977), (247, 982), (256, 974)),
            ((260, 975), (262, 981), (268, 969), (272, 976), (283, 976), (287, 962), (291, 966)),
            ((294, 973), (299, 971), (305, 961), (300, 951), (304, 941), (309, 948), (309, 963)),
            ((302, 977), (286, 992), (250, 1009), (215, 1018), (182, 1018), (168, 1009)),
            ((161, 1000), (162, 986)),
        ],
        [
            ((214, 900), (218, 900), (285, 916), (285, 919), (282, 919), (286, 935), (285, 953)),
            ((273, 976), (271, 975), (277, 965), (272, 957), (258, 954), (244, 955), (230, 961)),
            ((233, 948), (233, 930), (225, 905)),
        ],
        [((250, 896), (253, 896), (255, 980), (251, 980))],
        [((193, 990), (197, 990), (195, 1012), (188, 1030), (184, 1030), (191, 1012))],
    ),
    "boat_3": (
        1036,
        [
            (
                (433, 1000),
                (445, 1003),
                (470, 1010),
                (476, 1013),
                (476, 1006),
                (471, 1005),
                (484, 998),
            ),
            ((518, 1006), (516, 1010), (516, 1024), (528, 1028), (536, 1025), (537, 1030)),
            ((530, 1041), (515, 1043), (490, 1038), (462, 1030), (443, 1016)),
        ],
        [
            ((503, 892), (504, 895), (494, 910), (489, 926), (478, 933), (475, 947), (464, 959)),
            ((456, 972), (449, 977), (447, 986), (437, 992), (434, 1000), (433, 994), (446, 969)),
            ((461, 944), (478, 921)),
        ],
        [((459, 934), (463, 934), (467, 1018), (464, 1018))],
        [((523, 1011), (526, 1011), (533, 1028), (530, 1028))],
    ),
}


def noise(wide, tall, seed):
    grain = np.random.RandomState(seed).randn(TALL, WIDE).astype(np.float32)
    grain = cv2.GaussianBlur(grain, (0, 0), sigmaX=wide, sigmaY=tall)
    return grain / grain.std()


# --- The river as it is without the boats, and on below the near bank.
boats, gone = {}, grow(near, 1)
for name, (line, *shapes) in BOATS.items():
    outline = np.zeros(photo.shape[:2], bool)
    for shape in shapes:
        outline |= poly(*(point for row in shape for point in row))
    boats[name] = down(outline, 0.4)
    top = np.where(outline.any(1))[0][0]
    glass = np.zeros_like(outline)
    rows = np.arange(line - 4, min(2 * line - top, 1344))
    glass[rows] = outline[np.clip(2 * line - rows, 0, 1343)]
    gone |= grow(down(outline, 0.02), 2) | grow(down(glass, 0.02), 4)
# The dark below the hulls reaches further than their outlines.
gone |= down(poly((160, 1010), (330, 985), (330, 1070), (270, 1096), (165, 1090)))
gone |= down(poly((428, 1005), (560, 1010), (560, 1064), (440, 1070)))
gone |= down(poly((50, 922), (156, 905), (150, 962), (60, 962)))
gone[-1] = False
base = art.copy()
base[-1] = (46, 42, 24)
river = fill(base, gone)
ripples = np.round(noise(3.2, 0.7, 11) * 1.4) * 5
river += (ripples * gone)[..., None] * (0.9, 1, 0.8)
over_land = gone & (Y < 317) & ~near
river[over_land] = fill(base, gone)[over_land] + noise(0.7, 1.4, 12)[over_land, None] * 9

# --- The desert goes on behind the town.
high, plain = down(sky), down(town, 0.3)
desert = art.copy()
poles = down(poly((144, 566), (182, 566), (182, 590), (144, 590)), 0.1)
poles |= down(poly((234, 566), (272, 566), (272, 590), (234, 590)), 0.1)
desert[poles] = fill(art, poles)[poles] + noise(1.5, 0.6, 14)[poles, None] * 5
hidden = grow(plain, 1) & ~high
sand = np.array((112, 166, 214), np.float32) - np.clip(Y - 215, 0, 120)[..., None] * (
    0.22,
    0.2,
    0.15,
)
sand += (np.round(noise(9, 1.1, 15)) * 5 + np.round(noise(1.2, 0.6, 16)) * 2)[..., None]
desert[hidden] = sand[hidden]
# A pyramid gets wider down to its foot: (apex, edges, last clear row, foot).
for ax, ay, left, right, clear, foot in (
    (155.2, 182.5, -1.0, 1.1, 201, 222),
    (31.4, 184.6, -0.8, 1.04, 200, 226),
    (96.4, 146.8, -0.88, 0.88, 200, 232),
):
    lean = (X - ax) / np.maximum(Y - ay, 1)
    inside = hidden & (Y > ay) & (lean > left) & (lean < right)
    inside &= Y < foot + np.round(noise(6, 1, 17))
    row = clear - np.abs((Y - clear) % 24 - 12)
    along = np.round(ax + lean * (row - ay)).astype(int).clip(0, WIDE - 1)
    desert[inside] = desert[row.astype(int), along][inside]


# --- The sky in bands, carried on above the picture.
def powers(x, y):
    x, y = x / WIDE, y / 210
    return np.stack([y**k for k in range(5)] + [x, x * y, x * y * y, x * x, x * x * y], -1)


bare = ~grow(~high, 3)
fit = np.linalg.lstsq(powers(X[bare], Y[bare]), art[bare], rcond=None)[0]


# --- One palette for all of it.
def tones(colors, count):
    cv2.setRNGSeed(7)
    lab = cv2.cvtColor(np.clip(colors, 0, 255)[None].astype(np.float32) / 255, cv2.COLOR_BGR2LAB)
    stop = (3, 40, 0.2)
    _, _, found = cv2.kmeans(lab[0], count, None, stop, 3, cv2.KMEANS_PP_CENTERS)
    return found


def paint(image, palette):
    lab = cv2.cvtColor(np.clip(image, 0, 255).astype(np.float32) / 255, cv2.COLOR_BGR2LAB)
    pick = ((lab[..., None, :] - palette) ** 2).sum(-1).argmin(-1)
    colors = cv2.cvtColor(palette[None].astype(np.float32), cv2.COLOR_LAB2RGB)[0]
    return np.round(np.clip(colors, 0, 1) * 255)[pick]


def save(name, image, mask=None):
    if mask is not None:
        image = np.dstack([image, mask * 255.0])
    Image.fromarray(image.astype(np.uint8)).save(OUT + name + ".png")


def layer(name, image, mask):
    first = np.where(mask.any(1))[0][0]
    save(name, image[first:], mask[first:])


palette = tones(art[~high], 64)
# The river without any boats, for the parts of the ring that repeat it.
moored = np.zeros_like(near)
for l, t, r, b in ((200, 270, 226, 303), (215, 300, 236, 325), (176, 332, 190, 348)):
    moored[t:b, l:r] = True
moored[250:268, 257:270] = True
moored &= ~near
calm = river.copy()
calm[moored] = fill(river, moored)[moored]
calm += (ripples * moored)[..., None] * (0.9, 1, 0.8)
views = {
    "calm": (paint(calm, palette), plain | (Y > 236)),
    "far": (paint(desert, palette), ~high),
    "land": (paint(river, palette), plain | (Y > 236)),
    "near": (paint(art, palette), near),
}

# --- All the way round. The picture is the first quarter of a ring of 1080
# columns; the town and the river go on in its mirror image on both sides,
# and between them, behind the viewer, lies the desert with the Sphinx.
ROUND = 4 * WIDE
RY, RX = np.mgrid[0:TALL, 0:ROUND].astype(np.float32)


def ring_noise(wide, tall, seed):
    grain = np.random.RandomState(seed).randn(TALL, ROUND).astype(np.float32)
    grain = cv2.GaussianBlur(np.tile(grain, 3), (0, 0), sigmaX=wide, sigmaY=tall)
    return (grain / grain.std())[:, ROUND : 2 * ROUND]


class Ring:
    """One layer all the way round, in colours of the palette."""

    def __init__(self):
        self.colors = np.zeros((TALL, ROUND, 3))
        self.mask = np.zeros((TALL, ROUND), bool)

    def view(self, name, start, mirror=False, first=0, last=WIDE, no=None):
        """Columns first to last of a layer of the picture; column 0 of the
        picture lies on start, or its last column when it is mirrored."""
        colors, mask = views[name]
        for x in range(first, last):
            at = (start + (WIDE - 1 - x if mirror else x)) % ROUND
            shown = mask[:, x] if no is None else mask[:, x] & ~no[:, x]
            self.colors[shown, at] = colors[shown, x]
            self.mask[shown, at] = True

    def piece(self, name, cut, at, down=0, mirror=False, shape=None):
        """A piece of a layer, (left, top, right, bottom), with its left edge
        on column at. A plant is cut out along its shape, some ovals (middle,
        radii), and comes without the sand and water between its leaves."""
        colors, mask = views[name]
        left, top, right, bottom = cut
        colors, mask = colors[top:bottom, left:right], mask[top:bottom, left:right].copy()
        if shape:
            red, green, blue = np.moveaxis(colors, -1, 0)
            mask &= ~((red > 128) & (red - blue > 48) & (red - green > 24))
            mask &= ~((blue > red - 4) & (blue > 40))
            inside = np.zeros((TALL, WIDE), bool)
            ragged = 1 + noise(0.8, 0.8, 41) * 0.09
            for x, y, wide, high in shape:
                inside |= np.hypot((X - x) / wide, (Y - y) / high) < ragged
            mask &= inside[top:bottom, left:right]
            # Loose leaves are left out.
            count, label, stats, _ = cv2.connectedComponentsWithStats(mask.astype(np.uint8))
            mask &= stats[label, 4] >= 8
        if mirror:
            colors, mask = colors[:, ::-1], mask[:, ::-1]
        rows, columns = np.where(mask)
        kept = rows + top + down < TALL
        rows, columns = rows[kept], columns[kept]
        self.colors[rows + top + down, (columns + at) % ROUND] = colors[rows, columns]
        self.mask[rows + top + down, (columns + at) % ROUND] = True

    def fill(self, mask, colors):
        """Colours as red, green, blue."""
        colors = np.broadcast_to(np.asarray(colors, np.float32), (TALL, ROUND, 3))
        self.colors[mask] = paint(colors[mask][None, :, ::-1], palette)[0]
        self.mask |= mask

    def put(self, drawing, at, down=0):
        """A drawing of tool/myth_monuments.py, its column 0 on column at."""
        pixels = drawing.pixels[TOP:]
        rows, columns = np.where(pixels[..., 3] > 0)
        kept = rows + down < TALL
        rows, columns = rows[kept], columns[kept]
        found = paint(pixels[rows, columns][None, :, 2::-1].astype(np.float32), palette)[0]
        self.colors[rows + down, (columns + at) % ROUND] = found
        self.mask[rows + down, (columns + at) % ROUND] = True

    def save(self, name):
        layer(name, self.colors, self.mask)


def line(*points):
    """A line through points, one row for every column of the ring."""
    return np.interp(RX[0], [p[0] for p in points], [p[1] for p in points])


def dune(ring, crest, seed, light, between):
    """Sand below a crest, blown into ripples, lit from the left."""
    crest = crest + ring_noise(30, 1, seed)[0] * 2.5
    under = RY - crest
    where = (under >= 0) & (RX >= between[0]) & (RX < between[1])
    tone = light + np.clip(ring_noise(24, 7, seed + 1), -1.6, 1.6) * 0.07
    waves = np.sin(RY * 0.95 + np.sin(RX * 0.08 + seed) * 2.6 + RX * 0.05)
    tone += np.where(waves > 0.6, 0.08, 0) + np.where(under < 1.5, 0.22, 0)
    slope = np.gradient(crest)
    tone -= np.where(np.abs(slope) < 0.45, np.clip(slope * 0.35, -0.14, 0.14), 0)
    tone -= np.clip(under / 160, 0, 0.3)
    dark, bright = np.array((120, 74, 38.0)), np.array((236, 186, 124.0))
    ring.fill(where, dark + (bright - dark) * np.clip(tone, 0, 1)[..., None])


def tall_palm(ring, at, foot):
    """The palm at the left edge of the picture; its cut half is mirrored."""
    shape = [(12, 404, 27, 27), (12, 450, 4, 40), (12, 476, 20, 10)]
    for mirror in (True, False):
        ring.piece(
            "near", (12, 376, 40, 480), at - (27 if mirror else 0), foot - 480, mirror, shape
        )


def low_palm(ring, at, foot, mirror=False):
    shape = [(44, 432, 27, 24), (40, 462, 5, 22), (42, 478, 18, 7)]
    ring.piece("near", (18, 406, 72, 480), at - 26, foot - 480, mirror, shape)


def slim_palm(ring, at, foot, mirror=False):
    shape = [(137, 372, 16, 15), (139, 400, 3, 26), (141, 420, 9, 5)]
    ring.piece("near", (120, 354, 156, 426), at - 18, foot - 424, mirror, shape)


def small_palm(ring, at, foot, mirror=False):
    shape = [(247, 303, 11, 11), (247, 316, 1.6, 12), (247, 327, 6, 2.5)]
    ring.piece("near", (234, 288, 260, 330), at - 13, foot - 328, mirror, shape)


def bush(ring, at, foot, mirror=False):
    shape = [(121, 459, 22, 17), (108, 470, 14, 9)]
    ring.piece("near", (92, 440, 146, 480), at - 27, foot - 478, mirror, shape)


def reeds(ring, at, foot, big=True, mirror=False):
    if big:
        cut, shape = (76, 374, 124, 421), [(100, 400, 23, 24), (100, 412, 24, 10)]
    else:
        cut, shape = (186, 324, 236, 362), [(212, 344, 24, 17)]
    ring.piece("near", cut, at, foot - cut[3], mirror, shape)


# The desert to the horizon.
far = Ring()
mesas = np.clip(ring_noise(16, 1, 31)[0] * 4 + 2, 0, 7) + ring_noise(3, 1, 32)[0] * 0.4
mesas *= line((0, 0), (40, 1), (1010, 1), (1060, 0), (ROUND, 0))
ridge = line((0, 197), (20, 206), (1030, 206), (1062, 203), (ROUND, 197)) - mesas
strata = np.where((RY - ridge) % 4 < 1.4, -14, 6) + ring_noise(5, 0.7, 33) * 6
far.fill(RY >= ridge, np.array((204, 154, 104)) + strata[..., None])
plainly = np.array((214, 166, 112)) - np.clip(RY - 212, 0, 120)[..., None] * (0.15, 0.2, 0.22)
ripple = np.round(ring_noise(9, 1.1, 34)) * 5 + np.round(ring_noise(1.2, 0.6, 35)) * 2
far.fill(RY >= 211 + ring_noise(14, 1, 36)[0], plainly + ripple[..., None])


def far_pyramid(x, top, foot, half, bend=None, steps=0):
    """A pyramid on the horizon, lit from the left."""
    share = (RY - top) / (foot - top)
    if steps:  # Djoser's, at Saqqara
        share = np.ceil(share * steps) / steps
    if bend:  # Sneferu's bent one, at Dahshur
        share = np.where(share < bend, share * 1.25, bend * 1.25 + (share - bend) * 0.8)
    body = (np.abs(RX - x) <= half * share) & (RY >= top) & (RY < foot)
    lit = RX < x + half * share * 0.35
    color = np.where(lit[..., None], (222, 172, 114), (118, 80, 52))
    far.fill(body, color + ring_noise(4, 0.6, 37)[..., None] * 6 - (RY % 3 < 1)[..., None] * 8)


far_pyramid(462, 190, 215, 25)
far_pyramid(516, 187, 214, 21, bend=0.45)
far_pyramid(742, 184, 217, 34, steps=6)
far.view("far", WIDE, mirror=True, first=212)
far.view("far", 0)

# The river, its banks, and the desert between its two bends.
land = Ring()
ends = line((0, 60), (392, 60), (424, 0), (806, 0), (846, 60), (ROUND, 60))
dune(land, line((0, 226), (560, 224), (700, 236), (ROUND, 226)) + ends, 51, 0.6, (392, 846))
temple = (X >= 216) & (X < 238) & (Y < 246 - X + 200)
temple |= ((X > 34) & (X < 134) & (Y < 318)) | ((X > 176) & (X < 216) & (Y < 230))
sandy = Ring()
dune(sandy, line((0, 268), (600, 256), (720, 272), (ROUND, 256)), 53, 0.52, (380, 930))
dune(sandy, line((0, 292), (520, 304), (680, 286), (ROUND, 300)), 59, 0.62, (380, 930))
right = np.interp(RY, (250, 290, 330, 380, 480), (412, 412, 436, 462, 470))
left = np.interp(RY, (250, 262, 300, 380, 480), (822, 822, 826, 850, 905))
edge = ring_noise(1, 6, 57)[:, :1] * 3
gardens = np.array((198, 146, 92)) + ripple[..., None] * 1.5
land.fill((RY >= 236) & (RY < 317) & (RX >= 940) & (RX < 1050), gardens)
land.view("calm", WIDE, mirror=True, no=temple | ((X < 134) & (Y < 318)))
bay = X > 238 + (Y - 208) * 0.8 + noise(1, 4, 42) * 1.5
land.view("calm", 3 * WIDE, mirror=True, no=temple | (bay & (Y < 252)))
shore = (RX > right + edge) & (RX < left + edge)
shown = sandy.mask & shore
land.colors[shown], land.mask[shown] = sandy.colors[shown], True
wet = shown & ~((RX > right + edge + 3) & (RX < left + edge - 3))
land.fill(wet & (RY > 290), (104, 70, 40))
# Where the mirrored temple would stand there is more of the town.
for cut, at, down in (
    ((214, 226, 268, 262), 990, 12),
    ((136, 212, 178, 262), 948, 14),
    ((214, 226, 268, 262), 942, 34),
    ((136, 212, 178, 268), 1004, 32),
    ((214, 226, 262, 264), 962, 50),
    ((0, 262, 36, 318), 1010, 0),
    ((136, 212, 172, 268), 398, 6),
):
    land.piece("calm", cut, at, down)
for at, foot in ((948, 286), (994, 288), (1042, 292), (404, 292), (432, 278)):
    small_palm(land, at, foot, mirror=at % 4 == 0)
for at, foot in ((816, 296), (832, 310), (842, 292), (556, 330), (722, 316), (738, 334)):
    small_palm(land, at, foot, mirror=at % 4 == 0)
statue = Layer()
sphinx(statue, 135, 288 + TOP)
land.put(statue, 640 - 135)
for at, foot, big in (
    *((396, 312, False), (412, 346, False), (436, 392, True), (446, 440, True)),
    *((800, 318, False), (814, 348, False), (820, 396, True), (850, 444, True)),
    *((936, 322, False), (976, 326, False), (1012, 324, False)),
):
    reeds(land, at, foot, big, mirror=at % 3 == 0)
land.view("land", 0)

# The near bank: more houses at the end of the street, then palms and dunes.
bank = Ring()
kept = np.interp(Y, (306, 385, 420, 480), (237, 231, 214, 200)) + noise(1.5, 1.5, 43) * 2
bank.view("near", WIDE, mirror=True, no=(Y < 306) | (X < kept))
street = line((0, 480), (300, 372), (330, 384), (400, 424), (470, 440), (560, 456), (640, 432))
street = np.where(
    RX[0] > 640, line((640, 432), (760, 448), (850, 418), (960, 436), (1080, 446)), street
)
yard = Ring()
dune(yard, street, 61, 0.66, (286, ROUND))
behind = yard.mask & ~bank.mask
bank.colors[behind], bank.mask[behind] = yard.colors[behind], True
reeds(bank, 306, 398)
slim_palm(bank, 322, 420)
reeds(bank, 346, 418, mirror=True)
reeds(bank, 386, 440)
reeds(bank, 424, 452, mirror=True)
dune(
    bank,
    line(
        (0, 480),
        (312, 480),
        (346, 456),
        (400, 468),
        (520, 462),
        (700, 470),
        (860, 454),
        (ROUND, 466),
    ),
    63,
    0.74,
    (312, ROUND),
)
bush(bank, 393, 478)
slim_palm(bank, 452, 470, mirror=True)
low_palm(bank, 486, 484)
tall_palm(bank, 524, 482)
low_palm(bank, 566, 492)
bush(bank, 623, 486)
bush(bank, 763, 484, mirror=True)
tall_palm(bank, 806, 488)
low_palm(bank, 836, 486)
reeds(bank, 846, 446)
reeds(bank, 884, 462, mirror=True)
slim_palm(bank, 906, 468)
reeds(bank, 926, 470)
bush(bank, 993, 480)
low_palm(bank, 1000, 488)
reeds(bank, 1016, 474, mirror=True)
bush(bank, 1053, 478, mirror=True)
bush(bank, 1072, 482)
tall_palm(bank, 12, 480)
bush(bank, 316, 484)
bank.view("near", 0)

# The sky: the warm side of the picture is where the sun goes down.
turn = np.arange(ROUND, dtype=np.float32)
SUN = 318
away = np.abs((turn - SUN + ROUND / 2) % ROUND - ROUND / 2)
column = np.interp(away, (0, 48, SUN, 420, 540), (300, 270, 0, -30, -40))
MORE = 100  # rows of sky above the art grid, for tall phones
rows = np.arange(-MORE, TALL + TOP, dtype=np.float32)[:, None]
rows = np.broadcast_to(rows, (len(rows), ROUND))
seen = powers(np.broadcast_to(column, rows.shape), np.clip(rows - TOP, 0, 205)) @ fit
seen = seen.astype(np.float32)
low = np.clip((rows - TOP - 175) / 70, 0, 1)[..., None]
seen = seen * (1 - low) + np.array((150, 200, 240), np.float32) * low
crown = (np.clip((TOP - rows) / TOP, 0, None) ** 0.8)[..., None]
seen -= (seen[MORE + TOP + 24][None] - seen[MORE + TOP][None]) * crown * 1.4
glow = np.hypot(turn - SUN, rows - TOP - 188)
seen += np.exp(-glow / 40)[..., None] * (16, 22, 44)
seen = np.where((glow < 15)[..., None], (205, 244, 255), np.clip(seen, 0, 240))

save("sands_sky", paint(seen, tones(seen[:, ::3].reshape(-1, 3), 30)))
far.save("sands_far")
land.save("sands_land")
bank.save("sands_near")
for name, shape in boats.items():
    afloat = round(BOATS[name][0] / 2.8)
    rows, columns = np.where(shape.any(1))[0], np.where(shape.any(0))[0]
    cut = np.s_[rows[0] : rows[-1] + 1, columns[0] : columns[-1] + 1]
    # The third heads the other way in the picture; turned round, it never
    # runs into the second.
    turn = -1 if name == "boat_3" else 1
    save(name, paint(art, palette)[cut][:, ::turn], shape[cut][:, ::turn])
    print(name, "at", columns[0], rows[0] + TOP, "floats on row", afloat + TOP)
