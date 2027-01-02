"""The lobby: the dark parking lot in front of the park. You came here by bus. The pads are old "splash pads", the kind that spray water."""
import math

import numpy as np

import park
from kit import Mesh, fbm, mix, noise, ramp, rot
from park import CORAL, CREAM, FONT, GRIME, MOSS, RUST, SOOT, TEAL, WEST, YELLOW, grid, models, old_steel, steel, weathered

FRONT = WEST - 3.2  # the outside of the park's wall
BACK, SIDE = -190, 54  # the lot goes from here to the wall, and this far to both sides
START = (-164, 0)  # where players appear, looking at the park
PADS = [(-112, -36), (-112, -12), (-112, 12), (-112, 36), (-136, -25), (-136, 25)]
PAD = 6.6  # how big a pad is, from the middle to the edge
LAMPS = [(-124, -50, 180), (-124, 50, 0), (-152, -50, 180), (-152, 50, 0), (-101, -23, 270), (-101, 23, 270)]
BOARD = (-150, -36, 157)  # the park rules: x, z, turn
VENDING = (-98.2, 41, 90)
TALL = 25  # the middle of the entrance
HEAD = {"at": [FRONT - 2.2, TALL - 0.6, 0], "scale": 4.0}  # a giant plastic Soggy head looks down from the entrance
SIGN = [{"name": "SignTop", "at": [FRONT - 1.5, 20.4, 0], "scale": 0.5}, {"name": "SignBottom", "at": [FRONT - 1.5, 15.7, 0], "scale": 0.52}]
places, solids = [], []
rng = np.random.default_rng(77)


def solid(x0, x1, y0, y1, z0, z1, turn=0):
    solids.append({"at": [(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2], "size": [x1 - x0, y1 - y0, z1 - z0], "turn": turn})


def put(name, *spots):
    for x, y, z, turn in spots:
        places.append({"name": name, "at": [x, y, z], "turn": turn})


def ground():
    m = Mesh()

    def paint(v, n):
        c = mix((64, 65, 70), (44, 45, 50), ramp(fbm(v, 0.1, 5, 500), 0.35, 0.7))
        c = mix(c, (30, 33, 40), 0.85 * ramp(fbm(v, 0.055, 3, 501), 0.55, 0.64))  # wet patches
        wild = ramp(np.maximum(np.abs(v[:, 2]) - SIDE + 4, BACK + 4 - v[:, 0]) + 5 * (fbm(v, 0.2, 3, 502) - 0.5), -1, 3)
        c = mix(c, mix((52, 66, 40), (40, 50, 34), noise(v, 0.7, 503)), wild)
        return c * (0.86 + 0.28 * noise(v, 1.3, 504))[:, None]

    v, f = grid(np.linspace(BACK - 34, FRONT + 2, 50), np.linspace(-SIDE - 34, SIDE + 34, 66), lambda x, z: (x, max(0, (abs(z) - SIDE) * 0.12, (BACK - x) * 0.12), z))
    m.add(v, f, paint)
    models["Lot"] = ("Asphalt", m, {"lobby": True})
    lines = Mesh()
    white = weathered((196, 190, 168), (60, 60, 62), None, 1.5, 510, 0.9)
    for side in (-1, 1):  # old parking bays
        for x in range(-180, -138, 9):
            lines.box((0.35, 0.06, 13), (x, 0.03, side * (SIDE - 7)), white, bevel=0, cell=1.3)
    for z in range(-4, 5, 2):  # a zebra crossing to the entrance
        lines.box((9, 0.06, 1.1), (-101, 0.03, z * 1.5), white, bevel=0, cell=1.2)
    for z in (-17, 17):  # an arrow on both sides
        lines.box((7, 0.06, 0.6), (-150, 0.03, z), white, bevel=0, cell=1.2)
        for turn in (-35, 35):
            lines.box((3, 0.06, 0.6), (-147.7, 0.03, z + (0.9 if turn > 0 else -0.9)), white, rot(0, turn, 0), 0, 1.2)
    models["LotLines"] = ("Concrete", lines, {"lobby": True})
    solid(BACK - 40, FRONT + 4, -2, 0, -SIDE - 40, SIDE + 40)
    solid(BACK - 4, BACK, 0, 40, -SIDE, SIDE)
    solid(FRONT, FRONT + 3, 0, 40, -SIDE, SIDE)
    for side in (-1, 1):
        solid(BACK, FRONT, 0, 40, *sorted((side * SIDE, side * (SIDE + 4))))


def front():
    """The outside of the park: the old wall, two ticket booths and the locked doors."""
    m = Mesh()

    def paint(v, n):
        wave = 5.2 + 1.7 * np.sin(v[:, 2] * 0.17) + 0.7 * np.sin(v[:, 2] * 0.5 + 1)
        c = np.where((v[:, 1] > wave)[:, None], (150, 142, 120), (40, 92, 112))
        c = np.where((np.abs(v[:, 1] - wave) < 0.5)[:, None], (184, 188, 176), c)
        c = np.where((v[:, 1] < wave - 2.6)[:, None], (32, 62, 86), c)
        c = mix(c, (100, 94, 86), 0.9 * ramp(fbm(v, 0.3, 5, 520), 0.5, 0.58))
        c = mix(c, (34, 33, 30), 0.85 * ramp(fbm(v * [1, 0.07, 0.7], 1, 4, 521), 0.45, 0.72))
        return mix(c, MOSS, 0.7 * ramp(1.8 - v[:, 1] + fbm(v, 0.5, 3, 522), 0.6, 2))

    for a, b in ((-SIDE - 30, -17), (17, SIDE + 30)):
        v, f = grid(np.linspace(a, b, 46), np.linspace(0, 13, 10), lambda z, y: (FRONT, y, z))
        m.add(v, [q[::-1] for q in f], paint)
        m.box((2.4, 0.8, b - a), (FRONT + 0.4, 13.3, (a + b) / 2), weathered(CREAM, GRIME, None, 1.2, 523), bevel=0.15, cell=3)
    models["LotWall"] = ("Plaster", m, {"lobby": True})

    m = Mesh()
    plaster = weathered((172, 74, 62), SOOT, None, 1.1, 530, 0.3)
    trim = weathered(CREAM, GRIME, None, 1.1, 531, 0.5)
    for side in (-1, 1):
        m.box((3, TALL - 1, 9.4), (FRONT + 0.4, (TALL - 1) / 2, side * 12.2), plaster, bevel=0.2, cell=1.4)
        for z, tall in ((7.9, 12.6), (16.4, TALL - 2)):
            m.box((1.1, tall, 1.1), (FRONT - 1.4, tall / 2, side * z), trim, bevel=0.15, cell=1.6)
    m.box((3, TALL - 13, 15.4), (FRONT + 0.4, 13 + (TALL - 14) / 2, 0), plaster, bevel=0.2, cell=1.4)
    m.box((4.4, 1.2, 36), (FRONT - 0.2, TALL - 1, 0), trim, bevel=0.25, cell=1.5)
    m.box((3.8, 0.8, 35), (FRONT - 0.2, 12.9, 0), trim, bevel=0.2, cell=1.5)
    for side in (-1, 1):  # steps up to the giant head
        m.box((4, 2.2, 7), (FRONT, TALL + 0.6, side * 8.5), plaster, bevel=0.2, cell=1.4)
        m.box((4, 1.2, 4), (FRONT, TALL + 0.1, side * 14), plaster, bevel=0.2, cell=1.4)
    models["Entrance"] = ("Plaster", m, {"lobby": True})

    d = Mesh()
    sheet = weathered((88, 100, 104), SOOT, RUST, 1.2, 540, 0.5)
    for side in (-1, 1):
        d.box((0.5, 12, 7.2), (FRONT + 0.1, 6, side * 3.65), sheet, bevel=0.08, cell=1)
        for y in (2.2, 5.8, 9.6):
            d.box((0.3, 0.6, 6.6), (FRONT - 0.3, y, side * 3.65), old_steel, bevel=0.05, cell=1.3)
    for turn, y in ((24, 6.6), (-21, 5.6)):  # boards nailed over the doors
        d.box((0.5, 1.2, 15), (FRONT - 0.8, y, 0), weathered((134, 104, 70), SOOT, None, 1, 541 + y, 0.6), rot(turn), 0.06, 1)
    models["EntranceDoors"] = ("WoodPlanks", d, {"lobby": True})
    b = Mesh()
    b.box((0.35, 3.4, 10.4), (FRONT - 1.35, 9.3, 0), weathered((206, 196, 168), SOOT, RUST, 1, 545, 0.6), rot(-4), 0.06, 1)
    models["ClosedBoard"] = ("WoodPlanks", b, {"lobby": True})
    models["ClosedWords"] = ("SmoothPlastic", Mesh().text("CLOSED", FONT, 2.9, 0.2, (FRONT - 1.6, 9.3, 0), (150, 34, 28), rot(0, -90, 0) @ rot(0, 0, 4), offset=0.04, smooth=1), {"lobby": True})

    b, aw = Mesh(), Mesh()  # ticket booths
    wood = weathered((70, 128, 134), SOOT, None, 1.1, 550, 0.6)
    for side in (-1, 1):
        x, z = FRONT - 3.2, side * 12.2
        b.box((4.6, 3.8, 7), (x, 1.9, z), wood, bevel=0.12, cell=1)
        b.box((5.4, 0.35, 7.8), (x, 3.9, z), trim, bevel=0.08, cell=1.2)
        for k in (-1, 1):
            b.box((0.5, 5, 0.5), (x - 2, 6.4, z + k * 3.2), trim, bevel=0.06, cell=1.2)
        for i in range(7):  # the shutter is down
            b.box((0.16, 0.66, 6), (x - 1.9, 4.5 + i * 0.64, z), weathered((120, 126, 124), SOOT, RUST, 1.1, 551 + i), rot(0, 0, -16), 0, 1.2)
        b.box((5, 0.5, 7.4), (x, 9, z), wood, bevel=0.1, cell=1.2)
        for i in range(8):
            aw.box((3.4, 0.14, 1), (x - 3.3, 8.6, z - 3.5 + i), weathered(CORAL if i % 2 else CREAM, SOOT, None, 1.1, 560 + i, 0.6), rot(0, 0, 22), 0, 0.9)
        solid(x - 2.6, FRONT + 1, 0, 10, z - 3.9, z + 3.9)
    models["Booths"] = ("WoodPlanks", b, {"lobby": True})
    models["BoothAwnings"] = ("Fabric", aw, {"lobby": True})


def bus():
    """The bus you came with. Its lights are still on, but there is nobody in it."""
    m, glass, lit = Mesh(), Mesh(), Mesh()
    x, yellow = -181, weathered((206, 158, 44), SOOT, RUST, 1.0, 570, 0.4)
    dark = weathered((34, 34, 38), SOOT, None, 0.6, 571)
    m.box((8, 3.8, 32), (x, 3.5, 0), yellow, bevel=0.3, cell=1.6)
    m.box((7.8, 1.0, 31.6), (x, 9.4, 0), yellow, bevel=0.35, cell=1.8)
    for i in range(9):
        m.box((8, 3.6, 0.5), (x, 7.2, -15.7 + i * 3.92), yellow, bevel=0.05, cell=1.8)
    for y in (2.6, 4.6):
        m.box((8.2, 0.3, 32.1), (x, y, 0), dark, bevel=0.05, cell=3)
    for side in (-1, 1):
        for z in (-10, 10):
            m.lathe([(1.0, -0.5), (1.75, -0.5), (1.9, -0.2), (1.9, 0.45), (1.7, 0.6), (0.9, 0.45), (0.01, 0.45)], (x + side * 3.7, 1.9, z), dark, 18, rot(0, 0, -90 * side))
        for z in (-16.3, 16.3):
            m.egg((x + side * 2.9, 3.2, z), (0.55, 0.55, 0.25), (230, 214, 170), seg=12, rings=6)
    for i in range(8):
        pane = lit if i in (1, 2, 5) else glass
        pane.box((0.1, 3.0, 3.3), (x + 3.7, 7.1, -13.74 + i * 3.92), (250, 206, 120) if pane is lit else (20, 26, 34), bevel=0, cell=4)
    for z in (-15.9, 15.9):
        glass.box((7, 3.0, 0.1), (x, 7.1, z), (20, 26, 34), bevel=0, cell=4)
    glass.box((0.1, 6.4, 2.9), (x + 4.03, 4.9, 13.72), (16, 18, 22), bevel=0, cell=4)  # the open door
    models["Bus"] = ("Metal", m, {"lobby": True})
    models["BusGlass"] = ("Glass", glass, {"lobby": True})
    models["BusLight"] = ("Neon", lit, {"lobby": True})
    models["BusWords"] = ("SmoothPlastic", Mesh().text("SPLASH BUS", FONT, 2.4, 0.12, (x + 4.1, 3.55, -2), (40, 92, 128), rot(0, 90, 0), offset=0.03, smooth=1), {"lobby": True})
    solid(x - 4.2, x + 4.2, 0, 10, -16.4, 16.4)


def pads():
    """Round rubber floors with water jets around the edge. Copies go to PADS."""
    m = Mesh()

    def rubber(v, n):
        far = np.hypot(v[:, 0], v[:, 2])
        a = np.arctan2(v[:, 2], v[:, 0])
        c = np.where((np.floor(far / 1.1) % 2 == 0)[:, None], (52, 116, 140), (66, 140, 158))
        c = np.where((far > 5.3)[:, None], np.where((np.floor(a / math.pi * 8) % 2 == 0)[:, None], (206, 196, 168), (196, 92, 74)), c)
        c = mix(c, SOOT, 0.65 * ramp(fbm(v, 0.5, 4, 580), 0.44, 0.72))
        return c * (0.88 + 0.24 * noise(v, 2, 581))[:, None]

    m.lathe([(PAD + 0.5, 0), (PAD + 0.3, 0.3)] + [(r, 0.34) for r in np.linspace(PAD, 0.6, 9)] + [(0.01, 0.34)], (0, 0, 0), rubber, 40)
    for side in (-1, 1):  # two big duck feet show where to stand
        for toe, reach in ((-28, 1.5), (0, 1.8), (28, 1.5)):
            r = rot(0, toe + side * 9, 0)
            m.add([(0, 0.37, 0.5), (-0.5, 0.37, -reach * 0.8), (0, 0.37, -reach), (0.5, 0.37, -reach * 0.8)], [(0, 3, 2, 1)], (226, 166, 62), r, (side * 1.5, 0, 0.6))
    for i in range(12):
        a = math.radians(i * 30 + 15)
        m.lathe([(0.3, 0.3), (0.26, 0.5), (0.12, 0.52), (0.1, 0.44), (0.01, 0.44)], (math.cos(a) * (PAD - 0.5), 0, math.sin(a) * (PAD - 0.5)), steel, 8)
    models["SplashPad"] = ("SmoothPlastic", m, {"only_copies": True, "lobby": True})
    ring = Mesh()
    ring.torus((0, 0.42, 0), PAD + 0.05, 0.13, (255, 255, 255), None, 48, 6)
    models["PadRing"] = ("Neon", ring, {"only_copies": True, "lobby": True})
    s = Mesh()  # the sign behind the pad, looking at -X
    for z in (-4.2, 4.2):
        s.rod((0, 0, z), (0, 11, z), 0.24, old_steel, 8)
    s.box((0.5, 5.2, 10), (0, 8, 0), weathered((36, 44, 52), SOOT, None, 0.8, 585, 0.7), bevel=0.1, cell=2)
    for y in (5.3, 10.7):
        s.box((0.8, 0.45, 10.6), (0, y, 0), weathered(YELLOW, SOOT, RUST, 1, 586 + y, 0.6), bevel=0.06, cell=1.5)
    for z in (-5.1, 5.1):
        s.box((0.8, 5.8, 0.45), (0, 8, z), weathered(YELLOW, SOOT, RUST, 1, 588 + z, 0.6), bevel=0.06, cell=1.5)
    models["PadSign"] = ("Metal", s, {"only_copies": True, "lobby": True})
    for x, z in PADS:
        put("SplashPad", (x, 0, z, 90))
        put("PadRing", (x, 0, z, 0))
        put("PadSign", (x + PAD + 3, 0, z, 0))
        solid(x - PAD, x + PAD, 0, 0.34, z - PAD * 0.7, z + PAD * 0.7)
        for side in (-1, 1):
            solid(x + PAD + 2.6, x + PAD + 3.4, 0, 11, *sorted((z + side * 4.6, z + side * 3.8)))


def extras():
    m = Mesh()  # the board with the park rules, looking at -Z
    for x in (-4.4, 4.4):
        m.box((0.6, 11, 0.6), (x, 5.5, 0.5), old_steel, bevel=0.06, cell=1.6)
    m.box((10, 8, 0.4), (0, 7, 0), weathered((54, 62, 56), SOOT, MOSS, 0.8, 590, 0.5), bevel=0.08, cell=1.6)
    m.box((10.8, 0.5, 2), (0, 11.3, 0), weathered(CORAL, SOOT, None, 1, 591), rot(-8), 0.08, 1.5)
    models["RulesBoard"] = ("WoodPlanks", m, {"only_copies": True, "lobby": True})
    put("RulesBoard", (BOARD[0], 0, BOARD[1], BOARD[2]))
    solid(BOARD[0] - 2, BOARD[0] + 2, 0, 11, BOARD[1] - 4, BOARD[1] + 4)

    m, glow = Mesh(), Mesh()  # a drinks machine that still hums, looking at -Z
    m.box((4, 7.6, 3.2), (0, 3.9, 0), weathered((168, 44, 38), SOOT, RUST, 0.8, 595, 0.6), bevel=0.2, cell=1)
    m.box((2.4, 0.9, 0.2), (-0.5, 1.5, -1.62), (16, 16, 18), bevel=0.05, cell=2)
    for i in range(3):
        for k in range(4):
            m.lathe([(0.01, 0), (0.24, 0), (0.24, 0.72), (0.01, 0.74)], (-1.25 + k * 0.52, 3.1 + i * 1.15, -1.75), ((60, 150, 90), (210, 160, 50), (70, 120, 190))[i], 8)
    glow.box((2.5, 3.9, 0.1), (-0.5, 4.8, -1.62), (196, 226, 240), bevel=0, cell=4)
    models["Drinks"] = ("Metal", m, {"only_copies": True, "lobby": True})
    models["DrinksGlow"] = ("Neon", glow, {"only_copies": True, "lobby": True})
    put("Drinks", (VENDING[0], 0, VENDING[1], VENDING[2]))
    put("DrinksGlow", (VENDING[0], 0, VENDING[1], VENDING[2]))
    solid(VENDING[0] - 1.7, VENDING[0] + 2, 0, 8, VENDING[1] - 2, VENDING[1] + 2)

    t = Mesh()  # the forest around the lot
    for i in range(44):
        if i < 16:
            x, z = BACK - 6 - rng.uniform(0, 22), rng.uniform(-SIDE - 20, SIDE + 20)
        else:
            x, z = rng.uniform(BACK - 10, FRONT - 6), (1 if i % 2 else -1) * (SIDE + 5 + rng.uniform(0, 20))
        y, tall = -0.3, rng.uniform(17, 32)
        t.rod((x, y, z), (x, y + tall * 0.4, z), 0.7, (52, 42, 34), 6, 0.5, 9, False)
        shade = mix((26, 44, 34), (42, 60, 38), rng.random())
        for k in range(3):
            h = y + tall * (0.14 + 0.25 * k)
            t.lathe([(tall * (0.25 - 0.055 * k), h), (tall * 0.1, h + tall * 0.2), (0.01, h + tall * 0.36)], (x, 0, z), shade, 9)
    models["LotTrees"] = ("Grass", t, {"lobby": True})
    for x, z, turn in LAMPS:
        put("Lamp", (x, 0, z, turn))
        put("LampBulb", (x, 0, z, turn))
        solid(x - 0.5, x + 0.5, 0, 15, z - 0.5, z + 0.5)


def build():
    ground()
    front()
    bus()
    pads()
    extras()
