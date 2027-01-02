"""The Trampoline Park, the third place of the World of Fitness: a tower of
trampolines, a pit of foam blocks, slides, a basket, rings, a vaulting horse and
people in the air, on soft mats at night under coloured lights."""

from fitness import *

t = Fit("bounce", (330, 0.8, 2.3, (1, 0.9, 1.0), 0.1), (2400, "8C5CE0", "4C34A8"), (0.8, 0.7, 1.0), 0.95, seed=103)
s, dice = t.s, t.dice
s.fill(870, 0.6, 1.3)


def tint(column, far, x, y):
    # Mats in triangles of four colours.
    u, v = x / 7.5, y / 7.5
    half = ((u % 1) > (v % 1)).astype(int)
    pick = (np.floor(u).astype(int) + 2 * np.floor(v).astype(int) + half * 2) % 4
    color = paint(("3C48C8", "2CA8D0", "5C38C0", "4870E0"), pick)
    seam = np.minimum.reduce([u % 1, 1 - u % 1, v % 1, 1 - v % 1, np.abs(u % 1 - v % 1) * 0.7]) * 7.5 < 0.1
    color = t.flecks(color, x, y, 0.1, 0.8)
    stitch = (np.minimum.reduce([u % 1, 1 - u % 1, v % 1, 1 - v % 1]) * 7.5 < 0.5) & ~seam & ((x + y) % 1.2 < 0.6) & (far < 50) & (np.minimum.reduce([u % 1, 1 - u % 1, v % 1, 1 - v % 1]) * 7.5 > 0.36)
    color = np.where(stitch[..., None], rgb("B8D8FF"), color)
    return np.where(seam[..., None], rgb("2C2C88"), color)


t.floor(tint, reach=170)


def trampoline(r=8.0, high=3.0):
    """Looks: frame, pad, mat, mark."""
    b = Shape()
    for k in range(8):
        a = k / 8 * math.tau
        b.tube([(math.cos(a) * r, math.sin(a) * r, high), (math.cos(a) * r * 1.04, math.sin(a) * r * 1.04, 0)], 0.26, 0, 6)
    b.lathe([(r * 1.06, high - 0.3), (r * 1.08, high), (r * 1.02, high + 0.45), (r * 0.8, high + 0.3)], 40, look=1)
    b.lathe([(r * 0.8, high + 0.1), (r * 0.8, high + 0.34)], 40, look=2, smooth=False)
    b.lathe([(r * 0.3, 0), (r * 0.3, 0.06)], 24, (0, 0, high + 0.34), 3, False)
    return b


bright = [s.look(f"bright{k}", a, b, 0.25, bump=0, rough=0.5, glow=0.55) for k, (a, b) in enumerate((("F4B41C", "FFDC4C"), ("14B4B0", "3CD4C8"), ("F0702C", "FFA050"), ("7CC830", "B4E84C"), ("E0327C", "FF6AA8")))]

# --- Behind it a castle full of air, a stage with bulbs, and lines of lights.
dice = t.dice
soft = [s.look(f"soft{k}", a, b, 0.4, rough=0.45, bump=0.25, glow=0.22) for k, (a, b) in enumerate((("E83C84", "FF78AC"), ("F8B820", "FFE060"), ("18A8B0", "50DCD0"), ("7040D0", "A878F4"), ("F07030", "FFA458")))]
castle = Shape()
for k in range(9):
    castle.lathe([(0.1, 0), (2.9, 0.4), (3.2, 2.4), (2.9, 4.4), (0.1, 4.8)], 14, (-24 + k * 6, 0, 0), k % 2 * 2)
    castle.lathe([(2.4, 4), (3.1, 6), (3.1, 18), (2.4, 20)], 14, (-24 + k * 6, 2, 0), (k % 2) * 3)
    castle.box((4.2, 4, 4), (-24 + k * 6, 2, 19), 1)
for x, h in ((-27, 30), (27, 30), (-10, 38), (10, 38)):
    for k in range(int(h / 5)):
        castle.lathe([(3.9, 0), (4.8, 1.2), (4.8, 3.8), (3.9, 5)], 16, (x, 0, k * 5), 2 if k % 2 else 0)
    top = h // 5 * 5
    castle.lathe([(5.8, 0), (5.2, 2.5), (0.3, 13)], 16, (x, 0, top), 1).tube([(x, 0, top + 12), (x, 0, top + 18)], 0.3, 5, 5)
    castle.slab([(0, 0), (6, 1.8), (0, 3.6)], 0.3, (x, 0, top + 14), 0 if x < 0 else 2)
castle.slab([(-5, 0), (5, 0), (5, 9), (3.4, 13), (0, 14.8), (-3.4, 13), (-5, 9)], 3, (0, -3.2, 0), 6)
castle.tube([(math.cos(a) * 6.4, -4, 8 + math.sin(a) * 8) if a > 0 and a < math.pi else (math.cos(a) * 6.4, -4, 0) for a in np.linspace(-0.3, math.pi + 0.3, 22)], 1.5, 1, 10)
t.gear(castle, (*soft[:4], soft[4], t.white, t.navy), 1016, 112, 0, 1.3)
stage = Shape().box((66, 14, 5), look=0)
for k in range(17):
    stage.box((1.6, 0.6, 2.6), (-32 + k * 4, -7.2, 1.2), 1 + k % 2)
for x in (-31, 31):
    stage.box((6, 6, 34), (x, 2, 5), 0)
    for k in range(8):
        stage.ball(1.0, (x, -1.4, 8 + k * 4), 3, 8)
stage.box((68, 6, 9), (0, 2, 35), 4)
for k in range(14):
    stage.ball(1.1, (-30 + k * 4.6, -1.6, 39.5), 3 if k % 2 else 5, 8)
for k in range(12):
    stage.tube([(-26 + k * 4.7, 6, 5), (-26 + k * 4.7, 6, 35)], 2.5, 1 + k % 2, 9)
for x in (-18, 18):
    stage.box((8, 6, 14), (x, -1, 5), 6)
    for z in (8.6, 14.6):
        disc(stage, 2.5, 0.6, (x, -4.1, z), 2, 18)
        disc(stage, 1.2, 0.8, (x, -4.3, z), 0, 14)
t.gear(stage, (t.navy, soft[0], soft[3], t.lamp, t.violet, t.yellow, t.black), 492, 112, 0, 1.0)
lines = Shape()
poles = [(k * 90 + 30 + dice.randn() * 8, 100 + (k % 3) * 8, 46 + (k % 2) * 9) for k in range(12)]
for k, (c, f, h) in enumerate(poles):
    lines.tube([at(c, f, -EYE), at(c, f, h)], 0.55, 0, 6)
    c2, f2, h2 = poles[(k + 1) % 12]
    bulbs(lines, at(c, f, h), at(c2, f2, h2), 9, 13, 0, (1, 2, 3, 4))
glow = [s.look(f"bulb{k}", a, "FFFFFF", 1, glow=1.6, bump=0) for k, a in enumerate(("FFD040", "FF70B0", "50F0E0", "FFFFFF"))]
t.scenery(lines, (t.white, *glow))
people = Shape()
spots = [(c + dice.randn() * 4, 84 + dice.rand() * 12, 0) for c in range(190, 1080, 13) if dice.rand() < 0.75]
small_people(people, spots, dice, (0, 1), (2, 3, 4, 5, 6, 7), 6.5)
t.scenery(people, (t.skin, t.brown, t.pink, t.teal, t.yellow, t.blue, t.white, t.orange))

# --- The tower: four trampolines one above another on a striped mast.
tower = Shape()
for k in range(14):
    tower.lathe([(2.0, 0), (2.0, 4.0)], 18, (0, 6, k * 4), k % 2, False)
tower.ball(3.4, (0, 6, 58), 2, 20)
t.gear(tower, (t.white, t.pink, t.yellow), 135, 62, 0, 1.0)
for z, x, r, pad in ((4, -9, 13, bright[0]), (19, 12, 11, bright[1]), (33, -9, 10, bright[2]), (46, 9, 8, bright[3])):
    plate = trampoline(r, 1.4)
    plate.tube([(0, 0, 1.0), (-x, 6, 0.2)], 0.9, 0, 8)
    t.gear(plate, (t.white, pad, bright[4], t.white), 135, 62, 0, 1.0, z, x, 0)
t.man(STAR, 13, t.skin, t.pink, t.yellow, t.white, 135, 62, turn=0.1, size=1.2, up=20, x=10.5)
t.man(STAR, 13, t.brown, t.lime, t.white, t.orange, 135, 62, t.black, turn=-0.1, size=1.2, up=33 / 1.2 + 9, x=-8)

# --- A pit of foam blocks with a springboard over it.
pit = Shape()
for x, y_, w, d in ((0, -9, 34, 2.4), (0, 9, 34, 2.4), (-16, 0, 2.4, 18), (16, 0, 2.4, 18)):
    pit.box((w, d, 3.4), (x, y_, 0), 0)
for k in range(150):
    q = 2.0 + dice.rand() * 0.6
    pit.box((q, q, q), (-14 + dice.rand() * 28, -7 + dice.rand() * 14, 0.8 + dice.rand() * 2.4), 1 + k % 5, dice.rand() * 3, dice.rand() * 0.9)
t.gear(pit, (t.white, t.pink, t.yellow, t.teal, t.lime, t.orange), 318, 50, 0.08, 1.2)
t.man(SWIM, 13, t.skin, t.orange, t.white, t.blue, 318, 50, t.black, size=1.35, up=11)

# --- A basket with its ball in the air.
hoop = Shape().box((4, 4, 1), look=0).tube([(0, 0, 0), (0, 0, 17), (0, -3, 20)], 0.7, 0, 9)
hoop.box((11, 0.5, 7.4), (0, -3.2, 17), 1).box((4.4, 0.2, 3.2), (0, -3.5, 18), 2).box((3.7, 0.24, 2.5), (0, -3.52, 18.35), 1)
hoop.tube([(math.cos(a) * 2.3, -6.0 + math.sin(a) * 2.3, 17.8) for a in np.linspace(0, math.tau, 24)], 0.3, 2, 7)
for k in range(12):
    a, b = k / 12 * math.tau, (k + 1) / 12 * math.tau
    for p, q in ((a, b), (b, a)):
        hoop.tube([(math.cos(p) * 2.2, -6 + math.sin(p) * 2.2, 17.7), (math.cos(q) * 1.4, -6 + math.sin(q) * 1.4, 14.2)], 0.1, 3, 4)
t.gear(hoop, (t.teal, t.white, t.red, t.white), 420, 46, 0.35, 1.5)
t.gear(Shape().ball(1.9, (0, 0, 0), 0, 18).lathe([(1.93, -0.1), (1.93, 0.1)], 24, look=1), (t.orange, t.black), 440, 42, 0, 1.5, 21)

# --- Tubes to slide down, into a pool of balls.
slide = Shape()
way = [(math.cos(a) * 8, math.sin(a) * 8, 31 - a / math.tau * 12.4) for a in np.linspace(0.6, math.tau * 2.25, 60)]
for k in range(59):
    slide.tube([way[k], way[k + 1]], 2.3, k // 3 % 3, 12)
slide.lathe([(1.5, 0), (1.5, 35)], 14, look=3, smooth=False).lathe([(5, 0), (0.3, 6)], 16, (0, 0, 35), 1, False)
t.gear(slide, (t.pink, t.yellow, t.teal, t.white), 572, 54, 0, 1.15)
pool_ = Shape().lathe([(9, 0), (9.6, 0.4), (9.6, 3.0), (8.6, 3.4), (8.2, 2.2)], 36)
for k in range(130):
    a, r = dice.rand() * math.tau, math.sqrt(dice.rand()) * 7.8
    pool_.ball(0.9, (math.cos(a) * r, math.sin(a) * r, 2.6 + dice.rand() * 0.9), 1 + k % 5, 8)
t.gear(pool_, (t.white, t.red, t.yellow, t.blue, t.lime, t.pink), 634, 44, 0, 1.2)

# --- Rings under their frame, one who hangs there, a horse to vault, a hoop.
frame = Shape()
for x in (-7, 7):
    frame.tube([(x, -5, 0), (x * 0.9, 0, 27), (x, 5, 0)], 0.5, 0, 8)
frame.tube([(-7, 0, 27), (7, 0, 27)], 0.55, 0, 8)
for x in (-2.9, 2.9):
    frame.tube([(x, 0, 27), (x, 0, 17.6)], 0.14, 1, 5)
    frame.tube([(x + math.cos(a) * 1.1, 0, 16.5 + math.sin(a) * 1.1) for a in np.linspace(0, math.tau, 16)], 0.26, 2, 6)
t.gear(frame, (t.white, t.steel, t.yellow), 752, 50, 0, 1.3)
hang = {**LIFT, "lelbow": (-1.5, 0, 7.2), "lhand": (-1.55, 0, 8.6), "relbow": (1.5, 0, 7.2), "rhand": (1.55, 0, 8.6), "lknee": (-0.3, 0, 1.9), "lfoot": (-0.3, 0, 0.2), "rknee": (0.3, 0, 1.9), "rfoot": (0.3, 0, 0.2)}
t.man(hang, 13.6, t.brown, t.red, t.white, t.white, 752, 50, t.black, size=1.3, up=0.9)
horse_ = Shape().ball((6, 2.1, 1.9), (0, 0, 7.4), 0, 18).box((9.6, 0.5, 0.7), (0, -2.0, 7), 2)
for x in (-3.6, 3.6):
    horse_.tube([(x, -2.2, 0), (x, 0, 6.4), (x, 2.2, 0)], 0.4, 1, 7)
for x in (-1.4, 1.4):
    horse_.tube([(x, -0.9, 9), (x, -0.7, 10.6), (x, 0.7, 10.6), (x, 0.9, 9)], 0.28, 1, 7)
t.gear(horse_, (t.orange, t.white, t.yellow), 838, 46, 0.25, 1.3)

# --- Trampolines on the floor with people over them.
for column, far, r, pad, skin, suit, up, pose in ((922, 50, 9, t.pink, t.skin, t.teal, 10, STAR),):
    t.gear(trampoline(r), (t.white, pad, t.black, t.yellow), column, far, 0, 1.15)
    t.man(pose, 13, skin, suit, t.white, t.pink, column, far, t.black, turn=0.1, size=1.35, up=up)

sky = heaven(((-160, "24145C"), (60, "44249C"), (300, "9050E0"), (480, "9050E0")))
sky = np.round(sky / 9) * 9
# Beams of the lights.
y, x = grid()
for column, lean, color, wide in ((230, -0.5, "F050A8", 0.1), (520, 0.35, "40D8E0", 0.12), (690, -0.25, "F8D84C", 0.08), (1000, 0.3, "F050A8", 0.1)):
    d = ((x - column + ROUND / 2) % ROUND - ROUND / 2) - (300 - y) * lean
    sky = np.where((np.abs(d) < (300 - y) * wide)[..., None], sky + (bgr(color) - sky) * (0.3 * smooth(y, -150, 60))[..., None], sky)
sky = confetti(sky, (
    ("triangle", 40, 60, 26, "40D8E0", 0.2), ("ring", 250, -40, 32, "F8D84C", 0), ("zigzag", 330, 110, 28, "F050A8", 0.2),
    ("disc", 420, 10, 22, "40D8E0", 0), ("dots", 500, -100, 30, "F8D84C", 0.5), ("wave", 640, 60, 28, "FFFFFF", -0.2),
    ("half", 760, -40, 34, "F050A8", 0.9), ("cross", 860, 90, 26, "F8D84C", 0.5), ("bars", 950, -70, 32, "40D8E0", 0.5),
    ("zigzag", 1020, 120, 22, "FFFFFF", -0.3), ("ring", 590, -90, 18, "F050A8", 0),
))
block = Shape().box((1.3, 1.3, 1.3))
t.show(sky, [
    (30, 5.6, block, t.pink, 0.5, 0.9), (262, 5.6, balloon_ball(0.7), (t.yellow, t.orange), 0.3, 0.8),
    (540, 5.6, block, t.lime, 0.2, 0.7), (790, 5.6, Shape().ball(0.7, (0, 0, 0.7), 0, 14), t.teal, 0, 0.8), (990, 5.6, block, t.orange, 0.9, 0.9),
])
