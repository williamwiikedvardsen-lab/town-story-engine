"""Detailed town models (2026-12-30): houses with real clapboards, shingles, porches and framed windows, a bakery,
leafy trees, hedges, fences, street furniture and cars. All geometry is code; colours live in a "Col" attribute.

Everything is drawn into a Mesh (one object per surface kind). Local axes: front = +y, base z = 0, 1 unit = 1 stud
(a person is about 5.5 tall). House origins sit at the middle of the front wall; the house reaches back to -y.

    M = Mesh("houses", rng, night); M.at(x, y, 0, yaw); cottage(M, "#7fb4d8", "#4a5568"); M.build()
"""
import math
import random

import bpy
from mathutils import Matrix, Vector

import sets as S

KINDS = {   # rough, metallic, spec, noise strength, noise scale, bump
    "paint": (0.62, 0.0, 0.35, 0.10, 1.6, 0.05), "wood": (0.68, 0.0, 0.3, 0.30, 2.6, 0.12),
    "shingle": (0.88, 0.0, 0.2, 0.28, 3.5, 0.25), "stone": (0.9, 0.0, 0.2, 0.13, 1.1, 0.35),
    "metal": (0.32, 0.85, 0.5, 0.06, 2.0, 0.0), "gloss": (0.16, 0.0, 0.6, 0.0, 1.0, 0.0),
    "glass": (0.06, 0.0, 0.9, 0.0, 1.0, 0.0), "leaf": (0.72, 0.0, 0.2, 0.12, 0.5, 0.0),
    "cloth": (0.92, 0.0, 0.1, 0.14, 3.0, 0.1), "chrome": (0.14, 1.0, 0.5, 0.0, 1.0, 0.0)}
_MATS = {}


def material(kind):
    """Principled material that takes its colour from the mesh's "Col" attribute, with a little natural variation."""
    if kind in _MATS:
        return _MATS[kind]
    glow = kind.startswith("glow")
    m = bpy.data.materials.new("tk_" + kind)
    m.use_nodes = True
    nt, b = m.node_tree, m.node_tree.nodes["Principled BSDF"]
    at = nt.nodes.new("ShaderNodeAttribute")
    at.attribute_name = "Col"
    if glow:
        b.inputs["Base Color"].default_value = (0, 0, 0, 1)
        nt.links.new(at.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = float(kind[4:] or 1)
        _MATS[kind] = m
        return m
    rough, metal, spec, ns, scale, bump = KINDS[kind]
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Specular IOR Level"].default_value = spec
    out = at.outputs["Color"]
    if ns:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        nz = nt.nodes.new("ShaderNodeTexNoise")
        nz.inputs["Scale"].default_value = scale
        nz.inputs["Detail"].default_value = 3.0
        if kind == "wood":
            mp = nt.nodes.new("ShaderNodeMapping")
            mp.inputs["Scale"].default_value = (0.25, 1.0, 3.0)
            nt.links.new(tc.outputs["Object"], mp.inputs[0])
            nt.links.new(mp.outputs[0], nz.inputs["Vector"])
        else:
            nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
        mr = nt.nodes.new("ShaderNodeMapRange")
        mr.inputs["From Min"].default_value, mr.inputs["From Max"].default_value = 0.3, 0.7
        mr.inputs["To Min"].default_value, mr.inputs["To Max"].default_value = 1 - ns, 1 + ns * 0.6
        nt.links.new(nz.outputs["Fac"], mr.inputs["Value"])
        vm = nt.nodes.new("ShaderNodeVectorMath")
        vm.operation = "SCALE"
        nt.links.new(out, vm.inputs[0])
        nt.links.new(mr.outputs[0], vm.inputs["Scale"])
        out = vm.outputs[0]
        if bump:
            bp = nt.nodes.new("ShaderNodeBump")
            bp.inputs["Strength"].default_value = bump
            bp.inputs["Distance"].default_value = 0.05
            nt.links.new(nz.outputs["Fac"], bp.inputs["Height"])
            nt.links.new(bp.outputs["Normal"], b.inputs["Normal"])
    nt.links.new(out, b.inputs["Base Color"])
    _MATS[kind] = m
    return m


def shade(c, f):
    r, g, b = S.hexcol(c)[:3]
    return (min(1, r * f), min(1, g * f), min(1, b * f))


class Mesh:
    def __init__(self, name, rng=None, night=False):
        self.name, self.rng, self.night = name, rng or random.Random(3), night
        self.parts, self.m = {}, Matrix.Identity(4)
        self.stack = []

    # -- placement
    def at(self, x=0, y=0, z=0, yaw=0, scale=1.0):
        self.m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Scale(scale, 4)
        return self

    def push(self, x=0, y=0, z=0, yaw=0, pitch=0, roll=0, scale=1.0):
        self.stack.append(self.m)
        self.m = (self.m @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @
                  Matrix.Rotation(math.radians(pitch), 4, "X") @ Matrix.Rotation(math.radians(roll), 4, "Y") @ Matrix.Scale(scale, 4))
        return self

    def pop(self):
        self.m = self.stack.pop()

    # -- raw geometry
    def poly(self, verts, faces, color, kind="paint", smooth=False, jitter=0.0, normals=None):
        P = self.parts.setdefault((kind, smooth, normals is not None), dict(v=[], f=[], c=[], n=[]))
        o = len(P["v"])
        P["v"] += [tuple(self.m @ Vector(v)) for v in verts]
        if jitter:
            color = shade(color, 1 + self.rng.uniform(-jitter, jitter))
        elif isinstance(color, str):
            color = S.hexcol(color)[:3]
        for f in faces:
            P["f"].append(tuple(o + i for i in f))
            P["c"].append(color)
        if normals is not None:
            P["n"] += [tuple((self.m.to_3x3() @ Vector(n)).normalized()) for n in normals]

    def box(self, c, s, color, kind="paint", bevel=0.05, rot=None, jitter=0.0):
        """Box with chamfered edges. rot = (x, y, z) degrees."""
        hx, hy, hz = s[0] / 2, s[1] / 2, s[2] / 2
        b = min(bevel, hx * 0.45, hy * 0.45, hz * 0.45)
        R = None
        if rot:
            R = (Matrix.Rotation(math.radians(rot[2]), 3, "Z") @ Matrix.Rotation(math.radians(rot[1]), 3, "Y") @
                 Matrix.Rotation(math.radians(rot[0]), 3, "X"))
        vs = []
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    for p in ((hx, hy - b, hz - b), (hx - b, hy, hz - b), (hx - b, hy - b, hz)):
                        v = Vector((sx * p[0], sy * p[1], sz * p[2]))
                        if R:
                            v = R @ v
                        vs.append((v.x + c[0], v.y + c[1], v.z + c[2]))
        self.poly(vs, _BOX_FACES, color, kind, False, jitter)

    def cyl(self, a, b, r0, r1=None, color="#ffffff", kind="paint", sides=16, caps=True, smooth=True):
        """Tube from point a to point b (local), radius r0 -> r1."""
        r1 = r0 if r1 is None else r1
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        u = d.orthogonal().normalized()
        w = d.cross(u)
        ring = [u * math.cos(2 * math.pi * i / sides) + w * math.sin(2 * math.pi * i / sides) for i in range(sides)]
        vs = [a + q * r0 for q in ring] + [b + q * r1 for q in ring]
        self.poly(vs, [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)], color, kind, smooth)
        if caps:
            self.poly(vs, [tuple(reversed(range(sides))), tuple(range(sides, 2 * sides))], color, kind, False)

    def lathe(self, prof, c=(0, 0, 0), color="#ffffff", kind="paint", sides=24, smooth=True):
        """Turned shape: prof = [(radius, z), ...] from bottom to top."""
        vs, fs = [], []
        for r, z in prof:
            vs += [(c[0] + r * math.cos(2 * math.pi * i / sides), c[1] + r * math.sin(2 * math.pi * i / sides), c[2] + z) for i in range(sides)]
        for j in range(len(prof) - 1):
            for i in range(sides):
                i2 = (i + 1) % sides
                fs.append((j * sides + i, j * sides + i2, (j + 1) * sides + i2, (j + 1) * sides + i))
        fs += [tuple(reversed(range(sides))), tuple(range((len(prof) - 1) * sides, len(prof) * sides))]
        self.poly(vs, fs, color, kind, smooth)

    def ball(self, c, r, color, kind="paint", scale=(1, 1, 1), n=16):
        prof = [(r * math.sin(math.pi * j / n), -r * math.cos(math.pi * j / n)) for j in range(n + 1)]
        self.push(*c)
        self.m = self.m @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1))
        self.lathe([(max(p[0], 1e-3), p[1]) for p in prof], (0, 0, 0), color, kind, sides=n * 2)
        self.pop()

    def tube(self, pts, r, color, kind="metal", sides=10):
        for a, b in zip(pts, pts[1:]):
            self.cyl(a, b, r, r, color, kind, sides, caps=False)
        for p in pts:
            self.ball(p, r, color, kind, n=6)

    # -- finish
    def build(self, parent=None, shadows=True):
        obs = []
        for (kind, smooth, _own), P in self.parts.items():
            me = bpy.data.meshes.new("%s_%s" % (self.name, kind))
            me.from_pydata(P["v"], [], P["f"])
            at = me.attributes.new("Col", "FLOAT_COLOR", "FACE")
            buf = []
            for c in P["c"]:
                buf += [c[0], c[1], c[2], 1.0]
            at.data.foreach_set("color", buf)
            me.materials.append(material(kind))
            if smooth:
                me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
            me.update()
            if P["n"]:
                me.normals_split_custom_set_from_vertices(P["n"])
            ob = S._link(bpy.data.objects.new(me.name, me))
            ob.parent = parent
            ob.visible_shadow = shadows
            obs.append(ob)
        return obs


def _box_faces():
    idx = lambda sx, sy, sz, k: ((sx > 0) * 4 + (sy > 0) * 2 + (sz > 0)) * 3 + k
    F = []

    def add(ids, n):
        c = [((1 if i // 12 else -1), (1 if (i // 6) % 2 else -1), (1 if (i // 3) % 2 else -1), i % 3) for i in ids]
        P = []
        for sx, sy, sz, k in c:
            p = [sx * (1 if k == 0 else .8), sy * (1 if k == 1 else .8), sz * (1 if k == 2 else .8)]
            P.append(Vector(p))
        nn = (P[1] - P[0]).cross(P[2] - P[0])
        F.append(tuple(ids) if nn.dot(Vector(n)) > 0 else tuple(reversed(ids)))
    for s in (-1, 1):
        add([idx(s, -1, -1, 0), idx(s, 1, -1, 0), idx(s, 1, 1, 0), idx(s, -1, 1, 0)], (s, 0, 0))
        add([idx(-1, s, -1, 1), idx(1, s, -1, 1), idx(1, s, 1, 1), idx(-1, s, 1, 1)], (0, s, 0))
        add([idx(-1, -1, s, 2), idx(1, -1, s, 2), idx(1, 1, s, 2), idx(-1, 1, s, 2)], (0, 0, s))
        for t in (-1, 1):
            add([idx(s, t, -1, 0), idx(s, t, 1, 0), idx(s, t, 1, 1), idx(s, t, -1, 1)], (s, t, 0))
            add([idx(s, -1, t, 0), idx(s, 1, t, 0), idx(s, 1, t, 2), idx(s, -1, t, 2)], (s, 0, t))
            add([idx(-1, s, t, 1), idx(1, s, t, 1), idx(1, s, t, 2), idx(-1, s, t, 2)], (0, s, t))
            for u in (-1, 1):
                add([idx(s, t, u, 0), idx(s, t, u, 1), idx(s, t, u, 2)], (s, t, u))
    return F


_BOX_FACES = _box_faces()
WHITE = "#f6f3ea"


# ------------------------------------------------------------------ house parts
def siding(M, x0, x1, z0, z1, y, color, h=0.62, tri=None):
    """Clapboards on the plane y (facing +y). tri=(half_width, z_top): the wall narrows to a gable point."""
    z, xm = z0, (x0 + x1) / 2
    while z < z1 - 0.02:
        t = min(z + h, z1)
        a0, b0, a1, b1 = x0, x1, x0, x1
        if tri:
            f0, f1 = (z1 - z) / (z1 - z0), (z1 - t) / (z1 - z0)
            a0, b0 = xm + (x0 - xm) * f0, xm + (x1 - xm) * f0
            a1, b1 = xm + (x0 - xm) * f1, xm + (x1 - xm) * f1
        M.poly([(a0, y, z), (b0, y, z), (b0, y + 0.16, z), (a0, y + 0.16, z), (a1, y + 0.02, t), (b1, y + 0.02, t)],
               [(0, 1, 2, 3), (3, 4, 5, 2)], color, "paint", False, 0.045)
        g = min(0.09, (t - z) * .4)                                       # soft contact shadow under the board above
        if t < z1 - 0.02:
            M.poly([(a1, y + 0.05, t - g), (b1, y + 0.05, t - g), (b1, y + 0.035, t), (a1, y + 0.035, t)], [(3, 2, 1, 0)], shade(color, .5))
        z = t


def side_wall(M, x, sx, y0, y1, z0, z1, color):
    """Clapboards on a side wall: plane x, facing sx, from y0 (back) to y1 (front)."""
    M.push(x, (y0 + y1) / 2, 0, yaw=-90 * sx)
    w = (y1 - y0) / 2
    siding(M, -w, w, z0, z1, 0, color)
    M.pop()


def shingle_plane(M, x0, x1, p0, p1, color, row=0.95, wid=1.15, jitter=0.16):
    """Overlapping shingles on a roof slope: eave (y, z)=p0 up to ridge p1, from x0 to x1."""
    dy, dz = p1[0] - p0[0], p1[1] - p0[1]
    L = math.hypot(dy, dz)
    uy, uz = dy / L, dz / L
    ny, nz = -uz, uy
    if nz < 0:
        ny, nz = -ny, -nz
    M.poly([(x0, p0[0], p0[1]), (x1, p0[0], p0[1]), (x1, p1[0], p1[1]), (x0, p1[0], p1[1])], [(0, 1, 2, 3) if uy < 0 else (3, 2, 1, 0)], shade(color, 0.5), "shingle")
    n = max(1, round(L / row))
    row = L / n
    for i in range(n):
        s0, s1 = i * row - 0.08, min(L, (i + 1) * row + 0.18)
        x = x0 - (wid * 0.5 if i % 2 else 0)
        while x < x1:
            w = wid * M.rng.uniform(0.82, 1.18)
            a, b = max(x0, x) + 0.02, min(x1, x + w) - 0.02
            x += w
            if b - a < 0.12:
                continue
            d = M.rng.uniform(-0.05, 0.05)
            q = lambda s, h: (p0[0] + uy * s + ny * h, p0[1] + uz * s + nz * h)
            A, B, C, D = q(s0 + d, 0.0), q(s0 + d, 0.2), q(s1, 0.07), q(s1, 0.0)
            v = [(a, *A), (b, *A), (a, *B), (b, *B), (a, *C), (b, *C), (a, *D), (b, *D)]
            f = [(0, 1, 3, 2), (2, 3, 5, 4), (0, 2, 4, 6), (1, 7, 5, 3)]
            if uy > 0:
                f = [tuple(reversed(k)) for k in f]
            M.poly(v, f, color, "shingle", False, jitter)


def gable_roof(M, w, d, z, rise, color, over=1.3, trim=WHITE, yc=None, front_over=None):
    """Ridge along x (slopes to front and back). Body: width w, depth d, front wall at y 0. Returns the ridge height."""
    fo = front_over if front_over is not None else over
    X, yr = w / 2 + over, -d / 2
    k = rise / (d / 2)
    ze = z - k * over
    shingle_plane(M, -X, X, (over, ze), (yr, z + rise), color)
    shingle_plane(M, -X, X, (-d - over, ze), (yr, z + rise), color)
    n = int(2 * X / 1.3)
    for i in range(n):
        M.box((-X + (i + 0.5) * 2 * X / n, yr, z + rise + 0.12), (2 * X / n + 0.08, 0.9, 0.22), color, "shingle", 0.08, jitter=0.12)
    L, ang = math.hypot(d / 2 + over, rise + k * over), math.degrees(math.atan(k))
    for sx in (-1, 1):                                                   # rake boards on the gable ends
        for sy in (-1, 1):
            yc_ = yr + sy * (d / 2 + over) / 2
            zc = z + rise - (rise + k * over) / 2
            M.box((sx * (X - 0.08), yc_, zc - 0.28), (0.26, L, 0.62), trim, rot=(-sy * ang, 0, 0))
    for y in (over, -d - over):                                          # gutters + soffit
        M.box((0, y - math.copysign(0.02, y), ze - 0.18), (2 * X - 0.2, 0.22, 0.5), trim)
        M.cyl((-X, y + (0.22 if y > 0 else -0.22), ze - 0.05), (X, y + (0.22 if y > 0 else -0.22), ze - 0.05), 0.2, color=trim, kind="gloss", sides=10)
        M.box((0, (y + (0 if y > 0 else -d)) / 2, ze - 0.32), (2 * X - 0.4, over, 0.12), shade(trim, 0.85))
    return z + rise


def front_gable(M, w, d, z, rise, color, wall, over=1.2, trim=WHITE, attic=True):
    """Ridge along y (the pointed gable faces the street). Front wall at y 0, reaching back d."""
    k = rise / (w / 2)
    M.push(0, -d / 2, 0, yaw=90)
    # in this frame local x runs along the ridge; slopes face local +-y
    X = d / 2 + over
    ze = z - k * over
    shingle_plane(M, -X, X, (w / 2 + over, ze), (0, z + rise), color)
    shingle_plane(M, -X, X, (-w / 2 - over, ze), (0, z + rise), color)
    n = max(2, int(2 * X / 1.3))
    for i in range(n):
        M.box((-X + (i + 0.5) * 2 * X / n, 0, z + rise + 0.12), (2 * X / n + 0.08, 0.9, 0.22), color, "shingle", 0.08, jitter=0.12)
    M.pop()
    L, ang = math.hypot(w / 2 + over, rise + k * over), math.degrees(math.atan(k))
    for sx in (-1, 1):
        for y in (over - 0.08, -d - over + 0.08):
            M.box((sx * (w / 2 + over) / 2, y, z + rise - (rise + k * over) / 2 - 0.28), (L, 0.26, 0.62), trim, rot=(0, sx * ang, 0))
    siding(M, -w / 2, w / 2, z, z + rise, 0, wall, tri=True)
    M.box((0, 0.2, z), (w + 0.4, 0.3, 0.5), trim)
    M.poly([(-w / 2, -d, z), (w / 2, -d, z), (0, -d, z + rise)], [(1, 0, 2)], shade(wall, 0.8))
    if attic and w > 7:
        window(M, 0, z + rise * 0.36, min(2.6, w * .2), min(3.0, rise * .4), 0.2, trim, shutters=None, arch=True)


def window(M, x, z, w, h, y=0.0, trim=WHITE, shutters=None, box_=False, arch=False, lit=None):
    """Framed window; (x, z) = bottom middle. Curtains, sill, mullions, optional shutters and a flower box."""
    lit = M.night if lit is None else lit
    zc = z + h / 2
    M.box((x, y + 0.12, zc), (w, 0.2, h), "#ffcf7a" if lit else "#31516e", "glow2.2" if lit else "glass", 0.0)
    if not lit:                                                          # sky reflected in the panes
        M.poly([(x - w / 2, y + 0.225, z + h * .55), (x + w * .1, y + 0.225, z + h), (x - w / 2, y + 0.225, z + h)], [(0, 1, 2)], "#7fb2d6", "glass")
        M.poly([(x + w * .5, y + 0.225, z + h * .5), (x + w * .5, y + 0.225, z + h * .78), (x - w * .28, y + 0.225, z), (x + w * .04, y + 0.225, z)], [(0, 1, 2, 3)], "#6aa0c8", "glass")
    cur = M.rng.choice(("#f3e6cf", "#e9edf2", "#f1d3cd"))
    for s in (-1, 1):                                                    # curtains drawn to the sides
        for j in range(3):
            fw = w * 0.085
            M.box((x + s * (w / 2 - fw * (j + 0.5)), y + 0.25 + 0.02 * (j % 2), zc + h * 0.02 * j), (fw * 1.02, 0.07, h * (1 - 0.03 * j)), cur, "cloth", 0.03, jitter=0.06)
    t = 0.3
    for s in (-1, 1):
        M.box((x + s * (w / 2 + t / 2), y + 0.24, zc), (t, 0.42, h + 0.1), trim)
        M.box((x, y + 0.24, zc + s * (h / 2 + t / 2)), (w + 2 * t, 0.42, t), trim)
    M.box((x, y + 0.3, zc), (w, 0.14, 0.18), trim, bevel=0.03)                 # meeting rail
    M.box((x, y + 0.29, zc), (0.13, 0.12, h), trim, bevel=0.03)
    M.box((x, y + 0.42, z - t - 0.08), (w + 1.0, 0.7, 0.2), trim)              # sill
    if arch:
        M.box((x, y + 0.36, z + h + t + 0.12), (w + 0.9, 0.5, 0.24), trim)
    else:
        M.box((x, y + 0.3, z + h + t + 0.2), (w + 0.8, 0.44, 0.42), trim)
        M.box((x, y + 0.38, z + h + t + 0.46), (w + 1.2, 0.66, 0.16), trim)
    if shutters:
        sw = w * 0.42
        for s in (-1, 1):
            sx = x + s * (w / 2 + t + sw / 2 + 0.06)
            M.box((sx, y + 0.2, zc), (sw, 0.16, h + 0.5), shade(shutters, 0.7))
            for q in (-1, 1):
                M.box((sx + q * (sw / 2 - 0.09), y + 0.27, zc), (0.18, 0.2, h + 0.5), shutters, bevel=0.03)
            for zz in (-1, 0, 1):
                M.box((sx, y + 0.27, zc + zz * (h / 2 + 0.14)), (sw, 0.2, 0.24), shutters, bevel=0.03)
            n = int(h / 0.3)
            for i in range(n):
                M.box((sx, y + 0.27, zc - h / 2 + (i + 0.5) * h / n), (sw - 0.32, 0.05, 0.27), shutters, bevel=0.0, rot=(28, 0, 0))
    if box_:
        flower_box(M, x, y + 0.75, z - 0.75, w + 0.8)


FLOWERS = ("#ff5d73", "#ffd23f", "#ff9ecb", "#ffffff", "#b57bff", "#ff7a2f")


def flower_box(M, x, y, z, w):
    M.box((x, y, z), (w, 0.8, 0.7), "#8a5a37", "wood")
    M.box((x, y, z + 0.36), (w - 0.2, 0.6, 0.1), "#3b2a1c", "stone")
    flowers(M, x - w / 2 + 0.2, x + w / 2 - 0.2, y - 0.25, y + 0.35, z + 0.35, int(w * 9), 0.55)


def flowers(M, x0, x1, y0, y1, z, n, h=0.7, cols=FLOWERS, size=0.17):
    r = M.rng
    for i in range(n):
        x, y, t = r.uniform(x0, x1), r.uniform(y0, y1), h * r.uniform(0.6, 1.15)
        lean = (r.uniform(-.15, .15), r.uniform(-.1, .2))
        for _ in range(3):
            a, l = r.uniform(0, 6.28), t * r.uniform(.5, .9)
            dx, dy = math.cos(a) * .22, math.sin(a) * .22
            M.poly([(x - dy * .4, y + dx * .4, z), (x + dy * .4, y - dx * .4, z), (x + dx, y + dy, z + l)], [(0, 1, 2), (2, 1, 0)], "#4c9a3c", "leaf", jitter=.25)
        if i % 3 == 2:
            continue
        c = r.choice(cols)
        X, Y, Z = x + lean[0], y + lean[1], z + t
        for k in range(5):
            a = 6.283 * k / 5
            M.poly([(X, Y + .03, Z), (X + size * 1.25 * math.cos(a - .5), Y + .1, Z + size * 1.25 * math.sin(a - .5)),
                    (X + size * 1.7 * math.cos(a), Y + .06, Z + size * 1.7 * math.sin(a)),
                    (X + size * 1.25 * math.cos(a + .5), Y + .1, Z + size * 1.25 * math.sin(a + .5))], [(0, 1, 2, 3), (3, 2, 1, 0)], c, "leaf", jitter=.12)
        M.ball((X, Y + .1, Z), size * .5, "#ffcf33", "leaf", n=4)


def door(M, x, z, color, y=0.0, w=3.2, h=6.9, trim=WHITE, light=True):
    M.box((x, y + 0.12, z + h / 2), (w, 0.22, h), color, "gloss", 0.03)
    for s in (-1, 1):                                                    # raised panels
        for (zz, ph) in ((0.17, 0.22), (0.45, 0.24)):
            M.box((x + s * w * 0.23, y + 0.24, z + h * zz), (w * 0.34, 0.1, h * ph), shade(color, 1.18), "gloss", 0.05)
    M.box((x, y + 0.25, z + h * 0.8), (w * 0.72, 0.08, h * 0.24), "#ffd489" if M.night else "#7fb0d0", "glow1.6" if M.night else "glass", 0.02)
    for i in (-1, 0, 1):
        M.box((x + i * w * 0.24, y + 0.3, z + h * 0.8), (0.09, 0.06, h * 0.24), trim, bevel=0.02)
    M.ball((x + w * 0.38, y + 0.36, z + h * 0.45), 0.16, "#e0b454", "metal", n=8)
    for s in (-1, 1):
        M.box((x + s * (w / 2 + 0.24), y + 0.24, z + h / 2 + 0.1), (0.48, 0.44, h + 0.2), trim)
    M.box((x, y + 0.26, z + h + 0.4), (w + 1.3, 0.5, 0.6), trim)
    M.box((x, y + 0.34, z + h + 0.78), (w + 1.7, 0.74, 0.2), trim)
    M.box((x, y + 1.1, z + 0.05), (w * 0.95, 1.4, 0.08), "#7d5a3a", "cloth", 0.02)       # doormat
    if light:
        lx = x + w / 2 + 1.1
        M.box((lx, y + 0.3, z + h * 0.78), (0.3, 0.3, 0.7), "#24262c", "metal")
        M.lathe([(.16, 0), (.27, .1), (.3, .75), (.16, .85)], (lx, y + 0.72, z + h * 0.7), "#ffe3a3", "glow3" if M.night else "glow0.7", 8)
        M.lathe([(.36, 0), (.1, .35), (.03, .5)], (lx, y + 0.72, z + h * 0.7 + .82), "#24262c", "metal", 8)


def steps(M, x, w, z, y, n=3, color="#b9b2a6"):
    for i in range(n):
        M.box((x, y + (i + 0.5) * 1.05, z * (n - i) / (n + 1) / 2), (w + 0.0 * i, 1.15, z * (n - i) / (n + 1)), color, "stone", 0.06, jitter=0.06)


def column(M, x, y, z0, z1, trim=WHITE, r=0.36):
    M.box((x, y, z0 + 0.25), (r * 3, r * 3, 0.5), trim)
    M.lathe([(r * 1.35, 0), (r * 1.35, .14), (r, .3), (r * 1.02, (z1 - z0) * .4), (r * .86, z1 - z0 - 1.05), (r * 1.3, z1 - z0 - .85), (r * 1.3, z1 - z0 - .75)],
            (x, y, z0 + .5), trim, "paint", 18)
    M.box((x, y, z1 - 0.16), (r * 3.2, r * 3.2, 0.32), trim)


def railing(M, x0, x1, y, z, h=2.6, trim=WHITE, along="x"):
    if along == "y":
        M.push(y, 0, 0, yaw=90)
        y = 0.0
    M.box(((x0 + x1) / 2, y, z + h), (abs(x1 - x0), 0.36, 0.2), trim)
    M.box(((x0 + x1) / 2, y, z + 0.35), (abs(x1 - x0), 0.24, 0.16), trim)
    n = max(2, int(abs(x1 - x0) / 0.62))
    for i in range(n):
        M.box((x0 + (x1 - x0) * (i + 0.5) / n, y, z + h / 2 + 0.15), (0.17, 0.17, h - 0.4), trim, bevel=0.03)
    if along == "y":
        M.pop()


def porch(M, x0, x1, z, depth, roof, trim=WHITE, h=9.2, step_x=0.0, step_w=5.0, rise=2.2, cols=4):
    w, xm = x1 - x0, (x0 + x1) / 2
    n = int(w / 0.75)
    for i in range(n):                                                    # deck boards
        M.box((x0 + (i + 0.5) * w / n, depth / 2 + 0.1, z - 0.1), (w / n - 0.05, depth + 0.3, 0.2), "#b58a62", "wood", 0.03, jitter=0.12)
    M.box((xm, depth, z / 2 - 0.1), (w - 0.2, 0.2, z - 0.2), shade(trim, 0.8))
    m = int(w / 0.8)
    for i in range(m):                                                    # lattice skirt
        M.box((x0 + (i + 0.5) * w / m, depth + 0.12, z / 2 - 0.1), (0.14, 0.08, z * 1.05), trim, rot=(0, 38, 0), bevel=0.0)
    xs = [x0 + 0.5 + (w - 1.0) * i / (cols - 1) for i in range(cols)]
    for x in xs:
        column(M, x, depth - 0.5, z, z + h - 0.5, trim)
    for a, b in zip(xs, xs[1:]):
        if not (a < step_x < b):
            railing(M, a + 0.4, b - 0.4, depth - 0.5, z, trim=trim)
    for x in (xs[0], xs[-1]):
        railing(M, 0.3, depth - 0.9, x, z, trim=trim, along="y")
    M.box((xm, depth - 0.5, z + h - 0.2), (w, 0.7, 0.8), trim)
    M.box((xm, depth / 2, z + h - 0.05), (w - 0.2, depth, 0.14), "#bcd9e3")      # painted porch ceiling
    k = rise / (depth + 0.9)
    shingle_plane(M, x0 - 0.7, x1 + 0.7, (depth + 0.7, z + h + 0.25), (0.05, z + h + 0.25 + rise), roof)
    M.cyl((x0 - 0.7, depth + 0.85, z + h + 0.25), (x1 + 0.7, depth + 0.85, z + h + 0.25), 0.18, color=trim, kind="gloss", sides=10)
    M.box((xm, depth + 0.68, z + h + 0.1), (w + 1.4, 0.16, 0.45), trim)
    for s, x in ((-1, x0), (1, x1)):
        M.poly([(x + s * .5, 0, z + h + .1), (x + s * .5, depth + .6, z + h + .1), (x + s * .5, 0, z + h + .1 + rise)], [(0, 1, 2), (2, 1, 0)], trim)
    steps(M, step_x, step_w, z, depth + 0.2)


def chimney(M, x, y, z0, z1, c="#a5553f"):
    z, row = z0, 0
    while z < z1:
        for sx in range(3):
            M.box((x - 0.95 + sx * 0.95 + (0.2 if row % 2 else -0.05), y, z + 0.2), (0.86, 2.0, 0.36), c, "stone", 0.05, jitter=0.2)
        z += 0.42
        row += 1
    M.box((x, y, (z0 + z1) / 2), (2.5, 1.9, z1 - z0), "#cbbfb0", "stone", 0)
    M.box((x, y, z1 + 0.2), (3.4, 2.6, 0.4), "#b9b2a6", "stone")
    for s in (-0.6, 0.6):
        M.lathe([(.42, 0), (.36, 1.0), (.46, 1.05), (.46, 1.25), (.3, 1.25)], (x + s, y, z1 + .4), "#b8643f", "stone", 12)


def foundation(M, w, d, z, c="#9c968c"):
    for y, yaw, L in ((0.12, 0, w), (-d / 2, 90, d), (-d / 2, -90, d)):
        M.push(0, y, 0, yaw=yaw)
        off = 0.0 if yaw == 0 else w / 2 + 0.12
        x, r = -L / 2, 0
        for r in range(max(1, int(z / 0.8))):
            x = -L / 2
            while x < L / 2:
                b = min(M.rng.uniform(1.2, 2.3), L / 2 - x)
                M.box((x + b / 2, off, (r + 0.5) * z / max(1, int(z / 0.8))), (b - 0.05, 0.5, z / max(1, int(z / 0.8)) - 0.05), c, "stone", 0.09, jitter=0.18)
                x += b
        M.pop()


def body(M, w, d, z0, z1, wall, trim=WHITE):
    M.box((0, -d / 2, (z0 + z1) / 2), (w - 0.1, d - 0.1, z1 - z0), shade(wall, 0.6), "paint", 0)
    siding(M, -w / 2, w / 2, z0, z1, 0, wall)
    for s in (-1, 1):
        side_wall(M, s * w / 2, s, -d, 0, z0, z1, wall)
        M.box((s * (w / 2 + 0.02), 0.02, (z0 + z1) / 2), (0.62, 0.62, z1 - z0), trim)          # corner boards
        M.box((s * (w / 2 + 0.02), -d, (z0 + z1) / 2), (0.62, 0.62, z1 - z0), trim)
    M.box((0, 0.16, z0), (w + 0.5, 0.42, 0.55), trim)
    M.box((0, 0.16, z1 - 0.35), (w + 0.3, 0.36, 0.75), trim)


def dormer(M, x, y, z, wall, roof, trim=WHITE, w=4.6):
    M.push(x, y, z)
    M.box((0, -2.2, 2.0), (w - .1, 4.4, 4.2), shade(wall, .7), bevel=0)
    siding(M, -w / 2, w / 2, 0, 4.1, 0, wall)
    window(M, 0, 0.75, 2.2, 2.7, 0.05, trim)
    front_gable(M, w, 5.5, 4.1, 2.0, roof, wall, over=0.6, trim=trim, attic=False)
    M.pop()


def side_windows(M, w, d, zs, trim, shutters):
    for s in (-1, 1):
        M.push(s * w / 2, -d / 2, 0, yaw=-90 * s)
        for z in zs:
            for x in (-d * 0.24, d * 0.24):
                window(M, x, z, 2.5, 4.0, 0.1, trim, shutters)
        M.pop()


# ------------------------------------------------------------------ whole houses (front wall middle at the origin)
def colonial(M, wall="#7fb0cf", roof="#4b5563", accent="#b5362f", trim=WHITE, shutters="#2f4a5e"):
    """Two floors, full porch, two dormers, brick chimney. 30 wide, 22 deep, about 31 tall."""
    w, d, z = 30, 22, 1.8
    foundation(M, w, d, z)
    body(M, w, d, z, 21.5, wall, trim)
    gable_roof(M, w, d, 21.5, 8.2, roof, trim=trim)
    for s in (-1, 1):
        M.push(s * w / 2, -d / 2, 0, yaw=-90 * s)
        siding(M, -d / 2, d / 2, 21.5, 29.7, 0, wall, tri=True)
        window(M, 0, 23.4, 2.2, 3.0, 0.1, trim)
        M.pop()
    for x in (-8.5, 8.5):
        dormer(M, x, -1.6, 22.4, wall, roof, trim)
    for x in (-11, -5.6, 5.6, 11):
        window(M, x, 13.4, 2.5, 4.6, 0.1, trim, shutters)
    window(M, 0, 13.4, 2.8, 4.6, 0.1, trim, shutters, box_=True)
    for x in (-10.2, 10.2):
        window(M, x, 3.8, 3.4, 5.0, 0.1, trim, shutters)
    door(M, 0, z, accent, 0.1)
    porch(M, -15, 15, z, 6.0, roof, trim)
    side_windows(M, w, d, (4.0, 13.4), trim, shutters)
    chimney(M, 10.5, -d / 2 - 2.5, 24, 34)
    for s in (-1, 1):
        M.cyl((s * 14.6, 0.55, 1.0), (s * 14.6, 0.55, 20.6), 0.17, color=trim, kind="gloss", sides=8)


def craftsman(M, wall="#e3b75f", roof="#7a4a36", accent="#2f6b54", trim=WHITE, shutters="#5b3a29"):
    """Gable to the street, wide porch, side wing with a garage. 34 wide, 24 deep, about 25 tall."""
    w, d, z = 20, 24, 1.6
    M.push(-6, 0, 0)
    foundation(M, w, d, z)
    body(M, w, d, z, 14.6, wall, trim)
    front_gable(M, w, d, 14.6, 9.4, roof, shade(wall, 0.86), trim=trim)
    for x in (-5.8, 5.8):
        window(M, x, 3.6, 4.2, 4.8, 0.1, trim, None, box_=False)
    door(M, 0, z, accent, 0.1)
    porch(M, -10, 10, z, 6.5, roof, trim, h=8.6, rise=1.9)
    side_windows(M, w, d, (4.4,), trim, None)
    for s in (-1, 1):                                                     # gable brackets
        for q in (0.35, 0.8):
            M.box((s * 10.6 * q, 0.8, 24 - 9.4 * q - 1.3), (0.4, 1.7, 0.4), trim)
            M.box((s * 10.6 * q, 0.55, 24 - 9.4 * q - 2.1), (0.36, 0.36, 1.8), trim, rot=(-35, 0, 0))
    M.pop()
    M.push(11.5, -3, 0)
    foundation(M, 15, 19, 0.6)
    body(M, 15, 19, 0.4, 11.0, wall, trim)
    gable_roof(M, 15, 19, 11.0, 6.0, roof, trim=trim, over=1.0)
    M.push(7.5, -9.5, 0, yaw=-90)
    siding(M, -9.5, 9.5, 11, 17, 0, wall, tri=True)
    M.pop()
    garage_door(M, 0, 0, 10.5, 8.0, accent, trim)
    M.pop()
    chimney(M, -12.5, -15, 15, 28, "#8d8a86")


def garage_door(M, x, z, w, h, color, trim=WHITE):
    M.box((x, 0.1, z + h / 2), (w, 0.25, h), shade(WHITE, 0.92))
    for r in range(4):
        for c in range(4):
            px, pz = x - w / 2 + (c + 0.5) * w / 4, z + (r + 0.5) * h / 4
            if r == 3:
                M.box((px, 0.24, pz), (w / 4 - 0.5, 0.1, h / 4 - 0.55), "#ffd489" if M.night else "#5d89a8", "glow1.4" if M.night else "glass", 0.02)
            else:
                M.box((px, 0.26, pz), (w / 4 - 0.45, 0.12, h / 4 - 0.45), WHITE, bevel=0.07)
        M.box((x, 0.24, z + r * h / 4), (w, 0.04, 0.05), "#8a8f98", bevel=0)
    for s in (-1, 1):
        M.box((x + s * (w / 2 + 0.3), 0.26, z + h / 2), (0.6, 0.5, h), trim)
    M.box((x, 0.28, z + h + 0.35), (w + 1.6, 0.55, 0.7), trim)
    M.box((x, 0.34, z + 1.1), (0.9, 0.12, 0.16), "#24262c", "metal", 0.02)


def victorian(M, wall="#d98f9b", roof="#4a4763", accent="#5a3a78", trim=WHITE, shutters=None):
    """Tower house: round turret with a tall cone roof, front gable, porch. 30 wide, about 38 tall."""
    w, d, z = 24, 22, 2.0
    M.push(-3, 0, 0)
    foundation(M, w, d, z)
    body(M, w, d, z, 21, wall, trim)
    gable_roof(M, w, d, 21, 8.6, roof, trim=trim)
    for s in (-1, 1):
        M.push(s * w / 2, -d / 2, 0, yaw=-90 * s)
        siding(M, -d / 2, d / 2, 21, 29.6, 0, wall, tri=True)
        M.pop()
    M.push(-5.4, 1.4, 0)
    M.box((0, -2, 11.5), (10.2, 4, 19), shade(wall, .8), bevel=0)
    siding(M, -5.2, 5.2, z, 21, 0, wall)
    for s in (-1, 1):
        side_wall(M, s * 5.2, s, -2, 0, z, 21, wall)
        M.box((s * 5.2, 0, 11.5), (0.6, 0.6, 19), trim)
    front_gable(M, 10.4, 10, 21, 7.4, roof, shade(accent, 1.7), trim=trim)
    window(M, -2.1, 13.2, 2.4, 4.8, 0.1, trim)
    window(M, 2.1, 13.2, 2.4, 4.8, 0.1, trim)
    window(M, 0, 4.0, 5.4, 5.2, 0.1, trim, box_=True)
    M.pop()
    window(M, 4.4, 13.2, 2.4, 4.8, 0.1, trim)
    door(M, 4.0, z, accent, 0.1)
    porch(M, 0.6, 9.4, z, 5.2, roof, trim, h=8.8, step_x=4.9, step_w=4.2, rise=1.8, cols=4)
    side_windows(M, w, d, (4.2, 13.2), trim, None)
    chimney(M, -7, -d + 5, 23, 34)
    M.pop()
    turret(M, 10.6, -1.6, 5.0, z, 24.5, wall, roof, trim, accent)


def turret(M, x, y, r, z0, z1, wall, roof, trim, accent):
    n = 28
    M.push(x, y, 0)
    M.lathe([(r + .3, 0), (r + .3, z0)], (0, 0, 0), "#9c968c", "stone", n, smooth=False)
    z = z0
    while z < z1 - 0.05:                                                  # curved clapboards
        t = min(z + 0.62, z1)
        for i in range(n):
            a, b = 6.2832 * i / n, 6.2832 * (i + 1) / n
            p = lambda q, rr, zz: (rr * math.cos(q), rr * math.sin(q), zz)
            M.poly([p(a, r - .02, z), p(b, r - .02, z), p(b, r + .15, z), p(a, r + .15, z), p(a, r + .02, t), p(b, r + .02, t)],
                   [(3, 2, 1, 0), (3, 2, 5, 4)], wall, "paint", False)
        z = t
    for zz in (z0 + .1, 11.6, z1 - .4):
        M.lathe([(r + .1, -.4), (r + .42, -.3), (r + .42, .3), (r + .1, .4)], (0, 0, zz), trim, "paint", n)
    for zz in (4.0, 13.4):
        for a in (-20, 35, 90, 145, 200):
            M.push(math.cos(math.radians(a)) * (r - .12), math.sin(math.radians(a)) * (r - .12), 0, yaw=a - 90)
            window(M, 0, zz, 1.9, 5.0, 0.1, trim)
            M.pop()
    R, H = r + 1.3, 13.5
    M.lathe([(r, 0), (R, .1), (R, .5), (R - .2, .5)], (0, 0, z1 - .5), trim, "paint", n)
    rows = 15
    for j in range(rows):                                                 # cone shingles
        f0, f1 = j / rows, min(1, (j + 1.15) / rows)
        curve = lambda f: (R + .15) * ((1 - f) ** 1.12)
        r0, r1 = curve(f0), curve(f1)
        m = max(6, int(6.28 * r0 / 1.05))
        for i in range(m):
            a = 6.2832 * (i + .5 * (j % 2)) / m
            b = a + 6.2832 / m * .95
            p = lambda q, rr, zz: (rr * math.cos(q), rr * math.sin(q), zz)
            zz0, zz1 = z1 + H * f0, z1 + H * f1
            M.poly([p(a, r0, zz0), p(b, r0, zz0), p(b, r0 + .17, zz0), p(a, r0 + .17, zz0), p(a, r1 + .02, zz1), p(b, r1 + .02, zz1)],
                   [(3, 2, 1, 0), (3, 2, 5, 4)], roof, "shingle", False, 0.16)
    M.lathe([(.35, 0), (.5, .3), (.2, .7), (.42, 1.1), (.12, 1.6), (.05, 3.4)], (0, 0, z1 + H - .4), "#e0b454", "metal", 12)
    M.pop()


def bakery(M, broken=False):
    """Brick corner shop: big window with cakes, striped awning, giant cupcake on the roof. 30 wide, 20 deep."""
    w, d, h = 30, 20, 15
    M.box((0, -d / 2, h / 2), (w - .3, d - .3, h), "#cdbfae", "stone", 0)
    bricks(M, -w / 2, w / 2, 0, h, 0.0, "#b8604a", holes=[(-13, -2.2, 2.2, 10.2), (0.0, 4.4, 0, 9.4), (6.6, 13, 2.2, 10.2)])
    for s in (-1, 1):
        M.push(s * w / 2, -d / 2, 0, yaw=-90 * s)
        bricks(M, -d / 2, d / 2, 0, h, 0.0, "#b8604a")
        M.pop()
    for i in range(13):                                                   # cornice
        M.box((-w / 2 + 1.1 + i * 2.32, .55, h - .55), (0.7, 0.8, 0.9), WHITE)
    M.box((0, .45, h), (w + 1.2, 1.5, 0.5), WHITE)
    M.box((0, .3, h + .9), (w + .6, 1.0, 1.4), shade(WHITE, .92))
    M.box((0, .55, h + 1.7), (w + 1.4, 1.7, 0.3), WHITE)
    M.box((0, -d / 2, h + .1), (w - .6, d - .6, .3), "#77716c", "stone", 0)
    for x0, x1 in ((-13, -2.2), (6.6, 13)):                              # shop windows
        xm, ww = (x0 + x1) / 2, x1 - x0
        M.box((xm, -1.9, 6.2), (ww, .2, 8), "#ffe0ae", "glow1.0", 0)
        M.box((xm, -1.0, 2.6), (ww, 2.0, .5), "#8a5a37", "wood")
        M.box((xm, -1.3, 5.6), (ww, 1.2, .16), "#c99b6b", "wood")
        n = int(ww / 2.4)
        for i in range(n):
            cx = x0 + (i + .5) * ww / n
            cake(M, cx, -.8, 2.9, .85, ("#ff9ecb", "#fff4e0", "#8a5230", "#a7e3d0")[i % 4])
            for q in (-.5, .5):
                M.ball((cx + q, -1.2, 6.0), .42, "#d99a4e", "cloth", (1.2, .8, .75), n=8)
        for s, xx in ((-1, x0), (1, x1)):
            M.box((xx, .1, 6.2), (.5, .8, 8.6), "#2f6b54", "gloss")
        for zz in (2.0, 10.3):
            M.box((xm, .1, zz), (ww + .5, .9, .5), "#2f6b54", "gloss")
        M.box((xm, .12, 6.2), (.22, .4, 8.4), "#2f6b54", "gloss")
        awning(M, x0 - .6, x1 + .6, 11.0)
    M.box((2.2, -1.0, 4.7), (4.4, .2, 9.4), "#ffe0ae", "glow0.8", 0)
    M.box((2.2, .05, 4.3), (3.4, .3, 8.4), "#2f6b54", "gloss")
    M.box((2.2, .2, 5.4), (2.5, .15, 5.2), "#a9cfe0", "glass", .02)
    M.cyl((3.4, .45, 3.0), (3.4, .45, 5.0), .1, color="#e0b454", kind="metal", sides=8)
    M.push(0, 0, 0)
    M.box((-1, .8, h - 2.45), (17, .5, 2.7), "#2f6b54", "gloss", .1)
    M.box((-1, 1.02, h - 2.45), (16.4, .16, 2.1), "#244f40", "gloss", .05)
    M.pop()
    cupcake(M, 0, -6, h + (.3 if not broken else -1.2), 5.2, tilt=0 if not broken else 24)


def cake(M, x, y, z, s, col):
    M.lathe([(.95 * s, 0), (.95 * s, .06)], (x, y, z), "#f3f3f3", "gloss", 20)
    for k, (r, h) in enumerate(((.78, .55), (.52, .45))):
        zz = z + .06 + (0 if k == 0 else .55 * s)
        M.lathe([(r * s * .97, 0), (r * s, .05 * s), (r * s, (h - .06) * s), (r * s * .94, h * s)], (x, y, zz), col, "gloss", 20)
        for i in range(12):
            a = 6.2832 * i / 12
            M.ball((x + math.cos(a) * r * s, y + math.sin(a) * r * s, zz + h * s), .1 * s, "#ffffff", "gloss", n=5)
    M.ball((x, y, z + 1.2 * s), .15 * s, "#e0263c", "gloss", n=6)


def cupcake(M, x, y, z, r, tilt=0):
    M.push(x, y, z, roll=tilt)
    n = 26
    for i in range(n):                                                    # pleated paper cup
        a, b, c = 6.2832 * i / n, 6.2832 * (i + .5) / n, 6.2832 * (i + 1) / n
        p = lambda q, rr, zz: (rr * math.cos(q), rr * math.sin(q), zz)
        lo, hi, dd = r * .68, r * .96, .93
        M.poly([p(a, lo, 0), p(b, lo * dd, 0), p(c, lo, 0), p(a, hi, r * .95), p(b, hi * dd, r * .95), p(c, hi, r * .95)], [(0, 1, 4, 3), (1, 2, 5, 4)], ("#ffd23f", "#ff8c42")[i % 2], "cloth")
    M.lathe([(r * .9, 0), (r * 1.08, r * .1), (r * 1.05, r * .28), (r * .8, r * .34)], (0, 0, r * .9), "#b9773f", "cloth", 32)
    for j, rr in enumerate((.98, .76, .53, .28)):                         # swirled icing
        zz = r * (1.24 + j * .3)
        for i in range(26 - j * 5):
            a = 6.2832 * i / (26 - j * 5) + j * .3
            M.ball((math.cos(a) * r * rr * .86, math.sin(a) * r * rr * .86, zz + .02 * r * math.sin(a * 2)), r * .26, "#ff9ecb", "gloss", (1, 1, .85), n=7)
        M.lathe([(r * rr * .9, -.2 * r), (r * rr * .8, .2 * r)], (0, 0, zz), "#ff9ecb", "gloss", 24)
    M.ball((0, 0, r * 2.42), r * .3, "#d81f3a", "gloss", n=14)
    M.tube([(0, 0, r * 2.68), (r * .06, 0, r * 2.85), (r * .2, 0, r * 2.98)], r * .025, "#3d7a35", "paint", 6)
    for i in range(70):
        a, f = M.rng.uniform(0, 6.283), M.rng.uniform(0, .9)
        rr = r * (1.02 - f * .72)
        M.box((math.cos(a) * rr * 1.02, math.sin(a) * rr * 1.02, r * (1.28 + f * .95)), (.1 * r, .035 * r, .035 * r), M.rng.choice(("#4cc9f0", "#ffd23f", "#7ae582", "#ffffff", "#b57bff")), "gloss", .02,
              rot=(M.rng.uniform(0, 180), M.rng.uniform(0, 180), M.rng.uniform(0, 180)))
    M.pop()


def bricks(M, x0, x1, z0, z1, y, color, holes=(), bw=1.35, bh=.5):
    """Running-bond brick wall on plane y (facing +y), skipping holes (x0, x1, z0, z1)."""
    M.poly([(x0, y - .02, z0), (x1, y - .02, z0), (x1, y - .02, z1), (x0, y - .02, z1)], [(3, 2, 1, 0)] if not holes else [], "#cdbfae", "stone")
    r, z = 0, z0
    while z < z1 - .05:
        x = x0 - (bw / 2 if r % 2 else 0)
        while x < x1:
            a, b = max(x, x0), min(x + bw, x1)
            for (hx0, hx1, hz0, hz1) in holes:
                if hz0 - .05 < z + bh / 2 < hz1 + .05 and b > hx0 and a < hx1:
                    if a < hx0:
                        b = hx0
                    elif b > hx1:
                        a = hx1
                    else:
                        b = a
            if b - a > .15:
                M.box(((a + b) / 2, y + .04, z + bh / 2), (b - a - .06, .2, bh - .06), color, "stone", .03, jitter=.17)
            x += bw
        z += bh
        r += 1


def awning(M, x0, x1, z, depth=3.4, drop=1.9, c1="#e2483d", c2="#fff6ea"):
    n = int((x1 - x0) / 1.0)
    for i in range(n):
        a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
        c = (c1, c2)[i % 2]
        M.poly([(a, .3, z), (b, .3, z), (b, depth, z - drop), (a, depth, z - drop)], [(3, 2, 1, 0), (0, 1, 2, 3)], c, "cloth")
        m = (a + b) / 2                                                   # scalloped edge
        pts = [(a, depth, z - drop), (a, depth + .03, z - drop - .5)] + [(m + (b - a) / 2 * math.cos(math.pi + math.pi * k / 6), depth + .03, z - drop - .5 - .35 * math.sin(math.pi * k / 6)) for k in range(1, 6)] + [(b, depth + .03, z - drop - .5), (b, depth, z - drop)]
        f = tuple(range(len(pts)))
        M.poly(pts, [f, tuple(reversed(f))], c, "cloth")
    for x in (x0 + .1, x1 - .1):
        M.cyl((x, .3, z - drop), (x, depth, z - drop), .07, color="#d8d8d8", kind="metal", sides=6)


# ------------------------------------------------------------------ plants
def leafy(name, blobs, n, leaf, rng, size=.55, core=None):
    """Mesh of n leaves on a cloud of blobs [(x, y, z, r)], normals pointing outwards (soft, fluffy shading)."""
    M = Mesh(name, rng)
    tot = sum(b[3] ** 2 for b in blobs)
    zlo, zhi = min(b[2] - b[3] for b in blobs), max(b[2] + b[3] for b in blobs)
    for (bx, by, bz, br) in blobs:
        M.ball((bx, by, bz), br * .8, shade(core or leaf, .38), "leaf", n=9)
        for _ in range(int(n * br * br / tot)):
            u, a = rng.uniform(-1, 1), rng.uniform(0, 6.2832)
            s = math.sqrt(1 - u * u)
            d = Vector((s * math.cos(a), s * math.sin(a), u))
            p = Vector((bx, by, bz)) + d * br * rng.uniform(.8, 1.08)
            if any((p - Vector(b[:3])).length < b[3] * .74 for b in blobs):
                continue
            t = (d.orthogonal().normalized() * math.cos(a * 7) + d.cross(d.orthogonal().normalized()) * math.sin(a * 7)).normalized()
            t = (t + d * rng.uniform(-.1, .7) + Vector((0, 0, -.25))).normalized()
            q = t.cross(d).normalized()
            L, W = size * rng.uniform(.75, 1.3), size * rng.uniform(.24, .34)
            f = .62 + .5 * (p.z - zlo) / (zhi - zlo) + rng.uniform(-.14, .14)
            nn = (d + Vector((0, 0, .35))).normalized()
            M.poly([p, p + t * L * .5 + q * W, p + t * L, p + t * L * .5 - q * W], [(0, 1, 2, 3)], shade(leaf, f), "leaf", True, 0, [nn] * 4)
    return M


_TREES = {}


def tree(x, y, s=1.0, leaf="#5aa83f", seed=0, detail=1.0, z=0.0):
    """Broadleaf tree about 17 tall at s=1. Meshes are shared between trees with the same colour and seed."""
    key = (leaf, seed % 3, detail)
    if key not in _TREES:
        rng = random.Random(100 + seed % 3)
        blobs = [(0, 0, 12.5, 4.0)]
        for i in range(8):
            a = 6.2832 * i / 8 + rng.uniform(-.3, .3)
            r = rng.uniform(2.6, 3.8)
            blobs.append((math.cos(a) * r, math.sin(a) * r, 10.2 + rng.uniform(-1.4, 2.6), rng.uniform(2.1, 3.0)))
        blobs.append((rng.uniform(-1, 1), rng.uniform(-1, 1), 15.2, 2.6))
        M = leafy("tk_tree", blobs, int(9500 * detail), leaf, rng, .62 if detail >= 1 else 1.0)
        bark = "#6f4c33"
        M.lathe([(1.35, 0), (.85, .5), (.66, 1.6), (.58, 5), (.5, 8.6), (.3, 11)], (0, 0, 0), bark, "stone", 12)
        for i in range(6):
            a = 6.2832 * i / 6 + .4
            M.cyl((0, 0, 5.6 + i * .5), (math.cos(a) * 2.9, math.sin(a) * 2.9, 9.4 + i * .3), .26, .12, bark, "stone", 8)
            M.cyl((math.cos(a) * .7, math.sin(a) * .7, .5), (math.cos(a) * 1.7, math.sin(a) * 1.7, -.15), .32, .1, bark, "stone", 8)
        obs = M.build()
        _TREES[key] = [o.data for o in obs]
        for o in obs:
            bpy.data.objects.remove(o)
    return _instance(_TREES[key], x, y, z, s, seed * 47)


def _instance(meshes, x, y, z, s, yaw):
    out = []
    for me in meshes:
        ob = S._link(bpy.data.objects.new(me.name, me))
        ob.location, ob.scale, ob.rotation_euler = (x, y, z), (s, s, s), (0, 0, math.radians(yaw))
        out.append(ob)
    return out


def pine(x, y, s=1.0, leaf="#2f7a4a", seed=0):
    """Layered conifer, about 22 tall at s=1 (background)."""
    key = ("pine", leaf, seed % 2)
    if key not in _TREES:
        rng = random.Random(9 + seed % 2)
        M = Mesh("tk_pine", rng)
        M.lathe([(.7, 0), (.5, 3), (.1, 20)], (0, 0, 0), "#5d4230", "stone", 8)
        for j in range(15):
            z, R = 2.6 + j * 1.3, 5.2 * (1 - j / 15.5) ** .9
            n = int(12 + R * 9)
            for i in range(n):
                a = 6.2832 * i / n + rng.uniform(-.1, .1)
                d, q = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
                L, w = R * rng.uniform(.8, 1.1), .32 + R * .07
                p = Vector((0, 0, z + rng.uniform(-.25, .25)))
                nn = (d * .7 + Vector((0, 0, .8))).normalized()
                M.poly([p + d * .2 + Vector((0, 0, .9)), p + d * L * .6 + q * w + Vector((0, 0, .1)), p + d * L - Vector((0, 0, .65)), p + d * L * .6 - q * w + Vector((0, 0, .1))],
                       [(0, 1, 2, 3)], shade(leaf, rng.uniform(.72, 1.15) * (.75 + j * .03)), "leaf", True, 0, [nn] * 4)
        obs = M.build()
        _TREES[key] = [o.data for o in obs]
        for o in obs:
            bpy.data.objects.remove(o)
    return _instance(_TREES[key], x, y, 0, s, seed * 61)


def hedge(x0, x1, y, h=2.6, d=2.0, leaf="#4c9340", rng=None, n=None):
    rng = rng or random.Random(int(x0 * 7 + y))
    blobs, x = [], x0 + d * .5
    while x <= x1 - d * .4:
        for z in ((h * .35, h * .72) if h > 1.8 else (h * .5,)):
            blobs.append((x, y + rng.uniform(-.1, .1), z, d * rng.uniform(.5, .58)))
        x += d * .62
    return leafy("tk_hedge", blobs, n or int((x1 - x0) * 170), leaf, rng, .42).build()


def bush(x, y, r=1.4, leaf="#58a045", bloom=None, seed=1):
    rng = random.Random(seed)
    M = leafy("tk_bush", [(x, y, r * .7, r), (x + r * .7, y + .1, r * .5, r * .7), (x - r * .7, y, r * .55, r * .72)], int(750 * r), leaf, rng, .42)
    if bloom:
        for i in range(int(24 * r)):
            u, a = rng.uniform(-.1, 1), rng.uniform(0, 6.283)
            s = math.sqrt(max(0, 1 - u * u))
            M.ball((x + r * 1.35 * s * math.cos(a), y + r * 1.03 * s * math.sin(a), r * .7 + r * 1.02 * u), .15, bloom, "leaf", n=5)
    return M.build()


def grass_tufts(x0, x1, y0, y1, n, rng, skip=(), h=.55, col="#6fbf3c"):
    """Real blades over a lawn. skip = [(x0, y0, x1, y1)] rectangles left bare."""
    M = Mesh("tk_grass", rng)
    for _ in range(n):
        x, y = rng.uniform(x0, x1), rng.uniform(y0, y1)
        if any(a < x < c and b < y < d for (a, b, c, d) in skip):
            continue
        for _k in range(4):
            a, t = rng.uniform(0, 6.283), h * rng.uniform(.5, 1.15)
            dx, dy = math.cos(a) * .06, math.sin(a) * .06
            bx, by = x + rng.uniform(-.16, .16), y + rng.uniform(-.16, .16)
            lx, ly = rng.uniform(-.22, .22), rng.uniform(-.22, .22)
            c = shade(col, rng.uniform(.75, 1.2))
            M.poly([(bx - dx, by - dy, 0), (bx + dx, by + dy, 0), (bx + lx, by + ly, t)], [(0, 1, 2)], c, "leaf", True, 0, [(lx, ly, 1)] * 3)
    return M.build(shadows=False)


# ------------------------------------------------------------------ street furniture
def picket_fence(M, x0, x1, y, h=2.9, color=WHITE, step=.78):
    n = max(1, round((x1 - x0) / 8))
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        M.box((x, y, h * .55), (.5, .5, h * 1.1), color)
        M.box((x, y, h * 1.12), (.72, .72, .14), color)
        M.ball((x, y, h * 1.12 + .3), .27, color, n=8)
    for z in (h * .28, h * .74):
        M.box(((x0 + x1) / 2, y - .14, z), (x1 - x0, .14, .3), color)
    m = int((x1 - x0) / step)
    for i in range(m):
        x, w = x0 + (i + .5) * (x1 - x0) / m, .24
        t = h * (.98 + .02 * math.sin(i * 1.7))
        f = [(x - w, .14), (x + w, .14), (x + w, t - .35), (x, t), (x - w, t - .35)]
        M.poly([(a, y + .08, b) for a, b in f] + [(a, y - .05, b) for a, b in f], [(4, 3, 2, 1, 0), (5, 6, 7, 8, 9)] + [(k, (k + 1) % 5, 5 + (k + 1) % 5, 5 + k) for k in range(5)], color, jitter=.03)


def street_lamp(M, x, y, h=13.5):
    c = "#1f3b36"
    M.push(x, y, 0)
    M.lathe([(.95, 0), (.95, .5), (.7, .7), (.6, 1.6), (.36, 2.1), (.42, 2.3), (.26, 2.6), (.2, h - 3), (.34, h - 2.8), (.22, h - 2.5), (.22, h - 1.6)], (0, 0, 0), c, "metal", 16)
    for s in (-1, 1):
        M.tube([(0, 0, h - 3.6), (s * .7, 0, h - 3.1), (s * .5, 0, h - 2.5)], .07, c, "metal", 6)
    M.lathe([(.35, 0), (.75, .5), (.82, 1.6), (.7, 2.0)], (0, 0, h - 1.6), "#ffe6ae", "glow4" if M.night else "glow0.9", 8, smooth=False)
    for i in range(8):
        a = 6.2832 * i / 8
        M.cyl((math.cos(a) * .37, math.sin(a) * .37, h - 1.6), (math.cos(a) * .85, math.sin(a) * .85, h - 0), .05, color=c, kind="metal", sides=5)
    M.lathe([(1.12, 0), (1.05, .15), (.5, .7), (.2, .95), (.26, 1.15), (.05, 1.6)], (0, 0, h + .35), c, "metal", 8, smooth=False)
    M.pop()


def hydrant(M, x, y):
    c = "#d8342c"
    M.push(x, y, 0)
    M.lathe([(.75, 0), (.75, .2), (.55, .25), (.55, 1.9), (.7, 1.95), (.7, 2.15), (.5, 2.3), (.3, 2.65), (.12, 2.75)], (0, 0, 0), c, "gloss", 18)
    M.cyl((0, 0, 2.7), (0, 0, 2.95), .16, color="#e8b23a", kind="metal", sides=6)
    M.cyl((-.95, 0, 1.45), (.95, 0, 1.45), .27, color=c, kind="gloss")
    M.cyl((0, 0, 1.3), (0, .85, 1.3), .36, color=c, kind="gloss")
    for p, q in (((-.95, 0, 1.45), (-1.1, 0, 1.45)), ((.95, 0, 1.45), (1.1, 0, 1.45)), ((0, .85, 1.3), (0, 1.0, 1.3))):
        M.cyl(p, q, .32, color="#e8b23a", kind="metal", sides=8)
    M.pop()


def mailbox(M, x, y, color="#3f7be0"):
    """House mailbox on a post, flag up, facing the street (+y)."""
    M.push(x, y, 0)
    M.box((0, 0, 1.6), (.42, .42, 3.2), WHITE)
    M.box((0, .2, 2.6), (.3, 1.1, .3), WHITE, rot=(35, 0, 0))
    M.box((0, .1, 3.3), (1.15, 2.1, .16), WHITE)
    n = 10
    prof = [(-.5, 0), (.5, 0)] + [(.5 * math.cos(math.pi * k / n), .55 + .5 * math.sin(math.pi * k / n)) for k in range(n + 1)]
    m = len(prof)
    M.poly([(a, -.85, 3.38 + b) for a, b in prof] + [(a, 1.05, 3.38 + b) for a, b in prof], [(i, m + i, m + (i + 1) % m, (i + 1) % m) for i in range(m)] + [tuple(range(m)), tuple(reversed(range(m, 2 * m)))], color, "gloss")
    M.box((.56, .3, 4.1), (.06, .12, .9), "#e23b3b", "gloss", .01)
    M.box((.56, .52, 4.42), (.06, .5, .32), "#e23b3b", "gloss", .01)
    M.box((0, 1.12, 4.0), (.3, .1, .1), "#d8d8d8", "metal", .02)
    M.pop()


def bench(M, x, y, yaw=0):
    M.push(x, y, 0, yaw=yaw)
    for i in range(4):
        M.box((0, .75 - i * .48, 1.75), (6.2, .4, .16), "#a36b3f", "wood", .04, jitter=.12)
    for i in range(4):
        M.box((0, -.95 - i * .1, 2.3 + i * .5), (6.2, .16, .4), "#a36b3f", "wood", .04, rot=(-12, 0, 0), jitter=.12)
    for s in (-1, 1):
        M.tube([(s * 2.6, .9, 0), (s * 2.6, .8, 1.6), (s * 2.6, -.8, 1.6), (s * 2.6, -1.35, 4.1)], .12, "#23262d", "metal", 8)
        M.tube([(s * 2.6, -.8, 1.6), (s * 2.6, -1.1, 0)], .12, "#23262d", "metal", 8)
        M.tube([(s * 2.6, .8, 1.6), (s * 2.6, .85, 2.7), (s * 2.6, -1.05, 2.8)], .1, "#23262d", "metal", 8)
    M.pop()


def loft(M, secs, color, kind="gloss", smooth=True, ring=28):
    """Closed skin through rounded-rectangle sections [(x, half_width, z_low, z_high, corner_radius)] along x."""
    vs, fs = [], []
    for (x, hw, z0, z1, r) in secs:
        r = min(r, hw * .98, (z1 - z0) * .49)
        zc, hh = (z0 + z1) / 2, (z1 - z0) / 2
        for i in range(ring):
            a = 6.2832 * (i + .5) / ring
            c, s = math.cos(a), math.sin(a)
            # superellipse-like rounded box point
            k = max(abs(c) , abs(s))
            px = max(-1, min(1, c / k * 1.0)) * hw
            pz = max(-1, min(1, s / k * 1.0)) * hh
            ix, iz = max(-(hw - r), min(hw - r, px)), max(-(hh - r), min(hh - r, pz))
            dx, dz = px - ix, pz - iz
            dl = math.hypot(dx, dz)
            if dl > 1e-6:
                px, pz = ix + dx / dl * r, iz + dz / dl * r
            vs.append((x, px, zc + pz))
    for j in range(len(secs) - 1):
        for i in range(ring):
            i2 = (i + 1) % ring
            fs.append((j * ring + i, (j + 1) * ring + i, (j + 1) * ring + i2, j * ring + i2))
    fs += [tuple(range(ring)), tuple(reversed(range((len(secs) - 1) * ring, len(secs) * ring)))]
    M.poly(vs, fs, color, kind, smooth)


def car(M, x, y, yaw=0, color="#e2483d"):
    """Rounded little hatchback, 13 long, 5.4 wide, 5.2 tall. Drives along local +x."""
    M.push(x, y, 0, yaw=yaw)
    loft(M, [(-6.3, 2.0, 1.3, 2.5, .5), (-6.1, 2.45, 1.0, 3.0, .7), (-5.2, 2.65, .85, 3.35, .8), (-2, 2.7, .8, 3.45, .8), (2.2, 2.7, .8, 3.4, .8),
             (4.6, 2.62, .85, 3.05, .8), (5.9, 2.4, 1.0, 2.65, .7), (6.3, 1.95, 1.25, 2.25, .5)], color)
    loft(M, [(-5.3, 2.1, 3.0, 3.5, .3), (-4.4, 2.16, 3.1, 4.8, .7), (-3.3, 2.14, 3.1, 5.2, .8), (.6, 2.12, 3.1, 5.25, .8), (1.9, 2.1, 3.1, 4.7, .7), (3.3, 2.1, 3.0, 3.4, .2)], "#22303f", "glass")
    loft(M, [(-4.2, 2.0, 4.72, 5.0, .14), (-3.3, 2.12, 4.95, 5.3, .16), (.5, 2.1, 5.0, 5.36, .16), (1.35, 2.0, 4.75, 5.1, .14)], color)
    for s in (-1, 1):
        for xx, tilt in ((-4.35, 24), (-1.3, 0), (1.55, -38)):
            M.box((xx, s * 2.13, 4.15), (.24, .16, 1.9), color, "gloss", .04, rot=(0, tilt, 0))
        for xx in (-4, 4):                                                # wheels in dark arches
            M.cyl((xx, s * 1.7, 1.15), (xx, s * 2.72, 1.15), 1.42, color="#15171c", kind="paint", sides=24)
            M.lathe_wheel(xx, s * 2.35, 1.1, s)
        M.box((-1.3, s * 2.72, 2.1), (.05, .04, 2.2), "#1b1d22", bevel=0)
        for xx in (-1.9, .9):
            M.box((xx, s * 2.76, 2.75), (.7, .1, .14), "#d8dde2", "metal", .03)
        M.ball((1.9, s * 2.75, 3.6), .36, color, "gloss", (.8, .8, .7), n=8)
        M.ball((5.85, s * 1.65, 2.2), .5, "#fff6d8", "glow1.2", (.55, 1, .8), n=10)
        M.box((-6.2, s * 1.75, 2.35), (.2, .9, .5), "#d8212c", "glow0.6", .06)
        M.box((0, s * 2.68, 1.05), (6, .16, .3), "#2a2d34", "paint", .06)
    M.box((6.2, 0, 1.55), (.3, 2.6, .5), "#1b1d22", "paint", .08)
    for xx in (6.25, -6.25):
        M.box((xx, 0, 1.15), (.4, 4.0, .4), "#cfd4da", "metal", .12)
        M.box((xx * 1.02, 0, 1.75), (.1, 1.5, .5), "#f4f4f0", "paint", .03)
    M.pop()


def _wheel(self, x, y, r, s):
    self.push(x, y, r, pitch=-90 * s)
    self.lathe([(r * .6, -.35), (r * .95, -.32), (r, -.1), (r, .2), (r * .93, .38), (r * .66, .42), (r * .62, .3)], (0, 0, 0), "#1c1e23", "cloth", 28)
    self.lathe([(r * .62, .1), (r * .6, .3), (r * .5, .34), (r * .44, .2), (r * .2, .3), (r * .16, .42)], (0, 0, 0), "#cfd4da", "metal", 28)
    for i in range(5):
        a = 6.2832 * i / 5
        self.box((math.cos(a) * r * .34, math.sin(a) * r * .34, .28), (r * .42, r * .17, .14), "#e6eaee", "metal", .03, rot=(0, 0, math.degrees(a)))
    self.pop()


Mesh.lathe_wheel = _wheel


def road(M, x0, x1, y0, y1, walk_back=(-4, 9.0)):
    """Pavement of separate slabs (y walk_back), rounded curb, asphalt between y0 and y1 with worn lines, far curb."""
    a, b = walk_back
    n, sl = int((x1 - x0) / 4.4), (x1 - x0) / int((x1 - x0) / 4.4)
    rows = max(1, round((b - a) / 4.4))
    for i in range(n):
        for j in range(rows):
            M.box((x0 + (i + .5) * sl, a + (j + .5) * (b - a) / rows, .04), (sl - .07, (b - a) / rows - .07, .24), "#cfc8bd", "stone", .05, jitter=.05)
    for y in (b + .35, y1 + .35):
        for i in range(n):
            M.box((x0 + (i + .5) * sl, y, .06), (sl - .05, .7, .34), "#dcd6cc", "stone", .1, jitter=.05)
    ym = (y0 + y1) / 2
    for i in range(int((x1 - x0) / 9)):
        M.box((x0 + 4.5 + i * 9, ym, .035), (4.6, .42, .02), "#f0d469", "paint", 0)
    M.lathe([(1.5, 0), (1.5, .05), (1.32, .05), (1.3, .035)], (-9, ym + 3, .02), "#55585f", "metal", 28)
    for i in range(5):
        M.box((-9, ym + 2.1 + i * .45, .065), (1.7, .16, .03), "#73777f", "metal", 0)


def cobble_path(M, x0, x1, y0, y1):
    y = y0
    while y < y1:
        x, h = x0, M.rng.uniform(1.1, 1.5)
        while x < x1 - .2:
            w = min(M.rng.uniform(1.1, 1.9), x1 - x)
            M.box((x + w / 2, y + h / 2, .03), (w - .12, h - .12, .2), "#b7a999", "stone", .08, jitter=.14)
            x += w
        y += h
