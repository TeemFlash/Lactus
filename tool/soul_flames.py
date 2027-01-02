"""The soul flame of assets/worlds/myth/soul.png in the colours of two more
worlds: green for Helheim, violet for the Underworld.

    python3 tool/soul_flames.py
"""

import os

import numpy as np
from PIL import Image

MYTH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "worlds", "myth", "")
SCALES = {
    "green": ((16, 66, 40), (54, 158, 74), (150, 232, 96), (244, 255, 214)),
    "violet": ((58, 26, 110), (132, 70, 206), (206, 146, 255), (255, 240, 255)),
}
flame = np.array(Image.open(MYTH + "soul.png").convert("RGBA"))
here = flame[..., 3] > 0
grey = flame[..., :3].mean(-1)
low, high = np.percentile(grey[here], (2, 98))
level = np.round(np.clip((grey - low) / (high - low), 0, 1) * 6) / 6
for name, scale in SCALES.items():
    out = flame.copy()
    for k in range(3):
        out[..., k] = np.interp(level, np.linspace(0, 1, 4), [c[k] for c in scale])
    out[~here] = 0
    Image.fromarray(out).save(f"{MYTH}soul_{name}.png", optimize=True)
