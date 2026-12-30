"""moon_top: standing on the moon (real NASA surface photo), craters, curved horizon, Earth in the black sky.
People at x -10..10, y -4..8."""
import math

import bpy
import numpy as np

import moon_giant as G
import proplib
import sets as S


def build(rng, lk):
    n = 420
    g = np.linspace(-1, 1, n)
    X, Y = np.meshgrid(np.sign(g) * np.abs(g) ** 1.2 * 95, np.sign(g) * np.abs(g) ** 1.2 * 95, indexing="ij")
    x, y = X.ravel(), Y.ravel()
    r2 = x ** 2 + (y - 4) ** 2
    z = -r2 / 190.0 * np.clip((np.sqrt(r2) - 8) / 14, 0, 1)
    rg = np.random.default_rng(4)
    cav = np.ones(len(x))
    for i in range(170):
        cx, cy = rg.uniform(-80, 80), rg.uniform(-85, 40)
        r = min(9.0, 0.7 * (1 - rg.random()) ** -0.7)
        if abs(cx) < 11 + r and -6 - r < cy < 11 + r and r > 0.9:
            continue
        q = np.hypot(x - cx, y - cy) / r
        s = q < 2.4
        k = q[s]
        z[s] += r * np.where(k < 1, 0.24 * (k ** 2 - 1) + 0.10, 0.10 * np.exp(-((k - 1) / 0.35) ** 2))
        cav[s] *= 1 - 0.25 * np.exp(-(k / 0.75) ** 4)
    flat = (np.abs(x) < 12) & (y > -6) & (y < 12)
    z[flat] = np.minimum(z[flat], 0.05)
    k = proplib.Kit("moon_top")
    m = G.rock_mat(box=True, glow=0.10, tint=(0.74, 0.72, 0.70), scale=0.035)
    G._mesh(k, "moon_ground", np.stack([x, y, z], 1), G._grid_faces(n, n, False), m, None, cav)
    for i in range(26):                                                # boulders
        a, d = rng.uniform(0, 2 * math.pi), rng.uniform(13, 45)
        px, py, r = math.cos(a) * d, 4 + math.sin(a) * d, rng.uniform(0.4, 1.7)
        if py > 14:
            continue
        o = k.sphere(r, (px, py, -(px ** 2 + (py - 4) ** 2) / 190.0 + r * 0.3), "#8f8c88", scale=(1.2, 0.9, 0.75), rough=1.0)
        o.rotation_euler = (0, 0, a)
    e = proplib.Kit("earth")                                           # Earth
    nu, nv = 96, 48
    lo, la = np.meshgrid(np.linspace(-math.pi, math.pi, nu), np.linspace(-math.pi / 2, math.pi / 2, nv), indexing="ij")
    V = np.stack([-np.sin(lo) * np.cos(la), np.cos(lo) * np.cos(la), np.sin(la)], -1).reshape(-1, 3) * 13
    uv = np.stack([lo.ravel() / (2 * math.pi) + 0.5, la.ravel() / math.pi + 0.5], 1)
    me = bpy.data.materials.new("earth")
    me.use_nodes = True
    N, L = me.node_tree.nodes, me.node_tree.links
    p, t = N["Principled BSDF"], N.new("ShaderNodeTexImage")
    t.image = G._img("earth_col.jpg")
    L.new(t.outputs["Color"], p.inputs["Base Color"])
    L.new(t.outputs["Color"], p.inputs["Emission Color"])
    p.inputs["Emission Strength"].default_value = 0.9
    p.inputs["Roughness"].default_value = 0.9
    G._mesh(e, "earth", V, G._grid_faces(nu, nv, False), me, uv)
    e.root.location = (-22, -110, 38)
    e.root.rotation_euler = (math.radians(18), math.radians(14), math.radians(-8))
    S.point((0, 13.0, 9.0), "#ffffff", 900.0, 2.0)
