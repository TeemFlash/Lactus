"""The Running Track, the second place of the World of Fitness: red lanes go
all the way round under a striped morning sun, past a shoe as large as a house,
treadmills, hurdles, a stopwatch, the finish and the stands."""

from fitness import *

t = Fit("track", (420, 0.75, 2.5, (1, 0.96, 0.86), 0.08), (2600, "A8F0E4", "58CCDC"), (0.75, 0.95, 1.0), 0.85, seed=102)
s = t.s
s.fill(900, 0.6, 1.3)
t.leafy = [s.look(f"leafy{k}", a, b, 0.7, bump=0.6, glow=0.1) for k, (a, b) in enumerate((("2C9C50", "64CC58"), ("3CAC48", "8CDC5C"), ("1E8C5C", "4CC080")))]
LANES = (17.0, 20.5, 24.5, 29.5, 35.5)


def tint(column, far, x, y):
    mown = (np.floor(column / 45).astype(int) % 2)
    color = paint(("5CC83C", "78DC4C"), mown)
    track = (far > 14) & (far < 44)
    color = np.where(track[..., None], paint(("F05A3C", "FC7048"), np.searchsorted(LANES, far) % 2), color)
    color = t.flecks(color, x, y, 0.13, 0.6)
    sand = (off(column, 660) < 105) & (far > 8.6) & (far < 11.6)
    color = np.where(sand[..., None], fields(x, y, 1.2, 5, "F0CC80", "FFE8B0"), color)
    color = np.where(((off(column, 660) < 109) & (far > 8.4) & (far < 11.9) & ~sand)[..., None], rgb("FFFFFF"), color)
    for lane in (14.2, *LANES, 43.6):
        color = np.where((np.abs(far - lane) < 0.010 * lane)[..., None], rgb("FFFFFF"), color)
    # The finish: a chequered band, and staggered marks for the start.
    here = off(column, 905) * far / FOCUS
    check = track & (here < 3.2)
    color = np.where(check[..., None], paint(("FFFFFF", "28243C"), (np.floor((column - 905) * far / FOCUS / 1.6) + np.floor(far / 1.6)).astype(int) % 2), color)
    marks = track & (off(column, 560 - (far - 14) * 1.4) * far / FOCUS < 0.35)
    return np.where(marks[..., None], rgb("FFFFFF"), color)


t.floor(tint, reach=190)

# --- Round it all the town: stands full of people, trees, masts with lights.
dice = t.dice
town = Shape()
for k in range(46):
    column = k * 23.5 + dice.randn() * 3
    wide, high = 16 + dice.rand() * 14, 34 + dice.rand() ** 2 * 62
    house = Shape().box((wide, 12, high), look=k % 4)
    if k % 3 == 0:
        house.slab([(-wide / 2, 0), (wide / 2, 0), (0, wide * 0.5)], 12, (0, 0, high), (k + 1) % 4)
    elif k % 3 == 1:
        house.lathe([(wide * 0.3, 0), (wide * 0.3, 6), (0.3, 12)], 14, (0, 0, high), (k + 2) % 4, False)
    for j in range(int(high / 8)):
        for i in range(3):
            house.box((wide * 0.16, 0.6, 3.6), (wide * (i - 1) * 0.28, -6.1, 5 + j * 7.6), 4)
    stand_in(town, house, column, 184, -2)
t.scenery(town, (s.look("town a", "F49CB8", "FFC0D0", 0.1, bump=0), s.look("town b", "8CC8F0", "B4E0FC", 0.1, bump=0), s.look("town c", "FCD890", "FFECB8", 0.1, bump=0), s.look("town d", "B8A0EC", "D4C4FC", 0.1, bump=0), t.white))
trees = Shape()
for k in range(40):
    column = k * 27 + dice.randn() * 6
    if off(column, 1010) < 62 or off(column, 134) < 30:
        continue
    size = 6 + dice.rand() * 4
    tree = Shape().tube([(0, 0, 0), (0, 0, size)], 0.9, 0, 7)
    for j in range(5):
        a = j * 2.5
        tree.ball(size * (0.62 - 0.05 * j), (math.cos(a) * size * 0.4, math.sin(a) * size * 0.3, size * (1.15 + 0.17 * j)), 1 + (k + j) % 3, 10)
    stand_in(trees, tree, column, 112 + dice.rand() * 14)
t.scenery(trees, (t.brown, t.leafy[0], t.leafy[1], t.leafy[2]))
for column in (236, 470, 800):
    mast = Shape()
    for x in (-1.6, 1.6):
        mast.tube([(x, 0, 0), (x * 0.5, 0, 44)], 0.45, 0, 6)
    for k in range(9):
        mast.tube([(-1.5, 0, 2 + k * 4.6), (1.5, 0, 6 + k * 4.6)], 0.25, 0, 5)
    mast.box((12, 1, 8), (0, 0, 43), 1)
    for i in range(4):
        for j in range(3):
            disc(mast, 1.1, 0.4, (-4.3 + i * 2.9, -0.7, 44.6 + j * 2.5), 2, 10)
    t.gear(mast, (t.white, t.navy, t.lamp), column, 92, 0, 1.0)
people = Shape()
spots = [(c + dice.randn() * 4, 52 + dice.rand() * 30, 0) for c in range(205, 870, 15) if min(off(c, m) for m in (298, 402, 650, 740)) > 28]
small_people(people, spots, dice, (0, 1), (2, 3, 4, 5, 6, 7), 5.5)
t.scenery(people, (t.skin, t.brown, t.pink, t.violet, t.yellow, t.blue, t.white, t.navy))
# One who jumps into the sand, a balloon with a basket.
t.man({**RUN, "lknee": (1.9, 0, 3.6), "lfoot": (3.2, 0, 2.6), "rknee": (1.5, 0, 3.0), "rfoot": (2.9, 0, 1.9), "lhand": (1.4, 0.7, 7.9), "lelbow": (0.4, 0.5, 7.2)}, 6, t.skin, t.red, t.white, t.yellow, 642, 10.6, t.black, size=0.6, up=1.6)
balloon = Shape().ball((11, 11, 12), (0, 0, 24), 0, 24).lathe([(7.5, 13.6), (2.2, 7)], 24, look=0).box((4, 4, 3), look=2)
for k in range(12):
    a = k / 12 * math.tau
    if k % 2:
        balloon.tube([(math.cos(a) * math.cos(b) * 11.15, math.sin(a) * math.cos(b) * 11.15, 24 + math.sin(b) * 12.15) for b in np.linspace(-1.1, 1.5, 14)], [0.9 + 1.2 * math.cos(b) for b in np.linspace(-1.1, 1.5, 14)], 1, 6)
for x in (-1.8, 1.8):
    balloon.tube([(x, -1.8, 3), (x * 1.3, -2, 8)], 0.15, 2, 4)
t.gear(balloon, (t.violet, t.yellow, t.brown), 560, 110, 0, 1.25, 52)

# --- The shoe: people could live in it.
shoe = s.mesh(sneaker(), (t.pink, t.violet, t.yellow, t.white, t.navy))
s.put("land", shoe, t.stand(134, 66, 0), facing(134, 0.3), 6.8)
# --- Two treadmills with their runners.
mill = Shape().box((13, 5.4, 1.5), (0, 0, 0.4), 0).box((11.6, 4.0, 0.3), (0, 0, 1.85), 1)
for k in range(7):
    mill.box((0.5, 4.0, 0.1), (-5 + k * 1.7, 0, 2.12), 3)
for y in (-2.4, 2.4):
    mill.tube([(5.6, y, 1.4), (7.0, y, 11.4), (3.6, y, 10.4)], 0.42, 0, 8)
mill.box((1.0, 5.4, 3.4), (7.1, 0, 10.2), 2, tilt=-0.3).box((0.3, 4.0, 2.0), (6.5, 0, 11.0), 4, tilt=-0.3)
for column, suit, skin, band, c in ((298, t.violet, t.brown, t.yellow, t.orange), (402, t.orange, t.skin, t.white, t.blue)):
    t.gear(mill, (c, t.black, t.white, t.steel, t.lamp), column, 50, 0.0, 1.5)
    t.man(RUN, 14.5, skin, suit, band, t.white, column, 50, t.black, size=1.5, up=2.0, x=-1.2)

# --- Hurdles on the lanes, blocks at the start, a cone.
hurdle = Shape()
for x in (-3.4, 3.4):
    hurdle.tube([(x, -2, 0.2), (x, 1, 0.2), (x, 1, 6)], 0.28, 0, 6)
for k in range(5):
    hurdle.box((1.6, 0.4, 1.5), (-3.2 + k * 1.6, 0.9, 5), 1 + k % 2)
hurdle = s.mesh(hurdle, (t.navy, t.yellow, t.pink))
for column, far in ((488, 27), (530, 33), (566, 39.5)):
    s.put("land", hurdle, t.stand(column, far, 0), facing(column, 0.3), 1.15)

# --- A stopwatch on a stand, drink for all, cones.
t.gear(Shape().lathe([(4.4, 0), (3.8, 1.6)], 26, smooth=False), t.navy, 650, 52, 0, 1.6)
t.gear(stopwatch(), (t.yellow, t.white, t.red, t.navy), 650, 52, 0, 2.7, 0.9)
t.gear(bottle(), (t.teal, t.pink, t.white), 726, 48, 0, 2.5)
t.gear(bottle(), (t.yellow, t.blue, t.white), 750, 50, 0, 1.9)
cone = Shape().box((2.4, 2.4, 0.3), look=0).lathe([(0.95, 0.3), (0.2, 3.2)], 14, look=0).lathe([(0.72, 0), (0.5, 0.7)], 14, (0, 0, 1.3), 1)
for column, far in ((500, 17), (776, 30), (210, 21), (1010, 24)):
    t.gear(cone, (t.orange, t.white), column, far, 0.3, 0.8 if far < 20 else 1.0)

# --- The finish: an arch full of air, balloons on both sides.
arch = Shape()
bow = np.array([(math.cos(a) * 17, 0, math.sin(a) * 21) for a in np.linspace(0, math.pi, 25)])
for k in range(24):
    arch.tube(bow[k : k + 2] + (bow[k : k + 2] - bow[k : k + 2].mean(0)) * 0.05, 2.7, k // 2 % 3, 14)
arch.box((26, 0.8, 4.4), (0, -2.6, 13), 2)
for k in range(20):
    for j in range(3):
        if (k + j) % 2:
            arch.box((1.3, 0.2, 1.3), (-12.35 + k * 1.3, -3.1, 13.2 + j * 1.35), 3)
t.gear(arch, (t.pink, t.yellow, t.white, t.black), 905, 50, 0, 1.15)
t.man(STAR, 14, t.skin, t.blue, t.pink, t.yellow, 905, 42, size=1.15, up=1.2)

# --- The stands with people of all colours.
stand_, dice = Shape(), t.dice
for k in range(6):
    stand_.box((52, 3.4, 2.6 * (k + 1)), (0, k * 3.4, 0), 0)
    for j in range(17):
        if dice.rand() < 0.8:
            stand_.ball((0.95, 0.7, 1.25), (-24 + j * 3, k * 3.4, 2.6 * (k + 1) + 1.1), 1 + dice.randint(5), 8)
            stand_.ball(0.72, (-24 + j * 3, k * 3.4, 2.6 * (k + 1) + 2.9), 6 + dice.randint(2), 8)
for x in (-25, 0, 25):
    stand_.tube([(x, 20, 0), (x, 20, 32)], 0.6, 0, 7)
stand_.slab([(-29, 0), (29, 0), (29, 1.3), (-29, 1.3)], 22, (0, 12, 31), 8)
t.gear(stand_, (t.white, t.pink, t.yellow, t.teal, t.violet, t.orange, t.skin, t.brown, t.blue), 1024, 76, 0, 1.1)

y, x = grid()
sky = heaven(((-160, "2CB0CC"), (60, "4CD0D0"), (300, "D4F8DC"), (480, "D4F8DC")))
sky = np.round(sky / 9) * 9
sky = striped_sun(sky, 262, 178, 82, "FFE850", "FF7C50")
sky = confetti(sky, (
    ("wave", 60, 130, 24, "FFFFFF", -0.1), ("triangle", 110, -60, 26, "F0508C", 0.3), ("dots", 404, -20, 30, "FFFFFF", 0.3),
    ("ring", 480, 150, 24, "F0508C", 0), ("zigzag", 590, -40, 26, "F8D83C", 0.15), ("half", 700, 150, 32, "FF8C50", 0.5),
    ("cross", 770, -70, 24, "FFFFFF", 0.3), ("bars", 850, 70, 32, "6C50C8", -0.6), ("wave", 985, 150, 22, "F8D83C", 0.2),
    ("disc", 1010, -30, 24, "F0508C", 0), ("triangle", 700, -110, 20, "6C50C8", 1.2),
))
flag = Shape().tube([(0, 0, 0), (0, 0, 2.2)], 0.06, 0, 6).slab([(0, 1.1), (1.5, 1.6), (0, 2.2)], 0.08, look=1)
t.show(sky, [
    (36, 5.6, cone, (t.orange, t.white), 0.2, 0.34),
    (330, 5.6, flag, (t.white, t.pink), 0.2, 0.6),
    (640, 5.6, sneaker(), (t.blue, t.white, t.yellow, t.white, t.navy), 0.5, 0.16),
    (880, 5.6, flag, (t.white, t.yellow), 0.1, 0.6),
])
