"""Mister Moon: the real moon (NASA LRO photo map + height map) with a face pushed out of the rock.

moon      head only (radius 5, base at z 0, face +y). opts: closed, sleepy, wide, smile, grin, sad, tear, mom, plain
moonhand  one loose floating hand, about 6.5 tall. opts: open (fingers up, palm to the camera), reach / grab (fingers down), palm
          (lying palm up), left. He has no body (the user wants only a face in the sky).
"""
import math
import os

import bpy
import numpy as np

STYLES = ("moon", "moonhand")
TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "textures")
R = 5.0


# ------------------------------------------------------------------ materials
def _img(name, data=False):
    im = bpy.data.images.get(name) or bpy.data.images.load(os.path.abspath(os.path.join(TEX, name)))
    if data:
        im.colorspace_settings.name = "Non-Color"
    return im


def rock_mat(box=False, glow=0.35, tint=(1.0, 0.97, 0.92), scale=0.15):
    name = "moon_rock_%s_%.2f_%.2f_%.3f" % (box, glow, tint[2], scale)
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    p = N["Principled BSDF"]
    p.inputs["Roughness"].default_value = 0.95
    if "Specular IOR Level" in p.inputs:
        p.inputs["Specular IOR Level"].default_value = 0.08
    t = N.new("ShaderNodeTexImage")
    t.image = _img("moon_col.jpg")
    if box:
        co, mp = N.new("ShaderNodeTexCoord"), N.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = (scale, scale, scale)
        L.new(co.outputs["Object"], mp.inputs["Vector"])
        L.new(mp.outputs["Vector"], t.inputs["Vector"])
        t.projection, t.projection_blend = "BOX", 0.4
    # a little more contrast and brightness than the raw photo, times the baked cavity shade
    bc = N.new("ShaderNodeBrightContrast")
    bc.inputs["Bright"].default_value, bc.inputs["Contrast"].default_value = 0.10, 0.22
    L.new(t.outputs["Color"], bc.inputs["Color"])
    at = N.new("ShaderNodeVertexColor")
    at.layer_name = "cav"
    mx = N.new("ShaderNodeMixRGB")
    mx.blend_type, mx.inputs[0].default_value = "MULTIPLY", 1.0
    L.new(bc.outputs["Color"], mx.inputs[1])
    L.new(at.outputs["Color"], mx.inputs[2])
    tn = N.new("ShaderNodeMixRGB")
    tn.blend_type, tn.inputs[0].default_value = "MULTIPLY", 1.0
    tn.inputs[2].default_value = (*tint, 1)
    L.new(mx.outputs["Color"], tn.inputs[1])
    L.new(tn.outputs["Color"], p.inputs["Base Color"])
    L.new(tn.outputs["Color"], p.inputs["Emission Color"])
    p.inputs["Emission Strength"].default_value = glow
    ns = N.new("ShaderNodeTexNoise")
    ns.inputs["Scale"].default_value, ns.inputs["Detail"].default_value = 9.0, 8.0
    co2 = N.new("ShaderNodeTexCoord")
    L.new(co2.outputs["Object"], ns.inputs["Vector"])
    b1, b2 = N.new("ShaderNodeBump"), N.new("ShaderNodeBump")
    b1.inputs["Strength"].default_value, b1.inputs["Distance"].default_value = 0.35, 0.10
    b2.inputs["Strength"].default_value, b2.inputs["Distance"].default_value = 0.5, 0.12
    L.new(ns.outputs["Fac"], b1.inputs["Height"])
    L.new(t.outputs["Color"], b2.inputs["Height"])
    L.new(b1.outputs["Normal"], b2.inputs["Normal"])
    L.new(b2.outputs["Normal"], p.inputs["Normal"])
    return m


def _eye_image(warm):
    """Painted eyeball seen from the front: bloodshot white, fibrous iris, dark limbal ring, pupil."""
    name = "moon_eye_%d" % warm
    if name in bpy.data.images:
        return bpy.data.images[name]
    n = 512
    y, x = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1
    r, a = np.hypot(x, y), np.arctan2(y, x)
    rg = np.random.default_rng(5)
    c = np.ones((n, n, 3)) * np.array([0.86, 0.82, 0.74])
    c *= (1 - 0.35 * np.clip(r - 0.55, 0, 1))[..., None]
    for _ in range(46):                                               # thin veins from the rim towards the iris
        a0, ph, w = rg.uniform(-math.pi, math.pi), rg.uniform(0, 6), rg.uniform(0.006, 0.014)
        path = a0 + 0.10 * np.sin(r * 9 + ph) + 0.05 * np.sin(r * 23 + ph)
        d = np.abs(np.angle(np.exp(1j * (a - path)))) * r
        v = np.exp(-(d / w) ** 2) * np.clip((r - rg.uniform(0.46, 0.62)) * 3, 0, 1)
        c = c * (1 - 0.55 * v[..., None]) + np.array([0.55, 0.10, 0.07]) * 0.55 * v[..., None]
    ri = 0.42
    fib = sum(rg.uniform(0.3, 1) * np.sin(a * k + rg.uniform(0, 6) + 2.5 * r) for k in (17, 29, 43, 61, 83)) / 3
    t = np.clip(r / ri, 0, 1)
    inner, outer = (np.array([1.0, 0.72, 0.25]), np.array([0.55, 0.30, 0.08])) if warm else \
                   (np.array([0.75, 0.86, 0.95]), np.array([0.25, 0.38, 0.52]))
    iris = inner * (1 - t[..., None]) + outer * t[..., None]
    iris = iris * (0.85 + 0.28 * fib)[..., None] * (1 - 0.75 * np.clip((t - 0.82) / 0.18, 0, 1))[..., None]
    m = np.clip((ri - r) / 0.012, 0, 1)[..., None]
    c = c * (1 - m) + iris * m
    m = np.clip((0.165 - r) / 0.012, 0, 1)[..., None]
    c = c * (1 - m) + 0.004 * m
    im = bpy.data.images.new(name, n, n)
    im.pixels.foreach_set(np.dstack([np.clip(c, 0, 1), np.ones((n, n))]).astype(np.float32).ravel())
    im.pack()
    return im


def eye_mat(warm=1):
    name = "moon_eyeball_%d" % warm
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    p = N["Principled BSDF"]
    p.inputs["Roughness"].default_value = 0.06
    t = N.new("ShaderNodeTexImage")
    t.image = _eye_image(warm)
    L.new(t.outputs["Color"], p.inputs["Base Color"])
    L.new(t.outputs["Color"], p.inputs["Emission Color"])
    p.inputs["Emission Strength"].default_value = 0.55
    return m


# ------------------------------------------------------------------ mesh helpers
def _mesh(k, name, V, F, mat, uv=None, cav=None, loc=(0, 0, 0)):
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(V))
    me.vertices.foreach_set("co", np.asarray(V, np.float32).ravel())
    me.loops.add(F.size)
    me.loops.foreach_set("vertex_index", F.ravel().astype(np.int32))
    me.polygons.add(len(F))
    me.polygons.foreach_set("loop_start", np.arange(0, F.size, F.shape[1], dtype=np.int32))
    me.update(calc_edges=True)
    me.polygons.foreach_set("use_smooth", np.ones(len(F), bool))
    if uv is not None:
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", uv[F.ravel()].astype(np.float32).ravel())
    c = np.ones((len(V), 4), np.float32)
    if cav is not None:
        c[:, :3] = np.asarray(cav)[:, None]
    me.color_attributes.new("cav", "FLOAT_COLOR", "POINT").data.foreach_set("color", c.ravel())
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent, ob.location = k.root, loc
    return ob


def _grid_faces(nu, nv, wrap):
    i, j = np.meshgrid(np.arange(nu if wrap else nu - 1), np.arange(nv - 1), indexing="ij")
    i, j, i2 = i.ravel(), j.ravel(), ((i + 1) % nu).ravel()
    return np.stack([i * nv + j, i2 * nv + j, i2 * nv + j + 1, i * nv + j + 1], 1)


def _g(x, z, sx, sz):
    return np.exp(-(x / sx) ** 2 - (z / sz) ** 2)


def _st(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# The face is driven by numbers, so every in-between is a real sculpted face (no popping between models):
# amt 0 plain moon .. 1 face | lid 0 shut .. 1 open | wide 0..1 surprised | smile -1.2..1 | worry brow tilt | op 0..1 mouth open | lx, lz gaze -1..1
REST = dict(amt=1.0, lid=1.0, wide=0.0, smile=0.10, worry=0.0, op=0.0, lx=0.0, lz=0.0)
FACES = dict(closed=dict(lid=0.0), sleepy=dict(lid=0.5), wide=dict(wide=1.0), smile=dict(smile=0.62, worry=-0.10),
             grin=dict(smile=0.95, worry=-0.10, op=1.0), sad=dict(smile=-1.15, worry=0.30), talk=dict(op=0.8), blank=dict(amt=0.0, lid=0.0),
             mom=dict(worry=-0.28), neutral=dict())


def params(opts):
    p = dict(REST)
    for q in opts:
        p.update(FACES.get(q, {}))
    return p


EX, EZ, EW = 0.335, 0.17, 0.175          # eye centre and half width, head radius 1


def _face(X, Z, front, p):
    """Height of the face on a unit head (radial), plus the cavity shade."""
    ax = np.abs(X)
    smile, wide = p["smile"], p["wide"]
    sm = float(_st(0.10, 0.60, smile))
    c = float(np.clip(p["lid"], 0, 1))
    lid = 0.082 + 0.033 * wide
    h, cav = np.zeros_like(X), np.ones_like(X)
    ex, ez = ax - EX, Z - EZ
    # big forms
    h += 0.030 * _g(X, Z - 0.62, 0.55, 0.22)                                          # forehead
    h -= 0.105 * _g(ex + 0.02, ez, 0.23, 0.155)                                        # sockets
    worry = p["worry"]
    bz = Z - (0.395 - 0.75 * (ax - 0.27) ** 2 - worry * (ax - 0.27) + 0.03 * wide - 0.012 * (1 - c))
    h += 0.085 * np.exp(-(bz / 0.062) ** 2) * _st(0.03, 0.14, ax) * (1 - _st(0.46, 0.66, ax))
    h += (0.055 + 0.030 * sm) * _g(ax - 0.47, Z + 0.16 - 0.06 * sm, 0.17, 0.15)   # cheeks
    h -= 0.035 * _g(ax - 0.52, Z + 0.42, 0.13, 0.16)
    h += 0.075 * _g(X, Z + 0.70, 0.20, 0.13)                                           # chin
    # nose
    t = np.clip((0.30 - Z) / 0.46, 0, 1)
    w = 0.050 + 0.062 * t ** 1.4
    ridge = (0.030 + 0.165 * t ** 1.25) * _st(-0.215, -0.135, Z) * (1 - _st(0.24, 0.42, Z))
    h += ridge * np.exp(-np.abs(X / w) ** 2.3)
    h += 0.045 * _g(X, Z + 0.105, 0.085, 0.075)
    h += 0.080 * _g(ax - 0.118, Z + 0.125, 0.052, 0.052)
    nost = _g(ax - 0.062, Z + 0.182, 0.034, 0.020)
    h -= 0.075 * nost
    cav *= 1 - 0.75 * nost
    crease = _g(ax - 0.178, Z + 0.105, 0.016, 0.055)
    h -= 0.020 * crease
    # smile folds
    q = np.clip(-Z - 0.09, 0, 0.45)
    fx = 0.165 + (0.72 + 0.26 * sm) * q - (0.63 + 0.225 * sm) * q ** 2
    fold = np.exp(-((ax - fx) / 0.034) ** 2) * _st(-0.52, -0.30, Z) * (1 - _st(-0.20, -0.07, Z))
    h -= (0.022 + 0.014 * sm) * fold
    cav *= 1 - 0.20 * fold
    # mouth
    mw = 0.26 + 0.07 * sm - 0.03 * p["op"] * (1 - sm)
    mz = -0.42 + smile * 0.95 * (X ** 2 - 0.035)
    dz, u = Z - mz, np.clip(ax / mw, 0, 1.4)
    taper = np.sqrt(np.clip(1 - u ** 2, 0, 1))
    op = 0.060 * p["op"] * taper
    cup = 0.012 * np.exp(-(X / 0.035) ** 2)
    up = np.exp(-((dz - op * 0.3 - 0.034 + cup) / 0.034) ** 2) * taper
    lo = np.exp(-((dz + op + 0.046) / 0.044) ** 2) * taper
    h += 0.058 * up + 0.068 * lo
    line = np.exp(-(dz / 0.0105) ** 2) * (1 - _st(0.92, 1.12, u))
    h -= 0.050 * line
    cav *= 1 - 0.78 * line
    if p["op"] > 0.01:
        inside = _st(0.0, 0.016, op * 0.55 + 0.004 - np.abs(dz + op * 0.35)) * (taper > 0.05) * float(_st(0.0, 0.15, p["op"]))
        h -= 0.16 * inside
        cav *= 1 - 0.93 * inside
    h -= 0.030 * _g(ax - mw * 1.04, Z - (-0.42 + smile * 0.95 * (mw ** 2 - 0.035)), 0.035, 0.035)      # corners
    h -= 0.018 * _g(X, Z + 0.285, 0.022, 0.05)                                         # philtrum
    h -= 0.032 * _g(X, Z + 0.555, 0.20, 0.028)
    # eyelids round the ball
    h += 0.088 * _g(ex, ez, 0.165, 0.118)
    ue = ex / EW
    arc = np.clip(1 - ue ** 2, 0, 1)
    low = -0.045 * arc                                                                 # where the lids meet
    top = low + (lid * arc ** 0.62 - low) * c
    bot = low + (-0.062 * arc ** 0.8 * (1 - 0.45 * sm) - low) * c
    d = np.minimum(ez - bot, top - ez)
    k = float(_st(0.02, 0.16, c))
    hole = _st(-0.001, 0.010, d) * (np.abs(ue) < 1) * k
    rim = np.exp(-((d + 0.011) / 0.011) ** 2) * (np.abs(ue) < 1.12) * k
    h += 0.020 * rim - 0.30 * hole
    cav *= 1 - 0.9 * hole
    shut = np.exp(-((ez - low) / 0.0085) ** 2) * (np.abs(ue) < 1.02) * (1 - k)
    h -= 0.036 * shut
    cav *= 1 - 0.75 * shut
    fold_z = 0.085 * arc + (top + 0.042 - 0.085 * arc) * c
    cr = np.exp(-((ez - fold_z) / 0.010) ** 2) * (np.abs(ue) < 1.03) * arc ** 0.3
    h -= 0.022 * cr
    cav *= 1 - 0.35 * cr
    for j, (dd, s) in enumerate(((0.040, 1.0), (0.066, 0.6))):                          # bags under the eyes
        bag = np.exp(-((ez + 0.062 * arc + dd) / 0.010) ** 2) * arc ** 0.5
        h -= 0.012 * s * bag
        cav *= 1 - 0.20 * s * bag
    for j in range(5):                                                                 # crow's feet
        an = -0.5 + j * 0.25
        px, pz = ax - (EX + EW * 1.05), Z - EZ
        q = px * math.cos(an) + pz * math.sin(an)
        s = -px * math.sin(an) + pz * math.cos(an)
        h -= 0.007 * np.exp(-(s / 0.006) ** 2) * _st(0.02, 0.05, q) * (1 - _st(0.10, 0.17, q))
    for j, z0 in enumerate((0.53, 0.60, 0.675)):                                       # forehead lines
        ln = np.exp(-((Z - z0 - 0.016 * np.cos(X * 9 + j) + 0.12 * X ** 2) / 0.0085) ** 2) * (1 - _st(0.26, 0.44, ax))
        h -= 0.011 * ln
        cav *= 1 - 0.16 * ln
    m = _st(0.02, 0.30, front)
    m = m * float(np.clip(p["amt"], 0, 1))
    return h * m, 1 - (1 - cav) * m


def _craters(D, seed, n=230, keep=None):
    """Bowl + rim craters on unit directions D."""
    rg = np.random.default_rng(seed)
    h = np.zeros(len(D))
    for i in range(n):
        c = rg.normal(size=3)
        c /= np.linalg.norm(c)
        r = min(0.16, 0.018 * (1 - rg.random()) ** -0.62)
        if keep is not None and keep(c, r):
            continue
        d = np.arccos(np.clip(D @ c, -1, 1)) / r
        s = d < 2.2
        q = d[s]
        h[s] += r * np.where(q < 1, 0.20 * (q ** 2 - 1) + 0.075, 0.075 * np.exp(-((q - 1) / 0.32) ** 2))
    return h


def _on_face(c, r):
    x, y, z = c
    if y < 0.1:
        return False
    e = math.hypot((abs(x) - EX) / 1.5, z - EZ) < 0.16 + r
    m = math.hypot(x / 2.2, z + 0.42) < 0.13 + r
    n = abs(x) < 0.15 + r and -0.24 - r < z < 0.35
    return (e or m or n) and r > 0.012


def head(k, o, loc=(0, 0, R), rad=R, glow=0.75):
    nu, nv = 720, 450
    s = np.linspace(-1, 1, nu, endpoint=False)
    lon = math.pi * (0.42 * s + 0.58 * s ** 3)                                         # dense in front
    lat = np.linspace(-math.pi / 2 + 1e-3, math.pi / 2 - 1e-3, nv)
    lat = lat - 0.20 * np.sin(2 * lat)
    LO, LA = np.meshgrid(lon, lat, indexing="ij")
    D = np.stack([-np.sin(LO) * np.cos(LA), np.cos(LO) * np.cos(LA), np.sin(LA)], -1).reshape(-1, 3)
    u, v = (LO.ravel() / (2 * math.pi) + 0.5), (LA.ravel() / math.pi + 0.5)
    im = _img("moon_height.jpg", True)
    W, H = im.size
    px = np.empty(W * H * 4, np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(H, W, 4)[..., 0]
    fu, fv = u * W - 0.5, np.clip(v * H - 0.5, 0, H - 1.001)
    a, b = np.floor(fu).astype(int), np.floor(fv).astype(int)
    du, dv = fu - a, fv - b
    hm = ((px[b, a % W] * (1 - du) + px[b, (a + 1) % W] * du) * (1 - dv) +
          (px[b + 1, a % W] * (1 - du) + px[b + 1, (a + 1) % W] * du) * dv)
    hf, cav = np.zeros(len(D)), np.ones(len(D))
    p = params(o)
    fi = np.nonzero((D[:, 1] > 0.02) & (np.abs(D[:, 0]) < 0.86))[0]
    if "plain" not in o:
        hf[fi], cav[fi] = _face(D[fi, 0], D[fi, 2], D[fi, 1], p)
    base = 1 + 0.055 * (hm - hm.mean()) * np.clip((1.35 - np.abs(LA.ravel())) / 0.3, 0, 1) + _craters(D, 11 if "mom" in o else 3, keep=_on_face)
    V = D * (base + hf)[:, None] * rad
    F = _grid_faces(nu, nv, True)
    uv = np.stack([u, v], 1)
    paint = None
    if "mom" in o:
        paint = _makeup(D[fi])
    ob = _mesh(k, "moon_head", V, F, rock_mat(glow=glow, tint=(1.0, 0.93, 0.90) if "mom" in o else (1.0, 0.97, 0.92)),
          uv, cav, loc)
    if "plain" in o:
        return
    n, er, eyes = 48, 0.215, []                                                       # eyeballs (they turn)
    th, ph = np.meshgrid(np.linspace(0, math.pi * 0.5, n), np.linspace(0, 2 * math.pi, n + 1), indexing="ij")
    P = np.stack([np.sin(th) * np.cos(ph), np.cos(th), np.sin(th) * np.sin(ph)], -1)
    P = P * (er * (1 + 0.04 * np.exp(-(th / 0.35) ** 2)))[..., None] * rad
    uv2 = np.stack([0.5 + 0.5 * np.sin(th) * np.cos(ph), 0.5 + 0.5 * np.sin(th) * np.sin(ph)], -1).reshape(-1, 2)
    for sx in (-1, 1):
        d0 = np.array([sx * EX, math.sqrt(1 - EX ** 2 - EZ ** 2), EZ]) * (1.0 - er - 0.040) * rad
        e = _mesh(k, "moon_eye", P.reshape(-1, 3), _grid_faces(n, n + 1, False)[:, ::-1], eye_mat(0 if "blue" in o else 1),
                  uv2, None, tuple(d0 + np.array(loc)))
        eyes.append((e, sx, tuple(e.location), tuple(d0)))
    st = dict(ob=ob, eyes=eyes, D=D[fi].astype(np.float32), base=base[fi].astype(np.float32), fi=fi, rad=rad,
              V=V.astype(np.float32), C=np.repeat(np.append(cav[:, None], 0 * cav[:, None] + 1, 1)[:, [0, 0, 0, 1]], 1, 0).astype(np.float32),
              start=p, last=dict(p), paint=paint)
    if paint is not None:
        st["last"]["amt"] = -1.0
        pose_face(st, p)
    HEADS[k.root.name] = st
    _gaze(st, p)


def _makeup(D):
    """Mom: red lips, blue eye shadow and pink cheeks painted on the rock."""
    ax, Z = np.abs(D[:, 0]), D[:, 2]
    c = np.ones((len(D), 3))

    def put(m, col):
        c[:] = c * (1 - m[:, None]) + c * np.array(col) * m[:, None]
    u = ax / 0.30
    mz = -0.42 + 0.35 * (ax ** 2 - 0.035)
    put(_st(1.0, 0.75, np.hypot(u, (Z - mz) / 0.105)), (1.9, 0.20, 0.28))
    put(0.85 * _st(1.0, 0.55, np.hypot((ax - EX) / 0.215, (Z - EZ - 0.10) / 0.10)), (0.55, 0.85, 1.9))
    put(0.55 * _st(1.0, 0.0, np.hypot((ax - 0.50) / 0.17, (Z + 0.12) / 0.14)), (1.8, 0.75, 0.85))
    return c


HEADS, HANDS, ANIMS = {}, {}, []


def _gaze(st, p):
    back = 0.085 * (1 - min(1.0, max(0.0, p["lid"]) / 0.3)) + 0.06 * (1 - p["amt"])     # sinks behind shut lids
    for e, sx, l0, d0 in st["eyes"]:
        e.location = tuple(l0[i] - d0[i] * back for i in range(3))
        x, z = p["lx"] * 0.42 + sx * 0.24, 0.13 + 0.05 * p["wide"] + p["lz"] * 0.30
        e.rotation_euler = (math.atan2(z, math.hypot(1, x)), 0, -math.atan2(x, 1))


def pose_face(st, p):
    """Re-sculpt the head for the numbers in p."""
    _gaze(st, p)
    if all(abs(p[q] - st["last"][q]) < 1e-4 for q in p if q not in ("lx", "lz")):
        return
    st["last"] = dict(p)
    D, fi, me = st["D"], st["fi"], st["ob"].data
    hf, cav = _face(D[:, 0], D[:, 2], D[:, 1], p)
    st["V"][fi] = D * ((st["base"] + hf) * st["rad"])[:, None]
    st["C"][fi, :3] = cav[:, None] * (st["paint"] if st["paint"] is not None else 1.0)
    me.vertices.foreach_set("co", st["V"].ravel())
    me.color_attributes["cav"].data.foreach_set("color", st["C"].ravel())
    me.update()


def animate(root, anim, fps):
    """anim: one dict per frame (face numbers, or roll for a hand). Applied by update()."""
    ANIMS.append((root.name, anim, fps))


def update(t):
    for name, anim, fps in ANIMS:
        x = min(max(t * fps, 0.0), len(anim) - 1.0)
        i = min(int(x), len(anim) - 1)
        a, b, u = anim[i], anim[min(i + 1, len(anim) - 1)], x - i
        p = {q: a[q] + (b[q] - a[q]) * u for q in a}
        if name in HEADS:
            pose_face(HEADS[name], {**HEADS[name]["start"], **p})
        elif name in HANDS:
            HANDS[name].rotation_euler = (0, math.radians(p.get("roll", 0.0)), 0)


# ------------------------------------------------------------------ hands (metaballs -> mesh + craters)
def _chain(P, rad, n=None):
    """Balls along a polyline: P [(x, y, z)], rad = radius at each point -> [(x, y, z, r)]."""
    out = []
    for (a, b, ra, rb) in zip(P[:-1], P[1:], rad[:-1], rad[1:]):
        a, b = np.array(a, float), np.array(b, float)
        m = n or max(2, int(np.linalg.norm(b - a) / (0.45 * min(ra, rb))))
        for i in range(m):
            t = i / m
            out.append((*(a + (b - a) * t), ra + (rb - ra) * t))
    return out + [(*P[-1], rad[-1])]


def hand_balls(M, s=1.0, pose="open", side=1):
    """A hand in local space: wrist at 0, fingers along +z, palm faces +y, thumb towards side*+x. M: 4x4 placement."""
    B = []
    for ix, x in enumerate((-0.95, -0.32, 0.32, 0.95)):                              # palm
        B += _chain([(x * 0.62, 0, 0.1), (x, 0, 1.3), (x * 1.05, 0, 2.5)], [0.52, 0.56, 0.50])
    L = (1.75, 2.25, 2.45, 2.2)                                                       # little finger .. index
    curl = {"open": 10, "cup": 24, "grab": 50, "relax": 28}[pose]
    for i, (x, l) in enumerate(zip((-1.05, -0.36, 0.36, 1.05), L)):
        p, a, pts, rs = np.array([x, 0.0, 2.6]), 0.0, [], []
        sp = math.radians((x / 1.05) * (9 if pose == "open" else 4))
        pts.append(tuple(p)); rs.append(0.46)
        for seg, f in enumerate((0.46, 0.31, 0.23)):
            a += math.radians(curl * (0.8 if seg == 0 else 1.0))
            p = p + l * f * np.array([math.sin(sp) * math.cos(a), math.sin(a), math.cos(sp) * math.cos(a)])
            pts.append(tuple(p)); rs.append((0.43, 0.38, 0.31)[seg])
        B += _chain(pts, rs)
        for q, r in zip(pts[:-1], (0.50, 0.47, 0.42)):                                # knuckles
            B.append((q[0], q[1] - 0.06, q[2], r))
    c = math.radians({"open": 5, "cup": 35, "grab": 70, "relax": 40}[pose])
    t = [(0.85, 0.1, 0.6), (1.55, 0.25 + 0.4 * math.sin(c), 1.25), (2.15 - 0.5 * math.sin(c), 0.3 + 1.1 * math.sin(c), 2.0),
         (2.5 - 1.0 * math.sin(c), 0.35 + 1.8 * math.sin(c), 2.75)]
    B += _chain(t, [0.6, 0.56, 0.47, 0.36])
    out = []
    for (x, y, z, r) in B:
        q = M @ np.array([x * side * s, y * s, z * s, 1.0])
        out.append((q[0], q[1], q[2], r * s))
    return out


def frame(at, up, palm):
    """4x4 with local z = up (fingers), local y = palm normal."""
    z = np.array(up, float) / np.linalg.norm(up)
    y = np.array(palm, float)
    y = y - z * (y @ z)
    y /= np.linalg.norm(y)
    M = np.eye(4)
    M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = np.cross(y, z), y, z, at
    return M


_COUNT = [0]


def _rock(k, name, balls, res, seed, n_craters, rmax, glow=0.35, box_mat=True):
    _COUNT[0] += 1
    mb = bpy.data.metaballs.new("mm%s_%d_" % (chr(97 + _COUNT[0] % 26), _COUNT[0]))
    mb.resolution = mb.render_resolution = res
    mb.threshold = 0.6
    for (x, y, z, r) in balls:
        e = mb.elements.new()
        e.co, e.radius, e.stiffness = (x, y, z), r * 1.45, 2.0
    ob = bpy.data.objects.new(mb.name, mb)
    bpy.context.scene.collection.objects.link(ob)
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bpy.data.objects.remove(ob)
    bpy.data.metaballs.remove(mb)
    n = len(me.vertices)
    V, Nm = np.empty(n * 3, np.float32), np.empty(n * 3, np.float32)
    me.vertices.foreach_get("co", V)
    me.vertices.foreach_get("normal", Nm)
    V, Nm = V.reshape(-1, 3), Nm.reshape(-1, 3)
    rg = np.random.default_rng(seed)
    h, cav = np.zeros(n), np.ones(n)
    for i in rg.integers(0, n, n_craters):
        r = min(rmax, rmax * 0.16 * (1 - rg.random()) ** -0.6)
        d = np.linalg.norm(V - V[i], axis=1) / r
        s = (d < 2.2) & (Nm @ Nm[i] > 0.2)
        q = d[s]
        h[s] += r * np.where(q < 1, 0.22 * (q ** 2 - 1) + 0.08, 0.08 * np.exp(-((q - 1) / 0.32) ** 2))
        cav[s] *= 1 - 0.22 * np.exp(-(q / 0.75) ** 4)
    for f, amp in ((0.35, 0.10), (0.9, 0.05), (2.3, 0.022)):                          # lumpy stone
        ph = rg.uniform(0, 6, 3)
        w = np.sin(V[:, 0] * f * 2.1 + ph[0] + 1.7 * np.sin(V[:, 2] * f * 1.3)) * np.sin(V[:, 1] * f * 1.9 + ph[1]) * \
            np.sin(V[:, 2] * f * 2.3 + ph[2] + 1.3 * np.sin(V[:, 0] * f))
        h += amp * rmax * w
    V = V + Nm * h[:, None]
    me.vertices.foreach_set("co", V.astype(np.float32).ravel())
    me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
    c = np.ones((n, 4), np.float32)
    c[:, :3] = cav[:, None] * 0.92
    me.color_attributes.new("cav", "FLOAT_COLOR", "POINT").data.foreach_set("color", c.ravel())
    me.update()
    me.materials.clear()
    me.materials.append(rock_mat(box=True, glow=glow, tint=(0.60, 0.585, 0.56)))
    o2 = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o2)
    o2.parent = k.root
    return o2


def moonhand(k, o):
    side = -1 if "left" in o else 1
    if "palm" in o:                                                                    # lying palm up, fingers to +y
        B = hand_balls(frame((0, -2.6, 0.9), (0, 1, 0.02), (0, 0, 1)), 1.0, "cup", side)
        w = [(0, -2.6, 0.9), (0, -3.5, 0.85)]
    elif "reach" in o:                                                                  # reaching down, palm to the camera
        B = hand_balls(frame((0, 0, 6.2), (0, 0.10, -1), (0, 1, 0)), 1.0, "relax", -side)
        w = [(0, 0, 6.2), (0, 0, 7.0)]
    elif "grab" in o:
        B = hand_balls(frame((0, 0, 5.3), (0, 0.06, -1), (0, 1, 0)), 1.0, "grab", -side)
        w = [(0, 0, 5.3), (0, 0, 6.2)]
    else:
        B = hand_balls(frame((0, 0, 1.3), (0, 0.02, 1), (0, 1, 0)), 1.0, "open", side)
        w = [(0, 0, 1.3), (0, 0, 0.6)]
    B += _chain(w, [0.98, 0.8])
    HANDS[k.root.name] = _rock(k, "moon_hand", B, 0.12, 9, 420, 0.42, glow=0.35)


def make(k, style, o):
    if style == "moon":
        head(k, o)
    else:
        globals()[style](k, o)
