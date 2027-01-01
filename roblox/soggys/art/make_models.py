"""Makes every model and writes art/models.json and art/layout.json. tools/build packs those into the game.

Run from this game's folder:  python art/make_models.py        (needs: pip install bpy numpy)
"""
import base64
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
import numpy as np  # noqa: E402

import draw  # noqa: E402
import park  # noqa: E402
import soggy  # noqa: E402
from kit import rot  # noqa: E402


def bake_shadows(objects):
    """Darkens corners and gaps (Blender calls this ambient occlusion). Returns name -> shade per corner point."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.world = scene.world or bpy.data.worlds.new("w")
    scene.world.light_settings.distance = 6
    shades = {}
    for name, obj in objects.items():
        attr = obj.data.color_attributes.new("AO", "FLOAT_COLOR", "POINT")
        obj.data.color_attributes.active_color = attr
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
        got = np.zeros(len(obj.data.vertices) * 4, np.float32)
        obj.data.color_attributes["AO"].data.foreach_get("color", got)
        shades[name] = got.reshape(-1, 4)[:, 0]
    return shades


def both_sides(v, f, c):
    """Roblox only draws the front of a triangle, so thin things get a second layer facing the other way."""
    return np.concatenate([v, v]), np.concatenate([f, f[:, ::-1] + len(v)]), np.concatenate([c, c])


def pack(v, f, c):
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    low, high = v.min(0), v.max(0)
    size = np.maximum(high - low, 1e-4)
    points = np.round((v - low) / size * 65535).astype("<u2")
    raw = points.tobytes() + np.round(c).astype(np.uint8).tobytes() + f.astype("<u2").tobytes()
    return {"center": ((low + high) / 2).round(4).tolist(), "size": size.round(4).tolist(), "points": len(v), "triangles": len(f),
            "data": base64.b64encode(raw).decode()}


def main():
    draw.start()
    models, places, solids = park.build()
    duck = soggy.build()

    objects, arrays = {}, {}
    for name, (mat, mesh, opts) in models.items():
        arrays[name] = mesh.arrays()
        spot = next((p for p in places if p["name"] == name), None) if opts.get("only_copies") else None
        objects[name] = draw.place(name, arrays[name], mat, rot(0, spot["turn"], 0) if spot else None, spot["at"] if spot else (0, 0, 0))
    park_shade = bake_shadows({n: o for n, o in objects.items() if models[n][0] != "Neon"})
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objects = {}
    for name, (joint, mat, mesh) in duck.items():
        arrays[name] = mesh.arrays()
        objects[name] = draw.place(name, arrays[name], mat)
    duck_shade = bake_shadows({n: o for n, o in objects.items() if duck[n][1] != "Neon"})

    out = {}
    for name, (v, f, c) in arrays.items():
        assert len(v) < 60000 and len(f) < 20000, (name, len(v), len(f))
        shade = park_shade.get(name, duck_shade.get(name))
        if shade is not None:
            c = c * (0.4 + 0.6 * np.clip(shade * 1.15, 0, 1))[:, None]
        if name in models and models[name][2].get("two"):
            v, f, c = both_sides(v, f, c)
        out[name] = pack(v, f, c)
        if name in duck:
            out[name].update(joint=duck[name][0], material=duck[name][1])
        else:
            mat, _, opts = models[name]
            out[name].update(material=mat, held=bool(opts.get("held")), copies=bool(opts.get("only_copies")))
    with open(os.path.join(HERE, "models.json"), "w") as file:
        json.dump(out, file)
    layout = {
        "solids": solids, "places": places, "path": park.PATH.round(3).tolist(), "tube": park.TUBE, "water": park.WATER,
        "pool": park.POOL, "patrol": park.PATROL, "cabins": park.CABINS, "lamps": park.LAMPS, "top": park.TOP,
        "bounds": [park.WEST, park.EAST, park.NORTH, park.SOUTH],
        "walk": [n for spot in park.walkable((-76, 0, 0)) for n in spot],
        "joints": {k: {"parent": p, "at": list(at)} for k, (p, at) in soggy.JOINTS.items()},
    }
    with open(os.path.join(HERE, "layout.json"), "w") as file:
        json.dump(layout, file, default=float)
    print("spots he can walk:", len(layout["walk"]) // 3)
    print("models:", len(out), " triangles:", sum(m["triangles"] for m in out.values()), " points:", sum(m["points"] for m in out.values()))


if __name__ == "__main__":
    main()
