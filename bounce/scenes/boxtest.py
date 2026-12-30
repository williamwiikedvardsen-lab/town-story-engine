"""Look at a set from any distance: SET=<name> BOXES="x,y,z,width,height[,az];..." python bounce/run.py bounce/scenes/boxtest.py
--sheet-only --out <dir> -> one still per box (z = bottom of the framed area)."""
import os, sys
B = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [os.path.join(B, "core"), os.path.join(B, "moves"), os.path.join(B, "camera")]
import anim, shots as C  # noqa


def build():
    name = os.environ["SET"]
    boxes = [[float(v) for v in b.split(",")] for b in os.environ["BOXES"].split(";")]
    S = anim.Scene("boxtest_" + name, duration=len(boxes) / 24, set_name=name)
    if os.environ.get("LOOK"):
        S.look = os.environ["LOOK"]
    S.actor("leo", avatar="red", x=0.0, y=1.0, yaw=0)
    for i, b in enumerate(boxes):
        p = dict(kind="frame", name="bx%d" % i, pos=[b[0], b[1], b[2]], size=[b[3], 2, b[4]])
        C.shot(S, i / 24, p, size="wide", height="chest", az=b[5] if len(b) > 5 else 0, move="hold")
    return S
