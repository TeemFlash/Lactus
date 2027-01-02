"""The Great Pool, the fourth place of the World of Fitness, seen from under
water: white tiles with the lines of the lanes, a rubber duck as large as a ship
afloat above, swimmers, goggles somebody lost, a slide, rings, a springboard's
tower and the floats of the lanes overhead."""

from fitness import *

t = Fit("pool", (400, 1.1, 2.2, (0.85, 1.0, 1.0), 0.3), (1100, "48C8E0", "60E0F0"), (0.6, 0.95, 1.0), 1.05, seed=104)
s = t.s
s.fill(940, 0.7, 1.2)
TOP = 44  # where the water ends


def tint(column, far, x, y):
    tile = np.minimum.reduce([x % 4, 4 - x % 4, y % 4, 4 - y % 4])
    color = paint(("B8F0F4", "D4FAFA"), (np.floor(x / 4) + np.floor(y / 4)).astype(int) % 2)
    color = np.where((tile < 0.12)[..., None], rgb("78CCDC"), color)
    lane = np.abs((x + 16) % 32 - 16)
    color = np.where((lane < 2)[..., None], rgb("2050B4"), color)
    # Light that the waves throw on the floor.
    net = np.abs(noise(x / 7 + noise(x / 9, y / 9, 3), y / 7, 5)) + np.abs(noise(x / 5, y / 5, 8)) * 0.5
    return color * (1 + 0.35 * (net < 0.13) + 0.06 * rough(x / 8, y / 8, 21, 3))[..., None]


t.floor(tint, reach=132)
# --- The wall, in tiles, with a border.
tile = s.look("tiles", "A0E4F0", "C8F6FA", 0.06, bricks=(9, 9), bump=0, rough=0.4, glow=0.1)
wall = Shape()
for k in range(40):
    a = (k + 0.5) / 40 * math.tau
    place = (math.sin(a) * 128, math.cos(a) * 128)
    wall.box((20.6, 1, TOP + 6), (*place, 0), 0, -a)
    wall.box((20.7, 1.4, 4), (place[0] * 0.995, place[1] * 0.995, 30), 1 if k % 2 else 2, -a)
s.put("land", s.mesh(wall, (tile, t.orange, t.yellow)), (0, 0, -EYE), 0)

# --- Pictures of small tiles on the wall: a whale, a starfish, waves, a dolphin.
def mosaic(rows, colors):
    m = Shape()
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c != ".":
                m.box((1.9, 0.7, 1.9), ((i - len(row) / 2) * 2, 0, (len(rows) - j) * 2), colors.index(c))
    return m


WHALE = ("......w.w.......", ".......w........", "...bbbbbbb......", "..bbbbbbbbb...b.", ".bbkbbbbbbbb.bbb", ".bbbbbbbbbbbbbb.", ".wwwwwbbbbbbbb..", "..wwwwwwbbbb....")
DOLPHIN = ("......tt........", "....ttttttt.....", "..tttttttttt....", ".ttkttttttttt...", "ttttwwwwwtttt.t.", "...www..w..ttttt", "............ttt.", "............t...")
STARFISH = (".....o.....", ".....o.....", "....ooo....", "oooooyooooo", "..ooyyyoo..", "...ooyoo...", "..ooo.ooo..", "..oo...oo..", ".o.......o.")
SEAHORSE = ("...pp..", "..ppppp", ".ppkp..", ".pppp..", "..pppp.", "...ppyp", "..pppyp", "..pppp.", "...pp..", ".p.pp..", ".ppp...")
art = Shape()
for column, rows in ((40, STARFISH), (222, WHALE), (360, SEAHORSE), (492, DOLPHIN), (590, STARFISH), (668, SEAHORSE), (790, WHALE), (918, STARFISH), (1012, DOLPHIN)):
    stand_in(art, mosaic(rows, "wbtkoyp"), column, 124, 11, 0, 1.15)
t.scenery(art, (t.white, t.blue, t.teal, t.navy, t.orange, t.yellow, t.pink))
# Round windows with a light behind, drains, jets, and people who dive.
ports = Shape()
for column in range(90, 1080, 135):
    port = Shape()
    disc(port, 4.6, 1.2, (0, 0, 6), 0, 22)
    disc(port, 3.5, 0.6, (0, -0.5, 6), 1, 22)
    for k in range(8):
        a = k / 8 * math.tau
        port.ball(0.5, (math.cos(a) * 4, -0.9, 6 + math.sin(a) * 4), 2, 6)
    stand_in(ports, port, column + 8, 123, 2)
t.scenery(ports, (t.steel, t.lamp, t.white))
dice = t.dice
weeds = Shape()
for k in range(15):
    # Coloured sticks to dive for, upright on the floor in threes.
    c, f = k * 72 + 25 + dice.randn() * 8, 26 + dice.rand() * 50
    for j in range(3):
        stick = Shape().lathe([(0.45, 0), (0.45, 4.6)], 9, look=(k + j) % 5).ball((0.7, 0.7, 0.7), (0, 0, 4.8), 5, 8).lathe([(0.9, 0), (0.6, 0.5)], 9, look=5)
        stand_in(weeds, stick, c + j * 40 / f * 1.4, f + j * 1.5, 0, 0, 0.9 + j * 0.15)
t.scenery(weeds, (t.pink, t.yellow, t.lime, t.orange, t.violet, t.white))
for column, far, up, a in ((345, 88, 24, t.pink), (560, 92, 30, t.yellow), (742, 86, 26, t.orange), (1030, 90, 20, t.red), (30, 92, 26, t.violet)):
    t.man(SWIM, 12, (t.skin, t.brown)[column % 2], a, t.white, t.yellow, column, far, t.black, turn=(0, 2.8)[column % 2], size=1.3, up=up / 1.3)
for column, a, b in ((520, t.pink, t.white), (700, t.lime, t.yellow), (925, t.orange, t.white)):
    # Swimming rings afloat, from below.
    hoop = Shape()
    for k in range(16):
        q = np.linspace(k, k + 1, 4) / 16 * math.tau
        hoop.tube([(math.cos(p) * 7, math.sin(p) * 7, 0) for p in q], 2.4, k // 2 % 2, 12)
    t.gear(hoop, (a, b), column, 74, 0.2, 1.2, 33)

# --- The duck, its belly under water.
duck = Shape().ball((16, 11, 9), (0, 0, 6), 0, 30).ball((5, 7, 5), (-14, 0, 11), 0, 16)
duck.ball((8.4, 8.0, 8.0), (11, 0, 19), 0, 26).ball((4.6, 3.4, 1.5), (19.5, 0, 18), 1, 14)
duck.ball((7.5, 2.2, 4.6), (-2, -10.4, 8), 2, 16)
duck.ball((1.5, 0.8, 1.9), (14.6, -6.6, 21), 3, 12).ball((0.5, 0.4, 0.6), (15.0, -7.3, 21.8), 4, 8)
sun = s.look("duck", "FFC81C", "FFE050", 0.2, bump=0, rough=0.5, glow=0.45)
wing = s.look("wing", "F08C14", "F8A428", 0.3, bump=0, rough=0.5, glow=0.35)
t.gear(duck, (sun, t.orange, wing, t.black, t.white), 135, 62, 0.25, 1.45, 17)

# --- Goggles on the floor, as wide as a house.
goggles = Shape()
for side in (-1, 1):
    goggles.tube([(side * 5.2 + math.cos(a) * 4.0, 0, 4.0 + math.sin(a) * 3.1) for a in np.linspace(0, math.tau, 26)], 0.9, 0, 9)
    disc(goggles, 3.5, 0.4, (side * 5.2, 0.2, 4.0), 1, 24)
    goggles.tube([(side * 9.2, 0, 4.2), (side * 12, 3, 4.4), (side * 10, 9, 3.4), (0, 12, 2.4)], 0.6, 2, 7)
    goggles.ball((1.4, 0.2, 0.5), (side * 5.2 - 1.3, -0.3, 5.4), 3, 8)
goggles.tube([(-1.4, 0, 4.6), (0, -0.4, 5.2), (1.4, 0, 4.6)], 0.5, 0, 7)
t.gear(goggles, (t.pink, t.teal, t.navy, t.white), 284, 42, 0.15, 1.35)

# --- Swimmers, each on a way of their own.
for column, far, up, size, look, suit, turn in ((262, 56, 20, 1.5, t.skin, t.red, 0.2), (520, 50, 17, 1.7, t.brown, t.lime, 2.9), (838, 54, 21, 1.6, t.skin, t.violet, -0.2)):
    t.man(SWIM, 14, look, suit, t.white, t.orange, column, far, t.black, turn=turn, size=size, up=up / size)

# --- A tower to jump from: its legs, and one who comes down.
tower = Shape()
for x in (-6, 6):
    for y_ in (-3, 5):
        tower.lathe([(1.2, 0), (1.2, TOP + 2)], 14, (x, y_, 0), 0, False)
        for k in range(4):
            tower.lathe([(1.3, 0), (1.3, 2.4)], 14, (x, y_, 6 + k * 10), 1, False)
for k in range(11):
    tower.tube([(-6, -3, 3 + k * 4), (6, -3, 3 + k * 4)], 0.45, 2, 6)
t.gear(tower, (t.white, t.red, t.steel), 404, 60, 0.2, 1.0)
down = {k: (v[0], v[1], 9.2 - v[2]) for k, v in DIVE.items()}
t.man(down, 14, t.skin, t.blue, t.white, t.skin, 446, 50, size=1.7, up=4)

# --- The end of a slide, rings to dive for, a polo ball, boards, a ladder.
slide = Shape()
way = np.array([(-16, 8, 46), (-13, 4, 38), (-4, 0, 31), (6, -2, 24), (13, -3, 15), (16, -4, 7)], float)
q = np.linspace(0, 5, 34)
way = np.stack([np.interp(q, range(6), way[:, k]) for k in range(3)], 1)
for _ in range(8):
    way[1:-1] = (way[:-2] + way[2:] + 2 * way[1:-1]) / 4
for k in range(33):
    slide.tube([way[k], way[k + 1]], 3.6, k // 3 % 2, 16)
disc(slide, 3.0, 0.3, (way[-1][0], way[-1][1] - 1.6, way[-1][2] - 0.4), 2, 20)
t.gear(slide, (t.orange, t.white, t.navy), 626, 58, 0, 1.0)
ring_ = Shape().tube([(math.cos(a) * 2.6, 0, 3.0 + math.sin(a) * 2.6) for a in np.linspace(0, math.tau, 28)], 0.55, 0, 9)
for column, far, size, look, turn in ((712, 34, 1.3, t.pink, 0.3), (738, 40, 1.7, t.lime, -0.4), (768, 35, 1.1, t.yellow, 0.1)):
    t.gear(ring_, look, column, far, turn, size)
polo = Shape().ball(4, (0, 0, 4), 0, 22)
for z in (-1.6, 1.6):
    r = math.sqrt(16 - z * z)
    polo.lathe([(r * 1.01, 0), (r * 1.03, 0.25), (r * 1.01, 0.5)], 26, (0, 0, 4 + z - 0.2), 1)
t.gear(polo, (t.yellow, t.blue), 886, 40, 0.2, 1.35)
ladder = Shape()
for x in (-2.6, 2.6):
    ladder.tube([(x, 0, 12), (x, 0, 48)], 0.55, 0, 8)
for k in range(8):
    ladder.box((5.2, 1.4, 0.7), (0, 0, 14 + k * 4.2), 1)
t.gear(ladder, (t.steel, t.white), 960, 84, 0, 1.15)
board = Shape().slab([(-2.6, 0), (2.6, 0), (2.6, 6), (1.6, 7.8), (-1.6, 7.8), (-2.6, 6)], 0.7)
for column, far, look, up, tilt in ((1014, 46, t.pink, 24, 0.5), (1046, 50, t.lime, 27, -0.3)):
    s.put("land", s.mesh(board, look), (*at(column, far)[:2], -EYE + up), facing(column, 0.2), 1.3, tilt)
t.gear(kettlebell(), (t.red, t.white, t.steel), 1040, 34, 0, 1.7)

y, x = grid()
# The water from below: light, and the floats of the lanes across it.
sky = heaven(((-160, "D8FFFF"), (-60, "8CF0F8"), (80, "4CD4EC"), (300, "34B4DC"), (480, "34B4DC")))
a = x / ROUND * math.tau
high = (300 - y).clip(40)
u, v = np.sin(a) * 9000 / high / 30, np.cos(a) * 9000 / high / 30
net = np.abs(noise(u * 3 + 50, v * 3 + 50, 4)) + 0.6 * np.abs(noise(u * 6 + 50, v * 6 + 50, 9))
lit = (net < 0.05 + 0.13 * smooth(high, 60, 320)) & (y > -148) & (y < 246)
sky = np.round(sky / 9) * 9
sky = np.where(lit[..., None], sky * 0.35 + 255 * 0.65, sky)
for lane, colors in ((-38, ("E83C48", "FFFFFF")), (30, ("F8C828", "2858CC")), (96, ("E83C48", "FFFFFF"))):
    # A rope along a lane: x is the same all along it.
    far_x = np.sin(a) * (TOP - EYE) * FOCUS / high
    along = np.cos(a) * (TOP - EYE) * FOCUS / high
    rope = (np.abs(far_x - lane) < 1.5) & (y < 248)
    sky = np.where(rope[..., None], np.where(((along // 9) % 2 == 0)[..., None], bgr(colors[0]), bgr(colors[1])), sky)
# Shafts of light that lean through the water.
for column, lean, wide, far in ((70, 0.25, 26, 0.3), (250, 0.25, 15, 0.22), (420, 0.25, 34, 0.26), (640, 0.25, 20, 0.3), (800, 0.25, 40, 0.24), (985, 0.25, 18, 0.3)):
    d = (x - column + (y + 160) * lean + ROUND / 2) % ROUND - ROUND / 2
    share = (np.abs(d) < wide * (0.6 + (y + 160) / 700)) * far * smooth(y, 260, -60)
    sky = sky + (bgr("F0FFFF") - sky) * share[..., None]
t.show(sky, [
    (44, 5.6, ring_, t.orange, 0.3, 0.2), (400, 5.6, balloon_ball(0.7), (t.pink, t.white), 0.3, 0.8),
    (690, 5.6, ring_, t.violet, 0.8, 0.2), (960, 5.6, Shape().box((1.2, 0.8, 0.5)), t.yellow, 0.4, 0.9),
])
