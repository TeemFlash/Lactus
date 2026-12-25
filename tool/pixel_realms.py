"""Paints the realms on the way up the world tree to Asgard: helheim_*.png,
niflheim_*.png and muspelheim_*.png in assets/worlds/myth/.

They are made of the same picture as Asgard, so that the climb looks like one
world: its clouds, mountains, mist, towers and waterfalls in the colours of
each realm, with the trunk of the tree through all of them. Each goes once
round the viewer in 540 columns:
  sky   the air with the trunk;
  land  what stands in the mist;
  near  a low bank in front, which drifts.

    python3 tool/pixel_realms.py <the picture of Asgard>

It runs tool/pixel_asgard.py first.
"""

from pixel_asgard import *

HALF = ROUND // 2
TRUNK = 206  # the column of the trunk
QY, QX = np.mgrid[-HIGH:TALL, 0:HALF].astype(np.float32)


def off(column):
    """How far each column lies from this one, the shorter way round."""
    return (QX - column + HALF / 2) % HALF - HALF / 2


def loop(image):
    """Half of the way round, joined to its own beginning."""
    half = image[:, :HALF].copy()
    share = np.linspace(0, 1, 80, dtype=np.float32).reshape(1, 80, *[1] * (image.ndim - 2))
    half[:, -80:] = half[:, -80:] * (1 - share) + image[:, -80:] * share
    return half


def noise(wide, tall, seed, rows=TALL):
    return loop(ring_noise(wide, tall, seed, rows))


def rgb(code):
    return np.array([int(code[i : i + 2], 16) for i in (4, 2, 0)], np.float32)


def ramp(light, *stops):
    """Colours for light from 0 to 1; stops are a light and a colour each."""
    at = [stop[0] for stop in stops]
    colors = np.array([rgb(stop[1]) for stop in stops])
    return np.dstack([np.interp(light, at, colors[:, k]) for k in range(3)]).astype(np.float32)


def grey(image):
    return image @ np.array((0.15, 0.5, 0.35), np.float32) / 255


def cutout(points, size):
    """A piece of the picture itself, size times as large as on the grid."""
    mask = rough(*points)
    rows, columns = np.where(mask)
    box = np.s_[rows.min() : rows.max() + 1, columns.min() : columns.max() + 1]
    mask = mask[box].astype(np.float32)
    into = round(mask.shape[1] * size * 0.367), round(mask.shape[0] * size * 0.373)
    cover = cv2.resize(mask, into, interpolation=cv2.INTER_AREA)
    colors = cv2.resize(photo[box] * mask[..., None], into, interpolation=cv2.INTER_AREA)
    return crisp(colors / np.maximum(cover, 0.01)[..., None], 0.8, 1), cover > 0.5


class Scene:
    """Layers of one realm in its colours."""

    def __init__(self, name, seed):
        self.name, self.seed = name, seed
        self.sky = np.zeros((ROWS, HALF, 3), np.float32)
        self.land = np.zeros((TALL, HALF, 3), np.float32)
        self.ground = np.zeros((TALL, HALF), bool)

    def limb(self, path, thick, colors, rows, layer="sky"):
        """A trunk or a root along the rows: path and thick give its middle
        and half its width; colors turn the light on the bark into paint."""
        image = self.sky if layer == "sky" else self.land
        shift = HIGH if layer == "sky" else 0
        y = np.arange(rows[0], rows[1])
        middle, half = path(y.astype(np.float32)), thick(y.astype(np.float32))
        grain = noise(1.5, 26, self.seed + 1, ROWS) * 0.6 + noise(4.5, 40, self.seed + 2, ROWS)
        knots = noise(3, 4, self.seed + 3, ROWS)
        for row, at, wide in zip(y, middle, half):
            if wide < 1:
                continue
            edge = grain[row + HIGH, int(at) % HALF] * 0.8
            columns = np.arange(int(at - wide - edge), int(at + wide + edge) + 1)
            u = np.clip((columns - at) / (wide + 0.5), -1, 1)
            around = np.round(at + np.arcsin(u) * wide * 0.9).astype(int) % HALF
            ridge = 1 - np.minimum(np.abs(grain[row + HIGH, around]), 1.6) / 1.6
            round_ = np.clip(0.5 * u + 0.86 * np.sqrt(1 - u**2), 0, 1)
            light = round_ * (0.42 + 0.5 * ridge) + knots[row + HIGH, around] * 0.05
            light -= (np.abs(u) > 0.94) * 0.2
            paint_ = colors(light[None], ridge[None], row)[0]
            inside = (columns % HALF).astype(int)
            image[row + shift, inside] = paint_
            if layer != "sky":
                self.ground[row, inside] = True

    def put(self, colors, mask, at, top, tint, mirror=False, melt=0, into=None, haze=0.0):
        """A piece in the realm's colours; its foot melts into the sea."""
        if mirror:
            colors, mask = colors[:, ::-1], mask[:, ::-1]
        rows, columns = np.where(mask)
        kept = (rows + top < TALL) & (rows + top >= 0)
        rows, columns = rows[kept], columns[kept]
        to = rows + top, (columns + at) % HALF
        fade = np.full(len(rows), haze, np.float32)
        if melt:
            gone = (rows - len(mask) + melt + noise(6, 5, 47)[to] * 6) / melt
            fade = np.maximum(fade, np.clip(gone, 0, 1))
        fade = fade[:, None]
        painted = tint(grey(colors))[rows, columns]
        self.land[to] = painted * (1 - fade) + into[to] * fade
        self.ground[to] |= fade[:, 0] < 0.97

    def bank(self, image, crest, light, strength=0.5):
        """The sea below a crest, over everything so far."""
        puffs = (
            np.abs(noise(13, 1, self.seed + 5)[0]) * 7 + np.abs(noise(4, 1, self.seed + 6)[0]) * 2.6
        )
        under = QY[-TALL:] - (np.interp(QX[0], *crest) - puffs + 5)
        lit = np.exp(-np.clip(under, 0, None) / 6)[..., None] * strength
        self.seed += 7
        return image * (1 - lit) + rgb(light) * lit, under >= 0

    def cover(self, image, mask):
        self.land[mask], self.ground[mask] = image[mask], True

    def save(self, near, near_mask, count=56):
        save(self.name + "_sky", paint(self.sky, tones(self.sky[:, ::2].reshape(-1, 3), count)))
        colors = np.concatenate([self.land[self.ground][::2], near[near_mask][::3]])
        palette = tones(colors, count)
        layer(self.name + "_land", paint(self.land, palette), self.ground)
        layer(self.name + "_near", paint(near, palette), near_mask)


# The clouds of Asgard are mirrored; bent and laid over themselves they are not.
drift_x, drift_y = noise(40, 26, 81, ROWS) * 15, noise(50, 22, 82, ROWS) * 7
air = loop(open_air)
wide_air = np.concatenate([air, air, air], 1)
bent = [
    sample(wide_air, QX + HALF + turn + drift_x * way, np.abs(QY + HIGH + drift_y * way + lower))
    for turn, way, lower in ((0, 1, 0), (171, -1, 11))
]
share = np.clip(0.5 + noise(34, 20, 83, ROWS) * 0.6, 0, 1)[..., None]
air = bent[0] * share + bent[1] * (1 - share)
clouds = grey(air)
rolling = loop(mist(71))
rolling_light = grey(rolling)
swell = [loop(part) for part in billows(73)]


def sea(low, high, *stops, contrast=1.0):
    """Mist in other colours: light from low at the top to high below."""
    base = np.interp(QY[-TALL:], (150, 480), (low, high))
    light = base + (swell[0] * 0.05 + swell[1] * 0.05) * contrast
    return ramp(np.clip(light, 0, 1), *stops)


gate = cutout(
    [p for p in SKYLINE if 560 <= p[0] <= 712] + [(712, 520), (640, 560), (560, 520)], 1.5
)
gate = tuple(np.concatenate([part, part[:, ::-1]], 1) for part in gate)
hall = cutout(
    [p for p in SKYLINE if 560 <= p[0] <= 712] + [(712, 520), (640, 560), (560, 520)], 2.4
)
hall = tuple(np.concatenate([part, part[:, ::-1]], 1) for part in hall)
pillar = cutout(
    (
        *((440, 850), (470, 830), (478, 735), (486, 700), (494, 720), (506, 790), (528, 800)),
        *((545, 960), (546, 1170), (430, 1170), (430, 1040), (445, 900)),
    ),
    1.5,
)
spire = cutout(
    (
        *((675, 515), (681, 560), (683, 640), (686, 770), (692, 780), (700, 762), (707, 785)),
        *((714, 815), (708, 840), (694, 880), (690, 960), (698, 1020), (692, 1060), (684, 1172)),
        *((640, 1180), (572, 1150), (572, 1050), (564, 1020), (578, 1000), (575, 850)),
        *((584, 838), (596, 875), (614, 850), (618, 812), (634, 800), (636, 755), (644, 745)),
        *((655, 570), (668, 560)),
    ),
    1.0,
)
giant = cutout(
    (
        *((184, 1030), (188, 1016), (192, 1035), (192, 1110), (200, 1140), (209, 1150)),
        *((210, 1115), (214, 1115), (218, 1165), (216, 1288), (144, 1288), (148, 1240)),
        *((145, 1130), (162, 1120), (164, 1102), (176, 1096), (183, 1110)),
    ),
    2.3,
)
rise = np.clip(-QY / 150, 0, 1)

# --- Helheim: night under the roots, a green gloom, the hall of Hel and the
# bridge over the river Gjoll, roofed with gold.
hel = Scene("helheim", 100)
GLOOM = ((0, "05080C"), (0.3, "10201F"), (0.55, "24443A"), (0.8, "5C8A66"), (1, "C4DEA0"))
glow = np.exp(-((off(90) / 120) ** 2) - ((QY - 170) / 90) ** 2)
hel.sky = ramp(np.clip(clouds * 0.62 - 0.12 + glow * 0.36 - rise * 0.2 + 0.06, 0, 1), *GLOOM)
deep = sea(0.5, 0.28, *GLOOM)
fog = np.clip((QY[-TALL:] - 120 + noise(20, 6, 124) * 8) / 60, 0, 1)[..., None]
hel.sky[HIGH:] = hel.sky[HIGH:] * (1 - fog) + deep * fog


def dead_bark(light, ridge, row):
    return ramp(
        np.clip(light, 0, 1), (0, "07090D"), (0.4, "231F1E"), (0.7, "4A4234"), (1, "8E8A62")
    )


def dead_stone(light):
    return ramp(
        light, (0, "04070B"), (0.25, "13201F"), (0.5, "355048"), (0.72, "86A878"), (1, "F0F0A8")
    )


hel.limb(
    lambda y: TRUNK + np.sin(y / 60) * 4,
    lambda y: 46 + np.clip(y - 150, 0, 200) * 0.05,
    dead_bark,
    (-HIGH, 340),
)
hel.put(*hall, 2, 120, dead_stone, melt=60, into=deep)
line = (0, 100, 200, 300, 420, 540), (290, 306, 300, 270, 262, 290)
hel.cover(*hel.bank(deep, line, "7C9C78", 0.35))
hel.put(*pillar, 474, 250, dead_stone, melt=60, into=deep)
for lean, start, width, reach in (
    (-1, 150, 17, 150),
    (1, 170, 19, 170),
    (-1, 235, 14, 74),
    (1, 246, 13, 66),
    (-1, 205, 15, 112),
    (1, 214, 15, 118),
):
    hel.limb(
        lambda y: TRUNK
        + lean
        * (
            26
            + reach * np.clip((y - start) / (470 - start), 0, 1) ** 1.7
            + np.sin(y / 17 + reach) * 3
        ),
        lambda y: width
        * (1.1 - 0.5 * (y - start) / (470 - start))
        * np.sqrt(np.clip((y - start) / 46, 0, 1)),
        dead_bark,
        (start, 470),
        "land",
    )
colors, mask = drawn("asgard_hall.png")
roof = colors[8:44, 22:78], mask[8:44, 22:78]
for tile in range(3):
    hel.put(
        roof[0],
        roof[1],
        306 + tile * 50,
        262,
        lambda light: ramp(light, (0, "120C08"), (0.35, "5A3E14"), (0.7, "C49634"), (1, "FFF0A0")),
        into=deep,
    )
deck = np.zeros((TALL, HALF), bool)
deck[297:303, 296:472] = True
for post in range(300, 472, 14):
    deck[288:297, post : post + 2] = True
for pier in (312, 362, 412, 456):
    deck[303:380, pier : pier + 5] = True
plank = np.clip(0.42 + noise(5, 1, 131) * 0.08 - (QY[-TALL:] - 290) / 260, 0, 1)
hel.cover(ramp(plank, (0, "06080A"), (0.5, "4A3C28"), (1, "A88A4C")), deck)
line = (0, 120, 206, 300, 400, 470, 540), (392, 404, 430, 392, 366, 380, 392)
hel.cover(*hel.bank(sea(0.36, 0.24, *GLOOM), line, "8CAA80", 0.4))
line = (0, 180, 360, 540), (452, 462, 450, 452)
hel.save(*hel.bank(sea(0.3, 0.3, *GLOOM), line, "9CB88C", 0.45))

# --- Niflheim: the realm of ice and mist.
ice = Scene("niflheim", 200)
FROST = ((0, "0E1E3E"), (0.25, "274A78"), (0.5, "5E90B8"), (0.75, "A8D2E6"), (1, "FAFFFF"))
ice.sky = ramp(np.clip(clouds * 1.05 - 0.06 - rise * 0.38, 0, 1), *FROST)
pale = sea(0.7, 0.42, *FROST)
fog = np.clip((QY[-TALL:] - 130 + noise(20, 6, 224) * 8) / 44, 0, 1)[..., None]
ice.sky[HIGH:] = ice.sky[HIGH:] * (1 - fog) + pale * fog


def frozen_bark(light, ridge, row):
    snow = np.clip((ridge - 0.72) * 3, 0, 1) * np.clip(light * 1.6, 0, 1)
    wood = ramp(
        np.clip(light, 0, 1), (0, "14203A"), (0.4, "34506E"), (0.7, "6E93AC"), (1, "CFE6F0")
    )
    return wood * (1 - snow[..., None]) + rgb("F4FCFF") * snow[..., None]


def blue_ice(light):
    return ramp(
        light, (0, "142C54"), (0.25, "2E64A0"), (0.5, "6CB0DA"), (0.75, "C2EAF6"), (1, "FFFFFF")
    )


ice.limb(
    lambda y: TRUNK + np.sin(y / 70 + 1) * 4,
    lambda y: 40 + np.clip(y, 0, 400) * 0.02,
    frozen_bark,
    (-HIGH, 400),
)
line = (0, 90, 200, 330, 450, 540), (208, 232, 262, 214, 196, 208)
ice.put(*spire, 316, 118, blue_ice, melt=60, into=pale, haze=0.3)
ice.put(*pillar, 90, 150, blue_ice, True, melt=60, into=pale, haze=0.3)
ice.cover(*ice.bank(pale, line, "FFFFFF", 0.5))
ice.put(*pillar, 6, 196, blue_ice, melt=60, into=pale)
ice.put(*pillar, 372, 206, blue_ice, True, melt=60, into=pale)
ice.put(*spire, 468, 178, blue_ice, melt=60, into=pale)
ice.put(*gate, 250, 250, blue_ice, melt=60, into=pale)
line = (0, 120, 206, 300, 420, 540), (384, 398, 408, 380, 392, 384)
ice.cover(*ice.bank(sea(0.72, 0.5, *FROST), line, "FFFFFF", 0.6))
line = (0, 200, 380, 540), (454, 460, 450, 454)
ice.save(*ice.bank(sea(0.8, 0.62, *FROST), line, "FFFFFF", 0.6))

# --- Muspelheim: the realm of fire, a volcano and the giant who guards it.
fire = Scene("muspelheim", 300)
SMOKE = ((0, "12060A"), (0.3, "3E1014"), (0.55, "8E2A18"), (0.8, "E8742A"), (1, "FFE08A"))
glow = np.exp(-((off(86) / 110) ** 2) - ((QY - 100) / 90) ** 2)
fire.sky = ramp(np.clip(clouds * 0.75 - 0.14 + glow * 0.3 - rise * 0.3, 0, 1), *SMOKE)
MELT = (
    (0, "1A090C"),
    (0.35, "3C1214"),
    (0.55, "9A2414"),
    (0.75, "F06A1C"),
    (0.9, "FFC23C"),
    (1, "FFF6B0"),
)


def lava(seed, hot):
    """Black crust with the glow of the melt in its cracks."""
    crack = np.minimum(np.abs(noise(17, 7, seed)), np.abs(noise(9, 4, seed + 1)) * 1.6 + 0.12)
    light = np.exp(-crack * 6) * hot + 0.2 + noise(24, 9, seed + 2) * 0.06
    return ramp(np.clip(light, 0, 1), *MELT)


melt = lava(320, 0.72)
fog = np.clip((QY[-TALL:] - 150 + noise(20, 6, 324) * 8) / 60, 0, 1)[..., None]
fire.sky[HIGH:] = fire.sky[HIGH:] * (1 - fog) + ramp(np.full((TALL, HALF), 0.5), *SMOKE) * fog


def burnt_bark(light, ridge, row):
    ember = np.clip(1 - np.abs(ridge - 0.1) * 11, 0, 1)[..., None] * 0.9
    wood = ramp(
        np.clip(light, 0, 1), (0, "0E0608"), (0.5, "34181A"), (0.8, "6E3426"), (1, "D8763A")
    )
    return wood * (1 - ember) + rgb("FF8A2A") * ember


def basalt(light):
    return ramp(
        light,
        (0, "0C0508"),
        (0.35, "2A1216"),
        (0.58, "5E2620"),
        (0.72, "C8481C"),
        (0.86, "FFA430"),
        (1, "FFF2A8"),
    )


fire.limb(
    lambda y: TRUNK + np.sin(y / 70 + 2) * 4,
    lambda y: 40 + np.clip(y, 0, 400) * 0.02,
    burnt_bark,
    (-HIGH, 400),
)
# The volcano: ribs of rock run down from the crater, and so does the melt.
high = QY[-TALL:] - 112
wide = 13 + np.clip(high, 0, None) * 0.55 + np.clip(high, 0, None) ** 2 * 0.0009
u = off(84)[-TALL:] / wide
cone = (np.abs(u + noise(3, 9, 330) * 0.03) < 1) & (high >= np.abs(noise(4, 1, 331)[0]) * 2)
ribs = noise(4, 22, 332) * 0.09 + noise(2, 6, 333) * 0.05
light = 0.3 + 0.16 * u + ribs - high / 1500
stream = np.minimum(
    np.abs(u - 0.12 - np.sin(high / 21) * 0.05),
    np.abs(u + 0.42 + np.sin(high / 27) * 0.06) + 0.01,
)
light = np.maximum(light, 1.05 - stream * 9 - high / 700)
fire.cover(basalt(np.clip(light, 0, 1)), cone)
line = (0, 90, 200, 330, 450, 540), (250, 262, 276, 252, 240, 250)
fire.put(*spire, 476, 130, basalt, melt=50, into=melt)
fire.put(*pillar, 300, 178, basalt, True, melt=50, into=melt)
figure, shape_ = giant
# The fire behind him catches his edges.
edge = shape_ & ~(cv2.erode(np.pad(shape_, 1).astype(np.uint8), np.ones((5, 5)))[1:-1, 1:-1] > 0)
figure = np.where(edge[..., None], figure * 0.4 + 165, figure * 1.9)
fire.put(figure, shape_, 356, 30, basalt, melt=30, into=melt)
# Surt's sword burns.
for row in range(4, 122):
    tall = np.clip((row - 4) / 46, 0, 1) * np.clip((126 - row) / 14, 0, 1)
    middle = 356 + shape_.shape[1] * 0.56 + np.sin(row / 7) * 2.2 * tall
    reach = tall * (6 + 2 * np.sin(row / 3.1) + 1.5 * np.sin(row / 1.7))
    columns = np.arange(int(middle - reach), int(middle + reach) + 1) if reach > 0.6 else []
    for column in columns:
        heat = 1 - abs(column - middle) / (reach + 0.5) * 0.55
        fire.land[row, column % HALF] = ramp(np.array([[heat]], np.float32), *MELT)[0, 0]
        fire.ground[row, column % HALF] = True
fire.cover(*fire.bank(melt, line, "FFB040", 0.55))
fire.put(*pillar, 262, 250, basalt, melt=60, into=melt)
fire.put(*pillar, 440, 262, basalt, True, melt=60, into=melt)
fire.put(*pillar, 4, 262, basalt, melt=60, into=melt)
line = (0, 120, 206, 300, 420, 540), (392, 404, 412, 396, 386, 392)
fire.cover(*fire.bank(lava(340, 0.8), line, "FFC050", 0.6))
line = (0, 200, 380, 540), (454, 462, 452, 454)
fire.save(*fire.bank(lava(350, 0.9), line, "FFD468", 0.65))
