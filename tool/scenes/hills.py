"""The Green Hills, where the Long Road begins: round doors in a hill, a mill on
its stream, a field set for a birthday, an inn, corn, and a wanderer's cart."""

from tales import *

t = Tale("hills", (330, 0.7, 3.9, (1, 0.92, 0.76), 0.03), (3600, "E8E8C8", "9CC8E0"), (0.4, 0.56, 0.78), seed=71, big=1.28, style=clay(3))
s, dice = t.s, t.dice
HOME, FAR_HILL = at(132, 47), at(905, 74)


def peaks(x, y):
    far = np.hypot(x, y)
    return (rough(x / 600, y / 600, 21, 4) * 0.5 + 0.55).clip(0) * 230 * smooth(far, 480, 1300) - 20


t.far(peaks, lambda x, y, z, slope: fields(x, y, 120, 13, "5E8E4A", "A4BC64"))


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.7 + rough(x / 22, y / 22, 3, 4) * 1.1 * smooth(far, 5, 25)
    z = z + smooth(far, 50, 220) * (rough(x / 80, y / 80, 5, 3) * 9 + 10)
    for spot, wide, high in ((HOME, 24, 19), (FAR_HILL, 40, 17)):
        z = z + high * smooth(np.hypot((x - spot[0]) * 0.85, y - spot[1]), wide, 5)
    stream = smooth(off(column, 428 + 5 * np.sin(far / 5)), 34, 22) * smooth(far, 21, 25) * smooth(far, 50, 38)
    return z * (1 - stream) + (-EYE - 3) * stream


def tint(x, y, z, slope):
    column, far = around(x, y)
    color = fields(x, y, 10, 9, "4F8E2C", "A0C648")
    corn = smooth(off(column, 770), 72, 60) * smooth(far, 26, 29) * smooth(far, 74, 66)
    color = fade(color, rgb("E8C450") * (0.75 + 0.25 * np.sin((x * 0.7 + y * 0.5) * 4))[..., None], corn)
    bend = 19 + 2.6 * np.sin(column / ROUND * math.tau * 3)
    color = fade(color, rgb("D8B47C"), smooth(np.abs(far - bend), 1.6, 1.0) * 0.95)
    return fade(color, rgb("CABF98"), smooth(z, -EYE + 0.7, -EYE - 0.1))


t.land(ground, tint)
t.water()
paints = [t.green, s.look("yellow", "D8A428", "F4CC50", 1), t.red, t.blue]
for k, (column, far, turn, windows, size) in enumerate(
    ((132, 31.5, 0, (-4.6, 4.6), 1.05), (76, 36, -0.5, (4.2,), 1), (190, 36, 0.5, (-4.2,), 1), (890, 50, 0.1, (4.4,), 1.1), (928, 51, 0.25, (-4.4,), 1.1))
):
    t.put(burrow(windows), (t.stone, paints[k % 4], t.gold, t.wood, t.light), column, far, turn, size, 0.1)
pot = Shape().lathe([(0.8, 0), (0.62, 3.0), (0.85, 3.1), (0.85, 3.5), (0.4, 3.5)], 10, smooth=False)
brick = s.look("brick", "A85C3C", "C8805A", 1.2, bump=0.6)
for column, far in ((104, 42), (163, 42)):
    t.put(pot, brick, column, far, up=-0.5)
trees = [t.tree(c, seed=30 + k) for k, c in enumerate((("2E5E1E", "5E9430", "B0CC54"), ("3A6A28", "7AA83A", "D0DC6A")))]
t.plant(trees, ((133, 47, 1.2), (250, 50, 1.2), (20, 52, 1.1), (505, 44, 1.2), (690, 52, 1.2), (836, 46, 1.1), (1000, 60, 1.3)))

# --- The mill, its wheel in the stream.
mill = Shape().box((8, 7, 7), look=0).slab([(-5.2, 0), (5.2, 0), (0, 5)], 8.4, (0, 0, 7), 1)
for x, z in ((-2, 4), (2, 4), (0, 8.2)):
    mill.box((1.3, 0.3, 1.3), (x, -3.6 if z < 8 else -4.25, z), 2)
mill.box((1.6, 0.3, 2.8), (0, -3.6, 0), 3)
for k in range(12):
    a = k / 12 * math.tau
    mill.tube([(6, -1, 2.6), (6 + math.cos(a) * 3.4, -1, 2.6 + math.sin(a) * 3.4)], 0.16, 3, 5)
    mill.box((0.9, 2.0, 0.9), (6 + math.cos(a) * 3.3, -1, 2.2 + math.sin(a) * 3.3), 3)
thatch = s.look("thatch", "A88848", "D8BC74", 2, bump=1)
t.put(mill, (t.cream, thatch, t.light, t.wood), 404, 36, 0.1, 1.0, level=-EYE + 0.6)
t.put(arched_bridge(1, 5, 1.0), t.stone, 446, 27, 0.1, 0.8, -1.6, level=-EYE + 1.0)

# --- A field set for a birthday: tents, a long table, lanterns on lines.
for column, far, cloth in ((560, 38, t.red), (622, 40, t.blue)):
    t.put(tent(4.2, 6), (cloth, t.cream, t.gold), column, far, 0.2)
table = Shape().box((9, 1.8, 0.24), (0, 0, 1.3), 0)
for x in (-4, 0, 4):
    table.box((0.3, 1.4, 1.3), (x, 0, 0), 1)
for k in range(9):
    table.lathe([(0.26, 0), (0.3, 0.42)], 8, (-3.8 + k * 0.95, 0.4 * (-1) ** k, 1.54), 2 + k % 2)
table.lathe([(0.9, 0), (0.9, 0.5), (0.6, 0.5), (0.6, 0.95), (0.3, 0.95), (0.3, 1.4)], 14, (0, 0, 1.54), 4, False)
t.put(table, (t.cream, t.wood, t.gold, t.red, t.white), 592, 28, 0.05, 1.15)
line = Shape()
for x in (-9, 0, 9):
    line.tube([(x, 0, 0), (x, 0, 6.4)], 0.16, 0, 6)
for k in range(17):
    x = -8 + k
    line.ball(0.34, (x, 0, 6.0 - 1.1 * abs(math.sin(x / 9 * math.pi))), 1 + k % 3, 8)
t.put(line, (t.wood, t.light, t.red, t.light), 592, 32)

# --- A scarecrow in the corn, an inn with a sign, the wanderer's cart.
crow = Shape().tube([(0, 0, 0), (0, 0, 4.4)], 0.13, 0, 6).tube([(-1.8, 0, 3.2), (1.8, 0, 3.2)], 0.11, 0, 6)
crow.lathe([(0.8, 0), (0.45, 1.9)], 8, (0, 0, 1.7), 1).ball(0.5, (0, 0, 4.1), 2, 9).lathe([(0.95, 0), (0.5, 0.15), (0.4, 0.8)], 9, (0, 0, 4.4), 0)
t.put(crow, (t.wood, t.red, t.cream), 770, 25, 0, 1.2)
walker = person(3.3, 0, 1, None, 3.8, 2)
walker.lathe([(1.0, 0), (0.95, 0.12), (0.45, 0.2), (0.25, 0.9), (0.05, 1.7)], 12, (0, 0, 3.05), 0).ball((0.24, 0.16, 0.6), (0, -0.28, 2.35), 3, 8)
grey = s.look("grey", "6A7480", "98A2AC", 1)
skin = s.look("skin", "D8A078", "F0C4A0", 1)
t.put(walker, (grey, skin, t.wood, t.white), 1012, 20.5, 0.4, 1.2)
cart = Shape().box((3.4, 1.7, 0.9), (0, 0, 1.0), 0)
for x in (-1.1, 1.1):
    disc(cart, 0.9, 0.16, (x, -1.0, 0.85), 1, 14)
    disc(cart, 0.25, 0.2, (x, -1.1, 0.85), 2, 8)
for k in range(5):
    cart.lathe([(0.26, 0), (0.26, 1.0), (0.01, 1.6)], 8, (-1.3 + k * 0.65, 0.2 * (-1) ** k, 1.7), 3 + k % 3)
t.put(cart, (t.wood, t.dark, t.wood, t.red, t.blue, t.gold), 1040, 21.5, -0.1, 1.25)
t.put(horse(), (t.cream, t.red, t.gold, t.wood), 1064, 22, 0, 1.0)
gourd = Shape()
for k in range(6):
    a = k / 6 * math.tau
    gourd.ball((0.4, 0.4, 0.45), (math.cos(a) * 0.32, math.sin(a) * 0.32, 0.4), 0, 8)
gourd.tube([(0, 0, 0.75), (0.1, 0, 1.1)], 0.07, 1, 5)
gourd = s.mesh(gourd, (s.look("orange", "E07A1C", "FFA83C", 1), t.green))
fence = Shape().box((10.6, 0.14, 0.2), (0, 0, 0.5)).box((10.6, 0.14, 0.2), (0, 0, 1.05))
for k in range(9):
    fence.box((0.24, 0.24, 1.5), (-5.2 + k * 1.3, 0, 0))
fence = s.mesh(fence, t.white)
for column in (44, 218, 860):
    t.put(fence, None, column, 27)
for column, far in ((40, 23.5), (52, 24), (222, 23.5), (735, 23)):
    t.put(gourd, None, column, far, up=0, size=1.4)
sheep = Shape().ball((0.9, 0.5, 0.55), (0, 0, 0.95), 0).ball((0.28, 0.24, 0.28), (0.95, 0, 1.2), 1, 8)
for x in (-0.5, 0.5):
    sheep.tube([(x, -0.2, 0.7), (x, -0.2, 0)], 0.1, 1, 5)
sheep = s.mesh(sheep, (t.white, t.dark))
for k, column in enumerate((300, 318, 340, 356)):
    t.put(sheep, None, column, 30 + k % 2 * 6, 0.4 * (-1) ** k, 1.3, 0)

t.meadow(("4E8A2E", "86B03E", "B8D05A", "3E6E2A"), (), 0.45, 1100)
sun_ = [s.mesh(sunflower(k, 2 + k % 2, 2.1), (t.green, s.look("ray", "F0A818", "FFDC4A", 1, glow=0.3), s.look("heart", "4A2A14", "7A4A24", 3))) for k in range(3)]
cabbage = Shape()
for k in range(9):
    blade_leaf(cabbage, (0, 0, 0), k * 2.4, 0.75 - k * 0.04, 0.3, 0.6 + k * 0.12, 0.7, k % 2)
cabbage.ball(0.34, (0, 0, 0.36), 1, 10)
cabbage = s.mesh(cabbage, (s.look("cab", "5E9A5A", "98C888", 1), s.look("cab2", "A8D890", "D8F0B8", 1)))
front(t, (sun_[0], cabbage, sun_[1], gourd, cabbage, sun_[2], cabbage), uneven(21, 4), 5)
litter(t, (tuft(t, ("3E7A26", "7AAA3A"), 0.8, 2), tuft(t, ("6A9A2E", "B8D05A"), 0.6, 3), s.mesh(boulder((0.5, 0.4, 0.28), 4), t.stone), s.mesh(Shape().ball(0.16, (0, 0, 0.3), 0, 6).ball(0.14, (0.4, 0.1, 0.26), 0, 6).ball(0.15, (0.1, 0.4, 0.34), 0, 6), t.white)), 90, 6)
t.clouds("FFFFFF", ((40, 110, 130, 0.5), (236, 60, 110, 0.5), (380, 150, 120, 0.5), (600, 70, 150, 0.55), (790, 130, 120, 0.5), (980, 70, 130, 0.45), (150, -80, 140, 0.5), (900, -70, 130, 0.5), (480, -60, 120, 0.5)), 33)
t.finish(heaven(((-160, "2E74B8"), (0, "52A0DC"), (180, "A4D2EA"), (290, "F0EBCF"), (480, "F0EBCF")), ((330, 200, 80, "FFF0C0", 0.5),)))
