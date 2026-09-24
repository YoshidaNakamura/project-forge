"""World FX textures on the environment's grid: one texel per world pixel.

The studio review (2026-09-24) put every environment effect on the room's
640x360 grid. Two small textures for it:

  shadow_px.png  12x4: a character's contact shadow as a hard two-tone oval -
                 an outer ring at alpha 0.25 around an 8x2 core at 0.5 - drawn
                 at exactly one texel per world pixel under the feet (it was a
                 32x14 blur, the one soft thing under a crisp sprite).
  mote_px.png    1x1 white: a dust mote is one world pixel.

Run:  .venv/Scripts/python.exe tools/build_fx_px.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

ART = Path(__file__).resolve().parents[1] / "assets" / "art"

# '#' the ring, '=' the 8x2 core.
SHADOW = [
    "..########..",
    "##========##",
    "##========##",
    "..########..",
]
SHADOW_ALPHA = {"#": 64, "=": 128}


def shadow_px() -> Image.Image:
    img = Image.new("RGBA", (len(SHADOW[0]), len(SHADOW)), (0, 0, 0, 0))
    for y, row in enumerate(SHADOW):
        for x, ch in enumerate(row):
            if ch in SHADOW_ALPHA:
                img.putpixel((x, y), (6, 7, 12, SHADOW_ALPHA[ch]))
    return img


def main() -> int:
    shadow_px().save(ART / "shadow_px.png")
    Image.new("RGBA", (1, 1), (255, 255, 255, 255)).save(ART / "mote_px.png")
    print("wrote", ART / "shadow_px.png", "and", ART / "mote_px.png")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
