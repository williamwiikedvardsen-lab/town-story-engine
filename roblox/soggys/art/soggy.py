"""Soggy the Duck: a worn-out park mascot costume. Each piece moves on its own joint."""
import numpy as np

from kit import Mesh, clay, fbm, mix, noise, ramp, rot

YELLOW, MUSTARD, CREAM = (226, 180, 62), (168, 116, 40), (222, 206, 160)
MOLD, MUD, BLACK = (62, 70, 44), (58, 42, 30), (14, 12, 12)
ORANGE, RUSTY = (214, 112, 36), (122, 56, 26)

# joint name -> (parent, where it turns)
JOINTS = {
    "Body": (None, (0, 3.0, 0)),
    "Head": ("Body", (0, 6.35, 0)),
    "Jaw": ("Head", (0, 7.0, -0.95)),
    "ArmL": ("Body", (-1.55, 5.75, 0)), "ArmR": ("Body", (1.55, 5.75, 0)),
    "HandL": ("ArmL", (-2.45, 3.85, 0.1)), "HandR": ("ArmR", (2.45, 3.85, 0.1)),
    "LegL": ("Body", (-0.9, 2.35, 0)), "LegR": ("Body", (0.9, 2.35, 0)),
    "FootL": ("LegL", (-1.0, 1.1, 0.05)), "FootR": ("LegR", (1.0, 1.1, 0.05)),
}


def fur(v, n, base=YELLOW, wet_from=3.2):
    """Old plush: patchy yellow, dark and mouldy toward the bottom, black water stains running down."""
    c = mix(base, MUSTARD, ramp(fbm(v, 0.9, 4, 1), 0.42, 0.72))
    c = mix(c, CREAM, 0.35 * ramp(fbm(v, 1.7, 3, 9), 0.55, 0.8))
    wet = ramp(wet_from + 2.4 * (fbm(v, 0.8, 3, 3) - 0.5) - v[:, 1], -0.6, 2.2)
    c = mix(c, MOLD, 0.88 * wet)
    c = mix(c, MUD, 0.75 * ramp(fbm(v, 1.5, 4, 4), 0.5, 0.72))
    streak = fbm(v * [3.2, 0.35, 3.2], 1.0, 3, 6)
    c = mix(c, (40, 36, 28), 0.6 * ramp(streak, 0.6, 0.78) * ramp(np.abs(n[:, 1]), 0.9, 0.3))
    return c * (0.86 + 0.28 * noise(v, 7, 2))[:, None]


def orange(v, n):
    c = mix(ORANGE, RUSTY, ramp(fbm(v, 1.3, 4, 11), 0.4, 0.75))
    return mix(c, MUD, 0.85 * ramp(fbm(v, 1.9, 4, 12), 0.48, 0.72))


def glove(v, n):
    c = mix((214, 208, 190), (120, 108, 82), ramp(fbm(v, 1.6, 4, 21), 0.38, 0.7))
    return mix(c, (40, 34, 28), ramp(2.3 - v[:, 1] + fbm(v, 2, 2, 22), 0.6, 1.9) * 0.85)


def seam(v, x, width=0.07):
    return np.exp(-((v[:, 0] - x) / width) ** 2)


def body():
    m = Mesh()
    m.egg((0, 3.75, 0.05), (2.05, 2.15, 1.85), (0, 0, 0))
    m.egg((0, 5.3, 0), (1.62, 1.35, 1.35), (0, 0, 0))
    m.egg((0, 6.3, -0.05), (0.95, 0.7, 0.9), (0, 0, 0))
    for side in (-1, 1):
        m.egg((side * 1.45, 5.65, 0), (0.75, 0.65, 0.7), (0, 0, 0))
        m.egg((side * 0.95, 2.35, 0), (0.95, 0.85, 1.0), (0, 0, 0))
    m.egg((0, 3.6, 1.95), (0.8, 0.55, 0.95), (0, 0, 0), rot(-35))
    m.egg((0, 4.25, 2.6), (0.45, 0.35, 0.6), (0, 0, 0), rot(-60))
    v, f = clay(m, 0.11, 8, 3400, 0.16)
    out = Mesh()

    def paint(v, n):
        c = fur(v, n)
        belly = ramp(1 - ((v[:, 0] / 1.45) ** 2 + ((v[:, 1] - 4.0) / 1.9) ** 2), 0, 0.25) * (v[:, 2] < -0.3)
        c = mix(c, mix(c, CREAM, 0.6), belly)
        stitch = seam(v, 0, 0.06) * (v[:, 2] < 0) * (0.5 + 0.5 * np.sign(np.sin(v[:, 1] * 15)))
        return mix(c, BLACK, 0.9 * stitch)

    out.add(v, f, paint)
    return out


def ring():
    """The red and white swim ring, sagging on his hips."""
    m = Mesh()

    def paint(v, n):
        a = np.degrees(np.arctan2(v[:, 2], v[:, 0])) % 60
        c = np.where((a < 30)[:, None], (190, 44, 40), (222, 214, 196))
        c = mix(c, MUD, 0.75 * ramp(fbm(v, 1.5, 4, 31), 0.48, 0.74))
        return mix(c, MOLD, 0.5 * ramp(3.1 - v[:, 1], 0, 0.6))

    m.torus((0, 3.05, 0.05), 2.18, 0.55, paint, rot(6, 0, -5), 48, 14)
    return m


def head():
    m = Mesh()
    m.egg((0, 8.0, 0), (1.78, 1.72, 1.66), (0, 0, 0))
    for side in (-1, 1):
        m.egg((side * 0.95, 7.35, -0.6), (0.85, 0.75, 0.85), (0, 0, 0))
        m.egg((side * 0.74, 8.72, -1.18), (0.66, 0.62, 0.5), (0, 0, 0))  # brows that bulge over the eyes
    for lean, tall, back in ((-22, 0.95, 0.1), (4, 1.25, 0.0), (28, 0.8, 0.15)):
        r = rot(-14, 0, lean)
        m.egg(np.array([0, 9.55, back]) + r @ np.array([0, tall * 0.5, 0]), (0.2, tall * 0.62, 0.2), (0, 0, 0), r)
    v, f = clay(m, 0.095, 6, 3600, 0.1)
    out = Mesh()
    socket = np.array([0.74, 8.28, -1.5])

    def paint(v, n):
        c = fur(v, n, wet_from=5.6)
        # black stains running down from both eyes
        for side, strong in ((0.74, 1.0), (-0.74, 0.55)):
            run = np.exp(-((v[:, 0] - side - 0.12 * np.sin(v[:, 1] * 5)) / 0.24) ** 2) * ramp(8.35 - v[:, 1], 0, 0.3) * ramp(v[:, 1], 6.5, 7.9)
            c = mix(c, BLACK, strong * run * (v[:, 2] < -0.5))
        c = mix(c, BLACK, ramp(np.linalg.norm(v - socket, axis=1), 0.95, 0.6))
        stitch = seam(v, 0.0, 0.05) * (v[:, 2] > -0.9) * (0.5 + 0.5 * np.sign(np.sin(np.arctan2(v[:, 1] - 8, v[:, 2]) * 26)))
        return mix(c, BLACK, 0.85 * stitch)

    out.add(v, f, paint)
    return out


def bill(points, widths, thick, lift, top):
    """A duck bill: wide, flat and curled up at the sides, which makes the grin."""
    v, f = [], []
    cols, rows = 21, len(points)
    for surface in (1, -1):
        for (y, z), w in zip(points, widths):
            for j in range(cols):
                x = -1 + 2 * j / (cols - 1)
                bulge = (1 - x * x) ** 0.5
                v.append((x * w, y + surface * thick * bulge + lift * abs(x) ** 2.4, z + 0.3 * (1 - bulge)))
    for s in (0, 1):
        o = s * rows * cols
        for i in range(rows - 1):
            for j in range(cols - 1):
                q = (o + i * cols + j, o + i * cols + j + 1, o + (i + 1) * cols + j + 1, o + (i + 1) * cols + j)
                f.append(q if s == 0 else q[::-1])
    # close the front edge
    a, b = (rows - 1) * cols, 2 * rows * cols - cols
    for j in range(cols - 1):
        f.append((a + j, a + j + 1, b + j + 1, b + j))
    return v, f


def teeth(m, y, z, width, depth, down, count, seed):
    """Flat human-looking teeth along the edge of the bill."""
    rng = np.random.default_rng(seed)
    for i in range(count):
        t = -1 + 2 * (i + 0.5) / count
        if rng.random() < 0.1:
            continue
        x = t * width
        zz = z + depth * (1 - (1 - t * t) ** 0.5) * 1.15
        yy = y + 0.34 * abs(t) ** 2.4
        h = 0.3 + 0.1 * rng.random()
        shade = rng.random()
        color = mix((206, 190, 140), (120, 92, 50), shade * 0.8)
        m.box((width * 1.6 / count, h, 0.16), (x, yy + (-h / 2 if down else h / 2), zz), color,
              rot(rng.uniform(-6, 6), -t * 50, rng.uniform(-9, 9)), 0.05, 1)


def face():
    """The hard plastic parts of the head: bill, eyes, teeth."""
    m = Mesh()
    v, f = bill([(7.55, -1.1), (7.5, -1.55), (7.42, -2.0), (7.36, -2.4), (7.36, -2.72), (7.38, -2.9)],
                [1.25, 1.42, 1.5, 1.42, 1.15, 0.72], 0.24, 0.5, True)
    m.add(v, f, orange)
    for side in (-1, 1):
        m.egg((side * 0.3, 7.68, -2.0), (0.1, 0.07, 0.16), BLACK, seg=10, rings=6)
    teeth(m, 7.24, -2.72, 1.28, 1.35, True, 13, 3)
    m.egg((0, 7.2, -1.0), (1.2, 0.62, 0.95), (20, 8, 8), seg=18, rings=10)  # the dark inside of the mouth
    # left eye: still there, staring, with a tiny pupil
    c = np.array([-0.74, 8.3, -1.42])
    m.egg(c, (0.6, 0.64, 0.42), lambda v, n: mix((232, 226, 202), (150, 128, 80), ramp(fbm(v, 3, 3, 41), 0.45, 0.75)), seg=24, rings=14)
    m.egg(c + [0.1, -0.04, -0.37], (0.2, 0.2, 0.09), (150, 30, 20), seg=16, rings=8)
    m.egg(c + [0.1, -0.04, -0.42], (0.105, 0.105, 0.06), BLACK, seg=14, rings=8)
    # right eye: gone. Just a hole with torn threads.
    c = np.array([0.74, 8.3, -1.32])
    m.egg(c, (0.56, 0.6, 0.36), (6, 5, 5), seg=20, rings=12)
    m.torus(c + [0, 0, -0.12], 0.54, 0.1, lambda v, n: mix(MUSTARD, BLACK, ramp(fbm(v, 4, 3, 43), 0.3, 0.6)), rot(90), 22, 8)
    for x, length in ((-0.2, 0.9), (0.08, 1.35), (0.27, 0.6)):
        a = c + [x, -0.4, -0.25]
        m.rod(a, a + [0.05, -length, -0.12], 0.025, (60, 20, 18), 5, 0.012, 1)
    return m


def spark():
    """The small red light deep in the empty eye."""
    return Mesh().egg((0.74, 8.28, -1.66), (0.1, 0.1, 0.05), (255, 40, 25), seg=12, rings=8)


def jaw():
    m = Mesh()
    v, f = bill([(6.98, -0.95), (6.9, -1.45), (6.82, -1.9), (6.8, -2.3), (6.84, -2.6)], [1.1, 1.25, 1.3, 1.15, 0.7], 0.17, 0.42, False)
    m.add(v, f, orange)
    teeth(m, 6.93, -2.42, 1.08, 1.2, False, 11, 8)
    m.egg((0, 6.98, -1.6), (0.6, 0.13, 0.85), (92, 28, 34), seg=14, rings=8)
    return m


def arm(side):
    m = Mesh()
    for t in np.linspace(0, 1, 9):
        p = np.array([1.6, 5.7, 0]) * (1 - t) + np.array([2.5, 3.75, 0.1]) * t
        m.egg(p * [side, 1, 1], (0.58 - 0.12 * t,) * 3, (0, 0, 0), seg=14, rings=8)
    v, f = clay(m, 0.1, 6, 700, 0.12)
    return Mesh().add(v, f, fur)


def hand(side):
    """Forearm and a glove with fingers that are much too long."""
    m = Mesh()
    for t in np.linspace(0, 1, 9):
        p = np.array([2.48, 3.85, 0.1]) * (1 - t) + np.array([2.8, 2.15, -0.15]) * t
        m.egg(p * [side, 1, 1], (0.47 - 0.13 * t,) * 3, (0, 0, 0), seg=14, rings=8)
    v, f = clay(m, 0.095, 6, 650, 0.1)
    out = Mesh().add(v, f, fur)
    out.torus((side * 2.8, 2.2, -0.15), 0.36, 0.13, glove, rot(8, 0, side * -10), 18, 8)
    g = Mesh()
    palm = np.array([2.88, 1.75, -0.2])
    g.egg(palm * [side, 1, 1], (0.36, 0.5, 0.5), (0, 0, 0), seg=16, rings=10)
    for z, length, out_x in ((-0.5, 1.15, 0.05), (-0.18, 1.4, 0.12), (0.16, 1.25, 0.1)):
        for t in np.linspace(0, 1, 10):
            bend = np.array([out_x + 0.1 * np.sin(t * 3), -0.35 - t * length, z * (1 + 0.5 * t) - 0.12 * t * t])
            g.egg((palm + bend) * [side, 1, 1], (0.155 - 0.06 * t + 0.025 * (abs(t - 0.5) < 0.08),) * 3, (0, 0, 0), seg=10, rings=6)
    for t in np.linspace(0, 1, 7):
        g.egg((palm + [-0.28 - 0.12 * t, -0.1 - 0.75 * t, -0.35 - 0.25 * t]) * [side, 1, 1], (0.15 - 0.05 * t,) * 3, (0, 0, 0), seg=10, rings=6)
    v, f = clay(g, 0.05, 3, 1500, 0.03)
    return out.add(v, f, glove)


def leg(side):
    m = Mesh()
    for t in np.linspace(0, 1, 6):
        m.egg((side * (0.92 + 0.08 * t), 2.3 - 1.05 * t, 0.05 * t), (0.72 - 0.24 * t,) * 3, (0, 0, 0), seg=14, rings=8)
    v, f = clay(m, 0.1, 6, 500, 0.1)
    return Mesh().add(v, f, fur)


def foot(side):
    m = Mesh()
    for t in np.linspace(0, 1, 6):
        m.egg((side * 1.0, 1.2 - 0.85 * t, 0.05), (0.28,) * 3, (0, 0, 0), seg=12, rings=8)
    m.egg((side * 1.0, 0.3, 0.1), (0.55, 0.3, 0.6), (0, 0, 0))
    for x in (-0.62, 0, 0.62):
        for t in np.linspace(0, 1, 8):
            m.egg((side * 1.0 + x * t * 1.15, 0.27 - 0.09 * t, 0.1 - 1.95 * t * (1 - 0.06 * abs(x))), (0.3 - 0.07 * t, 0.2 - 0.05 * t, 0.3), (0, 0, 0), seg=12, rings=6)
    m.egg((side * 1.0, 0.17, -0.85), (0.75, 0.11, 0.85), (0, 0, 0))  # webbing
    v, f = clay(m, 0.07, 4, 1300, 0.04)
    v[:, 1] = np.maximum(v[:, 1], 0)
    return Mesh().add(v, f, orange)


def build():
    """piece name -> (joint, material, mesh)"""
    out = {
        "SoggyBody": ("Body", "Fabric", body()), "SoggyRing": ("Body", "SmoothPlastic", ring()),
        "SoggyHead": ("Head", "Fabric", head()), "SoggyFace": ("Head", "SmoothPlastic", face()),
        "SoggySpark": ("Head", "Neon", spark()), "SoggyJaw": ("Jaw", "SmoothPlastic", jaw()),
    }
    for side, s in ((-1, "L"), (1, "R")):
        out["SoggyArm" + s] = ("Arm" + s, "Fabric", arm(side))
        out["SoggyHand" + s] = ("Hand" + s, "Fabric", hand(side))
        out["SoggyLeg" + s] = ("Leg" + s, "Fabric", leg(side))
        out["SoggyFoot" + s] = ("Foot" + s, "SmoothPlastic", foot(side))
    return out
