"""Models for "The Claw" (2026-12-30), drawn with town_kit.Mesh. Creature styles (plan "turkeys"; face +y, base z 0):

  claw      chrome claw on a cable, one glowing eye. Origin = where a held person stands; scale 1 holds one person.
            Animated: open 0..1, eye lx/lz/lid, sway, shake (tools/claw_anim.py)
  clawbaby  giant toddler, bust up, about 11 tall at scale 1; animated eyes, lids, mouth ("clawbaby:coin" holds a coin)
  clawcan   trash can costume (person stands inside, face over the rim)
  clawpost  blue street mailbox, hollow, with an open slot at face height
"""
import math
import random

import bpy
from mathutils import Vector

import sets as S
import town_kit as T

STYLES = ("claw", "clawbaby", "clawcan", "clawpost")
RIGS, ANIMS = {}, []


def _empty(name, parent, loc=(0, 0, 0)):
    e = S._link(bpy.data.objects.new(name, None))
    e.parent, e.location = parent, loc
    return e


def sweep(M, pts, hw, th, color, kind="chrome", ring=16):
    """Rounded flat bar along a curve in the local x-z plane; hw = half width along y, th = half thickness (lists)."""
    vs, fs, n = [], [], len(pts)
    f = lambda v: math.copysign(abs(v) ** .55, v)
    for i, (x, z) in enumerate(pts):
        a, b = pts[max(0, i - 1)], pts[min(n - 1, i + 1)]
        d = Vector((b[0] - a[0], 0, b[1] - a[1])).normalized()
        nn = Vector((d.z, 0, -d.x))
        for k in range(ring):
            q = 6.2832 * k / ring
            vs.append(Vector((x, 0, z)) + nn * f(math.cos(q)) * th[i] + Vector((0, 1, 0)) * f(math.sin(q)) * hw[i])
    for i in range(n - 1):
        for k in range(ring):
            k2 = (k + 1) % ring
            fs.append((i * ring + k, i * ring + k2, (i + 1) * ring + k2, (i + 1) * ring + k))
    fs += [tuple(reversed(range(ring))), tuple(range((n - 1) * ring, n * ring))]
    M.poly(vs, fs, color, kind, True)


def _bez(P, n):
    out = []
    for i in range(n + 1):
        q = [Vector(p) for p in P]
        while len(q) > 1:
            q = [a.lerp(b, i / n) for a, b in zip(q, q[1:])]
        out.append((q[0].x, q[0].y))
    return out


HUB = 9.6


def claw(k, opts):
    root = k.root
    swing = _empty("cl_swing", root, (0, 0, 60))
    M = T.Mesh("cl_hub")
    M.at(0, 0, HUB - 60)
    red, steel, dark = "#e0202c", "#e9eef4", "#2a2e37"
    M.lathe([(.9, -1.5), (1.5, -1.42), (1.75, -1.2), (1.75, -1.0)], (0, 0, 0), steel, "chrome", 40)
    M.lathe([(2.0, -1.0), (2.35, -.85), (2.45, -.4), (2.45, .5), (2.3, .9), (2.0, 1.02)], (0, 0, 0), red, "gloss", 48)
    for z in (-.62, .72):
        M.lathe([(2.4, -.1), (2.56, -.06), (2.56, .06), (2.4, .1)], (0, 0, z), steel, "chrome", 48)
    M.lathe([(2.0, 1.0), (1.95, 1.3), (1.6, 1.85), (1.05, 2.2), (.8, 2.3), (.8, 2.9), (1.0, 3.0), (1.0, 3.3), (.6, 3.45)], (0, 0, 0), steel, "chrome", 40)
    M.lathe([(1.02, 0), (1.06, .05), (1.06, .22), (1.02, .27)], (0, 0, 2.45), "#ffcf33", "gloss", 32)
    for i in range(16):                                                   # bulbs round the red band
        a = 6.2832 * (i + .5) / 16
        if abs(math.sin(a) - 1) < .12:
            continue
        M.ball((2.47 * math.cos(a), 2.47 * math.sin(a), .05), .17, "#ffe9a0", "glow2.5", n=6)
    for i in range(8):
        a = 6.2832 * i / 8
        M.cyl((1.55 * math.cos(a), 1.55 * math.sin(a), 1.7), (1.62 * math.cos(a), 1.62 * math.sin(a), 1.95), .13, color=dark, kind="metal", sides=6)
    for i in range(3):                                                    # cable: three twisted strands + collar
        pts = [(.17 * math.cos(z * 1.5 + i * 2.094), .17 * math.sin(z * 1.5 + i * 2.094), 3.3 + z * .55) for z in range(0, 34 if "short" in opts else 210)]
        for a, b in zip(pts, pts[1:]):
            M.cyl(a, b, .17, color="#8b929c", kind="metal", sides=6, caps=False)
    M.lathe([(.55, 0), (.55, .5), (.4, .8), (.32, 1.6)], (0, 0, 3.4), dark, "metal", 16)
    M.push(0, 2.2, .05, pitch=-90)                                        # eye socket
    M.lathe([(1.22, 0), (1.3, .25), (1.24, .5), (1.05, .56), (1.0, .3)], (0, 0, 0), steel, "chrome", 40)
    M.pop()
    M.build(swing)
    eye = _empty("cl_eye", swing, (0, 1.95, HUB - 60 + .05))
    E = T.Mesh("cl_eyeball")
    E.ball((0, 0, 0), .98, "#10141d", "gloss", n=20)
    E.push(0, 0, 0, pitch=-90)
    for r, z, c, g in ((.62, .80, "#ff3b1f", "glow1.6"), (.5, .875, "#ff9a1f", "glow2.2"), (.27, .955, "#1a0505", "gloss")):
        E.lathe([(r, z - .06), (r, z), (r * .5, z + .035), (.01, z + .05)], (0, 0, 0), c, g, 32)
    E.pop()
    E.ball((-.3, .92, .3), .1, "#ffffff", "glow2", n=6)
    E.build(eye)
    lids = []
    for s in (1, -1):                                                     # two red half shells close over the lens
        lid = _empty("cl_lid", swing, (0, 1.95, HUB - 60 + .05))
        L = T.Mesh("cl_lidm")
        L.poly(*_shell(1.08, 90, s), red, "gloss", True)
        L.build(lid)
        lids.append((lid, s))
    fingers = []
    for i in range(4):
        a = math.radians(45 + 90 * i)
        arm = _empty("cl_arm", swing, (1.9 * math.cos(a), 1.9 * math.sin(a), HUB - 60 - .75))
        arm.rotation_euler = (0, 0, a)
        fg = _empty("cl_finger", arm)
        F = T.Mesh("cl_fingerm")
        up = _bez([(0, 0), (1.6, .1), (2.6, -.9), (2.75, -2.7)], 12)
        lo = _bez([(2.75, -2.7), (2.95, -6.0), (2.2, -8.2), (-.7, -8.95)], 20)
        sweep(F, up, [.62 - .12 * j / 12 for j in range(13)], [.3] * 13, steel)
        sweep(F, lo, [.52 + .3 * math.sin(math.pi * j / 20) if j < 17 else .55 - .12 * (j - 16) + .1 for j in range(21)], [.27 - .17 * j / 20 for j in range(21)], steel)
        sweep(F, _bez([(2.62, -3.6), (2.75, -5.8), (2.2, -7.2), (1.0, -8.0)], 12), [.3] * 13, [.2] * 13, "#16181e", "cloth")      # rubber grip
        for (x, z, r) in ((0, 0, .62), (2.75, -2.7, .55)):
            F.cyl((x, -.78, z), (x, .78, z), r, color=red, kind="gloss", sides=24)
            for s in (-1, 1):
                F.cyl((x, s * .78, z), (x, s * .92, z), r * .5, color=steel, kind="chrome", sides=6)
        F.cyl((.35, 0, -1.0), (1.5, 0, -1.75), .2, color=dark, kind="metal", sides=12)                                             # piston
        F.cyl((1.5, 0, -1.75), (2.5, 0, -2.45), .12, color=steel, kind="chrome", sides=12)
        F.build(fg)
        fingers.append(fg)
    RIGS[root.name] = dict(kind="claw", swing=swing, eye=eye, lids=lids, fingers=fingers)
    pose(root.name, dict(open=0.0 if "shut" in opts else 1.0))


def _shell(r, deg, s=1, n=20, m=10):
    """Part of a sphere from the equator (z 0) up over the front (+y): an eyelid. -> verts, faces"""
    vs, fs = [], []
    for j in range(m + 1):
        for i in range(n + 1):
            th, ph = math.pi * i / n, math.radians(deg) * j / m
            vs.append((r * math.cos(th), r * math.sin(th) * math.cos(ph), s * r * math.sin(th) * math.sin(ph)))
    for j in range(m):
        for i in range(n):
            q = (j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i)
            fs.append(q if s < 0 else tuple(reversed(q)))
    return vs, fs


# ------------------------------------------------------------------ baby
def skin(name, balls, color, parent, res=.16, rough=.5):
    """Smooth sculpted shape from balls (x, y, z, r[, sx, sy, sz])."""
    mb = bpy.data.metaballs.new(name + "_mb")
    mb.resolution = mb.render_resolution = res
    mb.threshold = .1
    ob = S._link(bpy.data.objects.new(name + "_mb", mb))
    for b in balls:
        e = mb.elements.new(type="ELLIPSOID")
        e.co = b[:3]
        e.radius = b[3] * 1.35
        e.stiffness = 3.0
        e.size_x, e.size_y, e.size_z = b[4:7] if len(b) > 4 else (1, 1, 1)
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bpy.data.objects.remove(ob)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.materials.clear()
    m = S.mat(name, color, rough, 0.0, .3)
    b_ = m.node_tree.nodes["Principled BSDF"]
    b_.inputs["Emission Color"].default_value = S.hexcol(color)
    b_.inputs["Emission Strength"].default_value = .08
    me.materials.append(m)
    o = S._link(bpy.data.objects.new(name, me))
    o.parent = parent
    return o


def baby(k, opts):
    r = k.root
    sk, hair = "#ffcfae", "#8a5a2c"
    head = _empty("bb_head", r, (0, 0, 7.2))
    face = skin("bb_skin", [(0, 0, .5, 3.1, 1.08, 1.0, .98), (-1.5, .9, -.95, 1.55), (1.5, .9, -.95, 1.55), (0, .9, -1.6, 1.5, 1.2, .9, .7),
                     (0, -.6, 1.7, 2.7, 1.1, 1, .9), (3.05, -.1, -.1, .62, .5, .8, 1.1), (-3.05, -.1, -.1, .62, .5, .8, 1.1)], sk, head)
    sx_, sy_, sz_ = 6.9 / face.dimensions.x, 6.3 / face.dimensions.y, 6.9 / face.dimensions.z
    for v in face.data.vertices:
        v.co = (v.co.x * sx_, v.co.y * sy_, v.co.z * sz_)

    def front(x, z):                                                      # skin surface at (x, z), looking from +y
        hit, p, _n, _i = face.ray_cast((x, 20, z), (0, -1, 0))
        return p.y if hit else 2.0

    def out(d):                                                           # skin surface in direction d from the skull centre
        o = Vector((0, -.2, .6))
        hit, p, n, _i = face.ray_cast(o + d * 20, -d)
        return (p, n) if hit else (o + d * 3, d)
    skin("bb_nose", [(0, 0, 0, .42, 1.15, .8, .85)], "#ffbf9d", head, .06).location = (0, front(0, -.25) + .02, -.25)
    M = T.Mesh("bb_face")
    for s in (-1, 1):
        rad = [i / 7 * .95 for i in range(8)]                              # soft blush painted on the skin
        P2 = lambda q, a: (s * 1.95 + q * math.cos(a), front(s * 1.95 + q * math.cos(a), -.95 + q * .85 * math.sin(a)) + .025 * (1 - q), -.95 + q * .85 * math.sin(a))
        for i in range(7):
            for j in range(24):
                a, c = 6.2832 * j / 24, 6.2832 * (j + 1) / 24
                f = 1 - (i / 6) ** 1.6
                col = tuple(u + (v - u) * f for u, v in zip(S.hexcol(sk)[:3], S.hexcol("#ff9c8c")[:3]))
                M.poly([P2(rad[i], a), P2(rad[i + 1], a), P2(rad[i + 1], c), P2(rad[i], c)], [(3, 2, 1, 0), (0, 1, 2, 3)][:1] if s > 0 else [(3, 2, 1, 0)], col, "cloth", True)
    M.build(head)
    H = T.Mesh("bb_hair")
    rng = random.Random(4)
    P = lambda t, q: out(Vector((math.sin(t) * math.cos(q), math.sin(t) * math.sin(q), math.cos(t))))
    for i in range(700):                                                  # fine baby hair, whirling from the crown
        a, f = rng.uniform(0, 6.283), rng.uniform(0, 1) ** .6
        th = .12 + f * 1.05
        if math.sin(a) > -.2 and th > .82:
            th = .82 - rng.random() * .1
        (A, up), (B, _), (C, _) = P(th, a), P(th + .13, a + .16), P(th + .25, a + .34)
        d = (B - A).cross(up).normalized() * .13
        up = up * .07
        A = A + up * .3
        H.poly([A - d, A + d, B + d + up, C + up * .6, B - d + up], [(0, 1, 2, 3, 4)], T.shade(hair, rng.uniform(.8, 1.25)), "leaf", True, 0, [tuple(up.normalized())] * 5)
    top = out(Vector((0, .1, 1)))[0].z - .1
    curl = [(.1 + .5 * t * math.cos(t * 5.2), .35 + .15 * t, top + t * 1.35 - .25 * t * t) for t in [i / 24 * 1.45 for i in range(25)]]
    for i, (a, b) in enumerate(zip(curl, curl[1:])):
        H.cyl(a, b, .24 * (1 - i / 26), .24 * (1 - (i + 1) / 26), hair, "gloss", 10, caps=False)
    H.build(head)
    eyes, lids = [], []
    for s in (-1, 1):
        e = _empty("bb_eye", head, (s * 1.12, front(s * 1.12, .45) - .3, .45))
        E = T.Mesh("bb_eyem")
        E.ball((0, 0, 0), .78, "#fdfdfb", "gloss", n=20)
        E.push(0, 0, 0, pitch=-90)
        for rr, z, c in ((.64, .79, "#1f3f6b"), (.58, .797, "#3f8fe0"), (.46, .803, "#7cc0ff"), (.40, .81, "#0b0d12")):    # caps that follow the eyeball
            E.lathe([(rr * k, math.sqrt(z * z - rr * rr * k * k)) for k in (1, .8, .6, .4, .2, .01)], (0, 0, 0), c, "gloss", 32)
        E.pop()
        E.ball((-.19, .76, .22), .15, "#ffffff", "glow2", n=6)
        E.ball((.16, .79, -.16), .07, "#ffffff", "glow1.5", n=6)
        E.build(e)
        eyes.append(e)
        l = _empty("bb_lid", head, (s * 1.12, front(s * 1.12, .45) - .32, .45))
        L = T.Mesh("bb_lidm")
        L.poly(*_shell(.86, 112), "#ffc6a3", "cloth", True)
        for i in range(7):                                                # lashes
            th = math.pi * (i + 1.5) / 9
            A = Vector((.87 * math.cos(th), .87 * math.sin(th), 0))
            L.cyl(A, A * 1.22 + Vector((0, 0, .12)), .035, .008, "#4a2f1b", "paint", 5)
        L.build(l)
        lids.append(l)
        B = T.Mesh("bb_brow")
        B.tube([(s * (.7 + q * .22), front(s * (.7 + q * .22), 1.7) + .02, 1.62 + .16 * math.sin(math.pi * q / 4)) for q in range(5)], .1, "#a9743f", "cloth", 8)
        B.build(head)
    mouth = _empty("bb_mouth", head, (0, front(0, -1.6) + .06, -1.45))
    Q = T.Mesh("bb_mouthm")
    ring = [(math.cos(6.2832 * i / 32), math.sin(6.2832 * i / 32)) for i in range(32)]
    lip = lambda x, z: (x * .95, .1 - .22 * x * x, z * (.62 if z < 0 else .16) + .3 * x * x)
    Q.poly([lip(x, z) for x, z in ring], [tuple(range(32))], "#7a1f2b", "paint")
    Q.tube([lip(x, z) for x, z in ring] + [lip(*ring[0])], .1, "#e98a80", "cloth", 8)
    Q.ball((0, .05, -.38), .42, "#ff7a86", "gloss", (1.1, .35, .55), n=10)
    for x in (-.18, .18):
        Q.box((x, .1, .0), (.3, .16, .3), "#ffffff", "gloss", .06)
    Q.build(mouth)
    B = T.Mesh("bb_body")
    B.lathe([(2.6, -1.0), (3.0, .4), (3.0, 1.8), (2.65, 3.2), (1.7, 4.3), (1.2, 4.7)], (0, 0, 0), "#7cc8f0", "cloth", 40)
    for z, rr in ((.2, 3.02), (1.3, 3.07), (2.4, 2.93), (3.35, 2.55)):
        B.lathe([(rr - .05, -.2), (rr + .03, -.16), (rr + .02, .16), (rr - .09, .2)], (0, 0, z), "#ffffff", "cloth", 40)
    B.lathe([(1.35, 0), (1.75, .1), (1.72, .4), (1.2, .5)], (0, 0, 4.25), "#ffffff", "cloth", 32)
    B.build(r)
    for s in (-1, 1):
        coin = "coin" in opts and s < 0
        el, hd = ((s * 3.9, 1.6, 2.3), (s * 3.2, 4.0, 4.6)) if coin else ((s * 3.9, 1.0, 1.7), (s * 2.9, 3.6, .9))
        el, hd = Vector(el), Vector(hd)
        w = el.lerp(hd, .5)
        A = T.Mesh("bb_sleeve")
        A.cyl((s * 2.2, 0, 3.0), el, 1.15, 1.0, "#7cc8f0", "cloth", 24)
        A.ball((s * 2.2, 0, 3.0), 1.15, "#7cc8f0", "cloth")
        A.ball(el, 1.0, "#7cc8f0", "cloth")
        A.cyl(el, w, 1.0, .85, "#7cc8f0", "cloth", 24)
        A.cyl(w, el.lerp(hd, .6), .98, .98, "#ffffff", "cloth", 24)
        A.build(r)
        hx, hy, hz = hd
        b = [(*el.lerp(hd, .62), .72), (hx, hy, hz, .85), (hx - s * .25, hy + .1, hz + .15, .7)]
        for j in range(4):
            q = -.55 + j * .38
            b += [(hx + s * q * .9, hy + .55, hz + .55 - abs(q) * .2, .33), (hx + s * q * .95, hy + .95, hz + (.85 if coin else .35), .3), (hx + s * q * .9, hy + (1.05 if coin else 1.2), hz + (1.2 if coin else 0), .27)]
        b += [(hx - s * .85, hy + .35, hz + .1, .36), (hx - s * 1.1, hy + .8, hz + .35, .32)]
        skin("bb_hand", b, sk, r, .11)
        if coin:
            c = _empty("bb_coin", r, (hx - s * .1, hy + 1.35, hz + 2.1))
            CO = T.Mesh("bb_coinm")
            coin_mesh(CO, 1.45)
            CO.build(c)
    RIGS[r.name] = dict(kind="baby", eyes=eyes, lids=lids, mouth=mouth, head=head)
    pose(r.name, {})


def coin_mesh(M, r):
    """Gold coin standing up, facing +y, with a star."""
    M.push(0, 0, 0, pitch=-90)
    M.lathe([(r * .97, -.14 * r), (r, -.1 * r), (r, .1 * r), (r * .97, .14 * r), (r * .84, .14 * r), (r * .82, .08 * r), (.01, .08 * r)], (0, 0, 0), "#ffc531", "metal", 48)
    pts = [(r * (.62 if i % 2 == 0 else .27) * math.sin(6.2832 * i / 10), r * (.62 if i % 2 == 0 else .27) * math.cos(6.2832 * i / 10)) for i in range(10)]
    M.poly([(x, -y, .15 * r) for x, y in pts] + [(x, -y, .05 * r) for x, y in pts] + [(0, 0, .2 * r)],
           [(i, 20, (i + 1) % 10) for i in range(10)] + [(i, (i + 1) % 10, 10 + (i + 1) % 10, 10 + i) for i in range(10)], "#ffe07a", "metal")
    M.pop()


# ------------------------------------------------------------------ costumes and street props that hold a person
def can(k, opts):
    M = T.Mesh("cl_can")
    n, vs, fs = 72, [], []
    rows = [(2.05, .15), (2.1, .3), (2.2, 1.2), (2.28, 2.2), (2.36, 3.3)]
    for r, z in rows:                                                     # fluted steel wall, open at the top
        for i in range(n):
            a = 6.2832 * i / n
            q = r + (.09 if (i // 2) % 2 and .2 < z < 3.2 else 0)
            vs.append((q * math.cos(a), q * math.sin(a), z))
    for j in range(len(rows) - 1):
        for i in range(n):
            fs.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    M.poly(vs, fs, "#9aa3ad", "metal")
    for z, r in ((.15, 2.12), (1.7, 2.32), (3.3, 2.42)):                 # rolled rims (open rings, not discs)
        M.tube([(r * math.cos(6.2832 * i / 48), r * math.sin(6.2832 * i / 48), z) for i in range(49)], .1, "#c3cad2", "metal", 8)
    for s in (-1, 1):
        M.tube([(s * 2.35, -.55, 2.6), (s * 2.75, -.5, 2.65), (s * 2.8, 0, 2.35), (s * 2.75, .5, 2.65), (s * 2.35, .55, 2.6)], .1, "#c3cad2", "metal", 8)
    for i in range(3):                                                    # banana peel over the rim
        a = 1.0 + i * .28
        x, y = 2.35 * math.cos(a), 2.35 * math.sin(a)
        M.tube([(x * .9, y * .9, 3.5), (x * 1.07, y * 1.07, 3.38), (x * 1.12, y * 1.12, 2.9 - .2 * (i % 2)), (x * 1.09, y * 1.09, 2.45)], .14, "#ffd62e", "gloss", 8)
    M.ball((-1.6, 1.7, 3.5), .3, "#d3313c", "gloss", n=10)
    M.build(k.root)


def post(k, opts):
    M = T.Mesh("cl_post")
    b, w = "#1f5fc4", 2.55
    for sx in (-1, 1):
        for sy in (-1, 1):
            M.box((sx * (w - .35), sy * 1.55, .35), (.5, .5, .7), "#16181e", "metal")
    M.box((0, 1.95, 2.0), (2 * w, .2, 2.8), b, "gloss", .06)             # front below the slot
    for s in (-1, 1):                                                     # side plates with a round top
        n = 14
        prof = [(-2.05, .6), (2.05, .6)] + [(2.05 * math.cos(math.pi * i / n), 5.2 + 2.05 * math.sin(math.pi * i / n)) for i in range(n + 1)]
        m = len(prof)
        f, g = tuple(range(m)), tuple(range(m, 2 * m))
        M.poly([(s * w, y, z) for y, z in prof] + [(s * (w - .2), y, z) for y, z in prof], [f if s > 0 else f[::-1], g[::-1] if s > 0 else g], b, "gloss")
        M.box((s * (w - .1), 2.02, 3.0), (.3, .16, 4.8), "#3b7be0", "gloss", .05)
    M.box((0, -2.0, 3.0), (2 * w, .15, 4.8), "#0c1c3c", "paint")
    a0, n = 40, 16                                                        # rounded roof from the slot over to the back
    p = lambda q, r, x: (x, r * math.cos(q), 5.2 + r * math.sin(q))
    for i in range(n):
        a, c = math.radians(a0 + (180 - a0) * i / n), math.radians(a0 + (180 - a0) * (i + 1) / n)
        M.poly([p(a, 2.1, -w), p(a, 2.1, w), p(c, 2.1, w), p(c, 2.1, -w)], [(0, 1, 2, 3)], b, "gloss", True)
        M.poly([p(a, 1.95, -w), p(a, 1.95, w), p(c, 1.95, w), p(c, 1.95, -w)], [(3, 2, 1, 0)], "#0c1c3c", "paint", True)
    M.box((0, 1.62, 6.55), (2 * w + .1, .3, .22), "#3b7be0", "gloss", .06)
    M.box((0, 2.0, 3.4), (2 * w + .1, .35, .22), "#3b7be0", "gloss", .06)
    M.tube([(-1.1, 2.1, 3.3), (-1.1, 2.4, 3.15), (1.1, 2.4, 3.15), (1.1, 2.1, 3.3)], .08, "#cfd4da", "metal", 8)
    M.push(0, 0, -.55)
    M.box((0, 2.08, 2.5), (3.4, .06, 1.7), "#f4f4f0", "paint", .02)
    for x0, z0, x1, z1 in ((-1.1, 3.1, 0, 2.4), (1.1, 3.1, 0, 2.4), (-1.1, 1.9, -.25, 2.55), (1.1, 1.9, .25, 2.55), (-1.1, 3.1, 1.1, 3.1), (-1.1, 1.9, 1.1, 1.9), (-1.1, 1.9, -1.1, 3.1), (1.1, 1.9, 1.1, 3.1)):
        M.cyl((x0, 2.13, z0), (x1, 2.13, z1), .05, color=b, kind="paint", sides=5)
    M.pop()
    M.build(k.root)


# ------------------------------------------------------------------ rig
def make(k, style, opts):
    dict(claw=claw, clawbaby=baby, clawcan=can, clawpost=post)[style](k, [o for o in opts if o])


def pose(name, p):
    R = RIGS[name]
    if R["kind"] == "claw":
        for f in R["fingers"]:
            f.rotation_euler = (0, math.radians(-30 * p.get("open", 0.0) + p.get("grip", 0.0)), 0)
        R["swing"].rotation_euler = (math.radians(p.get("swx", 0)), math.radians(p.get("swy", 0)), math.radians(p.get("turn", 0)))
        R["eye"].rotation_euler = (math.radians(32 * p.get("lz", 0)), 0, math.radians(-32 * p.get("lx", 0)))
        for l, s in R["lids"]:
            l.rotation_euler = (math.radians(s * (2 + 72 * p.get("lid", 1.0))), 0, 0)
    else:
        for e in R["eyes"]:
            e.rotation_euler = (math.radians(28 * p.get("lz", 0)), 0, math.radians(-28 * p.get("lx", 0)))
        for l in R["lids"]:
            l.rotation_euler = (math.radians(-38 + 72 * p.get("lid", 1.0)), 0, 0)
        op, sm = p.get("op", .35), p.get("smile", .6)
        R["mouth"].scale = (.75 + .35 * sm, 1, max(.12, .25 + 1.0 * op))
        R["head"].rotation_euler = (math.radians(p.get("nod", 0)), math.radians(p.get("tilt", 0)), math.radians(p.get("yaw", 0)))


def animate(root, anim, fps):
    ANIMS.append((root.name, anim, fps))


def update(t):
    for name, anim, fps in ANIMS:
        x = min(max(t * fps, 0.0), len(anim) - 1.0)
        i = min(int(x), len(anim) - 1)
        a, b, u = anim[i], anim[min(i + 1, len(anim) - 1)], x - i
        if name in RIGS:
            pose(name, {q: a[q] + (b[q] - a[q]) * u for q in a})
