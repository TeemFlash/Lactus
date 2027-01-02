"""The Mountain of Fire where the Long Road ends: a cone with a door in its
side, rivers of lava, a stair, ash, columns of basalt, and eagles at last."""

from tales import *

t = Tale("doom", (330, 0.5, 2.6, (1, 0.6, 0.36), 0.05), (1500, "8A3A24", "3A2024"), (0.52, 0.32, 0.28), 0.75, seed=79, big=1.25, style=glass(17, "FF7A1E", 4, 0.85, 0.7, 1.2, ("land",), 1.3))
s, dice = t.s, t.dice
s.fill(60, 0.5, 0.8)
MOUNT = at(136, 1200)


def cone(x, y):
    d = np.hypot(x - MOUNT[0], y - MOUNT[1])
    a = np.arctan2(y - MOUNT[1], x - MOUNT[0])
    z = 1560 * np.exp(-d / 520) + noise(np.cos(a) * 7 + 9, np.sin(a) * 7 + 9 + d / 700, 4) * np.minimum(d, 420) * 0.2
    return np.minimum(z, 1130 - (150 - d).clip(0) * 1.4), d, a


def peaks(x, y):
    column, far = around(x, y)
    z = (ridged(x / 460, y / 460, 27, 6, 0.55) * 1.5 - 0.3).clip(0) * 430 * smooth(far, 480, 900)
    return np.maximum(z * smooth(off(column, 136), 60, 150), cone(x, y)[0]) - 20


def heights(x, y, z, slope):
    color = fields(x, y, 60, 14, "221A1E", "604844")
    top, d, a = cone(x, y)
    # Rivers of fire down the side one sees.
    toward = math.atan2(-MOUNT[1], -MOUNT[0])
    hot = 0
    for k, (way, wide) in enumerate(((-0.5, 26), (0.02, 34), (0.42, 24))):
        side = (a - toward - way - 0.14 * np.sin(d / 130 + k * 2) + math.pi) % math.tau - math.pi
        hot = np.maximum(hot, smooth(np.abs(side) * d, wide + 14, wide * 0.4) * (d < 900))
    hot = np.maximum(hot, smooth(d, 175, 150))
    return fade(color, rgb("FF8A2A") * 1.9, hot)


t.s.land("far", peaks, heights, s.look("rock", "E0E0E0", "FFFFFF", 0.03, tinted=True, bump=0.5, glow=0.35), 480, 2800, 420, 2160)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.8 + ridged(x / 15, y / 15, 3, 5) * 1.8 * smooth(far, 5, 22) - 0.4 + smooth(far, 45, 220) * (ridged(x / 60, y / 60, 5, 4) * 16 + 4)
    flow = smooth(np.abs(far - 29 - 4 * np.sin(column / ROUND * math.tau * 3 + 1)), 5.4, 3.2)
    return z * (1 - flow) + (-EYE - 2) * flow


def tint(x, y, z, slope):
    color = fields(x, y, 7, 9, "33282A", "7A6058")
    crack = np.exp(-np.abs(noise(x / 6, y / 6, 22)) * 38) * smooth(np.hypot(x, y), 14, 22)
    color = fade(color, rgb("FF8A2A") * 1.6, crack * 0.8)
    return fade(color, rgb("FFB040") * 1.5, smooth(z, -EYE + 0.8, -EYE) * 0.9)


t.land(ground, tint)
lava = s.look("lava", "FF5A14", "FFD44A", 0.35, glow=2.6, bump=0.2)
s.put("land", s.mesh(Shape().lathe([(200, 0), (200, 0.05)], 90), lava), (0, 0, SEA))
coal = s.look("coal", "221C24", "5A4E54", 0.6, bump=0.9)
basalt = s.look("basalt", "2A262E", "6A6068", 0.8, bump=0.5)

# --- The door in the mountain with its long stair.
door = Shape().slab([(-34, 0), (34, 0), (26, 44), (10, 62), (-10, 62), (-26, 44)], 20, look=0)
door.slab([(-15, 0), (15, 0), (15, 26), (0, 42), (-15, 26)], 3, (0, -10.5, 0), 1)
for x in (-22, 22):
    door.lathe([(5, 0), (4, 40), (6, 42), (0.4, 62)], 7, (x, -11, 0), 0, False)
for k in range(12):
    door.box((22, 7, 5), (0, -14 - k * 7, -5 - k * 5), 0)
x, y = at(136, 700)[:2]
s.put("land", s.mesh(door, (coal, lava)), (x, y, float(peaks(np.array(x), np.array(y))) + 14), facing(136), 0.9)

# --- Columns of basalt, arches, vents that steam.
for k, (column, far) in enumerate(((250, 46), (430, 48), (690, 50), (870, 46), (1030, 50))):
    organ = Shape()
    for j in range(17):
        a, r = j * 2.4, 0.95 * math.sqrt(j) * 1.05
        organ.lathe([(1.05, 0), (1.05, 13 - r * 1.7 + dice.rand() * 4)], 6, (math.cos(a) * r, math.sin(a) * r, -1), 0, False)
    t.put(organ, basalt, column, far, k, 1.1)
arch = Shape().tube([(-9, 0, -1), (-8, 0, 6), (-3, 0, 11), (3, 0, 11), (8, 0, 7), (9.6, 0, -1)], (3.2, 2.4, 1.6, 1.5, 2.2, 3.4), 0, 9)
t.put(arch, coal, 560, 44, 0.1, 1.1)
vent = Shape()
for x, y, h, r in ((0, 0, 4.2, 1.2), (2.4, 0.6, 2.6, 0.8), (-2.0, 0.8, 2.0, 0.8)):
    vent.lathe([(r * 1.9, 0), (r * 0.8, h * 0.5), (r * 0.6, h), (r * 0.3, h * 0.9)], 9, (x, y, 0), 0, False)
    vent.lathe([(r * 0.5, 0), (r * 0.3, 0.3)], 8, (x, y, h * 0.94), 1)
for column in (330, 780, 960):
    t.put(vent, (coal, lava), column, 38, 0, 1.2)

# --- Two small walkers rest under a rock; a ring lies on a stone in the light.
grey = s.look("cloak", "4E6248", "7E9270", 1)
for k, column in enumerate((388, 398)):
    small = person(2.6, 0, 1)
    small.ball((0.42, 0.42, 0.36), (0, 0, 2.5), 2, 8)
    t.put(small, (grey, s.look("skin", "D8A078", "F0C4A0", 1), t.wood), column, 19.5, 0.3 - k * 0.6, 1.2, 0)
stone = Shape().join(boulder((2.2, 1.6, 1.3), 5, jag=0.2), (0, 0, 0.5))
stone.tube([(math.cos(a) * 0.62, -0.7, 2.5 + math.sin(a) * 0.62) for a in np.linspace(0, math.tau, 21)], 0.17, 1, 7)
t.put(stone, (coal, t.gold), 610, 20.5, 0, 1.15, 0)
broken = Shape().lathe([(1.6, 0), (1.4, 5.4)], 10, look=0, smooth=False).box((4, 4, 0.8), look=0)
for column, lean in ((474, 0.0), (500, 0.2), (738, -0.1)):
    t.put(broken, coal, column, 21 if column < 600 else 20.5, 0, 0.8, -0.2, lean)
splinters = [s.mesh(shards(k, 7, 2.4, 0.7), (coal, s.look("obsidian", "1A1420", "5A4658", 0.2, rough=0.15))) for k in range(3)]
pot_ = Shape()
for k in range(7):
    pot_.join(boulder((0.5, 0.45, 0.35), k, look=0), (math.cos(k * 0.9) * 0.75, math.sin(k * 0.9) * 0.5, 0.1))
pot_.ball((0.72, 0.5, 0.2), (0, 0, 0.3), 1, 12)
front(t, (splinters[0], s.mesh(pot_, (coal, lava)), splinters[1], s.mesh(boulder((0.9, 0.6, 0.55), 3), coal), splinters[2]), uneven(19, 8), 7, 1.1)
litter(t, (s.mesh(boulder((0.8, 0.6, 0.5), 4), coal), splinters[1], s.mesh(pot_, (coal, lava))), 50, 12)

y, x = grid()
sky = heaven(((-160, "1C1016"), (0, "3A181C"), (150, "7A2C22"), (250, "D85A28"), (300, "FFA848"), (480, "FFA848")), ((144, 110, 80, "FFD060", 0.6), (860, 270, 90, "FFE8A0", 0.6)))
curl = ringed(x, y, 80, 28, 8, 5)
sky = fade(sky, sky * 0.48, smooth(np.round(curl * 4) / 4, -0.1, 0.8) * smooth(y, 240, 80) * smooth(off(x, 860), 60, 170))
t.finish(sky, color=1.14)
