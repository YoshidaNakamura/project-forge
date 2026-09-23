"""The itch.io page banner and embed backdrop: the logotype over the key art.

A default itch page opens on the project's title in the site's own type.
This draws the same mark the boot splash and the title screen use - PROJECT
FORGE in Forge Pixel at 8x with a drop shadow, the tracked amber subtitle -
over a darkened horizontal band of the key art, so the store page opens
looking like the game. The embed backdrop is what sits behind itch's "Run
game" button until a player clicks it - the full key art, dimmed, with the
same mark - so the embed reads as the game's own front door, not a grey box.

Run: .venv/Scripts/python.exe tools/build_store_banner.py
Out: build/store/project-forge-banner-1280x320.png
     build/store/project-forge-embed-bg-1280x720.png
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from build_boot_splash import AMBER, INK, SHADOW, line_image  # noqa: E402

ART = ROOT / "assets" / "art" / "title_backdrop_key.png"
# As wide as the page: a 1280 embed widens itch's column to 1280.
OUT = ROOT / "build" / "store" / "project-forge-banner-1280x320.png"
# itch draws the embed backdrop at its natural size, centred and TILED, in a
# frame the size of the embed (1280x720: the game at an exact 2x, so every
# pixel stays square; itch widens the page to fit) - so it is made exactly
# that size, with the mark above the centre where "Run game" sits.
EMBED_OUT = ROOT / "build" / "store" / "project-forge-embed-bg-1280x720.png"
EMBED_SIZE = (1280, 720)
SIZE = (1280, 320)
NIGHT = (5, 8, 13)


def main() -> int:
    art = Image.open(ART).convert("RGB")
    # The band through the crates and the lamp row: the part of the key art
    # that says "a cargo bay at night" even this thin.
    scale = SIZE[0] / art.width
    art = art.resize((SIZE[0], round(art.height * scale)), Image.LANCZOS)
    top = round(art.height * 0.42)
    band = art.crop((0, top, SIZE[0], top + SIZE[1])).convert("RGBA")
    # Darken toward the page colour, heaviest behind the words.
    veil = Image.new("RGBA", SIZE, NIGHT + (0,))
    for x in range(SIZE[0]):
        centre = 1.0 - abs(x - SIZE[0] / 2) / (SIZE[0] / 2)
        alpha = int(60 + 110 * centre * centre)
        for y in range(SIZE[1]):
            edge = min(y, SIZE[1] - 1 - y) / (SIZE[1] / 2)
            veil.putpixel((x, y), NIGHT + (min(255, alpha + int(90 * (1.0 - edge) ** 2)),))
    banner = Image.alpha_composite(band, veil)
    logo = line_image("PROJECT FORGE", 8, INK)
    shadow = line_image("PROJECT FORGE", 8, SHADOW)
    x = (SIZE[0] - logo.width) // 2
    y = 62
    banner.alpha_composite(shadow, (x, y + 6))
    banner.alpha_composite(logo, (x, y))
    sub = line_image("A DUTY ROUTE MYSTERY", 1, AMBER, tracking=2)
    sub = sub.resize((sub.width * 2, sub.height * 2), Image.NEAREST)
    banner.alpha_composite(sub, ((SIZE[0] - sub.width) // 2, y + logo.height + 14))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    banner.convert("RGB").save(OUT)
    print("wrote %s" % OUT)
    build_embed_backdrop()
    return 0


def build_embed_backdrop() -> None:
    art = Image.open(ART).convert("RGBA").resize(EMBED_SIZE, Image.LANCZOS)
    dim = Image.new("RGBA", art.size, NIGHT + (110,))
    art = Image.alpha_composite(art, dim)
    logo = line_image("PROJECT FORGE", 8, INK)
    shadow = line_image("PROJECT FORGE", 8, SHADOW)
    x = (art.width - logo.width) // 2
    y = 116
    art.alpha_composite(shadow, (x, y + 6))
    art.alpha_composite(logo, (x, y))
    sub = line_image("A DUTY ROUTE MYSTERY", 1, AMBER, tracking=2)
    sub = sub.resize((sub.width * 2, sub.height * 2), Image.NEAREST)
    art.alpha_composite(sub, ((art.width - sub.width) // 2, y + logo.height + 16))
    art.convert("RGB").save(EMBED_OUT)
    print("wrote %s" % EMBED_OUT)


if __name__ == "__main__":
    raise SystemExit(main())
