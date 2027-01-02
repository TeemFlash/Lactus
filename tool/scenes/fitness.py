"""What the five places of the World of Fitness share. Its style is its own:
the aerobics of the eighties, all glossy plastic in candy colours, floors with
painted lines, and flat bold shapes in the sky where other worlds have clouds.
Scenes of our own, without any brand, logo or lettering."""

from tales import *

CANDY = {
    "pink": ("E0327C", "FF6AA8"), "orange": ("F0702C", "FFA050"), "yellow": ("F4B41C", "FFDC4C"),
    "teal": ("0E9C9C", "3CD4C8"), "blue": ("2458CC", "4C8CF4"), "violet": ("6A34B8", "9C64E8"),
    "lime": ("7CBC24", "B4E84C"), "red": ("CC2A34", "F4585C"), "white": ("DCE0EC", "FFFFFF"),
    "black": ("221E34", "3C3854"), "steel": ("98A4BC", "E0E8F4"), "skin": ("C87C50", "ECA878"),
    "brown": ("7C4630", "A86848"), "navy": ("1C2A6C", "34489C"),
}


class Fit(Tale):
    def __init__(self, name, sun, fog, light, power=0.9, seed=1):
        super().__init__(name, sun, fog, light, power, seed)
        for key, (a, b) in CANDY.items():
            setattr(self, key, self.s.look("fit " + key, a, b, 1.1, rough=0.34, bump=0.12, glow=0.1, contrast=(0.3, 0.6)))
        self.lamp = self.s.look("fit lamp", "FFF0B0", "FFFFFF", 1, glow=2.0, bump=0)

    def man(self, pose, high, skin, suit, band, shoes, column, far, hair=None, **more):
        """An athlete with a face, hair, a stripe down the suit and a belt."""
        a = athlete(pose, high)
        u = high / 7.5
        head, neck, hip = (np.array(pose[k], float) * u for k in ("head", "neck", "hip"))
        up = head - neck
        up /= np.linalg.norm(up)
        side = np.cross((0, -1, 0), up)
        for k in (-1, 1):
            a.ball((0.1 * u, 0.07 * u, 0.13 * u), head + side * 0.19 * u * k + (0, -0.46 * u, 0) + up * 0.02 * u, 4, 7)
            a.tube([hip * 0.8 + neck * 0.2 + (k * 0.5 * u, -0.5 * u, 0), hip * 0.25 + neck * 0.75 + (k * 0.55 * u, -0.66 * u, 0)], 0.1 * u, 2, 5)
        a.tube([head - side * 0.2 * u + up * -0.24 * u + (0, -0.43 * u, 0), head + up * -0.3 * u + (0, -0.47 * u, 0), head + side * 0.2 * u + up * -0.24 * u + (0, -0.43 * u, 0)], 0.05 * u, 4, 5)
        a.ball((0.52 * u, 0.5 * u, 0.42 * u), head + up * 0.34 * u + (0, 0.1 * u, 0), 5, 12)
        for k in range(4):
            a.ball((0.24 * u, 0.28 * u, 0.24 * u), head + up * (0.62 - abs(k - 1.5) * 0.1) * u + side * (k - 1.5) * 0.26 * u, 5, 7)
        a.tube([hip + (math.cos(b) * 0.68 * u, math.sin(b) * 0.68 * u, 0.25 * u) for b in np.linspace(0, math.tau, 15)], 0.13 * u, 2, 6)
        return self.gear(a, (skin, suit, band, shoes, self.black, hair or self.brown), column, far, **more)

    def scenery(self, shape, looks):
        """What goes all the way round behind the gear, as one thing."""
        self.s.put("land", self.s.mesh(shape, looks), (0, 0, 0))

    def flecks(self, color, x, y, amount=0.1, size=1.3, seed=3):
        """A floor that is not quite even, with crumbs in it."""
        soft = rough(x / (size * 9), y / (size * 9), seed, 4)
        crumb = noise(x / size, y / size, seed + 5)
        return color * (1 + amount * soft + (crumb > 0.62) * 0.22 - (crumb < -0.62) * 0.16)[..., None]

    def floor(self, tint, height=None, reach=620):
        """A level floor, its lines painted on by tint(column, far, x, y)."""
        def ground(x, y):
            return np.full(np.shape(x), -EYE, float) if height is None else -EYE + height(x, y)
        look = self.s.look("court", "F4F4F4", "FFFFFF", 0.4, rough=0.8, tinted=True, bump=0)
        self.s.land("land", ground, lambda x, y, z, slope: tint(*around(x, y), x, y), look, 4, reach, 1000, 2160)
        self.stand = standing(ground)

    def gear(self, shape, looks, column, far, turn=0.0, size=1.0, up=0.0, x=0.0, y=0.0):
        """Gear on the floor; x to the right of its column, y nearer, and up
        above the floor are in its own measure."""
        thing = self.put(shape, looks, column, far, turn, size, up * size)
        if x or y:
            thing.location = beside(column, far, x * size, y * size, -EYE + up * size)
        return thing

    def show(self, sky, near, color=1.12):
        """near: looks for the things close by, a few all the way round."""
        for column, far, shape, looks, turn, size in near:
            mesh = self.s.mesh(shape, looks)
            self.s.put("near", mesh, (*at(column, far)[:2], -6.1), facing(column, turn), size)
        sky = np.float32(sky)
        self.s.render(
            ("sky", "land", "near"),
            after=lambda name, image, mask: over(image, mask, sky) if name == "sky" else (image, mask),
            color=color, thin=("land",), count=72,
        )


def stand_in(shape, other, column, far, up=0.0, turn=0.0, size=1.0, look=None):
    """Joins a thing into the scenery, its front to the eye."""
    return shape.join(other, at(column, far, up - EYE), facing(column, turn), size, 0.0, look)


def small_people(shape, spots, dice, skins, suits, high=5.0):
    """A crowd: each at (column, distance, up), some with their arms up."""
    for column, far, up in spots:
        one, skin, suit = Shape(), skins[dice.randint(len(skins))], suits[dice.randint(len(suits))]
        u = high * (0.9 + dice.rand() * 0.2) / 5
        for x in (-0.3, 0.3):
            one.tube([(x * u, 0, 1.9 * u), (x * 1.3 * u, 0, 0)], 0.26 * u, suits[dice.randint(len(suits))], 5)
        one.ball((0.72 * u, 0.5 * u, 1.1 * u), (0, 0, 2.7 * u), suit, 8).ball(0.55 * u, (0, 0, 4.4 * u), skin, 8)
        one.ball((0.58 * u, 0.5 * u, 0.3 * u), (0, 0.1 * u, 4.8 * u), suits[dice.randint(len(suits))], 7)
        way = dice.randint(3)
        for x in (-1, 1):
            hand = ((1.1, 4.9), (1.0, 1.9), (1.5, 3.4))[(way + (x > 0) * (way == 2)) % 3]
            one.tube([(x * 0.6 * u, 0, 3.3 * u), (x * hand[0] * u, 0, hand[1] * u)], 0.2 * u, skin, 5)
        stand_in(shape, one, column, far, up, dice.randn() * 0.3)


def bulbs(shape, a, b, sag, count, string, looks):
    """Bulbs on a line between two places."""
    a, b = np.array(a, float), np.array(b, float)
    line = [a + (b - a) * q - (0, 0, sag * 4 * q * (1 - q)) for q in np.linspace(0, 1, count)]
    shape.tube(line, 0.16, string, 4)
    for k, p in enumerate(line[1:-1]):
        shape.ball((0.62, 0.62, 0.8), p - (0, 0, 0.7), looks[k % len(looks)], 7)


def potted(seed, high=8):
    """Looks: pot, band, leaf, lighter leaf."""
    rng = np.random.RandomState(seed)
    p = Shape().lathe([(1.1, 0), (1.6, 2.4), (1.8, 2.5), (1.8, 3.0), (1.3, 3.0)], 14, look=0, smooth=False).lathe([(1.45, 0), (1.55, 0.5)], 14, (0, 0, 1.2), 1, False)
    for k in range(13):
        a, out = k * 2.4, 1.2 + rng.rand() * 2.6
        top = high * (0.6 + rng.rand() * 0.4)
        path = [(0, 0, 2.8), (math.cos(a) * out * 0.5, math.sin(a) * out * 0.5, 2.8 + (top - 2.8) * 0.8), (math.cos(a) * out * 1.3, math.sin(a) * out * 1.3, top)]
        p.tube(path, (0.16, 0.55, 0.05), 2 + k % 2, 5)
    return p


def paint(colors, pick):
    """Flat colours by number."""
    return np.array([rgb(c) for c in colors])[np.asarray(pick, int)]


def stripes(sky, colors, middle, wide, swing, waves, shift=0.0):
    """Bands side by side that sweep all the way round like one ribbon."""
    y, x = grid()
    a = x / ROUND * math.tau
    line = middle + sum(swing / (k + 1) * np.sin(a * w + shift + k * 1.7) for k, w in enumerate(waves))
    for k, color in enumerate(colors):
        inside = (y >= line + k * wide) & (y < line + (k + 1) * wide)
        sky[inside] = bgr(color)
    return sky


def striped_sun(sky, column, row, r, top, low):
    """A sun cut by bars that grow towards its foot."""
    y, x = grid()
    dy = (y - row) / r
    bars = np.sin(np.clip(dy + 0.15, 0, 1) ** 1.2 * 24) > 0.9 - np.clip(dy, 0, 1) * 1.1
    disc_ = np.hypot(off(x, column), y - row) < r
    color = fade(bgr(top), bgr(low), np.clip(dy * 0.5 + 0.5, 0, 1))
    return np.where((disc_ & ~((dy > -0.1) & bars))[..., None], color, sky)


def confetti(sky, spots):
    """Bold flat shapes: (kind, column, row, size, colour, turn)."""
    y, x = grid()
    for kind, column, row, size, color, turn in spots:
        dx, dy = (x - column + ROUND / 2) % ROUND - ROUND / 2, y - row
        c, s = math.cos(turn), math.sin(turn)
        u, v = (dx * c + dy * s) / size, (-dx * s + dy * c) / size

        def shape(u, v):
            if kind == "ring":
                return np.abs(np.hypot(u, v) - 0.8) < 0.2
            if kind == "disc":
                return np.hypot(u, v) < 0.9
            if kind == "half":
                return (np.hypot(u, v) < 1) & (v < 0)
            if kind == "triangle":
                return (v < 0.6) & (v > np.abs(u) * 1.75 - 1.0)
            if kind == "zigzag":
                return (np.abs(v - (np.abs((u * 2.2) % 1 - 0.5) * 1.1 - 0.27)) < 0.17) & (np.abs(u) < 1.6)
            if kind == "wave":
                return (np.abs(v - np.sin(u * 4.4) * 0.34) < 0.17) & (np.abs(u) < 1.7)
            if kind == "cross":
                return (np.minimum(np.abs(u), np.abs(v)) < 0.26) & (np.maximum(np.abs(u), np.abs(v)) < 0.9)
            if kind == "dots":
                return (np.hypot((u * 2.5 + 0.5) % 1 - 0.5, (v * 2.5 + 0.5) % 1 - 0.5) < 0.27) & (np.maximum(np.abs(u), np.abs(v)) < 1)
            if kind == "bars":
                return ((v * 2.5) % 1 < 0.5) & (np.hypot(u, v) < 1)
            raise KeyError(kind)

        shade = shape(u - 3 / size * c, v + 3 / size * s * 0 - 3 / size)
        sky = np.where(shade[..., None], sky * 0.82, sky)
        sky = np.where(shape(u, v)[..., None], bgr(color), sky)
    return sky


# --- Gear. What is named first in a comment is look 0.
def barbell(long=14, plates=(2.2, 2.2, 1.7), bend=0.0):
    """Along x, its middle at 0. Looks: steel, then a colour for each plate."""
    b = Shape().tube([(x, 0, -bend * (x / long * 2) ** 2) for x in np.linspace(-long / 2, long / 2, 15)], max(0.2, long / 70), 0, 8)
    for side in (-1, 1):
        x = long * 0.33
        for k, r in enumerate(plates):
            wheel(b, r, 0.5, (side * (x + 0.3), 0, -bend * (x / long * 2) ** 2), k + 1)
            x += 0.62
        wheel(b, 0.34, 0.5, (side * (x + 0.25), 0, -bend * (x / long * 2) ** 2), 0)
    return b


def wheel(shape, r, thick, place, look, hub=0):
    """A weight plate across x."""
    for radius, more, color in ((r, 0, look), (r * 0.72, 0.1, hub), (r * 0.62, 0.14, look), (r * 0.2, 0.22, hub)):
        t = thick + more
        shape.lathe([(radius * 0.94, 0), (radius, 0.08), (radius, t - 0.08), (radius * 0.94, t)], 26, (place[0] - t / 2, place[1], place[2]), color, False, 0, math.pi / 2)


def dumbbell(r=0.8, long=2.4):
    """Looks: steel, heads. Lies along x on the ground."""
    d = Shape().tube([(-long / 2, 0, r), (long / 2, 0, r)], r * 0.24, 0, 8)
    for side in (-1, 1):
        d.lathe([(r * 0.8, 0), (r, 0.16), (r, 0.66), (r * 0.8, 0.82)], 6, (side * long / 2 - 0.41, 0, r), 1, False, 0, math.pi / 2)
    return d


def kettlebell():
    """Looks: body, band, steel."""
    k = Shape().lathe([(0.7, 0), (1.15, 0.35), (1.3, 1.0), (1.1, 1.7), (0.6, 2.1)], 18)
    k.tube([(-0.62, 0, 1.8), (-0.85, 0, 2.6), (-0.5, 0, 3.15), (0.5, 0, 3.15), (0.85, 0, 2.6), (0.62, 0, 1.8)], 0.22, 2, 8)
    disc(k, 0.62, 0.3, (0, -1.22, 1.05), 1, 16)
    return k


def athlete(pose, high=6.0):
    """A figure of plastic. pose: places of hip, neck, head, then elbow, hand,
    knee and foot for left and right, in heads. Looks: skin, suit, band, shoes."""
    p = {k: np.array(v, float) * high / 7.5 for k, v in pose.items()}
    u, a = high / 7.5, Shape()
    hip, neck = p["hip"], p["neck"]
    waist = hip * 0.6 + neck * 0.4
    a.tube([hip - (neck - hip) * 0.1, hip, waist, hip * 0.25 + neck * 0.75, neck], np.array((0.5, 0.72, 0.58, 0.86, 0.34)) * u, 1, 12)
    a.ball((0.48 * u, 0.5 * u, 0.58 * u), p["head"], 0, 12).tube([neck, p["head"]], 0.24 * u, 0, 7)
    head = p["head"] + (0, 0, 0.2 * u)
    a.lathe([(0.53 * u, 0), (0.53 * u, 0.2 * u)], 14, head, 2, False)
    for side, k in ((-1, "l"), (1, "r")):
        shoulder = hip * 0.18 + neck * 0.82 + (side * 0.85 * u, 0, 0)
        a.ball(0.38 * u, shoulder, 0, 8)
        a.tube([shoulder, p[k + "elbow"], p[k + "hand"]], np.array((0.34, 0.27, 0.18)) * u, 0, 8).ball(0.25 * u, p[k + "hand"], 0, 7)
        a.tube([p[k + "elbow"] * 0.35 + p[k + "hand"] * 0.65, p[k + "elbow"] * 0.1 + p[k + "hand"] * 0.9], 0.27 * u, 2, 8)
        start = hip + (side * 0.38 * u, 0, 0)
        a.tube([start, p[k + "knee"]], np.array((0.5, 0.34)) * u, 1, 9).tube([p[k + "knee"], p[k + "foot"]], np.array((0.34, 0.2)) * u, 0, 9)
        a.ball((0.26 * u, 0.55 * u, 0.22 * u), p[k + "foot"] + np.array((0, -0.22 * u, 0)), 3, 8)
    return a


LIFT = dict(hip=(0, 0, 3.6), neck=(0, 0, 6.1), head=(0, 0, 6.9), lelbow=(-1.9, 0, 6.6), lhand=(-2.1, 0, 8.3), relbow=(1.9, 0, 6.6), rhand=(2.1, 0, 8.3), lknee=(-1.1, -0.3, 1.9), lfoot=(-1.3, 0, 0.2), rknee=(1.1, -0.3, 1.9), rfoot=(1.3, 0, 0.2))
CURL = dict(hip=(0, 0, 3.7), neck=(0, 0, 6.1), head=(0.1, 0, 6.9), lelbow=(-1.5, 0, 4.8), lhand=(-1.9, -0.5, 6.3), relbow=(1.5, 0, 4.6), rhand=(1.9, -0.3, 3.2), lknee=(-0.7, 0, 1.9), lfoot=(-0.9, 0, 0.2), rknee=(0.7, 0, 1.9), rfoot=(0.9, 0, 0.2))
RUN = dict(hip=(0, 0, 3.8), neck=(0.7, 0, 6.1), head=(1.0, 0, 6.9), lelbow=(-1.0, 0.5, 4.8), lhand=(-0.2, 0.7, 4.2), relbow=(1.5, -0.5, 4.7), rhand=(2.4, -0.6, 5.6), lknee=(1.5, 0, 3.0), lfoot=(1.3, 0, 1.2), rknee=(-0.9, 0, 2.2), rfoot=(-2.4, 0, 1.8))
STAR = dict(hip=(0, 0, 3.8), neck=(0, 0, 6.2), head=(0, 0, 7.0), lelbow=(-1.9, 0, 6.5), lhand=(-3.0, 0, 7.6), relbow=(1.9, 0, 6.5), rhand=(3.0, 0, 7.6), lknee=(-1.6, 0, 2.5), lfoot=(-2.8, 0, 1.2), rknee=(1.6, 0, 2.5), rfoot=(2.8, 0, 1.2))
CLIMB = dict(hip=(0, 0, 3.6), neck=(0.2, 0, 5.9), head=(0.2, 0, 6.7), lelbow=(-1.3, 0, 5.2), lhand=(-1.7, 0.4, 6.6), relbow=(1.6, 0, 6.9), rhand=(1.5, 0.4, 8.6), lknee=(-1.5, 0, 2.9), lfoot=(-1.1, 0.3, 1.5), rknee=(0.9, 0, 1.9), rfoot=(0.8, 0.3, 0.2))
SWIM = dict(hip=(-1.2, 0, 3.0), neck=(1.3, 0, 3.4), head=(2.2, 0, 3.5), lelbow=(3.0, 0.3, 3.9), lhand=(4.6, 0.3, 3.7), relbow=(1.6, -0.6, 2.1), rhand=(0.4, -0.7, 1.4), lknee=(-3.0, 0.3, 3.4), lfoot=(-4.8, 0.3, 3.1), rknee=(-3.0, -0.3, 2.5), rfoot=(-4.6, -0.3, 1.9))
DIVE = dict(hip=(0, 0, 3.8), neck=(0, 0, 6.2), head=(0, 0, 7.0), lelbow=(-0.8, 0, 7.5), lhand=(-0.2, 0, 9.0), relbow=(0.8, 0, 7.5), rhand=(0.2, 0, 9.0), lknee=(-0.4, 0, 2.0), lfoot=(-0.4, 0, 0.2), rknee=(0.4, 0, 2.0), rfoot=(0.4, 0, 0.2))


def sneaker():
    """A running shoe, its toe towards +x, 10 long. Looks: upper, sole, stripe,
    lace, lining."""
    s_ = Shape()
    rows = []
    for t in np.linspace(0, 1, 30):
        x = -5 + t * 10
        wide = 1.55 * (1 - 0.25 * math.sin(t * math.pi * 1.0 + 0.3) * (t < 0.6)) * min(1, (t + 0.03) * 12) ** 0.5 * min(1, (1.02 - t) * 5) ** 0.5
        top = np.interp(t, (0, 0.08, 0.34, 0.5, 0.75, 0.93, 1), (4.6, 5.4, 4.7, 3.9, 2.4, 1.9, 1.0))
        rows.append([(x, wide * math.sin(a) * (1 - 0.35 * max(0, -math.cos(a)) * (t < 0.6)), 1.0 + (top - 1.0) * (1 - math.cos(a)) / 2) for a in np.linspace(-math.pi, math.pi, 25)])
    s_.sheet(np.array(rows), 0)
    outline = [(-5.3, 0.25), (-5.0, 0), (3.6, 0), (5.2, 0.6), (5.3, 1.3), (3.8, 1.15), (0, 1.25), (-3.4, 1.7), (-5.4, 1.8)]
    s_.slab(outline, 3.3, look=1)
    for k in range(3):
        x = -2.6 + k * 1.25
        s_.slab([(x, 1.5), (x + 0.6, 1.5), (x + 2.0, 3.9 - k * 0.45), (x + 1.4, 4.1 - k * 0.45)], 3.25 - k * 0.12, look=2)
    for k in range(4):
        x, z = 0.2 + k * 0.72, 4.1 - k * 0.52
        s_.tube([(x - 0.2, -1.1, z - 0.55), (x, 0, z + 0.12), (x - 0.2, 1.1, z - 0.55)], 0.15, 3, 6)
    s_.ball((1.5, 0.8, 0.4), (-3.2, 0, 5.0), 4, 12)
    return s_


def bottle():
    """Looks: water, cap, band."""
    b = Shape().lathe([(1.0, 0), (1.15, 0.2), (1.15, 1.9), (0.95, 2.3), (1.15, 2.7), (1.15, 4.0), (0.6, 4.7)], 18)
    b.lathe([(0.75, 0), (0.75, 0.6), (0.35, 0.7), (0.3, 1.3)], 14, (0, 0, 4.6), 1, False).lathe([(1.2, 0), (1.2, 0.8)], 18, (0, 0, 2.95), 2, False)
    return b


def stopwatch():
    """Looks: case, face, hand, ticks. 9 high."""
    w = Shape()
    disc(w, 3.6, 1.2, (0, 0, 3.8), 0, 36)
    disc(w, 3.0, 0.3, (0, -0.2, 3.8), 1, 36)
    for k in range(12):
        a = k / 12 * math.tau
        w.box((0.24, 0.2, 0.7 if k % 3 else 1.0), (math.sin(a) * 2.35, -0.45, 3.8 + math.cos(a) * 2.35 - 0.35), 3)
    w.tube([(0, -0.6, 3.8), (1.5, -0.6, 5.4)], 0.17, 2, 6).ball(0.34, (0, -0.6, 3.8), 2, 8)
    w.lathe([(0.55, 0), (0.55, 0.8)], 10, (0, 0.4, 7.3), 0, False).lathe([(0.95, 0), (0.95, 0.6)], 12, (0, 0.4, 8.1), 2, False)
    return w


def balloon_ball(r):
    """A big ball for exercises, in rings. Looks: a, b."""
    b = Shape().ball(r, (0, 0, r), 0, 28)
    for z in (-0.5, 0, 0.5):
        q = math.sqrt(1 - z * z) * r
        b.lathe([(q * 0.99, 0), (q * 1.025, r * 0.04), (q * 0.99, r * 0.08)], 28, (0, 0, r + z * r), 1)
    return b


def cup():
    """Looks: gold, base, gem. 12 high."""
    c = Shape().box((5.4, 5.4, 1.6), look=1).box((4.2, 4.2, 1.0), (0, 0, 1.6), 1)
    c.lathe([(1.7, 2.6), (0.7, 3.2), (0.55, 4.6), (1.1, 5.2), (2.6, 6.4), (3.3, 8.6), (3.5, 11.6), (3.9, 11.9), (3.3, 12.0), (2.8, 8.9)], 26)
    for side in (-1, 1):
        c.tube([(side * 3.3, 0, 10.9), (side * 5.1, 0, 10.9), (side * 5.5, 0, 9.4), (side * 4.4, 0, 7.6), (side * 2.9, 0, 7.2)], 0.36, 0, 8)
    star_ = []
    for k in range(10):
        a, r = k / 10 * math.tau, 1.5 if k % 2 == 0 else 0.65
        star_.append((math.sin(a) * r, math.cos(a) * r))
    return c.slab(star_, 0.5, (0, -3.35, 9.2), 2)
