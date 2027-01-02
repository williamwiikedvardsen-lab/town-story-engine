"""The Penguins: five identical costumes, as tall as you. They look sweet until the beak opens.

The same model is used for the plastic-looking ones that never move. Feet at Y = 0, looking along -Z.
"""
import numpy as np

from kit import Mesh, clay, fbm, mix, noise, ramp, rot

INK, SOFT, WHITE = (20, 23, 34), (44, 49, 64), (222, 220, 208)
STAIN, MUD, BLACK = (150, 126, 82), (50, 42, 32), (10, 10, 12)
ORANGE, RUSTY = (222, 128, 40), (126, 62, 28)

# joint name -> (parent, where it turns)
JOINTS = {
    "Body": (None, (0, 0.5, 0)),
    "Head": ("Body", (0, 4.05, 0)),
    "Jaw": ("Head", (0, 4.72, -0.85)),
    "FlipL": ("Body", (-1.32, 3.65, 0)), "FlipR": ("Body", (1.32, 3.65, 0)),
    "FootL": (None, (-0.62, 0.3, 0.1)), "FootR": (None, (0.62, 0.3, 0.1)),
}


def dirty(c, v, n, seed, low=1.0):
    c = mix(c, MUD, 0.8 * ramp(low + 1.5 * (fbm(v, 1.0, 3, seed) - 0.5) - v[:, 1], -0.5, 1.1))
    c = mix(c, MUD, 0.55 * ramp(fbm(v, 1.5, 4, seed + 1), 0.53, 0.74))
    return c * (0.85 + 0.3 * noise(v, 7, seed + 2))[:, None]


def plush(v, n):
    c = mix(INK, SOFT, ramp(fbm(v, 1.3, 4, 501), 0.42, 0.75))
    return dirty(c, v, n, 502)


def body():
    m = Mesh()
    m.egg((0, 2.0, 0), (1.62, 1.75, 1.45), (0, 0, 0))
    m.egg((0, 3.2, 0), (1.28, 1.35, 1.12), (0, 0, 0))
    m.egg((0, 4.1, 0), (0.95, 0.6, 0.9), (0, 0, 0))
    m.egg((0, 0.75, 1.35), (0.55, 0.3, 0.75), (0, 0, 0), rot(28))  # tail
    for side in (-1, 1):
        m.egg((side * 0.62, 0.75, 0), (0.62, 0.55, 0.7), (0, 0, 0))
    v, f = clay(m, 0.105, 7, 1700, 0.1)

    def paint(v, n):
        c = plush(v, n)
        belly = ramp(1 - ((v[:, 0] / 1.2) ** 2 + ((v[:, 1] - 2.35) / 1.75) ** 2), 0, 0.16) * (v[:, 2] < -0.2)
        w = mix(WHITE, STAIN, 0.85 * ramp(fbm(v, 1.0, 4, 510), 0.42, 0.68))
        w = mix(w, (96, 70, 44), 0.8 * ramp(fbm(v * [2.4, 0.4, 2.4], 1, 3, 511), 0.54, 0.72))
        return mix(c, dirty(w, v, n, 512, 1.2), belly)

    return Mesh().add(v, f, paint)


EYES = ((-0.47, 5.2, -0.98, 0.37), (0.47, 5.17, -0.98, 0.35))


def head():
    m = Mesh()
    m.egg((0, 5.05, 0), (1.28, 1.14, 1.2), (0, 0, 0))
    for side in (-1, 1):
        m.egg((side * 0.55, 4.7, -0.5), (0.68, 0.55, 0.66), (0, 0, 0))  # cheeks
    v, f = clay(m, 0.085, 6, 1900, 0.06)

    def paint(v, n):
        c = plush(v, n)
        mask = np.zeros(len(v))
        for side in (-1, 1):
            mask = np.maximum(mask, ramp(1 - ((v[:, 0] - side * 0.47) / 0.6) ** 2 - ((v[:, 1] - 5.0) / 0.78) ** 2, 0, 0.2))
        mask *= v[:, 2] < -0.3
        w = mix(WHITE, STAIN, 0.8 * ramp(fbm(v, 1.5, 4, 520), 0.42, 0.7))
        for x, y, _, _ in EYES:  # black runs under the eyes
            run = np.exp(-((v[:, 0] - x - 0.05 * np.sin(v[:, 1] * 9)) / 0.13) ** 2) * ramp(y - 0.2 - v[:, 1], 0, 0.2) * ramp(v[:, 1], 4.1, 4.7)
            w = mix(w, (34, 30, 30), 0.85 * run)
        c = mix(c, w, mask)
        cheek = ramp(1 - ((np.abs(v[:, 0]) - 1.1) / 0.5) ** 2 - ((v[:, 1] - 4.75) / 0.45) ** 2 - ((v[:, 2] + 0.25) / 0.5) ** 2, 0, 0.5)
        return mix(c, mix((222, 158, 48), MUD, 0.5 * ramp(fbm(v, 2, 3, 521), 0.4, 0.7)), 0.9 * cheek)

    out = Mesh().add(v, f, paint)
    return out


def beak(y0, drop, long, wide, thick, up, seed):
    """Half a beak. up = the top half. Its inside is raw and red."""
    rows, cols = 7, 13
    v, f = [], []
    for s in (1, -1):
        for i in range(rows):
            t = i / (rows - 1)
            w = wide * (1 - t ** 1.6) ** 0.62 + 0.015
            y = y0 - drop * t * t
            for j in range(cols):
                x = -1 + 2 * j / (cols - 1)
                bulge = (1 - x * x) ** 0.5
                high = thick * (1 - t) ** 0.6 * bulge
                if (s > 0) == up:
                    v.append((x * w, y + (high if up else -high), -0.95 - long * t))
                else:  # the inside is a bit hollow
                    v.append((x * w * 0.97, y + (0.35 * high if up else -0.35 * high), -0.95 - long * t * 0.985))
    for s in (0, 1):
        o = s * rows * cols
        for i in range(rows - 1):
            for j in range(cols - 1):
                q = (o + i * cols + j, o + i * cols + j + 1, o + (i + 1) * cols + j + 1, o + (i + 1) * cols + j)
                f.append(q if s == 0 else q[::-1])

    def paint(v, n):
        c = mix(ORANGE, RUSTY, ramp(fbm(v, 1.8, 4, seed), 0.38, 0.72))
        c = mix(c, MUD, 0.8 * ramp(fbm(v, 2.6, 3, seed + 1), 0.52, 0.72))
        return mix(c, (116, 24, 30), ramp(-n[:, 1] if up else n[:, 1], 0.1, 0.5))
    return v, f, paint


def spikes(m, rows, y, down, wide, long, seed):
    """Real penguins have rows of these inside their mouths. All of them point to the throat."""
    rng = np.random.default_rng(seed)
    for i in range(rows):
        t = (i + 0.4) / rows
        w = wide * (1 - t ** 1.6) ** 0.62 * 0.78
        count = max(2, int(round(w / 0.085)))
        for j in range(count):
            x = -w + 2 * w * (j + 0.5) / count + rng.uniform(-0.02, 0.02)
            s = rng.uniform(0.15, 0.25)
            r = rot((180 + rng.uniform(-48, -25)) if down else rng.uniform(25, 48), 0, rng.uniform(-10, 10))
            m.lathe([(0.001, -0.02), (0.045, 0.0), (0.001, s)], (x, y, -1.0 - long * t), mix((226, 206, 176), (176, 120, 96), rng.random()), 5, r)


def face():
    """The hard parts of the head: big glassy eyes, the upper beak, and what is behind it."""
    m = Mesh()
    v, f, paint = beak(4.74, 0.2, 1.12, 0.62, 0.3, True, 530)
    m.add(v, f, paint)
    spikes(m, 6, 4.76, True, 0.6, 0.92, 7)
    m.egg((0, 4.66, -0.84), (0.6, 0.36, 0.34), lambda v, n: mix((92, 16, 22), (22, 4, 6), ramp(-v[:, 2], 0.8, 1.2)), seg=18, rings=10)
    for k, (x, y, z, big) in enumerate(EYES):
        m.egg((x, y, z), (big, big * 1.08, big * 0.7), lambda v, n: mix((232, 230, 218), (168, 140, 96), 0.8 * ramp(fbm(v, 3, 3, 540 + k), 0.45, 0.7)), seg=18, rings=12)
        look = (0.05, -0.02) if k == 0 else (-0.02, 0.05)  # the eyes don't quite agree
        m.egg((x + look[0], y + look[1], z - big * 0.56), (0.15, 0.16, 0.1), BLACK, seg=14, rings=8)
        m.torus((x, y, z + 0.03), big * 1.02, 0.065, (22, 22, 28), rot(90), 18, 6)
    return m


def spark():
    """A tiny glint in each eye. The ones that never move don't have it."""
    m = Mesh()
    for k, (x, y, z, big) in enumerate(EYES):
        look = (0.05, -0.02) if k == 0 else (-0.02, 0.05)
        m.egg((x + look[0] + 0.045, y + look[1] + 0.06, z - big * 0.56 - 0.095), (0.034, 0.038, 0.02), (226, 244, 255), seg=8, rings=6)
    return m


def jaw():
    m = Mesh()
    v, f, paint = beak(4.68, 0.1, 0.96, 0.56, 0.24, False, 550)
    m.add(v, f, paint)
    spikes(m, 5, 4.63, False, 0.5, 0.78, 8)
    m.egg((0, 4.66, -1.25), (0.2, 0.07, 0.48), (168, 54, 62), seg=10, rings=6)
    return m


def flipper(side):
    m = Mesh()
    for t in np.linspace(0, 1, 9):
        m.egg((side * (1.36 + 0.42 * t ** 1.3), 3.6 - 2.05 * t, 0.04 * t), (0.21 - 0.08 * t, 0.32, 0.5 * (1 - 0.55 * t ** 2)), (0, 0, 0), seg=12, rings=8)
    v, f = clay(m, 0.08, 4, 420, 0.05)

    def paint(v, n):
        inside = ramp(-side * n[:, 0], 0.2, 0.6)
        return mix(plush(v, n), dirty(mix(WHITE, STAIN, ramp(fbm(v, 1.5, 3, 560), 0.4, 0.7)), v, n, 561), 0.85 * inside)

    return Mesh().add(v, f, paint)


def foot(side):
    m = Mesh()
    m.egg((side * 0.62, 0.3, 0.05), (0.42, 0.3, 0.5), (0, 0, 0))
    for turn in (-26, 0, 26):
        d = np.array([np.sin(np.radians(turn)), 0, -np.cos(np.radians(turn))])
        for t in np.linspace(0.3, 1, 4):
            m.egg(np.array([side * 0.62, 0.2, 0]) + d * t * 1.05, (0.2, 0.19, 0.2), (0, 0, 0), seg=10, rings=6)
    v, f = clay(m, 0.08, 3, 420, 0.03)
    v[:, 1] = np.maximum(v[:, 1], 0.02)

    def paint(v, n):
        c = mix(ORANGE, RUSTY, ramp(fbm(v, 1.6, 4, 570), 0.36, 0.7))
        return mix(c, MUD, 0.85 * ramp(fbm(v, 2, 4, 571), 0.46, 0.68))

    return Mesh().add(v, f, paint)


def knit(v, n):
    """Almost white, because the game gives every penguin its own color."""
    c = mix((236, 236, 236), (150, 146, 140), ramp(fbm(v, 1.7, 4, 580), 0.4, 0.7))
    c = c * (0.82 + 0.18 * np.sign(np.sin(v[:, 1] * 30 + 6 * np.arctan2(v[:, 2], v[:, 0]))))[:, None]
    return mix(c, (70, 58, 44), 0.75 * ramp(fbm(v, 1.3, 4, 581), 0.52, 0.72))


def scarf():
    m = Mesh()
    m.torus((0, 4.02, -0.02), 1.0, 0.27, knit, rot(7, 0, 3), 26, 9)
    for k in range(6):  # the loose end, hanging down the front
        m.box((0.5, 0.36, 0.13), (-0.62 - 0.05 * k, 3.78 - 0.31 * k, -1.14 - 0.1 * np.sin(k * 0.55)), knit, rot(4 * k - 8, 14, 7), 0.04, 1)
    return m


def hat():
    m = Mesh()
    r, at = rot(-5, 0, 9), (-0.05, 5.72, 0.05)
    m.torus(at, 0.96, 0.17, knit, r, 24, 8)
    m.lathe([(0.98, 0.05), (0.93, 0.35), (0.72, 0.7), (0.38, 0.95), (0.001, 1.02)], at, knit, 20, r)
    m.egg(np.array(at) + r @ np.array([0, 1.18, 0]), (0.3, 0.3, 0.3), knit, seg=12, rings=8)
    return m


def build():
    """piece name -> (joint, material, mesh)"""
    out = {
        "PenguinBody": ("Body", "Fabric", body()), "PenguinHead": ("Head", "Fabric", head()), "PenguinFace": ("Head", "SmoothPlastic", face()),
        "PenguinSpark": ("Head", "Neon", spark()), "PenguinJaw": ("Jaw", "SmoothPlastic", jaw()),
        "PenguinScarf": ("Body", "Fabric", scarf()), "PenguinHat": ("Head", "Fabric", hat()),
    }
    for side, s in ((-1, "L"), (1, "R")):
        out["PenguinFlip" + s] = ("Flip" + s, "Fabric", flipper(side))
        out["PenguinFoot" + s] = ("Foot" + s, "SmoothPlastic", foot(side))
    return out
