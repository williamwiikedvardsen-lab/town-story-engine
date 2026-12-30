"""Models for "She Never SMILES" (2026-12-30), drawn with town_kit.Mesh. Creature styles (plan "turkeys"; face +y, base z 0):

  fairy     the creepy Tooth Fairy, about 13 tall at scale 1, floating; mouth sewn shut until op > 0.
            "fairy:grin" wears the false teeth (animated "sm" 0..1). Arms, fingers, wings, head, eyes: tools/fairy_anim.py
  fairyarm  one long bony arm with its hand reaching out from the origin toward +y (through a window)
  fairyjar  glass jar that holds one kid; "burst" 0..1 lets it fly apart
  fairyteeth  Grandpa's false teeth on two little feet, chattering ("op", "hop")
"""
import math
import random

import bpy
from mathutils import Vector

import sets as S
import town_kit as T
from claw_kit import _empty, _shell, skin

STYLES = ("fairy", "fairyarm", "fairyjar", "fairyteeth")
RIGS, ANIMS = {}, []
SKIN, BONE, GUM = "#a9a7bd", "#f3ead0", "#d9707f"


def _ring(z, hw, hd, n=20, e=.6):
    f = lambda v: math.copysign(abs(v) ** e, v)
    return [(hw * f(math.cos(6.2832 * i / n)), hd * f(math.sin(6.2832 * i / n)), z) for i in range(n)]


def _loft(M, rings, col, kind="gloss", caps=True):
    n = len(rings[0])
    vs = [p for r in rings for p in r]
    fs = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(rings) - 1) for i in range(n)]
    if caps:
        fs += [tuple(reversed(range(n))), tuple(range((len(rings) - 1) * n, len(rings) * n))]
    M.poly(vs, fs, col, kind, True)


def tooth(M, x, y, z, s=1.0, col=BONE, roots=True, yaw=0, pitch=0, roll=0, kind="gloss"):
    """A molar: crown about 1 wide and 1 tall above z, two roots below."""
    M.push(x, y, z, yaw=yaw, pitch=pitch, roll=roll, scale=s)
    _loft(M, [_ring(q, w, d) for q, w, d in ((0, .36, .30), (.12, .41, .35), (.4, .49, .42), (.68, .52, .45), (.86, .49, .42), (.95, .40, .34), (.97, .2, .17))], col, kind)
    for i in (-1, 1):
        for j in (-1, 1):
            M.ball((i * .23, j * .19, .86), .235, col, kind, (1, .95, .75), n=8)
        if roots:
            M.cyl((i * .19, 0, .08), (i * .25, 0, -.55), .19, .045, T.shade(col, .86), kind, 10)
    M.pop()


def fang(M, x, y, z, s=1.0, col=BONE, h=2.2, yaw=0, pitch=0, roll=0, kind="gloss"):
    """A canine: a curved spike standing on z."""
    M.push(x, y, z, yaw=yaw, pitch=pitch, roll=roll, scale=s)
    R = []
    for i in range(12):
        u = i / 11
        w = .5 * (1 - u) ** .62 + .015
        R.append([(a, b + .3 * u * u, c) for a, b, c in _ring(h * u, w, w * .86, 16, .85)])
    _loft(M, R, col, kind)
    M.pop()


def gums(M, pts, r, col=GUM):
    M.tube(pts, r, col, "gloss", 10)


# ------------------------------------------------------------------ arm
def arm(parent, s, name, up=3.1, fo=3.4, thick=1.0):
    """Bony arm hanging down (-z). s = side. -> dict of empties to turn"""
    sh = _empty(name + "_sh", parent)
    A = T.Mesh(name + "_up")
    A.ball((0, 0, 0), .34 * thick, SKIN, "cloth")
    A.cyl((0, 0, 0), (0, 0, -up * .5), .22 * thick, .14 * thick, SKIN, "cloth", 12)
    A.cyl((0, 0, -up * .5), (0, 0, -up), .14 * thick, .2 * thick, SKIN, "cloth", 12)
    A.build(sh)
    el = _empty(name + "_el", sh, (0, 0, -up))
    B = T.Mesh(name + "_fo")
    B.ball((0, 0, 0), .27 * thick, SKIN, "cloth", (1, 1.25, 1))
    B.cyl((0, 0, 0), (0, 0, -fo * .35), .2 * thick, .2 * thick, SKIN, "cloth", 12)
    B.cyl((0, 0, -fo * .35), (0, 0, -fo), .2 * thick, .12 * thick, SKIN, "cloth", 12)
    for q in (-1, 1):                                                     # tendons
        B.cyl((q * .1, .1, -fo * .3), (q * .07, .1, -fo), .05 * thick, .04, T.shade(SKIN, .8), "cloth", 6)
    B.build(el)
    wr = _empty(name + "_wr", el, (0, 0, -fo))
    H = T.Mesh(name + "_hd")
    H.ball((0, 0, -.32), .42 * thick, SKIN, "cloth", (1.05, .5, 1.1))
    H.ball((0, 0, 0), .2 * thick, SKIN, "cloth")
    H.build(wr)
    fing = []
    for i in range(5):
        thumb = i == 4
        x = (-.33 + i * .22) if not thumb else -s * .4
        f = _empty(name + "_f%d" % i, wr, (x * thick, .02, -.62 if not thumb else -.25))
        f.rotation_mode = "ZXY"
        L = (.95, 1.08, 1.02, .84, .7)[i] * thick
        par, segs = f, []
        for j, (k, r0, r1) in enumerate(((1, .1, .085), (.85, .085, .07), (.7, .07, .05))):
            F = T.Mesh(name + "_s%d%d" % (i, j))
            F.ball((0, 0, 0), .135 * thick, T.shade(SKIN, .88), "cloth", n=8)
            F.cyl((0, 0, 0), (0, 0, -L * k), r0 * thick, r1 * thick, SKIN, "cloth", 10)
            if j == 2:                                                    # long dirty nail
                F.ball((0, 0, -L * k), .06 * thick, SKIN, "cloth", n=6)
                F.cyl((0, -.03, -L * k + .12), (0, .1, -L * k - .5), .065 * thick, .008, "#3a3126", "gloss", 8)
            F.build(par)
            segs.append(par)
            if j < 2:
                par = _empty(name + "_e%d%d" % (i, j), par, (0, 0, -L * k))
        fing.append((segs, (-10 + i * 7) * 1.0 if not thumb else -s * 42, thumb))
    return dict(sh=sh, el=el, wr=wr, f=fing, s=s)


def pose_arm(A, out, fwd, elbow, curl, wrist=0.0):
    A["sh"].rotation_euler = (math.radians(fwd), math.radians(-A["s"] * out), 0)
    A["el"].rotation_euler = (math.radians(elbow), 0, 0)
    A["wr"].rotation_euler = (math.radians(wrist), 0, 0)
    for segs, spread, thumb in A["f"]:
        for j, e in enumerate(segs):
            c = curl * (.8 if thumb else 1)
            e.rotation_euler = (math.radians((8, 14, 12)[j] + c * (38, 62, 48)[j]), math.radians(-spread * (1 - .5 * curl)) if j == 0 else 0, 0)


# ------------------------------------------------------------------ fairy
def wing(name, parent, s, lower, rng):
    """Torn moth wing in the local x-z plane, root at the origin."""
    w = _empty(name, parent)
    M = T.Mesh(name + "_m")
    if not lower:
        P = [(0, .3), (1.2, 1.8), (3.2, 3.7), (5.4, 4.9), (6.7, 5.1), (6.5, 4.0), (6.9, 3.1), (6.0, 2.2), (6.2, 1.2), (5.0, .5), (3.2, -.1), (1.4, -.3), (0, -.3)]
    else:
        P = [(0, .1), (1.5, .1), (3.4, -.2), (4.8, -.9), (4.6, -1.9), (4.9, -2.8), (3.8, -3.1), (3.6, -4.2), (2.8, -3.7), (2.5, -5.4), (1.9, -3.9), (1.0, -2.4), (0, -.5)]
    pts = []
    for (a, b), (c, d) in zip(P, P[1:]):                                  # ragged edge
        for i in range(6):
            u = i / 6
            j = .17 * rng.uniform(-1, 1) if 1.5 < a + (c - a) * u else 0
            pts.append((a + (c - a) * u + j, b + (d - b) * u + j * .8))
    cx, cz = (.35, .2) if not lower else (.3, -.3)
    cols = ("#6d5a72", "#8c7690", "#b7a2b4", "#7f6a83", "#57465e")
    lv = (0, .3, .52, .74, .9, 1.0)
    bow = lambda x: -.045 * x * x * .5
    for k in range(5):
        a, b = lv[k], lv[k + 1]
        for i in range(len(pts) - 1):
            if k == 4 and rng.random() < .14:                             # bites out of the rim
                continue
            q = [(cx + (p[0] - cx) * u, cz + (p[1] - cz) * u) for u, p in ((a, pts[i]), (b, pts[i]), (b, pts[i + 1]), (a, pts[i + 1]))]
            v = [(s * x, bow(x), z) for x, z in q]
            M.poly(v, [(0, 1, 2, 3)], T.shade(cols[k], rng.uniform(.9, 1.08)), "cloth")
            M.poly([(x, y - .03, z) for x, y, z in v], [(3, 2, 1, 0)], T.shade(cols[k], .75), "cloth")
    for i in range(6, len(pts) - 5, 7):                                   # veins
        p = pts[i]
        M.tube([(s * (cx + (p[0] - cx) * u), bow(cx + (p[0] - cx) * u) + .03, cz + (p[1] - cz) * u) for u in (0, .3, .6, .93)], .035, "#43344a", "cloth", 5)
    ex, ez = (4.3, 2.7) if not lower else (3.0, -1.8)                     # staring eye spots
    for r, c, dy in ((.95, "#3b2d42", .05), (.75, "#c9b24a", .07), (.5, "#1a1220", .09), (.17, "#fff3c0", .11)):
        r *= 1 if not lower else .75
        M.poly([(s * (ex + r * math.cos(6.2832 * i / 24)), bow(ex) + dy + .02, ez + r * 1.1 * math.sin(6.2832 * i / 24)) for i in range(24)], [tuple(range(24)) if s < 0 else tuple(reversed(range(24)))], c, "cloth")
    M.build(w)
    return w


def fairy(k, opts):
    rng = random.Random(7)
    body = _empty("tf_body", k.root)
    skin("tf_torso", [(0, 0, 7.3, .95, 1.25, .75, .6), (0, 0, 6.6, .8, 1.05, .7, 1.0), (0, 0, 5.8, .55, 1, .8, 1.0), (-1.05, 0, 7.45, .42), (1.05, 0, 7.45, .42),
                      (0, .02, 8.2, .34, .8, .8, 1.6), (0, .12, 8.9, .3, .8, .8, 1.6)], SKIN, body)
    D = T.Mesh("tf_dress", rng)
    D.cyl((0, -.05, 7.3), (0, .1, 9.3), .42, .36, SKIN, "cloth", 20)
    for q in (-1, 1):
        D.cyl((q * .55, .35, 7.55), (q * .16, .42, 8.9), .07, .06, T.shade(SKIN, .85), "cloth", 8)
    for z in (7.9, 8.25, 8.6):                                            # neck creases
        D.lathe([(.38, 0), (.42, .04), (.38, .08)], (0, .03, z), T.shade(SKIN, .75), "cloth", 16)
    n = 96
    D.lathe([(.78, 5.35), (.74, 5.7), (.98, 6.4), (1.12, 6.95), (1.16, 7.1), (1.08, 7.12)], (0, 0, 0), "#a8627c", "cloth", 40)
    for i in range(5):                                                    # ribs of the corset, laces
        D.cyl((-.3, .93 + i * .045, 5.75 + i * .28), (.3, .93 + i * .045, 5.95 + i * .28), .035, color="#f0e4d0", kind="cloth", sides=6)
        D.cyl((.3, .93 + i * .045, 5.75 + i * .28), (-.3, .93 + i * .045, 5.95 + i * .28), .035, color="#f0e4d0", kind="cloth", sides=6)
    for lay, (r1, z1, col) in enumerate(((2.1, 1.0, "#5e4356"), (2.6, 2.2, "#7d5069"), (2.9, 3.4, "#a8627c"), (2.6, 4.3, "#c98a9c"))):
        hem = [z1 + (rng.uniform(-.9, .5) if i % 3 else rng.uniform(-1.5, -.3)) * (1.1 if lay < 2 else .55) for i in range(n)]
        rows = 9
        vs = []
        for j in range(rows + 1):
            u = j / rows
            for i in range(n):
                a = 6.2832 * i / n
                r = .74 + (r1 - .74) * u ** (.62 if lay > 1 else .8)
                r *= 1 + .1 * u * math.sin(a * 12 + lay * 1.7) + .04 * u * math.sin(a * 5 + lay)
                z = 5.5 + (hem[i] - 5.5) * u ** 1.25
                vs.append((r * math.cos(a), r * math.sin(a) * .85, z))
        for j in range(rows):
            for i in range(n):
                q = (j * n + i, (j + 1) * n + i, (j + 1) * n + (i + 1) % n, j * n + (i + 1) % n)
                D.poly([vs[x] for x in q], [(0, 1, 2, 3)], T.shade(col, (1.05 - .4 * j / rows) * rng.uniform(.94, 1.05)), "cloth", True)
                D.poly([vs[x] for x in q], [(3, 2, 1, 0)], T.shade(col, .4), "cloth", True)
    for s in (-1, 1):                                                     # thin legs, pointed feet
        D.cyl((s * .5, 0, 3), (s * .42, .1, .9), .17, .11, SKIN, "cloth", 10)
        D.ball((s * .42, .1, .9), .15, SKIN, "cloth", n=8)
        D.cyl((s * .42, .1, .9), (s * .38, 0, -.5), .13, .08, SKIN, "cloth", 10)
        D.cyl((s * .38, 0, -.5), (s * .36, .45, -1.25), .13, .03, SKIN, "cloth", 10)
    m = 17                                                                # necklace of children's teeth
    for i in range(m):
        a = math.pi * (i + .5) / m
        x, y, z = 1.02 * math.cos(a), .25 + .62 * math.sin(a), 7.75 - .85 * math.sin(a) ** 1.4
        tooth(D, x, y, z, .3 + .09 * math.sin(a), roll=math.degrees(math.cos(a)) * .5, pitch=180)
    D.build(body)
    head = _empty("tf_head", body, (0, .15, 9.4))
    face = skin("tf_skin", [(0, -.15, 1.25, 1.75, 1.05, 1.05, .95), (0, .2, .3, 1.15, 1.0, .9, 1.1), (0, .42, -.55, .72, .95, .85, .9), (-.95, .62, .62, .46), (.95, .62, .62, .46),
                            (-.72, .85, 1.62, .4, 1.4, .7, .5), (.72, .85, 1.62, .4, 1.4, .7, .5), (0, .72, -.75, .3)], SKIN, head, .1)
    lo, hi = [[f(v.co[i] for v in face.data.vertices) for i in range(3)] for f in (min, max)]
    for v in face.data.vertices:
        v.co = [(v.co[i] - (lo[i] + hi[i]) / 2) * d / (hi[i] - lo[i]) + c for i, (d, c) in enumerate(((3.7, 0), (3.6, 0), (4.7, .95)))]

    def front(x, z):
        hit, p, _n, _i = face.ray_cast((x, 20, z), (0, -1, 0))
        return p.y if hit else .4
    M = T.Mesh("tf_face", rng)
    dark = S.hexcol("#2a1a30")[:3]
    skc = S.hexcol(SKIN)[:3]
    for s in (-1, 1):                                                     # sunken dark sockets, hollow cheeks
        for cx, cz, rx, rz, amt in ((.8, 1.22, 1.05, 1.0, 1.35), (1.05, -.15, .5, .85, .42)):
            for i in range(8):
                for j in range(28):
                    a, c = 6.2832 * j / 28, 6.2832 * (j + 1) / 28
                    f = min(1, amt * (1 - (i / 7) ** 1.8))
                    P = [(s * cx + rx * u * math.cos(q), cz + rz * u * math.sin(q)) for u, q in ((i / 8, a), ((i + 1) / 8, a), ((i + 1) / 8, c), (i / 8, c))]
                    M.poly([(x, front(x, z) + .02, z) for x, z in P], [(3, 2, 1, 0)], tuple(p + (q - p) * f for p, q in zip(skc, dark)), "cloth", True)
    nose = [(.0, .75, .16), (.12, .35, .19), (.34, .0, .22), (.62, -.22, .2), (.7, -.42, .1)]
    for (a, z0, r0), (b, z1, r1) in zip(nose, nose[1:]):                  # long hooked nose
        y0, y1 = front(0, .75) - .1 + a, front(0, .75) - .1 + b
        M.cyl((0, y0, z0), (0, y1, z1), r0, r1, T.shade(SKIN, .95), "cloth", 12)
        M.ball((0, y1, z1), r1, T.shade(SKIN, .95), "cloth", n=8)
    for x, z in ((.25, -.15), (-1.2, .3), (.95, -.75)):                   # warts
        M.ball((x, front(x, z) + (.0 if x != .25 else .3), z), .09, T.shade(SKIN, .72), "cloth", n=6)
    for s in (-1, 1):                                                     # pointed torn ears, thin brows
        M.push(s * 1.72, -.1, 1.0, roll=s * 28)
        M.cyl((0, 0, -.35), (0, -.25, 1.7), .36, .02, SKIN, "cloth", 10)
        M.cyl((0, .12, -.25), (0, -.1, 1.2), .22, .01, T.shade(SKIN, .6), "cloth", 10)
        M.pop()
        M.tube([(s * (.3 + q * .27), front(s * (.3 + q * .27), 2.0 + .1 * q) + .03, 1.98 + .17 * q - .035 * q * q) for q in range(5)], .05, "#4a4058", "cloth", 6)
    M.build(head)
    H = T.Mesh("tf_hair", rng)
    for i in range(150):                                                  # stringy hair, bald spots
        a, t = rng.uniform(0, 6.283), rng.uniform(.1, 1.25)
        d = Vector((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)))
        if d.y > .12 and d.z < 1.1:
            continue
        hit, p, nn, _i = face.ray_cast(Vector((0, 0, 1.2)) + d * 9, -d)
        if not hit:
            continue
        L, w = rng.uniform(2.6, 5.4), rng.uniform(.02, .045)
        side = 1 if p.x > 0 else -1
        pts, q, v = [], Vector(p), Vector((d.x * .5 + side * .12, d.y * .4 - .12, .12))
        for j in range(10):
            pts.append(tuple(q))
            v = v * .72 + Vector((side * .015 * rng.uniform(-1, 2), rng.uniform(-.05, .03), -.2))
            q = q + v * (L / 5)
            r = Vector((q.x, q.y, 0)).length                              # stay outside the head and the neck
            if q.z > -1.2 and r < 1.95:
                q.x, q.y = q.x * 1.95 / max(r, .1), q.y * 1.95 / max(r, .1)
        for (a0, b0) in zip(pts, pts[1:]):
            H.cyl(a0, b0, w, w, ("#cfcad6", "#a7a1b4", "#e6e1ea")[i % 3], "cloth", 5, caps=False)
    H.lathe([(1.62, 0), (1.7, .06), (1.7, .24), (1.62, .3)], (0, -.12, 2.35), "#b8923c", "metal", 40)     # crown of teeth
    for i in range(15):
        a = 6.2832 * i / 15 + math.pi / 2
        big = i in (0, 1, 14)
        x, y = 1.68 * math.cos(a), -.12 + 1.68 * math.sin(a)
        (fang if i % 2 == 0 else tooth)(H, x, y, 2.55, .62 if i % 2 else (.62 if big else .46), **(dict(yaw=math.degrees(a) - 90, roots=False) if i % 2 else dict(yaw=math.degrees(a) + 90)))
    H.build(head)
    eyes, lids = [], []
    for s in (-1, 1):
        loc = (s * .8, front(s * .8, 1.25) - .22, 1.25)
        e = _empty("tf_eye", head, loc)
        E = T.Mesh("tf_eyem")
        E.ball((0, 0, 0), .56, "#ece6c4", "gloss", n=20)
        E.push(0, 0, 0, pitch=-90)
        for rr, z, c, kd in ((.26, .568, "#4f7f4a", "gloss"), (.22, .573, "#b9ff8a", "glow1.6"), (.10, .579, "#050507", "gloss")):
            E.lathe([(rr * u, math.sqrt(z * z - rr * rr * u * u)) for u in (1, .7, .4, .01)], (0, 0, 0), c, kd, 28)
        E.pop()
        for i in range(7):                                                # red veins
            a = i * .9 + s
            E.tube([(.5 * math.sin(q) * math.cos(a + (q - .6) * .5), .567 * math.cos(q) + .002, .5 * math.sin(q) * math.sin(a + (q - .6) * .5)) for q in (.62, .8, 1.0, 1.15)], .012, "#b8433f", "gloss", 4)
        E.ball((-.13, .54, .16), .05, "#ffffff", "glow2", n=5)
        E.build(e)
        eyes.append(e)
        for up in (1, -1):
            l = _empty("tf_lid", head, loc)
            L = T.Mesh("tf_lidm")
            L.poly(*_shell(.61, 100, up), T.shade(SKIN, .62), "cloth", True)
            L.build(l)
            lids.append((l, up))
    mz, my = -.98, max(front(x, -.98) for x in (0, .2, -.2)) + .03
    curve = lambda x, k=0.0: (x, min(front(x * .92, mz), my) + .035, k * x * x)
    seam = _empty("tf_seam", head, (0, 0, mz))
    Q = T.Mesh("tf_seamm", rng)
    Q.tube([curve(-1.02 + i * .102, -.1) for i in range(21)], .055, "#3a1a2c", "cloth", 8)
    for i in range(9):
        x, y, z = curve(-.88 + i * .22, -.1)
        Q.cyl((x - .04, y + .05, z - .2), (x + .04, y + .05, z + .2), .028, color="#16101a", kind="cloth", sides=6)
        for q in (-1, 1):
            Q.ball((x + q * .04, y + .03, z + q * .2), .04, "#16101a", "cloth", n=5)
    Q.build(seam)
    mouth = _empty("tf_mouth", head, (0, my - .02, mz))
    Q = T.Mesh("tf_mouthm")
    el = [(math.cos(6.2832 * i / 40), math.sin(6.2832 * i / 40)) for i in range(40)]
    P = lambda x, z, d=0: (x * .95, .42 + d - .34 * x * x, z * .74 - .08)
    Q.poly([P(x, z) for x, z in el], [tuple(reversed(range(40)))], "#14060c", "paint")
    Q.tube([P(x, z) for x, z in el] + [P(*el[0])], .1, "#7a4a62", "cloth", 8)
    for (x, z), (x1, z1) in zip(el, el[1:] + el[:1]):                     # lips run back into the face
        a, b = P(x, z), P(x1, z1)
        Q.poly([a, b, (b[0] * 1.06, b[1] - .6, b[2] * 1.06), (a[0] * 1.06, a[1] - .6, a[2] * 1.06)], [(0, 1, 2, 3), (3, 2, 1, 0)], T.shade(SKIN, .7), "cloth", True)
    for sg in (1, -1):                                                    # bare gums, no teeth
        Q.tube([P(x * .84, sg * abs(z) * .78, .03) for x, z in (el[i] for i in range(0, 21))], .13, GUM, "gloss", 8)
    Q.ball((0, .4, -.44), .36, "#b5475a", "gloss", (1.2, .4, .5), n=10)
    Q.build(mouth)
    grin = _empty("tf_grin", head, (0, my + .02, mz + .1))
    if "grin" in opts:
        denture(grin)
    wings = []
    for s in (-1, 1):
        for low in (0, 1):
            h = _empty("tf_wroot", body, (s * .25, -.62, 7.2 - low * .5))
            w = wing("tf_wing%d%d" % (s, low), h, s, low, rng)
            wings.append((w, s, low))
    arms = []
    for s in (1, -1):
        h = _empty("tf_aroot", body, (s * 1.22, .02, 7.45))
        arms.append(arm(h, s, "tf_arm%d" % s))
    RIGS[k.root.name] = dict(kind="fairy", body=body, head=head, eyes=eyes, lids=lids, seam=seam, mouth=mouth, grin=grin, wings=wings, arms=arms)
    pose(k.root.name, {})


def denture(parent):
    """Huge false-teeth smile, curved round the face."""
    Q = T.Mesh("tf_grinm")
    P = lambda x, z, d=0: (x, .16 + d - .3 * x * x, z + .34 * x * x)
    N = 26
    band = [(-1.22 + 2.44 * i / N) for i in range(N + 1)]
    top, bot = [P(x, .42 * (1 - (x / 1.35) ** 4)) for x in band], [P(x, -.5 * (1 - (x / 1.3) ** 4)) for x in band]
    Q.poly(top + bot, [(N + 1 + i, N + 2 + i, i + 1, i)[::-1] for i in range(N)], "#200810", "paint")
    Q.tube([(a, b + .02, c) for a, b, c in top], .13, GUM, "gloss", 8)
    Q.tube([(a, b + .02, c) for a, b, c in bot], .12, GUM, "gloss", 8)
    for i in range(10):
        x = -1.03 + i * 2.06 / 9
        w = .235
        for sg, h in ((1, .42), (-1, .4)):
            a, b, c = P(x, 0, .06)
            f = 1 - (x / 1.35) ** 4
            Q.push(a, b, c, yaw=math.degrees(math.atan(.6 * x)) * -1)
            Q.box((0, .05, sg * h * f * .52), (w, .16, h * f), "#fffdf2", "gloss", .06)
            Q.pop()
    Q.build(parent)


# ------------------------------------------------------------------ others
def single_arm(k, opts):
    b = _empty("fa_root", k.root)
    b.rotation_euler = (0, 0, 0)
    A = arm(b, 1, "fa_arm", 4.6, 4.8, 1.35)
    RIGS[k.root.name] = dict(kind="arm", arm=A)
    pose(k.root.name, {})


def teeth(k, opts):
    """Grandpa's false teeth, about 2.6 wide, standing on little feet."""
    b = _empty("ft_b", k.root)
    jaws = []
    for up in (0, 1):
        e = _empty("ft_j", b, (0, -.9, 1.55))
        M = T.Mesh("ft_m")
        sg = 1 if up else -1
        arch = [(1.15 * math.cos(math.pi * i / 16), .9 + 1.25 * math.sin(math.pi * i / 16) - .05) for i in range(17)]
        M.tube([(x, y, sg * .42) for x, y in arch], .3, GUM, "gloss", 12)
        M.poly([(x * .95, y * .97, sg * .5) for x, y in arch], [tuple(range(17)) if up else tuple(reversed(range(17)))], T.shade(GUM, .9), "gloss", True)
        M.poly([(x * .95, y * .97, sg * .3) for x, y in arch], [tuple(reversed(range(17))) if up else tuple(range(17))], T.shade(GUM, .7), "gloss", True)
        for i in range(10):
            a = math.pi * (i + .5) / 10
            x, y = 1.18 * math.cos(a), .85 + 1.28 * math.sin(a)
            M.push(x, y, 0, yaw=math.degrees(a) - 90)
            wd = .43 if 2 < i < 7 else .37
            M.box((0, 0, sg * .2), (wd, .24, .44), "#fffdf0", "gloss", .1)
            M.pop()
        if not up:
            for s in (-1, 1):
                M.cyl((s * .5, .9, -.5), (s * .5, 1.2, -1.25), .1, color="#c9ced6", kind="metal")
                M.ball((s * .5, 1.5, -1.36), .3, "#f2b632", "gloss", (1, 1.5, .55), n=10)
        M.build(e)
        jaws.append(e)
    RIGS[k.root.name] = dict(kind="teeth", b=b, jaws=jaws)
    pose(k.root.name, {})


def jar(k, opts):
    """Glass jar with a screw lid, inside radius 2.5, 8 tall; built from pieces that can fly apart."""
    if "solid" in opts:                                                   # cheap unbreakable version
        M = T.Mesh("fj_all")
        G = [(2.75, .1), (2.9, .6), (2.92, 3), (2.9, 5.2), (2.72, 6.3), (2.1, 7.2)]
        me = bpy.data.meshes.new("fj_g")
        me.from_pydata([(q * math.cos(6.2832 * i / 32), q * math.sin(6.2832 * i / 32), z) for q, z in G for i in range(32)], [], [(j * 32 + i, j * 32 + (i + 1) % 32, (j + 1) * 32 + (i + 1) % 32, (j + 1) * 32 + i) for j in range(5) for i in range(32)])
        me.materials.append(S.emit_mat("fj_glass", "#bfe8ff", .7, .13))
        me.materials.append(S.emit_mat("fj_hl", "#ffffff", 1.0, .26))
        for q in me.polygons:
            q.material_index = 1 if q.index % 32 in (10, 5) and 32 < q.index < 128 else 0
        o = S._link(bpy.data.objects.new("fj_g", me))
        o.parent, o.visible_shadow = k.root, False
        M.lathe([(2.8, 0), (2.9, .06), (2.9, .16), (2.7, .2)], (0, 0, 0), "#9fc6d8", "gloss", 32)
        jar_lid(M, 7.15)
        M.build(k.root)
        return
    r = random.Random(3)
    n, rows = 16, [(2.75, .1), (2.9, .8), (2.9, 3.0), (2.9, 5.2), (2.75, 6.3), (2.1, 7.2)]
    shards = []
    m = S.emit_mat("fj_glass", "#bfe8ff", .7, .17)
    hl = S.emit_mat("fj_hl", "#ffffff", 1.0, .26)
    for j in range(len(rows) - 1):
        for i in range(0, n, 2):
            vs = []
            for q in range(3):
                a = 6.2832 * (i + q + (j % 2)) / n
                vs += [(rows[j][0] * math.cos(a), rows[j][0] * math.sin(a), rows[j][1]), (rows[j + 1][0] * math.cos(a), rows[j + 1][0] * math.sin(a), rows[j + 1][1])]
            c = sum((Vector(v) for v in vs), Vector()) / 6
            me = bpy.data.meshes.new("fj_s")
            me.from_pydata([tuple(Vector(v) - c) for v in vs], [], [(0, 2, 3, 1), (2, 4, 5, 3)])
            am = (i + 1 + (j % 2)) % n
            me.materials.append(hl if am == 6 and 0 < j < 3 else m)
            o = S._link(bpy.data.objects.new("fj_s", me))
            o.parent, o.location, o.visible_shadow = k.root, c, False
            out = Vector((c.x, c.y, 0)).normalized()
            shards.append((o, c, out * r.uniform(4, 9) + Vector((0, 0, r.uniform(2, 7))), [r.uniform(-6, 6) for _ in range(3)]))
    M = T.Mesh("fj_base")
    M.lathe([(2.8, 0), (2.9, .06), (2.9, .16), (2.7, .2)], (0, 0, 0), "#9fc6d8", "gloss", 32)
    M.build(k.root)
    lid = _empty("fj_lid", k.root, (0, 0, 7.15))
    L = T.Mesh("fj_lidm")
    jar_lid(L, 0)
    L.build(lid)
    RIGS[k.root.name] = dict(kind="jar", shards=shards, lid=lid)
    pose(k.root.name, {})


def jar_lid(L, z):
    L.lathe([(2.25, 0), (2.3, .05), (2.3, .85), (2.15, 1.0), (.2, 1.06)], (0, 0, z), "#b8923c", "metal", 40)
    for i in range(40):
        a = 6.2832 * i / 40
        L.cyl((2.31 * math.cos(a), 2.31 * math.sin(a), z + .1), (2.31 * math.cos(a), 2.31 * math.sin(a), z + .8), .06, color="#8a6a28", kind="metal", sides=5)
    tooth(L, 0, 0, z + 1.0, .9, roots=False)


def make(k, style, opts):
    dict(fairy=fairy, fairyarm=single_arm, fairyjar=jar, fairyteeth=teeth)[style](k, [o for o in opts if o])


REST = dict(fairy=dict(lid=.72, op=0.0, sm=1.0, nod=0.0, tilt=0.0, yaw=0.0, lean=0.0, lx=0.0, lz=0.0, flap=0.0, lo=22.0, lf=8.0, le=35.0, lc=.35, lw=0.0, ro=22.0, rf=8.0, re=35.0, rc=.35, rw=0.0, bob=0.0),
            arm=dict(out=0.0, fwd=80.0, elbow=10.0, curl=.2, wrist=0.0), teeth=dict(op=.4, hop=0.0, tilt=0.0), jar=dict(burst=0.0, tb=0.0))


def pose(name, p):
    R = RIGS[name]
    p = {**REST[R["kind"]], **p}
    rad = math.radians
    if R["kind"] == "fairy":
        R["body"].location = (0, 0, p["bob"])
        R["body"].rotation_euler = (rad(-p["lean"]), 0, 0)
        R["head"].rotation_euler = (rad(-p["nod"]), rad(p["tilt"]), rad(p["yaw"]))
        for e in R["eyes"]:
            e.rotation_euler = (rad(30 * p["lz"]), 0, rad(-30 * p["lx"]))
        for l, up in R["lids"]:
            l.rotation_euler = (rad(up * (-22 + (62 if up > 0 else 44) * p["lid"])), 0, 0)
        o = p["op"]
        grin = p["sm"] if R["grin"].children else 0
        R["seam"].scale = [1e-3 if o > .04 or grin > .04 else 1] * 3
        R["mouth"].scale = (.55 + .45 * o, 1, max(.02, o)) if o > .04 and grin <= .04 else (1e-3,) * 3
        R["grin"].scale = (.5 + .5 * grin, 1, max(.05, grin)) if grin > .04 else (1e-3,) * 3
        for w, s, low in R["wings"]:
            w.rotation_euler = (0, rad(-s * (4 if low else 0)), rad(-s * (18 + (.8 if low else 1) * p["flap"])))
        pose_arm(R["arms"][0], p["lo"], p["lf"], p["le"], p["lc"], p["lw"])
        pose_arm(R["arms"][1], p["ro"], p["rf"], p["re"], p["rc"], p["rw"])
    elif R["kind"] == "arm":
        pose_arm(R["arm"], p["out"], p["fwd"], p["elbow"], p["curl"], p["wrist"])
    elif R["kind"] == "teeth":
        R["b"].location = (0, 0, p["hop"])
        R["b"].rotation_euler = (0, rad(p["tilt"]), 0)
        R["jaws"][1].rotation_euler = (rad(30 * p["op"]), 0, 0)
    else:
        b, t = p["burst"], p["tb"]
        for o, c, v, w in R["shards"]:
            o.location = c + v * b * .9 + Vector((0, 0, -13 * t * t))
            if o.location.z < .1:
                o.location.z = .1
            o.rotation_euler = [q * b for q in w]
        R["lid"].location = (0, 0, 7.15 + b * 9 - 10 * t * t)
        R["lid"].rotation_euler = (b * 2.2, b, 0)


def animate(root, anim, fps):
    ANIMS.append((root.name, anim, fps))


def update(t):
    for name, anim, fps in ANIMS:
        x = min(max(t * fps, 0.0), len(anim) - 1.0)
        i = min(int(x), len(anim) - 1)
        a, b, u = anim[i], anim[min(i + 1, len(anim) - 1)], x - i
        if name in RIGS:
            pose(name, {q: a[q] + (b[q] - a[q]) * u for q in a})
