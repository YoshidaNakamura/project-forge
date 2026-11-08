"""Build the itch.io cover out of the game's own frame.

The store grid is the real audience. itch.io shows a cover at about half
size in browse listings, so the cover has to be one focal point and a title
that survives being halved.

Every pixel comes from this repo (studio review round 2, R2-01): the cover is
a 630x500 crop of a frame the game draws - tools/capture_golden.gd's store
mode, the cover_mara pose, four screen px to a world px - at its native
scale, nothing resampled. The sign-off check (the three leads) found the
first cover - the auditor over the BIO-6 containers - had no hook: the
containers outshone him and nothing said "mystery". This one is the case in
one picture: Mara and the auditor face to face under a warm pool of the
capture's own, the CAM 04 still - 23:14:02 - on its monitor beside them.
The title's own wordmark block - PROJECT / FORGE / A DUTY ROUTE MYSTERY, at
its title-screen size (tools/build_wordmark.py, build_boot_splash's pixel
face, two px a texel) - stands top left over the belt band, clear of both
figures, on a PANEL scrim at SCRIM_ALPHA the cover's full width (a box let
the belt's rails run out of the letters at its edge), fading over FADE px
below in four steps of an ordered dither on the 2-px grid.

Run:  .venv/Scripts/python.exe tools/build_title_art.py (after the capture)
      .venv/Scripts/python.exe tools/build_cover_image.py
Out:  build/store/project-forge-cover-630x500.png
      build/store/project-forge-cover-315x250-check.png (the browse size,
      box-averaged: a check that FORGE and the subject hold, not an upload)
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from build_boot_splash import HEAD, line_image  # noqa: E402
from build_wordmark import mark  # noqa: E402

SOURCE = ROOT / "build" / "golden" / "store" / "cover_mara.png"
OUT_DIR = ROOT / "build" / "store"
OUT = OUT_DIR / "project-forge-cover-630x500.png"
CHECK = OUT_DIR / "project-forge-cover-315x250-check.png"

SIZE = (630, 500)
# The crop's top left in the capture: the belt band across the top under
# the type, Mara and the auditor below it at left, the CAM 04 still and its
# lit console at right.
CROP_AT = (410, 42)
MARGIN = 16
SUB_GAP = 12
PANEL = (6, 9, 15)
SCRIM_ALPHA = 0.8
PAD = 16
FADE = 32
# The 2x2 ordered dither the fade steps through (cells of 2x2 px).
BAYER2 = [[0.0, 0.5], [0.75, 0.25]]


def wordmark_block() -> Image.Image:
    logo = mark(2)
    sub = line_image("A DUTY ROUTE MYSTERY", 1, HEAD, tracking=2)
    sub = sub.resize((sub.width * 2, sub.height * 2), Image.NEAREST)  # whole-pixel 2x
    block = Image.new("RGBA", (max(logo.width, sub.width), logo.height + SUB_GAP + sub.height), (0, 0, 0, 0))
    block.alpha_composite(logo, (0, 0))
    block.alpha_composite(sub, (0, logo.height + SUB_GAP))
    return block


def scrim(size: tuple[int, int], box: tuple[int, int, int, int], fade: int | None = None) -> Image.Image:
    """PANEL at SCRIM_ALPHA over `box`, fading over `fade` px (FADE unless
    given) outside it in four dithered steps (3/4, 1/2, 1/4, none) on 2x2
    cells."""
    fade = FADE if fade is None else fade
    out = Image.new("RGBA", size, PANEL + (0,))
    solid = PANEL + (round(255 * SCRIM_ALPHA),)
    px = out.load()
    x0, y0, x1, y1 = box
    for y in range(size[1]):
        for x in range(size[0]):
            dx = max(x0 - x, 0, x - (x1 - 1))
            dy = max(y0 - y, 0, y - (y1 - 1))
            reach = max(dx, dy)
            if reach == 0:
                px[x, y] = solid
                continue
            if reach > fade:
                continue
            cover = 1.0 - (min(3, (reach - 1) * 4 // fade) + 1) / 4.0
            if BAYER2[(y // 2) % 2][(x // 2) % 2] < cover:
                px[x, y] = solid
    return out


def main() -> int:
    if not SOURCE.exists():
        print("no key art capture at %s" % SOURCE)
        return 1
    art = Image.open(SOURCE).convert("RGBA")
    cover = art.crop((CROP_AT[0], CROP_AT[1], CROP_AT[0] + SIZE[0], CROP_AT[1] + SIZE[1]))
    block = wordmark_block()
    box = (-FADE - 1, -FADE - 1, SIZE[0] + FADE + 1, MARGIN + block.height + PAD)
    cover = Image.alpha_composite(cover, scrim(SIZE, box))
    cover.alpha_composite(block, (MARGIN, MARGIN))
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    cover.convert("RGB").save(OUT)
    print("wrote %s" % OUT)
    cover.convert("RGB").resize((SIZE[0] // 2, SIZE[1] // 2), Image.BOX).save(CHECK)
    print("wrote %s" % CHECK)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
