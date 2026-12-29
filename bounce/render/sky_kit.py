"""Shared pieces for the sky world (sky_gate, sky_town, sky_ladder): puffy clouds and floating islands."""
import math

import bmesh
import bpy

import sets as S
from sets import Batch, mat


def clouds(name, puffs, glow=0.25, color="#ffffff"):
    """puffs: [(x, y, z, size)] -> chunky low-poly clouds, one mesh."""
    bm = bmesh.new()
    for (x, y, z, s) in puffs:
        for (dx, dy, dz, r) in ((0, 0, 0, 1.0), (1.1, 0.2, -0.15, 0.75), (-1.1, -0.1, -0.2, 0.7), (0.5, 0.5, 0.35, 0.7),
                                (-0.5, -0.3, 0.3, 0.65)):
            g = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=r * s)
            for v in g["verts"]:
                v.co = (v.co.x + x + dx * s, v.co.y + y + dy * s, v.co.z * 0.7 + z + dz * s)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(mat(name, color, 1.0, glow, 0.0))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.visible_shadow = False
    return ob


def ring_of_clouds(rng, r0, r1, z0, z1, n, s0, s1, keep=None):
    out = []
    for _ in range(n):
        a, r = rng.uniform(0, 2 * math.pi), rng.uniform(r0, r1)
        x, y = math.cos(a) * r, math.sin(a) * r
        if keep and not keep(x, y):
            continue
        out.append((x, y, rng.uniform(z0, z1), rng.uniform(s0, s1)))
    return out


def island(B, x0, y0, x1, y1, top=0.0, depth=9.0):
    """A floating island: grass slab with rock steps narrowing below it."""
    grass, dirt, rock = S.grass_mat("sky_grass"), mat("sky_dirt", "#8a5f3c", 0.9), mat("sky_rock", "#8d8f98", 0.9)
    cx, cy, w, d = (x0 + x1) / 2, (y0 + y1) / 2, x1 - x0, y1 - y0
    B.box((cx, cy, top - 0.5), (w, d, 1.0), grass)
    B.box((cx, cy, top - 1.7), (w * 0.96, d * 0.96, 1.6), dirt)
    for k, f in enumerate((0.82, 0.6, 0.34)):
        h = depth / 3
        B.box((cx, cy, top - 2.5 - h * (k + 0.5)), (w * f, d * f, h), rock)
