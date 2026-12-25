"""Turns the owner's picture of Egypt on the Nile into the scenery of the
Sands of Ra: sands_*.png and boat_*.png in assets/worlds/myth/.

The picture is 756 x 1344. It is brought onto the art grid of the game, 270
pixels across, sharpened, given one small palette, and cut into layers:
  sky   its own colours in even bands, carried on above the picture;
  far   the desert and the pyramids, which go on behind the town;
  land  the temples and the town with the Nile, the boats taken off it;
  near  the bank in front with its palms, reeds and market.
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
clean = (powers(X, np.minimum(Y, 205)) @ fit).astype(np.float32)
low = np.clip((Y - 175) / 70, 0, 1)[..., None]
clean = clean * (1 - low) + np.array((150, 200, 240), np.float32) * low
rise = np.linspace(1, 0, TOP, endpoint=False)[:, None, None]
above = clean[:1] - (clean[24:25] - clean[:1]) * rise * 1.4
heaven = np.clip(np.concatenate([above, clean]), 0, 255).astype(np.float32)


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
save("sands_sky", paint(heaven, tones(heaven.reshape(-1, 3), 26)))
layer("sands_far", paint(desert, palette), ~high)
layer("sands_land", paint(river, palette), plain | (Y > 236))
layer("sands_near", paint(art, palette), near)
for name, shape in boats.items():
    line = round(BOATS[name][0] / 2.8)
    rows, columns = np.where(shape.any(1))[0], np.where(shape.any(0))[0]
    cut = np.s_[rows[0] : rows[-1] + 1, columns[0] : columns[-1] + 1]
    # The third heads the other way in the picture; turned round, it never
    # runs into the second.
    turn = -1 if name == "boat_3" else 1
    save(name, paint(art, palette)[cut][:, ::turn], shape[cut][:, ::turn])
    print(name, "at", columns[0], rows[0] + TOP, "floats on row", line + TOP)
