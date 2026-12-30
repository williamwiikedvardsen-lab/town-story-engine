"""Smooth animation for the Tooth Fairy creatures (render/fairy_kit.py). Plan keys in a beat's "turkeys" entry:
fairy:   any number track as [[when, value(, secs)], ...]: "lid" 0 shut..1 wide, "op" mouth 0..1, "sm" grin 0..1 (style fairy:grin),
         "nod" (+ looks down), "tilt", "yaw", "lean" (+ forward), single arm numbers lo lf le lc lw / ro rf re rc rw;
         "arms": [[when, "reach"(, secs)(, "l"|"r")]] named poses; "look": [[when, x, z]]; "talk"/"cry"/"shake": [[a, b]];
         "beat" wing speed (default 1), "blink": false, "still": true (no floating)
fairyarm: "out" "fwd" "elbow" "curl" "wrist", "creep": true (fingers walk). fairyteeth: "chatter": [[a, b]], "hop": [[a, b]]
fairyjar: "burst": when"""
import math
import random

from moon_anim import _ease

FPS = 24
ARMS = dict(rest=(22, 8, 35, .35, 0), reach=(12, 80, 14, .08, 10), grab=(4, 62, 45, .8, 15), scare=(62, 45, 95, .25, -25), up=(150, 8, 25, .05, 0),
            carry=(6, 30, 95, .75, 0), cry=(6, 62, 128, .55, 25), menace=(35, 38, 105, .45, 20), wide=(88, 10, 12, .1, 0), hold=(10, 48, 70, .5, 10), down=(14, 0, 12, .3, 0))
REST = dict(fairy=dict(lid=.72, op=0.0, sm=1.0, nod=0.0, tilt=0.0, yaw=0.0, lean=0.0), arm=dict(out=0.0, fwd=80.0, elbow=10.0, curl=.2, wrist=0.0))


def build(tk, at, dur):
    n, kind = int(math.ceil(dur * FPS)) + 2, tk["style"].split(":")[0]
    span = lambda key: [(at(a), at(b)) for a, b in tk.get(key, [])]
    env = lambda sp, t, d=.15: max([_ease((t - a) / d) * (1 - _ease((t - b) / d)) for a, b in sp] or [0.0])
    if kind == "fairyteeth":
        ch, hp = span("chatter"), span("hop")
        return dict(anim=[dict(op=round(.12 + env(ch, i / FPS, .08) * (.45 + .45 * math.sin(i / FPS * 44)), 3), hop=round(env(hp, i / FPS, .08) * abs(math.sin(i / FPS * 15)) * .8, 3),
                               tilt=round(env(hp, i / FPS, .08) * 9 * math.sin(i / FPS * 15), 2)) for i in range(n)], anim_fps=FPS)
    if kind == "fairyjar":
        t0 = at(tk["burst"]) if "burst" in tk else 1e9
        return dict(anim=[dict(burst=round(max(0, i / FPS - t0) * 2.2 / (1 + max(0, i / FPS - t0)), 4), tb=round(min(max(0, i / FPS - t0), 3), 4)) for i in range(n)], anim_fps=FPS)
    rest = dict(REST["arm" if kind == "fairyarm" else "fairy"])
    if kind == "fairy":
        for s in "lr":
            rest.update({s + q: v for q, v in zip("ofecw", ARMS["rest"])})
    tr = {k: [(-1.0, .01, v)] for k, v in rest.items()}
    for w, name, *o in tk.get("arms", []):
        d = next((x for x in o if not isinstance(x, str)), .35)
        for s in next((x for x in o if isinstance(x, str)), "lr"):
            for q, v in zip("ofecw", ARMS[name]):
                tr[s + q].append((at(w), d, v))
    for k in rest:
        for key in tk.get(k, []):
            tr[k].append((at(key[0]), key[2] if len(key) > 2 else .3, key[1]))
    if kind == "fairy":
        tr["lx"], tr["lz"] = [(-1.0, .01, 0.0)], [(-1.0, .01, 0.0)]
        for w, x, z in tk.get("look", []):
            tr["lx"].append((at(w), .16, x))
            tr["lz"].append((at(w), .16, z))

    def val(k, t):
        ks = tr[k][:1] + sorted(tr[k][1:])
        v = ks[0][2]
        for t0, d, x in ks[1:]:
            if t >= t0:
                v += (x - v) * (1.0 if t0 <= 0 else _ease((t - t0) / max(d, .01)))   # keys at 0 are already there
        return v
    rg, blinks, out = random.Random(5), [], []
    t = 1.3
    while t < dur and tk.get("blink") is not False:
        blinks.append(t)
        t += rg.uniform(1.9, 3.2)
    talk, cry, shake = span("talk"), span("cry"), span("shake")
    for i in range(n):
        t = i / FPS
        p = {k: val(k, t) for k in tr}
        if kind == "fairyarm":
            if tk.get("creep"):
                p["curl"] += .13 * math.sin(t * 7)
                p["wrist"] += 7 * math.sin(t * 3.1)
                p["elbow"] += 5 * math.sin(t * 2.3)
        else:
            for b in blinks:
                if 0 <= t - b <= .26:
                    p["lid"] *= 1 - math.sin(math.pi * (t - b) / .26) ** .6
            sp = tk.get("beat", 1.0)
            p["flap"] = 26 * math.sin(t * 9 * sp)
            p["bob"] = 0.0 if tk.get("still") else .28 * math.sin(t * 9 * sp - 1.2) + .12 * math.sin(t * 2.1)
            p["tilt"] += 3.0 * math.sin(t * 1.3)
            p["nod"] += 1.5 * math.sin(t * 1.9)
            for s, ph in (("l", 0), ("r", 1.4)):
                p[s + "c"] += .1 * math.sin(t * 4.3 + ph)
                p[s + "w"] += 5 * math.sin(t * 2.2 + ph)
                p[s + "f"] += 2.5 * math.sin(t * 1.7 + ph)
            e = env(talk, t)
            p["op"] = p["op"] * (1 - e) + e * max(.12, .3 + .28 * math.sin(t * 19) + .12 * math.sin(t * 31))
            e = env(cry, t)
            p["bob"] += e * .1 * math.sin(t * 30)
            p["nod"] += e * 4 * math.sin(t * 15)
            e = env(shake, t, .08)
            p["yaw"] += e * 9 * math.sin(t * 34)
            p["lf"] += e * 12 * math.sin(t * 31)
            p["rf"] += e * 12 * math.sin(t * 29 + 1)
        out.append({k: round(v, 4) for k, v in p.items()})
    return dict(anim=out, anim_fps=FPS)
