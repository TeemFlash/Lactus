#!/usr/bin/env python3
"""The two Earths that collide over the Moon, drawn as 32-bit pixel art.

Writes assets/images/earth.png, our own; assets/images/other_earth.png, one
from another reality, mirrored, with violet seas under rust-red land, turning
the other way; and assets/images/impact.png, what happens where they meet.

Each Earth is FRAMES cells of CELL x CELL in COLUMNS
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
from dataclasses import dataclass

import numpy as np
from PIL import Image, ImageDraw

MASK = 'tool/data/earth_land.png'
MASK_W, MASK_H = 512, 256
FRAMES = 120
COLUMNS = 12
TILT = math.radians(23.4)
# Light from the upper left and a little in front, like the sun in the sky.
LIGHT = np.array([-0.62, -0.42, 0.66])
LIGHT = LIGHT / np.linalg.norm(LIGHT)

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16

Colour = tuple[int, int, int]


@dataclass(frozen=True)
class Planet:
    """One Earth: its file, its size and its colours, dark to light."""

    out: str
    diameter: int
    ocean: list[Colour]
    green: list[Colour]
    dry: list[Colour]
    tundra: list[Colour]
    ice: list[Colour]
    cloud: list[Colour]
    air: list[Colour]
    city: Colour
    glint: Colour
    mirrored: bool = False

    @property
    def cell(self) -> int:
        return self.diameter + 4


EARTH = Planet(
    out='assets/images/earth.png',
    diameter=84,
    ocean=[(10, 30, 86), (18, 56, 138), (30, 92, 182), (64, 140, 214)],
    green=[(22, 70, 40), (38, 112, 52), (74, 150, 64)],
    dry=[(112, 84, 46), (170, 132, 76), (214, 182, 116)],
    tundra=[(56, 72, 58), (96, 110, 88), (138, 150, 124)],
    ice=[(176, 196, 220), (232, 240, 250)],
    cloud=[(184, 196, 214), (250, 252, 255)],
    air=[(70, 140, 230), (150, 205, 255)],
    city=(255, 214, 120),
    glint=(196, 226, 255),
)
OTHER = Planet(
    out='assets/images/other_earth.png',
    diameter=66,
    ocean=[(40, 16, 74), (72, 32, 118), (108, 56, 160), (150, 96, 200)],
    green=[(92, 32, 34), (150, 56, 44), (200, 96, 62)],
    dry=[(120, 74, 44), (184, 126, 66), (232, 186, 110)],
    tundra=[(84, 58, 76), (132, 98, 112), (178, 144, 150)],
    ice=[(206, 186, 214), (248, 236, 246)],
    cloud=[(214, 188, 200), (255, 244, 240)],
    air=[(196, 96, 190), (255, 178, 214)],
    city=(120, 255, 224),
    glint=(244, 214, 255),
    mirrored=True,
)
NIGHT_SEA = (6, 10, 30)
NIGHT_LAND = (14, 18, 30)

# The impact, in the space round our Earth's middle.
IMPACT = 'assets/images/impact.png'
IMPACT_W, IMPACT_H = 200, 160
IMPACT_FRAMES, IMPACT_COLUMNS = 24, 6
# The middle of our Earth in an impact cell, and where the other one is
# from there.
IMPACT_AT = (142, 88)
OTHER_AT = (-61, -23)
HEAT = [(96, 18, 20), (176, 40, 20), (238, 96, 24), (255, 176, 56),
        (255, 236, 150), (255, 255, 240)]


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


def draw_planet(planet: Planet) -> None:
    land = np.asarray(Image.open(MASK).convert('L')) > 127
    if planet.mirrored:
        land = land[:, ::-1]
    cell = planet.cell
    turn = -1 if planet.mirrored else 1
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

    radius = planet.diameter / 2
    ys, xs = np.mgrid[0:cell, 0:cell].astype(np.float64)
    dx = (xs + 0.5 - cell / 2) / radius
    dy = (ys + 0.5 - cell / 2) / radius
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
    sheet = np.zeros((rows * cell, COLUMNS * cell, 4), dtype=np.uint8)
    for f in range(FRAMES):
        spin = f / FRAMES * 360 * turn
        col = ((lon0 + spin + 180) % 360 / 360 * MASK_W).astype(int) % MASK_W
        # Clouds drift a little faster than the ground.
        cloud_col = ((lon0 + spin * 1.18 + 180) % 360 / 360 * MASK_W).astype(int) % MASK_W
        is_land = land[row, col]
        latitude = np.abs(lat_rows[row])
        wet = climate[row, col]
        light = shade + (dither - 0.5) * 0.16
        level = np.where(light > 0.62, 2, np.where(light > 0.3, 1, 0))
        day = light > 0.02

        rgb = np.zeros((cell, cell, 3), dtype=np.uint8)
        sea = np.array(planet.ocean)[np.clip(level + 1, 0, 3)]
        sea = np.where((level == 0)[..., None], np.array(planet.ocean)[1], sea)
        rgb[:] = sea

        green = np.array(planet.green)[level]
        dry = np.array(planet.dry)[level]
        tundra = np.array(planet.tundra)[level]
        ice = np.array(planet.ice)[np.minimum(level, 1)]
        desert = (latitude > 14) & (latitude < 36) & (wet < 0.56)
        cold = latitude > 56
        polar = latitude > 70
        ground = np.where(desert[..., None], dry, green)
        ground = np.where(cold[..., None], tundra, ground)
        ground = np.where(polar[..., None], ice, ground)
        rgb = np.where(is_land[..., None], ground, rgb)
        # Sea ice near the poles.
        rgb = np.where(((np.abs(lat) > 76) & ~is_land)[..., None],
                       np.array(planet.ice)[np.minimum(level, 1)], rgb)

        cover = clouds[row, cloud_col] + (streaks[row, cloud_col] - 0.5) * 0.35
        # Thick cloud is solid; its thin edges are dithered, so the clouds
        # read as wisps over the ground rather than more land.
        thick = cover > 0.66
        thin = (cover > 0.6) & ~thick & ((xs.astype(int) + ys.astype(int)) % 2 == 0)
        cloudy = thick | thin
        rgb = np.where((cloudy & day)[..., None],
                       np.array(planet.cloud)[(level >= 1).astype(int)], rgb)

        night = ~day
        dark = np.where(is_land, 1, 0)
        rgb = np.where(night[..., None],
                       np.where(dark[..., None], np.array(NIGHT_LAND), np.array(NIGHT_SEA)),
                       rgb)
        city = night & is_land & ~polar & (lights[row, col] > 0.93) & (light < -0.08)
        rgb = np.where(city[..., None], np.array(planet.city), rgb)
        rgb = np.where((glint & ~is_land & ~cloudy & day)[..., None], np.array(planet.glint), rgb)

        alpha = np.where(disc, 255, 0).astype(np.uint8)
        # The atmosphere glows on the lit edge only.
        lit_rim = rim & (shade > -0.25)
        air = np.where((shade > 0.25)[..., None], np.array(planet.air[1]), np.array(planet.air[0]))
        rgb = np.where(lit_rim[..., None], air, rgb)
        alpha = np.where(lit_rim, 255, alpha)

        y0 = (f // COLUMNS) * cell
        x0 = (f % COLUMNS) * cell
        sheet[y0:y0 + cell, x0:x0 + cell, :3] = rgb
        sheet[y0:y0 + cell, x0:x0 + cell, 3] = alpha
    Image.fromarray(sheet, 'RGBA').save(planet.out, optimize=True)
    print(f'wrote {planet.out}: {FRAMES} frames of {cell}x{cell}')


def draw_impact() -> None:
    """Where the two meet: a molten seam, cracks across both of them, a ring
    of dust thrown out sideways and pieces of crust flying off."""
    ex, ey = IMPACT_AT
    ox, oy = ex + OTHER_AT[0], ey + OTHER_AT[1]
    r1, r2 = EARTH.diameter / 2, OTHER.diameter / 2
    gap = math.hypot(*OTHER_AT)
    ux, uy = (ox - ex) / gap, (oy - ey) / gap
    # The seam crosses the line between the middles here.
    along = (gap * gap + r1 * r1 - r2 * r2) / (2 * gap)
    cx, cy = ex + ux * along, ey + uy * along
    half = math.sqrt(max(1.0, r1 * r1 - along * along))
    ys, xs = np.mgrid[0:IMPACT_H, 0:IMPACT_W].astype(np.float64)
    dither = BAYER[ys.astype(int) % 4, xs.astype(int) % 4]
    a = (xs - cx) * ux + (ys - cy) * uy
    b = -(xs - cx) * uy + (ys - cy) * ux
    on_earth = np.hypot(xs + 0.5 - ex, ys + 0.5 - ey) <= r1
    on_other = np.hypot(xs + 0.5 - ox, ys + 0.5 - oy) <= r2
    planets = on_earth | on_other
    heat = np.array(HEAT)
    rng = np.random.default_rng(11)

    # Cracks run from the seam over the ground, forking as they go.
    cracks: list[tuple[int, int, float, float]] = []

    def crack(x: float, y: float, angle: float, length: int, start: float) -> None:
        for step in range(length):
            angle += rng.normal(0, 0.28)
            x += math.cos(angle)
            y += math.sin(angle)
            cracks.append((round(x), round(y), start + step / 34, rng.random()))
            if step > 4 and length > 9 and rng.random() < 0.09:
                crack(x, y, angle + rng.choice([-0.8, 0.8]), length // 2,
                      start + step / 34)

    for side, count, reach in ((-1, 7, 30), (1, 6, 24)):
        for i in range(count):
            at = ((i + 0.5) / count * 2 - 1) * half * 0.86
            angle = math.atan2(uy * side, ux * side) + rng.normal(0, 0.45)
            crack(cx - uy * at, cy + ux * at, angle,
                  int(reach * (0.55 + rng.random() * 0.6)), 0.0)

    pieces = [
        dict(at=(rng.random() * 2 - 1) * half,
             lean=rng.normal(0, 0.55),
             side=rng.choice([-1, 1]),
             reach=26 + rng.random() * 44,
             size=int(rng.choice([1, 1, 1, 2, 2, 3])),
             phase=rng.random(),
             ours=rng.random() < 0.6)
        for _ in range(110)
    ]
    rows = math.ceil(IMPACT_FRAMES / IMPACT_COLUMNS)
    sheet = np.zeros((rows * IMPACT_H, IMPACT_COLUMNS * IMPACT_W, 4), dtype=np.uint8)
    for f in range(IMPACT_FRAMES):
        t = f / IMPACT_FRAMES
        beat = 0.5 + 0.5 * math.sin(t * math.tau)
        rgb = np.zeros((IMPACT_H, IMPACT_W, 3), dtype=np.uint8)
        alpha = np.zeros((IMPACT_H, IMPACT_W), dtype=np.uint8)

        # The ring of dust, seen nearly edge on, wider than the seam.
        for ring, (wide, thin) in enumerate(((half * 1.95, 9.0), (half * 1.5, 6.0))):
            q = (b / wide) ** 2 + (a / thin) ** 2
            band = (np.abs(q - 1) < 0.34 - ring * 0.04) & ~planets
            fade = 0.62 - ring * 0.14 + 0.1 * np.sin(b * 0.7 + t * math.tau * (1 + ring))
            show = band & (dither < fade * (1.25 - np.abs(b) / wide))
            rgb[show] = HEAT[2 + ring]
            alpha[show] = 200

        # Light falls on both faces beside the seam.
        glow = np.exp(-(np.abs(a) / 9.0)) * np.clip(1.15 - (b / (half * 1.25)) ** 2, 0, 1)
        lit = planets & (glow * (0.9 + 0.1 * beat) > dither * 0.8 + 0.1)
        rgb[lit] = heat[np.clip((glow[lit] * 4.2).astype(int), 0, 3)]
        alpha[lit] = np.clip(glow[lit] * 260, 90, 235).astype(np.uint8)

        for x, y, start, chance in cracks:
            if not (0 <= x < IMPACT_W and 0 <= y < IMPACT_H) or not planets[y, x]:
                continue
            tone = 4.4 - start * 3.4 + math.sin((t - start * 1.5 + chance * 0.1) * math.tau) * 0.8
            rgb[y, x] = HEAT[int(np.clip(tone, 1, 4))]
            alpha[y, x] = 255

        # The seam itself, a jagged white-hot line that swells and sinks.
        wave = (np.sin(b * 0.9 + t * math.tau) + np.sin(b * 0.37 - t * math.tau * 2)) * 0.7
        taper = np.clip(1 - (b / (half + 3)) ** 2, 0, 1)
        width = (3.2 + 0.8 * beat) * np.sqrt(taper) + wave * taper * 0.6
        off = np.abs(a - np.sin(b * 0.55) * 0.9)
        for scale, tone in ((1.7, 2), (1.25, 3), (0.8, 4), (0.42, 5)):
            hot = (off < width * scale) & (taper > 0)
            rgb[hot] = HEAT[tone]
            alpha[hot] = 255

        for piece in pieces:
            life = (t + piece['phase']) % 1
            far = piece['reach'] * (1 - (1 - life) ** 1.7)
            # Out along the seam, past its ends, spreading sideways.
            end = math.copysign(half * 0.75, piece['at']) * (0.7 + 0.3 * abs(piece['at']) / half)
            out = end + math.copysign(far, piece['at'])
            push = math.sin(piece['lean']) * far
            x = round(cx - uy * out + ux * push)
            y = round(cy + ux * out + uy * push)
            size = piece['size'] if life < 0.7 else max(1, piece['size'] - 1)
            if life > 0.9 and (f + size) % 2:
                continue
            cool = min(5, int(life * 6.5))
            for j in range(size):
                for i in range(size):
                    if not (0 <= x + i < IMPACT_W and 0 <= y + j < IMPACT_H):
                        continue
                    if cool < 3:
                        colour = HEAT[4 - cool]
                    elif i + j == 0:
                        colour = (120, 150, 120) if piece['ours'] else (176, 110, 104)
                    else:
                        colour = (58, 60, 76) if piece['ours'] else (74, 42, 66)
                    rgb[y + j, x + i] = colour
                    alpha[y + j, x + i] = 255

        y0 = (f // IMPACT_COLUMNS) * IMPACT_H
        x0 = (f % IMPACT_COLUMNS) * IMPACT_W
        sheet[y0:y0 + IMPACT_H, x0:x0 + IMPACT_W, :3] = rgb
        sheet[y0:y0 + IMPACT_H, x0:x0 + IMPACT_W, 3] = alpha
    Image.fromarray(sheet, 'RGBA').save(IMPACT, optimize=True)
    print(f'wrote {IMPACT}: {IMPACT_FRAMES} frames of {IMPACT_W}x{IMPACT_H}')


def main() -> None:
    if len(sys.argv) == 3 and sys.argv[1] == '--mask-from':
        mask_from_geojson(sys.argv[2])
    draw_planet(EARTH)
    draw_planet(OTHER)
    draw_impact()


if __name__ == '__main__':
    main()
