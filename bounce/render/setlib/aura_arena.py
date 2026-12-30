"""aura_arena: the town's neon dance-battle floor at night (saved set; metadata in aura_arena.json).

Dancers on the lit floor (x -12..12, y -8..8; tiles swap brightness on every beat at 120 bpm / 24 fps), the crowd at
y -10..-7, speaker towers left and right, a glowing AURA BATTLE arch behind (y -15), town houses in the dark.
"""
import bpy

import sets as S
import sets_school as K
import maze_kit as M
from sets import Batch, mat, emit_mat, plane

COL = ("#ff3fa4", "#25c9ff", "#ffd23f", "#7b5cff")


def _blink(m, on_even, hi=1.5, lo=0.28):
    s = next(n for n in m.node_tree.nodes if n.type == "EMISSION").inputs["Strength"]
    for b in range(40):
        s.default_value = hi if (b % 2 == 0) == on_even else lo
        s.keyframe_insert("default_value", frame=1 + b * 12)
        s.keyframe_insert("default_value", frame=11 + b * 12)


def build(rng, lk):
    plane("aa_ground", -300, -300, 300, 300, 0.0, S.concrete_mat("aa_ground", "#4a4a5c"))
    F = Batch("aa_floor")
    F.box((0, 8, 0.03), (25.0, 33.0, 0.06), mat("aa_base", "#11131f", 0.4))
    mats = [[emit_mat("aa_tile%d%d" % (i, j), c, 1.0) for i, c in enumerate(COL)] for j in (0, 1)]
    for j in (0, 1):
        for m in mats[j]:
            _blink(m, j == 0)
    for ix in range(12):
        for iy in range(16):
            F.box((-11 + ix * 2, -7 + iy * 2, 0.07), (1.8, 1.8, 0.06), mats[(ix + iy) % 2][(ix * 3 + iy) % 4])
    F.build(shadows=False)
    B = Batch("aa_stage")
    dark, steel = mat("aa_dark", "#15161f", 0.5), mat("aa_steel", "#6b7280", 0.3)
    for sx in (-1, 1):
        for k in range(3):                                                       # speaker towers
            B.box((sx * 15.5, -11.5, 2.1 + k * 4.2), (5.0, 3.4, 4.0), dark)
            B.cone((sx * 15.5, -9.78, 1.0 + k * 4.2), 0.01, 0.01, 0.01, dark, 6)
            for (dz, w) in ((-0.5, 2.6), (1.35, 1.1)):
                B.box((sx * 15.5, -9.75, 2.1 + k * 4.2 + dz), (w, 0.12, w), steel)
                B.box((sx * 15.5, -9.67, 2.1 + k * 4.2 + dz), (w * 0.72, 0.12, w * 0.72), dark)
        B.box((sx * 10.5, -15.0, 10.5), (0.9, 0.9, 21.0), steel)
        B.box((sx * 9.9, -14.6, 10.0), (0.2, 0.2, 19.0), emit_mat("aa_neon%d" % sx, COL[0] if sx < 0 else COL[1], 4.0))
    B.box((0, -15.0, 20.7), (22.0, 1.0, 4.2), dark)
    B.box((0, -14.42, 22.7), (21.6, 0.15, 0.2), emit_mat("aa_neonT", COL[2], 4.0))
    B.box((0, -14.42, 18.7), (21.6, 0.15, 0.2), emit_mat("aa_neonB", COL[2], 4.0))
    B.build()
    K.text("AURA BATTLE", (0, -14.35, 19.9), 2.5, "#ffffff", emit=3.0)
    m = M.materials(lk)
    H = Batch("aa_town")
    M.houses(H, m, rng, [(-34, -30, 0, 1.1), (-12, -40, 0, 1.2), (12, -40, 0, 1.1), (34, -30, 0, 1.2), (-44, 0, 270, 1.1),
                         (44, 0, 90, 1.1)], True)
    leaf, trunk = mat("aa_leaf", "#1f4a30", 0.9), mat("aa_trunk", "#4a3524", 0.9)
    for (x, y) in ((-24, -24), (24, -24), (-28, -8), (28, -8), (0, -34)):
        K._round_tree(H, x, y, 1.6, leaf, trunk, rng)
    H.build()
    S.point((0, 9.0, 9.0), "#fff1e0", 900.0, 1.2)                                # keeps faces readable
    S.point((-9.0, -5.0, 8.0), COL[0], 500.0, 1.0)
    S.point((9.0, -5.0, 8.0), COL[1], 500.0, 1.0)
