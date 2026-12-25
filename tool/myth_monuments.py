"""Redraws the landmarks of the worlds of myth after the real monuments and
the texts that tell of them, on the layers made by tool/pixel_myths.py.

Everything is drawn straight on the art grid, 270 x 540, from plain shapes:
a mask, a tone for each of its pixels and a ramp of a few colours. What each
drawing goes by is written beside it. tool/pixel_myths.py runs this at the
end; it is not meant to be run twice over the same files.
"""

import os

import cv2
import numpy as np
from PIL import Image

WIDE, TALL = 270, 540
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
OUT = os.path.join(OUT, "worlds", "myth", "")
Y, X = np.mgrid[0:TALL, 0:WIDE].astype(np.float32)


# --- Shapes.


def poly(*points):
    mask = np.zeros((TALL, WIDE), np.uint8)
    cv2.fillPoly(mask, [np.round(np.array(points)).astype(np.int32)], 1)
    return mask > 0


def box(left, top, right, bottom):
    return (X >= left) & (X < right) & (Y >= top) & (Y < bottom)


def oval(cx, cy, rx, ry):
    return ((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2 <= 1


def stroke(points, width):
    mask = np.zeros((TALL, WIDE), np.uint8)
    line = np.round(np.array(points)).astype(np.int32)
    cv2.polylines(mask, [line], False, 1, int(width))
    return mask > 0


def flip(mask, cx):
    """The mirror image of a mask about column cx."""
    columns = np.round(2 * cx - np.arange(WIDE)).astype(int)
    good = (columns >= 0) & (columns < WIDE)
    out = np.zeros_like(mask)
    out[:, good] = mask[:, columns[good]]
    return out


def noise(wide, tall, seed):
    """Smooth random tones from -1 to 1, in clumps of wide x tall pixels."""
    rows, columns = int(TALL / tall) + 3, int(WIDE / wide) + 3
    small = np.random.RandomState(seed).uniform(-1, 1, (rows, columns))
    big = cv2.resize(
        small.astype(np.float32),
        (int(columns * wide), int(rows * tall)),
        interpolation=cv2.INTER_CUBIC,
    )
    return big[:TALL, :WIDE]


def grain(seed):
    return np.random.RandomState(seed).uniform(-1, 1, (TALL, WIDE))


def courses(wide, tall, seed, slant=0.0):
    """Tones of a wall of cut stone: every stone its own, dark joints below
    and to the right, a light upper edge."""
    row = np.floor((Y + X * slant) / tall).astype(int)
    in_row = np.floor((Y + X * slant) % tall)
    across = X + (row % 2) * wide / 2
    stone = np.floor(across / wide).astype(int)
    table = np.random.RandomState(seed).uniform(-1, 1, (400, 400))
    tone = table[row % 400, stone % 400] * 0.6
    tone[in_row == 0] += 0.5
    tone[(in_row == tall - 1) | (np.floor(across % wide) == wide - 1)] -= 1.0
    return tone


# --- Colours.


def ramp(*colors):
    """Colours from dark to light, as six hex digits each."""
    return np.array([[int(c[i : i + 2], 16) for i in (0, 2, 4)] for c in colors])


class Layer:
    """A picture on the art grid that is drawn on."""

    def __init__(self, name=None):
        self.name = name
        self.pixels = np.zeros((TALL, WIDE, 4), np.uint8)
        if name:
            image = np.asarray(Image.open(OUT + name + ".png").convert("RGBA"))
            self.pixels[TALL - image.shape[0] :] = image

    def clear(self, mask):
        self.pixels[mask] = 0

    def paint(self, mask, colors, tone=0.5, rim=None):
        """Fills the mask; a tone of 0 is the first colour, 1 the last. With
        rim, a colour, the outermost pixels get that instead."""
        tone = np.broadcast_to(np.asarray(tone, np.float32), mask.shape)
        steps = np.clip(np.floor(tone * len(colors)), 0, len(colors) - 1)
        self.pixels[mask, :3] = colors[steps[mask].astype(int)]
        self.pixels[mask, 3] = 255
        if rim is not None:
            solid = np.pad(mask, 1)
            inner = solid[:-2, 1:-1] & solid[2:, 1:-1]
            inner &= solid[1:-1, :-2] & solid[1:-1, 2:]
            self.pixels[mask & ~inner, :3] = ramp(rim)[0]

    def over(self, other, mask=None):
        """Lays another layer on top of this one."""
        shown = other.pixels[..., 3] > 0
        if mask is not None:
            shown &= mask
        self.pixels[shown] = other.pixels[shown]

    def copy(self):
        twin = Layer()
        twin.pixels = self.pixels.copy()
        return twin

    def save(self, name=None):
        rows = np.where(self.pixels[..., 3].any(1))[0]
        image = Image.fromarray(self.pixels[rows[0] :])
        name = name or self.name
        if name.endswith("_sky"):
            image = image.convert("RGB")
        image.save(OUT + name + ".png")


# --- The Sands of Ra: Giza, seen from the east at sunset.


def pyramid(layer, cx, top, base, half, seed, cap=0.0, blunt=1):
    """A pyramid of worn courses. The corner towards us is a little to the
    right of the middle; the sun is behind to the left."""
    height = base - top
    body = poly((cx - blunt, top), (cx + blunt, top), (cx + half, base), (cx - half, base))
    corner = cx + (Y - top) / height * half * 0.3
    lit = X < corner
    step = (Y - top) % 3
    tone = np.where(lit, 0.62, 0.28) + noise(9, 5, seed) * 0.1 + grain(seed) * 0.07
    tone += np.where(step < 1, 0.1, np.where(step >= 2, -0.1, 0))
    tone -= 0.12 * (Y - top) / height
    stone = ramp("5E2E1C", "7A3E22", "96512A", "B06634", "C87E3E", "DE984C", "F0B460")
    layer.paint(body, stone, tone, "54281A")
    if cap:
        # Casing stones are left only round the top of Khafre's pyramid.
        edge = top + height * cap + noise(5, 9, seed + 1) * 5
        smooth = np.where(lit, 0.86, 0.42) + noise(14, 4, seed + 2) * 0.07
        casing = ramp("8E5230", "B0703E", "CE9252", "E8B468", "F8D080", "FFE6A0")
        layer.paint(body & (Y < edge) & (Y > top), casing, smooth)
        layer.paint(body & (Y >= edge) & (Y < edge + 1.5), stone, 0.05)


def sphinx(layer, cx, top):
    """The Great Sphinx from the front, facing east, away from the pyramids:
    the striped royal headcloth, the broken nose, no beard, a chest worn in
    layers, long lion's paws and the Dream Stele of Thutmose IV between."""
    stone = ramp("4E2818", "6E3C20", "8E542C", "AC6E3A", "C88A4A", "E0A65E", "F2C67C")
    rim = "43210F"
    rough = noise(6, 3, 41) * 0.08 + grain(42) * 0.05
    side = -(X - cx) / 90  # the light comes from the left
    t = top

    # The haunches and the back, behind.
    back = oval(cx, t + 76, 36, 24) & (Y < t + 82)
    strata = np.where((Y + noise(12, 5, 43) * 2) % 7 < 2, -0.16, 0.03)
    layer.paint(back, stone, 0.3 + side + rough + strata, rim)

    # The chest and shoulders.
    chest = poly((cx - 14, t + 36), (cx + 14, t + 36), (cx + 27, t + 78), (cx - 27, t + 78))
    layer.paint(chest, stone, 0.5 + side + rough + strata, rim)

    # The headcloth: a flat dome, wings down to the shoulders, stripes.
    cloth = poly(
        (cx - 11, t),
        (cx + 11, t),
        (cx + 17, t + 5),
        (cx + 20, t + 16),
        (cx + 25, t + 34),
        (cx + 23, t + 43),
        (cx + 12, t + 45),
        (cx - 12, t + 45),
        (cx - 23, t + 43),
        (cx - 25, t + 34),
        (cx - 20, t + 16),
        (cx - 17, t + 5),
    )
    bent = Y + np.abs(X - cx) * 0.35
    stripes = np.where(np.floor(bent) % 4 < 2, 0.16, -0.12)
    layer.paint(cloth, stone, 0.52 + side + rough + stripes, rim)

    # The face.
    neck = box(cx - 9, t + 34, cx + 10, t + 46)
    layer.paint(neck, stone, 0.2 + side + rough)
    face = poly(
        (cx - 12, t + 8),
        (cx + 12, t + 8),
        (cx + 14, t + 20),
        (cx + 12, t + 31),
        (cx + 7, t + 38),
        (cx - 7, t + 38),
        (cx - 12, t + 31),
        (cx - 14, t + 20),
    )
    layer.paint(face, stone, 0.68 + side * 1.6 + rough, "6E3C20")
    band = box(cx - 13, t + 6, cx + 14, t + 9)
    layer.paint(band, stone, 0.9 + side)
    layer.paint(box(cx - 1, t + 3, cx + 2, t + 7), stone, 0.2)  # the lost cobra
    for way in (-1, 1):
        ear = oval(cx + way * 16, t + 21, 2.6, 5)
        layer.paint(ear, stone, 0.62 + side, "6E3C20")
        eye = cx + way * 6
        layer.paint(box(eye - 3, t + 15, eye + 4, t + 16), stone, 0.12)
        layer.paint(box(eye - 3, t + 18, eye + 4, t + 21), stone, 0.05)
        layer.paint(box(eye - 1, t + 19, eye + 2, t + 20), stone, 0.75)
        layer.paint(box(eye - 3, t + 22, eye + 4, t + 23), stone, 0.4)
    nose = poly((cx - 1, t + 17), (cx + 1, t + 17), (cx + 4, t + 28), (cx - 4, t + 28))
    layer.paint(nose, stone, 0.2 + noise(2, 2, 44) * 0.14)
    layer.paint(box(cx - 5, t + 31, cx + 6, t + 32), stone, 0.05)
    layer.paint(box(cx - 4, t + 32, cx + 5, t + 34), stone, 0.62 + side)
    layer.paint(box(cx - 3, t + 34, cx + 4, t + 35), stone, 0.3)

    # The stele, then the paws that reach towards us on both sides of it.
    floor = poly((cx - 14, t + 76), (cx + 14, t + 76), (cx + 20, t + 98), (cx - 20, t + 98))
    layer.paint(floor, stone, 0.3 + rough)
    slab = box(cx - 5, t + 64, cx + 6, t + 82) | oval(cx, t + 64, 5.4, 4)
    granite = ramp("4A2A28", "6A3E38", "8A564A", "A87060")
    lines = np.where(np.floor(Y) % 3 == 0, -0.3, 0.1)
    layer.paint(slab, granite, 0.6 + lines, "3A1E1C")
    for way in (-1, 1):
        leg = poly(
            (cx + way * 12, t + 72),
            (cx + way * 27, t + 72),
            (cx + way * 38, t + 96),
            (cx + way * 17, t + 96),
        )
        joints = courses(7, 4, 45 + way) * 0.12
        layer.paint(leg, stone, 0.66 + side + joints, rim)
        foot = oval(cx + way * 28, t + 98, 12, 7) & (Y < t + 104)
        layer.paint(foot, stone, 0.78 + side - (Y - t - 94) * 0.03, rim)
        for toe in (-5, 0, 5):
            claw = cx + way * 28 + toe
            layer.paint(box(claw, t + 98, claw + 1, t + 104), stone, 0.1)


def palm(layer, x, foot, high, lean, size):
    """A date palm: a ringed trunk and a full head of drooping fronds."""
    bark = ramp("3E2010", "5E341C", "80502C", "A06C3C")
    up = np.clip((foot - Y) / high, 0, 1)
    middle = x + lean * up**2
    trunk = (np.abs(X - middle) <= 2.6 - up * 1.1) & (Y >= foot - high) & (Y < foot)
    layer.paint(trunk, bark, 0.6 - (X - middle) * 0.14 - (Y % 4 < 1) * 0.3, "34190C")
    leaves = ramp("1E2E14", "2E441C", "456026", "648034", "8AA044", "B4BC5C")
    cx, cy = x + lean, foot - high
    for turn in range(11):
        angle = np.pi * (1.12 - turn * 0.124)
        spine = []
        for t in np.linspace(0, 1, 12):
            reach = size * t
            spine.append(
                (cx + np.cos(angle) * reach, cy - np.sin(angle) * reach * 0.8 + t * t * size * 0.75)
            )
        for k, (px, py) in enumerate(spine):
            long = 4.5 * np.sin(np.pi * min(1, 0.2 + k / 13))
            blades = (np.abs(X - px) < 1.6) & (Y >= py - 1) & (Y < py + long)
            tone = 0.72 - (Y - py) * 0.12 + np.cos(angle) * -0.16 - (turn % 2) * 0.12
            layer.paint(blades, leaves, tone)
    for dx, dy in ((-3, 3), (0, 4), (3, 3)):
        layer.paint(
            oval(cx + dx, cy + dy, 2, 2.4),
            ramp("6E3414", "A85C20", "D88A34"),
            0.7 - (Y - cy - dy) * 0.2,
        )


def dunes(layer, line, seed, light):
    edge = np.interp(X[0], [p[0] for p in line], [p[1] for p in line])
    sand = ramp("8A4E22", "A8642A", "C47E34", "DC9A42", "EEB656", "FAD074")
    down = Y - edge[None, :]
    waves = np.sin(Y * 0.9 + np.sin(X * 0.09 + seed) * 3 + X * 0.05)
    tone = light + np.where(waves > 0.55, 0.12, 0) + noise(30, 9, seed) * 0.16
    tone += np.where(down < 2, 0.3, 0) - np.clip(down, 0, 60) * 0.002
    layer.paint(down >= 0, sand, tone)


def sands():
    far = Layer()
    # From the left: Menkaure with its queens, Khafre, Khufu without its tip.
    for x, high in ((-6, 13), (7, 12)):
        pyramid(far, x, 452 - high, 456, high * 0.85, 20 + x, blunt=1)
    pyramid(far, 38, 408, 457, 38, 5)
    pyramid(far, 214, 352, 462, 88, 7, blunt=3)
    pyramid(far, 118, 340, 460, 90, 6, cap=0.24)
    dunes(far, [(0, 452), (60, 456), (140, 452), (210, 459), (270, 455)], 8, 0.42)
    near = Layer()
    dunes(near, [(0, 486), (50, 478), (110, 474), (190, 476), (240, 482), (270, 478)], 9, 0.55)
    sphinx(near, 172, 408)
    dunes(near, [(0, 512), (60, 505), (130, 511), (200, 508), (270, 512)], 10, 0.7)
    for x, foot, high, lean, size in (
        (30, 534, 76, 4, 22),
        (50, 536, 56, -3, 18),
        (252, 532, 62, -5, 19),
    ):
        palm(near, x, foot, high, lean, size)
    far.save("sands_far")
    near.save("sands_near")


# --- Olympus: a Doric temple and Zeus.


MARBLE = ramp("5A5348", "7E7466", "A0958A", "C2B7A4", "DED4BE", "F2EAD6", "FFFBEE")
GOLD = ramp("5E3A12", "8E5C1C", "C08A2C", "E8B844", "FFE07A", "FFF6C0")


def temple(layer, cx, base, wide, high, columns, stone, back, trim, deep=None):
    """The front of a Doric temple: steps, fluted columns that narrow upwards
    without a foot of their own, a frieze of triglyphs, a low gable with
    three ornaments on its corners. Such fronts have an even number of
    columns, so that the door is between two."""
    left, right = cx - wide / 2, cx + wide / 2
    dirt = noise(5, 4, int(cx)) * 0.07 + grain(int(cx) + 1) * 0.04
    side = -(X - cx) / wide * 0.22
    rim = "%02X%02X%02X" % tuple(int(v * 0.7) for v in stone[0])
    for k in range(3):
        step = box(left - 9 + k * 3, base - 3 - k * 3, right + 9 - k * 3, base - k * 3)
        layer.paint(step, stone, 0.62 + side + dirt + (Y == base - 3 - k * 3) * 0.3)
    floor = base - 9
    beam = floor - high
    layer.paint(box(left, beam, right, floor), back, 0.5 + (Y - beam) / high * 0.4 + dirt)
    door = box(cx - 5, floor - high * 0.72, cx + 5, floor)
    layer.paint(door, trim if deep is None else deep, 0.35 + (Y - beam) / high * 0.4)
    gap = (wide - 7) / (columns - 1)
    for k in range(columns):
        mid = left + 3.5 + k * gap
        up = (floor - Y) / high
        shaft = (np.abs(X - np.round(mid)) <= 3.0 - up * 0.9) & (Y >= beam) & (Y < floor)
        flute = np.where((X - np.round(mid)) % 2 == 0, 0.08, -0.1)
        layer.paint(shaft, stone, 0.72 - (X - mid) * 0.13 + side + flute + dirt)
        head = box(np.round(mid) - 4, beam, np.round(mid) + 5, beam + 3)
        layer.paint(head, stone, 0.85 + side - (Y - beam) * 0.18)
    # Beam, frieze, cornice.
    layer.paint(box(left - 2, beam - 4, right + 2, beam), stone, 0.72 + side + dirt)
    frieze = box(left - 2, beam - 10, right + 2, beam - 4)
    third = np.floor((X - left + 2) % 8)
    layer.paint(frieze, stone, 0.62 + side)
    layer.paint(frieze & (third < 5), trim, 0.5 + np.where(third % 2 == 1, -0.4, 0.1))
    layer.paint(box(left - 5, beam - 12, right + 5, beam - 10), stone, 0.92 + side)
    tall = wide * 0.17
    roof = beam - 12
    gable = poly((left - 5, roof - 1), (right + 5, roof - 1), (cx, roof - 1 - tall))
    layer.paint(gable, stone, 0.9 + side, rim)
    inside = poly((left + 6, roof - 3), (right - 6, roof - 3), (cx, roof - tall + 3))
    layer.paint(inside, back, 0.5)
    # Carved figures stand in the gable, shorter towards the corners.
    for k in range(-4, 5):
        x = cx + k * wide / 11
        room = (1 - abs(x - cx) / (wide / 2)) * tall - 5
        if room > 2:
            layer.paint(
                box(x - 1.5, roof - 1 - room, x + 1.5, roof - 3), stone, 0.72 + side - (X - x) * 0.1
            )
            layer.paint(box(x - 1, roof - 3 - room, x + 1, roof - 1 - room), stone, 0.9)
    for x, h in ((left - 4, 6), (cx, 8), (right + 4, 6)):
        y = roof - (tall if x == cx else 0)
        layer.paint(poly((x - 3, y), (x + 3, y), (x, y - h)), GOLD, 0.7 - (X - x) * 0.12, "5E3A12")


def zeus(layer, cx, top):
    """Zeus bearded and wreathed, a cloak over his left shoulder, the bolt
    ready in his raised right hand."""
    side = -(X - cx) / 26
    fold = np.sin((X - cx) * 1.5 + (Y - top) * 0.12) * 0.16
    rim = "4A443E"
    t = top
    layer.paint(
        box(cx - 13, t + 54, cx + 14, t + 66), MARBLE, 0.5 + side + courses(9, 6, 71) * 0.15, rim
    )
    layer.paint(box(cx - 15, t + 52, cx + 16, t + 55), MARBLE, 0.8 + side)
    robe = poly((cx - 8, t + 30), (cx + 8, t + 28), (cx + 10, t + 52), (cx - 9, t + 52))
    layer.paint(robe, MARBLE, 0.6 + side + fold, rim)
    body = poly((cx - 9, t + 15), (cx + 9, t + 15), (cx + 7, t + 32), (cx - 6, t + 32))
    layer.paint(body, MARBLE, 0.74 + side, rim)
    layer.paint(stroke([(cx - 8, t + 32), (cx + 7, t + 16)], 4), MARBLE, 0.5 + side + fold)
    layer.paint(
        stroke([(cx - 8, t + 17), (cx - 13, t + 24), (cx - 10, t + 31)], 4), MARBLE, 0.7, rim
    )
    layer.paint(
        stroke([(cx + 8, t + 17), (cx + 14, t + 11), (cx + 13, t + 2)], 4), MARBLE, 0.6, rim
    )
    layer.paint(oval(cx, t + 8, 5, 6), MARBLE, 0.75 + side, rim)
    layer.paint(
        poly((cx - 4, t + 10), (cx + 4, t + 10), (cx + 1, t + 17), (cx - 1, t + 17)),
        MARBLE,
        0.5 + fold,
    )
    layer.paint(box(cx - 5, t + 4, cx + 6, t + 6), GOLD, 0.75)
    layer.paint(box(cx - 3, t + 7, cx - 1, t + 8) | box(cx + 1, t + 7, cx + 3, t + 8), MARBLE, 0.1)
    bolt = [(cx + 5, t - 8), (cx + 12, t - 1), (cx + 14, t - 3), (cx + 21, t + 5)]
    layer.paint(stroke(bolt, 3), GOLD, 0.95 - (Y % 3 == 0) * 0.2)
    layer.paint(
        stroke([(cx + 4, t - 10), (cx + 7, t - 6)], 1)
        | stroke([(cx + 20, t + 4), (cx + 23, t + 8)], 1),
        GOLD,
        1,
    )


def olympus():
    land = Layer("olympus_land")
    land.clear(box(96, 300, 270, 392))
    land.clear(box(217, 360, 270, 436))
    # The ledge the god stands on.
    red = ramp("5A1E1C", "8A3228", "B44A36", "D06A4A")
    dim = ramp("241C1C", "3A2C28", "54403A", "6E564A")
    temple(land, 163, 398, 96, 58, 6, MARBLE, dim, ramp("1E3A66", "2C5690", "4478B4"), red)
    rock = poly((212, 432), (252, 432), (262, 470), (208, 470))
    stone = ramp("3E3C3E", "58544F", "78726A", "988F80", "B8AE98")
    crack = noise(5, 11, 61) * 0.35 + noise(3, 3, 62) * 0.1
    land.paint(rock, stone, 0.5 - (X - 232) * 0.008 + crack)
    zeus(land, 232, 368)
    land.save()


# --- Asgard: the bridge and the hall of the slain.


def asgard():
    land = Layer("asgard_land")
    land.clear(Y < 349)
    # The bridge burns: the Prose Edda gives it three colours, and the red is
    # fire. It ends at the halls of the gods.
    u, v = (X - 82) / 100, (Y - 350) / 226
    d = np.hypot(u, v) + 1e-6
    out = (d - 1) * d / (np.hypot(u / 100, v / 226) + 1e-9)
    fire = ramp("7E1E1C", "B8301E", "E8561E", "FF9A2E", "FFD860")
    tongues = noise(3, 3, 82) * 2.2 + noise(7, 7, 80) * 1.6
    for inner, outer, colors in (
        (-4, 3 + tongues, fire),
        (-10, -4, ramp("B07A1E", "E0A62C", "F8D254", "FFF0A0")),
        (-16, -10, ramp("1E6A5C", "2E9A7C", "5CC8A0", "A8F0CC")),
    ):
        band = (out >= inner) & (out < outer) & (Y < 350)
        shine = 0.5 + noise(9, 9, 81) * 0.25 + (out - inner) * 0.06
        land.paint(band, colors, shine)
    # Valhalla: a long hall with a bowed ridge, shields for shingles, spears
    # for rafters, many doors, an eagle over it.
    left, right, base, wall = 180, 264, 351, 331
    wood = ramp("2A1810", "44281A", "643E26", "865836", "A8764A", "C89860")
    planks = np.where(np.floor(X) % 4 == 0, -0.3, 0.05) + noise(2, 9, 83) * 0.1
    front = box(left + 4, wall - 2, right - 4, base)
    land.paint(front, wood, 0.42 + planks, "1C100A")
    for x in range(left + 13, right - 8, 14):
        door = box(x - 3, base - 13, x + 4, base) | oval(x, base - 13, 3.4, 3)
        land.paint(door, ramp("A8501C", "E08A2C", "FFC850", "FFF0B0"), 0.3 + (Y - base + 15) / 18)
        land.paint(
            box(x - 4, base - 13, x - 3, base) | box(x + 4, base - 13, x + 5, base), wood, 0.85
        )
    bow = ((X - 222) / 42) ** 2
    ridge = 301 + 3 * (1 - bow) * -1 + bow * 0
    roof = (Y >= ridge) & (Y < wall + 2) & (np.abs(X - 222) < 34 + (Y - 300) * 0.4)
    row = np.floor((Y - 298) / 5)
    u = (X + (row % 2) * 3.5) % 7 - 3
    v = (Y - 298) % 5 - 2
    scale = np.hypot(u, v * 1.2)
    tone = 0.74 - scale * 0.16 - (u + v) * 0.05 + np.where(scale < 1, 0.2, 0)
    tone -= (X - 222) / 260 + (Y - 300) / 200
    land.paint(roof, GOLD, tone, "5E3A12")
    for x in range(left + 6, right - 2, 10):
        land.paint(box(x, wall + 1, x + 1, wall + 5), ramp("9AA4B4", "E4ECF4"), 0.8)
    for way in (-1, 1):
        # Dragon heads on crossed gable boards.
        end = 222 + way * 34
        neck = [
            (end - way * 3, 306),
            (end + way * 3, 297),
            (end + way * 4, 291),
            (end + way * 9, 290),
        ]
        land.paint(stroke(neck, 3), wood, 0.8 - (Y - 290) * 0.02)
        land.paint(
            box(
                min(end + way * 8, end + way * 11), 291, max(end + way * 8, end + way * 11) + 1, 293
            ),
            wood,
            0.5,
        )
        land.paint((np.round(X) == end + way * 5) & (np.round(Y) == 290), GOLD, 1)
        land.paint(stroke([(end, 302), (end + way * 12, 332)], 2), wood, 0.7)
    eagle = [
        "...hhh...",
        "..hkhhy..",
        "..hhhyy..",
        ".kbhhbk..",
        "kbbbbbbk.",
        "kbkbbkbk.",
        "kbkbbkbk.",
        "kkbbbbkk.",
        ".kkbbkk..",
        "..y.ky...",
        "...kk....",
        "...kk....",
    ]
    stamp(land, eagle, {"k": "2E1C12", "b": "7E5834", "h": "C89048", "y": "FFD04A"}, 218, 289)
    land.save()


def stamp(layer, rows, colors, left, top, big=1):
    """A drawing in letters; '.' is left out."""
    for j, line in enumerate(rows):
        for i, letter in enumerate(line):
            if letter in colors:
                x, y = left + i * big, top + j * big
                spot = box(x, y, x + big, y + big)
                layer.pixels[spot, :3] = ramp(colors[letter])[0]
                layer.pixels[spot, 3] = 255


# --- Atlantis, as Plato has it.


def atlantis():
    far = Layer()
    # Three rings of wall, one behind the other: brass outside, then tin,
    # then orichalcum that "flashed with red light", with towers and gates
    # where the bridges cross the water.
    pale = ramp("1E5468", "2E6E80", "46909C", "6CB4B8", "98D4D0")
    hill = 404 + np.abs(X - 206) * 0.34 + noise(9, 60, 95) * 4
    far.paint(
        Y >= hill,
        ramp("12384E", "1A4A5E", "26606E"),
        0.6 + noise(8, 6, 96) * 0.4 - (Y - hill) * 0.006,
    )
    temple(far, 206, 408, 60, 30, 6, pale, ramp("0E2E44", "163E54"), pale)
    walls = (
        (418, ramp("33384A", "4C4656", "6A535C", "8C6660"), 27, 8),
        (438, ramp("1E4A5E", "2C6070", "42788A", "6498A4"), 36, 21),
        (462, ramp("1C404C", "2C5450", "466A54", "6E8458"), 48, 0),
    )
    for top, colors, gap, first in walls:
        rise = top + ((X - 135) / 135) ** 2 * 10
        stone = courses(9, 5, top) * 0.14 + noise(20, 9, top) * 0.1
        far.paint(
            Y >= rise, colors, 0.6 + stone + (Y < rise + 2) * 0.3 - np.clip(Y - rise, 0, 60) * 0.012
        )
        for x in range(first, WIDE + 10, gap):
            up = top + ((x - 135) / 135) ** 2 * 10
            tower = box(x - 6, up - 9, x + 7, up + 40)
            far.paint(tower, colors, 0.76 - (X - x) * 0.05 + stone - (Y - up) * 0.012)
            far.paint(box(x - 8, up - 11, x + 9, up - 9), colors, 0.95)
            far.paint(box(x - 1, up - 5, x + 1, up - 1), colors, 0)
    picture = Layer("atlantis_near")
    old = Layer("atlantis_far")
    old.over(picture)
    near = Layer()
    # The sea bed, coral and fallen columns of the picture.
    ground = 497 + noise(9, 60, 97) * 7 + noise(3, 60, 98) * 2
    ground -= np.clip(X - 224, 0, None) * 0.9 + np.clip(30 - X, 0, None) * 0.6
    near.over(old, Y > ground)
    near.over(picture, box(0, 465, 48, 540) | ((X > 218) & (Y > 440)))
    # The temple of Poseidon: covered with silver, its pinnacles with gold.
    silver = ramp("1E4854", "326874", "50909A", "7CB8BC", "ACDCD8", "DCF6EE")
    copper = ramp("6E3430", "9C4E3E", "C87454", "E8A070")
    temple(near, 94, 512, 88, 54, 6, silver, ramp("0A2432", "103244", "184458"), copper)
    poseidon(near, 186, 456)
    near.over(old, Y > 512)
    far.save("atlantis_far")
    near.save("atlantis_near")


def poseidon(layer, cx, top):
    """Poseidon in gold, on legs and not a fish's tail, with his trident and
    dolphins at his feet."""
    side = -(X - cx) / 24
    fold = np.sin((X - cx) * 1.5 + Y * 0.1) * 0.14
    rim = "3E2C18"
    t = top
    bronze = ramp("4A3818", "78601E", "A88A30", "D4B44C", "F2DC84", "FFF6C4")
    layer.paint(stroke([(cx + 15, t - 12), (cx + 15, t + 40)], 2), bronze, 0.7)
    for x in (9, 15, 21):
        layer.paint(box(cx + x, t - 24, cx + x + 2, t - 11), bronze, 0.9)
        layer.paint(box(cx + x - 1, t - 24, cx + x + 3, t - 22), bronze, 0.9)
    layer.paint(box(cx + 9, t - 13, cx + 23, t - 11), bronze, 0.7)
    layer.paint(
        box(cx - 14, t + 42, cx + 20, t + 56),
        ramp("1C4650", "2E6670", "4C8E92", "7CBCB8"),
        0.6 + side + courses(9, 5, 91) * 0.15,
        "123038",
    )
    for way in (-1, 1):
        layer.paint(
            stroke([(cx + way * 3, t + 28), (cx + way * 5, t + 42)], 5), bronze, 0.6 + side, rim
        )
    layer.paint(
        poly((cx - 8, t + 22), (cx + 8, t + 22), (cx + 9, t + 34), (cx - 9, t + 34)),
        bronze,
        0.5 + side + fold,
        rim,
    )
    layer.paint(
        poly((cx - 9, t + 9), (cx + 9, t + 9), (cx + 6, t + 25), (cx - 6, t + 25)),
        bronze,
        0.72 + side,
        rim,
    )
    layer.paint(
        stroke([(cx + 8, t + 11), (cx + 12, t + 16), (cx + 15, t + 12)], 4), bronze, 0.66, rim
    )
    layer.paint(
        stroke([(cx - 8, t + 11), (cx - 12, t + 19), (cx - 9, t + 25)], 4), bronze, 0.76, rim
    )
    layer.paint(oval(cx, t + 3, 5, 6), bronze, 0.75 + side, rim)
    layer.paint(
        poly((cx - 5, t + 5), (cx + 5, t + 5), (cx + 1, t + 13), (cx - 1, t + 13)),
        bronze,
        0.35 + fold,
    )
    layer.paint(box(cx - 5, t - 3, cx + 6, t - 1), bronze, 1)
    dolphin = [
        "...bbb......",
        "..bbbbbb....",
        ".bbbbbbbbb..",
        "bkbbwwwbbbb.",
        "ww......bbb.",
        ".........bb.",
        "........bbbb",
    ]
    colors = {"b": "3E8CA4", "w": "B4E4E4", "k": "0E2430"}
    stamp(layer, dolphin, colors, cx - 26, t + 36)
    stamp(layer, [r[::-1] for r in dolphin], colors, cx + 18, t + 36)


# --- The Underworld of the Greeks.


def underworld():
    land = Layer()
    # The palace of Hades: a dark front with iron columns and bronze gates,
    # not a castle.
    black = ramp("0E161E", "1C2A34", "2E424E", "46606C", "688690", "94B0B4")
    cliff = poly(
        (44, 470), (62, 452), (84, 446), (190, 446), (212, 454), (232, 472), (236, 540), (40, 540)
    )
    crack = noise(6, 13, 101) * 0.3 + noise(3, 3, 102) * 0.1
    land.paint(cliff, black, 0.42 + crack - (Y - 450) * 0.004, "0A1016")
    for x in (72, 200):
        temple(
            land,
            x,
            452,
            34,
            34,
            4,
            black,
            ramp("06090E", "0C141C"),
            ramp("3A2A1A", "5E4426", "8A683A"),
            ramp("6E3A12", "C07A28", "FFC860"),
        )
    temple(
        land,
        136,
        450,
        96,
        66,
        6,
        black,
        ramp("06090E", "0C141C", "14222C"),
        ramp("3A2A1A", "5E4426", "8A683A"),
        ramp("6E3A12", "B06A22", "F0A840", "FFDC8C"),
    )
    stairs = poly((120, 450), (152, 450), (164, 486), (108, 486))
    land.paint(stairs, black, np.where(np.floor(Y) % 4 == 0, 0.86, 0.45))
    # Cerberus before the gate: three heads, a snake for a tail.
    hound = [
        "....................................",
        ".....k.k.....k..k.....k.k...........",
        ".....kkk.....kkkk.....kkk...........",
        "....krkkk...kkrrkk...kkkrk..........",
        "..kkkkkkk...kkkkkk...kkkkkkk........",
        ".wkwkkkkk...kkkkkk...kkkkkwkw.......",
        "...kkkkkkk...wkkw...kkkkkk..........",
        ".....kkkkkk.kkkkkk.kkkkkk........gg.",
        "......kkkkkkkkkkkkkkkkkk........gyyg",
        ".......kkkddkkkkkkddkkkkkkk......gg.",
        ".......kkkkkkddkkkkkkkkkkkkkkk....g.",
        "........kkkkkkkkkkkkkkkkkkkkkkk..gg.",
        "........kkkkkkkkkkkkkkkkkkkkkkkggg..",
        "........kkdkkkkkkkkkkkkkkkkkkkkgg...",
        "........kkkk.kkkk...kkkkk.kkkkkk....",
        "........kkk...kkk....kkkk..kkkk.....",
        "........kkk...kkk.....kkk...kkk.....",
        ".......kkkk..kkkk....kkkk..kkkk.....",
        ".......wkwk..wkwk....wkwk..wkwk.....",
    ]
    colors = {
        "k": "0A0C14",
        "d": "2C3440",
        "r": "FF5A2E",
        "w": "D8E0DC",
        "g": "3E8A5C",
        "y": "FFE27A",
    }
    glow = Layer()
    stamp(glow, hound, colors, 118, 452)
    solid = glow.pixels[..., 3] > 0
    halo = cv2.dilate(solid.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    land.paint(halo & ~solid, ramp("5A7884"), 0)
    land.over(glow)
    # Black poplars and willows grow at the shore of the dead (Odyssey 10).
    for x, foot, tall in ((40, 480, 74), (238, 482, 66), (252, 486, 50)):
        poplar(land, x, foot, tall)
    asphodel(land, (47, 52, 57, 63, 219, 224, 229, 232))
    land.save("underworld_land")
    near = Layer("underworld_near")
    near.clear(box(36, 440, 234, 500))
    # No towers are left to be mirrored in the river.
    calm = noise(26, 2, 103) * 0.4 + noise(7, 1.5, 104) * 0.2
    river = ramp("050C14", "0A1822", "102632", "1A3844", "2A505C")
    near.paint(Y > 499 + noise(20, 3, 105) * 2, river, 0.42 + calm - (Y - 500) * 0.004)
    near.save()


def poplar(layer, x, foot, tall):
    bark = ramp("0A0E14", "18222A", "2A3842")
    layer.paint(box(x - 2, foot - tall * 0.4, x + 2, foot), bark, 0.6 - (X - x) * 0.2)
    up = np.clip((foot - Y) / tall, 0, 1)
    wide = np.sin(np.clip((up - 0.12) / 0.88, 0, 1) ** 0.7 * np.pi) * tall * 0.15
    crown = (np.abs(X - x) < wide + noise(3, 4, x) * 2.2) & (up > 0.13) & (up < 1)
    leaf = ramp("060E14", "0C1C22", "163036", "24484A", "3A6664")
    layer.paint(crown, leaf, 0.5 - (X - x) / tall * 1.6 + noise(3, 3, x + 1) * 0.35)


def asphodel(layer, spots):
    """The pale flowers of the meadows where the dead walk."""
    seeds = np.random.RandomState(110)
    for x in spots:
        y = int(np.interp(x, (44, 62, 212, 232), (470, 452, 454, 472)))
        high = int(seeds.uniform(7, 13))
        layer.paint(box(x, y - high, x + 1, y + 1), ramp("2E5A54", "4C8474"), 0.6)
        for k in range(high - 3):
            if k % 2 == 0:
                layer.paint(
                    box(x - 1 + (k // 2) % 2, y - high + k - 1, x + 1 + (k // 2) % 2, y - high + k),
                    ramp("A8C0C8", "E8F0EE"),
                    0.8,
                )


# --- The sky of Tengri.


def yurt(layer, cx, base, half):
    """A Kazakh yurt: a high round dome, for its roof poles are bent, walls
    that swell a little, a smoke crown, red bands of ornament, a carved
    door."""
    felt = ramp("8A7E74", "B0A396", "D2C7B8", "EAE2D4", "FBF7EE")
    side = -(X - cx) / half * 0.28
    wall = base - half * 0.62
    crown = wall - half * 0.78
    swell = half * (1 + 0.03 * np.sin((Y - wall) / (base - wall) * np.pi))
    body = (np.abs(X - cx) <= swell) & (Y >= wall) & (Y < base)
    up = np.clip((wall - Y) / (wall - crown), 0, 1)
    dome = (
        (np.abs(X - cx) <= half * np.sqrt(np.clip(1 - up**2, 0, 1)) * 1.03)
        & (Y < wall)
        & (Y >= crown + 1)
    )
    rope = np.where(np.floor(X - cx) % 7 == 0, -0.12, 0)
    layer.paint(body, felt, 0.72 + side + noise(4, 3, int(cx)) * 0.06, "5E4A3E")
    layer.paint(dome, felt, 0.8 + side + rope - (1 - up) * 0.08, "5E4A3E")
    band = box(cx - half, wall - 1, cx + half + 1, wall + 4) & (body | dome)
    red = ramp("7E1E22", "B8302C", "D8503C")
    layer.paint(band, red, 0.6 + side)
    horns = np.floor(X - cx) % 6
    layer.paint(
        band & (np.floor(Y) == np.floor(wall + 1)) & (horns != 0) & (horns != 3), GOLD, 0.75
    )
    layer.paint(
        band & (np.floor(Y) == np.floor(wall + 2)) & ((horns == 1) | (horns == 5)), GOLD, 0.75
    )
    top = box(cx - half * 0.28, crown - 1, cx + half * 0.28 + 1, crown + 3)
    layer.paint(top, red, 0.55 + side, "4A1216")
    door = box(cx - half * 0.24, wall + 3, cx + half * 0.24 + 1, base)
    layer.paint(
        door,
        ramp("5E2A14", "8E4A20", "BE7430", "E8A84C"),
        0.5 + np.where((np.floor(X - cx) == 0) | (np.floor(Y) % 5 == 0), -0.35, 0.1),
        "3E160E",
    )


def tengri():
    near = Layer("tengri_near")
    # Baiterek, the tree of life: the bird Samruk lays its golden egg in a
    # nest on the very top; the king of the serpents lives at the roots.
    near.clear(Y < 426)
    cx = 196
    wood = ramp("3A2A20", "5A4432", "7C6248", "9C8262", "BCA47E")
    bark = noise(2, 11, 121) * 0.32 + noise(5, 30, 120) * 0.15
    for points, thick in (
        (((190, 452), (172, 424), (150, 396)), 7),
        (((193, 450), (184, 420), (178, 380)), 8),
        (((196, 450), (198, 410), (196, 360)), 8),
        (((200, 450), (212, 420), (220, 380)), 8),
        (((203, 452), (224, 424), (244, 396)), 7),
    ):
        near.paint(stroke(points, thick), wood, 0.46 + bark - (X - cx) * 0.003, "2A1C16")
    near.clear(box(160, 426, 176, 470) | box(218, 426, 236, 470))
    for points, thick in (
        (((190, 452), (172, 424), (150, 396)), 7),
        (((203, 452), (224, 424), (244, 396)), 7),
    ):
        near.paint(stroke(points, thick), wood, 0.46 + bark, "2A1C16")
    down = np.clip((Y - 436) / 76, 0, 1)
    trunk = (
        (np.abs(X - cx) < 11 + 3 * down + 17 * down**5 + noise(5, 40, 119) * 1.5)
        & (Y >= 436)
        & (Y < 514 + noise(6, 60, 118) * 3)
    )
    near.paint(trunk, wood, 0.56 + bark - (X - cx) * 0.022)
    leaf = ramp("1E3A1C", "2C5424", "42722C", "5E9036", "84AE44", "B0CC5C")
    seeds = np.random.RandomState(122)
    clumps = []
    for k in range(64):
        a, r = seeds.uniform(0, 2 * np.pi), seeds.uniform(0, 1) ** 0.5
        clumps.append((cx + np.cos(a) * r * 58, 388 + np.sin(a) * r * 34, seeds.uniform(12, 19)))
    clumps.sort(key=lambda c: c[1])
    for bx, by, r in clumps:
        edge = noise(3, 3, int(bx)) * 2
        ball = np.hypot(X - bx, (Y - by) * 1.25) < r + edge
        ball &= ~oval(cx, 440, 62, 16)
        light = 0.56 - (X - bx) / r * 0.2 - (Y - by) / r * 0.36 - (by - 380) / 260
        near.paint(ball, leaf, light + noise(3, 2, int(by) + 7) * 0.2)
    crown = near.pixels[..., 3] > 0
    solid = cv2.erode(crown.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    near.paint(crown & ~solid & (Y < 424) & (Y > 330), ramp("142812"), 0)
    nest = oval(cx, 353, 23, 8) & (Y > 350)
    twigs = np.where((np.floor(X + Y * 2) % 5 < 2) | (np.floor(X * 1.0 - Y * 2) % 6 < 2), 0.75, 0.3)
    egg = oval(cx, 336, 13, 18)
    light = 0.62 - (X - cx) / 40 - (Y - 336) / 50
    shine = oval(cx - 5, 328, 3.4, 5)
    near.paint(egg, GOLD, light + shine * 0.4, "7A4A14")
    near.paint(nest, wood, twigs - (Y - 353) * 0.03, "2A1C16")
    for bx in (-38, -28, -19, -7, 6, 18, 28):
        ball = np.hypot(X - cx - bx, (Y - 367) * 1.2) < 10 + noise(3, 3, 126) * 2
        near.paint(
            ball, leaf, 0.66 - (X - cx - bx) * 0.02 - (Y - 366) * 0.04 + noise(3, 2, 127) * 0.2
        )
    snake(near)
    # The yurts.
    meadow = near.pixels[470:, 126:158].copy()
    for left in range(-4, 126, 32):
        piece = meadow if (left // 32) % 2 else meadow[:, ::-1]
        a, b = max(left, 0), min(left + 32, 126)
        near.pixels[470:, a:b] = piece[:, a - left : b - left]
    yurt(near, 103, 517, 17)
    yurt(near, 44, 527, 25)
    near.save()
    far = Layer("tengri_far")
    far.pixels[:, :46] = far.pixels[:, 91:45:-1]
    far.save()


def snake(layer):
    """The serpent king wound round the foot of the tree."""
    scales = np.where((np.floor(X) + np.floor(Y)) % 3 == 0, -0.3, 0.1)
    skin = ramp("1C3A34", "2E6450", "4E9468", "8AC47C")
    for points in (
        ((160, 516), (170, 511), (180, 507), (214, 499)),
        ((179, 492), (190, 491), (214, 482)),
        ((181, 474), (192, 473), (209, 468), (220, 464), (226, 458)),
    ):
        layer.paint(stroke(points, 5), skin, 0.6 + scales, "10221E")
    layer.paint(oval(229, 456, 6, 4), skin, 0.75 - (Y - 456) * 0.1, "10221E")
    layer.paint(box(229, 454, 231, 456), ramp("FFD84A"), 0)
    layer.paint(box(235, 457, 240, 458), ramp("E8402E"), 0)
    layer.paint(box(225, 449, 227, 453) | box(230, 449, 232, 453), ramp("F0D890"), 0)


# --- The Land of Spirits.


def spirits():
    far = Layer()
    old = Layer("spirits_far")
    # Fuji: a wide cone whose sides flatten out, a notched crater, snow that
    # runs down its gullies.
    cx, top, foot = 82, 344, 448
    away = np.clip(np.abs(X - cx) - 11, 0, None)
    side = foot - (foot - top) * np.clip(1 - away / 178, 0, 1) ** 2.1
    side = np.where(
        np.abs(X - cx) <= 11, top + np.array([0, 1, 2, 1])[(X.astype(int) // 4) % 4], side
    )
    cone = Y >= side
    lit = X - cx < (Y - top) * 0.16 + noise(4, 11, 131) * 5
    slope = ramp("3A3668", "484480", "585494", "6C68A8", "8480BC")
    gully = np.sin((X - cx) / (6 + (Y - top) * 0.13) * 3) * 0.12
    far.paint(cone, slope, np.where(lit, 0.62, 0.26) + gully + noise(7, 5, 132) * 0.1)
    reach = (
        30 + 13 * np.sin((X - cx) / (3 + np.clip(Y - top, 0, None) * 0.05)) + noise(4, 30, 133) * 9
    )
    snow = cone & (Y - top < reach)
    white = ramp("8E8CC8", "B4ACDC", "D8C8E8", "F4DCEC", "FFF2F4")
    far.paint(snow, white, np.where(lit, 0.8, 0.3) + gully * 0.8 + noise(4, 6, 134) * 0.08)
    bank = 407 - np.abs(np.sin(X / 13)) * 5 - np.abs(np.sin(X / 5 + 1)) * 2
    far.over(old, (Y > bank) | (X > 172))
    far.save("spirits_far")
    land = Layer("spirits_land")
    land.clear(box(190, 270, 258, 440))
    pagoda(land, 224, 446)
    land.save()
    near = Layer("spirits_near")
    # A whole rope of rice straw between the pillars, with paper zigzags.
    near.clear(box(67, 472, 130, 500))
    left, right = 66, 131
    sag = 473 + 11 * (1 - ((X - (left + right) / 2) / ((right - left) / 2)) ** 2)
    thick = 2.2 + 1.6 * (1 - np.abs(X - 98.5) / 33)
    rope = (np.abs(Y - sag) <= thick) & (X >= left) & (X < right)
    twist = np.where(np.floor(X + Y * 1.5) % 5 < 2, -0.35, 0.1)
    near.paint(
        rope, ramp("6A4A2C", "9A7440", "CCA45E", "F0D28C"), 0.7 + twist - (Y - sag) * 0.08, "4A2E22"
    )
    for x in (76, 90, 105, 119):
        y = int(473 + 11 * (1 - ((x - 98.5) / 32.5) ** 2)) + 3
        stamp(
            near,
            ["ww..", "ww..", ".ww.", ".ww.", "..ww", "..ws", "..s."],
            {"w": "F8F0F4", "s": "B8A8CC"},
            x - 1,
            y,
        )
    near.save()
    moon()


def pagoda(layer, cx, base):
    """Five storeys, each smaller than the one below, wide eaves with upturned
    corners, and on top a bronze spire with nine rings."""
    tile = ramp("1A1A30", "2A2C48", "404464", "5E6488")
    red = ramp("4A1424", "7A1E2A", "AA3230", "D0523E")
    layer.paint(
        box(cx - 22, base - 5, cx + 23, base + 1),
        ramp("4A4258", "6C6278", "928698"),
        0.7 - (X - cx) * 0.01 + courses(8, 3, 146) * 0.12,
    )
    floor = base - 5
    for k in range(5):
        half, high = 16 - k * 1.8, 13 - k * 0.6
        layer.paint(
            box(cx - half, floor - high, cx + half + 1, floor),
            red,
            0.6 - (X - cx) * 0.02 - (np.floor(X - cx) % 7 == 0) * 0.35,
        )
        layer.paint(
            box(cx - 3, floor - high + 4, cx + 4, floor),
            ramp("FFB84A", "FFE08A"),
            0.6 - (Y - floor) * 0.04,
        )
        layer.paint(box(cx - half - 2, floor - 3, cx + half + 3, floor - 2), red, 0.95)
        eave = floor - high + 2
        reach = half + 10
        out = np.abs(X - cx) / reach
        low = eave - out**3 * 5
        up = eave - 7 + out * 4 - out**3 * 3
        layer.paint(
            (out <= 1) & (Y >= up) & (Y <= low),
            tile,
            0.72 - (X - cx) * 0.012 - (np.floor(X - cx) % 4 == 0) * 0.25,
        )
        layer.paint((out <= 0.94) & (Y > low) & (Y <= low + 1), red, 0.4)
        floor = eave - 6
    layer.paint(box(cx - 1, floor - 28, cx + 1, floor + 1), GOLD, 0.4)
    for k in range(9):
        layer.paint(
            box(cx - 3 + k // 4, floor - 5 - k * 2, cx + 3 - k // 4, floor - 4 - k * 2), GOLD, 0.6
        )


def moon():
    """The full moon as it is seen from Japan: a round disc, the seas where
    they are, which people there read as a hare that pounds rice."""
    sky = Layer("spirits_sky")
    cx, cy, r = 173, 163, 63
    # A new sky under the old, egg-shaped moon: each row goes on across it.
    hole = ((X - cx) / 86) ** 2 + ((Y - cy) / 96) ** 2 < 1
    clean = sky.pixels.copy()
    for y in range(TALL):
        row = np.where(hole[y])[0]
        if len(row):
            a, b = row[0], row[-1]
            beside = np.concatenate(
                [sky.pixels[y, max(a - 14, 0) : a, :3], sky.pixels[y, b + 1 : b + 15, :3]]
            )
            clean[y, row, :3] = np.median(beside, 0)
    sky.pixels = clean
    d = np.hypot(X - cx, Y - cy)
    for ring, share in ((82, 0.1), (74, 0.2)):
        glow = d < ring
        base = sky.pixels[glow, :3].astype(float)
        sky.pixels[glow, :3] = base + (np.array([190, 160, 200]) - base) * share
    disc = d < r
    u, v = (X - cx) / r, (Y - cy) / r
    # Seas: middle across and down, half sizes, in shares of the radius.
    seas = (
        (-0.27, -0.52, 0.31, 0.25),  # Imbrium
        (0.27, -0.44, 0.19, 0.17),  # Serenitatis
        (0.47, -0.14, 0.23, 0.18),  # Tranquillitatis
        (0.85, -0.29, 0.09, 0.13),  # Crisium
        (0.77, 0.12, 0.13, 0.2),  # Fecunditatis
        (0.56, 0.27, 0.09, 0.1),  # Nectaris
        (-0.68, -0.18, 0.26, 0.42),  # Procellarum
        (-0.32, 0.13, 0.17, 0.13),  # Cognitum
        (-0.27, 0.36, 0.18, 0.14),  # Nubium
        (-0.6, 0.42, 0.11, 0.11),  # Humorum
        (0.05, -0.22, 0.13, 0.07),  # Vaporum
        (0.0, -0.8, 0.45, 0.045),  # Frigoris
    )
    dark = np.zeros((TALL, WIDE), bool)
    ragged = noise(5, 5, 141) * 0.22 + noise(2, 2, 142) * 0.08
    for a, b, wide, tall in seas:
        dark |= ((u - a) / wide) ** 2 + ((v - b) / tall) ** 2 < 1 + ragged
    tone = 0.86 + noise(8, 8, 143) * 0.07 + noise(3, 3, 144) * 0.04
    tone = np.where(dark, 0.42 + noise(7, 7, 145) * 0.1, tone)
    for a, b, size, rays in (
        (-0.12, 0.68, 0.055, 0.75),
        (-0.33, -0.16, 0.05, 0.28),
        (-0.6, -0.14, 0.035, 0.16),
    ):
        # Tycho, Copernicus and Kepler with their rays.
        far = np.hypot(u - a, v - b)
        angle = np.arctan2(v - b, u - a)
        ray = (np.cos(angle * 7 + a * 9) > 0.86) & (far < rays) & (far > size)
        tone = np.where(ray, tone + 0.13, tone)
        tone = np.where(far < size * 1.5, 0.98, tone)
        tone = np.where(far < size * 0.6, 0.66, tone)
    tone -= np.clip((d / r) ** 6, 0, 1) * 0.14
    face = ramp("A08C84", "B8A494", "CCBAA4", "E0CEB4", "F0E0C4", "FAEED4", "FFF8E6")
    sky.paint(disc, face, tone, "E0CEB4")
    sky.save()


# --- The City of the Sun: Mexico-Tenochtitlan.


PLASTER = ramp("6A5440", "8C7254", "AE9270", "CEB48E", "E8D2AC", "F8EACC")


def sun():
    far = Layer()
    old = Layer("sun_far")
    # The two volcanoes over the Valley of Mexico: Popocatepetl smokes,
    # Iztaccihuatl lies beside it like a sleeping woman.
    haze = ramp("7E7468", "94866E", "AE9A78", "C8B084")
    line = 376 + np.abs(X - 214) * 0.66 + noise(6, 60, 151) * 2
    line = np.where(np.abs(X - 214) < 6, 379 + (X % 3 == 0), line)
    long = np.interp(
        X,
        [0, 14, 26, 34, 44, 56, 66, 84, 104, 130],
        [420, 406, 395, 399, 390, 397, 394, 403, 412, 430],
    )
    long = long + noise(5, 60, 152) * 1.5
    snow = ramp("C0A892", "DCC8AC", "F4E6CC", "FFF6E4")
    for edge, deep in ((long, 7), (line, 13)):
        far.paint(Y >= edge, haze, 0.6 - (X % 90) * 0.002 + noise(6, 8, 153) * 0.2)
        far.paint(
            (Y >= edge) & (Y < edge + deep + noise(3, 9, 154) * 4) & (Y < 412),
            snow,
            0.7 + noise(4, 5, 155) * 0.3,
        )
    for k in range(9):
        puff = oval(
            216 + k * 5 + np.sin(k * 2.3) * 3,
            373 - k * 5 + np.sin(k) * 3,
            4 + k * 1.1,
            3 + k * 0.8 + k % 2,
        )
        far.paint(
            puff,
            ramp("B8A48C", "D0BC9C", "E6D4B0"),
            0.6 - (Y - 373 + k * 5) * 0.1 + noise(3, 3, 157) * 0.2,
        )
    far.over(old, Y > 423 + noise(17, 60, 158) * 6 + noise(5, 60, 159) * 2)
    far.save("sun_far")
    near = Layer("sun_near")
    front = near.copy()
    front.clear(Y < 512 + noise(9, 40, 156) * 4)
    front.clear((np.abs(X - 135) < 52) & (Y < 519 + noise(6, 40, 160) * 2))
    near.clear((Y < 434) & (X > 60) & (X < 210))
    great_temple(near)
    near.over(front)
    near.save()


def great_temple(layer):
    """The Templo Mayor: four sloping tiers of painted plaster, two stairs
    side by side with serpent heads at their feet, two shrines on top. Seen
    from the front the blue one of Tlaloc is on the left and the red one of
    Huitzilopochtli, lord of the sun, on the right."""
    cx = 135
    rows = (516, 489, 463, 439, 417)
    halves = (112, 94, 78, 64)
    worn = noise(7, 5, 161) * 0.08 + grain(162) * 0.05
    for k in range(4):
        base, top, half = rows[k], rows[k + 1], halves[k]
        tier = poly(
            (cx - half + 6, top), (cx + half - 6, top), (cx + half, base), (cx - half, base)
        )
        side = np.where(X < cx, 0.08, -0.12)
        stones = courses(8, 5, 163 + k) * 0.14
        layer.paint(tier, PLASTER, 0.56 + side + stones + worn - (Y - top) / 90, "4E3A2C")
        lip = box(cx - half + 4, top, cx + half - 3, top + 3)
        layer.paint(lip, PLASTER, 0.9 + side)
        layer.paint(
            box(cx - half + 5, top + 5, cx + half - 4, top + 7) & tier,
            ramp("7E2A20", "A83E2A", "C45A3A"),
            0.55 + side + worn,
        )
    top, base = rows[4], rows[0]
    for way, colors in (
        (-1, ramp("1E5A86", "2E82B4", "54AED4")),
        (1, ramp("8A2018", "B8382A", "DC5C40")),
    ):
        near, wide = 3, 30
        run = (Y - top) / (base - top)
        a, b = near + run * 2, wide + run * 14
        stair = (way * (X - cx) >= a) & (way * (X - cx) < b) & (Y >= top) & (Y < base)
        steps = np.where(np.floor(Y) % 3 == 0, 0.95, np.where(np.floor(Y) % 3 == 1, 0.6, 0.36))
        layer.paint(stair, PLASTER, steps + worn + (0 if way < 0 else -0.08))
        for edge in (a, b):
            rail = np.abs(way * (X - cx) - edge) < 2.4 + run
            layer.paint(rail & (Y >= top - 1) & (Y < base), colors, 0.62 + worn - run * 0.2)
        shrine(layer, cx + way * 25, top, way, colors)
        for edge in (5, 44):
            x = cx + way * edge
            head = [
                ".bbbbb..",
                "bbybbbb.",
                "bbkbbbbb",
                "bbbbwbwb",
                "rrrrrrr.",
                ".bbbwbwb",
                "..bbbbb.",
            ]
            if way < 0:
                head = [r[::-1] for r in head]
            stamp(
                layer,
                head,
                {"b": "3E8A6A", "y": "FFE27A", "k": "14241E", "w": "FFF6E0", "r": "C83A2C"},
                x - 4,
                base - 9,
            )
    # The fires before the shrines never went out.
    for x in (cx - 47, cx, cx + 47):
        bowl = poly((x - 4, top - 7), (x + 4, top - 7), (x + 2, top), (x - 2, top))
        layer.paint(bowl, PLASTER, 0.6 - (X - x) * 0.06, "4E3A2C")
        flame = poly((x - 3, top - 7), (x + 3, top - 7), (x + 1, top - 15), (x - 1, top - 13))
        layer.paint(flame, ramp("E8561E", "FF9A2E", "FFE27A"), (Y - top + 15) / 9)


def shrine(layer, cx, base, way, colors):
    wall = box(cx - 17, base - 24, cx + 18, base)
    layer.paint(wall, PLASTER, 0.8 + noise(4, 4, 171 + way) * 0.08 - (X - cx) * 0.006, "4E3A2C")
    door = box(cx - 5, base - 17, cx + 6, base)
    layer.paint(door, ramp("1A1210", "2E201A"), 0.4)
    layer.paint(
        (
            box(cx - 8, base - 20, cx - 5, base)
            | box(cx + 6, base - 20, cx + 9, base)
            | box(cx - 8, base - 20, cx + 9, base - 17)
        ),
        colors,
        0.6,
    )
    roof = poly(
        (cx - 18, base - 24), (cx + 18, base - 24), (cx + 13, base - 48), (cx - 13, base - 48)
    )
    layer.paint(roof, colors, 0.55 - (X - cx) * 0.012 + noise(5, 4, 173 + way) * 0.1, "2E1C18")
    if way < 0:
        # Stripes of rain for Tlaloc.
        layer.paint(
            roof & (np.floor(X - cx) % 6 < 2) & (Y > base - 45) & (Y < base - 27), PLASTER, 0.9
        )
    else:
        # Rows of skulls for the lord of war.
        for j in range(3):
            for x in range(int(cx) - 10 + j % 2 * 3, int(cx) + 11, 6):
                y = base - 43 + j * 6
                layer.paint(box(x, y, x + 3, y + 3) & roof, PLASTER, 0.95)
                layer.paint(
                    box(x, y + 1, x + 1, y + 2) | box(x + 2, y + 1, x + 3, y + 2), ramp("2E1C18"), 0
                )
    for x in range(int(cx) - 13, int(cx) + 12, 5):
        layer.paint(box(x, base - 52, x + 3, base - 47), PLASTER, 0.9 - (X - cx) * 0.006, "4E3A2C")


# --- What moves by itself.


def save_sheet(name, frames, columns):
    rows = [np.concatenate(frames[i : i + columns], 1) for i in range(0, len(frames), columns)]
    Image.fromarray(np.concatenate(rows, 0)).save(OUT + name + ".png")


def golden_eagle():
    """The eagle of the steppe is the golden eagle: brown all over with a
    tawny nape, not white on the head and tail."""
    sheet = np.asarray(Image.open(OUT + "eagle.png")).copy()
    c = sheet[..., :3].astype(int)
    solid = sheet[..., 3] > 0
    light = c.sum(-1) / 3
    pale = solid & (light > 130)
    blue = solid & (c[..., 2] > c[..., 0] + 4)
    sheet[blue, :3] = ramp("2E1D14")[0]
    high, wide = sheet.shape[0] // 2, sheet.shape[1] // 6
    for j in range(2):
        for i in range(6):
            part = np.s_[j * high : (j + 1) * high, i * wide : (i + 1) * wide]
            spots = np.where(pale[part] & ~blue[part])
            rows = np.where(solid[part].any(1))[0]
            tail = rows[-1] - 9
            colors = sheet[part]
            for y, x in zip(*spots):
                shade = (
                    "6A4628" if y >= tail else ("E0A850" if light[part][y, x] > 190 else "B87C38")
                )
                colors[y, x, :3] = ramp(shade)[0]
    Image.fromarray(sheet).save(OUT + "eagle.png")


def sun_stone():
    """The Sun Stone of the Mexica in the colours it had: the face of the sun
    with a flint knife for a tongue and claws that hold hearts, inside the
    sign Movement whose four squares are the suns before ours; a ring of the
    twenty day signs; a ring of fives; eight rays; and round it all the two
    fire serpents that meet at the bottom. Only the day signs turn."""
    size = 172
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    u, v = xx - 85.5, yy - 85.5
    r, angle = np.hypot(u, v), np.arctan2(u, -v)  # 0 is up, clockwise
    stone = {
        "k": "2E1A14",
        "o": "8E3A22",
        "r": "B8442A",
        "R": "D8643A",
        "y": "D89A34",
        "Y": "F4C858",
        "c": "EBD8AC",
        "C": "FFF2D0",
        "b": "2C7C94",
        "B": "4CA8B4",
        "g": "3E7E50",
    }
    rng = np.random.RandomState(181)
    speck = rng.uniform(-1, 1, (size, size))

    def blank():
        return np.zeros((size, size), "<U1")

    base = blank()

    def ring(a, b, letter, where=True):
        base[(r >= a) & (r < b) & where] = letter

    def turned(at):
        """Across and up from the rim point at angle at."""
        return u * np.cos(at) + v * np.sin(at), u * np.sin(at) - v * np.cos(at)

    ring(0, 85, "k")
    # The serpents: segments of flame, tails that meet at the top.
    segment = np.floor((np.abs(angle) - 0.22) / 0.235)
    part = ((np.abs(angle) - 0.22) / 0.235) % 1
    ring(71, 84, "r")
    ring(72.5, 82.5, "o", part > 0.14)
    ring(74, 81, "Y", (part > 0.28) & (part < 0.86))
    ring(76, 79, "r", (part > 0.44) & (part < 0.72))
    ring(82, 84, "y", np.floor(np.degrees(angle) / 4) % 2 == 0)
    ring(71, 84, "k", part < 0.1)
    # The date 13 Reed between the tails.
    base[(np.abs(u) < 8) & (v < -70) & (v > -84)] = "c"
    base[(np.abs(u) < 6.5) & (v < -72) & (v > -82)] = "b"
    base[(np.abs(u) < 1.5) & (v < -73) & (v > -81)] = "C"
    base[(np.abs(np.abs(u) - 4.5) < 1) & (np.floor(v) % 3 == 0) & (v < -72) & (v > -82)] = "Y"
    # Their heads face each other at the bottom, a face in each mouth.
    for way in (-1, 1):
        w = u * way
        head = (w > 1) & (w < 26) & (v > 64) & (r < 85) & (v > 64 + (w - 12) * 0.2)
        base[head] = "k"
        base[head & (w > 2) & (w < 25) & (v > 66) & (r < 83.5)] = "B"
        base[head & (w > 2) & (w < 10) & (v > 69) & (r < 83)] = "c"
        base[(np.abs(w - 6) < 1) & (np.abs(v - 74) < 1.1)] = "k"
        base[(np.abs(w - 16) < 2.1) & (np.abs(v - 71) < 2.1)] = "Y"
        base[(np.abs(w - 16) < 1) & (np.abs(v - 71) < 1)] = "k"
        base[(np.abs(v - 78) < 1.6) & (w > 11) & (w < 22) & (np.floor(w) % 3 != 0)] = "C"
    # Feathers and drops, then the ring of fives.
    ring(57, 70, "g")
    ring(58, 69, "y", np.floor(np.degrees(angle) / 4.5) % 2 == 0)
    ring(65, 70, "b")
    ring(66, 69, "C", np.floor(np.degrees(angle) / 3) % 2 == 0)
    for k in range(40):
        across, up = turned((k + 0.5) * np.pi / 20)
        tile = (np.abs(across) < 3.4) & (np.abs(up - 61) < 3.4)
        base[tile] = "B"
        for a, b in ((-2, -2), (2, -2), (0, 0), (-2, 2), (2, 2)):
            base[(np.abs(across - a) < 0.8) & (np.abs(up - 61 - b) < 0.8)] = "C"
    ring(56, 57.5, "k")
    # Eight rays: four great ones, four behind them on the slant.
    for k in (1, 3, 5, 7, 0, 2, 4, 6):
        across, up = turned(k * np.pi / 4)
        tip = 74 if k % 2 == 0 else 69
        half = (tip - up) * (0.42 if k % 2 == 0 else 0.36)
        ray = (up > 57) & (up < tip) & (np.abs(across) < half)
        base[ray] = "k"
        base[ray & (np.abs(across) < half - 1.3)] = "r" if k % 2 == 0 else "g"
        base[ray & (np.abs(across) < half - 3)] = "Y"
        base[ray & (np.abs(across) < half - 5)] = "o"
    # Inside: the sign Movement.
    ring(0, 40, "y")
    ring(38, 40, "k")
    ring(36, 38, "C")
    across, up = np.abs(u), np.abs(v)
    for way in (-1, 1):
        for high in (-1, 1):
            square = (np.abs(u - way * 19.5) < 10) & (np.abs(v - high * 16.5) < 10) & (r < 38)
            base[square] = "k"
            inner = (np.abs(u - way * 19.5) < 8.4) & (np.abs(v - high * 16.5) < 8.4) & (r < 37)
            base[inner] = "b" if high * way > 0 else "r"
    signs = {
        # 4 Wind, 4 Jaguar, 4 Rain, 4 Water: top left and right, then below.
        (-1, -1): ["..CCC..", ".CkCCC.", "CCCCYY.", ".rrYYYY", "..CC.Y.", ".CCC..."],
        (1, -1): ["Y....Y.", "YYYYYY.", "YkYYkY.", "YYkkYYY", ".YCCYY.", "..rr..."],
        (-1, 1): [".kkkkk.", "CCkCCkC", "CkCCkCC", ".YYYYY.", ".C.C.C.", ".C.C.C."],
        (1, 1): [".C.C.C.", "CBCBCBC", "BBBBBBB", "CCCCCCC", "BYBYBYB", ".YYYYY."],
    }
    for (way, high), rows in signs.items():
        left, top = int(85.5 + way * 19.5 - 3), int(85.5 + high * 16.5 - 3)
        for j, line in enumerate(rows):
            for i, letter in enumerate(line):
                if letter != ".":
                    base[top + j, left + i] = letter
        for k in range(4):
            x = left - 1 + k * 3
            y = top + (7 if high < 0 else -3)
            base[y : y + 2, x : x + 2] = "C"
    for way in (-1, 1):
        # A claw with a heart in it.
        claw = np.hypot((u - way * 29) / 7.5, v / 7) < 1
        base[claw] = "k"
        base[np.hypot((u - way * 29) / 6, v / 5.5) < 1] = "R"
        base[np.hypot((u - way * 30) / 2.6, v / 2.6) < 1] = "C"
        for k in (-3, 0, 3):
            base[(np.abs(v - k) < 0.8) & (np.abs(u - way * 24.5) < 1.6)] = "C"
    base[
        (np.abs(u) < 5 - (v + 37) * -0.0) & (v < -20) & (v > -36) & (np.abs(u) < (v + 37) * 0.6)
    ] = "r"
    base[(v < -22) & (v > -34) & (np.abs(u) < (v + 34) * 0.4)] = "Y"
    # The face.
    base[r < 16.5] = "k"
    base[r < 15.2] = "Y"
    base[r < 13.6] = "k"
    face = np.hypot(u / 11.5, v / 13) < 1
    base[face] = "R"
    base[face & (v < -7)] = "B"
    base[face & (np.abs(v + 7) < 1)] = "Y"
    for way in (-1, 1):
        base[np.hypot((u - way * 5) / 3.2, (v + 2) / 2.4) < 1] = "C"
        base[(np.abs(u - way * 4.6) < 1.1) & (np.abs(v + 2) < 1.1)] = "k"
        base[np.hypot((u - way * 14) / 2.6, (v - 2) / 3.6) < 1] = "B"
        base[np.hypot((u - way * 14) / 1.2, (v - 2) / 1.8) < 1] = "C"
    base[(np.abs(u) < 1.7) & (v > -3) & (v < 4)] = "o"
    base[(np.abs(u) < 3) & (v > 2) & (v < 4)] = "y"
    base[(np.abs(u) < 6) & (v > 5) & (v < 8.6)] = "k"
    base[(np.abs(u) < 5) & (v > 5.4) & (v < 7) & (np.floor(u) % 2 == 0)] = "C"
    base[(v > 6.6) & (v < 15) & (np.abs(u) < 2.8 - (v - 7) * 0.2)] = "C"
    base[(v > 9) & (v < 11) & (np.abs(u) < 1)] = "r"

    # The twenty days, from Crocodile to Flower, against the clock.
    days = [
        ["gg...", "gkggg", "ggggg", "CwCwC", "ggggg"],
        ["..CCC", ".CkCC", "CCCC.", "rrC..", ".CC.."],
        ["..Y..", ".YYY.", "YYYYY", ".CkC.", ".CkC."],
        [".ggg.", "g...g", "gkgg.", "..g..", "ggg.."],
        ["..g..", ".gYg.", "..g..", ".gYg.", "..g.."],
        [".CCC.", "CkCkC", "CCCCC", ".CkC.", ".kCk."],
        ["R...R", ".RRR.", "RkRR.", "RRRR.", ".R.R."],
        ["C.C..", "CCC..", "CkCC.", ".CCCC", ".C..C"],
        ["CCCCC", "BBBBB", "YBYBY", "BBBBB", "CCCCC"],
        ["yy...", "ykyy.", ".yyyy", ".yyyy", ".y..y"],
        [".oo.o", "okoo.", ".ooo.", "o.oo.", ".oooo"],
        ["g.g.g", "ggggg", ".ggg.", "..C..", ".CCC."],
        ["C.C.C", "gCgCg", ".ggg.", "..g..", ".YYY."],
        ["Y...Y", "YYYYY", "YkYkY", "YYkYY", ".YCY."],
        [".CCC.", "CkyCC", "CyyCC", ".CCCC", "..CC."],
        [".RRR.", "RkRRR", ".CRRR", "..RRR", ".C.C."],
        ["B...B", ".BYB.", ".YCY.", ".BYB.", "B...B"],
        ["..C..", ".CRC.", ".CRC.", ".CRC.", "..C.."],
        [".kkk.", "BBBBB", "C.C.C", "BBBBB", ".C.C."],
        ["R.R.R", ".RYR.", "RYCYR", ".RYR.", "..g.."],
    ]
    frames = []
    for turn in range(24):
        letters = base.copy()
        wheel = (r >= 41) & (r < 56)
        letters[wheel] = "o"
        shift = -turn * 2 * np.pi / 24 / 1.0
        for k, rows in enumerate(days):
            at = -k * 2 * np.pi / 20 + shift
            across = u * np.cos(at) + v * np.sin(at)
            rise = u * np.sin(at) - v * np.cos(at)
            cell = wheel & (np.abs(across) < 7) & (rise > 40)
            letters[cell & (np.abs(across) < 6.4) & (r > 42) & (r < 55)] = "k"
            letters[cell & (np.abs(across) < 5.6) & (r > 43) & (r < 54)] = "c" if k % 2 else "y"
            for j, line in enumerate(rows):
                for i, letter in enumerate(line):
                    if letter == ".":
                        continue
                    dot = (np.abs(across - (i - 2) * 1.9) < 0.96) & (
                        np.abs(rise - 48.5 + (j - 2) * 1.9) < 0.96
                    )
                    letters[dot & cell] = "C" if letter == "w" else letter
                    if letter in "CcYy":  # pale signs need a dark ground
                        letters[dot & cell] = {"C": "o", "c": "o", "Y": "r", "y": "r"}[letter]
        letters[(r >= 40.4) & (r < 41.6)] = "k"
        letters[(r >= 55.2) & (r < 56.4)] = "k"
        picture = np.zeros((size, size, 4), np.uint8)
        for letter, color in stone.items():
            picture[letters == letter, :3] = ramp(color)[0]
        disc = r < 85
        picture[disc, 3] = 255
        # Worn stone: a little light from above on the left, chips.
        light = 1.0 - (u + v) / 85 * 0.1 + (speck > 0.86) * 0.08 - (speck < -0.86) * 0.12
        light = np.round(light * 16) / 16
        lit = picture[..., :3] * light[..., None]
        lit = lit * 0.86 + np.array([176, 134, 92]) * 0.14
        picture[..., :3] = np.clip(lit, 0, 255) * disc[..., None]
        picture[disc & (r > 83.6), :3] = ramp("3A2418")[0]
        frames.append(picture)
    save_sheet("wheel", frames, 6)


def ferry():
    """Charon as Attic vases show him: bearded, in a workman's cap and short
    tunic, a pole in his hands; a pale shade sits in the bow."""
    boat = Layer()
    wood = ramp("16100E", "2C1E18", "48342A", "6A5040", "8E7058")
    hull = poly((6, 34), (14, 40), (52, 40), (62, 32), (58, 45), (12, 45))
    boat.paint(hull, wood, 0.75 - (Y - 38) * 0.08 - (np.floor(Y) % 3 == 0) * 0.2, "0C0808")
    boat.paint(stroke([(4, 28), (8, 36)], 3) | stroke([(60, 34), (66, 24)], 3), wood, 0.6)
    boat.paint(stroke([(24, 4), (8, 50)], 1), ramp("8E7058"), 0)
    man = [
        "....rrr....",
        "...rrrrr...",
        "...sssk....",
        "...sssss...",
        "...bbbb....",
        "..rrbbrr...",
        ".rrrrrrrs..",
        "srrrrrrrss.",
        "ssrrrrr..ss",
        ".s.rrrr....",
        "..srrrrr...",
        "...rrrrr...",
        "...rrrrrr..",
        "...ss.ss...",
        "...ss.ss...",
        "...ss.ss...",
        "..sss.sss..",
    ]
    stamp(boat, man[::1], {"r": "7E3A2E", "s": "B88A64", "k": "140C0A", "b": "3A3432"}, 14, 21)
    shade = [
        "..www.",
        ".wwwww",
        ".wkwkw",
        ".wwwww",
        "..www.",
        ".wwww.",
        "wwwwww",
        "wwwwww",
        "wwwwwww",
        "wwwwwwww",
    ]
    stamp(boat, shade, {"w": "9CD8D4", "k": "1E4450"}, 42, 29)
    boat.paint(hull & (Y > 38), wood, 0.7 - (Y - 38) * 0.08, "0C0808")
    boat.paint(box(3, 20, 6, 26), GOLD, 0.8)
    boat.paint(box(3, 19, 6, 20) | box(3, 26, 6, 27), wood, 0.4)
    Image.fromarray(boat.pixels[0:52, 0:70]).save(OUT + "ferry.png")


def moving_things():
    golden_eagle()
    sun_stone()
    ferry()


WORLDS = [olympus, asgard, atlantis, underworld, sands, tengri, spirits, sun, moving_things]


def main():
    for world in WORLDS:
        world()


if __name__ == "__main__":
    main()
