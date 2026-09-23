"""The mouse cursor, in the game's own pixels.

The operating system's arrow over a pixel-art game reads as a window left
open on top of it. This draws an arrow on the art's grid - each art pixel two
screen pixels, the game's scale at its 1280x720 size - in the interface's ink
with a dark outline, so it holds up over bright paint and dark decks alike,
and an amber tip, the colour the interface uses for "this".

Run: .venv/Scripts/python.exe tools/build_cursor.py
Out: assets/ui/cursor.png (24x24, hotspot at the tip, 0,0)
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "ui" / "cursor.png"

INK = (225, 230, 237, 255)
EDGE = (8, 11, 16, 255)
TIP = (242, 184, 92, 255)
CLEAR = (0, 0, 0, 0)

# The arrow on a 12x12 art grid: '#' ink, 'o' outline, 'a' amber tip.
SHAPE = [
    "o...........",
    "oo..........",
    "oao.........",
    "oa#o........",
    "o###o.......",
    "o####o......",
    "o#####o.....",
    "o######o....",
    "o###oooo....",
    "o#oo#o......",
    "oo..o#o.....",
    ".....oo.....",
]
SCALE = 2


def main() -> int:
    size = len(SHAPE) * SCALE
    img = Image.new("RGBA", (size, size), CLEAR)
    colours = {"#": INK, "o": EDGE, "a": TIP}
    for y, row in enumerate(SHAPE):
        for x, cell in enumerate(row):
            colour = colours.get(cell)
            if colour is None:
                continue
            for dy in range(SCALE):
                for dx in range(SCALE):
                    img.putpixel((x * SCALE + dx, y * SCALE + dy), colour)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    print("wrote %s" % OUT)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
