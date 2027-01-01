"""Chomps the Crocodile: a mascot costume that has been under water for far too long. He swims along -Z.

Y = 0 is the surface of the water when he floats: only his eyes, his nose and his little captain's hat stick out.
"""
import numpy as np

from kit import Mesh, clay, fbm, mix, noise, ramp, rot

GREEN, DARK, PALE = (96, 132, 62), (38, 58, 34), (186, 176, 122)
SLIME, MUD, BLACK = (30, 44, 24), (52, 42, 28), (12, 12, 10)

BIG = 1.4  # everything is made bigger at the end

# joint name -> (parent, where it turns)
JOINTS = {
    "Body": (None, (0, -1.4, 0)),
    "Head": ("Body", (0, -1.1, -3.1)),
    "Jaw": ("Head", (0, -1.75, -3.7)),
    "ArmL": ("Body", (-1.7, -1.7, -1.7)), "ArmR": ("Body", (1.7, -1.7, -1.7)),
    "Tail1": ("Body", (0, -1.5, 3.6)), "Tail2": ("Tail1", (0, -1.4, 7.4)),
}
JOINTS = {name: (parent, tuple(round(k * BIG, 3) for k in at)) for name, (parent, at) in JOINTS.items()}


def hide(v, n):
    """Green plush gone dark and slimy, with pale cloth underneath and seams that are coming apart."""
    c = mix(GREEN, DARK, ramp(fbm(v, 0.8, 4, 201), 0.4, 0.7))
    c = mix(c, PALE, ramp(-n[:, 1], 0.25, 0.7) * 0.85)
    c = mix(c, SLIME, 0.88 * ramp(fbm(v, 0.55, 4, 202), 0.38, 0.6))
    c = mix(c, MUD, 0.75 * ramp(fbm(v, 1.4, 4, 203), 0.48, 0.7))
    return c * (0.84 + 0.32 * noise(v, 6, 204))[:, None]


def spikes(m, points, size):
    """Soft felt triangles in two rows along his back. Some are gone."""
    rng = np.random.default_rng(6)
    for (y, z), s in zip(points, size):
        for side in (-1, 1):
            if rng.random() < 0.16:
                continue
            x, lean = side * 0.5 * s, side * rng.uniform(8, 30)
            v = [(-0.13, 0, -0.5), (0.13, 0, -0.5), (0.13, 0, 0.5), (-0.13, 0, 0.5), (0, 1.0, 0.22)]
            f = [(0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0), (0, 1, 2, 3)]
            m.add(np.array(v) * s, f, mix((134, 120, 52), DARK, rng.random() * 0.7), rot(rng.uniform(-14, 14), 0, -lean), (x, y, z))


def body():
    m = Mesh()
    m.egg((0, -1.6, -1.2), (1.95, 1.4, 2.5), (0, 0, 0))
    m.egg((0, -1.7, 1.3), (2.05, 1.45, 2.7), (0, 0, 0))
    m.egg((0, -1.3, -3.0), (1.3, 1.1, 1.3), (0, 0, 0))
    for side in (-1, 1):
        m.egg((side * 1.5, -1.8, -1.6), (0.7, 0.65, 0.85), (0, 0, 0))
        m.egg((side * 1.6, -2.3, 2.4), (0.75, 0.6, 1.1), (0, 0, 0))
    v, f = clay(m, 0.13, 7, 2600, 0.18)
    out = Mesh().add(v, f, hide)
    spikes(out, [(-0.25 - 0.02 * abs(k) ** 2, k * 0.95 + 0.1) for k in range(-3, 4)], [0.75, 0.9, 1.0, 1.05, 1.0, 0.95, 0.85])
    return out


def tail(a, b, thick, thin, first):
    m = Mesh()
    for t in np.linspace(0, 1, 9):
        r = thick + (thin - thick) * t
        m.egg((0, -1.5 + 0.1 * t, a + (b - a) * t), (r * 0.82, r, 0.75), (0, 0, 0), seg=14, rings=8)
    v, f = clay(m, 0.11, 5, 900, 0.12)
    out = Mesh().add(v, f, hide)
    n = 4
    spikes(out, [(-1.55 + (thick + (thin - thick) * (i + 0.5) / n), a + (b - a) * (i + 0.5) / n) for i in range(n)], [0.8 if first else 0.55] * n)
    return out


def head():
    """The skull and upper jaw: a long plush snout with button nostrils."""
    m = Mesh()
    m.egg((0, -0.95, -3.7), (1.5, 1.0, 1.45), (0, 0, 0))
    for t in np.linspace(0, 1, 10):
        m.egg((0, -0.95 + 0.06 * np.sin(t * 6), -4.4 - 4.0 * t), (1.25 - 0.42 * t + 0.16 * (t > 0.85), 0.56 - 0.12 * t, 0.8), (0, 0, 0), seg=18, rings=10)
    for side in (-1, 1):
        m.egg((side * 0.78, 0.0, -3.9), (0.62, 0.66, 0.66), (0, 0, 0))
        m.egg((side * 0.42, -0.5, -8.45), (0.34, 0.3, 0.4), (0, 0, 0))
    v, f = clay(m, 0.1, 5, 3000, 0.1)
    out = Mesh()

    def paint(v, n):
        c = hide(v, n)
        mouth = ramp(-n[:, 1], 0.45, 0.85) * (v[:, 1] < -1.0)
        c = mix(c, (88, 28, 34), mouth)
        for side in (-1, 1):
            run = np.exp(-((v[:, 0] - side * 1.0) / 0.3) ** 2) * ramp(0.1 - v[:, 1], 0, 0.3) * (v[:, 2] < -3.4) * (v[:, 2] > -4.8)
            c = mix(c, BLACK, 0.85 * run)
        return c

    return out.add(v, f, paint)


def fang(m, at, size, down, seed):
    rng = np.random.default_rng(seed)
    r = rot((180 if down else 0) + rng.uniform(-10, 10), 0, rng.uniform(-12, 12))
    m.lathe([(0.001, -0.06), (0.2, 0), (0.17, 0.3), (0.09, 0.75), (0.001, 1.0)], at, mix((214, 200, 152), (128, 98, 52), rng.random() * 0.7), 8, r @ np.diag([size, size * 1.25, size]))


def face():
    """Everything hard on the upper head: staring eyes, fangs, nostrils."""
    m = Mesh()
    for i in range(9):
        t = i / 8
        for side in (-1, 1):
            if (i, side) in ((3, 1), (6, -1)):
                continue
            fang(m, (side * (1.12 - 0.38 * t), -1.22 - 0.02 * i, -4.3 - 4.05 * t), 0.62 + 0.25 * ((i * 7) % 3 == 0), True, i * 2 + (side > 0))
    for x in (-0.38, 0, 0.38):
        fang(m, (x, -1.25, -8.95), 0.55, True, int(40 + x * 10))
    for side in (-1, 1):
        m.egg((side * 0.44, -0.3, -8.62), (0.13, 0.08, 0.15), BLACK, seg=10, rings=6)
    # one eye bulges, the other one sags
    for side, big, drop in ((-1, 0.5, 0.0), (1, 0.43, -0.1)):
        c = np.array([side * 0.82, 0.18 + drop, -4.22])
        m.egg(c, (big, big, big * 0.8), lambda v, n: mix((226, 214, 150), (150, 120, 60), ramp(fbm(v, 3, 3, 211), 0.42, 0.72)), seg=20, rings=12)
        m.torus(c + [0, 0, 0.08], big * 1.02, 0.1, lambda v, n: mix(GREEN, BLACK, ramp(fbm(v, 4, 3, 212), 0.3, 0.6)), rot(90), 20, 8)
    return m


def spark():
    """Thin glowing slits in his eyes. In the dark this is the first thing you see."""
    m = Mesh()
    m.egg((-0.8, 0.2, -4.62), (0.1, 0.32, 0.06), (255, 214, 60), seg=12, rings=8)
    m.egg((0.84, 0.1, -4.56), (0.08, 0.27, 0.05), (255, 214, 60), seg=12, rings=8)
    return m


def hat():
    """A captain's hat that is far too small for him."""
    m = Mesh()
    r, at = rot(-6, 12, -15), (0.16, 0.5, -3.35)
    white = lambda v, n: mix(mix((216, 210, 192), (128, 116, 84), ramp(fbm(v, 1.8, 4, 221), 0.4, 0.68)), SLIME, 0.7 * ramp(fbm(v, 1.1, 3, 222), 0.55, 0.72))
    navy = lambda v, n: mix((30, 40, 66), BLACK, ramp(fbm(v, 2, 3, 223), 0.4, 0.7))
    m.lathe([(0.66, 0.0), (0.68, 0.1), (0.68, 0.42), (0.66, 0.46)], at, navy, 22, r)
    m.lathe([(0.66, 0.44), (0.98, 0.72), (1.02, 0.84), (0.9, 0.96), (0.3, 1.02), (0.001, 1.0)], at, white, 22, r)
    m.lathe([(0.001, 0.0), (0.66, 0.0)], at, navy, 22, r)
    brim = Mesh()
    v, f = [], []
    for i in range(13):
        a = np.pi * i / 12
        x, z = np.cos(a), -np.sin(a)
        v += [(x * 0.62, 0.1, z * 0.62), (x * 0.8, -0.02, z * 1.05), (x * 0.62, 0.03, z * 0.62), (x * 0.8, -0.09, z * 1.05)]
    for i in range(12):
        k, j = i * 4, i * 4 + 4
        f += [(k, j, j + 1, k + 1), (k + 2, k + 3, j + 3, j + 2), (k + 1, j + 1, j + 3, k + 3)]
    m.add(v, [q[::-1] for q in f], (16, 16, 20), r, at)
    gold = lambda v, n: mix((206, 166, 62), (92, 66, 28), ramp(fbm(v, 5, 3, 224), 0.4, 0.7))
    front = np.array(at) + r @ np.array([0, 0.3, -0.7])
    m.egg(front, (0.2, 0.2, 0.06), gold, r, 12, 6)
    m.torus(np.array(at) + r @ np.array([0, 0.08, 0]), 0.69, 0.05, gold, r, 22, 6)
    return m


def jaw():
    m = Mesh()
    for t in np.linspace(0, 1, 9):
        m.egg((0, -1.82 - 0.05 * np.sin(t * 3), -4.0 - 4.1 * t), (1.18 - 0.42 * t, 0.36 - 0.08 * t, 0.75), (0, 0, 0), seg=16, rings=8)
    v, f = clay(m, 0.1, 4, 1300, 0.08)
    out = Mesh()

    def paint(v, n):
        return mix(hide(v, n), (98, 30, 36), ramp(n[:, 1], 0.5, 0.85))

    out.add(v, f, paint)
    for i in range(8):
        t = (i + 0.5) / 8
        for side in (-1, 1):
            if (i, side) == (4, -1):
                continue
            fang(out, (side * (1.0 - 0.36 * t), -1.66, -4.3 - 3.9 * t), 0.5 + 0.2 * (i % 3 == 1), False, 60 + i * 2 + (side > 0))
    out.egg((0, -1.5, -5.6), (0.55, 0.14, 1.7), (134, 48, 52), seg=14, rings=8)
    return out


def arm(side):
    """A stubby plush arm with a stained white glove."""
    m = Mesh()
    a, b = np.array([1.75, -1.75, -1.75]), np.array([2.75, -2.35, -3.3])
    for t in np.linspace(0, 1, 7):
        m.egg((a + (b - a) * t) * [side, 1, 1], (0.52 - 0.12 * t,) * 3, (0, 0, 0), seg=12, rings=8)
    v, f = clay(m, 0.1, 5, 500, 0.1)
    out = Mesh().add(v, f, hide)
    white = lambda v, n: mix(mix((212, 206, 184), (118, 106, 78), ramp(fbm(v, 1.6, 4, 231), 0.38, 0.7)), SLIME, 0.6 * ramp(fbm(v, 1.2, 3, 232), 0.5, 0.7))
    g = Mesh()
    palm = np.array([2.9, -2.42, -3.65])
    g.egg(palm * [side, 1, 1], (0.48, 0.3, 0.5), (0, 0, 0), seg=14, rings=8)
    for k, turn in enumerate((-34, 0, 32)):
        d = np.array([np.sin(np.radians(turn)), -0.12, -np.cos(np.radians(turn))])
        for t in np.linspace(0, 1, 6):
            g.egg((palm + d * (0.4 + 0.85 * t)) * [side, 1, 1], (0.22 - 0.07 * t,) * 3, (0, 0, 0), seg=10, rings=6)
    v, f = clay(g, 0.07, 3, 800, 0.03)
    out.add(v, f, white)
    out.torus((a + (b - a) * 0.97) * [side, 1, 1], 0.42, 0.13, white, rot(-60, side * 30, 0), 16, 8)
    return out


def build():
    """piece name -> (joint, material, mesh)"""
    out = {
        "ChompsBody": ("Body", "Fabric", body()), "ChompsHead": ("Head", "Fabric", head()), "ChompsFace": ("Head", "SmoothPlastic", face()),
        "ChompsSpark": ("Head", "Neon", spark()), "ChompsHat": ("Head", "Fabric", hat()), "ChompsJaw": ("Jaw", "Fabric", jaw()),
        "ChompsTail1": ("Tail1", "Fabric", tail(3.2, 7.6, 1.25, 0.8, True)), "ChompsTail2": ("Tail2", "Fabric", tail(7.3, 11.8, 0.78, 0.22, False)),
    }
    for side, s in ((-1, "L"), (1, "R")):
        out["ChompsArm" + s] = ("Arm" + s, "Fabric", arm(side))
    for _, _, mesh in out.values():
        mesh.v = [v * BIG for v in mesh.v]
    return out
