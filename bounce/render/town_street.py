"""The detailed street built from town_kit (sets nice_street, nice_street_dark)."""
import random

import bpy

import sets as S
import sets_school as K
import town_kit as T

WALKW = (-4.0, 9.0)


def street(rng, lk):
    night = bool(lk.get("night")) or lk.get("name") == "night"
    S.plane("tn_grass", -500, -500, 500, 500, -.02, S.tex_mat("tn_grass", "grass", tile=11.0, tint="#63c92c", tint_mix=.8, bright=1.2, rough=.95, normal=.9))
    S.plane("tn_road", -300, 9.6, 300, 31.6, .02, S.tex_mat("tn_road", "asphalt", tile=10.0, tint="#50505a", tint_mix=.3, bright=1.02, rough=.9, normal=.6))
    R = random.Random(5)
    G = T.Mesh("tn_ground", R, night)
    T.road(G, -132, 132, 9.6, 31.6, WALKW)
    G.build()
    H = T.Mesh("tn_houses", R, night)
    Y = -24
    H.at(0, Y); T.colonial(H, "#6fa8cc", "#46505f", "#c23a32")
    H.at(-42, Y); T.victorian(H, "#e39aa6", "#4d4a6b", "#6a3f8f")
    H.at(42, Y); T.craftsman(H, "#edc069", "#8a4f38", "#2f6b54")
    H.at(-84, Y); T.craftsman(H, "#8fc49a", "#5a4a44", "#b5532f")
    K.text("BAKERY", (83, Y + 6 + 1.2, 12.55), 2.0, "#ffe9b8", extrude=.08)
    H.at(84, Y + 6); T.bakery(H)
    H.at(122, Y); T.colonial(H, "#efe6d4", "#6d3a33", "#2b5d8a", shutters="#7a2f2a")
    H.build()
    F = T.Mesh("tn_yard", R, night)
    for x0, x1 in ((-126, -87), (-77, -63.5), (-61, -45), (-35, -21.5), (-20, -3), (3, 20), (21.5, 31.5), (39.5, 48), (58, 63.5), (104, 132)):
        T.picket_fence(F, x0, x1, -5.0)
    for x, w in ((0, 5), (-40, 4.6), (36, 5), (-90, 5)):
        F.at(0, 0); T.cobble_path(F, x - w / 2, x + w / 2, Y + 9.5, -4.1)
    F.box((53.5, -13, .03), (10.5, 18, .2), "#c9c2b8", "stone")
    F.box((-72.5, -13, .03), (10.5, 18, .2), "#c9c2b8", "stone")
    for x in (-52, -17.5, 17.5, 57):
        T.street_lamp(F, x, 7.6)
    T.hydrant(F, 24, 7.0)
    for x, c in ((4.4, "#3f7be0"), (-37, "#d8342c"), (39.6, "#2f8f63"), (108, "#f1a208")):
        T.mailbox(F, x, -3.3, c)
    T.bench(F, -27, -2.4)
    T.car(F, 53.5, -11, 90, "#3f8fd8")
    T.car(F, -72.5, -11, 90, "#f1b02a")
    for x in (-12.5, 12.5):                                              # flower beds in front of the porch
        T.flowers(F, x - 6, x + 6, Y + 7.2, Y + 8.8, 0, 90, 1.0)
    T.flowers(F, -48, -43, Y + 2.6, Y + 4.2, 0, 60, 1.0)
    T.flowers(F, -19, -4, -6.6, -5.6, 0, 110, .9)
    T.flowers(F, 4, 19, -6.6, -5.6, 0, 110, .9)
    F.build()
    for i, (x, y, s, c) in enumerate(((-21, -31, 1.25, "#5fae42"), (21.5, -34, 1.3, "#6bb53f"), (-61, -30, 1.2, "#79bd44"), (63.5, -33, 1.2, "#58a640"),
                                      (-104, -15, 1.2, "#5fae42"), (105, -30, 1.2, "#6bb53f"))):
        T.tree(x, y, s, c, i)
    for i in range(24):
        x = -130 + i * 11.4 + R.uniform(-3, 3)
        T.tree(x, -58 - R.uniform(0, 12), R.uniform(1.5, 2.1), ("#5fae42", "#4f9c46", "#7dbb48")[i % 3], i, .5)
    for i in range(26):
        T.pine(-150 + i * 12 + R.uniform(-3, 3), -86 - R.uniform(0, 16), R.uniform(1.5, 2.2), seed=i)
    for x0, x1, y in ((-15, -4.6, Y + 6.9 - .2), (4.6, 15, Y + 6.9 - .2)):
        pass
    for i, (x, y, r, b) in enumerate(((-16.6, Y + 4, 1.7, "#ff9ecb"), (16.6, Y + 4, 1.7, "#ff9ecb"), (-27, Y + 1.5, 1.8, "#ffffff"), (-55, Y + 2, 1.6, "#ffe066"), (26, Y + 7.6, 1.5, "#ff6f91"), (45.5, Y + 7.8, 1.5, "#ffffff"))):
        T.bush(x, y, r, "#58a045", b, i)
    T.grass_tufts(-64, 64, Y + 1, -4.2, 9000, R, [(-2.6, -40, 2.6, 0), (48, -40, 59, 0), (-42.5, -40, -37.5, 0), (33.5, -40, 38.5, 0)])
    T.grass_tufts(-64, 64, 32.7, 40, 3000, R)
