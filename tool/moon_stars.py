"""Projects the real sky for the Moon and writes lib/game/art/star_data.dart.

The stars are from the Hipparcos catalogue and the constellation figures and
the outlines of the Milky Way from d3-celestial (BSD 3-Clause, see
LICENSES.md). Download stars.6.json, constellations.lines.json and mw.json from
https://github.com/ofrohn/d3-celestial/tree/master/data into one folder, then:

    python3 tool/moon_stars.py FOLDER [preview.png]

From the Moon the constellations look the way they do from the Earth; only the
Earth itself hangs among them, always close to the ecliptic. Here it stands at
ecliptic longitude EARTH, in Aries by the border of Taurus, and the sky is
turned by TURN degrees, as Orion leans when it rises. The map is a
stereographic projection, which keeps the shapes of the constellations, in
degrees from the middle of the Earth: x to the right, y down.
"""

import json
import math
import sys
from pathlib import Path

EARTH = 45.0
TURN = 30.0
FAINTEST = 5.6
# The part of the sky a screen can show, in degrees from the Earth.
LEFT, RIGHT, UP, DOWN = -50, 21, -46, 100
# The Milky Way is kept on a grid of this many degrees.
STEP = 1.0
FIGURES = (
    "Ori Tau Per CMa Aur Ari Gem CMi Lep Tri And Cas Col Eri Mon Cet Psc Pup Lyn"
).split()

ROOT = Path(__file__).resolve().parent.parent


def vector(ra, dec):
    a, d = math.radians(ra), math.radians(dec)
    return (math.cos(d) * math.cos(a), math.cos(d) * math.sin(a), math.sin(d))


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def unit(a):
    n = math.sqrt(dot(a, a))
    return tuple(x / n for x in a)


def ecliptic(longitude):
    tilt = math.radians(23.4393)
    a = math.radians(longitude)
    return (
        math.cos(a),
        math.sin(a) * math.cos(tilt),
        math.sin(a) * math.sin(tilt),
    )


# The middle of the projection: between the Earth and Orion, so that neither
# is stretched much.
MIDDLE = vector(72, 5)
_EAST = unit(cross((0, 0, 1), MIDDLE))
_NORTH = cross(MIDDLE, _EAST)


def plane(v):
    """Degrees right and down of the middle, east to the left, turned."""
    k = 2 / (1 + dot(v, MIDDLE))
    x = -math.degrees(k * dot(v, _EAST))
    y = -math.degrees(k * dot(v, _NORTH))
    t = math.radians(TURN)
    return (
        x * math.cos(t) + y * math.sin(t),
        -x * math.sin(t) + y * math.cos(t),
    )


ORIGIN = plane(ecliptic(EARTH))


def project(v):
    if dot(v, MIDDLE) < -0.6:
        return None
    x, y = plane(v)
    return x - ORIGIN[0], y - ORIGIN[1]


def shown(p, margin=0):
    return (
        p is not None
        and LEFT - margin <= p[0] <= RIGHT + margin
        and UP - margin <= p[1] <= DOWN + margin
    )


def load(folder, name):
    return json.loads((Path(folder) / name).read_text())["features"]


def stars(folder):
    out = []
    for f in load(folder, "stars.6.json"):
        mag = f["properties"]["mag"]
        if mag > FAINTEST:
            continue
        p = project(vector(*f["geometry"]["coordinates"]))
        if shown(p):
            bv = f["properties"]["bv"]
            out.append((p[0], p[1], mag, float(bv) if bv else 0.6))
    return sorted(out, key=lambda s: s[2])


def figures(folder):
    out = {}
    for f in load(folder, "constellations.lines.json"):
        if f["id"] not in FIGURES:
            continue
        lines = out.setdefault(f["id"], [])
        for line in f["geometry"]["coordinates"]:
            points = [project(vector(*c)) for c in line]
            for a, b in zip(points, points[1:]):
                if shown(a, 6) or shown(b, 6):
                    lines.append((*a, *b))
    return {k: out[k] for k in FIGURES if out.get(k)}


def milky_way(folder):
    """How many of the five outlines, faint to bright, hold each cell."""
    from PIL import Image, ImageChops, ImageDraw

    scale = 4
    wide = round((RIGHT - LEFT) / STEP)
    high = round((DOWN - UP) / STEP)
    size = (wide * scale, high * scale)
    grid = [[0.0] * wide for _ in range(high)]
    for f in load(folder, "mw.json"):
        mask = Image.new("1", size)
        for polygon in f["geometry"]["coordinates"]:
            for ring in polygon:
                points = [project(vector(*c)) for c in ring]
                if any(p is None for p in points):
                    # Far round the sky: cut short, well off the screen.
                    points = [p for p in points if p is not None]
                if len(points) < 3:
                    continue
                shape = Image.new("1", size)
                ImageDraw.Draw(shape).polygon(
                    [
                        ((x - LEFT) / STEP * scale, (y - UP) / STEP * scale)
                        for x, y in points
                    ],
                    fill=1,
                )
                mask = ImageChops.logical_xor(mask, shape)
        small = mask.convert("L").resize((wide, high), Image.BOX)
        for y in range(high):
            for x in range(wide):
                grid[y][x] += small.getpixel((x, y)) / 255
    return ["".join(str(min(9, round(v * 1.8))) for v in row) for row in grid]


def main():
    folder = sys.argv[1]
    sky, lines, glow = stars(folder), figures(folder), milky_way(folder)
    out = [
        "// Made by tool/moon_stars.py; do not edit by hand.",
        "// Data (c) 2015 Olaf Frohn, d3-celestial, BSD 3-Clause: see LICENSES.md.",
        "",
        "/// The real stars round the Earth as seen from the Moon, brightest first:",
        "/// degrees right of and below the Earth's middle, magnitude, and colour",
        "/// (B-V: below 0 is blue, above 1.4 is orange).",
        "const moonStars = <(double, double, double, double)>[",
        *(f"  ({x:.2f}, {y:.2f}, {m:.2f}, {c:.2f})," for x, y, m, c in sky),
        "];",
        "",
        "/// The figures of the constellations, as lines from star to star.",
        "const moonFigures = <String, List<(double, double, double, double)>>{",
    ]
    for name, parts in lines.items():
        out.append(f"  '{name}': [")
        out += [f"    ({a:.2f}, {b:.2f}, {c:.2f}, {d:.2f})," for a, b, c, d in parts]
        out.append("  ],")
    out += [
        "};",
        "",
        "/// The glow of the Milky Way, 0 to 9 for every square degree.",
        f"const milkyWayLeft = {LEFT};",
        f"const milkyWayTop = {UP};",
        "const milkyWay = [",
        *(f"  '{row}'," for row in glow),
        "];",
    ]
    (ROOT / "lib/game/art/star_data.dart").write_text("\n".join(out) + "\n")
    print(len(sky), "stars", {k: len(v) for k, v in lines.items()})
    if len(sys.argv) > 2:
        preview(sys.argv[2], sky, lines, glow)


def preview(path, sky, lines, glow):
    from PIL import Image, ImageDraw

    k, w, h = 9.0, 540, 1170
    ox, oy = w * 0.74, h * 0.3
    image = Image.new("RGB", (w, h))
    draw = ImageDraw.Draw(image)
    for j, row in enumerate(glow):
        for i, c in enumerate(row):
            x, y = ox + (i + LEFT) * k, oy + (j + UP) * k
            v = int(c) * 9
            draw.rectangle([x, y, x + k, y + k], fill=(v, v, v + v // 2))
    for name, parts in lines.items():
        for a, b, c, d in parts:
            draw.line([ox + a * k, oy + b * k, ox + c * k, oy + d * k], (60, 90, 150))
        a, b, *_ = parts[0]
        draw.text((ox + a * k, oy + b * k), name, (255, 200, 90))
    for x, y, m, c in sky:
        r = max(0.5, (5 - m) * 0.9)
        draw.ellipse(
            [ox + x * k - r, oy + y * k - r, ox + x * k + r, oy + y * k + r],
            (255, 170, 110) if c > 1.3 else (220, 230, 255),
        )
    draw.ellipse([ox - 88, oy - 88, ox + 88, oy + 88], outline=(80, 160, 255))
    draw.line([0, h * 0.86, w, h * 0.86], (120, 120, 120))
    image.save(path)


if __name__ == "__main__":
    main()
