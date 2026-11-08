"""The itch.io page banner and embed backdrop: the logotype over the key art.

A default itch page opens on the project's title in the site's own type.
This draws the same mark the title screen uses - the drawn PROJECT / FORGE
wordmark (tools/build_wordmark.py) and the tracked subtitle - over the key
art, so the store page opens looking like the game. The key art is the
cargo bay as the game draws it (tools/build_title_art.py; studio review
round 2, R2-01), and both images are native crops of it - nothing
resampled: the banner a band through the gallery's lit window with the
mark at its left, over the dark glass, clear of the three figures; the
embed backdrop - what sits behind itch's "Run game" button until a player
clicks it - the whole frame dimmed and unlettered: the banner sits right
above it on the page, and the mark drawn twice in one screen read as a
template (2026-10-17).

Build 66 (teardown 85, 08/11/2026): the banner is 150 px tall, not 280. On a
1080p laptop at 125% (a 1536x674 window) the 280-px banner pushed itch's Run
game button below the first screen. The subtitle now sits beside the mark,
level with its foot, and reads A DETECTIVE GAME, the cover's words (cover C2)
- "a duty route mystery" was opaque English to the stranger-eye review.

Run: .venv/Scripts/python.exe tools/build_store_banner.py
Out: build/store/project-forge-banner-1280x150.png
     build/store/project-forge-embed-bg-1280x720.png
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from build_boot_splash import HEAD, line_image  # noqa: E402
from build_cover_image import PAD, scrim  # noqa: E402
from build_wordmark import mark  # noqa: E402

ART = ROOT / "assets" / "art" / "title_backdrop_key.png"
# As wide as the page: a 1280 embed widens itch's column to 1280.
OUT = ROOT / "build" / "store" / "project-forge-banner-1280x150.png"
# itch draws the embed backdrop at its natural size, centred and TILED, in a
# frame the size of the embed (1280x720: the game at an exact 2x, so every
# pixel stays square; itch widens the page to fit) - so it is made exactly
# that size, with the mark above the centre where "Run game" sits.
EMBED_OUT = ROOT / "build" / "store" / "project-forge-embed-bg-1280x720.png"
EMBED_SIZE = (1280, 720)
SIZE = (1280, 150)
NIGHT = (5, 8, 13)
# The banner's top left in the key art - the band through the gallery
# window, the three watchers at its right - and the mark's left edge.
BAND_AT = (0, 20)
MARK_X = 64
SUBTITLE = "A DETECTIVE GAME"
# The subtitle's gap from the mark, on the 2-px grid.
SUB_GAP_X = 24


def main() -> int:
    art = Image.open(ART).convert("RGBA")
    # The band from the ceiling lamps down through the gallery window and
    # the pipe runs: the room's top, where the watchers are.
    band = art.crop((BAND_AT[0], BAND_AT[1], BAND_AT[0] + SIZE[0], BAND_AT[1] + SIZE[1]))
    veil = Image.new("RGBA", SIZE, NIGHT + (0,))
    px = veil.load()
    for x in range(SIZE[0]):
        # Heaviest behind the mark at the left, clear by the figures.
        alpha = int(170 * max(0.0, 1.0 - x / (SIZE[0] * 0.45)) ** 1.5)
        for y in range(SIZE[1]):
            px[x, y] = NIGHT + (alpha,)
    banner = Image.alpha_composite(band, veil)
    logo = mark(2)
    sub = line_image(SUBTITLE, 1, HEAD, tracking=2)
    sub = sub.resize((sub.width * 2, sub.height * 2), Image.NEAREST)  # whole-pixel 2x
    y = (SIZE[1] - logo.height) // 4 * 2  # even rows: the 2-px grid
    sub_x = MARK_X + logo.width + SUB_GAP_X
    sub_y = y + logo.height - sub.height
    # The cover's scrim behind the mark and the subtitle.
    box = (MARK_X - PAD, y - PAD, sub_x + sub.width + PAD, y + logo.height + PAD)
    banner = Image.alpha_composite(banner, scrim(SIZE, box))
    banner.alpha_composite(logo, (MARK_X, y))
    banner.alpha_composite(sub, (sub_x, sub_y))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    banner.convert("RGB").save(OUT)
    print("wrote %s" % OUT)
    build_embed_backdrop()
    return 0


def build_embed_backdrop() -> None:
    art = Image.open(ART).convert("RGBA")
    # The frame at its own scale: the key art is 1288x724, the embed 1280x720.
    left = (art.width - EMBED_SIZE[0]) // 2
    top = (art.height - EMBED_SIZE[1]) // 2
    art = art.crop((left, top, left + EMBED_SIZE[0], top + EMBED_SIZE[1]))
    dim = Image.new("RGBA", art.size, NIGHT + (110,))
    art = Image.alpha_composite(art, dim)
    # No mark here: the banner carries it, directly above this frame.
    art.convert("RGB").save(EMBED_OUT)
    print("wrote %s" % EMBED_OUT)


if __name__ == "__main__":
    raise SystemExit(main())
