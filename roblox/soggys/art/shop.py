"""The gift shop in the lobby, and the swim rings you can buy there."""
import math

import numpy as np

import lobby
from kit import Mesh, fbm, mix, noise, ramp, rot
from park import CORAL, CREAM, FONT, GRIME, MOSS, RUST, SOOT, TEAL, YELLOW, models, old_steel, steel, weathered

AT = (-150, 36, 23)  # x, z, turn. The open side looks to -Z (before turning).
WIDE, DEEP = 8.0, 3.6
DOLLS = [(-11.4, 0.4, -4), (-15.0, 0.9, 6), (-18.8, 0.3, 12)]  # the costumes stand here: x, z, turn
KEEPER = (1.6, 0.4)  # the shopkeeper's place behind the counter
flag = {"lobby": True, "only_copies": True}


def spot(x, z):
    """From the shop's own corner of the world to the real one."""
    p = rot(0, AT[2], 0) @ np.array([x, 0, z], float)
    return AT[0] + p[0], AT[1] + p[2]


def stamp(m, other, at, r=None, scale=1.0):
    v, f, c = other.arrays()
    m.add(v * scale, f, lambda _v, _n: c, r, at)


def donut():
    m = Mesh()
    dough = lambda v, n: mix(mix((206, 152, 88), (160, 104, 56), ramp(fbm(v, 1.1, 4, 1000), 0.4, 0.7)), (232, 190, 128), 0.7 * ramp(0.16 - np.abs(v[:, 1] + 0.05), 0, 0.12))
    m.torus((0, 0, 0), 1.72, 0.52, dough, None, 40, 14)
    v, f, k, n = [], [], 15, 64
    for i in range(n):  # the icing runs down a bit, everywhere a little different
        a = 2 * math.pi * i / n
        drip = 0.28 * math.sin(a * 5) + 0.2 * math.sin(a * 9 + 1)
        for j in range(k):
            b = math.radians(-14 - 22 * drip + (208 + 44 * drip) * j / (k - 1))
            small = 0.565 + (0.0 if 0 < j < k - 1 else -0.07)
            v.append(((1.72 + small * math.cos(b)) * math.cos(a), small * math.sin(b), (1.72 + small * math.cos(b)) * math.sin(a)))
            if j < k - 1:
                i2 = (i + 1) % n
                f.append((i * k + j, i * k + j + 1, i2 * k + j + 1, i2 * k + j))
    m.add(v, f, lambda v, n: mix((240, 120, 172), (206, 82, 140), ramp(fbm(v, 0.9, 4, 1001), 0.42, 0.7)))
    rng = np.random.default_rng(90)
    for _ in range(70):
        a, b = rng.uniform(0, 2 * math.pi), math.radians(rng.uniform(12, 168))
        p = np.array([(1.72 + 0.575 * math.cos(b)) * math.cos(a), 0.575 * math.sin(b), (1.72 + 0.575 * math.cos(b)) * math.sin(a)])
        way = np.cross([math.cos(b) * math.cos(a), math.sin(b), math.cos(b) * math.sin(a)], rng.normal(size=3))
        way = way / np.linalg.norm(way) * 0.1
        m.rod(p - way, p + way, 0.035, ((250, 240, 120), (110, 210, 240), (250, 250, 245), (130, 220, 130), (250, 150, 70))[rng.integers(5)], 5)
    return m


def melon():
    m = Mesh()

    def paint(v, n):
        a = np.degrees(np.arctan2(v[:, 2], v[:, 0]))
        far = np.hypot(v[:, 0], v[:, 2])
        rind = np.where(((a + 6 * np.sin(v[:, 1] * 9 + a * 0.2)) % 24 < 10)[:, None], (30, 84, 44), (96, 160, 72))
        flesh = mix((226, 62, 66), (196, 40, 52), ramp(fbm(v, 1.4, 3, 1010), 0.4, 0.7))
        up = ramp(v[:, 1], 0.17, 0.21) * ramp(2.1 - far, 0, 0.03)
        c = mix(rind, (224, 232, 196), ramp(v[:, 1], 0.1, 0.16) * ramp(2.17 - far, 0, 0.03))
        return mix(mix(c, flesh, up), GRIME, 0.25 * ramp(fbm(v, 1.3, 4, 1011), 0.5, 0.75))

    m.torus((0, 0, 0), 1.72, 0.54, paint, None, 72, 26)
    rng = np.random.default_rng(91)
    for i in range(34):
        a, r = 2 * math.pi * (i + rng.uniform(-0.3, 0.3)) / 34, rng.uniform(1.5, 1.95)
        y = math.sqrt(max(0, 0.54 ** 2 - (r - 1.72) ** 2))
        m.egg((r * math.cos(a), y, r * math.sin(a)), (0.045, 0.03, 0.085), (34, 22, 20), rot(0, 90 - math.degrees(a) + rng.uniform(-20, 20), 0), 8, 5)
    return m


def croc():
    m = Mesh()
    skin = lambda v, n: mix(mix((74, 130, 62), (44, 92, 48), ramp(fbm(v, 1.2, 4, 1020), 0.42, 0.68)), (196, 196, 120), 0.9 * ramp(-v[:, 1], 0.2, 0.42))
    m.torus((0, 0, 0), 1.72, 0.5, skin, None, 40, 14)
    for i in range(15):  # spikes along the back
        a = math.radians(-90 + 38 + i * 284 / 14)
        p = np.array([1.72 * math.cos(a), 0.42, 1.72 * math.sin(a)])
        m.lathe([(0.17, 0), (0.09, 0.2), (0.001, 0.36)], p, (118, 168, 66), 6)
    # his head lies on the front of the ring (-Z)
    m.egg((0, 0.34, -2.0), (0.72, 0.52, 0.72), skin, seg=18, rings=12)
    m.egg((0, 0.3, -2.75), (0.5, 0.26, 0.82), skin, seg=18, rings=10)
    m.egg((0, 0.06, -2.7), (0.46, 0.17, 0.78), lambda v, n: mix((196, 190, 120), (150, 140, 84), noise(v, 3, 1021)), seg=18, rings=8)
    for side in (-1, 1):
        m.egg((side * 0.36, 0.84, -2.0), (0.24, 0.26, 0.24), skin, seg=12, rings=8)
        m.egg((side * 0.38, 0.88, -2.14), (0.17, 0.19, 0.15), (240, 226, 150), seg=12, rings=8)
        m.egg((side * 0.38, 0.88, -2.275), (0.045, 0.14, 0.04), (18, 18, 16), seg=8, rings=6)
        m.egg((side * 0.16, 0.52, -3.34), (0.1, 0.08, 0.1), (48, 84, 44), seg=8, rings=5)
        for k in range(6):
            z = -2.25 - k * 0.2
            x = side * 0.5 * math.sqrt(max(0.05, 1 - ((z + 2.75) / 0.86) ** 2))
            m.lathe([(0.055, 0), (0.001, -0.2)][::-1], (x, 0.25, z), (236, 228, 200), 6)
    m.sweep([(0.1, 0.05, 2.0), (0.5, 0.05, 2.6), (1.2, 0.1, 2.95), (1.9, 0.2, 2.8)], [(0.3 * math.cos(b), 0.22 * math.sin(b)) for b in np.linspace(0, 2 * math.pi, 9)[:-1]], skin, flip=True)
    return m


def stand():
    """The shop itself."""
    w = Mesh()
    wood = weathered((66, 122, 128), SOOT, None, 1.1, 1030, 0.5)
    inside = weathered((118, 84, 62), SOOT, None, 1.0, 1031, 0.4)
    trim = weathered(CREAM, GRIME, None, 1.1, 1032, 0.5)
    w.box((WIDE * 2 + 1, 0.5, DEEP * 2 + 1), (0, 0.25, 0), old_steel, bevel=0.08, cell=2)
    w.box((WIDE * 2, 9.4, 0.4), (0, 5.1, DEEP), inside, bevel=0.05, cell=1.1)
    for side in (-1, 1):
        w.box((0.4, 9.4, DEEP * 2), (side * WIDE, 5.1, 0), wood, bevel=0.06, cell=1.1)
        w.box((0.7, 9.6, 0.7), (side * WIDE, 5.1, -DEEP), trim, bevel=0.1, cell=1.2)
    for i in range(16):  # the front under the counter, made of boards
        w.box((0.97, 3.2, 0.35), (-WIDE + 0.5 + i, 2.1, -DEEP), weathered(mix(TEAL, (50, 96, 108), (i * 7 % 5) / 5), SOOT, None, 1.1, 1033 + i, 0.5), bevel=0.04, cell=0.9)
    w.box((WIDE * 2 + 0.8, 0.35, 2.2), (0, 3.85, -DEEP + 0.3), trim, bevel=0.1, cell=1)
    w.box((WIDE * 2, 1.7, 0.4), (0, 8.95, -DEEP), wood, bevel=0.06, cell=1.1)
    w.box((WIDE * 2 + 1.2, 0.5, DEEP * 2 + 1.4), (0, 10.0, 0), weathered((92, 96, 98), SOOT, MOSS, 1.2, 1050, 0.3), bevel=0.1, cell=1.6)
    for y in (5.0, 7.1):
        w.box((WIDE * 2 - 0.6, 0.2, 1.5), (0, y, DEEP - 0.9), trim, bevel=0.04, cell=1)
    models["Shop"] = ("WoodPlanks", w, flag)
    a = Mesh()
    for i in range(17):
        a.box((1.0, 0.14, 3.2), (-WIDE + i, 8.7, -DEEP - 1.5), weathered(CORAL if i % 2 else CREAM, SOOT, None, 1.1, 1060 + i, 0.6), rot(-20), 0, 0.9)
        a.box((1.0, 0.7, 0.1), (-WIDE + i, 7.85, -DEEP - 3.0), weathered(CORAL if i % 2 else CREAM, SOOT, None, 1.1, 1080 + i, 0.6), bevel=0, cell=0.6)
    models["ShopAwning"] = ("Fabric", a, flag)
    bulbs = Mesh()
    for i in range(12):
        x = -WIDE + 0.7 + i * (WIDE * 2 - 1.4) / 11
        bulbs.egg((x, 7.5 - 0.22 * math.sin(i / 11 * math.pi * 3) ** 2, -DEEP - 2.7), (0.16, 0.22, 0.16), (255, 206, 120), seg=8, rings=6)
    for side in (-1, 1):
        bulbs.egg((side * 4, 8.0, -0.4), (0.3, 0.36, 0.3), (255, 206, 120), seg=10, rings=7)
    models["ShopBulbs"] = ("Neon", bulbs, flag)
    sign = Mesh()
    sign.box((14, 3.6, 0.4), (0, 12.4, -DEEP + 0.4), weathered((34, 40, 48), SOOT, None, 0.8, 1100, 0.6), bevel=0.12, cell=2)
    for x in (-5.5, 5.5):
        sign.rod((x, 10, -DEEP + 0.9), (x, 14, -DEEP + 0.9), 0.16, steel, 8)
    sign.box((5.4, 2.0, 0.15), (-3.6, 2.2, -DEEP - 0.3), weathered((206, 196, 168), SOOT, RUST, 1, 1101, 0.6), rot(0, 0, 4), 0.04, 1)
    models["ShopSign"] = ("Metal", sign, flag)
    models["ShopWords"] = ("Neon", Mesh().text("GIFT SHOP", FONT, 2.7, 0.16, (0, 12.4, -DEEP + 0.08), (255, 120, 196), rot(0, 180, 0), smooth=1), flag)
    p = Mesh().text("NO REFUNDS", FONT, 0.95, 0.05, (-3.6, 2.2, -DEEP - 0.41), (150, 34, 28), rot(0, 180, 0) @ rot(0, 0, -4), offset=0.02, smooth=1)
    models["ShopPaint"] = ("SmoothPlastic", p, flag)

    t, hung = Mesh(), Mesh()  # everything that is for sale
    rings = [donut(), melon(), croc()]
    for k, x in enumerate((-6.2, -3.4, 5.6)):
        stamp(hung, rings[k], (x, 8.0, DEEP - 0.75) if k < 2 else (x, 8.05, DEEP - 0.9), rot(90 if k < 2 else 78, 0, 0), 0.42)
    yellow = weathered((224, 180, 52), SOOT, None, 0.7, 1110, 1)
    rng = np.random.default_rng(92)
    for i, x in enumerate(np.linspace(-7, 0.6, 7)):  # little ducks that look at you
        r, q = rot(0, rng.uniform(-22, 22), rng.uniform(-6, 6)), np.array([x, 5.1, DEEP - 1.0])
        t.egg(q + [0, 0.42, 0], (0.42, 0.44, 0.44), yellow, r, 12, 8)
        t.egg(q + r @ np.array([0, 1.0, -0.06]), (0.34, 0.33, 0.33), yellow, r, 12, 8)
        t.egg(q + r @ np.array([0, 0.93, -0.42]), (0.22, 0.07, 0.2), (214, 110, 40), r, 10, 6)
        for side in (-1, 1):
            t.egg(q + r @ np.array([side * 0.15, 1.1, -0.33]), (0.08, 0.09, 0.05), (16, 14, 14), r, 8, 5)
    for i in range(5):  # flashlights
        q = np.array([2.2 + i * 1.1, 5.35, DEEP - 1.0])
        c = ((60, 62, 66), (96, 170, 210), (96, 150, 70), (176, 48, 42), (212, 176, 62))[i]
        t.rod(q + [0, 0, 0.5], q + [0, 0, -0.4], 0.16, c, 10)
        t.rod(q + [0, 0, -0.4], q + [0, 0, -0.75], 0.17, c, 10, 0.28)
        t.egg(q + [0, 0, -0.75], (0.24, 0.24, 0.04), (230, 230, 220), seg=10, rings=6)
    for x, h in ((-1.2, 0.9), (0.4, 1.2), (1.8, 0.8), (3.2, 1.1)):  # old boxes on the top shelf
        t.box((1.2, h, 0.9), (x, 7.2 + h / 2, DEEP - 0.9), weathered(((150, 116, 78), CORAL, TEAL, YELLOW)[int(h * 10) % 4], SOOT, None, 1, 1120 + int(h * 10), 0.8), rot(0, x * 5, 0), 0.05, 0.6)
    brass = weathered((150, 128, 70), SOOT, RUST, 0.9, 1130, 0.8)
    t.box((1.7, 1.0, 1.2), (-5.6, 4.55, -DEEP + 0.5), brass, bevel=0.12, cell=0.6)  # the cash register
    t.box((1.5, 0.9, 0.5), (-5.6, 5.3, -DEEP + 0.9), brass, rot(-14), 0.12, 0.6)
    t.lathe([(0.01, 0), (0.62, 0), (0.62, 0.4), (0.2, 0.4), (0.2, 0.3), (0.01, 0.3)], (4.9, 4.03, -DEEP + 0.4), weathered((230, 130, 60), SOOT, None, 0.6, 1131, 1), 20)  # a roll of tickets
    for i in range(6):
        t.box((0.5, 0.03, 0.36), (4.9 - 0.15 * i, 4.06 + (0.02 if i < 2 else 0), -DEEP - 0.2 - i * 0.0 - 0.1), (230, 140, 70), rot(0, i * 9, 0), 0, 1)
    models["ShopThings"] = ("SmoothPlastic", t, flag)
    models["ShopRings"] = ("SmoothPlastic", hung, flag)
    s = Mesh()  # the stage for the costumes
    s.box((12.4, 0.7, 4.6), (-15.1, 0.35, 0.3), weathered((150, 62, 54), SOOT, None, 1.1, 1140, 0.5), bevel=0.15, cell=1)
    for i in range(13):
        s.egg((-21 + i * 0.98, 0.45, -2.05), (0.13, 0.13, 0.08), weathered(YELLOW, SOOT, None, 0.6, 1141, 1), seg=8, rings=5)
    models["ShopStage"] = ("WoodPlanks", s, flag)
    for name in ("Shop", "ShopAwning", "ShopBulbs", "ShopSign", "ShopWords", "ShopPaint", "ShopThings", "ShopRings", "ShopStage"):
        lobby.put(name, (AT[0], 0, AT[1], AT[2]))

    def solid(x0, x1, y0, y1, z0, z1):
        x, z = spot((x0 + x1) / 2, (z0 + z1) / 2)
        lobby.solids.append({"at": [x, (y0 + y1) / 2, z], "size": [x1 - x0, y1 - y0, z1 - z0], "turn": AT[2]})

    solid(-WIDE - 0.3, WIDE + 0.3, 0, 10, -DEEP - 0.5, DEEP + 0.4)
    solid(-21.3, -8.9, 0, 0.7, -2, 2.6)
    for x, z, _ in DOLLS:
        solid(x - 1.2, x + 1.2, 0.7, 7, z - 1, z + 1)


def build():
    stand()
    for name, mesh in (("RingDonut", donut()), ("RingMelon", melon()), ("RingCroc", croc())):
        models[name] = ("SmoothPlastic", mesh, {"moves": True})


def layout():
    return {"at": AT, "dolls": [[*spot(x, z), AT[2] + turn] for x, z, turn in DOLLS], "keeper": [*spot(*KEEPER), AT[2]], "counter": [*spot(0, -DEEP - 2.2), AT[2]], "side": [*spot(WIDE + 2, -DEEP - 1), AT[2] + 30]}
