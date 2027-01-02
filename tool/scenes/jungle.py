"""The Jungle Game, in the spirit of tales of a board game that lets the jungle
out: the open board and its dice as large as houses, a mansion the vines have
taken, drums, a stampede, a face of stone with green eyes, a rope bridge."""

from tales import *

t = Tale("jungle", (330, 0.75, 3.4, (1, 0.94, 0.72), 0.04), (260, "9CC88C", "C4DCA8"), (0.4, 0.56, 0.5), 0.8, seed=82, big=1.22, style=poster(("123A34", "1E7A54", "6CB85A", "D8E89A", "F8F0D0", "E85A3A", "F0B83C", "4A2A20", "8ED0C0")))
s, dice = t.s, t.dice
s.fill(690, 0.6, 1.1)


def ground(x, y):
    column, far = around(x, y)
    z = -EYE + 1.8 + rough(x / 18, y / 18, 3, 4) * 1.1 * smooth(far, 5, 22) + smooth(far, 45, 170) * (rough(x / 50, y / 50, 5, 3) * 9 + 11)
    river = smooth(off(column + rough(x / 7, y / 7, 8, 3) * 14 - (far - 30) * 0.8, 842), 66, 48) * smooth(far, 20, 24) * smooth(far, 74, 60)
    return z * (1 - river) + (-EYE - 3) * river


def tint(x, y, z, slope):
    color = fade(fields(x, y, 7, 9, "2E7A34", "8CBC3C"), rgb("8A6238"), smooth(rough(x / 9, y / 9, 11), 0.2, 0.5))
    return fade(color, rgb("C8B078"), smooth(z, -EYE + 0.7, -EYE - 0.1))


t.land(ground, tint, 300)
t.water("2A7C6C", "64B490", 200)
old = s.look("oldwood", "5E3820", "9C6638", 1.2, stretch=(0.5, 2, 2), bump=0.7)
ivory = s.look("ivory", "E8DCB8", "FFFAE4", 1)
jade = s.look("jade", "28E07A", "5CF09A", 1, glow=1.2)
moss = s.look("moss", "6E7C5E", "A4AC88", 0.7, bump=0.9)
leaf = s.look("frond", "2A7C38", "6EBC4A", 0.6, glow=0.1)

# --- The board, open like a book: a round glass, a winding path, four pieces.
board = Shape().box((15, 1.0, 11), (0, 0, 0), 0)
for x, z, w, h in ((0, 10.2, 15.6, 1.0), (0, -0.2, 15.6, 1.0), (-7.4, 0, 1.0, 11), (7.4, 0, 1.0, 11)):
    board.box((w, 1.6, h), (x, -0.1, z), 1)
disc(board, 2.0, 0.5, (0, -0.75, 5.5), 2, 24)
disc(board, 1.55, 0.4, (0, -0.95, 5.5), 3, 24)
for k in range(44):
    a = k / 44 * math.tau
    for q, r in ((0, 3.3), (1, 4.6)):
        px, pz = math.cos(a) * r * 1.32, 5.5 + math.sin(a) * r * 0.93
        board.box((0.62, 0.3, 0.5), (px, -0.62, pz - 0.25), 4 + (k + q) % 3, tilt=0)
for x, z, look in ((-5.9, 1.6, 7), (5.9, 1.6, 4), (-5.9, 9.2, 3), (5.9, 9.2, 5)):
    board.lathe([(0.7, 0), (0.35, 0.7), (0.5, 1.2), (0.1, 1.6)], 10, (x, -1.2, z - 0.7), look)
t.put(board, (old, t.wood, t.gold, jade, ivory, t.red, s.look("tan", "C89A5C", "E8C48C", 1), t.blue), 134, 32, 0.0, 1.3, 0.2, -0.0)


def die(faces):
    """A cube with pips: one at the front, one at the side, one on top."""
    d = Shape().box((4, 4, 4))
    spots = {1: ((0, 0),), 2: ((-1, -1), (1, 1)), 3: ((-1, -1), (0, 0), (1, 1)), 5: ((-1, -1), (1, 1), (-1, 1), (1, -1), (0, 0)), 6: ((-1, -1), (-1, 0), (-1, 1), (1, -1), (1, 0), (1, 1))}
    for a, b in spots[faces[0]]:
        d.ball((0.42, 0.2, 0.42), (a * 1.1, -2.0, 2 + b * 1.1), 1, 9)
    for a, b in spots[faces[1]]:
        d.ball((0.2, 0.42, 0.42), (2.0, a * 1.1, 2 + b * 1.1), 1, 9)
        d.ball((0.2, 0.42, 0.42), (-2.0, a * 1.1, 2 + b * 1.1), 1, 9)
    return d


t.put(die((5, 3)), (ivory, t.dark), 204, 25, 0.5, 1.05, 0)
t.put(die((6, 2)), (ivory, t.dark), 226, 30, -0.4, 1.05, 0.1, 0.12)

# --- The mansion the vines have taken.
house = Shape().box((22, 12, 12), look=0).box((9, 3, 13), (0, -6.6, 0), 0)
house.slab([(-12.4, 0), (12.4, 0), (8, 6.4), (-8, 6.4)], 13.5, (0, 0, 12), 1).slab([(-5.4, 0), (5.4, 0), (0, 5)], 4, (0, -6.8, 13), 1)
for x in (-8.4, 8.4):
    house.box((1.5, 1.5, 5), (x * 0.7, 2, 16), 4)
    for z in (1.8, 7.2):
        house.box((2.0, 0.3, 3.0), (x, -6.1, z), 2)
for x in (-2.8, 0, 2.8):
    house.box((1.7, 0.3, 2.8), (x, -8.2, 7.6), 2)
house.box((2.4, 0.3, 4.6), (0, -8.2, 0), 3)
for x in (-3.8, 3.8):
    house.lathe([(0.45, 0), (0.4, 6)], 9, (x, -9.6, 0), 0)
house.box((9.4, 3.4, 0.6), (0, -8.8, 6), 0)
t.put(house, (t.cream, s.look("tiles", "5A3E4A", "84606A", 1, bump=0.7), t.light, t.wood, s.look("brick", "A85C3C", "C8805A", 1.2)), 384, 56, 0.12, 1.35, 0)
vine = Shape()
for k in range(15):
    x = -11.6 + k * 1.65
    high = 5 + dice.rand() * 11
    path = np.stack([x + np.sin(np.linspace(0, 5, 12) + k) * 0.8, np.full(12, -6.4 - 2.2 * (abs(x) < 4.6)), np.linspace(0, high, 12)], 1)
    vine.tube(path, 0.24, 0, 5)
    for p in path[::1]:
        vine.ball((0.75, 0.3, 0.6), p + (dice.randn() * 0.5, -0.2, 0), 0, 6)
t.put(vine, leaf, 384, 56, 0.12, 1.35, 0)

# --- The stampede: a rhino, elephants, zebras in a cloud of dust.
hide = s.look("hide", "6E7078", "A0A2A8", 0.8, bump=0.5)
elephant = Shape().ball((2.6, 1.5, 1.7), (0, 0, 3.4), 0, 14).ball((1.2, 1.0, 1.2), (3.0, 0, 4.2), 0, 12)
for x in (-1.6, 1.5):
    for y in (-0.8, 0.8):
        elephant.tube([(x, y, 3), (x + 0.5 * (y > 0) - 0.2, y, 0)], (0.68, 0.52), 0, 8)
elephant.tube([(3.9, 0, 4.0), (4.8, 0, 3.2), (5.4, 0, 4.0), (5.9, 0, 5.2)], (0.5, 0.36, 0.28, 0.18), 0, 8)
for y in (-0.5, 0.5):
    elephant.tube([(3.7, y, 3.5), (4.6, y, 3.0), (5.2, y, 3.3)], (0.16, 0.13, 0.03), 1, 6)
elephant.ball((0.95, 0.2, 1.25), (2.5, -1.1, 4.2), 0, 10).tube([(-2.5, 0, 3.9), (-3.2, 0, 2.4)], 0.1, 0, 5).ball(0.13, (3.6, -0.86, 4.6), 2, 6)
rhino = Shape().ball((2.2, 1.1, 1.2), (0, 0, 2.2), 0, 14).ball((1.1, 0.7, 0.7), (2.6, 0, 1.9), 0, 10).lathe([(0.3, 0), (0.02, 1.4)], 7, (3.4, 0, 2.3), 1).lathe([(0.2, 0), (0.02, 0.6)], 6, (2.7, 0, 2.5), 1)
for x in (-1.3, 1.3):
    for y in (-0.6, 0.6):
        rhino.tube([(x, y, 1.9), (x + 0.5 * (y > 0), y, 0)], (0.48, 0.34), 0, 7)
rhino.ball(0.11, (3.0, -0.6, 2.2), 2, 6)
zebra = horse(step=0.4)
for k in range(6):
    zebra.lathe([(0.67, 0), (0.67, 0.16)], 12, (-1.0 + k * 0.36, 0, 1.95), 1, False, 0, math.pi / 2)
for column, shape, looks, size in ((506, rhino, (hide, ivory, t.dark), 1.45), (556, elephant, (hide, ivory, t.dark), 1.3), (602, zebra, (t.white, t.dark, t.dark, t.dark), 1.5), (628, zebra, (t.white, t.dark, t.dark, t.dark), 1.4)):
    t.put(shape, looks, column, 30, math.pi, size, 0)

# --- Drums, torches; the face of stone whose eyes are green.
for column, size in ((290, 1.3), (304, 1.0), (272, 0.9)):
    drum = Shape().lathe([(0.9, 0), (0.6, 1.2), (1.1, 2.6), (1.1, 2.8)], 14, look=0, smooth=False).lathe([(1.02, 0), (1.02, 0.1)], 14, (0, 0, 2.8), 1, False)
    for k in range(8):
        a = k / 8 * math.tau
        drum.tube([(math.cos(a) * 1.12, math.sin(a) * 1.12, 2.6), (math.cos(a + 0.4) * 0.66, math.sin(a + 0.4) * 0.66, 1.2)], 0.06, 2, 4)
    t.put(drum, (t.red, ivory, t.gold), column, 23, 0, size, 0)
head = Shape().box((11, 8, 13), look=0, top=0.9).box((13, 9, 2.4), (0, 0, 13), 0).box((9, 7, 2.4), (0, 0, 15.4), 0).box((5, 5, 2), (0, 0, 17.8), 0)
for x in (-2.6, 2.6):
    head.box((3.2, 1, 2.4), (x, -4.0, 7.6), 1)
    head.box((1.7, 0.6, 1.2), (x, -4.5, 8.1), 2)
    head.box((3.8, 1.4, 1.1), (x, -4.1, 10.2), 0)
head.box((2.2, 2, 3.4), (0, -4.1, 5.2), 0).box((7.4, 1, 3.0), (0, -4.2, 1.2), 1)
for k in range(6):
    head.box((0.9, 0.6, 1.1), (-3 + k * 1.2, -4.7, 1.4 + 1.5 * (k % 2)), 3)
for x in (-6.8, 6.8):
    head.lathe([(1.4, 0), (1.4, 5)], 10, (x, -1, 4), 0, False)
t.put(head, (moss, t.dark, jade, ivory), 736, 42, 0, 1.25, 0)

# --- The river: a rope bridge, crocodiles, a waterfall of flowers.
bridge = Shape()
for k in range(31):
    x = -15 + k
    z = 3.2 + 3.2 * (x / 15) ** 2
    bridge.box((0.8, 2.6, 0.22), (x, 0, z), 0)
    if k % 3 == 0:
        for y in (-1.3, 1.3):
            bridge.tube([(x, y, z), (x, y, z + 2)], 0.07, 1, 4)
for y in (-1.3, 1.3):
    bridge.tube([(-15 + k, y, 5.2 + 3.2 * ((-15 + k) / 15) ** 2) for k in range(31)], 0.13, 1, 5)
    for x in (-15.4, 15.4):
        bridge.tube([(x, y, 0), (x, y, 9.4)], 0.36, 0, 7)
s.put("land", s.mesh(bridge, (t.wood, t.cream)), (*at(850, 40)[:2], SEA + 0.6), facing(850), 0.95)
croc = Shape().ball((2.6, 0.7, 0.42), (0, 0, 0.1), 0, 12).ball((1.3, 0.4, 0.22), (3.2, 0, 0.12), 0, 9)
for y in (-0.3, 0.3):
    croc.ball(0.22, (2.2, y, 0.5), 1, 7)
for k in range(6):
    croc.lathe([(0.2, 0), (0.01, 0.4)], 4, (-1.8 + k * 0.6, 0, 0.4), 0)
croc = s.mesh(croc, (t.green, t.gold))
for column, far, turn in ((826, 27, 0.2), (868, 32, 2.9)):
    s.put("land", croc, (*at(column, far)[:2], SEA), facing(column, turn), 1.2)

# --- Palms, giants of the forest, plants that bite, monkeys' stolen things.
palms = [s.mesh(palm_tree(h, k), (leaf, t.wood, t.dark)) for k, h in enumerate((11, 14, 9, 16))]
for k, (column, far) in enumerate(((30, 36), (62, 48), (250, 42), (320, 40), (456, 44), (474, 34), (664, 38), (684, 50), (786, 40), (916, 38), (940, 50), (1056, 42), (560, 56), (1000, 52))):
    t.put(palms[k % 4], None, column, far, k, 1.15)
bark = s.look("bark", "5A4630", "8C7450", 0.8, stretch=(2, 2, 0.4), bump=1.3)
giants = [t.tree(c, 24, 2.0, 11, 50 + k, 3.4, 8000, bark, 0.66) for k, c in enumerate((("1E5A2A", "4A9034", "A0C850"), ("1E4E34", "3E8450", "8CC070")))]
for k, (column, far) in enumerate(((90, 84), (190, 92), (300, 96), (480, 88), (540, 104), (610, 90), (670, 108), (790, 96), (900, 92), (970, 84), (1040, 100), (20, 104), (240, 112), (440, 112), (730, 112))):
    for part in giants[k % 2]:
        t.put(part, None, column, far, k * 1.7, 1.2)
bite = Shape().tube([(0, 0, 0), (0.5, 0, 2), (0.1, 0, 4)], (0.3, 0.22, 0.2), 0, 7)
for side in (-1, 1):
    bite.ball((1.4, 1.2, 0.6), (0.1 + side * 0.4, 0, 4.7 + side * 0.1), 1, 12, 0, side * -0.7)
for k in range(6):
    bite.lathe([(0.12, 0), (0.02, 0.6)], 5, (-0.7 + k * 0.3, -1.1, 4.8), 2)
for k in range(5):
    a = k / 5 * math.tau
    bite.slab([(0, 0), (1.2, 1.0), (2.6, 0.6), (1.4, 0.3)], 0.1, look=0, turn=a)
for column in (976, 1006, 1030):
    t.put(bite, (leaf, s.look("petal", "C83A78", "F07AAC", 1, glow=0.15), ivory), column, 25 + column % 3 * 2, 0.2, 1.25, 0)

palms_ = [s.mesh(broadleaf(k, 7, 2.5, 0.55), (s.look("broad", "0E4A34", "1E7A48", 1), s.look("broad2", "2E8A44", "6CC05A", 1))) for k in range(3)]
trumpet = Shape()
for k in range(6):
    blade_leaf(trumpet, (0, 0, 1.3), k / 6 * math.tau, 0.95, 0.26, 0.7, 1.3, 1)
trumpet.tube([(0, 0, 0), (0.1, 0, 0.8), (0, 0, 1.35)], 0.09, 0, 7).ball((0.14, 0.14, 0.4), (0, 0, 1.6), 2, 8)
trumpet = s.mesh(trumpet, (t.green, s.look("trumpet", "F04A2A", "FF9A5A", 1, glow=0.3), t.gold))
drum = Shape().lathe([(0.55, 0), (0.42, 0.6), (0.62, 1.3)], 14, look=0).lathe([(0.66, 0), (0.66, 0.14)], 14, (0, 0, 1.24), 1)
for k in range(8):
    a = k / 8 * math.tau
    drum.tube([(math.cos(a) * 0.63, math.sin(a) * 0.63, 1.25), (math.cos(a + 0.3) * 0.48, math.sin(a + 0.3) * 0.48, 0.5)], 0.035, 1, 4)
front(t, (palms_[0], palms_[1], trumpet, palms_[2], s.mesh(drum, (t.red, s.look("skin", "A8743C", "D8A868", 1))), palms_[0], trumpet), uneven(25, 4), 5)
litter(t, (s.mesh(fern(7, 8, 1.2), (t.green, t.green)), s.mesh(broadleaf(9, 5, 1.1, 0.3), (t.green, s.look("lime", "7AC04A", "B8E07A"))), s.mesh(boulder((0.7, 0.5, 0.4), 4), t.stone)), 90, 11)
sky = heaven(((-160, "1E6A74"), (0, "5AA89C"), (130, "F0C070"), (220, "F08A50"), (300, "F8E0A0"), (480, "F8E0A0")), ((330, 110, 130, "FFFFD0", 0.5),))
t.clouds("F4FFE8", ((40, 80, 130, 0.45), (260, 40, 140, 0.5), (470, 110, 130, 0.4), (640, 50, 150, 0.5), (830, 120, 120, 0.4), (980, 50, 140, 0.45), (150, -90, 140, 0.5), (560, -70, 140, 0.5)), 43)
t.finish(sky, ("sky", "land", "near"))
