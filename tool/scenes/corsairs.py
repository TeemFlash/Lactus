"""The Cursed Sea, a scene of our own in the spirit of the tales of corsairs:
by moonlight a black ship under torn sails, a harbour on piles with a fort and
a lighthouse, a rock like a skull, the kraken of the sailors' yarns with a ship
in its arms, and an island with a chest that somebody dug up."""

from norse import *

s = Scene(
    "corsairs",
    (420, 0.72, 2.7, (0.78, 0.94, 1.0), 0.05),
    (900, "4E9C98", "1C4A6A"),
    300,
    (0.2, 0.42, 0.5),
    0.8,
)
s.fill(900, 0.5, 0.8)
EYE = 8
dice = np.random.RandomState(91)
FORT, SKULL, KRAKEN, ISLE = 440, 640, 815, 985


def mound(x, y, place, wide, high):
    d = np.hypot(x - place[0], y - place[1])
    return high * smooth(d, wide, wide * 0.25)


rock_at, isle_at, fort_at = at(SKULL, 74), at(ISLE, 44), at(FORT + 26, 92)


def ground(x, y):
    column, far = around(x, y)
    shore = 13.5 + 2.2 * np.sin(column / ROUND * math.tau * 3 + 1) + rough(x / 6, y / 6, 4, 3) * 1.2
    z = -EYE - 5 + 6.6 * smooth(far, shore + 3.5, shore - 4) + rough(x / 9, y / 9, 3, 3) * 0.25
    z = z + mound(x, y, isle_at, 21, 8.2) + mound(x, y, rock_at, 36, 9)
    z = z + mound(x, y, fort_at, 46, 24) + smooth(far, 24, 60) * mound(x, y, at(365, 74), 40, 8.5)
    return z


def shore(x, y, z, slope):
    column, far = around(x, y)
    sand = fade(rgb("D8C08A"), rgb("F4E4B4"), smooth(rough(x / 5, y / 5, 9), -0.5, 0.5))
    wet = fade(rgb("7A7458"), sand, smooth(z, -EYE - 0.1, -EYE + 0.7))
    moss = fade(rgb("2E6A48"), rgb("5E9A54"), smooth(rough(x / 7, y / 7, 10), -0.5, 0.5))
    wild = smooth(off(column, FORT), 130, 100) * smooth(far, 40, 50)
    color = fade(wet, moss, np.maximum(wild * smooth(z, -EYE + 1.5, -EYE + 3.5), smooth(np.hypot(x - rock_at[0], y - rock_at[1]), 38, 34) * smooth(z, -EYE + 1, -EYE + 2.4)))
    return fade(color, rgb("5C6468"), smooth(slope, 0.3, 0.46) * smooth(far, 30, 40))


sand = s.look("sand", "C8C8C8", "FFFFFF", 0.9, tinted=True, bump=0.6)
s.land("land", ground, shore, sand, 4, 200, 380, 1080)
stand = standing(ground)
water = s.look("sea", "12506A", "2C8A92", 0.16, rough=0.12, bump=0.25)
s.put("land", s.mesh(Shape().lathe([(1600, 0), (1600, 0.05)], 160), water), (0, 0, -EYE - 0.1))
SEA = -EYE - 0.1
wood = s.look("wood", "5A4030", "94704C", 1.4, bump=0.7)
black = s.look("black", "2A2630", "4C4650", 0.7, stretch=(0.3, 1, 2.5), bump=0.7)
trim = s.look("trim", "6A5436", "B08C4C", 1, bump=0.3)
cloth = s.look("cloth", "5E5A68", "8E8A94", 0.5, glow=0.12, bump=0)
dark = s.look("dark", "0E0C12", "1A161E", 1)
light = s.look("light", "FFB040", "FFE490", 1, glow=3)
flag = s.look("flag", "16121A", "2A2430", 1)
stone = s.look("stone", "6E7A80", "A4AEAC", 0.8, bricks=(1.8, 0.9))
rock = s.look("rock", "76807C", "B8BCAC", 0.25, bump=1.0)
gold = s.look("gold", "F0A828", "FFE888", 2, rough=0.3, metal=0.4, glow=0.6)
bone = s.look("bone", "D8D0B8", "FFFAE8", 1)
red = s.look("red", "A83A30", "D8604C", 1)
leaf = s.look("palm", "2E7A48", "6EB85A", 0.6, glow=0.1)

# --- The black ship, its sails in rags, lanterns lit.
s.put("land", s.mesh(galleon(4, 0.62), (black, trim, cloth, dark, light, flag)), (*at(132, 47)[:2], SEA - 0.6), facing(132, 0.3), 1.2, 0.03)
skull = Shape().ball((0.75, 0.2, 0.7), (0, 0, 0)).ball((0.42, 0.2, 0.3), (0, 0, -0.75))
boat = Shape()
hull = []
for t in np.linspace(-1, 1, 21):
    beam, rim = 0.95 * (1 - abs(t) ** 2.6) + 0.04, 0.85 + 0.5 * abs(t) ** 3
    hull.append([(t * 3.1, beam * math.sin(a), rim - (rim + 0.3) * math.cos(a)) for a in np.linspace(-1.57, 1.57, 9)])
boat.sheet(np.array(hull), 0)
for x in (-1.2, 0.8):
    boat.box((0.4, 1.7, 0.12), (x, 0, 0.6), 0)
boat.tube([(-0.6, -2.6, 0.2), (0, 0.4, 1.3)], 0.07, 0, 5)
boat = s.mesh(boat, wood)
s.put("land", boat, stand(232, 14.4, 0.0), facing(232, 0.5), 1.0, 0.12)

# --- The harbour on piles: crooked houses, each with a light on.
def house(seed, floors=2):
    """Looks: wall, roof, dark, light, wood."""
    dice, h = np.random.RandomState(seed), Shape()
    w, d, z = 5.4 + dice.rand() * 1.6, 5, 3.4
    for x in (-0.42, 0, 0.42):
        for y in (-0.4, 0.4):
            h.tube([(x * w, y * d, -3), (x * w, y * d, z)], 0.22, 4, 6)
    h.box((w + 2.4, d + 2.6, 0.4), (0, 0, z - 0.3), 4)
    for k in range(floors):
        more = 0.5 * k
        h.box((w + more, d + more, 3.6), (0, 0, z), 0)
        for x in (-0.27, 0.27):
            if k == 0 and x < 0:
                h.box((1.4, 0.3, 2.5), (x * w, -d / 2 - 0.02, z), 2)
            else:
                h.box((1.3, 0.3, 1.4), (x * w, -(d + more) / 2 - 0.02, z + 1.2), 3)
        h.box((w + more + 0.5, d + more + 0.5, 0.3), (0, 0, z + 3.5), 4)
        z += 3.7
    h.slab([(-w / 2 - 1, 0), (w / 2 + 1, 0), (0.3 * dice.randn(), 3.4)], d + 1.8, (0, 0, z), 1)
    h.box((0.9, 0.9, 2.4), (w * 0.26, 0, z + 1), 4)
    return h


walls = [s.look(f"wall{k}", a, b, 0.8) for k, (a, b) in enumerate((("8A6A4C", "B8926A"), ("5E7E84", "88A8A8"), ("A86A54", "CC8E70")))]
roofs = [s.look(f"roof{k}", a, b, 1.5, bump=1) for k, (a, b) in enumerate((("3E4A54", "647480"), ("6A3A34", "94584A"), ("4A5A44", "72845E")))]
for k, (column, far, floors) in enumerate(((330, 50, 1), (354, 46, 2), (380, 51, 1), (404, 46, 2), (430, 52, 1))):
    s.put("land", s.mesh(house(20 + k, floors), (walls[k % 3], roofs[k % 3], dark, light, wood)), (*at(column, far)[:2], SEA), facing(column, dice.randn() * 0.12), 1.05)
pier = Shape().box((3, 22, 0.4), (0, 0, 2.2), 0)
for k in range(8):
    for x in (-1.3, 1.3):
        pier.tube([(x, -10 + k * 2.9, -3), (x, -10 + k * 2.9, 3.0 if k % 2 else 2.4)], 0.2, 0, 6)
pier.lathe([(0.3, 0), (0.34, 0.8)], 8, (1.3, -10, 3), 1)
s.put("land", s.mesh(pier, (wood, light)), (*at(392, 32)[:2], SEA), facing(392, 0.25), 1.0)

# --- The fort with its guns, and a lighthouse.
fort = Shape()
for a, b in (((-15, -9), (15, -9)), ((-15, 9), (-15, -9)), ((15, -9), (15, 9))):
    a, b = np.array(a, float), np.array(b, float)
    middle, long = (a + b) / 2, np.hypot(*(b - a))
    way = math.atan2(*(b - a)[::-1])
    fort.box((long, 1.8, 7), (*middle, -2), 0, way)
    for k in range(int(long / 2.4)):
        spot = a + (b - a) * (k + 0.5) / int(long / 2.4)
        fort.box((1.3, 1.9, 1.3), (*spot, 5), 0, way)
for x in (-15, 15):
    fort.lathe([(4.2, -3), (3.6, 7), (4.2, 7), (4.2, 8.6)], 14, (x, -9, 0), 0, False)
    fort.lathe([(4.6, 0), (0.2, 4)], 14, (x, -9, 8.6), 2, False)
fort.box((3.4, 0.4, 4.2), (0, -9.9, -1.6), 1)
for x in (-9, -4.5, 4.5, 9):
    fort.box((1.4, 0.3, 1.4), (x, -9.9, 1.6), 1)
    fort.tube([(x, -9.4, 2.2), (x, -12, 2.4)], 0.38, 1, 8)
fort.tube([(0, 0, 0), (0, 0, 17)], 0.2, 3, 6)
u, v = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 4))
fort.sheet(np.dstack([u * 6, np.sin(u * 6) * 0.4, 16.8 - v * 3.4]), 2)
s.put("land", s.mesh(fort, (stone, dark, red, wood)), stand(FORT + 26, 92, 0.6), facing(FORT + 26), 1.05)
tower = Shape().lathe([(3.6, -3), (2.4, 17), (3.3, 17), (3.3, 18)], 16, look=0, smooth=False)
tower.lathe([(2.0, 0), (2.0, 3)], 12, (0, 0, 18), 1, False).lathe([(2.8, 0), (0.2, 3)], 12, (0, 0, 21), 2, False)
for z in (3, 10):
    tower.lathe([(3.42 - z * 0.06, 0), (3.2 - z * 0.06, 3.4)], 16, (0, 0, z), 2, False)
s.put("land", s.mesh(boulder((7, 6, 3.4), 7, jag=0.4), rock), (*at(536, 70)[:2], SEA), 0)
s.put("land", s.mesh(tower, (s.look("lime", "C4CCC4", "F4F4E8", 0.6), light, red)), (*at(536, 70)[:2], SEA + 3.0), 0)

# --- The rock like a skull, palms for hair, a cave for a mouth.
head = Shape().ball((17, 15, 15), (0, 0, 17), 0, 26).ball((12.5, 11, 9), (0, -4, 6), 0, 20)
for x in (-1, 1):
    head.ball((4.5, 4, 3), (x * 10, -7.4, 10.4), 0, 14)
    head.ball((5.8, 3.6, 2.3), (x * 6.2, -12.2, 20.6), 0, 14)
body = s.put("land", s.mesh(head, rock), (*rock_at[:2], SEA), facing(SKULL, 0.12))
s.melt(body, 0.8, 4)
face = Shape()
for x in (-1, 1):
    face.ball((4.1, 2.6, 4.0), (x * 6.0, -12.7, 15.6), 0, 18, 0, x * 0.2)
face.slab([(-1.9, 0), (1.9, 0), (0, 4.2)], 3, (0, -14.2, 8.8), 0)
face.ball((7.6, 3, 4.0), (0, -13.2, 1.4), 0, 18)
for k in range(6):
    x = -5.6 + k * 2.24
    face.lathe([(0.95, 0), (0.75, -2.4 + abs(k - 2.5) * 0.3), (0.2, -3.0 + abs(k - 2.5) * 0.3)], 7, (x, -15.8 + abs(k - 2.5) * 0.35, 5.2), 1, False)
for x in (-6, 6):
    face.ball((0.9, 0.5, 0.9), (x, -15.3, 15.4), 2, 8)
s.put("land", s.mesh(face, (dark, bone, light)), (*rock_at[:2], SEA), facing(SKULL, 0.12))
trees = [s.mesh(palm_tree(h, k), (leaf, wood, dark)) for k, h in enumerate((9, 7, 10, 8))]
for k, (dx, dy, up) in enumerate(((-6, 0, 29.6), (1, 1, 31.4), (8, 0, 28.4))):
    s.put("land", trees[k], beside(SKULL, 74, dx, dy, SEA + up), k * 2, 0.9)

# --- The kraken with a ship in its arms.
flesh = s.look("flesh", "8A3A5C", "C8647C", 0.5, bump=0.5)
pale = s.look("pale", "F0B4A8", "FFDCC8", 1)
s.put("land", s.mesh(galleon(9, 0.35), (wood, trim, s.look("canvas", "B8B09C", "E8E0C8", 0.5, glow=0.1), dark, light, red)), (*at(KRAKEN, 84)[:2], SEA - 1.6), facing(KRAKEN, 0.2), 1.0, -0.24)


def arm(points, thick):
    """A tentacle along the curve through the points, with suckers inside."""
    points = np.asarray(points, float)
    t = np.linspace(0, len(points) - 1, 46)
    path = np.stack([np.interp(t, range(len(points)), points[:, k]) for k in range(3)], 1)
    for _ in range(26):
        path[1:-1] = (path[:-2] + path[2:] + path[1:-1] * 2) / 4
    r = thick * (1 - np.linspace(0, 1, 46) ** 1.3 * 0.86)
    shape = Shape().tube(path, r, 0, 12)
    for k in range(3, 43, 2):
        shape.ball(r[k] * 0.36, path[k] + (0, -r[k] * 0.86, 0), 1, 7)
    return shape


for points, thick in (
    (((-24, -9, -3), (-26, -9, 14), (-20, -9, 27), (-11, -9, 24), (-9, -8, 15), (-14, -8, 12)), 2.5),
    (((22, -9, -3), (25, -9, 12), (21, -9, 24), (12, -9, 22), (12, -8, 15), (17, -8, 15)), 2.3),
    (((2, -11, -3), (0, -11, 5), (6, -10, 11), (3, -9, 17), (-2, -9, 15)), 1.8),
    (((-37, -4, -3), (-38, -4, 8), (-33, -4, 13), (-31, -4, 8)), 1.6),
    (((36, -3, -3), (37, -3, 10), (42, -3, 14), (43, -3, 9)), 1.7),
):
    s.put("land", s.mesh(arm(points, thick), (flesh, pale)), (*at(KRAKEN, 84)[:2], SEA), facing(KRAKEN))
foam = s.look("foam", "DCF8F0", "FFFFFF", glow=0.35)
for x in (-24, 22, 2, -37, 36):
    ring = Shape()
    for k in range(12):
        a = k / 12 * math.tau
        ring.ball((1.0, 0.8, 0.35), (math.cos(a) * 3.1, math.sin(a) * 2.6, 0.1), 0, 7)
    s.put("land", s.mesh(ring, foam), beside(KRAKEN, 84, x, 9 if abs(x) < 30 else 4, SEA))

# --- The island: palms, a hole, a chest full of gold, a rum barrel, a hammock.
for k, (column, far) in enumerate(((952, 44), (1016, 46), (972, 52))):
    s.put("land", trees[(k + 1) % 4], stand(column, far, -0.3), k * 2.3 + 1, 1.35)
chest = Shape().box((3.0, 1.9, 1.5), look=0).box((3.1, 2.0, 0.25), (0, 0, 0.55), 1)
for x in (-1.3, 0, 1.3):
    chest.box((0.26, 2.02, 1.55), (x, 0, 0), 1)
chest.ball((1.35, 0.85, 0.75), (0, 0, 1.5), 1)
chest.box((3.0, 0.3, 1.9), (0, 1.1, 1.4), 0).box((3.1, 0.34, 0.25), (0, 1.1, 3.1), 1)
for k in range(12):
    a = dice.rand() * math.tau
    chest.lathe([(0.24, 0), (0.24, 0.1)], 8, (math.cos(a) * 2.6, -1.4 - dice.rand() * 0.9, 0.05), 1, False)
s.put("land", s.mesh(chest, (s.look("oak", "6A3E26", "9A6238", 1.5), gold)), stand(986, 33, 0.0), facing(986, 0.3), 1.3)
barrel = Shape().lathe([(0.62, 0), (0.8, 0.5), (0.84, 0.85), (0.8, 1.2), (0.62, 1.7)], 14)
for z in (0.3, 1.25):
    barrel.lathe([(0.81, 0), (0.82, 0.14)], 14, (0, 0, z), 1, False)
barrel = s.mesh(barrel, (wood, dark))
for column, far in ((1006, 34), (1012, 35.5)):
    s.put("land", barrel, stand(column, far), 0, 1.2)
spade = Shape().tube([(0, 0, 0), (0.3, 0, 2.6)], 0.09, 0, 6).box((0.8, 0.12, 0.2), (0.3, 0, 2.6), 0).slab([(-0.45, 0), (0.45, 0), (0.4, 0.8), (-0.4, 0.8)], 0.14, look=1)
s.put("land", s.mesh(spade, (wood, stone)), stand(966, 33.5, -0.1), facing(966), 1.3)

# --- On the beach at one's feet.
crossed = Shape().ball((0.5, 0.5, 0.48), (0, 0, 0.55), 0).ball((0.3, 0.32, 0.25), (0, -0.14, 0.2), 0)
for x in (-0.19, 0.19):
    crossed.ball((0.14, 0.1, 0.15), (x, -0.45, 0.58), 1, 8)
crossed = s.mesh(crossed, (bone, dark))
for column in (50, 740):
    s.put("land", crossed, stand(column, 10.5, -0.05), facing(column, 0.2), 1.0)
for column in (300, 584):
    s.put("land", barrel, stand(column, 11, -0.1), 1, 0.75, 0.25)
anchor = Shape().tube([(0, 0, 0.2), (0, 0, 3.4)], 0.16, 0, 7).tube([(-0.9, 0, 2.8), (0.9, 0, 2.8)], 0.12, 0, 6)
anchor.tube([(math.sin(a) * 1.4, 0, 1.45 - math.cos(a) * 1.4) for a in np.linspace(-1.35, 1.35, 13)], 0.17, 0, 7)
anchor.tube([(math.cos(a) * 0.3, 0, 3.7 + math.sin(a) * 0.3) for a in np.linspace(0, 6.28, 12)], 0.08, 0, 5)
s.put("land", s.mesh(anchor, black), stand(888, 11.5, -0.5), facing(888, 0.4), 0.8, 0.35)
star = Shape()
for k in range(5):
    a = k / 5 * math.tau
    star.tube([(0, 0, 0.1), (math.cos(a) * 0.5, math.sin(a) * 0.5, 0.04)], (0.16, 0.05), 0, 6)
star = s.mesh(star, red)
for k in range(8):
    s.put("land", star, stand(k * 135 + 90 + dice.randn() * 20, 8.5 + dice.rand() * 1.5, 0.02), k, 0.9)

# --- Close by: tufts of beach grass and big leaves.
import tales

t = tales.Tale.__new__(tales.Tale)
t.s, t.big, t.stand, t.dice = s, 1.0, stand, dice
t.leaf = s.look("blade", "D8D8D8", "FFFFFF", 0.5, tinted=True, bump=0, glow=0.15)
big_leaf = [s.mesh(tales.broadleaf(k, 7, 2.3, 0.42), (s.look("broad", "0E3A3A", "1E6A54", 1), s.look("broad2", "2E7A54", "5EB07A", 1))) for k in range(2)]
gun = Shape().tube([(-0.9, 0, 0.72), (0.9, 0, 0.9), (1.5, 0, 0.96)], (0.36, 0.28, 0.3), 0, 12).ball(0.14, (-1.3, 0, 0.7), 0, 7).box((1.5, 0.7, 0.3), (-0.2, 0, 0.3), 1)
for x in (-0.7, 0.4):
    tales.disc(gun, 0.3, 0.16, (x, -0.42, 0.28), 1, 12)
shell = Shape()
for k in range(7):
    a = (k - 3) * 0.3
    shell.tube([(0, 0, 0.05), (math.sin(a) * 0.5, -0.1, 0.2 + math.cos(a) * 0.35), (math.sin(a) * 0.72, 0, 0.1 + math.cos(a) * 0.72)], (0.05, 0.11, 0.12), 0, 6)
crab = Shape().ball((0.5, 0.34, 0.24), (0, 0, 0.35), 0, 12)
for side in (-1, 1):
    crab.ball((0.2, 0.1, 0.14), (side * 0.72, -0.25, 0.6), 0, 8).tube([(side * 0.4, 0, 0.35), (side * 0.72, -0.2, 0.5)], 0.06, 0, 5).ball(0.06, (side * 0.14, -0.28, 0.62), 1, 6)
    for k in range(3):
        crab.tube([(side * 0.35, k * 0.12 - 0.1, 0.3), (side * 0.75, k * 0.15 - 0.1, 0.35), (side * 0.9, k * 0.18 - 0.1, 0)], 0.04, 0, 5)
tales.front(t, (big_leaf[0], s.mesh(shell, s.look("shell", "F0B8A0", "FFE8D8", 1)), s.mesh(gun, (black, s.look("gun wood", "4A2E1E", "7A5234", 1))), big_leaf[1], s.mesh(crab, (red, dark)), big_leaf[0]), tales.uneven(19, 5), 6)

# --- The sky: a great moon in rags of cloud.
puff = s.look("puff", "3E7A86", "8CC4BC", grain=0.2, rough=1, bump=0, glow=0.2, fog=False)
clouds(s, "sky", puff, ((20, 150, 130, 0.35), (300, 190, 120, 0.35), (420, 90, 150, 0.4), (610, 130, 130, 0.35), (760, 60, 140, 0.4), (930, 150, 150, 0.35), (240, -70, 150, 0.4), (560, -60, 150, 0.4), (1010, -40, 130, 0.4)), 17)
night = heaven(
    ((-160, "08122E"), (0, "0E2448"), (140, "1C4E6C"), (240, "3A8A8C"), (300, "8CD0B0"), (480, "8CD0B0")),
    ((206, 92, 70, "D8FFE8", 0.6),),
)
y, x = np.mgrid[-OVER:TALL, 0:ROUND].astype(np.float32)
for _ in range(420):
    column, row = dice.randint(ROUND), dice.randint(TALL // 3 + OVER)
    night[row, column] = night[row, column] * 0.3 + np.array((235, 245, 225)) * (0.3 + 0.4 * dice.rand())
d = np.hypot(x - 206, y - 92)
pits = np.zeros_like(x)
for a, b, r in ((-10, -8, 8), (11, 3, 6), (-4, 13, 5), (8, -15, 4), (-17, 5, 4), (17, -8, 3)):
    pits = np.maximum(pits, np.hypot(x - 206 - a, y - 92 - b) < r)
moon = np.array((206, 246, 240.0)) - pits[..., None] * np.array((36, 30, 34.0)) - smooth(x - 206 + y - 92, 6, 44)[..., None] * 34
night = np.where((d < 31)[..., None], moon, night)
s.puffy = True
s.render(
    ("sky", "land", "near"),
    after=lambda name, image, mask: over(image, mask, np.float32(night)) if name == "sky" else (image, mask),
    color=1.14,
    style=woodblock("0A1C38", 7, 3),
    thin=("land", "near"),
)
