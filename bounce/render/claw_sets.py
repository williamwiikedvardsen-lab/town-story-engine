"""Places of "The Claw" (render/town_kit.py models): high clouds with the glass wall, the claw machine, the prize box."""
import math
import random

import bpy
from mathutils import Vector

import sets as S
import sets_school as K
import town_kit as T


def fluffy(seed, white="#dfe7f3", low="#8fa9d6"):
    """One cauliflower cloud, about 20 wide, flat below: big puffs covered in small ones, soft outward normals."""
    r = random.Random(seed)
    M = T.Mesh("cs_cloud", r)
    core = [(0, 0, 3.4, 4.6), (5.2, .6, 2.4, 3.5), (-5.0, -.4, 2.6, 3.7), (2.6, 1.8, 5.2, 3.2), (-2.4, .8, 5.4, 3.4), (8.6, 0, 1.4, 2.2), (-8.4, .3, 1.5, 2.3)]
    puffs = []
    for (x, y, z, q) in core:
        q *= r.uniform(.9, 1.1)
        puffs.append((x, y, z, q))
        for _ in range(16):
            u, a = r.uniform(-.25, 1), r.uniform(0, 6.283)
            s = math.sqrt(1 - u * u)
            puffs.append((x + q * .82 * s * math.cos(a), y + q * .82 * s * math.sin(a), z + q * .82 * u, q * r.uniform(.24, .42)))
    A, B = [Vector(S.hexcol(c)[:3]) for c in (low, white)]
    n = 14
    for (x, y, z, q) in puffs:
        for j in range(n // 2):
            for i in range(n):
                vs, ns = [], []
                for (u, v) in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                    t, a = math.pi * v / (n // 2), 6.2832 * u / n
                    d = Vector((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), -math.cos(t)))
                    p = Vector((x, y, z)) + d * q
                    p.z = max(p.z, -.3 + .25 * math.sin(p.x * 1.7))
                    vs.append(p)
                    ns.append((d * .75 + (p - Vector((0, 0, 1))).normalized() * .5).normalized())
                f = max(0, min(1, (sum(p.z for p in vs) / 4 + .5) / 6))
                M.poly(vs, [(0, 1, 2, 3)], tuple(A.lerp(B, f ** .7)), "leaf", True, 0, ns)
    obs = M.build(shadows=False)
    out = [o.data for o in obs]
    for o in obs:
        bpy.data.objects.remove(o)
    return out


def clouds(rng, spots, white="#dfe7f3", low="#8fa9d6"):
    kinds = [fluffy(i, white, low) for i in range(3)]
    for i, (x, y, z, s) in enumerate(spots):
        for o in T._instance(kinds[i % 3], x, y, z, s, rng.uniform(-25, 25) + (180 if i % 2 else 0)):
            o.visible_shadow = False


def sky(rng, lk, glass=False):
    """High above the town. glass: a huge pane stands at y 3.4 (people squash against it from behind)."""
    sp = []
    for _ in range(70):
        a, r = rng.uniform(math.pi, 2 * math.pi), rng.uniform(30, 190)
        sp.append((math.cos(a) * r, math.sin(a) * r, rng.uniform(-26, -17), rng.uniform(1.2, 2.8)))
    sp += [(rng.uniform(-30, 30), rng.uniform(-22, 12), rng.uniform(-24, -19), rng.uniform(1.0, 1.7)) for _ in range(16)]
    sp += [(-34, -70, 14, 1.6), (38, -85, 24, 1.9), (10, -120, 40, 2.2), (-60, -120, 34, 2.4)]
    clouds(rng, sp)
    S.plane("cs_below", -900, -900, 900, 900, -60, S.mat("cs_below", "#7fb2d8", 1.0))
    if glass:
        pane("cs_pane", 0, 3.4, 0, 60, 90)


def pane(name, x, y, z, w, h, k=.10, yaw=0):
    """See-through glass: a faint tint, diagonal reflections and little star scratches."""
    def quad(n, pts, col, a, e=1.0, dy=0.0):
        me = bpy.data.meshes.new(n)
        me.from_pydata([(px, dy, pz) for px, pz in pts], [], [tuple(range(len(pts)))])
        me.materials.append(S.emit_mat(n, col, e, a))
        ob = S._link(bpy.data.objects.new(n, me))
        ob.location, ob.rotation_euler, ob.visible_shadow = (x, y, z), (0, 0, math.radians(yaw)), False
    quad(name, [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], "#cfeaff", k * .55)
    s = w * .22
    for i, (c, b, a) in enumerate(((-.27, .055, 1.5), (-.17, .018, 1.2), (.2, .075, 1.3), (.31, .02, 1.0))):
        q = c * w
        quad(name + "_r%d" % i, [(q - b * w - s, -h / 2), (q + b * w - s, -h / 2), (q + b * w + s, h / 2), (q - b * w + s, h / 2)], "#ffffff", k * a, 1.0, .03 + i * .01)


def mini_town(M, z, sc, rng):
    """The town as the baby sees it."""
    M.at(0, 0, z)
    M.box((0, 0, -.35), (41, 27, .7), "#67b83d", "leaf", .1)
    M.box((0, 3.2, .04), (41, 4.2, .1), "#4d4f58", "stone", 0)
    for i in range(9):
        M.box((-18 + i * 4.5, 3.2, .1), (2.2, .18, .03), "#f0d469", "paint", 0)
    for y in (.6, 5.8):
        M.box((0, y, .08), (41, 1.0, .18), "#cfc8bd", "stone", .03)
    for x, y, f in ((-15.6, -2.0, 1), (-6.0, -2.0, 2), (4.0, -2.0, 3), (14.4, -1.0, 4)):
        M.at(x, y, z, 0, sc)
        (lambda: T.craftsman(M, "#8fc49a", "#5a4a44", "#b5532f"), lambda: T.victorian(M, "#e39aa6", "#4d4a6b", "#6a3f8f"), lambda: T.colonial(M, "#6fa8cc", "#46505f", "#c23a32"),
         lambda: T.craftsman(M, "#edc069", "#8a4f38", "#2f6b54"), lambda: T.bakery(M))[f]()
    M.at(0, 0, z)
    for i, x in enumerate((-20, -10.9, -1.6, 9.2, 19.6)):
        T.tree(x, -6.2, sc * .95, ("#5fae42", "#79bd44", "#4f9c46")[i % 3], i, 1.0, z)
        T.tree(x + 2, -10.5, sc * 1.25, ("#4f9c46", "#5fae42", "#7dbb48")[i % 3], i + 2, .5, z)
    for i, x in enumerate((-16, -8, 1, 9, 17)):
        T.tree(x, 9.8, sc * .5, ("#79bd44", "#5fae42")[i % 2], i, .5, z)
    for x, c in ((-9, "#e2483d"), (5, "#3f8fd8"), (14, "#f1b02a")):
        M.push(x, 3.2 + (1 if x > 0 else -1), .05, yaw=0 if x > 0 else 180, scale=sc)
        T.car(M, 0, 0, 0, c)
        M.pop()


BASE, TOP = 27.0, 72.0


def machine(M, rng):
    """Claw machine 46 wide, 32 deep, 92 tall; the front (glass, joystick, coin slot) faces +y."""
    red, dred, gold, cream = "#e2313a", "#a81f2b", "#ffc531", "#fff4dc"
    W, D = 46.0, 32.0
    M.box((0, 0, 1.2), (W + 2, D + 2, 2.4), "#22252d", "metal", .5)
    M.box((0, 0, BASE / 2 + 1), (W, D, BASE - 2.6), red, "gloss", 1.6)
    M.box((0, 0, BASE - .5), (W + 1.6, D + 1.6, 1.6), gold, "metal", .5)
    M.box((0, D / 2 + .05, 9.5), (W - 8, .5, 12), dred, "gloss", .25)
    for i in range(-3, 4):                                                 # stars on the belly
        if i in (2, 3):
            continue
        star(M, i * 5.6 - 1, D / 2 + .45, 9.5 + (1.6 if i % 2 else -1.2), 1.7 if i % 2 else 2.3, gold)
    M.box((14.5, D / 2 + .5, 9.2), (9.5, .9, 9.0), gold, "metal", .4)       # prize flap
    M.box((14.5, D / 2 + .9, 9.0), (7.6, .4, 7.0), "#14161c", "paint", .3)
    M.push(14.5, D / 2 + 1.1, 12.2, pitch=14)
    M.box((0, 0, -3.1), (7.2, .3, 6.0), "#4b5563", "glass", .2)
    M.pop()
    M.push(0, D / 2 + 3.4, 19.5, pitch=16)                                  # control desk
    M.box((0, 0, 0), (W - 5, 9.5, 2.2), cream, "gloss", .8)
    M.box((0, 0, 1.1), (W - 7, 7.8, .5), red, "gloss", .25)
    for i in range(18):
        for y in (-4.3, 4.3):
            M.ball((-W / 2 + 4.2 + i * (W - 8.4) / 17, y, 1.15), .42, "#ffe9a0", "glow2.2", n=6)
    M.lathe([(3.0, 0), (3.0, .5), (2.4, .9), (1.2, 1.1)], (9, 0, 1.3), "#16181e", "gloss", 32)
    M.cyl((9, 0, 2), (9.6, -.5, 6.8), .55, color="#cfd4da", kind="chrome")
    M.ball((9.7, -.55, 7.6), 1.75, "#ffd02e", "gloss", n=20)
    M.lathe([(3.2, 0), (3.2, .6), (2.7, .8)], (-6, 0, 1.3), "#cfd4da", "chrome", 32)
    M.lathe([(2.4, 0), (2.4, 1.0), (2.0, 1.4), (.01, 1.6)], (-6, 0, 1.9), "#3ddc6f", "glow0.9", 32)
    M.pop()
    M.box((-15.5, D / 2 + .7, 10), (6.2, .7, 9.5), "#2a2e37", "metal", .4)   # coin slot
    M.box((-15.5, D / 2 + 1.2, 11.6), (3.6, .5, 4.2), gold, "metal", .3)
    M.box((-15.5, D / 2 + 1.5, 11.6), (.55, .2, 3.0), "#08090c", "paint", .05)
    M.box((-15.5, D / 2 + 1.15, 7.2), (3.0, .3, 2.0), "#ff8c1a", "glow1.6", .15)
    for sx in (-1, 1):                                                     # corner posts with neon
        for sy in (-1, 1):
            M.box((sx * (W / 2 - .9), sy * (D / 2 - .9), (BASE + TOP) / 2), (1.8, 1.8, TOP - BASE), "#e4e9ef", "chrome", .4)
        M.cyl((sx * (W / 2 - .9), D / 2 + .25, BASE + 1), (sx * (W / 2 - .9), D / 2 + .25, TOP - .5), .32, color="#ff4fa3", kind="glow2.4", sides=10)
    M.box((0, 0, TOP + 1), (W + 1.6, D + 1.6, 2.2), gold, "metal", .6)
    M.box((0, 0, TOP + 9), (W, D - 4, 14.5), red, "gloss", 2.0)
    M.box((0, D / 2 - 1.7, TOP + 9), (W - 5, .8, 11), "#fff4dc", "glow0.75", .4)
    M.box((0, 0, TOP + 16.7), (W - 2, D - 5, 1.4), gold, "metal", .5)
    n = 15
    for i in range(n):
        for z in (TOP + 2.9, TOP + 15.1):
            M.ball((-W / 2 + 2.6 + i * (W - 5.2) / (n - 1), D / 2 - 1.4, z), .62, "#ffe9a0", "glow2.6", n=8)
    for i in range(4):
        for sx in (-1, 1):
            M.ball((sx * (W / 2 - 1.7), D / 2 - 1.4, TOP + 5.3 + i * 2.5), .62, "#ffe9a0", "glow2.6", n=8)
    for y in (-8, 8):                                                      # gantry rails
        M.box((0, y, TOP - 1.4), (W - 4, .9, .9), "#aeb6c0", "metal", .15)
    M.box((-2, 0, TOP - 2.2), (2.6, 20, 1.0), "#aeb6c0", "metal", .2)
    M.box((-2, 0, TOP - 3.2), (4.2, 4.2, 1.8), "#2a2e37", "metal", .3)
    M.box((14.8, 9.8, BASE + 3.6), (.3, 7.4, 6.8), "#ffb3da", "gloss", .1)     # inside wall of the prize chute


def star(M, x, y, z, r, col, kind="metal"):
    pts = [(x + (r if i % 2 == 0 else r * .45) * math.sin(6.2832 * i / 10), z + (r if i % 2 == 0 else r * .45) * math.cos(6.2832 * i / 10)) for i in range(10)]
    M.poly([(a, y, b) for a, b in pts] + [(x, y + r * .16, z)], [((i + 1) % 10, i, 10)[::-1] for i in range(10)], col, kind)


def playroom(rng, M):
    wood = "#b98352"
    for i in range(84):                                                    # floor boards
        y, x = 262 - i * 4.0, -170 + (i * 37) % 45
        while x < 170:
            L = rng.uniform(42, 60)
            M.box((x + L / 2, y, -.3), (L - .15, 3.85, .6), wood, "wood", .1, jitter=.13)
            x += L
    M.box((0, -62, 160), (420, 2, 320), "#8fb8dc", "paint", 0)
    for i in range(-14, 15):
        M.box((i * 12, -60.9, 165), (5, .2, 300), "#a9cbe8", "paint", 0)
    M.box((0, -60.2, 13), (340, 1.4, 26), "#f6f1e6", "paint", .2)
    for i in range(-14, 15):
        M.box((i * 12, -59.3, 13), (9.2, .5, 18), "#fffaf0", "paint", .3)
    M.box((0, -59.4, 26.6), (340, 2.6, 1.6), "#fffaf0", "paint", .4)
    M.lathe([(52, 0), (52, .5), (50, .7)], (0, 16, 0), "#ff9ecb", "cloth", 64)
    M.lathe([(40, .5), (40, .9), (39, 1.0)], (0, 16, 0), "#fff4dc", "cloth", 64)
    # window with curtains
    M.push(-66, -60.4, 0)
    M.box((0, .3, 86), (44, .6, 56), "#bfe4ff", "glow1.1", 0)
    for x in (-22, 0, 22):
        M.box((x, 1, 86), (2.2, 2, 58), "#fffaf0")
    for z in (58, 86, 114):
        M.box((0, 1, z), (47, 2, 2.2), "#fffaf0")
    for s in (-1, 1):
        for i in range(6):
            M.cyl((s * (18 + i * 2.6), 3 + (i % 2) * .9, 50), (s * (18 + i * 2.6), 3 + (i % 2) * .9, 120), 1.9, color="#ffd166", kind="cloth", sides=12)
    M.cyl((-37, 4, 120), (37, 4, 120), .9, color="#b98352", kind="wood")
    M.pop()
    # shelf with toys
    M.push(66, -52, 0)
    M.box((0, 0, 38), (52, 14, 2), "#d9a066", "wood", .3)
    M.box((0, 0, 66), (52, 14, 2), "#d9a066", "wood", .3)
    for s in (-1, 1):
        M.box((s * 26, 0, 38), (2, 14, 76), "#d9a066", "wood", .3)
    bear(M, -14, 2, 39, 1.55, "#b9743c")
    bunny(M, 12, 2, 39, 1.5, "#f6d7e4")
    for i, c in enumerate(("#ff6f59", "#4cc9f0", "#ffd23f", "#7ae582", "#b57bff")):
        M.box((-20 + i * 4.6, 0, 73 + (i % 2)), (3.6, 9, 12 + (i % 3)), c, "cloth", .3)
    M.pop()
    for (x, y, z, s, c, a) in ((-58, 6, 4.5, 9, "#ff6f59", 12), (-47, 14, 4.5, 9, "#4cc9f0", -20), (-53, 9, 13.5, 9, "#ffd23f", 30), (60, 22, 4.5, 9, "#7ae582", 18)):
        M.box((x, y, z), (s, s, s), c, "gloss", .8, rot=(0, 0, a))
        M.push(x, y, z, yaw=a)
        M.box((0, s / 2 + .05, 0), (s * .72, .2, s * .72), WHITE_, "gloss", .3)
        star(M, 0, s / 2 + .2, 0, s * .27, c, "gloss")
        M.pop()
    M.ball((48, 40, 7), 7, "#ff4f6d", "gloss", n=24)
    M.lathe([(7.06, -1.2), (7.1, 0), (7.06, 1.2)], (48, 40, 7), "#ffffff", "gloss", 48)


WHITE_ = "#fffaf0"


def bear(M, x, y, z, s, fur):
    M.push(x, y, z, scale=s)
    lt = "#f0d2a4"
    M.ball((0, 0, 3.0), 2.9, fur, "cloth", (1.05, .92, 1.05))
    M.ball((0, 1.2, 2.9), 2.1, lt, "cloth", (1, .85, 1.05))
    M.ball((0, .2, 7.2), 2.5, fur, "cloth", (1.08, .95, .95))
    M.ball((0, 2.2, 6.6), 1.15, lt, "cloth", (1.15, .8, .85))
    M.ball((0, 3.05, 7.0), .42, "#2a1a12", "gloss", (1.25, .7, .85))
    for q in (-1, 1):
        M.ball((q * 1.95, 0, 9.1), .95, fur, "cloth", (1, .6, 1))
        M.ball((q * 1.95, .35, 9.1), .58, lt, "cloth", (1, .5, 1))
        M.ball((q * .95, 2.3, 7.75), .33, "#101014", "gloss")
        M.ball((q * .88, 2.58, 7.88), .1, "#ffffff", "glow1", n=5)
        M.ball((q * 1.9, 1.9, 1.0), 1.15, fur, "cloth", (1, 1.4, 1))
        M.ball((q * 1.9, 3.35, 1.05), .7, lt, "cloth", (1, .35, 1))
        M.cyl((q * 2.3, .2, 4.6), (q * 3.3, 1.5, 2.8), .95, .9, fur, "cloth")
        M.ball((q * 3.3, 1.5, 2.8), .95, fur, "cloth")
    for q in (-1, 1):
        M.box((q * .85, 1.95, 5.05), (1.4, .5, 1.0), "#e23b3b", "gloss", .2, rot=(0, q * -14, 0))
    M.ball((0, 2.15, 5.05), .42, "#b32525", "gloss")
    M.pop()


def bunny(M, x, y, z, s, fur):
    M.push(x, y, z, scale=s)
    M.ball((0, 0, 2.8), 2.7, fur, "cloth", (1, .9, 1.05))
    M.ball((0, 1.2, 2.7), 1.9, WHITE_, "cloth", (1, .8, 1.05))
    M.ball((0, .2, 6.7), 2.3, fur, "cloth", (1.08, .95, .95))
    M.ball((0, 2.35, 6.45), .3, "#ff7a9c", "gloss", (1.2, .7, .8))
    for q in (-1, 1):
        M.ball((q * .5, 2.05, 5.95), .62, WHITE_, "cloth", (1, .7, .8))
        M.ball((q * .95, 2.05, 7.2), .33, "#101014", "gloss")
        M.ball((q * .88, 2.33, 7.33), .1, "#ffffff", "glow1", n=5)
        M.ball((q * 1.1, 0, 10.6), 1.0, fur, "cloth", (.85, .5, 2.4))
        M.ball((q * 1.1, .3, 10.5), .62, "#ff9ecb", "cloth", (.85, .45, 2.8))
        M.ball((q * 1.7, 1.9, .9), 1.05, fur, "cloth", (1, 1.5, .9))
        M.cyl((q * 2.1, .2, 4.2), (q * 2.8, 1.5, 2.6), .8, .75, fur, "cloth")
        M.ball((q * 2.8, 1.5, 2.6), .8, fur, "cloth")
    M.pop()


def room(rng, lk):
    M = T.Mesh("cr_room", rng)
    playroom(random.Random(3), M)
    M.build()
    C = T.Mesh("cr_machine", rng)
    machine(C, rng)
    C.build()
    N = T.Mesh("cr_town", random.Random(5))
    mini_town(N, BASE + .9, .235, rng)
    N.build()
    pane("cr_glass", 0, 15.6, (BASE + TOP) / 2 + .4, 42, TOP - BASE - 1.5, .07)
    K.text("THE CLAW", (0, 14.95, TOP + 9), 7.6, "#e2313a", extrude=.35)
    S.point((0, 9, 66), "#fff3dc", 9000.0, 4.0)
    S.point((0, 60, 70), "#ffe6c4", 26000.0, 12.0)


def prize(rng, lk):
    """Inside the prize box: soft floor at z 0, ball pit all round, pink see-through walls, neon PRIZES sign."""
    M = T.Mesh("cp_box", rng)
    M.box((0, 24, -.4), (60, 90, .8), "#ff8fbf", "cloth", .1)
    for i in range(-5, 6):
        for j in range(-3, 13):
            M.box((i * 5.4, j * 5.4, .02), (5.2, 5.2, .1), ("#ffb0d2", "#ff9cc6")[(i + j) % 2], "cloth", .05)
    M.box((0, -17, 30), (62, .6, 60), "#7b2f8f", "gloss", .1)
    for i in range(-5, 6):
        M.box((i * 5.6, -16.6, 30), (.7, .5, 60), "#5a1f70", "gloss", .15)
    for s in (-1, 1):
        M.box((s * 30, 24, 30), (.6, 86, 60), "#8d3aa3", "gloss", .1)
    M.box((0, -16.4, 25.6), (62, 1.6, 1.4), "#ffc531", "metal", .4)
    n = 22
    for i in range(n):
        M.ball((-29 + i * 58 / (n - 1), -15.5, 25.6), .5, "#ffe9a0", "glow2.6", n=7)
    r = random.Random(8)
    cols = ("#ff4f6d", "#4cc9f0", "#ffd23f", "#7ae582", "#b57bff", "#ff9f1c")
    for _ in range(620):                                                   # ball pit banks at the back and the sides
        side = r.random()
        if side < .55:
            x, y = r.uniform(-28, 28), r.uniform(-16, -8.5)
            z = .7 + max(0, (-8.5 - y)) * .55 * r.random()
        else:
            x = r.choice((-1, 1)) * r.uniform(15.5, 28)
            y = r.uniform(-9, 9)
            z = .7 + (abs(x) - 15.5) * .3 * r.random()
        M.ball((x, y, z), .82, r.choice(cols), "gloss", n=8)
    bear(M, -15.5, -9.5, 1.6, 1.75, "#b9743c")
    bunny(M, 15.5, -10, 1.6, 1.8, "#cfe3ff")
    bear(M, 24, -3, 1.4, 1.15, "#f3a6c8")
    M.box((-24, -4, 3.6), (4.6, 4.6, 4.6), "#ffd23f", "gloss", .5, rot=(8, 6, 24))
    M.build()
    K.text("PRIZES", (0, -15.9, 19.5), 6.4, "#ff6fd0", extrude=.3, emit=2.6)
    S.point((0, 13, 20), "#fff0e2", 2600.0, 4.0)
    S.point((0, -9, 19), "#ff7fd8", 900.0, 3.0)
    # beyond the open top: the dim playroom ceiling and a glass wall
    S.plane("cp_out", -300, -300, 300, 300, -1.0, S.mat("cp_out", "#5b4a70", 1.0))
