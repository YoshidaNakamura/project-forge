"""The cargo bay's signs, marker icons, status lamp and CCTV still, at the
painted rooms' density.

They were drawn on the old one-texel-per-world-pixel grid - and the icons
shown at twice that - so beside the painted floor and the redrawn cast they
read as stickers from another game: fat 3x5 letters, a flat orange triangle
bigger than a person. Everything here is drawn at two texels per world pixel
and shown at scale 0.5, sized to the room rather than to the old grid: wall
signs with a 5x7 face in a lit well, the deck stencil in a bold face, the
icons as small backlit tags with an outline and a bevel.

Run: .venv/Scripts/python.exe tools/build_signs_hd.py
Out: assets/art/signs_hd.png (256x64; regions in REGIONS, printed on run)
     assets/art/surveillance.png (128x72, the CCTV still on the station)
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art"
sys.path.insert(0, str(ROOT / "tools"))
from generate_prototype_art import _glyph_row  # noqa: E402  (the 3x5 face, for the CCTV)

CLEAR = (0, 0, 0, 0)
VOID = (9, 11, 18, 255)
DEEP = (5, 6, 10, 255)
STEEL_HI = (122, 136, 152, 255)
STEEL = (70, 84, 102, 255)
STEEL_LO = (40, 50, 64, 255)
CYAN = (40, 215, 208, 255)
AMBER = (242, 169, 59, 255)
RED = (227, 75, 75, 255)

# A 5x7 face for signs: every character a sign in the bay spells, plus the
# digits and marks a label needs.
FONT_5X7 = {
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
    "C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
    "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
    "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
    "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
    "N": ["#...#", "#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
    "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
    "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
    "-": [".....", ".....", ".....", "#####", ".....", ".....", "....."],
    " ": [".....", ".....", ".....", ".....", ".....", ".....", "....."],
}


def put(img: Image.Image, x: int, y: int, c) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), c)


def rect(img, x0, y0, x1, y1, c) -> None:
    """Inclusive."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, c)


def dim(c, f: float):
    return (round(c[0] * f), round(c[1] * f), round(c[2] * f), c[3] if len(c) > 3 else 255)


def lift(c, f: float):
    return tuple(min(255, round(v + (255 - v) * f)) for v in c[:3]) + (255,)


def text_width(text: str, bold: bool = False) -> int:
    advance = 6 if not bold else 12
    return len(text) * advance - (1 if not bold else 2)


def draw_text(img, text: str, ox: int, oy: int, c, bold: bool = False, halo=None) -> None:
    """5x7 letters; bold doubles every texel (the deck's painted face). A
    halo, if given, is the backlight bleeding round the strokes."""
    scale = 2 if bold else 1
    advance = 6 * scale
    strokes = set()
    for index, ch in enumerate(text):
        glyph = FONT_5X7[ch]
        for gy, row in enumerate(glyph):
            for gx, bit in enumerate(row):
                if bit == "#":
                    for sy in range(scale):
                        for sx in range(scale):
                            strokes.add((ox + index * advance + gx * scale + sx, oy + gy * scale + sy))
    if halo is not None:
        for (x, y) in strokes:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) not in strokes:
                    put(img, x + dx, y + dy, halo)
    for (x, y) in strokes:
        put(img, x, y, c)


def backlit_sign(img, x0: int, y0: int, text: str, colour) -> Rect:
    """A wall sign that is a light: outline, a bevelled steel frame, a dark
    well lit from its top edge, the lettering glowing through."""
    w = text_width(text) + 14
    h = 19
    x1, y1 = x0 + w - 1, y0 + h - 1
    rect(img, x0, y0, x1, y1, VOID)
    rect(img, x0 + 1, y0 + 1, x1 - 1, y1 - 1, STEEL)
    for x in range(x0 + 1, x1):
        put(img, x, y0 + 1, STEEL_HI)
        put(img, x, y1 - 1, STEEL_LO)
    for y in range(y0 + 1, y1):
        put(img, x0 + 1, y, STEEL_HI)
        put(img, x1 - 1, y, STEEL_LO)
    # The well, lit from the top: a glow line under the frame fading down.
    rect(img, x0 + 3, y0 + 3, x1 - 3, y1 - 3, DEEP)
    for x in range(x0 + 3, x1 - 2):
        put(img, x, y0 + 3, dim(colour, 0.34))
        put(img, x, y0 + 4, dim(colour, 0.14))
    # Screws in the frame's corners.
    for (sx, sy) in ((x0 + 2, y0 + 2), (x1 - 2, y0 + 2), (x0 + 2, y1 - 2), (x1 - 2, y1 - 2)):
        put(img, sx, sy, STEEL_LO)
    draw_text(img, text, x0 + 7, y0 + 6, lift(colour, 0.12), halo=dim(colour, 0.42))
    return (x0, y0, w, h)


def stencil_sign(img, x0: int, y0: int, text: str, colour) -> Rect:
    """The bay's name painted on the deck in a bold face inside a painted
    frame, broken where the stencil's bridges held it - the floor shows
    between, so people walk over it rather than behind it."""
    w = text_width(text, bold=True) + 14
    h = 28
    worn = dim(colour, 0.78)[:3] + (215,)
    paint = colour[:3] + (228,)
    for x in range(x0, x0 + w):
        if x % 9 not in (4, 5):
            put(img, x, y0, worn)
            put(img, x, y0 + 1, worn)
            put(img, x, y0 + h - 2, worn)
            put(img, x, y0 + h - 1, worn)
    for y in range(y0, y0 + h):
        if y % 9 not in (4, 5):
            put(img, x0, y, worn)
            put(img, x0 + 1, y, worn)
            put(img, x0 + w - 2, y, worn)
            put(img, x0 + w - 1, y, worn)
    draw_text(img, text, x0 + 7, y0 + 7, paint, bold=True)
    # Wear: the paint has lifted in a few places along the strokes.
    for (dx, dy) in ((9, 9), (30, 16), (52, 8), (71, 18), (86, 11)):
        if dx < w - 7:
            px = img.getpixel((x0 + dx, y0 + dy))
            if px[3] > 0:
                put(img, x0 + dx, y0 + dy, CLEAR)
    return (x0, y0, w, h)


# Icons: a letter per colour. They are backlit tags - every edge outlined,
# a lit top, a shaded base.
ICON_PALETTE = {
    "o": VOID,
    "A": AMBER, "Y": (255, 214, 128, 255), "a": (184, 116, 38, 255),
    "k": (14, 12, 16, 255),
    "I": (150, 164, 180, 255), "J": (104, 118, 136, 255), "j": (62, 72, 88, 255),
    "d": (8, 10, 16, 255),
    "C": CYAN, "c": (22, 118, 116, 255), "W": (214, 255, 250, 255),
    "R": RED, "r": (120, 36, 36, 255),
    "G": (132, 206, 112, 255), "g": (76, 150, 76, 255), "e": (36, 84, 60, 255),
    "h": (107, 122, 140, 255),
}

ICON_WARN = [
    ".........oo.........",
    "........oYYo........",
    "........oYYo........",
    ".......oYAAYo.......",
    ".......oAAAAo.......",
    "......oAAkkAAo......",
    "......oAAkkAAo......",
    ".....oAAAkkAAAo.....",
    ".....oAAAkkAAAo.....",
    "....oAAAAkkAAAAo....",
    "....oAAAAAAAAAAo....",
    "...oAAAAAkkAAAAAo...",
    "...oAAAAAkkAAAAAo...",
    "..oAAAAAAAAAAAAAAo..",
    "..oaaaaaaaaaaaaaao..",
    "..oooooooooooooooo..",
]

ICON_TERM = [
    ".oooooooooooooooo.",
    "oIIIIIIIIIIIIIIIJo",
    "oIddddddddddddddjo",
    "oIdCCCCCCCdddddjjo",
    "oIddddddddddddddjo",
    "oIdCCCCCddddddddjo",
    "oIddddddddddddddjo",
    "oIdCCdWdddddddddjo",
    "oIddddddddddddddjo",
    "oJjjjjjjjjjjjjjjjo",
    ".oooooojjjjoooooo.",
    "......ojJJjo......",
    ".....oojjjjoo.....",
    "....oIIIIIIIIo....",
    "....oooooooooo....",
]

ICON_CAM = [
    "..............oo....",
    ".............oIIo...",
    ".............oJjo...",
    "..oooooooooooojjo...",
    ".oIIIIIIIIIIIIJjo...",
    "oIIJJJJJJJJJJJjjoo..",
    "okkkJJJJJJJJJJjjIo..",
    "okWkJJJJJJJJRJjjjo..",
    "okkkJJJJJJJJJJjjo...",
    ".ojjjjjjjjjjjjjjo...",
    "..oooooooooooooo....",
]

ICON_LEAF = [
    "..........oo......",
    "........ooGGo.....",
    "......ooGGGgo..h..",
    ".....oGGGGggo.....",
    "....oGGGGgggeo.h..",
    "...oGGGgGggeo.....",
    "...oGGgggGeeo..h..",
    "..oGGgGgGeeo......",
    "..oGgGggeeo.......",
    "..ogGgeeeo........",
    ".ogeeeoo..........",
    ".oeoo.............",
    "oeo...............",
    "oo................",
]

# The status lamp: three lamps in a bezel, green lit. It was a floor tile
# tinted green, amber and red lamps and all.
ICON_STATUS = [
    ".oooooooooooooooooooo.",
    "oIIIIIIIIIIIIIIIIIIIJo",
    "oIjoooojjoooojjoooojjo",
    "oIjoGGojjorrojjorrojjo",
    "oIjoGWojjorrojjorrojjo",
    "oIjogGojjorrojjorrojjo",
    "oIjoooojjoooojjoooojjo",
    "oJjjjjjjjjjjjjjjjjjjjo",
    ".oooooooooooooooooooo.",
]


def stamp_icon(img, rows, x0: int, y0: int) -> Rect:
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                put(img, x0 + x, y0 + y, ICON_PALETTE[ch])
    return (x0, y0, max(len(r) for r in rows), len(rows))


Rect = tuple


def build_signs() -> dict:
    img = Image.new("RGBA", (256, 64), CLEAR)
    regions = {}
    regions["SignCargo"] = stencil_sign(img, 0, 0, "CARGO C", AMBER)
    x = regions["SignCargo"][2] + 2
    regions["SignSeal"] = backlit_sign(img, x, 0, "SEAL C-17", CYAN)
    x += regions["SignSeal"][2] + 2
    regions["SignAudit"] = backlit_sign(img, x, 0, "AUDIT", AMBER)
    x += regions["SignAudit"][2] + 2
    regions["SignExit"] = backlit_sign(img, 0, 30, "EXIT", RED)
    x = regions["SignExit"][2] + 2
    for name, rows in (("IconWarn", ICON_WARN), ("IconTerm", ICON_TERM), ("IconCam", ICON_CAM),
                       ("IconLeaf", ICON_LEAF), ("StatusLamp", ICON_STATUS)):
        regions[name] = stamp_icon(img, rows, x, 30)
        x += regions[name][2] + 2
    assert x <= img.width, x
    img.save(ART / "signs_hd.png")
    return regions


def build_surveillance() -> None:
    """The station's CCTV still, 128x72: a monochrome overhead of lane 2 -
    BIO-6 on its lane, the boundary line, Mara standing outside it - with
    the camera's own marks, scanlines and a vignette."""
    w, h = 128, 72
    img = Image.new("RGBA", (w, h), (16, 22, 32, 255))
    ink = (107, 122, 140, 255)
    faint = (46, 58, 74, 255)
    bright = (200, 208, 216, 255)
    # Deck plates.
    for x in range(0, w, 16):
        for y in range(4, h - 8):
            put(img, x, y, faint)
    for y in range(4, h - 8, 16):
        for x in range(w):
            put(img, x, y, faint)
    # Lanes and their dashed centre lines.
    for ly in (22, 38, 54):
        for x in range(6, 120):
            put(img, x, ly, (70, 84, 102, 255))
    for x in range(8, 118, 6):
        put(img, x, 30, faint)
        put(img, x + 1, 30, faint)
    x = 8
    for ch in "LANE 2":
        for gy, row in enumerate(_glyph_row(ch)):
            for gx, bit in enumerate(row):
                if bit == "1":
                    put(img, x + gx, 25 + gy, ink)
        x += 4
    # BIO-6 on lane 2.
    rect(img, 54, 25, 78, 35, (84, 98, 116, 255))
    for xx in range(54, 79):
        put(img, xx, 25, bright)
        put(img, xx, 35, (40, 50, 64, 255))
    for yy in range(25, 36):
        put(img, 54, yy, bright)
        put(img, 78, yy, (40, 50, 64, 255))
    x = 57
    for ch in "BIO-6":
        for gy, row in enumerate(_glyph_row(ch)):
            for gx, bit in enumerate(row):
                if bit == "1":
                    put(img, x + gx, 28 + gy, (16, 22, 32, 255))
        x += 4
    # The boundary, and Mara outside it.
    for y in range(8, 62):
        put(img, 90, y, bright)
    x = 93
    for ch in "BOUND":
        for gy, row in enumerate(_glyph_row(ch)):
            for gx, bit in enumerate(row):
                if bit == "1":
                    put(img, x + gx, 9 + gy, ink)
        x += 4
    rect(img, 104, 27, 108, 40, (84, 98, 116, 255))      # body, from above
    rect(img, 105, 23, 107, 26, bright)                   # the white crop
    put(img, 104, 24, bright)
    put(img, 108, 24, (150, 160, 172, 255))
    # The camera's marks: REC, the time.
    rect(img, 4, 2, 5, 3, RED)
    x = 8
    for ch in "CAM 04":
        for gy, row in enumerate(_glyph_row(ch)):
            for gx, bit in enumerate(row):
                if bit == "1":
                    put(img, x + gx, 1 + gy, ink)
        x += 4
    x = 88
    for ch in "23 14 02":
        for gy, row in enumerate(_glyph_row(ch)):
            for gx, bit in enumerate(row):
                if bit == "1":
                    put(img, x + gx, 65 + gy, bright)
        x += 4
    put(img, 95, 66, bright)
    put(img, 95, 68, bright)
    put(img, 107, 66, bright)
    put(img, 107, 68, bright)
    # Scanlines and a vignette.
    px = img.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            f = 0.86 if y % 2 else 1.0
            dx, dy = (x - w / 2) / (w / 2), (y - h / 2) / (h / 2)
            f *= max(0.55, 1.0 - 0.35 * (dx * dx + dy * dy))
            px[x, y] = (round(r * f), round(g * f), round(b * f), a)
    img.save(ART / "surveillance.png")


def main() -> int:
    regions = build_signs()
    build_surveillance()
    print(json.dumps(regions))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
