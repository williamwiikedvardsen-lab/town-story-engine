"""The staff basement under the east side of the park. The door opens at three o'clock. The Lifeguard sleeps down there.

Also the two ways out that belong to it: the staff exit, and the garbage truck (with the little road you see in both endings).
"""
import math

import numpy as np

import park
from kit import Mesh, fbm, mix, noise, ramp, rot
from park import CORAL, CREAM, EAST, FONT, GRIME, MOSS, NORTH, RUST, SOOT, SOUTH, TEAL, YELLOW, grid, models, old_steel, places, ramp_solid, solid, steel, weathered

FLOOR, CEIL = -15.0, -4.0
X0, X1, Z0, Z1 = 38.0, 83.0, -34.0, 57.0
STAIR = (51.5, 73.5, 15.0, 23.0)  # x at the top, x at the bottom, z from, z to
HOLE = (50.5, 72.0, 15.0, 23.0)  # in the deck
DOOR = (49.0, 19.0)  # the door of the hut: x, z. It looks west, to the pool.
WALL_A, WALL_B, WALL_C = -8.0, 31.0, 59.5
DOORS_A = ((40.5, 47.0), (75.5, 82.0))  # between the store room and the pump hall
DOORS_B = ((40.5, 47.0), (75.0, 81.5))  # between the pump hall and the rooms in the south
DOOR_C = (46.5, 53.0)  # between the lockers and his room
TANKS = ((46.5, 2.0), (57.5, 1.0), (68.5, 2.5))
PUDDLES = [(77, 7.5, 4.2), (62.5, 9.5, 4.0), (44.5, 26, 3.6), (52, -4.6, 2.9), (57, -11.3, 2.6), (66, -31.3, 2.7), (78.5, 40, 2.8), (52, 40, 3.4)]  # x, z, how big
LIGHTS = [  # x, y, z, color, how far, how bright
    (78.3, -5.2, 19, (255, 206, 140), 24, 1.5), (52, -5.2, 9.6, (176, 226, 190), 26, 1.3), (44.5, -5.2, -4, (176, 226, 190), 22, 1.1), (71, -5.2, 27.3, (255, 206, 140), 20, 1.0),
    (54.5, -5.2, -11.4, (255, 190, 120), 24, 1.2), (77, -5.2, -30, (255, 70, 50), 24, 1.3), (71, -5.2, 46, (176, 226, 190), 26, 1.2), (49, -5.2, 36, (255, 70, 50), 24, 1.2)]
CHAIR = (45.5, 51.5, 24)  # where he sleeps: x, z, turn
KEY = (55.5, -9.3, 56.0)
EXIT = (43.5, Z0 + 0.5)
COSTUMES = [(53.5, -31.2, 176), (58.5, -31.6, 190), (63.5, -31.3, 168), (68.5, -31.5, 184), (80.6, -20, 92), (80.8, -14.5, 80)]  # empty Soggys on hooks: x, z, turn
RAIL = -6.1  # how high they hang
DUMPSTER = (79.0, -24.0)
PATROL = [(44, -2), (78, 2), (62, 10), (49, 27), (70, 27.5), (43, -29), (76, -29), (56, -11), (78, 36), (66, 54), (50, 38)]
ROAD = 420  # the road of the endings is this far east of the creek, high up in the sky

_rust = weathered((112, 96, 84), SOOT, RUST, 1.1, 800, 0.5)
concrete = weathered((118, 114, 106), GRIME, None, 1.2, 801, 0.35)


def tiles(v, n):
    """Old white tiles that turned yellow, with a dark wet band at the bottom."""
    along = np.where(np.abs(n[:, 0]) > 0.5, v[:, 2], v[:, 0])
    c = mix((156, 158, 140), (112, 112, 92), ramp(fbm(v, 0.25, 5, 810), 0.38, 0.68))
    c = np.where((v[:, 1] < FLOOR + 4.2)[:, None], mix((66, 104, 104), (44, 72, 74), ramp(fbm(v, 0.3, 4, 811), 0.4, 0.7)), c)
    c = np.where((np.abs(v[:, 1] - FLOOR - 4.2) < 0.3)[:, None], (164, 74, 60), c)
    c = mix(c, (104, 98, 88), ramp(fbm(v, 0.33, 5, 812), 0.57, 0.62))  # where the tiles fell off
    runs = fbm(np.stack([along * 0.8, v[:, 1] * 0.07, v[:, 2] * 0.1], 1), 1, 4, 813)
    c = mix(c, (40, 34, 26), 0.85 * ramp(runs, 0.45, 0.72))
    c = mix(c, (52, 30, 22), 0.5 * ramp(fbm(v, 0.9, 4, 814), 0.6, 0.75))
    return mix(c, (30, 36, 28), 0.8 * ramp(FLOOR + 2.2 - v[:, 1] + 1.4 * fbm(v, 0.5, 3, 815), 0.5, 2.2))


def wet_floor(v, n):
    c = mix((104, 102, 96), (70, 70, 68), ramp(fbm(v, 0.15, 5, 820), 0.35, 0.7))
    c = mix(c, (44, 52, 50), 0.85 * ramp(fbm(v, 0.1, 4, 821), 0.48, 0.62))
    c = mix(c, (86, 48, 30), 0.6 * ramp(fbm(v, 0.4, 4, 822), 0.6, 0.74))
    drag = np.exp(-((v[:, 2] - 27.4 - 0.5 * np.sin(v[:, 0] * 0.4)) / 0.35) ** 2) * (v[:, 0] < 74)  # scratches from his hook
    c = mix(c, (24, 22, 22), 0.6 * drag)
    line = (np.abs(v[:, 0] % 4 - 2) > 1.86) | (np.abs(v[:, 2] % 4 - 2) > 1.86)
    return np.where(line[:, None], c * 0.72, c)


def basement_solids():
    """Called instead of one big block under the east deck."""
    x0, a, b = park.POOL[1], Z0 - 2, Z1 + 2
    solid(x0, EAST, -12, 0, NORTH, a)
    solid(x0, EAST, -12, 0, b, SOUTH)
    solid(x0, X0 - 0.5, FLOOR - 2, 0, a, b)
    hx0, hx1, hz0, hz1 = HOLE
    for p, q, r, s in ((x0, hx0, a, b), (hx1, EAST, a, b), (hx0, hx1, a, hz0), (hx0, hx1, hz1, b)):
        solid(p, q, CEIL, 0, r, s)
    solid(X0 - 1, X1 + 1, FLOOR - 2, FLOOR, a, b)
    solid(X1, X1 + 2, FLOOR, CEIL, a, b)
    solid(X0 - 1, X1 + 1, FLOOR, CEIL, a, Z0)
    solid(X0 - 1, X1 + 1, FLOOR, CEIL, Z1, b)


def rooms():
    m = Mesh()
    v, f = grid(np.linspace(X0, X1, 42), np.linspace(Z0, Z1, 84), lambda x, z: (x, FLOOR, z))
    m.add(v, f, wet_floor)
    models["CellarFloor"] = ("CeramicTiles", m, {})
    solids_ = []

    def wall(x0, x1, z0, z1, y0=FLOOR, y1=CEIL, hard=True):
        w.box((x1 - x0, y1 - y0, z1 - z0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), tiles, bevel=0, cell=1.9)
        if hard:
            solid(x0, x1, y0, y1, z0, z1)
        solids_.append((x0, x1, z0, z1))

    w = Mesh()
    wall(X0 - 1, X0, Z0 - 1, Z1 + 1)
    wall(X1, X1 + 1, Z0 - 1, Z1 + 1, hard=False)
    wall(X0, X1, Z1, Z1 + 1, hard=False)
    wall(X0, EXIT[0] - 2.6, Z0 - 1, Z0, hard=False)
    wall(EXIT[0] + 2.6, X1, Z0 - 1, Z0, hard=False)
    wall(EXIT[0] - 2.6, EXIT[0] + 2.6, Z0 - 1, Z0, FLOOR + 9, CEIL, False)
    models["CellarWalls"] = ("CeramicTiles", w, {})
    w = Mesh()

    def doors(z, gaps, x0=X0, x1=X1):
        at = x0
        for a, b in (*gaps, (x1, x1)):
            if a > at:
                wall(at, a, z - 0.5, z + 0.5)
            if b > a:
                wall(a, b, z - 0.5, z + 0.5, FLOOR + 9.9, CEIL)
            at = b

    doors(WALL_A, DOORS_A)
    doors(WALL_B, DOORS_B)
    c = WALL_C
    wall(c - 0.5, c + 0.5, WALL_B + 0.5, DOOR_C[0])
    wall(c - 0.5, c + 0.5, DOOR_C[1], Z1)
    wall(c - 0.5, c + 0.5, *DOOR_C, FLOOR + 9.9, CEIL)
    sx0, sx1, sz0, sz1 = STAIR  # around the stairs
    wall(sx0 - 1.5, sx1 + 0.3, sz0 - 1, sz0, FLOOR, 0)
    wall(sx0 - 1.5, sx1 + 0.3, sz1, sz1 + 1, FLOOR, 0)
    wall(sx0 - 1.5, sx0 - 1, sz0, sz1, FLOOR, 0)
    models["CellarRooms"] = ("CeramicTiles", w, {})

    m = Mesh()  # the ceiling, with beams
    hx0, hx1, hz0, hz1 = HOLE
    for a, b, c0, d in ((X0, hx0, Z0, Z1), (hx1, X1, Z0, Z1), (hx0, hx1, Z0, hz0), (hx0, hx1, hz1, Z1)):
        m.box((b - a, CEIL * -1 - 0.1, d - c0), ((a + b) / 2, CEIL / 2 - 0.05, (c0 + d) / 2), concrete, bevel=0, cell=4)
    for z in np.arange(Z0 + 5, Z1, 9.3):
        if not hz0 - 2 < z < hz1 + 2:
            m.box((X1 - X0, 0.7, 0.9), ((X0 + X1) / 2, CEIL - 0.35, z), concrete, bevel=0.06, cell=3)
    models["CellarCeiling"] = ("Concrete", m, {})

    m = Mesh()
    n = 15
    for i in range(n):
        m.box(((sx1 - sx0) / n + 0.25, 1.1, sz1 - sz0), (sx0 + (sx1 - sx0) * (i + 0.5) / n, FLOOR * (i + 0.5) / n - 0.25, (sz0 + sz1) / 2), concrete, bevel=0.08, cell=2)
    for z in (sz0 + 0.45, sz1 - 0.45):
        m.rod((sx0 + 0.5, 3.1, z), (sx1, FLOOR + 3.1, z), 0.14, _rust, 8)
        for i in range(6):
            t = (i + 0.4) / 6
            x, y = sx0 + (sx1 - sx0) * t, FLOOR * t
            m.rod((x, y - 0.3, z), (x, y + 3.0, z), 0.09, _rust, 6)
    models["CellarStairs"] = ("Concrete", m, {})
    ramp_solid((sx0, 0, (sz0 + sz1) / 2), (sx1, FLOOR, (sz0 + sz1) / 2), sz1 - sz0, 2)


def hut():
    """The concrete hut over the stairs, with a steel door that says STAFF ONLY."""
    x, z = DOOR
    z0, z1, back = STAIR[2] - 1, STAIR[3] + 1, 74.0
    m = Mesh()
    wall = weathered((138, 130, 118), (50, 46, 38), None, 1.3, 830, 0.35)
    top = lambda px: 11.6 - (px - x) * 0.31
    for side, zz in ((-1, z0 + 0.5), (1, z1 - 0.5)):
        xs = np.linspace(x, back, 15)
        for a, b in zip(xs, xs[1:]):
            h = (top(a) + top(b)) / 2
            m.box((b - a, h, 1), ((a + b) / 2, h / 2, zz), wall, bevel=0, cell=1.8)
    m.box((1, top(back), z1 - z0), (back - 0.5, top(back) / 2, z), wall, bevel=0, cell=1.8)
    m.box((math.hypot(back - x + 1.6, 0.31 * (back - x + 1.6)), 0.7, z1 - z0 + 1.2), ((x + back) / 2, top((x + back) / 2) + 0.3, z), weathered((110, 104, 96), SOOT, MOSS, 1.2, 831, 0.4), rot(0, 0, -math.degrees(math.atan(0.31))), 0.1, 1.8)
    for side in (-1, 1):
        m.box((1.1, 11.4, 1.3), (x + 0.2, 5.7, z + side * 4.25), wall, bevel=0.1, cell=1.5)
    m.box((1.1, 1.9, 8), (x + 0.2, 10.75, z), wall, bevel=0.08, cell=1.5)
    stripes = weathered(YELLOW, SOOT, None, 0.9, 832, 0.6)
    m.box((0.12, 0.9, 7.4), (x - 0.4, 10.6, z), lambda v, n: np.where((np.floor((v[:, 2] + v[:, 1]) / 0.75) % 2 == 0)[:, None], stripes(v, n), (30, 30, 32)), bevel=0, cell=0.25)  # warning stripes over the door
    models["Hut"] = ("Concrete", m, {})
    for a, b in ((x, 57.0), (57.0, 65.0), (65.0, back)):
        h = top(a) + 0.5
        solid(a, b, 0, h, z0, z0 + 1)
        solid(a, b, 0, h, z1 - 1, z1)
    solid(back - 1, back, 0, top(back), z0, z1)
    ramp_solid((x - 0.8, top(x - 0.8) + 0.65, z), (back + 0.8, top(back + 0.8) + 0.65, z), z1 - z0 + 1.2, 0.8)
    solid(x, x + 0.9, 9.9, 12, z0, z1)
    solid(x - 0.3, x + 0.7, 0, 11, z0, STAIR[2] + 0.1)
    solid(x - 0.3, x + 0.7, 0, 11, STAIR[3] - 0.1, z1)

    d = Mesh()  # the door. It turns around its bottom edge: at three o'clock something kicks it out.
    d.box((0.45, 9.8, 7.3), (0, 4.9, 0), weathered((92, 108, 104), SOOT, RUST, 1.2, 840, 0.45), bevel=0.06, cell=0.8)
    for y in (1.6, 5.0, 8.4):
        d.box((0.3, 0.5, 6.9), (-0.25, y, 0), old_steel, bevel=0.05, cell=1.2)
    d.rod((-0.55, 4.2, 2.7), (-0.55, 5.9, 2.7), 0.13, steel, 8)
    d.egg((0.0, 5.6, -0.6), (0.62, 1.1, 0.9), _rust, seg=14, rings=8)  # a dent, from the inside
    models["HutDoor"] = ("Metal", d, {"moves": True})
    w = Mesh().text("STAFF", FONT, 2.3, 0.1, (-0.32, 7.0, 0), (206, 196, 168), rot(0, -90, 0), offset=0.02, smooth=1)
    w.text("ONLY", FONT, 2.3, 0.1, (-0.32, 3.4, 0), (206, 196, 168), rot(0, -90, 0), offset=0.02, smooth=1)
    models["HutWords"] = ("SmoothPlastic", w, {"moves": True})
    b = Mesh()
    b.box((0.6, 0.3, 1.5), (x - 0.5, 12.0, z), old_steel, bevel=0.05, cell=1)
    models["HutLampBox"] = ("Metal", b, {})
    models["HutLamp"] = ("Neon", Mesh().egg((x - 0.75, 11.7, z), (0.35, 0.28, 0.65), (255, 84, 60), seg=12, rings=8), {})


def pump_hall():
    m = Mesh()
    paints = [weathered(c, SOOT, RUST, 1.15, 850 + i, 0.4) for i, c in enumerate(((72, 122, 118), (168, 128, 54), (120, 72, 62)))]
    for (x, z), paint in zip(TANKS, paints):
        m.lathe([(0.01, FLOOR + 0.5), (3.1, FLOOR + 0.6), (3.3, FLOOR + 1.1), (3.3, FLOOR + 3), (3.38, FLOOR + 3.1), (3.3, FLOOR + 3.2), (3.3, FLOOR + 6), (3.38, FLOOR + 6.1), (3.3, FLOOR + 6.2), (3.3, FLOOR + 7.6), (2.6, FLOOR + 8.7), (1.0, FLOOR + 9.3), (0.01, FLOOR + 9.35)][::1], (x, 0, z), paint, 26)
        for k in range(4):
            a = math.radians(45 + 90 * k)
            m.box((0.6, 1.3, 0.6), (x + 2.5 * math.cos(a), FLOOR + 0.6, z + 2.5 * math.sin(a)), old_steel, bevel=0.05, cell=1)
        m.rod((x, FLOOR + 9, z), (x, CEIL, z), 0.55, _rust, 12)
        m.torus((x, FLOOR + 4.6, z + 3.35), 0.9, 0.14, weathered(CORAL, SOOT, RUST, 1, 856), rot(90), 20, 6)  # the big valve
        m.rod((x, FLOOR + 4.6, z + 3.0), (x, FLOOR + 4.6, z + 3.6), 0.2, old_steel, 8)
        solid(x - 3.2, x + 3.2, FLOOR, CEIL, z - 2.0, z + 2.0)
        solid(x - 2.0, x + 2.0, FLOOR, CEIL, z - 3.2, z + 3.2)
    models["Tanks"] = ("CorrodedMetal", m, {})
    m = Mesh()  # pipes along the ceiling and down the walls
    for z, r, c in ((11.6, 0.5, TEAL), (12.9, 0.35, CORAL)):
        m.rod((X0, CEIL - 1.0, z), (X1, CEIL - 1.0, z), r, weathered(c, SOOT, RUST, 1.1, 860 + z, 0.4), 12, step=2)
        for x in range(42, 84, 8):
            m.torus((x, CEIL - 1.0, z), r + 0.06, 0.1, old_steel, rot(0, 0, 90), 14, 5)
    for z in (-3, 29.4, 34, 54):
        m.rod((X0 + 0.7, FLOOR, z), (X0 + 0.7, CEIL, z), 0.35, _rust, 10)
    for x in (52.5, 65, 73):
        m.rod((x, FLOOR, Z1 - 0.6), (x, CEIL, Z1 - 0.6), 0.28, _rust, 10)
    m.rod((X1 - 0.8, CEIL - 1.3, Z0), (X1 - 0.8, CEIL - 1.3, Z1), 0.45, _rust, 12, step=2)
    models["CellarPipes"] = ("Metal", m, {})
    m = Mesh()  # the old pump against the west wall
    green = weathered((66, 92, 74), SOOT, RUST, 1.2, 865, 0.5)
    m.box((3.4, 1.0, 9), (40.2, FLOOR + 0.5, 17.5), concrete, bevel=0.1, cell=1.5)
    m.rod((40.2, FLOOR + 2.8, 14), (40.2, FLOOR + 2.8, 18), 1.5, green, 20, step=1)
    for i in range(7):
        m.torus((40.2, FLOOR + 2.8, 14.4 + i * 0.5), 1.52, 0.09, old_steel, rot(90), 20, 5)
    m.lathe([(0.01, -0.9), (1.9, -0.8), (2.1, 0), (1.9, 0.8), (0.01, 0.9)], (40.2, FLOOR + 3.0, 19.6), green, 20, rot(90))
    m.rod((40.2, FLOOR + 3, 20), (40.2, CEIL, 20), 0.6, _rust, 12)
    m.box((1.2, 2.6, 2.0), (39, FLOOR + 6.5, 24), weathered((130, 130, 122), SOOT, RUST, 1, 866, 0.6), bevel=0.08, cell=0.8)
    models["Pump"] = ("Metal", m, {})
    solid(X0, 42, FLOOR, FLOOR + 5, 13, 22)

    m = Mesh()
    rng = np.random.default_rng(31)
    for x, z, big in PUDDLES:
        k = 26
        v = [(x, FLOOR + 0.05, z)] + [(x + math.cos(a) * big * r, FLOOR + 0.05, z + math.sin(a) * big * r) for a, r in ((2 * math.pi * i / k, 0.82 + 0.18 * math.sin(i * 1.7 + x) * rng.uniform(0.6, 1)) for i in range(k))]
        m.add(v, [(0, (i + 1) % k + 1, i + 1) for i in range(k)], (40, 54, 52))
    models["Puddles"] = ("Glass", m, {"clear": 0.25})


def store_room():
    m, boxes = Mesh(), Mesh()
    rng = np.random.default_rng(32)
    for x in (50.0, 60.0, 70.0):
        for z in (-28.5, -21.6, -14.7):
            for dx in (-1.15, 1.15):
                m.box((0.28, 8.2, 0.28), (x + dx, FLOOR + 4.1, z), _rust, bevel=0, cell=2)
        for y in (0.9, 3.5, 6.1):
            m.box((2.6, 0.2, 14.2), (x, FLOOR + y, -21.6), _rust, bevel=0, cell=2)
            z = -28
            while z < -15.5:
                size = np.array([rng.uniform(1.3, 2.1), rng.uniform(1.0, 2.0), rng.uniform(1.1, 2.0)])
                if rng.random() < 0.75:
                    colors = ((150, 116, 78), (128, 98, 66), TEAL, (176, 150, 110), CORAL)
                    boxes.box(size, (x + rng.uniform(-0.2, 0.2), FLOOR + y + 0.1 + size[1] / 2, z + size[2] / 2), weathered(colors[rng.integers(5)], SOOT, None, 1.1, 870 + int(rng.integers(40)), 0.7), rot(0, rng.uniform(-9, 9), 0), 0.05, 1.2)
                z += size[2] + rng.uniform(0.2, 0.9)
        solid(x - 1.4, x + 1.4, FLOOR, FLOOR + 8.4, -28.8, -14.4)
    models["Shelves"] = ("CorrodedMetal", m, {})
    models["Boxes"] = ("Cardboard", boxes, {})
    m = Mesh()  # the rails that the costumes hang on
    m.rod((50, RAIL + 0.35, -31.5), (72, RAIL + 0.35, -31.5), 0.14, steel, 8)
    m.rod((80.8, RAIL + 0.35, -25), (80.8, RAIL + 0.35, -11), 0.14, steel, 8)
    for x, z in ((51, -31.5), (61, -31.5), (71, -31.5), (80.8, -24), (80.8, -12)):
        m.rod((x, RAIL + 0.3, z), (x, CEIL, z), 0.08, steel, 6)
    for x, z, _ in COSTUMES:
        m.rod((x, RAIL + 0.4, z), (x, RAIL - 0.9, z), 0.06, steel, 6)
        solid(x - 1.5, x + 1.5, FLOOR + 1, CEIL, z - 1.2, z + 1.2)
    models["CostumeRail"] = ("Metal", m, {})
    # the staff exit
    x, z = EXIT
    d = Mesh()
    d.box((5.2, 9, 0.4), (x, FLOOR + 4.5, z - 0.3), weathered((86, 112, 92), SOOT, RUST, 1.1, 880, 0.5), bevel=0.06, cell=0.9)
    d.box((4.4, 0.35, 0.35), (x, FLOOR + 4.3, z + 0.15), steel, bevel=0.06, cell=1)
    d.lathe([(0.34, -0.1), (0.34, 0.16), (0.01, 0.2)], (x + 1.9, FLOOR + 5.6, z), weathered((196, 168, 84), SOOT, None, 0.8, 881, 1), 14, rot(90))
    for side in (-1, 1):
        d.box((0.4, 9.4, 0.8), (x + side * 2.8, FLOOR + 4.7, z), old_steel, bevel=0.06, cell=1)
    d.box((6, 0.4, 0.8), (x, FLOOR + 9.2, z), old_steel, bevel=0.06, cell=1)
    d.box((4.6, 1.5, 0.4), (x, FLOOR + 10.3, z + 0.1), (18, 24, 20), bevel=0.08, cell=1)
    models["StaffExit"] = ("Metal", d, {})
    models["ExitWords"] = ("Neon", Mesh().text("STAFF EXIT", FONT, 1.15, 0.1, (x, FLOOR + 10.3, z + 0.34), (110, 255, 150), smooth=1), {})


def his_rooms():
    m = Mesh()  # lockers
    colors = (TEAL, (110, 128, 132), CORAL, (110, 128, 132), YELLOW)
    rng = np.random.default_rng(33)

    def locker(x, z, turn):
        r = rot(0, turn, 0)
        paint = weathered(colors[rng.integers(5)], SOOT, RUST, 1.1, 890 + int(rng.integers(30)), 0.5)
        for size, at in (((1.9, 7.6, 0.1), (0, 3.8, 0.85)), ((0.1, 7.6, 1.8), (-0.95, 3.8, 0)), ((0.1, 7.6, 1.8), (0.95, 3.8, 0)), ((1.9, 0.1, 1.8), (0, 7.6, 0)), ((1.9, 0.4, 1.8), (0, 0.2, 0))):
            m.box(size, r @ np.array(at, float) + [x, FLOOR, z], paint, r, 0, 2)
        m.box((1.7, 7.0, 1.6), r @ np.array([0, 3.9, 0.05]) + [x, FLOOR, z], (16, 17, 18), r, 0, 4)
        ajar = rng.choice([0, 0, 0, 12, 38, 95])
        hinge = r @ np.array([-0.9, 0, -0.9])
        rr = r @ rot(0, ajar, 0)
        m.box((1.8, 7.1, 0.1), hinge + rr @ np.array([0.9, 4.0, -0.03]) + [x, FLOOR, z], paint, rr, 0, 1.5)
        for k in range(3):
            m.box((1.0, 0.1, 0.06), hinge + rr @ np.array([0.9, 6.5 + k * 0.3, -0.11]) + [x, FLOOR, z], (20, 20, 22), rr, 0, 4)

    for z in np.arange(44.6, 56.5, 2):
        locker(X1 - 1.0, z, 90)
    for x in np.arange(62, 80, 2):
        locker(x, Z1 - 1.0, 0)
    for x in np.arange(65, 74.5, 2):
        locker(x, 41.9, 180)
        locker(x, 40.1, 0)
    solid(X1 - 2, X1, FLOOR, FLOOR + 7.7, 43.5, Z1)
    solid(61, 80, FLOOR, FLOOR + 7.7, Z1 - 2, Z1)
    solid(64, 74, FLOOR, FLOOR + 7.7, 39.1, 42.9)
    models["Lockers"] = ("Metal", m, {})
    m = Mesh()
    wood = weathered((140, 108, 74), SOOT, None, 1.1, 895, 0.6)
    for x0, x1, z in ((65, 74, 46.4), (65, 74, 36.4)):
        m.box((x1 - x0, 0.3, 1.5), ((x0 + x1) / 2, FLOOR + 1.9, z), wood, bevel=0.05, cell=1.3)
        for x in (x0 + 1, x1 - 1):
            m.box((0.3, 1.8, 1.2), (x, FLOOR + 0.9, z), old_steel, bevel=0, cell=2)
        solid(x0, x1, FLOOR, FLOOR + 2, z - 0.8, z + 0.8)
    # his chair: like the ones at the pool, but made for him
    cx, cz, turn = CHAIR
    r = rot(0, turn, 0)
    white = weathered((196, 188, 168), SOOT, RUST, 1.2, 896, 0.5)
    put = lambda p: r @ np.array(p, float) + [cx, FLOOR, cz]
    for x in (-3.1, 3.1):
        for z, lean in ((-2.2, -0.5), (2.2, 0.5)):
            m.rod(put((x * 1.08, 0, z + lean)), put((x, 3.0, z)), 0.34, white, 10)
        m.rod(put((x, 3.0, 2.2)), put((x, 9.6, 2.9)), 0.3, white, 10)
        m.box((0.7, 0.35, 5), put((x, 5.3, 0)), wood, r, 0.06, 1.3)
        m.rod(put((x, 3, -2.0)), put((x, 5.2, -2.0)), 0.22, white, 8)
    for i in range(5):
        m.box((6.4, 0.3, 0.9), put((0, 2.9, -2.1 + i * 1.05)), weathered(CORAL, SOOT, None, 1.2, 897 + i, 0.5), r, 0.06, 1.3)
    for i in range(6):
        m.box((6.2, 0.85, 0.3), put((0, 3.9 + i * 1.02, 2.35 + i * 0.1)), weathered(CORAL, SOOT, None, 1.2, 902 + i, 0.5), r, 0.06, 1.3)
    models["GuardSeat"] = ("Wood", m, {})
    solid(cx - 3.2, cx + 3.2, FLOOR, FLOOR + 5, cz - 2.6, cz + 2.9, turn)
    # the key board, life rings and old photos on his wall
    m = Mesh()
    kx, ky, kz = KEY
    m.box((3.4, 2.4, 0.2), (kx, ky + 0.6, Z1 - 0.15), wood, bevel=0.05, cell=0.8)
    for k in range(3):
        m.rod((kx - 1 + k, ky + 1.1, Z1 - 0.2), (kx - 1 + k, ky + 1.2, Z1 - 0.65), 0.05, steel, 6)
    for x, y, lean in ((49.6, -8.2, 4), (41, -8.8, -12)):
        stripes = lambda v, n, x=x, y=y: mix(np.where((np.degrees(np.arctan2(v[:, 1] - y, v[:, 0] - x)) % 90 < 45)[:, None], (176, 46, 40), (206, 198, 180)), SOOT, 0.6 * ramp(fbm(v, 1.3, 3, 910), 0.4, 0.7))
        m.torus((x, y, Z1 - 0.5), 1.5, 0.45, stripes, rot(90, 0, lean), 28, 10)
    for i, (x, y) in enumerate(((52.2, -7.6), (53.2, -11.4), (58.0, -11.6), (58.3, -7.2))):
        m.box((1.5, 1.9, 0.1), (x, y, Z1 - 0.1), (60, 46, 34), rot(0, 0, (-5, 7, 3, -8)[i]), 0.02, 1)
        m.box((1.2, 1.6, 0.1), (x, y, Z1 - 0.14), lambda v, n, i=i: mix((164, 148, 116), (70, 58, 46), ramp(fbm(v, 1.7, 3, 915 + i), 0.4, 0.62)), rot(0, 0, (-5, 7, 3, -8)[i]), 0, 0.25)
    models["GuardWall"] = ("Wood", m, {})
    k = Mesh()
    brass = weathered((220, 186, 84), SOOT, None, 0.5, 920, 1)
    k.torus((0, 0, 0), 0.34, 0.07, brass, rot(90), 18, 6)
    k.rod((0, -0.3, 0), (0, -1.25, 0), 0.07, brass, 8)
    for y in (-1.0, -1.2):
        k.box((0.3, 0.1, 0.07), (0.15, y, 0), brass, bevel=0.01, cell=1)
    k.box((0.5, 0.75, 0.06), (-0.42, -0.35, 0.02), (176, 44, 38), rot(0, 0, 24), 0.02, 1)
    models["StaffKey"] = ("Metal", k, {"moves": True})


def garbage():
    """The dumpster in the corner, and the truck that comes for it once a night."""
    x, z = DUMPSTER
    m = Mesh()
    green = weathered((58, 96, 66), SOOT, RUST, 1.2, 930, 0.45)
    m.box((5.6, 0.4, 9.6), (x, 0.9, z), green, bevel=0.08, cell=1.2)
    for dx in (-2.8, 2.8):
        m.box((0.3, 4.4, 9.6), (x + dx, 3.1, z), green, bevel=0.06, cell=1.2)
    for dz in (-4.8, 4.8):
        m.box((5.9, 4.4, 0.3), (x, 3.1, z + dz), green, bevel=0.06, cell=1.2)
        m.box((6.3, 0.4, 0.5), (x, 5.3, z + dz), green, bevel=0.06, cell=1.2)
    for dz in np.linspace(-3.6, 3.6, 5):
        m.box((0.35, 4.2, 0.35), (x - 3.05, 3.1, z + dz), green, bevel=0.05, cell=1.5)
    m.box((0.5, 0.4, 9.9), (x - 2.9, 5.3, z), green, bevel=0.06, cell=1.5)
    m.box((0.3, 5.6, 9.6), (x + 3.3, 7.9, z), weathered((38, 40, 42), SOOT, None, 1, 931, 0.5), rot(0, 0, -9), 0.08, 1.4)  # the lid, open
    for dx in (-2.2, 2.2):
        for dz in (-4, 4):
            m.lathe([(0.001, -0.15), (0.42, -0.15), (0.42, 0.15), (0.001, 0.15)], (x + dx, 0.42, z + dz), (30, 30, 32), 12, rot(0, 0, 90))
    rng = np.random.default_rng(34)
    for _ in range(16):  # garbage bags
        big = rng.uniform(0.8, 1.35)
        m.egg((x + rng.uniform(-1.8, 1.8), 2.6 + rng.uniform(0, 1.7), z + rng.uniform(-3.8, 3.8)), (big, big * 0.75, big), mix((26, 28, 30), (62, 66, 70), rng.random() ** 2), rot(rng.uniform(-20, 20), rng.uniform(0, 90), 0), 12, 7)
    models["Dumpster"] = ("Metal", m, {})
    models["DumpsterWords"] = ("SmoothPlastic", Mesh().text("TRASH", FONT, 2.5, 0.08, (x - 3.3, 3.3, z), (196, 190, 166), rot(0, -90, 0), offset=0.02, smooth=1), {})
    solid(x - 3.1, x + 3.3, 0, 5.3, z - 5, z + 5)

    # The truck. Its front is at -Z and it stands on the ground at y = 0.
    t = Mesh()
    body = weathered((176, 120, 44), SOOT, RUST, 1.1, 940, 0.35)
    dark = weathered((40, 42, 44), SOOT, None, 0.8, 941, 0.6)
    t.box((8, 6.4, 6), (0, 5.2, -11), body, bevel=0.35, cell=1.6)
    t.box((8, 1.2, 26), (0, 1.9, -1), dark, bevel=0.1, cell=2.5)
    t.box((8.4, 8.4, 15), (0, 6.9, 1.5), body, bevel=0.5, cell=1.8)
    for zz in (-5, -1.5, 2, 5.5, 8.5):
        t.box((8.9, 8.6, 0.5), (0, 6.9, zz), body, bevel=0.08, cell=2)
    t.box((8.2, 0.5, 4.6), (0, 2.8, 11.2), dark, bevel=0.08, cell=1.5)  # the open tub at the back, where you are
    for dx in (-4, 4):
        t.box((0.4, 4.4, 4.6), (dx, 4.9, 11.2), body, bevel=0.06, cell=1.5)
    t.box((8.2, 2.6, 0.4), (0, 4.0, 13.4), body, bevel=0.06, cell=1.5)
    for zz in (-10.6, 2.5, 6.8):
        for dx in (-3.5, 3.5):
            t.lathe([(0.001, -0.55), (1.2, -0.55), (1.75, -0.4), (1.75, 0.4), (1.2, 0.55), (0.001, 0.55)], (dx, 1.75, zz), (26, 26, 28), 20, rot(0, 0, 90))
    t.box((7.2, 2.6, 0.2), (0, 6.6, -14.02), (22, 28, 34), bevel=0.05, cell=3)
    for dx in (-4.05, 4.05):
        t.box((0.15, 2.2, 3), (dx, 6.6, -11.4), (22, 28, 34), bevel=0.05, cell=3)
    for i in range(5):
        t.egg((-2 + i * 1.1, 4.0 + 0.3 * (i % 2), 11), (1.1, 0.9, 1.3), (30, 32, 34), seg=12, rings=7)
    models["Truck"] = ("Metal", t, {"moves": True})
    l = Mesh()
    for dx in (-2.9, 2.9):
        l.egg((dx, 3.4, -14.1), (0.6, 0.5, 0.2), (255, 232, 180), seg=12, rings=6)
    l.egg((0, 8.9, -11), (0.7, 0.55, 0.7), (255, 150, 40), seg=12, rings=8)
    models["TruckLights"] = ("Neon", l, {"moves": True})
    # the steel arms that reach over the wall. They turn around (0, 0, 0), which is on top of the wall.
    a = Mesh()
    for dz in (-4.2, 4.2):
        line = [(1.5, -6, dz), (1.5, 2.2, dz), (0.6, 4.6, dz), (-2.4, 5.4, dz), (-5, 4.2, dz), (-5.6, 1.4, dz), (-5.6, -3.5, dz)]
        for p, q in zip(line, line[1:]):
            a.rod(p, q, 0.42, body, 10)
            a.egg(q, (0.46, 0.46, 0.46), body, seg=10, rings=6)
        a.box((3.4, 0.35, 0.7), (-4.1, -3.5, dz), old_steel, bevel=0.06, cell=1)
    a.rod((-2.4, 5.4, -4.2), (-2.4, 5.4, 4.2), 0.3, old_steel, 10)
    models["TruckArms"] = ("Metal", a, {"moves": True})
    models["TruckBeacon"] = ("Neon", Mesh().egg((-2.4, 6.2, 0), (0.75, 0.6, 0.75), (255, 150, 40), seg=14, rings=8), {"moves": True})


def road():
    """A lonely road through the forest. Both endings use it. It is as long as the road you see twice, so it can move past you forever."""
    at = np.array([ROAD, 0, 0])
    m = Mesh()

    def paint(v, n):
        side = np.abs(v[:, 0] - ROAD)
        c = mix((66, 66, 70), (50, 50, 54), ramp(fbm(v, 0.3, 4, 950), 0.35, 0.7))
        c = np.where(((side < 0.35) & (v[:, 2] % 12 < 6))[:, None], (196, 180, 110), c)
        c = np.where((np.abs(side - 10) < 0.3)[:, None], (176, 172, 156), c)
        grass = mix(mix((66, 84, 48), (46, 64, 38), noise(v, 0.5, 951)), (96, 88, 58), 0.6 * ramp(fbm(v, 0.15, 4, 952), 0.5, 0.7))
        return mix(c, grass, ramp(side + 1.5 * (noise(v, 0.6, 953) - 0.5), 11, 12.5))

    v, f = grid(np.array([-70, -45, -30, -20, -14, -12, -10.6, -9.4, -5, -0.8, 0, 0.8, 5, 9.4, 10.6, 12, 14, 20, 30, 45, 70]) + ROAD, np.linspace(-120, 120, 121),
                lambda x, z: (x, max(0, abs(x - ROAD) - 13) * 0.09 + (0.5 * math.sin(z * math.pi / 30 + x) if abs(x - ROAD) > 18 else 0), z))
    m.add(v, f, paint)
    models["EndRoad"] = ("Ground", m, {"ending": True})
    t = Mesh()
    rng = np.random.default_rng(35)
    for i in range(54):
        side = -1 if i % 2 else 1
        x, z = side * rng.uniform(19, 62), -118 + 236 * (i + rng.random()) / 54
        tall = rng.uniform(18, 32)
        y = (abs(x) - 13) * 0.09 - 0.6
        p = at + [x, 0, z]
        t.rod(p + [0, y, 0], p + [0, y + tall * 0.4, 0], 0.7, (60, 46, 34), 6, 0.5, 9, False)
        shade = mix((36, 62, 42), (64, 86, 48), rng.random())
        for k in range(3):
            h = y + tall * (0.14 + 0.25 * k)
            t.lathe([(tall * (0.25 - 0.055 * k), h), (tall * 0.1, h + tall * 0.2), (0.01, h + tall * 0.36)], p, shade, 9)
    models["EndPines"] = ("Grass", t, {"ending": True})
    b = Mesh()  # the inside of the splash bus. You sit at z = 8 and look to -Z.
    seat = weathered((60, 92, 108), SOOT, None, 1.0, 960, 0.6)
    yellow = weathered((196, 156, 62), SOOT, RUST, 0.9, 961, 0.5)
    c = np.array([ROAD + 30, 40, 0])  # high above the road, out of the way
    b.box((8, 0.3, 26), c + [0, -0.15, 0], weathered((72, 70, 68), SOOT, None, 1, 962, 0.5), bevel=0, cell=2)
    b.box((8, 0.3, 26), c + [0, 7.6, 0], weathered((150, 146, 130), SOOT, None, 1, 963, 0.5), bevel=0, cell=2)
    for side in (-1, 1):
        b.box((0.3, 2.9, 26), c + [side * 4, 1.45, 0], yellow, bevel=0, cell=1.8)
        b.box((0.3, 1.1, 26), c + [side * 4, 7.0, 0], yellow, bevel=0, cell=1.8)
        for z in np.arange(-13, 13.1, 3.7):
            b.box((0.35, 3.7, 0.45), c + [side * 4, 4.7, z], yellow, bevel=0.04, cell=2)
        b.rod(c + [side * 1.3, 6.7, -11], c + [side * 1.3, 6.7, 12], 0.09, steel, 6)
        for z in (-6.5, -2.6, 1.3, 5.2):
            b.box((2.3, 0.6, 1.7), c + [side * 2.6, 1.5, z], seat, bevel=0.15, cell=0.9)
            b.box((2.3, 2.9, 0.5), c + [side * 2.6, 3.0, z + 1.0], seat, rot(-6), 0.15, 0.9)
    b.box((8, 2.9, 0.3), c + [0, 1.45, -13], yellow, bevel=0, cell=1.8)
    b.box((8, 1.0, 0.3), c + [0, 7.05, -13], yellow, bevel=0, cell=1.8)
    for x in (-3.9, 0, 3.9):
        b.box((0.3, 3.9, 0.3), c + [x, 4.7, -13], yellow, bevel=0.04, cell=2)
    b.box((6.6, 0.9, 1.5), c + [0, 2.9, -12.2], (34, 34, 38), bevel=0.15, cell=1.5)
    b.torus(c + [-2, 3.9, -10.9], 0.95, 0.11, (24, 24, 26), rot(62), 22, 7)
    b.rod(c + [-2, 3.9, -10.9], c + [-2, 3.1, -12], 0.14, (24, 24, 26), 8)
    b.box((2.4, 0.5, 1.9), c + [-2, 1.4, -8.9], seat, bevel=0.15, cell=0.9)
    models["EndBus"] = ("Metal", b, {"ending": True})


def lamps():
    m, tube = Mesh(), Mesh()
    m.box((3.6, 0.35, 0.8), (0, 0.3, 0), old_steel, bevel=0.06, cell=1)
    tube.rod((-1.55, 0, 0), (1.55, 0, 0), 0.17, (255, 255, 255), 8)
    models["CellarLamp"] = ("Metal", m, {"only_copies": True})
    models["CellarTube"] = ("Neon", tube, {"only_copies": True})
    for x, y, z, *_ in LIGHTS:
        for name in ("CellarLamp", "CellarTube"):
            places.append({"name": name, "at": [x, y + 0.6, z], "turn": 0})


def build():
    basement_solids()
    rooms()
    hut()
    pump_hall()
    store_room()
    his_rooms()
    garbage()
    road()
    lamps()


def layout():
    return {
        "x": [X0, X1], "z": [Z0, Z1], "floor": FLOOR, "door": DOOR, "stair": STAIR, "puddles": PUDDLES, "chair": CHAIR, "key": KEY, "exit": EXIT, "costumes": COSTUMES, "rail": RAIL,
        "dumpster": DUMPSTER, "patrol": [[x, FLOOR, z] for x, z in PATROL], "road": ROAD, "lights": [{"at": l[:3], "color": l[3], "range": l[4], "bright": l[5]} for l in LIGHTS],
    }
