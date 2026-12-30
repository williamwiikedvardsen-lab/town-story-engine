"""gate_booth: the night guard's booth at the town gate (saved set; metadata in gate_booth.json).

Actors inside stand at y 2..8; whoever wants to come in stands OUTSIDE at (1, -1.9) behind the big window (glass
x -2.5..4.5, wall at y 0). The lever goes at (-3.9, 0.9) and the door at (8, 0) as props ("lever", "booth_door").
Outside: a dirt road, a fence, dark trees and pairs of red eyes. Every wall and the ceiling are cutaways, so the
camera can look in from outside too. Looks: night (default), day.
"""
import proplib  # noqa: F401  (props share its materials)
import sets as S
import sets_school as K
from sets import Batch, mat, emit_mat, plane, cutaway

X0, X1, Y1, H = -12.0, 12.0, 14.0, 10.5
WX0, WX1, WZ0, WZ1 = -2.5, 4.5, 1.6, 7.6          # window opening
DX0, DX1, DH = 6.0, 10.0, 7.4                     # doorway


def build(rng, lk, outside=None):
    """outside: None = the dark road below, or a function (rng, lk) that builds another view (see sky_gate.py)."""
    night = lk.get("name") not in ("day", "dusk")
    if outside is None:
        plane("gb_ground", -300, -300, 300, 300, 0.0, S.grass_mat("gb_grass"))
    G = Batch("gb_road")
    if outside is None:
        G.box((3.0, -40.0, 0.03), (16.0, 80.0, 0.06), S.concrete_mat("gb_dirt", "#6d6458" if night else "#c9b590"))
    G.box((0, 20.0, 0.05), (X1 - X0 + 40, 40.0, 0.1), mat("gb_floor", "#7c6a58", 0.6))
    for i in range(-9, 22):
        G.box((X0 + i * 2.0, 20.0, 0.11), (0.08, 40.0, 0.02), mat("gb_seam", "#54463a", 0.8))
    G.build(shadows=False)

    wall, low = mat("gb_wall", "#4f6b7a", 0.8), mat("gb_low", "#34495a", 0.7)
    trim, metal = mat("gb_trim", "#d9dee3", 0.45), mat("gb_metal", "#8a939c", 0.35)

    F = Batch("gb_front")                                                       # front wall, around window + door
    F.box(((X0 + WX0) / 2, 0, H / 2), (WX0 - X0, 0.5, H), wall)
    F.box(((WX1 + DX0) / 2, 0, H / 2), (DX0 - WX1, 0.5, H), wall)
    F.box(((DX1 + X1) / 2, 0, H / 2), (X1 - DX1, 0.5, H), wall)
    F.box(((DX0 + DX1) / 2, 0, (DH + H) / 2), (DX1 - DX0, 0.5, H - DH), wall)
    cx, w = (WX0 + WX1) / 2, WX1 - WX0
    F.box((cx, 0, WZ0 / 2), (w, 0.5, WZ0), low)
    F.box((cx, 0, (WZ1 + H) / 2), (w, 0.5, H - WZ1), wall)
    for z in (WZ0, WZ1):
        F.box((cx, 0, z), (w + 0.6, 0.8, 0.3), trim)
    for x in (WX0, WX1):
        F.box((x, 0, (WZ0 + WZ1) / 2), (0.3, 0.8, WZ1 - WZ0), trim)
    glare = emit_mat("gb_glare", "#dff3ff", 0.9, alpha=0.16)                    # the glass: soft streaks at its edges
    for (x, z, gw, gh) in ((WX0 + 0.6, 5.4, 0.35, 3.6), (WX0 + 1.1, 5.0, 0.14, 3.0), (WX1 - 0.6, 3.6, 0.35, 3.0),
                           (WX1 - 1.05, 3.9, 0.14, 2.4)):
        F.box((x, -0.05, z), (gw, 0.02, gh), glare)
    cutaway(F.build(), (0, 0, 0), (0, 1, 0))

    def side(name, c, size, p, n, extra=None):
        B = Batch(name)
        B.box((c[0], c[1], H / 2), (size[0], size[1], H), wall)
        B.box((c[0] + n[0] * 0.1, c[1] + n[1] * 0.1, 1.5), (size[0], size[1], 3.0), low)
        if extra:
            extra(B)
        cutaway(B.build(), p, n)

    def back(B):                                                               # seen when the camera looks in
        B.box((-5.0, Y1 - 0.4, 5.6), (6.0, 0.2, 4.0), mat("gb_cork", "#b98a56", 0.9))        # notice board
        for i, c in enumerate(("#f8fafc", "#fde68a", "#fca5a5", "#bfdbfe", "#f8fafc", "#bbf7d0")):
            B.box((-7.0 + (i % 3) * 2.0, Y1 - 0.55, 6.5 - (i // 3) * 1.9), (1.3, 0.06, 1.5), mat("gb_note%d" % i, c, 0.8))
        B.box((5.0, Y1 - 1.0, 2.0), (6.5, 1.8, 0.3), mat("gb_desk", "#7c4a24", 0.6))          # desk + monitors
        for x in (2.2, 7.8):
            B.box((x, Y1 - 1.0, 1.0), (0.4, 1.6, 2.0), mat("gb_leg", "#5b3417", 0.7))
        for x in (3.6, 6.4):
            B.box((x, Y1 - 1.1, 3.4), (2.3, 0.4, 1.7), mat("gb_mon", "#1f2937", 0.5))
            B.box((x, Y1 - 1.32, 3.4), (2.0, 0.04, 1.4), emit_mat("gb_screen", "#4fd1a5", 0.9))

    def left(B):
        for i in range(3):                                                      # lockers
            B.box((X0 + 0.9, 6.0 + i * 2.1, 3.4), (1.6, 2.0, 6.8), mat("gb_lock%d" % i, "#b4533c", 0.5))
            B.box((X0 + 1.75, 6.6 + i * 2.1, 3.6), (0.1, 0.2, 0.7), metal)

    def right(B):
        B.box((X1 - 0.4, 7.0, 5.8), (0.2, 4.4, 3.2), mat("gb_map", "#e8d9a8", 0.8))           # town map
        for (y, z, a, b) in ((6.2, 6.2, 1.2, 0.8), (8.0, 5.4, 1.0, 1.2), (7.2, 5.0, 0.8, 0.5)):
            B.box((X1 - 0.52, y, z), (0.04, a, b), mat("gb_mapdot", "#6aa35a", 0.8))

    side("gb_back", (0, Y1), (X1 - X0, 0.5), (0, Y1, 0), (0, -1, 0), back)
    side("gb_left", (X0, Y1 / 2), (0.5, Y1), (X0, 0, 0), (1, 0, 0), left)
    side("gb_right", (X1, Y1 / 2), (0.5, Y1), (X1, 0, 0), (-1, 0, 0), right)
    C = Batch("gb_ceiling")
    C.box((0, Y1 / 2, H + 0.2), (X1 - X0, Y1, 0.4), mat("gb_ceil", "#3b4a55", 0.9))
    C.box((0, 6.0, H - 0.1), (5.0, 1.2, 0.2), emit_mat("gb_tube", "#ffeecb", 2.0))
    cutaway(C.build(shadows=False), (0, 0, H), (0, 0, -1))

    K.area_light((0, 6.5, H - 0.4), (7.0, 5.0), 420.0 if night else 520.0, "#ffe7bf", shadow=True, square=True)
    S.point((-3.0, 7.0, 6.5), "#ffe9c8", 90.0, 1.0)
    if outside is not None:
        return outside(rng, lk)
    O = Batch("gb_out")                                                         # outside
    wood = mat("gb_fence", "#5a4632", 0.9)
    for sx in (-1, 1):
        for i in range(12):
            O.box((3.0 + sx * 9.5, -7.0 - i * 4.0, 2.0), (0.5, 0.5, 4.0), wood)
        for z in (1.4, 3.0):
            O.box((3.0 + sx * 9.5, -29.0, z), (0.25, 46.0, 0.4), wood)
    leaf, trunk = mat("gb_leaf", "#1f4a30" if night else "#3f9a3a", 0.9), mat("gb_trunk", "#4a3524", 0.9)
    for k in range(34):
        sx = -1 if k % 2 else 1
        K._round_tree(O, 3.0 + sx * rng.uniform(14, 44), -6.0 - rng.uniform(0, 62), rng.uniform(1.3, 2.3), leaf, trunk, rng)
    for x in range(-24, 32, 6):
        K._round_tree(O, x, -72.0 - rng.uniform(0, 8), rng.uniform(2.0, 2.8), leaf, trunk, rng)
    O.box((-3.8, -7.0, 5.0), (0.4, 0.4, 10.0), metal)                          # road lamp
    O.box((-2.9, -7.0, 10.0), (2.2, 0.5, 0.35), metal)
    O.box((-2.2, -7.0, 9.75), (1.0, 0.45, 0.15), emit_mat("gb_bulb", "#ffe0a0", 6.0 if night else 0.6))
    if night:
        eyes = emit_mat("gb_eyes", "#ff3b30", 7.0)
        for (x, y, z, s) in ((-9.5, -22, 3.4, 1.0), (13.5, -26, 4.4, 1.2), (-12, -36, 5.5, 1.4), (17, -17, 2.8, 0.9),
                             (-7.8, -13, 2.4, 0.8), (12.6, -40, 6.0, 1.5)):
            for dx in (-0.45, 0.45):
                O.box((x + dx * s, y, z), (0.42 * s, 0.1, 0.22 * s), eyes)
    O.build()

    if night:
        S.point((1.5, -6.5, 7.5), "#bcd0ff", 420.0, 0.8)                        # cold light on whoever waits outside
        S.point((-2.6, 0.9, 6.8), "#ffe2b8", 330.0, 0.9)                        # keeps the face at the lever readable
        S.point((1.0, 1.6, 5.6), "#ffdca8", 70.0, 0.6)                          # warm spill through the window
        S.point((3.0, -18.0, 9.0), "#7f93ff", 700.0, 1.5)
