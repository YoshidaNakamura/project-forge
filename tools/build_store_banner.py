"""The itch.io page banner and embed backdrop: the logotype over the key art.

A default itch page opens on the project's title in the site's own type.
This draws the same mark the title screen uses - the drawn PROJECT / FORGE
wordmark (tools/build_wordmark.py) and the tracked subtitle - over the key
art, so the store page opens looking like the game. The key art is the
cargo bay as the game draws it (tools/build_title_art.py; studio review
round 2, R2-01; re-staged at the empty cradle in round 3, R3-04), and both
images are native crops of it - nothing resampled: the banner the art's
bottom band - the belt with its B6 faces, the empty cradle under its pool,
the auditor and the melt line in the right half - with the mark at its
left over the veiled slats (the top band put the SEAL C-17 sign under the
subtitle, and its glyphs ghosted through the 80% scrim: a lit sign is not
the dark glass the mark used to stand over); the embed backdrop - what
sits behind itch's "Run game" button until a player clicks it - the whole
frame dimmed, the mark top left as on the title, where the same sign sits
under the subtitle, so its scrim goes on twice.

Run: .venv/Scripts/python.exe tools/build_store_banner.py
Out: build/store/project-forge-banner-1280x280.png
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
OUT = ROOT / "build" / "store" / "project-forge-banner-1280x280.png"
# itch draws the embed backdrop at its natural size, centred and TILED, in a
# frame the size of the embed (1280x720: the game at an exact 2x, so every
# pixel stays square; itch widens the page to fit) - so it is made exactly
# that size, with the mark above the centre where "Run game" sits.
EMBED_OUT = ROOT / "build" / "store" / "project-forge-embed-bg-1280x720.png"
EMBED_SIZE = (1280, 720)
SIZE = (1280, 280)
NIGHT = (5, 8, 13)
# The banner's top left in the key art, and the mark's left edge and top.
# The band is the art's last 280 rows (world y 148-218): the belt's slats
# under the mark at the left, the slot and the auditor right of centre. In
# the embed the mark sits top left as on the title, over the SEAL C-17
# sign (art px 55-190, 172-228), hence SCRIM_PASSES there.
BAND_AT = (0, 444)
MARK_X = 64
MARK_Y = 40
EMBED_MARK_Y = 44
EMBED_SCRIM_PASSES = 2


def main() -> int:
    art = Image.open(ART).convert("RGBA")
    # The band along the belt: the slats under the mark, the B6 faces, the
    # empty cradle under its pool, the auditor and the melt line.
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
    sub = line_image("A DUTY ROUTE MYSTERY", 1, HEAD, tracking=2)
    sub = sub.resize((sub.width * 2, sub.height * 2), Image.NEAREST)  # whole-pixel 2x
    y = MARK_Y  # even rows: the 2-px grid
    # The cover's scrim behind the mark: the pipe run crosses under it.
    box = (MARK_X - PAD, y - PAD, MARK_X + max(logo.width, sub.width) + PAD, y + logo.height + 14 + sub.height + PAD)
    banner = Image.alpha_composite(banner, scrim(SIZE, box))
    banner.alpha_composite(logo, (MARK_X, y))
    banner.alpha_composite(sub, (MARK_X, y + logo.height + 14))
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
    # The mark top left on the cover's scrim, as on the title - clear of the
    # gallery's figures and of the "Run game" button in the middle.
    logo = mark(2)
    sub = line_image("A DUTY ROUTE MYSTERY", 1, HEAD, tracking=2)
    sub = sub.resize((sub.width * 2, sub.height * 2), Image.NEAREST)
    x, y = MARK_X, EMBED_MARK_Y
    box = (x - PAD, y - PAD, x + max(logo.width, sub.width) + PAD, y + logo.height + 14 + sub.height + PAD)
    # Twice: the SEAL C-17 sign is lit, and one pass left its glyphs
    # ghosting under the subtitle.
    for _pass in range(EMBED_SCRIM_PASSES):
        art = Image.alpha_composite(art, scrim(EMBED_SIZE, box))
    art.alpha_composite(logo, (x, y))
    art.alpha_composite(sub, (x, y + logo.height + 14))
    art.convert("RGB").save(EMBED_OUT)
    print("wrote %s" % EMBED_OUT)


if __name__ == "__main__":
    raise SystemExit(main())
