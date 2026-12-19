#!/usr/bin/env python3
"""The Earth that turns slowly over the Moon, drawn as 32-bit pixel art.

Writes assets/images/earth.png: FRAMES cells of CELL x CELL in COLUMNS
columns, one full turn of the planet. Oceans, land coloured by climate,
polar ice, clouds that drift a little faster than the ground, a day side lit
from the upper left like the rest of the game, a night side with city
lights, and a thin glow of atmosphere on the lit edge.

The coastlines come from tool/data/earth_land.png, an equirectangular land
mask (white is land) rasterised from Natural Earth's 1:110m land polygons,
which are in the public domain. To rebuild the mask from the GeoJSON:

  python3 tool/pixel_earth.py --mask-from ne_110m_land.geojson

Run from the repository root:  python3 tool/pixel_earth.py
"""

from __future__ import annotations

import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

MASK = 'tool/data/earth_land.png'
OUT = 'assets/images/earth.png'
MASK_W, MASK_H = 512, 256
FRAMES = 120
COLUMNS = 12
DIAMETER = 84
CELL = 88
TILT = math.radians(23.4)
# Light from the upper left and a little in front, like the sun in the sky.
LIGHT = np.array([-0.62, -0.42, 0.66])
LIGHT = LIGHT / np.linalg.norm(LIGHT)

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16

OCEAN = [(10, 30, 86), (18, 56, 138), (30, 92, 182), (64, 140, 214)]
GREEN = [(22, 70, 40), (38, 112, 52), (74, 150, 64)]
DRY = [(112, 84, 46), (170, 132, 76), (214, 182, 116)]
TUNDRA = [(56, 72, 58), (96, 110, 88), (138, 150, 124)]
ICE = [(176, 196, 220), (232, 240, 250)]
CLOUD = [(184, 196, 214), (250, 252, 255)]
NIGHT_SEA = (6, 10, 30)
NIGHT_LAND = (14, 18, 30)
CITY = (255, 214, 120)
AIR = [(70, 140, 230), (150, 205, 255)]
GLINT = (196, 226, 255)


def mask_from_geojson(path: str) -> None:
    """Rasterises land polygons onto the equirectangular mask."""
    with open(path) as handle:
        data = json.load(handle)
    image = Image.new('L', (MASK_W, MASK_H), 0)
    draw = ImageDraw.Draw(image)

    def ring(points):
        return [((lon + 180) / 360 * MASK_W, (90 - lat) / 180 * MASK_H)
                for lon, lat in points]

    for feature in data['features']:
        geometry = feature['geometry']
        polygons = (geometry['coordinates'] if geometry['type'] == 'MultiPolygon'
                    else [geometry['coordinates']])
        for polygon in polygons:
            draw.polygon(ring(polygon[0]), fill=255)
            for hole in polygon[1:]:
                draw.polygon(ring(hole), fill=0)
    os.makedirs(os.path.dirname(MASK), exist_ok=True)
    image.convert('1').save(MASK, optimize=True)
    print('wrote', MASK)


def value_noise(width: int, height: int, cells: int, seed: int) -> np.ndarray:
    """Smooth noise in 0..1 that wraps around in longitude."""
    rng = np.random.default_rng(seed)
    grid = rng.random((cells // 2 + 1, cells))
    ys = np.linspace(0, cells // 2, height, endpoint=False)
    xs = np.linspace(0, cells, width, endpoint=False)
    y0 = np.floor(ys).astype(int)
    x0 = np.floor(xs).astype(int)
    fy = (ys - y0)[:, None]
    fx = (xs - x0)[None, :]
    fy = fy * fy * (3 - 2 * fy)
    fx = fx * fx * (3 - 2 * fx)
    y1 = np.minimum(y0 + 1, cells // 2)
    x1 = (x0 + 1) % cells
    a = grid[y0][:, x0]
    b = grid[y0][:, x1]
    c = grid[y1][:, x0]
    d = grid[y1][:, x1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fractal(width: int, height: int, seed: int,
            octaves: tuple = (6, 12, 24, 48)) -> np.ndarray:
    total = np.zeros((height, width))
    weight = 0.0
    for octave, cells in enumerate(octaves):
        w = 0.5 ** octave
        total += value_noise(width, height, cells, seed + octave) * w
        weight += w
    return total / weight


def main() -> None:
    if len(sys.argv) == 3 and sys.argv[1] == '--mask-from':
        mask_from_geojson(sys.argv[2])
    land = np.asarray(Image.open(MASK).convert('L')) > 127
    lat_rows = 90 - (np.arange(MASK_H) + 0.5) / MASK_H * 180
    climate = fractal(MASK_W, MASK_H, 7)
    clouds = fractal(MASK_W, MASK_H, 21, (16, 32, 64, 128))
    streaks = fractal(MASK_W, MASK_H, 33, (24, 48, 96))
    # Cloud belts: storms along the equator and the mid-latitudes, clear
    # skies over the subtropical deserts.
    belts = np.interp(np.abs(lat_rows), [0, 8, 22, 45, 60, 80, 90],
                      [0.06, 0.03, -0.1, 0.06, 0.05, -0.04, -0.1])[:, None]
    clouds = clouds + belts
    lights = np.random.default_rng(5).random((MASK_H, MASK_W))

    radius = DIAMETER / 2
    ys, xs = np.mgrid[0:CELL, 0:CELL].astype(np.float64)
    dx = (xs + 0.5 - CELL / 2) / radius
    dy = (ys + 0.5 - CELL / 2) / radius
    rho2 = dx * dx + dy * dy
    disc = rho2 <= 1
    nz = np.sqrt(np.clip(1 - rho2, 0, 1))
    shade = dx * LIGHT[0] + dy * LIGHT[1] + nz * LIGHT[2]
    # The axis leans to the right, like a globe on a desk.
    tx = dx * math.cos(TILT) + dy * math.sin(TILT)
    ty = -dx * math.sin(TILT) + dy * math.cos(TILT)
    lat = np.degrees(np.arcsin(np.clip(-ty, -1, 1)))
    lon0 = np.degrees(np.arctan2(tx, nz))
    row = np.clip(((90 - lat) / 180 * MASK_H).astype(int), 0, MASK_H - 1)
    dither = BAYER[ys.astype(int) % 4, xs.astype(int) % 4]
    rim = (rho2 > 1) & (rho2 <= ((radius + 1.6) / radius) ** 2)
    # Where the sun's reflection sits on the sea.
    glint = (dx + 0.36) ** 2 + (dy + 0.27) ** 2 < 0.005

    rows = math.ceil(FRAMES / COLUMNS)
    sheet = np.zeros((rows * CELL, COLUMNS * CELL, 4), dtype=np.uint8)
    for f in range(FRAMES):
        spin = f / FRAMES * 360
        col = ((lon0 + spin + 180) % 360 / 360 * MASK_W).astype(int) % MASK_W
        # Clouds drift a little faster than the ground.
        cloud_col = ((lon0 + spin * 1.18 + 180) % 360 / 360 * MASK_W).astype(int) % MASK_W
        is_land = land[row, col]
        latitude = np.abs(lat_rows[row])
        wet = climate[row, col]
        light = shade + (dither - 0.5) * 0.16
        level = np.where(light > 0.62, 2, np.where(light > 0.3, 1, 0))
        day = light > 0.02

        rgb = np.zeros((CELL, CELL, 3), dtype=np.uint8)
        sea = np.array(OCEAN)[np.clip(level + 1, 0, 3)]
        sea = np.where((level == 0)[..., None], np.array(OCEAN)[1], sea)
        rgb[:] = sea

        green = np.array(GREEN)[level]
        dry = np.array(DRY)[level]
        tundra = np.array(TUNDRA)[level]
        ice = np.array(ICE)[np.minimum(level, 1)]
        desert = (latitude > 14) & (latitude < 36) & (wet < 0.56)
        cold = latitude > 56
        polar = latitude > 70
        ground = np.where(desert[..., None], dry, green)
        ground = np.where(cold[..., None], tundra, ground)
        ground = np.where(polar[..., None], ice, ground)
        rgb = np.where(is_land[..., None], ground, rgb)
        # Sea ice near the poles.
        rgb = np.where(((np.abs(lat) > 76) & ~is_land)[..., None],
                       np.array(ICE)[np.minimum(level, 1)], rgb)

        cover = clouds[row, cloud_col] + (streaks[row, cloud_col] - 0.5) * 0.35
        # Thick cloud is solid; its thin edges are dithered, so the clouds
        # read as wisps over the ground rather than more land.
        thick = cover > 0.66
        thin = (cover > 0.6) & ~thick & ((xs.astype(int) + ys.astype(int)) % 2 == 0)
        cloudy = thick | thin
        rgb = np.where((cloudy & day)[..., None],
                       np.array(CLOUD)[(level >= 1).astype(int)], rgb)

        night = ~day
        dark = np.where(is_land, 1, 0)
        rgb = np.where(night[..., None],
                       np.where(dark[..., None], np.array(NIGHT_LAND), np.array(NIGHT_SEA)),
                       rgb)
        city = night & is_land & ~polar & (lights[row, col] > 0.93) & (light < -0.08)
        rgb = np.where(city[..., None], np.array(CITY), rgb)
        rgb = np.where((glint & ~is_land & ~cloudy & day)[..., None], np.array(GLINT), rgb)

        alpha = np.where(disc, 255, 0).astype(np.uint8)
        # The atmosphere glows on the lit edge only.
        lit_rim = rim & (shade > -0.25)
        air = np.where((shade > 0.25)[..., None], np.array(AIR[1]), np.array(AIR[0]))
        rgb = np.where(lit_rim[..., None], air, rgb)
        alpha = np.where(lit_rim, 255, alpha)

        y0 = (f // COLUMNS) * CELL
        x0 = (f % COLUMNS) * CELL
        sheet[y0:y0 + CELL, x0:x0 + CELL, :3] = rgb
        sheet[y0:y0 + CELL, x0:x0 + CELL, 3] = alpha
    Image.fromarray(sheet, 'RGBA').save(OUT, optimize=True)
    print(f'wrote {OUT}: {FRAMES} frames of {CELL}x{CELL}')


if __name__ == '__main__':
    main()
