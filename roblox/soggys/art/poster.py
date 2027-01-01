"""Makes the old park poster (art/poster.png): Soggy when he was new, then years of damp and one angry marker pen.

Run:  python art/poster.py          (needs: pip install bpy numpy pillow)
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
import numpy as np  # noqa: E402
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont  # noqa: E402

import draw  # noqa: E402
import soggy  # noqa: E402
from kit import Mesh, fbm, mix, ramp, rot  # noqa: E402
from park import FONT  # noqa: E402

W, H = 576, 768
BIG = 2  # drawn larger first, then made smaller, so the edges are smooth
YELLOW, CREAM, ORANGE, WHITE = (255, 205, 40), (255, 240, 190), (250, 130, 30), (250, 250, 245)


def new_soggy():
    """Clean, bright, two eyes, no teeth, waving."""
    pieces = soggy.build()
    face = Mesh()
    v, f = soggy.bill([(7.55, -1.1), (7.5, -1.55), (7.42, -2.0), (7.36, -2.4), (7.36, -2.72), (7.38, -2.9)], [1.25, 1.42, 1.5, 1.42, 1.15, 0.72], 0.24, 0.5, True)
    face.add(v, f, ORANGE)
    for s in (-1, 1):
        c = np.array([0.74 * s, 8.35, -1.42])
        face.egg(c, (0.6, 0.68, 0.42), WHITE, seg=28, rings=16)
        face.egg(c + [-0.1 * s, -0.08, -0.33], (0.33, 0.42, 0.13), (20, 20, 24), seg=20, rings=10)
        face.egg(c + [-0.2 * s, 0.1, -0.46], (0.1, 0.12, 0.05), WHITE, seg=12, rings=8)
    jaw = Mesh()
    v, f = soggy.bill([(6.98, -0.95), (6.9, -1.45), (6.82, -1.9), (6.8, -2.3), (6.84, -2.6)], [1.1, 1.25, 1.3, 1.15, 0.7], 0.17, 0.42, False)
    jaw.add(v, f, (226, 104, 24))
    jaw.egg((0, 7.05, -1.2), (1.05, 0.3, 1.1), (150, 40, 40), seg=18, rings=10)
    shoulder = np.array(soggy.JOINTS["ArmR"][1])
    elbow = np.array(soggy.JOINTS["HandR"][1])
    up, more = rot(0, 0, 118), rot(-10, 0, 34)
    for name, (joint, _, mesh) in pieces.items():
        if name == "SoggySpark":
            continue
        v, f, c = mesh.arrays()
        if name in ("SoggyFace", "SoggyJaw"):
            v, f, c = (face if name == "SoggyFace" else jaw).arrays()
        elif name == "SoggyRing":
            a = np.degrees(np.arctan2(v[:, 2], v[:, 0])) % 60
            c = np.where((a < 30)[:, None], (230, 40, 40), WHITE).astype(float)
        else:
            c = np.tile(np.array(YELLOW, float), (len(v), 1))
            if "Foot" in name:
                c[:] = ORANGE
            if "Hand" in name:
                c[v[:, 1] < 2.42] = WHITE
            if name == "SoggyBody":
                belly = ramp(1 - ((v[:, 0] / 1.45) ** 2 + ((v[:, 1] - 4.0) / 1.9) ** 2), 0, 0.12) * (v[:, 2] < -0.3)
                c = mix(c, CREAM, belly)
        if joint == "HandR":
            v = (v - elbow) @ more.T + elbow
        if joint in ("ArmR", "HandR"):
            v = (v - shoulder) @ up.T + shoulder
        draw.place(name, (v, f, c), "SmoothPlastic")


def duck_picture():
    draw.start()
    new_soggy()
    draw.light("SUN", (-20, 40, -50), (255, 250, 240), 3.2, aim_at=(0, 4, 0))
    bpy.context.scene.render.film_transparent = True
    path = os.path.join(HERE, "duck.tmp.png")
    draw.shoot(path, (-1.2, 5.6, -24), (0.5, 5.2, 0), 32, (W * BIG, W * BIG), 24, (255, 255, 255), 0.75, 0.3)
    picture = Image.open(path).convert("RGBA")
    clear = picture.getchannel("A")
    picture = ImageEnhance.Brightness(ImageEnhance.Color(picture.convert("RGB")).enhance(2.3)).enhance(0.93).convert("RGBA")
    picture.putalpha(clear)
    os.remove(path)
    return picture


def main():
    w, h = W * BIG, H * BIG
    page = Image.new("RGB", (w, h), (250, 226, 170))
    d = ImageDraw.Draw(page)
    mid = (w * 0.5, h * 0.56)
    for i in range(18):  # sunburst
        a, b = math.radians(i * 20), math.radians(i * 20 + 10)
        d.polygon([mid, (mid[0] + 3000 * math.cos(a), mid[1] + 3000 * math.sin(a)), (mid[0] + 3000 * math.cos(b), mid[1] + 3000 * math.sin(b))], fill=(246, 176, 92))
    d.line([(w * 1.05, h * 0.3), (w * 0.84, h * 0.42), (w * 0.95, h * 0.58), (w * 0.8, h * 0.76)], fill=(34, 138, 142), width=130, joint="curve")
    d.line([(w * 1.05, h * 0.3), (w * 0.84, h * 0.42), (w * 0.95, h * 0.58), (w * 0.8, h * 0.76)], fill=(70, 186, 186), width=84, joint="curve")

    def wave(y, size, color):
        d.polygon([(0, h)] + [(x, y + size * math.sin(x / w * 2 * math.pi * 4 + y)) for x in range(0, w + 8, 8)] + [(w, h)], fill=color)

    wave(h * 0.77, 16, (60, 160, 200))
    duck = duck_picture()
    shade = Image.new("RGBA", duck.size, (20, 50, 90, 255))
    shade.putalpha(duck.getchannel("A").filter(ImageFilter.MaxFilter(13)))
    spot = (0, int(h * 0.215))
    page.paste(shade, spot, shade)  # a thick dark outline, like a cartoon print
    page.paste(duck, spot, duck)
    wave(h * 0.855, 14, (34, 116, 176))

    def words(text, size, y, fill, edge, width):
        font = ImageFont.truetype(FONT, size)
        font.set_variation_by_axes([700, 100] if len(font.get_variation_axes()) > 1 else [700])
        d.text((w / 2, y), text, font=font, anchor="mm", fill=fill, stroke_width=width, stroke_fill=edge)

    words("COME SWIM WITH", 112, h * 0.075, (255, 250, 230), (196, 48, 40), 16)
    words("SOGGY!", 218, h * 0.185, (255, 214, 50), (196, 48, 40), 22)
    words("FUN FOR THE WHOLE FAMILY", 62, h * 0.915, (255, 250, 230), (16, 70, 120), 8)
    words("summer 1998", 46, h * 0.965, (255, 250, 230), (16, 70, 120), 6)
    page = page.resize((W, H), Image.LANCZOS)

    # ---------- years in a wet park ----------
    a = np.asarray(page, float)
    gx, gy = np.meshgrid(np.arange(W), np.arange(H))
    p = np.stack([gx.ravel() / 60.0, gy.ravel() / 60.0, np.zeros(W * H)], 1)

    def cloud(scale, seed):
        return fbm(p, scale, 5, seed).reshape(H, W)

    gray = a.mean(2, keepdims=True)
    a = mix(a, gray * [1.0, 0.93, 0.78], np.full((H, W), 0.38))
    dots = (np.sin((gx + gy) * 1.15) * np.sin((gx - gy) * 1.15))[..., None]
    a = a * (1 + 0.05 * dots)
    a = mix(a, (118, 96, 60), 0.55 * ramp(cloud(0.5, 3), 0.5, 0.68))  # water stains
    edge = np.minimum(np.minimum(gx, W - gx) / W, np.minimum(gy, H - gy) / H)
    a = mix(a, (44, 50, 32), 0.9 * ramp(0.11 - edge + 0.22 * (cloud(0.9, 7) - 0.5), 0.0, 0.12))  # mould from the edges
    drips = fbm(p * [2.2, 0.14, 1], 1, 3, 9).reshape(H, W)
    a = mix(a, (58, 50, 36), 0.5 * ramp(drips, 0.55, 0.75) * ramp(gy / H, 0.1, 0.5))
    page = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))

    # someone really did not like that eye
    d = ImageDraw.Draw(page)
    rng = np.random.default_rng(4)
    eye = EYE
    pen = [(eye[0] + rng.normal(0, 15), eye[1] + rng.normal(0, 17)) for _ in range(34)]
    d.line(pen, fill=(14, 12, 12), width=5, joint="curve")
    for k in range(3):
        x = eye[0] + (k - 1) * 11
        d.line([(x, eye[1] + 12), (x + rng.normal(0, 3), eye[1] + 48 + rng.uniform(0, 34))], fill=(14, 12, 12), width=3)
    # torn corners and folds
    a = np.asarray(page, float)
    fold = np.exp(-((gy - H * 0.5) / 1.6) ** 2) + np.exp(-((gx - W * 0.5) / 1.6) ** 2)
    a = mix(a, (236, 226, 200), 0.35 * np.clip(fold, 0, 1) * ramp(cloud(2.5, 12), 0.35, 0.6))
    page = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert("RGBA")
    tear = np.full((H, W), 255, np.uint8)
    rough = cloud(1.6, 21) * 46
    corner = np.minimum.reduce([gx + gy * 0.8 + 18, (W - gx) * 0.9 + gy + 34, gx + (H - gy) + 44, (W - gx) + (H - gy) * 0.8 - 14])
    tear[(corner < 30 + rough) | (np.minimum(np.minimum(gx, W - 1 - gx), np.minimum(gy, H - 1 - gy)) < (rough - 18) * 0.35)] = 0
    page.putalpha(Image.fromarray(tear))
    page.save(os.path.join(HERE, "poster.png"))
    # the same poster after he has left it: a hole where he was
    hole = Image.new("L", (w, h), 0)
    hole.paste(shade.getchannel("A"), spot)
    hole = np.asarray(hole.resize((W, H), Image.LANCZOS), float) / 255 + 0.5 * (cloud(5, 31) - 0.5)
    hole[: int(H * 0.27)] = 0
    hole[int(H * 0.85):] = 0
    gone = np.asarray(page).copy()
    rim = ramp(hole, 0.2, 0.5)
    gone[..., :3] = mix(gone[..., :3].astype(float), (238, 230, 208), rim * (hole < 0.56)).astype(np.uint8)  # torn paper is white
    gone[..., 3] = np.where(hole > 0.56, 0, gone[..., 3])
    Image.fromarray(gone).save(os.path.join(HERE, "poster_gone.png"))


EYE = (262, 316)  # on the finished poster

if __name__ == "__main__":
    main()
