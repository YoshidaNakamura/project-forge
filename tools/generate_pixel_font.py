"""Forge Pixel - the game's own typeface.

Until this the game had no font at all: every label fell through to the
engine default, a web sans drawn at 2x over pixel art. That mismatch was the
loudest amateur tell on every screen. This is a proportional pixel font drawn
glyph by glyph for the game: 7px caps, 5px x-height, 2px descenders, slashed
zero (the records are full of codes), wide em dash (the writing leans on it).

Russian Cyrillic is drawn in the same hand; the letters it shares with Latin
(А В Е К М Н О Р С Т Х, а е о р с у х) are the Latin drawings.

Accented letters (Vietnamese, Latin-1, Latin Extended-A) are not drawn one
by one: each is its base letter plus small mark bitmaps, placed by the rules
in compose() from the letter's Unicode decomposition, so a mark looks the
same on every letter that carries it. Vietnamese stacks a tone mark on a
circumflex or breve; there is no height for two marks one above the other on
a capital, so the tone sits beside the first mark, up and to the right (the
side Vietnamese typography puts it), and the letter grows one to three
columns (most by one; a tilde beside a capital's circumflex or breve, three).
A capital needs two rows of mark and one of air above its cap line, so a
glyph cell has three rows over the caps (TOP_PAD). The line does not grow:
it stays 12 px with the baseline 9 px down, as every layout in the game is
measured with, and the cell is drawn one pixel above the line box
(yoffset -1). That top row is the bottom row of air of the line above,
which no glyph inks; only a capital's mark or a stacked tone reaches it.
Latin text sits on screen exactly where it always did.

Output: assets/fonts/forge_pixel.fnt + forge_pixel.png (BMFont text format,
which Godot imports as a FontFile), plus build/font_specimen.png for review.

Run: .venv/Scripts/python.exe tools/generate_pixel_font.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "fonts"

# Cell geometry. Every glyph image is the full cell, so every yoffset is the same.
TOP_PAD = 3          # rows above the cap line: two rows of mark, one of air
CAP = 7              # cap height; x-height letters use the lower 5 of these
DESC = 2             # descender rows
CELL_H = TOP_PAD + CAP + DESC       # 12 rows of glyph image
LINE_H = 12                         # the line: one row of air below descenders
BASE = 9                            # top of line to baseline (the ascent)
Y_OFFSET = BASE - (TOP_PAD + CAP)   # -1: the cell's top row is the line above's air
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


# --- letters and signs beyond ASCII that are drawn, not composed ------------
# Same notation as GLYPHS. These are the shapes no base-plus-mark rule makes:
# ligatures, struck letters, eth and thorn, the Latin-1 signs.
EXTRA_GLYPHS: dict[str, str] = {
    # bases the marks sit on: i and j lose their dots under an accent
    "ı": ". . # # # # #",
    "ȷ": ".. .. .# .# .# .# .# .# #.",
    # ligatures and struck letters
    "Æ": ".##### #..#.. #..#.. #####. #..#.. #..#.. #..###",
    "æ": "....... ....... .##.##. ...#..# .###### #..#... .##.###",
    "Œ": ".###### #..#... #..#... #..###. #..#... #..#... .######",
    "œ": "....... ....... .##.##. #..#..# #..#### #..#... .##.###",
    "ß": ".##. #..# #..# #.#. #..# #..# #.#.",
    "ẞ": "####. #...# #..#. #.#.. #..#. #...# #.##.",
    "Ø": "....# .###. #...# #..## #.#.# ##..# #...# .###. #....",
    "ø": "..... ....# .###. #..## #.#.# ##..# .###. #....",
    "Ð": ".####. .#...# .#...# ####.# .#...# .#...# .####.",
    "đ": "..### ...#. .###. #..#. #..#. #..#. .###.",
    "ð": "#.#. .#.. #.#. ...# .### #..# .##.",
    "Þ": "#.... ####. #...# #...# ####. #.... #....",
    "þ": "#... #... ###. #..# #..# #..# ###. #... #...",
    "Ħ": ".#...#. ####### .#...#. .#####. .#...#. .#...#. .#...#.",
    "ħ": "###.. .#... .###. .#..# .#..# .#..# .#..#",
    "Ł": ".#... .#... .#.#. .##.. ##... .#... .####",
    "ł": ".#. .#. .## ##. .#. .#. ..#",
    "Ŧ": "##### ..#.. ..#.. .###. ..#.. ..#.. ..#..",
    "ŧ": ".#. .#. ### .#. ### .#. ..#",
    "Ĳ": "###...# .#....# .#....# .#....# .#.#..# .#.#..# ###.##.",
    "ĳ": "#..# .... #..# #..# #..# #..# #..# ...# ..#.",
    "ĸ": ".... .... #..# #.#. ##.. #.#. #..#",
    "Ŀ": "#.... #.... #.... #..#. #.... #.... #####",
    "ŀ": "#.. #.. #.. #.# #.. #.. .#.",
    "ŉ": ".#.... #..... ..###. ..#..# ..#..# ..#..# ..#..#",
    "Ŋ": "#...# ##..# #.#.# #..## #...# #...# #...# ....# ..##.",
    "ŋ": ".... .... ###. #..# #..# #..# #..# ...# .##.",
    "ſ": ".## #.. #.. #.. #.. #.. #..",
    "µ": ".... .... #..# #..# #..# #..# ###. #... #...",
    # Latin-1 punctuation and signs
    "¡": ". . # . # # # # #",
    "¿": "..... ..... ..#.. ..... ..#.. .##.. #.... #...# .###.",
    "«": "..... ..... ..... .#.#. #.#.. .#.#.",
    "»": "..... ..... ..... .#.#. ..#.# .#.#.",
    "¢": ".... ..#. .### #.#. #.#. .### ..#.",
    "£": "..##. .#..# .#... ####. .#... .#... #####",
    "¤": "..... #...# .###. .#.#. .###. #...#",
    "¥": "#...# .#.#. ..#.. ##### ..#.. ##### ..#..",
    "¦": "# # # # . # # # #",
    "§": ".### #... .##. #..# .##. ...# ###.",
    "¨": "#.#",
    "©": ".#####. #.....# #.###.# #.#...# #.###.# #.....# .#####.",
    "®": ".#####. #.....# #.##..# #.#.#.# #.##..# #.#.#.# .#####.",
    "ª": ".## #.# .## ... ###",
    "º": ".#. #.# .#. ... ###",
    "¬": ".... .... .... #### ...#",
    "¯": "###",
    "±": "..... ..#.. ..#.. ##### ..#.. ..... #####",
    "²": "##. ..# .#. ###",
    "³": "##. .#. ..# ##.",
    "¹": ".# ## .# .#",
    "´": ".# #.",
    "¸": ".. .. .. .. .. .. .. .# #.",
    "¶": ".#### ###.# ###.# .##.# ..#.# ..#.# ..#.#",
    "×": "... ... ... #.# .#. #.#",
    "÷": "... ... .#. ... ### ... .#.",
    "¼": "#....#. #...#.. #..#... ..#..#. .#..##. #..#.#. ...####",
    "½": "#....#. #...#.. #..#... ..#.##. .#...#. #...#.. ....###",
    "¾": "##...#. .#..#.. ##.#... ..#..#. .#..##. #..#.#. ...####",
    # general punctuation the translations will reach for
    "–": ".... .... .... ####",
    "‘": "#. .#",
    "’": ".# #.",
    "‚": ".. .. .. .. .. .. .# #.",
    "“": "#.#. .#.#",
    "”": ".#.# #.#.",
    "„": ".... .... .... .... .... .... .#.# #.#.",
    "…": "..... ..... ..... ..... ..... ..... #.#.#",
    "•": ".. .. .. ## ##",
    "‹": "... ... ... .#. #.. .#.",
    "›": "... ... ... .#. ..# .#.",
    "€": "..### .#... ####. .#... ####. .#... ..###",
}
EXTRA_GLYPHS["Đ"] = EXTRA_GLYPHS["Ð"]      # D with stroke and eth are one shape

# --- Cyrillic (Russian) -----------------------------------------------------
# The letters Russian shares with Latin are the Latin drawings; the rest are
# drawn here in the same hand. Ё ё Й й compose from Е е И и like any accent.
CYRILLIC_AS_LATIN = {
    "А": "A", "В": "B", "Е": "E", "К": "K", "М": "M", "Н": "H", "О": "O",
    "Р": "P", "С": "C", "Т": "T", "Х": "X",
    "а": "a", "е": "e", "о": "o", "р": "p", "с": "c", "у": "y", "х": "x",
}
CYRILLIC_GLYPHS: dict[str, str] = {
    "Б": "##### #.... #.... ####. #...# #...# ####.",
    "Г": "#### #... #... #... #... #... #...",
    "Д": ".#### .#..# .#..# .#..# .#..# .#..# ##### #...#",
    "Ж": "#.#.# #.#.# .###. ..#.. .###. #.#.# #.#.#",
    "З": ".###. #...# ....# ..##. ....# #...# .###.",
    "И": "#...# #...# #..## #.#.# ##..# #...# #...#",
    "Л": ".#### .#..# .#..# .#..# .#..# .#..# #...#",
    "П": "##### #...# #...# #...# #...# #...# #...#",
    "У": "#...# #...# #...# .#### ....# #...# .###.",
    "Ф": "..#.. .###. #.#.# #.#.# #.#.# .###. ..#..",
    "Ц": "#..#. #..#. #..#. #..#. #..#. #..#. ##### ....#",
    "Ч": "#...# #...# #...# .#### ....# ....# ....#",
    "Ш": "#.#.# #.#.# #.#.# #.#.# #.#.# #.#.# #####",
    "Щ": "#.#.#. #.#.#. #.#.#. #.#.#. #.#.#. #.#.#. ###### .....#",
    "Ъ": "##... .#... .#... .###. .#..# .#..# .###.",
    "Ы": "#....# #....# #....# ###..# #..#.# #..#.# ###..#",
    "Ь": "#... #... #... ###. #..# #..# ###.",
    "Э": ".###. #...# ....# ..### ....# #...# .###.",
    "Ю": "#..##. #.#..# #.#..# ###..# #.#..# #.#..# #..##.",
    "Я": ".#### #...# #...# .#### ..#.# .#..# #...#",
    "б": "..## .#.. #... ###. #..# #..# .##.",
    "в": ".... .... ###. #..# ###. #..# ###.",
    "г": "... ... ### #.. #.. #.. #..",
    "д": ".... .... .### .#.# .#.# .#.# #### #..#",
    "ж": "..... ..... #.#.# .###. ..#.. .###. #.#.#",
    "з": ".... .... ###. ...# .##. ...# ###.",
    "и": ".... .... #..# #..# #.## ##.# #..#",
    "к": ".... .... #..# #.#. ##.. #.#. #..#",
    "л": ".... .... .### .#.# .#.# .#.# #..#",
    "м": "..... ..... #...# ##.## #.#.# #...# #...#",
    "н": ".... .... #..# #..# #### #..# #..#",
    "п": ".... .... #### #..# #..# #..# #..#",
    "т": "..... ..... ##### ..#.. ..#.. ..#.. ..#..",
    "ф": "..#.. ..#.. .###. #.#.# #.#.# #.#.# .###. ..#.. ..#..",
    "ц": "..... ..... #..#. #..#. #..#. #..#. ##### ....#",
    "ч": ".... .... #..# #..# .### ...# ...#",
    "ш": "..... ..... #.#.# #.#.# #.#.# #.#.# #####",
    "щ": "...... ...... #.#.#. #.#.#. #.#.#. #.#.#. ###### .....#",
    "ъ": "..... ..... ##... .#... .###. .#..# .###.",
    "ы": "..... ..... #...# #...# ##..# #.#.# ##..#",
    "ь": ".... .... #... #... ###. #..# ###.",
    "э": ".... .... ###. ...# .### ...# ###.",
    "ю": "...... ...... #..##. #.#..# ###..# #.#..# #..##.",
    "я": ".... .... .### #..# .### .#.# #..#",
    "№": "#..#.... ##.#.##. #.##.#.# #..#.#.# #..#.##. #..#.... #..#.###",
}

# --- marks --------------------------------------------------------------
# Rows top to bottom. Every mark is one or two rows tall so it fits the two
# rows above a capital. "align" breaks a half-pixel tie in centring: acute,
# hook and tilde lean right, the rest lean left.
MARKS: dict[str, tuple[list[str], str]] = {
    "grave": (["#.", ".#"], "left"),
    "acute": ([".#", "#."], "right"),
    "circumflex": ([".#.", "#.#"], "left"),
    "caron": (["#.#", ".#."], "left"),
    "breve": (["#.#", "###"], "left"),
    "tilde": ([".#.#", "#.#."], "right"),
    # the same wave starting high: beside a circumflex it sits a column
    # closer without touching it (ẫ ễ ỗ)
    "tilde_high": (["#.#.", ".#.#"], "right"),
    "hook": (["##", ".#"], "right"),
    "double_acute": ([".#..#", "#..#."], "right"),
    "dot": (["#"], "left"),
    "ring": ([".#.", "#.#", ".#."], "left"),
    # macron and diaeresis match the letter's parity so they sit square
    "macron_odd": (["###"], "left"),
    "macron_even": (["####"], "left"),
    "diaeresis_odd": (["#.#"], "left"),
    "diaeresis_even": (["#..#"], "left"),
}

# Combining code point -> what compose() does with it.
ABOVE = {
    0x300: "grave", 0x301: "acute", 0x302: "circumflex", 0x303: "tilde",
    0x304: "macron", 0x306: "breve", 0x307: "dot", 0x308: "diaeresis",
    0x309: "hook", 0x30A: "ring", 0x30B: "double_acute", 0x30C: "caron",
}
HORN = 0x31B
BELOW = {0x323: "dot_below", 0x326: "cedilla", 0x327: "cedilla", 0x328: "ogonek"}

# Highest and lowest ink rows a glyph may use (rows count from the cap
# line, 0).
TOP_ROW = -TOP_PAD
LAST_ROW = CAP + DESC - 1

# Every code point Forge Pixel promises beyond ASCII; tests/test_font_coverage.gd
# holds the same list.
REQUIRED = (
    list(range(0xA0, 0x100))              # Latin-1 Supplement
    + list(range(0x100, 0x180))           # Latin Extended-A
    + [0x1A0, 0x1A1, 0x1AF, 0x1B0]        # O and U with horn
    + list(range(0x1EA0, 0x1EFA))         # Vietnamese
    + [0x1E9E, 0x2013, 0x2018, 0x2019, 0x201A, 0x201C, 0x201D, 0x201E,
       0x2022, 0x2026, 0x2039, 0x203A, 0x20AC]
    + [0x401] + list(range(0x410, 0x450)) + [0x451, 0x2116]   # Russian
)
# Code points with an advance but no ink.
BLANK = {0x20: SPACE_ADVANCE, 0xA0: SPACE_ADVANCE, 0xAD: 0}   # soft hyphen draws nothing


class Glyph:
    """Ink as (x, y) pixels, y counted from the cap line, plus a width."""

    def __init__(self, pixels: set[tuple[int, int]], width: int):
        self.pixels = set(pixels)
        self.width = width
        # Marks above are placed from the letter's own top, not a horn's.
        self.letter_top = min((y for _, y in self.pixels), default=0)

    @classmethod
    def from_spec(cls, spec: str) -> "Glyph":
        rows = parse(spec)
        px = {(c, r) for r, line in enumerate(rows) for c, ch in enumerate(line) if ch == "#"}
        return cls(px, len(rows[0]))

    def top(self) -> int:
        return min(y for _, y in self.pixels)

    def bottom(self) -> int:
        return max(y for _, y in self.pixels)

    def shift(self, dx: int) -> None:
        self.pixels = {(x + dx, y) for x, y in self.pixels}
        self.width += dx

    def rows(self) -> list[str]:
        """Rows TOP_ROW..LAST_ROW as text, for review and comparison."""
        return ["".join("#" if (x, y) in self.pixels else "." for x in range(self.width))
                for y in range(TOP_ROW, LAST_ROW + 1)]


def parse(spec: str) -> list[str]:
    rows = spec.split()
    width = max(len(r) for r in rows)
    return [r.ljust(width, ".") for r in rows]


def touches(a: set[tuple[int, int]], b: set[tuple[int, int]]) -> bool:
    """True if any pixel of a meets or neighbours (8 ways) a pixel of b."""
    return any((x + dx, y + dy) in b for x, y in a for dx in (-1, 0, 1) for dy in (-1, 0, 1))


def mark_pixels(name: str, x: int, bottom: int) -> set[tuple[int, int]]:
    rows = MARKS[name][0]
    top = bottom - len(rows) + 1
    return {(x + c, top + r) for r, line in enumerate(rows) for c, ch in enumerate(line) if ch == "#"}


def centred_x(base_w: int, name: str) -> int:
    """Left column that centres the mark; a half-pixel tie goes the mark's way."""
    rows, align = MARKS[name]
    twice = base_w - len(rows[0])          # twice the centred offset
    return (twice + 1) // 2 if align == "right" else twice // 2


def decompose(ch: str) -> tuple[str, list[int]]:
    """Base letter and combining marks, innermost first (canonical only)."""
    import unicodedata
    dec = unicodedata.decomposition(ch)
    if not dec or dec.startswith("<"):
        return ch, []
    parts = [int(p, 16) for p in dec.split()]
    base, marks = decompose(chr(parts[0]))
    return base, marks + parts[1:]


def place_above(g: Glyph, name: str, stacked_over: set | None) -> None:
    """Add an above mark. Alone it centres two rows over the letter's top
    with a row of air; as the second of a stack it goes up and right of the
    first mark, the leftmost spot where it touches nothing."""
    if name in ("macron", "diaeresis"):
        name += "_odd" if g.width % 2 else "_even"
    rows = MARKS[name][0]
    height = len(rows)
    if stacked_over is None:
        bottom = g.letter_top - 2
        if name == "ring" and bottom - height + 1 < TOP_ROW:
            # A capital has two rows, the ring needs three: it sits on the
            # apex, as Å's ring does in most faces.
            bottom = g.letter_top - 1
        x = centred_x(g.width, name)
        px = mark_pixels(name, x, bottom)
    else:
        first_top = min(y for _, y in stacked_over)
        first_bottom = max(y for _, y in stacked_over)
        best = None
        for shape in ([name, "tilde_high"] if name == "tilde" else [name]):
            for bottom in (first_top - 1, first_bottom - 1, first_bottom):
                if bottom - height + 1 < TOP_ROW:
                    continue
                x = min(x for x, _ in stacked_over)
                while touches(mark_pixels(shape, x, bottom), g.pixels):
                    x += 1
                right = x + len(MARKS[shape][0][0])
                if best is None or right < best[0]:
                    best = (right, shape, x, bottom)
        px = mark_pixels(*best[1:])
    assert min(y for _, y in px) >= TOP_ROW, ("mark too high", name, g.rows())
    if min(x for x, _ in px) < 0:
        dx = -min(x for x, _ in px)
        g.shift(dx)
        px = {(x + dx, y) for x, y in px}
    g.pixels |= px
    g.width = max(g.width, max(x for x, _ in px) + 1)


def first_mark_left(g: Glyph, name: str) -> set[tuple[int, int]]:
    """The circumflex or breve of a Vietnamese stack, flush left so the tone
    beside it costs as little width as it can."""
    bottom = g.letter_top - 2
    px = mark_pixels(name, 0, bottom)
    g.pixels |= px
    g.width = max(g.width, max(x for x, _ in px) + 1)
    return px


def bottom_centre(g: Glyph) -> int:
    row = g.bottom() if g.bottom() <= CAP - 1 else CAP - 1
    xs = [x for x, y in g.pixels if y == row] or [g.width // 2]
    return int((min(xs) + max(xs)) / 2 + 0.5)


def place_below(g: Glyph, kind: str) -> None:
    if kind == "dot_below":
        cx = bottom_centre(g)
        if g.bottom() <= CAP - 1:
            g.pixels.add((cx, CAP + 1))      # a row of air under the baseline
            return
        # A descender (y) already fills the rows below: the dot takes the
        # nearest free spot at the foot of the descender.
        for dx in (0, -1, 1, -2, 2, -3, 3):
            p = {(cx + dx, LAST_ROW)}
            if not touches(p, g.pixels):
                g.pixels |= p
                g.width = max(g.width, cx + dx + 1)
                return
        raise AssertionError("no room for a dot below")
    bottom_xs = [x for x, y in g.pixels if y == CAP - 1]
    if kind == "cedilla":
        cx = bottom_centre(g)
        g.pixels |= {(cx, CAP), (cx - 1, CAP + 1)}
    elif kind == "ogonek":
        rx = max(bottom_xs)
        g.pixels |= {(rx, CAP), (rx + 1, CAP + 1)}
        g.width = max(g.width, rx + 2)


def place_horn(g: Glyph) -> None:
    """Ơ ơ Ư ư: two pixels rising from the right shoulder."""
    top = g.top()
    w = g.width
    g.pixels |= {(w, top - 1), (w, top)}
    g.width = w + 1


# Carons on the tall letters of Czech and Slovak are written as an apostrophe
# beside the stem (ď ľ ť Ľ), not over it.
CARON_APOSTROPHE = {"d": (5, 0), "l": (2, 0), "L": (2, 0), "t": (3, -1)}


def compose(ch: str, drawn: dict[str, Glyph]) -> Glyph | None:
    base, marks = decompose(ch)
    if not marks or base not in drawn:
        return None
    above = [ABOVE[m] for m in marks if m in ABOVE]
    if above and base in "ij":
        base = {"i": "ı", "j": "ȷ"}[base]
    src = drawn[base]
    g = Glyph(src.pixels, src.width)
    if HORN in marks:
        place_horn(g)
    for m in marks:
        if m in BELOW:
            kind = BELOW[m]
            if kind == "cedilla" and base == "g":
                place_above(g, "acute", None)      # ģ: the cedilla turns above
            else:
                place_below(g, kind)
        elif m not in ABOVE and m != HORN:
            return None
    if above == ["caron"] and base in CARON_APOSTROPHE:
        x, y = CARON_APOSTROPHE[base]
        g.pixels |= {(x, y), (x, y + 1)}
        g.width = max(g.width, x + 1)
    elif len(above) == 1:
        place_above(g, above[0], None)
    elif len(above) == 2:
        # A stacked tone sits up and right of the circumflex or breve and may
        # reach past the letter; the advance follows the letter (plus the one
        # column the tone may share with the tracking), so "DIỄN" does not
        # open a gap after the Ễ. The tone overhangs into the air above the
        # next letter's cap line, which no undotted letter inks.
        letter_width = g.width
        first = first_mark_left(g, above[0])
        place_above(g, above[1], first)
        g.advance = min(g.width, letter_width + 1)
    elif len(above) > 2:
        return None
    left = min(x for x, _ in g.pixels)
    if left < 0:
        g.shift(-left)
    return g


def all_glyphs() -> dict[str, Glyph]:
    drawn = {ch: Glyph.from_spec(spec) for ch, spec in GLYPHS.items()}
    for ch, spec in EXTRA_GLYPHS.items():
        drawn[ch] = Glyph.from_spec(spec)
    for ch, spec in CYRILLIC_GLYPHS.items():
        drawn[ch] = Glyph.from_spec(spec)
    for ch, latin in CYRILLIC_AS_LATIN.items():
        drawn[ch] = Glyph(drawn[latin].pixels, drawn[latin].width)
    for cp in REQUIRED:
        ch = chr(cp)
        if ch in drawn or cp in BLANK:
            continue
        g = compose(ch, drawn)
        if g is None:
            raise KeyError("no drawing or composition rule for U+%04X %s" % (cp, ch))
        drawn[ch] = g
    for ch, g in drawn.items():
        assert g.pixels, ch
        assert min(x for x, _ in g.pixels) >= 0, ch
        assert max(x for x, _ in g.pixels) < g.width, ch
        assert g.top() >= TOP_ROW, (ch, g.top())
        assert g.bottom() <= LAST_ROW, (ch, g.bottom())
    return drawn


def build() -> tuple[Image.Image, list[dict]]:
    glyphs = all_glyphs()
    # Pack into rows of a 256-wide atlas, as tall as the glyphs need.
    width = 256
    placements = []
    x = y = 0
    for ch in sorted(glyphs, key=ord):
        g = glyphs[ch]
        if x + g.width + 1 > width:
            x = 0
            y += CELL_H + 1
        placements.append((ch, x, y))
        x += g.width + 1
    height = 128
    while height < y + CELL_H:
        height *= 2
    atlas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    records = []
    for ch, x, y in placements:
        g = glyphs[ch]
        for px, py in g.pixels:
            atlas.putpixel((x + px, y + TOP_PAD + py), (255, 255, 255, 255))
        records.append({
            "id": ord(ch), "x": x, "y": y, "width": g.width, "height": CELL_H,
            "xoffset": 0, "yoffset": Y_OFFSET, "xadvance": getattr(g, "advance", g.width) + TRACKING,
        })
    # Space has no ink but still needs a record for its advance - and so
    # does the no-break space (U+00A0) the writing uses to keep an initial
    # with its name ("I. Ilyan"): without one it fell through to the
    # engine's fallback face. The soft hyphen is the same story with no
    # advance at all.
    for blank, advance in BLANK.items():
        records.append({
            "id": blank, "x": width - 1, "y": 0, "width": 0, "height": 0,
            "xoffset": 0, "yoffset": 0, "xadvance": advance,
        })
    return atlas, records


def write_fnt(atlas: Image.Image, records: list[dict], path: Path) -> None:
    lines = [
        'info face="Forge Pixel" size=%d bold=0 italic=0 charset="" unicode=1 '
        'stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=1,1' % LINE_H,
        "common lineHeight=%d base=%d scaleW=%d scaleH=%d pages=1 packed=0"
        % (LINE_H, BASE, atlas.width, atlas.height),
        'page id=0 file="forge_pixel.png"',
        "chars count=%d" % len(records),
    ]
    for r in sorted(records, key=lambda r: r["id"]):
        lines.append(
            "char id=%(id)d x=%(x)d y=%(y)d width=%(width)d height=%(height)d "
            "xoffset=%(xoffset)d yoffset=%(yoffset)d xadvance=%(xadvance)d page=0 chnl=15" % r
        )
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


SAMPLES_GAME = [
    "Night shift, Bay C. I am off the floor from twenty-three hundred,",
    "so you get this recorded: verify seal C-17, reconcile BIO-6.",
    "MEANINGFUL ACTIONS 3 / 7   GREEN — ROUTINE   E · COMMIT",
    "The quick brown fox jumps over the lazy dog. 0123456789",
    "Holding Row, Block G. Hold ≤ Class 3, return ≥ 4°C. (A&B) [x] 50%",
    "COUNTERSIGN I. ILYAN   ENDING — ON THE RECORD",
]
SAMPLES_WORLD = [
    "Trăm năm trong cõi người ta, chữ tài chữ mệnh khéo là ghét nhau.",
    "Đêm nay, hồ sơ nói không có gì xảy ra. Boong tàu nói khác.",
    "HỒ SƠ VỤ ÁN · KẾT THÚC: ĐÚNG VỚI HỒ SƠ · NGƯỜI KÝ: Ỷ, Ỹ, Ỵ",
    "ấ ầ ẩ ẫ ậ  ắ ằ ẳ ẵ ặ  ế ề ể ễ ệ  ố ồ ổ ỗ ộ  ớ ờ ở ỡ ợ  ứ ừ ử ữ ự  ỳ ỷ ỹ ỵ",
    "Ấ Ầ Ẩ Ẫ Ậ  Ắ Ằ Ẳ Ẵ Ặ  Ế Ề Ể Ễ Ệ  Ố Ồ Ổ Ỗ Ộ  Ớ Ờ Ở Ỡ Ợ  Ứ Ừ Ử Ữ Ự",
    "¿Dónde está el señor Ibáñez? ¡La cigüeña llegó a las 23:12!",
    "« L’enquête a été très difficile », dit l’œil de Noël. Ça, où, Œuvre.",
    "Größe, Äpfel, Übermäßig — Fußgänger zählen nicht. ÄÖÜ äöü ß ẞ",
    "Não há nada aqui, disse o capitão: coração, ação, você, avô. 12,50 €",
    "Æ æ Ø ø Å å Ð ð Þ þ Ł ł Ő ő Ű ű Č č Š š Ž ž Ř ř ď ľ ť Ğ ğ İ ı Ş ş",
    "Ночная смена, отсек C. Печать C-17 проверена — журнал BIO-6 сведён.",
    "Съешь же ещё этих мягких французских булок, да выпей чаю. № 23:12",
    "СЪЕШЬ ЖЕ ЕЩЁ ЭТИХ МЯГКИХ ФРАНЦУЗСКИХ БУЛОК, ДА ВЫПЕЙ ЧАЮ. «ДА»",
]


def specimen(atlas: Image.Image, records: list[dict], path: Path) -> None:
    """Set real game lines and the new scripts at 1x and 2x, at the game's
    line pitch, so the face can be judged as used; then every glyph beyond
    ASCII at 2x."""
    by_id = {r["id"]: r for r in records}

    def set_line(text: str, scale: int) -> Image.Image:
        width = sum(by_id[ord(ch)]["xadvance"] for ch in text)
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

    extras = "".join(chr(r["id"]) for r in sorted(records, key=lambda r: r["id"])
                     if r["id"] > 0x7E and r["width"])
    grid = [" ".join(extras[i:i + 48]) for i in range(0, len(extras), 48)]

    def set_block(texts: list[str], scale: int) -> Image.Image:
        # Lines at the real pitch: LINE_H apart, each cell one row above its
        # line box, so marks and the descenders above them meet as in game.
        rendered = [set_line(t, 1) for t in texts]
        block = Image.new("RGBA", (max(r.width for r in rendered), LINE_H * len(texts) - Y_OFFSET),
                          (0, 0, 0, 0))
        for i, r in enumerate(rendered):
            block.alpha_composite(r, (0, i * LINE_H))
        return block.resize((block.width * scale, block.height * scale), Image.NEAREST)

    blocks = [
        set_block(["PROJECT FORGE"], 4),
        set_block(SAMPLES_WORLD[:5] + SAMPLES_GAME[:2], 1),
        set_block(SAMPLES_WORLD + SAMPLES_GAME, 2),
        set_block(grid, 2),
    ]
    sheet = Image.new("RGBA", (max(b.width for b in blocks) + 40, sum(b.height + 16 for b in blocks) + 24),
                      (12, 16, 24, 255))
    y = 16
    for b in blocks:
        tinted = Image.new("RGBA", b.size, (224, 230, 236, 255))
        tinted.putalpha(b.getchannel("A"))
        sheet.alpha_composite(tinted, (20, y))
        y += b.height + 16
    sheet.save(path)


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    atlas, records = build()
    atlas.save(OUT / "forge_pixel.png")
    write_fnt(atlas, records, OUT / "forge_pixel.fnt")
    (ROOT / "build").mkdir(exist_ok=True)
    specimen(atlas, records, ROOT / "build" / "font_specimen.png")
    print("Forge Pixel: %d glyphs, line %dpx, base %dpx, atlas %dx%d"
          % (len(records), LINE_H, BASE, atlas.width, atlas.height))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
