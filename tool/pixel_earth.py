#!/usr/bin/env python3
"""The two Earths that collide over the Moon, drawn as 32-bit pixel art.

Writes assets/images/earth.png, our own; assets/images/other_earth.png, one
from another reality, mirrored, with violet seas under rust-red land, turning
the other way; assets/images/impact.png, what happens where they meet; and
assets/images/shards.png, the pieces that break off and float around.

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
# First the crash, played once while the other Earth sinks in; then what is
# left of it, a slow loop.
CRASH_FRAMES, REST_FRAMES, IMPACT_COLUMNS = 20, 24, 8
# The middle of our Earth in an impact cell, and where the other one is
# from there.
IMPACT_AT = (142, 88)
OTHER_AT = (-61, -23)

SHARDS = 'assets/images/shards.png'
SHARD_CELL, SHARD_KINDS, SHARD_TURNS = 24, 14, 16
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
    """Where the two meet. The crash: a flash, a molten seam that grows as
    the other Earth sinks in, cracks that run over both and a ring of light.
    Then the rest: the seam smoulders between broken plates."""
    ex, ey = IMPACT_AT
    r1, r2 = EARTH.diameter / 2, OTHER.diameter / 2
    last = math.hypot(*OTHER_AT)
    ux, uy = OTHER_AT[0] / last, OTHER_AT[1] / last
    ys, xs = np.mgrid[0:IMPACT_H, 0:IMPACT_W].astype(np.float64)
    dither = BAYER[ys.astype(int) % 4, xs.astype(int) % 4]
    heat = np.array(HEAT)
    rng = np.random.default_rng(11)
    along_last = (last * last + r1 * r1 - r2 * r2) / (2 * last)
    half_last = math.sqrt(r1 * r1 - along_last * along_last)
    mx, my = ex + ux * along_last, ey + uy * along_last

    # Cracks run from the seam over the ground, forking as they go.
    cracks: list[tuple[int, int, float, float]] = []

    def crack(x: float, y: float, angle: float, length: int, start: float) -> None:
        for step in range(length):
            angle += rng.normal(0, 0.24)
            x += math.cos(angle)
            y += math.sin(angle)
            cracks.append((round(x), round(y), start + step / 44, rng.random()))
            if step > 4 and length > 9 and rng.random() < 0.06:
                crack(x, y, angle + rng.choice([-0.8, 0.8]), length // 2,
                      start + step / 44)

    for side, count, reach in ((-1, 6, 38), (1, 5, 28)):
        for i in range(count):
            at = ((i + 0.5) / count * 2 - 1) * half_last * 0.9
            angle = math.atan2(uy * side, ux * side) + rng.normal(0, 0.5)
            crack(mx - uy * at, my + ux * at, angle,
                  int(reach * (0.55 + rng.random() * 0.6)), 0.0)

    # Broken plates along the seam: each point belongs to the nearest seed.
    seeds = [(mx - uy * b + ux * a, my + ux * b + uy * a)
             for b in np.linspace(-half_last, half_last, 11)
             for a in (-13 + rng.normal(0, 2), -6 + rng.normal(0, 1.5),
                       6 + rng.normal(0, 1.5), 12 + rng.normal(0, 2))]
    far = np.stack([np.hypot(xs - x, ys - y) for x, y in seeds])
    order = np.sort(far, axis=0)
    gaps = order[1] - order[0] < 1.15
    plate = np.argmin(far, axis=0)
    tilt = rng.random(len(seeds))[plate]

    frames = CRASH_FRAMES + REST_FRAMES
    rows = math.ceil(frames / IMPACT_COLUMNS)
    sheet = np.zeros((rows * IMPACT_H, IMPACT_COLUMNS * IMPACT_W, 4), dtype=np.uint8)
    for f in range(frames):
        crash = f < CRASH_FRAMES
        grown = (f + 1) / CRASH_FRAMES if crash else 1.0
        t = 0.0 if crash else (f - CRASH_FRAMES) / REST_FRAMES
        ease = 1 - (1 - grown) ** 2
        # As far apart as MoonSky puts them.
        gap = r1 + r2 + (last - r1 - r2) * ease
        ox, oy = ex + ux * gap, ey + uy * gap
        along = (gap * gap + r1 * r1 - r2 * r2) / (2 * gap)
        cx, cy = ex + ux * along, ey + uy * along
        half = math.sqrt(max(4.0, r1 * r1 - along * along))
        a = (xs - cx) * ux + (ys - cy) * uy
        b = -(xs - cx) * uy + (ys - cy) * ux
        on_earth = np.hypot(xs + 0.5 - ex, ys + 0.5 - ey) <= r1
        on_other = np.hypot(xs + 0.5 - ox, ys + 0.5 - oy) <= r2
        planets = on_earth | on_other
        beat = 0.5 + 0.5 * math.sin(t * math.tau)
        rgb = np.zeros((IMPACT_H, IMPACT_W, 3), dtype=np.uint8)
        alpha = np.zeros((IMPACT_H, IMPACT_W), dtype=np.uint8)

        # A ring of light runs out from the seam and thins away.
        if crash:
            for start, thick in ((0.0, 2.2), (0.22, 1.2)):
                k = (grown - start) / 0.78
                if not 0 < k < 1:
                    continue
                wide, thin = 10 + 82 * k, 4 + 21 * k
                q = np.sqrt((b / wide) ** 2 + (a / thin) ** 2)
                band = np.abs(q - 1) * thin < thick * (1 - k) + 0.5
                show = band & ~planets & (dither < 1.35 * (1 - k))
                rgb[show] = HEAT[4 if k < 0.35 else (3 if k < 0.6 else 2)]
                alpha[show] = int(235 * (1 - k * 0.6))

        # Scorched, broken plates beside the seam.
        reach = 1 - (np.abs(a) / (15.0 * ease)) ** 1.5 - (b / (half * 1.12)) ** 4
        burnt = planets & (reach + (tilt - 0.5) * 0.5 > 0.12)
        tone = np.clip((reach * 2.2 + tilt * 1.4).astype(int), 0, 3)
        crust = np.array([(70, 44, 44), (54, 32, 34), (40, 22, 26), (86, 34, 26)])
        rgb[burnt] = crust[tone[burnt]]
        alpha[burnt] = 245
        # The upper left edge of each plate catches the light.
        lip = burnt & np.roll(np.roll(gaps, 1, 0), 1, 1) & ~gaps
        rgb[lip] = (128, 82, 70)
        # Lava shows between them, brightest at the seam.
        lava = burnt & gaps
        depth = np.clip((1.6 + reach * 2.6 + 0.5 * np.sin(
            t * math.tau + plate * 1.7)).astype(int), 0, 4)
        rgb[lava] = heat[depth[lava]]

        for x, y, start, chance in cracks:
            if not (0 <= x < IMPACT_W and 0 <= y < IMPACT_H) or not planets[y, x]:
                continue
            if start > grown * 1.25 - 0.2:
                continue
            fresh = max(0.0, 1.3 - (grown * 1.25 - start) * 1.4) if crash else 0.0
            value = 2.9 - start * 2.6 + fresh * 2 + math.sin(
                (t - start + chance * 0.2) * math.tau) * 0.6
            rgb[y, x] = HEAT[int(np.clip(value, 0, 4))]
            alpha[y, x] = 255
            if value > 2 and x + 1 < IMPACT_W and planets[y, x + 1] and not alpha[y, x + 1]:
                rgb[y, x + 1] = HEAT[0]
                alpha[y, x + 1] = 150

        # The seam itself, jagged, white hot at first and slowly breathing.
        taper = np.clip(1 - (b / (half + 2)) ** 2, 0, 1)
        blaze = 1 + 1.5 * (1 - grown) if crash else 0.92 + 0.12 * beat
        width = 3.0 * blaze * np.sqrt(taper) + 0.5 * np.sin(b * 0.9 + t * math.tau) * taper
        off = np.abs(a - np.sin(b * 0.55) * 1.1 - np.sin(b * 1.7) * 0.5)
        for scale, shade in ((1.45, 1), (1.1, 2), (0.75, 3), (0.42, 4), (0.2, 5)):
            hot = (off < width * scale) & (taper > 0)
            rgb[hot] = HEAT[shade]
            alpha[hot] = 255
        if crash and f < 7:
            # The flash of the first touch.
            glare = np.hypot(a, b * 0.8) / (6 + 5 * f) + dither * 0.5
            for limit, shade in ((1.0, 3), (0.75, 4), (0.5, 5)):
                bright = glare < limit * (1 - f / 9)
                rgb[bright] = HEAT[shade]
                alpha[bright] = 255

        y0 = (f // IMPACT_COLUMNS) * IMPACT_H
        x0 = (f % IMPACT_COLUMNS) * IMPACT_W
        sheet[y0:y0 + IMPACT_H, x0:x0 + IMPACT_W, :3] = rgb
        sheet[y0:y0 + IMPACT_H, x0:x0 + IMPACT_W, 3] = alpha
    Image.fromarray(sheet, 'RGBA').save(IMPACT, optimize=True)
    print(f'wrote {IMPACT}: {frames} frames of {IMPACT_W}x{IMPACT_H}')


def draw_shards() -> None:
    """Pieces of both Earths, one kind a row and one step of its turning a
    column: ground on the outside, layers of rock, still glowing within."""
    rng = np.random.default_rng(29)
    size = SHARD_CELL
    sheet = np.zeros((SHARD_KINDS * size, SHARD_TURNS * size, 4), dtype=np.uint8)
    noise = fractal(128, 128, 71, (16, 32, 64))
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float64)
    dither = BAYER[ys.astype(int) % 4, xs.astype(int) % 4]
    for kind in range(SHARD_KINDS):
        planet = EARTH if kind % 2 == 0 else OTHER
        radius = [10.5, 9.5, 8, 8, 7, 6.5, 6, 5.5, 5, 4.5, 4, 3.6, 3.2, 3][kind]
        corners = 7 + int(rng.integers(0, 3))
        turns = np.sort((np.arange(corners) + rng.uniform(-0.3, 0.3, corners))
                        / corners * math.tau)
        reach = radius * rng.uniform(0.62, 1.0, corners)
        shift = rng.integers(0, 64, 2)
        for step in range(SHARD_TURNS):
            spin = step / SHARD_TURNS * math.tau

            def inside(dx: float = 0, dy: float = 0) -> tuple:
                px, py = xs + 0.5 - size / 2 + dx, ys + 0.5 - size / 2 + dy
                u = px * math.cos(spin) + py * math.sin(spin)
                v = -px * math.sin(spin) + py * math.cos(spin)
                angle = np.arctan2(v, u) % math.tau
                rim = np.interp(angle, np.r_[turns, turns[0] + math.tau],
                                np.r_[reach, reach[0]], period=None)
                rim = np.where(angle < turns[0], np.interp(
                    angle + math.tau, np.r_[turns, turns[0] + math.tau],
                    np.r_[reach, reach[0]]), rim)
                return np.hypot(u, v) <= rim, u, v

            body, u, v = inside()
            lit = body & ~inside(-1, -1)[0]
            dark = body & ~inside(1, 1)[0]
            grain = noise[((v + 40 + shift[0]) * 2).astype(int) % 128,
                          ((u + 40 + shift[1]) * 2).astype(int) % 128]
            depth = (v / radius + 1) / 2 + (grain - 0.5) * 0.25
            shade = grain * 2.4 + (dither - 0.5) * 0.6
            rock = np.array([(150, 122, 104), (112, 86, 76), (78, 58, 56), (52, 38, 42)])
            rgb = rock[np.clip((shade + depth * 1.8).astype(int), 0, 3)]
            ground = depth < 0.3
            wet = grain < 0.5
            tone = np.clip((shade * 1.3).astype(int), 0, 2)
            rgb = np.where((ground & wet)[..., None], np.array(planet.ocean)[tone + 1], rgb)
            rgb = np.where((ground & ~wet)[..., None], np.array(planet.green)[tone], rgb)
            soil = (depth >= 0.3) & (depth < 0.4)
            rgb = np.where(soil[..., None], np.array(planet.dry)[0], rgb)
            glow = depth > 0.82
            rgb = np.where(glow[..., None],
                           np.array(HEAT)[np.clip((1 + shade).astype(int), 1, 3)], rgb)
            rgb = np.where(lit[..., None], np.minimum(255, rgb * 1.35 + 22), rgb)
            rgb = np.where((dark & ~glow)[..., None], rgb * 0.45, rgb)
            y0, x0 = kind * size, step * size
            sheet[y0:y0 + size, x0:x0 + size, :3] = rgb.astype(np.uint8)
            sheet[y0:y0 + size, x0:x0 + size, 3] = np.where(body, 255, 0)
    Image.fromarray(sheet, 'RGBA').save(SHARDS, optimize=True)
    print(f'wrote {SHARDS}: {SHARD_KINDS} pieces in {SHARD_TURNS} steps')


def main() -> None:
    if len(sys.argv) == 3 and sys.argv[1] == '--mask-from':
        mask_from_geojson(sys.argv[2])
    draw_planet(EARTH)
    draw_planet(OTHER)
    draw_impact()
    draw_shards()


if __name__ == '__main__':
    main()
