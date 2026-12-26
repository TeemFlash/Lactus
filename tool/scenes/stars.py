"""The whole real sky round the Moon, for the panorama of tool/scenes/moon.py.

Stars, figures and the Milky Way are from d3-celestial like those of
tool/moon_stars.py, which says where to download them; the Earth stands where
the game draws it, and the sky is turned about it in the same way.
"""

import json
import math
import os
import sys

import cv2
import numpy as np

from kit import FOCUS, OVER, ROUND, TALL

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import moon_stars  # noqa: E402

EARTH = 200, 102  # the column and the row of the picture where the Earth hangs


def frame(horizon):
    """Turns directions among the stars into directions round the player."""
    earth = np.array(moon_stars.ecliptic(moon_stars.EARTH))
    east = np.cross((0, 0, 1), earth)
    east /= np.linalg.norm(east)
    north = np.cross(earth, east)
    t = math.radians(moon_stars.TURN)
    right, down = (
        -math.cos(t) * east - math.sin(t) * north,
        math.sin(t) * east - math.cos(t) * north,
    )
    az, up = EARTH[0] / FOCUS, math.atan((horizon - EARTH[1]) / FOCUS)
    ahead = np.array((math.sin(az) * math.cos(up), math.cos(az) * math.cos(up), math.sin(up)))
    aside = np.array((math.cos(az), -math.sin(az), 0))
    above = np.cross(aside, ahead)
    return np.outer(ahead, earth) + np.outer(aside, right) - np.outer(above, down)


def star_color(bv):
    for limit, color in ((0.0, "BFD4FF"), (0.3, "E4ECFF"), (0.7, "FFFDF2"), (1.2, "FFE6B8")):
        if bv < limit:
            return color
    return "FFB987"


def milky_way(folder, turn, horizon):
    """How bright the Milky Way is in every pixel, 0 to 1."""
    scale = 6
    glow = np.zeros((180 * scale, 360 * scale), np.float32)
    for feature in moon_stars.load(folder, "mw.json"):
        mask = np.zeros(glow.shape, np.uint8)
        for polygon in feature["geometry"]["coordinates"]:
            for ring in polygon:
                ring = np.array(ring, float)
                ring[:, 0] = np.degrees(np.unwrap(np.radians(ring[:, 0])))
                if abs(ring[-1, 0] - ring[0, 0]) > 180:
                    # An edge that runs all the way round: all south of it.
                    ring = np.concatenate([ring, [(ring[-1, 0], -91), (ring[0, 0], -91)]])
                shape = np.zeros(glow.shape, np.uint8)
                for shift in (-360, 0, 360):
                    points = np.stack(
                        [(ring[:, 0] + 180 + shift) * scale, (90 - ring[:, 1]) * scale], 1
                    )
                    cv2.fillPoly(shape, [np.int32(points)], 1)
                mask ^= shape
        glow += mask
    glow = cv2.GaussianBlur(glow / glow.max(), (0, 0), scale * 1.2)
    y, x = np.mgrid[-OVER:TALL, 0:ROUND]
    way = np.stack([np.sin(x / FOCUS), np.cos(x / FOCUS), (horizon - y) / FOCUS], -1)
    way = way / np.linalg.norm(way, axis=-1, keepdims=True) @ turn
    ra, dec = np.degrees(np.arctan2(way[..., 1], way[..., 0])), np.degrees(np.arcsin(way[..., 2]))
    return cv2.remap(
        glow,
        np.float32((ra + 180) * scale),
        np.float32((90 - dec) * scale),
        cv2.INTER_LINEAR,
        borderMode=cv2.BORDER_WRAP,
    )


def paint(sky, folder, horizon=300):
    """Lays the stars on a sky of blue, green and red."""
    turn = frame(horizon)

    def spot(ra, dec):
        x, y, z = turn @ np.array(moon_stars.vector(ra, dec))
        flat = math.hypot(x, y)
        return math.atan2(x, y) % math.tau * FOCUS, horizon - z / flat * FOCUS + OVER

    glow = milky_way(folder, turn, horizon)[..., None]
    grain = np.random.RandomState(4).rand(*glow.shape) * 0.25
    sky = sky + np.array((92, 58, 62)) * np.floor(np.clip(glow + grain - 0.1, 0, 1) * 5) / 5 * 0.62
    for feature in moon_stars.load(folder, "constellations.lines.json"):
        for line in feature["geometry"]["coordinates"]:
            points = [spot(*c) for c in line]
            for (a, b), (c, d) in zip(points, points[1:]):
                if abs(a - c) < 200 and max(b, d) < 640 and min(b, d) > -100:
                    layer = np.zeros(sky.shape[:2], np.uint8)
                    cv2.line(
                        layer,
                        (round(a * 16), round(b * 16)),
                        (round(c * 16), round(d * 16)),
                        255,
                        1,
                        cv2.LINE_AA,
                        4,
                    )
                    share = layer[..., None] / 255 * 0.09
                    sky = sky * (1 - share) + np.array((232, 180, 157)) * share
    for feature in sorted(
        moon_stars.load(folder, "stars.6.json"), key=lambda f: -f["properties"]["mag"]
    ):
        mag, bv = feature["properties"]["mag"], float(feature["properties"]["bv"] or 0.6)
        x, y = (int(v) for v in spot(*feature["geometry"]["coordinates"]))
        if mag > 5.6 or not 1 <= y < TALL + OVER - 1:
            continue
        color = np.array([int(star_color(bv)[i : i + 2], 16) for i in (4, 2, 0)])
        for dx, dy, share in (
            (0, 0, np.clip(1.15 - mag * 0.16, 0.25, 1)),
            *(
                ((dx, dy, 0.6 if mag < 1 else 0.3) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                if mag < 2
                else ()
            ),
        ):
            place = y + dy, (x + dx) % ROUND
            sky[place] = sky[place] * (1 - share) + color * share
    return np.float32(np.clip(sky, 0, 255))
