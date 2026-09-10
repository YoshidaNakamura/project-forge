"""Compose the store cover from the AI key art.

The founder approved AI-generated key art (2026-09-11) with honest provenance
and store disclosure. This tool takes the generated master, patches out the
generator's watermark with neighbouring floor, recomposes to itch.io's
630x500, and sets the title type itself - generators butcher letterforms,
so text never comes from the model.

Run: .venv/Scripts/python.exe tools/build_cover_ai.py <master.png>
Out: build/store/project-forge-cover-630x500.png (+315x250 thumbnail)
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).parent))
from build_cover_image import LABEL_FONT, TITLE_FONT, letterspaced

ROOT = Path(__file__).resolve().parents[1]
STORE = ROOT / "build" / "store"

INK = (233, 238, 246)
MUTED = (154, 174, 196)
SHADOW = (6, 9, 14)

# The Gemini sparkle sits on flat dark floor bottom-right of the 1152x928
# master; the same floor 80px to the left is clean.
WATERMARK_BOX = (998, 762, 1078, 842)
PATCH_SHIFT = -82


def main() -> int:
    master_path = Path(sys.argv[1]) if len(sys.argv) > 1 else (
        ROOT / "assets" / "art" / "keyart" / "cover_master.png"
    )
    art = Image.open(master_path).convert("RGB")

    x0, y0, x1, y1 = WATERMARK_BOX
    patch = art.crop((x0 + PATCH_SHIFT, y0, x1 + PATCH_SHIFT, y1))
    art.paste(patch, (x0, y0))

    cover = art.resize((630, 500), Image.LANCZOS)

    draw = ImageDraw.Draw(cover)
    title_font = ImageFont.truetype(str(TITLE_FONT), 64)
    sub_font = ImageFont.truetype(str(LABEL_FONT), 16)
    centre = 315
    # Type lives in the art's reserved dark upper third. A soft shadow pass
    # keeps it legible over whatever pixels sit beneath.
    for dx, dy in [(-2, 2), (2, 2), (0, 3), (0, 2)]:
        letterspaced(draw, (centre + dx, 64 + dy), "PROJECT FORGE", title_font, SHADOW, 2.5)
    letterspaced(draw, (centre, 64), "PROJECT FORGE", title_font, INK, 2.5)
    draw.line([(centre - 112, 136), (centre + 112, 136)], fill=(96, 118, 138), width=1)
    for dx, dy in [(0, 2), (1, 2)]:
        letterspaced(draw, (centre + dx, 148 + dy), "A DUTY ROUTE MYSTERY", sub_font, SHADOW, 3.4)
    letterspaced(draw, (centre, 148), "A DUTY ROUTE MYSTERY", sub_font, MUTED, 3.4)

    STORE.mkdir(parents=True, exist_ok=True)
    out = STORE / "project-forge-cover-630x500.png"
    cover.save(out)
    thumb = cover.resize((315, 250), Image.LANCZOS)
    thumb.save(STORE / "project-forge-cover-thumbnail-315x250.png")
    print("wrote %s (and 315x250 thumbnail) from %s" % (out, master_path.name))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
