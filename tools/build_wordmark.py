"""The title's wordmark: PROJECT FORGE, drawn, not typed.

The title set "PROJECT FORGE" in the body's own pixel face at twice its size
- the same letters as every line of the log, only bigger, which is how a
game with no logo looks. The studio review (UI-01) asked for a mark: FORGE
in heavy stencil capitals from the SEAL sign's family - eight-pixel stems,
the stencil's bridges cut through the strokes - lit like the ship's steel
(the top two rows of every stroke light, the body mid, the bottom row
dark), a rivet or two of the cost's amber on the F and the G, and a hard
two-pixel near-black drop under it all; PROJECT above it in small tracked
capitals, spanning the same width. One texel per canvas pixel: it is shown
at scale 1 on the 640x360 title, where title_shine.gdshader runs its glint.

Run: .venv/Scripts/python.exe tools/build_wordmark.py
Out: assets/ui/wordmark.png
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "ui" / "wordmark.png"

# FORGE's letter box and strokes, canvas px.
W, H, S = 32, 42, 8
GAP = 6
# The ship's steel, lit from above; the cost's amber; the drop.
LIGHT = (214, 224, 236, 255)
MID = (156, 170, 190, 255)
DARK = (86, 98, 120, 255)
AMBER = (242, 169, 59, 255)
DROP = (6, 8, 13, 255)
DROP_OFFSET = 2
# PROJECT: 5x7 capitals at twice, tracked to FORGE's width.
SMALL = 2
SMALL_INK = (150, 164, 184, 255)
SMALL_GAP_BELOW = 8
# Where the middle bars sit, and the chamfer on the round letters.
MID_Y = 17
CHAMFER = 3


def rects_F():
    return [(0, 0, S, H), (S + 2, 0, W, S), (S + 2, MID_Y, W - 6, MID_Y + S - 1)]


def rects_O():
    return [(0, CHAMFER, S, H - CHAMFER), (W - S, CHAMFER, W, H - CHAMFER),
            (CHAMFER, 0, W - CHAMFER, S), (CHAMFER, H - S, W - CHAMFER, H)]


def rects_R():
    return [(0, 0, S, H), (S + 2, 0, W - CHAMFER, S), (W - S, CHAMFER, W, MID_Y + 2),
            (S + 2, MID_Y, W - CHAMFER, MID_Y + S - 1)]


def rects_G():
    return [(0, CHAMFER, S, H - CHAMFER), (CHAMFER, 0, W - CHAMFER, S), (CHAMFER, H - S, W - CHAMFER, H),
            (W - S, H - 19, W, H - CHAMFER), (15, H - 19, W, H - 19 + S - 1), (W - S, CHAMFER, W, 12)]


def rects_E():
    return [(0, 0, S, H), (S + 2, 0, W, S), (S + 2, MID_Y + 1, W - 5, MID_Y + S), (S + 2, H - S, W, H)]


LETTERS = {"F": rects_F, "O": rects_O, "R": rects_R, "G": rects_G, "E": rects_E}
# The stencil's bridges: strokes cut through, two px, where a stencil keeps
# its islands (the O's and the G's bowl, R's bowl from its stem).
CUTS = {
    "O": [(0, 19, S, 21), (W - S, 21, W, 23)],
    "G": [(0, 19, S, 21)],
    "R": [(W - S, 9, W, 11)],
}
# Rivets of amber: the F's stem, the G's bar.
RIVETS = {"F": [(3, 4), (3, H - 6)], "G": [(W - 5, H - 16), (18, H - 16)]}
# The R's leg: a stroke as wide as a stem stepping down to the right, from
# under the bowl to the letter's foot.
LEG_TOP = MID_Y + S + 1
LEG = [(x, y) for y in range(LEG_TOP, H)
       for x in range(S + 3 + (y - LEG_TOP) * (W - 2 * S - 3) // (H - 1 - LEG_TOP),
                      S + 3 + (y - LEG_TOP) * (W - 2 * S - 3) // (H - 1 - LEG_TOP) + S + 1)]

FONT_5X7 = {
    "P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "J": ["..###", "...#.", "...#.", "...#.", "#..#.", "#..#.", ".##.."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
}


def forge_mask() -> tuple[set, set, int]:
    """FORGE's ink as a set of pixels, its rivets, and its width."""
    ink, rivets = set(), set()
    x0 = 0
    for ch in "FORGE":
        letter = set()
        for (a, b, c, d) in LETTERS[ch]():
            letter |= {(x, y) for y in range(b, d) for x in range(a, c)}
        if ch == "R":
            letter |= {(x, y) for x, y in LEG if x < W}
        for (a, b, c, d) in CUTS.get(ch, []):
            letter -= {(x, y) for y in range(b, d) for x in range(a, c)}
        ink |= {(x0 + x, y) for x, y in letter}
        rivets |= {(x0 + x, y) for x, y in RIVETS.get(ch, [])}
        x0 += W + GAP
    return ink, rivets, x0 - GAP


def shade(ink: set, x: int, y: int):
    """Top-lit steel: a stroke's top two rows light, its bottom row dark."""
    if (x, y - 1) not in ink or (x, y - 2) not in ink:
        return LIGHT
    if (x, y + 1) not in ink:
        return DARK
    return MID


def build() -> Image.Image:
    ink, rivets, width = forge_mask()
    small_h = 7 * SMALL
    top = small_h + SMALL_GAP_BELOW
    img = Image.new("RGBA", (width + DROP_OFFSET, top + H + DROP_OFFSET), (0, 0, 0, 0))
    # PROJECT, tracked across FORGE's width.
    word = "PROJECT"
    letter_w = 5 * SMALL
    track = (width - letter_w * len(word)) / (len(word) - 1)
    small_ink = set()
    for i, ch in enumerate(word):
        ox = round(i * (letter_w + track))
        for gy, row in enumerate(FONT_5X7[ch]):
            for gx, bit in enumerate(row):
                if bit == "#":
                    for sy in range(SMALL):
                        for sx in range(SMALL):
                            small_ink.add((ox + gx * SMALL + sx, gy * SMALL + sy))
    forge = {(x, y + top) for x, y in ink}
    for x, y in small_ink | forge:
        img.putpixel((x + DROP_OFFSET, y + DROP_OFFSET), DROP)
    for x, y in small_ink:
        img.putpixel((x, y), SMALL_INK)
    for x, y in ink:
        img.putpixel((x, y + top), shade(ink, x, y))
    for x, y in rivets:
        if (x, y) in ink:
            img.putpixel((x, y + top), AMBER)
    return img


def mark(scale: int = 1) -> Image.Image:
    """The wordmark at a whole scale, by nearest neighbour - for the boot
    splash, the store banner, the embed backdrop and the cover, so the game
    has one mark wherever it is seen."""
    img = build()
    return img if scale == 1 else img.resize((img.width * scale, img.height * scale), Image.NEAREST)


def main() -> int:
    img = build()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    print("wrote %s %s" % (OUT, img.size))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
