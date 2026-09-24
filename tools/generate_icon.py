#!/usr/bin/env python3
"""The game's icon: the night-shift worker, in the game's own pixels.

Until 2026-09-24 the icon was an amber hazard triangle on a dark plate - a
shape that survives at sixteen pixels, but on a desktop or a taskbar it read
as a system warning, not a game. The icon is now the player character's
head and shoulders, cut from the worker's own sprite (tools/build_cast_hd.py)
at 1:1 on a 32x32 plate: the dark crop, the face, the amber reflective bands
on the shoulders that are the player's colour everywhere in the game, and a
stepped steel-blue backlight behind the head so the dark hair's silhouette
holds on a dark taskbar (an amber one was the hair's own brown at 16 px).

Nothing is resampled (studio review, UI-01): 32, 64, 128 and 256 are the
32 master by nearest neighbour; 16 and 24 are drawn by hand - the head's
silhouette, the hair mass, the amber collar bars and the one cyan badge
texel, placed pixel by pixel, because boxing the 256 down smeared a halo
round the head - and 48 is the 16 at three. The figure is authored; the
plate, its rim and the backlight ring round the head are drawn round it.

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


# The small icons' figures, one letter per colour ('.' is the plate).
SMALL_COLOURS = {
    "H": (56, 42, 36), "h": (88, 66, 52),           # hair, its sheen
    "S": (196, 140, 106), "s": (145, 83, 70),       # skin, its shade
    "e": (30, 22, 23), "m": (120, 64, 58),          # eyes and brows, mouth
    "J": (54, 68, 88), "j": (37, 45, 65),           # the jacket, its shade
    "A": (242, 170, 60), "C": (140, 224, 230),      # collar bars, the badge
}
HEAD = set("HhSsem")
FIGURE_16 = [
    "................",
    "................",
    "................",
    ".....HHHHHH.....",
    "....HhhHHHHH....",
    "....HHHHHHHH....",
    "....HSSSSSSH....",
    "....HSeSSeSH....",
    ".....SSSSSS.....",
    ".....sSSSSs.....",
    "......sSSs......",
    "..JJJjJSSJjJJJ..",
    ".JJJJJJJJJJCJJJ.",
    ".AAJJJJJJJJJJAA.",
    ".JJJJJJJJJJJJJJ.",
    "................",
]
FIGURE_24 = [
    "........................",
    "........................",
    "........................",
    "........................",
    "........HHHHHHHH........",
    ".......HhhhHHHHHH.......",
    "......HHhhHHHHHHHH......",
    "......HHHHHHHHHHHH......",
    "......HHSSSSSSSSHH......",
    "......HSSSSSSSSSSH......",
    "......HSeeSSSSeeSH......",
    "......HSSeSSSSeSSH......",
    ".......SSSSSSSSSS.......",
    ".......sSSSmmSSSs.......",
    "........sSSSSSSs........",
    ".........sSSSSs.........",
    "..........SSSS..........",
    "....JJJJJJjSSjJJJJJJ....",
    "..JJJJJJJJJjjJJJJJJJJJ..",
    ".JJJJJJJJJJJJJJJCJJJJJJ.",
    ".AAAAJJJJJJJJJJJJJJAAAA.",
    ".JJJJJJJJJJJJJJJJJJJJJJ.",
    ".jJJJJJJJJJJJJJJJJJJJJj.",
    "........................",
]


def small(figure: list[str], radius: int) -> Image.Image:
    """A hand-drawn size: the dark rounded plate with its lit top rim, a
    two-step backlight ring round the head, then the figure, clipped to the
    plate's inside."""
    n = len(figure)
    assert all(len(row) == n for row in figure), n
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw.rounded_rectangle([0, 0, n - 1, n - 1], radius=radius, fill=PLATE, outline=PLATE_EDGE)
    for x in range(radius + 1, n - radius - 1):
        img.putpixel((x, 1), PLATE_RIM)
    head = {(x, y) for y, row in enumerate(figure) for x, ch in enumerate(row) if ch in HEAD}
    ring1 = {(x + dx, y + dy) for x, y in head for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))} - head
    ring2 = {(x + dx, y + dy) for x, y in ring1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))} - head - ring1
    inside = lambda x, y: 1 <= x < n - 1 and 2 <= y < n - 1 and img.getpixel((x, y)) == PLATE
    for ring, colour in ((ring2, (27, 35, 47, 255)), (ring1, (44, 56, 73, 255))):
        for x, y in ring:
            if inside(x, y):
                img.putpixel((x, y), colour)
    for y, row in enumerate(figure):
        for x, ch in enumerate(row):
            if ch != "." and 1 <= x < n - 1 and 1 <= y < n - 1:
                img.putpixel((x, y), SMALL_COLOURS[ch] + (255,))
    return img


def sizes(base: Image.Image) -> dict[int, Image.Image]:
    out = {}
    for scale in (1, 2, 4, 8):
        out[MASTER * scale] = base.resize((MASTER * scale, MASTER * scale), Image.NEAREST)
    out[16] = small(FIGURE_16, 2)
    out[24] = small(FIGURE_24, 3)
    out[48] = out[16].resize((48, 48), Image.NEAREST)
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
