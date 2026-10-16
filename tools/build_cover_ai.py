"""Compose the store cover from the AI key art.

The founder approved AI-assisted key art (2026-09-11) and an AI-painted
cover from brief C of docs/gemini_briefs.md (2026-10-02), with honest
provenance and store disclosure. The master (art_masters/cover_master.png)
is Gemini's image-to-image repaint of two of the game's own cargo-bay
captures: the auditor in the foreground, three-quarter back, a torch in
hand, the bay behind.

The generator paints on a soft, drifting pixel grid. This tool does what
tools/build_backdrops.py does for the room repaints: it patches out the
generator's sparkle, crops to itch's 630x500 shape, takes each cell of a
315x250 grid by its median (robust where the soft grid straddles a cell
edge), cuts the colours to one palette with the saturated pixels given
their own share (build_trailer_gif.build_palette - one shared cut spent
every entry on the night and turned the amber bands grey), votes out lone
pixels, and draws the grid at exactly 2x by nearest neighbour. At itch's
browse size (315x250) every art pixel is one screen pixel.

Title type never comes from the model: the game's own wordmark block
(tools/build_cover_image.wordmark_block - the drawn mark and the boot
splash's pixel face) stands centred in the art's dark upper band on the
same PANEL scrim. The generator's sign text is noise at this grid and
reads as nothing.

Run:  .venv/Scripts/python.exe tools/build_cover_ai.py [master.png]
Out:  build/store/project-forge-cover-630x500.png
      build/store/project-forge-cover-315x250-check.png (box-averaged
      browse size: a check, not an upload)
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import build_trailer_gif as gif  # noqa: E402
from build_cover_image import CHECK, OUT, scrim, wordmark_block  # noqa: E402

MASTER = ROOT / "art_masters" / "cover_master.png"
NATIVE = (315, 250)
SCALE = 2
# The generator's sparkle sits on the dark floor bottom right of the
# 1200x896 master; the same floor PATCH_SHIFT px to the left is clean.
WATERMARK_BOX = (1035, 730, 1125, 820)
PATCH_SHIFT = -100
# The crop's left edge in the master (full height, 1.26 wide): the auditor
# just left of centre, the bay's warm door at right.
CROP_X = 35
COLOURS = 96
TOP = 12
SCRIM_PAD = 16


def repixelate(art: np.ndarray) -> Image.Image:
    height, width = art.shape[:2]
    rows = np.linspace(0, height, NATIVE[1] + 1).round().astype(int)
    cols = np.linspace(0, width, NATIVE[0] + 1).round().astype(int)
    native = np.zeros((NATIVE[1], NATIVE[0], 3), dtype=np.uint8)
    for j in range(NATIVE[1]):
        for i in range(NATIVE[0]):
            cell = art[rows[j]:rows[j + 1], cols[i]:cols[i + 1]].reshape(-1, 3)
            native[j, i] = np.median(cell, axis=0)
    img = Image.fromarray(native, "RGB")
    gif.COLORS = COLOURS
    gif.SATURATED_COLORS = COLOURS * 3 // 8
    return img.quantize(palette=gif.build_palette([img]), dither=Image.Dither.NONE).convert("RGB")


def vote_out_strays(img: Image.Image) -> Image.Image:
    """A pixel unlike all four neighbours takes the colour three of them share."""
    src = np.asarray(img)
    out = src.copy()
    for y in range(1, src.shape[0] - 1):
        for x in range(1, src.shape[1] - 1):
            around = [tuple(src[y - 1, x]), tuple(src[y + 1, x]), tuple(src[y, x - 1]), tuple(src[y, x + 1])]
            if tuple(src[y, x]) in around:
                continue
            best = max(set(around), key=around.count)
            if around.count(best) >= 3:
                out[y, x] = best
    return Image.fromarray(out, "RGB")


def main() -> int:
    master = Path(sys.argv[1]) if len(sys.argv) > 1 else MASTER
    art = np.asarray(Image.open(master).convert("RGB")).copy()
    height = art.shape[0]
    x0, y0, x1, y1 = WATERMARK_BOX
    art[y0:y1, x0:x1] = art[y0:y1, x0 + PATCH_SHIFT:x1 + PATCH_SHIFT]
    crop_w = round(height * NATIVE[0] / NATIVE[1])
    art = art[:, CROP_X:CROP_X + crop_w]
    grid = vote_out_strays(repixelate(art))
    cover = grid.resize((NATIVE[0] * SCALE, NATIVE[1] * SCALE), Image.NEAREST).convert("RGBA")
    block = wordmark_block()
    bx = (cover.width - block.width) // 2 // 2 * 2  # even columns: the 2-px grid
    box = (bx - SCRIM_PAD, 0, bx + block.width + SCRIM_PAD, TOP + block.height + SCRIM_PAD // 2)
    cover = Image.alpha_composite(cover, scrim(cover.size, box))
    cover.alpha_composite(block, (bx, TOP))
    cover = cover.convert("RGB")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    cover.save(OUT)
    cover.reduce(SCALE).save(CHECK)
    colours = len(grid.getcolors(1 << 16) or [])
    print("wrote %s from %s (%dx%d grid at %dx, %d colours)" % (OUT, master.name, NATIVE[0], NATIVE[1], SCALE, colours))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
