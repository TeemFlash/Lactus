"""What tool/pixel_egypt.py and tool/pixel_olympus.py share: bringing a
picture of the owner's onto the art grid, 270 pixels across, and into layers
that go all the way round the viewer, 1080 columns."""

import os

import cv2
import numpy as np
from PIL import Image

WIDE, TALL, TOP = 270, 480, 60  # the picture on the grid, and the sky above
ROUND = 4 * WIDE
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
OUT = os.path.join(OUT, "worlds", "myth", "")


def shrink(photo, sharp=0.75, color=1.18):
    """The picture on the grid, sharpened and a little brighter in colour."""
    smooth = cv2.bilateralFilter(photo, 7, 40, 5)
    art = cv2.resize(smooth, (WIDE, TALL), interpolation=cv2.INTER_AREA).astype(np.float32)
    return crisp(art, sharp, color)


def crisp(art, sharp=0.75, color=1.18):
    art = art + (art - cv2.GaussianBlur(art, (0, 0), 1.2)) * sharp
    grey = art.mean(-1, keepdims=True)
    return np.clip(grey + (art - grey) * color, 0, 255).astype(np.float32)


def shape(photo, *points):
    """A polygon in the picture."""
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


def ring_noise(wide, tall, seed, rows=TALL):
    """Noise that joins up with itself all the way round."""
    grain = np.random.RandomState(seed).randn(rows, ROUND).astype(np.float32)
    grain = cv2.GaussianBlur(np.tile(grain, 3), (0, 0), sigmaX=wide, sigmaY=tall)
    return (grain / grain.std())[:, ROUND : 2 * ROUND]


def tones(colors, count):
    """A palette for colours given as blue, green, red."""
    cv2.setRNGSeed(7)
    lab = cv2.cvtColor(np.clip(colors, 0, 255)[None].astype(np.float32) / 255, cv2.COLOR_BGR2LAB)
    stop = (3, 40, 0.2)
    _, _, found = cv2.kmeans(lab[0], count, None, stop, 3, cv2.KMEANS_PP_CENTERS)
    return found


def paint(image, palette):
    """The image in colours of the palette, as red, green, blue."""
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
