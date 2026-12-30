"""Giant toys and the thing under the bed (story "Mr. Buttons"). Built like creatures.py: face +y, base at z 0.

teddy (9.4 tall; opts: up = arms up, reach = arms forward, sad), duck (4.6), doll (9), clown (9.4),
underbed (crouched shaggy monster, 4.6; opts: tall 8), eyes (only two red eyes and teeth in the dark),
arm (a long black arm lying along +y, hand at y 0, elbow behind)
"""
import math

STYLES = ("teddy", "duck", "doll", "clown", "underbed", "eyes", "arm")


def _button(k, x, y, z, r, col="#1b1d26", rim="#3a3f52"):
    k.cyl(r, 0.16, (x, y, z), col, rot=(90, 0, 0), rough=0.15, bevel=0.05)
    k.torus(r * 0.86, r * 0.13, (x, y + 0.09, z), rim, rot=(90, 0, 0), rough=0.2)
    for sx in (-1, 1):
        for sz in (-1, 1):
            k.sphere(r * 0.13, (x + sx * r * 0.27, y + 0.09, z + sz * r * 0.27), "#f4f1e8", scale=(1, 0.4, 1), emit=0.3)


def teddy(k, o):
    fur, light, dk = "#b06f34", "#e8bd84", "#7a471d"
    for sx in (-1, 1):
        k.sphere(1.1, (sx * 1.25, 0.1, 1.15), fur, scale=(0.95, 1.05, 1.05), rough=0.95)
        k.sphere(0.95, (sx * 1.3, 0.8, 0.75), fur, scale=(1, 1.25, 0.8), rough=0.95)
        k.sphere(0.55, (sx * 1.3, 1.85, 0.8), light, scale=(1, 0.3, 0.9), rough=0.95)
        k.sphere(0.72, (sx * 1.45, 0, 8.55), fur, scale=(1, 0.6, 1), rough=0.95)
        k.sphere(0.45, (sx * 1.45, 0.3, 8.55), light, scale=(1, 0.5, 1), rough=0.95)
    k.sphere(2.0, (0, 0, 3.5), fur, scale=(1.05, 0.9, 1.1), rough=0.95)
    k.sphere(1.5, (0, 0.75, 3.35), light, scale=(0.95, 0.75, 1.05), rough=0.95)
    for z in (2.6, 3.2, 3.8, 4.4):                                                  # belly stitches
        k.box((0.5, 0.08, 0.1), (0, 1.88 - abs(z - 3.4) * 0.22, z), dk, bevel=0.0)
    k.sphere(1.9, (0, 0.15, 7.0), fur, scale=(1.05, 0.92, 0.95), rough=0.95)
    k.sphere(0.95, (0, 1.6, 6.45), light, scale=(1.05, 0.7, 0.8), rough=0.95)
    k.sphere(0.33, (0, 2.27, 6.8), "#2a1a12", scale=(1.25, 0.7, 0.85), rough=0.25)
    for sx in (-1, 1):
        _button(k, sx * 0.8, 1.72, 7.4, 0.46)
    s = -1 if "sad" in o else 1
    for i in range(-10, 11):                                                        # soft smile
        u = i / 10
        k.sphere(0.075, (u * 0.6, 2.24 - u * u * 0.2, 6.18 + s * u * u * 0.27), "#2a1a12")
    for sx in (-1, 1):                                                              # red bow tie
        k.box((1.0, 0.35, 0.75), (sx * 0.62, 1.55, 5.45), "#e23b3b", rot=(0, sx * -14, 0), bevel=0.12)
    k.box((0.42, 0.45, 0.45), (0, 1.62, 5.45), "#b32525", bevel=0.1)
    k.box((0.8, 0.1, 0.8), (1.15, 0.98, 8.15), "#4f8fe0", rot=(-38, 18, 0), bevel=0.02)   # patch on the head
    for sx in (-1, 1):
        if "up" in o:
            pts = [(2.1, 0.1, 5.0), (2.65, 0.3, 6.2), (2.8, 0.6, 7.5), (2.7, 0.9, 8.6)]
        elif "reach" in o:
            pts = [(1.95, 0.4, 4.7), (2.1, 1.5, 4.4), (1.95, 2.7, 4.1), (1.7, 3.8, 3.9)]
        else:
            pts = [(1.95, 0.1, 4.8), (2.45, 0.35, 4.0), (2.65, 0.65, 3.1), (2.6, 0.95, 2.3)]
        for j, (x, y, z) in enumerate(pts):
            k.sphere(0.85 if j < 3 else 0.95, (sx * x, y, z), fur, rough=0.95)


def duck(k, o):
    y, d = "#ffd42a", "#f2b705"
    k.sphere(2.0, (0, -0.3, 1.6), y, scale=(1.0, 1.3, 0.8), rough=0.25)
    k.box((1.3, 1.2, 0.5), (0, -2.75, 2.3), y, rot=(-35, 0, 0), rough=0.25, bevel=0.15)
    for sx in (-1, 1):
        k.sphere(1.0, (sx * 1.75, -0.4, 1.8), d, scale=(0.35, 1.2, 0.7), rough=0.25)
        k.sphere(0.27, (sx * 0.5, 1.98, 3.95), "#101014", scale=(1, 0.6, 1.2), rough=0.1)
        k.sphere(0.09, (sx * 0.45, 2.14, 4.08), "#ffffff", emit=1.0)
    k.sphere(1.25, (0, 0.95, 3.6), y, rough=0.25)
    k.box((1.15, 1.0, 0.22), (0, 2.35, 3.45), "#ff7b1c", rot=(8, 0, 0), rough=0.3, bevel=0.1)
    k.box((1.0, 0.8, 0.18), (0, 2.25, 3.2), "#e8600c", rot=(-8, 0, 0), rough=0.3, bevel=0.08)


def doll(k, o):
    skin = "#ffe3cf"
    k.cyl(2.0, 3.6, (0, 0, 2.9), "#ff6fb3", r2=0.95, rough=0.7)
    k.torus(1.95, 0.2, (0, 0, 1.2), "#ffffff")
    for sx in (-1, 1):
        k.cyl(0.36, 1.4, (sx * 0.7, 0.1, 0.8), "#ffffff", rough=0.6)
        k.box((0.75, 1.1, 0.5), (sx * 0.7, 0.3, 0.25), "#8b1f4d", bevel=0.12)
        k.cyl(0.36, 2.6, (sx * 1.55, 0.25, 4.1), skin, rot=(8, sx * -28, 0), rough=0.4)
        k.sphere(0.42, (sx * 2.15, 0.4, 2.95), skin)
        k.sphere(0.75, (sx * 1.0, 0, 4.6), "#ff9ccc", rough=0.7)
    k.sphere(1.75, (0, 0.1, 6.6), skin, scale=(1, 0.92, 1), rough=0.35)
    for sx in (-1, 1):
        _button(k, sx * 0.65, 1.62, 6.8, 0.42)
        k.sphere(0.27, (sx * 1.05, 1.36, 6.15), "#ff8fa8", scale=(1, 0.4, 0.8))
        for j in range(6):
            k.sphere(0.46 - j * 0.02, (sx * (1.72 + 0.09 * j), 0.0, 7.2 - j * 0.68), "#ffcb3d", rough=0.9)
        k.box((0.8, 0.3, 0.55), (sx * 1.72, 0.32, 7.35), "#e23b3b", rot=(0, sx * 20, 0), bevel=0.1)
    k.sphere(1.86, (0, -0.22, 6.95), "#ffcb3d", scale=(1.02, 0.92, 0.95), rough=0.9)
    for i in range(-5, 6):
        u = i / 5
        k.box((0.16, 0.08, 0.08), (u * 0.62, 1.68 - abs(u) * 0.12, 5.82 + u * u * 0.34), "#8b1f1f", rot=(0, -u * 45, 0), bevel=0)


def clown(k, o):
    w = "#f7f3ee"
    for i in range(6):
        k.cyl(1.9 - 0.14 * i, 0.72, (0, 0, 1.7 + i * 0.68), ("#e23b3b", "#ffd23f")[i % 2], r2=1.8 - 0.14 * i, rough=0.7)
    for sx in (-1, 1):
        k.box((1.2, 2.6, 0.7), (sx * 1.0, 0.8, 0.35), "#e23b3b", bevel=0.25)
        k.cyl(0.55, 1.1, (sx * 0.9, 0, 1.1), "#3f6fe0")
        for j, (x, y, z) in enumerate(((1.7, 0.2, 5.1), (2.5, 0.5, 5.7), (3.0, 0.9, 6.6))):
            k.sphere(0.55, (sx * x, y, z), ("#ffd23f", "#e23b3b", w)[j], rough=0.7)
    for i in range(10):
        a = i * math.pi / 5
        k.sphere(0.5, (1.35 * math.cos(a), 1.2 * math.sin(a), 5.75), "#ffffff", rough=0.8)
    k.sphere(1.6, (0, 0.1, 7.2), w, scale=(1, 0.92, 1.05), rough=0.4)
    for sx in (-1, 1):
        for (x, z) in ((1.65, 7.4), (1.8, 8.0), (1.5, 8.5)):
            k.sphere(0.62, (sx * x, -0.1, z), "#ff7b1c", rough=0.95)
        k.sphere(0.4, (sx * 0.6, 1.42, 7.55), "#101014", scale=(1, 0.5, 1.3))
        k.sphere(0.16, (sx * 0.58, 1.62, 7.55), "#ffe14d", emit=8.0)
    k.sphere(0.42, (0, 1.68, 7.05), "#ff2d2d", rough=0.1)
    for i in range(-6, 7):
        u = i / 6
        z = 6.25 + u * u * 0.6
        k.box((0.24, 0.14, 0.42), (u * 1.0, 1.55 - abs(u) * 0.3, z), "#b51d1d", rot=(0, -u * 40, 0), bevel=0)
        k.box((0.15, 0.14, 0.24), (u * 0.95, 1.63 - abs(u) * 0.3, z), "#ffffff", rot=(0, -u * 40, 0), emit=0.3, bevel=0)
    k.cyl(0.75, 1.7, (0, 0, 9.4), "#3f6fe0", r2=0.05)
    k.sphere(0.3, (0, 0, 10.25), "#ffffff")


def _face(k, y, z, s=1.0):
    for sx in (-1, 1):
        k.sphere(0.42 * s, (sx * 0.75 * s, y, z), "#ff2a1a", scale=(1.25, 0.5, 0.8), emit=7.0)
        k.sphere(0.13 * s, (sx * 0.72 * s, y + 0.2 * s, z), "#120000", scale=(0.6, 0.5, 2.0))
    for i in range(-4, 5):
        k.cyl(0.13 * s, 0.42 * s, (i * 0.27 * s, y + 0.05, z - 0.85 * s + abs(i) * 0.05), "#fffbe8", r2=0.01, rot=(180, 0, 0), sides=6, emit=0.8, bevel=0)


def underbed(k, o):
    c, c2 = "#17131f", "#2a2138"
    t = 1.7 if "tall" in o else 1.0
    k.sphere(1.9, (0, 0, 1.9 * t), c, scale=(1.05, 0.95, 1.0 * t), rough=1.0)
    for i in range(16):                                                             # shaggy spikes
        a = i * 2.4
        z = 0.5 + (i / 16) * 3.2 * t
        r = 1.75 * math.sin(math.pi * min(0.95, 0.25 + 0.6 * i / 16))
        k.cyl(0.38, 1.3, (r * math.cos(a), r * math.sin(a) * 0.9, z), c2, r2=0.02, sides=6, bevel=0, rough=1.0,
              rot=(-math.degrees(math.sin(a)) * 0.9, math.degrees(math.cos(a)) * 0.9, 0))
    _face(k, 1.7, 2.6 * t, 1.1)
    for sx in (-1, 1):
        for j, (x, y, z) in enumerate(((1.9, 0.2, 2.4 * t), (2.6, 0.7, 2.0 * t), (3.0, 1.3, 1.3 * t), (3.0, 1.8, 0.6 * t))):
            k.sphere(0.42, (sx * x, y, z), c, rough=1.0)
        for f in (-1, 0, 1):
            k.cyl(0.13, 0.9, (sx * 3.0 + f * 0.28, 2.3, 0.45 * t), "#d9d2c0", r2=0.01, rot=(-80, 0, 0), sides=6, bevel=0)


def arm(k, o):
    c = "#17131f"
    for j in range(14):
        k.sphere(0.36, (0.25 * math.sin(j * 0.7), -0.8 - j * 0.55, 0.45 + 0.12 * math.sin(j * 1.1)), c, rough=1.0)
    k.sphere(0.62, (0, -0.4, 0.5), c, scale=(1.1, 1, 0.7), rough=1.0)
    for f in (-1.5, -0.5, 0.5, 1.5):
        k.cyl(0.17, 1.2, (f * 0.36, 0.3, 0.75), c, rot=(-65, 0, f * -8), sides=8)
        k.cyl(0.13, 0.55, (f * 0.42, 0.95, 0.75), "#d9d2c0", r2=0.01, rot=(-120, 0, 0), sides=6, bevel=0)


def make(k, style, o):
    if style == "eyes":
        _face(k, 0, 1.2, 0.95)
    else:
        globals()[style](k, o)
