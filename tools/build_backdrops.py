"""Process the AI-repainted room backdrops into game assets.

Input: the raw Gemini repaints of the layout plates (renders of our own
procedural rooms, repainted; founder accepted AI-art 2026-09-11). Each gets
the generator watermark patched with neighbouring pixels and is resized to
1280x720 - drawn in-game at 0.5 scale over the collision tilemaps, which
stay exactly where they were.

Run: .venv/Scripts/python.exe tools/build_backdrops.py <raw_dir>
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "art" / "backdrops"

ROOMS = ["cargo", "growth", "holding"]

# The Gemini sparkle sits at ~(1245, 645) in every 1365x768 output; clean
# pixels 100 to the left continue the same surface.
WATERMARK_BOX = (1213, 610, 1281, 680)
PATCH_SHIFT = -100


def main() -> int:
    raw_dir = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT
    OUT.mkdir(parents=True, exist_ok=True)
    for room in ROOMS:
        raw = raw_dir / ("backdrop_%s_raw.png" % room)
        if not raw.exists():
            print("missing %s" % raw)
            return 1
        art = Image.open(raw).convert("RGB")
        assert art.size == (1365, 768), (room, art.size)
        x0, y0, x1, y1 = WATERMARK_BOX
        patch = art.crop((x0 + PATCH_SHIFT, y0, x1 + PATCH_SHIFT, y1))
        art.paste(patch, (x0, y0))
        art = art.resize((1280, 720), Image.LANCZOS)
        out = OUT / ("%s_backdrop.png" % room)
        art.save(out)
        print("wrote %s" % out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
