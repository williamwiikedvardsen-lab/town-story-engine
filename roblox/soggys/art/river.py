"""Penguin River: an old dark ride through a fake ice mountain south of the park. It has two doors, and both open at two o'clock.

The tunnel follows PATH from the east door to the west door. A shallow channel with black water runs along the middle.
"""
import math

import numpy as np

import park
from kit import Mesh, fbm, mix, noise, path_frames, ramp, rot, smooth_path
from park import CORAL, CREAM, FONT, GRIME, MOSS, RUST, SOOT, SOUTH, TEAL, YELLOW, models, old_steel, places, solid, solids, steel, weathered

DOORS = park.DOORS  # x from, x to
DOOR_HIGH = park.DOOR_HIGH
DEEP = -1.4  # the bottom of the channel
WATER = -0.55
HALF = 3.2  # half as wide as the channel
SNOW, ICE, ICE_DARK = (206, 218, 222), (150, 196, 214), (54, 104, 132)

POINTS = [(8, 0, 62), (8, 0, 74), (15, 0, 90), (11, 0, 106), (-5, 0, 117), (-26, 0, 120), (-47, 0, 115), (-64, 0, 105), (-69, 0, 90), (-62, 0, 75), (-62, 0, 62)]
PATH = smooth_path(POINTS, 2.0)
FRAMES = path_frames(PATH)
LONG = 2.0 * (len(PATH) - 1)
HALL = int(np.argmin(np.hypot(PATH[:, 0] + 26, PATH[:, 2] - 120)))  # the big ice hall in the middle

smooth = lambda x: (lambda t: t * t * (3 - 2 * t))(np.clip(x, 0, 1))


def room(i):
    """How wide (to one side) and how high the tunnel is at path point i, and how deep the channel is."""
    s = 2.0 * i
    end = min(s, LONG - s)
    big = smooth((34 - abs(i - HALL) * 2) / 20)
    wide = 4.6 + 2.5 * smooth((end - 2) / 7) + 11.5 * big
    high = DOOR_HIGH + 4.6 * smooth((end - 1.5) / 6) + 8.5 * big
    return wide, high, DEEP if end >= 9.9 else 0.0


def at(s, side):
    """A spot in the tunnel: s studs from the east door, and so far to the right of the middle."""
    i = min(len(PATH) - 1, max(0, s / 2))
    a, b = int(i), min(len(PATH) - 1, int(i) + 1)
    p = PATH[a] + (PATH[b] - PATH[a]) * (i - a)
    return p + FRAMES[a][0] * side


def toward(p, q):
    """The turn (in degrees) that makes something at p look at q."""
    return math.degrees(math.atan2(-(q[0] - p[0]), -(q[2] - p[2])))


def facet(m, v, f, color):
    """Every triangle on its own, so the ice looks chopped."""
    v = np.asarray(v, float)
    tris = [(q[0], q[k], q[k + 1]) for q in f for k in range(1, len(q) - 1)]
    nv = np.concatenate([v[list(t)] for t in tris])
    k = np.arange(len(nv)).reshape(-1, 3)
    mid = np.repeat(nv.reshape(-1, 3, 3).mean(1), 3, 0)  # one color for each triangle
    n = np.cross(nv[k[:, 1]] - nv[k[:, 0]], nv[k[:, 2]] - nv[k[:, 0]])
    n = np.repeat(n / np.maximum(1e-9, np.linalg.norm(n, axis=1, keepdims=True)), 3, 0)
    m.add(nv, k.tolist(), 0.65 * color(mid, n) + 0.35 * color(nv, n))


def icy(v, n):
    c = mix(ICE, SNOW, ramp(fbm(v, 0.22, 4, 600), 0.42, 0.66))
    c = mix(c, ICE_DARK, 0.9 * ramp(fbm(v, 0.13, 4, 601), 0.5, 0.68))
    c = mix(c, (120, 112, 100), ramp(fbm(v, 0.3, 5, 602), 0.6, 0.64))  # the plaster under the paint
    runs = fbm(v * [0.7, 0.08, 0.7], 1, 4, 603)
    c = mix(c, (34, 46, 44), 0.85 * ramp(runs, 0.5, 0.7))
    c = mix(c, MOSS, 0.6 * ramp(1.6 - v[:, 1] + fbm(v, 0.5, 3, 604), 0.5, 1.9))
    return c * (0.88 + 0.24 * noise(v, 2.0, 605))[:, None]


def tunnel():
    m = Mesh()
    angles = np.linspace(0, math.pi, 23)
    rings = [PATH[0] - [0, 0, 0.75], *PATH, PATH[-1] - [0, 0, 0.75]]
    v = []
    for k, p in enumerate(rings):
        i = min(len(PATH) - 1, max(0, k - 1))
        wide, high, _ = room(i)
        r = FRAMES[i][0]
        end = min(k, len(rings) - 1 - k)
        square = 0.12 + 0.45 * smooth((end - 1) / 4)
        for a in angles:
            c, s = math.cos(a), math.sin(a)
            x, y = -math.copysign(abs(c) ** square, c), abs(s) ** (square * 1.15)
            q = p + r * x * wide + np.array([0, y * high, 0])
            push = 1.9 * smooth((end - 2) / 3) * float(noise(q[None], 0.42, 610)[0]) + 0.9 * smooth((end - 2) / 3) * float(noise(q[None], 1.1, 611)[0])
            q = q + (r * x + np.array([0, y, 0])) * push
            if y < 0.02:
                q[1] = -0.4
            v.append(q)
    c = len(angles)
    f = []
    for i in range(len(rings) - 1):
        for j in range(c - 1):
            a, b, d, e = i * c + j, i * c + j + 1, (i + 1) * c + j + 1, (i + 1) * c + j
            f += [(a, b, d), (a, d, e)] if (i + j) % 2 else [(a, b, e), (b, d, e)]
    facet(m, v, [q[::-1] for q in f], icy)
    models["RiverWalls"] = ("Ice", m, {})

    # icicles, like teeth
    m = Mesh()
    rng = np.random.default_rng(21)
    for _ in range(150):
        i = int(rng.integers(4, len(PATH) - 4))
        wide, high, _ = room(i)
        a = rng.uniform(0.2, 0.8) * math.pi
        x, y = -math.copysign(abs(math.cos(a)) ** 0.57, math.cos(a)), abs(math.sin(a)) ** 0.65
        big = rng.uniform(0.8, 2.6) * (1.7 if high > 15 else 1)
        if y * high - big < 7.2:
            continue
        p = PATH[i] + FRAMES[i][0] * x * wide + np.array([0, y * high + 1.4, 0])
        m.lathe([(0.001, -big - 1.4), (0.13 * big, -big * 0.35), (0.3 * big, 0.3)], p, mix(ICE, SNOW, rng.random()), 5, rot(rng.uniform(-5, 5), rng.uniform(0, 72), rng.uniform(-5, 5)))
    models["Icicles"] = ("Ice", m, {})

    # the floor: fake snow on both sides of the channel
    m = Mesh()
    v = []
    for i, p in enumerate(PATH):
        wide, _, deep = room(i)
        wide += 2.4 if 3 < i < len(PATH) - 4 else 0.2
        outer = np.linspace(HALF + 0.35, wide, 7)
        across = [*(-outer[::-1]), -HALF, -HALF + 0.25, -1.6, 0, 1.6, HALF - 0.25, HALF, *outer]
        for x in across:
            y = deep if abs(x) < HALF - 0.1 else 0.0
            if abs(x) > HALF + 0.3:
                q = p + FRAMES[i][0] * x
                y += 0.16 * float(noise(q[None], 0.7, 620)[0]) * (abs(x) < wide - 0.2) * (i > 2) * (i < len(PATH) - 3)
            v.append(p + FRAMES[i][0] * x + np.array([0, y, 0]))
    c = len(across)
    f = [(i * c + j, i * c + j + 1, (i + 1) * c + j + 1, (i + 1) * c + j) for i in range(len(PATH) - 1) for j in range(c - 1)]

    def snow(v, n):
        c = mix(SNOW, (150, 160, 160), ramp(fbm(v, 0.25, 5, 621), 0.4, 0.66))
        c = mix(c, (86, 84, 76), 0.85 * ramp(fbm(v, 0.3, 4, 622), 0.55, 0.68))
        c = mix(c, (44, 56, 50), 0.8 * ramp(fbm(v, 0.1, 3, 623), 0.52, 0.66))
        c = np.where((v[:, 1] < -0.3)[:, None], mix((44, 84, 104), (24, 36, 32), ramp(fbm(v, 0.4, 4, 624), 0.36, 0.62)), c)
        return c * (0.86 + 0.28 * noise(v, 1.6, 625))[:, None]

    m.add(v, f, snow)
    models["RiverFloor"] = ("Concrete", m, {})
    m = Mesh()
    first, last = 5, len(PATH) - 6
    v = [PATH[i] + FRAMES[i][0] * x + np.array([0, WATER, 0]) for i in range(first, last + 1) for x in (-HALF - 0.05, 0, HALF + 0.05)]
    f = [(i * 3 + j, i * 3 + j + 1, (i + 1) * 3 + j + 1, (i + 1) * 3 + j) for i in range(last - first) for j in range(2)]
    m.add(v, f, lambda v, n: mix((16, 34, 38), (30, 58, 58), fbm(v, 0.4, 3, 626)))
    models["RiverWater"] = ("SmoothPlastic", m, {"clear": 0.18})


def invisible():
    """What you stand on and bump into."""
    def slab(a, b, width, side, y0, y1, grow):
        mid, d = (a + b) / 2, b - a
        r = np.cross(d / np.linalg.norm(d), [0, 1, 0])
        c = mid + r * side
        solids.append({"at": [c[0], (y0 + y1) / 2, c[2]], "size": [width, y1 - y0, float(np.linalg.norm(d)) + grow], "turn": [0, math.degrees(math.atan2(-d[0], -d[2])), 0], "kind": "Wall"})

    n = len(PATH) - 1
    steps = list(range(0, n, 3)) + [n]
    if steps[-1] - steps[-2] < 2:
        del steps[-2]
    for a, b in zip(steps, steps[1:]):
        (wa, ha, da), (wb, hb, db) = room(a), room(b)
        wide, high = max(wa, wb), min(ha, hb)
        if da or db:
            for side in (-1, 1):
                slab(PATH[a], PATH[b], wide - HALF + 1, side * (HALF + wide + 1) / 2, -4, 0, 0.3)
            slab(PATH[a], PATH[b], HALF * 2 + 0.4, 0, -4, DEEP, 1.2)
        else:
            slab(PATH[a], PATH[b], wide * 2 + 2, 0, -4, 0, 0.1)
        for side in (-1, 1):
            p, q = PATH[a] + FRAMES[a][0] * side * (wa + 0.8), PATH[b] + FRAMES[b][0] * side * (wb + 0.8)
            slab(p, q, 1.6, 0, -2, 24, 0.9)
        slab(PATH[a], PATH[b], wide * 2, 0, high * 0.93, high * 0.93 + 1, 1.5)


def mountain():
    """The outside: a little range of fake icebergs behind the wall."""
    peaks = [((-26, 122), 35, 1.05), ((16, 98), 27, 1.0), ((-70, 96), 29, 1.05), ((-3, 84), 21, 0.8), ((-46, 86), 22, 0.85), ((-26, 76), 18, 0.55), ((8, 70), 17, 0.5), ((-62, 70), 17.5, 0.5)]

    def high(x, z):
        y = max(top - slope * math.hypot(x - a, z - b) for (a, b), top, slope in peaks)
        y = max(y, 15.5)
        y += 4.6 * (float(noise(np.array([[x, 0, z]]), 0.17, 630)[0]) - 0.35) + 2.2 * (float(noise(np.array([[x, 0, z]]), 0.4, 631)[0]) - 0.5)
        far = np.hypot(PATH[:, 0] - x, PATH[:, 2] - z)
        for i in np.nonzero(far < 26)[0]:  # never lower than the ceiling of the tunnel below
            wide, tall, _ = room(i)
            if far[i] < wide + 7:
                y = max(y, tall + 4.2)
        edge = min(smooth((x + 96) / 9), smooth((40 - x) / 9), smooth((156 - z) / 9))
        return -3 + (max(y, 14.6) + 3) * float(edge)

    xs, zs = np.linspace(-96, 40, 40), np.concatenate([[62.9], np.linspace(64.5, 156, 27)])
    v = np.array([(x, 12.5 if z < 63 else high(x, z), z) for x in xs for z in zs])
    v[:, 0] += 1.3 * (noise(v, 0.9, 632) - 0.5) * (v[:, 2] > 63)
    r = len(zs)
    f = []
    for i in range(len(xs) - 1):
        for j in range(r - 1):
            a, b, d, e = i * r + j, i * r + j + 1, (i + 1) * r + j + 1, (i + 1) * r + j
            f += [(a, b, d), (a, d, e)] if (i + j) % 2 else [(a, b, e), (b, d, e)]

    def paint(v, n):
        c = mix(ICE, SNOW, ramp(n[:, 1] + 0.5 * (fbm(v, 0.2, 3, 633) - 0.5), 0.45, 0.8))
        c = mix(c, ICE_DARK, 0.7 * ramp(fbm(v, 0.09, 4, 634), 0.5, 0.66))
        c = mix(c, (126, 118, 104), ramp(fbm(v, 0.16, 4, 635), 0.61, 0.65))
        return mix(c, (52, 56, 50), 0.75 * ramp(fbm(v * [0.5, 0.1, 0.5], 1, 4, 636), 0.5, 0.72))

    m = Mesh()
    facet(m, v, f, paint)
    models["Iceberg"] = ("Ice", m, {})


def portal():
    """The way in: a giant plastic penguin sits on an arch of ice blocks. Made around (0, 0, 0), looking along -Z."""
    m = Mesh()
    rng = np.random.default_rng(8)
    half = (DOORS[0][1] - DOORS[0][0]) / 2
    for side in (-1, 1):
        y = 0
        while y < DOOR_HIGH + 0.2:
            h = rng.uniform(1.5, 2.1)
            m.box((rng.uniform(2.6, 3.3), h - 0.06, rng.uniform(2.5, 3.1)), (side * (half + 1.15), y + h / 2, rng.uniform(-0.15, 0.1)), icy, rot(0, rng.uniform(-4, 4), 0), 0.16, 1.1)
            y += h
    for k in range(9):  # the arch
        a = math.radians(180 - 180 * (k + 0.5) / 9)
        r = half + 1.5
        m.box((2.3, 2.5, 2.6), (math.cos(a) * r, y + math.sin(a) * 4.9, 0), icy, rot(0, 0, math.degrees(a) - 90 + rng.uniform(-3, 3)), 0.18, 1.1)
    models["RiverGate"] = ("Ice", m, {"only_copies": True})
    m = Mesh()
    m.box((half * 2 + 1.2, 4.6, 0.8), (0, y + 1.75, 0), weathered((34, 66, 104), SOOT, None, 1.1, 640), bevel=0.1, cell=1)
    models["RiverBoard"] = ("WoodPlanks", m, {"only_copies": True})
    w = Mesh().text("PENGUIN", FONT, 1.6, 0.25, (0, y + 2.45, -0.6), (226, 226, 210), rot(0, 180, 0), offset=0.04, smooth=1)
    w.text("RIVER", FONT, 1.9, 0.25, (0, y + 0.75, -0.6), (130, 206, 226), rot(0, 180, 0), offset=0.04, smooth=1)
    models["RiverWords"] = ("SmoothPlastic", w, {"only_copies": True})
    top = y + 5.6
    p = Mesh()
    shell = weathered((30, 34, 48), (70, 70, 66), None, 1.0, 641, 0.35)
    white = weathered((216, 214, 200), SOOT, None, 1.15, 642, 0.35)
    orange = weathered((214, 124, 44), SOOT, None, 1.1, 643, 0.4)
    p.egg((0, top + 2.6, 0.2), (3.4, 3.9, 2.9), shell, seg=26, rings=16)
    p.egg((0, top + 2.1, -0.5), (2.6, 3.2, 2.5), white, seg=24, rings=14)
    p.egg((0, top + 7.4, 0), (2.9, 2.6, 2.6), shell, seg=26, rings=16)
    for side in (-1, 1):
        p.egg((side * 0.95, top + 7.4, -0.55), (1.35, 1.6, 2.2), white, seg=20, rings=12)
        p.egg((side * 3.3, top + 2.9, -0.2), (0.6, 2.9, 1.3), shell, rot(0, 0, side * 34), 16, 12)
        p.egg((side * 1.5, top - 0.5, -2.0), (1.3, 0.55, 1.6), orange, seg=16, rings=10)
        p.egg((side * 0.95, top + 8.0, -2.35), (0.78, 0.85, 0.5), (232, 230, 216), seg=18, rings=12)
        p.egg((side * 0.95 + 0.12, top + 7.95, -2.78), (0.33, 0.36, 0.16), (10, 10, 12), seg=12, rings=8)
    p.lathe([(1.25, 0), (1.0, 0.9), (0.45, 2.0), (0.001, 2.4)], (0, top + 6.9, -2.1), orange, 16, rot(-98) @ np.diag([1, 1, 0.55]))
    models["RiverPenguin"] = ("SmoothPlastic", p, {"only_copies": True})
    for x0, x1 in DOORS:
        for name in ("RiverGate", "RiverBoard", "RiverWords", "RiverPenguin"):
            places.append({"name": name, "at": [(x0 + x1) / 2, 0, SOUTH - 1.2], "turn": 0})
        for a, b in ((x0 - 3, x0), (x1, x1 + 3)):
            solid(a, b, 0, DOOR_HIGH + 6, SOUTH - 2.6, SOUTH)
    # the roller shutter: the game rolls it up. Its top is at Y = 0.
    s = Mesh()
    rib = weathered((120, 130, 134), SOOT, RUST, 1.2, 644, 0.5)
    for k in range(14):
        s.box((half * 2 + 0.3, DOOR_HIGH / 14 + 0.03, 0.34), (0, -(k + 0.5) * DOOR_HIGH / 14, 0), rib, bevel=0.1, cell=3)
    models["Shutter"] = ("Metal", s, {"moves": True})


def raft(tilt):
    m = Mesh()
    ring = lambda v, n: mix(np.where((np.degrees(np.arctan2(v[:, 2], v[:, 0])) % 60 < 30)[:, None], (190, 84, 60), (204, 198, 178)), GRIME, 0.75 * ramp(fbm(v, 0.9, 4, 650), 0.42, 0.7))
    m.torus((0, 0.35, 0), 2.3, 0.62, ring, None, 30, 10)
    m.lathe([(2.2, 0.02), (2.2, 0.16), (0.001, 0.16)], (0, 0, 0), weathered((70, 78, 82), SOOT, MOSS, 1.1, 651), 22)
    for a in range(0, 360, 90):
        r = rot(0, a + 20, 0)
        m.box((1.7, 1.5, 0.3), r @ np.array([0, 1.0, 1.75]), weathered(TEAL, SOOT, None, 1.2, 652), r @ rot(12), 0.12, 0.8)
    m.v = [v @ rot(*tilt).T for v in m.v]
    return m


def scenes():
    models["Raft"] = ("SmoothPlastic", raft((7, 0, 5)), {"only_copies": True})
    for s, side, turn in ((52, 0.3, 10), (112, -0.4, 70), (136, 3.6, 200)):
        p = at(s, side)
        y = DEEP + 0.35 if abs(side) < 2 else 0.25
        places.append({"name": "Raft", "at": [float(p[0]), y, float(p[2])], "turn": turn})
        solid(p[0] - 2.3, p[0] + 2.3, DEEP, y + 1.9, p[2] - 2.3, p[2] + 2.3, turn)
    # blocks of ice that close one side of the path, so you have to wade
    m = Mesh()
    rng = np.random.default_rng(14)
    for s, side in ((36, 5.6), (62, -6.0), (124, -5.6), (150, 5.4)):
        p = at(s, side)
        turn = rng.uniform(0, 90)
        for dx, y, dz, big in ((0, 1.3, 0, 2.7), (0.4, 3.6, 0.2, 2.0), (-1.7, 0.8, 1.6, 1.7)):
            q = p + rot(0, turn, 0) @ np.array([dx, 0, dz])
            m.box((big, big, big), (q[0], y, q[2]), icy, rot(rng.uniform(-5, 5), turn + rng.uniform(-20, 20), rng.uniform(-5, 5)), 0.28, 0.9)
        solid(p[0] - 1.7, p[0] + 1.7, 0, 4.6, p[2] - 1.7, p[2] + 1.7, turn)
    models["IceBlocks"] = ("Ice", m, {})
    # the igloo and the show in the big hall
    x, z = -26.0, 132.0
    m = Mesh()

    def bricks(v, n):
        c = icy(v, n)
        row = np.floor((v[:, 1] + 0.1) / 1.15)
        a = np.degrees(np.arctan2(v[:, 2] - z, v[:, 0] - x)) + row * 11
        line = (np.abs((v[:, 1] + 0.1) % 1.15 - 0.575) > 0.47) | (np.abs(a % 22 - 11) > 9.6)
        return np.where(line[:, None], c * 0.55, c)

    m.lathe([(5.0 * math.cos(a), 5.2 * math.sin(a)) for a in np.linspace(0, math.pi / 2 - 0.001, 24)], (x, 0, z), bricks, 56)
    arch = [(-2.2, 0), (-2.1, 1.6), (-1.5, 2.9), (0, 3.5), (1.5, 2.9), (2.1, 1.6), (2.2, 0)]
    for k in range(len(arch) - 1):
        (a0, b0), (a1, b1) = arch[k], arch[k + 1]
        m.box((0.7, math.hypot(a1 - a0, b1 - b0) + 0.25, 2.6), (x + (a0 + a1) / 2, (b0 + b1) / 2, z - 5.0), icy, rot(0, 0, math.degrees(math.atan2(-(a1 - a0), b1 - b0))), 0.12, 0.8)
    models["Igloo"] = ("Ice", m, {})
    m = Mesh()
    m.add([(x - 2, 0, z - 4.9), (x - 1.9, 1.6, z - 4.9), (x - 1.4, 2.7, z - 4.9), (x, 3.3, z - 4.9), (x + 1.4, 2.7, z - 4.9), (x + 1.9, 1.6, z - 4.9), (x + 2, 0, z - 4.9)], [(0, 1, 2, 3, 4, 5, 6)], (4, 5, 7))
    models["IglooDark"] = ("SmoothPlastic", m, {})
    solid(x - 4.4, x + 4.4, 0, 5, z - 5.4, z + 4.4)
    m, w = Mesh(), Mesh()
    m.box((19, 3.4, 0.4), (x, 11.2, z - 2), weathered((132, 48, 70), SOOT, None, 1.1, 660, 0.4), rot(0, 0, -3), 0.08, 1)
    for side in (-1, 1):
        m.rod((x + side * 8.5, 12.7 - side * 0.45, z - 2), (x + side * 8.9, 20.5, z - 2), 0.06, steel, 5)
    w.text("PENGUIN PARADE", FONT, 2.15, 0.12, (x, 11.2, z - 2.26), (232, 214, 160), rot(0, 180, 0) @ rot(0, 0, 3), offset=0.03, smooth=1)
    models["Parade"] = ("WoodPlanks", m, {})
    models["ParadeWords"] = ("SmoothPlastic", w, {})
    # the sign outside, which is also the only hint about them
    sx, sz = -1.5, 53.0
    m = Mesh()
    r = rot(0, 12, 0)
    for dx in (-2.6, 2.6):
        q = r @ np.array([dx, 0, 0])
        m.rod((sx + q[0], 0, sz + q[2]), (sx + q[0], 6.6, sz + q[2]), 0.2, weathered((116, 94, 68), SOOT, MOSS, 1, 670, 0.9), 8)
    m.box((7.6, 3.6, 0.3), r @ np.array([0, 5.4, -0.25]) + [sx, 0, sz], weathered((200, 206, 204), SOOT, None, 1.1, 671, 0.7), r @ rot(0, 0, -2), 0.06, 0.8)
    models["WatchSign"] = ("WoodPlanks", m, {})
    w = Mesh()
    for text, size, y, color in (("PLEASE WATCH", 1.0, 6.4, (40, 60, 80)), ("THE PENGUINS", 1.06, 5.2, (176, 44, 38)), ("they are shy", 0.66, 4.2, (40, 60, 80))):
        w.text(text, FONT, size, 0.08, r @ np.array([0, y, -0.45]) + [sx, 0, sz], color, r @ rot(0, 180, 0) @ rot(0, 0, 2), offset=0.015, smooth=1)
    models["WatchWords"] = ("SmoothPlastic", w, {})
    solid(sx - 3.4, sx + 3.4, 0, 7, sz - 0.4, sz + 0.4, 12)
    # old show lights under the ceiling
    m = Mesh()
    m.egg((0, 0, 0), (0.55, 0.42, 0.55), (255, 255, 255), seg=12, rings=8)
    models["IceLamp"] = ("Neon", m, {"only_copies": True})
    for x, y, z, *_ in LIGHTS:
        places.append({"name": "IceLamp", "at": [x, y, z], "turn": 0})


def spots(list_):
    out = []
    for s, side in list_:
        p = at(s, side)
        out.append([float(p[0]), float(p[2]), toward(p, at(s, 0))])
    return out


_hall = 2.0 * HALL
# The ones that never move: along the path and in the parade. x, z, turn
STATUES = spots([(26, -5.4), (46, 5.4), (_hall - 15, -11), (_hall - 9, -14), (_hall + 9, -14), (_hall + 15, -11), (_hall + 17, 10), (LONG - 34, -5.4)])
# ...and the five that do. They start the night right between them.
HOMES = spots([(_hall - 21, -9), (_hall - 7, -8.5), (_hall + 7, -8.5), (_hall + 21, -9), (_hall - 9, 11)])

BLUE, PINK, GREEN = (96, 190, 255), (255, 96, 190), (120, 255, 190)
LIGHTS = [(*(at(s, side) + [0, y, 0]).tolist(), color, reach, bright) for s, side, y, color, reach, bright in (
    (13, 0, 9.6, BLUE, 24, 1.7), (40, -2, 9.8, BLUE, 26, 1.6), (64, 2, 10.0, GREEN, 26, 1.4), (_hall - 7, 6, 15, BLUE, 38, 2.0), (_hall + 1, -9, 9.0, PINK, 30, 2.2),
    (118, 2, 10.0, BLUE, 26, 1.6), (142, -2, 9.8, GREEN, 26, 1.4), (LONG - 13, 0, 9.6, BLUE, 24, 1.7))]


def build():
    tunnel()
    invisible()
    mountain()
    portal()
    scenes()
    for x, z, _ in STATUES + HOMES:
        for cx, cz, _ in park.CABINS:
            assert np.hypot(x - cx, z - cz) > 6, "a penguin stands in a cabin"
    for x, z, turn in STATUES:
        solid(x - 1.3, x + 1.3, 0, 5.6, z - 1.3, z + 1.3)


# Where the penguins wander when they see nobody, with the one on the path before the doors last.
PATROL = [[float(k) for k in at(s, side)] for s, side in ((20, 4), (34, -4.6), (56, 4.8), (_hall - 14, -8), (_hall + 12, -8), (_hall - 14, 8), (_hall + 14, 7), (116, 4.8), (132, -4.6), (LONG - 20, 4))]
