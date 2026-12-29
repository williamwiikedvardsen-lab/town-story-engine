"""Dance moves on a beat (120 bpm by default = 12 frames per beat at 24 fps). Additive layers, safe over idle poses.

    dance(a, t0, t1, kind, bpm=120)
kinds: floss (arms swing across the hips), pump (one fist up, two-step), wave (noodle arms), robot (stiff snaps),
       star (jumping jacks), spin (a full turn every 2 beats), noodle (everything flops, off balance, silly),
       hype (crowd: both arms up, bouncing), shiver (scared shaking)
"""
import math


def _snap(p, hard=0.3):
    """-1..1 square-ish wave with fast eased travel; p in beats, one full cycle per 2 beats."""
    s = math.sin(math.pi * p)
    return math.tanh(s / hard) / math.tanh(1 / hard)


def _pose(kind, p):
    s, half = _snap(p), abs(math.sin(math.pi * p))
    hop = 0.32 * half
    if kind == "floss":
        d = 1 if int(p) % 4 < 2 else -1
        return {"larm.raise": 32 * s, "rarm.raise": -32 * s, "larm.swing": 34 * d * s, "rarm.swing": 34 * d * s,
                "torso.roll": -13 * s, "head.tilt": 9 * s, "root.x": 0.35 * s, "lleg.raise": 6, "rleg.raise": 6}
    if kind == "pump":
        r = int(p // 4) % 2
        up, dn = ("larm", "rarm") if r else ("rarm", "larm")
        return {up + ".swing": 150 + 24 * _snap(2 * p), dn + ".swing": 28 * s, dn + ".raise": 30,
                "torso.roll": 7 * s, "root.x": 0.7 * s, "root.z": hop, "lleg.swing": 26 * max(0, s),
                "rleg.swing": 26 * max(0, -s), "head.nod": 10 * half}
    if kind == "wave":
        q = math.pi * p
        return {"larm.raise": 78 + 34 * math.sin(q), "rarm.raise": 78 + 34 * math.sin(q + 2.4),
                "torso.roll": 10 * math.sin(q + 1.2), "head.tilt": -12 * math.sin(q + 1.2), "root.z": 0.2 * half,
                "lleg.swing": 14 * math.sin(q), "rleg.swing": -14 * math.sin(q)}
    if kind == "robot":
        k = int(p * 2) % 4
        la, ra = ((90, 0), (90, 90), (0, 90), (160, 20))[k]
        return {"larm.swing": la, "rarm.swing": ra, "head.turn": (28, -28, 28, 0)[k], "torso.twist": (-14, 14, -14, 0)[k],
                "torso.pitch": (0, 6, 0, -5)[k]}
    if kind == "star":
        u = half
        return {"larm.raise": 150 * u, "rarm.raise": 150 * u, "lleg.raise": 26 * u, "rleg.raise": 26 * u, "root.z": 1.5 * u}
    if kind == "spin":
        return {"root.yaw": 180 * p, "larm.raise": 82, "rarm.raise": 82, "root.z": 0.25 * half}
    if kind == "noodle":
        q = math.pi * p
        return {"larm.swing": 95 * math.sin(q), "rarm.swing": 95 * math.sin(q + 2.2), "larm.raise": 40 + 40 * math.sin(2 * q),
                "rarm.raise": 40 + 40 * math.cos(2 * q), "torso.roll": 20 * math.sin(q), "torso.pitch": 9 * math.sin(2 * q),
                "head.tilt": -24 * math.sin(q), "head.turn": 25 * math.sin(q / 2), "lleg.swing": 42 * max(0, math.sin(q)),
                "rleg.swing": 42 * max(0, -math.sin(q)), "root.x": 0.6 * math.sin(q), "root.z": 0.55 * half}
    if kind == "hype":
        return {"larm.swing": 160 + 14 * s, "rarm.swing": 160 - 14 * s, "root.z": 0.7 * half, "torso.roll": 5 * s}
    if kind == "shiver":
        q = 2 * math.pi * p * 5
        return {"torso.roll": 2.4 * math.sin(q), "head.tilt": 3.5 * math.sin(q + 1), "larm.swing": 60 + 4 * math.sin(q),
                "rarm.swing": 60 + 4 * math.cos(q), "larm.twist": 45, "rarm.twist": 45, "root.x": 0.05 * math.sin(q)}
    raise ValueError("unknown dance %r" % kind)


def dance(a, t0, t1, kind, bpm=120.0, phase=0.0):
    @a.layer
    def _dance(actor, t):
        if t < t0 or t > t1:
            return {}
        e = min(1.0, (t - t0) / 0.12, max(0.0, (t1 - t) / 0.12)) if kind != "spin" else 1.0
        return {c: v * e for c, v in _pose(kind, (t - t0) * bpm / 60.0 + phase).items()}
    return t1
