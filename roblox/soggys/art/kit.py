"""Small modelling kit. Everything is in Roblox space: studs, Y up, characters face -Z.

A Mesh is a list of patches. Inside a patch the surface is smooth; between patches there is a sharp edge.
"""
import math

import bmesh
import bpy
import numpy as np


# ---------- noise (for dirt, rust and stains) ----------
def _hash(ix, iy, iz):
    n = (ix * 374761393 + iy * 668265263 + iz * 2147483647 + 1274126177) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def noise(p, scale=1.0, seed=0):
    p = np.asarray(p, float) * scale + seed * 17.31
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                out = out + w * _hash(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz)
    return out


def fbm(p, scale=1.0, octaves=4, seed=0):
    total, amp, norm = 0, 1.0, 0
    for o in range(octaves):
        total = total + amp * noise(p, scale * 2 ** o, seed + o)
        norm += amp
        amp *= 0.55
    return total / norm


def ramp(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    a, b = np.asarray(a, float), np.asarray(b, float)
    t = np.asarray(t)[..., None] if np.ndim(t) else t
    return a + (b - a) * t


# ---------- turning things ----------
def rot(x=0, y=0, z=0):
    """Same order as Roblox CFrame.Angles, in degrees."""
    x, y, z = (math.radians(a) for a in (x, y, z))
    rx = np.array([[1, 0, 0], [0, math.cos(x), -math.sin(x)], [0, math.sin(x), math.cos(x)]])
    ry = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    rz = np.array([[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]])
    return rx @ ry @ rz


def aim(a, b):
    """Turns +Y to point from a to b."""
    d = np.asarray(b, float) - np.asarray(a, float)
    d = d / np.linalg.norm(d)
    side = np.cross(d, [0, 0, 1] if abs(d[2]) < 0.9 else [1, 0, 0])
    side = side / np.linalg.norm(side)
    return np.stack([side, d, np.cross(side, d)], axis=1)


class Mesh:
    def __init__(self):
        self.v, self.f, self.c = [], [], []
        self.n = 0

    def add(self, v, f, color, r=None, at=(0, 0, 0)):
        """color: an (r, g, b) in 0..255, or a function of (positions, normals) -> colors."""
        v = np.asarray(v, float)
        if r is not None:
            v = v @ np.asarray(r).T
        v = v + np.asarray(at, float)
        tris = []
        for face in f:
            for k in range(1, len(face) - 1):
                tris.append((face[0], face[k], face[k + 1]))
        tris = np.asarray(tris, int).reshape(-1, 3)
        if callable(color):
            color = color(v, normals(v, tris))
        c = np.broadcast_to(np.asarray(color, float), (len(v), 3))
        self.v.append(v)
        self.f.append(tris + self.n)
        self.c.append(np.clip(c, 0, 255))
        self.n += len(v)
        return self

    def arrays(self):
        return np.concatenate(self.v), np.concatenate(self.f), np.concatenate(self.c)

    # ---------- shapes ----------
    def box(self, size, at, color, r=None, bevel=0.06, cell=3.0, skip=()):
        """A box with soft edges, cut into cells so the dirt has somewhere to go."""
        sx, sy, sz = (s / 2 for s in size)
        b = min(bevel, sx * 0.45, sy * 0.45, sz * 0.45)
        axes = [(0, 1, 2, 1), (0, 1, 2, -1), (1, 2, 0, 1), (1, 2, 0, -1), (2, 0, 1, 1), (2, 0, 1, -1)]
        half = (sx, sy, sz)
        names = ["+z", "-z", "+x", "-x", "+y", "-y"]
        for (u, w, n, s), name in zip(axes, names):
            if name in skip:
                continue
            nu, nw = max(1, round(half[u] * 2 / cell)), max(1, round(half[w] * 2 / cell))
            us = np.concatenate([[-half[u]], np.linspace(-half[u] + b, half[u] - b, nu + 1), [half[u]]]) if b else np.linspace(-half[u], half[u], nu + 1)
            ws = np.concatenate([[-half[w]], np.linspace(-half[w] + b, half[w] - b, nw + 1), [half[w]]]) if b else np.linspace(-half[w], half[w], nw + 1)
            gu, gw = np.meshgrid(us, ws, indexing="ij")
            v = np.zeros((gu.size, 3))
            v[:, u], v[:, w], v[:, n] = gu.ravel(), gw.ravel(), half[n] * s
            if b:
                edge = (np.abs(gu) > half[u] - b * 0.5) | (np.abs(gw) > half[w] - b * 0.5)
                v[edge.ravel(), n] = (half[n] - b * 0.6) * s
            rows, cols = gu.shape
            f = []
            for i in range(rows - 1):
                for j in range(cols - 1):
                    a, b2, c, d = i * cols + j, (i + 1) * cols + j, (i + 1) * cols + j + 1, i * cols + j + 1
                    f.append((a, b2, c, d) if s > 0 else (a, d, c, b2))
            self.add(v, f, color, r, at)
        return self

    def lathe(self, profile, at, color, seg=24, r=None, arc=360):
        """Spins a list of (radius, height) points around the Y axis."""
        rows = len(profile)
        closed = arc == 360
        cols = seg + (0 if closed else 1)
        a = np.radians(np.arange(cols) * arc / seg)
        v = np.zeros((rows * cols, 3))
        for i, (rad, h) in enumerate(profile):
            v[i * cols:(i + 1) * cols] = np.stack([np.cos(a) * rad, np.full(cols, h), np.sin(a) * rad], 1)
        f = []
        for i in range(rows - 1):
            for j in range(seg):
                k = (j + 1) % cols
                f.append((i * cols + j, (i + 1) * cols + j, (i + 1) * cols + k, i * cols + k))
        return self.add(v, f, color, r, at)

    def rod(self, a, b, radius, color, seg=10, end=None, step=3.0, caps=True):
        a, b = np.asarray(a, float), np.asarray(b, float)
        length = np.linalg.norm(b - a)
        n = max(1, int(length / step))
        end = radius if end is None else end
        prof = [(radius + (end - radius) * i / n, length * i / n) for i in range(n + 1)]
        m = aim(a, b)
        self.lathe(prof, a, color, seg, m)
        if caps:
            self.lathe([(0.001, 0), (radius, 0)][::-1], a, color, seg, m)
            self.lathe([(end, length), (0.001, length)], a, color, seg, m)
        return self

    def egg(self, at, radii, color, r=None, seg=20, rings=12):
        prof = [(max(0.0005, math.sin(math.pi * i / rings)), -math.cos(math.pi * i / rings)) for i in range(rings + 1)]
        scale = np.diag(radii)
        return self.lathe(prof, at, color, seg, (np.asarray(r) if r is not None else np.eye(3)) @ scale)

    def sweep(self, path, section, color, closed_section=True, flip=False):
        """Drags a 2D outline (right, up) along a path."""
        pts = np.asarray(path, float)
        frames = path_frames(pts)
        k = len(section)
        v = np.concatenate([p + np.asarray([s[0] * f[0] + s[1] * f[1] for s in section]) for p, f in zip(pts, frames)])
        f = []
        for i in range(len(pts) - 1):
            for j in range(k if closed_section else k - 1):
                j2 = (j + 1) % k
                quad = (i * k + j, i * k + j2, (i + 1) * k + j2, (i + 1) * k + j)
                f.append(quad[::-1] if flip else quad)
        return self.add(v, f, color)

    def torus(self, at, big, small, color, r=None, seg=36, sides=14, arc=360):
        n = seg + (0 if arc == 360 else 1)
        v, f = [], []
        for i in range(n):
            a = math.radians(i * arc / seg)
            for j in range(sides):
                b = 2 * math.pi * j / sides
                v.append(((big + small * math.cos(b)) * math.cos(a), small * math.sin(b), (big + small * math.cos(b)) * math.sin(a)))
        for i in range(seg):
            for j in range(sides):
                i2, j2 = (i + 1) % n, (j + 1) % sides
                f.append((i * sides + j, i * sides + j2, i2 * sides + j2, i2 * sides + j))
        return self.add(v, f, color, r, at)

    def text(self, words, font, size, depth, at, color, r=None, bevel=0.0, offset=0.0, smooth=2):
        curve = bpy.data.curves.new("t", "FONT")
        curve.body, curve.size, curve.extrude = words, size, depth / 2
        curve.bevel_depth, curve.bevel_resolution, curve.offset = bevel, 1, offset
        curve.align_x, curve.align_y = "CENTER", "CENTER"
        curve.resolution_u = smooth
        curve.font = bpy.data.fonts.load(font, check_existing=True)
        obj = bpy.data.objects.new("t", curve)
        bpy.context.collection.objects.link(obj)
        bpy.context.view_layer.update()
        me = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        v = np.array([x.co for x in me.vertices])
        f = [tuple(p.vertices) for p in me.polygons]
        bpy.data.objects.remove(obj)
        # split so the letters keep crisp edges
        nv = np.concatenate([v[list(p)] for p in f])
        nf, k = [], 0
        for p in f:
            nf.append(tuple(range(k, k + len(p))))
            k += len(p)
        return self.add(nv, nf, color, r, at)


def normals(v, tris):
    n = np.zeros_like(v)
    fn = np.cross(v[tris[:, 1]] - v[tris[:, 0]], v[tris[:, 2]] - v[tris[:, 0]])
    for k in range(3):
        np.add.at(n, tris[:, k], fn)
    return n / np.maximum(1e-9, np.linalg.norm(n, axis=1, keepdims=True))


def path_frames(pts):
    """Right and up directions along a path. Up stays as close to the sky as it can."""
    t = np.gradient(pts, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    out = []
    for d in t:
        right = np.cross(d, [0, 1, 0])
        right /= np.linalg.norm(right)
        out.append((right, np.cross(right, d), d))
    return out


def smooth_path(points, step=2.0):
    """A soft curve through the points, with even spacing."""
    p = np.asarray(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, 24, endpoint=False):
            a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(p[-2])
    return even(np.array(out), step)


def even(p, step):
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    n = max(2, int(round(d[-1] / step)) + 1)
    at = np.linspace(0, d[-1], n)
    return np.stack([np.interp(at, d, p[:, k]) for k in range(3)], 1)


# ---------- clay: melts shapes together into one smooth body ----------
def to_blender(v):
    v = np.asarray(v)
    return np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)


def from_blender(v):
    v = np.asarray(v)
    return np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1)


def clay(mesh, voxel, smooth, tris, lumps=0.0):
    """Returns (verts, triangles) of everything in the mesh melted together."""
    v, f, _ = mesh.arrays()
    me = bpy.data.meshes.new("clay")
    me.from_pydata(to_blender(v).tolist(), [], f.tolist())
    obj = bpy.data.objects.new("clay", me)
    bpy.context.collection.objects.link(obj)
    m = obj.modifiers.new("r", "REMESH")
    m.mode, m.voxel_size = "VOXEL", voxel
    m = obj.modifiers.new("s", "SMOOTH")
    m.factor, m.iterations = 0.5, smooth
    bpy.context.view_layer.update()
    got = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    count = sum(len(p.vertices) - 2 for p in got.polygons)
    m = obj.modifiers.new("d", "DECIMATE")
    m.ratio = min(1, tris / count)
    bpy.context.view_layer.update()
    me2 = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bm = bmesh.new()
    bm.from_mesh(me2)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.verts.index_update()
    v = from_blender([x.co for x in bm.verts])
    f = [tuple(x.index for x in face.verts) for face in bm.faces]
    bm.free()
    bpy.data.objects.remove(obj)
    if lumps:
        n = normals(v, np.array(f))
        v = v + n * ((fbm(v, 2.2, 3, 5) - 0.5) * lumps)[:, None]
    return v, f
