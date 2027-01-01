"""Finishes the title picture and packs the pictures for the game into art/pictures.json.

Run after art/poster.py:  python art/pictures.py
"""
import base64
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "../../../assets/fonts/Fredoka-var.ttf")


def title():
    """The ForgeGUI picture, with its empty black corner turned back into sky, and the name in neon."""
    a = np.asarray(Image.open(os.path.join(HERE, "thumbnail_forge.png")).convert("RGB"), float).copy()
    h, w = a.shape[:2]
    x1, y1 = 392, 296
    sky = a[:y1, x1 + 4:x1 + 70].mean(1)
    for k in range(3):
        sky[:, k] = np.convolve(np.pad(sky[:, k], 20, "edge"), np.ones(41) / 41, "valid")
    rng = np.random.default_rng(2)
    cloud = np.zeros((y1, x1))
    for cells, power in ((5, 1.0), (11, 0.5), (23, 0.25)):
        small = Image.fromarray((rng.random((cells, cells * 2)) * 255).astype(np.uint8)).resize((x1, y1), Image.BICUBIC)
        cloud += (np.asarray(small, float) / 255 - 0.5) * power
    across = np.linspace(0.55, 1, x1)[None, :]
    new = sky[:, None, :] * (across * (1 + 0.35 * cloud))[..., None] + rng.normal(0, 1.2, (y1, x1, 1))
    gx, gy = np.meshgrid(np.arange(x1), np.arange(y1))
    keep = np.clip(np.minimum(x1 - gx, (y1 - gy)) / 9.0, 0, 1)[..., None]  # soft edges
    a[:y1, :x1] = a[:y1, :x1] * (1 - keep) + new * keep
    page = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))

    glow = Image.new("RGB", (w, h))
    tubes = Image.new("RGB", (w, h))
    for text, size, y, color in (("SOGGY'S", 118, 92, (70, 255, 226)), ("SPLASH PARK", 62, 178, (255, 84, 128))):
        font = ImageFont.truetype(FONT, size)
        font.set_variation_by_axes([700, 100] if len(font.get_variation_axes()) > 1 else [700])
        ImageDraw.Draw(glow).text((252, y), text, font=font, anchor="mm", fill=color)
        ImageDraw.Draw(tubes).text((252, y), text, font=font, anchor="mm", fill=tuple(int(c + (255 - c) * 0.72) for c in color))
    light = np.asarray(page, float)
    for blur, power in ((34, 0.9), (12, 0.7), (4, 0.5)):
        soft = np.asarray(glow.filter(ImageFilter.GaussianBlur(blur)), float) * power
        light = 255 - (255 - light) * (255 - np.clip(soft, 0, 255)) / 255
    top = np.asarray(tubes, float)
    light = np.maximum(light, top)
    page = Image.fromarray(np.clip(light, 0, 255).astype(np.uint8))
    page.save(os.path.join(HERE, "thumbnail.png"))
    return page


def pack(picture, size):
    """256 colors, one byte for each dot. Color 255 is see-through."""
    picture = picture.convert("RGBA").resize(size, Image.LANCZOS)
    flat = picture.convert("RGB").quantize(255, dither=Image.Dither.FLOYDSTEINBERG)
    dots = np.asarray(flat).copy()
    dots[np.asarray(picture)[..., 3] < 128] = 255
    colors = (flat.getpalette() + [0] * 768)[:765] + [0, 0, 0]
    return {"width": size[0], "height": size[1], "colors": base64.b64encode(bytes(colors)).decode(), "data": base64.b64encode(dots.astype(np.uint8).tobytes()).decode()}


def main():
    out = {"Title": pack(title(), (1020, 570))}
    for name, file in (("Poster", "poster.png"), ("PosterGone", "poster_gone.png")):
        out[name] = pack(Image.open(os.path.join(HERE, file)), (432, 576))
    with open(os.path.join(HERE, "pictures.json"), "w") as f:
        json.dump(out, f)
    print("packed", ", ".join(out))


if __name__ == "__main__":
    sys.exit(main())
