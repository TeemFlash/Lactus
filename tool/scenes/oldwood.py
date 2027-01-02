"""The Old Wood of the Long Road: shepherds of the trees with faces of their
own, a round house with a light on, a spider's glen, a pool, a tower of old."""

from tales import *

t = Tale("oldwood", (330, 0.8, 3.0, (1, 0.94, 0.7), 0.04), (170, "7C9C70", "B8CC98"), (0.36, 0.5, 0.42), 0.8, seed=72, big=1.22, style=duotone(((0, "061410"), (0.2, "0E3A30"), (0.42, "2E7A52"), (0.66, "9CCB6E"), (1, "F6FBC4")), 40))
s, dice = t.s, t.dice
s.fill(690, 0.6, 1.0)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.8 + rough(x / 16, y / 16, 3, 5) * 1.3 * smooth(far, 5, 22) + smooth(far, 40, 160) * 10
    middle = at(560, 32)
    pool = smooth(np.hypot((x - middle[0]) * 0.8, y - middle[1]) + rough(x / 5, y / 5, 8, 3) * 1.5, 14.5, 11)
    return z * (1 - pool) + (-EYE - 2) * pool


def tint(x, y, z, slope):
    color = fade(fields(x, y, 6, 9, "2E5A2A", "6A9238"), rgb("6E5434"), smooth(rough(x / 9, y / 9, 11), 0.15, 0.5))
    return fade(color, rgb("7A7058"), smooth(z, -EYE + 0.6, -EYE - 0.1))


t.land(ground, tint, 300)
t.water("1E5A50", "4E9A7C", 200)

# --- The shepherds of the trees: one before you, three in council.
for k, (column, far, size, turn) in enumerate(((140, 32, 1.12, 0), (400, 46, 1.0, 0.3), (446, 50, 1.15, -0.1), (494, 45, 0.95, -0.4))):
    colors = (("2E5A22", "6A9A34", "C0D05C"), ("4A6A22", "98A83A", "E0D06A"), ("1E4E2E", "4E8A4A", "A0C870"))[k % 3]
    for part in treeman(t, 6 + k * 4, size, colors):
        t.put(part, None, column, far, turn, size)

# --- Great old trunks, farther and farther off.
bark = s.look("oldbark", "44382A", "7A664A", 0.8, stretch=(2, 2, 0.4), bump=1.4)
giants = []
for k, colors in enumerate((("1E4A22", "4A7E2E", "9CBC50"), ("2A5220", "64902E", "B8C858"))):
    giants.append(t.tree(colors, 17, 2.2, 10, 40 + k, 3.0, 9000, bark, 0.5))
for k, (column, far, size) in enumerate(((26, 62, 1.3), (232, 64, 1.4), (300, 50, 1.1), (345, 84, 1.5), (650, 70, 1.4), (704, 92, 1.5), (850, 62, 1.2), (900, 90, 1.5), (1040, 80, 1.5), (180, 100, 1.6), (76, 108, 1.6), (570, 105, 1.6), (780, 100, 1.5), (980, 110, 1.6))):
    for part in giants[k % 2]:
        t.put(part, None, column, far, k * 1.7, size)
trunks = [s.mesh(trunk(46, 2.4, 60 + k, 0.03, 7)[0], bark) for k in range(3)]
for k in range(34):
    t.put(trunks[k % 3], None, k * 31.8 + dice.randn() * 6, 120 + dice.rand() * 60, k, 1.2)

# --- The round house of a merry man, yellow light in it, lilies by the water.
hut = Shape().lathe([(4.4, 0), (4.6, 3.6)], 18, look=0, smooth=False).lathe([(6.0, 0), (4.6, 2.0), (1.0, 4.6), (0.1, 4.9)], 18, (0, 0, 3.2), 1)
disc(hut, 1.3, 0.5, (0, -4.7, 1.5), 2, 18)
for x in (-2.7, 2.7):
    disc(hut, 0.75, 0.5, (x, -3.95, 2.1), 3, 14)
hut.box((0.9, 0.9, 3), (2, 0.6, 5.4), 4)
t.put(hut, (t.cream, s.look("thatch", "A88C3C", "E0C868", 2, bump=1), t.blue, t.light, t.stone), 640, 34, 0, 1.15)
lily = Shape().lathe([(0.7, 0), (0.75, 0.1)], 12, look=0, smooth=False).ball((0.3, 0.3, 0.26), (0.1, 0, 0.3), 1, 8)
lily = s.mesh(lily, (t.green, t.white))
for k in range(9):
    s.put("land", lily, (*at(540 + k * 5.5, 27 + k * 7 % 17)[:2], SEA + 0.05), k, 1.3)

# --- The glen of the spider.
web = Shape()
for k in range(9):
    a = k / 9 * math.pi
    web.tube([(-math.cos(a) * 7, 0, 7 + math.sin(a) * 6), (math.cos(a) * 7, 0, 7 - math.sin(a) * 6)], 0.09, 0, 4)
for r in (1.4, 2.6, 3.8, 5.0, 6.1):
    web.tube([(math.cos(a) * r, 0, 7 + math.sin(a) * r * 0.86) for a in np.linspace(0, math.tau, 19)], 0.08, 0, 4)
silk = s.look("silk", "D8E0DC", "FFFFFF", 1, glow=0.3)
t.put(web, silk, 796, 25, 0.1, 0.9, 1.0)
spider = Shape().ball((1.5, 1.2, 1.3), (0, 0, 1.6), 0, 12).ball((0.8, 0.7, 0.7), (0, -1.5, 1.2), 0, 10)
for x in (-0.3, 0.3):
    spider.ball(0.17, (x, -2.1, 1.45), 1, 6)
for side in (-1, 1):
    for k in range(4):
        y = -1.3 + k * 0.7
        spider.tube([(side * 0.5, y, 1.3), (side * 2.2, y - 0.4 + k * 0.3, 3.0), (side * 3.6, y - 0.8 + k * 0.6, 0)], (0.24, 0.17, 0.08), 0, 6)
t.put(spider, (t.dark, t.red), 822, 20, 0.2, 1.1, 0)
for column in (762, 850):
    t.put(Shape().ball((0.7, 0.6, 1.6), (0, 0, 4.4), 0, 10).tube([(0, 0, 6), (0, 0, 11)], 0.06, 0, 4), silk, column, 31)

# --- A broken tower under ivy, and small things on the floor of the wood.
ruin = Shape()
for k in range(14):
    a = k / 14 * math.tau
    ruin.box((2.2, 1.0, 6 + 8 * dice.rand()), (math.cos(a) * 4.4, math.sin(a) * 4.4, -0.5), 0, a + math.pi / 2)
t.put(ruin, s.look("ruin", "6E7264", "A8AC94", 0.6, bricks=(1.4, 0.8)), 968, 38, 0, 1.0, -0.4)
cap = Shape().lathe([(0.22, 0), (0.16, 0.9)], 8, look=0).lathe([(0.85, 0), (0.7, 0.35), (0.3, 0.62), (0.02, 0.7)], 12, (0, 0, 0.8), 1)
for k in range(5):
    cap.ball((0.12, 0.12, 0.06), (math.cos(k * 1.3) * 0.5, math.sin(k * 1.3) * 0.5, 1.33), 0, 6)
cap = s.mesh(cap, (t.cream, t.red))
for k, column in enumerate((62, 72, 236, 330, 340, 700, 712, 906, 1030)):
    t.put(cap, None, column, 19 + k % 3 * 2, k, 1.2 + k % 2 * 0.5, 0)

ferns = [s.mesh(fern(k, 10, 2.5), (s.look("fern", "0C2A20", "1E4A30", 1), s.look("fern2", "123A28", "2A6038", 1))) for k in range(3)]
front(t, (ferns[0], ferns[1], ferns[2]), uneven(23, 8), 9, 1.0)
litter(t, (tuft(t, ("1E5230", "3E7E38"), 0.9, 2), tuft(t, ("2A5A2A", "78A048"), 0.7, 3), cap, s.mesh(fern(7, 7, 1.0), (t.green, t.green)), s.mesh(boulder((0.6, 0.5, 0.35), 4), t.stone)), 80, 7)
sky = heaven(((-160, "1E4A34"), (0, "3A6E44"), (150, "7EA868"), (290, "C8D8A0"), (480, "C8D8A0")), ((330, 60, 150, "F8FFC8", 0.55),))
y, x = grid()
crowns = ringed(x, y, 34, 22, 5, 4) * 0.45 + (20 - y) / 90
sky = fade(sky, bgr("1C4228") * (1 + 0.2 * np.round(ringed(x, y, 14, 12, 6, 4)))[..., None], smooth(crowns, 0.75, 0.8) * 0.9)
t.finish(sky, ("sky", "land", "near"))
