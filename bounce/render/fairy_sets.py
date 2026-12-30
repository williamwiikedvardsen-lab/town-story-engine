"""Places of "She Never SMILES": the kids' bedroom at midnight, the castle of teeth outside and inside (town_kit + fairy_kit)."""
import math
import random

import bpy

import sets as S
import sets_school as K
import town_kit as T
from claw_sets import bear, bunny, fluffy, star
from fairy_kit import BONE, GUM, fang, tooth

WHITE = "#f4efe6"
WX, WZ, WW, WH = -1.0, 3.4, 8.0, 9.0          # window hole: centre x, sill z, width, height


def bedroom(rng, lk):
    """Room x -17..17, back wall y -9, 17 high. Bed on the left (x 9), window in the middle, clock at x -8, door at x -13."""
    M = T.Mesh("fb_room", random.Random(4))
    y, wall = -9.0, "#46598f"
    for i in range(34):                                                   # floor boards
        x = -26 - (i * 5) % 9
        while x < 26:
            L = M.rng.uniform(7, 11)
            M.box((x + L / 2, 56 - i * 2.0, -.12), (L - .05, 1.93, .24), "#96623c", "wood", .04, jitter=.14)
            x += L
    x0, x1, z0, z1 = WX - WW / 2, WX + WW / 2, WZ, WZ + WH
    for a, b, c, d in ((-34, x0, 0, 40), (x1, 34, 0, 40), (x0, x1, 0, z0), (x0, x1, z1, 40)):      # wall round the window hole
        M.box(((a + b) / 2, y - .3, (c + d) / 2), (b - a, .6, d - c), wall, "paint", 0)
    for i in range(-17, 18):                                              # striped paper + little gold stars
        X = i * 1.9
        for a, b in (((0, z0), (z1, 40)) if x0 - .5 < X < x1 + .5 else ((0, 40),)):
            M.box((X, y + .01, (a + b) / 2), (.8, .04, b - a), "#53689f", "paint", 0)
        for k in range(15):
            Z = 5.2 + k * 2.3 + (1.15 if i % 2 else 0)
            if not (x0 - .8 < X + .95 < x1 + .8 and z0 - .8 < Z < z1 + .8):
                star(M, X + .95, y + .03, Z, .24, "#ffd97a", "gloss")
    for a, b in ((-26, x0 - .7), (x1 + .7, 26), (x0 - .7, x1 + .7)):       # white panelling
        h = 4.2 if b - a > 10 or a < -20 or b > 20 else WZ - .2
        h = WZ - .2 if a > -20 and b < 20 else 4.2
        M.box(((a + b) / 2, y + .1, h / 2), (b - a, .22, h), WHITE, "paint", .02)
        M.box(((a + b) / 2, y + .25, h), (b - a, .55, .28), "#ffffff", "paint", .06)
        M.box(((a + b) / 2, y + .28, .4), (b - a, .3, .8), "#ffffff", "paint", .06)
        n = max(1, int((b - a) / 2.6))
        for i in range(n):
            M.box((a + (i + .5) * (b - a) / n, y + .22, h / 2 + .15), ((b - a) / n - .7, .12, h - 1.7), T.shade(WHITE, .93), "paint", .05)
    for s in (-1, 1):                                                     # window casing, sill
        M.box((WX + s * (WW / 2 + .35), y + .2, WZ + WH / 2), (.7, .7, WH + .4), "#ffffff", "paint", .08)
    M.box((WX, y + .25, WZ + WH + .45), (WW + 2.0, .9, .9), "#ffffff", "paint", .12)
    M.box((WX, y + .6, WZ - .15), (WW + 2.0, 1.5, .4), "#ffffff", "paint", .1)
    M.cyl((WX - WW / 2 - 2.4, y + 1.0, WZ + WH + 1.5), (WX + WW / 2 + 2.4, y + 1.0, WZ + WH + 1.5), .14, color="#c79a48", kind="metal")
    for s in (-1, 1):                                                     # curtains, tied back
        M.ball((WX + s * (WW / 2 + 2.5), y + 1.0, WZ + WH + 1.5), .3, "#c79a48", "metal")
        for i in range(8):
            X = WX + s * (WW / 2 + .1 + i * .3)
            pts = [(X, y + 1 + .18 * (i % 2), WZ + WH + 1.4), (X + s * .15, y + 1 + .18 * (i % 2), WZ + 6), (WX + s * (WW / 2 + 1.35 + (i - 3.5) * .1), y + 1.05, WZ + 2.2), (X + s * .1, y + 1 + .18 * (i % 2), .5)]
            for a, b in zip(pts, pts[1:]):
                M.cyl(a, b, .24, .24, ("#8a3f6e", "#a04c80")[i % 2], "cloth", 8)
        M.lathe([(.5, 0), (.56, .1), (.56, .4), (.5, .5)], (WX + s * (WW / 2 + 1.35), y + 1.05, WZ + 1.95), "#ffd97a", "cloth", 16)
    # bed
    M.push(9.2, -2.2, 0)
    wd, dk = "#b57a45", "#8d5a30"
    M.box((0, -6.2, 3.4), (8.4, .5, 6.0), wd, "wood", .15)
    M.lathe([(4.2, 0), (4.2, .5)], (0, 0, 0), wd, "wood", 4) if False else None
    for s in (-1, 1):
        for Y, h in ((-6.2, 6.9), (5.9, 3.6)):
            M.box((s * 4.1, Y, h / 2), (.6, .6, h), dk, "wood", .08)
            M.ball((s * 4.1, Y, h + .3), .42, wd, "wood")
        M.box((s * 4.0, -.2, 1.5), (.35, 11.8, 1.1), wd, "wood", .08)
    M.box((0, 5.9, 2.0), (8.2, .4, 2.2), wd, "wood", .12)
    M.box((0, -.2, 2.2), (7.6, 11.6, 1.3), "#f3f1ea", "cloth", .35)
    cols = ("#5b8def", "#ffd97a", "#ef7d8e", "#7fd1ae", "#f6f1e6", "#b48be0")
    for i in range(6):                                                    # patchwork quilt with soft stuffed squares
        for j in range(6):
            M.box((-3.42 + i * 1.37, -2.2 + j * 1.4, 2.98), (1.36, 1.39, .4), cols[(i * 2 + j * 3) % 6], "cloth", .16)
    for s in (-1, 1):
        for j in range(6):
            M.box((s * 4.02, -2.2 + j * 1.4, 2.35), (.3, 1.39, 1.5), cols[(j * 2 + (s > 0)) % 6], "cloth", .1)
    M.box((0, -3.15, 3.1), (8.1, .9, .42), "#ffffff", "cloth", .18)
    M.pop()
    # nightstand + lamp between bed and window
    M.push(0 + 4.0 - .1, -7.5, 0) if False else M.push(14.9, -7.2, 0)
    M.box((0, 0, 1.6), (2.6, 2.4, 3.0), "#c98f58", "wood", .1)
    M.box((0, 0, 3.2), (3.0, 2.7, .25), "#b57a45", "wood", .08)
    for z in (.95, 2.2):
        M.box((0, 1.22, z), (2.2, .12, 1.0), "#d9a26c", "wood", .06)
        M.ball((0, 1.36, z), .14, "#e0b454", "metal", n=8)
    M.lathe([(.7, 0), (.7, .15), (.2, .4), (.45, 1.0), (.2, 1.7), (.1, 2.2)], (0, 0, 3.3), "#5b8def", "gloss", 24)
    M.lathe([(1.35, 0), (1.35, .05), (.8, 1.7), (.8, 1.75)], (0, 0, 5.0), "#ffe3a6", "glow1.3", 24)
    M.pop()
    clock(M, -8.4, -7.8)
    # door on the right
    M.push(-13.4, y + .3, 0)
    for s in (-1, 1):
        M.box((s * 2.75, .1, 4.9), (.7, .6, 9.8), "#ffffff", "paint", .08)
    M.box((0, .1, 10.0), (6.4, .7, .9), "#ffffff", "paint", .12)
    M.pop()
    for (R, h, c) in ((6.6, .06, "#e9c46a"), (5.9, .1, "#5b8def"), (4.6, .14, "#f6f1e6"), (3.2, .18, "#ef7d8e"), (1.8, .22, "#f6f1e6")):   # round rug
        M.lathe([(R, 0), (R, h * .7), (R - .1, h)], (-1.5, 2.6, 0), c, "cloth", 56)
    M.box((-17.6, -6.5, 2.0), (4.4, 3.4, 3.6), "#ef7d8e", "wood", .15)     # toy chest
    M.box((-17.6, -6.5, 4.0), (4.7, 3.7, .5), "#ffd97a", "wood", .12)
    bear(M, 6.3 - 2.9, -7.2, 0, .42, "#b9743c")
    bunny(M, -17.6, -6.4, 4.25, .4, "#f6d7e4")
    M.build()
    K.text("LILY + LEO", (9.2, y + .1, 11.6), 1.15, "#ffd97a", extrude=.08)
    S.point((14.9, -5.2, 6.6), "#ffcf8a", 900.0, 1.0)
    S.point((4, 14, 13), "#ffd9b0", 3200.0, 5.0)
    S.point((-14, 9, 12), "#8fa6ff", 2600.0, 5.0)
    S.point((WX, y - 5, 12), "#b8ccff", 900.0, 2.0)


def clock(M, x, y):
    """Grandfather clock, both hands on twelve."""
    c, d = "#8a4f2c", "#6b3a1e"
    M.push(x, y, 0)
    M.box((0, 0, 1.3), (3.4, 2.0, 2.6), c, "wood", .12)
    M.box((0, 0, 5.2), (2.6, 1.6, 5.4), c, "wood", .1)
    M.box((0, .82, 5.2), (1.7, .1, 4.4), "#1b1512", "paint", .04)
    M.box((0, 0, 9.4), (3.5, 2.0, 3.5), c, "wood", .12)
    for z in (2.7, 7.7, 11.2):
        M.box((0, 0, z), (3.8, 2.3, .3), d, "wood", .1)
    for s in (-1, 1):
        M.tube([(s * 1.7, .4, 11.3), (s * 1.2, .4, 12.1), (s * .5, .4, 12.3), (s * .35, .4, 12.0)], .2, d, "wood", 8)
    M.ball((0, .4, 12.1), .32, "#e0b454", "metal")
    M.push(0, 1.02, 9.4, pitch=-90)
    M.lathe([(1.5, 0), (1.5, .14), (1.35, .2)], (0, 0, 0), "#e0b454", "metal", 48)
    M.lathe([(1.36, .1), (1.36, .16)], (0, 0, 0), "#fff6dc", "glow0.35", 48)
    M.pop()
    for i in range(12):
        a = 6.2832 * i / 12
        M.box((1.12 * math.sin(a), 1.2, 9.4 + 1.12 * math.cos(a)), (.1, .05, .26 if i % 3 else .36), "#2a1a12", "paint", .01, rot=(0, math.degrees(a), 0))
    M.box((0, 1.23, 9.4 + .36), (.17, .05, .8), "#2a1a12", "paint", .02)
    M.box((0, 1.27, 9.4 + .5), (.09, .05, 1.1), "#b3202c", "paint", .02)
    M.ball((0, 1.27, 9.4), .13, "#e0b454", "metal", n=8)
    M.cyl((0, .92, 7.2), (.42, .92, 4.3), .05, color="#e0b454", kind="metal", sides=6)
    M.ball((.45, .95, 4.1), .55, "#e0b454", "metal", (1, .3, 1))
    M.pop()


def tower(M, x, y, h, r, roof=True):
    """A tower stacked from rings of teeth with a fang roof and a glowing window."""
    n = max(8, int(r * 5.2))
    M.lathe([(r * .93, 0), (r * .9, h)], (x, y, 0), "#a8505f", "cloth", 28)
    rows = int(h / 1.55)
    for j in range(rows):
        for i in range(n):
            a = 6.2832 * (i + .5 * (j % 2)) / n
            tooth(M, x + r * math.cos(a), y + r * math.sin(a), j * h / rows, 1.5, T.shade(BONE, M.rng.uniform(.86, 1.03)), roots=False, yaw=math.degrees(a) - 90)
    if roof:
        M.lathe([(r * 1.28, 0), (r * 1.32, .3), (r * 1.2, .8), (r * .9, 1.3)], (x, y, h), GUM, "gloss", 28)
        fang(M, x, y, h + .9, r * 2.1, T.shade(BONE, 1.02), 2.6)
    for z in (h * .45, h * .75):
        M.push(x, y + r + .38, z)
        M.box((0, 0, 0), (r * .52, .3, r * .9), "#c6ff8a", "glow1.5", .1)
        M.box((0, .1, 0), (.12, .3, r * .9), "#3a1a2c", "paint", .02)
        M.pop()


def castle(rng, lk):
    """The castle of teeth on a cloud, front at y -30; nothing below. Fly-by space around z 0..25."""
    M = T.Mesh("fc_castle", random.Random(6))
    M.at(0, -46, -6)
    M.lathe([(9, -9), (17, -5), (23, -1.5), (24, .2), (20, 1.0)], (0, 0, 0), "#b5566a", "gloss", 48)      # gum rock
    for i in range(34):                                                   # lower fangs hanging under it
        a = 6.2832 * i / 34
        fang(M, 20.5 * math.cos(a), 20.5 * math.sin(a) * .98, -2.2, 2.4 + 1.2 * (i % 3), BONE, 2.2, roll=180)
    M.at(0, -46, -5)
    for x, y, h, r in ((-15, 4, 17, 3.0), (15, 4, 17, 3.0), (-8, -7, 26, 3.4), (8.5, -7, 23, 3.4), (0, -9, 33, 4.4)):
        tower(M, x, y, h, r)
    for i in range(18):                                                   # front wall: rows of molars, gate = a mouth
        X = -13.6 + i * 1.6
        for j in range(5):
            if abs(X) < 4.6 and j < 4:
                continue
            tooth(M, X, 6, j * 1.75, 1.72, T.shade(BONE, M.rng.uniform(.86, 1.03)), roots=False)
        if i % 2:
            fang(M, X, 6, 8.7, 1.3, BONE)
    M.box((0, 5.0, 4), (27, 1.2, 8), "#a8505f", "cloth", .1)
    M.box((0, 5.7, 3.4), (8.6, .4, 7), "#16060e", "paint", .1)
    for i in range(6):
        fang(M, -3.6 + i * 1.44, 6.3, 7.4, 1.35 + .35 * (i in (1, 4)), "#fffbe8", 2.0, roll=180)
        fang(M, -3.6 + i * 1.44, 6.3, .3, 1.2, "#fffbe8", 1.7)
    M.tube([(-4.9, 6.3, .4), (-4.9, 6.3, 5.4), (-3.4, 6.3, 7.4), (0, 6.3, 8.1), (3.4, 6.3, 7.4), (4.9, 6.3, 5.4), (4.9, 6.3, .4)], .75, GUM, "gloss", 12)
    for s in (-1, 1):
        M.ball((s * 3.6, 6.9, 10.6), .95, "#c6ff8a", "glow1.8")
    M.build()
    spots = [(-19, -30, -11, 1.0), (20, -31, -11.5, 1.1), (2, -26, -14, 1.2), (-34, -60, -10, 1.7), (36, -62, -8, 1.8), (0, -78, -12, 2.4), (-52, -90, 6, 2.0), (55, -95, 14, 2.2),
             (-15, -4, -19, 1.2), (14, -2, -20, 1.3), (-32, -20, -20, 1.5), (33, -18, -20, 1.6)]
    kinds = [fluffy(i, "#8f9ad0", "#39406f") for i in range(3)]
    for i, (x, y, z, s) in enumerate(spots):
        for o in T._instance(kinds[i % 3], x, y, z, s, 180 * (i % 2) + 14 * i):
            o.visible_shadow = False
    S.point((0, -28, 16), "#ffb3d0", 9000.0, 6.0)
    S.point((0, -30, 1), "#c6ff8a", 2500.0, 3.0)
    S.point((-14, 14, 14), "#c3d0ff", 2500.0, 4.0)


def pillar(M, x, y, h, s=2.3):
    M.lathe([(s * .95, 0), (s * .95, .5), (s * .7, 1.0)], (x, y, 0), GUM, "gloss", 28)
    n = int((h - 1) / (s * .97))
    for j in range(n):
        tooth(M, x, y, 1.0 + j * s * .97, s * 1.05, T.shade(BONE, M.rng.uniform(.9, 1.03)), roots=False, yaw=j * 90)
    M.lathe([(s * .7, 0), (s * .95, .5), (s * .95, 1)], (x, y, 1.0 + n * s * .97), GUM, "gloss", 28)


def hall(rng, lk):
    """Throne hall in the castle: floor z 0, back wall y -17, 30 high. Stage x -12..12, y -6..9."""
    M = T.Mesh("fh_hall", random.Random(9))
    for i in range(-10, 11):
        for j in range(-6, 17):
            M.box((i * 3.2, j * 3.2, -.1), (3.14, 3.14, .2), ("#efe3c6", "#8e3d57")[(i + j) % 2], "gloss", .05, jitter=.05)
    y = -17
    for j in range(26):                                                   # dark stone wall
        for i in range(-12, 13):
            M.box((i * 3.9 + (1.95 if j % 2 else 0), y, .95 + j * 1.95), (3.82, 1, 1.88), "#54406e", "stone", .12, jitter=.13)
    for X in (-10.5, 10.5):                                               # windows shaped like open mouths, moonlight behind
        M.push(X, y + .55, 13)
        for i in range(24):
            a, b = 6.2832 * i / 24, 6.2832 * (i + 1) / 24
            f = lambda q: (2.9 * math.cos(q), 5.2 * math.sin(q))
            (p, q), (r, t) = f(a), f(b)
            M.poly([(0, .06, 0), (p, .06, q), (r, .06, t)], [(2, 1, 0)], "#9fc4ff", "glow1.0")
        M.tube([(2.9 * math.cos(6.2832 * i / 32), .3, 5.2 * math.sin(6.2832 * i / 32)) for i in range(33)], .42, GUM, "gloss", 10)
        for i in range(5):
            u = -2 + i
            h = 5.0 * math.sqrt(1 - (u / 2.95) ** 2)
            fang(M, u * .98, .3, h, .95, BONE, 2.4, roll=180)
            fang(M, u * .98, .3, -h, .95, BONE, 2.0)
        M.pop()
    for X, Y in ((-17, -13), (17, -13), (-5.2, -15), (5.2, -15), (-20, -3), (20, -3)):
        pillar(M, X, Y, 27)
    for i in range(24):                                                   # a cornice of hanging fangs
        fang(M, -23 + i * 2, y + 1.2, 27, 1.2 + .5 * (i % 3), BONE, 2.2, roll=180)
    M.box((0, y + 1.0, 27.8), (52, 2.2, 1.8), GUM, "gloss", .5)
    # throne: gum cushions, tooth back, toothbrush posts
    M.push(0, -12.5, 0)
    M.lathe([(6.2, 0), (6.2, .7), (6.0, .8)], (0, 0, 0), "#7a2f4a", "gloss", 48)
    M.lathe([(5.0, .8), (5.0, 1.5), (4.8, 1.6)], (0, 0, 0), "#8e3d57", "gloss", 48)
    M.box((0, 0, 3.0), (5.4, 4.2, 2.6), BONE, "gloss", .5)
    M.box((0, .2, 4.5), (4.6, 3.9, .8), "#b5305a", "cloth", .3)
    for i in range(5):
        tooth(M, -2.5 + i * 1.25, -1.6, 4.2 + 3.4 * (1 - abs(i - 2) * .16), 1.3 + (1.2 if i == 2 else 0), BONE, yaw=0)
    M.box((0, -1.7, 6.0), (6.0, .7, 5.0), GUM, "gloss", .4)
    for s in (-1, 1):
        M.cyl((s * 3.6, -1.4, 1.5), (s * 3.6, -1.4, 13.5), .28, color="#4cc9f0", kind="gloss")
        M.box((s * 3.6, -1.4, 13), (.8, .6, 3.4), "#4cc9f0", "gloss", .25)
        for a in range(3):
            for b in range(7):
                M.cyl((s * 3.6 + (a - 1) * .24, -1.2, 11.7 + b * .43), (s * 3.6 + (a - 1) * .24, -.25, 11.7 + b * .43), .1, color=("#ffffff", "#ff9ecb")[b % 2], kind="cloth", sides=6)
    M.pop()
    for X in (-7.6, 7.6):                                                 # chandeliers: rings of teeth and green candles
        M.push(X, -2, 21)
        M.cyl((0, 0, 1.6), (0, 0, 12), .08, color="#b8923c", kind="metal", sides=6)
        M.tube([(2.4 * math.cos(6.2832 * i / 24), 2.4 * math.sin(6.2832 * i / 24), 0) for i in range(25)], .16, "#b8923c", "metal", 8)
        for i in range(12):
            a = 6.2832 * i / 12
            tooth(M, 2.4 * math.cos(a), 2.4 * math.sin(a), -1.2, .85, BONE, yaw=math.degrees(a) + 90)
            if i % 2:
                M.cyl((2.4 * math.cos(a), 2.4 * math.sin(a), .1), (2.4 * math.cos(a), 2.4 * math.sin(a), 1.1), .16, color="#f3ead0", kind="cloth", sides=8)
                M.ball((2.4 * math.cos(a), 2.4 * math.sin(a), 1.4), .2, "#c6ff8a", "glow3", (1, 1, 1.7), n=8)
            if i % 4 == 0:
                M.cyl((2.4 * math.cos(a), 2.4 * math.sin(a), 0), (0, 0, 1.8), .05, color="#b8923c", kind="metal", sides=5)
        M.pop()
    for _ in range(420):                                                  # heaps of stolen teeth
        s = M.rng.choice((-1, 1))
        u, v = abs(M.rng.gauss(0, 1)), M.rng.random()
        X, Y = s * (20.5 - u * 1.9), -12 + 19 * v
        z = max(0, 3.4 - u * 1.9) * M.rng.uniform(.5, 1)
        tooth(M, X, Y, z + .3, M.rng.uniform(.7, 1.15), T.shade(BONE, M.rng.uniform(.84, 1.04)), yaw=M.rng.uniform(0, 360), pitch=M.rng.uniform(-80, 80), roll=M.rng.uniform(-60, 60))
    M.box((0, 2.5, .03), (6.4, 24, .1), "#b5305a", "cloth", .03)          # carpet
    for s in (-1, 1):
        M.box((s * 3.0, 2.5, .07), (.35, 24, .1), "#e0b454", "metal", .03)
    M.build()
    S.point((0, 15, 17), "#fff0dc", 7000.0, 5.0)
    S.point((-13, 4, 14), "#c6ff8a", 2200.0, 4.0)
    S.point((13, 4, 14), "#ff9ed0", 2600.0, 4.0)
    S.point((0, -8, 12), "#ffb0d0", 700.0, 3.0)
