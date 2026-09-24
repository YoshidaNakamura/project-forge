"""Forge Pixel - the game's own typeface.

Until this the game had no font at all: every label fell through to the
engine default, a web sans drawn at 2x over pixel art. That mismatch was the
loudest amateur tell on every screen. This is a proportional pixel font drawn
glyph by glyph for the game: 7px caps, 5px x-height, 2px descenders, slashed
zero (the records are full of codes), wide em dash (the writing leans on it).

Output: assets/fonts/forge_pixel.fnt + forge_pixel.png (BMFont text format,
which Godot imports as a FontFile), plus build/font_specimen.png for review.

Run: .venv/Scripts/python.exe tools/generate_pixel_font.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "fonts"

# Cell geometry. Every glyph image is the full cell so yoffset is always 0.
TOP_PAD = 2          # rows above the cap line
CAP = 7              # cap height; x-height letters use the lower 5 of these
DESC = 2             # descender rows
CELL_H = TOP_PAD + CAP + DESC + 1   # 12: one row of air below descenders
BASE = TOP_PAD + CAP                # 9: top of cell to baseline
LINE_H = 12
SPACE_ADVANCE = 3
TRACKING = 1         # blank column after every glyph

# Each glyph: rows from the cap line down. 7 rows = sits on the baseline;
# 9 rows = descends. '#' is ink.
GLYPHS: dict[str, str] = {
    # --- uppercase -------------------------------------------------------
    "A": ".###. #...# #...# ##### #...# #...# #...#",
    "B": "####. #...# #...# ####. #...# #...# ####.",
    "C": ".###. #...# #.... #.... #.... #...# .###.",
    "D": "####. #...# #...# #...# #...# #...# ####.",
    "E": "##### #.... #.... ####. #.... #.... #####",
    "F": "##### #.... #.... ####. #.... #.... #....",
    "G": ".###. #...# #.... #.### #...# #...# .###.",
    "H": "#...# #...# #...# ##### #...# #...# #...#",
    "I": "### .#. .#. .#. .#. .#. ###",
    "J": "....# ....# ....# ....# #...# #...# .###.",
    "K": "#...# #..#. #.#.. ##... #.#.. #..#. #...#",
    "L": "#.... #.... #.... #.... #.... #.... #####",
    "M": "#...# ##.## #.#.# #.#.# #...# #...# #...#",
    "N": "#...# #...# ##..# #.#.# #..## #...# #...#",
    "O": ".###. #...# #...# #...# #...# #...# .###.",
    "P": "####. #...# #...# ####. #.... #.... #....",
    "Q": ".###. #...# #...# #...# #.#.# #..#. .##.#",
    "R": "####. #...# #...# ####. #.#.. #..#. #...#",
    "S": ".###. #...# #.... .###. ....# #...# .###.",
    "T": "##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..",
    "U": "#...# #...# #...# #...# #...# #...# .###.",
    "V": "#...# #...# #...# #...# #...# .#.#. ..#..",
    "W": "#...# #...# #...# #.#.# #.#.# ##.## #...#",
    "X": "#...# #...# .#.#. ..#.. .#.#. #...# #...#",
    "Y": "#...# #...# .#.#. ..#.. ..#.. ..#.. ..#..",
    "Z": "##### ....# ...#. ..#.. .#... #.... #####",
    # --- lowercase -------------------------------------------------------
    "a": ".... .... .##. ...# .### #..# .###",
    "b": "#... #... ###. #..# #..# #..# ###.",
    "c": ".... .... .### #... #... #... .###",
    "d": "...# ...# .### #..# #..# #..# .###",
    "e": ".... .... .##. #..# #### #... .###",
    "f": ".## #.. #.. ### #.. #.. #..",
    "g": ".... .... .### #..# #..# #..# .### ...# .##.",
    "h": "#... #... ###. #..# #..# #..# #..#",
    "i": "# . # # # # #",
    "j": ".# .. .# .# .# .# .# .# #.",
    "k": "#... #... #..# #.#. ##.. #.#. #..#",
    "l": "#. #. #. #. #. #. .#",
    "m": "..... ..... ####. #.#.# #.#.# #.#.# #.#.#",
    "n": ".... .... ###. #..# #..# #..# #..#",
    "o": ".... .... .##. #..# #..# #..# .##.",
    "p": ".... .... ###. #..# #..# #..# ###. #... #...",
    "q": ".... .... .### #..# #..# #..# .### ...# ...#",
    "r": ".... .... #.## ##.. #... #... #...",
    "s": ".... .... .### #... .##. ...# ###.",
    "t": ".#. .#. ### .#. .#. .#. ..#",
    "u": ".... .... #..# #..# #..# #..# .###",
    "v": "..... ..... #...# #...# .#.#. .#.#. ..#..",
    "w": "..... ..... #...# #...# #.#.# #.#.# .#.#.",
    "x": "..... ..... #...# .#.#. ..#.. .#.#. #...#",
    "y": ".... .... #..# #..# #..# #..# .### ...# .##.",
    "z": ".... .... #### ...# .##. #... ####",
    # --- digits (slashed zero: the records are full of codes) -----------
    "0": ".###. #...# #..## #.#.# ##..# #...# .###.",
    "1": ".#. ##. .#. .#. .#. .#. ###",
    "2": ".###. #...# ....# ..##. .#... #.... #####",
    "3": "####. ....# ....# .###. ....# ....# ####.",
    "4": "...#. ..##. .#.#. #..#. ##### ...#. ...#.",
    "5": "##### #.... ####. ....# ....# #...# .###.",
    "6": ".###. #.... #.... ####. #...# #...# .###.",
    "7": "##### ....# ...#. ..#.. ..#.. ..#.. ..#..",
    "8": ".###. #...# #...# .###. #...# #...# .###.",
    "9": ".###. #...# #...# .#### ....# ....# .###.",
    # --- punctuation -----------------------------------------------------
    ".": ". . . . . . #",
    ",": ".. .. .. .. .. .. .# #.",
    ":": ". . . # . . #",
    ";": ".. .. .. .# .. .. .# #.",
    "!": "# # # # # . #",
    "?": ".###. #...# ....# ..##. ..#.. ..... ..#..",
    "'": "# #",
    '"': "#.# #.#",
    "`": "#. .#",
    "-": "... ... ... ###",
    "_": "..... ..... ..... ..... ..... ..... ..... #####",
    "(": ".# #. #. #. #. #. .#",
    ")": "#. .# .# .# .# .# #.",
    "[": "## #. #. #. #. #. ##",
    "]": "## .# .# .# .# .# ##",
    "{": ".## .#. .#. #.. .#. .#. .##",
    "}": "##. .#. .#. ..# .#. .#. ##.",
    "/": "..# ..# .#. .#. .#. #.. #..",
    "\\": "#.. #.. .#. .#. .#. ..# ..#",
    "|": "# # # # # # # # #",
    "+": "..... ..#.. ..#.. ##### ..#.. ..#..",
    "=": ".... .... #### .... ####",
    "<": "...# ..#. .#.. #... .#.. ..#. ...#",
    ">": "#... .#.. ..#. ...# ..#. .#.. #...",
    "%": "##..# ##.#. ...#. ..#.. .#... .#.## #..##",
    "&": ".##.. #..#. #.#.. .#... #.#.# #..#. .##.#",
    "#": ".#.#. .#.#. ##### .#.#. ##### .#.#. .#.#.",
    "*": "..#.. #.#.# .###. #.#.# ..#..",
    "@": ".###. #...# #.### #.#.# #.### #.... .###.",
    "$": "..#.. .#### #.#.. .###. ..#.# ####. ..#..",
    "^": ".#. #.#",
    "~": ".... .... .... .#.# #.#.",
    # --- the five the writing actually needs ----------------------------
    "—": "...... ...... ...... ######",   # em dash
    "·": ". . . #",                      # middle dot
    "°": ".#. #.# .#.",                  # degree
    "≤": "...# ..#. .#.. ..#. ...# .... ####",   # less-or-equal
    "≥": "#... .#.. ..#. .#.. #... .... ####",   # greater-or-equal
    # --- interface marks -------------------------------------------------
    "▼": "..... ..... ..... ..... ##### .###. ..#..",   # continue
    "▸": ".. .. #. ##. ### ##. #.",                      # pointer
}


def parse(spec: str) -> list[str]:
    rows = spec.split()
    width = max(len(r) for r in rows)
    return [r.ljust(width, ".") for r in rows]


def build() -> tuple[Image.Image, list[dict]]:
    glyphs = {ch: parse(spec) for ch, spec in GLYPHS.items()}
    for ch, rows in glyphs.items():
        assert len(rows) <= CAP + DESC, (ch, len(rows))
    # Pack into rows of a 256-wide atlas.
    atlas = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
    x = y = 0
    records = []
    for ch in sorted(glyphs, key=ord):
        rows = glyphs[ch]
        width = len(rows[0])
        if x + width + 1 > 256:
            x = 0
            y += CELL_H + 1
        for r, line in enumerate(rows):
            for c, px in enumerate(line):
                if px == "#":
                    atlas.putpixel((x + c, y + TOP_PAD + r), (255, 255, 255, 255))
        records.append({
            "id": ord(ch), "x": x, "y": y, "width": width, "height": CELL_H,
            "xoffset": 0, "yoffset": 0, "xadvance": width + TRACKING,
        })
        x += width + 1
    # Space has no ink but still needs a record for its advance - and so
    # does the no-break space (U+00A0) the writing uses to keep an initial
    # with its name ("I.\u00a0Ilyan"): without one it fell through to the
    # engine's fallback face.
    for space in (32, 0xA0):
        records.append({
            "id": space, "x": 255, "y": 0, "width": 0, "height": 0,
            "xoffset": 0, "yoffset": 0, "xadvance": SPACE_ADVANCE,
        })
    return atlas, records


def write_fnt(records: list[dict], path: Path) -> None:
    lines = [
        'info face="Forge Pixel" size=%d bold=0 italic=0 charset="" unicode=1 '
        'stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=1,1' % LINE_H,
        "common lineHeight=%d base=%d scaleW=256 scaleH=128 pages=1 packed=0" % (LINE_H, BASE),
        'page id=0 file="forge_pixel.png"',
        "chars count=%d" % len(records),
    ]
    for r in sorted(records, key=lambda r: r["id"]):
        lines.append(
            "char id=%(id)d x=%(x)d y=%(y)d width=%(width)d height=%(height)d "
            "xoffset=%(xoffset)d yoffset=%(yoffset)d xadvance=%(xadvance)d page=0 chnl=15" % r
        )
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def specimen(atlas: Image.Image, records: list[dict], path: Path) -> None:
    """Set real game lines at 1x and 3x so the face can be judged as used."""
    by_id = {r["id"]: r for r in records}
    samples = [
        "PROJECT FORGE",
        "Night shift, Bay C. I am off the floor from twenty-three hundred,",
        "so you get this recorded: verify seal C-17, reconcile BIO-6.",
        "MEANINGFUL ACTIONS 3 / 7   GREEN — ROUTINE   E · COMMIT",
        "The quick brown fox jumps over the lazy dog. 0123456789",
        "Holding Row, Block G. Hold ≤ Class 3, return ≥ 4°C. (A&B) [x] 50%",
        "COUNTERSIGN I.\u00a0ILYAN   ENDING — ON THE RECORD",
    ]

    def set_line(text: str, scale: int) -> Image.Image:
        width = sum(by_id.get(ord(ch), by_id[32])["xadvance"] for ch in text)
        line = Image.new("RGBA", (max(width, 1), CELL_H), (0, 0, 0, 0))
        pen = 0
        for ch in text:
            rec = by_id.get(ord(ch))
            if rec is None:
                raise KeyError("missing glyph %r" % ch)
            if rec["width"]:
                glyph = atlas.crop((rec["x"], rec["y"], rec["x"] + rec["width"], rec["y"] + CELL_H))
                line.alpha_composite(glyph, (pen, 0))
            pen += rec["xadvance"]
        return line.resize((line.width * scale, line.height * scale), Image.NEAREST)

    lines = [set_line(samples[0], 4)] + [set_line(s, 2) for s in samples[1:]]
    sheet = Image.new("RGBA", (max(l.width for l in lines) + 40, sum(l.height + 10 for l in lines) + 30),
                      (12, 16, 24, 255))
    y = 15
    for l in lines:
        tinted = Image.new("RGBA", l.size, (224, 230, 236, 255))
        tinted.putalpha(l.getchannel("A"))
        sheet.alpha_composite(tinted, (20, y))
        y += l.height + 10
    sheet.save(path)


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    atlas, records = build()
    atlas.save(OUT / "forge_pixel.png")
    write_fnt(records, OUT / "forge_pixel.fnt")
    (ROOT / "build").mkdir(exist_ok=True)
    specimen(atlas, records, ROOT / "build" / "font_specimen.png")
    print("Forge Pixel: %d glyphs, line %dpx, base %dpx" % (len(records), LINE_H, BASE))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
