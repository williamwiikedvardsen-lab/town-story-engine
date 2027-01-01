"""Draws the finished park at night from a few places, using the same models the game uses.

Run:  python art/night.py <picture folder> [view ...]
  or, to draw real moments saved by `lune run tests/pictures`:  python art/night.py <picture folder> shots.json [moment ...]
"""
import base64
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
import numpy as np  # noqa: E402

import draw  # noqa: E402
from kit import Mesh, rot  # noqa: E402

VIEWS = {  # eye, looking at, width of view, flashlight, where Soggy is, his turn
    "arrive": ((-78, 5.2, 4), (10, 9, -4), 70, True, (-16, -2, 0), 80),
    "pool": ((-30, 2.4, 17), (30, 9, -12), 72, True, (-4, -8.3, 6), 130),
    "tower": ((60, 49.3, -28), (52, 43.5, 6), 75, True, None, 0),
    "slide": ((22, -3.5, 13), (44, 20, -14), 80, True, None, 0),
    "gate": ((-66, 5, -5), (-90, 7, 2), 70, True, None, 0),
    "inside": ((52, 31, -31), (38, 27, -34), 85, True, None, 0),
    "chase": ((-52, 4.6, 33), (-60, 5.0, 14), 62, True, (-58.5, 0, 16), 150),
    "hide": ((-34, 4.9, 53.6), (-31, 4.3, 36), 70, False, (-31, 0, 43), 180),
}


def unpack(m):
    raw = base64.b64decode(m["data"])
    n, t = m["points"], m["triangles"]
    size, center = np.array(m["size"]), np.array(m["center"])
    v = np.frombuffer(raw[:n * 6], "<u2").reshape(n, 3) / 65535.0 * size + center - size / 2
    c = np.frombuffer(raw[n * 6:n * 9], np.uint8).reshape(n, 3)
    f = np.frombuffer(raw[n * 9:], "<u2").reshape(t, 3).astype(int)
    return v, f, c


def park_parts(models, layout):
    for name, m in models.items():
        if name.startswith("Soggy") or m["held"]:
            continue
        if m["copies"]:
            for k, p in enumerate(q for q in layout["places"] if q["name"] == name):
                draw.place(name + str(k), unpack(m), m["material"], rot(0, p["turn"], 0), p["at"])
        else:
            draw.place(name, unpack(m), m["material"])


def scenery(layout):
    # shallow green water
    x0, x1, z0, z1 = layout["pool"]
    bpy.ops.mesh.primitive_plane_add(size=1)
    water = bpy.context.object
    water.location, water.scale = ((x0 + x1) / 2, -(z0 + z1) / 2, layout["water"]), (x1 - x0, z1 - z0, 1)
    mat = bpy.data.materials.new("water")
    mat.use_nodes = True
    b = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (0.02, 0.06, 0.02, 1)
    b.inputs["Roughness"].default_value, b.inputs["Alpha"].default_value = 0.06, 0.82
    water.data.materials.append(mat)
    # lights, the same ones as in the game
    draw.light("SUN", (20, 60, 30), (120, 150, 210), 0.14, aim_at=(0, 0, 0))
    for x, z, turn in layout["lamps"]:
        p = np.array([x, 14.6, z]) + rot(0, turn, 0) @ np.array([0, 0, -3.2])
        draw.light("SPOT", p, (255, 196, 120), 16000, 0.5, p - [0, 10, 0], 120, 0.8)
    draw.light("POINT", (72, 31, 31), (80, 255, 225), 9000, 6)
    draw.light("POINT", (73, 22, 31), (255, 80, 120), 5500, 5)
    draw.fog(0.0045, (150, 180, 200), (-130, -14, -110), (130, 70, 100))


def torch(eye, at, power=26000):
    draw.light("SPOT", eye, (255, 244, 220), power, 0.15, at, 46, 0.7)


def frame(c):
    """12 numbers from Roblox: a place and a turn."""
    return np.array(c[3:]).reshape(3, 3), np.array(c[:3])


def player(c, sit):
    """A plain stand-in for your avatar (in the game it is your own)."""
    r, at = frame(c)
    m = Mesh()
    shirt, skin, jeans = (70, 86, 120), (222, 178, 140), (44, 46, 60)
    m.egg((0, 1.6, 0), (0.62, 0.62, 0.62), skin)
    m.box((2, 2, 1), (0, 0, 0), shirt, bevel=0.15)
    m.box((0.95, 2, 0.95), (-1.5, 0, 0), shirt, bevel=0.15)
    if sit:
        m.box((0.95, 2, 0.95), (1.5, 0, 0), shirt, bevel=0.15)
    else:
        m.box((0.95, 0.95, 2), (1.5, 0.5, -0.6), shirt, bevel=0.15)
    for x in (-0.5, 0.5):
        m.box((0.95, 0.95, 2) if sit else (0.95, 2, 0.95), (x, -1.3, -0.8) if sit else (x, -2, 0), jeans, bevel=0.15)
    draw.place("me", m.arrays(), "SmoothPlastic", r, at)


def main():
    folder, wanted = sys.argv[1], sys.argv[2:] or list(VIEWS)
    models = json.load(open(os.path.join(HERE, "models.json")))
    layout = json.load(open(os.path.join(HERE, "layout.json")))
    shots = {}
    if wanted[0].endswith(".json"):
        shots = json.load(open(os.path.join(folder, wanted[0])))
        wanted = wanted[1:] or list(shots)
    for view in wanted:
        began = time.time()
        draw.start()
        park_parts(models, layout)
        scenery(layout)
        if shots:
            s = shots[view]
            for name, c in s["parts"].items():
                r, at = frame(c)
                m = dict(models[name], center=[0, 0, 0])
                draw.place(name, unpack(m), m["material"], r, at)
            if s["show"]:
                player(s["me"], s["sit"])
            if s["torch"]:
                r, at = frame(s["beam"])
                torch(at, at - r[:, 2] * 20, 15000 if view == "scare" else 26000)
            if s["glow"]:
                draw.light("POINT", frame(s["beam"])[1], (190, 225, 215), 1400, 0.4)
            r, eye = frame(s["camera"])
            # Roblox measures the view top to bottom, Blender side to side
            fov = np.degrees(2 * np.arctan(np.tan(np.radians(s["fov"]) / 2) * 16 / 9))
            draw.shoot(os.path.join(folder, "shot_" + view + ".png"), eye, eye - r[:, 2] * 10, fov, (960, 540), 12, (9, 14, 26), 0.5, 0.9)
        else:
            eye, at, fov, lit, duck, turn = VIEWS[view]
            for name, m in models.items():
                if name.startswith("Soggy") and duck is not None:
                    draw.place(name, unpack(m), m["material"], rot(0, turn, 0), duck)
            if lit:
                torch(np.array(eye) + [0.8, -0.9, 0], at)
            draw.shoot(os.path.join(folder, view + ".png"), eye, at, fov, (960, 540), 12, (9, 14, 26), 0.5, 0.9)
        print(view, round(time.time() - began, 1), "s")


main()
