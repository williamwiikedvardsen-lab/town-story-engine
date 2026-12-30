"""Sets for the "Mr. Buttons" story: a town street by night / day and a kid's bedroom at night (whole or smashed)."""
import math

import sets as S
import sets_school as K
import maze_kit as M
from sets import Batch, mat, emit_mat, plane, cutaway


def street(rng, lk, moon=True, dark=False):
    """People at y 0..8 on the pavement; my house (red roof, lit window) at x 0, y -20; forest behind; big moon."""
    night = lk.get("name") == "night" or bool(lk.get("night"))
    plane("ts_grass", -400, -400, 400, 400, 0.0, S.grass_mat("ts_grass"))
    G = Batch("ts_ground")
    G.box((0, 4, 0.05), (300, 14, 0.1), S.concrete_mat("ts_walk", "#a9a6b4" if night else "#cfccd6"))
    G.box((0, 22, 0.03), (300, 22, 0.06), S.asphalt_mat("ts_road"))
    for i in range(-12, 13):
        G.box((i * 8, 22, 0.07), (4, 0.4, 0.03), mat("ts_line", "#f2e6b0", 0.6))
    G.build(shadows=False)
    H = Batch("ts_houses")
    M.houses(H, _dark(M.materials(lk)) if dark else M.materials(lk), rng, [(0, -20, 0, 1.15), (-26, -20, 0, 1.1), (26, -21, 0, 1.2), (-52, -20, 0, 1.2),
                                       (52, -20, 0, 1.1)], night)
    leaf, leaf2, trunk = mat("ts_leaf", "#24543a" if night else "#4f9a4a", 0.9), mat("ts_leaf2", "#1b4230" if night else "#3f8440", 0.9), mat("ts_trunk", "#4a3524", 0.9)
    for i in range(26):
        K._round_tree(H, -78 + i * 6.2 + rng.uniform(-1.5, 1.5), -48 - rng.uniform(0, 14), rng.uniform(1.8, 2.7), (leaf, leaf2)[i % 2], trunk, rng)
    for x in (-13, 13, 39, -39):
        K._round_tree(H, x, -12, 1.4, leaf, trunk, rng)
        H.box((x + 4, -4.4, 5.0), (0.35, 0.35, 10.0), mat("ts_pole", "#2b2f3a", 0.4))
        H.box((x + 4, -3.6, 10.0), (0.9, 2.0, 0.35), mat("ts_pole", "#2b2f3a", 0.4))
        H.box((x + 4, -3.0, 9.75), (0.7, 0.7, 0.2), emit_mat("ts_lamp", "#ffe2a0", 0.02 if dark else 5.0 if night else 0.3))
    for i in range(-9, 10):
        if abs(i) > 1:
            H.box((i * 3.2, -6.0, 1.3), (0.4, 0.2, 2.6), mat("ts_fence", "#f1efe9", 0.6))
            H.box((i * 3.2, -6.0, 1.7), (3.2, 0.12, 0.35), mat("ts_fence", "#f1efe9", 0.6))
    H.build()
    if night and moon:
        import proplib
        k = proplib.Kit("ts_moon")
        k.sphere(13, (-34, -150, 78), "#fff4cf", emit=1.6)
        for (x, z, r) in ((-38, 82, 2.6), (-30, 74, 3.4), (-33, 86, 1.8)):
            k.sphere(r, (x, -138, z), "#e6d7a4", emit=1.2, scale=(1, 0.3, 1))
    if night:
        S.point((0, 14.0, 9.0), "#ffe9cf", (500.0 if dark else 1100.0), 1.5)
        S.point((-12, -6.0, 26.0), "#b9ccff", 5000.0, 3.0)
        S.point((13, 8.0, 14.0), "#9fb6ff" if dark else "#ffd9a8", 700.0 if dark else 1500.0, 2.0)


def _dark(m):
    """Power cut: every window goes black."""
    m["window"] = mat("ts_dead_window", "#141a2a", 0.3)
    return m


def room(rng, lk, broken=False):
    """Bed at x 3.2..10, y -7..2.5 (open and dark underneath, foot end to the camera), window x -7..1 in the back wall
    (y -8), people at x -7..2, y -2..5. broken: the back wall is gone, giants can stand at y -14."""
    X, Y, H, YF = 12.0, -8.0, 17.0, 26.0
    plane("nr_grass", -300, -300, 300, 300, -0.02, S.grass_mat("nr_grass"))
    F = Batch("nr_floor")
    F.box((0, (Y + YF) / 2, 0.02), (2 * X, YF - Y, 0.06), mat("nr_wood", "#9b6a45", 0.5))
    for i in range(-11, 12):
        F.box((i * 1.05, (Y + YF) / 2, 0.056), (0.05, YF - Y, 0.01), mat("nr_seam", "#6f4a2f", 0.8))
    F.box((-2.6, 1.6, 0.08), (8.0, 6.0, 0.08), mat("nr_rug", "#4a63c9", 0.95))
    F.box((-2.6, 1.6, 0.1), (6.8, 4.8, 0.08), mat("nr_rug2", "#ffd166", 0.95))
    F.build(shadows=False)
    wall, trim = mat("nr_wall", "#5b7fb8", 0.85), mat("nr_trim", "#eef1f6", 0.5)
    star = emit_mat("nr_star", "#ffe98a", 1.4)
    B = Batch("nr_back")
    if broken:                                                        # jagged stumps left and right
        for (x, w, h) in ((-11.2, 1.6, 11.0), (-9.8, 1.4, 8.2), (-8.6, 1.2, 4.4), (-7.4, 1.4, 1.6), (8.2, 1.4, 2.2),
                          (9.6, 1.6, 6.4), (11.2, 1.7, 10.4)):
            B.box((x, Y, h / 2), (w, 0.6, h), wall)
        brick = mat("nr_brick", "#a5533f", 0.9)
        for i in range(34):
            a = rng.uniform(-9, 9)
            B.box((a, Y + rng.uniform(-3, 3.5), 0.35), (rng.uniform(.6, 1.7), rng.uniform(.5, 1.2), rng.uniform(.4, .9)), (wall, brick)[i % 2], rng.uniform(0, 90))
    else:
        x0, x1, z0, z1 = -7.0, 1.0, 3.0, 9.6
        B.box(((-X + x0) / 2, Y, H / 2), (x0 + X, 0.6, H), wall)
        B.box(((x1 + X) / 2, Y, H / 2), (X - x1, 0.6, H), wall)
        B.box(((x0 + x1) / 2, Y, z0 / 2), (x1 - x0, 0.6, z0), wall)
        B.box(((x0 + x1) / 2, Y, (z1 + H) / 2), (x1 - x0, 0.6, H - z1), wall)
        for z in (z0, z1):
            B.box(((x0 + x1) / 2, Y, z), (x1 - x0 + 0.8, 1.0, 0.35), trim)
        for x in (x0, x1):
            B.box((x, Y, (z0 + z1) / 2), (0.35, 1.0, z1 - z0), trim)
        for x in (x0 - 0.7, x1 + 0.7):
            B.box((x, Y + 0.7, 6.2), (1.5, 0.4, 7.6), mat("nr_curtain", "#e2566b", 0.9))
        for (x, z) in ((3.4, 10.4), (6.0, 9.2), (8.6, 10.6), (10.6, 8.6), (-9.6, 10.0), (-10.8, 7.4)):
            B.box((x, Y + 0.34, z), (0.5, 0.05, 0.5), star, 0)
    cutaway(B.build(), (0, Y, 0), (0, 1, 0))
    for sx in (-1, 1):
        W = Batch("nr_side%d" % sx)
        W.box((sx * X, (Y + YF) / 2, H / 2), (0.5, YF - Y, H), wall)
        W.box((sx * (X - 0.3), (Y + YF) / 2, 0.4), (0.15, YF - Y, 0.8), trim)
        if sx < 0:                                                    # toy shelf
            for z in (2.0, 4.2, 6.4):
                W.box((-X + 1.0, -3.0, z), (1.6, 6.0, 0.25), mat("nr_shelf", "#e9d2ae", 0.6))
                for j in range(4):
                    W.box((-X + 1.0, -5.0 + j * 1.35, z + 0.6), (0.8, 0.8, 0.95), mat("nr_toy%d" % ((j + int(z)) % 5), ("#ff6f59", "#ffd23f", "#06d6a0", "#7b5cff", "#4cc9f0")[(j + int(z)) % 5], 0.5), j * 17)
        cutaway(W.build(), (sx * X, 0, 0), (-sx, 0, 0))
    D = Batch("nr_bed")
    wood = mat("nr_bedwood", "#7b4a2b", 0.5)
    for x in (3.5, 9.7):
        for y in (-6.7, 2.2):
            D.box((x, y, 1.5), (0.6, 0.6, 3.0), wood)
    D.box((6.6, -2.2, 3.1), (6.8, 9.6, 0.5), wood)
    D.box((6.6, -2.2, 3.7), (6.4, 9.2, 0.8), mat("nr_matt", "#f5f3ee", 0.8))
    D.box((6.6, -0.9, 4.0), (6.7, 6.8, 0.55), mat("nr_blanket", "#3f7be0", 0.85))
    D.box((6.6, -5.6, 4.4), (4.2, 1.6, 0.7), mat("nr_pillow", "#fff8e6", 0.8))
    D.box((6.6, -7.0, 3.8), (6.8, 0.4, 5.6), wood)
    D.box((6.6, -6.4, 1.4), (6.4, 0.1, 2.8), mat("nr_dark", "#07060c", 1.0))
    for x in (3.45, 9.75):
        D.box((x, -2.2, 1.5), (0.1, 8.4, 2.9), mat("nr_dark", "#07060c", 1.0))
    D.build()
    S.point((-3.0, 9.5, 10.0), "#cfdcff", 900.0, 2.0)
    S.point((-9.5, 4.0, 6.0), "#ffc27a", 420.0, 0.8)
    S.point((-3.0, -11.5, 13.0), "#a9c1ff", 1600.0 if broken else 1100.0, 1.5)
    if broken:
        S.point((0, -6.0, 17.0), "#ffe2c0", 2200.0, 3.0)
