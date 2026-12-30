"""Look at creatures: STYLE="claw,clawcan" SCALE=1 BOXES="x,y,z,width,height[,az];..." [SET=nice_street AT="x,y,z"] [WHO=1]."""
import os, sys
B = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [os.path.join(B, "core"), os.path.join(B, "moves"), os.path.join(B, "camera")]
import anim, shots as C  # noqa


def build():
    e = os.environ
    boxes = [[float(v) for v in b.split(",")] for b in e["BOXES"].split(";")]
    S = anim.Scene("creaturetest", duration=len(boxes) / 24, set_name=e.get("SET", "nice_street"))
    x, y, z = [float(v) for v in e.get("AT", "0,3,0").split(",")]
    for i, st in enumerate(e["STYLE"].split(",")):
        S.props.append(dict(kind="turkey", pos=(x + i * 8, y, z), yaw=0, scale=float(e.get("SCALE", 1)), style=st, path=[]))
        S.actor("p%d" % i, avatar=("red", "mia", "zoe")[i % 3], x=x + i * 8, y=y if e.get("WHO") else -400, yaw=0)
    for i, b in enumerate(boxes):
        p = dict(kind="frame", name="bx%d" % i, pos=b[:3], size=[b[3], 2, b[4]])
        C.shot(S, i / 24, p, size="wide", height="chest", az=b[5] if len(b) > 5 else 0, move="hold")
    return S
