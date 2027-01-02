"""The White City of the Long Road: seven rings of wall about a spur of the
mountain, its harbour, two kings of stone over the river, beacons, farms."""

from tales import *

t = Tale("whitecity", (330, 0.62, 3.9, (1, 0.93, 0.8), 0.03), (3800, "E4E6DC", "98C0DC"), (0.42, 0.55, 0.78), seed=77, big=1.25, style=fresco(5))
s, dice = t.s, t.dice
s.fill(690, 0.5, 1.6)
CITY = 134


def peaks(x, y):
    column, far = around(x, y)
    snow = (ridged(x / 1200, y / 1200, 24, 6, 0.46) * 1.5 - 0.2).clip(0) * 1000 * smooth(far, 500, 1100)
    snow = snow * smooth(off(column, 640), 90, 220)
    top = at(CITY + 16, 1300)
    d = np.hypot(x - top[0], y - top[1])
    horn = 1330 * np.exp(-d / 520) * (0.72 + 0.5 * ridged(x / 420, y / 420, 29, 5))
    return np.maximum(snow, horn * smooth(far, 600, 900)) - 30


def heights(x, y, z, slope):
    rock = fields(x, y, 70, 12, "5E6874", "A0A4A8")
    color = fade(fields(x, y, 90, 13, "4E7E46", "98B060"), rock, smooth(slope + z / 2400, 0.28, 0.48))
    return fade(color, rgb("FAFCFF"), smooth(z + rough(x / 90, y / 90, 9) * 160 - slope * 200, 420, 580))


t.far(peaks, heights)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.7 + rough(x / 24, y / 24, 3, 4) * 1.0 * smooth(far, 5, 25) + smooth(far, 50, 220) * (rough(x / 80, y / 80, 5, 3) * 6 + 7)
    river = smooth(off(column + rough(x / 7, y / 7, 8, 3) * 14 - (far - 30) * 0.5, 640), 150, 122) * smooth(far, 20, 24)
    beacon = at(930, 76)
    z = z + 24 * smooth(np.hypot(x - beacon[0], y - beacon[1]), 34, 5)
    return z * (1 - river) + (-EYE - 4) * river


def tint(x, y, z, slope):
    column, far = around(x, y)
    color = fields(x, y, 12, 9, "5A8E34", "B0C450")
    patch = (np.sin(x / 9) * np.sin(y / 11) > 0.1) & (far > 40) & (far < 170)
    color = np.where(patch[..., None], fields(x, y, 30, 15, "D8C050", "94A83C"), color)
    color = fade(color, rgb("8A8474"), smooth(slope, 0.32, 0.5))
    path = np.exp(-(((column - 134 + 8 * np.sin(far / 8)) / (90 / far * 3)) ** 2)) * (far < 260)
    return fade(fade(color, rgb("E0CCA0"), path * 0.85), rgb("CABF98"), smooth(z, -EYE + 0.8, -EYE - 0.1))


t.land(ground, tint)
t.water()
slate = s.look("slate", "4E6A84", "7C9CB4", 0.4)

# --- Seven rings of wall, houses on each, a keel of rock through them all.
city = Shape()
z, R = 0, 92
for ring in range(7):
    r, high = R - ring * 12.4, 18
    city.lathe([(r, 0), (r * 0.985, high), (r * 1.012, high), (r * 1.012, high + 2.6)], 64, (0, 0, z), 0, False)
    n = int(r * 0.36)
    for k in range(n):
        a = -math.pi / 2 + (k / (n - 1) - 0.5) * 2.9
        if ring < 6 and abs(a + math.pi / 2) > 0.1:
            w, h = 6 + dice.rand() * 3, 7 + dice.rand() * 8
            x, y = math.cos(a) * (r - 6), math.sin(a) * (r - 6)
            city.box((w, w, h), (x, y, z + high), 0, a).lathe([(w * 0.8, 0), (0.1, w * 0.9)], 4, (x, y, z + high + h), 1, False, a + math.pi / 4)
    for k in range(5):
        a = -math.pi / 2 + (k - 2 + (ring % 2) * 0.5) * 0.62
        if abs(a + math.pi / 2) < 0.1:
            continue
        x, y = math.cos(a) * r, math.sin(a) * r
        city.lathe([(3.6, 0), (3.4, high + 9), (4.2, high + 9), (4.2, high + 11)], 10, (x, y, z), 0, False)
    for k in range(int(r * 0.16)):
        a = -math.pi / 2 + (k / max(1, int(r * 0.16) - 1) - 0.5) * 2.5
        city.box((1.8, 1.2, 3.6), (math.cos(a) * r, math.sin(a) * r, z + high * 0.5), 2, a + math.pi / 2)
    z += high
city.box((13, 6, 14), (0, -R, 0), 2)
city.box((28, 12, 18), (0, 4, z), 0).slab([(-16, 0), (16, 0), (0, 10)], 13, (0, 4, z + 18), 1)
city.lathe([(7, 0), (5.4, 46), (7, 48), (7, 52), (4.4, 52)], 14, (0, -2, z), 0, False).lathe([(5.4, 0), (0.2, 28)], 14, (0, -2, z + 52), 1, False)
city.tube([(0, -2, z + 78), (0, -2, z + 92)], 0.7, 0, 5).box((9, 0.6, 6), (5, -2, z + 85), 3)
for ring in range(6):
    r = R - ring * 12.4
    city.slab([(-3.2, 0), (3.2, 0), (2.2, 18), (-2.2, 18)], 12, (0, -r + 3, ring * 18), 4)
s.put("land", s.mesh(city, (t.white, slate, t.dark, t.blue, t.stone)), (*at(CITY, 300)[:2], -5), facing(CITY, 0.1), 1.12)

# --- Two kings of stone hold up their hands over the river.
for column, turn, arm in ((560, 0.2, 0.75), (716, -0.2, 0.75)):
    king = person(46, 0, 0, arm)
    king.lathe([(3.2, 0), (3.8, 1), (3.4, 2.6)], 10, (0, 0, 44.8), 0, False).ball((2.6, 1.6, 3.8), (0, -2.6, 40.2), 0, 10)
    thing = s.put("land", s.mesh(king, t.stone), (*at(column, 128)[:2], SEA + 8), facing(column, turn))
    s.melt(thing, 0.7, 3)
    s.put("land", s.mesh(Shape().box((20, 18, 10), top=0.9), t.stone), (*at(column, 128)[:2], SEA - 1), facing(column, turn))
for column, far, turn, size in ((612, 40, 0.1, 1.5), (664, 60, 0.2, 1.7), (640, 27, 3.0, 1.1)):
    sail = swan_boat(size < 1.2)
    if size > 1.2:
        sail.tube([(0, 0, 0), (0, 0, 8.4)], 0.14, 1, 6)
        u, v = np.meshgrid(np.linspace(-1, 1, 13), np.linspace(0, 1, 9))
        sail.sheet(np.dstack([u * 2.8 + 0.2, -0.9 * np.sin(v * 2.8) * (1 - 0.4 * u * u), 8 - v * 5.6]), 2)
    s.put("land", s.mesh(sail, (t.wood, t.wood, t.white)), (*at(column, far)[:2], SEA), facing(column, turn), size)
quay = Shape().box((16, 5, 2.4)).box((3, 3, 7), (-5, 1, 2.4), 0).lathe([(2.4, 0), (0.1, 3)], 4, (-5, 1, 9.4), 1, False, math.pi / 4)
t.put(quay, (t.white, slate), 484, 32, 0.1, 1.0, level=-EYE - 0.4)

# --- The white tree in its court; the hill of the beacon; farms and guards.
court = Shape().lathe([(5.5, 0), (5.5, 0.6), (4.9, 0.6), (4.9, 0.2)], 26, look=0, smooth=False)
t.put(court, t.white, 334, 34, 0, 1.0, 0)
t.plant([t.tree(("D8D4DC", "F4F0F4", "FFFFFF"), 7, 0.6, 4.6, 81, 1.1, 2600, t.white)], ((334, 34, 1.15),), 0)
guard = person(3.4, 0, 1, None, 4.6, 2)
guard.lathe([(0.35, 0), (0.3, 0.6), (0.02, 1.2)], 8, (0, 0, 3.1), 2)
for side in (-1, 1):
    guard.slab([(side * 0.2, 3.6), (side * 1.0, 4.6), (side * 0.35, 4.1)], 0.1, look=3)
guard = s.mesh(guard, (t.dark, s.look("skin", "D8A078", "F0C4A0", 1), t.stone, t.white))
for column in (304, 364):
    t.put(guard, None, column, 27, 0, 1.15, 0)
pyre = Shape().lathe([(4.4, 0), (3.6, 7), (4.6, 7), (4.6, 8.4)], 12, look=0, smooth=False).lathe([(2.6, 0), (3.2, 2), (1.4, 5.4), (0.1, 8.4)], 9, (0, 0, 8), 1)
t.put(pyre, (t.stone, t.light), 930, 76, 0, 1.0)
farm = Shape().box((7, 5, 3.4), look=0).slab([(-4.4, 0), (4.4, 0), (0, 3)], 6, (0, 0, 3.4), 1).box((1.2, 0.3, 2.2), (0, -2.6, 0), 2).box((0.9, 0.3, 1), (2.2, -2.6, 1.4), 3).box((0.9, 0.3, 1), (-2.2, -2.6, 1.4), 3)
farm = s.mesh(farm, (t.white, slate, t.wood, t.light))
for column, far, turn in ((402, 42, 0.2), (440, 56, -0.2), (830, 40, 0.2), (872, 50, -0.3), (1000, 42, 0.2)):
    t.put(farm, None, column, far, turn, 1.1)
trees = [t.tree(c, 6.5, 0.8, 4.2, 30 + k) for k, c in enumerate((("2E6A2A", "5E9A38", "A8CC5C"), ("3A7030", "78A840", "C8D868")))]
t.plant(trees, ((30, 50, 1.2), (236, 46, 1.2), (270, 62, 1.3), (456, 38, 1.0), (806, 52, 1.2), (850, 60, 1.2), (964, 46, 1.1), (1050, 54, 1.2)))
for column, far in ((780, 27), (804, 30)):
    t.put(horse(True, 0.4), (t.white, t.blue, t.dark, t.cream), column, far, math.pi, 1.25, 0)

t.meadow(("4E8A2E", "86B03E", "3E6E2A"), (), 0.4, 800)
bush, blooms = rose_bush(t, 5)
rail = s.mesh(balusters(8), t.white)
front(t, (rail, (bush, s.mesh(blooms, s.look("rose", "FFFFFF", glow=0.3))), (bush, s.mesh(blooms, s.look("rose2", "5A78E0", "A0B8FF", glow=0.2))), (bush, s.mesh(blooms, s.look("rose", "FFFFFF", glow=0.3)))), uneven(18, 9), 3, 1.1)
litter(t, (tuft(t, ("4E8A2E", "B0C450"), 0.8, 2), s.mesh(boulder((0.6, 0.5, 0.35), 4), t.white), s.mesh(iris(2, 4, 0.9), (t.green, t.blue, t.gold))), 90, 10)
t.clouds("FFFFFF", ((36, 40, 120, 0.45), (290, 90, 150, 0.5), (430, 150, 110, 0.4), (570, 60, 150, 0.5), (740, 120, 140, 0.45), (900, 40, 140, 0.5), (1020, 120, 110, 0.4), (170, -110, 140, 0.5), (660, -70, 150, 0.5)), 39)
t.finish(heaven(((-160, "2A68B0"), (0, "4E98DC"), (180, "A8D4EC"), (290, "E8F0E0"), (480, "E8F0E0")), ((330, 130, 100, "FFF8D8", 0.45),)))
