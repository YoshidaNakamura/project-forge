#!/usr/bin/env python3
"""The game's icon, drawn from its own palette.

Until this existed the browser tab showed Godot's default robot - a stranger's
face on the front door. The icon is the cover's anchor motif at stamp size:
the amber hazard triangle on a dark plate, because at 16 pixels in a tab row
a shape survives where a scene cannot.

Same rules as every asset: procedural, original, palette-bound.

Run:  .venv/Scripts/python.exe tools/generate_icon.py
Out:  icon.png (256x256, referenced by project.godot)
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_prototype_art import AMBER, DEEP, EDGE, STEEL, VOID  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "icon.png"
SIZE = 256


def build() -> Image.Image:
    # Drawn at 4x and boxed down once: crisp diagonals at every size a tab,
    # a taskbar or a store row will ask for.
    big = SIZE * 4
    im = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)

    margin = big // 16
    radius = big // 6
    draw.rounded_rectangle(
        [margin, margin, big - margin, big - margin],
        radius=radius, fill=VOID, outline=STEEL, width=big // 32,
    )
    inset = margin + big // 32
    draw.rounded_rectangle(
        [inset, inset, big - inset, big - inset],
        radius=radius - big // 32, outline=EDGE, width=big // 128,
    )

    # The triangle, sized to still be a triangle at sixteen pixels.
    cx = big // 2
    top = int(big * 0.20)
    base = int(big * 0.78)
    half = int(big * 0.30)
    draw.polygon(
        [(cx, top), (cx - half, base), (cx + half, base)],
        fill=AMBER, outline=DEEP, width=big // 64,
    )

    # The mark: a bar and a point, the way the hazard tile draws it.
    bar_w = big // 18
    draw.rectangle([cx - bar_w, int(big * 0.36), cx + bar_w, int(big * 0.58)], fill=DEEP)
    draw.rectangle([cx - bar_w, int(big * 0.63), cx + bar_w, int(big * 0.70)], fill=DEEP)

    return im.resize((SIZE, SIZE), Image.LANCZOS)


if __name__ == "__main__":
    icon = build()
    icon.save(OUT)
    print("wrote", OUT, icon.size)
