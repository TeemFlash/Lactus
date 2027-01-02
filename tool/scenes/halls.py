"""The Halls under the Mountain on the Long Road: pillars without end, a stair
and a narrow bridge over the deep with a shadow of fire behind it, a tomb in a
beam of light, a gate whose letters shine, a well, a hoard, carts for ore."""

from tales import *

t = Tale("halls", (140, 1.2, 0.8, (0.6, 0.76, 1.0), 0.3), (150, "2A3654", "1C2438"), (0.34, 0.42, 0.58), 1.0, seed=74, big=1.18, style=several(scratch("BFE0FF", 3, 0.55), neon(5, 0.6, 190)))
s, dice = t.s, t.dice


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.6 + rough(x / 14, y / 14, 3, 4) * 0.35
    deep = smooth(off(column, 640), 88, 80) * smooth(far, 21, 23)
    return z * (1 - deep) + (-EYE - 24) * deep


def tint(x, y, z, slope):
    column, far = around(x, y)
    tiles = ((np.floor(x / 3.2) + np.floor(y / 3.2)) % 2)[..., None]
    color = fields(x, y, 7, 9, "4A5468", "77829A") * (0.8 + 0.25 * tiles)
    return fade(color, rgb("2A2430"), smooth(slope, 0.2, 0.4))


t.land(ground, tint, 200, 0.4)
stone = s.look("hewn", "5A647C", "96A0B4", 0.4, bricks=(3.2, 1.6))
rune = s.look("rune", "7CE8FF", "E0FCFF", 1, glow=4)
lava = s.look("lava", "FF6A1A", "FFD050", 0.15, glow=4)
cavern(s, "land", s.look("cave", "C8C8C8", "FFFFFF", 0.12, tinted=True, bump=1), "2A3048", "5E6880", 12, 130, 150)


def pier(high=62):
    """Looks: stone, gold, rune."""
    p = Shape().box((7, 7, 2)).box((6, 6, 1.2), (0, 0, 2)).box((4.6, 4.6, high), (0, 0, 3))
    for z in (9, 24, 40):
        p.box((5.3, 5.3, 1.1), (0, 0, z), 1)
    for x in (-2.3, 2.3):
        for y in (-2.3, 2.3):
            p.box((1.2, 1.2, high), (x, y, 3), 0)
    runes(p, (0, -2.5, 21), 2.2, 4, 2, high, 0.13)
    return p


pier = s.mesh(pier(), (stone, t.gold, rune))
for column, far in ((34, 44), (62, 64), (206, 40), (232, 60), (250, 84), (428, 46), (476, 78), (520, 56), (752, 58), (772, 88), (868, 52), (984, 38), (1016, 58), (1036, 82), (350, 96), (1062, 104)):
    t.put(pier, None, column, far, 0, 1, -0.2)

# --- The tomb, a beam of day on it, a book, and a stair behind.
tomb = Shape().box((8.4, 4.2, 0.6)).box((7.4, 3.2, 2.2), (0, 0, 0.6)).box((7.9, 3.7, 0.5), (0, 0, 2.8))
runes(tomb, (-2.4, -1.75, 2.2), 1.2, 6, 1, 4, 0.09, False)
tomb.box((1.4, 1.0, 0.25), (1.6, -0.6, 3.3), 2)
t.put(tomb, (t.white, rune, t.cream), 134, 27, 0.0, 1.15, 0)
s.lamp((*at(134, 26)[:2], 14), 9000, (0.8, 0.92, 1), 1.5)
stairs = Shape()
for k in range(16):
    stairs.box((12, 1.3, 1.1 * (k + 1)), (0, k * 1.3, 0))
t.put(stairs, stone, 300, 74)

# --- The gate whose letters shine by the moon.
gate = Shape()
gate.slab([(-8, 0), (8, 0), (8, 12), (5.5, 17), (0, 20), (-5.5, 17), (-8, 12)], 2, look=0)
for r in (6.6, 5.9):
    gate.tube([(-r, -1.1, 0)] + [(-r * math.cos(a), -1.1, 11 + math.sin(a) * r * 1.05) for a in np.linspace(0, math.pi, 15)] + [(r, -1.1, 0)], 0.13, 1, 5)
gate.box((0.2, 0.2, 15), (0, -1.1, 0), 1)
for side in (-1, 1):
    gate.tube([(side * 3.4, -1.1, 0), (side * 3.4, -1.1, 6)], 0.2, 1, 5)
    for k in range(7):
        a = 0.2 + k * 0.45
        gate.tube([(side * 3.4, -1.1, 6), (side * 3.4 + math.cos(a) * 2, -1.1, 6.6 + math.sin(a) * 2.6)], 0.1, 1, 4).ball(0.3, (side * 3.4 + math.cos(a) * 2, -1.1, 6.6 + math.sin(a) * 2.6), 1, 6)
for k in range(5):
    a = k * math.tau / 5 + math.pi / 2
    gate.tube([(0, -1.15, 13.4), (math.cos(a) * 1.3, -1.15, 13.4 + math.sin(a) * 1.3)], (0.24, 0.05), 1, 5)
t.put(gate, (stone, rune), 350, 38, 0.0, 1.05)

# --- The bridge without a rail, fire far below, the shadow at its end.
span = Shape()
for k in range(25):
    x = -22 + k * 1.84
    span.box((1.9, 2.2, 0.8 + 3.4 * (x / 22) ** 4), (x, 0, -0.8 - 3.4 * (x / 22) ** 4 + 0.3), 0)
s.put("land", s.mesh(span, stone), (*at(640, 32)[:2], -EYE + 1.6), facing(640), 1.0)
s.put("land", s.mesh(Shape().lathe([(70, 0), (70, 0.1)], 40), lava), (*at(640, 90)[:2], -EYE - 18), 0)
s.lamp((*at(640, 50)[:2], -EYE - 8), 60000, (1, 0.42, 0.12), 4)
shade = Shape().ball((2.6, 1.6, 3.4), (0, 0, 8.4), 0, 14).ball((1.1, 1.0, 1.3), (0, -0.9, 12.2), 0, 12)
for side in (-1, 1):
    shade.tube([(side * 0.8, -0.6, 13), (side * 2.0, -0.6, 14.2), (side * 2.2, -1, 15.6)], (0.5, 0.36, 0.06), 0, 7)
    shade.ball(0.26, (side * 0.45, -1.8, 12.4), 1, 6)
    shade.tube([(side * 1.2, 0, 6), (side * 1.9, -0.6, 3), (side * 1.6, 0, 0)], (1.1, 0.8, 0.6), 0, 8)
    shade.slab([(side * 1.4, 10.4), (side * 5, 16.5), (side * 10.5, 15.5), (side * 9.0, 11.6), (side * 7.4, 12.0), (side * 6.6, 8.4), (side * 4.8, 9.0), (side * 2.0, 6.4)], 0.3, (0, 1, 0), 0)
    shade.tube([(side * 2.2, 0, 10.4), (side * 4.2, -1.2, 8.6), (side * 5.2, -2.4, 10.4)], (0.8, 0.6, 0.4), 0, 8)
shade.tube([(5.2, -2.4, 10.4), (6.6, -2.6, 13.2), (6.2, -2.6, 16), (7.6, -2.6, 18)], (0.4, 0.5, 0.36, 0.05), 1, 7)
for k in range(16):
    a = k / 16 * math.tau
    shade.lathe([(0.5, 0), (0.7, 1.0), (0.05, 3 + dice.rand() * 2.4)], 6, (math.cos(a) * 1.9, math.sin(a) * 1.4, 0), 1)
shade.lathe([(0.7, 0), (0.05, 2.6)], 7, (0, 0, 13), 1)
t.put(shade, (t.dark, lava), 700, 31, 0.15, 1.05, level=-EYE + 1.6)

# --- A well, a hoard, carts on rails, crystals, a fire.
well = Shape().lathe([(2.2, 0), (2.2, 1.5), (1.6, 1.5), (1.6, 0.2)], 16, look=0, smooth=False)
for x in (-1.9, 1.9):
    well.box((0.3, 0.3, 4), (x, 0, 0), 1)
well.box((4.4, 0.3, 0.3), (0, 0, 4), 1).tube([(0, 0, 4), (0, 0, 2.2)], 0.07, 1, 4).lathe([(0.35, 0), (0.45, 0.7)], 8, (0, 0, 1.6), 1)
t.put(well, (t.stone, t.wood), 268, 25, 0.1, 1.2)
heap = Shape().ball((6, 3.6, 2.6), (0, 0, 0), 0, 16)
for k in range(46):
    a, r = dice.rand() * math.tau, dice.rand() ** 0.5
    x, y = math.cos(a) * r * 6, math.sin(a) * r * 3.6
    heap.box((0.7, 0.4, 0.35), (x, y, 2.5 * math.sqrt(max(0, 1 - r * r))), k % 4 == 0, a)
heap.lathe([(0.5, 0), (0.15, 0.7), (0.8, 1.7)], 10, (-2.2, -1.8, 1.7), 0).lathe([(1.4, 0), (1.3, 0.2), (0.1, 0.5)], 16, (2.4, -2.6, 1.2), 1, tilt=1.2)
t.put(heap, (t.gold, t.red), 824, 30, 0, 1.0, 0)
cart = Shape().box((3.2, 2.2, 1.7), (0, 0, 0.8), 0, top=1.2)
for x in (-1, 1):
    disc(cart, 0.55, 0.2, (x, -1.2, 0.55), 1, 12)
for k in range(9):
    cart.ball(0.5, (-1.2 + k % 5 * 0.6, (k // 5) * 0.6 - 0.3, 2.6), 2, 6)
for column in (900, 926):
    t.put(cart, (t.wood, t.dark, rune), column, 25, 0, 1.15, 0.1)
t.put(Shape().box((19, 0.2, 0.2), (0, -0.9, 0)).box((19, 0.2, 0.2), (0, 0.9, 0)), t.dark, 913, 25, up=0)
for k, column in enumerate((8, 560, 1064, 402, 480)):
    t.put(crystals(20 + k), rune if k % 2 else s.look("gem", "B07AF0", "F0D0FF", 1, glow=2), column, 27, 0, 1.7, 0)
smith = s.mesh(dwarf(), (t.red, s.look("skin", "D8A078", "F0C4A0", 1), t.gold, t.stone))
for column in (840, 948, 292):
    t.put(smith, None, column, 23, 0.2, 1.3, 0)
for column in (87, 200, 410, 530, 780, 1000):
    torch = Shape().lathe([(0.18, 0), (0.28, 3.4), (0.6, 3.9)], 8).lathe([(0.45, 0), (0.6, 0.6), (0.02, 1.9)], 8, (0, 0, 3.8), 1)
    t.put(torch, (t.dark, t.light), column, 29, 0, 1.2, 0)
    s.lamp((*at(column, 27)[:2], -1), 1500, (1, 0.62, 0.26), 0.5)
shield = Shape()
disc(shield, 0.95, 0.16, (0, 0, 0.8), 0, 20)
disc(shield, 0.3, 0.3, (0, -0.06, 0.8), 1, 12)
shield = s.mesh(shield, (t.red, t.gold))
axe = s.mesh(Shape().tube([(0, 0, -0.2), (0.5, 0, 2.0)], 0.07, 0, 6).slab([(0.3, 1.5), (1.2, 1.2), (1.3, 2.1), (0.5, 1.95)], 0.1, look=1), (t.wood, t.stone))
coins = Shape()
for k in range(70):
    a, r = dice.rand() * math.tau, dice.rand() ** 0.5
    coins.lathe([(0.13, 0), (0.13, 0.04)], 8, (math.cos(a) * r * 1.2, math.sin(a) * r * 0.5, 0.45 * (1 - r)), 0, False)
coins = s.mesh(coins, t.gold)
frost = s.look("frost", "2E6A9A", "A8E4FF", 1, glow=0.35)
violet = s.look("violet", "5A2E8A", "D8A8FF", 1, glow=0.35)
front(t, (coins, shield, s.mesh(crystals(31), frost), axe, coins, s.mesh(crystals(32), violet)), uneven(17, 6), 7, 0.9)
litter(t, (s.mesh(boulder((0.7, 0.5, 0.4), 4), t.stone), coins, s.mesh(Shape().box((1.5, 0.8, 0.5), tilt=0.1), stone)), 46, 8, 9, 22)
for k in range(12):
    s.put("near", s.mesh(boulder((0.8, 0.6, 0.5), k), t.stone), (*at(k * 90 + dice.randn() * 9, 5.5)[:2], -6.0), k)
sky = np.broadcast_to(bgr("0C0E18"), (TALL + OVER, ROUND, 3)).copy()
t.finish(sky, ("sky", "land", "near"), 1.15)
