#!/usr/bin/env python3
"""Pixel-art balls for Lactus, in the 32-bit style of Pixel Lands.

Each skin master (a 1254 px render with a transparent background) becomes a
sprite sheet in assets/images/pixel_balls/<id>.png:

* 16 columns: the ball turned clockwise by 22.5 degrees each step. Only the
  surface turns; the light stays in the upper left, as in hand-made sprites.
* 3 rows: resting, a little squashed and fully squashed on a landing. Every
  cell is CELL_W x CELL_H with the ball's bottom on the last row.

How a cell is made: the master's baked studio light is divided out and its
seams are painted over; the surface is sampled, lit again in four flat
bands, reduced to a short palette and cleaned of stray pixels. The seams are
then drawn back as clean one-pixel lines from a model of the ball, and the
ball gets a specular spot and an outline in dark tones of its own colours.

The golden skin is made here from scratch: a gold ball with the seams of the
classic one, and a second sheet, golden_wings.png, with four flaps of its
feathered wings.

The arena skin is made here too: a red leather ball with a round panel and
three seams to the rim, like the ones painted in the Wizard Stadium. The ball turns
into it there, whatever skin is chosen, so it has no icon.

Every other skin also gets <id>_icon.png, an 8x enlargement for the menu.

Run from the repository root:  python3 tool/pixel_balls.py [skin ...]
"""

from __future__ import annotations

import math
import os
import sys

import numpy as np
from PIL import Image

OUT = 'assets/images/pixel_balls'
FRAMES = 16
CELL_W, CELL_H = 26, 22
# Ellipse sizes for the squash rows: resting, half and full squash.
SQUASH = [(22, 22), (24, 19), (26, 16)]
# The arena ball has the size of the balls in the stadium's picture.
ARENA_CELL = (34, 28)
ARENA_SQUASH = [(28, 28), (31, 24), (34, 20)]
SS = 5  # supersamples per pixel and axis
ICON_SCALE = 8

# Light from the upper left and a little in front (x right, y down, z out).
LIGHT = np.array([-0.52, -0.62, 0.59])
LIGHT /= np.linalg.norm(LIGHT)
HALF = LIGHT + np.array([0.0, 0.0, 1.0])
HALF /= np.linalg.norm(HALF)


class Skin:
    def __init__(self, source, colors=8, *, seam, curve=(0.22, 1.2),
                 drawn=(0.42, 0.7), turned=False, glow=False, metal=None,
                 seam_glow=False, flat_color=False, stars=0,
                 shine=(1.0, 0.93, 0.7), pattern=None, wings=False,
                 leather=False, icon=True,
                 cell=(CELL_W, CELL_H), squash=SQUASH):
        self.source = source  # master path, or None for the golden ball
        self.colors = colors  # palette size of the surface
        self.seam = seam  # seam colour
        self.curve = curve  # the master's side seams, at x = a + b y^2
        self.drawn = drawn  # the side seams as drawn: rounder at this size
        self.turned = turned  # the classic master has its seams turned 90°
        self.glow = glow  # bright parts stay lit on the shadow side
        self.metal = metal  # None, or the sky, horizon and ground it mirrors
        self.seam_glow = seam_glow  # the seams themselves glow
        self.flat_color = flat_color  # flatten the tint of the light too
        self.stars = stars  # single-pixel sparks that turn with the ball
        self.shine = shine  # colour of the specular halo
        self.pattern = pattern  # 'scales' or 'holes', too fine for the master
        self.wings = wings
        self.leather = leather  # a round panel with three seams
        self.icon = icon  # whether the menu shows it
        self.cell = cell  # width and height of a cell
        self.squash = squash  # ellipse sizes of the three rows


# Colours a polished ball mirrors: sky, horizon and ground.
CHROME = ((0.93, 0.97, 1.0), (0.58, 0.72, 0.92), (0.16, 0.17, 0.22),
          (0.46, 0.45, 0.47), (0.24, 0.24, 0.27))
GOLD = ((1.0, 0.95, 0.62), (1.0, 0.8, 0.3), (0.42, 0.2, 0.04),
        (0.85, 0.55, 0.14), (0.58, 0.32, 0.06))

# The middle of the leather ball's round panel.
LEATHER_AT = np.array([0.08, -0.05])

SKINS = {
    'classic': Skin('assets/images/basketball.png', 6, curve=(0.19, 0.95),
                    turned=True, seam=(0.16, 0.07, 0.04), flat_color=True),
    'graffiti': Skin('assets/images/balls/graffiti.png', 10,
                     curve=(0.25, 1.25), seam=(0.08, 0.06, 0.1)),
    'galaxy': Skin('assets/images/balls/galaxy.png', 9, curve=(0.2, 1.3),
                   glow=True, seam=(0.05, 0.03, 0.1), flat_color=True,
                   stars=9, shine=(0.85, 0.85, 1.0)),
    'lava': Skin('assets/images/balls/lava.png', 8, curve=(0.27, 1.15),
                 glow=True, seam=(1.0, 0.56, 0.1), seam_glow=True,
                 flat_color=True),
    'ice': Skin('assets/images/balls/ice.png', 7, curve=(0.27, 1.35),
                seam=(0.6, 0.76, 0.9), flat_color=True,
                shine=(0.92, 0.97, 1.0)),
    'chrome': Skin('assets/images/balls/chrome.png', 6, curve=(0.22, 1.15),
                   metal=CHROME, seam=(0.12, 0.13, 0.16),
                   shine=(1.0, 1.0, 1.0)),
    'snake': Skin('assets/images/balls/snake.png', 7, curve=(0.25, 1.5),
                  seam=(0.9, 0.7, 0.26), flat_color=True, pattern='scales'),
    'airless': Skin('assets/images/balls/airless.png', 8, curve=(0.26, 1.0),
                    seam=(0.2, 0.18, 0.17), flat_color=True, pattern='holes'),
    'retro': Skin('assets/images/balls/retro.png', 9, curve=(0.13, 0.8),
                  drawn=(0.13, 0.8), seam=(0.2, 0.11, 0.07)),
    'golden': Skin(None, 6, turned=True, metal=GOLD,
                   seam=(0.45, 0.24, 0.04), wings=True),
    'arena': Skin(None, 7, seam=(0.3, 0.03, 0.06), leather=True, icon=False,
                  shine=(1.0, 0.72, 0.66), cell=ARENA_CELL,
                  squash=ARENA_SQUASH),
}


# ── helpers ────────────────────────────────────────────────────────────────


def _blur(a: np.ndarray, radius: int) -> np.ndarray:
    """Box blur applied three times, close to a Gaussian."""
    out = a
    for _ in range(3):
        pad = np.pad(out, radius, mode='edge')
        c = np.cumsum(pad, axis=0)
        c = np.vstack([np.zeros((1, c.shape[1])), c])
        out = (c[2 * radius + 1:] - c[:-2 * radius - 1]) / (2 * radius + 1)
        c = np.cumsum(out, axis=1)
        c = np.hstack([np.zeros((c.shape[0], 1)), c])
        out = (c[:, 2 * radius + 1:] - c[:, :-2 * radius - 1]) / (2 * radius + 1)
    return out


def _rotate(points: np.ndarray, angle: float) -> np.ndarray:
    """Clockwise on screen, where y points down."""
    c, s = math.cos(angle), math.sin(angle)
    x, y = points[:, 0], points[:, 1]
    return np.stack([x * c - y * s, x * s + y * c], axis=1)


def seam_lines(skin: Skin, drawn: bool = True) -> list[np.ndarray]:
    """The seams of an eight-panel ball seen from the front, in unit disc
    coordinates: a vertical and a horizontal line and two side curves."""
    t = np.linspace(-1, 1, 600)
    if skin.leather:
        # A round panel a little off the middle, and a seam from each of its
        # three corners to the rim.
        turn = np.linspace(0, 2 * math.pi, 600)
        radius = 0.56 + 0.06 * np.cos(3 * turn)
        panel = np.stack([radius * np.cos(turn), radius * np.sin(turn)], 1)
        lines = [panel]
        for i in range(3):
            angle = i * 2 * math.pi / 3
            out = np.linspace(0.62, 1.2, 200)
            bend = angle + (out - 0.62) * 0.5
            lines.append(np.stack([out * np.cos(bend), out * np.sin(bend)], 1))
        lines = [line + LEATHER_AT for line in lines]
        return [line[(line ** 2).sum(1) <= 1] for line in lines]
    lines = [np.stack([np.zeros_like(t), t], 1), np.stack([t, np.zeros_like(t)], 1)]
    a, b = skin.drawn if drawn else skin.curve
    for side in (-1, 1):
        x = side * (a + b * t * t)
        pts = np.stack([x, t], 1)
        lines.append(pts[(pts ** 2).sum(1) <= 1])
    if skin.turned:
        lines = [_rotate(line, math.pi / 2) for line in lines]
    return lines


def star_points(skin: Skin) -> np.ndarray:
    rng = np.random.default_rng(7)
    points = []
    while len(points) < skin.stars:
        x, y = rng.uniform(-0.85, 0.85, 2)
        if x * x + y * y < 0.72:
            points.append((x, y))
    return np.array(points).reshape(-1, 2)


def seam_mask(skin: Skin, size: int, width: float) -> np.ndarray:
    """Texels of a size x size master within [width] of a seam."""
    ys, xs = np.mgrid[0:size, 0:size]
    u = (xs + 0.5) / size * 2 - 1
    v = (ys + 0.5) / size * 2 - 1
    mask = np.zeros((size, size), dtype=bool)
    for line in seam_lines(skin, drawn=False):
        for x, y in line[::3]:
            near = (np.abs(u - x) < width) & (np.abs(v - y) < width)
            mask |= near
    return mask


# ── masters ────────────────────────────────────────────────────────────────


def load_master(skin: Skin, size: int = 256) -> np.ndarray:
    """The ball's surface colours with the studio light divided out and the
    seams painted over."""
    im = Image.open(skin.source).convert('RGBA')
    inset = round(im.width * 0.035)
    im = im.crop((inset, inset, im.width - inset, im.height - inset))
    im = im.resize((size, size), Image.LANCZOS)
    a = np.asarray(im).astype(np.float64) / 255
    rgb, alpha = a[..., :3], a[..., 3]
    # Paint over the seams with the colours around them.
    mask = seam_mask(skin, size, 0.055) & (alpha > 0.5)
    keep = (~mask & (alpha > 0.5)).astype(np.float64)
    for _ in range(3):
        filled = np.dstack([_blur(rgb[..., i] * keep, 4) for i in range(3)])
        weight = _blur(keep, 4)[..., None]
        rgb = np.where(mask[..., None] & (weight > 1e-3), filled / np.maximum(weight, 1e-3), rgb)
        keep = np.maximum(keep, (weight[..., 0] > 0.2) & mask)
    # Divide out the low-frequency light of the studio render.
    radius = size // 10
    inside = alpha > 0.5
    norm = np.maximum(_blur(alpha, radius), 1e-3)
    if skin.flat_color:
        # One base colour: divide each channel by its own light.
        albedo = np.empty_like(rgb)
        for i in range(3):
            light = _blur(rgb[..., i] * alpha, radius) / norm
            level = np.median(light[inside])
            albedo[..., i] = rgb[..., i] * np.clip(level / np.maximum(light, 1e-3), 0.4, 3.0)
    else:
        lum = rgb @ np.array([0.299, 0.587, 0.114])
        light = _blur(lum * alpha, radius) / norm
        level = np.median(light[inside])
        albedo = rgb * np.clip(level / np.maximum(light, 1e-3), 0.5, 2.6)[..., None]
    return np.dstack([np.clip(albedo, 0, 1), alpha])


def golden_master(skin: Skin, size: int = 256) -> np.ndarray:
    """Polished gold with a faint hammered pattern."""
    yy, xx = np.mgrid[0:size, 0:size] / size
    ripple = 0.05 * np.sin(xx * 31 + yy * 9) * np.sin(yy * 23 - xx * 6)
    gold = np.array([1.0, 0.76, 0.22])
    rgb = gold[None, None, :] * (1 + ripple[..., None])
    u = xx * 2 - 1
    v = yy * 2 - 1
    alpha = (u * u + v * v <= 1).astype(np.float64)
    return np.dstack([np.clip(rgb, 0, 1), alpha])


def leather_master(skin: Skin, size: int = 256) -> np.ndarray:
    """Red leather with a faint grain."""
    yy, xx = np.mgrid[0:size, 0:size] / size
    u = xx * 2 - 1
    v = yy * 2 - 1
    tone = 1 + 0.05 * np.sin(xx * 37 + yy * 11) * np.sin(yy * 29 - xx * 7)
    # The panel in the middle bulges towards the light.
    away = np.hypot(u - LEATHER_AT[0], v - LEATHER_AT[1])
    tone += np.clip((0.6 - away) * 0.5, -0.04, 0.12)
    rgb = np.array([0.74, 0.2, 0.22])[None, None, :] * tone[..., None]
    alpha = (u * u + v * v <= 1).astype(np.float64)
    return np.dstack([np.clip(rgb, 0, 1), alpha])


# ── one cell ───────────────────────────────────────────────────────────────


def _sample(img: np.ndarray, x: np.ndarray, y: np.ndarray) -> np.ndarray:
    """Bilinear lookup of premultiplied colour and alpha."""
    h, w = img.shape[:2]
    x = np.clip(x, 0, w - 1.001)
    y = np.clip(y, 0, h - 1.001)
    x0 = np.floor(x).astype(int)
    y0 = np.floor(y).astype(int)
    fx = (x - x0)[..., None]
    fy = (y - y0)[..., None]
    pre = np.dstack([img[..., :3] * img[..., 3:4], img[..., 3:4]])
    top = pre[y0, x0] * (1 - fx) + pre[y0, x0 + 1] * fx
    bottom = pre[y0 + 1, x0] * (1 - fx) + pre[y0 + 1, x0 + 1] * fx
    return top * (1 - fy) + bottom * fy


class Cell:
    """A ball cell before and after its palette is reduced."""

    def __init__(self, color, solid, diffuse, spec, geometry):
        self.color = color
        self.solid = solid
        self.diffuse = diffuse
        self.spec = spec
        self.geometry = geometry  # (cx, cy, rx, ry, angle)


def shade_cell(master: np.ndarray, skin: Skin, angle: float, ew: int, eh: int) -> Cell:
    size = master.shape[0]
    cell_w, cell_h = skin.cell
    cx = cell_w / 2
    cy = cell_h - eh / 2
    rx, ry = ew / 2, eh / 2
    ys, xs = np.mgrid[0:cell_h, 0:cell_w].astype(np.float64)
    offs = (np.arange(SS) + 0.5) / SS
    sx = xs[..., None, None] + offs[None, None, None, :]
    sy = ys[..., None, None] + offs[None, None, :, None]
    u, v = np.broadcast_arrays((sx - cx) / rx, (sy - cy) / ry)
    inside = u * u + v * v <= 1
    coverage = inside.mean(axis=(2, 3))

    # Turn the surface, not the light.
    c, s = math.cos(angle), math.sin(angle)
    su = u * c + v * s
    sv = -u * s + v * c
    half = size / 2
    texel = _sample(master, su * half * 0.97 + half, sv * half * 0.97 + half)
    total = (texel * inside[..., None]).sum(axis=(2, 3))
    pre = total / np.maximum(inside.sum(axis=(2, 3)), 1)[..., None]
    color = pre[..., :3] / np.maximum(pre[..., 3:4], 1e-6)
    if skin.pattern is not None:
        color = apply_pattern(color, skin.pattern, su, sv, inside)

    pu = (xs + 0.5 - cx) / rx
    pv = (ys + 0.5 - cy) / ry
    r = np.sqrt(pu * pu + pv * pv)
    k = np.where(r > 0.97, 0.97 / np.maximum(r, 1e-6), 1.0)
    pu, pv = pu * k, pv * k
    pz = np.sqrt(np.clip(1 - pu * pu - pv * pv, 0, 1))
    normal = np.dstack([pu, pv, pz])
    diffuse = normal @ LIGHT
    spec = normal @ HALF
    if skin.metal is not None:
        return Cell(mirror(normal, skin.metal), coverage >= 0.5, diffuse, spec,
                    (cx, cy, rx, ry, angle))
    lit = color * band(diffuse, skin)[..., None]
    if skin.glow:
        bright = np.clip((color.max(axis=2) - 0.55) / 0.3, 0, 1)
        lit = lit * (1 - bright[..., None]) + color * bright[..., None]
    cool = np.array([0.84, 0.86, 1.0])
    warm = np.array([1.05, 1.0, 0.9])
    lit = np.where((diffuse < 0.1)[..., None], lit * cool, lit)
    lit = np.where((diffuse >= 0.74)[..., None], np.clip(lit * warm, 0, 1), lit)
    return Cell(np.clip(lit, 0, 1), coverage >= 0.5, diffuse, spec, (cx, cy, rx, ry, angle))


def apply_pattern(color, pattern, su, sv, inside):
    """Scales or perforations in surface coordinates, so they turn too."""
    if pattern == 'scales':
        f = np.mod((su + sv) * 4.2, 1.0)
        g = np.mod((su - sv) * 4.2, 1.0)
        line = np.minimum(np.minimum(f, 1 - f), np.minimum(g, 1 - g)) < 0.13
        lit = (f < 0.45) & (g > 0.55)  # the upper edge of each scale
        tones = np.where(line[..., None], np.array([0.03, 0.03, 0.03]),
                         np.where(lit[..., None], np.array([0.3, 0.28, 0.23]),
                                  np.array([0.13, 0.12, 0.11])))
        weight = inside[..., None].astype(np.float64)
        total = (tones * weight).sum(axis=(2, 3))
        return np.clip(total / np.maximum(weight.sum(axis=(2, 3)), 1), 0, 1)
    else:
        d = 0.25
        row = d * 0.866
        best = np.full(su.shape, 9.0)
        j0 = np.round(sv / row)
        for dj in (-1, 0, 1):
            j = j0 + dj
            shift = np.mod(j, 2) * d / 2
            i = np.round((su - shift) / d)
            for di in (-1, 0, 1):
                px = (i + di) * d + shift
                py = j * row
                best = np.minimum(best, np.hypot(su - px, sv - py))
        hole = best < 0.08
        tone = np.where(hole, 0.28, 1.0)
    weight = inside.astype(np.float64)
    mean = (tone * weight).sum(axis=(2, 3)) / np.maximum(weight.sum(axis=(2, 3)), 1)
    return np.clip(color * mean[..., None], 0, 1)


def mirror(normal: np.ndarray, tones) -> np.ndarray:
    """What a polished ball reflects: sky above a dark horizon line, ground
    below; it stays put while the ball turns."""
    sky_low, sky_high, horizon, ground_near, ground_far = (np.array(t) for t in tones)
    nx, ny, nz = normal[..., 0], normal[..., 1], normal[..., 2]
    up = -(2 * nz * ny)  # the reflected ray's height, +1 straight up
    # The horizon sits a little below the middle, tilted by the light.
    up = up + 0.12 + 0.18 * nx
    out = np.zeros(normal.shape)
    sky = up > 0.06
    k = np.clip(up / 0.9, 0, 1)[..., None]
    out = np.where(sky[..., None], sky_low * (1 - k) + sky_high * k, out)
    line = (up <= 0.06) & (up > -0.12)
    out = np.where(line[..., None], horizon, out)
    g = np.clip(-up / 0.9, 0, 1)[..., None]
    ground = up <= -0.12
    out = np.where(ground[..., None], ground_near * (1 - g) + ground_far * g, out)
    # Darker toward the rim, where it reflects less.
    rim = np.clip((1 - nz) * 1.4 - 0.5, 0, 0.45)[..., None]
    return np.clip(out * (1 - rim), 0, 1)


def band(diffuse: np.ndarray, skin: Skin) -> np.ndarray:
    """Four flat light bands, from the shadow crescent to the lit side."""
    bands = [(-9, 0.52), (0.1, 0.72), (0.42, 0.9), (0.74, 1.06)]
    shade = np.zeros_like(diffuse)
    for limit, value in bands:
        shade = np.where(diffuse >= limit, value, shade)
    return shade


def despeckle(index: np.ndarray, solid: np.ndarray, palette: np.ndarray,
              rounds: int = 1) -> np.ndarray:
    """Replaces lone pixels that match none of their four neighbours, except
    sparks brighter than all of them, such as stars."""
    out = index.copy()
    lum = palette @ np.array([0.299, 0.587, 0.114])
    h, w = index.shape
    for _ in range(rounds):
        src = out.copy()
        for y in range(h):
            for x in range(w):
                if not solid[y, x]:
                    continue
                around = [src[y + dy, x + dx] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                          if 0 <= x + dx < w and 0 <= y + dy < h and solid[y + dy, x + dx]]
                if len(around) < 3 or src[y, x] in around:
                    continue
                if lum[src[y, x]] > max(lum[a] for a in around) + 0.25:
                    continue
                values, counts = np.unique(around, return_counts=True)
                out[y, x] = values[counts.argmax()]
    return out


def pixel_line(points: np.ndarray) -> list[tuple[int, int]]:
    """The pixels along [points], one pixel thick without L-shaped corners."""
    pixels: list[tuple[int, int]] = []
    for x, y in points:
        p = (int(math.floor(x)), int(math.floor(y)))
        if not pixels or pixels[-1] != p:
            if pixels and abs(pixels[-1][0] - p[0]) + abs(pixels[-1][1] - p[1]) > 2:
                # A gap in the samples: start a new run.
                pass
            pixels.append(p)
    clean: list[tuple[int, int]] = []
    for i, p in enumerate(pixels):
        if 0 < i < len(pixels) - 1 and clean:
            a, b = clean[-1], pixels[i + 1]
            if abs(a[0] - b[0]) == 1 and abs(a[1] - b[1]) == 1:
                continue  # a corner pixel between two diagonal neighbours
        clean.append(p)
    return clean


def finish(cell: Cell, index: np.ndarray, palette: np.ndarray, skin: Skin,
           seam_tones: tuple[np.ndarray, np.ndarray]) -> np.ndarray:
    """Seams, shine and outline on a palette-reduced cell; float RGBA."""
    rgb = palette[index].copy()
    solid = cell.solid
    pad = np.pad(solid, 1)
    edge = solid & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    cx, cy, rx, ry, angle = cell.geometry
    lit_seam, dark_seam = seam_tones
    cell_w, cell_h = skin.cell
    for line in seam_lines(skin):
        turned = _rotate(line, angle)
        points = np.stack([cx + turned[:, 0] * rx, cy + turned[:, 1] * ry], 1)
        for x, y in pixel_line(points):
            if 0 <= x < cell_w and 0 <= y < cell_h and solid[y, x] and not edge[y, x]:
                rgb[y, x] = lit_seam if cell.diffuse[y, x] >= 0.42 or skin.seam_glow else dark_seam
    if skin.stars:
        turned = _rotate(star_points(skin), angle)
        for x, y in turned:
            px, py = int(cx + x * rx), int(cy + y * ry)
            if 0 <= px < cell_w and 0 <= py < cell_h and solid[py, px] and not edge[py, px]:
                rgb[py, px] = (0.95, 0.95, 1.0) if cell.diffuse[py, px] > 0.1 else (0.62, 0.7, 0.95)
    # The specular halo, tinted like the light; the white core comes last.
    metal = skin.metal is not None
    halo = (cell.spec >= (0.975 if metal else 0.982)) & ~edge
    rgb = np.where(halo[..., None], rgb + (np.array(skin.shine) - rgb) * 0.45, rgb)
    # Outline in dark tones of the colours it borders, lighter on the lit side.
    factor = 0.3 + 0.2 * np.clip(cell.diffuse, 0, 1)
    dark = rgb * factor[..., None] * np.array([0.92, 0.86, 1.0]) + np.array([0.02, 0.01, 0.05])
    rgb = np.where(edge[..., None], dark, rgb)
    return np.dstack([np.clip(rgb, 0, 1), solid.astype(np.float64)])


def shine_core(cell: Cell, rgba: np.ndarray, skin: Skin) -> np.ndarray:
    """Puts the near-white centre of the specular spot on a snapped cell."""
    solid = cell.solid
    pad = np.pad(solid, 1)
    edge = solid & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    core = (cell.spec >= (0.993 if skin.metal is not None else 0.996)) & ~edge
    out = rgba.copy()
    out[core, :3] = np.array([1.0, 1.0, 1.0]) * 0.25 + np.array(skin.shine) * 0.75
    return out


# ── palette ────────────────────────────────────────────────────────────────

WEIGHTS = np.array([0.3, 0.59, 0.11]) * 3


def make_palette(colors: np.ndarray, count: int) -> np.ndarray:
    strip = Image.fromarray((colors[None, :, :] * 255).round().astype(np.uint8), 'RGB')
    reduced = strip.quantize(colors=count, method=Image.Quantize.MEDIANCUT,
                             kmeans=16, dither=Image.Dither.NONE)
    used = sorted(set(np.asarray(reduced).ravel().tolist()))
    flat = reduced.getpalette()
    return np.array([flat[i * 3:i * 3 + 3] for i in used], dtype=np.float64) / 255


def nearest(rgb: np.ndarray, palette: np.ndarray) -> np.ndarray:
    d = (((rgb[..., None, :] - palette[None, None, :, :]) ** 2) * WEIGHTS).sum(axis=-1)
    return d.argmin(axis=-1)


def snap(cells: list[np.ndarray], count: int) -> list[np.ndarray]:
    """Reduces finished cells to one shared palette of [count] colours."""
    opaque = np.concatenate([c[c[..., 3] > 0.5][:, :3] for c in cells])
    palette = make_palette(opaque, count)
    return [np.dstack([palette[nearest(c[..., :3], palette)], c[..., 3:4]]) for c in cells]


def to_image(cell: np.ndarray) -> Image.Image:
    rgba = np.zeros(cell.shape[:2] + (4,), dtype=np.uint8)
    rgba[..., :3] = (cell[..., :3] * 255).round().astype(np.uint8)
    rgba[..., 3] = np.where(cell[..., 3] > 0.5, 255, 0)
    rgba[rgba[..., 3] == 0] = 0
    return Image.fromarray(rgba, 'RGBA')


# ── wings ──────────────────────────────────────────────────────────────────

# Both wings in one cell; the ball's centre sits on the pixel corner at
# (WING_W / 2, WING_BALL_Y).
WING_W, WING_H = 66, 34
WING_BALL_Y = 18
# How far the wings are raised in each flap, in radians.
WING_FLAPS = [0.4, 0.12, -0.25, 0.05]
# Feathers from the back to the front (centre, half axes, angle) and the
# covert over their roots, measured from the shoulder with y up.
FEATHERS = [
    (12.0, 5.4, 8.6, 2.4, 30),
    (10.8, 2.0, 8.2, 2.4, 11),
    (9.0, -1.2, 7.0, 2.3, -9),
    (7.0, -3.6, 5.6, 2.2, -28),
]
COVERT = (5.0, 3.0, 6.0, 3.6, 18)
FEATHER_TONES = {
    'outline': (0.36, 0.23, 0.1),
    'line': (0.72, 0.61, 0.45),
    'light': (1.0, 0.97, 0.89),
    'shade': (0.89, 0.84, 0.73),
}


def _ellipse(xs, ys, shape, flap):
    cx, cy, ax, ay, degrees = shape
    c, s = math.cos(flap), math.sin(flap)
    ox, oy = cx * c - cy * s, cx * s + cy * c
    angle = math.radians(degrees) + flap
    dx, dy = xs - ox, ys - oy
    u = dx * math.cos(angle) + dy * math.sin(angle)
    v = -dx * math.sin(angle) + dy * math.cos(angle)
    return (u / ax) ** 2 + (v / ay) ** 2 <= 1


def render_wing(flap: float) -> np.ndarray:
    """The right wing, raised by [flap], in a 26 x 34 cell with its shoulder
    at (1.5, 19.5). Each feather is outlined where a nearer one overlaps."""
    width, height = 26, 34
    ys, xs = np.mgrid[0:height, 0:width].astype(np.float64)
    lx = xs + 0.5 - 1.5
    ly = -(ys + 0.5 - 19.5)
    ids = np.full((height, width), -1)
    for i, feather in enumerate(FEATHERS):
        ids = np.where(_ellipse(lx, ly, feather, flap), i, ids)
    covert = len(FEATHERS)
    ids = np.where(_ellipse(lx, ly, COVERT, flap), covert, ids)
    out = np.zeros((height, width, 4))
    for y in range(height):
        for x in range(width):
            i = ids[y, x]
            if i < 0:
                continue
            around = [ids[y + dy, x + dx] if 0 <= x + dx < width and 0 <= y + dy < height else -1
                      for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            if -1 in around:
                tone = 'outline'
            elif i != covert and any(n > i for n in around):
                tone = 'line'
            elif i == covert or i % 2 == 0:
                tone = 'light'
            else:
                tone = 'shade'
            out[y, x, :3] = FEATHER_TONES[tone]
            out[y, x, 3] = 1
    return out


def render_wings(flap: float) -> np.ndarray:
    """Both wings around the ball, mirrored, in a WING_W x WING_H cell."""
    right = render_wing(flap)
    left = right[:, ::-1]
    out = np.zeros((WING_H, WING_W, 4))
    # Shoulders a pixel and a half below the ball's centre, 7 pixels inside
    # its silhouette, where the ball hides them.
    top = WING_BALL_Y - 18
    out[top:top + 34, WING_W // 2 + 7:WING_W // 2 + 33] = right
    out[top:top + 34, WING_W // 2 - 33:WING_W // 2 - 7] = left
    return out


# ── output ─────────────────────────────────────────────────────────────────


def build(name: str) -> None:
    skin = SKINS[name]
    if skin.leather:
        master = leather_master(skin)
    elif skin.source is None:
        master = golden_master(skin)
    else:
        master = load_master(skin)
    shaded = []
    for ew, eh in skin.squash:
        for frame in range(FRAMES):
            shaded.append(shade_cell(master, skin, frame * 2 * math.pi / FRAMES, ew, eh))
    # One palette for the surface of every cell keeps the frames steady.
    surface = np.concatenate([c.color[c.solid] for c in shaded])
    palette = make_palette(surface, skin.colors)
    seam = np.array(skin.seam)
    tones = (seam, seam * (np.array([0.78, 0.8, 0.92]) if not skin.seam_glow else 1.0))
    if not skin.seam_glow:
        tones = (seam, seam * 0.62 + np.array([0.0, 0.0, 0.03]))
    cells = []
    for c in shaded:
        index = nearest(c.color, palette)
        if skin.pattern is None:
            index = despeckle(index, c.solid, palette)
        cells.append(finish(c, index, palette, skin, tones))
    cells = snap(cells, skin.colors + 7)
    cells = [shine_core(c, rgba, skin) for c, rgba in zip(shaded, cells)]
    cell_w, cell_h = skin.cell
    sheet = Image.new('RGBA', (cell_w * FRAMES, cell_h * len(skin.squash)))
    for i, cell in enumerate(cells):
        sheet.paste(to_image(cell), ((i % FRAMES) * cell_w, (i // FRAMES) * cell_h))
    sheet.save(os.path.join(OUT, f'{name}.png'), optimize=True)

    if not skin.icon:
        return
    icon = to_image(cells[0])
    if skin.wings:
        wings = [render_wings(flap) for flap in WING_FLAPS]
        strip = Image.new('RGBA', (WING_W * len(wings), WING_H))
        for i, cell in enumerate(wings):
            strip.paste(to_image(cell), (i * WING_W, 0))
        strip.save(os.path.join(OUT, f'{name}_wings.png'), optimize=True)
        canvas = to_image(wings[1])
        canvas.alpha_composite(icon, (WING_W // 2 - CELL_W // 2, WING_BALL_Y - CELL_H // 2))
        icon = canvas
    else:
        square = Image.new('RGBA', (CELL_W, CELL_W))
        square.alpha_composite(icon, (0, (CELL_W - CELL_H) // 2))
        icon = square
    icon = icon.resize((icon.width * ICON_SCALE, icon.height * ICON_SCALE), Image.NEAREST)
    icon.save(os.path.join(OUT, f'{name}_icon.png'), optimize=True)


def main(argv: list[str]) -> None:
    os.makedirs(OUT, exist_ok=True)
    for name in argv or SKINS:
        build(name)
        print('wrote', name)


if __name__ == '__main__':
    main(sys.argv[1:])
