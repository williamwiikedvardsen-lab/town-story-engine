"""Draws the finished park at night from a few places, using the same models the game uses.

Run:  python art/night.py <picture folder> [view ...]
  or, to draw real moments saved by `lune run tests/pictures`:  python art/night.py <picture folder> shots.json [moment ...]  (river.json for the penguins, under.json for the staff basement, lobby.json for the lobby, shop.json for the gift shop, dressed.json for costumes)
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
import park  # noqa: E402
from kit import Mesh, rot  # noqa: E402

VIEWS = {  # eye, looking at, width of view, flashlight, where Soggy is, his turn
    "arrive": ((-78, 5.2, 4), (10, 9, -4), 70, True, (-16, -2, 0), 80),
    "pool": ((-30, 2.4, 17), (30, 9, -12), 72, True, (-4, -8.3, 6), 130),
    "tower": ((60, 49.3, -28), (52, 43.5, 6), 75, True, None, 0),
    "slide": ((22, -3.5, 13), (44, 20, -14), 80, True, None, 0),
    "gate": ((-66, 5, -5), (-90, 7, 2), 70, True, None, 0),
    "inside": ((52, 31, -31), (38, 27, -34), 85, True, None, 0),
    "chase": ((-52, 4.6, 33), (-60, 5.0, 14), 62, True, (-58.5, 0, 16), 150),
    "north": ((-9, 6, -48), (3, 13, -76), 72, True, None, 0),
    "bay": ((-9, 6.2, -84), (2, 5, -184), 72, True, None, 0),
    "island": ((6, -1.2, -136), (-18, 2, -156), 62, True, None, 0),
    "mouth": ((-4, -1.6, -152), (3, 5, -184), 78, True, None, 0),
    "corner": ((58, 8, -170), (-20, 2, -130), 75, True, None, 0),
    "creek": ((9, 905, -42), (0, 901.5, 2), 62, False, None, 0),
    "hide": ((-34, 4.9, 53.6), (-31, 4.3, 36), 70, False, (-31, 0, 43), 180),
}


def unpack(m, tint=None):
    raw = base64.b64decode(m["data"])
    n, t = m["points"], m["triangles"]
    size, center = np.array(m["size"]), np.array(m["center"])
    v = np.frombuffer(raw[:n * 6], "<u2").reshape(n, 3) / 65535.0 * size + center - size / 2
    c = np.frombuffer(raw[n * 6:n * 9], np.uint8).reshape(n, 3)
    f = np.frombuffer(raw[n * 9:], "<u2").reshape(t, 3).astype(int)
    if tint:  # the color of the part, on top of the painted colors
        c = c * np.array(tint) / 255
    return v, f, c


SIZE = (480, 270) if "small" in sys.argv else (960, 540)
FAR = 900  # the ending is this high up in the sky, where nobody can see it


def park_parts(models, layout, grate=0, door=0, still=True):
    mid = (layout["gate"][0] + layout["gate"][1]) / 2
    for name, m in models.items():
        if "who" in m or m.get("held") or m.get("lobby") or (not still and (m.get("moves") or m.get("floats"))):
            continue
        if m.get("ending"):
            draw.place(name, unpack(m), m["material"], None, (0, FAR, 0))
        elif name == "CrocGrate":
            draw.place(name, unpack(m), m["material"], None, (0, grate, layout["wave"]["z"][0] + 0.5))
        elif name == "WaveDoor":
            for k, (x, turn) in enumerate(((layout["gate"][0], 0), (layout["gate"][1], 180))):
                draw.place(name + str(k), unpack(m), m["material"], rot(0, turn + (door if k == 0 else -door), 0), (x, 0, layout["gate"][2]))
        elif name == "SwimRing":
            draw.place(name, unpack(m), m["material"], rot(82), layout["wave"]["ring"][:1] + [1.55] + [layout["wave"]["ring"][2] + 0.9])
        elif name in ("ClockHour", "ClockMinute"):
            for side in (-1, 1):
                a = 30 if name == "ClockHour" else 0
                draw.place(name + str(side), unpack(m), m["material"], rot(0, 0 if side > 0 else 180, 0) @ rot(0, 0, -a), (mid, 20.8, layout["gate"][2] + side * 1.62))
        elif m.get("moves"):
            continue
        elif m.get("copies"):
            for k, p in enumerate(q for q in layout["places"] if q["name"] == name):
                tint = layout["glows"][k]["color"] if name == "IceLamp" else layout["cellar"]["lights"][k]["color"] if name == "CellarTube" else None
                draw.place(name + str(k), unpack(m, tint), m["material"], rot(0, p["turn"], 0), p["at"])
        else:
            draw.place(name, unpack(m), see_through(m["material"], m.get("clear", 0)))


def scenery(layout, eyes=1, tunnel=True, under=False):
    # shallow green water
    w = layout["wave"]
    mat = bpy.data.materials.new("water")
    mat.use_nodes = True
    b = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (0.02, 0.06, 0.02, 1)
    b.inputs["Roughness"].default_value, b.inputs["Alpha"].default_value = 0.06, 0.82
    for x0, x1, z0, z1, y in ((*layout["pool"], layout["water"]), (*w["x"], w["mouth"][3], w["z"][1], w["water"]), (-9.5, 9.5, -80, 2, FAR - 1.3)):
        bpy.ops.mesh.primitive_plane_add(size=1)
        water = bpy.context.object
        water.location, water.scale = ((x0 + x1) / 2, -(z0 + z1) / 2, y), (x1 - x0, z1 - z0, 1)
        water.data.materials.append(mat)
    # lights, the same ones as in the game
    draw.light("SUN", (20, 60, 30), (120, 150, 210), 0.14, aim_at=(0, 0, 0))
    for x, z, turn in layout["lamps"]:
        p = np.array([x, 14.6, z]) + rot(0, turn, 0) @ np.array([0, 0, -3.2])
        draw.light("SPOT", p, (255, 196, 120), 16000, 0.5, p - [0, 10, 0], 120, 0.8)
    draw.light("POINT", (72, 31, 31), (80, 255, 225), 9000, 6)
    draw.light("POINT", (73, 22, 31), (255, 80, 120), 5500, 5)
    for x in (-6.4, 10.4):
        draw.light("POINT", (x, 22, w["z"][0] + 12), (255, 190, 60), 2600 * eyes, 3)
    draw.light("POINT", (layout["wave"]["ring"][0], 6.0, layout["wave"]["ring"][2] + 2), (255, 210, 140), 900, 0.4)
    for g in layout["glows"] if tunnel else ():
        draw.light("POINT", np.array(g["at"]) - [0, 0.8, 0], g["color"], 900 * g["bright"], 0.5)
    if under:
        for l in layout["cellar"]["lights"]:
            draw.light("POINT", np.array(l["at"]) - [0, 0.6, 0], l["color"], 900 * l["bright"], 0.6)
        x, z = layout["cellar"]["door"]
        draw.light("POINT", (x - 1.6, 11, z), (255, 84, 60), 1200, 0.3)
        x, z = layout["cellar"]["exit"]
        draw.light("POINT", (x, -5.4, z + 1.6), (110, 255, 150), 300, 0.5)
    draw.fog(0.0045, (150, 180, 200), (-130, -16, -214), (130, 70, 100))


def torch(eye, at, power=26000):
    draw.light("SPOT", eye, (255, 244, 220), power, 0.15, at, 46, 0.7)


def see_through(name, clear):
    """The same material, but a bit transparent."""
    if clear < 0.02:
        return name
    key = "%s %.1f" % (name, clear)
    if "m_" + key not in bpy.data.materials:
        mat = draw.material(name).copy()
        mat.name = "m_" + key
        next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Alpha"].default_value = 1 - clear
    return key


def frame(c):
    """12 numbers from Roblox: a place and a turn."""
    return np.array(c[3:]).reshape(3, 3), np.array(c[:3])


def player(c, sit, shirt=(70, 86, 120), name="me"):
    """A plain stand-in for your avatar (in the game it is your own)."""
    r, at = frame(c)
    m = Mesh()
    skin, jeans = (222, 178, 140), (44, 46, 60)
    m.egg((0, 1.6, 0), (0.62, 0.62, 0.62), skin)
    m.box((2, 2, 1), (0, 0, 0), shirt, bevel=0.15)
    m.box((0.95, 2, 0.95), (-1.5, 0, 0), shirt, bevel=0.15)
    if sit or name != "me":
        m.box((0.95, 2, 0.95), (1.5, 0, 0), shirt, bevel=0.15)
    else:
        m.box((0.95, 0.95, 2), (1.5, 0.5, -0.6), shirt, bevel=0.15)
    for x in (-0.5, 0.5):
        m.box((0.95, 0.95, 2) if sit else (0.95, 2, 0.95), (x, -1.3, -0.8) if sit else (x, -2, 0), jeans, bevel=0.15)
    draw.place(name, m.arrays(), "SmoothPlastic", r, at)


def lot(s, models, layout, path):
    """The lobby, with its signs, other players and what is on your screen."""
    l = layout["lobby"]
    for k, p in enumerate(s["parts"]):
        r, at = frame(p["at"])
        m = dict(models[p["name"]], center=[0, 0, 0], size=p["size"])
        draw.place(p["name"] + str(k), unpack(m, p["tint"]), m["material"], r, at)
    for k, t in enumerate(s["signs"]):
        r, at = frame(t["at"])
        m = Mesh().text(t["text"], park.FONT, t["big"] * 1.1, 0.02, (0, 0, 0), t["color"], rot(0, 180, 0), smooth=1)
        v, f, c = m.arrays()
        wide = v[:, 0].max() - v[:, 0].min()
        v = v * min(1, t["wide"] / max(wide, 0.01)) + [0, t["y"], -0.02]
        draw.place("sign" + str(k), (v, f, c), "SmoothPlastic", r, at)
        glow = bpy.data.objects["sign" + str(k)].data
        glow.materials.clear()
        glow.materials.append(flat())
    for k, c in enumerate(s["people"]):
        player(c, False, ((70, 86, 120), (176, 70, 84), (88, 140, 86), (196, 150, 60))[k % 4], "me" if k == 0 else "friend%d" % k)
    if s.get("twin"):  # you, in the menu of the shop
        player(s["twin"], False, name="me" if s.get("beam") else "twin")
    for g in s.get("lamps", []):
        draw.light("POINT", g["at"], g["color"], g["power"] * 22, 0.3)
    if s.get("beam"):
        r, at = frame(s["beam"]["at"])
        draw.light("SPOT", at, s["beam"]["color"], s["beam"]["power"] * 420, 0.1, at - r[:, 2] * 10, 52, 0.5)
    draw.light("SUN", (20, 60, 30), (120, 150, 210), 0.14, aim_at=(0, 0, 0))
    for x, z, turn in l["lamps"]:
        p = np.array([x, 14.6, z]) + rot(0, turn, 0) @ np.array([0, 0, -3.2])
        draw.light("SPOT", p, (255, 196, 120), 16000, 0.5, p - [0, 10, 0], 120, 0.8)
    for g in s["glows"]:
        draw.light("POINT", g["at"], g["color"], 1200, 1)
    for at, c, power in (((-102, 18, 0), (150, 240, 225), 3500), ((-106, 25, 0), (255, 120, 90), 2600), ((-174, 7, -5), (255, 200, 120), 1400), ((l["drinks"][0] - 4, 5, l["drinks"][1]), (190, 220, 240), 700), ((-154, 11, -27), (255, 214, 150), 1200)):
        draw.light("POINT", at, c, power, 1)
    draw.fog(0.0045, (150, 180, 200), (-230, -4, -90), (130, 70, 90))
    r, eye = frame(s["camera"])
    w, h = s["view"]
    fov = np.degrees(2 * np.arctan(np.tan(np.radians(s["fov"]) / 2) * w / h))
    big = 1 if "small" in sys.argv else 1.5
    draw.shoot(path, eye, eye - r[:, 2] * 10, fov, (int(w * big), int(h * big)), 12, (9, 14, 26), 0.5, 0.9, up=r[:, 1])
    glass(path, s["screen"], big)


def flat():
    """Letters that shine a little by themselves, like the signs in the game."""
    mat = bpy.data.materials.get("flat")
    if mat is None:
        mat = draw.material("SmoothPlastic").copy()
        mat.name = "flat"
        nt = mat.node_tree
        b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        nt.links.new(next(n for n in nt.nodes if n.type == "VERTEX_COLOR").outputs[0], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = 0.8
    return mat


def glass(path, things, big):
    """Draws buttons and words over the picture."""
    from PIL import Image, ImageDraw, ImageFont
    picture = Image.open(path).convert("RGBA")
    for t in things:
        x, y, w, h = (k * big for k in t["at"])
        layer = Image.new("RGBA", picture.size)
        d = ImageDraw.Draw(layer)
        if t["back"][3] > 0.01:
            d.rounded_rectangle((x, y, x + w, y + h), int(11 * big) if t["round"] else 0, tuple(int(255 * k) for k in t["back"]))
        if t["text"] and t["ink"][3] > 0.01:
            font = ImageFont.truetype(park.FONT, max(6, int(t["big"] * big)))
            while d.textlength(t["text"], font) > w and font.size > 7:
                font = ImageFont.truetype(park.FONT, font.size - 1)
            side = {"Left": ("lm", 0), "Right": ("rm", 1)}.get(t.get("side"), ("mm", 0.5))
            d.text((x + w * side[1], y + h / 2), t["text"], fill=tuple(int(255 * k) for k in t["ink"]), font=font, anchor=side[0])
        picture = Image.alpha_composite(picture, layer)
    picture.convert("RGB").save(path)


def main():
    folder, wanted = sys.argv[1], [a for a in sys.argv[2:] if a != "small"] or list(VIEWS)
    models = json.load(open(os.path.join(HERE, "models.json")))
    layout = json.load(open(os.path.join(HERE, "layout.json")))
    shots = {}
    if wanted[0].endswith(".json"):
        shots = json.load(open(os.path.join(folder, wanted[0])))
        wanted = wanted[1:] or list(shots)
    for view in wanted:
        began = time.time()
        draw.start()
        if shots and shots[view].get("lobby"):
            lot(shots[view], models, layout, os.path.join(folder, "shot_" + view + ".png"))
            print(view, round(time.time() - began, 1), "s")
            continue
        park_parts(models, layout, still=not shots)
        scenery(layout, shots[view]["eyes"] if shots else 1, shots[view].get("tunnel", False) if shots else True, shots[view].get("under", False) if shots else False)
        if shots and shots[view].get("beacon"):
            draw.light("POINT", (82, 19, layout["cellar"]["dumpster"][1]), (255, 150, 40), 9000, 0.6)
        if shots:
            s = shots[view]
            for k, p in enumerate(s["parts"]):
                r, at = frame(p["at"])
                name = p["name"]
                m = dict(models[name], center=[0, 0, 0], size=p["size"])
                draw.place(name + str(k), unpack(m, p.get("tint")), see_through(m["material"], p["clear"]), r, at)
            for k, c in enumerate(s.get("people", [])):
                player(c, False, ((176, 70, 84), (88, 140, 86), (196, 150, 60))[k % 3], "friend%d" % k)
            if s["show"]:
                player(s["me"], s["sit"])
            if s["torch"]:
                r, at = frame(s["beam"])
                torch(at, at - r[:, 2] * 20, 9000 if view in ("peck", "behind", "grab") else 14000 if view in ("hunt", "stairs", "sleep", "costumes") else 7000 if view in ("twins", "party") else 15000 if view in ("scare", "bite") else 26000)
            if s["glow"]:
                draw.light("POINT", frame(s["beam"])[1], (190, 225, 215), 1400, 0.4)
            r, eye = frame(s["camera"])
            # Roblox measures the view top to bottom, Blender side to side
            fov = np.degrees(2 * np.arctan(np.tan(np.radians(s["fov"]) / 2) * 16 / 9))
            sky, power, bright = (9, 14, 26), 0.5, 0.9
            if s["creek"]:  # the sun comes up
                draw.light("SUN", (60, 940, -70), (255, 196, 130), 3.2, aim_at=(0, 900, 0))
                if view[:3] in ("bus", "tru"):
                    draw.light("SUN", (-50, 960, 60), (200, 196, 210), 1.2, aim_at=(0, 900, 0))
                if view[:3] == "bus":
                    x = layout["cellar"]["road"] + 30
                    draw.light("POINT", (x, 946.6, -3), (255, 214, 160), 500, 0.3)
                sky, power, bright = (236, 170, 130), 0.8, 0.2
            draw.shoot(os.path.join(folder, "shot_" + view + ".png"), eye, eye - r[:, 2] * 10, fov, SIZE, 12, sky, power, bright, up=r[:, 1])
        else:
            eye, at, fov, lit, duck, turn = VIEWS[view]
            for name, m in models.items():
                if m.get("who") == "Soggy" and duck is not None:
                    draw.place(name, unpack(m), m["material"], rot(0, turn, 0), duck)
            if lit:
                torch(np.array(eye) + [0.8, -0.9, 0], at)
            if view == "creek":  # the sun comes up
                draw.light("SUN", (60, 940, -70), (255, 196, 130), 3.2, aim_at=(0, 900, 0))
                draw.shoot(os.path.join(folder, view + ".png"), eye, at, fov, SIZE, 12, (236, 170, 130), 0.8, 0.2)
                continue
            draw.shoot(os.path.join(folder, view + ".png"), eye, at, fov, SIZE, 12, (9, 14, 26), 0.5, 0.9)
        print(view, round(time.time() - began, 1), "s")


main()
