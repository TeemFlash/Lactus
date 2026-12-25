"""Turns the owner's painted sheet of the eight worlds of myth into the pixel
art of assets/worlds/myth/.

The sheet is 1024 x 1024: four panels across and two down, each a phone
screen of 256 x 512 with islands, a ball, a score and a pause button drawn
over it. For every panel this
  1. takes away what the game draws itself and rebuilds what it hid, from
     mirrored, moved or smoothed pieces of the same panel;
  2. cuts the scene into layers that scroll at their own speeds;
  3. brings each layer onto the art grid of the game, 270 pixels across,
     with a small palette and a dark rim;
  4. cuts out what moves (the whale, the winged horse, the eagle, flames,
     lanterns, the calendar wheel) and bends it into frames.

    pip install numpy pillow opencv-python-headless
    python3 tool/pixel_myths.py <sheet.jpg>

The sheet itself is not in the repository.
"""

import os
import sys

import cv2
import numpy as np
from PIL import Image

# --- The panels, and how to repair them.
W = "olympus asgard atlantis underworld sands tengri spirits sun".split()
src = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.float32)
P = {
    n: src[i // 4 * 512 : i // 4 * 512 + 512, i % 4 * 256 : i % 4 * 256 + 256].copy()
    for i, n in enumerate(W)
}
Y, X = np.mgrid[0:512, 0:256].astype(np.float32)


def poly(*pts):
    m = np.zeros((512, 256), np.uint8)
    cv2.fillPoly(m, [np.array(pts, np.int32)], 1)
    return m > 0


def box(l, t, r, b):
    return (X >= l) & (X < r) & (Y >= t) & (Y < b)


def ell(cx, cy, rx, ry):
    return ((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2 <= 1


def isl(l, r, top, bot, up=16):  # hull of one island with its props
    return poly(
        (l - 3, top - up),
        (r + 3, top - up),
        (r + 4, top + 14),
        (r - 14, (top + bot) // 2 + 8),
        ((l + r) // 2 + 14, bot + 5),
        ((l + r) // 2 - 14, bot + 5),
        (l + 14, (top + bot) // 2 + 8),
        (l - 4, top + 14),
    )


def grow(m, k=2):
    return cv2.dilate(m.astype(np.uint8), np.ones((2 * k + 1, 2 * k + 1))) > 0


def fill(a, m):
    """Pull-push: smooth colours from around into the hole."""
    lv = [(a * (~m)[..., None], (~m).astype(np.float32))]
    while min(lv[-1][0].shape[:2]) > 1:
        c, w = lv[-1]
        h, wd = c.shape[0] // 2 + c.shape[0] % 2, c.shape[1] // 2 + c.shape[1] % 2
        cp = np.pad(c, ((0, c.shape[0] % 2), (0, c.shape[1] % 2), (0, 0)))
        wp = np.pad(w, ((0, w.shape[0] % 2), (0, w.shape[1] % 2)))
        s = lambda z: z[0::2, 0::2] + z[1::2, 0::2] + z[0::2, 1::2] + z[1::2, 1::2]
        lv.append((s(cp), s(wp)))
        c2, w2 = lv[-1]
        k = np.maximum(w2, 1)
        lv[-1] = (c2 / k[..., None], np.minimum(w2, 1))
    # each level stores premultiplied colour
    up = lv[-1][0] / np.maximum(lv[-1][1], 1e-6)[..., None]
    for c, w in reversed(lv[:-1]):
        u = cv2.resize(
            up.reshape(up.shape[0], up.shape[1], 3),
            (c.shape[1], c.shape[0]),
            interpolation=cv2.INTER_LINEAR,
        )
        up = c + u * (1 - w)[..., None]
    out = a.copy()
    out[m] = up[m]
    # soften the inside
    b = cv2.GaussianBlur(out, (0, 0), 5)
    d = np.clip(cv2.distanceTransform(m.astype(np.uint8), cv2.DIST_L2, 3) / 8, 0, 1)[
        ..., None
    ]
    return out * (1 - d) + b * d


def paste(a, b, m, soft=1.5):
    k = (
        cv2.GaussianBlur(m.astype(np.float32), (0, 0), soft)[..., None]
        if soft
        else m[..., None]
    )
    return a * (1 - k) + b * k


def mirror(a, axis):  # about x=axis
    xs = np.clip(2 * axis - X, 0, 255)
    return cv2.remap(a, xs.astype(np.float32), Y, cv2.INTER_LINEAR)


def shift(a, dx, dy):  # content moves by dx,dy
    return cv2.remap(
        a, np.clip(X - dx, 0, 255), np.clip(Y - dy, 0, 511), cv2.INTER_LINEAR
    )


SIX = box(96, 30, 158, 96)
PAUSE = box(12, 30, 50, 72)


def grad(a, ok, deg=5, ymax=511, wide=1):
    """The bare sky: a smooth gradient fitted to the pixels of ok."""
    m = ok
    y = Y[m] / 512 - 0.5
    x = X[m] / 256 - 0.5

    def basis(x, y):
        return np.stack(
            [y**i for i in range(deg + 1)] + [x * wide, x * y * wide, x * x * wide], -1
        )

    A = basis(x, y)[::7]
    out = np.zeros_like(a)
    B = basis(X.ravel() / 256 - 0.5, np.minimum(Y.ravel(), ymax) / 512 - 0.5)
    for c in range(3):
        v = a[..., c][m][::7]
        w = np.ones(len(v), np.float32)
        for _ in range(8):
            k, *_ = np.linalg.lstsq(A * w[:, None], v * w, rcond=None)
            w = 1 / np.maximum(np.abs(v - A @ k), 3) ** 0.5
        out[..., c] = (B @ k).reshape(512, 256)
    return np.clip(out, 0, 255)


def clear(a, g, m, k=6, soft=3):
    return paste(a, g, grow(m, k), soft)


def move(z, M):
    return cv2.warpAffine(
        z,
        np.array(M, np.float32),
        (256, 512),
        flags=cv2.INTER_LINEAR,
        borderMode=cv2.BORDER_CONSTANT,
        borderValue=0,
    )


def stamp(d, s, ref, l, t, r, b, dx, dy, flip=False, k=9, scale=1.0, no=None):
    """Copies the cloud in a box of s, where it is lighter than the bare sky."""
    lum = np.clip((s.mean(-1) - ref.mean(-1) - 8) / k, 0, 1) * box(l, t, r, b)
    if no is not None:
        lum = lum * ~grow(no, 2)
    q = cv2.morphologyEx(
        (lum > 0.45).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)
    )
    n, lb, st, _ = cv2.connectedComponentsWithStats(q)
    if n > 1:
        lum = lum * grow(lb == 1 + st[1:, 4].argmax(), 2)
    lum = cv2.GaussianBlur(lum.astype(np.float32), (0, 0), 0.7)
    f = -scale if flip else scale
    M = [
        [f, 0, (l + dx) - (f * l if not flip else f * r)],
        [0, scale, (t + dy) - scale * t],
    ]
    s2 = move(s * lum[..., None], M)
    l2 = move(lum, M)[..., None]
    return d * (1 - l2) + s2


def radial(d, a, g, cx, cy, rmax, a0, a1, sy=1.0, halo=(0, 1)):
    """A disc of light with its glow, from the part of it between two angles."""
    ang = np.degrees(np.arctan2(Y - cy, X - cx))
    r = np.hypot(X - cx, (Y - cy) / sy)
    w = (ang > a0) & (ang < a1)
    prof = np.array(
        [
            (
                (a - g)[w & (np.abs(r - i) < 1)].mean(0)
                if i > 1
                else (a - g)[np.hypot(X - cx, Y - cy) < 4].mean(0)
            )
            for i in range(rmax + 1)
        ]
    )
    prof = prof - prof[-1] * np.linspace(0, 1, rmax + 1)[:, None]
    prof = (
        np.where(np.arange(rmax + 1)[:, None] > halo[0], prof * halo[1], prof)
        if halo[0]
        else prof
    )
    add = np.stack(
        [np.interp(r, range(rmax + 1), prof[:, c], right=0) for c in range(3)], -1
    )
    return np.clip(d + add, 0, 255)


def stars(d, n, seed, ymax, lo=150):
    q = np.random.RandomState(seed)
    d = d.copy()
    for _ in range(n):
        y = int(q.rand() ** 1.5 * ymax)
        x = int(q.rand() * 256)
        b = q.choice([lo, 200, 250], p=[0.6, 0.28, 0.12])
        d[y, x] = np.maximum(d[y, x], [b * 0.92, b * 0.95, b])
        if b == 250 and 0 < x < 255 and 0 < y:
            for u, v in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                d[y + v, x + u] = np.maximum(d[y + v, x + u], [130, 140, 175])
    return d


# --- Olympus, Asgard and Atlantis without their islands.
S = {}
a = P["olympus"]
hs = (
    isl(10, 80, 34, 76, 14)
    | SIX
    | isl(110, 186, 117, 157, 20)
    | isl(4, 73, 217, 256, 16)
    | isl(3, 70, 389, 427, 26)
)
g = grad(a, ~(grow(hs, 4) | (Y > 345) | ell(204, 102, 50, 50)), 5, 318, 0)
s = radial(g, a, g, 204, 102, 46, -50, 50)
s = stamp(s, a, g, 128, 212, 256, 284, -128, -30, True, no=hs)
s = stamp(s, a, g, 144, 134, 250, 178, -146, -104, False, 30, no=hs)
s = stamp(s, a, g, 144, 134, 250, 178, -66, -44, True, 30, no=hs)
s = stamp(s, a, g, 128, 212, 256, 284, 0, 0, no=hs)
s = stamp(s, a, g, 144, 134, 250, 178, 2, 6, False, 30, no=hs)
s = stamp(s, a, g, 0, 284, 88, 344, 0, 0, no=hs)
s = stamp(s, a, g, 214, 290, 256, 322, 0, 0, no=hs)
c = paste(
    a,
    s,
    (Y < 438)
    & ~poly(
        (40, 512),
        (40, 448),
        (56, 410),
        (80, 408),
        (98, 376),
        (100, 350),
        (112, 348),
        (106, 300),
        (155, 292),
        (204, 300),
        (202, 372),
        (210, 374),
        (208, 350),
        (240, 346),
        (238, 410),
        (252, 450),
        (256, 512),
    ),
    2,
)
bot = isl(136, 206, 489, 520, 20)
c = paste(c, shift(mirror(c, 64), 75, 0), bot)
P["olympus"] = c
S["olympus"] = s
# asgard
a = P["asgard"]
hall = mirror(a, 206)
hs = (
    isl(10, 78, 33, 76, 18)
    | PAUSE
    | SIX
    | box(12, 66, 88, 100)
    | isl(110, 186, 117, 157, 22)
    | box(106, 118, 126, 166)
    | box(104, 294, 166, 354)
    | isl(136, 206, 489, 520, 24)
    | box(36, 142, 70, 162)
    | box(76, 418, 126, 450)
    | isl(3, 72, 390, 428, 26)
)
land = poly(
    (0, 186),
    (20, 176),
    (64, 164),
    (110, 176),
    (150, 200),
    (190, 256),
    (256, 256),
    (256, 512),
    (0, 512),
)
rb = poly((90, 190), (150, 130), (256, 86), (256, 126), (190, 140), (130, 190))
g = grad(
    a,
    ~(hs | land | rb) | (box(84, 300, 160, 410) & ~hs) | (box(216, 396, 256, 412)),
    4,
    430,
)
s = a.copy()
s = clear(s, g, hs | land & (Y < 404) | rb | (Y < 100), 3)
s = paste(s, g, Y > 400, 8)
s = stars(s, 150, 4, 235)
for l, t, r, b, dx, dy, f in [
    (80, 320, 160, 346, 0, 0, False),
    (80, 346, 160, 378, 0, 0, False),
    (124, 402, 186, 424, 0, 0, False),
    (86, 344, 160, 378, 96, 60, True),
    (84, 320, 160, 346, -84, 30, False),
    (212, 236, 256, 262, 0, 0, False),
]:
    s = stamp(
        s, a, g, l, t, r, b, dx, dy, f, 14, no=hs | (land & (X > 158) & (Y < 404))
    )
p = np.array([(256, 92), (188, 109), (107, 180)], float)
A = np.c_[2 * p, np.ones(3)]
cx, cy, c0 = np.linalg.solve(A, (p**2).sum(1))
R = (c0 + cx * cx + cy * cy) ** 0.5
d = R - np.hypot(X - cx, Y - cy)
prof = (a - g)[88:128, 244:254].mean(1)
dcol = [R - np.hypot(249 - cx, y - cy) for y in range(88, 128)]
rc = np.stack([np.interp(d, dcol, prof[:, k], left=0, right=0) for k in range(3)], -1)
s = np.clip(
    s
    + rc
    * ((d > -3) & (d < 36) & (Y < 230))[..., None]
    * np.clip((X - 104) / 70, 0, 1)[..., None],
    0,
    255,
)
S["asgard"] = s
c = a.copy()
c = paste(c, hall, box(162, 262, 187, 356), 0.6)
c = paste(c, fill(a, isl(136, 206, 489, 520, 30)), isl(136, 206, 489, 520, 24), 3)
c = paste(c, shift(a, -72, 14), isl(4, 72, 219, 254, 20), 2)
c = paste(c, mirror(a, 171 - 0), box(300, 0, 301, 1), 0)
c = paste(c, s, box(0, 352, 46, 430) | box(76, 352, 92, 432), 1)
mt = fill(c, box(0, 352, 44, 430))
c = paste(
    c,
    shift(a, -196, 14),
    poly((0, 428), (16, 420), (30, 424), (43, 436), (43, 440), (0, 440)),
    2,
)
c = paste(c, s, box(88, 414, 130, 446), 2)
T = poly((43, 358), (76, 358), (78, 395), (79, 426), (42, 426), (44, 395))
c = paste(c, shift(a, 1, 64), T & (Y > 404), 1)
c = paste(c, shift(a, 0, 48), T & (Y <= 406), 1.5)
P["asgard"] = c
# atlantis
a = P["atlantis"]
hs = (
    isl(10, 80, 54, 96, 16)
    | PAUSE
    | SIX
    | box(20, 88, 72, 112)
    | isl(110, 186, 132, 175, 18)
    | box(114, 160, 190, 190)
    | poly((178, 126), (234, 126), (234, 166), (178, 172))
    | poly(
        (152, 226),
        (200, 194),
        (236, 170),
        (256, 172),
        (256, 200),
        (234, 214),
        (234, 242),
        (200, 248),
        (152, 232),
    )
    | box(0, 192, 42, 232)
    | isl(3, 73, 229, 268, 30)
    | box(6, 250, 72, 296)
    | box(114, 260, 174, 290)
    | isl(118, 186, 319, 356, 34)
    | box(118, 350, 186, 378)
    | box(154, 374, 214, 410)
    | box(0, 356, 42, 392)
    | isl(3, 70, 390, 428, 30)
    | box(0, 410, 46, 440)
    | box(196, 268, 250, 308)
    | box(0, 300, 56, 350)
)
g = grad(a, ~(grow(hs, 4) | (Y > 345) | (Y < 34)), 4, 360, 0.4)
s = paste(a, mirror(a, 139), box(138, 0, 200, 30), 3)
s = clear(s, g, hs & (Y > 30), 2, 6)
s = paste(s, g, Y > 340, 10)
S["atlantis"] = s
low = fill(a, grow(hs, 3))
c = paste(s, low, (Y >= 346), 6)
c = paste(
    c, mirror(a, 87), poly((56, 400), (74, 384), (86, 378), (86, 432), (44, 432)), 0.7
)
c = paste(c, shift(a, 136, 2), isl(136, 206, 484, 520, 3), 1.5)
P["atlantis"] = c
G = {"atlantis": g}


# --- The Underworld, the Sands and the Steppe.
a = P["underworld"]
fl = (
    box(100, 224, 120, 250)
    | box(138, 244, 168, 284)
    | box(54, 284, 74, 320)
    | box(78, 316, 96, 346)
    | box(184, 330, 206, 364)
    | box(170, 310, 186, 340)
    | box(224, 364, 238, 388)
)
hs = (
    isl(12, 78, 35, 72, 18)
    | PAUSE
    | SIX
    | box(94, 28, 160, 94)
    | isl(110, 184, 118, 158, 24)
    | isl(6, 72, 219, 256, 28)
    | isl(118, 186, 313, 352, 30)
    | isl(4, 70, 391, 428, 30)
    | isl(136, 206, 489, 520, 20)
    | fl
)
hs = grow(hs, 2)
sky = fill(a, hs)
rs = np.random.RandomState(3).normal(0, 1, (512, 256)).astype(np.float32)
tx = cv2.GaussianBlur(rs, (0, 0), sigmaX=1.6, sigmaY=5) * 26
sky = paste(
    sky,
    sky
    + tx[..., None]
    * np.array([0.6, 0.9, 1.0], np.float32)
    * (sky.mean(-1, keepdims=True) / 40).clip(0.3, 1),
    hs & (Y < 460),
    3,
)
sky = paste(sky, mirror(a, 128), box(0, 24, 94, 90), 3)
sky = paste(sky, shift(a, -66, 0), box(92, 0, 130, 72), 4)
sky = paste(sky, mirror(shift(a, -66, 0), 128), box(128, 0, 164, 72), 4)
k = 1.32
M = np.array([[k, 0, 129 - 102 * k], [0, k, 352 - 378 * k]], np.float32)
c = paste(
    sky, cv2.warpAffine(a, M, (256, 512)), poly((114, 353), (129, 311), (144, 353)), 0.6
)
c = paste(c, mirror(a, 129), box(129, 352, 146, 374), 0.6)
c = paste(c, mirror(a, 128), isl(136, 206, 489, 520, 24) & (X < 206), 3)
s = paste(
    sky,
    fill(
        sky,
        poly(
            (60, 460),
            (60, 370),
            (100, 330),
            (129, 300),
            (160, 330),
            (200, 370),
            (200, 460),
        ),
    ),
    poly(
        (60, 460), (60, 376), (100, 336), (129, 304), (160, 336), (200, 376), (200, 460)
    ),
    4,
)
s = paste(s, np.array([34, 62, 72], np.float32) + 0 * s, Y > 450, 8)
wn = box(66, 350, 196, 446) & (a[..., 0] > a[..., 2] + 12) & (a.mean(-1) > 60) & ~hs
wn = cv2.dilate(wn.astype(np.uint8), np.ones((3, 1), np.uint8))
n_, _, st_, ce_ = cv2.connectedComponentsWithStats(wn)
for i in range(1, n_):
    if st_[i, 4] >= 6 and st_[i, 2] < 7:
        x_, y_ = ce_[i].round().astype(int)
        c[y_ - 4 : y_ + 4, x_ - 2 : x_ + 3] = (18, 24, 34)
        c[y_ - 3 : y_ + 3, x_ - 1 : x_ + 2] = (226, 140, 62)

P["underworld"] = c
S["underworld"] = s
# sands
a = P["sands"]
hs = (
    isl(134, 201, 18, 50, 20)
    | PAUSE
    | SIX
    | isl(10, 88, 88, 126, 24)
    | box(60, 86, 120, 126)
    | isl(110, 186, 159, 196, 18)
    | isl(5, 73, 245, 281, 18)
    | isl(118, 186, 326, 362, 18)
)
sun = ell(133, 236, 74, 76)
g = grad(a, ~(grow(hs, 4) | ell(133, 236, 80, 82) | (Y > 345)), 4, 350, 0.3)
s = clear(a, g, hs, 3)
s = paste(s, g, Y > 335, 8)
inn = paste(a, mirror(a, 133), isl(5, 73, 245, 281, 24), 1)
inn = paste(inn, shift(cv2.flip(a, 0), 0, 236 * 2 - 511), Y < 206, 5)
s = paste(s, inn, sun, 1.2)
S["sands"] = s
rn = np.random.RandomState(5)
bricks = np.zeros((512, 256), np.float32)
for y in range(512):
    r = y // 4
    for x in range(256):
        u = (x + (r % 2) * 4) // 8
        bricks[y, x] = (
            ((r * 7919 + u * 104729) % 17 - 8) * 1.3
            - (12 if y % 4 == 0 else 0)
            - (7 if (x + (r % 2) * 4) % 8 == 0 else 0)
        )
face = fill(
    a, isl(5, 72, 404, 430, 40) | (Y > 470) | poly((0, 0), (0, 412), (62, 343), (62, 0))
)
c = paste(a, s, poly((0, 340), (62, 340), (0, 408)), 0.7)
hole = poly((62, 350), (66, 436), (0, 436), (0, 412)) & (isl(3, 72, 403, 432, 36))
c = paste(
    c, np.clip(face + bricks[..., None] * np.array([1, 0.8, 0.6]), 0, 255), hole, 1
)
rip = np.sin(Y * 1.1 + np.sin(X * 0.11) * 3) * 7
sand = fill(
    a, isl(136, 206, 482, 520, 8) | poly((100, 500), (100, 470), (140, 470), (140, 512))
) + rip[..., None] * np.array([1, 0.8, 0.55])
c = paste(c, np.clip(sand + 8, 0, 255), isl(136, 206, 484, 520, 3), 1.5)
P["sands"] = c
# tengri
a = P["tengri"]
hs = (
    PAUSE
    | SIX
    | isl(110, 186, 118, 157, 18)
    | box(108, 120, 122, 146)
    | box(136, 150, 166, 178)
    | poly((158, 166), (176, 120), (200, 120), (228, 136), (228, 190), (166, 192))
    | isl(5, 74, 220, 256, 24)
    | box(16, 250, 52, 280)
    | box(166, 216, 236, 268)
    | isl(118, 190, 314, 350, 20)
    | isl(4, 70, 391, 428, 28)
)
g = grad(a, ~(grow(hs, 4) | ell(61, 103, 54, 54) | (Y > 300)), 4, 300, 0)
s = radial(g, a, g, 61, 103, 54, 20, 160)
s = stamp(s, a, g, 180, 30, 256, 80, 0, 0, no=hs)
s = stamp(s, a, g, 180, 30, 256, 80, -180, 222, True, no=hs)
s = stamp(s, a, g, 48, 158, 124, 192, 0, 0, no=hs)
s = stamp(s, a, g, 48, 158, 124, 192, 120, -28, True, no=hs)
s = stamp(s, a, g, 206, 244, 256, 282, 0, 0, no=hs)
s = stamp(s, a, g, 0, 316, 44, 342, 0, 0, no=hs)
s = stamp(s, a, g, 78, 316, 118, 342, 0, 0, no=hs)
S["tengri"] = s
c = a.copy()
c = paste(c, s, (Y < 396) & ~poly((184, 512), (184, 300), (256, 300), (256, 512)), 1)
c = paste(
    c, shift(a, -78, 4), poly((0, 414), (24, 396), (66, 412), (70, 440), (0, 440)), 2
)
lv = shift(a, -32, 4)
c = paste(c, s, poly((184, 298), (230, 298), (226, 316), (184, 330)), 1)
c = paste(
    c,
    lv,
    poly((178, 350), (184, 320), (200, 312), (216, 316), (216, 334), (206, 352))
    & (lv[..., 1] - lv[..., 2] > 8),
    0.7,
)
crown = mirror(c, 185)
al = mirror(a, 185)
kr = ((al[..., 1] - al[..., 2] > 6) | (al.mean(-1) < 125)) & box(113, 310, 186, 392)
c = paste(
    c,
    crown,
    (kr | ((crown[..., 1] - crown[..., 2] > 6) & box(140, 310, 186, 360))),
    0.5,
)
egg = ell(184.5, 357.5, 16.5, 24)
c = paste(c, shift(a, 30, 20) * 0.8, ell(184.5, 346, 15, 18), 1.5)
eg = shift(cv2.flip(a, 0), 0, 358 * 2 - 511)
c = paste(c, a, egg, 0.5)
c = paste(
    c, eg * 0.55 + np.array([255, 218, 110], np.float32) * 0.45, egg & (Y < 346), 1
)
gr = shift(a, 72, 0)
c = paste(c, fill(a, isl(136, 206, 491, 520, 20)), box(134, 472, 166, 494), 2)
zz = isl(136, 206, 491, 520, 20) | box(134, 472, 166, 494) | box(136, 488, 210, 512)
c = paste(
    c,
    mirror(a, 207),
    zz & (X > 157) & ~poly((170, 492), (170, 470), (212, 470), (212, 493)),
    2,
)
c = paste(c, shift(a, 22, 0), zz & (X <= 158), 2)
P["tengri"] = c


# --- The Spirit Realm and the Fifth Sun.
a = P["spirits"]
lan = (
    box(156, 38, 178, 64)
    | box(216, 114, 236, 140)
    | box(98, 190, 118, 216)
    | box(48, 268, 66, 294)
    | box(130, 350, 144, 366)
    | box(0, 426, 14, 446)
    | box(22, 426, 32, 440)
)
hs = (
    isl(12, 80, 34, 72, 0)
    | PAUSE
    | SIX
    | box(28, 66, 72, 90)
    | isl(5, 73, 219, 256, 20)
    | box(12, 250, 50, 282)
    | isl(118, 186, 314, 352, 24)
    | isl(3, 70, 391, 427, 18)
    | isl(136, 206, 490, 520, 22)
    | lan
    | box(0, 0, 108, 56)
    | box(172, 0, 256, 70)
)
g = grad(
    a,
    ~(grow(hs, 4) | ell(164, 154, 92, 98) | (Y > 276)) | (box(220, 280, 256, 360)),
    4,
    375,
)
s = stars(g, 110, 9, 300)
s = radial(s, a, g, 164, 154.5, 86, 20, 150, 69.5 / 62.5, (63, 0.45))
cl = paste(
    a,
    fill(a, grow(lan, 3) | ~ell(164, 154.5, 60, 67)),
    grow(lan, 3) | ~ell(164, 154.5, 60, 67),
    1,
)
low = cv2.morphologyEx(
    np.clip(cl, 0, 255).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)
).astype(np.float32)
low = cv2.GaussianBlur(low, (0, 0), 1)
cl = paste(cl, low, box(108, 150, 190, 190), 2)
rot = cv2.remap(
    cl,
    (328 - X).astype(np.float32),
    np.clip(309 - Y, 0, 511).astype(np.float32),
    cv2.INTER_LINEAR,
)
inn = paste(cl, rot, Y < 156, 3)
hl = box(122, 142, 192, 168)
inn = paste(inn, fill(inn, hl), hl, 4)
inn = paste(inn, mirror(shift(a, -34, 8), 160), ell(158, 155, 17, 13), 5)
s = paste(s, inn, ell(164, 154.5, 62, 69), 0.8)
S["spirits"] = s
A = paste(a, fill(a, grow(lan, 4)), grow(lan, 3), 1)
a = np.where((Y > 416)[..., None], A, a)
R = mirror(A, 76)
c = paste(
    A,
    s,
    (Y < 405)
    & ~poly(
        (0, 405),
        (0, 366),
        (62, 276),
        (90, 276),
        (150, 362),
        (186, 384),
        (190, 330),
        (206, 276),
        (218, 276),
        (240, 330),
        (242, 384),
        (256, 386),
        (256, 405),
    ),
    2,
)
c = paste(c, R, poly((0, 366), (26, 340), (62, 350), (74, 402), (0, 402)), 2)
c = paste(c, R, poly((112, 300), (122, 300), (152, 352), (150, 364), (128, 352)), 1.5)
hill = fill(
    a, isl(3, 72, 391, 427, 20) | (poly((36, 400), (160, 400), (160, 430), (36, 430)))
)
c = paste(c, hill, poly((0, 400), (76, 400), (76, 414), (40, 430), (0, 432)), 3)
c = paste(c, mirror(a, 128), box(0, 404, 34, 436), 4)
c = paste(c, mirror(a, 96), poly((36, 400), (76, 411), (76, 428), (38, 428)), 0.8)
w = fill(a, grow(isl(136, 206, 490, 520, 22), 2))
c = paste(c, mirror(a, 207), isl(134, 208, 486, 520, 24) & (X > 156), 3)
c = paste(c, shift(a, -74, 0), isl(134, 208, 486, 520, 24) & (X <= 158) & (X > 133), 3)

P["spirits"] = c
# sun
a = P["sun"]
R = mirror(a, 127.5)
hs = (
    isl(12, 80, 35, 73, 20)
    | PAUSE
    | SIX
    | box(16, 66, 72, 92)
    | isl(8, 74, 219, 256, 20)
    | box(8, 250, 60, 276)
    | isl(180, 250, 118, 155, 20)
    | box(200, 150, 232, 172)
    | isl(182, 250, 313, 352, 20)
    | box(190, 340, 238, 374)
    | isl(12, 78, 391, 425, 20)
)
g = grad(a, ~(grow(hs, 4) | ell(128, 166.5, 84, 86) | (Y > 330)), 3, 345)
s = clear(a, g, hs | ell(128, 166.5, 82, 85), 4)
s = paste(s, g, Y > 326, 4)
S["sun"] = s
wh = paste(a, R, isl(8, 76, 216, 256, 24), 1.5)
for t in (52,):
    q = np.deg2rad(-t)
    C, Q = np.cos(q), np.sin(q)
    rx = (X - 128) / 80
    ry = (Y - 166.5) / 83
    wh2 = cv2.remap(
        wh,
        ((rx * C - ry * Q) * 80 + 128).astype(np.float32),
        ((rx * Q + ry * C) * 83 + 166.5).astype(np.float32),
        cv2.INTER_LINEAR,
    )
    wh = paste(wh, wh2, box(90, 60, 129, 98) & ((rx**2 + ry**2) > 0.74), 0.8)
wh = np.where((X > 127.5)[..., None], mirror(wh, 127.5), wh)
P["wheel"] = wh
c = paste(a, R, isl(10, 78, 392, 424, 34) | box(24, 416, 50, 446), 2)
c = paste(c, R, isl(182, 250, 489, 520, 20), 2)
P["sun"] = c


# --- The layers: name, picture, mask and scrolling speed.
def cut(n, p, t=14, g=1):
    p = grow(p, g) if g else p
    d = np.linalg.norm(P[n] - S[n], axis=-1)
    b = (~p | (d < t)).astype(np.uint8)
    b = np.pad(b, ((1, 1), (1, 1)), constant_values=1)
    b[-1] = 0
    _, l = cv2.connectedComponents(b, connectivity=4)
    return p & ~(l[1:-1, 1:-1] == l[0, 0])


def ovals(y, seed, r=(9, 17), step=9):
    q = np.random.RandomState(seed)
    m = np.zeros((512, 256), bool)
    xs = np.arange(-8, 270, step)
    for x in xs:
        yy = np.interp(x, [p[0] for p in y], [p[1] for p in y])
        k = q.uniform(*r)
        m |= ell(x + q.uniform(-4, 4), yy + k * 0.55, k * 1.25, k * 0.8)
    c = np.interp(np.arange(256), [p[0] for p in y], [p[1] for p in y])
    return m | (Y > c[None, :] + 7)


def below(*p):
    return Y > np.interp(np.arange(256), [q[0] for q in p], [q[1] for q in p])[None, :]


def mirrordown(n, m, y):
    c = P[n].copy()
    mm = m.copy()
    h = np.arange(512 - y)
    c[y:] = c[y - 1 - np.where((h // 34) % 2 == 0, h % 34, 33 - h % 34)]
    e = m[y - 1]
    mm[y:] = e[None]
    return c, mm


L = {}
# olympus
m = poly(
    (40, 466),
    (40, 448),
    (52, 440),
    (56, 424),
    (56, 416),
    (74, 412),
    (92, 410),
    (94, 398),
    (102, 378),
    (105, 359),
    (108, 376),
    (112, 371),
    (111, 322),
    (109, 314),
    (154, 298),
    (200, 312),
    (196, 322),
    (195, 370),
    (198, 359),
    (202, 377),
    (205, 378),
    (214, 397),
    (216, 391),
    (210, 380),
    (210, 377),
    (216, 367),
    (220, 365),
    (219, 357),
    (222, 353),
    (226, 357),
    (227, 364),
    (233, 361),
    (234, 352),
    (237, 356),
    (237, 364),
    (230, 371),
    (230, 382),
    (234, 404),
    (234, 411),
    (246, 444),
    (250, 470),
)
m &= (
    (P["olympus"][..., 2] - P["olympus"][..., 0] < 16)
    | box(112, 300, 196, 512)
    | (Y > 412)
)
st = P["olympus"]
m &= ~((st.mean(-1) > 203) & (st[..., 2] - st[..., 0] > -4) & (X > 200) & (Y > 376))
m &= ~((Y > 386) & (X > 226 + (Y - 386) * 0.27 + 3))
zs = box(207, 346, 240, 404)
q_ = (st - cv2.GaussianBlur(st, (0, 0), 2)) * 0.35 + (st - 150) * 1.0 + 140
P["olympus"] = np.where(zs[..., None], np.clip(q_, 20, 235), st)


def strata(
    n, y, l, r, deep=46
):  # more of the same rock below row y, never the same twice
    c = P[n].copy()
    k = np.maximum(Y - y, 0)
    turn = np.floor(k / deep)
    sy = y - deep + np.mod(k, deep)
    w = r - l
    sx = np.mod(X - l + turn * 37 + 61, 2 * w)
    sx = l + np.where(sx < w, sx, 2 * w - sx)
    q = cv2.remap(P[n], sx.astype(np.float32), sy.astype(np.float32), cv2.INTER_LINEAR)
    return paste(P[n], q, Y > y + 3 * np.sin(X * 0.31) + 4 * np.sin(X * 0.13), 2.5)


L["olympus"] = [
    (
        "land",
        strata("olympus", 434, 84, 200),
        m | (Y > 438) & (X > 44) & (X < 250),
        0.05,
    )
]
top = [
    (0, 446),
    (30, 452),
    (60, 458),
    (100, 455),
    (130, 446),
    (170, 438),
    (200, 440),
    (230, 438),
    (256, 434),
]
L["olympus"].append(("near", P["olympus"], ovals(top, 3), 0.12))
# asgard
A = P["asgard"]
far = cut(
    "asgard",
    poly(
        (0, 426),
        (14, 420),
        (28, 418),
        (42, 432),
        (60, 452),
        (92, 464),
        (110, 455),
        (122, 462),
        (142, 454),
        (165, 430),
        (194, 408),
        (214, 430),
        (226, 432),
        (250, 416),
        (256, 414),
        (256, 512),
        (0, 512),
    ),
    16,
    2,
)
cf = paste(
    A,
    fill(A, poly((0, 512), (30, 470), (40, 425), (84, 425), (100, 470), (126, 512))),
    poly((0, 512), (30, 470), (40, 425), (84, 425), (100, 470), (126, 512)),
    2,
)
hall = cut(
    "asgard",
    poly(
        (160, 340),
        (166, 306),
        (166, 292),
        (186, 300),
        (190, 270),
        (200, 260),
        (212, 260),
        (222, 270),
        (226, 300),
        (246, 290),
        (248, 306),
        (256, 320),
        (256, 340),
        (236, 366),
        (208, 396),
        (196, 380),
        (178, 352),
    ),
    30,
    0,
)
gb = (A[..., 1] - A[..., 2] > -4) | (A.mean(-1) < 62)
can = gb & poly(
    (0, 186),
    (20, 174),
    (56, 186),
    (64, 166),
    (98, 168),
    (108, 186),
    (150, 200),
    (190, 250),
    (176, 276),
    (150, 272),
    (118, 300),
    (100, 306),
    (80, 322),
    (42, 322),
    (0, 300),
)
can = cv2.morphologyEx(can.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5))) > 0
tr = poly(
    (46, 300),
    (76, 306),
    (74, 340),
    (75, 395),
    (78, 426),
    (82, 446),
    (90, 468),
    (102, 490),
    (118, 512),
    (8, 512),
    (28, 482),
    (38, 455),
    (44, 430),
    (44, 395),
    (44, 340),
)
L["asgard"] = [
    ("far", cf, far | (Y > 470), 0.03),
    ("land", A, hall, 0.07),
    ("near", A, can | tr, 0.12),
]
# atlantis
B = P["atlantis"]
far = (
    poly((48, 430), (50, 362), (56, 352), (64, 344), (72, 352), (80, 366), (80, 430))
    | poly(
        (174, 430),
        (176, 408),
        (182, 392),
        (200, 384),
        (218, 394),
        (224, 410),
        (224, 430),
    )
    | poly((228, 430), (228, 366), (236, 352), (246, 342), (256, 346), (256, 430))
    | below((0, 424), (60, 418), (130, 412), (170, 420), (256, 404))
)
near = (
    poly(
        (42, 438),
        (56, 420),
        (56, 410),
        (62, 394),
        (78, 384),
        (84, 378),
        (90, 378),
        (96, 384),
        (112, 394),
        (118, 410),
        (118, 420),
        (132, 438),
        (128, 446),
        (130, 484),
        (48, 484),
        (48, 446),
    )
    | poly((0, 484), (0, 452), (18, 450), (30, 456), (28, 476), (40, 484))
    | poly(
        (134, 484),
        (142, 462),
        (160, 466),
        (166, 472),
        (168, 452),
        (176, 444),
        (184, 456),
        (184, 424),
        (200, 424),
        (196, 446),
        (198, 484),
    )
    | poly(
        (206, 484),
        (206, 452),
        (216, 452),
        (218, 476),
        (226, 452),
        (236, 452),
        (238, 470),
        (244, 452),
        (256, 450),
        (256, 484),
    )
    | poly((218, 446), (240, 424), (256, 406), (256, 450))
    | (Y > 480)
)
L["atlantis"] = [("far", B, far, 0.05), ("near", B, near, 0.12)]
# underworld
U = P["underworld"]
cas = poly(
    (66, 512),
    (65, 438),
    (68, 436),
    (69, 406),
    (66, 404),
    (76, 379),
    (85, 404),
    (83, 406),
    (83, 436),
    (93, 436),
    (93, 378),
    (90, 376),
    (102, 345),
    (113, 376),
    (111, 378),
    (111, 436),
    (117, 436),
    (117, 353),
    (114, 352),
    (129, 311),
    (144, 352),
    (141, 353),
    (141, 436),
    (149, 436),
    (149, 382),
    (146, 380),
    (158, 350),
    (170, 380),
    (167, 382),
    (167, 436),
    (176, 436),
    (176, 400),
    (173, 398),
    (184, 370),
    (194, 398),
    (192, 400),
    (192, 436),
    (195, 438),
    (195, 512),
)
wat = (
    (Y > 466)
    | poly((0, 480), (0, 434), (14, 434), (26, 450), (32, 470))
    | poly((216, 476), (226, 438), (238, 418), (256, 410), (256, 480))
    | poly((36, 472), (42, 458), (60, 464), (58, 472))
    | poly((118, 472), (122, 464), (130, 460), (140, 464), (142, 472))
)
c, _ = mirrordown("underworld", cas, 462)
L["underworld"] = [("land", c, cas, 0.05), ("near", U, wat, 0.10)]
# sands
D = P["sands"]
far = cut(
    "sands",
    poly(
        (0, 408),
        (62, 341),
        (148, 437),
        (170, 446),
        (221, 403),
        (256, 440),
        (256, 512),
        (0, 512),
    ),
    16,
    1,
)
lum = D.mean(-1)
loc = cv2.GaussianBlur(lum, (0, 0), 9)
palm = (box(8, 430, 52, 482) | box(32, 450, 66, 482) | box(102, 456, 136, 482)) & (
    (lum < loc - 7) | (D[..., 1] - D[..., 2] * 1.0 > 40) & (lum < 118) & (lum < loc)
)
near = (
    below((0, 472), (60, 466), (100, 476), (160, 474), (230, 470), (256, 472))
    | poly(
        (122, 478),
        (124, 446),
        (128, 436),
        (140, 431),
        (152, 433),
        (162, 455),
        (166, 470),
        (200, 472),
        (214, 480),
    )
    | poly((87, 512), (88, 420), (91, 412), (94, 420), (96, 512))
    | poly((233, 512), (234, 410), (238, 401), (243, 410), (245, 512))
    | palm
)
c = paste(D, shift(D, 24, 0), poly((82, 480), (86, 410), (98, 410), (100, 480)), 1)
L["sands"] = [("far", c, far, 0.04), ("near", D, near, 0.12)]
# tengri
T = P["tengri"]
far = cut(
    "tengri",
    poly(
        (0, 418),
        (14, 414),
        (28, 420),
        (40, 430),
        (58, 436),
        (76, 416),
        (92, 430),
        (104, 426),
        (118, 410),
        (134, 430),
        (152, 423),
        (170, 412),
        (200, 405),
        (210, 394),
        (228, 386),
        (242, 398),
        (256, 388),
        (256, 512),
        (0, 512),
    ),
    16,
    1,
)
warm = (T[..., 0] - T[..., 2] > 4) | (T.mean(-1) < 60)
tb = (
    box(113, 308, 256, 496)
    & (warm | ((T[..., 1] - T[..., 2]) > 8))
    & ~below(
        (0, 440), (150, 440), (172, 470), (176, 490), (196, 490), (204, 440), (256, 410)
    )
)
tb |= (
    poly(
        (168, 492),
        (177, 470),
        (177, 440),
        (168, 416),
        (150, 400),
        (150, 384),
        (166, 392),
        (176, 384),
        (196, 384),
        (206, 392),
        (222, 384),
        (224, 394),
        (202, 420),
        (198, 440),
        (200, 470),
        (210, 492),
    )
    | egg
)
tb = cv2.morphologyEx(tb.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3))) > 0
near = (
    below(
        (0, 478),
        (60, 476),
        (100, 472),
        (130, 468),
        (150, 467),
        (170, 474),
        (220, 466),
        (240, 462),
        (256, 456),
    )
    | poly(
        (18, 484),
        (20, 476),
        (38, 466),
        (46, 464),
        (58, 470),
        (66, 478),
        (66, 496),
        (20, 498),
    )
    | poly((80, 488), (82, 474), (98, 464), (112, 474), (114, 488))
)
bh = grow(tb, 3)
c = fill(T, bh | box(104, 300, 256, 392))
far &= ~box(0, 0, 0, 0)
L["tengri"] = [("far", c, far, 0.03), ("near", T, near | tb, 0.10)]
# spirits
Q = P["spirits"]
far = cut(
    "spirits",
    poly(
        (0, 374),
        (62, 278),
        (90, 278),
        (128, 342),
        (150, 364),
        (186, 384),
        (256, 384),
        (256, 470),
        (0, 470),
    ),
    14,
    1,
)
pag = poly(
    (188, 424),
    (190, 416),
    (196, 410),
    (196, 404),
    (184, 402),
    (198, 392),
    (196, 386),
    (186, 382),
    (198, 372),
    (196, 364),
    (188, 360),
    (200, 352),
    (198, 344),
    (188, 342),
    (200, 332),
    (198, 326),
    (190, 322),
    (204, 314),
    (210, 306),
    (211, 278),
    (214, 278),
    (215, 306),
    (222, 314),
    (236, 322),
    (230, 328),
    (228, 334),
    (236, 340),
    (230, 346),
    (228, 352),
    (238, 360),
    (230, 366),
    (230, 374),
    (240, 380),
    (232, 386),
    (230, 392),
    (240, 398),
    (232, 404),
    (230, 412),
    (236, 424),
)
shore = below(
    (0, 444), (120, 444), (138, 430), (160, 424), (186, 424), (236, 420), (256, 416)
) | (Y > 438)
gate = (
    poly(
        (40, 410),
        (60, 417),
        (96, 419),
        (130, 417),
        (152, 405),
        (153, 410),
        (144, 424),
        (132, 430),
        (130, 436),
        (142, 436),
        (142, 444),
        (128, 444),
        (132, 512),
        (121, 512),
        (119, 444),
        (66, 444),
        (64, 512),
        (52, 512),
        (55, 444),
        (43, 444),
        (43, 436),
        (55, 436),
        (54, 429),
        (44, 425),
    )
    & ~poly((64, 429), (87, 429), (87, 436), (63, 436))
    & ~poly((97, 429), (120, 429), (120, 436), (97, 436))
)
bl = Q.mean(-1)
rope = box(56, 440, 128, 470) & (bl > cv2.GaussianBlur(bl, (0, 0), 6) + 7)
c = fill(Q, grow(gate | rope, 2))
L["spirits"] = [
    ("far", c, far, 0.03),
    ("land", c, pag | shore, 0.07),
    ("near", Q, gate | rope, 0.12),
]
# sun
J = P["sun"]
far = cut(
    "sun",
    below(
        (0, 377),
        (40, 364),
        (62, 374),
        (100, 386),
        (190, 378),
        (215, 369),
        (235, 376),
        (256, 370),
    ),
    10,
    0,
)
pyr = poly(
    (26, 512),
    (28, 476),
    (40, 456),
    (50, 440),
    (60, 424),
    (70, 408),
    (80, 390),
    (88, 374),
    (98, 372),
    (104, 370),
    (104, 340),
    (151, 340),
    (151, 370),
    (158, 372),
    (166, 374),
    (176, 390),
    (186, 408),
    (196, 424),
    (206, 440),
    (216, 456),
    (228, 476),
    (230, 512),
)
jun = ovals(
    [
        (0, 470),
        (30, 478),
        (60, 487),
        (100, 486),
        (150, 488),
        (190, 484),
        (225, 474),
        (256, 464),
    ],
    7,
    (6, 11),
    7,
)
L["sun"] = [("far", J, far | (Y > 400), 0.03), ("near", J, pyr | jun, 0.09)]


# --- From paint to pixels.
OUT = os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "..", "assets", "worlds", "myth", ""
)
os.makedirs(OUT, exist_ok=True)
GW, GH = 270, 540
THS = {
    ("olympus", "near"): 0,
    ("atlantis", "far"): 12,
    ("atlantis", "near"): 22,
    ("tengri", "far"): 46,
    ("underworld", "land"): 0,
    ("underworld", "near"): 0,
    ("sands", "far"): 12,
    ("sands", "near"): 0,
    ("spirits", "land"): 0,
    ("sun", "near"): 14,
    ("tengri", "near"): 16,
}


def lab(a):
    return cv2.cvtColor(
        (np.clip(a, 0, 255) / 255).astype(np.float32), cv2.COLOR_RGB2LAB
    )


def pixelize(
    a,
    m,
    K,
    sat=1.25,
    con=1.08,
    sharp=1.2,
    edge=True,
    size=(GW, GH),
    lift=0,
    under=None,
    th=30,
    mode=True,
    med=3,
):
    a = cv2.resize(
        np.clip(a, 0, 255).astype(np.float32), size, interpolation=cv2.INTER_CUBIC
    )
    k = cv2.resize(m.astype(np.float32), size, interpolation=cv2.INTER_AREA) > 0.5
    # drop crumbs
    n, l, st, _ = cv2.connectedComponentsWithStats(k.astype(np.uint8), connectivity=8)
    for i in range(1, n):
        if st[i, 4] < 12:
            k[l == i] = False
    if med:
        a = cv2.medianBlur(np.clip(a, 0, 255).astype(np.uint8), med).astype(np.float32)
    a = a + (a - cv2.GaussianBlur(a, (0, 0), 1.6)) * sharp
    g = a.mean(-1, keepdims=True)
    a = g + (a - g) * sat
    a = (a - 110) * con + 110 + lift
    a = np.clip(a, 0, 255)
    q = lab(a)
    px = q[k]
    cv2.setRNGSeed(7)
    s = px[np.random.RandomState(1).permutation(len(px))[:20000]]
    _, _, cen = cv2.kmeans(
        s.astype(np.float32), K, None, (3, 40, 0.2), 3, cv2.KMEANS_PP_CENTERS
    )
    lb = ((q[..., None, :] - cen) ** 2).sum(-1).argmin(-1)
    if mode:  # single odd pixels take the colour of their neighbours
        for _ in range(2):
            cnt = np.stack(
                [
                    cv2.boxFilter(
                        (lb == i).astype(np.float32), -1, (3, 3), normalize=False
                    )
                    for i in range(K)
                ],
                -1,
            )
            own = np.take_along_axis(cnt, lb[..., None], -1)[..., 0]
            lb = np.where(own <= 2, cnt.argmax(-1), lb)
    rgb = np.round(
        cv2.cvtColor(cen[None].astype(np.float32), cv2.COLOR_LAB2RGB)[0] * 255
    ).clip(0, 255)
    o = rgb[lb]
    if under is not None:
        d = np.linalg.norm(o - under, axis=-1)
    if under is not None and th:
        d = np.linalg.norm(o - under, axis=-1)
        b = np.pad((~k | (d < th)).astype(np.uint8), 1, constant_values=1)
        b[-1] = 0
        _, l = cv2.connectedComponents(b, connectivity=4)
        k = k & ~(l[1:-1, 1:-1] == l[0, 0])
        k = (
            cv2.morphologyEx(
                k.astype(np.uint8), cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)
            )
            > 0
        )
        n, l, st, _ = cv2.connectedComponentsWithStats(
            k.astype(np.uint8), connectivity=8
        )
        for i in range(1, n):
            if st[i, 4] < 14:
                k[l == i] = False
    if edge:
        kk = np.pad(k, 1, constant_values=True)
        inn = (
            kk[1:-1, 1:-1] & kk[:-2, 1:-1] & kk[2:, 1:-1] & kk[1:-1, :-2] & kk[1:-1, 2:]
        )
        rim = k & ~inn
        if under is not None:
            rim &= d > 70
        o[rim] = (o[rim] * 0.55 + np.array([8, 8, 20]) * 0.45).round()
    return np.dstack([o, k * 255.0]).astype(np.uint8)


def save(z, f):
    Image.fromarray(z).save(f)


OPT = {"underworld": dict(lift=26, con=1.4, sat=1.3), "atlantis": dict(lift=6, sat=1.3)}
if __name__ == "__main__":
    for n in W:
        o = OPT.get(n, {})
        sky = pixelize(
            S[n],
            np.ones((512, 256), bool),
            26,
            edge=False,
            med=0 if n in ("asgard", "spirits") else 3,
            sharp=0.5,
            mode=n not in ("asgard", "spirits"),
            **o,
        )
        save(sky[..., :3], OUT + n + "_sky.png")
        acc = sky[..., :3].copy()
        for nm, c, m, _ in L[n]:
            z = pixelize(
                c,
                m,
                28,
                edge=nm != "far",
                under=acc.astype(np.float32),
                th=THS.get((n, nm), 30),
                **o,
            )
            ys = np.where(z[..., 3].any(1))[0][0]
            save(z[ys:], OUT + f"{n}_{nm}.png")
            acc = np.where(z[..., 3:] > 0, z[..., :3], acc)


# --- What moves by itself.
src2 = {
    n: src[i // 4 * 512 : i // 4 * 512 + 512, i % 4 * 256 : i % 4 * 256 + 256].copy()
    for i, n in enumerate(W)
}


def matte(a, g, p, t):
    d = np.linalg.norm(a - g, axis=-1)
    b = np.pad((~p | (d < t)).astype(np.uint8), 1, constant_values=1)
    _, l = cv2.connectedComponents(b, connectivity=4)
    m = p & ~(l[1:-1, 1:-1] == l[0, 0])
    n, l, st, _ = cv2.connectedComponentsWithStats(m.astype(np.uint8))
    return l == 1 + st[1:, 4].argmax()


def crop(a, m, pad=3):
    y, x = np.where(m)
    t, b, l, r = y.min() - pad, y.max() + pad + 1, x.min() - pad, x.max() + pad + 1
    t, l = max(t, 0), max(l, 0)
    return a[t:b, l:r], m[t:b, l:r]


def frames(a, m, warps, K, name, scale=270 / 256, flip=True, **o):
    h, w = m.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    A = []
    M = []
    for f in warps:
        mx, my = f(xx, yy)
        A.append(
            cv2.remap(
                a,
                mx.astype(np.float32),
                my.astype(np.float32),
                cv2.INTER_LINEAR,
                borderMode=cv2.BORDER_REPLICATE,
            )
        )
        M.append(
            cv2.remap(
                m.astype(np.float32),
                mx.astype(np.float32),
                my.astype(np.float32),
                cv2.INTER_LINEAR,
            )
            > 0.5
        )
    gw, gh = round(w * scale), round(h * scale)
    S_ = pixelize(
        np.concatenate(A, 1),
        np.concatenate(M, 1),
        K,
        size=(gw * len(A), gh),
        under=np.zeros((gh, gw * len(A), 3)) + 300,
        th=0,
        **o,
    )
    if flip:
        fl = np.concatenate(
            [S_[:, i * gw : (i + 1) * gw][:, ::-1] for i in range(len(A))], 1
        )
        S_ = np.concatenate([S_, fl], 0)
    save(S_, OUT + name + ".png")
    print(name, gw, gh, len(A))
    return S_


def fillout(a, m):
    return fill(a, ~m)


# whale
a = src2["atlantis"]
p = poly(
    (153, 227),
    (160, 216),
    (200, 196),
    (236, 176),
    (246, 172),
    (250, 186),
    (254, 190),
    (240, 200),
    (228, 214),
    (214, 222),
    (230, 230),
    (230, 238),
    (200, 232),
    (196, 246),
    (186, 234),
    (160, 230),
)
m = matte(a, G["atlantis"], p, 9)
m = (
    cv2.morphologyEx(
        m.astype(np.uint8),
        cv2.MORPH_OPEN,
        cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (6, 6)),
    )
    > 0
)
m |= poly(
    (226, 206),
    (238, 192),
    (240, 180),
    (246, 180),
    (246, 190),
    (254, 190),
    (240, 202),
    (232, 212),
)
c, m2 = crop(fill(a, ~grow(m, 0)), m, 8)
w = m2.shape[1]
frames(
    c,
    m2,
    [
        lambda x, y, q=q: (x, y + q * np.maximum(0, (x - w * 0.45) / w) ** 1.6 * 22)
        for q in (-0.6, 0, 0.7, 0)
    ],
    12,
    "whale",
    lift=18,
    con=1.25,
)
# winged horse
a = src2["tengri"]
g = grad(a, (Y < 300) & (Y > 195) & (X < 160) | ((Y > 184) & (Y < 215)), 2)
p = poly(
    (158, 170),
    (166, 160),
    (180, 158),
    (184, 150),
    (178, 134),
    (182, 130),
    (200, 142),
    (200, 124),
    (212, 132),
    (218, 138),
    (226, 150),
    (222, 156),
    (214, 156),
    (214, 168),
    (224, 176),
    (222, 182),
    (212, 178),
    (208, 184),
    (196, 176),
    (188, 188),
    (182, 188),
    (176, 186),
    (168, 184),
    (172, 172),
)
bl = a[..., 2] - a[..., 0]
m = p & (bl < 42)
m = cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8)) > 0
n, l, st, _ = cv2.connectedComponentsWithStats(m.astype(np.uint8))
m = l == 1 + st[1:, 4].argmax()
c, m2 = crop(fill(a, ~m), m, 6)
ox = np.where(m)[1].min() - 6
oy = np.where(m)[0].min() - 6


def wing(f):
    def w_(x, y):
        X0, Y0 = x + ox, y + oy
        root = 158.0
        isw = (X0 < 207) & (Y0 < root) & (X0 > 172) & ~((X0 > 204) & (Y0 > 138))
        return x, np.where(isw, root - (root - Y0) / f - oy, y)

    return w_


frames(c, m2, [wing(f) for f in (1, 0.7, 0.4, 0.7)], 12, "horse")
# eagle
p = box(166, 216, 234, 268)
m = p & (
    (a.mean(-1) < 112)
    | (
        ell(196, 247, 5, 5) & (a.mean(-1) > 150)
        | box(190, 254, 216, 264) & ((a[..., 2] - a[..., 0]) < 40)
    )
)
m = cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8)) > 0
n, l, st, _ = cv2.connectedComponentsWithStats(m.astype(np.uint8))
m = l == 1 + st[1:, 4].argmax()
c, m2 = crop(fill(a, ~m), m, 14)
ox = np.where(m)[1].min() - 14


def flap(f):
    return lambda x, y: (x, y - np.maximum(0, np.abs(x + ox - 202) - 8) * 0.8 * (1 - f))


frames(c, m2, [flap(f) for f in (1, 0.6, 0.1, -0.3, 0.1, 0.6)], 9, "eagle")
# lantern
a = src2["spirits"]
p = ell(167.5, 51, 5.4, 7.5)
c, m2 = crop(a, p, 1)
frames(c, m2, [lambda x, y: (x, y)], 7, "lantern", flip=False, sharp=0.6)
# blossoms
a = src2["spirits"]
bl = (a[..., 0] - a[..., 1] > 26) & (a.mean(-1) > 70)
rt = bl & box(172, 0, 256, 70)
lt = bl & box(0, 0, 108, 34) | bl & box(78, 34, 98, 50)
for nm, q in (("bough_right", rt), ("bough_left", lt)):
    q = (
        cv2.morphologyEx(q.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))
        > 0
    )
    x0, x1 = (172, 256) if nm == "bough_right" else (0, 108)
    yb = 70 if nm == "bough_right" else 52
    frames(
        a[0:yb, x0:x1],
        q[0:yb, x0:x1],
        [lambda x, y: (x, y)],
        8,
        nm,
        flip=False,
        med=3,
        sharp=1.0,
        sat=1.2,
        edge=False,
    )
# soul flame
a = src2["underworld"]
p = box(143, 250, 162, 280) & ((a[..., 1] - a[..., 0]) > 34)
c, m2 = crop(a, p, 3)
h = m2.shape[0]
frames(
    c,
    m2,
    [
        lambda x, y, q=q: (
            x + np.sin(y * 0.5 + q) * np.maximum(0, (h * 0.62 - y) / h) * 5,
            y,
        )
        for q in (0, 1.57, 3.14, 4.71)
    ],
    7,
    "soul",
    flip=False,
)
# a cloud to drift
g = grad(src2["olympus"], box(100, 130, 256, 136) | box(100, 176, 256, 210), 1)
a = src2["olympus"]
m = ((a.mean(-1) - g.mean(-1)) > 14) & poly(
    (146, 166),
    (171, 154),
    (181, 148),
    (187, 139),
    (203, 140),
    (207, 147),
    (212, 141),
    (221, 141),
    (229, 149),
    (247, 165),
    (233, 170),
    (194, 175),
    (168, 171),
)
n, l, st, _ = cv2.connectedComponentsWithStats(m.astype(np.uint8))
m = l == 1 + st[1:, 4].argmax()
c, m2 = crop(fill(a, ~m), m, 2)
frames(c, m2, [lambda x, y: (x, y)], 9, "cloud", flip=False, sat=1.0, edge=False)
# the calendar: the rim turns in 24 ticks round a still face
wh = P["wheel"]
rx, ry = 80, 83
N = 24
out = []
yy, xx = np.mgrid[0:164, 0:164].astype(np.float32)
u = (xx - 81.5) / 80
v = (yy - 81.5) / 80
r = np.hypot(u, v)
for i in range(N):
    t = 2 * np.pi * i / N
    ct = np.where(r > 0.66, np.cos(t), 1)
    st_ = np.where(r > 0.66, np.sin(t), 0)
    mx = (u * ct + v * st_) * rx * 0.99 + 128
    my = (v * ct - u * st_) * ry * 0.99 + 166.5
    out.append(
        cv2.remap(wh, mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR)
    )
sheet = np.concatenate([np.concatenate(out[k * 6 : k * 6 + 6], 1) for k in range(4)], 0)
mm = np.tile(r <= 1, (4, 6))
gs = 172
z = pixelize(
    sheet,
    mm,
    14,
    size=(gs * 6, gs * 4),
    under=np.zeros((gs * 4, gs * 6, 3)) + 300,
    th=0,
    sharp=1.6,
    con=1.2,
)
save(z, OUT + "wheel.png")
