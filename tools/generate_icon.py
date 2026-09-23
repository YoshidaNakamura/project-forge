#!/usr/bin/env python3
"""The game's icon: the night-shift worker, in the game's own pixels.

Until 2026-09-24 the icon was an amber hazard triangle on a dark plate - a
shape that survives at sixteen pixels, but on a desktop or a taskbar it read
as a system warning, not a game. The icon is now the player character's
head and shoulders, cut from the worker's own sprite (tools/build_cast_hd.py)
at 1:1 on a 32x32 plate: the dark crop, the face, the amber reflective bands
on the shoulders that are the player's colour everywhere in the game, and a
stepped steel-blue backlight behind the head so the dark hair's silhouette
holds on a dark taskbar (an amber one was the hair's own brown at 16 px). Sizes that are whole multiples of 32 are that master scaled by
nearest neighbour - pixel art stays pixel art; 16, 24 and 48 are boxed down
from the largest.

Same rules as every asset: procedural, original, the game's own art.

Run:  .venv/Scripts/python.exe tools/generate_icon.py
Out:  icon.png (256x256, project.godot's config/icon; the web favicon)
      icon.ico (16, 24, 32, 48, 64, 128, 256; the Windows executable)
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_cast_hd  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
OUT_PNG = ROOT / "icon.png"
OUT_ICO = ROOT / "icon.ico"

MASTER = 32
PLATE = (9, 11, 18, 255)
PLATE_EDGE = (46, 58, 76, 255)
PLATE_RIM = (70, 84, 102, 255)
BACKLIGHT = (92, 118, 150)
# The worker's head and shoulders in the front-facing idle frame (32x48).
CROP = (3, 1, 29, 27)
PLACE = (3, 5)


def master() -> Image.Image:
    img = Image.new("RGBA", (MASTER, MASTER), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    # The plate: a rounded square with a one-pixel rim, the interface's steel.
    draw.rounded_rectangle([0, 0, MASTER - 1, MASTER - 1], radius=6, fill=PLATE, outline=PLATE_EDGE)
    for x in range(6, MASTER - 6):
        img.putpixel((x, 1), PLATE_RIM)
    # A steel-blue backlight behind the head, stepped so it stays pixel art.
    cx, cy = PLACE[0] + 13, PLACE[1] + 9
    for y in range(2, MASTER - 2):
        for x in range(2, MASTER - 2):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            step = 0.62 if d < 7 else (0.42 if d < 10 else (0.22 if d < 13 else 0.0))
            if step and img.getpixel((x, y))[3] > 0:
                r, g, b, a = img.getpixel((x, y))
                img.putpixel((x, y), (round(r + (BACKLIGHT[0] - r) * step),
                                      round(g + (BACKLIGHT[1] - g) * step),
                                      round(b + (BACKLIGHT[2] - b) * step), a))
    worker = build_cast_hd.worker_frame("S", "idle", 0).crop(CROP)
    # Clip the figure to the plate's inside so the shoulders end at its rim.
    inside = Image.new("L", (MASTER, MASTER), 0)
    ImageDraw.Draw(inside).rounded_rectangle([1, 1, MASTER - 2, MASTER - 2], radius=5, fill=255)
    layer = Image.new("RGBA", (MASTER, MASTER), (0, 0, 0, 0))
    layer.alpha_composite(worker, PLACE)
    layer.putalpha(Image.composite(layer.getchannel("A"), Image.new("L", (MASTER, MASTER), 0), inside))
    img.alpha_composite(layer)
    return img


def sizes(base: Image.Image) -> dict[int, Image.Image]:
    out = {}
    for scale in (1, 2, 4, 8):
        out[MASTER * scale] = base.resize((MASTER * scale, MASTER * scale), Image.NEAREST)
    large = out[256]
    for size in (16, 24, 48):
        out[size] = large.resize((size, size), Image.LANCZOS)
    return out


def main() -> int:
    base = master()
    built = sizes(base)
    built[256].save(OUT_PNG)
    order = [256, 128, 64, 48, 32, 24, 16]
    built[256].save(OUT_ICO, sizes=[(s, s) for s in order],
                    append_images=[built[s] for s in order[1:]])
    print("wrote", OUT_PNG, "and", OUT_ICO)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
