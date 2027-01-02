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

import chomps  # noqa: E402
import draw  # noqa: E402
import guard  # noqa: E402
import lobby  # noqa: E402
import park  # noqa: E402
import penguin  # noqa: E402
import river  # noqa: E402
import shop  # noqa: E402
import soggy  # noqa: E402
import under  # noqa: E402
import wave  # noqa: E402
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
    lobby.build()
    shop.build()
    mascots = {"Soggy": soggy.build(), "Chomps": chomps.build(), "Penguin": penguin.build(), "Guard": guard.build()}

    objects, arrays = {}, {}
    for name, (mat, mesh, opts) in models.items():
        arrays[name] = mesh.arrays()
        spot = next((p for p in places + lobby.places if p["name"] == name), None) if opts.get("only_copies") else None
        objects[name] = draw.place(name, arrays[name], mat, rot(0, spot["turn"], 0) if spot else None, spot["at"] if spot else (0, 0, 0))
    for name, obj in objects.items():  # things that move or are far away don't darken the rest
        opts = models[name][2]
        far = (0, 400, 0) if opts.get("ending") else (600 + 40 * list(objects).index(name), 0, 0) if any(opts.get(k) for k in ("moves", "floats", "held")) else (0, 0, 0)
        obj.location = far
    park_shade = bake_shadows({n: o for n, o in objects.items() if models[n][0] != "Neon"})
    pieces = {}
    for who, body in mascots.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        objects = {}
        for name, (joint, mat, mesh) in body.items():
            pieces[name] = (who, joint, mat)
            arrays[name] = mesh.arrays()
            objects[name] = draw.place(name, arrays[name], mat)
        park_shade.update(bake_shadows({n: o for n, o in objects.items() if body[n][1] != "Neon"}))

    out = {}
    for name, (v, f, c) in arrays.items():
        assert len(v) < 60000 and len(f) < 20000, (name, len(v), len(f))
        shade = park_shade.get(name)
        if shade is not None:
            c = c * (0.4 + 0.6 * np.clip(shade * 1.15, 0, 1))[:, None]
        if name in models and models[name][2].get("two"):
            v, f, c = both_sides(v, f, c)
        out[name] = pack(v, f, c)
        if name in pieces:
            who, joint, mat = pieces[name]
            out[name].update(who=who, joint=joint, material=mat)
        else:
            mat, _, opts = models[name]
            out[name].update(material=mat, **{k: True for k in ("held", "moves", "floats", "ending", "lobby") if opts.get(k)})
            if opts.get("only_copies"):
                out[name]["copies"] = True
            if opts.get("clear"):
                out[name]["clear"] = opts["clear"]  # how see-through it is
    with open(os.path.join(HERE, "models.json"), "w") as file:
        json.dump(out, file)
    layout = {
        "solids": solids, "places": places, "path": park.PATH.round(3).tolist(), "tube": park.TUBE, "water": park.WATER,
        "pool": park.POOL, "patrol": park.PATROL, "patrolWave": park.PATROL_WAVE, "cabins": park.CABINS, "lamps": park.LAMPS, "top": park.TOP,
        "bounds": [park.WEST, park.EAST, park.NORTH, park.SOUTH],
        "gate": [*park.GATE, park.NORTH],
        "wave": {"x": [wave.X0, wave.X1], "z": [park.FAR, wave.BEACH], "deep": wave.DEEP, "bottom": wave.BOTTOM, "water": wave.WATER, "island": wave.ISLAND, "mouth": wave.MOUTH, "ring": wave.RING},
        "river": {"doors": [[*d, park.SOUTH] for d in park.DOORS], "doorHigh": park.DOOR_HIGH, "statues": river.STATUES, "homes": river.HOMES, "patrol": river.PATROL, "water": river.WATER},
        "glows": [{"at": list(l[:3]), "color": l[3], "range": l[4], "bright": l[5]} for l in river.LIGHTS],
        "lobby": {"places": lobby.places, "solids": lobby.solids, "start": lobby.START, "pads": lobby.PADS, "size": lobby.PAD, "lamps": lobby.LAMPS, "board": lobby.BOARD, "head": lobby.HEAD, "sign": lobby.SIGN, "drinks": lobby.VENDING, "shop": shop.layout()},
        "cellar": under.layout(),
        "walk": [n for spot in park.walkable((-76, 0, 0)) for n in spot],
        "joints": {who: {k: {"parent": p, "at": list(at)} for k, (p, at) in m.JOINTS.items()} for who, m in (("Soggy", soggy), ("Chomps", chomps), ("Penguin", penguin), ("Guard", guard))},
    }
    with open(os.path.join(HERE, "layout.json"), "w") as file:
        json.dump(layout, file, default=float)
    print("spots he can walk:", len(layout["walk"]) // 3)
    print("models:", len(out), " triangles:", sum(m["triangles"] for m in out.values()), " points:", sum(m["points"] for m in out.values()))


if __name__ == "__main__":
    main()
