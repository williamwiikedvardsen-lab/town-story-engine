"""The park: pool, slide, tower and props, plus the invisible walls and floors players bump into.

Everything is in Roblox studs. The deck is at Y = 0. Players come in from the west (-X) and look east.
"""
import math
import os

import numpy as np

from kit import Mesh, even, fbm, mix, noise, path_frames, ramp, rot, smooth_path

FONT = os.path.join(os.path.dirname(__file__), "../../../assets/fonts/Fredoka-var.ttf")

WEST, EAST, NORTH, SOUTH = -92, 84, -76, 62
POOL = (-46, 34, -26, 26)  # x0, x1, z0, z1
WATER = -8.0
FAR = -184  # how far north the wave pool goes
DOORS = ((3.4, 12.6), (-66.6, -57.4))  # the two doors in the south wall, from x to x. They lead to Penguin River (art/river.py).
DOOR_HIGH = 6.6  # too low for Soggy
END = 146  # how far south Penguin River goes
GATE = (-5, 9)  # the gate in the north wall, from x to x. It leads to the wave pool (art/wave.py).

RUST, DARK_RUST = (122, 62, 34), (62, 36, 26)
GRIME, MOSS, SOOT = (62, 60, 48), (56, 72, 40), (26, 26, 26)
TEAL, YELLOW, CORAL, CREAM = (70, 156, 158), (214, 172, 64), (196, 88, 74), (206, 200, 180)

solids = []  # invisible boxes players can stand on or bump into: center, size, turn
models = {}  # name -> (material, mesh, options)
places = []  # copies of a model: name, position, turn


def solid(x0, x1, y0, y1, z0, z1, turn=0):
    solids.append({"at": [(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2], "size": [x1 - x0, y1 - y0, z1 - z0], "turn": [0, turn, 0], "kind": "Wall"})


def ramp_solid(a, b, width, thick=1.0):
    """A sloped floor whose top runs from a to b (both only differ in X+Y or Z+Y)."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    length = np.linalg.norm(d)
    flat = np.hypot(d[0], d[2])
    pitch = math.degrees(math.atan2(d[1], flat))
    yaw = math.degrees(math.atan2(-d[0], -d[2]))  # the box's -Z points from a to b
    r = rot(0, yaw, 0) @ rot(pitch, 0, 0)
    at = (a + b) / 2 - r @ np.array([0, thick / 2, 0])
    solids.append({"at": at.tolist(), "size": [width, thick, length], "turn": [pitch, yaw, 0], "kind": "Wall"})


def weathered(base, dirt=GRIME, rust=None, strength=1.0, seed=0, scale=0.45):
    def paint(v, n):
        c = mix(base, np.asarray(base) * 0.72, ramp(fbm(v, scale, 4, seed), 0.4, 0.75))
        runs = fbm(v * [1.6, 0.14, 1.6], 1, 3, seed + 3)
        c = mix(c, dirt, strength * 0.75 * ramp(runs, 0.5, 0.76) * ramp(np.abs(n[:, 1]), 0.9, 0.3))
        c = mix(c, dirt, strength * 0.6 * ramp(fbm(v, scale * 2.3, 4, seed + 5), 0.52, 0.76))
        if rust is not None:
            c = mix(c, rust, ramp(fbm(v, scale * 1.7, 4, seed + 7), 0.5, 0.62))
        return c * (0.9 + 0.2 * noise(v, 5, seed + 9))[:, None]
    return paint


steel = weathered((126, 134, 138), SOOT, RUST, 0.8, 50, 0.5)
old_steel = weathered((96, 84, 78), SOOT, RUST, 1.0, 60, 0.6)


# ---------- the pool ----------
def pool_floor(x):
    return np.interp(x, [-46, -30, -4, 34], [-3, -3, -10, -10])


def grid(us, ws, fn):
    gu, gw = np.meshgrid(us, ws, indexing="ij")
    v = np.array([fn(u, w) for u, w in zip(gu.ravel(), gw.ravel())])
    r, c = gu.shape
    f = [(i * c + j, i * c + j + 1, (i + 1) * c + j + 1, (i + 1) * c + j) for i in range(r - 1) for j in range(c - 1)]
    return v, f


def pool():
    x0, x1, z0, z1 = POOL
    m = Mesh()

    def paint(v, n):
        c = np.broadcast_to(np.array([150, 190, 188.0]), v.shape)
        lanes = (np.abs(np.abs(v[:, 2]) - 9) < 0.8) & (n[:, 1] > 0.5)
        c = np.where(lanes[:, None], (38, 74, 108), c)
        c = mix(c, (112, 120, 96), 0.8 * ramp(fbm(v, 0.16, 5, 1), 0.38, 0.68))
        # everything that was under water for years is green and slimy
        slime = ramp(-7.0 + 2.4 * (fbm(v, 0.3, 3, 2) - 0.5) - v[:, 1], -0.5, 1.5)
        c = mix(c, (34, 52, 30), 0.85 * slime)
        runs = fbm(v * [0.9, 0.08, 0.9], 1, 3, 4) * (np.abs(n[:, 1]) < 0.5)
        c = mix(c, (54, 50, 36), 0.85 * ramp(runs, 0.42, 0.68))
        c = mix(c, (44, 38, 28), 0.8 * ramp(fbm(v, 0.5, 4, 6), 0.56, 0.72))
        return c

    xs, zs = np.linspace(x0, x1, 54), np.linspace(z0, z1, 36)
    v, f = grid(xs, zs, lambda x, z: (x, pool_floor(x), z))
    m.add(v, f, paint)
    t = np.linspace(0, 1, 8)
    for z, flip in ((z0, True), (z1, False)):
        v, f = grid(xs, t, lambda x, k: (x, pool_floor(x) * (1 - k) - 0.3 * k, z))
        m.add(v, [q[::-1] for q in f] if flip else f, paint)
    for x, flip in ((x0, False), (x1, True)):
        v, f = grid(zs, t, lambda z, k: (x, pool_floor(x) * (1 - k) - 0.3 * k, z))
        m.add(v, [q[::-1] for q in f] if flip else f, paint)
    models["Pool"] = ("CeramicTiles", m, {"turn": "auto"})

    # wide steps into the shallow end
    steps = Mesh()
    for i in range(3):
        steps.box((1.6, 0.9, 20), (x0 + 0.8 + i * 1.6, -1.05 - i * 0.9 + 0.0, 0), paint, bevel=0.12, cell=2)
        steps.box((1.6, 3.0, 20), (x0 + 0.8 + i * 1.6, -2.6 - i * 0.9, 0), paint, bevel=0, cell=2)
    models["PoolSteps"] = ("CeramicTiles", steps, {})
    ramp_solid((x0 - 0.8, 0.0, 0), (x0 + 5.0, -3.0, 0), 20)

    # the rounded edge, with a row of blue tiles under it
    edge = Mesh()
    loop = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
    lip = [(-0.35, -0.5), (-0.5, -0.1), (-0.35, 0.22), (0.1, 0.32), (1.5, 0.3), (1.9, 0.05)]
    for (ax, az), (bx, bz) in zip(loop, loop[1:] + loop[:1]):
        a, b = np.array([ax, 0, az], float), np.array([bx, 0, bz], float)
        d = (b - a) / np.linalg.norm(b - a)
        p = even(np.stack([a - d * 1.9, b + d * 1.9]), 2.0)
        edge.sweep(p, [(-s[0], s[1]) for s in lip], weathered(CREAM, GRIME, None, 1.0, 20, 0.3), False, flip=True)
    models["PoolEdge"] = ("Concrete", edge, {"two": True})

    solid(x0, x1, -12, -10, z0, z1)
    solid(x0, -30, -10, -3, z0, z1)
    ramp_solid((-30, -3, 0), (-4, -10, 0), z1 - z0, 2)
    for a, b, c, d in ((WEST, x0, NORTH, SOUTH), (x0, x1, NORTH, z0), (x0, x1, z1, SOUTH)):  # (under the east side is the staff basement, see art/under.py)
        solid(a, b, -12, 0, c, d)


def deck():
    x0, x1, z0, z1 = POOL
    m = Mesh()

    def paint(v, n):
        c = mix((122, 116, 106), (88, 84, 78), ramp(fbm(v, 0.12, 5, 30), 0.35, 0.7))
        c = mix(c, MOSS, 0.7 * ramp(fbm(v, 0.3, 4, 31), 0.56, 0.72))
        c = mix(c, (44, 42, 42), 0.75 * ramp(fbm(v, 0.07, 3, 33), 0.52, 0.66))  # damp patches
        return c * (0.85 + 0.3 * noise(v, 1.1, 34))[:, None]

    for a, b, c, d in ((WEST, x0 - 1.8, NORTH, SOUTH), (x1 + 1.8, EAST, NORTH, 14), (x1 + 1.8, 50, 14, 24), (73.5, EAST, 14, 24), (x1 + 1.8, EAST, 24, SOUTH), (x0 - 1.8, x1 + 1.8, NORTH, z0 - 1.8), (x0 - 1.8, x1 + 1.8, z1 + 1.8, SOUTH)):
        v, f = grid(np.linspace(a, b, max(2, int((b - a) / 2.2))), np.linspace(c, d, max(2, int((d - c) / 2.2))), lambda x, z: (x, 0, z))
        m.add(v, f, paint)
    models["Deck"] = ("Concrete", m, {})


def walls():
    """The wall around the park, with an old mural of waves."""
    m = Mesh()

    def paint(v, n):
        along = np.where(np.abs(n[:, 0]) > 0.5, v[:, 2], v[:, 0])
        wave = 4.6 + 1.5 * np.sin(along * 0.22) + 0.6 * np.sin(along * 0.61 + 1)
        low = 2.3 + 1.1 * np.sin(along * 0.3 + 2)
        c = np.where((v[:, 1] > wave)[:, None], (158, 148, 122), (46, 104, 128))
        c = np.where((v[:, 1] < low)[:, None], (36, 70, 98), c)
        c = np.where((np.abs(v[:, 1] - wave) < 0.45)[:, None], (190, 196, 184), c)
        peel = ramp(fbm(v, 0.35, 5, 40), 0.5, 0.58)
        c = mix(c, (112, 104, 94), 0.9 * peel)
        runs = fbm(v * [0.7, 0.07, 0.7], 1, 4, 41)
        c = mix(c, (38, 36, 30), 0.85 * ramp(runs, 0.45, 0.72))
        return mix(c, MOSS, 0.7 * ramp(1.8 - v[:, 1] + fbm(v, 0.5, 3, 42), 0.6, 2))

    h = np.linspace(0, 13, 11)
    zs = np.linspace(NORTH, SOUTH, 102)
    (e0, e1), (w0, w1) = DOORS
    for a, b, low in ((WEST, w0, 0), (w1, e0, 0), (e1, EAST, 0), (w0, w1, DOOR_HIGH), (e0, e1, DOOR_HIGH)):  # and the south wall has two doors
        v, f = grid(np.linspace(a, b, max(3, int((b - a) / 1.4))), np.linspace(low, 13, 11 if low == 0 else 6), lambda x, y: (x, y, SOUTH - 0.75))
        m.add(v, f, paint)
    for a, b, low in ((WEST, GATE[0], 0), (GATE[1], EAST, 0), (GATE[0], GATE[1], 11.5)):  # the north wall has a gate in it
        v, f = grid(np.linspace(a, b, max(3, int((b - a) / 1.4))), np.linspace(low, 13, 11 if low == 0 else 3), lambda x, y: (x, y, NORTH + 0.75))
        m.add(v, [q[::-1] for q in f], paint)
    for x, inward in ((WEST + 0.75, 1), (EAST - 0.75, -1)):
        v, f = grid(zs, h, lambda w, y: (x, y, w))
        m.add(v, f if inward > 0 else [q[::-1] for q in f], paint)
    for size, at in (((2.2, 0.8, SOUTH - NORTH + 2), (EAST, 13.2, (NORTH + SOUTH) / 2)), ((2.2, 0.8, SOUTH - NORTH + 2), (WEST, 13.2, (NORTH + SOUTH) / 2)),
                     ((EAST - WEST + 2, 0.8, 2.2), ((WEST + EAST) / 2, 13.2, NORTH)), ((EAST - WEST + 2, 0.8, 2.2), ((WEST + EAST) / 2, 13.2, SOUTH))):
        m.box(size, at, weathered(CREAM, GRIME, None, 1.2, 45), bevel=0.15, cell=3)
    models["Walls"] = ("Plaster", m, {})
    h = 40
    solid(EAST - 0.75, EAST + 3, 0, h, NORTH, SOUTH)
    solid(WEST - 3, WEST + 0.75, 0, h, NORTH, SOUTH)
    solid(WEST, GATE[0], 0, h, NORTH - 0.75, NORTH + 0.75)
    solid(GATE[1], EAST, 0, h, NORTH - 0.75, NORTH + 0.75)
    solid(GATE[0], GATE[1], 11.5, h, NORTH - 0.75, NORTH + 0.75)
    for a, b, low in ((WEST, w0, 0), (w1, e0, 0), (e1, EAST, 0), (w0, w1, DOOR_HIGH), (e0, e1, DOOR_HIGH)):
        solid(a, b, low, h, SOUTH - 0.75, SOUTH + 1)


# ---------- the big slide ----------
TOP = 44.0
CENTER, RADIUS = np.array([38.0, -12.0]), 22.0


def slide_path():
    pts = [(60, TOP + 2.6, -22), (60, TOP + 2.2, -17)]
    turns = 450
    for a in range(0, turns + 1, 15):
        r = math.radians(a)
        pts.append((CENTER[0] + RADIUS * math.cos(r), TOP + 1.2 - (TOP - 5.8) * a / turns, CENTER[1] + RADIUS * math.sin(r)))
    pts += [(28, 3.1, 10), (18, -1.0, 10), (11, -3.2, 10)]
    return smooth_path(pts, 2.0)


PATH = slide_path()
TUBE = 4.6


def open_part(i, n):
    """Some pieces of the tube have lost their roof, so the moon shines in."""
    k = i // 7
    return k in (4, 9, 13) or i > n - 5


def tube():
    n = len(PATH)
    frames = path_frames(PATH)
    outer, flange = Mesh(), Mesh()
    colors = [TEAL, TEAL, YELLOW, TEAL, TEAL, CORAL]
    sides = 20
    for k in range(0, n - 1, 7):
        last = min(k + 7, n - 1)
        pts = PATH[k:last + 1]
        broken = open_part(k, n)
        arc = np.radians(np.linspace(168, 372, 14)) if broken else np.radians(np.linspace(-90, 270, sides + 1))
        base = colors[(k // 7) % len(colors)]
        paint_out = weathered(base, (44, 48, 40), None, 1.0, 70 + k, 0.3)

        def paint_in(v, nn, base=base, k=k):
            c = mix(np.asarray(base) * 0.9, (40, 46, 36), 0.85 * ramp(fbm(v, 0.4, 4, 90 + k), 0.38, 0.66))
            return c

        for radius, flip, paint in ((TUBE, True, paint_out), (TUBE - 0.22, False, paint_in)):
            section = [(math.cos(a) * radius, math.sin(a) * radius) for a in arc]
            sub_frames = frames[k:last + 1]
            v = np.concatenate([p + np.array([s[0] * f[0] + s[1] * f[1] for s in section]) for p, f in zip(pts, sub_frames)])
            c = len(section)
            faces = []
            for i in range(len(pts) - 1):
                for j in range(c - 1):
                    q = (i * c + j, i * c + j + 1, (i + 1) * c + j + 1, (i + 1) * c + j)
                    faces.append(q[::-1] if flip else q)
            outer.add(v, faces, paint)
        # the ring of bolts where two pieces meet
        right, up, d = frames[k]
        basis = np.stack([right, d, up], 1)
        flange.torus(PATH[k], TUBE + 0.12, 0.3, weathered((188, 186, 172), SOOT, RUST, 1.0, 80 + k, 0.8), basis, 26, 6)
    right, up, d = frames[-1]
    flange.torus(PATH[-1], TUBE, 0.42, weathered(CORAL, GRIME, None, 1, 88), np.stack([right, d, up], 1), 28, 8, 360)
    models["SlideTube"] = ("SmoothPlastic", outer, {})
    models["SlideRings"] = ("Metal", flange, {})

    for i in range(n - 15, n - 4):
        d = frames[i][2]
        flat = math.hypot(d[0], d[2])
        solids.append({"at": PATH[i].tolist(), "size": [TUBE * 1.9, TUBE * 1.9, 2.4], "kind": "Tube",
                       "turn": [math.degrees(math.atan2(d[1], flat)), math.degrees(math.atan2(-d[0], -d[2])), 0]})

    legs = Mesh()
    for i in range(6, n - 6, 9):
        x, y, z = PATH[i]
        if y - TUBE < 4 or (POOL[0] < x < POOL[1] and POOL[2] < z < POOL[3] and i % 2):
            continue
        floor = pool_floor(x) if POOL[0] < x < POOL[1] and POOL[2] < z < POOL[3] else 0
        # skip a leg that would go through a lower part of the slide
        below = [p for p in PATH if p[1] < y - 12 and np.hypot(p[0] - x, p[2] - z) < TUBE + 1]
        if below:
            continue
        legs.rod((x, floor, z), (x, y - TUBE, z), 0.55, steel, 12, step=2.5)
        legs.lathe([(1.3, 0), (1.3, 0.35), (0.7, 0.6)], (x, floor, z), steel, 12)
        solid(x - 0.6, x + 0.6, floor, y - TUBE, z - 0.6, z + 0.6)
    # the middle pole that holds the spiral
    x, z = CENTER
    legs.rod((x, 0, z), (x, TOP - 2, z), 1.1, steel, 16, step=2.5)
    for i in range(10, n - 20, 13):
        p = PATH[i]
        legs.rod((x, p[1] - 3, z), p - np.array([(p[0] - x) * 0.19, 1.5, (p[2] - z) * 0.19]), 0.32, steel, 8)
    solid(x - 1.1, x + 1.1, 0, TOP, z - 1.1, z + 1.1)
    models["SlideLegs"] = ("Metal", legs, {})


# ---------- the tower ----------
def tower():
    frame, floors, rails = Mesh(), Mesh(), Mesh()
    xa, xb, z_top, z_low = 50, 64, -72, -44
    for x in (xa, 57, xb):
        for z in (z_top, z_top + 6, z_low - 6, z_low):
            frame.box((0.7, TOP + (0 if z < z_low else 0), 0.7), (x, TOP / 2, z), old_steel, bevel=0.05, cell=2.5)
    for y in (11, 22, 33, 44):
        for z in (z_top, z_low):
            frame.box((xb - xa, 0.6, 0.6), (57, y - 0.5, z), old_steel, bevel=0.05)
        for x in (xa, xb):
            frame.box((0.5, 0.5, z_low - z_top), (x, y - 0.5, (z_top + z_low) / 2), old_steel, bevel=0.05)
            frame.rod((x, y - 11, z_top), (x, y - 0.5, z_low), 0.16, old_steel, 6)
            frame.rod((x, y - 11, z_low), (x, y - 0.5, z_top), 0.16, old_steel, 6)

    boards = weathered((112, 94, 72), SOOT, MOSS, 0.9, 62, 0.5)

    def landing(x0, x1, y, z0, z1):
        k = max(1, int((z1 - z0) / 1.0))
        for i in range(k):
            floors.box((x1 - x0, 0.3, (z1 - z0) / k - 0.08), ((x0 + x1) / 2, y - 0.15, z0 + (i + 0.5) * (z1 - z0) / k), boards, bevel=0, cell=3)
        solid(x0, x1, y - 1, y, z0, z1)

    def rail(points):
        points = [np.array(p, float) for p in points]
        for a, b in zip(points, points[1:]):
            for h in (1.7, 3.4):
                rails.rod(a + [0, h, 0], b + [0, h, 0], 0.13, steel, 6)
            k = max(1, int(np.linalg.norm(b - a) / 3.5))
            for i in range(k + 1):
                p = a + (b - a) * i / k
                rails.rod(p, p + [0, 3.4, 0], 0.11, steel, 6)
            d, flat = b - a, np.hypot(*(b - a)[[0, 2]])
            mid = (a + b) / 2 + [0, 1.9, 0]
            solids.append({"at": mid.tolist(), "size": [0.3, 3.8 + abs(d[1]) * 0.0, float(np.linalg.norm(d))],
                           "turn": [math.degrees(math.atan2(d[1], flat)), math.degrees(math.atan2(-d[0], -d[2])), 0], "kind": "Rail"})

    for i in range(4):
        y = i * 11
        up = i % 2 == 0
        x0, x1 = (xa + 0.4, 56.6) if up else (57.4, xb - 0.4)
        z_from, z_to = (z_low - 6, z_top + 6) if up else (z_top + 6, z_low - 6)
        mid = (x0 + x1) / 2
        for s in range(14):
            t = (s + 0.5) / 14
            floors.box((x1 - x0, 0.25, 1.25), (mid, y + 11 * (s + 1) / 14 - 0.12, z_from + (z_to - z_from) * t), boards, bevel=0, cell=3)
        for x in (x0, x1):
            floors.box((0.25, 0.7, math.hypot(16, 11)), (x, y + 5.2, (z_from + z_to) / 2), old_steel, rot(math.degrees(math.atan2(11, 16)) * (1 if up else -1)), 0.03)
        ramp_solid((mid, y + 0.1, z_from), (mid, y + 11, z_to), x1 - x0, 0.6)
        rail([(x0, y, z_from), (x0, y + 11, z_to)])
        rail([(x1, y, z_from), (x1, y + 11, z_to)])
        if i < 3:
            z0, z1 = (z_top, z_top + 6) if up else (z_low - 6, z_low)
            landing(xa, xb, y + 11, z0, z1)
            far = z0 if up else z1
            rail([(xa, y + 11, z1 if up else z0), (xa, y + 11, far), (xb, y + 11, far), (xb, y + 11, z1 if up else z0)])
    # the long walk to the slide
    landing(xa, xb, TOP, z_low - 6, -20)
    rail([(xa, TOP, z_low - 6), (xa, TOP, -20), (55.2, TOP, -20)])
    rail([(64.8, TOP, -20), (xb, TOP, -20), (xb, TOP, z_low - 6)])
    rail([(xa, TOP, z_low - 6), (57.2, TOP, z_low - 6)])
    for x in (xa, xb):
        frame.box((0.8, TOP - 1, 0.8), (x, (TOP - 1) / 2, -21), old_steel, bevel=0.05, cell=2.5)
        solid(x - 0.5, x + 0.5, 0, TOP - 1, -21.5, -20.5)
    # roof over the slide entrance
    stripes = lambda v, n: mix(np.where((np.floor(np.degrees(np.arctan2(v[:, 2] + 24, v[:, 0] - 57)) / 30) % 2 == 0)[:, None], CORAL, CREAM), SOOT, 0.7 * ramp(fbm(v, 0.5, 4, 66), 0.42, 0.7))
    roof = Mesh()
    roof.lathe([(9.6, TOP + 10.2), (9.4, TOP + 11.2), (6.0, TOP + 13.2), (2.4, TOP + 15.4), (0.2, TOP + 17)], (57, 0, -24), stripes, 24)
    models["TowerRoof"] = ("Fabric", roof, {"two": True})
    for x in (xa + 0.3, xb - 0.3):
        for z in (-31, -20.3):
            frame.rod((x, TOP, z), (x, TOP + 11, z), 0.22, steel, 8)
    models["TowerFrame"] = ("CorrodedMetal", frame, {})
    models["TowerFloors"] = ("WoodPlanks", floors, {})
    models["TowerRails"] = ("Metal", rails, {})


# ---------- signs ----------
def signs():
    posts = Mesh()
    mid = 31.0
    for z in (mid - 22, mid + 22):
        posts.box((1, 38, 1), (80, 19, z), old_steel, bevel=0.06, cell=3)
        posts.rod((80, 36, z), (74, 0, z), 0.3, old_steel, 8)
        solid(73.5, 80.5, 0, 12, z - 0.6, z + 0.6)
    for y in (20, 27, 36):
        posts.box((0.6, 0.6, 46), (80, y, mid), old_steel, bevel=0.05, cell=3)
    models["SignFrame"] = ("CorrodedMetal", posts, {})
    face = rot(0, -90, 0)  # letters face west, toward the players
    a = Mesh().text("SOGGY'S", FONT, 13.5, 0.5, (78.6, 31, mid), (90, 255, 232), face)
    b = Mesh().text("SPLASH PARK", FONT, 6.6, 0.4, (78.6, 22.4, mid), (255, 92, 130), face)
    models["SignTop"] = ("Neon", a, {"glow": True})
    models["SignBottom"] = ("Neon", b, {"glow": True})
    gate = Mesh()
    for z in (-9, 9):
        gate.box((1.6, 15, 1.6), (WEST + 9, 7.5, z), weathered(CORAL, SOOT, None, 1, 101), bevel=0.15, cell=1.5)
        solid(WEST + 8.2, WEST + 9.8, 0, 15, z - 0.8, z + 0.8)
    gate.box((1.2, 4.6, 21), (WEST + 9, 16, 0), weathered(TEAL, SOOT, None, 1, 102), bevel=0.2, cell=1)
    models["Gate"] = ("WoodPlanks", gate, {})
    doors = Mesh()
    for side in (-1, 1):
        doors.box((0.5, 11, 6.9), (WEST + 1.2, 5.6, side * 3.55), weathered((84, 96, 100), SOOT, RUST, 1.2, 103, 0.5), bevel=0.08, cell=0.9)
        for y in (2.2, 5.6, 9):
            doors.box((0.3, 0.6, 6.5), (WEST + 1.55, y, side * 3.55), old_steel, bevel=0.05, cell=1.2)
        doors.rod((WEST + 2.1, 4.4, side * 0.9), (WEST + 2.1, 7.2, side * 0.9), 0.16, steel, 8)
        doors.box((1.4, 12.4, 0.9), (WEST + 1.2, 6.2, side * 7.4), old_steel, bevel=0.1, cell=1.2)
    doors.box((1.4, 1.0, 15.7), (WEST + 1.2, 12.0, 0), old_steel, bevel=0.1, cell=1.2)
    for i in range(17):  # a heavy chain wrapped around both handles
        t = i / 16
        for sag, lift in ((0.7, 6.4), (-0.3, 5.0)):
            doors.torus((WEST + 2.35, lift - sag * math.sin(t * math.pi), -1.5 + 3 * t), 0.11, 0.04, steel, rot(0, 0, 90 * (i % 2)) @ np.diag([1, 1, 1.5]), 10, 5)
    doors.box((0.5, 1.0, 0.8), (WEST + 2.55, 5.5, 0), weathered((170, 140, 70), SOOT, RUST, 1, 104), bevel=0.1, cell=0.5)
    models["GateDoors"] = ("Metal", doors, {})
    words = Mesh().text("NO RUNNING", FONT, 3.2, 0.25, (WEST + 9.75, 16, 0), (214, 204, 176), rot(0, 90, 0))
    models["GateWords"] = ("SmoothPlastic", words, {})


# ---------- props ----------
def props():
    # the podium Soggy stands on, in the middle of the pool
    px, pz = -16.0, 0.0
    floor = float(pool_floor(px))
    m = Mesh()
    m.lathe([(4.6, floor - 0.5), (4.6, floor + 0.9), (4.2, floor + 1.2), (3.4, floor + 1.4), (3.2, -3.2), (3.7, -2.9), (3.8, -2.2), (3.5, -2.0), (0.01, -2.0)], (px, 0, pz),
            weathered((150, 142, 124), (44, 52, 36), None, 1.2, 110, 0.5), 28)
    models["Podium"] = ("Concrete", m, {})
    solid(px - 3, px + 3, floor - 1, -2, pz - 3, pz + 3)

    def copies(name, spots):
        for x, y, z, turn in spots:
            places.append({"name": name, "at": [x, y, z], "turn": turn})

    # changing cabins you can hide in
    m, d = Mesh(), Mesh()

    def slats(base, seed):
        w = weathered(base, SOOT, None, 1.1, seed, 0.7)
        return lambda v, n: np.where((np.floor(v[:, 0] / 0.9 + 100) % 2 == 0)[:, None], w(v, n), mix(w(v, n), (200, 190, 165), 0.45))

    blue = slats((58, 104, 132), 120)
    for x in (-2.9, 2.9):
        m.box((0.3, 9.4, 5.6), (x, 4.9, 0), blue, bevel=0.05, cell=0.9)
    m.box((5.6, 9.4, 0.3), (0, 4.9, 2.7), blue, bevel=0.05, cell=0.9)
    m.box((6.6, 0.35, 6.6), (0, 9.8, 0), weathered(CORAL, SOOT, None, 1, 121), rot(7), 0.08, 1)
    m.box((6.0, 0.3, 5.6), (0, 0.15, 0), weathered((96, 84, 70), SOOT, None, 1, 122), bevel=0.05, cell=1)
    for i in range(13):
        if i == 7:
            continue  # a broken slat, just right for peeking out
        d.box((5.3, 0.5, 0.14), (0, 0.9 + i * 0.66, -2.7), slats((58, 104, 132), 123), rot(28), 0, 0.9)
    for x in (-2.55, 2.55):
        d.box((0.4, 9.0, 0.26), (x, 4.8, -2.7), blue, bevel=0.04, cell=0.9)
    d.egg((2.1, 4.6, -3.0), (0.16, 0.16, 0.16), (196, 170, 90), seg=10, rings=6)
    models["Cabin"] = ("Wood", m, {"only_copies": True})
    models["CabinDoor"] = ("Wood", d, {"only_copies": True})

    # plastic palm trees
    trunk, leaves = Mesh(), Mesh()
    p = smooth_path([(0, 0, 0), (0.5, 6, 0), (1.5, 12, 0.3), (3.2, 17.5, 0.6)], 1.0)
    for i in range(len(p) - 1):
        trunk.rod(p[i], p[i + 1] + (p[i + 1] - p[i]) * 0.25, 0.78 - 0.018 * i, weathered((116, 92, 66), SOOT, None, 1, 130, 0.9), 12, 0.62 - 0.018 * i, 1, False)
    top = p[-1]
    rng = np.random.default_rng(5)
    for i in range(11):
        a = i / 11 * 2 * math.pi + rng.uniform(-0.15, 0.15)
        reach, drop = rng.uniform(7, 9), rng.uniform(3.5, 8)
        spine = np.array([top + [math.cos(a) * reach * t, 2.2 * math.sin(t * 2.2) - drop * t * t, math.sin(a) * reach * t] for t in np.linspace(0, 1, 12)])
        fr = path_frames(spine)
        for side in (-1, 1):
            v, f = [], []
            for k, (q, (r, u, _)) in enumerate(zip(spine, fr)):
                t = k / 11
                w = 1.5 * math.sin(math.pi * min(1, t * 0.92 + 0.08)) * (0.72 if k % 2 else 1.0)
                v += [q, q + r * side * w - u * w * 0.55]
            for k in range(11):
                q = (2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2)
                f.append(q if side > 0 else q[::-1])
            leaves.add(v, f, weathered((70, 104, 58), (70, 60, 36), None, 1.3, 131 + i, 0.5))
    models["PalmTrunk"] = ("Wood", trunk, {"only_copies": True})
    models["PalmLeaves"] = ("Fabric", leaves, {"only_copies": True, "two": True})
    for x, z, turn in ((-62, -50, 20), (-30, -40, 200), (8, -44, 120), (-58, 44, 250), (4, 40, 60), (48, 42, 300), (72, 30, 160)):
        copies("PalmTrunk", [(x, 0, z, turn)])
        copies("PalmLeaves", [(x, 0, z, turn)])
        solid(x - 0.8, x + 0.8, 0, 14, z - 0.8, z + 0.8)

    # loungers
    m = Mesh()
    frame_paint = weathered((204, 200, 188), SOOT, RUST, 1, 140, 0.9)
    for x in (-1.3, 1.3):
        m.rod((x, 1.3, -3.2), (x, 1.3, 1.2), 0.13, frame_paint, 8)
        m.rod((x, 1.3, 1.2), (x, 3.5, 3.4), 0.13, frame_paint, 8)
        for z in (-2.8, 1.0):
            m.rod((x, 0, z), (x, 1.3, z), 0.12, frame_paint, 8)
    cloth = weathered((92, 146, 150), SOOT, None, 1.2, 141, 0.8)
    for i in range(7):
        m.box((2.5, 0.08, 0.5), (0, 1.38, -2.9 + i * 0.62), cloth, rot(0, 0, (-3, 2, 0, 4, -2, 0, 1)[i]), 0.02, 1)
    for i in range(5):
        m.box((2.5, 0.08, 0.5), (0, 1.75 + i * 0.44, 1.6 + i * 0.44), cloth, rot(-45), 0.02, 1)
    models["Lounger"] = ("SmoothPlastic", m, {"only_copies": True})
    for x, z, turn in ((-36, -33, 8), (-22, -33, -6), (-14, -34, 75), (-34, 33, 172), (-26, 34, 190), (-10, 33, 181), (14, 34, 150), (-56, -8, 96), (-57, 12, 60)):
        copies("Lounger", [(x, 0, z, turn)])
        solid(x - 1.5, x + 1.5, 0, 2.3, z - 3.2, z + 3.2, turn)


    # lifeguard chair
    m = Mesh()
    white = weathered((204, 196, 178), SOOT, RUST, 1, 150, 0.7)
    for x in (-1.6, 1.6):
        for z, lean in ((-1.4, -0.9), (1.4, 0.9)):
            m.rod((x * 1.2, 0, z + lean), (x, 8, z), 0.22, white, 8)
        m.rod((x, 8, 1.4), (x, 11.4, 1.7), 0.18, white, 8)
    for i in range(6):
        m.box((3.4, 0.25, 0.4), (0, 1.2 + i * 1.15, -2.15 + i * 0.13), white, bevel=0.04, cell=1)
    m.box((3.8, 0.3, 3.4), (0, 8, 0), weathered(CORAL, SOOT, None, 1, 151), bevel=0.06, cell=1)
    for i in range(3):
        m.box((3.6, 0.7, 0.2), (0, 9.2 + i * 0.95, 1.55), weathered(CORAL, SOOT, None, 1, 152), bevel=0.05, cell=1)
    m.torus((0, 5.2, -2.1), 1.1, 0.32, lambda v, n: mix(np.where((np.degrees(np.arctan2(v[:, 1] - 5.2, v[:, 0])) % 90 < 45)[:, None], (188, 50, 44), (216, 208, 190)), SOOT, 0.5 * ramp(fbm(v, 2, 3, 153), 0.4, 0.7)), rot(90), 28, 10)
    models["GuardChair"] = ("Wood", m, {"only_copies": True})
    copies("GuardChair", [(-10, 0, -30.5, 180), (22, 0, 31, 0)])
    for x, z in ((-10, -30.5), (22, 31)):
        solid(x - 2, x + 2, 0, 9, z - 2, z + 2)

    # snack hut
    m, aw = Mesh(), Mesh()
    wood = weathered((150, 126, 92), SOOT, MOSS, 1, 160, 0.5)
    m.box((18, 4, 0.6), (0, 2, -5), wood, bevel=0.06, cell=1.3)
    m.box((19, 0.5, 2.2), (0, 4.2, -5.3), weathered(CREAM, SOOT, None, 1.1, 161), bevel=0.08, cell=1.3)
    m.box((18, 11, 0.6), (0, 5.5, 5), wood, bevel=0.06, cell=1.3)
    for x in (-9, 9):
        m.box((0.6, 11, 10), (x, 5.5, 0), wood, bevel=0.06, cell=1.3)
    m.box((20, 0.6, 12), (0, 11.3, 0), wood, bevel=0.1, cell=1.5)
    for i in range(20):
        t = (i + 0.5) / 20
        aw.box((1, 0.14, 4.6), (-10 + 20 * t, 9.3, -7.0), weathered(CORAL if i % 2 else CREAM, SOOT, None, 1.1, 162 + i, 0.6), rot(-24), 0, 0.9)
    models["SnackHut"] = ("WoodPlanks", m, {})
    models["SnackAwning"] = ("Fabric", aw, {})
    words = Mesh().text("SNACKS", FONT, 3.4, 0.4, (0, 12.9, -5.4), (230, 190, 80), rot(0, 180, 0))
    models["SnackWords"] = ("SmoothPlastic", words, {})
    hut = (-66, -62)
    for name in ("SnackHut", "SnackAwning", "SnackWords"):
        models[name][1].v = [v @ rot(0, 180, 0).T + [hut[0], 0, hut[1]] for v in models[name][1].v]
    solid(hut[0] - 9, hut[0] + 9, 0, 4.5, hut[1] + 4.7, hut[1] + 6.2)
    solid(hut[0] - 9, hut[0] + 9, 0, 11, hut[1] - 5.3, hut[1] - 4.7)
    solid(hut[0] - 9.3, hut[0] - 8.7, 0, 11, hut[1] - 5, hut[1] + 5)
    solid(hut[0] + 8.7, hut[0] + 9.3, 0, 11, hut[1] - 5, hut[1] + 1)
    solid(hut[0] - 10, hut[0] + 10, 11, 11.6, hut[1] - 6, hut[1] + 6)

    # lamp posts
    m, bulb = Mesh(), Mesh()
    m.lathe([(1.0, 0), (1.0, 0.5), (0.45, 1.0), (0.3, 1.4)], (0, 0, 0), old_steel, 12)
    m.rod((0, 1.2, 0), (0, 15, 0), 0.26, old_steel, 10)
    m.rod((0, 14.8, 0), (0, 15.8, -2.6), 0.18, old_steel, 8)
    m.lathe([(1.2, -0.1), (1.25, 0), (0.5, 0.6), (0.2, 0.9), (0.01, 0.92)], (0, 15.3, -3.2), old_steel, 16)
    bulb.egg((0, 15.25, -3.2), (0.7, 0.42, 0.7), (255, 226, 170), seg=14, rings=8)
    models["Lamp"] = ("CorrodedMetal", m, {"only_copies": True})
    models["LampBulb"] = ("Neon", bulb, {"only_copies": True})
    for x, z, turn in LAMPS:
        copies("Lamp", [(x, 0, z, turn)])
        copies("LampBulb", [(x, 0, z, turn)])
        solid(x - 0.5, x + 0.5, 0, 15, z - 0.5, z + 0.5)

    # the flashlight players carry (it points at -Z)
    m, lens = Mesh(), Mesh()
    body = weathered((196, 60, 40), SOOT, None, 0.8, 180, 4)
    m.lathe([(0.25, -0.86), (0.27, -0.92), (0.31, -0.9), (0.3, -0.6), (0.2, -0.3), (0.17, -0.25), (0.17, 0.9), (0.15, 0.95), (0.01, 0.95)], (0, 0, 0), body, 14, rot(90))
    for i in range(6):
        m.torus((0, 0, 0.1 + i * 0.12), 0.17, 0.025, (30, 30, 32), rot(90), 14, 5)
    m.box((0.1, 0.07, 0.22), (0, 0.19, -0.12), (30, 30, 32), bevel=0.02, cell=1)
    lens.lathe([(0.25, -0.03), (0.01, 0.03)], (0, 0, -0.86), (255, 244, 214), 14, rot(-90))
    models["Torch"] = ("SmoothPlastic", m, {"held": True})
    models["TorchLens"] = ("Neon", lens, {"held": True})

    # old swim rings and junk in the pool
    for i, (x, z, c, tilt) in enumerate(((-34, 12, (214, 120, 150), 4), (-8, -17, (120, 190, 110), 24), (20, 17, YELLOW, 0), (2, 20, CORAL, 0), (-38, -16, TEAL, 10))):
        m = Mesh()
        y = max(float(pool_floor(x)) + 0.55, WATER + 0.25)
        m.torus((x, y, z), 1.75, 0.55, weathered(c, GRIME, None, 1.2, 170 + i, 0.8), rot(tilt, i * 40, 0), 30, 10)
        models["Float%d" % (i + 1)] = ("SmoothPlastic", m, {})
    junk = Mesh()
    for i in range(70):
        x, z = rng.uniform(-44, 32), rng.uniform(-25, 25)
        y = max(float(pool_floor(x)), WATER) + 0.04
        junk.add([(-0.5, 0, 0), (0, 0.05, -0.22), (0.5, 0, 0), (0, 0.05, 0.22)], [(0, 3, 2, 1)], mix((110, 76, 36), (70, 50, 26), rng.random()), rot(rng.uniform(-8, 8), rng.uniform(0, 360), 0) * rng.uniform(0.7, 1.5), (x, y, z))
    models["Leaves"] = ("Fabric", junk, {"two": True})


LAMPS = [(-64, -24, 270), (-64, 24, 270), (-4, -33, 180), (-4, 33, 0), (42, 34, 20), (70, -36, 90),
         (-18, -86, 0), (-51, -124, 270), (54, -140, 90), (28, -88, 0)]  # the last four are by the wave pool
CABINS = [(-44, 54.5, 0), (-34, 54.5, 0), (-24, 54.5, 0), (36, 54.5, 0), (46, 54.5, 0), (-28, -69, 180), (-18, -69, 180), (30, -69, 180),
          (-58, -138, -90), (-58, -147, -90), (62, -108, 90), (62, -164, 90),  # these four are by the wave pool
          (-31, 105.5, 180)]  # and this one is in the ice hall


def build():
    import river
    import under
    import wave
    pool()
    deck()
    walls()
    tube()
    tower()
    signs()
    props()
    wave.build()
    river.build()
    under.build()
    for x, z, turn in CABINS:
        places.append({"name": "Cabin", "at": [x, 0, z], "turn": turn})
        places.append({"name": "CabinDoor", "at": [x, 0, z], "turn": turn})
        solid(x - 3.1, x + 3.1, 0, 10, z - 2.9, z + 2.9)
    return models, places, solids


# ---------- where Soggy can walk ----------
CELL = 2


def columns(xs, zs, grow):
    """For every spot and every solid: the lowest and highest Y that the solid (grown sideways) covers there."""
    low, high = [], []
    for s in solids:
        r = rot(0, s["turn"][1], 0) @ rot(s["turn"][0], 0, 0)
        p = np.stack([xs, np.zeros_like(xs), zs], 1) - np.array(s["at"])
        o, d = p @ r, np.array([0, 1, 0]) @ r
        half = np.array(s["size"]) / 2 + np.array([grow, 0, grow])
        a, b = np.full(len(xs), -np.inf), np.full(len(xs), np.inf)
        for k in range(3):
            if abs(d[k]) < 1e-9:
                out = np.abs(o[:, k]) > half[k]
                a[out], b[out] = np.inf, -np.inf
            else:
                t1, t2 = (-half[k] - o[:, k]) / d[k], (half[k] - o[:, k]) / d[k]
                a, b = np.maximum(a, np.minimum(t1, t2)), np.minimum(b, np.maximum(t1, t2))
        low.append(a)
        high.append(b)
    return np.array(low), np.array(high)


def walkable(start, width=1.5, tall=7.5, step=1.9):
    """Every spot on a 2-stud grid where Soggy fits, as long as he can get there from the start."""
    gx, gz = np.meshgrid(np.arange(WEST + 2, EAST, CELL, float), np.arange(FAR + 2, END, CELL, float), indexing="ij")
    xs, zs = gx.ravel(), gz.ravel()
    low, high = columns(xs, zs, 0)
    wide_low, wide_high = columns(xs, zs, width)
    spots = {}
    for i in range(len(xs)):
        for k in range(len(solids)):
            if high[k, i] <= low[k, i] or solids[k]["kind"] != "Wall" or high[k, i] > TOP + 1:
                continue
            y = high[k, i]
            if zs[i] < NORTH and y < -6.2:
                continue  # too deep for him in the wave pool
            room = 5.9 if zs[i] > SOUTH - 4 else tall  # only penguins go into the tunnel
            hit = (wide_high[:, i] > wide_low[:, i]) & (wide_low[:, i] < y + room) & (wide_high[:, i] > y + step)
            if not hit.any():
                spots.setdefault((int(xs[i]), int(zs[i])), []).append(round(float(y), 2))
    for spot, ys in spots.items():  # where two floors overlap (stairs on a landing), only the top one counts
        ys.sort(reverse=True)
        spots[spot] = [y for i, y in enumerate(ys) if i == 0 or ys[i - 1] - y > 2]
    first = min(((x, y, z) for (x, z), ys in spots.items() for y in ys), key=lambda p: sum((a - b) ** 2 for a, b in zip(p, start)))
    seen, todo = {first}, [first]
    while todo:
        x, y, z = todo.pop()
        for dx, dz in ((CELL, 0), (-CELL, 0), (0, CELL), (0, -CELL)):
            for y2 in spots.get((x + dx, z + dz), []):
                if abs(y2 - y) < 1.7 and (x + dx, y2, z + dz) not in seen:
                    seen.add((x + dx, y2, z + dz))
                    todo.append((x + dx, y2, z + dz))
    return sorted(seen)


# Where Soggy likes to walk.
PATROL = [(-68, 0, -30), (-50, 0, -36), (-20, 0, -52), (14, 0, -52), (40, 0, -60), (70, 0, -10), (72, 0, 40), (30, 0, 44), (-14, 0, 42), (-50, 0, 40), (-72, 0, 8),
          (57, 44, -42), (57, 22, -47), (-36, -3, 0), (-10, -8.4, 14), (14, -10, -12), (26, -10, 4)]
# ...and where he also goes when the gate to the wave pool is open.
PATROL_WAVE = [(2, 0, -88), (-44, 0, -92), (-52, 0, -130), (-52, 0, -172), (48, 0, -92), (56, 0, -124), (56, 0, -174), (2, -4.5, -108)]
