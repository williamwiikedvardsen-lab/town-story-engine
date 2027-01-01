"""The wave pool behind the north gate: the beach, the island with the swim ring, and the giant crocodile mouth."""
import math

import numpy as np

import park
from kit import Mesh, clay, fbm, mix, noise, path_frames, ramp, rot, smooth_path
from park import (CORAL, CREAM, FAR, FONT, GATE, GRIME, MOSS, NORTH, RUST, SOOT, TEAL, YELLOW, grid, models, old_steel, places, ramp_solid, solid, solids, steel, weathered)

WEST, EAST = -62, 66
X0, X1, BEACH, DEEP = -40, 44, -92, -142  # the pool: from the beach it slopes down to the deep end
WATER, BOTTOM = -4.0, -14.0
ISLAND = (-16, -154, 9.5)  # x, z, how wide
MOUTH = (-9, 13, -184, -202)  # x from, x to, where it begins, where it ends
MID = (GATE[0] + GATE[1]) / 2
RING = (-12.5, -1.0, -151.0)


def floor(z):
    return np.interp(z, [DEEP, BEACH], [BOTTOM, 0])


def ground():
    m = Mesh()

    def stone(v, n):
        c = mix((124, 116, 102), (86, 82, 76), ramp(fbm(v, 0.12, 5, 300), 0.35, 0.7))
        c = mix(c, MOSS, 0.75 * ramp(fbm(v, 0.3, 4, 301), 0.52, 0.7))
        c = mix(c, (42, 42, 44), 0.75 * ramp(fbm(v, 0.07, 3, 303), 0.5, 0.64))
        return c * (0.85 + 0.3 * noise(v, 1.1, 304))[:, None]

    for a, b, c, d in ((WEST, X0, FAR, NORTH), (X1, EAST, FAR, NORTH), (X0, X1, BEACH, NORTH)):
        v, f = grid(np.linspace(a, b, max(2, int((b - a) / 2.6))), np.linspace(c, d, max(2, int((d - c) / 2.6))), lambda x, z: (x, 0, z))
        m.add(v, f, stone)
    models["WaveDeck"] = ("Concrete", m, {})
    solid(WEST, X0, BOTTOM - 2, 0, FAR, NORTH)
    solid(X1, EAST, BOTTOM - 2, 0, FAR, NORTH)
    solid(X0, X1, BOTTOM - 2, 0, BEACH, NORTH)
    ramp_solid((2, 0, BEACH), (2, BOTTOM, DEEP), X1 - X0, 2)
    solid(X0, X1, BOTTOM - 2, BOTTOM, MOUTH[3], DEEP + 0.5)

    p = Mesh()

    def tiles(v, n):
        c = np.broadcast_to(np.array([146, 186, 190.0]), v.shape)
        stripe = (np.abs((v[:, 1] + 2.2)) < 0.5) & (np.abs(n[:, 1]) < 0.5)  # a dark line around the edge
        c = np.where(stripe[:, None], (30, 62, 100), c)
        c = mix(c, (116, 122, 98), 0.85 * ramp(fbm(v, 0.16, 5, 310), 0.36, 0.66))
        c = mix(c, (30, 48, 28), 0.88 * ramp(-3.0 + 2.6 * (fbm(v, 0.3, 3, 311) - 0.5) - v[:, 1], -0.5, 1.6))
        runs = fbm(v * [0.9, 0.08, 0.9], 1, 3, 312) * (np.abs(n[:, 1]) < 0.5)
        return mix(c, (52, 48, 36), 0.85 * ramp(runs, 0.42, 0.68))

    xs, zs = np.linspace(X0, X1, 40), np.linspace(FAR, BEACH, 42)
    v, f = grid(xs, zs, lambda x, z: (x, float(floor(z)), z))
    p.add(v, f, tiles)
    t = np.linspace(0, 1, 6)
    for x, flip in ((X0, False), (X1, True)):
        v, f = grid(zs, t, lambda z, k: (x, float(floor(z)) * (1 - k), z))
        p.add(v, [q[::-1] for q in f] if flip else f, tiles)
    for a, b in ((X0, MOUTH[0]), (MOUTH[1], X1)):
        v, f = grid(np.linspace(a, b, 14), t, lambda x, k: (x, BOTTOM * (1 - k), FAR))
        p.add(v, [q[::-1] for q in f], tiles)
    models["WavePool"] = ("CeramicTiles", p, {})
    edge = Mesh()
    for x, side in ((X0, -1), (X1, 1)):
        edge.box((1.7, 0.5, BEACH - FAR), (x + side * 0.6, 0.12, (BEACH + FAR) / 2), weathered(CREAM, GRIME, None, 1.1, 320, 0.3), bevel=0.15, cell=2.4)
    models["WaveEdge"] = ("Concrete", edge, {})


def walls():
    m = Mesh()

    def paint(v, n):
        """An old mural: night sea, pale surf and a yellow sun going down."""
        along = np.where(np.abs(n[:, 0]) > 0.5, v[:, 2], v[:, 0])
        c = mix((44, 92, 116), (150, 132, 104), ramp(v[:, 1], 5, 11))
        sun = (((along - 27) / 5.5) ** 2 + ((v[:, 1] - 6.5) / 5.5) ** 2 < 1) & (np.abs(n[:, 2]) > 0.5)
        c = np.where(sun[:, None], (206, 150, 66), c)
        for h, a, w, tone in ((5.4, 1.1, 0.2, (196, 200, 186)), (3.1, 0.8, 0.27, (150, 176, 172))):
            crest = h + a * np.abs(np.sin(along * w + h))
            c = np.where((v[:, 1] < crest)[:, None], mix((30, 74, 100), (24, 52, 78), ramp(5 - v[:, 1], 0, 4)), c)
            c = np.where((np.abs(v[:, 1] - crest) < 0.4)[:, None], tone, c)
        c = mix(c, (108, 102, 94), 0.9 * ramp(fbm(v, 0.33, 5, 330), 0.48, 0.57))
        c = mix(c, (34, 34, 30), 0.88 * ramp(fbm(v * [0.7, 0.07, 0.7], 1, 4, 331), 0.43, 0.7))
        return mix(c, MOSS, 0.75 * ramp(1.8 - v[:, 1] + fbm(v, 0.5, 3, 332), 0.6, 2))

    h = np.linspace(0, 13, 10)
    zs = np.linspace(FAR, NORTH, 72)
    for x, inward in ((WEST + 0.75, 1), (EAST - 0.75, -1)):
        v, f = grid(zs, h, lambda w, y: (x, y, w))
        m.add(v, f if inward > 0 else [q[::-1] for q in f], paint)
    for a, b, low in ((WEST, GATE[0], 0), (GATE[1], EAST, 0), (GATE[0], GATE[1], 11.5)):
        v, f = grid(np.linspace(a, b, max(3, int((b - a) / 1.5))), np.linspace(low, 13, 10 if low == 0 else 3), lambda x, y: (x, y, NORTH - 0.75))
        m.add(v, f, paint)
    for a, b in ((WEST, MOUTH[0]), (MOUTH[1], EAST)):
        v, f = grid(np.linspace(a, b, 34), h, lambda x, y: (x, y, FAR + 0.05))
        m.add(v, [q[::-1] for q in f], paint)
    cap = weathered(CREAM, GRIME, None, 1.2, 335)
    for x in (WEST, EAST):
        m.box((2.2, 0.8, NORTH - FAR), (x, 13.2, (NORTH + FAR) / 2), cap, bevel=0.15, cell=4)
    for a, b in ((WEST, MOUTH[0] - 8), (MOUTH[1] + 8, EAST)):
        m.box((b - a, 0.8, 2.2), ((a + b) / 2, 13.2, FAR), cap, bevel=0.15, cell=4)
    models["WaveWalls"] = ("Plaster", m, {})
    solid(WEST - 3, WEST + 0.75, 0, 40, FAR, NORTH)
    solid(EAST - 0.75, EAST + 3, 0, 40, FAR, NORTH)
    solid(WEST, MOUTH[0], BOTTOM, 40, FAR - 3, FAR + 0.05)
    solid(MOUTH[1], EAST, BOTTOM, 40, FAR - 3, FAR + 0.05)
    solid(MOUTH[0], MOUTH[1], 5.5, 40, FAR - 3, FAR + 0.05)


def gate():
    """Two steel doors under an arch with a clock. They are closed until one o'clock."""
    m = Mesh()
    for x in (GATE[0] - 0.6, GATE[1] + 0.6):
        m.box((2.2, 15, 2.8), (x, 7.5, NORTH), weathered(TEAL, SOOT, None, 1.1, 340), bevel=0.15, cell=1.5)
    m.box((18.6, 4.4, 2.4), (MID, 14.2, NORTH), weathered(CORAL, SOOT, None, 1.1, 341), bevel=0.2, cell=1.1)
    m.box((8.6, 9.0, 2.8), (MID, 20.6, NORTH), weathered(TEAL, SOOT, None, 1.1, 342), bevel=0.25, cell=1.2)
    for side in (-1, 1):
        m.box((5.6, 0.5, 3.8), (MID + side * 2.3, 26.2, NORTH), weathered(CORAL, SOOT, None, 1, 343), rot(0, 0, -side * 27), 0.1, 1.2)
    models["WaveGate"] = ("WoodPlanks", m, {})
    words, rim, face = Mesh(), Mesh(), Mesh()
    for turn, side in ((180, -1), (0, 1)):
        words.text("WAVE BAY", FONT, 3.5, 0.3, (MID, 14.1, NORTH + side * 1.35), (232, 214, 150), rot(0, 0 if side > 0 else 180, 0), offset=0.07)
        at = (MID, 20.8, NORTH + side * 1.45)
        r = rot(90 * side)
        face.lathe([(3.3, 0.0), (0.001, 0.02)], at, lambda v, n: mix((236, 226, 186), (150, 122, 70), 0.8 * ramp(fbm(v, 0.9, 4, 345), 0.42, 0.72)), 32, r)
        rim.torus(at, 3.4, 0.34, old_steel, r, 32, 8)
        for k in range(12):
            a = math.radians(k * 30)
            rim.box((0.26, 0.85 if k % 3 == 0 else 0.5, 0.1), (MID + math.sin(a) * 2.7, 20.8 + math.cos(a) * 2.7, NORTH + side * 1.52), (26, 22, 20), rot(0, 0, -k * 30), 0, 1)
    models["WaveWords"] = ("SmoothPlastic", words, {})
    models["ClockRim"] = ("Metal", rim, {})
    models["ClockFace"] = ("SmoothPlastic", face, {})
    for name, length, wide in (("ClockHour", 1.55, 0.3), ("ClockMinute", 2.45, 0.2)):  # made around the middle of the clock, pointing up
        h = Mesh().box((wide, length + 0.5, 0.08), (0, length / 2 - 0.25, 0), (20, 16, 16), None, 0.03, 1)
        models[name] = ("Metal", h, {"moves": True})
    d = Mesh()  # one door, hinged at x = 0
    d.box((6.7, 11, 0.45), (3.4, 5.6, 0), weathered((84, 96, 100), SOOT, RUST, 1.2, 346, 0.5), bevel=0.08, cell=0.9)
    for side in (-1, 1):
        for y in (1.6, 5.6, 9.6):
            d.box((6.3, 0.55, 0.25), (3.4, y, side * 0.33), old_steel, bevel=0.05, cell=1.2)
        d.rod((6.1, 4.6, side * 0.7), (6.1, 7.0, side * 0.7), 0.15, steel, 8)
        for y in (4.6, 7.0):
            d.rod((6.1, y, side * 0.2), (6.1, y, side * 0.75), 0.1, steel, 6)
    models["WaveDoor"] = ("Metal", d, {"moves": True})


def island():
    x, z, wide = ISLAND
    m = Mesh()
    prof = [(wide + 7.5, BOTTOM + 0.3), (wide + 6, -9.0), (wide + 3.6, -6.2), (wide + 1.3, -3.9), (wide - 1.2, -2.0), (wide - 4, -1.2), (wide - 7, -1.0), (0.01, -0.95)]

    def sand(v, n):
        c = mix((170, 150, 108), (122, 102, 72), ramp(fbm(v, 0.4, 4, 350), 0.38, 0.7))
        c = mix(c, (46, 52, 34), 0.9 * ramp(-3.0 - v[:, 1] + 1.5 * (fbm(v, 0.5, 3, 351) - 0.5), -0.4, 1.0))
        return c * (0.86 + 0.28 * noise(v, 3, 352))[:, None]

    m.lathe(prof, (x, 0, z), sand, 34)
    m.v[-1][:, 1] += 0.5 * (fbm(m.v[-1], 0.35, 3, 353) - 0.5) * (m.v[-1][:, 1] > -3)
    models["Island"] = ("Sand", m, {})
    solid(x - 6, x + 6, BOTTOM, -1.0, z - 6, z + 6)
    for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ramp_solid((x + dx * (wide + 7), -9.6, z + dz * (wide + 7)), (x + dx * 5.9, -1.0, z + dz * 5.9), 15, 1.5)
    # a post with an old lamp and a hook
    p = Mesh()
    hx, _, hz = RING
    p.rod((hx, -1.3, hz), (hx, 6.6, hz), 0.24, weathered((120, 96, 70), SOOT, MOSS, 1, 354, 0.9), 9)
    p.box((2.6, 1.5, 0.2), (hx, 5.5, hz + 0.3), weathered((196, 180, 140), SOOT, None, 1.1, 355, 0.9), rot(0, 0, -5), 0.05, 0.8)
    p.rod((hx, 3.3, hz), (hx, 3.5, hz + 0.95), 0.08, steel, 6)
    models["RingPost"] = ("WoodPlanks", p, {})
    words = Mesh().text("1 EACH", FONT, 0.75, 0.06, (hx, 5.5, hz + 0.44), (150, 40, 34), rot(0, 0, -5), offset=0.012, smooth=1)
    models["RingWords"] = ("SmoothPlastic", words, {})
    r = Mesh()  # the ring itself, flat around the origin (a player wears it)
    stripes = lambda v, n: mix(np.where((np.degrees(np.arctan2(v[:, 2], v[:, 0])) % 90 < 45)[:, None], (206, 52, 44), (226, 218, 200)), GRIME, 0.55 * ramp(fbm(v, 1.3, 4, 356), 0.46, 0.72))
    r.torus((0, 0, 0), 1.75, 0.5, stripes, None, 32, 12)
    for a in range(0, 360, 90):
        r.torus((1.75 * math.cos(math.radians(a + 22)), 0, 1.75 * math.sin(math.radians(a + 22))), 0.55, 0.08, (150, 130, 96), rot(0, -a - 22, 0) @ rot(90), 16, 6)
    models["SwimRing"] = ("SmoothPlastic", r, {"moves": True})


def mouth():
    """A theme-park crocodile as big as a house, built around the wave machine."""
    x0, x1, z0, z1 = MOUTH
    mid = (x0 + x1) / 2
    m = Mesh()
    m.egg((mid, 15.5, FAR - 1), (19, 9.5, 9), (0, 0, 0), seg=30, rings=18)  # skull
    for t in np.linspace(0, 1, 9):  # the upper jaw reaches out over the water
        m.egg((mid, 10.6 - 2.0 * t + 1.2 * np.sin(t * 5), FAR + 2 + 15 * t), (15.5 - 4.5 * t + 1.5 * (t > 0.85), 4.4 - 1.3 * t, 4.5), (0, 0, 0), seg=26, rings=14)
    for side in (-1, 1):
        m.egg((mid + side * 8.4, 22.5, FAR + 3.5), (5.4, 5.6, 5.0), (0, 0, 0), seg=24, rings=14)
        m.egg((mid + side * 5.2, 12.0, FAR + 17.6), (3.0, 2.3, 2.6), (0, 0, 0), seg=20, rings=12)
        m.egg((mid + side * 15, 5, FAR + 1.5), (4.6, 11, 5.5), (0, 0, 0), seg=20, rings=12)  # cheeks
    v, f = clay(m, 0.62, 4, 6400, 0.0)

    def skin(v, n):
        c = mix((88, 128, 66), (56, 84, 48), ramp(fbm(v, 0.13, 4, 360), 0.38, 0.68))
        scales = np.abs(np.sin(v[:, 0] * 1.1 + np.sin(v[:, 2] * 0.9))) * np.abs(np.sin(v[:, 2] * 1.1 + v[:, 1] * 0.7))
        c = mix(c, (40, 60, 36), 0.5 * ramp(scales, 0.16, 0.02) * ramp(n[:, 1], 0.1, 0.5))
        c = mix(c, (150, 52, 48), ramp(-n[:, 1], 0.35, 0.7) * (v[:, 1] < 10.5))  # the roof of the mouth
        chips = fbm(v, 0.26, 5, 361)
        c = mix(c, (190, 184, 164), ramp(chips, 0.57, 0.6))  # paint that fell off
        c = mix(c, RUST, 0.85 * ramp(fbm(v, 0.3, 4, 362), 0.58, 0.66))
        runs = fbm(v * [0.75, 0.07, 0.75], 1, 4, 363)
        return mix(c, (26, 28, 22), 0.9 * ramp(runs, 0.48, 0.72) * ramp(np.abs(n[:, 1]), 0.95, 0.4))

    out = Mesh().add(v, f, skin)
    models["CrocHead"] = ("Concrete", out, {})

    teeth = Mesh()
    bone = lambda v, n: mix(mix((214, 204, 168), (140, 116, 72), ramp(fbm(v, 0.5, 4, 364), 0.4, 0.68)), (40, 38, 26), 0.85 * ramp(fbm(v * [1.4, 0.15, 1.4], 1, 3, 365), 0.5, 0.7))
    rng = np.random.default_rng(12)

    def tooth(x, y, z, size, down):
        r = rot((180 if down else 0) + rng.uniform(-7, 7), 0, rng.uniform(-8, 8)) @ np.diag([size, size, size])
        teeth.lathe([(0.001, -0.3), (0.62, -0.2), (0.6, 0.5), (0.4, 1.5), (0.16, 2.3), (0.001, 2.6)], (x, y, z), bone, 11, r)

    for t in np.linspace(0.05, 1, 6):
        for side in (-1, 1):
            if rng.random() > 0.1:
                tooth(mid + side * (14.2 - 4.4 * t), 7.6 - 1.2 * t, FAR + 2.5 + 14.6 * t, rng.uniform(1.0, 1.55), True)
    for x in np.linspace(-7.2, 7.2, 6):
        tooth(mid + x, 7.0, FAR + 20.2 - 0.05 * x * x, rng.uniform(0.9, 1.3), True)
    for x in np.linspace(-9.2, 9.2, 8):
        if abs(x) > 3:  # a gap in the middle, just wide enough
            tooth(mid + x, -6.3, FAR + 14 - 0.05 * x * x, rng.uniform(1.5, 2.1), False)
    for t in (0.2, 0.55):
        for side in (-1, 1):
            tooth(mid + side * (11.6 - 1.5 * t), -6.2, FAR + 2 + 13 * t, rng.uniform(1.6, 2.0), False)
    models["CrocTeeth"] = ("SmoothPlastic", teeth, {})

    eyes = Mesh()
    slits = Mesh()
    for side in (-1, 1):
        c = np.array([mid + side * 8.4, 23.0, FAR + 7.0])
        eyes.egg(c, (3.5, 3.6, 2.6), (255, 196, 54), seg=24, rings=14)
        slits.egg(c + [0, 0, 2.05], (0.55, 2.7, 0.7), (10, 8, 6), seg=14, rings=10)
    models["CrocEyes"] = ("Neon", eyes, {})
    models["CrocSlits"] = ("SmoothPlastic", slits, {})

    throat = Mesh()
    dark = lambda v, n: mix((120, 44, 42), (8, 8, 8), ramp(FAR - v[:, 2], -2, 11)) * (0.7 + 0.5 * fbm(v, 0.5, 3, 366))[:, None]
    ts = np.linspace(0, 1, 9)
    ring = np.radians(np.linspace(0, 360, 33))
    square = lambda a: 1 / max(abs(math.cos(a)), abs(math.sin(a)))  # square in front, round in the back
    v = []
    for t in ts:
        for a in ring:
            k = (1 - t) * square(a) + t
            v.append((mid + (11.6 - 5.8 * t) * math.cos(a) * k, np.clip(-4.0 + (11.2 - 5.0 * t) * math.sin(a) * k, BOTTOM, 20), FAR + 1 - (FAR - z1 + 1) * t))
    k = len(ring)
    f = [(i * k + j, (i + 1) * k + j, (i + 1) * k + j + 1, i * k + j + 1) for i in range(len(ts) - 1) for j in range(k - 1)]
    throat.add(np.array(v), [q[::-1] for q in f], dark)
    throat.add([(mid - 8, BOTTOM, z1 + 0.2), (mid + 8, BOTTOM, z1 + 0.2), (mid + 8, 4, z1 + 0.2), (mid - 8, 4, z1 + 0.2)], [(0, 1, 2, 3)], (4, 4, 4))
    models["CrocThroat"] = ("Concrete", throat, {})
    solid(x0 - 2, x0, BOTTOM, 12, z1, FAR)
    solid(x1, x1 + 2, BOTTOM, 12, z1, FAR)
    solid(x0 - 2, x1 + 2, BOTTOM, 12, z1 - 2, z1)
    solid(x0, x1, 5.5, 12, z1, FAR)

    bars = Mesh()  # the grate. It goes up when the waves start.
    for i in range(12):
        x = x0 + 0.9 + i * (x1 - x0 - 1.8) / 11
        bars.rod((x, BOTTOM + 0.2, 0), (x, 6.5, 0), 0.24, old_steel, 7, step=2.5)
    for y in (-11, -7, -2.4, 2.4):
        bars.box((x1 - x0, 0.5, 0.35), (mid, y, 0), old_steel, bevel=0.05, cell=2)
    models["CrocGrate"] = ("CorrodedMetal", bars, {"moves": True})


def extras():
    for x, z, turn in ((-50, -100, 40), (54, -93, 210), (-50, -174, 320), (55, -178, 120)):
        places.append({"name": "PalmTrunk", "at": [x, 0, z], "turn": turn})
        places.append({"name": "PalmLeaves", "at": [x, 0, z], "turn": turn})
        solid(x - 0.8, x + 0.8, 0, 14, z - 0.8, z + 0.8)
    x, z, _ = ISLAND
    places.append({"name": "PalmTrunk", "at": [x - 3, -1.2, z - 3], "turn": 130})
    places.append({"name": "PalmLeaves", "at": [x - 3, -1.2, z - 3], "turn": 130})
    solid(x - 3.8, x - 2.2, -1, 13, z - 3.8, z - 2.2)
    for x, z, turn in ((-30, -86, 4), (-24, -87, -8), (16, -86, 6), (-51, -156, 95), (57, -120, 265), (57, -127, 280)):
        places.append({"name": "Lounger", "at": [x, 0, z], "turn": turn})
        solid(x - 1.5, x + 1.5, 0, 2.3, z - 3.2, z + 3.2, turn)
    places.append({"name": "GuardChair", "at": [50, 0, -152], "turn": 90})
    solid(48, 52, 0, 9, -154, -150)
    # the warning sign, which is also the only hint about him
    m = Mesh()
    sx, sz = 19.0, -90.5
    for dx in (-2.6, 2.6):
        m.rod((sx + dx, 0, sz), (sx + dx, 6.6, sz), 0.2, weathered((116, 94, 68), SOOT, MOSS, 1, 370, 0.9), 8)
    m.box((7.2, 3.6, 0.3), (sx, 5.4, sz + 0.25), weathered((206, 196, 168), SOOT, None, 1.1, 371, 0.7), rot(0, 0, 2), 0.06, 0.8)
    models["NoSplash"] = ("WoodPlanks", m, {})
    w = Mesh().text("PLEASE", FONT, 1.0, 0.08, (sx, 6.45, sz + 0.44), (40, 60, 70), rot(0, 0, 2), offset=0.015, smooth=1)
    w.text("DON'T SPLASH", FONT, 1.02, 0.08, (sx, 5.2, sz + 0.44), (176, 44, 38), rot(0, 0, 2), offset=0.015, smooth=1)
    w.text("he is sleeping", FONT, 0.66, 0.08, (sx, 4.2, sz + 0.44), (40, 60, 70), rot(0, 0, 2), offset=0.015, smooth=1)
    models["NoSplashWords"] = ("SmoothPlastic", w, {})
    solid(sx - 3.4, sx + 3.4, 0, 7, sz - 0.3, sz + 0.5)
    # things that float around (the game makes them bob)
    b = Mesh()
    slice_ = lambda v, n: mix(np.where((np.floor(np.degrees(np.arctan2(v[:, 2], v[:, 0])) / 60) % 2 == 0)[:, None], (206, 66, 56), (226, 216, 186)), GRIME, 0.7 * ramp(fbm(v, 1.1, 4, 380), 0.42, 0.7))
    b.egg((0, 0.35, 0), (1.25, 1.2, 1.25), slice_, seg=20, rings=14)
    models["Ball"] = ("SmoothPlastic", b, {"only_copies": True, "floats": True})
    b = Mesh()
    for i in range(5):
        b.rod((-1.5 + i * 0.75, 0.15, -3.1), (-1.5 + i * 0.75, 0.15, 3.1), 0.42, weathered((70, 130, 168) if i % 2 else (216, 190, 84), GRIME, None, 1.2, 381 + i, 0.8), 10, step=1.5)
    b.egg((0, 0.35, 2.7), (1.6, 0.35, 0.6), weathered((216, 190, 84), GRIME, None, 1.2, 387, 0.8), seg=14, rings=8)
    models["Mattress"] = ("SmoothPlastic", b, {"only_copies": True, "floats": True})
    b = Mesh()
    b.egg((0, 0.35, 0.1), (0.85, 0.6, 1.1), weathered((222, 180, 60), GRIME, None, 1.1, 388, 0.9), seg=16, rings=10)
    b.egg((0, 1.15, -0.6), (0.52, 0.5, 0.52), weathered((222, 180, 60), GRIME, None, 1.1, 389, 0.9), seg=14, rings=10)
    b.egg((0, 1.05, -1.15), (0.3, 0.11, 0.3), (196, 96, 36), seg=10, rings=6)
    for side in (-1, 1):
        b.egg((side * 0.24, 1.32, -0.98), (0.08, 0.09, 0.06), (10, 10, 10), seg=8, rings=6)
    models["RubberDuck"] = ("SmoothPlastic", b, {"only_copies": True, "floats": True})
    for name, x, z, turn in (("Ball", 18, -128, 20), ("Mattress", 26, -158, 50), ("Mattress", -30, -120, 110), ("RubberDuck", 8, -117, 200), ("RubberDuck", -2, -160, 30), ("RubberDuck", 34, -138, 100)):
        places.append({"name": name, "at": [x, WATER - 0.15, z], "turn": turn})
    # one ring on the water, and one long wave
    r = Mesh()
    n = 40
    v = [(math.cos(2 * math.pi * i / n) * rad, 0, math.sin(2 * math.pi * i / n) * rad) for rad in (0.93, 1.0) for i in range(n)]
    r.add(v, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], (206, 226, 206))
    models["Ripple"] = ("SmoothPlastic", r, {"moves": True})
    wv = Mesh()
    section = [(-5.5, -1.2), (-3.5, -0.2), (-1.8, 1.2), (-0.4, 2.3), (0.8, 2.7), (1.5, 2.2), (1.3, 1.2), (1.9, 0.1), (3.0, -1.2)]  # z (toward the beach), y
    us = np.linspace(X0 + 0.4, X1 - 0.4, 44)
    v = np.array([(x, y * (0.86 + 0.28 * math.sin(x * 0.31) * math.sin(x * 0.13 + 1)), z + 0.9 * math.sin(x * 0.2)) for x in us for z, y in section])
    k = len(section)
    f = [(i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j) for i in range(len(us) - 1) for j in range(k - 1)]
    water = lambda v, n: mix((44, 76, 52), (214, 226, 210), ramp(v[:, 1] + 1.6 * (fbm(v, 0.7, 3, 390) - 0.5), 1.1, 2.2))
    wv.add(v, f, water)
    models["Wave"] = ("SmoothPlastic", wv, {"moves": True})


def ending():
    """Where the drain comes out: a storm pipe by a creek outside the park. Made around (0, 0, 0); the game puts it far away."""
    m = Mesh()

    def grass(v, n):
        c = mix((58, 92, 46), (92, 112, 58), ramp(fbm(v, 0.25, 4, 400), 0.38, 0.68))
        c = mix(c, (92, 74, 52), 0.9 * ramp(-0.4 - v[:, 1] + 1.4 * (fbm(v, 0.5, 3, 401) - 0.5), -0.3, 0.8))
        return c * (0.82 + 0.36 * noise(v, 2.2, 402))[:, None]

    def bank(x, z):
        side = abs(x + 2.2 * math.sin(z * 0.05))
        y = np.interp(side, [0, 9, 13, 20, 40, 70], [-3.5, -3, 0.4, 2.0, 6.5, 13])
        back = np.interp(z, [-60, 4, 5.5, 14, 40], [-4, -4, 2, 11, 18])
        return float(max(y, back if z > 4 else y)) + 1.1 * float(fbm(np.array([[x, 0, z]]), 0.13, 3, 403)[0] - 0.5)

    zs = np.concatenate([np.linspace(-78, -2, 40), np.linspace(0.4, 40, 18)])
    v, f = grid(np.linspace(-66, 66, 56), zs, lambda x, z: (x, bank(x, z), z))
    m.add(v, f, grass)
    models["EndBank"] = ("Grass", m, {"ending": True, "open": True})
    p = Mesh()
    gray = weathered((146, 144, 132), (44, 56, 34), MOSS, 1.2, 410, 0.4)
    at, r = (0, 1.4, 4.0), rot(-90)  # the open end points at -Z
    p.lathe([(4.9, -4), (4.9, 4.4), (5.2, 4.4), (5.2, 5.2), (4.3, 5.2)], at, gray, 30, r)
    p.lathe([(4.3, 5.2), (4.3, -1)], at, lambda v, n: mix((70, 72, 62), (8, 9, 8), ramp(v[:, 2], -1, 2.5)), 30, r)
    p.lathe([(4.35, -0.9), (0.001, -0.9)], at, (3, 3, 3), 30, r)
    for side in (-1, 1):
        p.box((1.6, 9.4, 8), (side * 7.4, 0.9, 3.4), gray, rot(0, side * 28, 0), 0.2, 1.4)
    p.box((16, 2.0, 3.0), (0, 7.4, 3.6), gray, None, 0.2, 1.4)
    models["EndPipe"] = ("Concrete", p, {"ending": True})
    t = Mesh()
    rng = np.random.default_rng(33)
    for i in range(26):
        side = rng.choice((-1, 1))
        x, z = side * rng.uniform(21, 58), rng.uniform(-74, 24)
        y, tall = bank(x, z) - 0.3, rng.uniform(13, 22)
        t.rod((x, y, z), (x, y + tall * 0.5, z), 0.5, (74, 58, 42), 6, 0.3, 6, False)
        shade = mix((38, 62, 40), (62, 86, 46), rng.random())
        for k in range(3):
            h = y + tall * (0.2 + 0.24 * k)
            t.lathe([(tall * (0.24 - 0.055 * k), h), (tall * 0.1, h + tall * 0.2), (0.01, h + tall * 0.36)], (x, 0, z), shade, 9)
    models["EndTrees"] = ("Grass", t, {"ending": True, "two": True})


def build():
    ground()
    walls()
    gate()
    island()
    mouth()
    extras()
    ending()
