"""sky_gate: the guard's room at the entry of the town in the sky (saved set; metadata in sky_gate.json).

The gate_booth room (window x -2.5..4.5, lever post at (-3.9, 0.95), door at (8, 0)) on a floating island: outside the
window there is a grass ledge with the top of the rope ladder, then only clouds, sky and other islands. The glass is
foggy. Visitors stand outside at (1, -1.9). Looks: day (default), dusk.
"""
import importlib.util
import os

import sets as S
import sets_school as K
import sky_kit
from sets import Batch, mat, emit_mat

_sp = importlib.util.spec_from_file_location("setlib_gate_booth", os.path.join(os.path.dirname(os.path.abspath(__file__)), "gate_booth.py"))
GB = importlib.util.module_from_spec(_sp)
_sp.loader.exec_module(GB)


def _outside(rng, lk):
    dusk = lk.get("name") == "dusk"
    I = Batch("sg_island")
    sky_kit.island(I, -13, -17, 19, 1.0)
    I.box((3.5, -8.0, 0.02), (11.0, 16.0, 0.06), S.concrete_mat("sg_path", "#d8c8a4"))
    wood = mat("sg_wood", "#8a5a34", 0.8)
    for x in (-0.2, 3.2):                                                       # top of the ladder
        I.box((x, -16.6, 2.2), (0.5, 0.5, 4.4), wood)
    I.box((1.5, -16.6, 4.3), (4.4, 0.4, 0.4), wood)
    for sx in (-10.5, 16.5):
        for y in range(-15, 0, 3):
            I.box((sx, y, 1.2), (0.35, 0.35, 2.4), wood)
        I.box((sx, -8.0, 2.0), (0.2, 15.0, 0.3), wood)
    leaf, trunk = mat("sg_leaf", "#3f9a3a", 0.9), mat("sg_trunk", "#7a4f2c", 0.9)
    K._round_tree(I, -8.0, -12.5, 1.2, leaf, trunk, rng)
    K._round_tree(I, 13.6, -11.0, 1.4, leaf, trunk, rng)
    sky_kit.island(I, -46, -78, -24, -60, top=6.0)                              # far islands
    sky_kit.island(I, 30, -92, 58, -70, top=11.0)
    for (x, y, z) in ((-39, -68, 6.0), (-31, -70, 6.0), (38, -80, 11.0), (50, -82, 11.0)):
        I.box((x, y, z + 2.2), (5, 5, 4.4), mat("sg_house%d" % x, "#f3e3c3" if x < 0 else "#d9e8f5", 0.8))
        I.cone((x, y, z + 4.4), 4.4, 0.2, 3.2, mat("sg_roof%d" % x, "#c8553d", 0.7), 4)
    I.build()
    tint = "#ffd9c0" if dusk else "#ffffff"
    pf = [(rng.uniform(-70, 74), -rng.uniform(30, 120), rng.uniform(-12, 16), rng.uniform(3.5, 7.5)) for _ in range(34)]
    pf += [(rng.uniform(-60, 60), -rng.uniform(20, 60), -rng.uniform(5, 9), rng.uniform(4, 7)) for _ in range(20)]
    sky_kit.clouds("sg_clouds", pf, 0.18 if dusk else 0.3, tint)
    F = Batch("sg_fog")                                                         # foggy glass: thicker at the edges
    a, b = emit_mat("sg_fog1", "#eef6ff", 0.8, alpha=0.07), emit_mat("sg_fog2", "#eef6ff", 0.8, alpha=0.2)
    cx, cz, w, h = 1.0, 4.6, 7.0, 6.0
    F.box((cx, 0.02, cz), (w, 0.02, h), a)
    F.box((cx, 0.06, GB.WZ0 + 0.6), (w, 0.02, 1.2), b)
    F.box((cx, 0.06, GB.WZ1 - 0.4), (w, 0.02, 0.8), b)
    for x in (GB.WX0 + 0.4, GB.WX1 - 0.4):
        F.box((x, 0.1, cz), (0.8, 0.02, h), b)
    S.cutaway(F.build(shadows=False), (0, 0, 0), (0, 1, 0))
    S.point((1.0, 1.4, 6.0), "#ffe6c4", 160.0 if dusk else 60.0, 0.7)           # light on the visitor's face
    S.point((-2.6, 0.9, 6.8), "#ffe2b8", 260.0, 0.9)                            # and on the guard's


def build(rng, lk):
    GB.build(rng, lk, outside=_outside)
