"""Brings the owner's stadium picture round into a ring for the upright
Wizard Stadium: `python3 tool/stadium_ring.py`.

The picture stays as it is, 1344 pixels all the way round. Its interface and
its flying wizards and balls are taken out (the wizards fly over it again in
the game), and its two ends meet in a double tower, red and blue, with one
post between them. Above it the sky goes on."""

import os

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
ABOVE = 260  # rows of sky over the picture


def load(name):
    return Image.open(os.path.join(ROOT, name)).convert("RGBA")


picture = load("worlds/stadium.jpg")
gaps = load("images/stadium_gaps.png")
edges = load("images/stadium_edges.png")
wide, tall = picture.size
picture.alpha_composite(gaps, (424, 208))
half = edges.width // 2
picture.alpha_composite(edges.crop((0, 0, half, edges.height)))
picture.alpha_composite(edges.crop((half, 0, edges.width, edges.height)), (wide - half, 0))
art = np.asarray(picture.convert("RGB")).astype(np.float32)


def ring(x):
    return x % wide


# One post up the middle of the double tower, cut from the red tower's own.
post = art[:, 79:89]
for i in range(10):
    x = ring(i - 5)
    art[163:541, x] = post[163:541, i]

# The end of the blue flag, two tails with a dark rim, over the join.
rim, cloth = art[66, 1330], np.array((58, 116, 176), np.float32)
for i in range(14):
    drop = round(1.5 * np.sin(i / 4))
    for low, high in ((66 + i // 5, 72 - i // 4), (75 + i // 4, 82 - i // 5)):
        if low >= high:
            continue
        art[low + drop : high + drop, i] = cloth
        art[[low + drop, high + drop - 1], i] = (24, 44, 92)

# The sky grows deeper upwards, in flat steps as in the picture.
first = np.median(art[0], 0)
deep = np.array((38, 40, 176), np.float32)
steps = np.floor(np.linspace(1, 0, ABOVE) * 24)[:, None, None] / 24
above = np.broadcast_to(first + (deep - first) * steps, (ABOVE, wide, 3))
# The picture's own first rows are not quite even: they run into the new sky.
for y in range(10):
    clear = np.abs(art[y] - first).sum(-1) < 40
    art[y][clear] = first + (art[y][clear] - first) * (y / 10)
out = np.vstack([above, art]).round().clip(0, 255).astype(np.uint8)
Image.fromarray(out).save(os.path.join(ROOT, "worlds", "stadium_ring.webp"), quality=94, method=6)
