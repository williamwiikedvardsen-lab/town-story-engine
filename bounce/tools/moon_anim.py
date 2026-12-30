"""Smooth animation for Mister Moon (creature styles "moon" and "moonhand", render/moon_giant.py).

In a plan beat's "turkeys" entry:
  "face":  [["w2", "grin"], ["w5", {"smile": -1, "worry": 0.3}, 0.6]]   ease to a face (name or numbers), over 0.4 s or n s
  "look":  [["w3", 0.8, -0.4]]      eyes to x (-1..1, + = towards world +x), z (-1..1); quick like real eyes
  "talk":  [["w1", "w7"]]           mouth moves between these words
  "blink": ["w4"] or false          extra blinks / no automatic blinking
  "wave":  [["w3", "w9"]]           (moonhand) rocks from side to side
"""
import math
import random

REST = dict(amt=1.0, lid=1.0, wide=0.0, smile=0.10, worry=0.0, op=0.0, lx=0.0, lz=0.0)
FACES = dict(closed=dict(lid=0.0), sleepy=dict(lid=0.5), wide=dict(wide=1.0), smile=dict(smile=0.62, worry=-0.10),
             grin=dict(smile=0.95, worry=-0.10, op=1.0), sad=dict(smile=-1.15, worry=0.30), talk=dict(op=0.8), blank=dict(amt=0.0, lid=0.0),
             mom=dict(worry=-0.28), neutral=dict())
FPS = 24


def _ease(u):
    u = max(0.0, min(1.0, u))
    return u * u * u * (u * (6 * u - 15) + 10)


def _named(f):
    return {**REST, **FACES[f]} if isinstance(f, str) else dict(f)


def build(tk, at, dur):
    n = int(math.ceil(dur * FPS)) + 2
    style = str(tk["style"]).split(":")
    if style[0] == "moonhand":
        out = []
        for i in range(n):
            t, roll = i / FPS, 1.5 * math.sin(i / FPS * 1.7)
            for (a, b) in tk.get("wave", []):
                a, b = at(a), at(b)
                e = _ease((t - a) / 0.35) * (1 - _ease((t - b) / 0.35))
                roll += 17 * e * math.sin((t - a) * 2 * math.pi * 1.35)
            out.append(dict(roll=round(roll, 3)))
        return dict(anim=out, anim_fps=FPS)
    cur = dict(REST)
    for o in style[1:]:
        cur.update(FACES.get(o, {}))
    tracks = {k: [(0.0, 0.01, v)] for k, v in cur.items()}
    for key in tk.get("face", []):
        d = key[2] if len(key) > 2 else 0.4
        for k, v in _named(key[1]).items():
            if k not in ("lx", "lz") or not isinstance(key[1], str):
                tracks[k].append((at(key[0]), d, v))
    for (w, x, z) in tk.get("look", []):
        tracks["lx"].append((at(w), 0.13, x))
        tracks["lz"].append((at(w), 0.13, z))

    def val(k, t):
        v = None
        for (t0, d, x) in sorted(tracks[k]):
            if v is None:
                v = x
            elif t >= t0:
                v += (x - v) * _ease((t - t0) / d)
        return v

    rg = random.Random(7)
    blinks = [at(w) for w in (tk.get("blink") or [])]
    if tk.get("blink") is not False:
        t = 1.1
        while t < dur - 0.3:
            if all(abs(t - b) > 0.7 for b in blinks):
                blinks.append(t)
            t += rg.uniform(1.9, 3.2)
    jit = [(rg.uniform(-0.05, 0.05), rg.uniform(-0.05, 0.05)) for _ in range(int(dur / 0.7) + 2)]
    out = []
    for i in range(n):
        t = i / FPS
        p = {k: val(k, t) for k in tracks}
        for b in blinks:                                    # shuts in 0.13 s, holds, opens slower (giant, heavy lids)
            q = t - b
            if 0 <= q <= 0.48:
                p["lid"] *= 1 - (_ease(q / 0.13) if q < 0.17 else 1 - _ease((q - 0.17) / 0.31))
        for (a, b) in tk.get("talk", []):
            a, b = at(a), at(b)
            if a <= t <= b:
                w = _ease((t - a) / 0.1) * _ease((b - t) / 0.1)
                p["op"] = max(p["op"] * (1 - w), w * (0.12 + 0.75 * abs(math.sin(t * 13.0) * math.sin(t * 5.3 + 1.0))))
        j = int(t / 0.7)
        u = _ease((t / 0.7 - j) / 0.12)
        for m, k in enumerate(("lx", "lz")):                # tiny restless eye darts keep him alive
            p0 = jit[j - 1][m] if j else 0.0
            p[k] += p0 + (jit[j][m] - p0) * u
        out.append({k: round(v, 4) for k, v in p.items()})
    return dict(anim=out, anim_fps=FPS)
