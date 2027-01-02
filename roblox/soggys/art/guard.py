"""The Lifeguard: a huge old walrus costume in a lifeguard's shirt. His eyes are sewn shut. He hears everything."""
import math

import numpy as np

from kit import Mesh, clay, fbm, mix, noise, ramp, rot

HIDE, DARK, PALE = (134, 104, 88), (78, 60, 54), (168, 142, 122)
MOLD, MUD, BLACK = (58, 64, 46), (48, 38, 30), (12, 11, 12)
RED, WHITE, NAVY = (178, 44, 38), (206, 198, 180), (34, 42, 62)
IVORY, IRON = (214, 198, 150), (112, 112, 110)

JOINTS = {
    "Body": (None, (0, 3.6, 0)),
    "Head": ("Body", (0, 8.0, -0.6)),
    "Jaw": ("Head", (0, 7.95, -1.3)),
    "ArmL": ("Body", (-2.45, 7.0, 0)), "ArmR": ("Body", (2.45, 7.0, 0)),
    "HandL": ("ArmL", (-3.45, 4.6, -0.1)), "HandR": ("ArmR", (3.45, 4.6, -0.1)),
    "Hook": ("HandR", (3.8, 2.3, -0.45)),
    "LegL": ("Body", (-1.35, 3.0, 0)), "LegR": ("Body", (1.35, 3.0, 0)),
    "FootL": ("LegL", (-1.45, 1.2, 0)), "FootR": ("LegR", (1.45, 1.2, 0)),
}


def hide(v, n, base=HIDE):
    """Old grey-brown plush with bald spots, folds and black damp."""
    c = mix(base, DARK, ramp(fbm(v, 0.7, 4, 701), 0.4, 0.7))
    c = mix(c, PALE, 0.5 * ramp(fbm(v, 1.3, 4, 702), 0.56, 0.72))
    c = mix(c, MOLD, 0.8 * ramp(2.6 + 2 * (fbm(v, 0.7, 3, 703) - 0.5) - v[:, 1], -0.6, 2))
    c = mix(c, MUD, 0.8 * ramp(fbm(v, 1.2, 4, 704), 0.54, 0.74))
    runs = fbm(v * [2.6, 0.3, 2.6], 1.0, 3, 705)
    c = mix(c, (30, 26, 24), 0.7 * ramp(runs, 0.55, 0.75) * ramp(np.abs(n[:, 1]), 0.9, 0.3))
    return c * (0.84 + 0.3 * noise(v, 6, 706))[:, None]


def body():
    m = Mesh()
    m.egg((0, 4.7, -0.35), (2.95, 2.6, 2.65), (0, 0, 0))
    m.egg((0, 6.6, 0.1), (2.55, 1.7, 1.9), (0, 0, 0))
    m.egg((0, 7.6, -0.1), (1.8, 1.25, 1.5), (0, 0, 0))
    for side in (-1, 1):
        m.egg((side * 2.25, 6.85, 0), (1.05, 0.95, 1.05), (0, 0, 0))
        m.egg((side * 1.3, 3.2, 0), (1.35, 1.15, 1.5), (0, 0, 0))
    v, f = clay(m, 0.15, 8, 4600, 0.2)

    def paint(v, n):
        x, y, z = v.T
        skin = hide(v, n)
        cloth = mix(RED, (110, 30, 28), ramp(fbm(v, 0.6, 4, 711), 0.4, 0.7))
        cloth = mix(cloth, (196, 120, 104), 0.5 * ramp(fbm(v, 1.1, 3, 712), 0.58, 0.75))  # bleached by the sun
        hem = 3.9 + 0.35 * fbm(v, 1.3, 3, 713)
        ax = np.abs(x)
        neck = 6.75 + 1.5 * ramp(ax, 0.75, 1.15)
        edge = np.minimum(np.minimum(y - hem, neck - y), np.where(y > 5.9, 2.0 + 0.5 * (7.4 - y) - ax, 9))
        c = np.where((edge > 0)[:, None], cloth, skin)
        c = np.where(((edge > 0) & (edge < 0.16))[:, None], WHITE, c)
        cross = (np.maximum(ax / 1.0, np.abs(y - 5.55) / 0.34) < 1) | (np.maximum(ax / 0.34, np.abs(y - 5.55) / 1.0) < 1)
        c = np.where((cross & (np.abs(z) > 0.8))[:, None], WHITE, c)
        shorts = mix(NAVY, (20, 24, 34), ramp(fbm(v, 0.9, 3, 714), 0.4, 0.7))
        c = np.where((y < hem - 0.25)[:, None], shorts, c)
        dirty = 0.85 * ramp(fbm(v, 0.9, 4, 715), 0.5, 0.72)
        c = mix(c, (44, 34, 28), dirty)
        belly = np.exp(-((ax / 1.3) ** 2 + ((y - 4.5) / 0.8) ** 2)) * (z < -1.5)
        return mix(c, (36, 20, 18), 0.7 * belly)  # something dripped there

    return Mesh().add(v, f, paint)


def whistle():
    """A whistle on a string around his neck."""
    m = Mesh()
    points = [np.array([1.75 * math.sin(a), 7.35 - 1.15 * (0.5 - 0.5 * math.cos(a)) ** 1 * (1 if abs(a) < 9 else 0) + 0.55, 0.0]) for a in np.linspace(-2.4, 2.4, 15)]
    for p in points:
        front = 1 - abs(p[0]) / 1.9
        p[2] = -1.25 - 1.55 * max(0, front)
        p[1] = 8.15 - 2.0 * max(0, front) ** 0.8
    for a, b in zip(points, points[1:]):
        m.rod(a, b, 0.055, (190, 180, 150), 6)
    at = np.array([0, 5.95, -3.05])
    m.lathe([(0.001, -0.24), (0.36, -0.24), (0.36, 0.24), (0.001, 0.24)], at, lambda v, n: mix((196, 168, 84), (96, 70, 40), ramp(fbm(v, 3, 3, 720), 0.4, 0.7)), 16, rot(0, 0, 90))
    m.box((0.36, 0.3, 0.7), at + [0, 0.2, -0.35], (170, 142, 70), bevel=0.05, cell=1)
    return m


def head():
    m = Mesh()
    m.egg((0, 8.85, -1.0), (1.8, 1.55, 1.75), (0, 0, 0))
    m.egg((0, 9.2, -0.4), (1.6, 1.25, 1.5), (0, 0, 0))
    for side in (-1, 1):
        m.egg((side * 0.68, 8.3, -2.35), (0.98, 0.78, 0.85), (0, 0, 0))  # the puffy lips the whiskers grow from
        m.egg((side * 0.85, 9.62, -2.0), (0.72, 0.42, 0.5), (0, 0, 0), rot(0, 0, side * -14))  # heavy brows
        m.egg((side * 1.35, 7.9, -0.9), (0.75, 0.7, 1.0), (0, 0, 0))  # jowls
    v, f = clay(m, 0.12, 6, 4200, 0.13)

    def paint(v, n):
        c = hide(v, n, (142, 112, 96))
        front = v[:, 2] < -1.0
        for side in (-1, 1):
            far = np.linalg.norm((v - [side * 0.82, 9.1, -2.45]) / [1, 0.62, 1], axis=1)
            c = mix(c, (38, 24, 24), 0.9 * ramp(far, 0.72, 0.34))  # the sunken eyes
            run = np.exp(-((v[:, 0] - side * 0.92 - 0.1 * np.sin(v[:, 1] * 4)) / 0.2) ** 2) * ramp(9.1 - v[:, 1], 0, 0.3) * ramp(v[:, 1], 7.3, 8.6)
            c = mix(c, BLACK, 0.85 * run * front)
        seam = np.exp(-(v[:, 0] / 0.05) ** 2) * (v[:, 2] > -1.6) * (0.5 + 0.5 * np.sign(np.sin(np.arctan2(v[:, 1] - 8.8, v[:, 2]) * 24)))
        return mix(c, BLACK, 0.85 * seam)

    return Mesh().add(v, f, paint)


def face():
    """Tusks, whiskers, the nose and the stitches that keep his eyes shut."""
    m = Mesh()
    ivory = lambda v, n: mix(mix(IVORY, (150, 112, 62), ramp(fbm(v, 1.6, 4, 731), 0.4, 0.7)), (52, 36, 26), ramp(v[:, 1], 7.3, 7.9) * 0.8)
    for side in (-1, 1):
        long = 1.0 if side < 0 else 0.62  # the right one is broken off
        t = np.linspace(0, long, 9)
        line = [np.array([side * (0.7 + 0.16 * math.sin(k * 2.6)), 8.0 - 3.1 * k, -2.75 - 0.55 * math.sin(k * 2.4)]) for k in t]
        for i in range(8):  # (the pieces overlap a little, so you see no gaps)
            r0, r1 = 0.3 * (1 - 0.82 * t[i] ** 1.5), 0.3 * (1 - 0.82 * min(1, t[i + 1] + 0.03) ** 1.5)
            m.rod(line[i], line[i + 1] + (line[i + 1] - line[i]) * (0.16 if i < 7 else 0), r0, ivory, 14, r1, 9, i in (0, 7))
        rng = np.random.default_rng(50 + side)
        for _ in range(20):  # whiskers: long old bristles that hang down in a bow
            at = np.array([side * rng.uniform(0.35, 1.5), rng.uniform(7.8, 8.5), 0])
            at[2] = -2.35 - 0.8 * math.sqrt(max(0, 1 - ((abs(at[0]) - 0.68) / 1.0) ** 2 - ((at[1] - 8.3) / 0.8) ** 2))
            out = np.array([side * (0.15 + 0.55 * abs(at[0])), rng.uniform(-0.1, 0.12), -rng.uniform(0.3, 0.6)])
            long, fall = rng.uniform(0.7, 1.35), rng.uniform(0.5, 1.0)
            line = [at + out * long * q - [0, fall * long * q * q, 0] for q in np.linspace(0, 1, 6)]
            for k in range(5):
                m.rod(line[k], line[k + 1], 0.021 * (1 - k * 0.17), (176, 164, 138), 4, 0.021 * (0.83 - k * 0.17), 9, False)
        # the eye: a dark slit and thick thread going through it
        c = np.array([side * 0.84, 9.08, -2.4])
        lean = rot(0, side * -20, side * -7)
        m.egg(c - [0, 0.1, 0.06], (0.62, 0.17, 0.24), BLACK, lean, 16, 8)
        for k in range(5):
            x = (k - 2) * 0.2
            m.rod(c + lean @ np.array([x - 0.1, 0.13, -0.24]), c + lean @ np.array([x + 0.1, -0.38, -0.44]), 0.035, (136, 30, 26), 6)
            m.rod(c + lean @ np.array([x + 0.1, 0.13, -0.24]), c + lean @ np.array([x - 0.1, -0.38, -0.44]), 0.035, (136, 30, 26), 6)
        m.rod(c + lean @ np.array([0.42 * side, -0.2, -0.1]), c + lean @ np.array([0.5 * side, -1.0, -0.12]), 0.03, (120, 26, 24), 5, 0.015, 9)
    m.egg((0, 8.92, -3.02), (0.44, 0.27, 0.26), (26, 20, 20), seg=16, rings=10)
    m.egg((0, 9.07, -2.92), (0.37, 0.2, 0.26), lambda v, n: mix((222, 220, 210), (120, 104, 92), ramp(fbm(v, 3, 3, 733), 0.45, 0.7)), seg=14, rings=8)  # sunscreen, 25 years old
    m.egg((0, 7.95, -1.5), (1.15, 0.62, 1.0), (24, 8, 9), seg=18, rings=10)  # the dark inside of the mouth
    return m


def jaw():
    m = Mesh()
    m.egg((0, 7.35, -1.7), (1.25, 0.42, 1.15), (0, 0, 0))
    m.egg((0, 7.2, -2.3), (0.75, 0.38, 0.6), (0, 0, 0))
    v, f = clay(m, 0.09, 5, 1100, 0.08)
    out = Mesh().add(v, f, lambda v, n: np.where((n[:, 1] > 0.6)[:, None], (52, 16, 20), hide(v, n)))
    rng = np.random.default_rng(8)
    for k in range(9):  # small brown teeth
        a = math.radians(-64 + k * 16)
        p = np.array([1.02 * math.sin(a), 7.8, -1.75 - 0.98 * math.cos(a)])
        h = rng.uniform(0.22, 0.38)
        out.box((0.22, h, 0.15), p + [0, h / 2 - 0.14, 0], mix(IVORY, (104, 72, 40), rng.uniform(0.2, 0.9)), rot(rng.uniform(-10, 10), -math.degrees(a), rng.uniform(-10, 10)), 0.04, 1)
    out.egg((0, 7.78, -1.95), (0.55, 0.14, 0.75), (122, 44, 48), seg=12, rings=8)
    return out


def arm(side):
    m = Mesh()
    for t in np.linspace(0, 1, 10):
        p = np.array([2.45, 6.95, 0]) * (1 - t) + np.array([3.5, 4.5, -0.1]) * t
        m.egg(p * [side, 1, 1], (0.92 - 0.18 * t + 0.1 * math.sin(t * 3.1),) * 3, (0, 0, 0), seg=14, rings=8)
    v, f = clay(m, 0.13, 6, 800, 0.16)
    return Mesh().add(v, f, hide)


def hand(side):
    m = Mesh()
    for t in np.linspace(0, 1, 9):
        p = np.array([3.45, 4.6, -0.1]) * (1 - t) + np.array([3.8, 2.75, -0.45]) * t
        m.egg(p * [side, 1, 1], (0.76 - 0.2 * t,) * 3, (0, 0, 0), seg=14, rings=8)
    palm = np.array([3.85, 2.3, -0.5])
    m.egg(palm * [side, 1, 1], (0.52, 0.7, 0.72), (0, 0, 0), seg=16, rings=10)
    for z, length in ((-0.62, 1.15), (-0.22, 1.4), (0.18, 1.35), (0.55, 1.05)):  # fingers, half closed
        for t in np.linspace(0, 1, 9):
            p = palm + [0.12 - 0.75 * t * t, -0.45 - length * t * (1 - 0.25 * t), z * (1 + 0.25 * t)]
            m.egg(p * [side, 1, 1], (0.24 - 0.09 * t,) * 3, (0, 0, 0), seg=10, rings=6)
    for t in np.linspace(0, 1, 7):
        m.egg((palm + [-0.35 - 0.2 * t, 0.1 - 0.75 * t, -0.65 - 0.2 * t]) * [side, 1, 1], (0.23 - 0.07 * t,) * 3, (0, 0, 0), seg=10, rings=6)
    v, f = clay(m, 0.08, 4, 1900, 0.07)
    nails = lambda v, n: mix(hide(v, n), (30, 24, 22), ramp(1.1 - v[:, 1], 0, 0.45))
    out = Mesh().add(v, f, nails)
    out.torus((side * 3.72, 3.1, -0.38), 0.6, 0.12, lambda v, n: mix((196, 190, 172), (80, 66, 52), ramp(fbm(v, 2, 3, 741), 0.4, 0.7)), rot(10, 0, side * 10), 18, 6)
    return out


def hook():
    """The long rescue hook. Lifeguards pull people out of the water with it."""
    m = Mesh()
    pole = lambda v, n: np.where((np.floor(v[:, 1] / 1.3) % 2 == 0)[:, None], mix((190, 52, 42), (70, 30, 26), ramp(fbm(v, 1.2, 4, 751), 0.42, 0.7)), mix((196, 190, 172), (84, 70, 54), ramp(fbm(v, 1.2, 4, 752), 0.42, 0.7)))
    iron = lambda v, n: mix(IRON, (110, 54, 32), ramp(fbm(v, 1.6, 4, 753), 0.42, 0.64))
    x, z = 3.8, -0.45
    m.rod((x, 4.6, z), (x, -6.4, z), 0.15, pole, 8, step=0.65)
    m.rod((x, -6.2, z), (x, -7.6, z), 0.2, iron, 8)
    a = np.radians(np.linspace(180, 395, 13))
    line = [np.array([x + 1.25 + 1.25 * math.cos(k), -7.6 + 1.5 * math.sin(k), z]) for k in a]
    for i in range(12):
        m.rod(line[i], line[i + 1], 0.2 - 0.01 * i, iron, 8, 0.2 - 0.01 * (i + 1), 9, i in (0, 11))
    return m


def leg(side):
    m = Mesh()
    for t in np.linspace(0, 1, 7):
        m.egg((side * (1.35 + 0.1 * t), 3.0 - 1.8 * t, 0), (1.12 - 0.22 * t,) * 3, (0, 0, 0), seg=14, rings=8)
    v, f = clay(m, 0.13, 6, 700, 0.12)
    shorts = lambda v, n: np.where((v[:, 1] > 1.95 + 0.2 * np.sin(v[:, 0] * 5))[:, None], mix(NAVY, (18, 20, 30), ramp(fbm(v, 0.9, 3, 714), 0.4, 0.7)), hide(v, n))
    return Mesh().add(v, f, shorts)


def foot(side):
    m = Mesh()
    m.egg((side * 1.45, 1.0, 0), (0.85, 0.85, 0.9), (0, 0, 0))
    m.egg((side * 1.5, 0.45, -0.7), (1.05, 0.5, 1.5), (0, 0, 0))
    for x in (-0.62, -0.05, 0.52):
        m.egg((side * 1.5 + x, 0.36, -2.0), (0.34, 0.33, 0.5), (0, 0, 0), seg=12, rings=8)
    v, f = clay(m, 0.1, 5, 1100, 0.08)
    v[:, 1] = np.maximum(v[:, 1], 0)
    return Mesh().add(v, f, hide)


def build():
    out = {"GuardBody": ("Body", "Fabric", body()), "GuardWhistle": ("Body", "Metal", whistle()), "GuardHead": ("Head", "Fabric", head()),
           "GuardFace": ("Head", "SmoothPlastic", face()), "GuardJaw": ("Jaw", "Fabric", jaw()), "GuardHook": ("Hook", "Metal", hook())}
    for side, s in ((-1, "L"), (1, "R")):
        out["GuardArm" + s] = ("Arm" + s, "Fabric", arm(side))
        out["GuardHand" + s] = ("Hand" + s, "Fabric", hand(side))
        out["GuardLeg" + s] = ("Leg" + s, "Fabric", leg(side))
        out["GuardFoot" + s] = ("Foot" + s, "Fabric", foot(side))
    return out
