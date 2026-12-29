"""Silent dance breaks: beats in plan.json with "gap": seconds (and "text": "") get silence cut into the voice.

    python bounce/tools/vo_gaps.py <clip_dir>        after vo_prep (make_video.py voice runs it for you)
Writes audio/vo.wav + timings.json (words moved, "gaps": [[t0, t1], ...]). In a gap there are no captions, and mix.py
mutes music and effects, so the user can lay their own song there. Originals: audio/vo_nogap.wav, timings_nogap.json.
"""
import json
import os
import sys
import wave

import numpy as np

clip = sys.argv[1]
P = lambda *a: os.path.join(clip, *a)  # noqa: E731
plan = json.load(open(P("plan.json"), encoding="utf8"))
if not any(b.get("gap") for b in plan["beats"]):
    sys.exit(0)
if "--redo" in sys.argv or not os.path.exists(P("timings_nogap.json")) or "gaps" not in json.load(open(P("timings.json"))):
    os.replace(P("timings.json"), P("timings_nogap.json"))
    os.replace(P("audio", "vo.wav"), P("audio", "vo_nogap.wav"))
tm = json.load(open(P("timings_nogap.json")))
w = wave.open(P("audio", "vo_nogap.wav"))
sr = w.getframerate()
x = np.frombuffer(w.readframes(w.getnframes()), np.int16)
w.close()
times, out, last, shift, k, gaps, at = [list(t) for t in tm["times"]], [], 0, 0.0, 0, [], []
for b in plan["beats"]:
    if b.get("gap"):
        a, z = tm["times"][k - 1][1], tm["times"][k][0]
        lo, hi = int(max(0, a - 0.12) * sr), int((z + 0.05) * sr)          # cut at the quietest 20 ms near the word gap
        n = int(0.02 * sr)
        c = min(range(lo, max(lo + 1, hi - n), n // 2), key=lambda i: float(np.abs(x[i:i + n].astype(float)).mean())) + n // 2
        out += [x[last:c], np.zeros(int(b["gap"] * sr), np.int16)]
        gaps.append([round(c / sr + shift, 3), round(c / sr + shift + b["gap"], 3)])
        last, shift = c, shift + b["gap"]
        at.append((k, shift))
    k += len(b["text"].split())
out.append(x[last:])
for i, t in enumerate(times):
    s = max([sh for (kk, sh) in at if i >= kk] or [0.0])
    times[i] = [round(t[0] + s, 3), round(t[1] + s, 3)]
for g, (kk, _s) in zip(gaps, at):                                          # word edges never reach into the gap
    times[kk][0] = max(times[kk][0], g[1])
    times[kk - 1][1] = min(times[kk - 1][1], g[0])
w = wave.open(P("audio", "vo.wav"), "w")
w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
w.writeframes(np.concatenate(out).tobytes()); w.close()
json.dump(dict(words=tm["words"], times=times, duration=round(tm["duration"] + shift, 3), gaps=gaps), open(P("timings.json"), "w"), indent=0)
print("dance breaks:", gaps, "total %.1fs" % (tm["duration"] + shift))
