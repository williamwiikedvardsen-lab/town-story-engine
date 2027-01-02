"""Roblox only draws the front of every triangle. This checks that the fronts are on the side you see.

Run:  python art/check_sides.py
"""
import base64
import json
import os

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
models = json.load(open(os.path.join(HERE, "models.json")))
layout = json.load(open(os.path.join(HERE, "layout.json")))


def read(m):
    raw = base64.b64decode(m["data"])
    n, t = m["points"], m["triangles"]
    size, center = np.array(m["size"]), np.array(m["center"])
    v = np.frombuffer(raw[:n * 6], "<u2").reshape(n, 3) / 65535.0 * size + center - size / 2
    return v, np.frombuffer(raw[n * 9:], "<u2").reshape(t, 3).astype(int)


def pieces(v, f):
    """Splits a model into its separate shapes, joining points that touch."""
    _, same = np.unique(np.round(v, 2), axis=0, return_inverse=True)
    same = same.ravel()
    parent = np.arange(same.max() + 1)

    def top(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    for a, b, c in same[f]:
        ra, rb, rc = top(a), top(b), top(c)
        parent[rb] = ra
        parent[top(rc)] = ra
    return np.array([top(a) for a in same[f[:, 0]]])


bad = []
for name, m in models.items():
    v, f = read(m)
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    push = np.cross(b - a, c - a)
    if name == "SlideTube":
        path = np.array(layout["path"])
        mid = (a + b + c) / 3
        fine = np.concatenate([path[:-1] + (path[1:] - path[:-1]) * t for t in np.linspace(0, 1, 6, endpoint=False)])
        near = fine[np.argmin(((mid[:, None] - fine[None]) ** 2).sum(2), 1)]
        out = mid - near
        outside = np.linalg.norm(out, axis=1) > layout["tube"] - 0.11
        facing = (push * out).sum(1) > 0
        print("SlideTube: outside faces out %.0f%%, inside faces in %.0f%%" % (100 * facing[outside].mean(), 100 * (~facing[~outside]).mean()))
        if facing[outside].mean() < 0.97 or (~facing[~outside]).mean() < 0.97:
            bad.append(name)
        continue
    if name in ("WaveDeck", "Ripple", "Wave", "EndBank", "RiverFloor", "RiverWater", "Iceberg", "Lot", "CellarFloor", "Puddles", "EndRoad"):  # seen from above
        up = (push[:, 1] > 0)[np.abs(push[:, 1]) > 0.5 * np.linalg.norm(push, axis=1)].mean()
        print("%s: faces up %.0f%%" % (name, 100 * up))
        if up < 0.97:
            bad.append(name)
        continue
    if name == "IglooDark":  # only its front is there
        if (push[:, 2] > 0).any():
            bad.append(name)
        continue
    if name == "RiverWalls":  # seen from inside the tunnel
        floor = np.array(layout["walk"]).reshape(-1, 3)
        floor = floor[floor[:, 2] > 60] + [0, 4, 0]
        near = floor[np.argmin(((a[:, None] - floor[None]) ** 2).sum(2), 1)]
        inward = ((near - a) * push).sum(1) > 0
        print("%s: faces in %.0f%%" % (name, 100 * inward.mean()))
        if inward.mean() < 0.93:
            bad.append(name)
        continue
    if name == "CrocThroat":  # seen from the inside
        inward = (((v.max(0) + v.min(0)) / 2 - a) * push).sum(1) > 0
        print("%s: faces in %.0f%%" % (name, 100 * inward.mean()))
        if inward.mean() < 0.95:
            bad.append(name)
        continue
    if name in ("Pool", "WavePool", "WaveWalls", "Deck", "Walls", "PoolEdge", "TowerRoof", "PalmLeaves", "Leaves"):
        center = v.mean(0)
        if name in ("Pool", "Walls", "WavePool"):  # rooms are seen from the inside
            side = np.abs(push[:, 1]) < 0.5 * np.linalg.norm(push, axis=1)
            small = v[f].max(1)[:, 1] < 12.7 if name == "Walls" else np.ones(len(f), bool)
            pick = side & small
            inward = ((center - a) * push).sum(1)[pick] > 0
            floor = push[:, 1][~side & small] > 0
            print("%s: walls face in %.0f%%, floor faces up %.0f%%" % (name, 100 * inward.mean(), 100 * (floor.mean() if len(floor) else 1)))
            if inward.mean() < 0.97 or (len(floor) and floor.mean() < 0.97):
                bad.append(name)
        elif name == "Deck" and (push[:, 1] < 0).any():
            bad.append(name)
        continue
    if name == "Icicles":  # open at the top, where you can't see it
        group = pieces(v, f)
        middle = np.stack([a[group == g].mean(0) for g in group])
        if (((a + b + c) / 3 - middle) * push)[:, [0, 2]].sum(1).mean() < 0:
            bad.append(name)
        continue
    if name in ("PenguinFace", "PenguinJaw"):  # the hollow inside of the beak is a sheet of its own
        red = (push[:, 1] < 0) if name == "PenguinFace" else (push[:, 1] > 0)
        sheet = pieces(v, f)
        hollow = [g for g in np.unique(sheet) if (sheet == g).sum() == 144]
        assert len(hollow) >= 1
        inner = min(hollow, key=lambda g: red[sheet == g].mean() < 0.5)
        if red[sheet == inner].mean() < 0.9:
            bad.append(name)
        keep = sheet != inner
        f, a, b, c = f[keep], a[keep], b[keep], c[keep]
    # closed shapes: turned inside out if their volume is below zero
    group = pieces(v, f)
    wrong = total = 0
    for g in np.unique(group):
        k = group == g
        o = a[k].mean(0)
        volume = np.einsum("ij,ij->i", a[k] - o, np.cross(b[k] - o, c[k] - o)).sum() / 6
        total += 1
        if volume < -1e-5:
            wrong += k.sum()
    if wrong > 0.01 * len(f):
        bad.append("%s (%d of %d triangles)" % (name, wrong, len(f)))
print("inside out:", ", ".join(bad) if bad else "nothing, all good")
