"""The first frame anyone sees: the boot splash, in the game's own type.

On itch the web build takes a few seconds to arrive, and until now those
seconds were a browser's default progress bar on black. This draws the
logotype in Forge Pixel on the game's night navy, with the tracked amber
subtitle the title screen uses - so the first thing on screen is already
the game. Godot shows it at boot on desktop and behind the loader on web.

Run: .venv/Scripts/python.exe tools/build_boot_splash.py
Out: assets/art/boot_splash.png (640x360, drawn with nearest filtering)
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import generate_pixel_font as font  # noqa: E402

NAVY = (7, 11, 16, 255)
INK = (237, 242, 247, 255)
SHADOW = (3, 5, 9, 255)
AMBER = (242, 184, 92, 255)
HEAD = (158, 173, 194, 255)
RULE = (92, 84, 72, 255)
FAINT = (70, 82, 98, 255)


def glyph_rows() -> dict[str, list[str]]:
    return {ch: font.parse(spec) for ch, spec in font.GLYPHS.items()}


def line_image(text: str, scale: int, color, tracking: int = 0) -> Image.Image:
    rows = glyph_rows()
    widths = []
    for ch in text:
        widths.append(font.SPACE_ADVANCE if ch == " " else len(rows[ch][0]) + font.TRACKING + tracking)
    img = Image.new("RGBA", (max(sum(widths), 1), font.CELL_H), (0, 0, 0, 0))
    pen = 0
    for ch, w in zip(text, widths):
        if ch != " ":
            for r, line in enumerate(rows[ch]):
                for c, px in enumerate(line):
                    if px == "#":
                        img.putpixel((pen + c, font.TOP_PAD + r), color)
        pen += w
    return img.resize((img.width * scale, img.height * scale), Image.NEAREST)


def main() -> int:
    canvas = Image.new("RGBA", (640, 360), NAVY)
    # The title's own drawn mark (tools/build_wordmark.py), at one canvas
    # pixel a texel like on the title; the subtitle in the steel head ink -
    # amber is the cost's (studio review, UI-01).
    from build_wordmark import mark
    logo = mark(1)
    canvas.alpha_composite(logo, ((640 - logo.width) // 2, 92))
    sub = line_image("A DUTY ROUTE MYSTERY", 1, HEAD, tracking=2)
    canvas.alpha_composite(sub, ((640 - sub.width) // 2, 172))
    for px in range(296, 344):
        canvas.putpixel((px, 192), RULE)
    note = line_image("the night shift is loading", 1, FAINT)
    canvas.alpha_composite(note, ((640 - note.width) // 2, 300))
    out = ROOT / "assets" / "art" / "boot_splash.png"
    canvas.save(out)
    print("wrote %s" % out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
