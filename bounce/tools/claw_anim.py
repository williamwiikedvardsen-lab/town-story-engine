"""Smooth animation for "The Claw" creatures (render/claw_kit.py). Keys in a plan beat's "turkeys" entry, each [when, value(, secs)]:
claw:     "open" 0 shut .. 1 wide, "lid" 0 shut .. 1 open eye, "look": [["w3", x, z]], "turn" degrees,
          "sway" degrees of swing (0 while it carries someone), "shake": [["w2", "w6"]] rattles, "blink": false
clawbaby: "lid", "look", "op" mouth open 0..1, "smile" 0..1, "nod"/"tilt"/"yaw" of the head in degrees, "laugh": [[a, b]]"""
import math
import random

from moon_anim import _ease

FPS = 24


def build(tk, at, dur):
    n, claw = int(math.ceil(dur * FPS)) + 2, tk["style"].split(":")[0] == "claw"
    rest = dict(open=0.0 if "shut" in tk["style"] else 1.0, lid=1.0, turn=0.0, sway=0.0) if claw else dict(lid=.8, op=.3, smile=.7, nod=0.0, tilt=0.0, yaw=0.0)
    tr = {k: [(0.0, .01, v)] for k, v in rest.items()}
    for k in rest:
        for key in tk.get(k, []):
            tr[k].append((at(key[0]), key[2] if len(key) > 2 else .3, key[1]))
    tr["lx"], tr["lz"] = [(0.0, .01, 0.0)], [(0.0, .01, 0.0)]
    for w, x, z in tk.get("look", []):
        tr["lx"].append((at(w), .16, x))
        tr["lz"].append((at(w), .16, z))

    def val(k, t):
        ks = tr[k][:1] + sorted(tr[k][1:])
        v = ks[0][2]
        for t0, d, x in ks[1:]:
            if t >= t0:
                v += (x - v) * _ease((t - t0) / max(d, .01))
        return v
    rg, blinks, out = random.Random(5), [], []
    if tk.get("blink") is not False:
        t = .9
        while t < dur:
            blinks.append(t)
            t += rg.uniform(1.6, 2.8)
    for i in range(n):
        t = i / FPS
        p = {k: val(k, t) for k in tr}
        for b in blinks:
            if 0 <= t - b <= .3:
                p["lid"] *= 1 - math.sin(math.pi * (t - b) / .3) ** .6
        if claw:
            sw = p.pop("sway")
            p["swy"], p["swx"] = sw * math.sin(t * 2.6), sw * .5 * math.sin(t * 1.9 + 1)
            p["grip"] = .5 * math.sin(t * 3.1)
            for a, b in tk.get("shake", []):
                e = _ease((t - at(a)) / .15) * (1 - _ease((t - at(b)) / .15))
                p["swy"] += e * .55 * math.sin(t * 47)
                p["swx"] += e * .4 * math.sin(t * 39)
                p["grip"] += e * 4 * math.sin(t * 43)
        else:
            p["nod"] += 1.2 * math.sin(t * 1.9)
            p["tilt"] += 1.6 * math.sin(t * 1.3)
            for a, b in tk.get("laugh", []):
                e = _ease((t - at(a)) / .15) * (1 - _ease((t - at(b)) / .2))
                p["op"] = p["op"] * (1 - e) + e * (.65 + .3 * math.sin(t * 24))
                p["nod"] += e * 3.5 * math.sin(t * 24)
        out.append({k: round(v, 4) for k, v in p.items()})
    return dict(anim=out, anim_fps=FPS)
